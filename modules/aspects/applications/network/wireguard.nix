# WireGuard VPN Tools Aspect
{
  den.aspects.applications.network.wireguard = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.wireguard-tools
        ];
      };
  };
}
