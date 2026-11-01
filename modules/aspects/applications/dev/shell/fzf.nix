# FZF Fuzzy Finder Aspect
{ den, ... }:
{
  den.aspects.applications.dev.shell.fzf = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        host ? { },
        ...
      }:
      let
        hasStylix = (host ? hasAspect) && host.hasAspect den.aspects.desktop.stylix;
        palette =
          if hasStylix && (config ? lib) && (config.lib ? stylix) then
            config.lib.stylix.colors.withHashtag
          else
            {
              base03 = "#45475a";
              base05 = "#cdd6f4";
              base06 = "#f5e0dc";
              base07 = "#b4befe";
              base08 = "#f38ba8";
              base0E = "#cba6f7";
            };
      in
      {
        home.packages = [ pkgs.fzf ];

        programs.fzf = {
          enable = true;

          changeDirWidget = {
            command = "fd --type d --strip-cwd-prefix --hidden --no-ignore --follow --exclude .git";
            options = [ ];
          };

          colors = with palette; {
            bg = lib.mkForce "-1";
            "bg+" = lib.mkForce "-1";
            border = lib.mkDefault base03;
            fg = lib.mkForce base05;
            "fg+" = lib.mkForce base05;
            gutter = lib.mkDefault "-1";
            header = lib.mkForce base08;
            hl = lib.mkForce base08;
            "hl+" = lib.mkForce base08;
            info = lib.mkForce base0E;
            label = lib.mkDefault base05;
            marker = lib.mkForce base07;
            pointer = lib.mkForce base0E;
            prompt = lib.mkForce base0E;
            query = lib.mkDefault base06;
            spinner = lib.mkForce base06;
          };

          defaultOptions = [
            "--layout=reverse"
            "--prompt='> '"
            "--marker='>'"
            "--pointer='◆'"
            "--scrollbar='│'"
            "--gutter=' '"
            "--preview-border='line'"
            "--border='none'"
            "--separator='─'"
            "--padding='1'"
            "--highlight-line"
          ];

          enableBashIntegration = true;
          enableZshIntegration = true;

          fileWidget = {
            command = "fd --type f --strip-cwd-prefix --hidden --no-ignore --follow --exclude .git";
            options = [ ];
          };

          historyWidget = {
            command = null;

            options = [
              "--layout=reverse"
              "--bind 'ctrl-y:execute-silent(echo -n {2..} | wl-copy)+abort'"
              "--color header:italic"
              "--header 'Press CTRL-Y to copy command into clipboard'"
            ];
          };

          tmux.enableShellIntegration = true;
        };

      }
      // lib.optionalAttrs hasStylix {
        stylix.targets.fzf.enable = lib.mkDefault true;
      };
  };
}
