#!/usr/bin/env bash

# Post-install credentials: gh sign-in and a GitHub SSH key for david. Safe to
# re-run; each step skips what's already done, so it only asks for input it
# needs. -i/--interactive also offers to sign in again.

set -euo pipefail

INTERACTIVE=false
case "${1:-}" in
  -i | --interactive) INTERACTIVE=true ;;
  "") ;;
  *) echo "usage: $0 [-i|--interactive]" >&2; exit 2 ;;
esac

if [ "$(hostname -s)" = power ]; then
  echo "power signs in to GitHub with the agents' account, by hand: see docs/post-install.md"
  exit 0
fi

LOGIN="davidharrigan"
SCOPES="admin:public_key"
PUB="$HOME/.ssh/id_ed25519.pub"

BLUE=34
GREEN=32
RED=31
BOLD=1
RESET=0

color_code() {
  [ $# -gt 0 ] || return
  IFS=";" printf "\033[%sm" $*
}

info() {
  echo -e "$(color_code $BOLD $BLUE)$1$(color_code $RESET)"
}

success() {
  echo -e "$(color_code $BOLD $GREEN)$1$(color_code $RESET)"
}

error() {
  echo -e "$(color_code $BOLD $RED)❌ Error: $1$(color_code $RESET)" >&2
  exit 1
}

# confirm <question>: with -i, ask; otherwise no.
confirm() {
  $INTERACTIVE || return 1
  local answer
  read -r -p "$1 [y/N] " answer
  [[ $answer =~ ^[Yy]$ ]]
}

info "== gh =="

if gh auth status -h github.com &>/dev/null && ! confirm "gh: sign in again as $LOGIN?"; then
  success "gh: already signed in"
else
  info "gh: sign in as $LOGIN (complete the device code in a browser signed in as $LOGIN)"
  gh auth login -h github.com -p ssh -w --skip-ssh-key -s "$SCOPES"
fi

if ! gh auth status -h github.com 2>&1 | grep -q "$SCOPES"; then
  info "gh: adding $SCOPES scope"
  gh auth refresh -h github.com -s "$SCOPES"
fi

actual=$(gh api user -q .login)
[ "$actual" = "$LOGIN" ] || error "gh is signed in as $actual, expected $LOGIN"

if [ ! -r "$PUB" ]; then
  info "ssh: no $PUB, skipping"
elif gh api user/keys -q '.[].key' | grep -qxF "$(cut -d' ' -f1,2 "$PUB")"; then
  success "ssh: key already on GitHub"
else
  info "ssh: adding $PUB to GitHub"
  gh ssh-key add "$PUB" -t "david@$(hostname -s)"
fi

success "Done."
