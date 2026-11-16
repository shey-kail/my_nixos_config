{
  pkgs,
  wowtype,
  ...
}: {
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = with pkgs; [
        # fcitx5-configtool
        qt6Packages.fcitx5-configtool
        qt6Packages.fcitx5-chinese-addons
        fcitx5-gtk # gtk im module
        # fcitx5 dictionary
        fcitx5-pinyin-zhwiki
        libsForQt5.fcitx5-qt
        fcitx5-table-other
        fcitx5-lua

        # WowType:微信输入法风格的拼音引擎(独立的一套,和上面的 pinyin 并存,
        # 在 fcitx5 输入法列表里二选一即可)。来自 flake input,自带词库与语言模型。
        wowtype.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
      waylandFrontend = true;
    };
  };
}
