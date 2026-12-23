# Post-install steps

Things nix-darwin can't declare. Redo them after a fresh install.

## Both hosts

### Privacy & Security grants (TCC)

System Settings → Privacy & Security:

- **Accessibility**: Bartender, AeroSpace.
- **Full Disk Access**: Ghostty, if a shell needs protected folders.
- **Screen Recording**: screenshot and screen-recording tools.

Grants to Nix-installed binaries point at a `/nix/store/...` path, which
changes when the package is rebuilt or updated. Re-grant if a tool loses
access after `just apply`.

### App Store

Only needed if `homebrew.masApps` is added later: sign in to the App Store
before applying.

## power (server)

### Tailscale

Run `sudo tailscale up` once to log in, then `just apply` again, which turns
Tailscale's DNS off.

### Touch ID

`sudo` with Touch ID needs a Magic Keyboard with Touch ID.

### Remote Login

nix-darwin starts sshd through launchctl. Check System Settings → General →
Sharing → Remote Login shows it as on.

### Automatic login

FileVault stays off, so power comes back by itself after a reboot or power loss.
Whoever steals the Mac can read its disk.

1. `sudo fdesetup disable`, and wait until `fdesetup status` says it is off.
2. System Settings → Users & Groups: set **Automatically log in as** to `david`.
3. System Settings → Lock Screen: set **Require password after screen saver
   begins or display is turned off** to **Immediately**.

kit turns the display off after each login and after 10 idle minutes
(`hosts/power.nix`), which locks the screen.

### The agents' accounts

1. 1Password: save the token of the service account that reads the `agent`
   vault. Shells and Hermes read it from this file.

   ```sh
   mkdir -p ~/.config/op
   (umask 077; pbpaste > ~/.config/op/service-account-token)
   ```

2. GitHub: signed in as the agents' account, add the public key in `~/.ssh` at
   <https://github.com/settings/ssh/new>, and sign `gh` in with
   `gh auth login --with-token`.
3. Agents: `claude auth login`, `codex login --device-auth` and
   `agy login --no-browser`.

### Applying

Apply what is reviewed on GitHub. Agents can edit `~/src/kit`, which
`just apply` builds.

```sh
sudo darwin-rebuild switch --refresh --flake github:davidharrigan/kit#power
```

### oMLX metrics

The `omlx-metrics` daemon reads the OpenTelemetry collector's address and token
from `~/.config/otel/env`. Create it from the laptop, because power's 1Password
account can't read the `home-ops` vault. The address is the collector's own,
because the agents' network can't reach the `https://otel.<domain>` route. It is
plain HTTP, so the token crosses the home network unencrypted:

```sh
ssh power 'mkdir -p ~/.config/otel && umask 077 && cat >~/.config/otel/env' <<EOF
OTEL_EXPORTER_OTLP_ENDPOINT=http://192.168.42.55:4318
OTEL_EXPORTER_OTLP_HEADERS=Authorization=Bearer%20$(op read op://home-ops/otel-collector/TOKEN)
EOF
```

The daemon picks the file up within a minute, and also a changed
`~/.omlx/api-key`. After changing the collector's address or token, restart the
daemon on power with
`sudo launchctl kickstart -k system/org.nixos.omlx-metrics`.

### Hermes Agent

Install it without its own service, because kit runs the gateway, build its web
UI, then restart kit's service. Update it with `hermes update`.

```sh
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash -s -- --no-gateway-service
~/.local/bin/hermes webapp --build-only
sudo launchctl kickstart -k system/org.nixos.hermes
```

### T3 Code

Run this in a desktop session (Screen Sharing works). The service starts at login.

```sh
curl -fsSL https://t3.codes/install.sh | sh
~/.local/bin/t3 service install
```

In the app on the laptop, open Settings → Environments → Add environment → SSH
and enter `power`.
