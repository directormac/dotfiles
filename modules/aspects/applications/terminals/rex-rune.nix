# Rex Rune Native Linux Client Leaf Aspect (connects to local & Tailscale Rex servers)
{
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs = {
    rex-rune = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:shuv1337/rex-rune";
    };
  };

  den.aspects.applications.terminals.rex-rune = {
    homeManager =
      { pkgs, ... }:
      let
        rexRunePkg =
          if inputs ? rex-rune then
            inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.rex-rune
              or inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.default
          else
            null;
      in
      {
        home.packages = lib.optional (rexRunePkg != null) rexRunePkg;
      };

    persistHome.directories = [
      ".config/rex-rune"
      ".local/share/rex-rune"
    ];
  };
}
