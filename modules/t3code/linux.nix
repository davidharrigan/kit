# T3 Code's server on Linux (a home-manager module, loaded by
# modules/tart/guest.nix): with kit.t3code.enable installs T3 Code's own
# background service once, at the first switch. From then on T3 Code owns it and
# updates it: the desktop app offers "Update server", or run `t3 update` in the
# guest. The service listens on localhost. The desktop app reaches it over SSH:
# its SSH environments find the running server through ~/.t3, pair with it and
# forward its port. The service starts at boot when the account has lingering
# on, which tart-guest-setup does.
{ config, lib, ... }:
let
  t3 = "${config.home.homeDirectory}/.local/bin/t3";
  unit = "${config.xdg.configHome}/systemd/user/t3code.service";
in
{
  options.kit.t3code.enable = lib.mkEnableOption "the T3 Code server";

  config = lib.mkIf config.kit.t3code.enable {
    # T3 Code writes t3code.service itself and rewrites it on each update, and
    # sets no PATH. The agents it starts (claude, codex) and their tools come
    # from the profile and the distribution.
    xdg.configFile."systemd/user/t3code.service.d/path.conf".text = ''
      [Service]
      Environment=PATH=${config.home.profileDirectory}/bin:/nix/var/nix/profiles/default/bin:/usr/local/bin:/usr/bin:/bin
    '';

    # After the PATH drop-in is linked, and before home-manager reloads systemd.
    # Skipped once the unit exists, or while the user's systemd isn't up or the
    # account doesn't linger; the next switch tries again. A failure warns
    # without failing the switch.
    home.activation.t3code = lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "linkGeneration" ] ''
      t3Env=(/usr/bin/env "XDG_RUNTIME_DIR=/run/user/$(id -u)" "PATH=/usr/bin:/bin:$PATH")
      if [ ! -e "${unit}" ] &&
        "''${t3Env[@]}" systemctl --user show-environment >/dev/null 2>&1 &&
        [ "$(/usr/bin/loginctl show-user "$(id -un)" --property=Linger --value 2>/dev/null)" = yes ]; then
        if [ ! -x "${t3}" ]; then
          run "''${t3Env[@]}" sh -c 'curl -fsSL https://t3.codes/install.sh | sh' ||
            warnEcho "t3code: install failed"
        fi
        if [ -x "${t3}" ]; then
          run "''${t3Env[@]}" "${t3}" service install || warnEcho "t3code: service install failed"
        fi
      fi
      unset t3Env
    '';
  };
}
