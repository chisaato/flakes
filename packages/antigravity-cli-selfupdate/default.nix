{
  lib,
  stdenv,
  stdenvNoCC,
  curl,
  jq,
  gnutar,
  gzip,
  coreutils,
  patchelf,
}:

let
  bootstrapScript = ''
    #!${stdenvNoCC.shell}
    set -euo pipefail

    CLI_DIR="''${XDG_DATA_HOME:-$HOME/.local/share}/antigravity-cli"
    CLI_BIN="''${AGY_CLI_BIN_PATH:-$CLI_DIR/agy}"

    if [ -x "$CLI_BIN" ] && [ "''${1:-}" != "--force" ] && [ "''${AGY_CLI_FORCE_BOOTSTRAP:-0}" != "1" ]; then
      exit 0
    fi

    ver="$(${curl}/bin/curl -fsSL https://storage.googleapis.com/antigravity-public/antigravity-cli/latest | ${coreutils}/bin/tr -d '[:space:]')"
    manifest="$(${curl}/bin/curl -fsSL "https://storage.googleapis.com/antigravity-public/antigravity-cli/$ver/manifest.json")"
    url="$(printf '%s' "$manifest" | ${jq}/bin/jq -re '.platforms["linux-x64"].url')"
    sha512="$(printf '%s' "$manifest" | ${jq}/bin/jq -re '.platforms["linux-x64"].sha512')"

    tmpdir="$(${coreutils}/bin/mktemp -d)"
    trap '${coreutils}/bin/rm -rf -- "$tmpdir"' EXIT

    tarball="$tmpdir/cli_linux_x64.tar.gz"
    ${curl}/bin/curl -fsSL "$url" -o "$tarball"
    printf '%s  %s\n' "$sha512" "$tarball" | ${coreutils}/bin/sha512sum -c - >/dev/null
    ${gnutar}/bin/tar --use-compress-program=${gzip}/bin/gzip -xf "$tarball" -C "$tmpdir"

    if [ ! -e /lib64/ld-linux-x86-64.so.2 ]; then
      ${patchelf}/bin/patchelf --set-interpreter "${stdenv.cc.bintools.dynamicLinker}" "$tmpdir/antigravity"
    fi

    ${coreutils}/bin/mkdir -p "$CLI_DIR" "$(${coreutils}/bin/dirname "$CLI_BIN")"
    ${coreutils}/bin/cp -f "$tmpdir/antigravity" "$CLI_BIN.tmp.$$"
    ${coreutils}/bin/chmod 755 "$CLI_BIN.tmp.$$"
    ${coreutils}/bin/mv -f "$CLI_BIN.tmp.$$" "$CLI_BIN"
  '';

  wrapperScript = ''
    #!${stdenvNoCC.shell}
    set -euo pipefail

    CLI_BIN="''${AGY_CLI_BIN_PATH:-''${XDG_DATA_HOME:-$HOME/.local/share}/antigravity-cli/agy}"

    if [ ! -x "$CLI_BIN" ]; then
      "${placeholder "out"}/libexec/antigravity-cli-bootstrap"
    fi

    exec "$CLI_BIN" "$@"
  '';
in
stdenvNoCC.mkDerivation {
  pname = "antigravity-cli-selfupdate";
  version = "latest";
  dontUnpack = true;

  passAsFile = [
    "bootstrapScript"
    "wrapperScript"
  ];
  inherit bootstrapScript wrapperScript;

  installPhase = ''
    runHook preInstall

    ${coreutils}/bin/mkdir -p "$out/bin" "$out/libexec"
    ${coreutils}/bin/install -m 755 "$bootstrapScriptPath" "$out/libexec/antigravity-cli-bootstrap"
    ${coreutils}/bin/install -m 755 "$wrapperScriptPath" "$out/bin/agy"

    runHook postInstall
  '';

  meta = {
    description = "Self-updating wrapper and bootstrapper for Antigravity CLI";
    homepage = "https://antigravity.google";
    license = lib.licenses.unfree;
    mainProgram = "agy";
    platforms = [ "x86_64-linux" ];
  };
}
