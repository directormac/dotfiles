# Reusable updater for the repo's custom packages (pkgs/by-name). Wraps
# nix-update, which fetches each package's source, rewrites version + source
# hash (and vendor/cargo hashes when building), and verifies the build.
#
#   update-pkgs                  # update every upstream-fetched package in pkgs/by-name
#   update-pkgs foo bar          # update only the named packages
#   update-pkgs --no-build foo   # skip the post-update build
#   update-pkgs foo -- --version=branch=main   # pass extra flags to nix-update
#
# Packages in PINNED are skipped in all-packages mode (e.g. pinned forks or
# multi-crate/pre-release packages that need explicit --version flags).
# Name them explicitly with an appropriate --version to bump them anyway.
{
  git,
  nix,
  nix-update,
  writeShellApplication,
}:
writeShellApplication {
  name = "update-pkgs";

  runtimeInputs = [
    git
    nix-update
    nix
  ];

  text = ''
    pinned=(
      looking-glass-client-vulkan
      zsh-histdb
    )

    build=1
    targets=()
    extra=()

    while [[ $# -gt 0 ]]; do
      case "$1" in
        --no-build) build=0; shift ;;
        --) shift; extra=("$@"); break ;;
        -h | --help)
          echo "Usage: update-pkgs [--no-build] [PACKAGE...] [-- nix-update args]"
          exit 0
          ;;
        *) targets+=("$1"); shift ;;
      esac
    done

    all_mode=0
    if [[ ''${#targets[@]} -eq 0 ]]; then
      all_mode=1
      for pkg_file in pkgs/by-name/*/package.nix; do
        [[ -f "$pkg_file" ]] || continue
        if grep -qE 'fetch(url|FromGitHub|FromGitLab|Crate|git|zip|Pypi|NuGet)' "$pkg_file"; then
          pkg=$(basename "$(dirname "$pkg_file")")
          targets+=("$pkg")
        fi
      done
    fi

    args=(--flake)
    [[ $build -eq 1 ]] && args+=(--build)
    [[ ''${#extra[@]} -gt 0 ]] && args+=("''${extra[@]}")

    rc=0
    for pkg in "''${targets[@]}"; do
      if [[ $all_mode -eq 1 ]] && printf '%s\n' "''${pinned[@]}" | grep -qxF "$pkg"; then
        echo ">> $pkg: skipped (pinned)"
        continue
      fi

      pkg_path="pkgs/by-name/$pkg"
      was_clean=0
      if [[ -d "$pkg_path" ]] && git diff --quiet -- "$pkg_path" 2>/dev/null; then
        was_clean=1
      fi

      echo ">> $pkg: updating"
      if ! nix-update "''${args[@]}" "$pkg"; then
        if [[ $was_clean -eq 1 ]] && ! git diff --quiet -- "$pkg_path" 2>/dev/null; then
          echo "   $pkg: rolling back partial edits after failed update"
          git checkout -- "$pkg_path"
        fi
        echo "   $pkg: no update applied (not updatable or already current)"
        [[ $all_mode -eq 0 ]] && rc=1
      fi
    done
    exit $rc
  '';

  meta.description = "Update custom package sources via nix-update";
}
