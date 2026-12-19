# 青云梯-极速版(qytapp-speed)—— 闭源预编译的 Flutter 代理客户端
#
# 官方分发的 Linux 包是一个 zip，里面有同一基线的 deb/tar.gz（Ubuntu 24.04 默认
# 构建 + Ubuntu 22.04 兼容构建）。这里走 tar.gz，保持「主程序与 lib/、data/ 同级」
# 的目录布局，并把 ApexCore（静态）与 ApexHelperService 一并装进去。
#
# 客户端把一批系统命令的路径写死在 /bin/* 和 /usr/bin/* 下（Process.run 直接
# exec 绝对路径，不走 PATH）：
#   /bin/{chmod,chown,cp,mv,rm,mkdir,ffmpeg}
#   /usr/bin/{stat,mktemp,sha256sum,cut,ffmpeg}
# NixOS 的 /bin -> /usr/bin 里只有 sh/env，点「更新节点」时执行
#   /bin/chmod 700 ~/.local/share/com.qytapp.clients.apex/.apex-runtime
# 直接 ENOENT，客户端把异常显示成「更新节点失败，请检查储存空间」。
# 这里用 buildFHSEnv 给它一个 FHS 布局的沙箱（/bin -> /usr/bin 里有 coreutils
# 与 ffmpeg），不污染宿主机 /usr/bin。
#
# 注意：TUN 模式需要它自带的 root 辅助服务（ApexHelperService，官方安装包靠
# pkexec 往 /etc/systemd/system 写 unit + /etc/*.env，NixOS 上 /etc 只读），
# 先只打包客户端本身；non-TUN 代理模式不需要它。
{
  lib,
  stdenv,
  fetchurl,
  unzip,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeWrapper,
  buildFHSEnv,
  ffmpeg-full,
  gtk3,
  glib,
  pango,
  cairo,
  gdk-pixbuf,
  harfbuzz,
  at-spi2-atk,
  zlib,
  libGL,
  fontconfig,
  libsecret,
  libsoup_3,
  webkitgtk_4_1,
  libayatana-appindicator,
  ayatana-ido,
  libayatana-indicator,
  libdbusmenu,
  keybinder3,
  libepoxy,
}: let
  version = "7.5.1";

  unwrapped = stdenv.mkDerivation {
    pname = "qytapp-speed-unwrapped";
    inherit version;

    src = fetchurl {
      url = "https://dl.pbbapi.jw2399.com/apps/qyt/qytapp-linux-speed.zip";
      hash = "sha256-KkMfRO3GWIC8hJsnm4uH52CTsFGaxRO0dzSJgBHIU7Y=";
    };

    nativeBuildInputs = [
      unzip
      autoPatchelfHook
      wrapGAppsHook3
      makeWrapper
    ];

    buildInputs = [
      gtk3
      glib
      pango
      cairo
      gdk-pixbuf
      harfbuzz
      at-spi2-atk
      zlib
      libGL
      fontconfig
      libsecret
      libsoup_3
      webkitgtk_4_1
      libayatana-appindicator
      ayatana-ido
      libayatana-indicator
      libdbusmenu
      keybinder3
      libepoxy
    ];

    unpackPhase = ''
      runHook preUnpack
      unzip -q "$src" -d .
      tarball=$(ls qytapp-linux-speed-*-amd64.tar.gz | grep -v ubuntu22.04 | head -1)
      tar -xzf "$tarball"
      runHook postUnpack
    '';

    dontWrapGApps = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/opt $out/share/applications $out/share/icons/hicolor/256x256/apps
      cp -r com.qytapp.clients.apex $out/opt/com.qytapp.clients.apex
      chmod +x $out/opt/com.qytapp.clients.apex/{apex,ApexCore,ApexHelperService}

      install -Dm644 $out/opt/com.qytapp.clients.apex/data/flutter_assets/assets/images/icon.png \
        $out/share/icons/hicolor/256x256/apps/com.qytapp.clients.apex.png
      cat > $out/share/applications/com.qytapp.clients.apex.desktop <<EOF
      [Desktop Entry]
      Type=Application
      Name=青云梯-极速版
      Exec=qytapp-speed %U
      Icon=com.qytapp.clients.apex
      Categories=Network;
      Terminal=false
      MimeType=x-scheme-handler/uanetqytclientappapex;
      StartupNotify=true
      EOF
      runHook postInstall
    '';

    postFixup = ''
      makeWrapper "$out/opt/com.qytapp.clients.apex/apex" "$out/bin/qytapp-speed" \
        "''${gappsWrapperArgs[@]}"
    '';
  };
in
  buildFHSEnv {
    pname = "qytapp-speed";
    inherit version;
    executableName = "qytapp-speed";

    targetPkgs = _: [
      unwrapped
      ffmpeg-full
    ];
    runScript = "${unwrapped}/bin/qytapp-speed";

    extraInstallCommands = ''
      mkdir -p $out/share
      cp -r ${unwrapped}/share/applications $out/share/
      cp -r ${unwrapped}/share/icons $out/share/
    '';

    meta = {
      description = "青云梯-极速版 (qytapp) 代理客户端(闭源预编译)";
      homepage = "https://www.qytapp.cc";
      license = lib.licenses.unfree;
      mainProgram = "qytapp-speed";
      platforms = ["x86_64-linux"];
    };
  }
