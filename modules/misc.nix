{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.my.misc.enable = lib.mkEnableOption "Miscellaneous CLI tools" // {
    default = true;
  };

  config = lib.mkIf config.my.misc.enable {
    # SDK 分目录安装，版本选择仍由 mise use -g 管理。
    xdg.configFile."mise/conf.d/dotnet.toml".text = ''
      [settings]
      dotnet.isolated = true
    '';

    home.packages = with pkgs; [
      # GitHub CLI
      gh
      # NoaAtlas CLI
      atlas
      # GitLab CLI
      glab
      # Git OAuth 凭证助手
      git-credential-oauth
      act
      just
      just-lsp
      q
      yq-go
      tokei
      gdu
      pixi
      mise
      devbox
      uv
      ruby
      etcd
      ddev
      crc
      # 网络工具
      wgcf
      wireproxy
      # usque`
      # 其他
      bento4
      apktool
      apksigner
      payload-dumper-go
      xwin
      yaml-language-server
      openapi-generator-cli
      # 数据库
      postgresql
      mariadb
      mongosh
      cloudflared
      # scrcpy 系列
      scrcpy
      qtscrcpy
      usque
      # 谷歌 AntiGravity
      # antigravity-ide
      # antigravity-cli
      codegraph
      # 中文自动 Pangu
      autocorrect
      # 终端网易云音乐客户端
      go-musicfox
    ];
  };
}
