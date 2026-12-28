# Vesktop (Nixcord) Discord Client Aspect
{
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs = {
    nixcord = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:4evy/nixcord";
    };
  };

  den.aspects.applications.messaging.vesktop = {
    homeManager =
      { config, ... }:
      let
        stylixExtraCss = ''
          /* Override Stylix mapping blurple to base0B (green) -> use Mauve */
          :root {
            --blurple-50: var(--base0D) !important;
            --button-positive-background: var(--base0D) !important;
          }
          path[fill^="rgba(88, 101, 242, 1)"] {
            fill: var(--base0D) !important;
          }
        '';
        stylixThemeBody = config.stylix.targets.vesktop.themeBody or "";
      in
      {
        imports = lib.optionals (inputs ? nixcord) [
          inputs.nixcord.homeModules.nixcord
        ];

        programs.nixcord = lib.mkIf (inputs ? nixcord) {
          enable = true;

          config = {
            enabledThemes = lib.optional (stylixThemeBody != "") "stylix.css";

            plugins = {
              biggerStreamPreview.enable = true;
              fakeNitro.enable = true;
              hideMedia.enable = true;

              moonlight = {
                betterCodeblocks = {
                  enable = true;
                  lineNumbers = false;
                };

                callTimer.enable = true;
              };

              pictureInPicture.enable = true;
              showHiddenChannels.enable = true;
            };

            themes = lib.optionalAttrs (stylixThemeBody != "") {
              stylix = stylixThemeBody + stylixExtraCss;
            };

            useQuickCss = true;
          };

          discord.electron = {
            enable = true;
            clientMod = "moonlight";
          };

          quickCss = "body { --font-primary: monospace; }";
          vesktop.enable = true;
        };

        # stylix.targets.nixcord is temporarily omitted because upstream Stylix
        # still reads programs.nixcord.discord.equicord.enable, which 4evy/nixcord
        # turned into an undefaulted legacy option. Keep targets.vesktop enabled to
        # compute themeBody and feed it directly into programs.nixcord.config.themes.
        stylix.targets.vesktop.enable = true;
      };

    persistHome.directories = [
      ".config/discord"
      ".config/moonlight-mod"
      ".config/vesktop"
      ".config/Vencord"
    ];
  };
}
