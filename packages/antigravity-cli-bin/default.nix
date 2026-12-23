{
  lib,
  antigravity-cli,
  sources,
}:

let
  parts = lib.splitString "-" sources.antigravity-cli-bin.version;
  version = builtins.elemAt parts 0;
  buildId = builtins.elemAt parts 1;
in
antigravity-cli.overrideAttrs (old: {
  inherit version;
  inherit (sources.antigravity-cli-bin) src;
  passthru = (old.passthru or { }) // {
    inherit buildId;
  };
  meta = (old.meta or { }) // {
    platforms = [ "x86_64-linux" ];
  };
})
