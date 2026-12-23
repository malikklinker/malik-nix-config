{ config, pkgs, ... }:

let
  p = config.obsidian.palette;
  grubThemeTxt = pkgs.writeText "grub-obsidian-${p.slug}-theme.txt" (
    builtins.replaceStrings
      [ "@NAME@" "@SPACED_NAME@" "@BG@" "@MUTED@" "@TEXT@" "@SUBTEXT@" "@BRIGHT@" "@ACCENT@" "@SECONDARY@" ]
      [ p.name p.spacedName p.bg p.muted p.text p.subtext p.bright p.accent p.secondary ]
      (builtins.readFile ../grub/theme.txt)
  );
  grubTheme = pkgs.runCommand "grub-obsidian-${p.slug}" {
    nativeBuildInputs = [ pkgs.grub2 pkgs.python3 ];
  } ''
    mkdir -p "$out"
    cp ${grubThemeTxt} "$out/theme.txt"
    cp ${p.wallpaper} "$out/background.png"
    python3 ${../grub/make_assets.py} \
      --out "$out" \
      --bg "${p.bg}" \
      --surface "${p.surface}" \
      --overlay "${p.overlay}" \
      --border "${p.border}" \
      --bright "${p.bright}" \
      --accent "${p.accent}"
    grub-mkfont --name="JetBrains Mono Light" --size 34 --output "$out/mono-light-34.pf2" \
      ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Light.ttf
    grub-mkfont --name="JetBrains Mono Medium" --size 18 --output "$out/mono-medium-18.pf2" \
      ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Medium.ttf
    for size in 14 16 18; do
      grub-mkfont --size "$size" --output "$out/mono-$size.pf2" \
        ${pkgs.jetbrains-mono}/share/fonts/truetype/JetBrainsMono-Regular.ttf
    done
  '';
in
{
  boot.loader = {
    systemd-boot.enable = false;
    efi.canTouchEfiVariables = true;
    timeout = 2;
    grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      theme = grubTheme;
      gfxmodeEfi = "1920x1200,1920x1080,1280x800,auto";
      configurationLimit = 10;
      timeoutStyle = "menu";
      extraEntries = ''
        menuentry "UEFI firmware settings" {
          fwsetup
        }
      '';
    };
  };
}
