# Fonts and window borders, for hosts with a desktop (kit.desktop.enable). The
# GUI apps that flag installs are in homebrew.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.kit.desktop.enable = lib.mkEnableOption "GUI apps and fonts";

  config = lib.mkIf config.kit.desktop.enable {
    # Started by AeroSpace's after-startup-command.
    environment.systemPackages = [ pkgs.jankyborders ];

    # Installed into /Library/Fonts/Nix Fonts.
    fonts.packages = with pkgs; [
      nerd-fonts.agave
      nerd-fonts.anonymice
      nerd-fonts.arimo
      nerd-fonts.cousine
      nerd-fonts.envy-code-r
      nerd-fonts.fira-mono
      nerd-fonts.im-writing
      nerd-fonts.inconsolata
      nerd-fonts.sauce-code-pro
      ibm-plex
      monaspace
      roboto
      open-sans
      source-sans
    ];
  };
}
