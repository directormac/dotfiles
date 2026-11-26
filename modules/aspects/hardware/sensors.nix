# Hardware Sensors Aspect: lm_sensors for CPU, board, VRM and fan telemetry
{
  den.aspects.hardware.sensors = {
    nixos =
      { pkgs, ... }:
      {
        # Super I/O drivers for motherboard fan RPM and rails. Whichever driver
        # matches the board's chip binds; the other simply finds no device.
        boot.kernelModules = [
          "nct6775"
          "it87"
        ];

        environment.systemPackages = [ pkgs.lm_sensors ];
      };
  };
}
