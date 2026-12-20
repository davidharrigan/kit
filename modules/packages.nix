# Tools on every host: CLI tools from nixpkgs and Homebrew. GUI apps and fonts
# are in desktop.nix; host-only apps go in hosts/<name>.nix.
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

  # Formulae not packaged in nixpkgs.
  homebrew.brews = [
    "crit"
    "herdr"
    "hunk"
    "skillshare"
  ];

  # CLI tools only published as Homebrew casks.
  homebrew.casks = [
    "1password-cli"
    "claude-code@latest"
    "codex"
  ];
}
