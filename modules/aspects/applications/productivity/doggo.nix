# Doggo DNS Client Aspect
{
  den.aspects.applications.productivity.doggo = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.doggo
        ];
      };
  };
}
