# Homebrew itself, and the CLI tools on every Mac that come from it. GUI apps
# are in desktop.nix; a tool's own module in modules/<tool>/ adds its casks.
{
  inputs,
  config,
  lib,
  ...
}:
{
  imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

  # Installs Homebrew itself and pins its taps to the flake inputs.
  nix-homebrew = {
    enable = true;
    user = config.system.primaryUser;
    # Take over the existing /opt/homebrew install, keeping installed kegs and casks.
    autoMigrate = true;
    # Taps are read-only; `brew tap` can't add more.
    mutableTaps = false;
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
      "nikitabobko/homebrew-tap" = inputs.homebrew-nikitabobko;
    };
  };

  # nix-darwin runs `brew bundle` on every switch with the lists the modules set.
  homebrew = {
    enable = true;
    onActivation = {
      # "none" leaves unlisted formulae/casks installed. A host whose lists are
      # complete sets "uninstall".
      cleanup = lib.mkDefault "none";
      autoUpdate = false;
      upgrade = lib.mkDefault false;
    };
    taps = builtins.attrNames config.nix-homebrew.taps;

    # Formulae not packaged in nixpkgs.
    brews = [
      "crit"
      "hunk"
    ];

    # CLI tools only published as Homebrew casks.
    casks = [
      "1password-cli"
    ];
  };
}
