# Apps and tools on every host: CLI tools from nixpkgs, fonts, and Homebrew
# formulae/casks. Host-only apps go in hosts/<name>.nix.
{ pkgs, ... }:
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
}
