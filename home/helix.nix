{ config, userPkgs, ... }:
let
  pkgs = userPkgs;
in
{
  programs.helix = {
    enable = true;
    package = pkgs.helix.override {
      helix-unwrapped = pkgs.helix-unwrapped.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ../patches/helix-auto-reload.patch ];
      });
    };
    settings = {
      theme = "desktop";
      editor = {
        line-number = "relative";
        cursorline = false;
        color-modes = true;
        bufferline = "never";
        true-color = true;
        auto-format = false;
        auto-reload = true;
        completion-trigger-len = 2;
        popup-border = "all";
        gutters = [
          "diagnostics"
          "spacer"
          "line-numbers"
          "spacer"
          "diff"
        ];
        cursor-shape = {
          normal = "block";
          insert = "bar";
          select = "underline";
        };
        statusline = {
          left = [
            "mode"
            "spacer"
            "file-name"
            "file-modification-indicator"
          ];
          center = [ ];
          right = [
            "diagnostics"
            "spacer"
            "version-control"
            "spacer"
            "file-type"
            "spacer"
            "position"
          ];
          separator = "│";
          mode = {
            normal = "NORMAL";
            insert = "INSERT";
            select = "SELECT";
          };
        };
        lsp = {
          display-messages = false;
          display-inlay-hints = false;
        };
        inline-diagnostics.cursor-line = "warning";
        end-of-line-diagnostics = "disable";
        indent-guides.render = false;
        whitespace.render = "none";
        file-picker.hidden = false;
        soft-wrap.enable = true;
      };
      keys.normal = {
        "A-h" = "jump_view_left";
        "A-j" = "jump_view_down";
        "A-k" = "jump_view_up";
        "A-l" = "jump_view_right";
        esc = [
          "collapse_selection"
          "keep_primary_selection"
        ];
        space = {
          w = ":write-all";
          q = ":quit";
        };
      };
    };
    languages = {
      language-server = {
        nil.command = "${pkgs.nil}/bin/nil";
        ty = {
          command = "${pkgs.ty}/bin/ty";
          args = [ "server" ];
        };
        ruff = {
          command = "${pkgs.ruff}/bin/ruff";
          args = [ "server" ];
        };
        fortls.command = "${pkgs.fortls}/bin/fortls";
        clangd = {
          command = "${pkgs.clang-tools}/bin/clangd";
          args = [
            "--background-index"
            "--clang-tidy"
            "--header-insertion=iwyu"
            "--query-driver=**"
          ];
        };
        rust-analyzer = {
          command = "${pkgs.rust-analyzer}/bin/rust-analyzer";
          config = {
            cargo = {
              sysrootSrc = "${pkgs.rustPlatform.rustLibSrc}";
            };
            check = {
              command = "clippy";
            };
          };
        };
        zls = {
          command = "${pkgs.zls}/bin/zls";
          config = {
            zig_exe_path = "${pkgs.zig}/bin/zig";
            zig_lib_path = "${pkgs.zig}/lib/zig";
          };
        };
        lua-language-server.command = "${pkgs.lua-language-server}/bin/lua-language-server";
        texlab.command = "${pkgs.texlab}/bin/texlab";
        tinymist = {
          command = "${pkgs.tinymist}/bin/tinymist";
          config = {
            exportPdf = "onSave";
            formatterMode = "typstyle";
          };
        };
        marksman.command = "${pkgs.marksman}/bin/marksman";
        taplo.command = "${pkgs.taplo}/bin/taplo";
      };
      language = [
        {
          name = "nix";
          language-servers = [ "nil" ];
          formatter.command = "${pkgs.nixfmt}/bin/nixfmt";
        }
        {
          name = "python";
          language-servers = [
            "ty"
            "ruff"
          ];
          formatter = {
            command = "${pkgs.ruff}/bin/ruff";
            args = [
              "format"
              "--stdin-filename"
              "%{buffer_name}"
              "-"
            ];
          };
        }
        {
          name = "fortran";
          language-servers = [ "fortls" ];
          formatter.command = "${pkgs.fprettify}/bin/fprettify";
        }
        {
          name = "c";
          language-servers = [ "clangd" ];
        }
        {
          name = "cpp";
          language-servers = [ "clangd" ];
        }
        {
          name = "rust";
          language-servers = [ "rust-analyzer" ];
        }
        {
          name = "zig";
          language-servers = [ "zls" ];
          formatter = {
            command = "${pkgs.zig}/bin/zig";
            args = [
              "fmt"
              "--stdin"
            ];
          };
        }
        {
          name = "lua";
          language-servers = [ "lua-language-server" ];
          formatter.command = "${pkgs.stylua}/bin/stylua";
          formatter.args = [ "-" ];
        }
        {
          name = "latex";
          language-servers = [ "texlab" ];
        }
        {
          name = "typst";
          language-servers = [ "tinymist" ];
          formatter.command = "${pkgs.typstyle}/bin/typstyle";
        }
        {
          name = "markdown";
          language-servers = [ "marksman" ];
        }
        {
          name = "toml";
          language-servers = [ "taplo" ];
        }
      ];
    };
  };
  xdg.configFile."helix/themes/desktop.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/desktop-theme/helix.toml";
}
