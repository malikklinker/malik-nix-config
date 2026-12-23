{
  config,
  pkgs,
  userPkgs,
  ...
}:
let
  tools = userPkgs;

  switchHeaderSource = pkgs.writeShellApplication {
    name = "hx-switch-header-source";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      shopt -s nullglob

      file="''${1:-}"
      if [[ -z "$file" || ! -f "$file" ]]; then
        printf '%s\n' "$file"
        exit 0
      fi

      dir=$(dirname -- "$file")
      filename=$(basename -- "$file")
      stem="''${filename%.*}"
      ext="''${filename##*.}"

      if [[ "$stem" == "$filename" || -z "$ext" ]]; then
        printf '%s\n' "$file"
        exit 0
      fi

      try_dirs() {
        local candidate_dir
        local target_ext
        local candidate
        for candidate_dir in "$@"; do
          for target_ext in "''${exts[@]}"; do
            candidate="$candidate_dir/$stem.$target_ext"
            if [[ -f "$candidate" ]]; then
              printf '%s\n' "$candidate"
              exit 0
            fi
          done
        done
      }

      dirs=("$dir")
      case "$ext" in
        h|hpp|hh|hxx|h++|inl)
          if [[ "$ext" == "h" ]]; then
            exts=(c cpp cc cxx)
          else
            exts=(cpp cc cxx c)
          fi
          if [[ "$dir" == */include/* ]]; then
            prefix="''${dir%%/include/*}"
            sub="''${dir#"$prefix"/include/}"
            dirs+=("$prefix/src/$sub" "$prefix/src")
            if [[ "$sub" == */* ]]; then
              dirs+=("$prefix/src/''${sub#*/}")
            fi
          elif [[ "$dir" == */include ]]; then
            dirs+=("''${dir%/include}/src")
          fi
          dirs+=("$dir/../src")
          ;;
        c|cpp|cc|cxx|c++)
          if [[ "$ext" == "c" ]]; then
            exts=(h hpp hh hxx)
          else
            exts=(hpp hh hxx h)
          fi
          if [[ "$dir" == */src/* ]]; then
            prefix="''${dir%%/src/*}"
            sub="''${dir#"$prefix"/src/}"
            dirs+=("$prefix/include/$sub" "$prefix/include")
            for inc_sub in "$prefix"/include/*/; do
              dirs+=("''${inc_sub%/}" "''${inc_sub}$sub")
            done
          elif [[ "$dir" == */src ]]; then
            prefix="''${dir%/src}"
            dirs+=("$prefix/include")
            for inc_sub in "$prefix"/include/*/; do
              dirs+=("''${inc_sub%/}")
            done
          fi
          dirs+=("$dir/../include")
          ;;
        *)
          printf '%s\n' "$file"
          exit 0
          ;;
      esac

      try_dirs "''${dirs[@]}"
      printf '%s\n' "$file"
    '';
  };

  ccRun = pkgs.writeShellApplication {
    name = "cc-run";
    runtimeInputs = [
      pkgs.coreutils
      tools.gcc
      tools.valgrind
    ];
    text = ''
      usage() {
        echo "Usage: cc-run [debug|release|valgrind] <file.c|file.cpp|file.cc|file.cxx> [args...]" >&2
        exit 2
      }

      if [[ $# -lt 1 ]]; then
        usage
      fi

      case "$1" in
        debug|release|valgrind)
          mode="$1"
          shift
          ;;
        *)
          mode="debug"
          ;;
      esac

      if [[ $# -lt 1 ]]; then
        usage
      fi

      file="$1"
      shift

      if [[ ! -f "$file" ]]; then
        echo "cc-run: file not found: $file" >&2
        exit 1
      fi

      filename=$(basename -- "$file")
      build_dir="/tmp/hx-cc-build"
      mkdir -p "$build_dir"
      out="$build_dir/$filename-$mode"

      case "$filename" in
        *.c)
          case "$mode" in
            debug)
              gcc -std=c17 -Wall -Wextra -Wpedantic -g -O0 -fsanitize=address,undefined "$file" -lm -o "$out"
              exec "$out" "$@"
              ;;
            release)
              gcc -std=c17 -Wall -Wextra -O2 "$file" -lm -o "$out"
              exec "$out" "$@"
              ;;
            valgrind)
              gcc -std=c17 -Wall -Wextra -g -O0 "$file" -lm -o "$out"
              exec valgrind --leak-check=full --show-leak-kinds=all --track-origins=yes "$out" "$@"
              ;;
          esac
          ;;
        *.cpp|*.cc|*.cxx)
          case "$mode" in
            debug)
              g++ -std=c++23 -Wall -Wextra -Wpedantic -g -O0 -fsanitize=address,undefined "$file" -o "$out"
              exec "$out" "$@"
              ;;
            release)
              g++ -std=c++23 -Wall -Wextra -O2 "$file" -o "$out"
              exec "$out" "$@"
              ;;
            valgrind)
              g++ -std=c++23 -Wall -Wextra -g -O0 "$file" -o "$out"
              exec valgrind --leak-check=full --show-leak-kinds=all --track-origins=yes "$out" "$@"
              ;;
          esac
          ;;
        *)
          echo "cc-run: unsupported file type: $filename (expected .c, .cpp, .cc, or .cxx)" >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  home.packages = [ ccRun ];

  programs.helix = {
    enable = true;
    package = tools.helix.override {
      helix-unwrapped = tools.helix-unwrapped.overrideAttrs (old: {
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
          display-signature-help-docs = true;
          snippets = true;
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
        g = {
          o = ":open %sh{${switchHeaderSource}/bin/hx-switch-header-source '%{file_path_absolute}'}";
        };
        space = {
          w = ":write-all";
          q = ":quit";
          i = ":toggle lsp.display-inlay-hints";
          "=" = ":format";
          t = {
            r = [
              ":write"
              ":sh ${ccRun}/bin/cc-run debug '%{file_path_absolute}'"
            ];
            R = [
              ":write"
              ":sh ${ccRun}/bin/cc-run release '%{file_path_absolute}'"
            ];
            v = [
              ":write"
              ":sh ${ccRun}/bin/cc-run valgrind '%{file_path_absolute}'"
            ];
            c = [
              ":write-all"
              ":sh ${tools.cmake}/bin/cmake -S . -B build -G Ninja -DCMAKE_MAKE_PROGRAM=${tools.ninja}/bin/ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && ${pkgs.coreutils}/bin/ln -sf build/compile_commands.json compile_commands.json"
            ];
            b = [
              ":write-all"
              ":sh ${tools.cmake}/bin/cmake --build build"
            ];
            t = [
              ":write-all"
              ":sh ${tools.cmake}/bin/ctest --test-dir build --output-on-failure"
            ];
            k = [
              ":write-all"
              ":sh ${tools.cppcheck}/bin/cppcheck --enable=warning,style,performance,portability --inline-suppr --quiet ."
            ];
          };
        };
      };
    };
    languages = {
      language-server = {
        nil.command = "${tools.nil}/bin/nil";
        ty = {
          command = "${tools.ty}/bin/ty";
          args = [ "server" ];
        };
        ruff = {
          command = "${tools.ruff}/bin/ruff";
          args = [ "server" ];
        };
        fortls.command = "${tools.fortls}/bin/fortls";
        clangd = {
          command = "${tools.clang-tools}/bin/clangd";
          args = [
            "--background-index"
            "--clang-tidy"
            "--completion-style=detailed"
            "--header-insertion=iwyu"
            "--function-arg-placeholders=0"
            "--pch-storage=memory"
            "--fallback-style=WebKit"
            "--query-driver=**"
          ];
        };
        scls = {
          command = "${tools.simple-completion-language-server}/bin/simple-completion-language-server";
          config = {
            feature_words = false;
            feature_snippets = true;
            snippets_first = true;
            snippets_inline_by_word_tail = false;
            feature_unicode_input = false;
            feature_paths = false;
            feature_citations = false;
          };
        };
        neocmakelsp = {
          command = "${tools.neocmakelsp}/bin/neocmakelsp";
          args = [ "stdio" ];
        };
        rust-analyzer = {
          command = "${tools.rust-analyzer}/bin/rust-analyzer";
          config = {
            cargo = {
              sysrootSrc = "${tools.rustPlatform.rustLibSrc}";
            };
            check = {
              command = "clippy";
            };
          };
        };
        zls = {
          command = "${tools.zls}/bin/zls";
          config = {
            zig_exe_path = "${tools.zig}/bin/zig";
            zig_lib_path = "${tools.zig}/lib/zig";
          };
        };
        lua-language-server.command = "${tools.lua-language-server}/bin/lua-language-server";
        texlab.command = "${tools.texlab}/bin/texlab";
        tinymist = {
          command = "${tools.tinymist}/bin/tinymist";
          config = {
            exportPdf = "onSave";
            formatterMode = "typstyle";
          };
        };
        marksman.command = "${tools.marksman}/bin/marksman";
        taplo.command = "${tools.taplo}/bin/taplo";
      };
      language = [
        {
          name = "nix";
          language-servers = [ "nil" ];
          formatter.command = "${tools.nixfmt}/bin/nixfmt";
        }
        {
          name = "python";
          language-servers = [
            "ty"
            "ruff"
          ];
          formatter = {
            command = "${tools.ruff}/bin/ruff";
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
          formatter.command = "${tools.fprettify}/bin/fprettify";
        }
        {
          name = "c";
          file-types = [
            "c"
            "h"
          ];
          indent = {
            tab-width = 4;
            unit = "    ";
          };
          rulers = [ 80 ];
          auto-format = true;
          formatter = {
            command = "${tools.clang-tools}/bin/clang-format";
            args = [
              "--assume-filename"
              "%{buffer_name}"
              "--fallback-style=WebKit"
            ];
          };
          language-servers = [
            "clangd"
            "scls"
          ];
        }
        {
          name = "cpp";
          # Keep .h in C mode to match Zed and ~/.config/clangd/config.yaml; use .hpp for C++ headers.
          file-types = [
            "cc"
            "hh"
            "c++"
            "cpp"
            "hpp"
            "ipp"
            "tpp"
            "cxx"
            "hxx"
            "ixx"
            "txx"
            "ino"
            "C"
            "H"
            "cu"
            "cuh"
            "cppm"
            "h++"
            "ii"
            "inl"
            { glob = "*.hpp.in"; }
            { glob = "*.h.in"; }
          ];
          indent = {
            tab-width = 4;
            unit = "    ";
          };
          rulers = [ 80 ];
          auto-format = true;
          formatter = {
            command = "${tools.clang-tools}/bin/clang-format";
            args = [
              "--assume-filename"
              "%{buffer_name}"
              "--fallback-style=WebKit"
            ];
          };
          language-servers = [
            "clangd"
            "scls"
          ];
        }
        {
          name = "cmake";
          auto-format = true;
          language-servers = [ "neocmakelsp" ];
          formatter = {
            command = "${tools.cmake-format}/bin/cmake-format";
            args = [ "-" ];
          };
        }
        {
          name = "rust";
          language-servers = [ "rust-analyzer" ];
        }
        {
          name = "zig";
          language-servers = [ "zls" ];
          formatter = {
            command = "${tools.zig}/bin/zig";
            args = [
              "fmt"
              "--stdin"
            ];
          };
        }
        {
          name = "lua";
          language-servers = [ "lua-language-server" ];
          formatter.command = "${tools.stylua}/bin/stylua";
          formatter.args = [ "-" ];
        }
        {
          name = "latex";
          language-servers = [ "texlab" ];
        }
        {
          name = "typst";
          language-servers = [ "tinymist" ];
          formatter.command = "${tools.typstyle}/bin/typstyle";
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
  xdg.configFile."helix/snippets/c.toml".source = ./helix/snippets/c.toml;
  xdg.configFile."helix/snippets/cpp.toml".source = ./helix/snippets/cpp.toml;
}
