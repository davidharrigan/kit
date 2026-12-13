# Host-specific settings: hostname, optional features, host-only apps.
{ pkgs, ... }:
{
  networking.hostName = "chainsaw";

  kit.ssh.enable = false;
  kit.alwaysOn.enable = false;

  # Started by AeroSpace's after-startup-command.
  environment.systemPackages = [ pkgs.jankyborders ];

  homebrew.casks = [
    "bartender"
    "nikitabobko/tap/aerospace"
    "qcad"
  ];
}
