# direnv (a nix-darwin module, used by flake.nix): installs direnv and loads
# home.nix, which holds its configuration. dots/zshrc installs the shell hook.
{ config, pkgs, ... }:
{
  environment.systemPackages = [ pkgs.direnv ];

  home-manager.users.${config.system.primaryUser} = ./home.nix;
}
