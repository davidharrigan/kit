#!/usr/bin/env bash

# Post-apply setup nix-darwin can't declare: Oh My Zsh. Run as david after the
# first `just apply`. Safe to re-run; it skips what's already done.

set -euo pipefail

OMZ_INSTALL="https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh"

BLUE=34
GREEN=32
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

# The apply has already linked the theme into ~/.oh-my-zsh/custom, which makes
# the installer refuse to run, so a partial install is removed and the apply
# rerun after to restore the link.
if [ -f ~/.oh-my-zsh/oh-my-zsh.sh ]; then
  success "omz: already installed"
else
  info "omz: installing"
  rm -rf ~/.oh-my-zsh
  sh -c "$(curl -fsSL "$OMZ_INSTALL")" "" --unattended --keep-zshrc
  info "Reapplying to restore the Oh My Zsh theme link"
  just apply
fi

success "Done."
