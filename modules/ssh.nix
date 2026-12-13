{ config, lib, ... }:
let
  cfg = config.kit.ssh;
in
{
  options.kit.ssh = {
    enable = lib.mkEnableOption "the SSH server with key-only login";
    authorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Public keys allowed to ssh";
    };
  };

  config = lib.mkIf cfg.enable {
    # With password login off, an empty key list would lock out remote access.
    assertions = [
      {
        assertion = cfg.authorizedKeys != [ ];
        message = "kit.ssh.authorizedKeys is empty; set it in the host file.";
      }
    ];

    services.openssh.enable = true;
    # Written to /etc/ssh/sshd_config.d/100-nix-darwin.conf.
    services.openssh.extraConfig = ''
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      PermitRootLogin no
      AllowUsers david
    '';

    users.users.david.openssh.authorizedKeys.keys = cfg.authorizedKeys;

    # A key pair for david, generated once if missing.
    home-manager.users.david =
      { lib, ... }:
      {
        home.activation.sshKey = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [ ! -e "$HOME/.ssh/id_ed25519" ]; then
            run mkdir -p -m 700 "$HOME/.ssh"
            run /usr/bin/ssh-keygen -q -t ed25519 -N "" \
              -C "david@${config.networking.hostName}" -f "$HOME/.ssh/id_ed25519"
          fi
        '';
      };
  };
}
