# Rex (a nix-darwin module, used by flake.nix): installs the app on hosts with
# a desktop, and with kit.rex.server.enable runs the primary user's Rex server
# from boot, before anyone logs in. home.nix holds its config and installs its
# agent skill.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Rex isn't in nixpkgs or Homebrew. This pinned DMG seeds the first install;
  # Rex's own updater keeps it current after that.
  rexDmg = pkgs.fetchurl {
    url = "https://blob.superlogical.com/public/rex-app/preview-arm64/Rex-1.0.1-2338.dmg";
    hash = "sha256-YZwHnHDsXiC93ob6WMG1VJrEq/7vtb2li4mTHD5tWu0=";
  };
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
  rexServer = "${home}/Library/Application Support/com.superlogical.rex/RexServer";
  rex = "${rexServer}/Versions/Current/Rex Server.app/Contents/MacOS/rex";
  rexSocket = "unix://${lib.replaceStrings [ " " ] [ "%20" ] home}/Library/Application%20Support/rex/server.sock";
  rexLog = "${home}/Library/Application Support/rex/server.log";
in
{
  options.kit.rex.server.enable = lib.mkEnableOption "running the Rex server from boot";

  config = lib.mkIf config.kit.desktop.enable {
    # `rex server start` needs a logged-in desktop, so this runs the server
    # itself, with the arguments and environment Rex's own launchd job uses.
    launchd.daemons.rex-server = lib.mkIf config.kit.rex.server.enable {
      serviceConfig = {
        UserName = user;
        ProgramArguments = [
          rex
          "server"
          "run"
          "--listen"
          rexSocket
          "--websocket-origin-pattern"
          "https://rex.superlogical.com"
          "--log-max-size"
          "50MiB"
          "--max-sessions"
          "64"
          "--max-blocks"
          "1024"
          "--max-windows"
          "64"
          "--max-panes"
          "64"
          "--log-format"
          "text"
        ];
        WorkingDirectory = "${rexServer}/CLI";
        EnvironmentVariables = {
          HOME = home;
          USER = user;
          LOGNAME = user;
          SHELL = "/bin/zsh";
          PATH = "/usr/bin:/bin:/usr/sbin:/sbin";
          REX_SERVER = rexSocket;
          REX_SERVER_LOG_PATH = rexLog;
        };
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = rexLog;
        StandardErrorPath = rexLog;
      };
    };

    # Copy Rex into /Applications when it's missing, owned by the primary user so
    # its updater can replace it.
    system.activationScripts.postActivation.text = ''
      if [ ! -d /Applications/Rex.app ]; then
        echo "installing Rex..." >&2
        mnt=$(mktemp -d)
        /usr/sbin/diskutil image attach --mountOptions nobrowse --readOnly --mountPoint "$mnt" ${rexDmg} >/dev/null
        /usr/bin/ditto "$mnt/Rex.app" /Applications/Rex.app
        /usr/sbin/diskutil eject "$mnt" >/dev/null
        rmdir "$mnt"
        chown -R ${user}:admin /Applications/Rex.app
      fi
    '';
  };
}
