# Rex (a nix-darwin module, used by flake.nix): installs the app on hosts with
# a desktop. home.nix holds its config and installs its agent skill.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Rex isn't in nixpkgs or Homebrew. This pinned DMG seeds the first install;
  # Rex's own updater keeps it current after that.
  rexDmg = pkgs.fetchurl {
    url = "https://blob.superlogical.com/public/rex-app/preview-arm64/Rex-1.0.1-2338.dmg";
    hash = "sha256-YZwHnHDsXiC93ob6WMG1VJrEq/7vtb2li4mTHD5tWu0=";
  };
in
{
  config = lib.mkIf config.kit.desktop.enable {
    # Copy Rex into /Applications when it's missing, owned by the primary user so
    # its updater can replace it.
    system.activationScripts.postActivation.text = ''
      if [ ! -d /Applications/Rex.app ]; then
        echo "installing Rex..." >&2
        mnt=$(mktemp -d)
        /usr/sbin/diskutil image attach --mountOptions nobrowse --readOnly --mountPoint "$mnt" ${rexDmg} >/dev/null
        /usr/bin/ditto "$mnt/Rex.app" /Applications/Rex.app
        /usr/sbin/diskutil eject "$mnt" >/dev/null
        rmdir "$mnt"
        chown -R ${config.system.primaryUser}:admin /Applications/Rex.app
      fi
    '';
  };
}
