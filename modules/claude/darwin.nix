# Claude Code (a nix-darwin module, used by flake.nix): installs the CLI on
# every host and the desktop app on hosts with a desktop. home.nix holds its
# configuration.
{ config, lib, ... }:
{
  homebrew.casks = [ "claude-code@latest" ] ++ lib.optional config.kit.desktop.enable "claude";
}
