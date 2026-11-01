# RustNet Network Traffic Monitor TUI Aspect
{
  den.aspects.applications.network.rustnet = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.rustnet
        ];
      };
  };
}
