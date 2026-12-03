# 节点小宝(owjdxb)—— 闭源预编译的远程访问/NAT 穿透工具
#
# 官方安装方式是在普通 Linux 上执行 `curl -fsSL https://iepose.com/install.sh | sudo bash`,
# 它会下载 owjdxb_linux_x64_<ver>-<build>.tgz 解压到当前目录并写一个
# /etc/systemd/system/owjdxb.service(Type=oneshot, root, 跑 start.sh)。
#
# 这里只做"把包放到 store 里"的部分,服务与可写目录由 NixOS 模块负责
# (见 modules/nixos/base/owjdxb.nix):
#   - 二进制只有 glibc 依赖,用 autoPatchelfHook 改好解释器/RPATH,
#     不依赖 nix-ld
#   - 程序会往自己的安装目录写设备标识(.dmac/.dmacv1),所以运行时要有一份
#     可写副本;数据目录可用 OWAPP_STORE_PATH 单独指定
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  glibc,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "owjdxb";
  version = "4.3.5";

  src = fetchurl {
    url = "https://cdn.ionewu.com/upgrade/jdxb/owjdxb_linux_x64_${finalAttrs.version}-722.tgz";
    hash = "sha256-/ShmkKePzgqbdpNHVv69BDH/6AvqDlaL4pIuSwGpY3M=";
  };

  nativeBuildInputs = [autoPatchelfHook];
  buildInputs = [glibc];

  # tgz 解开后是 owjdxb/ 目录,里面:
  #   start.sh / stop.sh          启动/停止(内部 cd 到自己所在目录再跑 bin/owjdxb)
  #   bin/owjdxb                  主程序(动态链接,仅 glibc)
  #   ownbsv/{ownbsvman,serv.sh,NodeBabyLinkService}  链路服务(static)
  unpackPhase = ''
    runHook preUnpack
    tar -xzf "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/opt"
    cp -a owjdxb "$out/opt/owjdxb"

    # 官方脚本的 chmod 等价操作(解包后权限可能不全)
    chmod +x "$out/opt/owjdxb/start.sh" "$out/opt/owjdxb/stop.sh"
    find "$out/opt/owjdxb/bin" "$out/opt/owjdxb/ownbsv" -type f -exec chmod +x {} \;
    runHook postInstall
  '';

  meta = {
    description = "节点小宝 (owjdxb) — NAT 穿透/远程访问客户端(闭源预编译)";
    homepage = "https://iepose.com";
    license = lib.licenses.unfree;
    mainProgram = "owjdxb";
    platforms = ["x86_64-linux"];
  };
})
