# Host "sandbox": Lightweight isolated testbed host for rapid VM testing
{
  den,
  ...
}:
{
  den.aspects.sandbox = {
    includes = with den.aspects; [
      # Bare server base (core OS, SSH/Tailscale, tmux, herdr, neovim, btop, git, zsh)
      roles.default

      # Selective workload roles (assign per host use-case)
      roles.agent
      roles.web
      roles.network.cli

      # Dynamic binary execution & QEMU testbed support
      applications.gaming.nix-ld
      virtualization.vm-variant.tui
      (den.batteries.vm-autologin "artifex")
    ];

    description = "NixOS Sandbox Server & VM Testbed";
  };

  den.hosts.x86_64-linux.sandbox = {
    description = "NixOS Sandbox Server & VM Testbed";
    users.artifex = { };
  };
}
