# Graphical Wayland greeter for Obsidian: greetd + minimal Hyprland + Quickshell.
# Uses the same Aquamarine/AMD iGPU stack and frosted OLED palette as the desktop.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  p = config.obsidian.palette;
  unstablePkgs = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  hyprlandPkg = unstablePkgs.hyprland;
  quickshellPkg = unstablePkgs.quickshell;

  themeQml = pkgs.writeText "Theme.qml" ''
    pragma Singleton

    import Quickshell
    import QtQuick

    Singleton {
      id: root

      readonly property string uiFont: "Inter"
      readonly property string monoFont: "GeistMono Nerd Font"
      readonly property string themeSlug: "${p.slug}"
      readonly property string themeName: "${p.name}"
      readonly property string spacedName: "${p.spacedName}"

      function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
      }

      readonly property color background: "${p.bg}"
      readonly property color surface: "${p.surface}"
      readonly property color overlay: "${p.overlay}"
      readonly property color muted: "${p.muted}"
      readonly property color subtext: "${p.subtext}"
      readonly property color text: "${p.text}"
      readonly property color bright: "${p.bright}"
      readonly property color accent: "${p.accent}"
      readonly property color accentHover: "${p.accentHover}"
      readonly property color red: "${p.red}"

      readonly property color glass: alpha(surface, 0.72)
      readonly property color glassHeavy: alpha(surface, 0.84)
      readonly property color glassBorder: alpha(text, 0.14)
    }
  '';

  qmldir = pkgs.writeText "qmldir" ''
    singleton Theme 1.0 Theme.qml
  '';

  greeterDir = pkgs.runCommand "obsidian-greeter-quickshell" { } ''
    mkdir -p "$out"
    cp ${./greeter/shell.qml} "$out/shell.qml"
    cp ${themeQml} "$out/Theme.qml"
    cp ${qmldir} "$out/qmldir"
    ${pkgs.imagemagick}/bin/magick ${p.wallpaper} -blur 0x10 "$out/background.png"
  '';

  greeterRunShell = pkgs.writeShellScript "obsidian-greeter-run" ''
    export QT_QPA_PLATFORM=wayland
    export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
    export QML_DISABLE_DISK_CACHE=1
    ${quickshellPkg}/bin/quickshell -p ${greeterDir}
    ${hyprlandPkg}/bin/hyprctl dispatch 'hl.dsp.exit()'
  '';

  greeterHyprlandConf = pkgs.writeText "obsidian-greeter-hyprland.lua" ''
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
    hl.monitor({ output = "eDP-1", mode = "2560x1600@240", position = "auto", scale = 1.6 })

    hl.config({
      misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "rgb(${p.bgHex})",
      },
      animations = { enabled = false },
      cursor = { enable_hyprcursor = false },
      input = {
        kb_layout = "us",
        accel_profile = "flat",
        touchpad = {
          natural_scroll = true,
          disable_while_typing = true,
          tap_to_click = false,
        },
      },
    })

    -- Emergency exit back to greetd if needed.
    hl.bind("CTRL + ALT + BackSpace", hl.dsp.exit())

    hl.on("hyprland.start", function()
      hl.exec_cmd("${greeterRunShell}")
    end)
  '';

  greeterSessionCmd = pkgs.writeShellScript "obsidian-greeter-session" ''
    set -euo pipefail
    greeter_home="''${XDG_RUNTIME_DIR:-/tmp}/obsidian-greeter-home"
    ${pkgs.coreutils}/bin/mkdir -p "$greeter_home/.cache" "$greeter_home/.config" "$greeter_home/.local/state"
    export HOME="$greeter_home"
    export XDG_CACHE_HOME="$greeter_home/.cache"
    export XDG_CONFIG_HOME="$greeter_home/.config"
    export XDG_STATE_HOME="$greeter_home/.local/state"
    export AQ_DRM_DEVICES="/dev/dri/amd-igpu"
    export NIXOS_OZONE_WL="1"
    exec ${hyprlandPkg}/bin/start-hyprland -- -c ${greeterHyprlandConf}
  '';

  previewBin = pkgs.writeShellApplication {
    name = "obsidian-greeter-preview";
    runtimeInputs = [ quickshellPkg ];
    text = ''
      export QML_DISABLE_DISK_CACHE=1
      exec quickshell -p ${greeterDir}
    '';
  };
in
{
  # Keep the 16-color Linux VT palette aligned with Obsidian for console fallback.
  console.colors = p.consoleColors;

  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = "${greeterSessionCmd}";
    };
  };

  # Prevent kernel/systemd boot messages from bleeding onto tty1 before Hyprland takes DRM.
  systemd.services.greetd.serviceConfig = {
    Type = "idle";
    StandardInput = "tty";
    StandardOutput = "tty";
    StandardError = "journal";
    TTYReset = true;
    TTYVHangup = true;
    TTYVTDisallocate = true;
  };

  environment.systemPackages = [ previewBin ];
}
