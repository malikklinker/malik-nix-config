{
  config,
  lib,
  pkgs,
  userPkgs,
  ...
}:

let
  copyToClipboard = pkgs.writeShellScript "yazi-wl-copy" ''
    target="''${1:-}"
    [ -n "$target" ] || exit 0
    if [ -f "$target" ]; then
      mime=$(${pkgs.file}/bin/file -b --mime-type -- "$target")
      exec ${userPkgs.wl-clipboard}/bin/wl-copy -t "$mime" <"$target"
    else
      printf '%s' "$target" | ${userPkgs.wl-clipboard}/bin/wl-copy
    fi
  '';
in
{
  programs.yazi = {
    enable = true;
    package = userPkgs.yazi;
    enableFishIntegration = true;
    shellWrapperName = "y";

    plugins = {
      full-border = userPkgs.yaziPlugins.full-border;
      toggle-pane = userPkgs.yaziPlugins.toggle-pane;
      smart-enter = userPkgs.yaziPlugins.smart-enter;
    };

    initLua = lib.mkDefault ''
      require("full-border"):setup { type = ui.Border.PLAIN }
    '';

    settings = {
      mgr = {
        ratio = [
          1
          2
          4
        ];
        sort_by = "natural";
        sort_sensitive = false;
        sort_reverse = false;
        sort_dir_first = true;
        linemode = "size";
        show_hidden = false;
        show_symlink = true;
        scrolloff = 5;
        mouse_events = [
          "click"
          "scroll"
        ];
      };
      preview = {
        wrap = "yes";
        tab_size = 2;
        max_width = 1600;
        max_height = 1600;
        image_delay = 0;
        image_filter = "lanczos3";
        image_quality = 85;
      };
      opener = {
        edit = [
          {
            run = "hx %s";
            block = true;
            desc = "Edit in Helix";
          }
        ];
        open = [
          {
            run = "xdg-open %s1";
            orphan = true;
            desc = "Open";
          }
        ];
      };
    };

    keymap = {
      mgr.prepend_keymap = [
        {
          on = "l";
          run = "plugin smart-enter";
          desc = "Enter directory or open file";
        }
        {
          on = "<Enter>";
          run = "plugin smart-enter";
          desc = "Enter directory or open file";
        }
        {
          on = "T";
          run = "plugin toggle-pane max-preview";
          desc = "Maximize or restore preview pane";
        }
        {
          on = "<C-y>";
          run = "shell '${copyToClipboard} %h'";
          desc = "Copy hovered file content to clipboard";
        }
      ];
    };
  };

  # Leave programs.yazi.theme unset so dynamic or host-specific theme.toml
  # symlinks can be managed cleanly without Home Manager collisions.
  xdg.configFile."yazi/theme.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/desktop-theme/yazi.toml";
}
