{
  lib,
  buildGoModule,
  sources,
  pkg-config,
  flac,
  stdenv,
  alsa-lib,
}:

buildGoModule (finalAttrs: {
  pname = "go-musicfox";
  inherit (sources.musicfox) version src;

  patches = [
    ./patches/0001-playlist-full-fetch-and-cache.patch
    ./patches/0002-fix-local-search-action-index.patch
  ];

  deleteVendor = true;
  vendorHash = "sha256-Wr4oX2SM452HcR82GQYVbt6R7huVmc8kC3C5e1VZvAI=";

  subPackages = [ "cmd/musicfox.go" ];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/go-musicfox/go-musicfox/internal/types.AppVersion=${finalAttrs.version}"
  ];

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    flac
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    alsa-lib
  ];

  meta = {
    description = "Terminal NetEase Cloud Music client written in Go (with full playlist fetch & cache patch)";
    homepage = "https://github.com/go-musicfox/go-musicfox";
    license = lib.licenses.gpl3Plus;
    mainProgram = "musicfox";
    platforms = lib.platforms.linux;
  };
})
