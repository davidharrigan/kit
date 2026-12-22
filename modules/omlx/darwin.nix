# oMLX (a nix-darwin module, used by flake.nix): with kit.omlx.enable, installs
# the omlx CLI and runs `omlx serve` as the primary user from boot, before
# anyone logs in. It also installs Splash, the engine oMLX runs GGUF models
# on. The server listens on port 8000 on every address, with the web UI at
# /admin. Clients and the web UI need the API key in ~/.omlx/api-key, which
# the first start generates. Models, settings, the SSD cache and the full log
# (logs/server.log) also live in that user's ~/.omlx.
#
# `omlx start`, `stop` and `restart` control only the menu bar app. For this
# server use launchctl:
#   sudo launchctl kickstart -k system/org.nixos.omlx     restart
#   sudo launchctl bootout system/org.nixos.omlx          stop until next boot
#
# With kit.omlx.metrics.enable, a second daemon (metrics.py) sends oMLX's usage
# and live activity to an OpenTelemetry collector every minute. The collector's
# address and token are in ~/.config/otel/env (docs/post-install.md).
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;
  log = "${home}/Library/Logs/omlx.log";
  metricsLog = "${home}/Library/Logs/omlx-metrics.log";
  metricsPython = pkgs.python3.withPackages (p: [
    p.opentelemetry-sdk
    p.opentelemetry-exporter-otlp-proto-http
  ]);

  # The app from the upstream release, which carries its own Python and the
  # prebuilt Metal kernels; the Homebrew formula needs Xcode to build those.
  # Nix downloads it without a quarantine flag, so Gatekeeper asks nothing.
  # To upgrade, change version and hash.
  omlx = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "omlx";
    version = "0.8.7";
    src = pkgs.fetchurl {
      url = "https://github.com/jundot/omlx/releases/download/v${version}/oMLX-${version}-macos26-27.dmg";
      hash = "sha256-Yc88D86vSd2eDCErAe7CIiljeaky9/gBSg+W1/o9YTE=";
    };
    nativeBuildInputs = [ pkgs._7zz ];
    # undmg can't read APFS images. -snld20 lets 7zz create a relative symlink
    # inside the app that it takes for unsafe; -sns- skips extended attributes,
    # which it would write as extra files.
    unpackCmd = "7zz x -snld20 -sns- $curSrc";
    sourceRoot = ".";
    # Stripping would break the bundle's code signatures.
    dontFixup = true;
    # Outside $out/Applications, so the menu bar app, which starts a server of
    # its own, stays out of /Applications/Nix Apps.
    installPhase = ''
      mkdir -p $out/libexec $out/bin
      cp -R oMLX.app $out/libexec/
      ln -s $out/libexec/oMLX.app/Contents/MacOS/omlx-cli $out/bin/omlx
    '';
    meta.mainProgram = "omlx";
  };
in
{
  options.kit.omlx = {
    enable = lib.mkEnableOption "the oMLX server running from boot";
    metrics.enable = lib.mkEnableOption "sending oMLX's metrics to an OpenTelemetry collector";
  };

  config = lib.mkIf config.kit.omlx.enable {
    environment.systemPackages = [ omlx ];

    # oMLX finds Splash in /opt/homebrew/bin. The tap's version arrives with
    # `just update`.
    nix-homebrew.taps."incoai/homebrew-tap" = inputs.homebrew-incoai;
    homebrew.brews = [ "incoai/tap/splash" ];

    launchd.daemons.omlx = {
      # nix-darwin waits for /nix/store to mount before it runs the script.
      script = ''
        key="$HOME/.omlx/api-key"
        if [ ! -s "$key" ]; then
          (umask 077 && /bin/mkdir -p "$HOME/.omlx" && /usr/bin/openssl rand -hex 32 >"$key") || exit 1
        fi
        OMLX_API_KEY="$(<"$key")"
        export OMLX_API_KEY
        exec ${lib.getExe omlx} serve
      '';
      serviceConfig = {
        UserName = user;
        EnvironmentVariables = {
          HOME = home;
          # oMLX refuses to listen beyond loopback without an API key.
          OMLX_HOST = "0.0.0.0";
          # Lets the web UI restart the server: it exits and launchd starts it.
          OMLX_SUPERVISED = "launchd";
        };
        RunAtLoad = true;
        KeepAlive = true;
        # Without this launchd throttles the server's CPU while the Mac is busy.
        ProcessType = "Interactive";
        # On SIGTERM oMLX gives requests 5 seconds to finish, then takes up to
        # 120 to flush its cache and free its GPU memory. launchd's default
        # kills it after 5, which can leave that memory wired until a reboot.
        ExitTimeOut = 130;
        StandardOutPath = log;
        StandardErrorPath = log;
      };
    };

    launchd.daemons.omlx-metrics = lib.mkIf config.kit.omlx.metrics.enable {
      script = ''
        env="$HOME/.config/otel/env"
        key="$HOME/.omlx/api-key"
        for file in "$env" "$key"; do
          if [ ! -s "$file" ]; then
            echo "omlx-metrics: $file is missing or empty" >&2
            exit 1
          fi
        done
        set -a
        . "$env"
        OMLX_API_KEY="$(<"$key")"
        set +a
        exec ${metricsPython}/bin/python3 ${./metrics.py}
      '';
      serviceConfig = {
        UserName = user;
        EnvironmentVariables.HOME = home;
        RunAtLoad = true;
        KeepAlive = true;
        # Wait a minute before trying again while a file above is missing.
        ThrottleInterval = 60;
        ProcessType = "Background";
        StandardOutPath = metricsLog;
        StandardErrorPath = metricsLog;
      };
    };
  };
}
