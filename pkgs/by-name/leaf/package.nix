{
  lib,
  fetchFromGitHub,
  rustPlatform,
}:

rustPlatform.buildRustPackage rec {
  cargoHash = "sha256-eAPW1VhBEyrQBKeFniKD1RxCdy6p6teAVwnNRBWJ+BA=";

  checkFlags = [
    "--skip=tests::render_preview::preview_mode_only_before_shows_content"
  ];

  pname = "leaf";

  src = fetchFromGitHub {
    hash = "sha256-Qj5QfuoXmh+YH3+MrPKmTKjDPAYIOrewJf3LastPJQo=";
    owner = "rivolink";
    repo = "leaf";
    rev = version;
  };

  version = "1.29.2";

  meta = {
    description = "Terminal Markdown previewer with a GUI-like experience";
    homepage = "https://github.com/rivolink/leaf";
    license = lib.licenses.mit;
    mainProgram = "leaf";
  };
}
