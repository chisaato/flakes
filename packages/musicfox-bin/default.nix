{
  stdenv,
  lib,
  sources,
  alsa-lib,
  flac,
  patchelf,
  unzip,
}:

stdenv.mkDerivation rec {
  pname = "musicfox-bin";
  inherit (sources.musicfox-bin) version src;

  # 上游二进制已是 stripped；patchelf 扩展字符串表后 .dynsym/.dynstr 不在
  # PT_LOAD 段内，fixup 阶段的 strip 重排 section 会导致加载即段错误，须禁用。
  dontStrip = true;

  # 官方二进制为动态链接 ELF，NEEDED: libFLAC.so.8 / libasound.so.2 / libc.so.6。
  # nixpkgs flac 1.5.0 的 soname 已是 libFLAC.so.14（无旧版 flac 包），autoPatchelfHook
  # 无法按 libFLAC.so.8 匹配；二进制无符号版本要求，且所需 18 个 FLAC API 符号在
  # libFLAC.so.14 中全部存在，故用 --replace-needed 改写 soname，其余依赖走 rpath。
  # 注意：patchelf 0.15.2 单次调用合并多个参数会产出损坏的二进制（加载即段错误），
  # 必须顺序分多次调用。
  nativeBuildInputs = [
    patchelf
    unzip
  ];

  rpath = lib.makeLibraryPath [
    alsa-lib
    flac
    stdenv.cc.libc
  ];

  installPhase = ''
    install -Dm755 musicfox $out/bin/musicfox
    patchelf --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" $out/bin/musicfox
    patchelf --replace-needed libFLAC.so.8 libFLAC.so.14 $out/bin/musicfox
    patchelf --set-rpath "$rpath" $out/bin/musicfox
  '';

  meta = with lib; {
    description = "Terminal NetEase Cloud Music client based on go-musicfox (binary release)";
    homepage = "https://github.com/go-musicfox/go-musicfox";
    license = licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "musicfox";
  };
}
