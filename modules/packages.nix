# Apps and tools on every host: CLI tools from nixpkgs, fonts, and Homebrew
# formulae/casks, plus a first-install bootstrap for Rex. Host-only apps go in hosts/<name>.nix.
{ config, pkgs, ... }:
let
  # Rex isn't in nixpkgs or Homebrew. This pinned DMG seeds the first install;
  # Rex's own updater keeps it current after that.
  rexDmg = pkgs.fetchurl {
    url = "https://blob.superlogical.com/public/rex-app/preview-arm64/Rex-1.0.1-2338.dmg";
    hash = "sha256-YZwHnHDsXiC93ob6WMG1VJrEq/7vtb2li4mTHD5tWu0=";
  };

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
  # CLI tools, for every user.
  environment.systemPackages = with pkgs; [
    age
    ast-grep
    bat
    cargo
    clippy
    d2
    direnv
    eza
    fd
    ffmpeg
    fzf
    gcx
    gh
    go-task
    golangci-lint
    helmfile
    himalaya
    hugo
    # Started by AeroSpace's after-startup-command.
    jankyborders
    just
    k9s
    kubectx
    lazygit
    lima
    neovim
    pipx
    pnpm
    poppler-utils
    pre-commit
    qemu
    rclone
    ripgrep
    rust-analyzer
    rustc
    rustfmt
    sops
    tilt
    tree-sitter
    typst
    yq-go
    zig
  ];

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

  # Formulae not packaged in nixpkgs.
  homebrew.brews = [
    "crit"
    "herdr"
    "skillshare"
  ];

  # GUI apps.
  homebrew.casks = [
    "1password"
    "1password-cli"
    "nikitabobko/tap/aerospace"
    "antigravity"
    "autodesk-fusion"
    "bambu-studio"
    "blender"
    "chatgpt"
    "claude"
    "claude-code@latest"
    "codex"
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
      chown -R ${config.system.primaryUser}:admin /Applications/Rex.app
    fi
  '';
}
