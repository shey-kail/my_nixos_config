# 青云梯-极速版(pkgs/qytapp-speed,闭源 Flutter 客户端)把一批系统工具路径写死在
# /bin/* 和 /usr/bin/* 下(用 Process.run 直接 exec 绝对路径,不走 PATH):
#   /bin/{chmod,chown,cp,mv,rm,mkdir,ffmpeg}
#   /usr/bin/{stat,mktemp,sha256sum,cut,ffmpeg}
# NixOS 的 /bin -> /usr/bin 里只有 sh/env,这些命令都不存在。
# 点「更新节点」时它会执行
#   /bin/chmod 700 ~/.local/share/com.qytapp.clients.apex/.apex-runtime
# execve 失败(ENOENT),客户端把异常显示成「更新节点失败，请检查储存空间」。
# 这里在 /usr/bin 下补上指向 NixOS 对应工具的兼容软链。
{pkgs, ...}: {
  systemd.tmpfiles.rules = [
    "L+ /usr/bin/chmod - - - - ${pkgs.coreutils}/bin/chmod"
    "L+ /usr/bin/chown - - - - ${pkgs.coreutils}/bin/chown"
    "L+ /usr/bin/cp - - - - ${pkgs.coreutils}/bin/cp"
    "L+ /usr/bin/mv - - - - ${pkgs.coreutils}/bin/mv"
    "L+ /usr/bin/rm - - - - ${pkgs.coreutils}/bin/rm"
    "L+ /usr/bin/mkdir - - - - ${pkgs.coreutils}/bin/mkdir"
    "L+ /usr/bin/stat - - - - ${pkgs.coreutils}/bin/stat"
    "L+ /usr/bin/mktemp - - - - ${pkgs.coreutils}/bin/mktemp"
    "L+ /usr/bin/sha256sum - - - - ${pkgs.coreutils}/bin/sha256sum"
    "L+ /usr/bin/cut - - - - ${pkgs.coreutils}/bin/cut"
    "L+ /usr/bin/ffmpeg - - - - ${pkgs.ffmpeg-full}/bin/ffmpeg"
  ];
}
