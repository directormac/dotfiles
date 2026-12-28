# GitHub CLI Aspect
{
  den.aspects.applications.dev.git.github = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        syncNixAccessTokens = pkgs.writeShellApplication {
          name = "gh-nix-access-tokens";

          runtimeInputs = with pkgs; [
            coreutils
            gh
            gnugrep
          ];

          text = ''
            runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
            token_file="$runtime_dir/nix-access-tokens.conf"
            nix_conf_dir="${config.xdg.configHome}/nix"
            nix_conf="$nix_conf_dir/nix.conf"
            include_line="!include $token_file"

            mkdir -p "$nix_conf_dir"
            if [ -f "$nix_conf" ] && grep -Eq '^[[:space:]]*(extra-)?access-tokens[[:space:]]*=[[:space:]]*github\.com=[^[:space:]]+[[:space:]]*$' "$nix_conf"; then
              tmp_conf="$(mktemp "$nix_conf_dir/nix.conf.XXXXXX")"
              chmod 0600 "$tmp_conf"
              grep -Ev '^[[:space:]]*(extra-)?access-tokens[[:space:]]*=[[:space:]]*github\.com=[^[:space:]]+[[:space:]]*$' "$nix_conf" > "$tmp_conf" || true
              mv -f "$tmp_conf" "$nix_conf"
            fi
            if [ ! -f "$nix_conf" ] || ! grep -qxF "$include_line" "$nix_conf"; then
              printf '%s\n' "$include_line" >> "$nix_conf"
            fi

            if token="$(gh auth token 2>/dev/null)"; then
              token="$(printf '%s' "$token" | tr -d '[:space:]')"
            else
              token=""
            fi

            if [ -n "$token" ]; then
              tmp="$(mktemp "$runtime_dir/nix-access-tokens.conf.XXXXXX")"
              chmod 0600 "$tmp"
              printf 'extra-access-tokens = github.com=%s\n' "$token" > "$tmp"
              mv -f "$tmp" "$token_file"
            else
              rm -f "$token_file"
            fi
          '';
        };
      in
      {
        home.packages = [
          syncNixAccessTokens
        ];

        programs.gh = {
          enable = true;

          settings = {
            git_protocol = "ssh";
          };

          extensions = with pkgs; [
            gh-dash
            gh-f
            gh-s
            gh-stack
            gh-markdown-preview
          ];

          gitCredentialHelper = {
            enable = true;
          };
        };

        systemd.user.services.gh-nix-access-tokens = {
          Install = {
            WantedBy = [ "graphical-session.target" ];
          };

          Service = {
            ExecStart = lib.getExe syncNixAccessTokens;
            Type = "oneshot";
          };

          Unit = {
            After = [ "graphical-session.target" ];
            Description = "Sync GitHub CLI keyring token into ephemeral Nix access-tokens config";
          };
        };
      };

    persistHome.directories = [
      ".config/gh"
      ".config/gh-dash"
      ".local/share/gh"
      ".local/state/gh"
    ];
  };
}
