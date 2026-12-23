{
  osConfig,
  userPkgs,
  ...
}:

let
  p = osConfig.obsidian.palette;
in
{
  programs.hyprlock = {
    enable = true;
    package = userPkgs.hyprlock;
    extraConfig = ''
      $bg = rgb(${p.surfaceHex})
      $surface = rgba(${p.surfaceHex}b3)
      $overlay = rgba(${p.overlayHex}99)
      $glass_border = rgba(${p.textHex}29)
      $text = rgb(${p.textHex})
      $subtext = rgb(${p.subtextHex})
      $accent = rgb(${p.accentHex})
      $accent_dim = rgba(${p.accentHex}99)
      $red = rgb(${p.redHex})

      general {
        hide_cursor = true
        ignore_empty_input = true
        immediate_render = false
      }

      animations {
        enabled = true
        bezier = linear, 1, 1, 0, 0
        bezier = easeOut, 0.16, 1, 0.3, 1
        animation = fadeIn, 1, 4, easeOut
        animation = fadeOut, 1, 3, easeOut
        animation = inputFieldDots, 1, 2, linear
      }

      background {
        monitor =
        path = screenshot
        blur_passes = 4
        blur_size = 14
        noise = 0.028
        contrast = 1.02
        brightness = 0.68
        vibrancy = 0.26
        vibrancy_darkness = 0.22
      }

      label {
        monitor =
        text = cmd[update:1000] echo "$(date +"%H:%M")"
        color = $text
        font_size = 104
        font_family = Inter Light
        position = 0, 110
        halign = center
        valign = center
      }

      label {
        monitor =
        text = cmd[update:60000] echo "$(date +"%A, %B %-d")"
        color = $subtext
        font_size = 15
        font_family = Inter
        position = 0, 26
        halign = center
        valign = center
      }

      input-field {
        monitor =
        size = 270, 46
        outline_thickness = 1
        dots_size = 0.22
        dots_spacing = 0.32
        dots_center = true
        outer_color = $glass_border
        inner_color = $surface
        font_color = $text
        font_family = Inter
        fade_on_empty = false
        placeholder_text = Password
        hide_input = false
        rounding = -1
        check_color = $accent
        fail_color = $red
        fail_text = Try again
        capslock_color = $accent
        position = 0, -68
        halign = center
        valign = center
      }
    '';
  };
}
