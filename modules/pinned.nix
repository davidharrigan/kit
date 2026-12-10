# Pinned config files (a home-manager module, imported by home.nix): each
# kit.pinned.<name> entry merges its settings into a config file the tool also
# writes itself. Pinned keys overwrite local values; keys not pinned are left
# as the tool wrote them. `just pinned-diff` builds kit.pinnedDiff and shows
# what the next switch would write.
{ config, lib, pkgs, ... }:
let
  cfg = config.kit.pinned;
  jsonFormat = pkgs.formats.json { };
  jq = lib.getExe pkgs.jq;
  yq = lib.getExe pkgs.yq-go;

  toJson = {
    json = "cat";
    toml = "${pkgs.remarshal}/bin/toml2json";
    yaml = "${yq} -p yaml -o json";
  };
  fromJson = {
    json = "cat";
    toml = "${pkgs.remarshal}/bin/json2toml";
    yaml = "${yq} -p json -o yaml";
  };
  # deep merges nested objects key by key; shallow replaces each top-level
  # key whole. Both replace arrays whole.
  mergeOp = {
    deep = "*";
    shallow = "+";
  };

  # Prints the live file with the pinned settings applied.
  merger =
    name: f:
    pkgs.writeShellScript "pinned-${name}" ''
      set -euo pipefail
      src=${lib.escapeShellArg f.path}
      if [ -e "$src" ]; then ${toJson.${f.format}} < "$src"; else echo '{}'; fi \
        | ${jq} --slurpfile pinned ${jsonFormat.generate "${name}.pinned.json" f.settings} \
            '. ${mergeOp.${f.merge}} $pinned[0]' \
        | ${fromJson.${f.format}}
    '';

  mergers = lib.mapAttrs merger cfg;
in
{
  options.kit.pinned = lib.mkOption {
    default = { };
    description = "Config files with settings pinned on every switch.";
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          path = lib.mkOption {
            type = lib.types.str;
            description = "Absolute path of the config file.";
          };
          format = lib.mkOption {
            type = lib.types.enum [ "json" "toml" "yaml" ];
            description = "File format of the config file.";
          };
          merge = lib.mkOption {
            type = lib.types.enum [ "deep" "shallow" ];
            default = "deep";
            description = "deep merges nested objects; shallow replaces each top-level key.";
          };
          settings = lib.mkOption {
            type = jsonFormat.type;
            description = "Settings written over the file's own on every switch.";
          };
        };
      }
    );
  };

  options.kit.pinnedDiff = lib.mkOption {
    type = lib.types.package;
    readOnly = true;
    description = "Script that diffs each pinned file against what the next switch writes.";
  };

  config = {
    kit.pinnedDiff = pkgs.writeShellScript "pinned-diff" (
      lib.concatStrings (
        lib.mapAttrsToList (name: f: ''
          live=${lib.escapeShellArg f.path}
          [ -e "$live" ] || live=/dev/null
          if ${mergers.${name}} | ${pkgs.diffutils}/bin/diff -u --color=auto --label "${f.path}" --label "${f.path} (pinned)" "$live" -; then
            echo "${f.path}: unchanged"
          fi
        '') cfg
      )
    );

    # Runs before linkGeneration so a file still linked by the previous
    # generation is read before home-manager removes the link.
    home.activation.pinnedFiles = lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] (
      lib.concatStrings (
        lib.mapAttrsToList (name: f: ''
          tmp="$(mktemp)"
          ${mergers.${name}} > "$tmp"
          run mkdir -p "$(dirname ${lib.escapeShellArg f.path})"
          run mv -f "$tmp" ${lib.escapeShellArg f.path}
        '') cfg
      )
    );
  };
}
