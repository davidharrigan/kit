# Runs scripts/clean.sh, which clears caches and unused Nix packages, once a
# month as the primary user (kit.cleanup.enable). `just clean` runs it by hand.
{ config, lib, ... }:
let
  home = config.users.users.${config.system.primaryUser}.home;
  log = "${home}/Library/Logs/kit-cleanup.log";
in
{
  options.kit.cleanup.enable = lib.mkEnableOption "clearing caches and unused Nix packages every month";

  config = lib.mkIf config.kit.cleanup.enable {
    launchd.user.agents.kit-cleanup.serviceConfig = {
      ProgramArguments = [
        "/bin/bash"
        "${../../scripts/clean.sh}"
      ];
      # Noon on the 1st, or at the next wake if the Mac was asleep.
      StartCalendarInterval = [
        {
          Day = 1;
          Hour = 12;
          Minute = 0;
        }
      ];
      ProcessType = "Background";
      StandardOutPath = log;
      StandardErrorPath = log;
    };
  };
}
