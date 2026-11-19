{pkgs, ...}: {
  #############################################################
  #
  #  Basic settings for development environment
  #
  #  Please avoid to install language specific packages here(globally),
  #  instead, install them:
  #     1. per IDE, such as `programs.neovim.extraPackages`
  #     2. per-project, using https://github.com/the-nix-way/dev-templates
  #
  #############################################################

  home.packages = with pkgs; [
    sqlite
    pixi
    # Rust 测试运行器(比 `cargo test` 快很多,支持 per-test 超时/重试/分区)
    cargo-nextest
    # 浏览器自动化 MCP 服务(供 dsh 之类的 agent 调):nix 版自带 firefox/chromium
    # 浏览器构建并设好 PLAYWRIGHT_BROWSERS_PATH,详见 dsh 的 cordis.patch.yml
    playwright-mcp
  ];

  programs = {
    direnv = {
      enable = true;
      nix-direnv.enable = true;

      enableBashIntegration = true;
    };
  };
}
