{
  config,
  lib,
  pkgs,
  myvars,
  ...
}: let
  home = "/home/${myvars.username}";
  webdavDir = "${home}/Projects/webdav123";
  onedriveDir = "${home}/OneDrive";
  # OneDrive 的 OAuth token 单独放一个配置文件,不写进 agenix 托管的 rclone.conf
  # (那个文件每次 activation 都会被重写,手工加的 remote 会丢)
  onedriveConf = "${home}/.config/rclone/onedrive.conf";
in {
  home.activation = {
    createMountDirectories = config.lib.dag.entryAfter ["install-packages"] ''
      for dir in "${webdavDir}" "${onedriveDir}"; do
        [ -d "$dir" ] || mkdir -p "$dir"
        chown ${myvars.username}:users "$dir" 2>/dev/null || true
        chmod 755 "$dir" 2>/dev/null || true
      done
    '';
  };

  # 123 云盘 WebDAV
  systemd.user.services.rclone-webdav = {
    Unit = {
      Description = "Rclone WebDAV Mount";
      After = ["network-online.target"]; # 确保网络就绪后启动
    };

    Service = {
      Type = "notify";
      ExecStart = "${pkgs.rclone}/bin/rclone mount webdav_123:/webdav/ ${webdavDir} --vfs-cache-mode full";
      # 系统里只有 fusermount3(fuse3),原来的 fusermount 路径已不存在
      ExecStop = "-${pkgs.fuse3}/bin/fusermount3 -u ${webdavDir}";
      Restart = "on-failure";
      RestartSec = "5s";
    };

    Install = {
      WantedBy = ["default.target"]; # 用户登录时自动启动
    };
  };

  # OneDrive(个人版 / 商业版都走这个 remote)
  systemd.user.services.rclone-onedrive = {
    Unit = {
      Description = "Rclone OneDrive Mount";
      After = ["network-online.target"];
      # 还没跑过 `rclone config` 时直接跳过,避免反复重启刷日志
      ConditionPathExists = onedriveConf;
    };

    Service = {
      Type = "notify";
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.rclone}/bin/rclone"
        "mount"
        "onedrive:"
        onedriveDir
        "--config"
        onedriveConf
        "--vfs-cache-mode"
        "full"
        "--vfs-cache-max-size"
        "20G"
        "--vfs-cache-max-age"
        "720h"
        "--dir-cache-time"
        "12h"
        "--onedrive-delta"
        "--log-level"
        "INFO"
      ];
      ExecStop = "-${pkgs.fuse3}/bin/fusermount3 -u ${onedriveDir}";
      Restart = "on-failure";
      RestartSec = "5s";
    };

    Install = {
      WantedBy = ["default.target"];
    };
  };

  #
  #    systemd.user.services.sshfs = {
  #      Unit = {
  #        Description = "Rclone sshfs Mount";
  #        After = [ "network-online.target" ]; # 确保网络就绪后启动
  #      };
  #
  #      Service = {
  #        Type = "notify";
  #        ExecStart = "${pkgs.rclone}/bin/rclone mount webdav: /home/${myvars.username}/webdav123 --vfs-cache-mode full";
  #        ExecStop = "/run/current-system/sw/bin/fusermount -u /home/${myvars.username}/webdav123";
  #        Restart = "on-failure";
  #        RestartSec = "5s";
  #      };
  #
  #      Install = {
  #        WantedBy = [ "default.target" ]; # 用户登录时自动启动
  #      };
  #    };
}
