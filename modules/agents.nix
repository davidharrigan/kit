# Agent config (a home-manager module, imported by home.nix): links each skill
# in agents/skills/ into ~/.claude/skills and ~/.agents/skills, each subagent
# in agents/agents/ into ~/.claude/agents, and agents/AGENTS.md to
# ~/.claude/CLAUDE.md and ~/.codex/AGENTS.md. Links point at the checkout, so
# edits apply without a rebuild; a new skill or subagent needs a `just apply`.
{ config, lib, ... }:
let
  link = rel: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/src/kit/agents/${rel}";

  entry = target: rel: lib.nameValuePair target { source = link rel; };

  skills = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../agents/skills));
  subagents = lib.attrNames (builtins.readDir ../agents/agents);
in
{
  home.file = lib.listToAttrs (
    lib.concatMap (s: [
      (entry ".claude/skills/${s}" "skills/${s}")
      (entry ".agents/skills/${s}" "skills/${s}")
    ]) skills
    ++ map (a: entry ".claude/agents/${a}" "agents/${a}") subagents
    ++ [
      (entry ".claude/CLAUDE.md" "AGENTS.md")
      (entry ".codex/AGENTS.md" "AGENTS.md")
    ]
  );
}
