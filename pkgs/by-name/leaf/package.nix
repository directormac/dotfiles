{
  lib,
  fetchFromGitHub,
  oniguruma,
  pkg-config,
  rustPlatform,
}:

rustPlatform.buildRustPackage rec {
  buildInputs = [ oniguruma ];
  cargoHash = "sha256-cxi+nM5dQ5gF5aKmbq+SO+pF7lBmypZaPw+tVmpYYMs=";

  checkFlags = [
    "--skip=tests::render_preview::preview_mode_only_before_shows_content"
  ];

  nativeBuildInputs = [ pkg-config ];
  pname = "leaf";

  src = fetchFromGitHub {
    hash = "sha256-/gV1jzY5fo0DzCCTD8MKb9U0CCUpSC1EsnmTKjJGZAE=";
    owner = "rivolink";
    repo = "leaf";
    rev = version;
  };

  version = "1.29.3";

  meta = {
    description = "Terminal Markdown previewer with a GUI-like experience";
    homepage = "https://github.com/rivolink/leaf";
    license = lib.licenses.mit;
    mainProgram = "leaf";
  };
}
