final: prev: {
  # 将 packer 替换为来自 HashiCorp 官方发布的预编译二进制（由 nvfetcher 管理）
  # 避免在本地经历长达 7 分钟的 Go Modules 下载与源码编译
  packer = final.packer-bin;
}
