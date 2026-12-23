# power belongs to the agents: they run on it directly, as david, with their own
# GitHub and 1Password accounts and none of David's.
{ config, lib, pkgs, ... }:
{
  networking.hostName = "power";

  kit.ssh.enable = true;
  kit.ssh.authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM/z/gtwGhU9txZ4kH1ZeO1tKgr2W318RCuHGa0dIs3l davidharrigan@users.noreply.github.com" # chainsaw
  ];
  kit.alwaysOn.enable = true;
  # On the tailnet from boot, before anyone logs in. Log in once with
  # `sudo tailscale up`.
  services.tailscale.enable = true;
  # power uses the router's DNS, which answers .lan names, instead of the
  # tailnet's: its split DNS sends .lan to 192.168.42.1, which power's network
  # can't reach. Each apply turns Tailscale DNS off again, after a login too.
  system.activationScripts.postActivation.text = ''
    ${lib.getExe' config.services.tailscale.package "tailscale"} set --accept-dns=false ||
      echo "tailscale: couldn't turn off Tailscale DNS; apply again after logging in" >&2
  '';
  kit.autoUpdate.enable = true;

  # david logs in automatically (docs/post-install.md). This turns the display off
  # at each login, and it goes off again when idle; macOS locks the screen
  # whenever it does.
  launchd.user.agents.lock-at-login.serviceConfig = {
    ProgramArguments = [
      "/usr/bin/pmset"
      "displaysleepnow"
    ];
    RunAtLoad = true;
  };
  power.sleep.display = 10;

  kit.rex.enable = true;
  kit.rex.startAtBoot = true;
  kit.omlx.enable = true;
  kit.omlx.metrics.enable = true;
  kit.hermes.enable = true;
  kit.colima.enable = true;
  kit.claude.bypassPermissions = true;

  # Metrics that the cluster's Prometheus reads from power (the power ScrapeConfig
  # in home-ops). macmon has power, temperatures, CPU, GPU, memory, network and
  # disk activity on port 9090, plus a row for each process of the oMLX server,
  # which runs as python3 from inside oMLX.app.
  kit.daemons.macmon = ''
    exec /opt/homebrew/bin/macmon serve --port 9090 --processes path:omlx.app
  '';
  # node_exporter, on port 9100, is here for free disk space.
  # TODO: remove it, and the power.lan:9100 target in home-ops, once power runs
  # the first macmon release after 0.12.3, which reports free disk space itself
  # (macmon_disk_free_bytes).
  kit.daemons.node-exporter = "exec ${lib.getExe pkgs.prometheus-node-exporter}";

  home-manager.users.${config.system.primaryUser} =
    { lib, ... }:
    {
      # Every zsh reads .zshenv, including non-interactive SSH commands. The
      # token is the service account's that reads the agent vault.
      home.file.".zshenv".text = ''
        if [ -r "$HOME/.config/op/service-account-token" ]; then
          OP_SERVICE_ACCOUNT_TOKEN="$(cat "$HOME/.config/op/service-account-token")"
          export OP_SERVICE_ACCOUNT_TOKEN
        fi
      '';
      # The agents' GitHub account. Git reads ~/.gitconfig after
      # dots/config/git/config, so this wins. It stays a regular file, so
      # `git config --global` works.
      home.activation.agentGit = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${lib.getExe pkgs.git} config --file "$HOME/.gitconfig" user.name takohoncho
        run ${lib.getExe pkgs.git} config --file "$HOME/.gitconfig" user.email \
          317447273+takohoncho@users.noreply.github.com
      '';
    };

  environment.systemPackages = [
    pkgs.kubectl
    pkgs.nodejs
  ];

  # power's lists are complete: each switch uninstalls any formula, cask or
  # tap they leave out.
  homebrew.onActivation.cleanup = "uninstall";

  homebrew.casks = [
    "antigravity-cli"
    "google-chrome"
  ];
}
