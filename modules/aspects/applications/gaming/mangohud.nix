# MangoHud Performance Overlay Aspect
{
  den.aspects.applications.gaming.mangohud = {
    homeManager = {
      programs.mangohud = {
        enable = true;

        settings = {
          blacklist = [
            "steamwebhelper"
            "genus_helper"
            "a2tools-dps-meter"
            "mpv"
          ];

          core_load = false;
          cpu_mhz = true;
          cpu_power = true;
          # CPU
          cpu_stats = true;
          cpu_temp = true;
          cpu_text = "CPU";
          # System
          fps = true;

          fps_limit = [
            0
            60
            144
            165
            240
          ];

          fps_limit_method = "late";
          frame_timing = true;
          frametime = true;
          gl_vsync = 1;
          gpu_core_clock = true;
          gpu_mem_clock = true;
          gpu_power = true;
          gpu_stats = true;
          gpu_temp = true;
          gpu_text = "GPU";
          # Start hidden; toggle visibility on demand with Shift_R+F10
          no_display = true;
          present_mode = true;
          ram = true;
          show_fps_limit = true;
          # GPU
          throttling_status = true;
          # Keybinds
          toggle_fps_limit = "Control_R+F10";
          toggle_hud = "Shift_R+F10";
          toggle_hud_position = "Shift_L+F10";
          toggle_preset = "Alt_R+F10";
          vram = true;
          vsync = 2;
        };

        # Never inject globally into non-game Vulkan/OpenGL windows (e.g. genus_helper);
        # rely on explicit `mangohud <cmd>` or per-launcher toggles (Steam sets MANGOHUD=1).
        enableSessionWide = false;

        settingsPerApplication = {
          mpv = {
            no_display = true;
          };
        };
      };

      stylix.targets.mangohud.enable = true;
    };
  };
}
