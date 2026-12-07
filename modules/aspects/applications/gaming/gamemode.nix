# GameMode Performance Optimizer Aspect
{
  den.aspects.applications.gaming.gamemode = {
    nixos = {
      programs.gamemode = {
        enable = true;

        settings = {
          # DMS DND, idle inhibit, and power profiles are managed per-window via
          # refcounted tags in config/hypr/gaming.lua so gamemoderun doesn't clash with them.
          general = {
            renice = 10;
          };
        };
      };
    };
  };
}
