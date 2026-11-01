# Hardware Bluetooth Aspect
{ den, ... }:
{
  den.aspects.hardware.bluetooth = {
    nixos =
      { lib, host, ... }:
      {
        hardware.bluetooth.enable = lib.mkDefault true;

        services.blueman.enable = lib.mkDefault (
          (host ? hasAspect) && host.hasAspect den.aspects.roles.workstation
        );
      };

    persist.directories = [
      "/var/lib/bluetooth"
    ];
  };
}
