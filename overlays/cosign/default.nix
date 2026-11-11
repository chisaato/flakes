final: prev: {
  # 直接将 cosign 替换为来自 GitHub Release 的预编译二进制版本（由 nvfetcher 管理）
  cosign = final.cosign-bin;
}
