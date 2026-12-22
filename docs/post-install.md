# Post-install steps

Things nix-darwin can't declare. Redo them after a fresh install.

## Both hosts

### Privacy & Security grants (TCC)

System Settings → Privacy & Security:

- **Accessibility**: Rectangle, Bartender, AeroSpace.
- **Full Disk Access**: Ghostty, if a shell needs protected folders.
- **Screen Recording**: screenshot and screen-recording tools.

Grants to Nix-installed binaries point at a `/nix/store/...` path, which
changes when the package is rebuilt or updated. Re-grant if a tool loses
access after `just apply`.

### App Store

Only needed if `homebrew.masApps` is added later: sign in to the App Store
before applying.

## power (server)

### Touch ID

`sudo` with Touch ID needs a Magic Keyboard with Touch ID.

### Remote Login

nix-darwin starts sshd through launchctl. Check System Settings → General →
Sharing → Remote Login shows it as on.

### FileVault

Turn it on with `sudo fdesetup enable`; save the recovery key it prints.

After a reboot or power loss the Mac waits at the unlock screen. On macOS 26+
it can be unlocked over SSH (`man apple_ssh_and_filevault`):

1. `ssh david@power` and enter david's password.
2. The connection drops briefly while the data volume mounts.
3. Reconnect normally with your key.

Before unlock, SSH accepts only a password: keys and
`/etc/ssh/sshd_config.d` live on the locked data volume. **Test this once after
setup.** UNVERIFIED: whether `PasswordAuthentication no` from this config
affects the pre-unlock prompt.

- Prefer Ethernet: pre-unlock Wi-Fi only works from macOS 26.5.
- Planned restarts: `sudo fdesetup authrestart` skips the unlock screen once.
- Tradeoff: after a power loss the server stays locked until unlocked by hand.

### oMLX metrics

The `omlx-metrics` daemon reads the OpenTelemetry collector's address and token
from `~/.config/otel/env`. Create it on power, with your own domain in the
address:

```
mkdir -p ~/.config/otel
(umask 077 && cat >~/.config/otel/env <<EOF
OTEL_EXPORTER_OTLP_ENDPOINT=https://otel.<domain>
OTEL_EXPORTER_OTLP_HEADERS=Authorization=Bearer%20$(op read op://home-ops/otel-collector/TOKEN)
EOF
)
```

The daemon picks the file up within a minute. After changing it, restart the
daemon with `sudo launchctl kickstart -k system/org.nixos.omlx-metrics`. Its log
is `~/Library/Logs/omlx-metrics.log`.

## The agents' VM

`tart-guest-setup agent` on power sets it up, and applies later changes from
kit's main branch.

### T3 Code

The server (`modules/t3code/linux.nix`) runs the VM's Claude Code and Codex.

1. Sign both in: `ssh agent`, then `claude auth login` and
   `codex login --device-auth`.
2. In T3 Code on the laptop, open Settings → Environments → Add environment →
   SSH and enter `agent`. The app finds the running server and pairs with it.

The first `tart-guest-setup agent` installs T3 Code's own service, which then
updates itself: when the app needs a newer server it offers **Update server**,
or run `~/.local/bin/t3 update` in the VM. Update the server before adding the
environment from a newer app, because pairing runs the app's version of `t3` on
the server's database.

For the server's state and log, run `~/.local/bin/t3 service status`
in the VM; the log is `~/.t3/boot-service.log`.

### Hermes Agent

kit installs `hermes` and runs its gateway as the `kit-hermes` systemd user
service (`modules/hermes/linux.nix`), with its web UI on
`127.0.0.1:9120`. Hermes keeps its settings in `~/.hermes`, outside kit.

1. `ssh agent`, then `hermes setup`.
2. Restart the gateway to load the settings: `hermes gateway restart`.

To open the web UI from the laptop, run `ssh -L 9120:127.0.0.1:9120 agent`, then
`hermes webapp --no-open` in the VM for a sign-in link. Change settings later
with `hermes setup` or the web UI. For the gateway's
state and log: `systemctl --user status kit-hermes` and
`journalctl --user -u kit-hermes`. To upgrade, move the `hermes-agent` tag in
`flake.nix` and run `nix flake update hermes-agent`.
