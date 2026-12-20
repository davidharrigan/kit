# Ollama (a nix-darwin module, used by flake.nix): with kit.ollama.enable,
# installs the CLI and runs `ollama serve` from boot as a kit.services entry.
# Models live in the primary user's ~/.ollama.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  home = config.users.users.${config.system.primaryUser}.home;
in
{
  options.kit.ollama.enable = lib.mkEnableOption "the Ollama server running from boot";

  config = lib.mkIf config.kit.ollama.enable {
    environment.systemPackages = [ pkgs.ollama ];

    kit.services.ollama = {
      command = [
        (lib.getExe pkgs.ollama)
        "serve"
      ];
      log = "${home}/Library/Logs/ollama.log";
    };
  };
}
