# Main graphical login: custom SDDM theme on KWin Wayland, driven by zephyrus.mainTheme.
{ config, lib, pkgs, ... }:

let
  theme = config.zephyrus.mainThemeMeta;
  isObsidian = config.zephyrus.sddmVariant == "obsidian";
  srcDir = if isObsidian then ./sddm-obsidian else ./sddm;
  render = file:
    pkgs.writeText "sddm-${theme.slug}-${baseNameOf file}" (
      builtins.replaceStrings
        [
          "@SLUG@"
          "@NAME@"
          "@SPACED_NAME@"
          "@TAGLINE@"
          "@DESCRIPTION@"
          "@BG@"
          "@BG_HEX@"
          "@SURFACE@"
          "@SURFACE_HEX@"
          "@OVERLAY@"
          "@BORDER@"
          "@MUTED@"
          "@SUBTEXT@"
          "@TEXT@"
          "@BRIGHT@"
          "@ACCENT@"
          "@ACCENT_HOVER@"
          "@SECONDARY@"
          "@YELLOW@"
          "@RED@"
        ]
        [
          theme.slug
          theme.name
          theme.spacedName
          theme.tagline
          theme.description
          theme.bg
          theme.bgHex
          theme.surface
          theme.surfaceHex
          theme.overlay
          theme.border
          theme.muted
          theme.subtext
          theme.text
          theme.bright
          theme.accent
          theme.accentHover
          theme.secondary
          theme.yellow
          theme.red
        ]
        (builtins.readFile file)
    );
  sddmTheme = pkgs.runCommand "sddm-${theme.slug}" { } ''
    theme="$out/share/sddm/themes/${theme.slug}"
    mkdir -p "$theme"
    cp ${render (srcDir + "/Main.qml")} "$theme/Main.qml"
    cp ${render (srcDir + "/metadata.desktop")} "$theme/metadata.desktop"
    cp ${srcDir + "/theme.conf"} "$theme/theme.conf"
    cp ${theme.wallpaper} "$theme/background.png"
    ${
      if isObsidian then ''
        find ${pkgs.inter}/share/fonts -name 'Inter-Regular.ttf' -exec cp {} "$theme/Inter-Regular.ttf" \; -quit
        find ${pkgs.inter}/share/fonts -name 'Inter-Light.ttf' -exec cp {} "$theme/Inter-Light.ttf" \; -quit
        find ${pkgs.inter}/share/fonts -name 'Inter-Medium.ttf' -exec cp {} "$theme/Inter-Medium.ttf" \; -quit
        if [ ! -f "$theme/Inter-Regular.ttf" ]; then
          find ${pkgs.inter}/share/fonts -name '*.ttf' -exec cp {} "$theme/Inter-Regular.ttf" \; -quit
          cp "$theme/Inter-Regular.ttf" "$theme/Inter-Light.ttf"
          cp "$theme/Inter-Regular.ttf" "$theme/Inter-Medium.ttf"
        fi
      '' else ''
        cp ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Regular.ttf "$theme/"
        cp ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Light.ttf "$theme/"
        cp ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Medium.ttf "$theme/"
      ''
    }
    ln -s "${theme.slug}" "$out/share/sddm/themes/active"
  '';
in

{
  options.zephyrus.sddmVariant = lib.mkOption {
    type = lib.types.enum [ "default" "obsidian" ];
    default = "default";
    description = "SDDM QML layout variant (default sharp card or obsidian minimal pill).";
  };

  config = {
    services.displayManager = {
      defaultSession = "hyprland-uwsm";
      sddm = {
        enable = true;
        wayland = {
          enable = true;
          compositor = "kwin";
        };
        theme = theme.slug;
        settings = {
          Users.RememberLastSession = false;
          # Give each revision a distinct QML URL, independent of the system symlink.
          Theme.ThemeDir = "${sddmTheme}/share/sddm/themes";
        };
        extraPackages = [
          sddmTheme
          pkgs.kdePackages.qtsvg
          pkgs.kdePackages.qtvirtualkeyboard
        ];
      };
    };
    environment.systemPackages = [ sddmTheme ];
  };
}
