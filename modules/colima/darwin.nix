# Containers without Docker Desktop (a nix-darwin module, used by flake.nix):
# with kit.colima.enable installs Colima and the docker CLI, and runs Colima's
# Linux VM from boot. Containers see only ~/src of the Mac's files; Colima's
# default shares the whole home directory.
{ config, lib, ... }:
{
  options.kit.colima.enable = lib.mkEnableOption "containers with Colima, running from boot";

  config = lib.mkIf config.kit.colima.enable {
    homebrew.brews = [
      "colima"
      "docker"
      "docker-buildx"
      "docker-compose"
    ];

    # A VM left over from a failed start would make `colima start` exit at once,
    # so stop it first. After `colima stop` by hand, restart the service to bring
    # Docker back: Colima keeps running in the foreground without its VM.
    #
    # --ssh-config=false: ~/.ssh/config is a link into this repo, which Colima
    # would otherwise edit.
    kit.daemons.colima = ''
      /opt/homebrew/bin/colima stop || true
      exec /opt/homebrew/bin/colima start --foreground --mount "$HOME/src:w" --ssh-config=false
    '';

    # Where docker looks for `docker buildx` and `docker compose`.
    home-manager.users.${config.system.primaryUser} =
      { config, ... }:
      let
        plugin = name: {
          source = config.lib.file.mkOutOfStoreSymlink "/opt/homebrew/lib/docker/cli-plugins/${name}";
        };
      in
      {
        home.file.".docker/cli-plugins/docker-buildx" = plugin "docker-buildx";
        home.file.".docker/cli-plugins/docker-compose" = plugin "docker-compose";
      };
  };
}
