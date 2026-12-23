{ pkgs, ... }:

{
  imports = [
    ../base.nix
    ./theme.nix
    ../../modules/obsidian/palettes.nix
    ../../modules/obsidian/bootloader.nix
    ../../modules/obsidian/greeter-quickshell.nix
  ];

  networking.hostName = "obsidian";

  # Clean architectural UI font (Inter), desktop mono (GeistMono), and coding fonts.
  fonts.packages = [
    pkgs.inter
    pkgs.nerd-fonts.geist-mono
    pkgs.nerd-fonts.commit-mono
    pkgs.nerd-fonts.fira-code
    pkgs.maple-mono.NF
    pkgs.nerd-fonts.caskaydia-cove
  ];

  # Ensure hyprlock can authenticate via PAM.
  security.pam.services.hyprlock = { };
}
