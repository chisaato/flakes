final: prev: {
  # 仿照 uv 使用 symlinkJoin + makeWrapper 注入输入法环境变量，
  # 避免使用 overrideAttrs 导致破坏官方二进制缓存而在本地重复编译。
  sourcegit = prev.symlinkJoin {
    name = "sourcegit-${prev.sourcegit.version}";
    paths = [ prev.sourcegit ];
    nativeBuildInputs = [ prev.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/SourceGit \
        --set GTK_IM_MODULE fcitx \
        --set QT_IM_MODULE fcitx \
        --set XMODIFIERS @im=fcitx
      ln -s $out/bin/SourceGit $out/bin/sourcegit
    '';
  };
}
