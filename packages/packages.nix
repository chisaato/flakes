{
  pkgs,
  inputs ? null,
  filterByPlatform ? false,
}:
let
  inherit (pkgs) lib system;
  utils = import ../utils;
  callPackage = pkgs.newScope (
    self
    // {
      sources = callPackage ./_sources/generated.nix { };
    }
  );
  self = self_base;

  self_base = {
    garden-bin = callPackage ./garden-bin { };
    git-credential-oauth-bin = callPackage ./git-credential-oauth-bin { };
    dbeaver-ue-bin = callPackage ./dbeaver-ue-bin { inherit (pkgs) autoSignDarwinBinariesHook; };
    dbeaver-te-bin = callPackage ./dbeaver-te-bin { inherit (pkgs) autoSignDarwinBinariesHook; };
    chart-releaser = callPackage ./chart-releaser-bin { };
    chart-releaser-bin = callPackage ./chart-releaser-bin { };
    acloud-toolkit-bin = callPackage ./acloud-toolkit-bin { };
    cosign-bin = callPackage ./cosign-bin { };
    pixi-bin = callPackage ./pixi-bin { };
    musicfox = callPackage ./musicfox { };
    fnm-bin = callPackage ./fnm-bin { };
    packer-bin = callPackage ./packer-bin { };
    kubectl-bin = callPackage ./kubectl-bin { };
    kind-bin = callPackage ./kind-bin { };
    minikube-bin = callPackage ./minikube-bin { };
    antigravity-appimage = callPackage ./antigravity-appimage { };
    antigravity-hub-bin = callPackage ./antigravity-hub-bin { inherit (pkgs) antigravity-hub; };
    antigravity-cli-bin = callPackage ./antigravity-cli-bin { inherit (pkgs) antigravity-cli; };
    antigravity-cli-selfupdate = callPackage ./antigravity-cli-selfupdate { };
    crossdesk-bin = callPackage ./crossdesk-bin { };
    droidloom-wayland = callPackage ./droidloom-wayland { };
  };

in
if filterByPlatform then
  pkgs.lib.filterAttrs (n: v: utils.checkPlatform pkgs.system v) self
else
  self
