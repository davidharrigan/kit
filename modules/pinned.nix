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

  # The settings the last switch pinned, so ones since dropped can be removed.
  stateDir = "${config.xdg.stateHome}/kit/pinned";
  pinnedJson = name: f: jsonFormat.generate "${name}.pinned.json" f.settings;

  # A setting that is no longer pinned is deleted, unless the live value has
  # changed since kit wrote it.
  mergeFilter = pkgs.writeText "pinned.jq" ''
    def leaves($p):
      if type == "object" and length > 0
      then to_entries[] | .key as $k | .value | leaves($p + [$k])
      else $p end;
    def at($p): try getpath($p) catch null;
    ($last[0] // {}) as $last | $pinned[0] as $pinned
    | reduce ($last | leaves([])) as $p (.[0] // {};
        if ($pinned | at($p)) == null and at($p) == ($last | at($p))
        then delpaths([$p]) else . end)
  '';

  # Prints the live file with the pinned settings applied.
  merger =
    name: f:
    pkgs.writeShellScript "pinned-${name}" ''
      set -euo pipefail
      src=${lib.escapeShellArg f.path}
      last=${lib.escapeShellArg "${stateDir}/${name}.json"}
      [ -e "$last" ] || last=/dev/null
      if [ -e "$src" ]; then ${toJson.${f.format}} < "$src"; else echo '{}'; fi \
        | ${jq} -s --slurpfile last "$last" --slurpfile pinned ${pinnedJson name f} \
            "$(cat ${mergeFilter}) ${mergeOp.${f.merge}} \$pinned" \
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
    # generation is read before home-manager removes the link. A file that
    # can't be parsed is left alone and doesn't stop the switch.
    home.activation.pinnedFiles = lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] (
      lib.concatStrings (
        lib.mapAttrsToList (name: f: ''
          tmp="$(mktemp)"
          if ${mergers.${name}} > "$tmp"; then
            run mkdir -p "$(dirname ${lib.escapeShellArg f.path})" ${lib.escapeShellArg stateDir}
            run mv -f "$tmp" ${lib.escapeShellArg f.path}
            run install -m 600 ${pinnedJson name f} ${lib.escapeShellArg "${stateDir}/${name}.json"}
          else
            rm -f "$tmp"
            echo "${f.path}: couldn't be parsed, so its pinned settings were not applied" >&2
          fi
        '') cfg
      )
    );
  };
}
