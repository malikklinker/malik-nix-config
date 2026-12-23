{ config, lib, ... }:

let
  strip = hex: lib.removePrefix "#" hex;

  mkPalette =
    p:
    p
    // {
      bgHex = strip p.bg;
      surfaceHex = strip p.surface;
      overlayHex = strip p.overlay;
      borderHex = strip p.border;
      mutedHex = strip p.muted;
      subtextHex = strip p.subtext;
      textHex = strip p.text;
      brightHex = strip p.bright;
      accentHex = strip p.accent;
      accentHoverHex = strip p.accentHover;
      redHex = strip p.red;
      okHex = strip p.ok;
      keyboardHex = strip p.keyboard;

      # 16-color Linux VT palette (ANSI 0..15) so tty1 / tuigreet renders in
      # the exact Obsidian OLED hex colors.
      consoleColors = [
        (strip p.bg)          # 0  black (background)
        (strip p.red)         # 1  red
        (strip p.ok)          # 2  green
        (strip p.syn_num)     # 3  yellow
        (strip p.syn_fn)      # 4  blue
        (strip p.accent)      # 5  magenta (primary UI accent)
        (strip p.syn_type)    # 6  cyan
        (strip p.text)        # 7  white (foreground)
        (strip p.muted)       # 8  darkgray (borders / dim)
        (strip p.red)         # 9  lightred
        (strip p.syn_str)     # 10 lightgreen
        (strip p.syn_prop)    # 11 lightyellow
        (strip p.syn_fn)      # 12 lightblue
        (strip p.accentHover) # 13 lightmagenta (accent hover)
        (strip p.syn_type)    # 14 lightcyan
        (strip p.bright)      # 15 bright white
      ];
    };

  palettes = lib.mapAttrs (_: mkPalette) {
    crimson = {
      slug = "crimson";
      name = "Obsidian Crimson";
      spacedName = "O B S I D I A N   ·   C R I M S O N";
      description = "Frosted dark glass with ruby, rose, and velvet plum.";
      wallpaper = ../../home/obsidian/wallpapers/obsidian-crimson.png;
      bg = "#060407";
      surface = "#100a0f";
      overlay = "#21141e";
      border = "#33202e";
      muted = "#826b76";
      subtext = "#a68f9a";
      text = "#f7eef0";
      bright = "#ffffff";
      accent = "#ff2e63";
      accentHover = "#ff477e";
      secondary = "#ff8fab";
      syn_kw = "#ff477e";
      syn_fn = "#ff8fab";
      syn_type = "#d8b4fe";
      syn_num = "#f43f5e";
      syn_str = "#ffd6e0";
      syn_prop = "#f9a8d4";
      red = "#ff2e63";
      ok = "#fda4af";
      keyboard = "#ff2e63";
    };

    glacier = {
      slug = "glacier";
      name = "Obsidian Glacier";
      spacedName = "O B S I D I A N   ·   G L A C I E R";
      description = "Frosted ice glass with sapphire, cobalt, and arctic periwinkle.";
      wallpaper = ../../home/obsidian/wallpapers/obsidian-glacier.png;
      bg = "#04070d";
      surface = "#0a0f19";
      overlay = "#152033";
      border = "#22324d";
      muted = "#6d829e";
      subtext = "#8ea4bf";
      text = "#eef6fc";
      bright = "#ffffff";
      accent = "#38bdf8";
      accentHover = "#60a5fa";
      secondary = "#93c5fd";
      syn_kw = "#38bdf8";
      syn_fn = "#93c5fd";
      syn_type = "#a5b4fc";
      syn_num = "#60a5fa";
      syn_str = "#e0f2fe";
      syn_prop = "#bae6fd";
      red = "#fb7185";
      ok = "#7dd3fc";
      keyboard = "#38bdf8";
    };

    violet = {
      slug = "violet";
      name = "Obsidian Violet";
      spacedName = "O B S I D I A N   ·   V I O L E T";
      description = "Frosted twilight glass with amethyst, orchid pink, and moonstone.";
      wallpaper = ../../home/obsidian/wallpapers/obsidian-violet.png;
      bg = "#05040b";
      surface = "#0d0a18";
      overlay = "#1c1532";
      border = "#2d224f";
      muted = "#7a6e99";
      subtext = "#9a8eb8";
      text = "#f4f0fc";
      bright = "#ffffff";
      accent = "#a855f7";
      accentHover = "#c084fc";
      secondary = "#f472b6";
      syn_kw = "#c084fc";
      syn_fn = "#f472b6";
      syn_type = "#a5b4fc";
      syn_num = "#e879f9";
      syn_str = "#ede9fe";
      syn_prop = "#f5d0fe";
      red = "#fb7185";
      ok = "#c4b5fd";
      keyboard = "#9333ea";
    };

    emerald = {
      slug = "emerald";
      name = "Obsidian Emerald";
      spacedName = "O B S I D I A N   ·   E M E R A L D";
      description = "Frosted botanical glass with emerald, crisp jade, and dewdrop mint.";
      wallpaper = ../../home/obsidian/wallpapers/obsidian-emerald.png;
      bg = "#040806";
      surface = "#09110e";
      overlay = "#13241c";
      border = "#1e382c";
      muted = "#6b8777";
      subtext = "#8ba697";
      text = "#edf7f1";
      bright = "#ffffff";
      accent = "#22c55e";
      accentHover = "#4ade80";
      secondary = "#86efac";
      syn_kw = "#4ade80";
      syn_fn = "#86efac";
      syn_type = "#a7f3d0";
      syn_num = "#34d399";
      syn_str = "#dcfce7";
      syn_prop = "#bbf7d0";
      red = "#fb7185";
      ok = "#4ade80";
      keyboard = "#22c55e";
    };

    sakura = {
      slug = "sakura";
      name = "Obsidian Sakura";
      spacedName = "O B S I D I A N   ·   S A K U R A";
      description = "Frosted blossom glass with sakura pink, wisteria lilac, and porcelain.";
      wallpaper = ../../home/obsidian/wallpapers/obsidian-sakura.png;
      bg = "#07040a";
      surface = "#120c16";
      overlay = "#23162b";
      border = "#382445";
      muted = "#857080";
      subtext = "#a891a2";
      text = "#faf2f6";
      bright = "#ffffff";
      accent = "#f472b6";
      accentHover = "#f9a8d4";
      secondary = "#d8b4fe";
      syn_kw = "#f472b6";
      syn_fn = "#f9a8d4";
      syn_type = "#d8b4fe";
      syn_num = "#fb7185";
      syn_str = "#fce7f3";
      syn_prop = "#f5d0fe";
      red = "#fb7185";
      ok = "#fbcfe8";
      keyboard = "#f472b6";
    };

    mono = {
      slug = "mono";
      name = "Obsidian Mono";
      spacedName = "O B S I D I A N   ·   M O N O";
      description = "Frosted monochrome glass with pure white, chrome, and silver.";
      wallpaper = ../../home/obsidian/wallpapers/obsidian-crimson.png;
      bg = "#050507";
      surface = "#0f0f13";
      overlay = "#1e1e24";
      border = "#30303a";
      muted = "#71717a";
      subtext = "#94949e";
      text = "#e4e4e7";
      bright = "#ffffff";
      accent = "#ffffff";
      accentHover = "#e4e4e7";
      secondary = "#d4d4d8";
      syn_kw = "#ffffff";
      syn_fn = "#e4e4e7";
      syn_type = "#a1a1aa";
      syn_num = "#d4d4d8";
      syn_str = "#f4f4f5";
      syn_prop = "#cbd5e1";
      red = "#fb7185";
      ok = "#e4e4e7";
      keyboard = "#e4e4e7";
    };
  };
in
{
  options.obsidian = {
    theme = lib.mkOption {
      type = lib.types.enum (builtins.attrNames palettes);
      default = "crimson";
      description = "Active build-time Obsidian theme for GRUB, tuigreet, and desktop.";
    };
    palette = lib.mkOption {
      type = lib.types.attrs;
      readOnly = true;
      description = "Resolved palette metadata for obsidian.theme.";
    };
    availableThemes = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      readOnly = true;
      description = "List of available Obsidian theme names.";
    };
  };

  config.obsidian = {
    palette = palettes.${config.obsidian.theme};
    availableThemes = builtins.attrNames palettes;
  };
}
