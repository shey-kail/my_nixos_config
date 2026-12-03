# 节点小宝(owjdxb)—— 远程访问 / NAT 穿透客户端
#
# 官方安装脚本在普通 Linux 上做的事是:
#   下载 tgz → 解压到 ./owjdxb/ → 写 /etc/systemd/system/owjdxb.service
#   (Type=oneshot, User=root, WorkingDirectory=<dir>/owjdxb, ExecStart=start.sh)
#   → systemctl enable --now owjdxb
#
# NixOS 上的两个关键差异:
#   1) 程序会往**自己所在的目录**写设备标识(.dmac / .dmacv1),store 是只读的,
#      所以要在 activation 里把程序树复制到 /var/lib/owjdxb/app 再运行
#      (cp -rf 只覆盖包内文件,已有的 .dmac 会保留,升级不会导致设备重新绑定)
#   2) 数据目录用二进制支持的 OWAPP_STORE_PATH 指到 /var/lib/owjdxb/data,
#      与程序目录分开,升级时数据不丢
{
  pkgs,
  lib,
  ...
}: let
  pkg = pkgs.owjdxb;
  appDir = "/var/lib/owjdxb/app";
  dataDir = "/var/lib/owjdxb/data";
in {
  # 每次 switch 都把程序树同步到可写目录(几 MB,开销可忽略)
  system.activationScripts.owjdxbInstall = ''
    mkdir -p ${appDir} ${dataDir}
    cp -rf ${pkg}/opt/owjdxb/. ${appDir}/
    chmod -R u+w ${appDir}
  '';

  systemd.tmpfiles.rules = [
    "d /var/lib/owjdxb 0755 root root -"
    "d ${appDir} 0755 root root -"
    "d ${dataDir} 0755 root root -"
  ];

  systemd.services.owjdxb = {
    description = "节点小宝 (owjdxb) NAT 穿透客户端";
    documentation = ["https://iepose.com"];
    after = ["network.target"];
    wants = ["network.target"];
    wantedBy = ["multi-user.target"];

    # start.sh 里用到 sh / date / chmod / find
    path = with pkgs; [coreutils findutils];

    environment = {
      OWAPP_STORE_PATH = dataDir;
    };

    serviceConfig = {
      # 与官方 unit 一致:start.sh 内部带 -d 自行守护化,所以是 oneshot + RemainAfterExit
      Type = "oneshot";
      RemainAfterExit = true;
      User = "root";
      Group = "root";
      WorkingDirectory = appDir;
      ExecStart = "${appDir}/start.sh";
      ExecStop = "${appDir}/stop.sh";
      # 真正的进程是 start.sh 拉起的子进程,不要一起打死
      KillMode = "process";
      StandardOutput = "journal";
      StandardError = "journal";
    };
  };
}
