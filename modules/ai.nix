{
  config,
  lib,
  pkgs,
  ...
}:

let
  # 为 AGY 桌面端提供带 BillionContext 降级保护的启动器；不修改原包避免破坏 Nix 构建缓存
  antigravity-bili = pkgs.writeShellScriptBin "antigravity-bili" ''
    export PATH="$HOME/.local/bin:$HOME/.nix-profile/bin:$HOME/.proto/shims:$HOME/.proto/bin:$PATH"
    PORT="''${BILI_DESKTOP_PORT:-18787}"
    HEALTH_URL="http://127.0.0.1:$PORT/__bili/health"
    CURL="${pkgs.curl}/bin/curl"

    launch_direct() {
      unset CLOUD_CODE_URL
      if [ -n "''${1:-}" ]; then
        printf '%s %s\n' "$(date -Is 2>/dev/null || date)" "$1" >> /tmp/antigravity-bili-failsafe.log
      fi
      shift 2>/dev/null || true
      exec antigravity "$@"
    }

    if [ "''${AGY_NO_BILI:-}" = "1" ]; then
      launch_direct "" "$@"
    fi

    register_watcher() {
      "$CURL" -fsS --max-time 0.5 -X POST \
        -H 'content-type: application/json' \
        -d "{\"pid\":$$}" \
        "http://127.0.0.1:$PORT/__bili/watcher" >/dev/null 2>&1 || true
    }

    if "$CURL" -fsS --max-time 0.5 "$HEALTH_URL" >/dev/null 2>&1; then
      register_watcher
      export CLOUD_CODE_URL="http://127.0.0.1:$PORT/bili/https://daily-cloudcode-pa.googleapis.com"
      exec antigravity "$@"
    fi

    if command -v fnm >/dev/null 2>&1; then
      eval "$(fnm env --shell bash)"
    fi
    BILI_BIN="$(command -v bili 2>/dev/null || true)"
    if [ -z "$BILI_BIN" ] && [ -x "$HOME/.local/bin/bili" ]; then
      BILI_BIN="$HOME/.local/bin/bili"
    fi
    if [ -z "$BILI_BIN" ]; then
      launch_direct "bili_not_found: fallback to direct launch" "$@"
    fi

    BILI_LAUNCHER_LANE=antigravity BILI_PARENT_PID="$$" \
      nohup "$BILI_BIN" start --host 127.0.0.1 --port "$PORT" >/tmp/bili-desktop.log 2>&1 &
    READY=0
    for _ in $(seq 1 15); do
      if "$CURL" -fsS --max-time 0.4 "$HEALTH_URL" >/dev/null 2>&1; then
        READY=1
        break
      fi
      sleep 0.2
    done

    if [ "$READY" -eq 1 ]; then
      export CLOUD_CODE_URL="http://127.0.0.1:$PORT/bili/https://daily-cloudcode-pa.googleapis.com"
      exec antigravity "$@"
    fi

    launch_direct "bili_health_timeout: port=$PORT fallback to direct launch" "$@"
  '';
in
{
  options.my.ai.enable = lib.mkEnableOption "AI Dev Tools";

  config = lib.mkIf config.my.ai.enable {
    home.packages = with pkgs; [
      # 谷歌 AGY
      # antigravity-hub
      antigravity-appimage
      antigravity-ide-fhs
      antigravity-acp
      # antigravity-cli
      antigravity-cli-selfupdate
      antigravity-bili
    ];

    xdg.desktopEntries.antigravity-hub = {
      name = "Antigravity";
      comment = "Manage multiple autonomous agents across independent projects";
      exec = "antigravity-bili %U";
      icon = "antigravity";
      categories = [ "Development" ];
      mimeType = [ "x-scheme-handler/antigravity" ];
      settings = {
        StartupWMClass = "antigravity-app";
      };
    };

    xdg.desktopEntries.antigravity-hub-direct = {
      name = "Antigravity (No BillionContext)";
      comment = "Launch Antigravity directly without BillionContext proxy";
      exec = "env AGY_NO_BILI=1 antigravity %U";
      icon = "antigravity";
      categories = [ "Development" ];
      settings = {
        StartupWMClass = "antigravity-app";
        Keywords = "antigravity;agy;direct;nobc;no-context;";
      };
    };

    home.activation.antigravityCliBootstrap = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -z "''${DRY_RUN:-}" ]; then
        if [ ! -x "''${XDG_DATA_HOME:-$HOME/.local/share}/antigravity-cli/agy" ]; then
          ${pkgs.antigravity-cli-selfupdate}/libexec/antigravity-cli-bootstrap \
            || echo "warning: antigravity-cli bootstrap failed; will retry on first run of agy" >&2
        fi
      fi
    '';
  };
}
