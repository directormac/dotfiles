# Core Networking, Firewall & NetworkManager Aspect
{ lib, den, ... }:
let
  hasWifiSecret = builtins.pathExists wifiSecretAgeFile;
  repoRoot = ../../..;
  wifiSecretAgeFile = repoRoot + "/.secrets/wifi.env.age";
in
{
  den.aspects.core.networking = {
    nixos =
      {
        config,
        lib,
        pkgs,
        host,
        ...
      }:
      let
        hasWifiSecretConfig = (config ? age) && (config.age.secrets ? wifi-env);
      in
      {
        environment.systemPackages =
          lib.optionals ((host ? hasAspect) && host.hasAspect den.aspects.roles.workstation)
            [
              pkgs.networkmanagerapplet
            ];

        networking = {
          firewall = {
            allowedTCPPortRanges = [
              {
                from = 1714;
                to = 1764;
              }
            ];

            allowedTCPPorts = [
              22
              80
              443
              445
              59010
              59011
              8080
            ];

            allowedUDPPortRanges = [
              {
                from = 1714;
                to = 1764;
              }
            ];

            allowedUDPPorts = [
              137
              138
              59010
              59011
            ];

            enable = lib.mkDefault true;
          };

          hosts = {
            "192.168.66.100" = [ "fileserver" ];
          };

          nameservers = [
            "1.1.1.1"
            "8.8.8.8"
          ];

          # =========================================================================
          # DECLARATIVE NETWORKING GUIDE (NetworkManager & NixOS)
          # =========================================================================
          #
          # 1. ADDING WI-FI PROFILES WITH SECRETS (agenix):
          #    - Add password to secret store: `agenix -e .secrets/wifi.env.age`
          #    - Define: `WIFI_PASSWORD_<SSID>="secret-passphrase"`
          #    - In `ensureProfiles.profiles`, reference as `$WIFI_PASSWORD_<SSID>`
          #      under `wifi-security.psk`. NetworkManager expands environment files
          #      supplied via `ensureProfiles.environmentFiles`.
          #
          # 2. PRIORITY & FAILOVER ARCHITECTURE:
          #    - `autoconnect-priority`: Controls which interface NM activates first.
          #        100 = Primary Ethernet (Wired)
          #         50 = Standard Wi-Fi (Home / Work)
          #         20 = Portable hotspot / Emergency fallback
          #    - `route-metric`: Kernel route preference (lower metric = preferred).
          #        100 = Wired default route
          #        500 = Split-tunnel VPN / WireGuard
          #        600 = Wi-Fi default route
          #    - Dynamic Failover: `settings.connectivity` probes the check URL every 15s.
          #      If Ethernet loses upstream internet, NM slaps a +20000 metric penalty
          #      onto Wired (100 -> 20100). Wi-Fi (metric 600) immediately takes over.
          #      When Wired recovers, NM restores metric 100 with zero manual intervention.
          #    - Same-Subnet Rule: Never assign the identical static IP to both Ethernet
          #      and Wi-Fi on the same subnet (e.g. 192.168.66.251 on both). Doing so
          #      poisons the router's ARP table and breaks incoming packet delivery.
          #
          # 3. ADDING WIREGUARD / VPN PROFILES (NetworkManager):
          #    - Profiles can be added to `ensureProfiles.profiles."wg0"`:
          #        connection = {
          #          id = "wg0";
          #          type = "wireguard";
          #          interface-name = "wg0";
          #          autoconnect = false;
          #        };
          #        wireguard = {
          #          private-key = "$WIREGUARD_PRIVATE_KEY";
          #          listen-port = 51820;
          #        };
          #        "wireguard-peer.<PEER_PUBLIC_KEY>" = {
          #          endpoint = "vpn.example.com:51820";
          #          allowed-ips = "10.0.0.0/24;192.168.88.0/24;";
          #          persistent-keepalive = 25;
          #        };
          #        ipv4 = {
          #          address1 = "10.0.0.2/24";
          #          method = "manual";
          #          route-metric = 500;
          #        };
          #
          # 4. MIKROTIK ROUTEROS INTEGRATION:
          #    - WinBox GUI: Configured in `modules/aspects/applications/network/winbox.nix`.
          #    - MNDP (MikroTik Neighbor Discovery) & MAC-WinBox: Uses UDP port 5678
          #      and TCP 8291. Automatically opened by `programs.winbox.openFirewall = true`.
          #    - 802.1Q VLAN Sub-interfaces (Trunking to MikroTik bridge):
          #        "vlan10" = {
          #          connection = { id = "vlan10"; type = "vlan"; interface-name = "enp6s0.10"; };
          #          vlan = { id = 10; parent = "enp6s0"; };
          #          ipv4 = { method = "auto"; };
          #        };
          # =========================================================================

          networkmanager = {
            settings = {
              connectivity = {
                enabled = true;
                interval = 15;
                response = "NetworkManager is online";
                timeout = 5;
                uri = "http://nmcheck.gnome.org/check_network_status.txt";
              };
            };

            enable = lib.mkDefault true;

            ensureProfiles = {
              environmentFiles = lib.optional hasWifiSecretConfig config.age.secrets.wifi-env.path;

              profiles = {
                "Wired" = {
                  connection = {
                    autoconnect = true;
                    autoconnect-priority = 100;
                    id = "Wired";
                    type = "ethernet";
                  };

                  ipv4 = {
                    address1 = "192.168.66.251/24";
                    dns = "192.168.66.1;1.1.1.1;8.8.8.8;";
                    gateway = "192.168.66.1";
                    method = "manual";
                    route-metric = 100;
                  };

                  ipv6 = {
                    addr-gen-mode = "stable-privacy";
                    method = "auto";
                    route-metric = 100;
                  };
                };
              }
              // lib.optionalAttrs hasWifiSecretConfig {
                "MKRA" = {
                  connection = {
                    autoconnect = true;
                    autoconnect-priority = 50;
                    id = "MKRA";
                    type = "wifi";
                  };

                  ipv4 = {
                    address1 = "192.168.66.252/24";
                    dns = "192.168.66.1;1.1.1.1;";
                    gateway = "192.168.66.1";
                    method = "manual";
                    route-metric = 600;
                  };

                  ipv6 = {
                    addr-gen-mode = "stable-privacy";
                    method = "auto";
                    route-metric = 600;
                  };

                  wifi = {
                    mode = "infrastructure";
                    ssid = "MKRA";
                  };

                  wifi-security = {
                    auth-alg = "open";
                    key-mgmt = "wpa-psk";
                    psk = "$WIFI_PASSWORD_MKRA";
                  };
                };

                "PAGE" = {
                  connection = {
                    autoconnect = true;
                    autoconnect-priority = 50;
                    id = "PAGE";
                    type = "wifi";
                  };

                  ipv4 = {
                    address1 = "192.168.123.251/24";
                    dns = "192.168.123.1;1.1.1.1;";
                    gateway = "192.168.123.1";
                    method = "manual";
                    route-metric = 600;
                  };

                  ipv6 = {
                    addr-gen-mode = "stable-privacy";
                    method = "auto";
                    route-metric = 600;
                  };

                  wifi = {
                    mode = "infrastructure";
                    ssid = "PAGE";
                  };

                  wifi-security = {
                    auth-alg = "open";
                    key-mgmt = "wpa-psk";
                    psk = "$WIFI_PASSWORD_PAGE";
                  };
                };
              };
            };
          };
        };

        programs.ssh.extraConfig = ''
          Host github.com
            Hostname ssh.github.com
            Port 443
            User git
        '';

        services.resolved = {
          enable = lib.mkDefault true;
        };
      };

    persist.directories = [
      "/etc/NetworkManager/system-connections"
      "/var/lib/NetworkManager"
    ];

    secrets = lib.optionalAttrs hasWifiSecret {
      wifi-env = {
        mode = "0400";
        rekeyFile = wifiSecretAgeFile;
      };
    };
  };
}
