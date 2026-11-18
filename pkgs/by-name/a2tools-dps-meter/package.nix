{
  lib,
  atk,
  autoPatchelfHook,
  cairo,
  dpkg,
  fetchurl,
  gdk-pixbuf,
  glib,
  gtk-layer-shell,
  gtk3,
  libayatana-appindicator,
  libpcap,
  libsoup_3,
  stdenv,
  webkitgtk_4_1,
}:

stdenv.mkDerivation rec {
  buildInputs = [
    atk
    cairo
    gdk-pixbuf
    glib
    gtk3
    libsoup_3
    webkitgtk_4_1
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out/
    runHook postInstall
  '';

  # WebKitGTK 2.54's Wayland backend renders an empty surface for this app
  # (the Rust backend still captures DPS data). Upstream documents
  # GDK_BACKEND=x11 as the workaround, so bake it into the launch entries.
  postFixup = ''
    for desktop in $out/share/applications/*.desktop; do
      sed -i 's|^Exec=a2tools-dps-meter$|Exec=env GDK_BACKEND=x11 a2tools-dps-meter|' "$desktop"
    done
  '';

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
  ];

  pname = "a2tools-dps-meter";

  # dlopen()'d at runtime: pcap capture, appindicator tray, Wayland layer shell.
  runtimeDependencies = [
    gtk-layer-shell
    libayatana-appindicator
    libpcap.lib
  ];

  src = fetchurl {
    hash = "sha256-iqI13DYeRselzFVlhhHmAQdWb125b3dzrXfBC8w6G0g=";
    url = "https://github.com/taengu/A2Tools-DPS-Meter/releases/download/v${version}/${pname}_${version}_amd64.deb";
  };

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  version = "2.0.99";

  meta = {
    description = "DPS meter for AION2 that works for any region";
    homepage = "https://github.com/taengu/A2Tools-DPS-Meter";
    license = lib.licenses.mit;
    mainProgram = pname;
    platforms = lib.platforms.linux;
  };
}
