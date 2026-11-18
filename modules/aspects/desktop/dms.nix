# DankMaterialShell (DMS) Desktop Environment Leaf Aspect
{
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs = {
    dankcalendar = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:duxlabs-dev/dux-calendar";
    };

    danksearch = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:duxlabs-dev/dux-search";
    };

    dfiles = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:duxlabs-dev/dux-files";
    };

    dgop = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:duxlabs-dev/dux-gop";
    };

    dms = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:duxlabs-dev/dux-shell";
    };

    dms-plugin-registry.url = "github:duxlabs-dev/dux-plugin-registry";
  };

  den.aspects.desktop.dms = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages =
          (lib.optionals (inputs ? dgop) [
            inputs.dgop.packages.${pkgs.stdenv.hostPlatform.system}.default
          ])
          ++ (with pkgs; [
            matugen
            xwayland-satellite
            gpu-screen-recorder
            amdgpu_top
            evtest
            libinput
          ])
          ++ [
            # dmenu compatibility wrapper backed by DMS
            (pkgs.writeShellScriptBin "dmenu" ''
              exec dms dmenu "$@"
            '')
          ];

        security.pam.services.dankshell = { };
      };

    homeManager =
      { config, pkgs, ... }:
      let
        dmsDir = ../../../config/DankMaterialShell;
        dmsFiles = if builtins.pathExists dmsDir then builtins.readDir dmsDir else { };
        linkDank =
          name: _:
          if
            builtins.elem name [
              "plugins"
              "plugin_settings.json"
            ]
          then
            { }
          else
            {
              ".config/dms/${name}".source = config.lib.dots.link "DankMaterialShell/${name}";
            };
      in
      {
        home.file = lib.concatMapAttrs linkDank dmsFiles;

        home.sessionVariables = {
          ANTIGRAVITY_QUOTA_METHOD = "v1internal:fetchAvailableModels";
        };

        imports =
          (lib.optionals (inputs ? dms) [
            inputs.dms.homeModules.dank-material-shell
          ])
          ++ (lib.optionals (inputs ? dfiles) [
            inputs.dfiles.homeModules.dux-files
          ])
          ++ (lib.optionals (inputs ? danksearch) [
            inputs.danksearch.homeModules.default
          ])
          ++ (lib.optionals (inputs ? dankcalendar) [
            inputs.dankcalendar.homeModules.default
          ])
          ++ (lib.optionals (inputs ? dms-plugin-registry) [
            inputs.dms-plugin-registry.nixosModules.default
          ]);

        programs.dank-calendar = lib.mkIf (inputs ? dankcalendar) {
          enable = true;

          package =
            inputs.dankcalendar.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
              (_old: {
                vendorHash = "sha256-0dhVy8BNTRrNo1cFAVlR80yaUMqa2PCNbx4cYl04g9g=";
              });
        };

        programs.dank-material-shell = lib.mkIf (inputs ? dms) {
          enable = true;
          enableAudioWavelength = true;
          enableCalendarEvents = true;
          enableDynamicTheming = true;
          enableSystemMonitoring = true;
          enableVPN = true;
          managePluginSettings = true;

          plugins = {
            aiOverviewControl = {
              enable = true;

              settings = {
                costCurrency = "USD";
                pillMode = "custom";
                pillProviders = "antigravity,pi";
                pillShowNames = "true";
                pillTooltip = "true";
                providerSelection = "antigravity,pi";
                refreshInterval = "120000";
                showAntigravityModelDetails = "true";
              };
            };

            ambientSound.enable = true;
            amdGpuMonitor.enable = true;

            bitwarden = {
              enable = true;
              src = lib.mkForce (pkgs.local.dms-plugin-bitwarden or pkgs.dms-plugin-bitwarden);
            };

            calculator.enable = true;
            dankActions.enable = true;
            dankGifSearch.enable = true;
            dankHooks.enable = true;

            dankKDEConnect = {
              enable = true;

              settings = {
                deviceImageMap = "{}";
                selectedDeviceId = "047094e50a2c402a9ade83d15ac02e08";
              };
            };

            dankLauncherKeys = {
              enable = true;

              settings = {
                noTrigger = true;

                providers = [
                  "hyprland"
                  "yazi"
                  "neovim"
                  "tmux"
                  "ghostty"
                  "kitty"
                  "zsh"
                  "herdr"
                  "vim"
                ];

                trigger = "";
              };
            };

            dankNotepadModule.enable = true;
            dankRssWidget.enable = true;

            dankStickerSearch = {
              enable = true;
              src = lib.mkForce ../../../config/dms-plugins/dankStickerSearch;
            };

            desktopAudioVisualizer = {
              enable = true;

              settings = {
                audioTarget = "all-outputs";
                barCount = 73;
                barRadius = 4;
                barSpacing = 0;
                channels = "mono";
                colorChoice = "catppuccin";
                opacity = 85;
                sensitivity = 100;
                vizMode = "curve-outline";
              };

              src = ../../../config/dms-plugins/desktopAudioVisualizer;
            };

            desktopLyricsWidget = {
              enable = true;

              settings = {
                activeLineBorderOpacity = 0;
                activeLinePillOpacity = 75;
                activeLinePillStyle = "none";
                backgroundOpacity = 0;
                borderOpacity = 0;
                cardRadius = 0;
                colorMode = "catppuccin";
                fontSize = 44;
                hideWhenNothingPlaying = true;
                lineCount = "5";
                textAlign = "center";
                textShadow = true;
              };

              src = ../../../config/dms-plugins/desktopLyricsWidget;
            };

            emojiLauncher = {
              enable = true;

              settings = {
                recentEmojis = "";
              };
            };

            lutrisLauncher = {
              enable = true;

              settings = {
                dateFormat = "relative";
                showHints = true;
              };
            };

            mediaDownloader = {
              enable = true;

              settings = {
                downloadPathAudio = "$HOME/Music";
                downloadPathVideo = "$HOME/Videos";
                embedMetadata = true;
                embedThumbnail = true;
                quickAudioFormat = "mp3";
                quickAudioQuality = "best";
                quickVideoFormat = "mp4";
                quickVideoRes = "1080p";
                sponsorBlock = true;
              };
            };

            quickCapture = {
              enable = true;

              settings = {
                "delete_screenshots_on_close" = false;
                "doneAction" = "clipboard";
                "export_compress" = true;
                "export_format" = "png";
                "includeCursor" = false;
                "menuRightClickAction" = "copy";
                "recordingFormat" = "mp4";
                "recordingFramerate" = "60";
                "recordingQuality" = "very_high";
                "recordingScreenTarget" = "focused";
                "resetLastRegion" = true;
                "skipConfirm" = true;
              };
            };

            screenkey = {
              enable = true;

              settings = {
                animationType = "none";
                charLimit = 20;
                clickThrough = true;
                fadeTimeout = 1500;
                fontSize = 24;
                historyLimit = 1;
                keycapStyle = "default";
                marginSize = 24;
                overlayOpacity = 90;
                position = "bottom_center";
                roundedKeycaps = true;
                showShortcuts = true;
                visualizerEnabled = true;
              };
            };

            voxtypeOverlay.enable = true;
          };

          systemd = {
            enable = true;
            restartIfChanged = true;
          };
        };

        programs.dsearch = lib.mkIf (inputs ? danksearch) {
          enable = true;
        };

        programs.dux-files = lib.mkIf (inputs ? dfiles) {
          enable = true;

          settings = {
            defaultView = "list";
            radiusStrength = 0;
            vimKeys = true;
          };

          portal = {
            enable = true;
            preferred = false;
          };

          systemd = {
            enable = true;
            restartIfChanged = true;
            target = "graphical-session.target";
          };
        };

        stylix.targets = {
          dank-calendar.enable = lib.mkDefault true;
        };

        systemd.user.sessionVariables = {
          ANTIGRAVITY_QUOTA_METHOD = "v1internal:fetchAvailableModels";
        };

        xdg.configFile."dfiles/bookmarks.json" = lib.mkIf (inputs ? dfiles) {
          force = true;

          source =
            let
              allCandidates =
                stdDirs
                ++ customBookmarks
                ++ [
                  {
                    label = "trash";
                    path = "trash:///";
                  }
                ];
              customBookmarks = map parseGtkBookmark gtkBookmarks;
              dedup =
                items:
                let
                  step =
                    acc: item:
                    if builtins.elem item.path acc.seen then
                      acc
                    else
                      {
                        list = acc.list ++ [ (item // { icon = item.icon or ""; }) ];
                        seen = acc.seen ++ [ item.path ];
                      };
                in
                (builtins.foldl' step {
                  list = [ ];
                  seen = [ ];
                } items).list;
              gtkBookmarks = config.gtk.gtk3.bookmarks;
              jsonFormat = pkgs.formats.json { };
              parseGtkBookmark =
                line:
                let
                  label = if labelParts != [ ] then lib.concatStringsSep " " labelParts else baseNameOf path;
                  labelParts = builtins.tail parts;
                  parts = lib.splitString " " raw;
                  path = builtins.head parts;
                  raw = lib.removePrefix "file://" line;
                in
                {
                  inherit path label;
                };
              stdDirs = [
                {
                  label = "recent";
                  path = "recent:///";
                }
                {
                  label = baseNameOf config.home.homeDirectory;
                  path = config.home.homeDirectory;
                }
              ]
              ++ lib.optional (userDirs.desktop != null) {
                label = "Desktop";
                path = userDirs.desktop;
              }
              ++ lib.optional (userDirs.documents != null) {
                label = "Documents";
                path = userDirs.documents;
              }
              ++ lib.optional (userDirs.download != null) {
                label = "Downloads";
                path = userDirs.download;
              }
              ++ lib.optional (userDirs.music != null) {
                label = "Music";
                path = userDirs.music;
              }
              ++ lib.optional (userDirs.pictures != null) {
                label = "Pictures";
                path = userDirs.pictures;
              }
              ++ lib.optional (userDirs.videos != null) {
                label = "Videos";
                path = userDirs.videos;
              }
              ++ lib.optional (userDirs.publicShare != null) {
                label = "Public";
                path = userDirs.publicShare;
              }
              # ++ lib.optional (userDirs.templates != null) {
              #   label = "Templates";
              #   path = userDirs.templates;
              # }
              ++ (lib.mapAttrsToList (_: path: {
                inherit path;
                label = baseNameOf path;
              }) (userDirs.extraConfig or { }));
              userDirs = config.xdg.userDirs;
            in
            jsonFormat.generate "dfiles-bookmarks.json" {
              bookmarks = dedup allCandidates;
              version = 2;
            };
        };
      };

    persistHome.directories = [
      ".config/danksearch"
      ".config/dfiles"
      ".config/dms"
      ".local/share/dankcal"
      ".local/state/dfiles"
      ".local/state/dms"
      ".local/state/dankcal"
    ];
  };

}
