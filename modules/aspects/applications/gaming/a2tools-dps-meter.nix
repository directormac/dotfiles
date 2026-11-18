# AION2 DPS meter with a capability wrapper for passive packet capture.
_: {
  den.aspects.applications.gaming.a2tools-dps-meter = {
    # Packet capture needs CAP_NET_RAW, so this must be a system wrapper.
    nixos =
      { pkgs, ... }:
      let
        a2toolsPkg = pkgs.local.a2tools-dps-meter or pkgs.a2tools-dps-meter;
      in
      {
        environment.systemPackages = [ a2toolsPkg ];

        # /run/wrappers/bin is prepended to PATH, so the desktop entry's
        # `Exec=a2tools-dps-meter` picks the capability-wrapped binary.
        security.wrappers.a2tools-dps-meter = {
          capabilities = "cap_net_raw+ep";
          group = "root";
          owner = "root";
          source = "${a2toolsPkg}/bin/a2tools-dps-meter";
        };
      };

    # Tauri's app_data_dir() is ~/.local/share/<identifier> on Linux.
    persistHome.directories = [
      ".local/share/com.a2tools.dps-meter"
    ];
  };
}
