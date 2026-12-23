# Machine-wide settings shared by every Mac: Nix, users, sudo, shell and
# home-manager. macOS defaults (per user) are in defaults.nix.
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.kit.user;
  home = config.users.users.${user}.home;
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

      # Every week, deletes generations older than 30 days and what only they use.
      nix.gc = {
        automatic = true;
        options = "--delete-older-than 30d";
      };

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
      # Upgrades outdated Homebrew packages every Sunday at 04:00, or at the next
      # wake. The versions come from the taps flake.lock pins, so new ones arrive
      # with an apply after flake.lock is updated, which
      # .github/workflows/update-flake.yaml proposes every week. A daemon, so it
      # runs with no one logged in. To run it now:
      #   sudo launchctl kickstart system/org.nixos.brew-upgrade
      launchd.daemons.brew-upgrade.serviceConfig = {
        ProgramArguments = [
          "/opt/homebrew/bin/brew"
          "bundle"
          "--file=${pkgs.writeText "Brewfile" config.homebrew.brewfile}"
        ];
        UserName = user;
        EnvironmentVariables = {
          HOME = home;
          PATH = "/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
        };
        StartCalendarInterval = [
          {
            Weekday = 0;
            Hour = 4;
            Minute = 0;
          }
        ];
        StandardOutPath = "${home}/Library/Logs/brew-upgrade.log";
        StandardErrorPath = "${home}/Library/Logs/brew-upgrade.log";
      };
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
