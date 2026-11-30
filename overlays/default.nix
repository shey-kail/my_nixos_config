{
  inputs,
  lib,
  ...
}: let
  inherit (lib) strings;
  inherit (lib.attrsets) filterAttrs attrNames;
  overlayDir = ./overlay;
  files = attrNames (
    filterAttrs (path: type: type == "regular" && strings.hasSuffix ".nix" path) (
      builtins.readDir overlayDir
    )
  );

  # 本地手写 overlay:从 overlay/*.nix 自动 import
  localOverlays = map (f: import (toString overlayDir + "/${f}")) files;

  # 山东通三件套:各自注入对应 deb 源(sdt-src 目录里的三个 deb)
  sdtOverlay = final: prev: let
    sdt = inputs.sdt-src;
  in {
    shandongtong = prev.callPackage ../pkgs/shandongtong {src = "${sdt}/shandongtong.deb";};
    atrust = prev.callPackage ../pkgs/atrust {src = "${sdt}/atrust.deb";};
    sdmeeting = prev.callPackage ../pkgs/sdmeeting {src = "${sdt}/sdmeeting.deb";};
  };

  # openviking 的 ov-cli 构建修复(见下方 ovCliFix 注释)
  ovCliFix = final: prev: let
    fixedOvCli = prev.ov-cli.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [final.zstd];
    });
  in {
    ov-cli = fixedOvCli;
    # 主包是输入自己 mkPackages 里 callPackage 出来的,内部引用的是它自己的
    # ov-cli,不吃 final.ov-cli,所以要显式把修好的传进去
    openviking = prev.openviking.override {ov-cli = fixedOvCli;};
  };

  # 第三方 flake overlay:在这里集中登记
  flakeOverlays = [
    # office-fonts:基于 chinese-fonts-overlay 的字体集(含全部上游字体
    # + 自定义的仿宋_GB2312 / 楷体_GB2312 公文国标字体)
    inputs.office-fonts.overlays.default

    # printer-drivers:佳能 UFR II + 得力 GDI 私有打印驱动
    inputs.printer-drivers.overlays.default

    # llm-agents:numtide 维护的 AI 编码 agent 工具集
    # (DeepSeek Harness dsh / codex / opencode / claude-code 等,每日自动更新)
    inputs.llm-agents.overlays.shared-nixpkgs

    # openviking:agent 记忆/上下文数据库(提供 pkgs.openviking / ov-cli)
    inputs.openviking.overlays.default
  ];
in
  localOverlays ++ flakeOverlays ++ [sdtOverlay ovCliFix]
