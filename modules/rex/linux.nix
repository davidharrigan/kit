# Rex on Linux (a home-manager module, loaded by modules/tart/guest.nix): with
# kit.rex.enable installs Rex from its own flake and runs its server as a
# systemd user service. The server starts at boot when the account has lingering
# on, which tart-guest-setup does. A switch leaves a running server on its old
# version, because a restart ends every session: `systemctl --user restart rex`.
{
  inputs,
  config,
  lib,
  ...
}:
{
  imports = [ inputs.rex.homeManagerModules.default ];

  options.kit.rex.enable = lib.mkEnableOption "Rex and its server";

  config = lib.mkIf config.kit.rex.enable {
    services.rex.enable = true;
    # dots/ssh/config already sets TERM for every host.
    programs.rex.sshGuard = false;
    # Where Rex clients that connect over SSH look for rex when it isn't on PATH.
    home.file.".local/bin/rex".source = "${config.services.rex.package}/bin/rex";
  };
}
