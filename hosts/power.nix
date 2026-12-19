# Host-specific settings: hostname, optional features, host-only apps.
{ lib, pkgs, ... }:
{
  networking.hostName = "power";

  kit.ssh.enable = true;
  kit.ssh.authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/z/gtwGhU9txZ4kH1ZeO1tKgr2W318RCuHGa0dIs3l davidharrigan@users.noreply.github.com" # chainsaw
  ];
  kit.alwaysOn.enable = true;

  # Claude Code starts in bypass-permissions mode, without the startup warning.
  # Ask rules still prompt in that mode, so power keeps only the ones guarding
  # destructive or exfiltrating commands.
  home-manager.users.david.kit.pinned.claude.settings = {
    permissions.defaultMode = "bypassPermissions";
    permissions.ask = lib.mkForce (
      lib.subtractLists [
        "Bash(git push * main*)"
        "Bash(git push * master*)"
        "Bash(git reset:*)"
        "Bash(killall:*)"
      ] (lib.importJSON ../modules/dots/claude/settings.pinned.json).permissions.ask
    );
    skipDangerousModePermissionPrompt = true;
  };

  environment.systemPackages = [ pkgs.nodejs ];

  # Runs the agents' macOS VMs. softnet is Tart's dependency from the same
  # tap; listing it makes `brew bundle` trust it, which Homebrew requires for
  # every formula from a non-official tap.
  homebrew.brews = [
    "openai/tools/tart"
    "openai/tools/softnet"
  ];

  homebrew.casks = [
    "ollama-app"
    "rectangle"
  ];
}
