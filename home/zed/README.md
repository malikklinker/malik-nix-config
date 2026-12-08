# Zed

The Home Manager module in `../zed.nix` installs Zed with writable settings and
keymaps. The shared desktop theme adapter generates `desktop-theme/zed.json`,
linked into Zed as the Desktop theme. Restart Zed if a palette change is not
reflected immediately.

The layout follows the Helix setup: relative line numbers, soft wrapping, subtle
indent guides, no cursor-line highlight or buffer tabs, and no inlay hints or
inline Git blame. Errors and warnings use Zed's default display.
Formatting is manual.

Helix mode provides selection-first editing, `v` to extend selections, `s` to
select regex matches, and `m i` / `m a` text objects. It is still an incomplete
emulation of Helix. Yank/delete/paste use internal registers; Space y / Space p
use the system clipboard. Normal/select-mode shortcuts:

| Keys | Action |
| --- | --- |
| Space f / Space Space | Find file |
| Space / | Search project (editable multibuffer) |
| Space e | Focus project tree |
| Space b | Switch buffer |
| Space k | Hover documentation |
| Space a / Space r / Space = | Code actions / rename / format |
| Space s / Space Shift-s | File / project symbols |
| Space d | Next diagnostic |
| Space w (normal mode) | Save |
| Space q | Close active buffer (prompts for unsaved changes) |
| Space x x | Project diagnostics |
| Space g g | Git panel |
| Space z | Centered layout |

Launch with `zeditor /path/to/project`. New projects open in Restricted Mode;
trust your project through that indicator to enable language servers and tasks.
Nix, Python (ty + Ruff), Fortran, C/C++, Rust, Lua, LaTeX, Markdown,
and TOML language servers use Nix store binaries, matching Helix. Nixfmt, Ruff,
StyLua, and fprettify provide explicit formatting for their languages. LaTeX
and Markdown support installs through the LaTeX and Marksman extensions;
TOML explicitly selects Taplo. Use Ctrl-w for pane navigation/splits; Space w
is reserved for saving, as in the Helix configuration.

## Fortran

`fortran.nix` installs a local development extension based on the pinned upstream
0.0.3 WASM package. It adds symbol outlines, bracket matching, Vim function/type
text objects, program run buttons, more file suffixes, and fixes the indentation
and highlight capture names. The Material icon theme provides Fortran file icons.
The upstream installation is backed up under `~/.local/share/zed/extensions-backups`.

Fortls provides completion, hover, signatures, definitions, references, rename,
diagnostics, and experimental code actions. Configure project source/include
paths and preprocessor definitions in `.fortlsrc` when needed. It does not replace
compiler diagnostics.

- `Space s`: file symbols; `Ctrl+Shift+B`: outline panel.
- `gd`, `gr`, `Space r`: definition, references, rename.
- `Ctrl+Shift+I` or `Space =`: format with fprettify, two-space indentation.
  Formatting is manual because fprettify targets modern free-form Fortran.
- `Alt+Shift+T`: task picker; search for `Fortran:`. `Alt+T` reruns the last task.
- Snippets: `program`, `module`, `subroutine`, `function`, `dtype`, `doloop`,
  `doconcurrent`, `selectcase`, `isoenv`, and `allocstat`.

Standalone build/run tasks use gfortran with debug symbols, warnings, runtime
checks, and a backtrace. Compiler artifacts stay under `~/.cache/zed/fortran`.
They compile only the selected file; multi-file projects should have an fpm,
Make, or CMake build definition. Project tasks find the closest definition above
the active file. Project run/test tasks support fpm; Make/CMake projects can add
their own executable and test tasks in `.zed/tasks.json`. The standalone run
button takes no program arguments; use a project task for argument-driven runs.

The local extension is intentionally pinned so an automatic upstream update
cannot overwrite these query fixes. Update the archive version/hash explicitly
when rebasing it. No debugger adapter is added by this configuration.

## Python environments

Zed runs `ty` and `ruff` from the Nix store with `basedpyright` and `pyright`
disabled. `ty` automatically discovers project virtual environments (such as
`.venv` created by `uv`) and falls back to the system Python environment
(`/run/current-system/sw/bin/python3`, which includes NumPy, Matplotlib, SciPy,
pandas, SymPy, Marimo, ipykernel, JupyterLab, and Jupytext). Override the active
environment per project via `pyproject.toml` (`[tool.ty.environment]`) or Zed's
`toolchain: select` picker.

## Notebooks and REPL

`notebooks.nix` registers the system Python environment as the `python3-system`
Jupyter kernel (`~/.local/share/jupyter/kernels/python3-system/kernel.json`) and
enables Zed's built-in REPL:

- **Zed inline REPL:** Split any `.py` file into cells with `# %%` and press
  `Ctrl+Shift+Enter` (`repl: run`) to execute the current cell or selection with
  inline output, Matplotlib plots, and SymPy expressions. Use `repl: clear outputs`
  to clear inline results, or `repl: sessions` to switch to a project `.venv`
  kernel.
- **Marimo (reactive `.py` notebooks):** Run `marimo new` for a blank browser
  scratchpad or `marimo edit --watch file.py` to edit a notebook in the browser
  while live-reloading edits made in Zed. Both are also available from Zed's
  task picker (`Alt+Shift+T`).
- **JupyterLab (`.ipynb` files):** Run `jupyter lab` (or the `JupyterLab: Open in
  project` Zed task) when working directly with `.ipynb` files. `jupytext` is
  also installed for pairing or converting `.ipynb` and `.py` files.

`icons.nix` pins the Material icon theme with all file and folder icons recolored
to the desktop's muted blue-gray (`#8a98aa`). Shapes and transparency are retained.

The initial installation uses the user Nix profile to avoid switching unrelated
pending system changes. After a Home Manager rebuild installs Zed, the duplicate
user-profile entry can be removed with `nix profile remove zed-editor`.
