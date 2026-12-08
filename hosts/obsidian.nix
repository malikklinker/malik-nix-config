{ lib, pkgs, ... }:

{
  # OLED monochrome + frosted glass boot/login profile.
  zephyrus.mainTheme = lib.mkForce "obsidian-crimson";
  zephyrus.sddmVariant = "obsidian";

  # Add Inter (clean architectural UI font) and GeistMono Nerd Font (terminal/editor).
  fonts.packages = [
    pkgs.inter
    pkgs.nerd-fonts.geist-mono
  ];

  # Ensure hyprlock can authenticate via PAM.
  security.pam.services.hyprlock = { };
}
