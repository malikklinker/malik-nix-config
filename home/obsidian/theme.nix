# Pure build-time theming for Obsidian.
# Reads osConfig.obsidian.palette (from modules/obsidian/palettes.nix) and
# renders every desktop config directly into the Nix store.
{
  config,
  lib,
  osConfig,
  pkgs,
  userPkgs,
  ...
}:

let
  p = osConfig.obsidian.palette;
  themes = osConfig.obsidian.availableThemes;
  flakeDir = "${config.home.homeDirectory}/malik-nix-config";

  # Blend two #rrggbb colors into an opaque #rrggbb color (pct in 0..100 for fg).
  hexVal =
    c:
    {
      "0" = 0; "1" = 1; "2" = 2; "3" = 3; "4" = 4;
      "5" = 5; "6" = 6; "7" = 7; "8" = 8; "9" = 9;
      a = 10; b = 11; c = 12; d = 13; e = 14; f = 15;
      A = 10; B = 11; C = 12; D = 13; E = 14; F = 15;
    }.${c};
  hexByte =
    s: pos:
    (hexVal (builtins.substring pos 1 s)) * 16 + (hexVal (builtins.substring (pos + 1) 1 s));
  toHex2 =
    n:
    let
      digits = [ "0" "1" "2" "3" "4" "5" "6" "7" "8" "9" "a" "b" "c" "d" "e" "f" ];
    in
    "${builtins.elemAt digits (n / 16)}${builtins.elemAt digits (n - (n / 16) * 16)}";
  blendHex =
    bg: fg: pct:
    let
      b = lib.removePrefix "#" bg;
      f = lib.removePrefix "#" fg;
      mix = pos: ((hexByte b pos) * (100 - pct) + (hexByte f pos) * pct + 50) / 100;
    in
    "#${toHex2 (mix 0)}${toHex2 (mix 2)}${toHex2 (mix 4)}";

  papirusFolderColor =
    {
      crimson = "carmine";
      glacier = "blue";
      violet = "violet";
      emerald = "green";
      sakura = "pink";
      mono = "grey";
    }.${p.slug} or "grey";

  themeJson = pkgs.writeText "obsidian-${p.slug}-theme.json" (
    builtins.toJSON {
      slug = p.slug;
      name = p.name;
      variant = "dark";
      keyboard = p.keyboard;
      colors = {
        background = p.bg;
        surface = p.surface;
        overlay = p.overlay;
        border = p.border;
        muted = p.muted;
        subtext = p.subtext;
        text = p.text;
        accent = p.accent;
        secondary = p.syn_type;
        red = p.red;
        yellow = p.syn_num;
        green = p.ok;
        blue = p.syn_fn;
        cyan = p.syn_str;
      };
    }
  );

  gtkCss = ''
    @define-color window_bg_color ${p.bg};
    @define-color window_fg_color ${p.text};
    @define-color view_bg_color ${p.surface};
    @define-color view_fg_color ${p.text};
    @define-color theme_bg_color ${p.bg};
    @define-color theme_fg_color ${p.text};
    @define-color theme_base_color ${p.surface};
    @define-color theme_text_color ${p.text};
    @define-color theme_selected_bg_color ${p.accent};
    @define-color theme_selected_fg_color ${p.bg};
    @define-color accent_bg_color ${p.accent};
    @define-color accent_fg_color ${p.bg};
    @define-color accent_color ${p.accent};
    @define-color destructive_bg_color ${p.red};
    @define-color destructive_fg_color ${p.bg};
    @define-color destructive_color ${p.red};
    @define-color success_bg_color ${p.ok};
    @define-color success_color ${p.ok};
    @define-color warning_bg_color ${p.syn_num};
    @define-color warning_color ${p.syn_num};
    @define-color error_bg_color ${p.red};
    @define-color error_color ${p.red};
    @define-color headerbar_bg_color ${p.surface};
    @define-color headerbar_fg_color ${p.text};
    @define-color headerbar_backdrop_color ${p.surface};
    @define-color headerbar_border_color alpha(${p.text}, 0.12);
    @define-color card_bg_color ${p.surface};
    @define-color card_fg_color ${p.text};
    @define-color dialog_bg_color ${p.surface};
    @define-color dialog_fg_color ${p.text};
    @define-color popover_bg_color ${p.surface};
    @define-color popover_fg_color ${p.text};
    @define-color popover_shade_color rgba(0, 0, 0, 0.45);
    @define-color sidebar_bg_color ${p.bg};
    @define-color sidebar_fg_color ${p.subtext};
    @define-color sidebar_backdrop_color ${p.bg};
    @define-color secondary_sidebar_bg_color ${p.bg};
    @define-color theme_unfocused_bg_color ${p.bg};
    @define-color theme_unfocused_fg_color ${p.subtext};
    @define-color theme_unfocused_base_color ${p.surface};
    @define-color theme_unfocused_text_color ${p.text};
    @define-color theme_unfocused_selected_bg_color ${p.overlay};
    @define-color theme_unfocused_selected_fg_color ${p.text};
    @define-color borders alpha(${p.text}, 0.10);
    @define-color unfocused_borders alpha(${p.text}, 0.08);
  '';

  # Obsidian frosted-glass Thunar styling (GTK3 CSS only).
  # Paint the translucent surface once on window.thunar so Hyprland blurs cleanly.
  thunarCss = ''
    window.thunar {
      background-color: alpha(${p.surface}, 0.68);
      color: ${p.text};
      font-family: "Inter", sans-serif;
    }

    window.thunar:backdrop {
      background-color: alpha(${p.surface}, 0.74);
    }

    window.thunar paned,
    window.thunar notebook,
    window.thunar notebook > stack,
    window.thunar scrolledwindow,
    window.thunar viewport,
    window.thunar .standard-view,
    window.thunar .standard-view .view,
    window.thunar .standard-view iconview,
    window.thunar .standard-view treeview,
    window.thunar .preview-pane {
      background-color: transparent;
      background-image: none;
      border-color: alpha(${p.text}, 0.09);
    }

    window.thunar paned > separator {
      min-width: 1px;
      min-height: 1px;
      background-color: alpha(${p.text}, 0.10);
      background-image: none;
    }

    /* Toolbar & action buttons */
    window.thunar toolbar {
      background-color: alpha(${p.bg}, 0.16);
      background-image: none;
      border: none;
      border-bottom: 1px solid alpha(${p.text}, 0.10);
      padding: 6px 10px;
      box-shadow: none;
    }

    window.thunar toolbar button,
    window.thunar toolbar toolbutton > button {
      background: transparent;
      background-image: none;
      border: 1px solid transparent;
      border-radius: 8px;
      box-shadow: none;
      color: ${p.subtext};
      padding: 4px 7px;
      min-height: 26px;
      min-width: 26px;
      transition: background-color 140ms ease, border-color 140ms ease, color 140ms ease;
    }

    window.thunar toolbar button:hover,
    window.thunar toolbar toolbutton > button:hover {
      background-color: alpha(${p.overlay}, 0.52);
      border-color: alpha(${p.text}, 0.10);
      color: ${p.text};
    }

    window.thunar toolbar button:checked,
    window.thunar toolbar button:active,
    window.thunar toolbar toolbutton > button:checked,
    window.thunar toolbar toolbutton > button:active {
      background-color: alpha(${p.overlay}, 0.76);
      border-color: alpha(${p.accent}, 0.48);
      color: ${p.accent};
    }

    window.thunar toolbar button:disabled,
    window.thunar toolbar toolbutton > button:disabled {
      color: alpha(${p.muted}, 0.45);
    }

    /* Breadcrumb path bar (ThunarLocationButtons) */
    window.thunar toolbar .path-bar {
      background-color: alpha(${p.overlay}, 0.42);
      border: 1px solid alpha(${p.text}, 0.10);
      border-radius: 9px;
      padding: 2px;
      margin: 0 4px;
    }

    window.thunar toolbar .path-bar button,
    window.thunar toolbar .path-bar.linked > button,
    window.thunar toolbar .path-bar-button,
    window.thunar toolbar .location-button {
      background: transparent;
      background-image: none;
      border: 1px solid transparent;
      border-right-style: solid;
      border-radius: 7px;
      box-shadow: none;
      padding: 2px 9px;
      margin: 0 1px;
      min-height: 24px;
      color: ${p.subtext};
      font-family: "GeistMono Nerd Font", "Inter", monospace;
      font-size: 12px;
    }

    window.thunar toolbar .path-bar button:hover,
    window.thunar toolbar .path-bar.linked > button:hover,
    window.thunar toolbar .path-bar-button:hover,
    window.thunar toolbar .location-button:hover {
      background-color: alpha(${p.overlay}, 0.65);
      border-color: alpha(${p.text}, 0.10);
      color: ${p.text};
    }

    window.thunar toolbar .path-bar button:checked,
    window.thunar toolbar .path-bar.linked > button:checked,
    window.thunar toolbar .path-bar-button:checked,
    window.thunar toolbar .location-button:checked {
      background-color: alpha(${p.overlay}, 0.84);
      border-color: alpha(${p.accent}, 0.45);
      color: ${p.text};
      font-weight: 600;
      box-shadow: inset 0 -2px 0 0 ${p.accent};
    }

    /* Location & search entry */
    window.thunar toolbar entry,
    window.thunar entry {
      background-color: alpha(${p.overlay}, 0.52);
      background-image: none;
      color: ${p.text};
      caret-color: ${p.accent};
      border: 1px solid alpha(${p.text}, 0.10);
      border-radius: 9px;
      padding: 4px 10px;
      min-height: 26px;
      box-shadow: none;
      font-family: "GeistMono Nerd Font", "Inter", monospace;
      font-size: 12px;
    }

    window.thunar toolbar entry:focus,
    window.thunar entry:focus {
      background-color: alpha(${p.surface}, 0.90);
      border-color: alpha(${p.accent}, 0.72);
      box-shadow: none;
    }

    window.thunar entry selection {
      background-color: alpha(${p.accent}, 0.30);
      color: ${p.text};
    }

    /* Shortcuts & tree sidebar */
    window.thunar .sidebar,
    window.thunar scrolledwindow.shortcuts-pane {
      background-color: alpha(${p.bg}, 0.24);
      border: none;
    }

    window.thunar .sidebar treeview.view {
      background-color: transparent;
      color: ${p.subtext};
      padding: 4px 6px;
      -GtkTreeView-vertical-separator: 8;
      -GtkTreeView-horizontal-separator: 10;
      font-size: 12.5px;
    }

    window.thunar .sidebar treeview.view:hover {
      background-color: alpha(${p.overlay}, 0.44);
      color: ${p.text};
    }

    window.thunar .sidebar treeview.view:selected {
      background-color: alpha(${p.overlay}, 0.78);
      color: ${p.accent};
      font-weight: 600;
      box-shadow: inset 2px 0 0 0 ${p.accent};
    }

    window.thunar .sidebar treeview.view:selected:backdrop {
      background-color: alpha(${p.overlay}, 0.52);
      color: ${p.text};
      box-shadow: inset 2px 0 0 0 alpha(${p.accent}, 0.55);
    }

    /* Main file views (IconView, CompactView, DetailsView) */
    window.thunar .standard-view {
      border: none;
      background-color: transparent;
    }

    window.thunar .standard-view .view:selected {
      background-color: alpha(${p.overlay}, 0.80);
      color: ${p.text};
      border-radius: 8px;
      outline: none;
      box-shadow: inset 0 0 0 1px alpha(${p.accent}, 0.50);
    }

    window.thunar .standard-view treeview.view:hover {
      background-color: alpha(${p.overlay}, 0.34);
    }

    window.thunar .standard-view treeview.view:selected {
      background-color: alpha(${p.overlay}, 0.80);
      color: ${p.text};
      border-radius: 0;
      box-shadow: none;
    }

    window.thunar .standard-view .view:selected:backdrop,
    window.thunar .standard-view treeview.view:selected:backdrop {
      background-color: alpha(${p.overlay}, 0.50);
      color: ${p.subtext};
      box-shadow: none;
    }

    window.thunar .standard-view treeview header button {
      background-color: alpha(${p.bg}, 0.16);
      background-image: none;
      color: ${p.subtext};
      font-size: 11px;
      font-weight: 600;
      border: none;
      border-bottom: 1px solid alpha(${p.text}, 0.09);
      border-right: 1px solid alpha(${p.text}, 0.06);
      padding: 6px 10px;
      box-shadow: none;
    }

    window.thunar .standard-view treeview header button:hover {
      background-color: alpha(${p.overlay}, 0.45);
      color: ${p.text};
    }

    window.thunar rubberband,
    window.thunar .rubberband {
      background-color: alpha(${p.accent}, 0.16);
      border: 1px solid alpha(${p.accent}, 0.68);
      border-radius: 4px;
    }

    window.thunar .split-view-inactive-pane .view {
      background-color: alpha(${p.bg}, 0.24);
    }

    window.thunar .standard-view:drop(active) {
      border: 1px solid alpha(${p.accent}, 0.72);
      background-color: alpha(${p.accent}, 0.06);
    }

    /* Tabs */
    window.thunar notebook > header {
      background-color: alpha(${p.bg}, 0.14);
      border: none;
      border-bottom: 1px solid alpha(${p.text}, 0.09);
      padding: 2px 6px 0 6px;
    }

    window.thunar notebook > header tab {
      background: transparent;
      border: 1px solid transparent;
      border-radius: 8px;
      padding: 5px 12px;
      margin: 3px 2px;
      color: ${p.subtext};
      box-shadow: none;
      font-size: 12px;
    }

    window.thunar notebook > header tab:hover {
      background-color: alpha(${p.overlay}, 0.44);
      border-color: alpha(${p.text}, 0.10);
      color: ${p.text};
    }

    window.thunar notebook > header tab:checked {
      background-color: alpha(${p.overlay}, 0.80);
      border-color: alpha(${p.accent}, 0.48);
      color: ${p.text};
      font-weight: 600;
      box-shadow: inset 0 -2px 0 0 ${p.accent};
    }

    window.thunar notebook > header tab button {
      background: transparent;
      border: none;
      border-radius: 6px;
      padding: 2px;
      color: ${p.muted};
      box-shadow: none;
    }

    window.thunar notebook > header tab button:hover {
      background-color: alpha(${p.overlay}, 0.75);
      color: ${p.text};
    }

    /* Statusbar */
    window.thunar statusbar {
      background-color: alpha(${p.bg}, 0.18);
      border-top: 1px solid alpha(${p.text}, 0.09);
      color: ${p.subtext};
      padding: 3px 10px;
      font-family: "GeistMono Nerd Font", "Inter", monospace;
      font-size: 11px;
    }

    window.thunar statusbar label {
      color: ${p.subtext};
    }

    /* Slim floating scrollbars */
    window.thunar scrollbar,
    window.thunar scrollbar trough {
      background: transparent;
      border: none;
    }

    window.thunar scrollbar slider {
      background-color: alpha(${p.muted}, 0.42);
      border: none;
      border-radius: 999px;
      min-width: 5px;
      min-height: 5px;
      margin: 2px;
    }

    window.thunar scrollbar slider:hover {
      background-color: alpha(${p.subtext}, 0.72);
    }

    window.thunar scrollbar slider:active {
      background-color: ${p.accent};
    }

    /* Context menus, popovers, tooltips, and infobars */
    window.thunar menu,
    window.thunar .context-menu,
    window.thunar popover.background {
      background-color: alpha(${p.surface}, 0.92);
      color: ${p.text};
      border: 1px solid alpha(${p.text}, 0.15);
      border-radius: 12px;
      padding: 5px;
    }

    window.thunar menu menuitem {
      border-radius: 7px;
      padding: 6px 10px;
      color: ${p.text};
    }

    window.thunar menu menuitem:hover {
      background-color: alpha(${p.overlay}, 0.80);
      color: ${p.text};
    }

    window.thunar menu menuitem:disabled {
      color: ${p.muted};
    }

    window.thunar menu separator {
      background-color: alpha(${p.text}, 0.10);
      margin: 4px 6px;
    }

    window.thunar tooltip,
    window.thunar tooltip.background {
      background-color: alpha(${p.surface}, 0.92);
      color: ${p.text};
      border: 1px solid alpha(${p.text}, 0.15);
      border-radius: 8px;
    }

    window.thunar infobar > revealer > box {
      background-color: alpha(${p.overlay}, 0.65);
      border-bottom: 1px solid alpha(${p.text}, 0.10);
      color: ${p.text};
      padding: 6px 12px;
    }
  '';

  walkerCss = ''
    @define-color window_bg_color alpha(${p.surface}, 0.76);
    @define-color surface_bg_color alpha(${p.overlay}, 0.56);
    @define-color overlay_bg_color alpha(${p.overlay}, 0.78);
    @define-color accent_bg_color ${p.accent};
    @define-color theme_fg_color ${p.text};
    @define-color error_bg_color ${p.red};
    @define-color error_fg_color ${p.bg};

    * {
      all: unset;
      font-family: "Inter", "GeistMono Nerd Font", sans-serif;
      font-size: 14px;
    }

    .box-wrapper {
      background: @window_bg_color;
      color: @theme_fg_color;
      border: 1px solid alpha(${p.text}, 0.12);
      border-radius: 16px;
      padding: 14px;
    }

    .input {
      background: @surface_bg_color;
      color: @theme_fg_color;
      caret-color: @accent_bg_color;
      border: 1px solid alpha(${p.text}, 0.10);
      border-radius: 10px;
      padding: 11px 14px;
      margin-bottom: 6px;
    }

    .input:focus {
      border-color: alpha(${p.accent}, 0.65);
    }

    .list, .item-text {
      color: @theme_fg_color;
    }

    .item-box {
      border-radius: 10px;
      padding: 9px 12px;
      margin: 2px 0;
    }

    child:selected .item-box, row:selected .item-box {
      background: @overlay_bg_color;
      border: 1px solid alpha(${p.accent}, 0.45);
    }

    .item-subtext, .placeholder, .elephant-hint {
      color: ${p.subtext};
      font-size: 12px;
    }

    scrollbar {
      opacity: 0;
    }
  '';

  helixToml = ''
    "ui.background" = {}
    "ui.text" = "${p.text}"
    "ui.text.focus" = { fg = "${p.text}", modifiers = ["bold"] }
    "ui.cursor" = { fg = "${p.bg}", bg = "${p.accent}" }
    "ui.cursor.primary" = { fg = "${p.bg}", bg = "${p.accent}" }
    "ui.cursor.match" = { fg = "${p.bg}", bg = "${p.syn_type}", modifiers = ["bold"] }
    "ui.selection" = { bg = "${blendHex p.overlay p.accent 14}" }
    "ui.selection.primary" = { bg = "${blendHex p.overlay p.accent 28}" }
    "ui.highlight" = { bg = "${p.overlay}" }
    "ui.cursorline.primary" = { bg = "${p.surface}" }
    "ui.linenr" = "${p.muted}"
    "ui.linenr.selected" = "${p.text}"
    "ui.statusline" = { fg = "${p.subtext}", bg = "${p.surface}" }
    "ui.statusline.inactive" = { fg = "${p.muted}", bg = "${p.bg}" }
    "ui.statusline.normal" = { fg = "${p.bg}", bg = "${p.accent}", modifiers = ["bold"] }
    "ui.statusline.insert" = { fg = "${p.bg}", bg = "${p.ok}", modifiers = ["bold"] }
    "ui.statusline.select" = { fg = "${p.bg}", bg = "${p.syn_type}", modifiers = ["bold"] }
    "ui.popup" = { fg = "${p.text}", bg = "${p.surface}" }
    "ui.window" = { fg = "${p.muted}" }
    "ui.menu" = { fg = "${p.text}", bg = "${p.surface}" }
    "ui.menu.selected" = { fg = "${p.bg}", bg = "${p.accent}" }
    "ui.virtual.indent-guide" = "${p.overlay}"

    "comment" = { fg = "${p.muted}", modifiers = ["italic"] }
    "keyword" = "${p.syn_kw}"
    "function" = "${p.syn_fn}"
    "type" = "${p.syn_type}"
    "tag" = "${p.syn_type}"
    "namespace" = "${p.text}"
    "label" = "${p.syn_kw}"
    "constant" = "${p.syn_num}"
    "constant.numeric" = "${p.syn_num}"
    "constant.builtin" = "${p.syn_num}"
    "string" = "${p.syn_str}"
    "string.special" = "${p.syn_str}"
    "variable" = "${p.text}"
    "variable.builtin" = "${p.syn_num}"
    "variable.parameter" = "${p.text}"
    "variable.other.member" = "${p.syn_prop}"
    "attribute" = "${p.syn_prop}"
    "operator" = "${p.subtext}"
    "punctuation" = "${p.subtext}"
    "punctuation.special" = "${p.syn_num}"
    "markup.heading" = { fg = "${p.syn_fn}", modifiers = ["bold"] }
    "markup.link.text" = "${p.syn_type}"
    "markup.link.url" = "${p.syn_str}"
    "diff.plus" = "${p.ok}"
    "diff.delta" = "${p.syn_type}"
    "diff.minus" = "${p.red}"
    "diagnostic.error" = { underline = { color = "${p.red}", style = "curl" } }
    "diagnostic.warning" = { underline = { color = "${p.syn_num}", style = "curl" } }
    "error" = "${p.red}"
    "warning" = "${p.syn_num}"
    "info" = "${p.syn_type}"
    "hint" = "${p.subtext}"
  '';

  yaziThemeToml = ''
    [mgr]
    cwd = { fg = "${p.accent}", bold = true }
    find_keyword = { fg = "${p.bg}", bg = "${p.accent}", bold = true }
    find_position = { fg = "${p.secondary}", italic = true }
    symlink_target = { fg = "${p.muted}", italic = true }
    border_symbol = "│"
    border_style = { fg = "${p.border}" }
    marker_copied = { fg = "${p.ok}", bg = "${p.ok}" }
    marker_cut = { fg = "${p.red}", bg = "${p.red}" }
    marker_marked = { fg = "${p.secondary}", bg = "${p.secondary}" }
    marker_selected = { fg = "${p.accent}", bg = "${p.accent}" }
    count_copied = { fg = "${p.bg}", bg = "${p.ok}", bold = true }
    count_cut = { fg = "${p.bg}", bg = "${p.red}", bold = true }
    count_selected = { fg = "${p.bg}", bg = "${p.accent}", bold = true }

    [indicator]
    parent = { fg = "${p.subtext}", bg = "${p.surface}" }
    current = { fg = "${p.text}", bg = "${p.overlay}", bold = true }
    preview = { fg = "${p.text}", bg = "${p.overlay}" }
    padding = { open = " ", close = " " }

    [tabs]
    active = { fg = "${p.bg}", bg = "${p.accent}", bold = true }
    inactive = { fg = "${p.subtext}", bg = "${p.overlay}" }
    sep_inner = { open = "", close = "" }
    sep_outer = { open = "", close = "" }

    [mode]
    normal_main = { fg = "${p.bg}", bg = "${p.accent}", bold = true }
    normal_alt = { fg = "${p.text}", bg = "${p.overlay}" }
    select_main = { fg = "${p.bg}", bg = "${p.secondary}", bold = true }
    select_alt = { fg = "${p.text}", bg = "${p.overlay}" }
    unset_main = { fg = "${p.bg}", bg = "${p.red}", bold = true }
    unset_alt = { fg = "${p.text}", bg = "${p.overlay}" }

    [status]
    overall = { fg = "${p.subtext}" }
    sep_left = { open = "", close = "" }
    sep_right = { open = "", close = "" }
    perm_sep = { fg = "${p.muted}" }
    perm_type = { fg = "${p.accent}" }
    perm_read = { fg = "${p.syn_num}" }
    perm_write = { fg = "${p.red}" }
    perm_exec = { fg = "${p.ok}" }
    progress_label = { fg = "${p.text}", bold = true }
    progress_normal = { fg = "${p.accent}", bg = "${p.overlay}" }
    progress_error = { fg = "${p.red}", bg = "${p.overlay}" }

    [spot]
    border = { fg = "${p.border}" }
    title = { fg = "${p.accent}", bold = true }
    tbl_col = { fg = "${p.syn_fn}" }
    tbl_cell = { fg = "${p.text}", bg = "${p.overlay}", bold = true }

    [input]
    border = { fg = "${p.accent}" }
    title = { fg = "${p.accent}", bold = true }
    value = { fg = "${p.text}" }
    selected = { bg = "${p.overlay}" }

    [pick]
    border = { fg = "${p.accent}" }
    active = { fg = "${p.accent}", bold = true }
    inactive = { fg = "${p.subtext}" }

    [cmp]
    border = { fg = "${p.border}" }
    active = { fg = "${p.text}", bg = "${p.overlay}", bold = true }
    inactive = { fg = "${p.subtext}" }

    [tasks]
    border = { fg = "${p.border}" }
    title = { fg = "${p.accent}", bold = true }
    hovered = { fg = "${p.text}", bg = "${p.overlay}", bold = true }

    [confirm]
    border = { fg = "${p.accent}" }
    title = { fg = "${p.accent}", bold = true }
    body = { fg = "${p.text}" }
    list = { fg = "${p.subtext}" }
    btn_yes = { fg = "${p.bg}", bg = "${p.accent}", bold = true }
    btn_no = { fg = "${p.text}", bg = "${p.overlay}" }

    [which]
    cols = 3
    separator = " 󰁔 "
    separator_style = { fg = "${p.muted}" }
    cand = { fg = "${p.accent}", bold = true }
    rest = { fg = "${p.muted}" }
    desc = { fg = "${p.text}" }

    [notify]
    title_info = { fg = "${p.accent}", bold = true }
    title_warn = { fg = "${p.syn_num}", bold = true }
    title_error = { fg = "${p.red}", bold = true }

    [help]
    on = { fg = "${p.accent}", bold = true }
    run = { fg = "${p.secondary}" }
    desc = { fg = "${p.text}" }
    hovered = { fg = "${p.text}", bg = "${p.overlay}", bold = true }
    footer = { fg = "${p.subtext}", bg = "${p.surface}" }

    [filetype]
    rules = [
      { mime = "image/*", fg = "${p.accent}" },
      { mime = "{audio,video}/*", fg = "${p.secondary}" },
      { mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*}", fg = "${p.syn_num}" },
      { mime = "application/{pdf,doc,rtf}", fg = "${p.syn_type}" },
      { url = "*", is = "orphan", fg = "${p.red}" },
      { url = "*", is = "exec", fg = "${p.ok}" },
      { url = "*/", fg = "${p.syn_fn}", bold = true },
      { url = "*", fg = "${p.text}" },
    ]
  '';

  zedThemeJson = builtins.toJSON {
    "$schema" = "https://zed.dev/schema/themes/v0.2.0.json";
    name = "Desktop";
    author = "Obsidian Frosted";
    themes = [
      {
        name = "Desktop";
        appearance = "dark";
        style = {
          "background.appearance" = "blurred";
          # GPUI paints `background` on both the workspace root and panes, so
          # 0x6f (43.5%) composites to 1 - (1 - 0.435)^2 = 0.681, matching
          # Ghostty's single-layer `background = ${p.surface}` at 0.68 opacity.
          background = "${p.surface}6f";
          "editor.background" = "#00000000";
          "editor.gutter.background" = "#00000000";
          "toolbar.background" = "#00000000";
          "tab.active_background" = "${p.overlay}52";
          "terminal.background" = "#00000000";
          "surface.background" = "#00000000";
          "title_bar.background" = "${p.surface}6f";
          "title_bar.inactive_background" = "${p.surface}6f";
          "editor.subheader.background" = "#00000000";
          "panel.background" = "${p.surface}6f";
          "status_bar.background" = "${p.surface}6f";
          "tab_bar.background" = "#00000000";
          "tab.inactive_background" = "#00000000";
          # Keep floating popups (hover, completions, diagnostics) opaque so
          # editor code underneath does not bleed through.
          "elevated_surface.background" = p.surface;
          "editor.active_line.background" = "${p.overlay}55";
          border = "${p.text}1f";
          "border.variant" = "${p.text}14";
          "border.focused" = "${p.accent}b8";
          "border.selected" = "${p.accent}b8";
          text = p.text;
          "text.muted" = p.subtext;
          "text.placeholder" = p.muted;
          "text.disabled" = p.muted;
          "text.accent" = p.accent;
          icon = p.text;
          "icon.muted" = p.subtext;
          "icon.accent" = p.accent;
          "element.background" = "${p.surface}cc";
          "element.hover" = "${p.overlay}cc";
          "element.active" = p.overlay;
          "element.selected" = p.overlay;
          "ghost_element.background" = "#00000000";
          "ghost_element.hover" = "${p.overlay}88";
          "ghost_element.selected" = p.overlay;
          "editor.foreground" = p.text;
          "editor.line_number" = p.muted;
          "editor.active_line_number" = p.text;
          "terminal.foreground" = p.text;
          "terminal.bright_foreground" = "#ffffff";
          "terminal.dim_foreground" = p.muted;
          "terminal.ansi.black" = p.overlay;
          "terminal.ansi.bright_black" = p.muted;
          "terminal.ansi.red" = p.red;
          "terminal.ansi.bright_red" = p.red;
          "terminal.ansi.green" = p.ok;
          "terminal.ansi.bright_green" = p.syn_str;
          "terminal.ansi.yellow" = p.syn_num;
          "terminal.ansi.bright_yellow" = p.syn_prop;
          "terminal.ansi.blue" = p.syn_fn;
          "terminal.ansi.bright_blue" = p.syn_fn;
          "terminal.ansi.magenta" = p.syn_kw;
          "terminal.ansi.bright_magenta" = p.syn_kw;
          "terminal.ansi.cyan" = p.syn_type;
          "terminal.ansi.bright_cyan" = p.syn_type;
          "terminal.ansi.white" = p.text;
          "terminal.ansi.bright_white" = "#ffffff";
          "search.match_background" = "${p.accent}38";
          "editor.document_highlight.read_background" = "${p.accent}24";
          "editor.document_highlight.write_background" = "${p.accent}38";
          created = p.ok;
          "created.background" = "${p.ok}22";
          "created.border" = "${p.ok}66";
          modified = p.syn_type;
          "modified.background" = "${p.syn_type}22";
          "modified.border" = "${p.syn_type}66";
          deleted = p.red;
          "deleted.background" = "${p.red}22";
          "deleted.border" = "${p.red}66";
          conflict = p.syn_kw;
          "conflict.background" = "${p.syn_kw}24";
          "conflict.border" = "${p.syn_kw}66";
          renamed = p.syn_fn;
          "renamed.background" = "${p.syn_fn}22";
          "renamed.border" = "${p.syn_fn}66";
          ignored = p.muted;
          "ignored.background" = "${p.surface}66";
          "ignored.border" = "${p.muted}44";
          hidden = p.muted;
          "hidden.background" = "${p.surface}66";
          "hidden.border" = "${p.muted}44";
          "version_control.added" = p.ok;
          "version_control.modified" = p.syn_type;
          "version_control.deleted" = p.red;
          "version_control.renamed" = p.syn_fn;
          "version_control.conflict" = p.syn_kw;
          "version_control.ignored" = p.muted;
          # Status backgrounds are used on floating diagnostic/error panes; blend
          # onto opaque p.surface so code underneath does not bleed through.
          error = p.red;
          "error.background" = blendHex p.surface p.red 18;
          "error.border" = "${p.red}88";
          warning = p.syn_num;
          "warning.background" = blendHex p.surface p.syn_num 18;
          "warning.border" = "${p.syn_num}88";
          success = p.ok;
          "success.background" = blendHex p.surface p.ok 16;
          "success.border" = "${p.ok}88";
          info = p.syn_type;
          "info.background" = blendHex p.surface p.syn_type 16;
          "info.border" = "${p.syn_type}88";
          hint = p.subtext;
          "hint.background" = blendHex p.surface p.subtext 14;
          "hint.border" = "${p.muted}66";
          predictive = p.muted;
          "predictive.background" = p.surface;
          unreachable = p.muted;
          "unreachable.background" = p.surface;
          "vim.normal.background" = "${p.accent}28";
          "vim.normal.foreground" = p.accent;
          "vim.helix_normal.background" = "${p.accent}28";
          "vim.helix_normal.foreground" = p.accent;
          "vim.insert.background" = "${p.ok}28";
          "vim.insert.foreground" = p.ok;
          "vim.visual.background" = "${p.syn_type}28";
          "vim.visual.foreground" = p.syn_type;
          "vim.visual_line.background" = "${p.syn_type}28";
          "vim.visual_line.foreground" = p.syn_type;
          "vim.visual_block.background" = "${p.syn_type}28";
          "vim.visual_block.foreground" = p.syn_type;
          "vim.helix_select.background" = "${p.syn_type}28";
          "vim.helix_select.foreground" = p.syn_type;
          "vim.replace.background" = "${p.red}28";
          "vim.replace.foreground" = p.red;
          "vim.yank.background" = "${p.accent}38";
          "vim.helix_jump_label.foreground" = p.accent;
          players = [
            {
              cursor = p.accent;
              background = p.accent;
              selection = "${p.accent}38";
            }
          ];
          syntax = {
            comment = { color = p.muted; font_style = "italic"; };
            "comment.doc" = { color = p.muted; font_style = "italic"; };
            primary.color = p.text;
            embedded.color = p.text;
            variable.color = p.text;
            "variable.parameter".color = p.text;
            namespace.color = p.text;
            "variable.member".color = p.syn_prop;
            property.color = p.syn_prop;
            attribute.color = p.syn_prop;
            operator.color = p.subtext;
            punctuation.color = p.subtext;
            "punctuation.bracket".color = p.subtext;
            "punctuation.delimiter".color = p.subtext;
            "punctuation.list_marker".color = p.subtext;
            "punctuation.markup".color = p.subtext;
            keyword.color = p.syn_kw;
            "keyword.conditional".color = p.syn_kw;
            "keyword.operator".color = p.syn_kw;
            "keyword.import".color = p.syn_kw;
            "keyword.exception".color = p.syn_kw;
            preproc.color = p.syn_kw;
            label.color = p.syn_kw;
            function.color = p.syn_fn;
            "function.call".color = p.syn_fn;
            "function.builtin".color = p.syn_fn;
            "function.method".color = p.syn_fn;
            constructor.color = p.syn_fn;
            title.color = p.syn_fn;
            type.color = p.syn_type;
            "type.builtin".color = p.syn_type;
            tag.color = p.syn_type;
            enum.color = p.syn_type;
            link_text.color = p.syn_type;
            constant.color = p.syn_num;
            "constant.builtin".color = p.syn_num;
            number.color = p.syn_num;
            "number.float".color = p.syn_num;
            boolean.color = p.syn_num;
            "variable.special".color = p.syn_num;
            "variable.parameter.builtin".color = p.syn_num;
            "string.escape".color = p.syn_num;
            "punctuation.special".color = p.syn_num;
            string.color = p.syn_str;
            "string.special".color = p.syn_str;
            "string.special.path".color = p.syn_str;
            "string.special.url".color = p.syn_str;
            "string.regex".color = p.syn_str;
            link_uri.color = p.syn_str;
          };
        };
      }
    ];
  };

  firefoxPaletteCss = ''
    :root {
      color-scheme: dark;
      --desktop-bg: ${p.bg};
      --desktop-background: ${p.bg};
      --desktop-surface: ${p.surface};
      --desktop-overlay: ${p.overlay};
      --desktop-muted: ${p.muted};
      --desktop-subtext: ${p.subtext};
      --desktop-text: ${p.text};
      --desktop-accent: ${p.accent};
      --desktop-secondary: ${p.syn_kw};
      --desktop-tertiary: ${p.syn_type};
      --desktop-ok: ${p.ok};
      --desktop-red: ${p.red};
    }
  '';

  tridactylCss = ''
    :root {
      --tridactyl-font-family: "GeistMono Nerd Font", monospace;
      --tridactyl-font-size: 12.5px;
      --tridactyl-bg: color-mix(in srgb, ${p.surface} 86%, transparent);
      --tridactyl-fg: ${p.text};
      --tridactyl-border-color: color-mix(in srgb, ${p.text} 14%, transparent);
      --tridactyl-status-font-size: 11px;
      --tridactyl-status-bg: color-mix(in srgb, ${p.surface} 84%, transparent);
      --tridactyl-status-fg: ${p.subtext};
      --tridactyl-cmdl-bg: color-mix(in srgb, ${p.surface} 90%, transparent);
      --tridactyl-cmdl-fg: ${p.text};
      --tridactyl-cmplt-bg: color-mix(in srgb, ${p.surface} 86%, transparent);
      --tridactyl-cmplt-fg: ${p.text};
      --tridactyl-cmplt-border-top: 1px solid color-mix(in srgb, ${p.text} 14%, transparent);
      --tridactyl-of-bg: color-mix(in srgb, ${p.overlay} 78%, transparent);
      --tridactyl-of-fg: ${p.text};
      --tridactyl-url-fg: ${p.syn_kw};
      --tridactyl-hintspan-bg: ${p.accent};
      --tridactyl-hintspan-fg: ${p.bg};
      --tridactyl-hint-outline: 1px solid color-mix(in srgb, ${p.accent} 75%, transparent);
      --tridactyl-hint-bg: color-mix(in srgb, ${p.accent} 10%, transparent);
      --tridactyl-hint-active-bg: color-mix(in srgb, ${p.overlay} 82%, transparent);
      --tridactyl-hint-active-fg: ${p.text};
      --tridactyl-hint-active-outline: 1px solid ${p.accent};
    }

    #completions {
      border-radius: 14px 14px 0 0 !important;
      backdrop-filter: blur(20px) !important;
      border-inline: 1px solid color-mix(in srgb, ${p.text} 14%, transparent) !important;
    }

    #completions .sectionHeader {
      background: transparent !important;
      color: ${p.subtext} !important;
      font-size: 11px !important;
      letter-spacing: 0.04em !important;
    }

    #tridactyl-input {
      padding: 9px 14px !important;
      backdrop-filter: blur(20px) !important;
    }

    span.TridactylHint {
      border-radius: 5px !important;
      padding: 1px 5px !important;
      font-weight: 600 !important;
      border: none !important;
      box-shadow: 0 2px 8px rgba(0, 0, 0, 0.55) !important;
    }
  '';

  pearCss = ''
    :root {
      color-scheme: dark;
      --obsidian-bg: ${p.bg};
      --obsidian-surface: ${p.surface};
      --obsidian-overlay: ${p.overlay};
      --obsidian-text: ${p.text};
      --obsidian-subtext: ${p.subtext};
      --obsidian-accent: ${p.accent};
    }
    body, ytmusic-app, #nav-bar-background, ytmusic-player-bar {
      background-color: var(--obsidian-bg) !important;
    }
  '';

  t3codeThemeJson = builtins.toJSON {
    name = p.name;
    appearance = "dark";
    canvas = p.bg;
    accent = p.accent;
    colors = {
      canvas = p.bg;
      chrome = p.bg;
      toolbar = p.bg;
      toolbarForeground = p.text;
      toolbarBorder = blendHex p.bg p.border 65;
      toolbarControl = p.surface;
      toolbarControlForeground = p.text;
      toolbarControlHover = p.overlay;
      surface = p.surface;
      surfaceRaised = blendHex p.surface p.overlay 55;
      surfaceOverlay = p.overlay;
      text = p.text;
      textMuted = p.subtext;
      border = blendHex p.surface p.border 85;
      input = blendHex p.surface p.overlay 50;
      focus = p.accent;
      accent = p.accent;
      accentForeground = p.bg;
      secondary = p.overlay;
      secondaryForeground = p.text;
      muted = p.surface;
      mutedForeground = p.subtext;
      placeholder = p.muted;
      secondaryLabel = p.muted;
      iconMuted = p.muted;
      error = p.red;
      errorForeground = p.red;
      errorSurface = blendHex p.surface p.red 16;
      warning = p.syn_num;
      warningForeground = p.syn_num;
      warningSurface = blendHex p.surface p.syn_num 16;
      update = p.accent;
      updateForeground = p.accentHover;
      updateSurface = blendHex p.surface p.accent 16;
      accentSurface = blendHex p.surface p.accent 14;
      accentSurfaceForeground = p.text;
      messageSurface = blendHex p.bg p.surface 80;
      messageForeground = p.text;
      messageAction = p.accent;
      messageActionForeground = p.bg;
      messageActionHover = p.accentHover;
      codeBackground = p.surface;
      codeForeground = p.text;
      searchMatchBackground = blendHex p.surface p.accent 32;
      searchMatchForeground = p.text;
      searchMatchActiveBackground = p.accent;
      searchMatchActiveForeground = p.bg;
      sidebar = p.bg;
      sidebarForeground = p.text;
      sidebarMutedForeground = p.subtext;
      sidebarControlSurface = p.surface;
      sidebarRowHover = blendHex p.bg p.surface 85;
      sidebarRowActive = p.overlay;
      sidebarRowSelected = blendHex p.surface p.accent 18;
      sidebarBorder = blendHex p.bg p.border 65;
      terminalBackground = p.bg;
      terminalForeground = p.text;
      terminalCursor = p.accent;
      terminalSelection = p.overlay;
      terminalScrollbar = p.border;
      terminalScrollbarHover = p.muted;
    };
  };

  qt5ctColors =
    let
      argb = alpha: hex: "#${alpha}${lib.removePrefix "#" hex}";
      base = [
        (argb "ff" p.text)                       # 0 WindowText
        (argb "ff" p.surface)                    # 1 Button
        (argb "ff" p.overlay)                    # 2 Light
        (argb "ff" (blendHex p.surface p.overlay 50)) # 3 Midlight
        (argb "ff" p.bg)                         # 4 Dark
        (argb "ff" p.overlay)                    # 5 Mid
        (argb "ff" p.text)                       # 6 Text
        (argb "ff" p.bright)                     # 7 BrightText
        (argb "ff" p.text)                       # 8 ButtonText
        (argb "ff" p.bg)                         # 9 Base
        (argb "ff" p.bg)                         # 10 Window
        (argb "ff" p.bg)                         # 11 Shadow
        (argb "ff" p.accent)                     # 12 Highlight
        (argb "ff" p.bg)                         # 13 HighlightedText
        (argb "ff" p.accent)                     # 14 Link
        (argb "ff" p.secondary)                  # 15 LinkVisited
        (argb "ff" p.surface)                    # 16 AlternateBase
        (argb "ff" p.bg)                         # 17 NoRole
        (argb "ff" p.surface)                    # 18 ToolTipBase
        (argb "ff" p.text)                       # 19 ToolTipText
        (argb "99" p.muted)                      # 20 PlaceholderText
      ];
      inactive =
        lib.imap0 (
          i: col:
          if i == 12 then argb "ff" (blendHex p.overlay p.accent 35)
          else if i == 13 then argb "ff" p.text
          else col
        ) base;
      disabled =
        let
          mutedArgb = argb "ff" p.muted;
        in
        lib.imap0 (
          i: col:
          if builtins.elem i [ 0 6 8 13 ] then mutedArgb
          else if i == 12 then argb "ff" p.surface
          else col
        ) base;
    in
    ''
      [ColorScheme]
      active_colors=${lib.concatStringsSep ", " base}
      disabled_colors=${lib.concatStringsSep ", " disabled}
      inactive_colors=${lib.concatStringsSep ", " inactive}
    '';

  vlcQss =
    let
      tokens = {
        "@BACKGROUND@" = p.bg;
        "@SURFACE@" = p.surface;
        "@OVERLAY@" = p.overlay;
        "@BORDER@" = p.border;
        "@MUTED@" = p.muted;
        "@SUBTEXT@" = p.subtext;
        "@TEXT@" = p.text;
        "@ACCENT@" = p.accent;
        "@SECONDARY@" = p.secondary;
        "@RED@" = p.red;
        "@RADIUS@" = "8px";
        "@RADIUS_SM@" = "6px";
        "@RADIUS_PILL@" = "3px";
        "@FONT_UI@" = "Inter";
        "@FONT_MONO@" = "GeistMono Nerd Font";
      };
    in
    builtins.replaceStrings (builtins.attrNames tokens) (builtins.attrValues tokens)
      (builtins.readFile ../theme/vlc.qss.in);

  # Lightweight CLI for switching the build-time theme (GRUB + greeter + desktop + wallpaper).
  obsidianThemeCli = pkgs.writeShellApplication {
    name = "obsidian-theme";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.nh
    ];
    text = ''
      flake_dir=${lib.escapeShellArg flakeDir}
      theme_file="$flake_dir/hosts/obsidian/theme.nix"
      current_theme=${lib.escapeShellArg p.slug}
      valid_themes=(${lib.concatMapStringsSep " " lib.escapeShellArg themes})

      is_valid_theme() {
        local t
        for t in "''${valid_themes[@]}"; do
          [ "$t" = "$1" ] && return 0
        done
        return 1
      }

      case "''${1:-status}" in
        status)
          echo "Active Obsidian theme: $current_theme"
          echo "Available themes: ''${valid_themes[*]}"
          ;;
        *)
          if is_valid_theme "$1"; then
            cat > "$theme_file" <<EOF
      # Active build-time theme for Obsidian (crimson, glacier, violet, emerald, sakura, mono).
      # Switch with \`obsidian-theme <name>\` or edit directly and rebuild.
      {
        obsidian.theme = "$1";
      }
      EOF
            echo "Switching Obsidian to '$1' (GRUB, greeter, desktop, and wallpaper)…"
            exec nh os switch --hostname obsidian "$flake_dir"
          else
            echo "Usage: obsidian-theme [status|${lib.concatStringsSep "|" themes}]" >&2
            exit 2
          fi
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    obsidianThemeCli
    userPkgs.awww
  ];

  home.file = {
    "${config.programs.firefox.configPath}/default/chrome/desktop-palette.css".source =
      lib.mkForce (pkgs.writeText "obsidian-firefox-palette.css" firefoxPaletteCss);
    "${config.programs.firefox.configPath}/default/chrome/wallpaper.png".source =
      lib.mkForce p.wallpaper;
  };

  # T3 Code refuses symlinks in ~/.t3/userdata/themes/, so write atomically as a regular file.
  home.activation.t3codeTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    t3_themes_dir="$HOME/.t3/userdata/themes"
    run ${pkgs.coreutils}/bin/mkdir -p "$t3_themes_dir"
    run ${pkgs.coreutils}/bin/install -m 644 \
      ${pkgs.writeText "obsidian-${p.slug}-t3code.json" t3codeThemeJson} \
      "$t3_themes_dir/.desktop.json.tmp"
    run ${pkgs.coreutils}/bin/mv -f "$t3_themes_dir/.desktop.json.tmp" "$t3_themes_dir/desktop.json"
    run ${userPkgs.t3code}/bin/t3 theme set desktop >/dev/null 2>&1 || true
  '';

  # GTK 3 & 4 dark OLED styling with Obsidian frosted-glass Thunar chrome.
  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme.override { color = papirusFolderColor; };
    };
    font = {
      name = "Inter";
      size = 10;
    };
    gtk3 = {
      extraConfig.gtk-application-prefer-dark-theme = true;
      extraCss = gtkCss + "\n" + thunarCss;
    };
    gtk4 = {
      extraConfig.gtk-application-prefer-dark-theme = true;
      extraCss = gtkCss;
    };
  };
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    gtk-theme = "adw-gtk3-dark";
    icon-theme = "Papirus-Dark";
    font-name = "Inter 10";
    monospace-font-name = "GeistMono Nerd Font 10";
  };

  # Mako notifications.
  services.mako = {
    enable = true;
    settings = {
      font = "Inter 11";
      background-color = "${p.bg}cc";
      text-color = p.text;
      border-color = "${p.accent}88";
      border-size = 1;
      border-radius = 12;
      padding = "14";
      margin = "14";
      default-timeout = 4000;
      ignore-timeout = true;
      "urgency=critical" = {
        border-color = p.red;
        default-timeout = 8000;
        ignore-timeout = true;
      };
    };
  };

  # Walker launcher styling.
  services.walker.theme = {
    name = "desktop";
    style = walkerCss;
  };

  # Ghostty terminal (build-time OLED palette).
  xdg.configFile."ghostty/config".text = ''
    background = ${p.surface}
    foreground = ${p.text}
    cursor-color = ${p.accent}
    cursor-text = ${p.bg}
    selection-background = ${p.overlay}
    selection-foreground = ${p.text}

    palette = 0=${p.overlay}
    palette = 1=${p.red}
    palette = 2=${p.ok}
    palette = 3=${p.syn_num}
    palette = 4=${p.syn_fn}
    palette = 5=${p.syn_kw}
    palette = 6=${p.syn_type}
    palette = 7=${p.text}
    palette = 8=${p.muted}
    palette = 9=${p.red}
    palette = 10=${p.syn_str}
    palette = 11=${p.syn_prop}
    palette = 12=${p.syn_fn}
    palette = 13=${p.syn_kw}
    palette = 14=${p.syn_type}
    palette = 15=#ffffff

    font-family = CommitMono Nerd Font
    font-size = 11.5
    # CommitMono's native line height is 1.10; +30% gives ~1.43x to match Zed's 1.45 line height.
    adjust-cell-height = 30%
    # Unhinted CFF outlines + linear blending on HiDPI OLED match Zed/GPUI's crisp rendering
    # (Ghostty's `font-thicken` is macOS-only and a no-op on Linux).
    freetype-load-flags = no-hinting
    alpha-blending = linear

    background-opacity = 0.68
    unfocused-split-opacity = 0.88
    window-decoration = false
    window-padding-x = 20
    window-padding-y = 16
    window-padding-balance = true
    resize-overlay = never
    confirm-close-surface = false

    cursor-style = bar
    cursor-style-blink = true
    mouse-hide-while-typing = true
    shell-integration = fish
    gtk-single-instance = false
  '';

  # Editors, Tridactyl, Pear, and Fastfetch — all pure Nix store files.
  xdg.configFile = {
    "helix/themes/desktop.toml".source = lib.mkForce (pkgs.writeText "obsidian-helix.toml" helixToml);
    "yazi/theme.toml".source = lib.mkForce (pkgs.writeText "obsidian-yazi.toml" yaziThemeToml);
    "zed/themes/desktop.json".source = lib.mkForce (pkgs.writeText "obsidian-zed.json" zedThemeJson);
    "tridactyl/themes/desktop/desktop.css".source =
      lib.mkForce (pkgs.writeText "obsidian-tridactyl.css" tridactylCss);
    "tridactyl/themes/desktop.css".source =
      lib.mkForce (pkgs.writeText "obsidian-tridactyl.css" tridactylCss);
    "obsidian/pear.css".text = pearCss;
    "fastfetch/config.jsonc".text = builtins.toJSON {
      logo.type = "none";
      display = {
        separator = "  ";
        color = {
          keys = p.accent;
          title = p.text;
        };
      };
      modules = [
        "title"
        "break"
        "os"
        "kernel"
        "wm"
        "terminal"
        "shell"
        "cpu"
        "gpu"
        "memory"
        "uptime"
        "break"
        "colors"
      ];
    };
  };

  pearDesktop.themeFile = "${config.xdg.configHome}/obsidian/pear.css";

  programs.yazi.initLua = lib.mkForce ''
    require("full-border"):setup { type = ui.Border.ROUNDED }
  '';

  vlcRice = {
    font = "Inter";
    monoFont = "GeistMono Nerd Font";
    colorsFile = "${pkgs.writeText "obsidian-${p.slug}-qt5ct-colors.conf" qt5ctColors}";
    qssFile = "${pkgs.writeText "obsidian-${p.slug}-vlc.qss" vlcQss}";
  };

  # Point desktop-hardware sync at the immutable build-time theme JSON.
  home.sessionVariables.DESKTOP_THEME_JSON = "${themeJson}";
  xdg.configFile."uwsm/env".text = ''
    export XCURSOR_THEME=Adwaita
    export XCURSOR_SIZE=24
    export DESKTOP_THEME_JSON="${themeJson}"
  '';

  # Smooth animated Wayland wallpaper daemon (awww).
  systemd.user.services.awww-daemon = {
    Unit = {
      Description = "Animated Wayland wallpaper daemon (awww)";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      ConditionEnvironment = [
        "WAYLAND_DISPLAY"
        "XDG_CURRENT_DESKTOP=Hyprland"
      ];
    };
    Service = {
      ExecStart = "${userPkgs.awww}/bin/awww-daemon";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Apply wallpaper and keyboard RGB sync when entering Hyprland.
  systemd.user.services.obsidian-session-init = {
    Unit = {
      Description = "Apply Obsidian wallpaper and keyboard RGB";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "awww-daemon.service"
      ];
      Requires = [ "awww-daemon.service" ];
      ConditionEnvironment = [
        "WAYLAND_DISPLAY"
        "XDG_CURRENT_DESKTOP=Hyprland"
      ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "obsidian-session-init" ''
        for _ in 1 2 3 4 5 6 7 8 9 10; do
          ${userPkgs.awww}/bin/awww query >/dev/null 2>&1 && break
          ${pkgs.coreutils}/bin/sleep 0.15
        done
        ${userPkgs.awww}/bin/awww img ${lib.escapeShellArg "${p.wallpaper}"} \
          --transition-type grow \
          --transition-pos top \
          --transition-duration 0.85 \
          --transition-fps 120 >/dev/null || true
        DESKTOP_THEME_JSON=${lib.escapeShellArg "${themeJson}"} desktop-hardware sync || true
      '';
      RemainAfterExit = true;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
