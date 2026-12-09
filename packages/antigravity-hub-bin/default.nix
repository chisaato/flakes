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
  passthru = (old.passthru or { }) // {
    inherit buildId;
  };
  meta = (old.meta or { }) // {
    platforms = [ "x86_64-linux" ];
  };
})
