final: prev: {
  # 直接将 fnm 替换为 GitHub Release 预编译二进制（由 nvfetcher 管理）
  # 彻底避免 Rust 源码构建时遇到本地 zstd 动态库或编译耗时过长的问题
  fnm = final.fnm-bin;
}
