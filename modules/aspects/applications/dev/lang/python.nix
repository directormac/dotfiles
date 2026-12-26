# Nix Developer Tools Aspect
{
  den.aspects.applications.dev.lang.python = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          # Wrap python3 to omit its Sphinx HTML `doc` output, which fails on
          # Sphinx 9.2 (`tools/static/search_scorer.js` missing) when
          # `documentation.doc.enable = true`.
          (buildEnv {
            name = "python3-nodoc";
            paths = [ python3 ];
          })
          uv
        ];
      };

    cacheHome.directories = [
      ".cache/uv"
      ".local/share/uv"
    ];
  };
}
