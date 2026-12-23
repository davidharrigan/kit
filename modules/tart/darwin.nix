# Tart (a nix-darwin module, used by flake.nix): with kit.tart.enable installs
# Tart from the openai/tools tap, and runs each VM in kit.tart.vms as the
# primary user. Tart's license, FSL-1.1-ALv2, allows internal use.
#
# Each VM gets a launchd user agent and a `tart-<name>` command (vm.sh):
# `tart-<name> start` starts the agent, which creates the VM from its image
# when missing, applies its settings and runs it; `tart-<name> stop` shuts the
# guest down cleanly. With autostart the agent also starts at login and
# restarts the VM when it stops. Tart starts VMs only while the login keychain is
# unlocked. The agent loads at a GUI login; without one, the primary user's
# first interactive SSH login asks for the password, unlocks the keychain and
# loads it.
#
# `tart-guest-setup <vm>` sets up a running Linux guest: Nix, kit and the
# home-manager config in guest.nix and hosts/<vm>.nix (homeConfigurations.<vm>).
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.kit.tart;
  user = config.system.primaryUser;
  home = config.users.users.${user}.home;

  vmOptions = {
    options = {
      image = lib.mkOption {
        type = lib.types.str;
        example = "ghcr.io/cirruslabs/ubuntu@sha256:…";
        description = "OCI image the VM is cloned from when it doesn't exist. Pin it by digest, with no tag: Tart takes a tag or a digest, not both.";
      };
      cpu = lib.mkOption {
        type = lib.types.ints.positive;
        default = 4;
        description = "Number of CPUs.";
      };
      memory = lib.mkOption {
        type = lib.types.ints.positive;
        default = 8192;
        description = "Memory in MiB. Tart has no memory balloon, so the VM holds all of it while it runs.";
      };
      diskSize = lib.mkOption {
        type = lib.types.nullOr lib.types.ints.positive;
        default = null;
        description = "Disk size in GB; null keeps the image's. Tart only grows disks, so a smaller value is ignored with a warning.";
      };
      mac = lib.mkOption {
        type = lib.types.nullOr (lib.types.strMatching "([0-9a-f]{2}:){5}[0-9a-f]{2}");
        default = null;
        description = "Fixed MAC address, so a router can reserve an address for the VM. null keeps the one Tart assigned.";
      };
      network = lib.mkOption {
        type = lib.types.either (lib.types.enum [ "nat" ]) lib.types.str;
        default = "nat";
        example = "en0";
        description = ''"nat" for Tart's shared network, or a host interface to bridge to.'';
      };
      autostart = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Start the VM at login and restart it when it stops. Without it, `tart-<name> start` starts it.";
      };
      extraRunFlags = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Extra arguments to `tart run`.";
      };
    };
  };

  # The settings go in as shell variables ahead of vm.sh.
  command =
    name: vm:
    pkgs.writeShellApplication {
      name = "tart-${name}";
      runtimeInputs = [ pkgs.jq ];
      text = ''
        vm=${lib.escapeShellArg name}
        image=${lib.escapeShellArg vm.image}
        cpu=${toString vm.cpu}
        memory=${toString vm.memory}
        disk_size=${lib.optionalString (vm.diskSize != null) (toString vm.diskSize)}
        mac=${lib.escapeShellArg (lib.optionalString (vm.mac != null) vm.mac)}
        network=${lib.escapeShellArg vm.network}
        extra_run_flags=(${lib.escapeShellArgs vm.extraRunFlags})

        ${builtins.readFile ./vm.sh}
      '';
    };

  commands = lib.mapAttrs command cfg.vms;

  autostartVms = lib.filterAttrs (_: vm: vm.autostart) cfg.vms;
  autostartLabels = map (name: "org.nixos.tart-${name}") (lib.attrNames autostartVms);

  guestSetup = pkgs.writeShellApplication {
    name = "tart-guest-setup";
    text = builtins.readFile ./guest-setup.sh;
  };
in
{
  options.kit.tart = {
    # Turning this off removes the tap and Tart in one switch, which fails:
    # Homebrew can't uninstall a formula whose tap is already gone. Run
    # `brew uninstall tart softnet` first.
    enable = lib.mkEnableOption "Tart and the VMs in kit.tart.vms";
    vms = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule vmOptions);
      default = { };
      description = "VMs to create and run, by name.";
    };
  };

  config = lib.mkIf cfg.enable {
    nix-homebrew.taps."openai/homebrew-tools" = inputs.homebrew-openai;
    # softnet is Tart's dependency from the same tap; listing it makes
    # `brew bundle` trust it, which Homebrew requires for every formula from a
    # non-official tap.
    homebrew.brews = [
      "openai/tools/tart"
      "openai/tools/softnet"
    ];

    environment.systemPackages = lib.attrValues commands ++ [ guestSetup ];

    # Without a GUI login nothing loads the VMs' agents, so the primary user's
    # first interactive SSH login does it: it asks for the password to unlock
    # the login keychain, then bootstraps each agent that isn't loaded.
    programs.zsh.loginShellInit = lib.mkIf (autostartLabels != [ ]) ''
      if [[ -o interactive && -t 0 && -n $SSH_CONNECTION && $USER == ${lib.escapeShellArg user} ]]; then
        __kit_tart_missing=()
        for __kit_tart_label in ${lib.escapeShellArgs autostartLabels}; do
          launchctl print "gui/$UID/$__kit_tart_label" >/dev/null 2>&1 ||
            launchctl print "user/$UID/$__kit_tart_label" >/dev/null 2>&1 ||
            __kit_tart_missing+=("$__kit_tart_label")
        done
        if (( ''${#__kit_tart_missing} )); then
          print "Tart VMs not running: unlock the login keychain to start them."
          if security unlock-keychain login.keychain; then
            for __kit_tart_label in $__kit_tart_missing; do
              launchctl bootstrap "user/$UID" "$HOME/Library/LaunchAgents/$__kit_tart_label.plist"
            done
          fi
        fi
        unset __kit_tart_missing __kit_tart_label
      fi
    '';

    launchd.user.agents = lib.mapAttrs' (
      name: vm:
      let
        log = "${home}/Library/Logs/tart-${name}.log";
      in
      lib.nameValuePair "tart-${name}" {
        serviceConfig = {
          ProgramArguments = [
            (lib.getExe commands.${name})
            "run"
          ];
          # An agent loads only in GUI (Aqua) sessions unless it says otherwise;
          # Background lets an SSH session bootstrap it.
          LimitLoadToSessionType = [
            "Aqua"
            "Background"
          ];
          RunAtLoad = vm.autostart;
          KeepAlive = vm.autostart;
          # Time for the guest to shut down when the agent stops, before
          # launchd kills it.
          ExitTimeOut = 60;
          # Waits between restarts, so a VM that can't start (a locked
          # keychain, a bad image) doesn't spin.
          ThrottleInterval = 30;
          StandardOutPath = log;
          StandardErrorPath = log;
        };
      }
    ) cfg.vms;
  };
}
