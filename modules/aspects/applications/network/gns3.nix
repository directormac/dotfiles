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
            nativeBuildInputs = [ pkgs.makeWrapper ];
            paths = [ pkgs.gns3-gui ];

            postBuild = ''
              rm $out/bin/gns3
              cat <<'EOF' > $out/bin/gns3
              #!${pkgs.bash}/bin/bash
              set -eo pipefail

              cleanup() {
                if systemctl is-active --quiet gns3-server.service 2>/dev/null; then
                  systemctl stop gns3-server.service 2>/dev/null || true
                fi
                pkill -u "$UID" -x gns3server 2>/dev/null || true
              }
              trap cleanup EXIT INT TERM HUP

              # Ensure on-demand gns3-server service is active while GNS3 is open
              if systemctl list-unit-files gns3-server.service &>/dev/null; then
                systemctl start gns3-server.service 2>/dev/null || true
              fi

              export PATH="${
                lib.makeBinPath [
                  pkgs.gns3-server
                  pkgs.ubridge
                  pkgs.vpcs
                  pkgs.dynamips
                  pkgs.wireshark
                  pkgs.qemu_kvm
                  pkgs.inetutils
                ]
              }:/run/wrappers/bin:$PATH"

              "${pkgs.gns3-gui}/bin/gns3" "$@"
              EXIT_CODE=$?
              cleanup
              exit $EXIT_CODE
              EOF
              chmod +x $out/bin/gns3
            '';
          };
        in
        {
          environment.systemPackages = [
            gns3-wrapped
          ];
        };

      persistHome.directories = [
        ".config/GNS3"
        "GNS3"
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
