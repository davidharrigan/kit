# direnv (a home-manager module, imported by home.nix): loads nix-direnv, which
# caches each repo's flake dev shell and keeps it from being garbage-collected.
# direnv itself is in packages.nix; dots/zshrc installs the shell hook.
{ pkgs, ... }:
{
  xdg.configFile."direnv/direnvrc".text = ''
    source ${pkgs.nix-direnv}/share/nix-direnv/direnvrc
  '';
}
