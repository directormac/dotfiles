# WireGuard Tools Aspect
{
  den.aspects.applications.productivity.wireguard = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.wireguard-tools
        ];
      };
  };
}
