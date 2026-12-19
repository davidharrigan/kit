# The agents' macOS VM on power (Tart, built by scripts/agent-vm.sh). Its
# account is admin, from the Cirrus Labs image, which logs itself in. Agent
# tools only: no GUI apps and no personal credentials.
{ pkgs, ... }:
{
  networking.hostName = "agent";

  kit.user = "admin";

  kit.ssh.enable = true;
  kit.ssh.authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/z/gtwGhU9txZ4kH1ZeO1tKgr2W318RCuHGa0dIs3l davidharrigan@users.noreply.github.com" # chainsaw
  ];

  home-manager.users.admin.kit.claude.bypassPermissions = true;

  environment.systemPackages = [
    pkgs.kubectl
    pkgs.nodejs
  ];
}
