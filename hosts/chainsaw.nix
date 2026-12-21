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
  # A Linux VM with guest.nix's setup, Cirrus Labs' Ubuntu 24.04 image
  # (ubuntu:24.04 on 2026-12-20). `ssh guest` reaches it (dots/ssh/config).
  kit.tart.vms.guest = {
    image = "ghcr.io/cirruslabs/ubuntu@sha256:75001c2e0ea63072289de58673c439d8d177f0b5404b1002f213b5286c703679";
    cpu = 4;
    memory = 8192;
    diskSize = 60;
  };

  homebrew.casks = [
    "bartender"
    "qcad"
    "autodesk-fusion"
    "bambu-studio"
    "blender"
  ];
}
