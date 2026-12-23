# Machine-wide macOS modules (nix-darwin), loaded on every Mac by flake.nix.
{
  imports = [
    ./system.nix
    ./homebrew.nix
    ./desktop.nix
    ./ssh.nix
    ./always-on.nix
    ./cleanup.nix
    ./daemons.nix
  ];
}
