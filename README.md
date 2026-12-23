# kit

This is my dev kit.  It install config I need to stay productive on any machine.

## Nix (nix-darwin)

Macs are managed by a flake: nix-darwin (system settings, fonts, SSH, launchd),
home-manager (dotfiles and CLI tools) and nix-homebrew (Homebrew itself, casks,
and the few formulae missing from nixpkgs).

```
flake.nix              list of hosts
hosts/<name>.nix       a Mac's hostname, feature toggles (kit.*) and own apps,
                       or a Linux VM's own settings (modules/tart/guest.nix)
dots/                  dotfiles, linked into $HOME
agents/                AGENTS.md, skills and subagents for Claude Code and Codex
modules/               shared by every host
  darwin/              machine-wide macOS setup (nix-darwin)
    system.nix         Nix, users, Touch ID, home-manager
    defaults.nix       macOS defaults, applied to every user
    homebrew.nix       Homebrew setup, its CLI tools and GUI apps
    desktop.nix        fonts, window borders (kit.desktop.enable)
    ssh.nix            optional features, off unless a host enables them
    always-on.nix
    cleanup.nix
    daemons.nix        runs a tool's service from boot (kit.daemons)
  packages.nix         CLI tools from nixpkgs
  home.nix             links everything in dots/ into $HOME
  agents.nix           links agents/ into ~/.claude, ~/.agents and ~/.codex
  <tool>/              a tool that needs Nix logic, split by platform:
    darwin.nix         installs it and loads home.nix (nix-darwin, listed in flake.nix)
    home.nix           its config (home-manager)
    linux.nix          its Linux setup, where that differs (home-manager)
docs/
  nix.md               install Nix, bootstrap a Mac, rollback
  post-install.md      steps to do by hand after the first apply
```

Host-specific things go in `hosts/<name>.nix`; everything else goes in the
matching file in `modules/`. Plain dotfiles go in `dots/`; a tool whose
config needs Nix (pinned settings, generated files, activation steps) gets
`modules/<tool>/`, which also installs it. A new host: add
`hosts/<name>.nix` and its name in `flake.nix`.

Every git-tracked file in `dots/` is symlinked into `$HOME`, pointing at this
checkout, so edits apply immediately. Top-level names gain a leading dot:
`dots/zshrc` becomes `~/.zshrc`. A new file needs a `just apply`, except
inside the directories listed in `wholeDirs` in `modules/home.nix`, which are
linked as a whole.

Flakes only see files tracked by git: `git add` new files before building.

A GitHub Action opens a pull request every Friday that updates `flake.lock`.
Merge it, pull, and `just apply` on each Mac. `just update` does the same update
by hand.

Setup: [docs/nix.md](docs/nix.md). Then [docs/post-install.md](docs/post-install.md).
