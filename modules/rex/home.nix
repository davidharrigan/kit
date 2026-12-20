# Rex (a home-manager module, imported by home.nix): with kit.rex.enable on the
# host, sets Rex's defaults, links init.lua into ~/.config/rex, then runs
# `rex skill setup`, which installs Rex's skill and SessionStart hook into
# Claude Code and Codex. The step is skipped when the rex CLI, which the
# rex-app cask links into Homebrew, is missing. darwin.nix installs the app.
{
  config,
  lib,
  osConfig,
  ...
}:
let
  rex = "/opt/homebrew/bin/rex";
in
{
  config = lib.mkIf osConfig.kit.rex.enable {
    targets.darwin.defaults = {
      "com.superlogical.rex"."Workspace.terminalFontName" = "Ioskeley Mono Term";
      "com.superlogical.rex"."Workspace.sidebarSwipe" = "off";
    };

    home.file.".config/rex/init.lua".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/rex/init.lua";

    home.activation.rex = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ -x "${rex}" ]; then
        run "${rex}" skill setup --autostart=false </dev/null || warnEcho "rex: skill setup failed"
      fi
    '';
  };
}
