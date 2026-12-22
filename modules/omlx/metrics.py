"""Push oMLX's usage and live activity to an OpenTelemetry collector.

Reads oMLX's API on this machine once a minute and sends the result over
OTLP/HTTP. The all-time totals go out as cumulative counters, so a push that
fails loses nothing: the next one carries the full total. Everything else is a
gauge, sampled at the moment of the read.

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
import urllib.parse
import urllib.request

from opentelemetry.exporter.otlp.proto.http.metric_exporter import OTLPMetricExporter
from opentelemetry.metrics import Observation
from opentelemetry.sdk.metrics import MeterProvider
from opentelemetry.sdk.metrics.export import PeriodicExportingMetricReader
from opentelemetry.sdk.resources import Resource

OMLX = os.environ.get("OMLX_URL", "http://127.0.0.1:8000")
INTERVAL = 60

COUNTERS = {
    "omlx_tokens_total": "Tokens served, by type (prompt or completion)",
    "omlx_cached_prompt_tokens_total": "Prompt tokens read from cache; omlx_tokens_total counts them too",
    "omlx_requests_total": "Requests completed",
}
GAUGES = {
    "omlx_model_loaded": "1 while the model is in memory",
    "omlx_model_memory_bytes": "Memory the loaded model takes",
    "omlx_requests_active": "Requests being processed",
    "omlx_requests_waiting": "Requests queued",
    "omlx_tokens_per_second": "Speed now, over all requests, by phase (prefill or decode)",
    "omlx_memory_used_bytes": "Memory oMLX uses",
    "omlx_memory_limit_bytes": "Memory oMLX may use",
}


def get(path, **query):
    request = urllib.request.Request(
        f"{OMLX}{path}?{urllib.parse.urlencode(query)}",
        headers={"Authorization": f"Bearer {os.environ['OMLX_API_KEY']}"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


class Poller:
    """Holds the latest value of every metric, by metric name."""

    def __init__(self):
        self.samples = {}
        self.requests = None
        self.totals = {}

    def poll(self):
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

        # oMLX may scan its SSD cache for each stats call, so ask per model
        # only after a request has completed.
        requests = get("/admin/api/stats", scope="alltime")["total_requests"]
        if requests != self.requests or ids != self.totals.keys():
            self.totals = {
                i: get("/admin/api/stats", scope="alltime", model=i) for i in ids
            }
            self.requests = requests
        for model, total in self.totals.items():
            add("omlx_tokens_total", total["total_prompt_tokens"], model=model, type="prompt")
            add("omlx_tokens_total", total["total_completion_tokens"], model=model, type="completion")
            add("omlx_cached_prompt_tokens_total", total["total_cached_tokens"], model=model)
            add("omlx_requests_total", total["total_requests"], model=model)

        activity = get("/admin/api/activity")["active_models"]
        add("omlx_memory_used_bytes", activity["model_memory_used"])
        add("omlx_memory_limit_bytes", activity["model_memory_max"])
        # Activity covers only models in memory. The rest report 0, so a model
        # that unloads drops to 0 instead of keeping its last value.
        active = {m["id"]: m for m in activity["models"]}
        for m in models:
            model = m["id"]
            live = active.get(model, {})
            add("omlx_model_loaded", int(m["loaded"]), model=model)
            add("omlx_model_memory_bytes", m["loaded"] and m["actual_size"], model=model)
            add("omlx_requests_active", live.get("active_requests"), model=model)
            add("omlx_requests_waiting", live.get("waiting_requests"), model=model)
            for phase, rows, speed in (
                ("prefill", "prefilling", "speed"),
                ("decode", "generating", "tokens_per_second"),
            ):
                rate = sum(row.get(speed) or 0 for row in live.get(rows, []))
                add("omlx_tokens_per_second", float(rate), model=model, phase=phase)

        self.samples = samples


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

    while True:
        try:
            poller.poll()
        except Exception as error:  # oMLX is stopped or still starting
            logging.warning("reading oMLX failed: %s", error)
        else:
            provider.force_flush()
        time.sleep(INTERVAL)


if __name__ == "__main__":
    main()
