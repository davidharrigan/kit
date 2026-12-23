# Flake host to build: the lowercased LocalHostName, which matches hosts/<name>.nix.
# Override with `just host=power build` or KIT_HOST=power.
host := env("KIT_HOST", `scutil --get LocalHostName | tr '[:upper:]' '[:lower:]'`)

# darwin-rebuild isn't on PATH until the first apply, so run it straight from nix-darwin.
rebuild := `command -v darwin-rebuild || echo "nix run github:nix-darwin/nix-darwin/nix-darwin-26.11#darwin-rebuild --"`

# Build the system without activating it.
build:
    {{rebuild}} build --flake .#{{host}}

# Build, then list package changes against the running system.
diff: build
    nix store diff-closures /run/current-system ./result

# Diff each pinned config file (Claude, Codex) against what apply writes.
pinned-diff:
    @"$(nix build --no-link --print-out-paths .#darwinConfigurations.{{host}}.config.home-manager.users.$USER.kit.pinnedDiff)"

# Build, then activate.
apply: build
    sudo {{rebuild}} switch --flake .#{{host}}

# Bump all flake inputs (flake.lock).
update:
    nix flake update

# Evaluate both Macs and both VMs without building them, and test the Claude hook.
check:
    nix flake check
    for h in chainsaw power; do nix eval --raw ".#darwinConfigurations.$h.system.drvPath" || exit 1; echo; done
    for h in agent guest; do nix eval --raw ".#homeConfigurations.$h.activationPackage.drvPath" || exit 1; echo; done
    node --test modules/claude/hooks/cmdhook.test.mjs

# Snapshot the current machine state into baseline/.
capture:
    ./baseline/capture.sh

# Setup after the first apply: Oh My Zsh, then credentials.
# -i is passed to credentials.
bootstrap *args: && (credentials args)
    ./scripts/bootstrap.sh

# gh sign-in and GitHub SSH key. -i also offers to sign in again.
credentials *args:
    ./scripts/credentials.sh {{args}}

# Free disk space: clear the uv, npm and Homebrew caches and unused Nix packages.
clean:
    ./scripts/clean.sh

rollback:
    sudo darwin-rebuild --rollback

generations:
    sudo darwin-rebuild --list-generations

# Copy keys whole from the pinned Claude settings into ~/.claude/settings.json, dropping local entries the pinned file lacks.
claude-replace *keys="enabledPlugins":
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp)"
    jq --slurpfile pinned modules/claude/settings.pinned.json \
        'reduce $ARGS.positional[] as $k (.; .[$k] = $pinned[0][$k])' \
        ~/.claude/settings.json --args {{keys}} > "$tmp"
    mv -f "$tmp" ~/.claude/settings.json
