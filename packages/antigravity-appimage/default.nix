{
  lib,
  stdenvNoCC,
  curl,
  coreutils,
  gnugrep,
  gnused,
  appimage-run,
}:

let
  manifestUrl = "https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/manifest/latest-x64-linux.yml";
  wrapperScript = ''
    #!${stdenvNoCC.shell}
    set -euo pipefail

    CURL="${curl}/bin/curl"
    MKDIR="${coreutils}/bin/mkdir"
    CHMOD="${coreutils}/bin/chmod"
    MV="${coreutils}/bin/mv"
    RM="${coreutils}/bin/rm"
    DIRNAME="${coreutils}/bin/dirname"
    HEAD="${coreutils}/bin/head"
    GREP="${gnugrep}/bin/grep"
    SED="${gnused}/bin/sed"
    APPIMAGE_RUN="${appimage-run}/bin/appimage-run"

    MANIFEST_URL="${manifestUrl}"
    APPIMAGE_DIR="''${XDG_DATA_HOME:-$HOME/.local/share}/antigravity"
    APPIMAGE_PATH="''${AGY_APPIMAGE_PATH:-$APPIMAGE_DIR/Antigravity.AppImage}"

    TMP_APPIMAGE_PATH=""
    cleanup_tmp() {
      if [ -n "''${TMP_APPIMAGE_PATH:-}" ]; then
        "$RM" -f "$TMP_APPIMAGE_PATH"
      fi
    }
    trap cleanup_tmp EXIT INT TERM

    download_appimage() {
      local appimage_url target_dir
      appimage_url="$("$CURL" -fsSL "$MANIFEST_URL" | "$SED" 's/\r$//' | "$GREP" -oE 'https://[^[:space:]]+/Antigravity\.AppImage' | "$HEAD" -n 1 || true)"
      if [ -z "$appimage_url" ]; then
        echo "antigravity: failed to resolve AppImage URL from $MANIFEST_URL" >&2
        exit 1
      fi

      target_dir="$("$DIRNAME" "$APPIMAGE_PATH")"
      "$MKDIR" -p "$target_dir"
      TMP_APPIMAGE_PATH="$APPIMAGE_PATH.tmp.$$"

      echo "antigravity: downloading $appimage_url -> $APPIMAGE_PATH" >&2
      "$CURL" -fSL "$appimage_url" -o "$TMP_APPIMAGE_PATH"
      "$CHMOD" +x "$TMP_APPIMAGE_PATH"
      "$MV" -f "$TMP_APPIMAGE_PATH" "$APPIMAGE_PATH"
      TMP_APPIMAGE_PATH=""
    }

    has_host_libfuse() {
      if [ -e /lib64/libfuse.so.2 ] || [ -e /usr/lib/x86_64-linux-gnu/libfuse.so.2 ] || [ -e /usr/lib64/libfuse.so.2 ]; then
        return 0
      fi
      local ldconfig_bin=""
      if command -v ldconfig >/dev/null 2>&1; then
        ldconfig_bin="$(command -v ldconfig)"
      elif [ -x /sbin/ldconfig ]; then
        ldconfig_bin="/sbin/ldconfig"
      fi
      if [ -n "$ldconfig_bin" ] && "$ldconfig_bin" -p 2>/dev/null | "$GREP" -q 'libfuse\.so\.2'; then
        return 0
      fi
      return 1
    }

    update_only=0
    force_update=0
    if [ "''${1:-}" = "--update-appimage" ]; then
      force_update=1
      shift
      if [ "$#" -eq 0 ]; then
        update_only=1
      fi
    fi
    if [ "''${AGY_APPIMAGE_UPDATE:-}" = "1" ]; then
      force_update=1
    fi

    if [ ! -x "$APPIMAGE_PATH" ] || [ "$force_update" -eq 1 ]; then
      download_appimage
    fi

    if [ "$update_only" -eq 1 ]; then
      echo "Updated AppImage at: $APPIMAGE_PATH"
      exit 0
    fi

    export APPIMAGE="$APPIMAGE_PATH"
    export APPIMAGELAUNCHER_DISABLE=1

    extra_flags=()
    if [ -n "''${NIXOS_OZONE_WL:-}" ] && [ -n "''${WAYLAND_DISPLAY:-}" ]; then
      extra_flags+=(--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations)
    fi

    if [ -r /dev/fuse ] && [ -w /dev/fuse ] && has_host_libfuse; then
      exec "$APPIMAGE_PATH" "''${extra_flags[@]}" "$@"
    else
      exec "$APPIMAGE_RUN" "$APPIMAGE_PATH" "''${extra_flags[@]}" "$@"
    fi
  '';
in
stdenvNoCC.mkDerivation {
  pname = "antigravity-appimage";
  version = "latest";

  src = ./antigravity.png;
  dontUnpack = true;

  passAsFile = [ "wrapperScript" ];
  inherit wrapperScript;

  installPhase = ''
    runHook preInstall

    install -Dm755 "$wrapperScriptPath" "$out/bin/antigravity"
    install -Dm644 "$src" "$out/share/icons/hicolor/512x512/apps/antigravity.png"
    ln -s antigravity.png "$out/share/icons/hicolor/512x512/apps/antigravity-app.png"

    runHook postInstall
  '';

  meta = {
    description = "Antigravity desktop app (stateful AppImage wrapper)";
    homepage = "https://antigravity.google";
    license = lib.licenses.unfree;
    mainProgram = "antigravity";
    platforms = [ "x86_64-linux" ];
  };
}
