# Core Boot & Kernel Aspect
{ den, ... }:
{
  den.aspects.core.boot = {
    nixos =
      {
        lib,
        pkgs,
        host,
        ...
      }:
      {
        boot = {
          consoleLogLevel = lib.mkDefault 0;

          initrd = {
            kernelModules = [
              "amdgpu"
              "i915"
            ];
          };

          kernel.sysctl."kernel.perf_event_paranoid" = 0;
          kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

          kernelParams = [
            "quiet"
            "rd.udev.log_level=3"
            "rd.systemd.show_status=auto"
          ];

          loader = {
            efi.canTouchEfiVariables = lib.mkDefault true;

            systemd-boot = {
              configurationLimit = lib.mkDefault 10;
              enable = lib.mkDefault true;
            };

            timeout = lib.mkDefault 3;
          };

          plymouth.enable = lib.mkDefault (
            (host ? hasAspect) && host.hasAspect den.aspects.roles.workstation
          );
        };

        # Upstream systemd-machined.service is D-Bus activatable via
        # org.freedesktop.machine1 but omits Requires/After=systemd-machined.socket.
        # During systemd upgrades, D-Bus activation can start the service before
        # switch-to-configuration starts the socket, causing systemd to refuse
        # starting systemd-machined.socket ("already active, refusing", exit 4).
        systemd.services.systemd-machined = {
          after = [ "systemd-machined.socket" ];
          overrideStrategy = "asDropin";
          requires = [ "systemd-machined.socket" ];
        };
      };
  };
}
