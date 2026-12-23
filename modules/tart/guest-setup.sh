# Sets up a running Linux Tart guest from the host, over Tart's guest agent:
# names the guest after the VM, limits SSH to keys, installs Nix, clones kit and
# applies homeConfigurations.<vm> (guest.nix with hosts/<vm>.nix). The keys are
# the host user's own and the ones kit lets into the host.
# Safe to re-run: each step skips what's done.
#
#   tart-guest-setup <vm> [kit-ref]   kit-ref defaults to main

vm=${1:?usage: tart-guest-setup <vm> [kit-ref]}
ref=${2:-main}
tart=/opt/homebrew/bin/tart

if ! "$tart" exec "$vm" true 2>/dev/null; then
  echo "$vm isn't running, or its guest agent isn't up yet" >&2
  exit 1
fi

keys=$(cat "$HOME/.ssh/id_ed25519.pub" "/etc/ssh/nix_authorized_keys.d/$USER" 2>/dev/null || true)
if [ -z "$keys" ]; then
  echo "no public keys found for $USER; refusing to turn off password login" >&2
  exit 1
fi

"$tart" exec -i "$vm" /bin/bash -s -- "$vm" "$ref" "$keys" <<'GUEST'
set -euo pipefail
name=$1
ref=$2
keys=$3
cd "$HOME"

# The image calls every guest ubuntu.
if [ "$(hostname)" != "$name" ]; then
  sudo hostnamectl set-hostname "$name"
fi

# SSH by key only: the image ships admin with the password admin. This comes
# before anything that downloads, so a failed setup doesn't leave it open.
install -d -m 700 .ssh
printf '%s\n' "$keys" >.ssh/authorized_keys
chmod 600 .ssh/authorized_keys
printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' |
  sudo tee /etc/ssh/sshd_config.d/10-keys-only.conf >/dev/null
sudo passwd -q -l admin
sudo systemctl reload ssh

if [ ! -d /nix ]; then
  curl -sSfL https://artifacts.nixos.org/nix-installer | sh -s -- install --enable-flakes --no-confirm
fi
# shellcheck disable=SC1091
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
# Also covers a Nix installed without flakes, and the nix calls home-manager
# makes itself.
export NIX_CONFIG="experimental-features = nix-command flakes"

if [ ! -d src/kit ]; then
  git clone --branch "$ref" https://github.com/davidharrigan/kit.git src/kit
else
  git -C src/kit fetch -q origin
  git -C src/kit checkout -q "$ref"
  git -C src/kit merge -q --ff-only "origin/$ref"
fi

# Runs admin's systemd user services from boot. Before the switch, which starts
# them only if the user's systemd is up.
sudo loginctl enable-linger "$(id -un)"
# The home-manager version flake.lock pins.
nix run --inputs-from "$HOME/src/kit" home-manager -- \
  switch -b before-hm --flake "$HOME/src/kit#$name"
GUEST
echo "$vm is set up"
