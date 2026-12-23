{ osConfig, ... }:

let
  p = osConfig.obsidian.palette;
in
{
  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    # UWSM owns session activation and imports the compositor environment.
    systemd.enable = false;
    # The NixOS module owns the matched compositor and portal packages.
    package = null;
    portalPackage = null;
    extraConfig = ''
      hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
      hl.monitor({ output = "eDP-1", mode = "2560x1600@240", position = "auto", scale = 1.6 })

      hl.config({
          cursor = { enable_hyprcursor = false },
          misc = {
              disable_hyprland_logo = true,
              disable_splash_rendering = true,
              animate_manual_resizes = true,
              animate_mouse_windowdragging = true,
          },
          input = {
              kb_layout = "us",
              accel_profile = "flat",
              touchpad = {
                  natural_scroll = true,
                  disable_while_typing = true,
                  tap_to_click = false,
              },
          },
          general = {
              border_size = 1,
              gaps_in = 6,
              gaps_out = 12,
              layout = "dwindle",
              col = {
                  active_border = "rgba(${p.accentHex}77)",
                  inactive_border = "rgba(${p.mutedHex}26)",
              },
          },
          decoration = {
              rounding = 14,
              rounding_power = 2.0,
              active_opacity = 1.0,
              inactive_opacity = 0.98,
              blur = {
                  enabled = true,
                  size = 16,
                  passes = 4,
                  noise = 0.032,
                  contrast = 1.05,
                  brightness = 0.84,
                  new_optimizations = true,
                  ignore_opacity = true,
                  vibrancy = 0.28,
                  vibrancy_darkness = 0.22,
                  popups = true,
              },
              shadow = {
                  enabled = true,
                  range = 24,
                  render_power = 3,
                  color = "rgba(00000088)",
              },
          },
      })

      -- Fluid Hyprland animation curves.
      hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
      hl.curve("fluid", { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
      hl.curve("quick", { type = "bezier", points = { {0.15, 0}, {0.1, 1} } })

      hl.animation({ leaf = "global", enabled = true, speed = 7, bezier = "fluid" })
      hl.animation({ leaf = "windows", enabled = true, speed = 5, bezier = "easeOutQuint" })
      hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "popin 88%" })
      hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "fluid", style = "popin 92%" })
      hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "quick" })
      hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "easeOutQuint", style = "slidefade 15%" })
      hl.animation({ leaf = "layers", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })

      hl.bind("SUPER + Q", hl.dsp.window.close())
      hl.bind("SUPER + Return", hl.dsp.exec_cmd("session-app ghostty"))
      hl.bind("SUPER + E", hl.dsp.exec_cmd("session-app thunar"))

      local function openWalker()
          hl.exec_cmd("walker")
      end
      hl.bind("SUPER + space", openWalker, { release = true })
      hl.bind("CTRL + Escape", openWalker, { release = true })

      hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
      hl.bind("SUPER + V", hl.dsp.window.float({ action = "toggle" }))
      hl.bind("SUPER + L", hl.dsp.exec_cmd("session-app hyprlock"))
      hl.bind("SUPER + M", hl.dsp.exit())

      -- Focus neighboring windows.
      hl.bind("SUPER + Left", hl.dsp.focus({ direction = "left" }))
      hl.bind("SUPER + Right", hl.dsp.focus({ direction = "right" }))
      hl.bind("SUPER + Up", hl.dsp.focus({ direction = "up" }))
      hl.bind("SUPER + Down", hl.dsp.focus({ direction = "down" }))

      -- Audio, media, and laptop hardware controls (including while locked).
      hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("desktop-volume up"), { locked = true, repeating = true })
      hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("desktop-volume down"), { locked = true, repeating = true })
      hl.bind("XF86AudioMute", hl.dsp.exec_cmd("desktop-volume mute"), { locked = true })
      hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("desktop-volume mic-mute"), { locked = true })
      hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl --player=YoutubeMusic,%any play-pause"), { locked = true })
      hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl --player=YoutubeMusic,%any next"), { locked = true })
      hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl --player=YoutubeMusic,%any previous"), { locked = true })
      hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("desktop-hardware screen-up"), { locked = true, repeating = true })
      hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("desktop-hardware screen-down"), { locked = true, repeating = true })
      hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd("desktop-hardware keyboard-up"), { locked = true, repeating = true })
      hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("desktop-hardware keyboard-down"), { locked = true, repeating = true })

      for workspace = 1, 5 do
          hl.bind("SUPER + " .. workspace, hl.dsp.focus({ workspace = workspace }))
          hl.bind("SUPER + SHIFT + " .. workspace, hl.dsp.window.move({ workspace = workspace }))
      end

      hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))

      hl.window_rule({
          name = "vlc-media",
          match = { class = "^vlc$" },
          opacity = "1.0 override 1.0 override",
          idle_inhibit = "fullscreen",
      })
    '';
  };
}
