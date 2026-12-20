# The home-manager config for kit's Linux Tart guests, used by flake.nix as
# homeConfigurations.tart-guest: the agents' tools and kit's dotfiles, agent
# config, and Claude Code, Codex and direnv settings. guest-setup.sh applies it
# in a guest. The account is admin, from the Cirrus Labs Ubuntu image.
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
    {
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
    }
  ];
}
