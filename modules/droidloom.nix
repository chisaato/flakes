{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.my.droidloom.enable = lib.mkEnableOption "Droidloom user-level Wayland presenter overlay";

  config = lib.mkIf config.my.droidloom.enable {
    home.packages = [
      pkgs.droidloom-wayland
    ];

    # Override the system-installed user unit to launch our Nix-built presenter
    # (ESC/right-click Back, Ctrl+wheel/drag pinch-to-zoom, clean window close).
    xdg.configFile."systemd/user/droidloom.service.d/nix-wayland.conf".text = ''
      [Service]
      ExecStart=
      ExecStart=${pkgs.droidloom-wayland}/bin/droidloom-wayland
    '';
  };
}
