# Services that run as the primary user from boot (kit.daemons.<name>). Each is
# the launchd daemon org.nixos.<name>, which starts again when it exits and logs
# to ~/Library/Logs/<name>.log. To restart one:
#   sudo launchctl kickstart -k system/org.nixos.<name>
{ config, lib, ... }:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
in
{
  options.kit.daemons = lib.mkOption {
    type = lib.types.attrsOf lib.types.lines;
    default = { };
    description = "Shell scripts, by service name, that each end by running a service in the foreground.";
  };

  config.launchd.daemons = lib.mapAttrs (name: script: {
    # nix-darwin waits for /nix/store to mount before it runs the script.
    inherit script;
    serviceConfig = {
      UserName = user;
      WorkingDirectory = home;
      # launchd starts with a bare environment.
      EnvironmentVariables = {
        HOME = home;
        USER = user;
        LOGNAME = user;
        SHELL = "/bin/zsh";
        LANG = "en_US.UTF-8";
        PATH = lib.concatStringsSep ":" [
          "${home}/.local/bin"
          "/etc/profiles/per-user/${user}/bin"
          "/run/current-system/sw/bin"
          "/opt/homebrew/bin"
          "/usr/bin"
          "/bin"
          "/usr/sbin"
          "/sbin"
        ];
      };
      RunAtLoad = true;
      KeepAlive = true;
      # Waits between restarts, so a service that can't start doesn't spin.
      ThrottleInterval = 30;
      # Without this launchd throttles the service's CPU while the Mac is busy.
      ProcessType = "Interactive";
      # Time to shut down cleanly before launchd kills the service.
      ExitTimeOut = 90;
      StandardOutPath = "${home}/Library/Logs/${name}.log";
      StandardErrorPath = "${home}/Library/Logs/${name}.log";
    };
  }) config.kit.daemons;
}
