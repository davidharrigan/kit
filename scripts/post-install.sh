#!/usr/bin/env bash

# Setup that needs GitHub SSH key, so it runs after `just credentials`: pulls the skills repo into
# skillshare's source and syncs it into ~/.claude and ~/.agents. Run as david. Safe to re-run; it
# skips what's already done.

set -euo pipefail

SKILLS_REPO="git@github.com:davidharrigan/skills"
SKILLS_DIR="$HOME/.config/skillshare/skills"

if [ -d "$SKILLS_DIR" ]; then
  echo "skillshare: $SKILLS_DIR already exists"
else
  skillshare init --remote "$SKILLS_REPO"
fi

skillshare sync --all
