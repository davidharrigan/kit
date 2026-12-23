# Hermes Agent (a nix-darwin module, used by flake.nix): with kit.hermes.enable
# runs its gateway, which serves the web UI on port 9120, from boot. Hermes's own
# installer provides the hermes command and updates it (docs/post-install.md).
# Its settings are in ~/.hermes: set them with `hermes setup` or the web UI. kit
# sets one of them, webapp.enabled, which is off by default.
#
# Hermes exits when its config can't start the gateway, such as a web UI on a
# non-local address without a sign-in method. The reason is in
# ~/Library/Logs/hermes.log; launchd tries again every 30 seconds.
{ config, lib, ... }:
{
  options.kit.hermes.enable = lib.mkEnableOption "the Hermes Agent gateway";

  config = lib.mkIf config.kit.hermes.enable {
    # .zshenv exports the agents' 1Password token (hosts/power.nix).
    # --external-supervisor: an in-chat restart or update exits, and launchd
    # starts the gateway again.
    kit.daemons.hermes = ''
      if [ -r "$HOME/.zshenv" ]; then . "$HOME/.zshenv"; fi
      hermes="$HOME/.local/bin/hermes"
      "$hermes" config set webapp.enabled true </dev/null ||
        echo "hermes: setting webapp.enabled failed" >&2
      exec "$hermes" gateway run --replace --external-supervisor
    '';
  };
}
