{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  patchelf,
  wayland,
  libxkbcommon,
  libgbm,
  vulkan-loader,
}:

let
  rev = "268b2283bc575a732fab3a76ed8c04ce3167b0fd";
  src = fetchFromGitHub {
    owner = "denialwm";
    repo = "droidloom";
    inherit rev;
    hash = "sha256-arTVY9jNL0TNX30Iauv8HmHIhD1OJ8LrLLaVJbcXUQ4=";
  };
  hostInterp =
    if stdenv.hostPlatform.isAarch64 then
      "/lib/ld-linux-aarch64.so.1"
    else
      "/lib64/ld-linux-x86-64.so.2";
in
rustPlatform.buildRustPackage {
  pname = "droidloom-wayland";
  version = "0.1.0-74-ux";
  inherit src;

  patches = [
    ./0001-desktop-ux-fixes.patch
    # ./0002-close-stops-app.patch # Upstream denialwm/droidloom#209 closed as intended; excluded from local builds for now
  ];

  cargoLock = {
    lockFile = "${src}/Cargo.lock";
  };

  cargoBuildFlags = [ "-p" "droidloom-wayland" ];
  cargoTestFlags = [ "-p" "droidloom-wayland" ];
  checkFlags = [
    # These 3 tests spawn a host dbus-daemon session bus unavailable in Nix sandbox
    "--skip=media::tests::android_sessions_become_mpris_players"
    "--skip=notifications::tests::dbus_and_android_socket_lifecycle"
    "--skip=push::tests::roundtrips_android_push_over_private_dbus"
  ];

  nativeBuildInputs = [
    pkg-config
    patchelf
  ];

  buildInputs = [
    wayland
    libxkbcommon
    libgbm
    vulkan-loader
  ];

  # Built hermetically in Nix, then retargeted to the host dynamic linker on
  # non-NixOS (Fedora/Arch) so host NVIDIA/Mesa Vulkan & GBM drivers share a
  # single glibc without ABI collision.
  postFixup = ''
    patchelf --set-interpreter "${hostInterp}" --remove-rpath \
      "$out/bin/droidloom-wayland"
  '';

  meta = with lib; {
    description = "Droidloom Wayland multi-window presenter with desktop UX fixes";
    homepage = "https://github.com/denialwm/droidloom";
    license = licenses.gpl3Plus;
    platforms = platforms.linux;
    mainProgram = "droidloom-wayland";
  };
}
