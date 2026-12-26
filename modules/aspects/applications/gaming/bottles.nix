# Bottles Wine Prefix Manager Aspect
{
  den.aspects.applications.gaming.bottles = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          (pkgs.bottles.override { removeWarningPopup = true; })
        ];
      };

    # gnustep-base fails configure with GCC 16 (`-fconstant-string-class`);
    # reuse the identical unar 1.10.8 build from nixpkgs-stable for bottles/patool.
    nixpkgs-overlays = _: [
      (final: prev: {
        unar = final.stable.unar or prev.unar;
      })
    ];

    persistHome.directories = [
      ".local/share/bottles"
    ];
  };
}
