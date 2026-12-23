{ config, userPkgs, ... }:
let
  pkgs = userPkgs;
  neocmakeUpstream = pkgs.fetchurl {
    url = "https://api.zed.dev/extensions/neocmake/1.0.0/download";
    hash = "sha256-jquCgmlEH+boT+TG44MiSCEgLXRWC0eEuio0pIq0DhM=";
    name = "zed-neocmake-1.0.0.tar.gz";
  };
  neocmakeExtension = pkgs.runCommand "zed-neocmake-1.0.0" { } ''
    mkdir -p "$out"
    tar -xzf ${neocmakeUpstream} -C "$out"
  '';
in
{
  imports = [
    ./zed/fortran.nix
    ./zed/zig.nix
    ./zed/icons.nix
    ./zed/notebooks.nix
  ];

  programs.zed-editor = {
    enable = true;
    # The application and language tools follow the shared user package policy.
    package = pkgs.zed-editor;
    # Put C/C++, Rust, Python, and supporting tooling directly on Zed's PATH.
    extraPackages = with pkgs; [
      # C / C++
      clang-tools
      cmake
      ninja
      bear
      neocmakelsp
      cmake-format
      gnumake
      pkg-config
      gdb
      lldb
      valgrind
      cppcheck
      ccache

      # Rust
      rustc
      cargo
      rust-analyzer
      rustfmt
      clippy
      cargo-nextest

      # Shaders / WGSL
      wgsl-analyzer

      # Python
      ty
      ruff
      uv

      # Nix, Lua, Shell, Docs, Config
      nil
      nixfmt
      lua-language-server
      stylua
      texlab
      tinymist
      typstyle
      marksman
      taplo
      bash-language-server
      shfmt
      shellcheck
      yaml-language-server
      vscode-langservers-extracted
    ];
    extensions = [
      "make"
      "nix"
      "lua"
      "toml"
      "latex"
      "typst"
      "marksman"
      "wgsl"
    ];
    # Keep settings writable so the theme selector and settings UI work.
    userSettings = builtins.fromJSON (builtins.readFile ./zed/settings.json) // {
      auto_update_extensions.neocmake = false;
      # Native NixOS debugger adapter (avoids dynamically linked prebuilts).
      dap = {
        GDB = {
          binary = "${pkgs.gdb}/bin/gdb";
          args = [ "--interpreter=dap" ];
        };
      };
      lsp = {
        clangd.binary = {
          path = "${pkgs.clang-tools}/bin/clangd";
          arguments = [
            "--background-index"
            "--clang-tidy"
            "--completion-style=detailed"
            "--header-insertion=iwyu"
            "--function-arg-placeholders=0"
            "--pch-storage=memory"
            # Must be a predefined clang-format style name (not inline YAML), or clangd's
            # getStyle() errors out, ignores ~/.clang-format, and falls back to 2-space LLVM.
            "--fallback-style=WebKit"
            # Required on NixOS so clangd extracts stdlib headers from wrapped compilers.
            "--query-driver=**"
          ];
        };
        neocmakelsp.binary = {
          path = "${pkgs.neocmakelsp}/bin/neocmakelsp";
          arguments = [ "stdio" ];
        };
        rust-analyzer = {
          binary = {
            path = "${pkgs.rust-analyzer}/bin/rust-analyzer";
            arguments = [ ];
          };
          initialization_options = {
            cargo = {
              allFeatures = true;
              buildScripts.enable = true;
              sysrootSrc = "${pkgs.rustPlatform.rustLibSrc}";
            };
            check.command = "clippy";
            procMacro.enable = true;
            inlayHints = {
              bindingModeHints.enable = false;
              chainingHints.enable = true;
              closingBraceHints.minLines = 25;
              closureReturnTypeHints.enable = "with_block";
              lifetimeElisionHints = {
                enable = "skip_trivial";
                useParameterNames = true;
              };
              maxLength = 30;
              parameterHints.enable = true;
              typeHints.enable = true;
            };
          };
        };
        ty = {
          binary = {
            path = "${pkgs.ty}/bin/ty";
            arguments = [ "server" ];
          };
          settings = {
            diagnosticMode = "workspace";
            completions.autoImport = true;
            inlayHints = {
              variableTypes = true;
              callArgumentNames = true;
            };
          };
        };
        ruff = {
          binary = {
            path = "${pkgs.ruff}/bin/ruff";
            arguments = [ "server" ];
          };
          initialization_options.settings.lineLength = 88;
        };
        nil.binary = {
          path = "${pkgs.nil}/bin/nil";
          arguments = [ ];
        };
        lua-language-server.binary = {
          path = "${pkgs.lua-language-server}/bin/lua-language-server";
          arguments = [ ];
        };
        bash-language-server.binary = {
          path = "${pkgs.bash-language-server}/bin/bash-language-server";
          arguments = [ "start" ];
        };
        texlab.binary = {
          path = "${pkgs.texlab}/bin/texlab";
          arguments = [ ];
        };
        tinymist = {
          binary = {
            path = "${pkgs.tinymist}/bin/tinymist";
            arguments = [ ];
          };
          settings = {
            exportPdf = "onSave";
            formatterMode = "typstyle";
          };
        };
        marksman.binary = {
          path = "${pkgs.marksman}/bin/marksman";
          arguments = [ "server" ];
        };
        taplo.binary = {
          path = "${pkgs.taplo}/bin/taplo";
          arguments = [
            "lsp"
            "stdio"
          ];
        };
        wgsl-analyzer.binary = {
          path = "${pkgs.wgsl-analyzer}/bin/wgsl-analyzer";
          arguments = [ ];
        };
      };
      # Treat `.h` headers as C by default; C++ headers should use `.hpp` (or rely on compile_commands.json).
      file_types.C = [ "*.h" ];
      languages = {
        C = {
          language_servers = [ "clangd" ];
          formatter = "language_server";
          format_on_save = "on";
          tab_size = 4;
          hard_tabs = false;
          preferred_line_length = 80;
        };
        "C++" = {
          language_servers = [ "clangd" ];
          formatter = "language_server";
          format_on_save = "on";
          tab_size = 4;
          hard_tabs = false;
          preferred_line_length = 80;
        };
        CMake = {
          language_servers = [ "neocmakelsp" ];
          format_on_save = "on";
          formatter.external = {
            command = "${pkgs.cmake-format}/bin/cmake-format";
            arguments = [ "-" ];
          };
        };
        Rust = {
          language_servers = [ "rust-analyzer" ];
          formatter = "language_server";
          format_on_save = "on";
          tab_size = 4;
          preferred_line_length = 100;
        };
        Python = {
          language_servers = [
            "ty"
            "ruff"
            "!basedpyright"
            "!pyright"
          ];
          format_on_save = "on";
          tab_size = 4;
          hard_tabs = false;
          preferred_line_length = 88;
          code_actions_on_format = {
            "source.organizeImports.ruff" = true;
            "source.fixAll.ruff" = true;
          };
          formatter.language_server.name = "ruff";
        };
        Nix = {
          language_servers = [
            "nil"
            "!nixd"
          ];
          format_on_save = "on";
          tab_size = 2;
          formatter.external = {
            command = "${pkgs.nixfmt}/bin/nixfmt";
            arguments = [ ];
          };
        };
        Lua = {
          language_servers = [ "lua-language-server" ];
          format_on_save = "on";
          tab_size = 2;
          formatter.external = {
            command = "${pkgs.stylua}/bin/stylua";
            arguments = [ "-" ];
          };
        };
        "Shell Script" = {
          language_servers = [ "bash-language-server" ];
          format_on_save = "on";
          tab_size = 2;
          formatter.external = {
            command = "${pkgs.shfmt}/bin/shfmt";
            arguments = [
              "-i"
              "2"
              "-ci"
            ];
          };
        };
        LaTeX = {
          language_servers = [ "texlab" ];
          soft_wrap = "editor_width";
        };
        Typst = {
          language_servers = [ "tinymist" ];
          format_on_save = "on";
          soft_wrap = "editor_width";
          formatter.external = {
            command = "${pkgs.typstyle}/bin/typstyle";
            arguments = [ ];
          };
        };
        Markdown = {
          language_servers = [ "marksman" ];
          soft_wrap = "editor_width";
          remove_trailing_whitespace_on_save = false;
        };
        TOML = {
          language_servers = [ "taplo" ];
          format_on_save = "on";
        };
        WGSL = {
          language_servers = [ "wgsl-analyzer" ];
          tab_size = 4;
          hard_tabs = false;
        };
      };
    };
    userKeymaps = builtins.fromJSON (builtins.readFile ./zed/keymap.json);
    userTasks = builtins.fromJSON (builtins.readFile ./zed/tasks.json);
  };

  # theme-set generates this alongside the terminal and desktop colors.
  xdg.configFile."zed/themes/desktop.json".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/desktop-theme/zed.json";

  # Global clangd behavior (unused includes, curated clang-tidy, inlay hints, Hover AKA).
  xdg.configFile."clangd/config.yaml".source = ./zed/clangd.yaml;

  # Default C/C++ formatting style (automatically overridden by any project-local .clang-format).
  home.file.".clang-format".source = ./zed/clang-format;

  # Default Ruff lint/format settings (automatically overridden by project pyproject.toml/ruff.toml).
  xdg.configFile."ruff/ruff.toml".source = ./zed/ruff.toml;

  # Global Zed debug profiles (Python Debugpy launch/pytest/attach).
  xdg.configFile."zed/debug.json".source = ./zed/debug.json;

  # Pinned offline CMake grammar/extension (auto-update disabled).
  xdg.dataFile."zed/extensions/installed/neocmake".source = neocmakeExtension;

  # Starter snippets for C, C++, Rust, and Python.
  xdg.configFile."zed/snippets/c.json".source = ./zed/snippets/c.json;
  xdg.configFile."zed/snippets/c++.json".source = ./zed/snippets/c++.json;
  xdg.configFile."zed/snippets/rust.json".source = ./zed/snippets/rust.json;
  xdg.configFile."zed/snippets/python.json".source = ./zed/snippets/python.json;
}
