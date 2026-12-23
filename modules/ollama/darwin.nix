# Ollama (a nix-darwin module, used by flake.nix): with kit.ollama.enable,
# installs Ollama.app and runs its `ollama serve` as the primary user from
# boot, before anyone logs in. The app's build carries the MLX runtime, which
# models such as qwen4 run on; nixpkgs' build has none. The app opens only
# once, for Gatekeeper's approval (see the daemon below), so its own server and
# updater stay off. Models live in that user's ~/.ollama. kit.ollama.host sets
# the address it listens on, for the server and the CLI alike.
{ config, lib, ... }:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
  log = "${home}/Library/Logs/ollama.log";
  # The cask also links this into /opt/homebrew/bin for the CLI.
  ollama = "/Applications/Ollama.app/Contents/Resources/ollama";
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
    # The app would update itself only while open, so the weekly
    # `brew bundle` upgrades it instead (greedy) when kit.autoUpdate is on.
    homebrew.casks = [
      {
        name = "ollama-app";
        greedy = true;
      }
    ];
    # The CLI connects to the same address.
    environment.variables = lib.mkIf (config.kit.ollama.host != null) {
      OLLAMA_HOST = config.kit.ollama.host;
    };

    # Gatekeeper must approve Ollama.app once before this daemon can start:
    # the cask installs it quarantined, and at boot no one is logged in to
    # answer the first-launch prompt, so the daemon fails with OS_REASON_EXEC.
    # After the first switch, open Ollama.app once from a desktop session
    # (Screen Sharing works), then quit it. Homebrew carries the approval over
    # to upgrades signed by the same developer.
    launchd.daemons.ollama = {
      serviceConfig = {
        ProgramArguments = [
          ollama
          "serve"
        ];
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
