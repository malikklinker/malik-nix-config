{ pkgs, ... }:

{
  imports = [
    ../base.nix
    ../../modules/main-themes.nix
    ../../modules/bootloader.nix
    ../../modules/greeter-sddm.nix
  ];

  # Active boot and login theme ("void-amethyst" or "midnight-blue").
  zephyrus.mainTheme = "void-amethyst";

  fonts.packages = [
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.nerd-fonts.commit-mono
    pkgs.nerd-fonts.fira-code
    pkgs.maple-mono.NF
    pkgs.nerd-fonts.caskaydia-cove
  ];
}
