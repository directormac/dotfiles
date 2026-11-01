# Wireshark & TShark Network Protocol Analyzer Aspect (CLI and GUI variants)
{ den, ... }:
{
  den.aspects.applications.network.wireshark = {
    includes = [
      den.aspects.applications.network.wireshark.gui
    ];

    cli = {
      nixos =
        { lib, pkgs, ... }:
        {
          programs.wireshark = {
            enable = true;
            package = lib.mkDefault pkgs.tshark;
          };
        };

      persistHome.directories = [
        ".config/wireshark"
      ];
    };

    gui = {
      includes = [
        den.aspects.applications.network.wireshark.cli
      ];

      nixos =
        { pkgs, ... }:
        {
          programs.wireshark.package = pkgs.wireshark;
        };
    };
  };
}
