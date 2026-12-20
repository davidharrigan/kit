# Ollama (a nix-darwin module, used by flake.nix): with kit.ollama.enable,
# installs the CLI and runs `ollama serve` as the primary user from boot,
# before anyone logs in. Models live in that user's ~/.ollama. kit.ollama.host
# sets the address it listens on, for the server and the CLI alike.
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
  options.kit.ollama = {
    enable = lib.mkEnableOption "the Ollama server running from boot";
    host = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.168.20.10:11434";
      description = "Address and port the server listens on (OLLAMA_HOST). null keeps Ollama's 127.0.0.1:11434. Ollama has no authentication: whoever reaches this address can use, pull and delete models.";
    };
  };

  config = lib.mkIf config.kit.ollama.enable {
    environment.systemPackages = [ pkgs.ollama ];
    # The CLI connects to the same address.
    environment.variables = lib.mkIf (config.kit.ollama.host != null) {
      OLLAMA_HOST = config.kit.ollama.host;
    };

    # `command` waits for /nix/store to mount before starting, which a boot
    # daemon needs.
    launchd.daemons.ollama = {
      command = "${lib.getExe pkgs.ollama} serve";
      serviceConfig = {
        UserName = user;
        EnvironmentVariables = {
          HOME = home;
        }
        // lib.optionalAttrs (config.kit.ollama.host != null) { OLLAMA_HOST = config.kit.ollama.host; };
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = log;
        StandardErrorPath = log;
      };
    };
  };
}
