{
  config,
  lib,
  pkgs,
  userPkgs,
  ...
}:
let
  devPkgs = userPkgs;

  rustVersion = devPkgs.rustc.version;
  rustDocsArchive = pkgs.fetchurl {
    name = "rust-docs-${rustVersion}-x86_64-unknown-linux-gnu.tar.xz";
    url = "https://static.rust-lang.org/dist/rust-docs-${rustVersion}-x86_64-unknown-linux-gnu.tar.xz";
    hash = "sha256-+U4OOcRdRReYHTXNaV7vMK7q2SpYdfEBTNhR/aGyMh4=";
  };
  rustDocs = pkgs.runCommand "rust-docs-${rustVersion}" {
    nativeBuildInputs = [
      pkgs.gnutar
      pkgs.xz
    ];
  } ''
    mkdir -p "$out/share/doc/rust/html"
    tar -xJf ${rustDocsArchive} \
      --strip-components=6 \
      -C "$out/share/doc/rust/html" \
      "rust-docs-${rustVersion}-x86_64-unknown-linux-gnu/rust-docs/share/doc/rust/html"
  '';

  offlineDocs = pkgs.writeShellApplication {
    name = "offline-docs";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.xdg-utils
      devPkgs.zig
    ];
    text = ''
      rust_html=${lib.escapeShellArg "${rustDocs}/share/doc/rust/html"}
      cppref_html=${lib.escapeShellArg "${devPkgs.cppreference-doc}/share/cppreference/doc/html/en"}
      zig_langref=${lib.escapeShellArg "${devPkgs.zig.doc}/share/doc/zig-${devPkgs.zig.version}/html/langref.html"}
      crates_list="$HOME/.local/share/cargo-offline-crates.txt"

      usage() {
        cat <<'EOF'
Offline documentation helper

Usage:
  offline-docs rust [std|book|ref|cargo|rbe|nomicon]   Open Rust HTML docs
  offline-docs c                                       Open cppreference C docs
  offline-docs cpp                                     Open cppreference C++ docs
  offline-docs zig                                     Open Zig language reference
  offline-docs zig-std                                 Start `zig std` doc server
  offline-docs crates                                  List pre-cached Rust crates
  offline-docs help                                    Show this help

Terminal C / POSIX man pages:
  man 2 <syscall>   e.g. man 2 open, man 2 mmap, man 2 epoll
  man 3 <libc>      e.g. man 3 malloc, man 3 printf, man 3 qsort
  man 3p <posix>    e.g. man 3p pthread_create, man 3p getopt
EOF
      }

      cmd="''${1:-help}"
      case "$cmd" in
        rust)
          section="''${2:-index}"
          case "$section" in
            index|home|"") target="$rust_html/index.html" ;;
            std) target="$rust_html/std/index.html" ;;
            book) target="$rust_html/book/index.html" ;;
            ref|reference) target="$rust_html/reference/index.html" ;;
            cargo) target="$rust_html/cargo/index.html" ;;
            rbe|rust-by-example) target="$rust_html/rust-by-example/index.html" ;;
            nomicon) target="$rust_html/nomicon/index.html" ;;
            *)
              echo "Unknown Rust docs section: $section" >&2
              usage >&2
              exit 2
              ;;
          esac
          exec xdg-open "$target"
          ;;
        c)
          exec xdg-open "$cppref_html/c.html"
          ;;
        cpp|c++)
          exec xdg-open "$cppref_html/cpp.html"
          ;;
        zig)
          exec xdg-open "$zig_langref"
          ;;
        zig-std)
          exec zig std
          ;;
        crates)
          if [ -f "$crates_list" ]; then
            cat "$crates_list"
          else
            echo "No crate manifest found at $crates_list."
            echo "Build offline projects with: cargo build --offline"
          fi
          ;;
        help|-h|--help)
          usage
          ;;
        *)
          echo "Unknown topic: $cmd" >&2
          usage >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  home.sessionVariables = {
    RUST_SRC_PATH = "${devPkgs.rustPlatform.rustLibSrc}";
  };

  xdg.configFile."zls.json".text = builtins.toJSON {
    zig_exe_path = "${devPkgs.zig}/bin/zig";
    zig_lib_path = "${devPkgs.zig}/lib/zig";
    inlay_hints_show_variable_type_hints = true;
    inlay_hints_show_struct_literal_field_type = true;
    inlay_hints_show_parameter_name = true;
    inlay_hints_show_builtin = true;
    inlay_hints_exclude_single_argument = true;
    inlay_hints_hide_redundant_param_names = true;
    inlay_hints_hide_redundant_param_names_last_token = true;
  };

  xdg.dataFile = {
    "offline-docs/rust".source = "${rustDocs}/share/doc/rust/html";
    "offline-docs/cppreference".source = "${devPkgs.cppreference-doc}/share/cppreference/doc/html";
    "offline-docs/zig".source = "${devPkgs.zig.doc}/share/doc/zig-${devPkgs.zig.version}/html";
  };

  home.packages = with devPkgs; [
    # C / C++
    (lib.hiPrio gcc)
    clang
    clang-tools
    gnumake
    cmake
    ninja
    bear
    pkg-config
    gdb
    lldb
    valgrind
    cppcheck
    ccache
    openblas
    openblas.dev
    cppreference-doc

    # Rust
    rustc
    cargo
    rustfmt
    clippy
    rust-analyzer
    cargo-nextest

    # Zig
    zig
    zig.doc
    zls

    # General
    hyperfine
    offlineDocs
  ];
}
