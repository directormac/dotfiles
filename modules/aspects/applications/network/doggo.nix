# Doggo DNS Client Aspect
{
  den.aspects.applications.network.doggo = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.doggo
        ];
      };
  };
}
