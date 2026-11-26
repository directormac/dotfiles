# Hardware & Local LAN Services Role: physical device drivers, power management, printing, and disk monitoring
{ den, ... }:
{
  den.aspects.roles.hardware = {
    includes = with den.aspects; [
      # Physical Hardware Foundations
      hardware.bluetooth
      hardware.graphics
      hardware.power
      hardware.sensors

      # Local LAN & Hardware Daemons
      services.avahi
      services.printing
      services.samba
      services.smartd
    ];
  };
}
