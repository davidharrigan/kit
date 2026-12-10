# Codex (a home-manager module, imported by home.nix): links keybindings.json
# into ~/.codex and pins config.pinned.toml into ~/.codex/config.toml (see
# modules/pinned.nix). Keys not pinned (project trust, reasoning effort, for
# example) are left as Codex wrote them.
{ config, lib, ... }:
{
  config = lib.mkMerge [
    {
      kit.pinned.codex = {
        path = "${config.home.homeDirectory}/.codex/config.toml";
        format = "toml";
        settings = lib.importTOML ./config.pinned.toml;
      };
    }

    (lib.mkIf config.kit.home.liveLinks {
      home.file.".codex/keybindings.json".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/modules/dots/codex/keybindings.json";
    })

    (lib.mkIf (!config.kit.home.liveLinks) {
      home.activation.copyCodex = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        dest="$HOME/.codex/keybindings.json"
        if [ -L "$dest" ]; then run rm "$dest"; fi
        run mkdir -p "$(dirname "$dest")"
        run cp -Lf "${./keybindings.json}" "$dest"
        run chmod u+w "$dest"
      '';
    })
  ];
}
