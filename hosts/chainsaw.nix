# Host-specific settings: hostname, optional features, host-only apps.
{ ... }:
{
  networking.hostName = "chainsaw";

  kit.ssh.enable = false;
  kit.alwaysOn.enable = false;
  kit.cleanup.enable = true;
  kit.desktop.enable = true;
  kit.rex.enable = true;

  homebrew.casks = [
    "bartender"
    "qcad"
    "autodesk-fusion"
    "bambu-studio"
    "blender"
  ];
}
