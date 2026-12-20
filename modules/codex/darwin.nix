# Codex (a nix-darwin module, used by flake.nix): installs the CLI and loads
# home.nix, which holds its configuration.
{ config, ... }:
{
  homebrew.casks = [ "codex" ];

  home-manager.users.${config.system.primaryUser} = ./home.nix;
}
