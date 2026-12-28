{
  lib,
  fetchFromGitHub,
  oniguruma,
  pkg-config,
  rustPlatform,
}:

rustPlatform.buildRustPackage rec {
  buildInputs = [ oniguruma ];
  cargoHash = "sha256-DhbpkVMH0hx93M+CYQG41oD3XeiBsNGLxKsPXAmveT0=";

  checkFlags = [
    "--skip=tests::render_preview::preview_mode_only_before_shows_content"
  ];

  nativeBuildInputs = [ pkg-config ];
  pname = "leaf";

  src = fetchFromGitHub {
    hash = "sha256-u9QtowcbomXkMC0+Pem6RIh/xTrz7KhHK6Yi7tTkpH4=";
    owner = "rivolink";
    repo = "leaf";
    rev = version;
  };

  version = "1.29.4";

  meta = {
    description = "Terminal Markdown previewer with a GUI-like experience";
    homepage = "https://github.com/rivolink/leaf";
    license = lib.licenses.mit;
    mainProgram = "leaf";
  };
}
