#!/usr/bin/env bash

# The agents' macOS VM on power, run with Tart. Run on power as david.
#
#   agent-vm.sh build   Build the base VM, agent-base: clone the Cirrus Labs
#                       Xcode image, install Nix and switch it to kit's agent
#                       host, then shut it down. Safe to re-run; it carries on
#                       from the last step that finished.
#   agent-vm.sh reset   Replace the working VM, agent, with a fresh clone of
#                       agent-base. Stop it first.
#   agent-vm.sh start   Start the working VM detached, bridged to power's
#                       Ethernet port. After a reboot, run
#                       `security unlock-keychain login.keychain` first: Tart
#                       starts VMs only while the login keychain is unlocked.
#
# KIT_REF picks the kit branch the base VM switches to (default main).

set -euo pipefail

TART=/opt/homebrew/bin/tart
IMAGE=ghcr.io/cirruslabs/macos-tahoe-xcode:latest
BASE=agent-base
VM=agent
# The router reserves an address on the AGENT network for this MAC address.
MAC=7a:70:00:00:00:10
KIT_REF=${KIT_REF:-main}
LOG_DIR=$HOME/Library/Logs

state() {
  "$TART" list --format json | /usr/bin/python3 -c '
import json, sys
print(next((v["State"] for v in json.load(sys.stdin) if v["Name"] == sys.argv[1]), "missing"))' "$1"
}

# Runs a VM detached, logging to $LOG_DIR, and waits for its guest agent.
run_detached() {
  local name=$1 log=$LOG_DIR/tart-$1.log
  shift
  nohup "$TART" run --no-graphics "$@" "$name" >"$log" 2>&1 </dev/null &
  local pid=$!
  until "$TART" exec "$name" true 2>/dev/null; do
    if ! kill -0 "$pid" 2>/dev/null; then
      echo "$name stopped; see $log" >&2
      exit 1
    fi
    sleep 5
  done
}

wait_for_stop() {
  until [ "$(state "$1")" = stopped ]; do sleep 5; done
}

build() {
  if [ "$(state "$BASE")" = missing ]; then
    "$TART" clone "$IMAGE" "$BASE"
    "$TART" set "$BASE" --cpu 8 --memory 24576
  fi
  [ "$(state "$BASE")" = running ] || run_detached "$BASE"
  "$TART" exec -i "$BASE" /bin/bash -s -- "$KIT_REF" <<'PROVISION'
set -euo pipefail
ref=$1
if [ ! -d /nix ]; then
  curl -sSfL https://artifacts.nixos.org/nix-installer | sh -s -- install --enable-flakes --no-confirm
fi
if [ ! -d ~/src/kit ]; then
  git clone --branch "$ref" https://github.com/davidharrigan/kit.git ~/src/kit
else
  git -C ~/src/kit fetch -q origin
  git -C ~/src/kit checkout -q "$ref"
  git -C ~/src/kit merge -q --ff-only "origin/$ref"
fi
# nix-darwin refuses to replace files it didn't write, and nix-homebrew takes
# over the image's Homebrew only once its taps are out of the way.
for f in /etc/bashrc /etc/zshrc /etc/nix/nix.conf; do
  if [ -f "$f" ] && [ ! -L "$f" ]; then sudo mv "$f" "$f.before-nix-darwin"; fi
done
if [ -d /opt/homebrew/Library/Taps ] && [ ! -L /opt/homebrew/Library/Taps ]; then
  mv /opt/homebrew/Library/Taps /opt/homebrew/Library/Taps.before-nix
fi
# The image's claude-code cask conflicts with kit's claude-code@latest.
if /opt/homebrew/bin/brew list --cask claude-code >/dev/null 2>&1; then
  /opt/homebrew/bin/brew uninstall --cask claude-code
fi
sudo -H /nix/var/nix/profiles/default/bin/nix run \
  --extra-experimental-features "nix-command flakes" github:nix-darwin/nix-darwin/nix-darwin-26.05#darwin-rebuild -- \
  switch --flake ~/src/kit#agent
# Oh My Zsh, which the zshrc in kit's dotfiles loads.
cd ~/src/kit && PATH=/run/current-system/sw/bin:$PATH ./scripts/bootstrap.sh
PROVISION
  # A clean shutdown writes the privacy (TCC) database to disk.
  "$TART" exec "$BASE" sudo /sbin/shutdown -h now || true
  wait_for_stop "$BASE"
}

reset() {
  [ "$(state "$VM")" != running ] || { echo "$VM is running; stop it first" >&2; exit 1; }
  [ "$(state "$VM")" = missing ] || "$TART" delete "$VM"
  "$TART" clone "$BASE" "$VM"
  "$TART" set "$VM" --mac "$MAC"
}

start() {
  [ "$(state "$VM")" != running ] || { echo "$VM is already running" >&2; exit 0; }
  run_detached "$VM" --net-bridged=en0
  echo "$VM is running"
}

case "${1:-}" in
  build | reset | start) "$1" ;;
  *)
    sed -n '3,16p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac
