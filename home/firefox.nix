{
  config,
  pkgs,
  userPkgs,
  ...
}:

let
  stateDir = "${config.xdg.stateHome}/desktop-theme";
in
{
  programs.firefox = {
    enable = true;
    package = userPkgs.firefox;
    # Keep profiles in ~/.mozilla/firefox so Firefox uses them even when
    # ~/.mozilla/native-messaging-hosts exists (Firefox skips ~/.config/mozilla
    # whenever ~/.mozilla is present).
    configPath = ".mozilla/firefox";
    nativeMessagingHosts = [ pkgs.tridactyl-native ];

    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      DontCheckDefaultBrowser = true;
      DisplayBookmarksToolbar = "never";
      DisplayMenuBar = "default-off";
      SearchBar = "unified";

      FirefoxHome = {
        Search = true;
        TopSites = true;
        SponsoredTopSites = false;
        Highlights = false;
        Pocket = false;
        SponsoredPocket = false;
        Snippets = false;
      };

      ExtensionSettings = {
        "tridactyl.vim@cmcaine.co.uk" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/tridactyl-vim/latest.xpi";
          installation_mode = "force_installed";
        };
        "uBlock0@raymondhill.net" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
          installation_mode = "force_installed";
        };
      };
    };

    profiles.default = {
      id = 0;
      name = "default";
      isDefault = true;

      search = {
        force = true;
        default = "ddg";
        privateDefault = "ddg";
        engines = {
          "ddg" = {
            name = "DuckDuckGo";
            urls = [ { template = "https://duckduckgo.com/?q={searchTerms}"; } ];
            definedAliases = [ "@ddg" ];
          };
          "google" = {
            name = "Google";
            urls = [ { template = "https://www.google.com/search?q={searchTerms}"; } ];
            definedAliases = [ "@g" ];
          };
          "github" = {
            name = "GitHub";
            urls = [ { template = "https://github.com/search?q={searchTerms}"; } ];
            definedAliases = [ "@gh" ];
          };
          "youtube" = {
            name = "YouTube";
            urls = [ { template = "https://www.youtube.com/results?search_query={searchTerms}"; } ];
            definedAliases = [ "@yt" ];
          };
          "nixos-packages" = {
            name = "NixOS Packages";
            urls = [
              { template = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}"; }
            ];
            definedAliases = [ "@np" ];
          };
          "nixos-options" = {
            name = "NixOS Options";
            urls = [
              { template = "https://search.nixos.org/options?channel=unstable&query={searchTerms}"; }
            ];
            definedAliases = [ "@no" ];
          };
          "wikipedia" = {
            name = "Wikipedia";
            urls = [ { template = "https://en.wikipedia.org/wiki/Special:Search?search={searchTerms}"; } ];
            definedAliases = [ "@w" ];
          };
          "archwiki" = {
            name = "Arch Wiki";
            urls = [ { template = "https://wiki.archlinux.org/index.php?search={searchTerms}"; } ];
            definedAliases = [ "@aw" ];
          };
          "bing".metaData.hidden = true;
          "ebay".metaData.hidden = true;
          "amazondotcom-us".metaData.hidden = true;
        };
      };

      settings = {
        # Enable custom CSS theming via userChrome.css and userContent.css.
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "svg.context-properties.content.enabled" = true;

        # Compact, sharp desktop layout matching Hyprland and Quickshell.
        "browser.compactmode.show" = true;
        "browser.uidensity" = 1;
        "browser.tabs.inTitlebar" = 1;
        "browser.tabs.drawInTitlebar" = true;
        "browser.tabs.hoverPreview.enabled" = false;
        "browser.tabs.firefox-view" = false;
        "browser.toolbars.bookmarks.visibility" = "never";
        "browser.aboutConfig.showWarning" = false;
        "browser.startup.page" = 3; # Restore previous session
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.feeds.topsites" = true;
        "browser.newtabpage.activity-stream.topSitesRows" = 1;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.newtabpage.activity-stream.showWeather" = false;

        # Wayland, XDG portal file picker, smooth scrolling, and hardware video.
        "widget.use-xdg-desktop-portal.file-picker" = 1;
        "general.smoothScroll" = true;
        "media.ffmpeg.vaapi.enabled" = true;
        "media.autoplay.default" = 5; # Block audio+video autoplay by default

        # Keep Total Cookie Protection (Standard ETP) so Canvas/LTI/SSO work cleanly.
        "network.cookie.cookieBehavior" = 5;
        "privacy.trackingprotection.enabled" = true;
        "privacy.donottrackheader.enabled" = true;

        # Fonts aligned with the rest of the desktop.
        "font.name.monospace.x-western" = "JetBrainsMono Nerd Font";
        "font.size.monospace.x-western" = 14;
      };

      userChrome = builtins.readFile ./firefox/userChrome.css;
      userContent = builtins.readFile ./firefox/userContent.css;
    };
  };

  # Symlink mutable theme-set outputs inside the Firefox profile chrome directory
  # so relative @import and wallpaper URLs work without rebuilding Home Manager.
  home.file = {
    "${config.programs.firefox.configPath}/default/chrome/desktop-palette.css".source =
      config.lib.file.mkOutOfStoreSymlink "${stateDir}/firefox-palette.css";
    "${config.programs.firefox.configPath}/default/chrome/wallpaper.png".source =
      config.lib.file.mkOutOfStoreSymlink "${stateDir}/wallpaper.png";
  };

  # Tridactyl keyboard-driven workflow and live-themed command bar / hints.
  xdg.configFile = {
    "tridactyl/tridactylrc".text = ''
      " Keyboard bindings ported from Qutebrowser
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

      " Edit text areas in Kitty + Neovim with Ctrl-i
      set editorcmd kitty -e nvim %f

      " Search engines matching Walker and Firefox bookmarks
      set searchengine ddg
      set searchurls.ddg https://duckduckgo.com/?q=%s
      set searchurls.g https://www.google.com/search?q=%s
      set searchurls.gh https://github.com/search?q=%s
      set searchurls.yt https://www.youtube.com/results?search_query=%s
      set searchurls.np https://search.nixos.org/packages?channel=unstable&query=%s
      set searchurls.no https://search.nixos.org/options?channel=unstable&query=%s
      set searchurls.w https://en.wikipedia.org/wiki/Special:Search?search=%s
      set searchurls.aw https://wiki.archlinux.org/index.php?search=%s

      " Load and apply the desktop palette generated by theme-set / obsidian-theme
      colours desktop
    '';
    "tridactyl/themes/desktop/desktop.css".source =
      config.lib.file.mkOutOfStoreSymlink "${stateDir}/tridactyl.css";
    "tridactyl/themes/desktop.css".source =
      config.lib.file.mkOutOfStoreSymlink "${stateDir}/tridactyl.css";
  };

  home.sessionVariables = {
    BROWSER = "firefox";
    MOZ_ENABLE_WAYLAND = "1";
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = [ "firefox.desktop" ];
      "application/xhtml+xml" = [ "firefox.desktop" ];
      "x-scheme-handler/http" = [ "firefox.desktop" ];
      "x-scheme-handler/https" = [ "firefox.desktop" ];
    };
  };
}
