# Boot services (a nix-darwin module, used by flake.nix): each kit.services
# entry becomes a launchd daemon that runs as the primary user from boot,
# before anyone logs in, and is restarted whenever it exits.
{ config, lib, ... }:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
in
{
  options.kit.services = lib.mkOption {
    default = { };
    description = "Programs launchd runs as the primary user from boot.";
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          command = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            description = "The program and its arguments; it must stay in the foreground.";
          };
          log = lib.mkOption {
            type = lib.types.str;
            description = "File that receives the program's stdout and stderr.";
          };
          environment = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "Variables added to HOME, USER and LOGNAME.";
          };
        };
      }
    );
  };

  config.launchd.daemons = lib.mapAttrs (_: service: {
    # `command` waits for /nix/store to mount before starting, which a boot
    # daemon needs.
    command = lib.escapeShellArgs service.command;
    serviceConfig = {
      UserName = user;
      WorkingDirectory = home;
      EnvironmentVariables = {
        HOME = home;
        USER = user;
        LOGNAME = user;
      }
      // service.environment;
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = service.log;
      StandardErrorPath = service.log;
    };
  }) config.kit.services;
}
