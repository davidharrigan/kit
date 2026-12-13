# Flake host to build: the lowercased LocalHostName, which matches hosts/<name>.nix.
# Override with `just host=power build` or KIT_HOST=power.
host := env("KIT_HOST", `scutil --get LocalHostName | tr '[:upper:]' '[:lower:]'`)

# darwin-rebuild isn't on PATH until the first apply, so run it straight from nix-darwin.
rebuild := `command -v darwin-rebuild || echo "nix run github:nix-darwin/nix-darwin/nix-darwin-26.05#darwin-rebuild --"`

# Build the system without activating it.
build:
    {{rebuild}} build --flake .#{{host}}

# Build, then list package changes against the running system.
diff: build
    nix store diff-closures /run/current-system ./result

# Diff each pinned config file (Claude, Codex, skillshare) against what apply writes.
pinned-diff:
    @"$(nix build --no-link --print-out-paths .#darwinConfigurations.{{host}}.config.home-manager.users.$USER.kit.pinnedDiff)"

# Build, then activate.
apply: build
    sudo {{rebuild}} switch --flake .#{{host}}

# Bump all flake inputs (flake.lock).
update:
    nix flake update

check:
    nix flake check

# Snapshot the current machine state into baseline/.
capture:
    ./baseline/capture.sh

# Setup after the first apply: Oh My Zsh, then credentials and post-install.
# -i is passed to credentials.
bootstrap *args: && (credentials args) post-install
    ./scripts/bootstrap.sh

# gh sign-in and GitHub SSH key. -i also offers to sign in again.
credentials *args:
    ./scripts/credentials.sh {{args}}

# Setup that needs david's GitHub SSH key: pulls and syncs the skillshare repo.
post-install:
    ./scripts/post-install.sh

rollback:
    sudo darwin-rebuild --rollback

generations:
    darwin-rebuild --list-generations

# Copy keys whole from the pinned Claude settings into ~/.claude/settings.json, dropping local entries the pinned file lacks.
claude-replace *keys="enabledPlugins":
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp)"
    jq --slurpfile pinned modules/dots/claude/settings.pinned.json \
        'reduce $ARGS.positional[] as $k (.; .[$k] = $pinned[0][$k])' \
        ~/.claude/settings.json --args {{keys}} > "$tmp"
    mv -f "$tmp" ~/.claude/settings.json
