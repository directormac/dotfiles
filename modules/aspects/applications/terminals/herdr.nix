# Herdr Desktop App & Herdr Core Leaf Aspect
{
  den,
  ...
}:
{
  den.aspects.applications.terminals.herdr = {
    nixos =
      { pkgs, ... }:
      let
        herdrAppPkg = pkgs.local.herdr-app or pkgs.herdr-app;
        herdrCorePkg = pkgs.local.herdr-core or pkgs.herdr-core;
      in
      {
        environment.systemPackages = [
          herdrAppPkg
          herdrCorePkg
        ];
      };

    homeManager =
      { pkgs, ... }:
      let
        herdrAppPkg = pkgs.local.herdr-app or pkgs.herdr-app;
        herdrCorePkg = pkgs.local.herdr-core or pkgs.herdr-core;
      in
      {
        home.packages = [
          herdrAppPkg
          herdrCorePkg
        ];
      };

    persistHome.directories = [
      ".config/herdr-app"
      ".config/herdr-core"
      ".local/share/herdr-app"
    ];
  };

  # Convenience alias for the desktop app
  den.aspects.applications.terminals.herdr-app = den.aspects.applications.terminals.herdr;
}
