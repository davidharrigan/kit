# Host-specific settings: hostname, optional features, host-only apps.
{ lib, pkgs, ... }:
{
  networking.hostName = "power";

  kit.ssh.enable = true;
  kit.ssh.authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/z/gtwGhU9txZ4kH1ZeO1tKgr2W318RCuHGa0dIs3l davidharrigan@users.noreply.github.com" # chainsaw
  ];
  kit.alwaysOn.enable = true;
  kit.autoUpdate.enable = true;

  kit.desktop.enable = true;
  kit.rex.enable = true;
  kit.rex.startAtBoot = true;
  kit.ollama.enable = true;
  kit.tart.enable = true;

  kit.claude.bypassPermissions = true;

  environment.systemPackages = [ pkgs.nodejs ];

  # power's lists are complete: each switch uninstalls any formula, cask or
  # tap they leave out.
  homebrew.onActivation.cleanup = "uninstall";

  homebrew.casks = [ ];
}
