# Claude Code (a home-manager module, imported by home.nix): links the files
# here into ~/.claude and pins settings.pinned.json into
# ~/.claude/settings.json (see modules/pinned.nix). Keys not pinned (effort
# level, for one) are left as Claude Code wrote them. Skillshare owns
# CLAUDE.md, skills/ and agents/ (see docs/post-install.md).
{ config, lib, ... }:
let
  # Linked into ~/.claude.
  entries = [
    "cmdhook.toml"
    "statusline-command.sh"
    "commands"
    "hooks"
  ];

  link = rel: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/dots/claude/${rel}";
in
{
  config = {
    kit.pinned.claude = {
      path = "${config.home.homeDirectory}/.claude/settings.json";
      format = "json";
      settings = lib.importJSON ./settings.pinned.json;
    };

    home.file = lib.listToAttrs (
      map (e: lib.nameValuePair ".claude/${e}" { source = link e; }) entries
    );
  };
}
