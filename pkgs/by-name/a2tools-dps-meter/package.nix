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
  patchelf,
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

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    patchelf
  ];

  pname = "a2tools-dps-meter";

  # v2.1.6+ sets WEBKIT_DMABUF_RENDERER_FORCE_SHM=1 itself (fixing WebKitGTK
  # 2.54 blank surfaces on Wayland) and relies on native Wayland on Hyprland so
  # xdg_toplevel resize/move gestures work (Hyprland's XWM ignores X11
  # _NET_WM_MOVERESIZE client messages under GDK_BACKEND=x11).
  #
  # NixOS's security.wrappers propagates CAP_NET_RAW via ambient capabilities
  # (CapAmb) so it survives execve() into the read-only /nix/store binary, and
  # leaves PR_SET_DUMPABLE=0. Child WebKitWebProcess instances then inherit
  # CAP_NET_RAW and hang at ~100% CPU with blank surfaces on Wayland. Clear
  # CapAmb/CapInh and restore dumpable before main() while keeping CapEff and
  # CapPrm intact for libpcap — matching `setcap cap_net_raw=ep` on other distros.
  postFixup = ''
    mkdir -p "$out/lib"
    $CC -shared -fPIC -O2 -x c - -o "$out/lib/liba2tools-clear-ambient-caps.so" <<'EOF'
    #define _GNU_SOURCE
    #include <linux/capability.h>
    #include <sys/prctl.h>
    #include <sys/syscall.h>
    #include <unistd.h>

    __attribute__((constructor))
    static void a2tools_clear_ambient_caps(void) {
      prctl(PR_CAP_AMBIENT, PR_CAP_AMBIENT_CLEAR_ALL, 0, 0, 0);

      struct __user_cap_header_struct hdr = {
        .version = _LINUX_CAPABILITY_VERSION_3,
        .pid = 0,
      };
      struct __user_cap_data_struct data[2];
      if (syscall(SYS_capget, &hdr, data) == 0) {
        data[0].inheritable = 0;
        data[1].inheritable = 0;
        syscall(SYS_capset, &hdr, data);
      }

      prctl(PR_SET_DUMPABLE, 1, 0, 0, 0);
    }
    EOF
    patchelf --add-rpath "$out/lib" --add-needed liba2tools-clear-ambient-caps.so "$out/bin/a2tools-dps-meter"
  '';

  # dlopen()'d at runtime: pcap capture, appindicator tray, Wayland layer shell.
  runtimeDependencies = [
    gtk-layer-shell
    libayatana-appindicator
    libpcap.lib
  ];

  src = fetchurl {
    hash = "sha256-2eqDo5sDDNxe/7v74K6s1XQyoJISN+Nwff7Fj3k5IbA=";
    url = "https://github.com/taengu/A2Tools-DPS-Meter/releases/download/v${version}/${pname}_${version}_amd64.deb";
  };

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  version = "2.1.17";

  meta = {
    description = "DPS meter for AION2 that works for any region";
    homepage = "https://github.com/taengu/A2Tools-DPS-Meter";
    license = lib.licenses.mit;
    mainProgram = pname;
    platforms = lib.platforms.linux;
  };
}
