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

  # openviking 修的问题(输入的打包在新 nixpkgs 下):
  #   1) ov-cli:      zstd-sys 走 pkg-config 探测 libzstd → 需要 zstd
  #   2) ragfs-python: 链接器报 cannot find -lsqlite3 → 需要 sqlite
  #   3) 运行时 mcp:   0.5.0 仍 import mcp.server.fastmcp,但 nixpkgs 的 mcp 已是
  #                    2.3.0(FastMCP 改名 MCPServer),服务启动即 ImportError 循环重启
  #                    → 该包自己的 Python 环境里把 mcp 钉回 1.x(mcp_1)
  # 该输入内部的 openviking 是它自己 mkPackages 里 callPackage 出来的,引用的是
  # 它自己的 ov-cli / ragfs-python,不吃 final.*,所以要用 .override 显式替换。
  openvikingFix = final: prev: let
    fixedOvCli = prev.ov-cli.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [final.zstd];
    });
    # 注意:该输入的 overlay 只导出 openviking/ov-cli,ragfs-python 不在 pkgs 里,
    # 只能从它自己的 packages 输出拿(它跟主 flake 共享同一个 nixpkgs ✓)
    fixedRagfs = inputs.openviking.packages.${final.stdenv.hostPlatform.system}.ragfs-python.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [final.sqlite];
    });
    # 只影响 openviking 的 Python 环境,不动全局 python3Packages
    ovPython = final.python3Packages.overrideScope (_: super: {
      mcp = super.mcp_1;
    });
  in {
    ov-cli = fixedOvCli;
    openviking = prev.openviking.override {
      ov-cli = fixedOvCli;
      ragfs-python = fixedRagfs;
      python3Packages = ovPython;
    };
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
  localOverlays ++ flakeOverlays ++ [openvikingFix]
