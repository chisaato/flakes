final: prev: {
  # 当 nixpkgs 中的 antigravity-hub 版本落后于 nvfetcher 追踪的官方最新版时，覆盖为新版本预编译包
  antigravity-hub =
    if
      prev.stdenv.hostPlatform.system == "x86_64-linux"
      && prev.lib.versionOlder prev.antigravity-hub.version final.antigravity-hub-bin.version
    then
      final.antigravity-hub-bin
    else
      prev.antigravity-hub;

  # 当 nixpkgs 中的 antigravity-cli 版本落后于 nvfetcher 追踪的官方最新版时，覆盖为新版本预编译包
  antigravity-cli =
    if
      prev.stdenv.hostPlatform.system == "x86_64-linux"
      && prev.lib.versionOlder prev.antigravity-cli.version final.antigravity-cli-bin.version
    then
      final.antigravity-cli-bin
    else
      prev.antigravity-cli;
}
