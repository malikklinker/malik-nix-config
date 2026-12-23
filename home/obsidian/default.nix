{
  config,
  lib,
  osConfig,
  pkgs,
  userPkgs,
  ...
}:

let
  p = osConfig.obsidian.palette;

  sessionApp = pkgs.writeShellScriptBin "session-app" ''
    if uwsm check is-active >/dev/null 2>&1; then
      exec uwsm app -- "$@"
    else
      exec "$@"
    fi
  '';

  # Bake the build-time Obsidian palette directly into Quickshell's Theme singleton.
  themeQml = pkgs.writeText "Theme.qml" ''
    pragma Singleton

    import Quickshell
    import QtQuick

    Singleton {
      id: root

      readonly property string uiFont: "Inter"
      readonly property string monoFont: "GeistMono Nerd Font"
      readonly property string themeSlug: "${p.slug}"
      readonly property string themeName: "${p.name}"

      function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
      }

      readonly property color background: "${p.bg}"
      readonly property color surface: "${p.surface}"
      readonly property color overlay: "${p.overlay}"
      readonly property color muted: "${p.muted}"
      readonly property color subtext: "${p.subtext}"
      readonly property color text: "${p.text}"
      readonly property color accent: "${p.accent}"
      readonly property color red: "${p.red}"
      readonly property color yellow: "${p.syn_num}"
      readonly property color green: "${p.ok}"

      readonly property color glass: alpha(surface, 0.72)
      readonly property color glassHeavy: alpha(surface, 0.84)
      readonly property color surfaceGlass: alpha(overlay, 0.62)
      readonly property color glassBorder: alpha(text, 0.15)
    }
  '';

  obsidianQuickshell = pkgs.runCommand "quickshell-obsidian" { } ''
    mkdir -p "$out"
    cp ${../quickshell/ConnectivityControls.qml} "$out/ConnectivityControls.qml"
    cp ${../quickshell/WifiPanel.qml} "$out/WifiPanel.qml"
    cp ${../quickshell/BluetoothPanel.qml} "$out/BluetoothPanel.qml"
    cp ${./quickshell}/* "$out/"
    cp ${themeQml} "$out/Theme.qml"
  '';
in
{
  imports = [
    ../audio.nix
    ../dircolors.nix
    ../hardware.nix
    ../updates.nix
    ../dev.nix
    ../music.nix
    ../vlc.nix
    ../firefox.nix
    ../helix.nix
    ../yazi.nix
    ../zed.nix
    ./theme.nix
    ./hyprland.nix
    ./hyprlock.nix
  ];

  home.username = "malikk";
  home.homeDirectory = "/home/malikk";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  osUpdate = {
    host = "obsidian";
    terminal = "ghostty";
  };

  # File manager preferences.
  xfconf = {
    enable = true;
    settings.thunar = {
      last-view = "ThunarIconView";
      last-icon-view-zoom-level = "THUNAR_ZOOM_LEVEL_75_PERCENT";
      last-location-bar = "ThunarLocationButtons";
      last-side-pane = "THUNAR_SIDEPANE_TYPE_SHORTCUTS";
      last-separator-position = 196;
      last-menubar-visible = false;
      last-statusbar-visible = true;
      last-toolbar-items = "back:1,forward:1,open-parent:1,location-bar:1,search:1,view-switcher:1,menu:1";
      shortcuts-icon-size = "THUNAR_ICON_SIZE_16";
      shortcuts-icon-emblems = false;
      misc-symbolic-icons-in-sidepane = true;
      misc-symbolic-icons-in-toolbar = true;
      misc-small-toolbar-icons = true;
      misc-thumbnail-mode = "THUNAR_THUMBNAIL_MODE_ONLY_LOCAL";
      misc-thumbnail-draw-frames = false;
      misc-use-csd = false;
      misc-file-size-binary = true;
      misc-folders-first = true;
      misc-middle-click-in-tab = true;
      misc-tab-close-middle-click = true;
      misc-full-path-in-tab-title = false;
    };
  };
  xdg.configFile."Thunar/uca.xml".text = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <actions>
      <action>
        <icon>utilities-terminal-symbolic</icon>
        <name>Open in Ghostty</name>
        <submenu></submenu>
        <unique-id>1700000000001-1</unique-id>
        <command>session-app ghostty --working-directory=%f</command>
        <description>Open the selected directory in Ghostty</description>
        <range></range>
        <patterns>*</patterns>
        <startup-notify/>
        <directories/>
      </action>
      <action>
        <icon>accessories-text-editor-symbolic</icon>
        <name>Open in Zed</name>
        <submenu></submenu>
        <unique-id>1700000000002-2</unique-id>
        <command>session-app zeditor %F</command>
        <description>Open the selected file or directory in Zed</description>
        <range></range>
        <patterns>*</patterns>
        <startup-notify/>
        <directories/>
        <text-files/>
        <other-files/>
      </action>
      <action>
        <icon>edit-copy-symbolic</icon>
        <name>Copy Path</name>
        <submenu></submenu>
        <unique-id>1700000000003-3</unique-id>
        <command>wl-copy -- %f</command>
        <description>Copy the selected file path to the clipboard</description>
        <range></range>
        <patterns>*</patterns>
        <directories/>
        <audio-files/>
        <image-files/>
        <other-files/>
        <text-files/>
        <video-files/>
      </action>
    </actions>
  '';
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = [ "thunar.desktop" ];
    };
  };

  programs.git = {
    enable = true;
    package = userPkgs.git;
    settings.user = {
      name = "Malik Klinker";
      email = "235598266+malikklinker@users.noreply.github.com";
    };
  };
  home.activation.writableGitConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "$HOME/.gitconfig" ] && [ ! -L "$HOME/.gitconfig" ]; then
      run ${pkgs.coreutils}/bin/install -m 600 /dev/null "$HOME/.gitconfig"
    fi
  '';

  # Clean Fish + 2-line Starship prompt themed with the active Obsidian palette.
  programs.fish = {
    enable = true;
    package = userPkgs.fish;
    functions.fish_greeting = "";
  };

  programs.zoxide = {
    enable = true;
    package = userPkgs.zoxide;
    enableFishIntegration = true;
  };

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
        style = "bold fg:${p.text}";
        truncation_length = 3;
        truncation_symbol = "…/";
        format = "[$path]($style) ";
      };
      git_branch = {
        symbol = "⎇ ";
        style = "fg:${p.accent}";
        format = "[$symbol$branch]($style) ";
      };
      git_status = {
        style = "fg:${p.muted}";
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
        style = "fg:${p.syn_type}";
        format = "[$symbol$name]($style) ";
      };
      cmd_duration = {
        min_time = 2000;
        style = "fg:${p.muted}";
        format = "[$duration]($style) ";
      };
      character = {
        success_symbol = "[╰─❯](bold fg:${p.accent})";
        error_symbol = "[╰─❯](bold fg:${p.red})";
        vimcmd_symbol = "[╰─❮](bold fg:${p.syn_type})";
      };
    };
  };

  programs.fastfetch = {
    enable = true;
    package = userPkgs.fastfetch;
  };
  home.shellAliases.ff = "fastfetch";

  programs.codexDesktopLinux.enable = true;

  home.pointerCursor = {
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
    x11.enable = true;
  };
  dconf.settings."org/gnome/desktop/interface" = {
    cursor-theme = "Adwaita";
    cursor-size = 24;
  };

  services.polkit-gnome.enable = true;
  services.network-manager-applet.enable = true;

  # Center Dynamic Island Quickshell with Ambient + Now Playing + Zephyrus controls.
  programs.quickshell = {
    enable = true;
    package = userPkgs.quickshell;
    activeConfig = "obsidian";
    configs.obsidian = obsidianQuickshell;
    systemd = {
      enable = true;
      target = "graphical-session.target";
    };
  };

  # Elephant + Walker launcher (calm login: no auto-open).
  services.elephant = {
    enable = true;
    package = userPkgs.elephant;
  };
  xdg.configFile."elephant/websearch.toml".source =
    (pkgs.formats.toml { }).generate "elephant-websearch.toml" {
      entries = [
        {
          default = true;
          name = "DuckDuckGo";
          url = "https://duckduckgo.com/?q=%TERM%";
        }
        {
          name = "Google";
          url = "https://www.google.com/search?q=%TERM%";
        }
        {
          name = "GitHub";
          url = "https://github.com/search?q=%TERM%";
        }
        {
          name = "YouTube";
          url = "https://www.youtube.com/results?search_query=%TERM%";
        }
        {
          name = "NixOS Packages";
          url = "https://search.nixos.org/packages?channel=unstable&query=%TERM%";
        }
        {
          name = "NixOS Options";
          url = "https://search.nixos.org/options?channel=unstable&query=%TERM%";
        }
      ];
    };

  systemd.user.services = {
    elephant.Unit = {
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    walker = {
      Unit = {
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "dbus";
        BusName = "dev.benz.walker";
        RestartSec = 1;
      };
    };
    quickshell.Unit.PartOf = [ "graphical-session.target" ];
  };

  services.walker = {
    enable = true;
    package = userPkgs.walker;
    systemd.enable = true;
    settings = {
      app_launch_prefix = "session-app ";
      theme = "desktop";
      hotreload_theme = true;
      close_when_open = true;
      force_keyboard_focus = true;
      selection_wrap = true;
      placeholders.default = {
        input = "Search apps, files, web, or calculate…";
        list = "No matches";
      };
      placeholders.desktopapplications = {
        input = "Launch an app…";
        list = "No applications found";
      };
      placeholders.websearch = {
        input = "Search the web…";
        list = "Type to search";
      };
      placeholders.clipboard = {
        input = "Search clipboard…";
        list = "Clipboard is empty";
      };
      placeholders.symbols = {
        input = "Search symbols & emoji…";
        list = "No symbols found";
      };
      placeholders.bookmarks = {
        input = "Search bookmarks…";
        list = "No bookmarks found";
      };
      providers = {
        default = [
          "desktopapplications"
          "calc"
          "runner"
          "files"
          "websearch"
        ];
        empty = [ "desktopapplications" ];
        max_results = 40;
        prefixes = [
          { prefix = ">"; provider = "runner"; }
          { prefix = "/"; provider = "files"; }
          { prefix = "="; provider = "calc"; }
          { prefix = "?"; provider = "websearch"; }
          { prefix = ":"; provider = "clipboard"; }
          { prefix = "."; provider = "symbols"; }
          { prefix = "!"; provider = "bookmarks"; }
          { prefix = ";"; provider = "providerlist"; }
        ];
      };
    };
  };

  # Obsidian frosted-glass Firefox rice (auto-hide floating top bar + full-height viewport).
  programs.firefox.profiles.default = {
    settings = {
      "font.name.monospace.x-western" = lib.mkForce "GeistMono Nerd Font";
      "browser.tabs.allow_transparent_browser" = true;
      "browser.theme.content-theme" = 0;
      "browser.theme.toolbar-theme" = 0;
      "layout.css.prefers-color-scheme.content-override" = 0;
      "ui.systemUsesDarkTheme" = 1;
      "sidebar.revamp" = false;
      "sidebar.verticalTabs" = false;
    };
    userChrome = lib.mkForce (builtins.readFile ./firefox/userChrome.css);
    userContent = lib.mkForce (builtins.readFile ./firefox/userContent.css);
  };
  xdg.configFile."tridactyl/tridactylrc".text = lib.mkForce ''
    " Keyboard bindings
    bind J tabprev
    bind K tabnext
    bind H back
    bind L forward
    bind d tabclose
    bind u undo
    bind r reload
    bind R reloadhard

    " Smooth scrolling and clean uppercase hints
    set smoothscroll true
    set hintuppercase true
    set hintfiltermode vimperator-camel
    set followpagepatterns.next ^(next|newer|›|»|→|>)$
    set followpagepatterns.prev ^(prev|previous|older|‹|«|←|<)$

    " Edit text areas in Ghostty + Helix with Ctrl-i
    set editorcmd ghostty -e hx %f

    " Search engines matching Walker
    set searchengine ddg
    set searchurls.ddg https://duckduckgo.com/?q=%s
    set searchurls.g https://www.google.com/search?q=%s
    set searchurls.gh https://github.com/search?q=%s
    set searchurls.yt https://www.youtube.com/results?search_query=%s
    set searchurls.np https://search.nixos.org/packages?channel=unstable&query=%s
    set searchurls.no https://search.nixos.org/options?channel=unstable&query=%s
    set searchurls.w https://en.wikipedia.org/wiki/Special:Search?search=%s
    set searchurls.aw https://wiki.archlinux.org/index.php?search=%s

    colours desktop
  '';

  home.packages =
    (with userPkgs; [
      sessionApp
      ghostty
      codex
      t3code
      unzip
      file-roller

      # Coding and terminal toolchain
      antigravity-ide
      antigravity-hub
      antigravity-cli
      git
      ripgrep
      fd
      fzf
      nil
      ty
      ruff
      uv
      texlab
      lazygit
      lua-language-server
      nixfmt
      stylua
      tree-sitter
      nodejs
      typescript-language-server

      # Math coursework, LaTeX, and Typst
      typst
      tinymist
      typstyle
      texlive.combined.scheme-medium
      texlivePackages.latexmk
      biber
      texlivePackages.chktex
      zathura

      # Launch with `nvidia-offload prismlauncher` when you want the RTX 4070.
      prismlauncher

      # Small Wayland desktop essentials
      networkmanagerapplet
      wl-clipboard
      grim
      slurp
      xdg-utils
    ])
    ++ [
      pkgs.hyprsunset
    ];
}
