# Network Engineering Role: CLI packet/routing diagnostics, GNS3 server, WireGuard, and optional GUI analyzers
{ den, ... }:
{
  den.aspects.roles.network = {
    includes = [
      den.aspects.roles.network.cli
    ];

    cli = {
      includes = with den.aspects.applications.network; [
        wireguard
        mtr
        doggo
        rustnet
        diagnostics
        wireshark.cli
        gns3.server
      ];
    };

    gui = {
      includes = with den.aspects.applications.network; [
        den.aspects.roles.network.cli
        wireshark.gui
        gns3.gui
        winbox
      ];
    };
  };
}
