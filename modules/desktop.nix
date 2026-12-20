# GUI apps and fonts, for hosts with a desktop (kit.desktop.enable).
{
  config,
  lib,
  pkgs,
  ...
}:
let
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
  options.kit.desktop.enable = lib.mkEnableOption "GUI apps and fonts";

  config = lib.mkIf config.kit.desktop.enable {
    # Started by AeroSpace's after-startup-command.
    environment.systemPackages = [ pkgs.jankyborders ];

    # Installed into /Library/Fonts/Nix Fonts.
    fonts.packages = with pkgs; [
      nerd-fonts.agave
      nerd-fonts.anonymice
      nerd-fonts.arimo
      nerd-fonts.cousine
      nerd-fonts.envy-code-r
      nerd-fonts.fira-mono
      nerd-fonts.im-writing
      nerd-fonts.inconsolata
      nerd-fonts.sauce-code-pro
      ibm-plex
      monaspace
      roboto
      open-sans
      source-sans
      ioskeleyMonoTerm
    ];

    # GUI apps.
    homebrew.casks = [
      "1password"
      "nikitabobko/tap/aerospace"
      "antigravity"
      "autodesk-fusion"
      "bambu-studio"
      "blender"
      "chatgpt"
      "docker-desktop"
      "firefox"
      "ghostty"
      "google-chrome"
      "herdr-app"
      "obsidian"
      "tailscale-app"
      "visual-studio-code"
      # Not in nixpkgs; other fonts are in fonts.packages above.
      "font-ioskeley-mono"
    ];
  };
}
