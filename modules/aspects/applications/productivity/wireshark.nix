# Wireshark Network Protocol Analyzer Aspect
{
  den.aspects.applications.productivity.wireshark = {
    nixos =
      { pkgs, ... }:
      {
        programs.wireshark = {
          enable = true;
          package = pkgs.wireshark;
        };
      };

    persistHome.directories = [
      ".config/wireshark"
    ];
  };
}
