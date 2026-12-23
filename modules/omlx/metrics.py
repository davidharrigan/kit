"""Push oMLX's usage and live activity to an OpenTelemetry collector.

Reads oMLX's API on this machine and sends the result over OTLP/HTTP once a
minute. Token and request counts go out as cumulative counters, so a push that
fails loses nothing: the next one carries the full total. Everything else is a
gauge. Request counts and speeds are sampled every few seconds and summarized
for each push; the other gauges are read at the push.

Environment:
  OMLX_API_KEY                  oMLX's main API key
  OTEL_EXPORTER_OTLP_ENDPOINT   the collector's base URL
  OTEL_EXPORTER_OTLP_HEADERS    Authorization=Bearer%20<token>
"""

import json
import logging
import math
import os
import socket
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from opentelemetry.exporter.otlp.proto.http.metric_exporter import OTLPMetricExporter
from opentelemetry.metrics import Observation
from opentelemetry.sdk.metrics import MeterProvider
from opentelemetry.sdk.metrics.export import PeriodicExportingMetricReader
from opentelemetry.sdk.resources import Resource

OMLX = os.environ.get("OMLX_URL", "http://127.0.0.1:8000")
INTERVAL = 60
SAMPLE_INTERVAL = 5
STATE = Path.home() / ".local/state/omlx-metrics/counters.json"

COUNTERS = {
    "omlx_tokens_total": "Tokens served, by type (prompt or completion)",
    "omlx_cached_prompt_tokens_total": "Prompt tokens read from cache; omlx_tokens_total counts them too",
    "omlx_requests_total": "Requests completed",
}
GAUGES = {
    "omlx_model_loaded": "1 while the model is in memory",
    "omlx_model_memory_bytes": "Memory the loaded model takes",
    "omlx_requests_active_max": "Most requests being processed at once in the last minute",
    "omlx_requests_waiting_max": "Most requests queued at once in the last minute",
    "omlx_tokens_per_second": "Average speed while working in the last minute, over all requests, by phase (prefill or decode)",
    "omlx_memory_used_bytes": "Memory oMLX uses",
    "omlx_memory_limit_bytes": "Memory oMLX may use",
}


def get(path, **query):
    request = urllib.request.Request(
        f"{OMLX}{path}?{urllib.parse.urlencode(query)}",
        headers={"Authorization": f"Bearer {os.environ['OMLX_API_KEY']}"},
    )
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        if error.code == 401:
            # launchd starts the daemon again, which reads the key file again.
            raise SystemExit("omlx-metrics: oMLX rejected the API key") from error
        raise


def get_activity():
    return get("/admin/api/activity")["active_models"]


class Counters:
    """Per-model totals that never go down, kept on disk.

    oMLX saves its all-time totals every few minutes, so after a crash they come
    back lower. Prometheus would take that for a reset to zero and count the
    whole total again. Only increases are added here; after a drop, counting
    continues from the lower value.
    """

    FIELDS = (
        "total_prompt_tokens",
        "total_completion_tokens",
        "total_cached_tokens",
        "total_requests",
    )

    def __init__(self):
        # By model: oMLX's last reading and the total to export.
        self.models = json.loads(STATE.read_text()) if STATE.exists() else {}

    def update(self, stats):
        for model, reading in stats.items():
            now = {field: reading[field] for field in self.FIELDS}
            saved = self.models.get(model, {"last": now, "total": now})
            total = {
                field: saved["total"][field] + max(0, now[field] - saved["last"][field])
                for field in self.FIELDS
            }
            self.models[model] = {"last": now, "total": total}
        STATE.parent.mkdir(parents=True, exist_ok=True)
        temporary = STATE.with_suffix(".tmp")
        temporary.write_text(json.dumps(self.models))
        temporary.replace(STATE)


class Poller:
    """Holds the latest value of every metric, by metric name."""

    def __init__(self):
        self.samples = {}
        self.counters = Counters()
        self.requests = None
        self.uptime = 0
        self.ids = set()

    def poll(self, readings):
        """Read everything. `readings` holds the activity since the last poll."""
        self.samples = {}
        samples = {name: [] for name in COUNTERS | GAUGES}

        def add(name, value, **labels):
            samples[name].append(Observation(value or 0, labels))

        # An exposed profile is listed as a model of its own, but its usage
        # counts toward its source model.
        models = [
            m
            for m in get("/v1/models/status")["models"]
            if m.get("source_model_id") in (None, m["id"])
        ]
        ids = {m["id"] for m in models}

        # oMLX may scan its SSD cache for each stats call, so ask only after a
        # request has completed. This count restarts with oMLX.
        status = get("/api/status")
        requests, uptime = status["total_requests"], status["uptime_seconds"]
        if requests != self.requests or uptime < self.uptime or ids != self.ids:
            self.counters.update(
                {i: get("/admin/api/stats", scope="alltime", model=i) for i in ids}
            )
            self.ids = ids
        self.requests, self.uptime = requests, uptime
        for model in ids:
            total = self.counters.models[model]["total"]
            add("omlx_tokens_total", total["total_prompt_tokens"], model=model, type="prompt")
            add("omlx_tokens_total", total["total_completion_tokens"], model=model, type="completion")
            add("omlx_cached_prompt_tokens_total", total["total_cached_tokens"], model=model)
            add("omlx_requests_total", total["total_requests"], model=model)

        activity = get_activity()
        add("omlx_memory_used_bytes", activity["model_memory_used"])
        add("omlx_memory_limit_bytes", activity["model_memory_max"])
        # Activity covers only models in memory. The rest report 0, so a model
        # that unloads drops to 0 instead of keeping its last value.
        active = [{m["id"]: m for m in r["models"]} for r in [*readings, activity]]
        for m in models:
            model = m["id"]
            live = [reading.get(model, {}) for reading in active]
            add("omlx_model_loaded", int(m["loaded"]), model=model)
            add("omlx_model_memory_bytes", m["loaded"] and m["actual_size"], model=model)
            for state in ("active", "waiting"):
                most = max(row.get(f"{state}_requests") or 0 for row in live)
                add(f"omlx_requests_{state}_max", most, model=model)
            for phase, rows, speed in (
                ("prefill", "prefilling", "speed"),
                ("decode", "generating", "tokens_per_second"),
            ):
                rates = [sum(row.get(speed) or 0 for row in r.get(rows, [])) for r in live]
                working = [rate for rate in rates if rate]
                mean = sum(working) / len(working) if working else 0
                add("omlx_tokens_per_second", float(mean), model=model, phase=phase)

        self.samples = samples


def sample_activity():
    """Read the activity every few seconds until the next poll is due."""
    readings = []
    due = time.monotonic() + INTERVAL
    while (left := due - time.monotonic()) > SAMPLE_INTERVAL:
        time.sleep(SAMPLE_INTERVAL)
        try:
            readings.append(get_activity())
        except Exception:  # the next poll logs it if oMLX is still unreachable
            pass
    time.sleep(max(0, left))
    return readings


def main():
    logging.basicConfig(format="%(asctime)s %(levelname)s %(message)s")
    poller = Poller()
    # The loop below decides when to export, so the reader's own timer is off.
    reader = PeriodicExportingMetricReader(OTLPMetricExporter(), export_interval_millis=math.inf)
    provider = MeterProvider(
        [reader],
        Resource({"service.name": "omlx", "host.name": socket.gethostname()}),
    )
    meter = provider.get_meter("omlx-metrics")

    def callback(name):
        return lambda _options: poller.samples.get(name, [])

    for name, description in COUNTERS.items():
        meter.create_observable_counter(name, [callback(name)], description=description)
    for name, description in GAUGES.items():
        meter.create_observable_gauge(name, [callback(name)], description=description)

    readings = []
    while True:
        try:
            poller.poll(readings)
        except Exception as error:  # oMLX is stopped or still starting
            logging.warning("reading oMLX failed: %s", error)
        else:
            provider.force_flush()
        readings = sample_activity()


if __name__ == "__main__":
    main()
