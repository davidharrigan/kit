# CLI tools from nixpkgs, on every host. Those from Homebrew are in
# darwin/homebrew.nix; host-only ones go in hosts/<name>.nix.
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
    eza
    fd
    ffmpeg
    fzf
    gcx
    gh
    go
    go-task
    golangci-lint
    helmfile
    himalaya
    hugo
    just
    k9s
    kubectx
    lazygit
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
    tmux
    tree-sitter
    typst
    yq-go
    zig
  ];
}
