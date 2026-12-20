# Dotfiles (a home-manager module, used by system.nix): links everything in
# dots/ into $HOME, plus each tool's home.nix under modules/<tool>/. Top-level names gain a leading dot: dots/zshrc is ~/.zshrc.
{ config, lib, ... }:
let
  dots = ../dots;

  # Not linked into $HOME.
  skip = [
    "homebrew"
  ];

  # Linked as whole directories: new files show up without a switch. Everything
  # else is linked file by file, so real directories such as ~/.ssh, ~/.claude
  # and ~/.config keep their local contents.
  wholeDirs = [
    "env"
    "completion"
    "config/nvim"
  ];

  # Links point at the checkout in ~/src/kit, so edits apply without a
  # rebuild.
  link = rel: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/dots/${rel}";

  # Paths under dots/ to link. The flake only sees git-tracked files.
  walk =
    dir:
    lib.concatLists (
      lib.mapAttrsToList (
        name: type:
        let
          rel = if dir == "" then name else "${dir}/${name}";
        in
        if lib.elem rel skip then
          [ ]
        else if type == "directory" && !(lib.elem rel wholeDirs) then
          walk rel
        else
          [ rel ]
      ) (builtins.readDir (if dir == "" then dots else dots + "/${dir}"))
    );
in
{
  imports = [
    ./pinned.nix
    ./agents.nix
    ./claude/home.nix
    ./codex/home.nix
    ./direnv/home.nix
    ./rex/home.nix
  ];

  config = {
    home.file = lib.listToAttrs (
      map (rel: lib.nameValuePair ".${rel}" { source = link rel; }) (walk "")
    );

    # Installs the plugins listed in dots/config/herdr/plugins.list when
    # missing. Herdr comes from Homebrew; a failed install doesn't fail the
    # switch.
    home.activation.herdrPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      herdr=/opt/homebrew/bin/herdr
      if [ -x "$herdr" ]; then
        installed="$("$herdr" plugin list 2>/dev/null || true)"
        while read -r plugin ref; do
          case "$plugin" in ""|"#"*) continue ;; esac
          if ! printf '%s\n' "$installed" | grep -qiF "github:$plugin@"; then
            run "$herdr" plugin install --yes ''${ref:+--ref "$ref"} "$plugin" \
              || echo "herdr plugin $plugin failed to install" >&2
          fi
        done < ${dots}/config/herdr/plugins.list
      fi
    '';

    home.stateVersion = "26.05";
  };
}
