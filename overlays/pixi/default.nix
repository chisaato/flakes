final: prev: {
  # 直接将 pixi 替换为 GitHub Release 预编译 musl 静态二进制（由 nvfetcher 管理）
  # 避免因缺少依赖或本地 Rust 编译而报错
  pixi = final.pixi-bin;
}
