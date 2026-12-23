# Rex (a nix-darwin module, used by flake.nix): with kit.rex.enable installs the
# app, and with kit.rex.startAtBoot runs the primary user's Rex server from boot,
# before anyone logs in. home.nix holds its config and installs its agent skill.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
  # The cask links this to the rex CLI inside Rex.app.
  rex = "/opt/homebrew/bin/rex";
  rexSocket = "unix://${home}/Library/Application Support/rex/server.sock";
  rexLog = "${home}/Library/Application Support/rex/server.log";

  # Ioskeley Mono Term isn't in nixpkgs or Homebrew; this installs the
  # unhinted Normal and SemiCondensed widths from the upstream release.
  ioskeleyMonoTerm = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "ioskeley-mono-term";
    version = "2.2.0";
    src = pkgs.fetchzip {
      url = "https://github.com/ahatem/IoskeleyMono/releases/download/v${version}/IoskeleyMono-Term.zip";
      hash = "sha256-YBEV7pIOzc0zbmjnAEL0EXJ1/X0J/BOBsIyP3lP484A=";
      stripRoot = false;
    };
    installPhase = ''
      install -Dm644 -t $out/share/fonts/truetype */Unhinted/*.ttf
    '';
  };
in
{
  options.kit.rex = {
    enable = lib.mkEnableOption "Rex";
    startAtBoot = lib.mkEnableOption "running the Rex server from boot";
  };

  config = lib.mkIf config.kit.rex.enable {
    # The terminal font home.nix sets.
    fonts.packages = [ ioskeleyMonoTerm ];

    # launchd needs the server in the foreground, so this runs `rex server run`
    # with the arguments and environment Rex's own launchd job uses.
    # Gatekeeper must approve Rex.app once before this job can start: the cask
    # installs it quarantined, and at boot no one is logged in to answer the
    # first-launch prompt, so the job fails with OS_REASON_EXEC. After the
    # first switch, open Rex.app once from a desktop session (Screen Sharing
    # works).
    launchd.daemons.rex-server = lib.mkIf config.kit.rex.startAtBoot {
      serviceConfig = {
        UserName = user;
        ProgramArguments = [
          rex
          "server"
          "run"
          "--listen"
          rexSocket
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
        WorkingDirectory = home;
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

    home-manager.users.${user} = ./home.nix;

    # The cask auto-updates, so Rex's own updater keeps it current.
    homebrew.casks = [ "rex-app" ];
  };
}
