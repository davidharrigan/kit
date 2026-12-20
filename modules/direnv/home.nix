# direnv (a home-manager module, loaded by darwin.nix): loads nix-direnv, which
# caches each repo's flake dev shell and keeps it from being garbage-collected.
# direnv.toml hides the list of exported variables, which for a flake dev shell
# is every attribute of the shell derivation.
{ pkgs, ... }:
{
  xdg.configFile."direnv/direnvrc".text = ''
    source ${pkgs.nix-direnv}/share/nix-direnv/direnvrc
  '';
  xdg.configFile."direnv/direnv.toml".text = ''
    [global]
    hide_env_diff = true
  '';
}
