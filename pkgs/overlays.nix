# This file defines overlays
{ inputs, ... }: {
  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: {
    # anydesk upstream binary crashes on launch with glibc 2.44 dl_main (SEGV_ACCERR)
    # when patchelf sets RPATH: patchelf expands .dynamic into a new LOAD segment
    # that overlaps with the read-only LOAD segment, leaving .dynamic mapped read-only.
    # To fix this, only patch the dynamic linker interpreter and provide libraries
    # via wrapProgram LD_LIBRARY_PATH. Also supply a domainname shim so `domainname -A`
    # succeeds quietly instead of failing on net-tools's domainname.
    anydesk = prev.anydesk.overrideAttrs (old: {
      buildInputs = old.buildInputs ++ [ final.pipewire ];

      postFixup = ''
        patchelf \
          --set-interpreter $(cat $NIX_CC/nix-support/dynamic-linker) \
          $out/bin/anydesk

        mkdir -p $out/libexec
        ln -s ${final.hostname}/bin/hostname $out/libexec/domainname

        wrapProgram $out/bin/anydesk \
          --prefix PATH : ${
            final.lib.makeBinPath [
              final.lsb-release
              final.pciutils
            ]
          } \
          --prefix PATH : $out/libexec \
          --prefix LD_LIBRARY_PATH : ${final.lib.makeLibraryPath (old.buildInputs ++ [ final.pipewire ])} \
          --prefix GDK_BACKEND : x11 \
          --suffix PATH : ${
            final.lib.makeBinPath [
              final.net-tools
            ]
          } \
          --set GTK_THEME Adwaita
      '';
    });

    collie = final.callPackage ./by-name/collie/package.nix { };

    herdr-app = final.callPackage ./by-name/herdr-app/package.nix {
      inherit (final) herdr-core;
    };

    herdr-core = final.callPackage ./by-name/herdr-core/package.nix { };

    hyprland-preview-share-picker = prev.hyprland-preview-share-picker.overrideAttrs (_old: rec {
      cargoHash = "sha256-4nd0X6Ii6pbpQgzFCw2yXhl2+C5FyqDsHtbzKNpGW5o=";

      src = final.fetchFromGitHub {
        fetchSubmodules = true;
        hash = "sha256-0yn7YG18SC6+h3vkJNDUda/esmBl6U1tu1LHIIXSknc=";
        owner = "WhySoBad";
        repo = "hyprland-preview-share-picker";
        tag = "v${version}";
      };

      version = "0.3.1";
    });

    # khal in nixpkgs declares `sphinxBuilders = [ "html" "man" ];`.
    # In nixpkgs with structuredAttrs enabled, bash arrays in .attrs.sh
    # cause sphinx-hook's `eval "__sphinxBuilders=($sphinxBuilders)"` to
    # expand only the first element `${sphinxBuilders[0]}` ("html"),
    # skipping the "man" builder entirely so the 'man' output is never produced.
    # Setting sphinxBuilders to a string ensures both builders are run.
    khal = prev.khal.overrideAttrs {
      sphinxBuilders = "html man";
    };

    llm-agents = (prev.llm-agents or { }) // {
      inherit (final) collie;
    };

    mermaid-cli =
      if inputs ? mermaid-rs-renderer then
        final.symlinkJoin {
          name = "mermaid-cli-${final.mermaid-rs-renderer.version or "rs"}";

          paths = [
            final.mermaid-rs-renderer
            (final.writeShellScriptBin "mmdc" ''
              set -euo pipefail

              args=()
              format="svg"

              while [[ $# -gt 0 ]]; do
                case "$1" in
                  -o|--output)
                    output="$2"
                    args+=("$1" "$2")
                    if [[ "$output" == *.png ]]; then
                      format="png"
                    elif [[ "$output" == *.svg ]]; then
                      format="svg"
                    fi
                    shift 2
                    ;;
                  -o=*|--output=*)
                    output="''${1#*=}"
                    args+=("$1")
                    if [[ "$output" == *.png ]]; then
                      format="png"
                    elif [[ "$output" == *.svg ]]; then
                      format="svg"
                    fi
                    shift
                    ;;
                  -e|--outputFormat)
                    format="$2"
                    shift 2
                    ;;
                  -e=*|--outputFormat=*)
                    format="''${1#*=}"
                    shift
                    ;;
                  -b|--backgroundColor)
                    shift 2
                    ;;
                  -b=*|--backgroundColor=*)
                    shift
                    ;;
                  -s|--scale)
                    shift 2
                    ;;
                  -s=*|--scale=*)
                    shift
                    ;;
                  *)
                    args+=("$1")
                    shift
                    ;;
                esac
              done

              exec "${final.mermaid-rs-renderer}/bin/mmdr" -e "$format" "''${args[@]}"
            '')
          ];

          meta = (final.mermaid-rs-renderer.meta or { }) // {
            mainProgram = "mmdc";
          };
        }
      else
        prev.mermaid-cli;

    # Upstream flake.nix still references deprecated stdenv.isLinux / stdenv.isDarwin;
    # override buildInputs using stdenv.hostPlatform.* so those thunks stay unevaluated.
    mermaid-rs-renderer =
      if inputs ? mermaid-rs-renderer then
        inputs.mermaid-rs-renderer.packages.${final.stdenv.hostPlatform.system}.default.overrideAttrs (_: {
          buildInputs =
            final.lib.optionals final.stdenv.hostPlatform.isLinux [
              final.fontconfig
              final.freetype
            ]
            ++ final.lib.optionals final.stdenv.hostPlatform.isDarwin [
              final.libiconv
            ];
        })
      else
        prev.mermaid-cli;

    mmdr = final.mermaid-rs-renderer;

    # Nix 2.35+ lazy-trees makes `nix flake metadata --json` return a store
    # path without materializing it in /nix/store, causing nix-update's
    # subsequent `nix-instantiate` call to fail with ENOENT after editing
    # `version`. Materialize via `nix flake prefetch` when the path is absent.
    nix-update = prev.nix-update.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        python3 - <<'PY'
        from pathlib import Path

        path = Path("nix_update/options.py")
        src = path.read_text()
        target = "        if not isinstance(path, str):\n            return None\n"
        replacement = "\n".join([
            "        if not isinstance(path, str):",
            "            return None",
            "        if not Path(path).exists():",
            "            prefetch = subprocess.run(",
            '                ["nix", "flake", "prefetch", "--json", "."],',
            "                cwd=import_path,",
            "                capture_output=True,",
            "                text=True,",
            "                check=False,",
            "            )",
            "            if prefetch.returncode == 0:",
            "                try:",
            '                    prefetched = json.loads(prefetch.stdout).get("storePath")',
            "                    if isinstance(prefetched, str):",
            "                        path = prefetched",
            "                except json.JSONDecodeError:",
            "                    pass",
            "",
        ])
        assert target in src, "Expected snippet not found in nix_update/options.py"
        path.write_text(src.replace(target, replacement, 1))
        PY
      '';
    });

    nixfmt = inputs.nixfmt-rs.packages.${final.stdenv.hostPlatform.system}.default or prev.nixfmt;
    nixfmt-rfc-style = final.nixfmt;

    # This nixpkgs pin ships MediaInfo 26.10, whose regression breaks
    # pymediainfo's cover-data test. The pinned derivation hardcodes its
    # install check with `pytest -k 'not test_parse_url'` and ignores
    # disabledTests, so deselect the broken test directly until the nixpkgs
    # input is bumped.
    python314Packages = prev.python314Packages.overrideScope (
      _self: super: {
        pymediainfo = super.pymediainfo.overrideAttrs (_old: {
          installCheckPhase = "py.test -k 'not test_parse_url and not test_parse_cover_data' tests\n";
        });
      }
    );

    # television 0.15.9 in nixpkgs-unstable fails postInstall looking for a
    # moved `tv.1` manpage; fall back to nixpkgs-stable's pre-built television
    # in the shared overlay so both NixOS and perSystem packages (e.g. nix-generations)
    # pick it up.
    television = final.stable.television or prev.television;
    zsh-histdb-src = inputs.zsh-histdb-src or null;
  };

  # Thread the gen-lsp flake source to pkgs-by-name so pkgs/by-name/gen-lsp-mcp
  # can take `gen-lsp-src` as a callPackage arg and build the mcp/ subdir
  # hermetically (from the locked gen-lsp input, not a re-export of its package).
  # gen-lsp-src = _final: _prev: {
  #   gen-lsp-src = inputs.gen-lsp;
  # };

  # When applied, the unstable nixpkgs set (declared in the flake inputs) will
  # be accessible through 'pkgs.stable'
  stable-packages = final: _prev: {
    stable = import inputs.nixpkgs-stable {
      inherit (final.stdenv.hostPlatform) system;
      config.allowUnfree = true;
    };
  };
}
