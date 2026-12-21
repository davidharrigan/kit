# Claude Code (a nix-darwin module, used by flake.nix): installs the CLI
# and the desktop app, and loads home.nix, which holds its configuration.
{ config, lib, ... }:
{
  options.kit.claude.bypassPermissions = lib.mkEnableOption ''
    starting Claude Code in bypass-permissions mode, without the startup
    warning. Ask rules still prompt in that mode, so only the ones guarding
    destructive or exfiltrating commands are kept'';

  config = {
    homebrew.casks = [
      "claude-code@latest"
      "claude"
    ];

    home-manager.users.${config.system.primaryUser} = ./home.nix;
  };
}
