{
  lib,
  autoPatchelfHook,
  fetchurl,
  stdenv,
}:

let
  asset =
    platforms.${stdenv.hostPlatform.system}
      or (throw "herdr-core: unsupported system ${stdenv.hostPlatform.system}");
  platforms = {
    aarch64-darwin = {
      hash = "sha256-ztvU1Nm6E4VYgZjdTTxn0mVEePM63VtkRdTQ652l/PM=";
      name = "macos-aarch64";
    };

    aarch64-linux = {
      hash = "sha256-OjekVOxjSUz0MG2yZIH+nblmc9iIcjcB0k+KmSroq4w=";
      name = "linux-aarch64";
    };

    x86_64-darwin = {
      hash = "sha256-4twyEe2x8cd9DnPddsFCZjbXEFDzSlMDkWpW02PXBis=";
      name = "macos-x86_64";
    };

    x86_64-linux = {
      hash = "sha256-guxEBD9olL/bcWuXm4fNpD/X+kawEE57e9k+ZNGpuHc=";
      name = "linux-x86_64";
    };
  };
  version = "0.1.17";
in
stdenv.mkDerivation {
  inherit version;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 herdr-core $out/bin/herdr-core
    ln -s herdr-core $out/bin/hc
    runHook postInstall
  '';

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    autoPatchelfHook
  ];

  pname = "herdr-core";
  sourceRoot = ".";

  src = fetchurl {
    inherit (asset) hash;
    url = "https://releases.herdr.dev/core/${version}/herdr-core-${asset.name}.tar.gz";
  };

  meta = {
    description = "Terminals and runtime engine for coding agents that stay alive";
    homepage = "https://github.com/herdrdev/herdr-core";
    license = lib.licenses.asl20;
    mainProgram = "hc";
    platforms = builtins.attrNames platforms;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
