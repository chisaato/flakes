{
  lib,
  stdenv,
  sources,
  dpkg,
  autoPatchelfHook,
  makeShellWrapper,
  libGL,
  zlib,
  at-spi2-core,
  libpulseaudio,
  libx11,
  libxext,
  libxrender,
  libxft,
  libxtst,
  libxrandr,
  libxfixes,
  libxcursor,
  libxi,
  libxinerama,
  libxscrnsaver,
  libxt,
  libxcb,
  dbus,
  wayland,
  fribidi,
  systemdLibs,
  libxkbcommon,
  freetype,
  expat,
  pipewire,
  fuse3,
  libayatana-appindicator,
  gtk3,
  glib,
  libdrm,
  alsa-lib,
  libsecret,
  libva,
  wl-clipboard,
}:

let
  # dlopen() 运行时按需加载的库，仅写入 RUNPATH，避免污染 LD_LIBRARY_PATH
  # 含 crossdesk-winit (libslint_cpp.so) 动态加载的 X11/xkbcommon/Wayland 栈、
  # libsecret（凭据库保存密码）以及 libva（Linux VA-API 硬件编解码）
  runtimeLibs = [
    pipewire
    fuse3
    libayatana-appindicator
    libsecret
    libva
    gtk3
    glib
    libdrm
    alsa-lib
    libGL
    wayland
    systemdLibs
    at-spi2-core
    libx11
    libxext
    libxrender
    libxft
    libxtst
    libxrandr
    libxfixes
    libxcursor
    libxi
    libxinerama
    libxscrnsaver
    libxt
    libxcb
    libxkbcommon
  ];
in
stdenv.mkDerivation {
  pname = "crossdesk-bin";
  inherit (sources.crossdesk-bin) version src;

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeShellWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    libGL
    zlib
    at-spi2-core
    libpulseaudio
    libx11
    libxext
    libxrender
    libxft
    libxtst
    libxrandr
    libxfixes
    libxcursor
    libxi
    libxcb
    dbus
    wayland
    fribidi
    systemdLibs
    libxkbcommon
    freetype
    expat
  ];

  appendRunpaths = [
    "${placeholder "out"}/lib/crossdesk"
    "/run/opengl-driver/lib"
    (lib.makeLibraryPath runtimeLibs)
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    # 仅安装主程序、私有 Slint 运行时与包名标记，跳过 Debian/root 专用组件
    install -Dm755 usr/lib/crossdesk/crossdesk-bin "$out/lib/crossdesk/crossdesk-bin"
    install -Dm755 usr/lib/crossdesk/libslint_cpp.so "$out/lib/crossdesk/libslint_cpp.so"
    install -Dm644 usr/lib/crossdesk/package-name "$out/lib/crossdesk/package-name"

    mkdir -p "$out/share"
    cp -r usr/share/icons "$out/share/icons"

    for desktop in crossdesk.desktop crossdesk-remote-control.desktop; do
      install -Dm644 "usr/share/applications/$desktop" "$out/share/applications/$desktop"
      substituteInPlace "$out/share/applications/$desktop" \
        --replace-fail "Exec=/usr/bin/crossdesk" "Exec=$out/bin/crossdesk"
    done

    mkdir -p "$out/bin"
    makeShellWrapper "$out/lib/crossdesk/crossdesk-bin" "$out/bin/crossdesk" \
      --suffix PATH : "${lib.makeBinPath [ wl-clipboard ]}" \
      --run 'if [ -z "''${FONTCONFIG_FILE+x}" ] && [ -z "''${FONTCONFIG_PATH+x}" ] && [ -r /etc/fonts/fonts.conf ]; then export FONTCONFIG_FILE=/etc/fonts/fonts.conf; export FONTCONFIG_PATH=/etc/fonts; fi' \
      --run 'if [ -z "''${LIBVA_DRIVERS_PATH+x}" ] && [ -d /run/opengl-driver/lib/dri ]; then export LIBVA_DRIVERS_PATH=/run/opengl-driver/lib/dri; fi'
    ln -s crossdesk "$out/bin/CrossDesk"

    runHook postInstall
  '';

  preFixup = ''
    addAutoPatchelfSearchPath "$out/lib/crossdesk"
  '';

  meta = {
    description = "A lightweight, cross-platform remote desktop software with support for Web Client access";
    homepage = "https://github.com/kunkundi/crossdesk";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "crossdesk";
  };
}
