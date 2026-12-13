# Host-specific settings: hostname, optional features, host-only apps.
{ ... }:
{
  networking.hostName = "chainsaw";

  kit.ssh.enable = false;
  kit.alwaysOn.enable = false;

  homebrew.casks = [
    "bartender"
    "qcad"
  ];
}
