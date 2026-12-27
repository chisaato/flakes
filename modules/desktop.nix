{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.my.desktop.enable = lib.mkEnableOption "Desktop GUI applications";

  config = lib.mkIf config.my.desktop.enable {
    home.packages = with pkgs; [
      feishu
      sourcegit
      # 自打包
      dbeaver-ue-bin
      dbeaver-te-bin
      crossdesk-bin
    ];

    systemd.user.services.crossdesk = {
      Unit = {
        Description = "CrossDesk remote desktop client";
        PartOf = [ "graphical-session.target" ];
        After = [
          "graphical-session.target"
          "xdg-desktop-autostart.target"
          "xdg-desktop-portal.service"
        ];
        StartLimitIntervalSec = 500;
        StartLimitBurst = 5;
      };
      Service = {
        # 等待桌面托盘与 xdg-desktop-portal 初始化完成，与 Sunshine 保持一致
        ExecStartPre = "${pkgs.coreutils}/bin/sleep 5";
        ExecStart = "${pkgs.crossdesk-bin}/bin/crossdesk --autostart --no-headless";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
