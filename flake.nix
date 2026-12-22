{
  description = "kit: macOS machines managed with nix-darwin and home-manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Rex on Linux (modules/rex/linux.nix). The Macs get it from its Homebrew cask.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Hermes Agent for the agents' VM (modules/hermes/linux.nix), pinned to a
    # release. It keeps its own nixpkgs, which its Python lock is built against.
    hermes-agent.url = "github:NousResearch/hermes-agent/v1.0.8";

    # Homebrew taps pinned by flake.lock (plain git repos, not flakes).
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-nikitabobko = {
      url = "github:nikitabobko/homebrew-tap";
      flake = false;
    };
    homebrew-openai = {
      url = "github:openai/homebrew-tools";
      flake = false;
    };
    homebrew-incoai = {
      url = "github:incoai/homebrew-tap";
      flake = false;
    };
  };

  outputs =
    inputs@{ nixpkgs, nix-darwin, ... }:
    let
      # Every host gets the shared modules plus hosts/<name>.nix.
      mkHost =
        host:
        nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./modules/darwin
            ./modules/packages.nix
            ./modules/claude/darwin.nix
            ./modules/codex/darwin.nix
            ./modules/direnv/darwin.nix
            ./modules/ollama/darwin.nix
            ./modules/omlx/darwin.nix
            ./modules/rex/darwin.nix
            ./modules/tart/darwin.nix
            ./hosts/${host}.nix
          ];
        };
    in
    {
      darwinConfigurations = nixpkgs.lib.genAttrs [
        "chainsaw"
        "power"
      ] mkHost;

      # The Linux Tart VMs' homes, by VM name (modules/tart/guest-setup.sh
      # applies them).
      homeConfigurations = nixpkgs.lib.genAttrs [
        "agent"
        "guest"
      ] (import ./modules/tart/guest.nix { inherit inputs; });
    };
}
