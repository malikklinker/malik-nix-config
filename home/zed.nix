{ config, userPkgs, ... }:
let
  pkgs = userPkgs;
in
{
  imports = [
    ./zed/fortran.nix
    ./zed/icons.nix
    ./zed/notebooks.nix
  ];

  programs.zed-editor = {
    enable = true;
    # The application and language tools follow the shared user package policy.
    package = pkgs.zed-editor;
    extensions = [
      "nix"
      "lua"
      "toml"
      "latex"
      "typst"
      "marksman"
    ];
    # Keep settings writable so the theme selector and settings UI work.
    userSettings = builtins.fromJSON (builtins.readFile ./zed/settings.json) // {
      lsp = {
        nil.binary = {
          path = "${pkgs.nil}/bin/nil";
          arguments = [ ];
        };
        rust-analyzer.binary = {
          path = "${pkgs.rust-analyzer}/bin/rust-analyzer";
          arguments = [ ];
        };
        clangd.binary = {
          path = "${pkgs.clang-tools}/bin/clangd";
          arguments = [ "--background-index" ];
        };
        ty.binary = {
          path = "${pkgs.ty}/bin/ty";
          arguments = [ "server" ];
        };
        ruff.binary = {
          path = "${pkgs.ruff}/bin/ruff";
          arguments = [ "server" ];
        };
        lua-language-server.binary = {
          path = "${pkgs.lua-language-server}/bin/lua-language-server";
          arguments = [ ];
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
      };
      languages.Nix = {
        language_servers = [
          "nil"
          "!nixd"
        ];
        formatter = {
          external = {
            command = "${pkgs.nixfmt}/bin/nixfmt";
            arguments = [ ];
          };
        };
      };
      languages.Python = {
        language_servers = [
          "ty"
          "ruff"
          "!basedpyright"
          "!pyright"
        ];
        formatter.external = {
          command = "${pkgs.ruff}/bin/ruff";
          arguments = [
            "format"
            "--stdin-filename"
            "{buffer_path}"
            "-"
          ];
        };
      };
      languages.Lua = {
        language_servers = [ "lua-language-server" ];
        formatter.external = {
          command = "${pkgs.stylua}/bin/stylua";
          arguments = [ "-" ];
        };
      };
      languages.LaTeX.language_servers = [ "texlab" ];
      languages.Typst = {
        language_servers = [ "tinymist" ];
        formatter.external = {
          command = "${pkgs.typstyle}/bin/typstyle";
          arguments = [ ];
        };
      };
      languages.Markdown.language_servers = [ "marksman" ];
      languages.TOML.language_servers = [ "taplo" ];
    };
    userKeymaps = builtins.fromJSON (builtins.readFile ./zed/keymap.json);
  };

  # theme-set generates this alongside the terminal and desktop colors.
  xdg.configFile."zed/themes/desktop.json".source =
    config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/desktop-theme/zed.json";
}
