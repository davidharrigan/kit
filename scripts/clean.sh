#!/usr/bin/env bash

# Frees disk space by clearing caches that tools rebuild or download again:
# uv, npm, Homebrew downloads, Lima images, and Nix packages nothing refers to.
# Run it with `just clean`; modules/darwin/cleanup.nix also runs it monthly.
#
# It keeps installed apps and packages, VMs, containers and Nix generations.
# A tool that isn't installed is skipped, and one failure doesn't stop the rest.

set -uo pipefail

# launchd starts jobs with a minimal PATH.
PATH="$HOME/.local/bin:/opt/homebrew/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

failed=()

free_kb() { df -k "$HOME" | awk 'NR == 2 { print $4 }'; }
gb() { awk -v kb="$1" 'BEGIN { printf "%.1f GB", kb / 1048576 }'; }

# clean <label> <command...>: runs the command and reports the space it freed,
# or the end of its output when it fails.
clean() {
  local label=$1 before output
  shift
  if ! type "${NEEDS:-$1}" >/dev/null 2>&1; then
    echo "$label: not installed, skipped"
    return
  fi
  before=$(free_kb)
  if output=$("$@" 2>&1); then
    echo "$label: freed $(gb $(($(free_kb) - before)))"
  else
    echo "$label: failed" >&2
    tail -n 5 <<<"$output" | sed 's/^/  /' >&2
    failed+=("$label")
  fi
}

# Tools started with uvx run from the cache.
clean_uv() {
  if pgrep -f '\.cache/uv/' >/dev/null; then
    echo "uv: a program is running from the cache; close it first"
    return 1
  fi
  uv cache clean
}

# `brew cleanup` also deletes staged cask upgrades and unneeded formulae.
clean_brew() {
  local cache
  cache=$(brew --cache) || return
  [[ $cache == */Caches/Homebrew ]] || return
  rm -rf "${cache:?}"/*
}

start=$(free_kb)
echo "$(date '+%F %H:%M'): $(gb "$start") free"

NEEDS=uv clean "uv cache" clean_uv
# Keeps ~/.npm/_npx, which programs started with npx run from.
clean "npm cache" npm cache clean --force
NEEDS=brew clean "Homebrew downloads" clean_brew
clean "Lima images" limactl prune
clean "unused Nix packages" nix-collect-garbage

end=$(free_kb)
echo "$(date '+%F %H:%M'): $(gb "$end") free, $(gb $((end - start))) more than before"

if [ ${#failed[@]} -gt 0 ]; then
  exit 1
fi
