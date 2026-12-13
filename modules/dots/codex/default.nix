# Codex (a home-manager module, imported by home.nix): links keybindings.json
# into ~/.codex and pins config.pinned.toml into ~/.codex/config.toml (see
# modules/pinned.nix). Keys not pinned (project trust, reasoning effort, for
# example) are left as Codex wrote them.
{ config, lib, ... }:
{
  config = {
    kit.pinned.codex = {
      path = "${config.home.homeDirectory}/.codex/config.toml";
      format = "toml";
      settings = lib.importTOML ./config.pinned.toml;
    };

    home.file.".codex/keybindings.json".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/dots/codex/keybindings.json";
  };
}
