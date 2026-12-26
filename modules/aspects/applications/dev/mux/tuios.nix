# TUIOS Terminal UI Operating System Multiplexer Aspect
{
  lib,
  inputs,
  ...
}:
let
  mkTuiosPkg =
    system:
    if inputs ? tuios then
      let
        rawPkg = inputs.tuios.packages.${system}.tuios or inputs.tuios.packages.${system}.default or null;
      in
      if rawPkg != null then
        rawPkg.overrideAttrs (old: {
          # TestAShellThatRunsAScriptIsAProgramTheRestartStops probes child
          # processes within a 100ms window and flakes inside the Nix build sandbox.
          checkFlags = (old.checkFlags or [ ]) ++ [
            "-skip=^TestAShellThatRunsAScriptIsAProgramTheRestartStops$"
          ];
        })
      else
        null
    else
      null;
in
{
  flake-file.inputs = {
    tuios.url = "github:Gaurav-Gosain/tuios";
  };

  den.aspects.applications.dev.mux.tuios = {
    nixos =
      { pkgs, ... }:
      let
        tuiosPkg = mkTuiosPkg pkgs.stdenv.hostPlatform.system;
      in
      {
        environment.systemPackages = lib.optional (tuiosPkg != null) tuiosPkg;
      };

    homeManager =
      {
        config,
        pkgs,
        ...
      }:
      let
        tuios-tmux-shim = pkgs.writeShellScriptBin "tuios-tmux-shim" ''
          set -euo pipefail
          if [ -z "''${TUIOS_SESSION:-}" ] && [ -z "''${TMUX:-}" ]; then
            SOCKET="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/tuios/tmux/socket"
            if [ -S "$SOCKET" ]; then
              SHIM_DIR="''${XDG_DATA_HOME:-$HOME/.local/share}/tuios/tmux-bin"
              mkdir -p "$SHIM_DIR"
              ln -sf "$(command -v tuios)" "$SHIM_DIR/tmux"
              exec "$SHIM_DIR/tmux" -S "$SOCKET" "$@"
            fi
          fi
          exec tuios tmux-shim "$@"
        '';
        tuiosPkg = mkTuiosPkg pkgs.stdenv.hostPlatform.system;
      in
      {
        home.file.".config/tuios" = {
          recursive = true;
          source = config.lib.dots.link "tuios";
        };

        home.packages = lib.optionals (tuiosPkg != null) [
          tuiosPkg
          tuios-tmux-shim
        ];
      };

    persistHome.directories = [
      ".local/share/tuios"
      ".local/state/tuios"
    ];
  };
}
