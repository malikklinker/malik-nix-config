{
  config,
  lib,
  pkgs,
  userPkgs,
  ...
}:

let
  state = "${config.xdg.stateHome}/obsidian-theme";
  obsidianQuickshell = pkgs.runCommand "quickshell-obsidian" { } ''
    mkdir -p "$out"
    cp ${../quickshell/ConnectivityControls.qml} "$out/ConnectivityControls.qml"
    cp ${../quickshell/WifiPanel.qml} "$out/WifiPanel.qml"
    cp ${../quickshell/BluetoothPanel.qml} "$out/BluetoothPanel.qml"
    cp ${./quickshell}/* "$out/"
  '';
in
{
  imports = [
    ./hyprlock.nix
    ./matugen.nix
  ];

  desktopTheme = {
    style = "obsidian";
    defaultScheme = "obsidian-crimson";
    quickshellConfig = "obsidian";
  };

  osUpdate = {
    host = "obsidian";
    terminal = "ghostty";
  };

  # Clean Fish + 2-line Starship prompt (no Scales prompt, no forced ASCII greeting).
  programs.fish.functions.fish_greeting = "";

  programs.starship = {
    enable = true;
    package = userPkgs.starship;
    enableFishIntegration = true;
    settings = {
      add_newline = true;
      format = lib.concatStrings [
        "$directory"
        "$git_branch"
        "$git_status"
        "$nix_shell"
        "$cmd_duration"
        "$line_break"
        "$character"
      ];
      directory = {
        style = "bold fg:white";
        truncation_length = 3;
        truncation_symbol = "…/";
        format = "[$path]($style) ";
      };
      git_branch = {
        symbol = "⎇ ";
        style = "fg:purple";
        format = "[$symbol$branch]($style) ";
      };
      git_status = {
        style = "fg:bright-black";
        format = "[$all_status$ahead_behind]($style) ";
        modified = "~";
        staged = "+";
        untracked = "?";
        deleted = "-";
        ahead = "↑\${count}";
        behind = "↓\${count}";
      };
      nix_shell = {
        symbol = "❄ ";
        style = "fg:cyan";
        format = "[$symbol$name]($style) ";
      };
      cmd_duration = {
        min_time = 2000;
        style = "fg:bright-black";
        format = "[$duration]($style) ";
      };
      character = {
        success_symbol = "[╰─❯](bold fg:purple)";
        error_symbol = "[╰─❯](bold fg:red)";
        vimcmd_symbol = "[╰─❮](bold fg:cyan)";
      };
    };
  };

  # Ghostty: native GPU-accelerated frosted OLED terminal.
  home.packages = [ userPkgs.ghostty ];
  xdg.configFile."ghostty/config".text = ''
    config-file = ?${state}/ghostty.conf

    font-family = GeistMono Nerd Font
    font-size = 11.5
    font-thicken = true

    background-opacity = 0.68
    unfocused-split-opacity = 0.88
    window-decoration = false
    window-padding-x = 16
    window-padding-y = 14
    window-padding-balance = true
    confirm-close-surface = false

    cursor-style = bar
    cursor-style-blink = true
    mouse-hide-while-typing = true
    shell-integration = fish
    gtk-single-instance = false
  '';

  # Full frosted Hyprland config (rounded corners, blur, fluid animations, Ghostty + Hyprlock).
  wayland.windowManager.hyprland.extraConfig = lib.mkForce (builtins.readFile ./hyprland.lua);

  # Center Dynamic Island Quickshell with frosted Zephyrus control center.
  programs.quickshell = {
    activeConfig = lib.mkForce "obsidian";
    configs.obsidian = obsidianQuickshell;
  };

  # Do not pop open Walker automatically on login; keep login calm and minimal.
  systemd.user.services.walker-open.Install.WantedBy = lib.mkForce [ ];

  # Obsidian Zen/Arc-inspired Firefox rice (native vertical tabs + framed viewport).
  programs.firefox.profiles.default = {
    settings = {
      "font.name.monospace.x-western" = lib.mkForce "GeistMono Nerd Font";
      "sidebar.revamp" = true;
      "sidebar.verticalTabs" = true;
      "sidebar.expandOnHover" = true;
      "sidebar.visibility" = "always-show";
      "sidebar.main.tools" = "";
    };
    userChrome = lib.mkForce (builtins.readFile ./firefox/userChrome.css);
    userContent = lib.mkForce (builtins.readFile ./firefox/userContent.css);
  };
  home.file = {
    "${config.programs.firefox.configPath}/default/chrome/desktop-palette.css".source =
      lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/firefox-palette.css");
    "${config.programs.firefox.configPath}/default/chrome/wallpaper.png".source =
      lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/wallpaper");
  };
  xdg.configFile."tridactyl/themes/desktop.css".source =
    lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${state}/tridactyl.css");
}
