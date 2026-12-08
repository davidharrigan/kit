# Skillshare (a home-manager module, imported for david in system.nix): writes
# ~/.config/skillshare/config.yaml, then runs `skillshare sync --all` to fill
# ~/.claude and ~/.agents. Pinned keys replace the same keys in config.yaml; the
# rest (plugins, for one) are left as skillshare wrote them. The sources are
# the davidharrigan/skills repo, cloned by hand (see docs/post-install.md).
{ config, lib, pkgs, ... }:
let
  jsonFormat = pkgs.formats.json { };
  home = config.home.homeDirectory;
  repo = "${home}/.config/skillshare/skills";

  pinned = jsonFormat.generate "skillshare-config.pinned.json" config.kit.skillshare.settings;

  yq = lib.getExe pkgs.yq-go;
  # Installed by homebrew, which nix-darwin runs before home-manager.
  skillshare = "/opt/homebrew/bin/skillshare";
in
{
  options.kit.skillshare.settings = lib.mkOption {
    type = jsonFormat.type;
    description = "Settings pinned into ~/.config/skillshare/config.yaml on every switch.";
  };

  config = {
    kit.skillshare.settings = {
      sources = {
        skills = repo;
        agents = "${repo}/agents";
      };
      extras_source = "${repo}/extras";
      mode = "merge";
      targets = {
        claude.skills = {
          path = "${home}/.claude/skills";
          target_naming = "standard";
          exclude = [ "skills__synced__*" ];
        };
        hermes.skills = {
          path = "${home}/.hermes/skills";
          enabled = false;
        };
        universal.skills.path = "${home}/.agents/skills";
      };
      extras = [
        {
          name = "AGENTS";
          file = "AGENTS.md";
          targets = [
            {
              path = "${home}/.claude";
              mode = "merge";
              as = "CLAUDE.md";
            }
          ];
        }
        {
          name = "agent";
          file = "AGENTS.md";
          targets = [ ];
        }
      ];
      ignore = [ ".DS_Store" ".git/" "__pycache__/" ];
      audit.block_threshold = "CRITICAL";
    };

    home.activation.skillshare = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      dest="$HOME/.config/skillshare/config.yaml"
      tmp="$(mktemp)"
      if [ -e "$dest" ]; then ${yq} -o json "$dest"; else echo '{}'; fi \
        | ${lib.getExe pkgs.jq} --slurpfile pinned ${pinned} '. + $pinned[0]' \
        | ${yq} -p json -o yaml > "$tmp"
      run mkdir -p "$(dirname "$dest")"
      run mv -f "$tmp" "$dest"

      if [ -d "${repo}" ] && [ -x "${skillshare}" ]; then
        run ${skillshare} sync --all -q </dev/null || warnEcho "skillshare: sync failed"
      fi
    '';
  };
}
