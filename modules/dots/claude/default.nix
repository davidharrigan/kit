# Claude Code (a home-manager module, imported by home.nix): links the files
# here into ~/.claude and pins settings.pinned.json into
# ~/.claude/settings.json (see modules/pinned.nix). Keys not pinned (effort
# level, for one) are left as Claude Code wrote them. Skillshare owns
# CLAUDE.md, skills/ and agents/ (see docs/post-install.md).
{ config, lib, ... }:
let
  # Linked into ~/.claude, or copied when kit.home.liveLinks is off.
  entries = [
    "cmdhook.toml"
    "statusline-command.sh"
    "commands"
    "hooks"
  ];

  link = rel: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/dots/claude/${rel}";

  src = ./.;

  copy = rel: ''
    dest="$HOME/.claude/${rel}"
    if [ -L "$dest" ]; then run rm "$dest"; fi
    run mkdir -p "$(dirname "$dest")"
    if [ -d "${src}/${rel}" ]; then
      run mkdir -p "$dest"
      run cp -RLf "${src}/${rel}/." "$dest/"
    else
      run cp -Lf "${src}/${rel}" "$dest"
    fi
    run chmod -R u+w "$dest"
  '';
in
{
  config = lib.mkMerge [
    {
      kit.pinned.claude = {
        path = "${config.home.homeDirectory}/.claude/settings.json";
        format = "json";
        settings = lib.importJSON ./settings.pinned.json;
      };
    }

    (lib.mkIf config.kit.home.liveLinks {
      home.file = lib.listToAttrs (
        map (e: lib.nameValuePair ".claude/${e}" { source = link e; }) entries
      );
    })

    (lib.mkIf (!config.kit.home.liveLinks) {
      home.activation.copyClaude = lib.hm.dag.entryAfter [ "linkGeneration" ] (
        lib.concatMapStrings copy entries
      );
    })
  ];
}
