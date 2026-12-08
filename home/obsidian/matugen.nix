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
        post_hook = "pkill -USR2 -x ghostty >/dev/null 2>&1 || true";
      };
      walker = {
        input_path = "${templates}/walker.css";
        output_path = "${state}/walker.css";
        post_hook = "systemctl --user try-restart walker.service >/dev/null 2>&1 || true";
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
      pkgs.systemd
      pkgs.mako
      userPkgs.matugen
      userPkgs.awww
      userPkgs.quickshell
    ];
    text = ''
      state_dir=${lib.escapeShellArg state}
      wall_dir=${lib.escapeShellArg wallDir}
      matugen_cfg=${lib.escapeShellArg matugenConfig}
      default_wall="$wall_dir/obsidian-crimson.jpg"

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

      run_matugen_color() {
        local hex="$1"
        local scheme="''${2:-scheme-vibrant}"
        printf 'color %s %s\n' "$hex" "$scheme" > "$state_dir/last-mode"
        matugen color hex "$hex" \
          -c "$matugen_cfg" \
          -m dark \
          -t "$scheme" \
          --contrast 0.30 \
          --lightness-dark -0.18 \
          --quiet
      }

      run_matugen_image() {
        local img="$1"
        local base
        base="$(basename "$img")"
        set_wallpaper "$img"
        # Our bespoke OLED wallpapers are >85% pitch black, so pair them with
        # their signature seed hues; any custom wallpaper uses full extraction.
        case "$base" in
          obsidian-crimson.*) run_matugen_color "#f43f5e" "scheme-vibrant" ;;
          obsidian-glacier.*) run_matugen_color "#38bdf8" "scheme-vibrant" ;;
          obsidian-violet.*)  run_matugen_color "#a855f7" "scheme-vibrant" ;;
          obsidian-emerald.*) run_matugen_color "#10b981" "scheme-vibrant" ;;
          *)
            printf 'image %s\n' "$img" > "$state_dir/last-mode"
            matugen image "$img" \
              -c "$matugen_cfg" \
              -m dark \
              -t scheme-vibrant \
              --contrast 0.30 \
              --lightness-dark -0.18 \
              --source-color-index 0 \
              --quiet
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
          run_matugen_image "$2"
          ;;
        color)
          [ -n "''${2:-}" ] || { echo "Usage: obsidian-theme color <hex|crimson|glacier|violet|emerald|mono>" >&2; exit 2; }
          case "$2" in
            crimson) run_matugen_color "#f43f5e" "scheme-vibrant" ;;
            glacier) run_matugen_color "#38bdf8" "scheme-vibrant" ;;
            violet)  run_matugen_color "#a855f7" "scheme-vibrant" ;;
            emerald) run_matugen_color "#10b981" "scheme-vibrant" ;;
            mono)    run_matugen_color "#e4e4e7" "scheme-monochrome" ;;
            *)       run_matugen_color "$2" "scheme-vibrant" ;;
          esac
          ;;
        crimson|glacier|violet|emerald)
          run_matugen_image "$wall_dir/obsidian-$cmd.jpg"
          ;;
        mono)
          run_matugen_color "#e4e4e7" "scheme-monochrome"
          ;;
        restore)
          if [ -f "$state_dir/last-wallpaper" ]; then
            set_wallpaper "$(cat "$state_dir/last-wallpaper")"
          else
            set_wallpaper "$default_wall"
          fi
          if [ -f "$state_dir/last-mode" ]; then
            read -r mode arg1 arg2 < "$state_dir/last-mode"
            if [ "$mode" = "color" ]; then
              run_matugen_color "$arg1" "''${arg2:-scheme-vibrant}"
            elif [ "$mode" = "image" ] && [ -f "$arg1" ]; then
              run_matugen_image "$arg1"
            else
              run_matugen_image "$default_wall"
            fi
          else
            run_matugen_image "$default_wall"
          fi
          ;;
        *)
          echo "Usage: obsidian-theme [crimson|glacier|violet|emerald|mono|image <path>|color <hex>|list|restore]" >&2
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
    "Pictures/Wallpapers/Obsidian/obsidian-crimson.jpg".source = ./wallpapers/obsidian-crimson.jpg;
    "Pictures/Wallpapers/Obsidian/obsidian-glacier.jpg".source = ./wallpapers/obsidian-glacier.jpg;
    "Pictures/Wallpapers/Obsidian/obsidian-violet.jpg".source = ./wallpapers/obsidian-violet.jpg;
    "Pictures/Wallpapers/Obsidian/obsidian-emerald.jpg".source = ./wallpapers/obsidian-emerald.jpg;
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
