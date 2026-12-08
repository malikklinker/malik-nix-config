{ config, lib, pkgs, ... }:

let
  obsidianCrimsonPng = pkgs.runCommand "obsidian-crimson-wallpaper.png" {
    nativeBuildInputs = [ (pkgs.python3.withPackages (p: [ p.pillow ])) ];
  } ''
    python3 -c 'from PIL import Image; Image.open("${../home/obsidian/wallpapers/obsidian-crimson.jpg}").save("'$out'", "PNG")'
  '';
  themes = {
    midnight-blue = {
      slug = "midnight-blue";
      name = "Midnight Blue";
      spacedName = "M I D N I G H T   B L U E";
      tagline = "A QUIET PLACE TO THINK.";
      description = "Midnight mountains, quiet typography, and a blue horizon.";
      wallpaper = ../home/wallpapers/midnight-blue.png;
      bg = "#090c14";
      bgHex = "090c14";
      surface = "#121824";
      surfaceHex = "121824";
      overlay = "#26364b";
      border = "#34465b";
      muted = "#536479";
      subtext = "#8a98aa";
      text = "#c5cbd6";
      bright = "#ecf0f6";
      accent = "#8aafd0";
      accentHover = "#b2cce2";
      secondary = "#ada0d5";
      yellow = "#c9bc8b";
      red = "#cf8993";
    };
    void-amethyst = {
      slug = "void-amethyst";
      name = "Void Amethyst";
      spacedName = "V O I D   A M E T H Y S T";
      tagline = "SOFT LIGHT IN THE DARK.";
      description = "Pitch-black obsidian peaks, quiet typography, and amethyst light.";
      wallpaper = ../home/wallpapers/void-amethyst.png;
      bg = "#000000";
      bgHex = "000000";
      surface = "#08060d";
      surfaceHex = "08060d";
      overlay = "#171126";
      border = "#281f3d";
      muted = "#51456e";
      subtext = "#877aa6";
      text = "#cfc8de";
      bright = "#f4f0fa";
      accent = "#b486f5";
      accentHover = "#cba6fa";
      secondary = "#e87bc1";
      yellow = "#dec487";
      red = "#ec6a98";
    };
    obsidian-crimson = {
      slug = "obsidian-crimson";
      name = "Obsidian";
      spacedName = "O B S I D I A N";
      tagline = "";
      description = "OLED monochrome glass with a restrained crimson accent.";
      wallpaper = obsidianCrimsonPng;
      bg = "#020204";
      bgHex = "020204";
      surface = "#0a0a0e";
      surfaceHex = "0a0a0e";
      overlay = "#181820";
      border = "#242430";
      muted = "#525263";
      subtext = "#8e8ea0";
      text = "#e2e4ea";
      bright = "#ffffff";
      accent = "#f43f5e";
      accentHover = "#fb7185";
      secondary = "#94a3b8";
      yellow = "#c4b5fd";
      red = "#f43f5e";
    };
  };
in
{
  options.zephyrus = {
    mainTheme = lib.mkOption {
      type = lib.types.enum (builtins.attrNames themes);
      default = "void-amethyst";
      description = "Active main theme for GRUB and SDDM (void-amethyst or midnight-blue).";
    };
    mainThemeMeta = lib.mkOption {
      type = lib.types.attrs;
      readOnly = true;
      description = "Resolved palette, wallpaper, and typography metadata for zephyrus.mainTheme.";
    };
  };

  config.zephyrus.mainThemeMeta = themes.${config.zephyrus.mainTheme};
}
