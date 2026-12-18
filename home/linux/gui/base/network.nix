{pkgs, ...}: {
  # GitHub CLI tool
  programs.gh = {
    enable = true;
  };

  home.packages = with pkgs; [
    # 青云梯-极速版 v7 客户端(闭源预编译 Flutter 应用,见 pkgs/qytapp-speed)
    qytapp-speed
  ];
}
