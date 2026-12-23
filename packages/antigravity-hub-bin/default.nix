{
  lib,
  antigravity-hub,
  sources,
}:

let
  parts = lib.splitString "-" sources.antigravity-hub-bin.version;
  version = builtins.elemAt parts 0;
  buildId = builtins.elemAt parts 1;
in
antigravity-hub.overrideAttrs (old: {
  inherit version;
  inherit (sources.antigravity-hub-bin) src;
  postInstall = (old.postInstall or "") + ''
    rm -f $out/share/antigravity/resources/app-update.yml
  '';
  postFixup = ''
    bin="$out/share/antigravity/antigravity-app"
    if [ ! -x "$bin" ]; then
      bin="$out/share/antigravity/antigravity"
    fi
    makeShellWrapper "$bin" $out/bin/antigravity \
      "''${gappsWrapperArgs[@]}" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
  '';
  passthru = (old.passthru or { }) // {
    inherit buildId;
  };
  meta = (old.meta or { }) // {
    platforms = [ "x86_64-linux" ];
  };
})
