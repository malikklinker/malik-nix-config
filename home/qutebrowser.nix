{ config, userPkgs, ... }:

let
  stateDir = "${config.xdg.stateHome}/desktop-theme";
  startpage = "file://${stateDir}/qutebrowser-startpage.html";
in
{
  programs.qutebrowser = {
    enable = true;
    package = userPkgs.qutebrowser;
    loadAutoconfig = false;

    searchEngines = {
      DEFAULT = "https://duckduckgo.com/?q={}";
      g = "https://www.google.com/search?q={}";
      gh = "https://github.com/search?q={}";
      yt = "https://www.youtube.com/results?search_query={}";
      np = "https://search.nixos.org/packages?channel=unstable&query={}";
      no = "https://search.nixos.org/options?channel=unstable&query={}";
      w = "https://en.wikipedia.org/wiki/Special:Search?search={}";
      aw = "https://wiki.archlinux.org/index.php?search={}";
    };

    keyBindings = {
      normal = {
        # Ergonomic tab & history navigation
        "J" = "tab-prev";
        "K" = "tab-next";
        "H" = "back";
        "L" = "forward";
        # Toggle UI chrome (zen mode)
        "xt" = "config-cycle tabs.show multiple always never";
        "xb" = "config-cycle statusbar.show always never";
        "xx" = "config-cycle statusbar.show always never;; config-cycle tabs.show multiple never";
        # Quick darkmode & theme reload
        ",m" = "config-cycle colors.webpage.darkmode.enabled true false";
        ",r" = "config-source";
      };
    };

    settings = {
      auto_save.session = true;
      session.lazy_restore = true;
      confirm_quit = [ "downloads" ];
      qt.highdpi = true;

      url = {
        start_pages = [ startpage ];
        default_page = startpage;
      };

      fonts = {
        default_family = [ "JetBrainsMono Nerd Font" ];
        default_size = "11pt";
        tabs.selected = "bold 11pt default_family";
        tabs.unselected = "11pt default_family";
        statusbar = "11pt default_family";
        hints = "bold 11pt default_family";
        completion.entry = "11pt default_family";
        completion.category = "bold 11pt default_family";
      };

      tabs = {
        position = "top";
        show = "multiple";
        indicator.width = 3;
        title = {
          format = "{audio}{index}: {current_title}";
          format_pinned = "{audio}{index}";
        };
        favicons.scale = 0.9;
        last_close = "startpage";
      };

      statusbar = {
        show = "always";
        position = "bottom";
        widgets = [
          "keypress"
          "url"
          "scroll"
          "progress"
          "tabs"
        ];
      };

      hints = {
        radius = 0;
        uppercase = true;
      };

      completion = {
        height = "36%";
        shrink = true;
        scrollbar.width = 6;
        scrollbar.padding = 0;
      };

      scrolling = {
        smooth = true;
        bar = "never";
      };

      content = {
        autoplay = false;
        blocking.method = "both";
        cookies.accept = "no-3rdparty";
        pdfjs = true;
      };

      downloads = {
        position = "bottom";
        remove_finished = 5000;
      };

      colors.webpage.darkmode = {
        enabled = false;
        algorithm = "lightness-cielab";
        policy.images = "never";
      };
    };

    extraConfig = ''
      import os
      from pathlib import Path

      # Dict-valued options must be set as Python dicts rather than flattened keys.
      c.tabs.padding = {"top": 6, "bottom": 6, "left": 10, "right": 10}
      c.tabs.indicator.padding = {"top": 0, "bottom": 0, "left": 0, "right": 6}
      c.statusbar.padding = {"top": 5, "bottom": 5, "left": 10, "right": 10}
      c.hints.padding = {"top": 2, "bottom": 2, "left": 5, "right": 5}

      # Documented Qutebrowser workaround for Google sign-in rejecting QtWebEngine's UA.
      config.set(
          "content.headers.user_agent",
          "Mozilla/5.0 ({os_info}; rv:135.0) Gecko/20100101 Firefox/135.0",
          "https://accounts.google.com/*",
      )

      _theme_file = Path(os.environ.get("XDG_STATE_HOME", str(Path.home() / ".local/state"))) / "desktop-theme" / "qutebrowser.py"
      if _theme_file.exists():
          config.source(str(_theme_file))
    '';
  };
}
