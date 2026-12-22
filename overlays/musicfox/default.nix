final: prev: {
  # nixpkgs 缓存版 go-musicfox 版本滞后，直接替换为 GitHub Release 预编译二进制
  # （由 nvfetcher 管理，libFLAC soname 兼容处理见 packages/musicfox-bin/default.nix）
  go-musicfox = final.musicfox-bin;
}
