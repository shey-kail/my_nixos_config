{
  pkgs,
  lib,
  myvars,
  ...
}: let
  daeConfig = ./config.dae;
  daeBin = lib.getExe pkgs.dae;

  # ------------------------------------------------------------------
  # 配置以 0600 落盘到 /etc/dae/config.dae。上游节点固定为本机青云梯
  # (socks5://127.0.0.1:7890),不再依赖订阅文件。
  # ------------------------------------------------------------------
  cfgDir = "/etc/dae";

  # 把配置以 0600 落到 /etc/dae/config.dae。
  #
  # 不能直接用 environment.etc:它生成的是指向 nix store 的软链,而 store 里的
  # 文件是 0444(dae 会拒绝:"permissions 0644 are too open; requires the file
  # is NOT writable by the same group and NOT accessible by others")。
  # 配置文件本身不含密钥,但仍按 dae 的要求收紧权限。
  installConfigScript = pkgs.writeShellScript "dae-install-config" ''
    set -e
    mkdir -p ${cfgDir}
    chmod 0700 ${cfgDir}
    # 先 unlink:旧版本用 environment.etc 生成的是指向 store 的软链,
    # 而 install 默认会跟随目标软链写入(会去写只读的 store 文件)
    rm -f ${cfgDir}/config.dae
    ${pkgs.coreutils}/bin/install -m 0600 ${daeConfig} ${cfgDir}/config.dae
    # 显式再 chmod 一次,确保不受任何 umask/实现差异影响
    chmod 0600 ${cfgDir}/config.dae
  '';

  # dae 启停时给桌面发通知(托盘气泡)。
  #
  # dae 是系统服务(root),而通知要投递到用户会话的 D-Bus,所以要:
  #   1. 找到该用户的活跃图形会话对应的 session bus(/run/user/<uid>/bus)
  #   2. 用 runuser 切到该用户身份再 notify-send(通知守护进程只接受同 uid 的消息)
  # 没有图形会话(例如从 SSH 启动、或开机阶段)时静默跳过。
  notifyScript = pkgs.writeShellScript "dae-notify" ''
    mode="''${1:-}"
    case "$mode" in
      start) title="dae 已启动"; body="代理已接管流量(经青云梯出站)"; icon="network-vpn" ;;
      stop)  title="dae 已停止"; body="流量已恢复直连";                  icon="network-offline" ;;
      *) exit 0 ;;
    esac

    user="${myvars.username}"
    uid="$(${pkgs.coreutils}/bin/id -u "$user" 2>/dev/null)" || exit 0
    runtime="/run/user/$uid"
    bus="$runtime/bus"
    [ -S "$bus" ] || exit 0

    # 只有存在活跃图形会话时才提示(避免 SSH/开机阶段刷错误)
    ${pkgs.systemd}/bin/loginctl list-sessions --no-legend 2>/dev/null \
      | while read -r sid s_uid s_user _rest; do
          [ "$s_user" = "$user" ] || continue
          state="$(${pkgs.systemd}/bin/loginctl show-session "$sid" -p State --value 2>/dev/null)"
          [ "$state" = "active" ] || continue
          echo found
        done | grep -q found || exit 0

    ${pkgs.util-linux}/bin/runuser -u "$user" -- \
      ${pkgs.coreutils}/bin/env \
        DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
        XDG_RUNTIME_DIR="$runtime" \
        ${pkgs.libnotify}/bin/notify-send -a dae -i "$icon" -u normal -t 8000 "$title" "$body" \
      2>/dev/null || true
  '';
in {
  services.dae = {
    # enable 必须为 true,让 nixpkgs 生成完整的 dae.service(含 ExecStart/配置校验)。
    # "不自动启动"靠下方 systemd.services.dae.wantedBy = lib.mkForce [] 实现。
    enable = true;
    openFirewall = {
      enable = true;
      port = 12345;
    };
    package = pkgs.dae;
    configFile = daeConfig;
  };

  # 修 dae 2.1.1 在 NixOS 默认 rp_filter=2 下的断流:
  # systemd 自带 /etc/sysctl.d/50-default.conf 把
  #   net.ipv4.conf.default.rp_filter = 2
  #   net.ipv4.conf.*.rp_filter = 2
  # 设成 2。dae 先在宿主 netns 创建 netkit 对 dae0/dae0peer(创建设备时继承
  # default.rp_filter=2),再把 dae0peer 移进 daens;内核按
  # max(conf.all, conf.dae0peer) 算有效值 → daens 里 rp_filter=2,重定向进
  # tproxy 的流量被反向路径检查丢掉,表现为 pure SYN refused rewrite、DNS 上游
  # i/o timeout、DNS ingress fast path failed 等;daemon 自己的节点健康检查和
  # 直连不受影响。上游 issue #1194 的修复(PR #1195)还没进 2.1.1,这里从宿主侧
  # 把默认值改成 0,新建 netkit 设备会继承 0。
  boot.kernel.sysctl = {
    "net.ipv4.conf.default.rp_filter" = 0;
    "net.ipv4.conf.all.rp_filter" = 0;
  };

  # 配置以 0600 复制到 /etc/dae/config.dae(见 installConfigScript 注释:
  # environment.etc 的 0444 软链会被 dae 以 "permissions are too open" 拒绝)。
  # 这里在 activation 阶段先放一份,dae 启动时(ExecStartPre)还会再刷一次。
  system.activationScripts.dae-config = ''
    mkdir -p ${cfgDir}
    chmod 0700 ${cfgDir}
    rm -f ${cfgDir}/config.dae
    ${pkgs.coreutils}/bin/install -m 0600 ${daeConfig} ${cfgDir}/config.dae
    chmod 0600 ${cfgDir}/config.dae
  '';

  # 配置目录
  systemd.tmpfiles.rules = [
    "d ${cfgDir} 0700 root root -"
  ];

  # dae 是唯一的代理出口:上游固定为本机青云梯,做 DNS 与流量分流。
  systemd.services.dae = {
    # 服务保留但默认不自动启动;需要时手动 `sudo systemctl start dae`。
    # 覆盖 nixpkgs 的 wantedBy=[ "multi-user.target" ],必须用 mkForce。
    wantedBy = lib.mkForce [];
    unitConfig = {
      Description = "dae Service";
    };
    serviceConfig = {
      # 不用 LoadCredential,直接用 /etc/dae/config.dae(真实路径,权限由下面的
      # ExecStartPre 保证为 0600)
      LoadCredential = lib.mkForce [];
      # 顺序:先按 0600 落配置(否则 dae 报 permissions too open),再校验配置
      ExecStartPre = lib.mkForce [
        ""
        "${installConfigScript}"
        "${daeBin} validate -c ${cfgDir}/config.dae"
      ];
      ExecStart = lib.mkForce [
        ""
        "${daeBin} run --disable-timestamp -c ${cfgDir}/config.dae"
      ];
      # 启停时在桌面(托盘)弹通知
      ExecStartPost = ["${notifyScript} start"];
      ExecStopPost = ["${notifyScript} stop"];
    };
  };
}
