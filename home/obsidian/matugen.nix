{
  config,
  lib,
  pkgs,
  userPkgs,
  ...
}:

let
  state = "${config.xdg.stateHome}/obsidian-theme";
  wallDir = "${config.home.homeDirectory}/Pictures/Wallpapers/Obsidian";
  templates = ./matugen/templates;

  matugenConfig = (pkgs.formats.toml { }).generate "obsidian-matugen.toml" {
    config = {
      reload_apps = false;
      set_wallpaper = false;
    };
    templates = {
      quickshell = {
        input_path = "${templates}/theme.json";
        output_path = "${state}/theme.json";
        post_hook = "DESKTOP_THEME_JSON=${state}/theme.json desktop-hardware sync >/dev/null 2>&1 || true";
      };
      hyprland = {
        input_path = "${templates}/hyprland.lua";
        output_path = "${state}/hyprland.lua";
        post_hook = ''[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && hyprctl reload config-only >/dev/null 2>&1 || true'';
      };
      hyprlock = {
        input_path = "${templates}/hyprlock-colors.conf";
        output_path = "${state}/hyprlock-colors.conf";
      };
      ghostty = {
        input_path = "${templates}/ghostty.conf";
        output_path = "${state}/ghostty.conf";
        post_hook = "pkill -USR2 -f ghostty >/dev/null 2>&1 || true";
      };
      walker = {
        input_path = "${templates}/walker.css";
        output_path = "${state}/walker.css";
      };
      mako = {
        input_path = "${templates}/mako.conf";
        output_path = "${state}/mako.conf";
        post_hook = "makoctl reload >/dev/null 2>&1 || true";
      };
      gtk3 = {
        input_path = "${templates}/gtk.css";
        output_path = "${state}/gtk3.css";
      };
      gtk4 = {
        input_path = "${templates}/gtk.css";
        output_path = "${state}/gtk4.css";
      };
      helix = {
        input_path = "${templates}/helix.toml";
        output_path = "${state}/helix.toml";
        post_hook = ''pkill -USR1 -x "(hx|\.hx-wrapped)" >/dev/null 2>&1 || true'';
      };
      zed = {
        input_path = "${templates}/zed.json";
        output_path = "${state}/zed.json";
      };
      firefox = {
        input_path = "${templates}/firefox-palette.css";
        output_path = "${state}/firefox-palette.css";
      };
      pear = {
        input_path = "${templates}/pear.css";
        output_path = "${state}/pear.css";
      };
    };
  };

  obsidianTheme = pkgs.writeShellApplication {
    name = "obsidian-theme";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.procps
      pkgs.python3
      pkgs.mako
      userPkgs.awww
      userPkgs.quickshell
    ];
    text = ''
      state_dir=${lib.escapeShellArg state}
      wall_dir=${lib.escapeShellArg wallDir}
      templates_dir=${lib.escapeShellArg templates}
      default_wall="$wall_dir/obsidian-crimson.png"

      mkdir -p "$state_dir"

      set_wallpaper() {
        local img="$1"
        [ -f "$img" ] || return 0
        ln -sfn "$img" "$state_dir/wallpaper"
        printf '%s\n' "$img" > "$state_dir/last-wallpaper"
        if [ -n "''${WAYLAND_DISPLAY:-}" ]; then
          for _ in 1 2 3 4 5 6 7 8 9 10; do
            awww query >/dev/null 2>&1 && break
            sleep 0.15
          done
          awww img "$img" \
            --transition-type grow \
            --transition-pos top \
            --transition-duration 0.85 \
            --transition-fps 120 >/dev/null 2>&1 || true
        fi
      }

      reload_apps() {
        [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl reload config-only >/dev/null 2>&1 || true
        pkill -USR2 -x ".ghostty-wrappe" >/dev/null 2>&1 || pkill -USR2 -x ghostty >/dev/null 2>&1 || true
        pkill -USR1 -x "(hx|\.hx-wrapped)" >/dev/null 2>&1 || true
        makoctl reload >/dev/null 2>&1 || true
        DESKTOP_THEME_JSON="$state_dir/theme.json" desktop-hardware sync >/dev/null 2>&1 || true
      }

      apply_palette() {
        local name="$1"
        printf '%s\n' "$name" > "$state_dir/last-palette"
        python3 ${./apply_palette.py} "$name" "$templates_dir" "$state_dir"
        reload_apps
      }

      apply_image() {
        local img="$1"
        local base
        base="$(basename "$img")"
        set_wallpaper "$img"
        case "$base" in
          obsidian-crimson.*) apply_palette crimson ;;
          obsidian-glacier.*) apply_palette glacier ;;
          obsidian-violet.*)  apply_palette violet ;;
          obsidian-emerald.*) apply_palette emerald ;;
          obsidian-sakura.*)  apply_palette sakura ;;
          *)
            if [ -f "$state_dir/last-palette" ]; then
              apply_palette "$(cat "$state_dir/last-palette")"
            else
              apply_palette crimson
            fi
            ;;
        esac
      }

      cmd="''${1:-picker}"
      case "$cmd" in
        picker)
          exec quickshell ipc -c obsidian call theme openPicker
          ;;
        list)
          find -L "$wall_dir" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort
          ;;
        image)
          [ -n "''${2:-}" ] || { echo "Usage: obsidian-theme image <path>" >&2; exit 2; }
          apply_image "$2"
          ;;
        color)
          [ -n "''${2:-}" ] || { echo "Usage: obsidian-theme color <crimson|glacier|violet|emerald|sakura|mono|#rrggbb>" >&2; exit 2; }
          apply_palette "$2"
          ;;
        crimson|glacier|violet|emerald|sakura)
          apply_image "$wall_dir/obsidian-$cmd.png"
          ;;
        mono)
          apply_palette mono
          ;;
        restore)
          if [ -f "$state_dir/last-wallpaper" ] && [ -f "$(cat "$state_dir/last-wallpaper")" ]; then
            set_wallpaper "$(cat "$state_dir/last-wallpaper")"
          else
            set_wallpaper "$default_wall"
          fi
          if [ -f "$state_dir/last-palette" ]; then
            apply_palette "$(cat "$state_dir/last-palette")"
          else
            apply_palette crimson
          fi
          ;;
        *)
          echo "Usage: obsidian-theme [crimson|glacier|violet|emerald|sakura|mono|image <path>|color <name|#hex>|list|restore]" >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    obsidianTheme
    userPkgs.matugen
    userPkgs.awww
  ];

  # Bundled OLED wallpapers (drop any extra images into ~/Pictures/Wallpapers/Obsidian).
  home.file = {
    "Pictures/Wallpapers/Obsidian/obsidian-crimson.png".source = ./wallpapers/obsidian-crimson.png;
    "Pictures/Wallpapers/Obsidian/obsidian-glacier.png".source = ./wallpapers/obsidian-glacier.png;
    "Pictures/Wallpapers/Obsidian/obsidian-violet.png".source = ./wallpapers/obsidian-violet.png;
    "Pictures/Wallpapers/Obsidian/obsidian-emerald.png".source = ./wallpapers/obsidian-emerald.png;
    "Pictures/Wallpapers/Obsidian/obsidian-sakura.png".source = ./wallpapers/obsidian-sakura.png;
    "${config.programs.firefox.configPath}/default/chrome/desktop-palette.css".source =
      lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/firefox-palette.css");
    "${config.programs.firefox.configPath}/default/chrome/wallpaper.png".source =
      lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/wallpaper");
  };

  # Use awww-daemon for smooth animated wallpaper transitions instead of hyprpaper.
  services.hyprpaper.enable = lib.mkForce false;
  systemd.user.services.awww-daemon = {
    Unit = {
      Description = "Animated Wayland wallpaper daemon (awww)";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      ConditionEnvironment = [
        "WAYLAND_DISPLAY"
        "XDG_CURRENT_DESKTOP=Hyprland"
      ];
    };
    Service = {
      ExecStart = "${userPkgs.awww}/bin/awww-daemon";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Point Obsidian apps at the isolated ~/.local/state/obsidian-theme/ outputs.
  gtk.gtk3.extraCss = lib.mkForce ''@import url("file://${state}/gtk3.css");'';
  gtk.gtk4.extraCss = lib.mkForce ''@import url("file://${state}/gtk4.css");'';
  services.mako.settings.include = lib.mkForce "${state}/mako.conf";
  services.walker.theme.style = lib.mkForce ''@import url("file://${state}/walker.css");'';
  xdg.configFile."helix/themes/desktop.toml".source =
    lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/helix.toml");
  xdg.configFile."zed/themes/desktop.json".source =
    lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/zed.json");
  xdg.configFile."tridactyl/themes/desktop.css".source =
    lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/tridactyl.css");

  # Frosted-glass Firefox chrome, newtab, and Tridactyl canvas for Obsidian.
  programs.firefox.profiles.default = {
    userChrome = lib.mkForce (builtins.readFile ./firefox/userChrome.css);
    userContent = lib.mkForce (builtins.readFile ./firefox/userContent.css);
    settings."font.name.monospace.x-western" = lib.mkForce "GeistMono Nerd Font";
  };

  # Clean minimal ASCII-free Fastfetch config for Obsidian.
  xdg.configFile."fastfetch/config.jsonc".source = lib.mkForce (
    pkgs.writeText "obsidian-fastfetch.jsonc" (
      builtins.toJSON {
        logo.type = "none";
        display = {
          separator = "  ";
          color = {
            keys = "magenta";
            title = "white";
          };
        };
        modules = [
          "title"
          "break"
          "os"
          "kernel"
          "wm"
          "terminal"
          "shell"
          "cpu"
          "gpu"
          "memory"
          "uptime"
          "break"
          "colors"
        ];
      }
    )
  );

  # Let desktop-hardware sync read the isolated Obsidian Matugen palette.
  home.sessionVariables.DESKTOP_THEME_JSON = "${state}/theme.json";
  xdg.configFile."uwsm/env".text = lib.mkForce ''
    export XCURSOR_THEME=Adwaita
    export XCURSOR_SIZE=24
    export DESKTOP_THEME_JSON="${state}/theme.json"
  '';

  home.activation.obsidianTheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${obsidianTheme}/bin/obsidian-theme restore
  '';

  systemd.user.services.obsidian-theme = {
    Unit = {
      Description = "Restore Obsidian Matugen palette and wallpaper";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "awww-daemon.service"
      ];
      Requires = [ "awww-daemon.service" ];
      ConditionEnvironment = [
        "WAYLAND_DISPLAY"
        "XDG_CURRENT_DESKTOP=Hyprland"
      ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${obsidianTheme}/bin/obsidian-theme restore";
      RemainAfterExit = true;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
