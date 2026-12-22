# Settings inside the agents' Linux VM on power (a home-manager module, on top
# of modules/tart/guest.nix). Its CPU, memory and image are in power.nix.
{
  kit.hermes.enable = true;
  kit.t3code.enable = true;
}
