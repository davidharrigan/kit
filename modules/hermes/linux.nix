# Hermes Agent on Linux (a home-manager module, loaded by
# modules/tart/guest.nix): with kit.hermes.enable installs the hermes CLI from
# the hermes-agent flake input and runs its gateway as a systemd user service.
# Hermes owns its settings in ~/.hermes: set them with `hermes setup` or its
# dashboard. The service starts at boot when the account has lingering on,
# which tart-guest-setup does.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  hermes = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  options.kit.hermes.enable = lib.mkEnableOption "Hermes Agent and its gateway";

  config = lib.mkIf config.kit.hermes.enable {
    home.packages = [ hermes ];

    # Hermes treats units named hermes-gateway*, hermes-serve*,
    # hermes-dashboard* and hermes.service as its own and rewrites them. Under
    # another name it hands `hermes gateway restart` back to systemd.
    systemd.user.services.kit-hermes = {
      Unit.Description = "Hermes Agent gateway";
      Service = {
        # --external-supervisor: an in-chat restart or update exits, and
        # systemd starts the gateway again.
        ExecStart = "${hermes}/bin/hermes gateway run --replace --external-supervisor";
        Restart = "always";
        RestartSec = 5;
        # The tools the agent runs come from the profile and the distribution.
        Environment = "PATH=${config.home.profileDirectory}/bin:/nix/var/nix/profiles/default/bin:/usr/local/bin:/usr/bin:/bin";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
