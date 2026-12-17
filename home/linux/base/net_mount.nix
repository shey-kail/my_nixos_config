{
  config,
  lib,
  pkgs,
  myvars,
  ...
}:
let
  home = "/home/${myvars.username}";
  webdavDir = "${home}/Projects/OneDrive";
in
{
  home.activation = {
    createMountDirectories = config.lib.dag.entryAfter [ "install-packages" ] ''
      for dir in "${webdavDir}" ; do
        [ -d "$dir" ] || mkdir -p "$dir"
        chown ${myvars.username}:users "$dir" 2>/dev/null || true
        chmod 755 "$dir" 2>/dev/null || true
      done
    '';
  };

  # 123 云盘 WebDAV
  systemd.user.services.rclone-onedrive = {
    Unit = {
      Description = "Rclone OneDrive Mount";
      After = [ "network-online.target" ]; # 确保网络就绪后启动
    };

    Service = {
      Type = "notify";
      ExecStart = "${pkgs.rclone}/bin/rclone mount onedrive:/ ${webdavDir} --vfs-cache-mode full";
      # 系统里只有 fusermount3(fuse3),原来的 fusermount 路径已不存在
      ExecStop = "-${pkgs.fuse3}/bin/fusermount3 -u ${webdavDir}";
      Restart = "on-failure";
      RestartSec = "5s";
    };

    Install = {
      WantedBy = [ "default.target" ]; # 用户登录时自动启动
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
