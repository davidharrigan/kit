# Rex (a home-manager module, imported by home.nix): links init.lua into
# ~/.config/rex, then runs `rex skill setup`, which installs Rex's skill and
# SessionStart hook into Claude Code and Codex. The rex CLI ships inside Rex's
# server, which appears after Rex first launches; until then the step is
# skipped. The app itself is installed by desktop.nix.
{ config, lib, ... }:
let
  rex = "${config.home.homeDirectory}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex";
in
{
  config = {
    home.file.".config/rex/init.lua".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/rex/init.lua";

    home.activation.rexSkill = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ -x "${rex}" ]; then
        run "${rex}" skill setup --autostart=false </dev/null || warnEcho "rex: skill setup failed"
      fi
    '';
  };
}
