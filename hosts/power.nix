# Host-specific settings: hostname, optional features, host-only apps.
{ config, lib, pkgs, ... }:
{
  networking.hostName = "power";

  kit.ssh.enable = true;
  kit.ssh.authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/z/gtwGhU9txZ4kH1ZeO1tKgr2W318RCuHGa0dIs3l davidharrigan@users.noreply.github.com" # chainsaw
  ];
  kit.alwaysOn.enable = true;
  # On the tailnet from boot, before anyone logs in. Log in once with
  # `sudo tailscale up`.
  services.tailscale.enable = true;
  # power uses the router's DNS, which answers .lan names, instead of the
  # tailnet's: its split DNS sends .lan to 192.168.42.1, which power's network
  # can't reach. Each apply turns Tailscale DNS off again, after a login too.
  system.activationScripts.postActivation.text = ''
    ${lib.getExe' config.services.tailscale.package "tailscale"} set --accept-dns=false ||
      echo "tailscale: couldn't turn off Tailscale DNS; apply again after logging in" >&2
  '';
  kit.autoUpdate.enable = true;

  kit.desktop.enable = true;
  kit.rex.enable = true;
  kit.rex.startAtBoot = true;
  kit.omlx.enable = true;
  kit.omlx.metrics.enable = true;
  kit.tart.enable = true;
  # The agents' VM, Cirrus Labs' Ubuntu 24.04 image (ubuntu:24.04 on
  # 2026-12-20). The router gives this MAC address its reserved address on
  # the agents' network, which the VM joins through en0.
  kit.tart.vms.agent = {
    image = "ghcr.io/cirruslabs/ubuntu@sha256:75001c2e0ea63072289de58673c439d8d177f0b5404b1002f213b5286c703679";
    cpu = 4;
    memory = 8192;
    diskSize = 60;
    mac = "7a:70:00:00:00:10";
    network = "en0";
  };

  kit.claude.bypassPermissions = true;

  environment.systemPackages = [ pkgs.nodejs ];

  # power's lists are complete: each switch uninstalls any formula, cask or
  # tap they leave out.
  homebrew.onActivation.cleanup = "uninstall";

  homebrew.casks = [ ];
}
