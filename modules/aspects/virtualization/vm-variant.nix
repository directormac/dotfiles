# Virtualization VM-Variant Aspect: QEMU test VM environment configuration
{
  den,
  ...
}:
let
  installer = variant: {
    nixos =
      {
        lib,
        modulesPath,
        ...
      }:
      {
        imports = [
          "${modulesPath}/installer/cd-dvd/installation-cd-${variant}.nix"
        ];

        # The installer CD profile defaults ZFS support on (profiles/base.nix),
        # but nixpkgs currently marks zfs-kernel broken for kernel 7.3, which
        # fails evaluation. The test VM never installs to ZFS, so opt out.
        # Use mkForce because profiles/base.nix sets zfs via mkDefault true.
        boot.supportedFilesystems.zfs = lib.mkForce false;
        # The installer CD profile sets root initialHashedPassword = "" (installation-device.nix),
        # which collides with the user aspect's initialPassword fallback.
        users.users.root.initialHashedPassword = lib.mkForce null;
      };
  };
in
{
  den.aspects.virtualization.vm-bootable = {
    gui = installer "graphical-base";
    tui = installer "minimal";
  };

  den.aspects.virtualization.vm-variant = {
    nixos =
      { lib, ... }:
      {
        virtualisation.vmVariant = {
          fileSystems."/cache" = lib.mkVMOverride {
            options = [
              "defaults"
              "mode=755"
            ];

            device = "none";
            fsType = "tmpfs";
            neededForBoot = true;
          };

          # In a test VM, provide tmpfs backings for /persist and /cache so impermanence
          # bind mounts function cleanly without requiring physical host disks.
          fileSystems."/persist" = lib.mkVMOverride {
            options = [
              "defaults"
              "mode=755"
            ];

            device = "none";
            fsType = "tmpfs";
            neededForBoot = true;
          };

          # Enable SSH inside test VMs for remote access testing
          services.openssh = {
            enable = true;

            settings = {
              PasswordAuthentication = true;
              PermitRootLogin = "yes";
            };
          };

          # Ensure artifex and root have initialPassword in VM for SSH testing without conflicting with hashedPasswordFile
          users.users.artifex = {
            hashedPasswordFile = lib.mkVMOverride null;
            initialPassword = lib.mkVMOverride "12345";
          };

          users.users.root = {
            hashedPasswordFile = lib.mkVMOverride null;
            initialHashedPassword = lib.mkVMOverride null;
            initialPassword = lib.mkVMOverride "12345";
          };

          virtualisation = {
            cores = lib.mkDefault 4;

            forwardPorts = [
              {
                from = "host";
                guest.port = 22;
                host.port = 2222;
              }
            ];

            graphics = lib.mkDefault true;
            memorySize = lib.mkDefault 4096;
          };

          virtualisation.qemu.enableSharedMemory = true;

          # Mount live dotfiles directory and development worktrees from the host into the VM
          # Preserves exact paths for git worktrees while providing ~/.dotfiles fallback
          virtualisation.sharedDirectories = {
            code = {
              source = "\"\${CODE_DIR:-$HOME/Code}\"";
              target = "/home/artifex/Code";
            };

            dotfiles = {
              source = "\"\${DOTFILES_DIR:-$PWD}\"";
              target = "/home/artifex/.dotfiles";
            };
          };
        };
      };

    gui.includes = with den.aspects; [
      virtualization.vm-variant
      virtualization.vm-bootable.gui
      virtualization.xfce-desktop
    ];

    tui.includes = with den.aspects; [
      virtualization.vm-variant
      virtualization.vm-bootable.tui
    ];
  };

  den.aspects.virtualization.xfce-desktop.nixos =
    { lib, ... }:
    {
      services.displayManager = {
        enable = true;
        defaultSession = lib.mkDefault "xfce";
      };

      services.xserver = {
        enable = true;

        desktopManager = {
          xfce.enable = true;
          xterm.enable = false;
        };
      };
    };
}
