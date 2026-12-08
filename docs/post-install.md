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

### Skillshare

`just apply` writes `~/.config/skillshare/config.yaml`. `just post-install`
(also run by `just bootstrap`) pulls the skills repo into it and syncs; later
`just apply` runs sync again.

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

`just bootstrap` enables it (`sudo fdesetup enable`); save the recovery key it
prints.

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
- Tradeoff: after a power loss the server stays locked until unlocked by hand,
  and the agent doesn't run until it's unlocked and agent is logged in.

### Agent user

nix-darwin creates `agent` as a standard user (no admin, no sudo)
without a password or SecureToken, so it can't unlock FileVault. Its jobs
(the Herdr and Hermes launchd agents in `modules/agent.nix`) run inside its GUI
session, which desktop apps (e.g. Tauri) and a real browser need.

- `just bootstrap` enables Screen Sharing, installs Oh My Zsh and runs
  `just credentials` (below). `just bootstrap -i` also sets its password.
- After each reboot: unlock FileVault over SSH as david, then log agent in via
  Screen Sharing. If david is on the console, choose to log in as agent in a
  separate virtual session. Auto-login isn't possible with FileVault on.
- Act as it from a shell: `sudo -u agent -i`.
- Its SSH key (`~/.ssh/id_ed25519`) is generated on first apply.
- `just credentials` (run as david, also by `just bootstrap`) signs gh in (david as davidharrigan,
  agent as takohoncho; approve agent's device code in a browser signed in as
  takohoncho), uploads both SSH keys to GitHub, and creates the `agent` vault
  plus a read-only service account for it. Its token is saved in david's
  Private vault (override with `PRIVATE_VAULT=Personal`) and written to agent's
  `~/.config/op/service-account-token`, which `.zshrc` exports as
  `OP_SERVICE_ACCOUNT_TOKEN`. Secrets added to the `agent` vault are then
  readable by agent with `op read op://agent/<item>/<field>`.
- Login keychain unlocks with its GUI login; `sudo -u agent` shells don't get it.
- Git commits as takohoncho: agent's `~/.gitconfig` sets its name and
  noreply email on top of the shared git config.

### Hermes Agent

Hermes is installed by its official installer as agent (checkout in
`~/.hermes/hermes-agent`, command at `~/.local/bin/hermes`), not by Nix. Nix
runs two launchd agents in its GUI session: `hermes gateway` (cron,
kanban dispatch) and `hermes dashboard` on `127.0.0.1:9119`, the backend for
Hermes Desktop and the web UI dashboard (open `http://127.0.0.1:9119`).
Config and profiles are set up by hand as agent; restart the agents after
changing them with `hermes-restart {backend|gateway|all}`, run as agent.
Logs: `~/Library/Logs/kit-hermes-*.log`.

The backend's session token is the `hermes backend` item (field `password`)
in the `agent` vault. The backend reads it at start. Hosts with
`kit.hermesDesktop.enable` read it on apply and write Hermes Desktop's default
connection (`~/Library/Application Support/Hermes/connection.json`, only when
missing) to `http://127.0.0.1:9119`. On power the app reaches the backend
directly; elsewhere run `just hermes-tunnel` to forward that port to power
(Ctrl-C to stop). Keep the app at least at the backend's version.

Install (once, as agent):
`curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash -s -- --non-interactive`.
Run it from a clean shell, not from inside a Hermes session: inherited
`HERMES_*` variables make it skip publishing the `hermes` command.

Upgrades: `hermes update` as agent, then restart both launchd agents and run
`hermes doctor`. Model-provider plugins live per profile under
`~/.hermes[/profiles/<name>]/plugins/`; update them with
`hermes [-p <name>] plugins update <plugin>`.
