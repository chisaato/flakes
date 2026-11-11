---
name: nix-flake-package-update
description: 当用户需要更新或新增 Nix flake、Home Manager、NixOS 或本地 custom packages 软件包时调用。优先使用 nvfetcher 进行自动抓取与哈希计算，严格使用 symlinkJoin wrapper 避免 overrideAttrs 破坏官方二进制缓存，并使用 nix eval/build 进行闭环验证。
disable-model-invocation: true
---

# Nix 软件包升级与源管理规范 (Nix Flake Package Update)

本技能用于指导 Agent 在本仓库（Flake、Home Manager、Overlays 以及 `packages/` 目录）中**更新现有软件包**或**新增软件包**。

---

## 核心准则

1. **自动化优先（拒绝手动算 Hash）**：本仓库全面采用 **`nvfetcher`** 进行版本管理与哈希计算。凡是来自 GitHub Releases 或外部可下载的二进制资产，必须优先配置在 `packages/nvfetcher.toml` 中，通过 `nvfetcher` 全自动更新并生成 `packages/_sources/generated.nix`，禁止人工执行 `nix store prefetch-file`。
2. **严禁使用 `overrideAttrs` 包装环境变量（保护官方二进制缓存）**：为现有 nixpkgs 软件包注入环境变量（如 `fcitx`、`WAYLAND_DISPLAY`）或命令行参数时，**绝对禁止使用 `overrideAttrs`**（这会破坏 cache.nixos.org 缓存，导致本地耗费数十分钟进行全量源码重编）。必须统一使用 **`symlinkJoin + makeWrapper`**（参考 `uv` 和 `sourcegit` 模式）。
3. **基于实测验证（No-Link Build）**：所有改动在交付前必须通过 `nix build --no-link --impure` 验证，确保能够成功求值与构建。

---

## 工作流 1：由 `nvfetcher` 托管的软件包（主导与推荐模式）

所有独立的预编译二进制（如 GitHub Releases、DBeaver 官网下载包）统一交由 `packages/nvfetcher.toml` 管理。

### 1. 配置规则形态
查看或编辑 `packages/nvfetcher.toml`：
- **GitHub Release 自动追踪型**（如 `cosign-bin`, `fnm-bin`, `pixi-bin`）：
  ```toml
  [tool-bin]
  src.github = "owner/repo"
  fetch.url = "https://github.com/owner/repo/releases/download/$ver/tool-$ver-linux-amd64.tar.gz"
  ```
- **手动指定版本号型 / 独立商业软件**（如 `dbeaver-ue-bin-linux`）：
  ```toml
  [dbeaver-ue-bin-linux]
  src.manual = "26.2.0"
  fetch.url = "https://downloads.dbeaver.net/ultimate/$ver/dbeaver-ue-$ver-linux-x86_64.tar.gz"
  ```

### 2. 执行版本更新
- **对于 GitHub Releases**：nvfetcher 会自动请求 API 检测最新 Release。
  ```bash
  # 仅更新特定包
  cd packages && nvfetcher -o _sources -f tool-bin
  # 或更新所有配置
  cd packages && nvfetcher -o _sources
  ```
- **对于 `src.manual` 的软件包（如 DBeaver）**：
  直接在 `packages/nvfetcher.toml` 中修改版本号（例如 `src.manual = "26.3.0"`），然后运行：
  ```bash
  cd packages && nvfetcher -o _sources -f dbeaver-ue-bin-linux
  ```
  `nvfetcher` 会自动下载对应资产并计算出正确的 SHA256 写入 `_sources/generated.nix`。

### 3. 新增软件包模板
1. 在 `packages/nvfetcher.toml` 中添加新条目；
2. 运行 `cd packages && nvfetcher -o _sources -f <package-name>`；
3. 创建 `packages/<package-name>/default.nix`：
   ```nix
   { stdenv, sources, lib, autoPatchelfHook }:
   stdenv.mkDerivation {
     pname = "<package-name>";
     inherit (sources.<package-name>) version src;
     # 动态链接的 ELF 二进制需引入 autoPatchelfHook
     nativeBuildInputs = [ autoPatchelfHook ];
     installPhase = ''
       install -Dm755 <binary> $out/bin/<binary>
     '';
   }
   ```
4. 在 `packages/packages.nix` 的 `self_base` 集合中注册；
5. 若需要全局 NTR 替换同名包，在 `overlays/<package-name>/default.nix` 中指定：
   ```nix
   final: prev: {
     <pkg> = final.<package-name>;
   }
   ```
6. **重要**：必须将新文件加入 Git 暂存区，否则 Flake 无法感知：
   ```bash
   git add packages/nvfetcher.toml packages/_sources packages/<package-name>
   ```

---

## 工作流 2：软件包环境包装（Wrapper 模式）

当需要对已有 Nix 软件包打补丁或注入环境变量（如输入法环境变量）时：

- **错误做法**（导致本地强制源码重编）：
  ```nix
  # 严禁：使用 overrideAttrs 破坏二进制缓存
  final: prev: {
    foo = prev.foo.overrideAttrs (old: { preInstall = "..."; });
  }
  ```
- **正确做法**（0 秒复用官方预编译二进制）：
  ```nix
  final: prev: {
    foo = prev.symlinkJoin {
      name = "foo-${prev.foo.version}";
      paths = [ prev.foo ];
      nativeBuildInputs = [ prev.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/foo \
          --set GTK_IM_MODULE fcitx \
          --set QT_IM_MODULE fcitx \
          --set XMODIFIERS @im=fcitx
      '';
    };
  }
  ```

---

## 工作流 3：手动哈希兜底（仅在不适用 nvfetcher 时使用）

仅针对无法由 nvfetcher 简单表达的源码构建（如带有 `vendorHash` 的 `buildGoModule`）：

1. 使用官方工具预取哈希：
   ```bash
   nix store prefetch-file --hash-type sha256 --json "<URL>"
   ```
2. 对于 Go 模块：
   - 更新 `src.hash`；
   - 临时设 `vendorHash = lib.fakeHash;`；
   - 运行构建抓取真实 `got: sha256-...` 并替换。

---

## 验证清单（构建前必做）

每次更新后，务必按以下顺序执行验证：

1. **暂存全部改动**（保证 Flake 能读取新增文件）：
   ```bash
   git add -A
   ```
2. **单独验证该软件包构建**：
   ```bash
   nix build .#homeConfigurations.<username>.pkgs.<package-name> --impure --no-link
   ```
3. **全局 Dry-Run 确认没有意外编译**：
   ```bash
   nix build .#homeConfigurations.<username>.activationPackage --dry-run --impure
   ```
   检查 `these X derivations will be built`，确保没有大体积源码包被触发无谓编译。

---

## 检查总结（Checklist）

- [ ] 是否优先使用了 `nvfetcher` 而非手工抄写 Hash？
- [ ] 新增或修改的文件是否已通过 `git add` 暂存？
- [ ] 对官方包的环境变量注入是否采用了 `symlinkJoin + makeWrapper` 保护缓存？
- [ ] `nix build --no-link` 是否验证通过？
