# Minimal TUI login manager (greetd + tuigreet) themed to the active Obsidian
# OLED palette via Linux VT console.colors.
{ config, lib, pkgs, ... }:

let
  p = config.obsidian.palette;
  tuigreetCmd = lib.concatStringsSep " " [
    "${pkgs.tuigreet}/bin/tuigreet"
    "--time"
    "--remember"
    "--asterisks"
    "--greeting ${lib.escapeShellArg p.spacedName}"
    "--theme 'border=darkgray;text=white;prompt=magenta;time=white;action=lightmagenta;button=lightmagenta;container=black;input=white'"
    "--cmd 'uwsm start -- hyprland-uwsm.desktop'"
  ];
in
{
  # Map the 16 Linux VT ANSI slots to the exact Obsidian palette hex values so
  # tuigreet renders with the true OLED background and accent color.
  console.colors = p.consoleColors;

  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      command = tuigreetCmd;
    };
  };

  # Prevent kernel/systemd boot messages from overlapping tuigreet on tty1.
  systemd.services.greetd.serviceConfig = {
    Type = "idle";
    StandardInput = "tty";
    StandardOutput = "tty";
    StandardError = "journal";
    TTYReset = true;
    TTYVHangup = true;
    TTYVTDisallocate = true;
  };
}
