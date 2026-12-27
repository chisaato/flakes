{
  lib,
  pkgs,
  homeDirectory,
  machineConfig ? { },
  ...
}:

let
  # Nix 2.35+ 的 builtins.readFile 依赖 stat.st_size，无法直接读取 sysfs/procfs 虚拟文件。
  # 先用 pathExists 确认内核已加载 nvidia 模块，再扫描宿主库目录从 libGLX_nvidia.so.<version> 提取版本号。
  hasNvidiaKernelModule =
    builtins.pathExists "/sys/module/nvidia/version"
    || builtins.pathExists "/proc/driver/nvidia/version";

  nvidiaLibDirs = builtins.filter builtins.pathExists [
    "/usr/lib64"
    "/usr/lib/x86_64-linux-gnu"
    "/usr/lib"
  ];

  nvidiaDetectedVersions = lib.sort lib.versionOlder (
    lib.unique (
      lib.concatMap (
        dir:
        lib.concatMap (
          name:
          let
            m = builtins.match "libGLX_nvidia\\.so\\.([0-9]{3}\\.[0-9]{2,3}(\\.[0-9]{2,3})?)" name;
          in
          if m != null then [ (builtins.head m) ] else [ ]
        ) (builtins.attrNames (builtins.readDir dir))
      ) nvidiaLibDirs
    )
  );

  detectedVersion =
    if hasNvidiaKernelModule && nvidiaDetectedVersions != [ ] then
      lib.last nvidiaDetectedVersions
    else
      null;

  manualNvidia = (machineConfig.gpu or { }).nvidia or { };
  wantNvidia =
    if manualNvidia ? enable then
      manualNvidia.enable
    else
      detectedVersion != null;
  nvidiaVersion =
    if (manualNvidia.version or null) != null then
      manualNvidia.version
    else
      detectedVersion;

  # gitignored 的本机 hash 缓存文件（未入 git，依赖 --impure 读取真实文件）
  localHashesPath = homeDirectory + "/.config/home-manager/nvidia-hashes.local.nix";
  localHashes = if builtins.pathExists localHashesPath then import localHashesPath else { };

  # 按顺序在当前锁定的 nixpkgs 中查找与宿主版本完全一致的驱动 hash
  nvidiaPackages = pkgs.linuxPackages.nvidiaPackages;
  nixpkgsCandidates = [
    nvidiaPackages.stable
    nvidiaPackages.latest
    nvidiaPackages.production
    nvidiaPackages.beta
    nvidiaPackages.vulkan_beta
  ];
  nixpkgsMatch =
    if nvidiaVersion == null then
      null
    else
      lib.findFirst (
        p: (p.version or null) == nvidiaVersion && (p.src.outputHash or null) != null
      ) null nixpkgsCandidates;
  nixpkgsMatchHash = if nixpkgsMatch != null then nixpkgsMatch.src.outputHash else null;

  # 优先级：machine.local.nix 手动指定 -> nvidia-hashes.local.nix 缓存 -> nixpkgs 自动匹配
  resolvedHash =
    if (manualNvidia.sha256 or null) != null then
      manualNvidia.sha256
    else if nvidiaVersion != null && builtins.hasAttr nvidiaVersion localHashes then
      localHashes.${nvidiaVersion}
    else
      nixpkgsMatchHash;

  nvidiaReady = wantNvidia && nvidiaVersion != null && resolvedHash != null;

  hmSyncNvidia = pkgs.writeShellApplication {
    name = "hm-sync-nvidia";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.nix
    ];
    text = ''
      cache_file="$HOME/.config/home-manager/nvidia-hashes.local.nix"
      if [ "$#" -ge 1 ]; then
        ver="$1"
      elif [ -r /sys/module/nvidia/version ]; then
        ver="$(tr -d '[:space:]' < /sys/module/nvidia/version)"
      else
        echo "hm-sync-nvidia: 未检测到 /sys/module/nvidia/version，请手动传入版本号，例如: hm-sync-nvidia 620.85.02" >&2
        exit 1
      fi

      if [[ ! "$ver" =~ ^[0-9]{3}\.[0-9]{2,3}(\.[0-9]{2,3})?$ ]]; then
        echo "hm-sync-nvidia: 非法的 NVIDIA 驱动版本号: $ver" >&2
        exit 1
      fi

      url="https://download.nvidia.com/XFree86/Linux-x86_64/''${ver}/NVIDIA-Linux-x86_64-''${ver}.run"
      echo "hm-sync-nvidia: 正在预取 $url ..."
      hash="$(nix store prefetch-file --json "$url" | jq -r '.hash')"
      if [ -z "$hash" ] || [ "$hash" = "null" ]; then
        echo "hm-sync-nvidia: 未能提取 sha256 hash" >&2
        exit 1
      fi

      mkdir -p "$(dirname "$cache_file")"
      if [ -f "$cache_file" ]; then
        existing="$(nix eval --json --file "$cache_file")"
      else
        existing='{}'
      fi

      tmp_file="$(mktemp "''${cache_file}.XXXXXX")"
      trap 'rm -f "$tmp_file"' EXIT
      {
        echo "# 由 hm-sync-nvidia 自动生成的本地 NVIDIA 驱动 hash 缓存（gitignored）"
        jq -rn --argjson existing "$existing" --arg ver "$ver" --arg hash "$hash" '
          ($existing + { ($ver): $hash })
          | to_entries
          | sort_by(.key)
          | "{\n" + (map("  \"\(.key)\" = \"\(.value)\";") | join("\n")) + "\n}"
        '
      } > "$tmp_file"
      mv -f "$tmp_file" "$cache_file"
      trap - EXIT

      echo "hm-sync-nvidia: 已写入 $ver = $hash -> $cache_file"
      echo "下一步："
      echo "  home-manager switch --flake ~/.config/home-manager --impure"
      echo "  # 如提示 GPU drivers require an update，请按输出执行对应的 sudo .../non-nixos-gpu-setup"
    '';
  };
in
{
  home.packages = [ hmSyncNvidia ];

  targets.genericLinux.gpu = {
    enable = true;
    nvidia = lib.mkIf nvidiaReady {
      enable = true;
      version = nvidiaVersion;
      sha256 = resolvedHash;
    };
  };

  warnings = lib.optional (wantNvidia && !nvidiaReady) (
    if nvidiaVersion == null then
      "已启用 NVIDIA GPU 集成，但未能检测到 /sys/module/nvidia/version 且未在 machine.local.nix 中指定 gpu.nvidia.version；本次跳过 NVIDIA 驱动集成。"
    else
      "检测到宿主 NVIDIA 驱动版本 ${nvidiaVersion}，但当前锁定的 nixpkgs 与 ${localHashesPath} 中均未找到对应 hash；本次跳过 NVIDIA 驱动集成。请运行 `hm-sync-nvidia` 自动预取并写入缓存后，重新执行 `home-manager switch --flake ~/.config/home-manager --impure`。"
  );
}
