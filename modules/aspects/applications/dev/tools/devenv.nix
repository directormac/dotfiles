# Devenv
{
  lib,
  inputs,
  ...
}:
{
  flake-file = {

    inputs = {
      devenv.url = "github:cachix/devenv";
      mk-shell-bin.url = "github:rrbutani/nix-mk-shell-bin";
      nix2container.url = "github:nlewo/nix2container";
    };

    nixConfig = {
      extra-substituters = [
        "https://devenv.cachix.org"
      ];

      extra-trusted-public-keys = [
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
      ];
    };
  };

  den.aspects.applications.dev.tools.devenv = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.devenv
        ];

        nix.settings = {
          extra-substituters = [
            "https://devenv.cachix.org"
          ];

          extra-trusted-public-keys = [
            "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
          ];
        };
      };

    homeManager =
      { config, ... }:
      {

        programs.devenv = {
          enable = true;
          enableBashIntegration = true;
          enableZshIntegration = true;
        };

        xdg.configFile."devenv/config.yaml".source = config.lib.dots.link "devenv/config.yaml";

      };

    cacheHome.directories = [
      ".local/share/devenv"
    ];

    # Use devenv's upstream flake package (pre-built on devenv.cachix.org) so
    # nixpkgs-unstable libgit2 bumps don't break nixpkgs' nix-fetchers build.
    nixpkgs-overlays =
      _:
      lib.optionals (inputs ? devenv) [
        (final: prev: {
          devenv =
            inputs.devenv.packages.${final.stdenv.hostPlatform.system}.devenv
              or inputs.devenv.packages.${final.stdenv.hostPlatform.system}.default or prev.devenv;
        })
      ];
  };
}
