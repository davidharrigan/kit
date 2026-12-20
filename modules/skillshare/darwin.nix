# Skillshare (a nix-darwin module, used by flake.nix): installs the CLI.
# home.nix holds its configuration.
{
  homebrew.brews = [ "skillshare" ];
}
