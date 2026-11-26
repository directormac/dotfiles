{
  lib,
  autoPatchelfHook,
  fetchurl,
  makeWrapper,
  stdenv,
  tmux,
}:

let
  key = platformKeys.${system} or (throw "collie: unsupported system ${system}");
  payload = platforms.${key};
  platformKeys = {
    "aarch64-darwin" = "macos-arm64";
    "aarch64-linux" = "linux-arm64";
    "x86_64-darwin" = "macos-x64";
    "x86_64-linux" = "linux-x64";
  };
  platforms = {
    "linux-arm64" = {
      sha256 = "7a55685acca2dff39be6fd75ad80386c755081df431dec4763d31cb766e0c656";
      url = "https://github.com/AltanS/collie/releases/download/v${version}/collie-${version}-linux-arm64.tar.gz";
    };

    "linux-x64" = {
      sha256 = "sha256-6QNQE9+DHrkVh+IzNA82rvbYfmE/ClGfh7nFyi3B/eA=";
      url = "https://github.com/AltanS/collie/releases/download/v${version}/collie-${version}-linux-x64.tar.gz";
    };

    "macos-arm64" = {
      sha256 = "698bcad2c08e944197fcca80c3612f35d5ba4302e5ba32214c9f71973d449cc6";
      url = "https://github.com/AltanS/collie/releases/download/v${version}/collie-${version}-macos-arm64.tar.gz";
    };

    "macos-x64" = {
      sha256 = "ec3c1b4477e4baa5dc0ca81c876e61bfa327688e1219094eda9432a1931e98ad";
      url = "https://github.com/AltanS/collie/releases/download/v${version}/collie-${version}-macos-x64.tar.gz";
    };
  };
  system = stdenv.hostPlatform.system;
  version = "1.31.0-edge.1";
in
stdenv.mkDerivation {
  inherit version;
  doInstallCheck = true;
  dontBuild = true;
  dontConfigure = true;
  dontStrip = true;

  installCheckPhase = ''
    runHook preInstallCheck
    echo "collie version: $("$out/bin/collie" --version)"
    runHook postInstallCheck
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/collie" "$out/bin"
    cp -R ./. "$out/lib/collie/"
    chmod +x "$out/lib/collie/bin/collie"
    [ -d "$out/lib/collie/scripts" ] && chmod +x "$out/lib/collie/scripts"/*.sh
    ln -s "$out/lib/collie/bin/collie" "$out/bin/.collie-unwrapped"

    makeWrapper "$out/bin/.collie-unwrapped" "$out/bin/collie" \
      --set-default COLLIE_TMUX_BIN "${tmux}/bin/tmux" \
      --prefix PATH : "${lib.makeBinPath [ tmux ]}"

    runHook postInstall
  '';

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];

  pname = "collie";

  src = fetchurl {
    inherit (payload) url sha256;
  };

  meta = {
    description = "Self-hosted mobile client PWA for terminal AI coding agents (Herdr, tmux, zellij)";
    homepage = "https://github.com/AltanS/collie";
    license = lib.licenses.mit;
    mainProgram = "collie";
    platforms = builtins.attrNames platformKeys;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
