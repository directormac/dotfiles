# Zen Browser Leaf Aspect
{
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs = {
    nur.url = "github:nix-community/NUR";

    zen-browser = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:0xc000022070/zen-browser-flake";
    };
  };

  den.aspects.applications.browsers.zen = {
    nixos =
      { ... }:
      {
        imports = lib.optionals (inputs ? nur) [
          inputs.nur.modules.nixos.default
        ];
      };

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        common = import ./_common { inherit pkgs; };
        zenSpaces = config.programs.zen-browser.profiles.default.spaces;
      in
      {
        imports = lib.optionals (inputs ? zen-browser) [
          inputs.zen-browser.homeModules.beta
        ];

        programs.zen-browser = lib.mkIf (inputs ? zen-browser) {
          inherit (common) nativeMessagingHosts;
          inherit (common) policies;
          enable = true;

          env = {
            MOZ_ENABLE_WAYLAND = "1";
          };

          profiles.default = {
            inherit (common) search;

            settings = common.sessionSettings // {
              "browser.tabs.insertAfterCurrent" = false;
              "browser.tabs.insertAfterCurrentExceptPinned" = false;
              "browser.tabs.insertRelatedAfterCurrent" = false;
              "browser.tabs.warnOnClose" = false;
              "extensions.allowPrivateBrowsingByDefault" = true;
              "gfx.webrender.all" = true;
              "permissions.default.local-network" = 2;
              # Permission blocks for local network port-scanning
              "permissions.default.loopback-network" = 2;
              "zen.theme.border-radius" = 0;
              "zen.theme.content-element-seperation" = 0;
              "zen.theme.hide-unified-extensions-button" = true;
              "zen.ui.migration.compact-mode-button-added" = true;
              "zen.urlbar.behavior" = "float";
              "zen.view.compact.animate-sidebar" = false;
              "zen.view.compact.enable-at-startup" = true;
              "zen.view.compact.hide-tabbar" = true;
              "zen.view.compact.hide-toolbar" = true;
              "zen.view.show-newtab-button-top" = false;
              "zen.view.sidebar-expanded" = false;
              "zen.view.use-single-toolbar" = false;
              "zen.welcome-screen.seen" = true;
              "zen.workspaces.continue-where-left-off" = true;
              "zen.workspaces.natural-scroll" = true;
            };

            containers = { };
            containersForce = true;
            extensionButtons = common.extensions.extensionButtons;

            extensions = {
              settings = common.extensions.settings;
              packages = common.extensions.packages;
            };

            keyboardShortcuts =
              # Ctrl+1 through Ctrl+9: Switch Zen spaces
              (map (i: {
                id = "zen-workspace-switch-${toString i}";
                key = toString i;

                modifiers = {
                  alt = false;
                  control = true;
                  shift = false;
                  meta = false;
                };
              }) (lib.range 1 9))
              # Alt+1 through Alt+8: Switch to tabs 1-8
              ++ (map (i: {
                id = "key_selectTab${toString i}";
                key = toString i;

                modifiers = {
                  alt = true;
                  control = false;
                  shift = false;
                  meta = false;
                };
              }) (lib.range 1 8))
              # Alt+9: Switch to last tab (tab 9)
              ++ [
                {
                  id = "key_selectLastTab";
                  key = "9";

                  modifiers = {
                    alt = true;
                    control = false;
                    shift = false;
                    meta = false;
                  };
                }
              ]
              ++ [
                {
                  id = "zen-compact-mode-toggle";
                  key = "c";

                  modifiers = {
                    alt = true;
                    control = true;
                  };
                }
                {
                  id = "zen-compact-mode-show-sidebar";
                  key = "s";

                  modifiers = {
                    alt = true;
                    control = true;
                  };
                }
                {
                  disabled = true;
                  id = "key_quitApplication";
                }
                {
                  id = "key_reload";
                  key = "r";
                  modifiers.control = true;
                }
                {
                  id = "key_reload_skip_cache";
                  key = "r";

                  modifiers = {
                    control = true;
                    shift = true;
                  };
                }
              ];

            liveFolders = {
              "Code Signal" = {
                collapsed = true;
                feedUrl = "https://codesignal.com/feed/";
                kind = "rss";
                position = 403;
                workspace = zenSpaces."Read".id;
              };

              "Dev.to" = {
                collapsed = true;
                feedUrl = "https://dev.to/feed";
                kind = "rss";
                position = 402;
                workspace = zenSpaces."Read".id;
              };

              "Hacker News" = {
                collapsed = true;
                feedUrl = "https://hnrss.org/newest";
                kind = "rss";
                position = 401;
                workspace = zenSpaces."Read".id;
              };

              "Mozilla Hacks" = {
                collapsed = true;
                feedUrl = "https://hacks.mozilla.org/feed/";
                kind = "rss";
                position = 404;
                workspace = zenSpaces."Read".id;
              };

              "My issues" = {
                collapsed = true;
                github.authorMe = true;
                kind = "github:issues";
                position = 402;
                workspace = zenSpaces."Dev".id;
              };

              "Pull requests" = {
                collapsed = true;

                github = {
                  assignedMe = true;
                  authorMe = true;
                  reviewRequested = true;
                };

                kind = "github:pull-requests";
                position = 401;
                workspace = zenSpaces."Dev".id;
              };
            };

            mods = [
              "253a3a74-0cc4-47b7-8b82-996a64f030d5" # Floating History
              "7190e4e9-bead-4b40-8f57-95d852ddc941" # Tab title fixes
              "803c7895-b39b-458e-84f8-a521f4d7a064" # Hide Inactive Workspaces
              "906c6915-5677-48ff-9bfc-096a02a72379" # Floating Status Bar
              "c8d9e6e6-e702-4e15-8972-3596e57cf398" # Zen Back Forward
              "d8b79d4a-6cba-4495-9ff6-d6d30b0e94fe" # Better Active Tab
              "b0f635d7-c3bf-4709-af68-4712f0e5b2e56" # Cleaner Bookmark Menu
              "context-menu-icons"
            ];

            presets.catppuccin = {
              enable = true;
              accent = "Mauve";
              flavor = "Mocha";
            };

            spaceRouting = {
              defaultExternalRoute = "most-recent-space";
              force = true;

              routes = {
                "codesignal" = {
                  matchType = "contains";
                  openIn = zenSpaces."Read".id;
                  reference = "codesignal.com";
                };

                "dev.to" = {
                  matchType = "contains";
                  openIn = zenSpaces."Read".id;
                  reference = "dev.to";
                };

                # "google-search" = {
                #   matchType = "regex";
                #   openIn = "most-recent-space";
                #   reference = "^https?://(www\\.)?google\\.[a-z.]+(/|$|search|\\?)";
                # };
                #
                # "google-services" = {
                #   matchType = "regex";
                #   openIn = zenSpaces."Personal".id;
                #   reference = "^https?://(?!(www|gemini)\\.)([a-zA-Z0-9_-]+\\.)+google\\.[a-z.]+";
                # };

                "hacker-news" = {
                  matchType = "contains";
                  openIn = zenSpaces."Read".id;
                  reference = "news.ycombinator.com";
                };

                "hacks-mozilla" = {
                  matchType = "contains";
                  openIn = zenSpaces."Read".id;
                  reference = "hacks.mozilla.org";
                };

                "hnrss" = {
                  matchType = "contains";
                  openIn = zenSpaces."Read".id;
                  reference = "hnrss.org";
                };

                "medium" = {
                  matchType = "contains";
                  openIn = zenSpaces."Read".id;
                  reference = "medium.com";
                };
              };
            };

            spaces = {
              "Dev" = {
                icon = "👨‍💻";

                pins = {
                  "Dotfiles" = {
                    position = 300;
                    url = "https://github.com/directormac/dotfiles";
                  };

                  "Github" = {
                    position = 100;
                    url = "https://github.com";
                  };
                };

                position = 2000;
              };

              "Media" = {
                icon = "📺";
                position = 6000;
              };

              "Personal" = {
                icon = "🏠";

                pins = {
                  "Email" = {
                    position = 100;
                    url = "https://inbox.purelymail.com";
                  };

                  "Gmail" = {
                    position = 200;
                    url = "https://mail.google.com";
                  };

                  "Messenger" = {
                    position = 300;
                    url = "https://messenger.com";
                  };
                };

                position = 1000;
              };

              "Read" = {
                icon = "📖";
                position = 5000;
              };

              "Scratchpad 1" = {
                icon = "📝";
                position = 3000;
              };

              "Scratchpad 2" = {
                icon = "🗒️";
                position = 4000;
              };
            };

            spacesForce = true;

            userChrome =
              # css
              ''
                @import "catppuccin/userChrome.css";

                /* Better Find Bar Native Styles */
                ${common.findbarCss}

                /* Disable Rounded Corners */
                :root {
                  --zen-webview-border-radius: 0 !important;
                }

                #zen-workspaces-button .subviewbutton:not([active="true"]) {
                  display: none !important;
                }

                #zen-workspaces-button:hover .subviewbutton:not([active="true"]) {
                  display: flex !important;
                }

                @media not (-moz-pref("theme.nosidebarscrollbar.before125b")) {
                  scrollbox:nth-child(5) {
                    scrollbar-width: none !important;
                  }
                }

                @media (-moz-pref("theme.nosidebarscrollbar.before125b")) {
                  #zen-tabs-wrapper {
                    scrollbar-width: none !important;
                  }
                }

                #tabbrowser-tabpanels:not([zen-split-view="true"]) {
                  padding-left: 0px !important;
                  padding-right: 0px !important;
                }

                #urlbar {
                  @media -moz-pref("mod.ivaon.urlbar.hide_results", "0") {
                    &:not([usertyping], [searchmode])>.urlbarView {
                      display: none !important;
                    }
                  }
                  #urlbar-results div.urlbarView-row[row-selectable][type="top_site"] {
                    @media -moz-pref("mod.ivaon.urlbar.hide_results", "0"), -moz-pref("mod.ivaon.urlbar.hide_results", "1") {
                      & {
                        display: none !important;
                      }
                    }
                    @media -moz-pref("mod.ivaon.urlbar.hide_results", "2") {
                      &:not([pinned]) {
                        display: none !important;
                      }
                    }
                  }
                }
              '';

            userContent = ''
              @import "catppuccin/userContent.css";
            '';
          };

          profiles.default.presets.betterfox.enable = true;
          setAsDefaultBrowser = true;
        };

        stylix.targets.zen-browser = {
          enable = false;
          profileNames = [ "default" ];
        };
      };

    cacheHome.directories = [
      ".cache/zen"
    ];

    persistHome.directories = [
      ".config/zen"
    ];
  };

}
