# OpenCode AI Coding Agent Aspect
{
  lib,
  den,
  inputs,
  ...
}:
{
  den.aspects.applications.dev.ai.opencode = {
    homeManager =
      {
        config,
        pkgs,
        host ? { },
        ...
      }:
      let
        hasStylix = (host ? hasAspect) && host.hasAspect den.aspects.desktop.stylix;
        llmPkgs = pkgs.llm-agents or (inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system} or { });
      in
      {

        home.file.".config/opencode/opencode.json" = {
          force = true;
          source = config.lib.dots.link "opencode/opencode.json";
        };

        home.packages = lib.attrValues (
          lib.filterAttrs (_: v: v != null) {
            inherit (llmPkgs)
              opencode2
              ;
          }
        );

        programs.opencode = lib.mkIf (llmPkgs ? opencode) (
          {
            enable = true;
            mutableSettings = true;
            package = llmPkgs.opencode;
            web.enable = true;
          }
          // lib.optionalAttrs hasStylix {
            # Stylix still sets legacy OpenCode 1 `programs.opencode.tui`; clear it
            # and point OpenCode 2's `cli.json` layer at Stylix's generated theme.
            cli.theme = {
              mode = if config.stylix.polarity == "either" then "system" else config.stylix.polarity;
              name = "stylix";
            };

            tui = lib.mkForce { };
          }
        );

      }
      // lib.optionalAttrs hasStylix {
        stylix.targets.opencode.enable = true;
      };

    persistHome.directories = [
      ".opencode"
      ".local/share/opencode"
      ".local/state/opencode"
      ".config/opencode"
      ".config/ai.opencode.desktop"
    ];
  };
}
