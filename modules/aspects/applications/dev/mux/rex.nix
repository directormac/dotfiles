# Rex Terminal Multiplexer Leaf Aspect (preview channel + host Tailscale Serve integration)
{
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs = {
    rex = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";
    };
  };

  den.aspects.applications.dev.mux.rex = {
    settings = {
      enableTailscaleServe = lib.mkOption {
        default = true;
        description = "Expose the Rex login server over the host's existing Tailscale daemon via Tailscale Serve";
        type = lib.types.bool;
      };

      tailscalePrincipals = lib.mkOption {
        default = [ "tailscale:*" ];
        description = "Tailscale principal keys allowed to connect to the host's primary account via Rex login-server";
        type = lib.types.listOf lib.types.str;
      };

      tailscaleServePort = lib.mkOption {
        default = 7297;
        description = "Tailscale Serve HTTPS port for Rex (Rex CLI & Rex Rune auto-discover 443 and 7297)";
        type = lib.types.port;
      };
    };

    nixos =
      {
        config,
        host ? null,
        ...
      }:
      let
        cfg =
          host.settings.applications.dev.mux.rex or {
            enableTailscaleServe = true;
            tailscalePrincipals = [ "tailscale:*" ];
            tailscaleServePort = 7297;
          };
        hostUsers = if host != null && host ? users then builtins.attrNames host.users else [ ];
        primaryUser = if hostUsers != [ ] then builtins.head hostUsers else "artifex";
      in
      {
        imports = lib.optionals (inputs ? rex) [
          inputs.rex.nixosModules.default
        ];
      }
      // lib.optionalAttrs (inputs ? rex) {
        services.rex.loginServer = {
          enable = lib.mkDefault true;
          accounts.${primaryUser}.principals = lib.mkDefault cfg.tailscalePrincipals;
          defaults = lib.mkDefault (lib.genAttrs cfg.tailscalePrincipals (_: primaryUser));
          socketActivation = lib.mkDefault true;

          tailscaleServe = {
            enable = lib.mkDefault (cfg.enableTailscaleServe && config.services.tailscale.enable);
            httpsPort = lib.mkDefault cfg.tailscaleServePort;
          };
        };

        virtualisation.vmVariant = {
          services.rex.loginServer.tailscaleServe.enable = lib.mkVMOverride false;
        };
      };

    homeManager = _: {
      imports = lib.optionals (inputs ? rex) [
        inputs.rex.homeManagerModules.default
      ];

      programs.rex = lib.mkIf (inputs ? rex) {
        enable = true;
      };

      # Personal systemd user service (`X-SwitchMethod = "keep-old"` by default in
      # upstream module so rebuilds never drop live sessions; pairs with linger = true).
      services.rex = lib.mkIf (inputs ? rex) {
        enable = true;
      };
    };

    persistHome.directories = [
      ".config/rex"
      ".local/share/rex"
      ".local/state/rex"
    ];
  };
}
