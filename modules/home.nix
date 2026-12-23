# Dotfiles (a home-manager module, used by darwin/system.nix): links everything in
# dots/ into $HOME. Top-level names gain a leading dot: dots/zshrc is ~/.zshrc.
{ config, lib, ... }:
let
  dots = ../dots;

  # Linked as whole directories: new files show up without a switch. Everything
  # else is linked file by file, so real directories such as ~/.ssh, ~/.claude
  # and ~/.config keep their local contents.
  wholeDirs = [
    "env"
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
        if type == "directory" && !(lib.elem rel wholeDirs) then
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
  ];

  config = {
    home.file = lib.listToAttrs (
      map (rel: lib.nameValuePair ".${rel}" { source = link rel; }) (walk "")
    );

    home.stateVersion = "26.05";
  };
}
