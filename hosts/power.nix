# Host-specific settings: hostname, optional features, host-only apps.
{ lib, pkgs, ... }:
{
  networking.hostName = "power";

  kit.ssh.enable = true;
  kit.ssh.authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/z/gtwGhU9txZ4kH1ZeO1tKgr2W318RCuHGa0dIs3l davidharrigan@users.noreply.github.com" # chainsaw
  ];
  kit.alwaysOn.enable = true;

  kit.desktop.enable = true;

  home-manager.users.david.kit.claude.bypassPermissions = true;

  environment.systemPackages = [ pkgs.nodejs ];

  # Runs the agents' macOS VMs. softnet is Tart's dependency from the same
  # tap; listing it makes `brew bundle` trust it, which Homebrew requires for
  # every formula from a non-official tap.
  homebrew.brews = [
    "openai/tools/tart"
    "openai/tools/softnet"
  ];

  homebrew.casks = [
    "ollama-app"
    "rectangle"
  ];
}
