{
  description = "shey's nix configuration for both NixOS & macOS";

  ##################################################################################################################
  #
  # Want to know Nix in details? Looking for a beginner-friendly tutorial?
  # Check out https://github.com/ryan4yin/nixos-and-flakes-book !
  #
  ##################################################################################################################

  outputs = inputs: import ./outputs inputs;

  # This is the standard format for flake.nix. `inputs` are the dependencies of the flake,
  # Each item in `inputs` will be passed as a parameter to the `outputs` function after being pulled and built.
  inputs = {
    # There are many ways to reference flake inputs. The most widely used is github:owner/name/reference,
    # which represents the GitHub repository URL + branch/commit-id/tag.

    # Official NixOS package source, using nixos's unstable branch by default
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    # home-manager, used for managing user configuration
    home-manager = {
      url = "github:nix-community/home-manager/master";
      # url = "github:nix-community/home-manager/release-24.11";

      # The `follows` keyword in inputs is used for inheritance.
      # Here, `inputs.nixpkgs` of home-manager is kept consistent with the `inputs.nixpkgs` of the current flake,
      # to avoid problems caused by different versions of nixpkgs dependencies.
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak = {
      url = "github:gmodena/nix-flatpak/?ref=latest";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-gaming.url = "github:fufexan/nix-gaming";

    # KDE Plasma 6 桌面配置(programs.plasma)
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # add git hooks to format nix code before commit
    pre-commit-hooks = {
      url = "github:cachix/pre-commit-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    haumea = {
      url = "github:nix-community/haumea/v0.2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # secrets manager
    agenix = {
      # lock with git commit at May 18, 2025
      url = "github:ryantm/agenix/4835b1dc898959d8547a871ef484930675cb47f1";
      # replaced with a type-safe reimplementation to get a better error message and less bugs.
      # url = "github:ryan4yin/ragenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mysecrets = {
      url = "git+ssh://git@codeberg.org/sheykail/mysecrets.git";
      flake = false;
    };

    # DankMaterialShell 插件注册表
    dms-plugin-registry = {
      url = "github:AvengeMedia/dms-plugin-registry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 中文字体集(基于 chinese-fonts-overlay,含仿宋_GB2312 / 楷体_GB2312 等公文国标字体)
    # gitee 远程 flake:提供 overlays.default(pkgs.foundertype-gpu-fonts / windows-fonts /
    # office-fonts 等)和 packages.<font> 选装
    office-fonts = {
      url = "git+ssh://git@gitee.com/shey_kail/office_fonts.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # AI 编码 agent 与开发工具集(numtide,每日自动更新,含 DeepSeek Harness dsh)
    # 走 codeload 直链:github.com/archive 的 302 跳转在本机网络下会超时
    llm-agents = {
      url = "tarball+https://codeload.github.com/numtide/llm-agents.nix/tar.gz/8789d35418faa994adf0f46b2e76933cf41a5854";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 打印机私有驱动(佳能 UFR II / 得力 GDI)
    printer-drivers = {
      url = "git+ssh://git@gitee.com/shey_kail/printer-drivers.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 浩辰CAD 2027 安装包分片(469MB deb 拆 6 片,构建时 cat 合并)
    cadsoft = {
      url = "git+https://gitee.com/shey_kail/cadsoft.git";
      flake = false;
    };

    # 山东通三件套(主客户端 shandongtong / 安全接入 atrust / 视频会议 sdmeeting)
    # 目录里放三个 UOS deb:shandongtong.deb / atrust.deb / sdmeeting.deb
    # 先用本地路径输入;要远端复现可照 cadsoft 换成 gitee 分片仓库
    sdt-src = {
      url = "path:/home/shey/Codes/shandongtong-src";
      flake = false;
    };

    # OpenViking:agent 记忆/上下文数据库(火山开源),NixOS 打包
    # 提供 services.openviking(systemd 服务) + pkgs.openviking / ov-cli
    openviking = {
      url = "github:Daaboulex/openviking-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ArtCraft 创意套件(PhotoCraft / VectorCraft / FilmCraft / SoundCraft 等)的
    # 非官方 NixOS 打包:提供 homeManagerModules / nixosModules / overlays,
    # 以及 pkgs.artcraft.<app>。同样走 codeload 直链,避开 github: API 的 302 超时。
    # 更新应用版本:`nix flake update artcraft`(上游每小时自动跟版)
    artcraft = {
      url = "tarball+https://codeload.github.com/Devitek/artcraft-nixos/tar.gz/3e631a12d2426a629f61e0fc83ba5325ee1a2143";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # WowType:fcitx5 的拼音输入法(微信输入法风格:长句、容错、离线语音、实时翻译)。
    # 上游自带 flake(提供 packages.wowtype / overlays.default),README 有 NixOS 一节。
    # 走 codeload 直链避开 github: 的 302 超时;**钉 tag 而不是 release 分支**,
    # 免得上游一提交就 narHash 不匹配(artcraft 踩过这个坑)。
    # 升级:换掉版本号后 `nix flake lock`,或临时改成 .../tar.gz/release 跟最新。
    wowtype = {
      url = "tarball+https://codeload.github.com/Gloridust/WowType/tar.gz/v0.4.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
