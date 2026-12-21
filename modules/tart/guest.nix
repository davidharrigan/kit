# The home-manager config for kit's Linux Tart guests, used by flake.nix as
# homeConfigurations.tart-guest: the agents' tools and kit's dotfiles, agent
# config, Claude Code, Codex and direnv settings, and a Rex server.
# guest-setup.sh applies it in a guest. The account is admin, from the Cirrus
# Labs Ubuntu image.
{ inputs }:
let
  pkgs = import inputs.nixpkgs {
    system = "aarch64-linux";
    config.allowUnfreePredicate =
      pkg:
      builtins.elem (inputs.nixpkgs.lib.getName pkg) [
        "1password-cli"
        "claude-code"
      ];
  };
in
inputs.home-manager.lib.homeManagerConfiguration {
  inherit pkgs;
  # The guest is the agents' sandbox, so Claude Code runs in
  # bypass-permissions mode, as on power.
  extraSpecialArgs.osConfig.kit.claude.bypassPermissions = true;
  modules = [
    ../home.nix
    ../claude/home.nix
    ../codex/home.nix
    ../direnv/home.nix
    inputs.rex.homeManagerModules.default
    ({ config, ... }: {
      home.username = "admin";
      home.homeDirectory = "/home/admin";
      programs.home-manager.enable = true;
      home.packages = with pkgs; [
        _1password-cli
        claude-code
        codex
        direnv
        fd
        gh
        git
        jq
        just
        kubectl
        neovim
        nodejs
        ripgrep
      ];

      # A systemd user service; guest-setup.sh turns on lingering, which starts
      # it at boot. A switch leaves a running server on its old version, because
      # a restart ends every session: `systemctl --user restart rex`.
      services.rex.enable = true;
      # dots/ssh/config already sets TERM for every host.
      programs.rex.sshGuard = false;
      # Where Rex clients that connect over SSH look for rex when it isn't on PATH.
      home.file.".local/bin/rex".source = "${config.services.rex.package}/bin/rex";
    })
  ];
}
