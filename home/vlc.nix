{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.vlcRice;

  # Give VLC 3's X11 interface a display that supports Hyprland's fractional scale.
  vlcDisplay = ":149";
  startVlcXwayland = pkgs.writeShellScript "start-vlc-xwayland" ''
    set -eu
    export XAUTHORITY="$RUNTIME_DIRECTORY/Xauthority"
    touch "$XAUTHORITY"
    cookie=$(${pkgs.coreutils}/bin/od -An -N16 -tx1 /dev/urandom | ${pkgs.coreutils}/bin/tr -d '[:space:]')
    ${lib.getExe pkgs.xauth} add ${vlcDisplay} MIT-MAGIC-COOKIE-1 "$cookie"
    exec ${lib.getExe pkgs.xwayland-satellite} ${vlcDisplay} -auth "$XAUTHORITY" -nolisten tcp
  '';

  selectVlcDisplay = ''
    if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && \
       ${pkgs.systemd}/bin/systemctl --user start vlc-xwayland.service; then
      export DISPLAY=${vlcDisplay}
      export XAUTHORITY="$XDG_RUNTIME_DIR/vlc-xwayland/Xauthority"
    fi
  '';

  # Use stable pkgs.vlc + pkgs.libsForQt5.qt5ct so the Qt5 platformtheme plugin ABI
  # and system Mesa/VA-API stay aligned across desktop launches.
  wrappedVlc = pkgs.symlinkJoin {
    name = "vlc-riced-${pkgs.vlc.version}";
    paths = [ pkgs.vlc ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for bin in vlc qvlc; do
        if [ -e "$out/bin/$bin" ]; then
          rm "$out/bin/$bin"
          makeWrapper "${pkgs.vlc}/bin/$bin" "$out/bin/$bin" \
            --run ${lib.escapeShellArg selectVlcDisplay} \
            --prefix QT_PLUGIN_PATH : "${pkgs.libsForQt5.qt5ct}/${pkgs.libsForQt5.qtbase.qtPluginPrefix}" \
            --set QT_QPA_PLATFORMTHEME qt5ct \
            --unset QT_STYLE_OVERRIDE \
            --set-default QT_QPA_PLATFORM xcb \
            --set-default QT_AUTO_SCREEN_SCALE_FACTOR 0
        fi
      done

      if [ -e "$out/share/applications/vlc.desktop" ]; then
        cp --remove-destination "$(readlink -f "$out/share/applications/vlc.desktop")" "$out/share/applications/vlc.desktop"
        chmod u+w "$out/share/applications/vlc.desktop"
        sed -i \
          -e "s|Exec=${pkgs.vlc}/bin/vlc|Exec=$out/bin/vlc|g" \
          -e "s|^Exec=vlc|Exec=$out/bin/vlc|g" \
          -e "s|^TryExec=.*|TryExec=$out/bin/vlc|g" \
          "$out/share/applications/vlc.desktop"
      fi
    '';
  };
in
{
  options.vlcRice = {
    font = lib.mkOption {
      type = lib.types.str;
      default = "JetBrainsMono Nerd Font";
      description = "UI and subtitle font family used by VLC and qt5ct.";
    };
    monoFont = lib.mkOption {
      type = lib.types.str;
      default = "JetBrainsMono Nerd Font";
      description = "Monospace font family used by qt5ct.";
    };
    colorsFile = lib.mkOption {
      type = lib.types.str;
      default = "${config.xdg.stateHome}/desktop-theme/qt5ct-colors.conf";
      description = "Path to the qt5ct 21-role color scheme file.";
    };
    qssFile = lib.mkOption {
      type = lib.types.str;
      default = "${config.xdg.stateHome}/desktop-theme/vlc.qss";
      description = "Path to the custom Qt5 stylesheet applied via qt5ct.";
    };
    iconTheme = lib.mkOption {
      type = lib.types.str;
      default = "Papirus-Dark";
      description = "Icon theme name used by qt5ct.";
    };
  };

  config = {
    systemd.user.services.vlc-xwayland = {
      Unit = {
        Description = "High-resolution XWayland display for VLC";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };
      Service = {
        Type = "notify";
        NotifyAccess = "all";
        ExecStart = startVlcXwayland;
        RuntimeDirectory = "vlc-xwayland";
        UMask = "0077";
        TimeoutStartSec = "5s";
      };
    };

    home.packages = [
      wrappedVlc
      pkgs.libsForQt5.qt5ct
    ] ++ lib.optional (config.gtk.iconTheme.package == null) pkgs.papirus-icon-theme;

    xdg.dataFile."applications/vlc.desktop".source = "${wrappedVlc}/share/applications/vlc.desktop";

    # Quote [Fonts] strings because Qt5 QSettings splits unquoted commas into a QStringList.
    xdg.configFile."qt5ct/qt5ct.conf".text = ''
      [Appearance]
      color_scheme_path=${cfg.colorsFile}
      custom_palette=true
      icon_theme=${cfg.iconTheme}
      standard_dialogs=default
      style=Fusion

      [Fonts]
      fixed="${cfg.monoFont},10,-1,5,50,0,0,0,0,0"
      general="${cfg.font},10,-1,5,50,0,0,0,0,0"

      [Interface]
      activate_item_on_single_click=1
      buttonbox_layout=0
      cursor_flash_time=1000
      dialog_buttons_have_icons=2
      double_click_interval=400
      gui_effects=@Invalid()
      keyboard_scheme=2
      menus_have_icons=true
      show_shortcuts_in_context_menus=true
      stylesheets=${cfg.qssFile}
      toolbutton_style=4
      underline_shortcut=1
      wheel_scroll_lines=3
    '';

    # VLC writes recent files, window geometry, and toolbar tweaks at runtime;
    # keep vlcrc and vlc-qt-interface.conf writable and merge curated defaults.
    home.activation.vlcConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${pkgs.python3}/bin/python3 ${./vlc/configure.py} \
        --vlcrc ${lib.escapeShellArg "${config.xdg.configHome}/vlc/vlcrc"} \
        --qt-conf ${lib.escapeShellArg "${config.xdg.configHome}/vlc/vlc-qt-interface.conf"} \
        --font ${lib.escapeShellArg cfg.font}
    '';

    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "video/mp4" = [ "vlc.desktop" ];
        "video/x-matroska" = [ "vlc.desktop" ];
        "video/webm" = [ "vlc.desktop" ];
        "video/x-msvideo" = [ "vlc.desktop" ];
        "video/quicktime" = [ "vlc.desktop" ];
        "video/mpeg" = [ "vlc.desktop" ];
        "video/ogg" = [ "vlc.desktop" ];
        "video/x-flv" = [ "vlc.desktop" ];
        "video/mp2t" = [ "vlc.desktop" ];
        "video/3gpp" = [ "vlc.desktop" ];
        "application/x-matroska" = [ "vlc.desktop" ];
        "audio/mpeg" = [ "vlc.desktop" ];
        "audio/flac" = [ "vlc.desktop" ];
        "audio/ogg" = [ "vlc.desktop" ];
        "audio/wav" = [ "vlc.desktop" ];
        "audio/x-wav" = [ "vlc.desktop" ];
        "audio/mp4" = [ "vlc.desktop" ];
        "audio/aac" = [ "vlc.desktop" ];
        "audio/opus" = [ "vlc.desktop" ];
      };
    };
  };
}
