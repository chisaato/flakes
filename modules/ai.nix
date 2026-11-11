{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.my.ai.enable = lib.mkEnableOption "AI Dev Tools";

  config = lib.mkIf config.my.ai.enable {
    home.packages = with pkgs; [
      # 谷歌 AGY
      antigravity-hub
      antigravity-ide-fhs
      antigravity-acp
      antigravity-cli
    ];
  };
}
