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

  pinned = lib.importJSON ./settings.pinned.json;
in
{
  options.kit.claude.bypassPermissions = lib.mkEnableOption ''
    starting Claude Code in bypass-permissions mode, without the startup
    warning. Ask rules still prompt in that mode, so only the ones guarding
    destructive or exfiltrating commands are kept'';

  config = {
    kit.pinned.claude = {
      path = "${config.home.homeDirectory}/.claude/settings.json";
      format = "json";
      settings = lib.mkMerge [
        pinned
        (lib.mkIf config.kit.claude.bypassPermissions {
          permissions.defaultMode = "bypassPermissions";
          permissions.ask = lib.mkForce (
            lib.subtractLists [
              "Bash(git push * main*)"
              "Bash(git push * master*)"
              "Bash(git reset:*)"
              "Bash(killall:*)"
            ] pinned.permissions.ask
          );
          skipDangerousModePermissionPrompt = true;
        })
      ];
    };

    home.file = lib.listToAttrs (
      map (e: lib.nameValuePair ".claude/${e}" { source = link e; }) entries
    );
  };
}
