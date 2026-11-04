{
  lib,
  autoPatchelfHook,
  copyDesktopItems,
  fetchurl,
  fontconfig,
  freetype,
  libGL,
  libxcb,
  libxkbcommon,
  makeDesktopItem,
  makeWrapper,
  stdenv,
  vulkan-loader,
  wayland,
  herdr-core ? null,
}:

let
  asset =
    platforms.${stdenv.hostPlatform.system}
      or (throw "herdr-app: unsupported system ${stdenv.hostPlatform.system}");
  platforms = {
    aarch64-darwin = {
      hash = "sha256-AGpPaECaeVSNGqbF+Z2okRt9FJEO8qxr0aPc5jTKXQM=";
      name = "macos-aarch64";
    };

    aarch64-linux = {
      hash = "sha256-dJ8x0w4/TX4k4nSPdNnLSpvdpMloAnq6/7b7I5/+tpQ=";
      name = "linux-aarch64";
    };

    x86_64-linux = {
      hash = "sha256-omXmySXEh0WEBnQf+gnS+g09S9QBo07YwBwzYQjlfB8=";
      name = "linux-x86_64";
    };
  };
  version = "0.1.12";
in
stdenv.mkDerivation rec {
  inherit version;

  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    libxcb
    libxkbcommon
    vulkan-loader
    wayland
    libGL
    fontconfig
    freetype
    stdenv.cc.cc.lib
  ];

  desktopItems = lib.optionals stdenv.hostPlatform.isLinux [
    (makeDesktopItem {
      categories = [
        "Development"
        "System"
        "TerminalEmulator"
      ];

      comment = "Desktop app for terminals and coding agents";
      desktopName = "Herdr";
      exec = "herdr-app";
      icon = "herdr-app";
      name = "herdr-app";
      startupWMClass = "herdr-app";
    })
  ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
  ''
  + lib.optionalString stdenv.hostPlatform.isLinux ''
    install -Dm755 herdr-app $out/bin/herdr-app
    install -Dm644 herdr-app.svg $out/share/icons/hicolor/scalable/apps/herdr-app.svg

    wrapProgram $out/bin/herdr-app \
      ${lib.optionalString (herdr-core != null) "--prefix PATH : '${lib.makeBinPath [ herdr-core ]}'"} \
      --prefix LD_LIBRARY_PATH : '${
        lib.makeLibraryPath [
          vulkan-loader
          libGL
          wayland
          libxkbcommon
          libxcb
          fontconfig
          freetype
        ]
      }'
  ''
  + lib.optionalString stdenv.hostPlatform.isDarwin ''
    mkdir -p $out/Applications $out/bin
    cp -R Herdr.app $out/Applications/
    makeWrapper $out/Applications/Herdr.app/Contents/MacOS/Herdr $out/bin/herdr-app \
      ${lib.optionalString (herdr-core != null) "--prefix PATH : '${lib.makeBinPath [ herdr-core ]}'"}
  ''
  + ''
    runHook postInstall
  '';

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    autoPatchelfHook
    copyDesktopItems
  ];

  pname = "herdr-app";
  sourceRoot = if stdenv.hostPlatform.isDarwin then "." else "herdr-app";

  src = fetchurl {
    inherit (asset) hash;
    url = "https://releases.herdr.dev/app/${version}/herdr-app-${asset.name}.tar.gz";
  };

  meta = {
    description = "Desktop app for terminals and coding agents";
    homepage = "https://github.com/herdrdev/herdr-app";
    license = lib.licenses.agpl3Plus;
    mainProgram = "herdr-app";
    platforms = builtins.attrNames platforms;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
