# GNS3 Network Simulator & Lifecycle Management Aspect
{
  den.aspects.applications.productivity.gns3 = {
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
          nativeBuildInputs = [ pkgs.makeWrapper ];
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
        services.gns3-server = {
          enable = true;
          ubridge.enable = true;
          vpcs.enable = true;
          dynamips.enable = true;
        };

        # Do not start gns3-server on boot; it runs only on-demand when GNS3 is open
        systemd.services.gns3-server.wantedBy = lib.mkForce [ ];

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

        environment.systemPackages = [
          gns3-wrapped
          pkgs.gns3-server
          pkgs.ubridge
          pkgs.vpcs
          pkgs.dynamips
          pkgs.inetutils
        ];
      };

    persistHome.directories = [
      ".config/GNS3"
      "GNS3"
    ];

    persist.directories = [
      "/var/lib/gns3"
    ];
  };
}
