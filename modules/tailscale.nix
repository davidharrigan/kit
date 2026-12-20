# Tailscale at boot (kit.tailscale.startAtBoot): the Tailscale app, which
# desktop.nix installs, starts its VPN on demand, at the first outgoing
# connection, and that connection fails while the VPN comes up. This job starts
# the VPN once the disk is unlocked, before anyone logs in, so the Mac is on
# the tailnet from boot and the first connection goes through.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
  log = "${home}/Library/Logs/tailscale-start.log";

  # The network may still be coming up, so it retries for five minutes.
  start = pkgs.writeShellApplication {
    name = "tailscale-start";
    text = ''
      for _ in $(seq 60); do
        if [[ $(/usr/sbin/scutil --nc status Tailscale | head -1) == Connected ]]; then
          echo "$(date): Tailscale connected"
          exit 0
        fi
        /usr/sbin/scutil --nc start Tailscale || true
        sleep 5
      done
      echo "$(date): Tailscale did not connect" >&2
      exit 1
    '';
  };
in
{
  options.kit.tailscale.startAtBoot = lib.mkEnableOption "starting the Tailscale app's VPN from boot";

  config = lib.mkIf config.kit.tailscale.startAtBoot {
    assertions = [
      {
        assertion = config.kit.desktop.enable;
        message = "kit.tailscale.startAtBoot needs kit.desktop.enable, which installs the Tailscale app.";
      }
    ];

    launchd.daemons.tailscale-start.serviceConfig = {
      ProgramArguments = [ (lib.getExe start) ];
      UserName = user;
      RunAtLoad = true;
      StandardOutPath = log;
      StandardErrorPath = log;
    };
  };
}
