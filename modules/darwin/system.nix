# Machine-wide settings shared by every Mac: Nix, users, sudo, shell and
# home-manager. macOS defaults (per user) are in defaults.nix.
{
  inputs,
  config,
  lib,
  ...
}:
let
  user = config.kit.user;
in
{
  imports = [ inputs.home-manager.darwinModules.home-manager ];

  options.kit.user = lib.mkOption {
    type = lib.types.str;
    default = "david";
    description = "The existing macOS account that kit sets up: its defaults, Homebrew and dotfiles.";
  };

  options.kit.autoUpdate.enable = lib.mkEnableOption "installing macOS, security, App Store and Homebrew updates automatically";

  config = lib.mkMerge [
    {

      nixpkgs.hostPlatform = "aarch64-darwin";

      # The Computer Name (Sharing settings, Tailscale device name) follows the hostname
      # each host sets. LocalHostName already defaults to the hostname.
      networking.computerName = config.networking.hostName;

      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];

      # The user that user-level settings (defaults, homebrew) apply to.
      system.primaryUser = user;

      # The user is an existing macOS account; nix-darwin doesn't create or modify
      # it. home-manager needs the home directory declared here.
      users.users.${user}.home = "/Users/${user}";

      # Touch ID for sudo, also inside tmux.
      security.pam.services.sudo_local = {
        touchIdAuth = true;
        reattach = true;
      };

      # Writes /etc/zshrc etc. so Nix paths are on PATH in zsh.
      programs.zsh.enable = true;
      # ~/.zshrc runs compinit (through Oh My Zsh).
      programs.zsh.enableGlobalCompInit = false;

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        # Existing regular files in the way are renamed to <file>.before-hm.
        backupFileExtension = "before-hm";
        # Every home-manager user gets the same macOS defaults.
        sharedModules = [ ./defaults.nix ];
        users.${user}.imports = [
          ../home.nix
        ];
      };

      # Read the nix-darwin changelog before changing this.
      system.stateVersion = 7;
    }

    (lib.mkIf config.kit.autoUpdate.enable {
      # Each switch upgrades outdated Homebrew packages to the versions in the
      # taps flake.lock pins, so new versions arrive with `just update`.
      homebrew.onActivation.upgrade = true;
      # Updates may reboot the machine.
      system.defaults.SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;
      # System-wide domains: activation runs as root.
      system.defaults.CustomSystemPreferences = {
        "/Library/Preferences/com.apple.SoftwareUpdate" = {
          AutomaticCheckEnabled = true;
          AutomaticDownload = 1;
          CriticalUpdateInstall = 1;
          ConfigDataInstall = 1;
        };
        "/Library/Preferences/com.apple.commerce".AutoUpdate = true;
      };
    })
  ];
}
