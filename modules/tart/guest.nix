# The home-manager config every Linux Tart guest shares: the agents' tools and
# kit's dotfiles, agent config, and Claude Code, Codex and direnv settings.
# flake.nix calls it once per VM, by the VM's name, and hosts/<name>.nix adds
# that VM's own settings. guest-setup.sh applies the result in the guest. The
# account is admin, from the Cirrus Labs Ubuntu image.
{ inputs }:
name:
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
  # The guests are the agents' sandboxes, so Claude Code runs in
  # bypass-permissions mode, as on power.
  extraSpecialArgs.osConfig.kit.claude.bypassPermissions = true;
  modules = [
    ../home.nix
    ../claude/home.nix
    ../codex/home.nix
    ../direnv/home.nix
    inputs.rex.homeManagerModules.default
    ../../hosts/${name}.nix
    ({ config, lib, ... }: {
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

      # For a VM that turns on services.rex: dots/ssh/config already sets TERM
      # for every host, and Rex clients that connect over SSH look for rex in
      # ~/.local/bin when it isn't on PATH.
      programs.rex.sshGuard = false;
      home.file.".local/bin/rex" = lib.mkIf config.services.rex.enable {
        source = "${config.services.rex.package}/bin/rex";
      };
    })
  ];
}
