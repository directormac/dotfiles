# Polyglot Development Role: aggregates AI agents, web stack, language toolchains, and optional GUI IDEs
{ config, den, ... }:
{
  den.aspects.roles.dev = {
    includes =
      with den.aspects;
      [
        roles.agent
        roles.web
      ]
      ++ (with den.aspects.applications; [
        # Additional Terminal Editors
        dev.editor.neovim-mdkite
        dev.editor.neovim-org
        dev.editor.helix

        # Additional Multiplexers
        dev.mux.zellij
        dev.mux.tuios

        # Polyglot Language Toolchains & Runtimes
        dev.lang.go
        dev.lang.rust
        dev.lang.elixir
        dev.lang.lua
        dev.lang.nix
        dev.lang.python
        dev.lang.cc
        dev.lang.shell
        dev.lang.markdown
        dev.lang.data
        dev.lang.kdl
        dev.lang.grammars

        # Additional Dev Tools
        dev.tools.devbox
        dev.shell.lazyrsync
      ]);

    gui = {
      includes = with den.aspects.applications; [
        dev.editor.codium.default
        dev.editor.codium.antigravity
        dev.editor.doom-emacs
        dev.editor.zed
        dev.security.bitwarden.gui
        dev.ai.vox
        shell.superfile
      ];
    };
  };

  den.schema.flake-parts.includes = [ config.den.aspects.roles.dev ];
}
