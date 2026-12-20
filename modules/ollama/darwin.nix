# Ollama (a nix-darwin module, used by flake.nix): with kit.ollama.enable,
# installs the CLI and runs `ollama serve` as the primary user from boot,
# before anyone logs in. Models live in that user's ~/.ollama.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
  log = "${home}/Library/Logs/ollama.log";
in
{
  options.kit.ollama.enable = lib.mkEnableOption "the Ollama server running from boot";

  config = lib.mkIf config.kit.ollama.enable {
    environment.systemPackages = [ pkgs.ollama ];

    # `command` waits for /nix/store to mount before starting, which a boot
    # daemon needs.
    launchd.daemons.ollama = {
      command = "${lib.getExe pkgs.ollama} serve";
      serviceConfig = {
        UserName = user;
        EnvironmentVariables.HOME = home;
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = log;
        StandardErrorPath = log;
      };
    };
  };
}
