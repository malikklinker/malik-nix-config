# Zed

The Home Manager module in `../zed.nix` configures Zed for **C, C++, Rust, Zig, Python, and Fortran** development in **Helix mode**, with Nix-provided language servers, formatters, tasks, pinned offline extensions, and GDB debugging.

Aesthetics are managed separately: the shared desktop theme adapter generates `desktop-theme/zed.json` (linked as the `Desktop` theme), and `icons.nix` pins the monochrome Material Icon Theme.

## Editor Defaults & Helix Mode

- **Helix mode** with `which_key` popups (300 ms delay) and relative line numbers.
- **Format on save** enabled globally, with auto-newline and trailing-whitespace cleanup.
- **Snappy LSP hints without layout shift** (auto-completions with word fallback, function signatures, no AI ghost text, inlay hints off by default; toggle inlay hints on demand with `Space i`).
- **Clean diagnostics**: wavy underlines only (inline error text disabled); inspect details on hover, in the status bar, with `Space k`, `F8` / `Shift+F8`, or `Space x`.
- **Inline Git blame** on the current line.
- **Integrated terminal** auto-activates Python `.venv` environments for Fish.
- **File scan exclusions** skip `target/`, `build/`, `CMakeFiles/`, `.zig-cache/`, `zig-out/`, `.venv/`, and Python cache directories.

### Keybindings (Helix Normal Mode)

Built-in Helix bindings (`Space f` find file, `Space b` buffers, `Space /` search, `Space k` hover, `Space a` code actions, `Space r` rename, `Space s`/`Space S` symbols, `Space y`/`Space p` system clipboard, `gd`/`gr`/`gi`/`gy` goto, `mi`/`ma` text objects) are preserved and extended with:

| Keys | Action |
| --- | --- |
| `Alt+o` / `g o` | Switch between C/C++ header and source file |
| `Space w` | Save file |
| `Space q` | Close active tab |
| `Space e` | Toggle project explorer |
| `Space t` / `Space T` | Run task picker / rerun last task |
| `Space g` | Toggle Git panel |
| `Space x` | Project diagnostics |
| `Space =` | Format buffer |
| `Space i` | Toggle inlay hints |
| `Space z` | Toggle centered layout |
| `Space D` / `Space B` | Start debugger / toggle breakpoint |
| `Space \`` | Toggle integrated terminal |
| `Ctrl+w h/j/k/l` | Navigate panes (works from docks too) |

## Languages & Tooling

All language servers, formatters, and build tools are wired directly from Nix (`extraPackages` and explicit store paths):

- **C / C++**: `clangd` (background indexing, curated `clang-tidy` checks, unused-include diagnostics, Hover AKA, IWYU auto header insertion, `--pch-storage=memory`, and `--query-driver=**` for Nix wrapped compilers via `~/.config/clangd/config.yaml`), unified C/C++ formatting (`~/.clang-format`: LLVM base, 4-space indent, 80-col limit, attached braces, left-aligned pointers) on save, `neocmakelsp` + `cmake-format`, plus `cmake`, `ninja`, `bear`, `ccache`, `valgrind`, `cppcheck`, and `gdb`.
  - `.h` files default to **C** in both Zed and `clangd` (`-xc-header`, `AllScopes: No`) so C headers don't trigger C++ errors or pull `<cstdlib>`/`<cmath>` into C completions; C++-only `modernize-*` checks and `AllScopes: Yes` are scoped to C++ extensions (`.cpp`, `.hpp`, etc.). Use `.hpp` for C++ headers, or add a project-local `.clangd` (`CompileFlags: { Add: [-xc++] }`) in C++ projects that use `.h`.
  - Press `Alt+o` or `g o` to flip between matching `.h`/`.hpp` and `.c`/`.cpp` files.
  - For CMake projects, run **CMake: Configure (Debug + compile_commands)** (`Space t`) to generate and symlink `compile_commands.json` for `clangd`. For Makefile projects, run **C/C++: Bear + Make**.
  - For single-file experiments, use the Debug (+ ASan/UBSan), Release (`-O2`), or **Valgrind** tasks from `Space t`.
  - Starter snippets (`main`, `maina`, `pragma`, `guard`, `struct`, `class`, `ns`, `forr`, `fori`, `println`) are installed in `snippets/c.json` and `snippets/c++.json`.
- **Rust**: `rust-analyzer` with **Clippy** on check, proc-macros, build scripts, all features, offline `sysrootSrc` (`RUST_SRC_PATH`), and tuned inlay hints, plus `rustfmt` on save, `cargo-nextest`, starter snippets (`snippets/rust.json`), and Cargo run/release/test/nextest/clippy/offline tasks.
- **Zig**: `zig.nix` installs the pinned offline `zig` extension (auto-update disabled), `zls` configured with explicit `zig_exe_path` and `zig_lib_path` plus inlay hints, `zig fmt` on save, Zig 0.17 starter snippets (`snippets/zig.json`), and build/run/test/release/current-file tasks.
- **Offline docs & man pages**: `home/dev.nix` provides `offline-docs` (`rust [std|book|ref|cargo|rbe|nomicon]`, `c`, `cpp`, `zig`, `zig-std`, `crates`) backed by official Rust HTML docs, `cppreference-doc`, and `zig.doc`. `hosts/base.nix` enables C/POSIX/Linux `man` pages (`man 2`, `man 3`, `man 3p`) and `strace`.
- **Python**: `ty` (workspace type checking, auto-imports, toggleable inlay hints, and completions) + `ruff` (curated global rules via `~/.config/ruff/ruff.toml` — `E, F, I, UP, B, SIM` — with import sorting, autofix, docstring formatting, and 88-col formatting on save, automatically overridden by project `pyproject.toml`/`ruff.toml`) + `uv` task integration.
  - `programs.nix-ld` is enabled in `hosts/base.nix` with common C/C++ and scientific shared libraries so `uv`-managed Python builds and compiled PyPI wheels (`numpy`, `scipy`, `torch`, `pydantic`, `debugpy`, etc.) run natively on NixOS.
  - System Python (`hosts/base.nix`) includes the scientific stack (`numpy`, `matplotlib`, `scipy`, `pandas`, `sympy`, `ipykernel`, `jupyterlab`, `jupytext`, `marimo`) plus `pytest`, `debugpy`, `ipython`, and `pip`.
  - Tasks (`Space t`): run current file (supports PEP 723 `# /// script` inline metadata, `pyproject.toml` via `uv run`, `.venv`, and system `python3`), `pytest` (all, current file, or current test under cursor), `ty check`, `ruff check`, `uv sync`, and `IPython REPL`.
  - Starter snippets (`main`, `ifmain`, `def`, `dc`, `cls`, `test`, `uvscript`, `cell`) are installed in `snippets/python.json`.
- **Fortran**: `fortran.nix` installs the pinned local Fortran extension (outlines, brackets, text objects, runnables), `fortls`, manual `fprettify` formatting (`Space =`), snippets, and `gfortran`/`fpm` tasks (`Space t`).
- **Supporting languages**: Nix (`nil` + `nixfmt`), Lua (`lua-language-server` + `stylua`), Shell (`bash-language-server` + `shfmt` + `shellcheck`), TOML (`taplo`), Markdown (`marksman`), LaTeX (`texlab`), and Typst (`tinymist` + `typstyle`).

## Debugging

- **C / C++ / Rust / Zig**: `zed.nix` configures NixOS-native **GDB** (`gdb --interpreter=dap`), and `home/dev.nix` also installs `lldb` on the shell PATH. Global launch profiles live in `~/.config/zed/debug.json`.
- **Python**: global **Debugpy** launch profiles (`~/.config/zed/debug.json`) support debugging the current file, `pytest` (current file or full suite), and attaching to `localhost:5678`, backed by system `debugpy` and `nix-ld`.
- Press `Space B` to toggle breakpoints and `Space D` (or `F4`) to launch a debug session.

## Notebooks & REPL

`notebooks.nix` registers the system Python environment as the `python3-system` Jupyter kernel for Zed's inline REPL (`# %%` cells + `Ctrl+Shift+Enter`), along with tasks for **Marimo** and **JupyterLab**.
