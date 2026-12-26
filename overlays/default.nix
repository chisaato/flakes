rec {
  # 导入所有 overlay 目录
  sourcegit = import ./sourcegit;
  cosign = import ./cosign;
  uv = import ./uv;
  fnm = import ./fnm;
  pixi = import ./pixi;
  musicfox = import ./musicfox;
  git-credential-oauth = import ./git-credential-oauth;
  packer = import ./packer;
  kubernetes = import ./kubernetes;
  antigravity = import ./antigravity;

  # 这里可以添加更多 overlays，例如：
  # myoverlay = import ./myoverlay;

  # 默认 overlay，组合所有 overlays
  default = final: prev:
    let
      overlays = [
        sourcegit
        cosign
        uv
        fnm
        pixi
        musicfox
        git-credential-oauth
        packer
        kubernetes
        antigravity
        # 添加更多 overlays 到这个列表，例如：
        # myoverlay
      ];
    in
    builtins.foldl' (acc: overlay: acc // (overlay final prev)) {} overlays;
}