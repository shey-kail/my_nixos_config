# XDG stands for "Cross-Desktop Group", with X used to mean "cross".
# It's a bunch of specifications from freedesktop.org intended to standardize desktops and
# other GUI applications on various systems (primarily Unix-like) to be interoperable:
#   https://www.freedesktop.org/wiki/Specifications/
{
  config,
  lib,
  pkgs,
  ...
}: {
  home.packages = with pkgs; [
    xdg-utils # provides cli tools such as `xdg-mime` `xdg-open`
    xdg-user-dirs
  ];

  #  xdg.configFile."mimeapps.list".force = true;
  xdg.configFile."mimeapps.list".force = false;

  # mimeapps.list 用"复制"而不是软链(force=false),应用可以往里写关联。
  # 当 home-manager 生成物变化时,它会先把现有文件备份成
  # mimeapps.list.home-manager.backup;若该备份已存在,激活会直接失败:
  #   Existing file '...mimeapps.list.home-manager.backup' would be clobbered
  # 因此在链接前清掉陈旧备份(备份内容本就能从配置重建)。
  # 注意必须挂在 checkLinkTargets 之前:home-manager 的激活顺序是
  #   checkLinkTargets(检查会被覆盖的文件,发现冲突直接中止) → ... → linkGeneration
  # 挂到 linkGeneration 之前太晚了,冲突会在 checkLinkTargets 阶段就中止。
  home.activation.cleanupMimeappsBackup =
    lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      run rm -f $HOME/.config/mimeapps.list.home-manager.backup
    '';
  xdg = {
    enable = true;

    cacheHome = "${config.home.homeDirectory}/.cache";
    configHome = "${config.home.homeDirectory}/.config";
    dataHome = "${config.home.homeDirectory}/.local/share";
    stateHome = "${config.home.homeDirectory}/.local/state";

    # manage $XDG_CONFIG_HOME/mimeapps.list
    # xdg search all desktop entries from $XDG_DATA_DIRS, check it by command:
    #  echo $XDG_DATA_DIRS
    # the system-level desktop entries can be list by command:
    #   ls -l /run/current-system/sw/share/applications/
    # the user-level desktop entries can be list by command(user ryan):
    #  ls /etc/profiles/per-user/ryan/share/applications/
    mimeApps = {
      enable = true;
      # let `xdg-open` to open the url with the correct application.
      defaultApplications = let
        browser = ["com.brave.Browser"];
        editor = ["nvim.desktop"];
        # 定义 WPS 三大件对应的桌面文件
        wps = ["cn.wps.wps_365.wps.desktop"];
        et = ["cn.wps.wps_365.et.desktop"];
        wpp = ["cn.wps.wps_365.wpp.desktop"];
      in {
        "application/json" = browser;
        # PDF 用 zathura(替代 okular)
        "application/pdf" = ["org.pwmt.zathura.desktop"];

        "text/html" = browser;
        "text/xml" = browser;
        "text/plain" = editor;
        "application/xml" = browser;
        "application/xhtml+xml" = browser;
        "application/xhtml_xml" = browser;
        "application/rdf+xml" = browser;
        "application/rss+xml" = browser;
        "application/x-extension-htm" = browser;
        "application/x-extension-html" = browser;
        "application/x-extension-shtml" = browser;
        "application/x-extension-xht" = browser;
        "application/x-extension-xhtml" = browser;
        "application/x-wine-extension-ini" = editor;

        # define default applications for some url schemes.
        "x-scheme-handler/about" = browser; # open `about:` url with `browser`
        "x-scheme-handler/ftp" = browser; # open `ftp:` url with `browser`
        "x-scheme-handler/http" = browser;
        "x-scheme-handler/https" = browser;
        # https://github.com/microsoft/vscode/issues/146408
        "x-scheme-handler/vscode" = ["code-url-handler.desktop"]; # open `vscode://` url with `code-url-handler.desktop`
        "x-scheme-handler/vscode-insiders" = ["code-insiders-url-handler.desktop"]; # open `vscode-insiders://` url with `code-insiders-url-handler.desktop`
        # all other unknown schemes will be opened by this default application.
        # "x-scheme-handler/unknown" = editor;

        "x-scheme-handler/tg" = ["org.telegram.desktop.desktop"];

        "audio/*" = ["mpv.desktop"];
        "video/*" = ["mpv.desktop"];
        "image/*" = ["imv-dir.desktop"];
        "image/gif" = ["imv-dir.desktop"];
        "image/jpeg" = ["imv-dir.desktop"];
        "image/png" = ["imv-dir.desktop"];
        "image/webp" = ["imv-dir.desktop"];

        "text/tsv" = et;
        "text/txt" = [
          "nvim.desktop"
          "cn.wps.wps_365.et.desktop"
        ];
        "text/csv" = et;

        # --- Word 相关 (.doc, .docx) ---
        "application/msword" = wps;
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = wps;

        # --- Excel 相关 (.xls, .xlsx) ---
        "application/vnd.ms-excel" = et;
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = et;

        # --- PowerPoint 相关 (.ppt, .pptx) ---
        "application/vnd.ms-powerpoint" = wpp;
        "application/vnd.openxmlformats-officedocument.presentationml.presentation" = wpp;
        "application/vnd.openxmlformats-officedocument.presentationml.slideshow" = wpp;

        # --- 压缩包:用 GNOME File Roller(libarchive 自动探测编码,防中文乱码)---
        # Ark 的 libzip 后端对无 UTF-8 标志的 zip 中文名会乱码,故 GUI 解压默认走 File Roller
        "application/zip" = ["org.gnome.FileRoller.desktop"];
        "application/x-zip-compressed" = ["org.gnome.FileRoller.desktop"];
        "application/x-7z-compressed" = ["org.gnome.FileRoller.desktop"];
        "application/x-rar" = ["org.gnome.FileRoller.desktop"];
        "application/vnd.rar" = ["org.gnome.FileRoller.desktop"];
      };

      associations.removed = {
        # ......
      };
    };

    userDirs = {
      enable = true;
      createDirectories = true;
      extraConfig = {
        SCREENSHOTS = "${config.xdg.userDirs.pictures}/Screenshots";
      };
    };
  };
}
