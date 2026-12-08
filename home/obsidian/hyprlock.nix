{
  config,
  userPkgs,
  ...
}:

let
  state = "${config.xdg.stateHome}/obsidian-theme";
in
{
  programs.hyprlock = {
    enable = true;
    package = userPkgs.hyprlock;
    extraConfig = ''
      source = ${state}/hyprlock-colors.conf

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
        blur_size = 8
        noise = 0.015
        contrast = 0.92
        brightness = 0.52
        vibrancy = 0.20
        vibrancy_darkness = 0.25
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
        outer_color = $accent_dim
        inner_color = $surface
        font_color = $text
        font_family = Inter
        fade_on_empty = false
        placeholder_text = <span foreground="##8e8ea0">Password</span>
        hide_input = false
        rounding = -1
        check_color = $accent
        fail_color = $red
        fail_text = <span foreground="##f43f5e">Try again</span>
        capslock_color = $accent
        position = 0, -68
        halign = center
        valign = center
      }
    '';
  };
}
