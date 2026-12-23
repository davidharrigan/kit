# Claude Code (a home-manager module, loaded by darwin.nix): links the files
# here into ~/.claude and pins settings.pinned.json into
# ~/.claude/settings.json (see modules/pinned.nix). Keys not pinned (effort
# level, for one) are left as Claude Code wrote them. CLAUDE.md, skills/ and
# agents/ come from agents/ (see modules/agents.nix).
{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  # Linked into ~/.claude.
  entries = [
    "cmdhook.toml"
    "statusline-command.sh"
    "commands"
    "hooks"
  ];

  link =
    rel:
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/claude/${rel}";

  pinned = lib.importJSON ./settings.pinned.json;
in
{
  config = {
    kit.pinned.claude = {
      path = "${config.home.homeDirectory}/.claude/settings.json";
      format = "json";
      settings = lib.mkMerge [
        pinned
        # Asks before `gh api` writes, which the allow list lets through, and
        # turns `sed` on files into Edit and Read. An unattended agent has no one
        # to ask, so bypass-permissions mode goes without it.
        (lib.mkIf (!osConfig.kit.claude.bypassPermissions) {
          hooks.PreToolUse = [
            {
              matcher = "Bash";
              hooks = [
                {
                  type = "command";
                  command = "${lib.getExe pkgs.nodejs} ~/.claude/hooks/cmdhook.mjs";
                }
              ];
            }
          ];
        })
        (lib.mkIf osConfig.kit.claude.bypassPermissions {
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
