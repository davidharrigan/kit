# Rex (a home-manager module, imported by home.nix): links init.lua into
# ~/.config/rex, then runs `rex skill setup`, which installs Rex's skill and
# SessionStart hook into Claude Code and Codex, and writes Rex's zsh completion
# to ~/.zsh/completions. The rex CLI ships inside Rex's
# server, which appears after Rex first launches; until then the step is
# skipped. darwin.nix installs the app.
{ config, lib, ... }:
let
  rex = "${config.home.homeDirectory}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex";
in
{
  config = {
    home.file.".config/rex/init.lua".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/rex/init.lua";

    home.activation.rex = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ -x "${rex}" ]; then
        run "${rex}" skill setup --autostart=false </dev/null || warnEcho "rex: skill setup failed"
        run sh -c 'mkdir -p "''${2%/*}" && "$1" completion zsh --autostart=false </dev/null >"$2"' \
          sh "${rex}" "$HOME/.zsh/completions/_rex" || warnEcho "rex: completion failed"
      fi
    '';
  };
}
