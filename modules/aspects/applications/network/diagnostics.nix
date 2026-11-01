# CLI Network Diagnostics & Packet Inspection Tools Aspect
{
  den.aspects.applications.network.diagnostics = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          dnsutils
          ethtool
          inetutils
          ipcalc
          iperf3
          nmap
          socat
          tcpdump
        ];
      };
  };
}
