# GNS3 Network Simulator & Lifecycle Management Aspect (Server and GUI variants)
{ den, ... }:
{
  den.aspects.applications.network.gns3 = {
    includes = [
      den.aspects.applications.network.gns3.gui
    ];

    gui = {
      includes = [
        den.aspects.applications.network.gns3.server
      ];

      nixos =
        {
          lib,
          pkgs,
          ...
        }:
        let
          gns3-wrapped = pkgs.symlinkJoin {
            name = "gns3-wrapped";
            paths = [ pkgs.gns3-gui ];

            postBuild = ''
              rm $out/bin/gns3
              cat <<'EOF' > $out/bin/gns3
              #!${pkgs.bash}/bin/bash
              set -eo pipefail

              GNS3_DATA_DIR="$HOME/.gns3"
              GNS3_CONFIG_DIR="''${XDG_CONFIG_HOME:-$HOME/.config}/GNS3/${gns3Version}"
              GNS3_SERVER_CONF="$GNS3_CONFIG_DIR/gns3_server.conf"
              GNS3_SERVER_PID="$GNS3_CONFIG_DIR/gns3_server.pid"
              GNS3_GUI_PID="$GNS3_CONFIG_DIR/gns3_gui.pid"

              mkdir -p "$GNS3_DATA_DIR" "$GNS3_CONFIG_DIR"

              # Seed mutable local server config so GNS3 stores data in ~/.gns3 instead of ~/GNS3
              if [ ! -s "$GNS3_SERVER_CONF" ]; then
                printf '%s\n' \
                  '[Server]' \
                  "projects_path = $GNS3_DATA_DIR/projects" \
                  "images_path = $GNS3_DATA_DIR/images" \
                  "symbols_path = $GNS3_DATA_DIR/symbols" \
                  "configs_path = $GNS3_DATA_DIR/configs" \
                  "appliances_path = $GNS3_DATA_DIR/appliances" \
                  'ubridge_path = /run/wrappers/bin/ubridge' \
                  > "$GNS3_SERVER_CONF"
              fi

              cleanup() {
                if [ -f "$GNS3_GUI_PID" ]; then
                  gui_pid=$(cat "$GNS3_GUI_PID" 2>/dev/null || true)
                  if [ -n "$gui_pid" ] && kill -0 "$gui_pid" 2>/dev/null; then
                    return 0
                  fi
                fi
                if [ -f "$GNS3_SERVER_PID" ]; then
                  pid=$(cat "$GNS3_SERVER_PID" 2>/dev/null || true)
                  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
                    kill "$pid" 2>/dev/null || true
                  fi
                fi
              }
              trap cleanup EXIT INT TERM HUP

              # Put /run/wrappers/bin first so ubridge resolves to the capability-wrapped binary
              export PATH="/run/wrappers/bin:${
                lib.makeBinPath [
                  pkgs.gns3-server
                  pkgs.ubridge
                  pkgs.vpcs
                  pkgs.dynamips
                  pkgs.wireshark
                  pkgs.qemu_kvm
                  pkgs.inetutils
                ]
              }:$PATH"

              "${pkgs.gns3-gui}/bin/gns3" "$@"
              EOF
              chmod +x $out/bin/gns3
            '';
          };
          gns3Version = lib.versions.majorMinor pkgs.gns3-gui.version;
        in
        {
          environment.systemPackages = [
            gns3-wrapped
          ];
        };

      persistHome.directories = [
        ".config/GNS3"
        ".gns3"
      ];
    };

    server = {
      nixos =
        {
          lib,
          pkgs,
          ...
        }:
        {
          environment.systemPackages = [
            pkgs.gns3-server
            pkgs.ubridge
            pkgs.vpcs
            pkgs.dynamips
            pkgs.inetutils
          ];

          # Allow wheel users to start/stop the on-demand gns3-server service without password prompt
          security.polkit.extraConfig = ''
            polkit.addRule(function(action, subject) {
              if (action.id == "org.freedesktop.systemd1.manage-units" &&
                  action.lookup("unit") == "gns3-server.service" &&
                  subject.isInGroup("wheel")) {
                return polkit.Result.YES;
              }
            });
          '';

          services.gns3-server = {
            enable = true;
            dynamips.enable = true;
            ubridge.enable = true;
            vpcs.enable = true;
          };

          # Do not start gns3-server on boot; it runs on-demand
          systemd.services.gns3-server.wantedBy = lib.mkForce [ ];
        };

      persist.directories = [
        "/var/lib/gns3"
      ];
    };
  };
}
