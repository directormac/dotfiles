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
      };
  };
}
