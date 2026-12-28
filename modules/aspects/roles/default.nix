# Base Server & Fleet Role: core OS leaves, SSH/Tailscale, tmux/herdr session management, editors, and CLI/TUI essentials
{ den, ... }:
{
  den.aspects.roles.default = {
    includes = with den.aspects; [
      # Core System Leaves
      core.boot
      core.documentation
      core.locale
      core.mounts
      core.networking
      core.nix
      core.nixpkgs
      core.nh
      core.security
      core.users

      # Base Input Handling
      hardware.input

      # Fleet Connectivity & Remote Access
      services.openssh
      services.tailscale
      applications.dev.security.ssh
      applications.dev.security.gpg
      applications.dev.security.sops
      applications.dev.security.bitwarden.cli

      # Multiplexers & Remote Machine Session Management
      applications.dev.mux.tmux
      applications.dev.mux.herdr
      applications.dev.mux.rex
      applications.dev.mux.sesh
      applications.dev.mux.sessions
      # applications.dev.mux.workmux

      # Core Editors, Git & Project Environment
      applications.dev.editor.neovim
      applications.dev.editor.vim
      applications.dev.git.git
      applications.dev.git.github
      applications.dev.git.lazygit
      applications.dev.tools.direnv
      applications.dev.tools.treefmt

      # Core Shell, Monitoring & File Navigation
      applications.shell.zsh
      applications.shell.carapace
      applications.shell.cli-utils
      applications.shell.yazi
      applications.dev.shell.btop
      applications.dev.shell.fzf
      applications.dev.shell.zoxide
      applications.dev.shell.starship
      applications.dev.shell.bat
      applications.dev.shell.television
      applications.dev.shell.vivid
      applications.dev.shell.fastfetch
      applications.dev.shell.tealdeer
    ];
  };
}
