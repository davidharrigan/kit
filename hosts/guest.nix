# Settings inside the Linux VM on chainsaw (a home-manager module, on top of
# modules/tart/guest.nix). Its CPU, memory and image are in chainsaw.nix.
{
  # A systemd user service that starts at boot. A switch leaves a running
  # server on its old version, because a restart ends every session:
  # `systemctl --user restart rex`.
  services.rex.enable = true;
}
