# Hyprland Wayland Compositor Leaf Aspect
{
  lib,
  ...
}:
{
  den.aspects.desktop.hyprland = {
    settings = {
      cardDevice = lib.mkOption {
        default = null;
        description = "Primary or multi-GPU device string (e.g. /dev/dri/card2:/dev/dri/card1)";
        type = lib.types.nullOr lib.types.str;
      };

      enableUWSM = lib.mkOption {
        default = true;
        description = "Enable UWSM session wrapper for Hyprland";
        type = lib.types.bool;
      };
    };

    nixos =
      {
        lib,
        pkgs,
        host ? null,
        ...
      }:
      let
        cfg =
          host.settings.desktop.hyprland or host.settings.core.hyprland or {
            cardDevice = null;
            enableUWSM = true;
          };
      in
      {
        environment.sessionVariables = lib.mkIf (cfg.cardDevice != null) {
          AQ_DRM_DEVICES = cfg.cardDevice;
        };

        environment.systemPackages = with pkgs; [
          wl-clipboard
          wlr-randr
          brightnessctl
          playerctl
          xdg-utils
          xhost
        ];

        programs.hyprland = {
          enable = lib.mkDefault true;
          withUWSM = lib.mkDefault cfg.enableUWSM;
          xwayland.enable = lib.mkDefault true;
        };

        programs.uwsm.enable = lib.mkDefault cfg.enableUWSM;

        virtualisation.vmVariant = {
          environment.sessionVariables = {
            HYPRLAND_IS_VM = "1";
            HYPRLAND_MOD = "ALT";
          };

          services.xserver.desktopManager.xterm.enable = false;
        };
      };

    homeManager =
      {
        config,
        pkgs,
        ...
      }:
      let
        gameOverrideMenu = pkgs.writeShellApplication {
          name = "game-override-menu";

          runtimeInputs = with pkgs; [
            coreutils
            gawk
            jq
          ];

          text = ''
            file="''${XDG_DATA_HOME:-$HOME/.local/share}/hyprland/game-overrides.tsv"
            mkdir -p "$(dirname "$file")"
            touch "$file"

            toast() {
              local title="$1"
              local body="$2"
              if command -v dms >/dev/null 2>&1; then
                dms ipc call toast infoWith "$title" "$body" "" gaming || true
              elif command -v notify-send >/dev/null 2>&1; then
                notify-send "$title" "$body" || true
              fi
            }

            pick_class() {
              local candidates
              candidates=$(
                {
                  hyprctl clients -j 2>/dev/null | jq -r '.[].class | select(length > 0)' || true
                  awk -F'\t' 'NF && $1 != "" { print $1 }' "$file"
                } | sort -u
              )

              if [ -z "$candidates" ]; then
                toast "Game Overrides" "No open windows or saved overrides found"
                exit 1
              fi

              printf '%s\n' "$candidates" | dms dmenu \
                --icon sports_esports \
                --prompt "Game Overrides:" \
                --mesg "Pick a window class to configure" \
                --no-custom \
                --disable-history \
                --sync
            }

            class=""
            if [ "''${1:-}" = "--pick" ]; then
              class=$(pick_class) || exit 0
            elif [ -n "''${1:-}" ]; then
              class="$1"
            else
              class=$(hyprctl activewindow -j 2>/dev/null | jq -r '.class // empty' || true)
              if [ -z "$class" ]; then
                class=$(pick_class) || exit 0
              fi
            fi

            if [ -z "$class" ]; then
              exit 0
            fi

            flags=$(CLASS="$class" awk -F'\t' '$1 == ENVIRON["CLASS"] { print $2; exit }' "$file")

            has_game=0
            has_tearing=0
            has_no_vrr=0
            [[ ",$flags," == *",game,"* ]] && has_game=1
            [[ ",$flags," == *",tearing,"* ]] && has_tearing=1
            [[ ",$flags," == *",no_vrr,"* ]] && has_no_vrr=1

            write_flags() {
              local new_flags="$1"
              local tmp
              tmp=$(mktemp "$file.XXXXXX")
              CLASS="$class" awk -F'\t' '$1 != ENVIRON["CLASS"]' "$file" > "$tmp"
              if [ -n "$new_flags" ]; then
                printf '%s\t%s\n' "$class" "$new_flags" >> "$tmp"
              fi
              mv "$tmp" "$file"
            }

            mark() {
              if [ "$1" -eq 1 ]; then
                printf '[x]'
              else
                printf '[ ]'
              fi
            }

            while true; do
              active_indices=()
              [ "$has_game" -eq 1 ] && active_indices+=("0")
              [ "$has_tearing" -eq 1 ] && active_indices+=("1")
              [ "$has_no_vrr" -eq 1 ] && active_indices+=("2")

              dmenu_args=(
                --icon sports_esports
                --prompt "Overrides: $class"
                --mesg "Toggle options, then Save & Reload (changes apply on next launch; tearing disables VRR)"
                --format i
                --no-custom
                --disable-history
                --sync
              )

              if [ "''${#active_indices[@]}" -gt 0 ]; then
                IFS=,
                active_csv="''${active_indices[*]}"
                unset IFS
                dmenu_args+=(--active "$active_csv")
              fi

              idx=$(
                printf '%s\n' \
                  "$(mark "$has_game") Tag: game — Performance, DND, fullscreen opts" \
                  "$(mark "$has_tearing") Tag: tearing — Includes game + immediate tearing (no VRR)" \
                  "$(mark "$has_no_vrr") Rule: no_vrr — Disable VRR for this window" \
                  "✓  Save & Reload Hyprland" \
                  "✕  Clear all overrides" |
                  dms dmenu "''${dmenu_args[@]}"
              ) || exit 0

              case "$idx" in
                0)
                  if [ "$has_game" -eq 1 ]; then
                    has_game=0
                  else
                    has_game=1
                    has_tearing=0
                  fi
                  ;;
                1)
                  if [ "$has_tearing" -eq 1 ]; then
                    has_tearing=0
                  else
                    has_tearing=1
                    has_game=0
                    has_no_vrr=0
                  fi
                  ;;
                2)
                  if [ "$has_no_vrr" -eq 1 ]; then
                    has_no_vrr=0
                  elif [ "$has_tearing" -eq 1 ]; then
                    toast "Game Overrides" "tearing already disables VRR"
                  else
                    has_no_vrr=1
                  fi
                  ;;
                3)
                  out=()
                  [ "$has_game" -eq 1 ] && out+=("game")
                  [ "$has_tearing" -eq 1 ] && out+=("tearing")
                  [ "$has_no_vrr" -eq 1 ] && out+=("no_vrr")
                  out_csv=""
                  if [ "''${#out[@]}" -gt 0 ]; then
                    IFS=,
                    out_csv="''${out[*]}"
                    unset IFS
                  fi
                  write_flags "$out_csv"
                  hyprctl reload >/dev/null 2>&1 || true
                  toast "Game Overrides" "$class -> ''${out_csv:-none}"
                  exit 0
                  ;;
                4)
                  write_flags ""
                  hyprctl reload >/dev/null 2>&1 || true
                  toast "Game Overrides" "Cleared overrides for $class"
                  exit 0
                  ;;
              esac
            done
          '';
        };
      in
      {
        home.packages = with pkgs; [
          gameOverrideMenu
          hyprlauncher
          hyprland-qt-support
          hyprland-preview-share-picker
        ];

        xdg.configFile."hypr".source = config.lib.dots.link "hypr";

        xdg.configFile."hyprland-preview-share-picker".source =
          config.lib.dots.link "hyprland-preview-share-picker";

        xdg.desktopEntries.game-override-menu = {
          categories = [
            "Game"
            "Settings"
          ];

          comment = "Manage Hyprland game/tearing/no_vrr window overrides via DMS";
          exec = "game-override-menu --pick";
          icon = "input-gaming";
          name = "Game Overrides";
          terminal = false;
        };
      };

    persistHome.directories = [
      ".local/share/hyprland"
    ];
  };

}
