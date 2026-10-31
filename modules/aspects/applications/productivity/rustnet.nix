# RustNet Network Traffic Monitor TUI Aspect
{
  den.aspects.applications.productivity.rustnet = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.rustnet
        ];
      };
  };
}
