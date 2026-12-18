{
  config,
  lib,
  pkgs,
  myvars,
  ...
}: let
  home = "/home/${myvars.username}";
  onedriveDir = "${home}/Projects/OneDrive";
  rcloneConf = "${home}/.config/rclone/rclone.conf";
  rcloneSeed = "/run/agenix/shey_rclone";
  # 记录上次用 agenix 种子覆盖配置时的哈希,避免每次 activation 都把
  # rclone 自己回写的刷新后 token 冲掉
  rcloneStamp = "${home}/.config/rclone/.agenix-shey_rclone.sha256";
in {
  home.activation = {
    createMountDirectories = config.lib.dag.entryAfter ["install-packages"] ''
      for dir in "${onedriveDir}" ; do
        [ -d "$dir" ] || mkdir -p "$dir"
        chown ${myvars.username}:users "$dir" 2>/dev/null || true
        chmod 755 "$dir" 2>/dev/null || true
      done
    '';

    # rclone 会把刷新后的 OAuth token 写回配置文件,所以不能直接 symlink 到
    # agenix 的只读文件(/run/agenix/*),否则日志会不停报
    # "Failed to save config ... permission denied"。
    # 做法:agenix 只提供种子,这里在种子变化或文件缺失时复制成 0600 的可写文件;
    # 之后 token 由 rclone 自己维护,下次 activation 只要种子没变就不覆盖。
    seedRcloneConfig = config.lib.dag.entryAfter ["install-packages"] ''
      seed="${rcloneSeed}"
      conf="${rcloneConf}"
      stamp="${rcloneStamp}"
      if [ -r "$seed" ]; then
        current="$(${pkgs.coreutils}/bin/sha256sum "$seed" | ${pkgs.coreutils}/bin/cut -d' ' -f1)"
        previous="$(${pkgs.coreutils}/bin/cat "$stamp" 2>/dev/null || true)"
        # 老配置里这里可能是 agenix 放的只读 symlink,先拆掉
        if [ -L "$conf" ]; then
          rm -f "$conf"
        fi
        if [ ! -e "$conf" ] || [ "$current" != "$previous" ]; then
          ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$conf")"
          ${pkgs.coreutils}/bin/install -m 0600 "$seed" "$conf"
          ${pkgs.coreutils}/bin/printf '%s\n' "$current" > "$stamp"
        fi
      fi
    '';
  };

  # OneDrive(rclone mount;remote 定义在 agenix 管理的 rclone.conf 里)
  systemd.user.services.rclone-onedrive = {
    Unit = {
      Description = "Rclone OneDrive Mount";
      After = ["network-online.target"]; # 确保网络就绪后启动
    };

    Service = {
      Type = "notify";
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.rclone}/bin/rclone"
        "mount"
        "onedrive:"
        onedriveDir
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
      # 系统里只有 fusermount3(fuse3),原来的 fusermount 路径已不存在
      ExecStop = "-${pkgs.fuse3}/bin/fusermount3 -u ${onedriveDir}";
      Restart = "on-failure";
      RestartSec = "5s";
    };

    Install = {
      WantedBy = ["default.target"]; # 用户登录时自动启动
    };
  };
}
