# Crossmacro
# https://github.com/alper-han/CrossMacro
{ lib, ... }:
{
  den.aspects.applications.gaming.crossmacro = {
    settings = {
      users = lib.mkOption {
        default = [ ];
        description = "Users permitted to access CrossMacro. Defaults to all declared users on the host.";
        type = lib.types.listOf lib.types.str;
      };
    };

    nixos =
      {
        host ? null,
        lib,
        ...
      }:
      let
        cfg = host.settings.applications.gaming.crossmacro or { users = [ ]; };
        hostUsers = if host ? users && host.users != { } then builtins.attrNames host.users else [ ];
        targetUsers = if cfg.users != [ ] then cfg.users else hostUsers;
      in
      {
        services.crossmacro = {
          enable = lib.mkDefault true;
          users = targetUsers;
        };
      };

    persistHome.directories = [
      ".config/crossmacro"
      ".local/share/crossmacro"
    ];
  };
}
