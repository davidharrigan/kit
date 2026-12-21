# Host-specific settings: hostname, optional features, host-only apps.
{ ... }:
{
  networking.hostName = "chainsaw";

  kit.ssh.enable = false;
  kit.alwaysOn.enable = false;
  kit.cleanup.enable = true;
  kit.desktop.enable = true;
  kit.rex.enable = true;
  kit.tart.enable = true;
  # A Linux VM, Cirrus Labs' Ubuntu 24.04 image (ubuntu:24.04 on 2026-12-20).
  # guest.nix has the settings inside it. `ssh guest` reaches it (dots/ssh/config).
  kit.tart.vms.guest = {
    image = "ghcr.io/cirruslabs/ubuntu@sha256:75001c2e0ea63072289de58673c439d8d177f0b5404b1002f213b5286c703679";
    cpu = 4;
    memory = 4096;
    # Started by hand: `tart-guest start`, and `tart-guest stop`.
    autostart = false;
  };

  homebrew.casks = [
    "bartender"
    "qcad"
    "autodesk-fusion"
    "bambu-studio"
    "blender"
    # Client for the T3 Code server in power's agents' VM (modules/t3code).
    "t3-code"
  ];
}
