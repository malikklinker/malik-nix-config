"""Tinty frontend and application reload adapter for the desktop's shared palette."""

import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile


def atomic_write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as file:
        temporary = Path(file.name)
        file.write(content)
    temporary.replace(path)


def run(command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=8)
    except (OSError, subprocess.TimeoutExpired) as error:
        print(f"Theme reload: {command[0]}: {error}", file=sys.stderr)
        return None


def reload_apps(theme, assets):
    if os.environ.get("DESKTOP_THEME_NO_RELOAD") == "1":
        return
    # Helix reloads configuration and its selected theme on SIGUSR1.
    run(["pkill", "-USR1", "-u", str(os.getuid()), "-x", r"(hx|\.hx-wrapped)"])
    # Hardware sync is optional: an unavailable ASUS daemon must not prevent
    # the rest of the desktop from changing palette.
    result = run(["desktop-hardware", "sync"])
    if result is not None and result.returncode:
        print(result.stderr.strip(), file=sys.stderr)
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        run(["hyprctl", "reload", "config-only"])
        wallpaper = assets / "wallpapers" / f"{theme['slug']}.png"
        if wallpaper.exists():
            run(["hyprctl", "hyprpaper", "wallpaper", f",{wallpaper},cover"])
    run(["makoctl", "reload"])
    run(["systemctl", "--user", "try-restart", "walker.service"])
    preference = "prefer-dark" if theme["variant"] == "dark" else "prefer-light"
    run(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", preference])
    gtk_theme = "Adwaita-dark" if theme["variant"] == "dark" else "Adwaita"
    run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", gtk_theme])
    for proc_name, sig in [("kitty", signal.SIGUSR1), ("ghostty", signal.SIGUSR2)]:
        processes = run(["pgrep", "-u", str(os.getuid()), "-x", proc_name])
        if processes and processes.returncode == 0:
            for pid in processes.stdout.split():
                try:
                    os.kill(int(pid), sig)
                except ProcessLookupError:
                    pass
    if shutil.which("t3"):
        run(["t3", "theme", "set", "desktop"])


def blend_hex(base, tint, alpha):
    """Blend two #rrggbb colors into an opaque #rrggbb surface color."""
    br, bg, bb = int(base[1:3], 16), int(base[3:5], 16), int(base[5:7], 16)
    tr, tg, tb = int(tint[1:3], 16), int(tint[3:5], 16), int(tint[5:7], 16)
    r = round(br * (1 - alpha) + tr * alpha)
    g = round(bg * (1 - alpha) + tg * alpha)
    b = round(bb * (1 - alpha) + tb * alpha)
    return f"#{r:02x}{g:02x}{b:02x}"


def zed_theme(theme):
    """A flat editor theme using the same semantic colors as the desktop."""
    c, p = theme["colors"], theme["palette"]
    style = {"background.appearance": "blurred"}
    # GPUI layers inner surfaces on top of `background`; keep the tint on
    # `background` alone so alpha doesn't stack to near-opaque.
    style["background"] = c["background"] + "c7"
    for key in [
        "editor.background",
        "editor.gutter.background",
        "toolbar.background",
        "tab.active_background",
        "terminal.background",
        "surface.background",
        "title_bar.background",
        "title_bar.inactive_background",
        "editor.subheader.background",
    ]:
        style[key] = "#00000000"
    for key in [
        "panel.background",
        "status_bar.background",
        "tab_bar.background",
        "tab.inactive_background",
    ]:
        style[key] = c["surface"] + "33"
    # Keep floating popups (hover, signature help, completions) opaque so
    # editor code underneath does not bleed through.
    style["elevated_surface.background"] = c["surface"]
    style["editor.active_line.background"] = c["surface"] + "55"
    for role, keys in {
        "overlay": [
            "border",
            "border.variant",
            "element.hover",
            "element.selected",
            "ghost_element.hover",
            "ghost_element.selected",
            "editor.highlighted_line.background",
        ],
        "text": [
            "text",
            "icon",
            "editor.foreground",
            "editor.active_line_number",
            "terminal.foreground",
        ],
        "subtext": ["text.muted", "icon.muted"],
        "muted": [
            "text.placeholder",
            "text.disabled",
            "icon.disabled",
            "editor.line_number",
            "editor.invisible",
            "editor.wrap_guide",
        ],
        "accent": ["border.focused", "text.accent", "icon.accent", "border.selected"],
        "red": ["error"],
        "yellow": ["warning"],
        "green": ["success"],
        "blue": ["info"],
    }.items():
        style.update({key: c[role] for key in keys})
    # Zed's fallback status colors are saturated ANSI colors, not colors from
    # the active theme. Define every status, including Git's separate tokens.
    for role, statuses in {
        "red": ["deleted", "error"],
        "yellow": ["conflict", "modified", "warning"],
        "green": ["created", "success"],
        "accent": ["info", "renamed"],
        "subtext": ["hint", "unreachable"],
        "muted": ["hidden", "ignored", "predictive"],
    }.items():
        for status in statuses:
            style[status] = c[role]
            # Status backgrounds are used on floating diagnostic popups; blend
            # into an opaque surface so code underneath does not bleed through.
            style[f"{status}.background"] = blend_hex(c["surface"], c[role], 0.14)
            style[f"{status}.border"] = c[role] + "50"
    style.update(
        {
            "version_control.added": c["green"],
            "version_control.modified": c["yellow"],
            "version_control.deleted": c["red"],
            "version_control.word_added": c["green"] + "30",
            "version_control.word_deleted": c["red"] + "30",
            "version_control.conflict_marker.ours": c["green"] + "20",
            "version_control.conflict_marker.theirs": c["blue"] + "20",
            "border.disabled": c["surface"],
            "border.transparent": "#00000000",
            "element.background": c["surface"],
            "element.active": c["overlay"],
            "element.disabled": c["surface"],
            "ghost_element.background": "#00000000",
            "ghost_element.active": c["overlay"],
            "ghost_element.disabled": "#00000000",
            "icon.placeholder": c["muted"],
            "drop_target.background": c["accent"] + "30",
            "panel.focused_border": c["overlay"],
            "pane.focused_border": c["overlay"],
            "scrollbar.thumb.background": c["muted"] + "60",
            "scrollbar.thumb.hover_background": c["muted"] + "90",
            "scrollbar.thumb.border": "#00000000",
            "scrollbar.track.background": "#00000000",
            "scrollbar.track.border": "#00000000",
            "editor.hover_line_number": c["subtext"],
            "editor.indent_guide": "#00000000",
            "editor.indent_guide_active": c["muted"],
            "editor.active_wrap_guide": c["overlay"],
            "editor.document_highlight.read_background": c["accent"] + "20",
            "editor.document_highlight.write_background": c["secondary"] + "25",
            "editor.document_highlight.bracket_background": c["accent"] + "25",
            "search.active_match_background": c["secondary"] + "40",
            "link_text.hover": c["accent"],
            "terminal.bright_foreground": p["base07"],
            "terminal.dim_foreground": c["muted"],
            "vim.normal.background": c["accent"] + "28",
            "vim.normal.foreground": c["accent"],
            "vim.helix_normal.background": c["accent"] + "28",
            "vim.helix_normal.foreground": c["accent"],
            "vim.insert.background": c["green"] + "28",
            "vim.insert.foreground": c["green"],
            "vim.visual.background": c["secondary"] + "28",
            "vim.visual.foreground": c["secondary"],
            "vim.visual_line.background": c["secondary"] + "28",
            "vim.visual_line.foreground": c["secondary"],
            "vim.visual_block.background": c["secondary"] + "28",
            "vim.visual_block.foreground": c["secondary"],
            "vim.helix_select.background": c["secondary"] + "28",
            "vim.helix_select.foreground": c["secondary"],
            "vim.replace.background": c["red"] + "28",
            "vim.replace.foreground": c["red"],
            "vim.yank.background": c["accent"] + "40",
            "vim.helix_jump_label.foreground": c["accent"],
            "accents": [
                c[key]
                for key in ["accent", "secondary", "cyan", "green", "yellow", "red"]
            ],
        }
    )
    style["search.match_background"] = c["accent"] + "40"
    style["players"] = [
        {
            "cursor": c["accent"],
            "background": c["accent"],
            "selection": c["accent"] + "40",
        }
    ]
    for name, base in {
        "black": "base00",
        "red": "base08",
        "green": "base0B",
        "yellow": "base0A",
        "blue": "base0D",
        "magenta": "base0E",
        "cyan": "base0C",
        "white": "base05",
    }.items():
        style[f"terminal.ansi.{name}"] = p[base]
        style[f"terminal.ansi.bright_{name}"] = p["base03" if name == "black" else base]
        style[f"terminal.ansi.dim_{name}"] = p[base]
    style["terminal.ansi.bright_white"] = p["base07"]
    syntax = {}
    for base, captures in {
        "base03": ["comment", "comment.doc"],
        "base05": [
            "variable",
            "property",
            "punctuation",
            "punctuation.bracket",
            "punctuation.delimiter",
        ],
        "base08": ["tag", "variable.special"],
        "base09": ["number", "boolean", "constant"],
        "base0A": ["type", "constructor"],
        "base0B": ["string", "string.special"],
        "base0C": ["operator", "string.escape"],
        "base0D": ["function", "function.method"],
        "base0E": ["keyword", "attribute"],
    }.items():
        syntax.update({capture: {"color": p[base]} for capture in captures})
    syntax["comment"]["font_style"] = "italic"
    # Match desktop-syntax.lua, including its restrained Midnight Blue roles.
    roles = {
        "text": c["text"],
        "punctuation": c["subtext"],
        "keyword": p["base0E"],
        "function": p["base0D"],
        "type": p["base0A"],
        "constant": p["base09"],
        "string": p["base0B"],
        "special": p["base0C"],
    }
    if theme["slug"] in ("midnight-blue", "void-amethyst"):
        roles.update(
            keyword=c["accent"],
            function=c["accent"],
            type=c["secondary"],
            constant=c["secondary"],
            string=c["cyan"],
            special=c["secondary"],
        )
    for role, captures in {
        "text": [
            "primary",
            "embedded",
            "variable",
            "variable.parameter",
            "variable.member",
            "property",
            "namespace",
        ],
        "punctuation": [
            "operator",
            "punctuation",
            "punctuation.bracket",
            "punctuation.delimiter",
            "punctuation.list_marker",
            "punctuation.markup",
        ],
        "keyword": [
            "keyword",
            "keyword.conditional",
            "keyword.operator",
            "keyword.import",
            "keyword.exception",
            "preproc",
            "label",
        ],
        "function": [
            "function",
            "function.call",
            "function.builtin",
            "function.method",
            "constructor",
            "title",
        ],
        "type": ["type", "type.builtin", "attribute", "tag", "enum"],
        "constant": [
            "constant",
            "constant.builtin",
            "number",
            "number.float",
            "boolean",
            "variable.special",
            "variable.parameter.builtin",
        ],
        "string": [
            "string",
            "string.special",
            "string.special.path",
            "string.special.url",
            "string.regex",
            "link_uri",
        ],
        "special": ["string.escape", "punctuation.special", "link_text", "emphasis"],
    }.items():
        syntax.update({capture: {"color": roles[role]} for capture in captures})
    syntax["hint"] = {"color": c["subtext"]}
    syntax["predictive"] = {"color": c["muted"], "font_style": "italic"}
    syntax["emphasis.strong"] = {"color": c["text"], "font_weight": 700}
    style["syntax"] = syntax
    return {
        "$schema": "https://zed.dev/schema/themes/v0.2.0.json",
        "name": "Desktop",
        "author": "Malik",
        "themes": [{"name": "Desktop", "appearance": theme["variant"], "style": style}],
    }


def helix_theme(theme):
    """Flat UI and restrained syntax matching the shared desktop palette."""
    c, p = theme["colors"], theme["palette"]
    roles = {
        "keyword": p["base0E"], "function": p["base0D"],
        "type": p["base0A"], "constant": p["base09"], "string": p["base0B"],
    }
    if theme["slug"] in ("midnight-blue", "void-amethyst"):
        roles.update(keyword=c["accent"], function=c["accent"],
                     type=c["secondary"], constant=c["secondary"], string=c["cyan"])
    styles = {key: {"fg": value} for key, value in roles.items()}
    styles.update({
        "attribute": {"fg": c["secondary"]},
        "constructor": {"fg": roles["type"]},
        "namespace": {"fg": roles["type"]},
        "variable": {"fg": c["text"]},
        "label": {"fg": c["accent"]},
        "operator": {"fg": c["subtext"]},
        "punctuation": {"fg": c["subtext"]},
        "string.special": {"fg": c["cyan"]},
        "constant.character.escape": {"fg": c["cyan"]},
        "comment": {"fg": c["muted"], "modifiers": ["italic"]},
        "ui.background": {"bg": c["background"]},
        "ui.text": {"fg": c["text"]},
        "ui.text.focus": {"fg": c["accent"], "modifiers": ["bold"]},
        "ui.text.inactive": {"fg": c["muted"]},
        "ui.linenr": {"fg": c["muted"]},
        "ui.linenr.selected": {"fg": c["accent"]},
        "ui.gutter": {"bg": c["background"]},
        "ui.selection": {"bg": blend_hex(c["overlay"], c["accent"], 0.14)},
        "ui.selection.primary": {"bg": blend_hex(c["overlay"], c["accent"], 0.28)},
        "ui.highlight": {"bg": c["overlay"]},
        "ui.cursor": {"fg": c["background"], "bg": c["accent"]},
        "ui.cursor.select": {"fg": c["background"], "bg": c["secondary"]},
        "ui.cursor.insert": {"fg": c["background"], "bg": c["green"]},
        "ui.cursor.match": {"fg": c["background"], "bg": c["secondary"], "modifiers": ["bold"]},
        "ui.statusline": {"fg": c["text"], "bg": c["surface"]},
        "ui.statusline.inactive": {"fg": c["muted"], "bg": c["background"]},
        "ui.statusline.normal": {"fg": c["background"], "bg": c["accent"], "modifiers": ["bold"]},
        "ui.statusline.insert": {"fg": c["background"], "bg": c["green"], "modifiers": ["bold"]},
        "ui.statusline.select": {"fg": c["background"], "bg": c["secondary"], "modifiers": ["bold"]},
        "ui.popup": {"fg": c["text"], "bg": c["surface"]},
        "ui.help": {"fg": c["text"], "bg": c["surface"]},
        "ui.menu": {"fg": c["text"], "bg": c["surface"]},
        "ui.menu.selected": {"fg": c["accent"], "bg": c["overlay"]},
        "ui.menu.scroll": {"fg": c["muted"], "bg": c["surface"]},
        "ui.window": {"fg": c["overlay"]},
        "ui.virtual": {"fg": c["muted"]},
        "ui.virtual.indent-guide": {"fg": c["overlay"]},
        "ui.virtual.jump-label": {"fg": c["background"], "bg": c["secondary"], "modifiers": ["bold"]},
        "markup.heading": {"fg": c["accent"], "modifiers": ["bold"]},
        "markup.bold": {"modifiers": ["bold"]},
        "markup.italic": {"modifiers": ["italic"]},
        "markup.link.url": {"fg": c["cyan"], "modifiers": ["underlined"]},
        "markup.raw": {"fg": roles["string"]},
        "diff.plus": {"fg": c["green"]},
        "diff.delta": {"fg": c["yellow"]},
        "diff.minus": {"fg": c["red"]},
    })
    for severity, role in {"error": "red", "warning": "yellow", "info": "blue", "hint": "muted"}.items():
        styles[severity] = {"fg": c[role]}
        styles[f"diagnostic.{severity}"] = {"underline": {"color": c[role], "style": "curl"}}
    # JSON strings and inline objects are also valid TOML values here.
    def value(item):
        if isinstance(item, dict):
            return "{ " + ", ".join(f"{key} = {value(val)}" for key, val in item.items()) + " }"
        return json.dumps(item)
    return "\n".join(f'{json.dumps(key)} = {value(style)}' for key, style in styles.items()) + "\n"


def yazi_theme(theme, style="default"):
    """Transparent Yazi theme matching the shared desktop palette."""
    c = theme["colors"]
    bg, surf, over = c["background"], c["surface"], c["overlay"]
    muted, sub, text = c["muted"], c["subtext"], c["text"]
    accent, sec = c["accent"], c["secondary"]
    red, yellow, green, blue, cyan = c["red"], c["yellow"], c["green"], c["blue"], c["cyan"]
    sep = '{ open = "", close = "" }' if style == "obsidian" else '{ open = "", close = "" }'
    return f"""[mgr]
cwd = {{ fg = "{accent}", bold = true }}
find_keyword = {{ fg = "{bg}", bg = "{accent}", bold = true }}
find_position = {{ fg = "{sec}", italic = true }}
symlink_target = {{ fg = "{muted}", italic = true }}
border_symbol = "│"
border_style = {{ fg = "{over}" }}
marker_copied = {{ fg = "{green}", bg = "{green}" }}
marker_cut = {{ fg = "{red}", bg = "{red}" }}
marker_marked = {{ fg = "{sec}", bg = "{sec}" }}
marker_selected = {{ fg = "{accent}", bg = "{accent}" }}
count_copied = {{ fg = "{bg}", bg = "{green}", bold = true }}
count_cut = {{ fg = "{bg}", bg = "{red}", bold = true }}
count_selected = {{ fg = "{bg}", bg = "{accent}", bold = true }}

[indicator]
parent = {{ fg = "{sub}", bg = "{surf}" }}
current = {{ fg = "{text}", bg = "{over}", bold = true }}
preview = {{ fg = "{text}", bg = "{over}" }}
padding = {{ open = " ", close = " " }}

[tabs]
active = {{ fg = "{bg}", bg = "{accent}", bold = true }}
inactive = {{ fg = "{sub}", bg = "{over}" }}
sep_inner = {{ open = "", close = "" }}
sep_outer = {sep}

[mode]
normal_main = {{ fg = "{bg}", bg = "{accent}", bold = true }}
normal_alt = {{ fg = "{text}", bg = "{over}" }}
select_main = {{ fg = "{bg}", bg = "{sec}", bold = true }}
select_alt = {{ fg = "{text}", bg = "{over}" }}
unset_main = {{ fg = "{bg}", bg = "{red}", bold = true }}
unset_alt = {{ fg = "{text}", bg = "{over}" }}

[status]
overall = {{ fg = "{sub}" }}
sep_left = {sep}
sep_right = {sep}
perm_sep = {{ fg = "{muted}" }}
perm_type = {{ fg = "{accent}" }}
perm_read = {{ fg = "{yellow}" }}
perm_write = {{ fg = "{red}" }}
perm_exec = {{ fg = "{green}" }}
progress_label = {{ fg = "{text}", bold = true }}
progress_normal = {{ fg = "{accent}", bg = "{over}" }}
progress_error = {{ fg = "{red}", bg = "{over}" }}

[spot]
border = {{ fg = "{over}" }}
title = {{ fg = "{accent}", bold = true }}
tbl_col = {{ fg = "{blue}" }}
tbl_cell = {{ fg = "{text}", bg = "{over}", bold = true }}

[input]
border = {{ fg = "{accent}" }}
title = {{ fg = "{accent}", bold = true }}
value = {{ fg = "{text}" }}
selected = {{ bg = "{over}" }}

[pick]
border = {{ fg = "{accent}" }}
active = {{ fg = "{accent}", bold = true }}
inactive = {{ fg = "{sub}" }}

[cmp]
border = {{ fg = "{over}" }}
active = {{ fg = "{text}", bg = "{over}", bold = true }}
inactive = {{ fg = "{sub}" }}

[tasks]
border = {{ fg = "{over}" }}
title = {{ fg = "{accent}", bold = true }}
hovered = {{ fg = "{text}", bg = "{over}", bold = true }}

[confirm]
border = {{ fg = "{accent}" }}
title = {{ fg = "{accent}", bold = true }}
body = {{ fg = "{text}" }}
list = {{ fg = "{sub}" }}
btn_yes = {{ fg = "{bg}", bg = "{accent}", bold = true }}
btn_no = {{ fg = "{text}", bg = "{over}" }}

[which]
cols = 3
separator = " 󰁔 "
separator_style = {{ fg = "{muted}" }}
cand = {{ fg = "{accent}", bold = true }}
rest = {{ fg = "{muted}" }}
desc = {{ fg = "{text}" }}

[notify]
title_info = {{ fg = "{accent}", bold = true }}
title_warn = {{ fg = "{yellow}", bold = true }}
title_error = {{ fg = "{red}", bold = true }}

[help]
on = {{ fg = "{accent}", bold = true }}
run = {{ fg = "{sec}" }}
desc = {{ fg = "{text}" }}
hovered = {{ fg = "{text}", bg = "{over}", bold = true }}
footer = {{ fg = "{sub}", bg = "{surf}" }}

[filetype]
rules = [
  {{ mime = "image/*", fg = "{accent}" }},
  {{ mime = "{{audio,video}}/*", fg = "{sec}" }},
  {{ mime = "application/{{zip,rar,7z*,tar,gzip,xz,zstd,bzip*}}", fg = "{yellow}" }},
  {{ mime = "application/{{pdf,doc,rtf}}", fg = "{cyan}" }},
  {{ url = "*", is = "orphan", fg = "{red}" }},
  {{ url = "*", is = "exec", fg = "{green}" }},
  {{ url = "*/", fg = "{blue}", bold = true }},
  {{ url = "*", fg = "{text}" }},
]
"""


def t3code_theme(theme):
    """T3 Code environment theme matching the shared desktop palette."""
    c = theme["colors"]
    bg, surf, over = c["background"], c["surface"], c["overlay"]
    text, sub, muted = c["text"], c["subtext"], c["muted"]
    accent, sec = c["accent"], c["secondary"]
    red, yellow = c["red"], c["yellow"]
    return {
        "name": f"Desktop ({theme['name']})",
        "appearance": theme["variant"],
        "canvas": bg,
        "accent": accent,
        "colors": {
            "canvas": bg,
            "chrome": bg,
            "toolbar": bg,
            "toolbarForeground": text,
            "toolbarBorder": blend_hex(bg, over, 0.7),
            "toolbarControl": surf,
            "toolbarControlForeground": text,
            "toolbarControlHover": over,
            "surface": surf,
            "surfaceRaised": blend_hex(surf, over, 0.55),
            "surfaceOverlay": over,
            "text": text,
            "textMuted": sub,
            "border": over,
            "input": blend_hex(surf, over, 0.5),
            "focus": accent,
            "accent": accent,
            "accentForeground": bg,
            "secondary": over,
            "secondaryForeground": text,
            "muted": surf,
            "mutedForeground": sub,
            "placeholder": muted,
            "secondaryLabel": muted,
            "iconMuted": muted,
            "error": red,
            "errorForeground": red,
            "errorSurface": blend_hex(surf, red, 0.16),
            "warning": yellow,
            "warningForeground": yellow,
            "warningSurface": blend_hex(surf, yellow, 0.16),
            "update": accent,
            "updateForeground": sec,
            "updateSurface": blend_hex(surf, accent, 0.16),
            "accentSurface": blend_hex(surf, accent, 0.14),
            "accentSurfaceForeground": text,
            "messageSurface": blend_hex(bg, surf, 0.8),
            "messageForeground": text,
            "messageAction": accent,
            "messageActionForeground": bg,
            "messageActionHover": sec,
            "codeBackground": surf,
            "codeForeground": text,
            "searchMatchBackground": blend_hex(surf, accent, 0.32),
            "searchMatchForeground": text,
            "searchMatchActiveBackground": accent,
            "searchMatchActiveForeground": bg,
            "sidebar": bg,
            "sidebarForeground": text,
            "sidebarMutedForeground": sub,
            "sidebarControlSurface": surf,
            "sidebarRowHover": blend_hex(bg, surf, 0.85),
            "sidebarRowActive": over,
            "sidebarRowSelected": blend_hex(surf, accent, 0.18),
            "sidebarBorder": blend_hex(bg, over, 0.7),
            "terminalBackground": bg,
            "terminalForeground": text,
            "terminalCursor": accent,
            "terminalSelection": over,
            "terminalScrollbar": over,
            "terminalScrollbarHover": muted,
        },
    }


def fastfetch_config(theme, assets, style="default"):
    """Per-theme Fastfetch config using the theme's ASCII art and ANSI roles."""
    if style == "obsidian":
        return {
            "logo": {"type": "none"},
            "display": {
                "separator": "  ",
                "color": {
                    "keys": "magenta",
                    "title": "white",
                },
            },
            "modules": [
                "title",
                "break",
                "os",
                "kernel",
                "wm",
                "terminal",
                "shell",
                "cpu",
                "gpu",
                "memory",
                "uptime",
                "break",
                "colors",
            ],
        }
    is_amethyst = theme["slug"] == "void-amethyst"
    logo_file = "amethyst-peaks.txt" if is_amethyst else "starry-sky.txt"
    return {
        "logo": {
            "type": "data",
            "source": (assets / "fastfetch" / logo_file).read_text(),
            "color": {
                "1": "blue",
                "2": "magenta",
                "3": "white",
            },
            "padding": {"right": 2},
        },
        "display": {
            "separator": " 󰁔 ",
            "color": {
                "keys": "blue",
                **({"title": "magenta"} if is_amethyst else {}),
            },
        },
        "modules": [
            "title",
            "separator",
            "os",
            "host",
            "kernel",
            "uptime",
            "packages",
            "shell",
            "de",
            "wm",
            "terminal",
            "break",
            "cpu",
            "gpu",
            "memory",
            "disk",
            "break",
            "colors",
        ],
    }


def qt5ct_palette(theme):
    """Build a 21-role QPalette [ColorScheme] for qt5ct."""
    c, p = theme["colors"], theme["palette"]

    def argb(hex_color, alpha="ff"):
        return f"#{alpha}{hex_color[1:]}"

    base = [
        argb(c["text"]),                                    # 0 WindowText
        argb(c["surface"]),                                 # 1 Button
        argb(c["overlay"]),                                 # 2 Light
        argb(blend_hex(c["surface"], c["overlay"], 0.5)),   # 3 Midlight
        argb(c["background"]),                              # 4 Dark
        argb(c["overlay"]),                                 # 5 Mid
        argb(c["text"]),                                    # 6 Text
        argb(p["base07"]),                                  # 7 BrightText
        argb(c["text"]),                                    # 8 ButtonText
        argb(c["background"]),                              # 9 Base
        argb(c["background"]),                              # 10 Window
        argb(c["background"]),                              # 11 Shadow
        argb(c["accent"]),                                  # 12 Highlight
        argb(c["background"]),                              # 13 HighlightedText
        argb(c["accent"]),                                  # 14 Link
        argb(c["secondary"]),                               # 15 LinkVisited
        argb(c["surface"]),                                 # 16 AlternateBase
        argb(c["background"]),                              # 17 NoRole
        argb(c["surface"]),                                 # 18 ToolTipBase
        argb(c["text"]),                                    # 19 ToolTipText
        argb(c["muted"], "99"),                             # 20 PlaceholderText
    ]
    inactive = list(base)
    inactive[12] = argb(blend_hex(c["overlay"], c["accent"], 0.35))
    inactive[13] = argb(c["text"])
    disabled = list(base)
    muted_argb = argb(c["muted"])
    disabled[0] = muted_argb
    disabled[6] = muted_argb
    disabled[8] = muted_argb
    disabled[12] = argb(c["surface"])
    disabled[13] = muted_argb
    return (
        "[ColorScheme]\n"
        f"active_colors={', '.join(base)}\n"
        f"disabled_colors={', '.join(disabled)}\n"
        f"inactive_colors={', '.join(inactive)}\n"
    )


def apply_theme(theme, state, assets, style="default"):
    palette, colors = theme["palette"], theme["colors"]
    if not all(re.fullmatch(r"#[0-9a-fA-F]{6}", value) for value in palette.values()):
        raise ValueError("Invalid theme color")
    ansi = [
        "base00",
        "base08",
        "base0B",
        "base0A",
        "base0D",
        "base0E",
        "base0C",
        "base05",
        "base03",
        "base08",
        "base0B",
        "base0A",
        "base0D",
        "base0E",
        "base0C",
        "base07",
    ]
    kitty = [f"color{i} {palette[key]}" for i, key in enumerate(ansi)]
    kitty += [
        f"{key} {value}"
        for key, value in {
            "background": colors["background"],
            "foreground": colors["text"],
            "cursor": colors["accent"],
            "cursor_text_color": colors["background"],
            "selection_background": colors["overlay"],
            "selection_foreground": colors["text"],
            "active_tab_background": colors["accent"],
            "active_tab_foreground": colors["background"],
            "inactive_tab_background": colors["surface"],
            "inactive_tab_foreground": colors["subtext"],
        }.items()
    ]
    atomic_write(state / "kitty.conf", "\n".join(kitty) + "\n")

    ghostty = [f"palette = {i}={palette[key]}" for i, key in enumerate(ansi)]
    ghostty += [
        f"background = {colors['background']}",
        f"foreground = {colors['text']}",
        f"cursor-color = {colors['accent']}",
        f"cursor-text = {colors['background']}",
        f"selection-background = {colors['overlay']}",
        f"selection-foreground = {colors['text']}",
    ]
    atomic_write(state / "ghostty.conf", "\n".join(ghostty) + "\n")

    atomic_write(
        state / "hyprlock-colors.conf",
        "\n".join(
            [
                f"$bg = rgb({colors['background'][1:]})",
                f"$surface = rgba({colors['surface'][1:]}cc)",
                f"$overlay = rgba({colors['overlay'][1:]}99)",
                f"$text = rgb({colors['text'][1:]})",
                f"$subtext = rgb({colors['subtext'][1:]})",
                f"$accent = rgb({colors['accent'][1:]})",
                f"$accent_dim = rgba({colors['accent'][1:]}88)",
                f"$red = rgb({colors['red'][1:]})",
                "",
            ]
        ),
    )

    def border(role, alpha="ff"):
        return f"rgba({colors[role][1:]}{alpha})"

    atomic_write(
        state / "hyprland.lua",
        'return { active_border = "'
        + border("accent", "cc" if style == "obsidian" else "ff")
        + '", active_border_2 = "'
        + border("secondary", "66" if style == "obsidian" else "ff")
        + '", inactive_border = "'
        + border("overlay", "55" if style == "obsidian" else "ff")
        + '" }\n',
    )
    walker_template = (
        assets / "walker-obsidian.css.in"
        if style == "obsidian" and (assets / "walker-obsidian.css.in").exists()
        else assets / "walker.css.in"
    )
    css = walker_template.read_text()
    for role, value in colors.items():
        css = css.replace("@" + role.upper() + "@", value)
    atomic_write(state / "walker.css", css)
    pear_css = (assets / "pear.css.in").read_text()
    for role, value in colors.items():
        pear_css = pear_css.replace("@" + role.upper() + "@", value)
    pear_css = pear_css.replace("@VARIANT@", theme["variant"])
    atomic_write(state / "pear.css", pear_css)
    vivaldi_css = (assets / "vivaldi.css.in").read_text()
    for role, value in colors.items():
        vivaldi_css = vivaldi_css.replace("@" + role.upper() + "@", value)
    vivaldi_css = vivaldi_css.replace("@VARIANT@", theme["variant"])
    vivaldi_base = (assets / "vivaldi-base.css").read_text()
    atomic_write(state / "vivaldi/desktop.css", vivaldi_base + "\n" + vivaldi_css)
    firefox_css = (assets / "firefox-palette.css.in").read_text()
    for role, value in colors.items():
        firefox_css = firefox_css.replace("@" + role.upper() + "@", value)
    firefox_css = firefox_css.replace("@VARIANT@", theme["variant"])
    atomic_write(state / "firefox-palette.css", firefox_css)
    tridactyl_css = (assets / "tridactyl.css.in").read_text()
    for role, value in colors.items():
        tridactyl_css = tridactyl_css.replace("@" + role.upper() + "@", value)
    atomic_write(state / "tridactyl.css", tridactyl_css)
    if style == "obsidian":
        mako_lines = [
            "font=Inter 11",
            f"background-color={colors['background']}cc",
            f"text-color={colors['text']}",
            f"border-color={colors['accent']}88",
            "border-size=1",
            "border-radius=12",
            "padding=14",
            "margin=14",
            "default-timeout=5000",
            "[urgency=critical]",
            f"border-color={colors['red']}",
            "default-timeout=0",
            "",
        ]
    else:
        mako_lines = [
            "font=JetBrainsMono Nerd Font 11",
            f"background-color={colors['background']}",
            f"text-color={colors['text']}",
            f"border-color={colors['accent']}",
            "border-size=2",
            "border-radius=0",
            "padding=12",
            "default-timeout=5000",
            "[urgency=critical]",
            f"border-color={colors['red']}",
            "default-timeout=0",
            "",
        ]
    atomic_write(state / "mako.conf", "\n".join(mako_lines))
    gtk_roles = {
        "window_bg_color": "background",
        "window_fg_color": "text",
        "view_bg_color": "surface",
        "view_fg_color": "text",
        "theme_bg_color": "background",
        "theme_fg_color": "text",
        "theme_base_color": "surface",
        "theme_text_color": "text",
        "theme_selected_bg_color": "accent",
        "theme_selected_fg_color": "background",
        "accent_bg_color": "accent",
        "accent_fg_color": "background",
        "headerbar_bg_color": "surface",
        "headerbar_fg_color": "text",
        "card_bg_color": "surface",
        "card_fg_color": "text",
        "popover_bg_color": "surface",
        "popover_fg_color": "text",
    }
    gtk_css = (
        "\n".join(
            f"@define-color {name} {colors[role]};" for name, role in gtk_roles.items()
        )
        + "\n"
    )
    thunar_css = (assets / "thunar.css.in").read_text()
    for role, value in colors.items():
        thunar_css = thunar_css.replace("@" + role.upper() + "@", value)
    atomic_write(state / "gtk3.css", gtk_css + "\n" + thunar_css)
    variables = "\n".join(
        f"  --{name.replace('_', '-')}: {colors[role]};"
        for name, role in gtk_roles.items()
        if not name.startswith("theme_")
    )
    atomic_write(state / "gtk4.css", gtk_css + ":root {\n" + variables + "\n}\n")
    atomic_write(state / "zed.json", json.dumps(zed_theme(theme), indent=2) + "\n")
    atomic_write(state / "helix.toml", helix_theme(theme))
    atomic_write(state / "yazi.toml", yazi_theme(theme, style=style))
    atomic_write(
        Path.home() / ".t3/userdata/themes/desktop.json",
        json.dumps(t3code_theme(theme), indent=2) + "\n",
    )
    atomic_write(
        state / "fastfetch.jsonc",
        json.dumps(fastfetch_config(theme, assets, style=style), indent=2) + "\n",
    )
    atomic_write(state / "qt5ct-colors.conf", qt5ct_palette(theme))
    vlc_qss = (assets / "vlc.qss.in").read_text()
    vlc_tokens = {
        **{role.upper(): value for role, value in colors.items()},
        "BORDER": colors["overlay"],
        "RADIUS": "8px" if style == "obsidian" else "0px",
        "RADIUS_SM": "6px" if style == "obsidian" else "0px",
        "RADIUS_PILL": "3px" if style == "obsidian" else "0px",
        "FONT_UI": "Inter" if style == "obsidian" else "JetBrainsMono Nerd Font",
        "FONT_MONO": "GeistMono Nerd Font"
        if style == "obsidian"
        else "JetBrainsMono Nerd Font",
    }
    for key, value in vlc_tokens.items():
        vlc_qss = vlc_qss.replace(f"@{key}@", value)
    atomic_write(state / "vlc.qss", vlc_qss)
    wallpaper = assets / "wallpapers" / f"{theme['slug']}.png"
    link = state / "wallpaper.png"
    if wallpaper.exists():
        if link.is_symlink() or link.exists():
            link.unlink()
        link.symlink_to(wallpaper)
    elif not link.exists():
        fallback = assets / "wallpapers/void-amethyst.png"
        if fallback.exists():
            if link.is_symlink():
                link.unlink()
            link.symlink_to(fallback)
    # Publish the palette last so Quickshell and Neovim see a completed update.
    atomic_write(state / "theme.json", json.dumps(theme) + "\n")
    reload_apps(theme, assets)


def main():
    parser = argparse.ArgumentParser(
        prog="theme-set",
        description="Apply a preset palette or open the Quickshell swatch picker",
    )
    parser.add_argument("scheme", nargs="?")
    parser.add_argument("--assets", type=Path, required=True, help=argparse.SUPPRESS)
    parser.add_argument("--tinty", required=True, help=argparse.SUPPRESS)
    parser.add_argument("--style", default="default", help=argparse.SUPPRESS)
    parser.add_argument(
        "--default-scheme", default="catppuccin-mocha", help=argparse.SUPPRESS
    )
    parser.add_argument("--quickshell-config", default="mocha", help=argparse.SUPPRESS)
    parser.add_argument("--apply", type=Path, help=argparse.SUPPRESS)
    parser.add_argument(
        "--restore", action="store_true", help="reapply the saved palette"
    )
    parser.add_argument(
        "--no-reload",
        action="store_true",
        help="write colors without reloading applications",
    )
    parser.add_argument(
        "--list", action="store_true", help="list available palette names"
    )
    parser.add_argument(
        "--current", action="store_true", help="show the selected palette name"
    )
    args = parser.parse_args()
    home = Path.home()
    config = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
    state = (
        Path(os.environ.get("XDG_STATE_HOME") or home / ".local/state")
        / "desktop-theme"
    )
    data = (
        Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share")
        / "tinted-theming/desktop"
    )
    catalog = json.loads((args.assets / "catalog.json").read_text())
    if args.no_reload:
        os.environ["DESKTOP_THEME_NO_RELOAD"] = "1"
    if args.apply:
        apply_theme(
            json.loads(args.apply.read_text()), state, args.assets, style=args.style
        )
        return
    if args.list:
        print("\n".join(theme["slug"] for theme in catalog))
        return
    if args.current:
        print(
            json.loads((state / "theme.json").read_text())["slug"]
            if (state / "theme.json").exists()
            else args.default_scheme
        )
        return
    if not args.scheme and not args.restore:
        result = subprocess.run(
            [
                "quickshell",
                "ipc",
                "-c",
                args.quickshell_config,
                "call",
                "theme",
                "openPicker",
            ]
        )
        raise SystemExit(result.returncode)
    aliases = {
        "crimson": "obsidian-crimson",
        "glacier": "obsidian-glacier",
        "violet": "obsidian-violet",
        "emerald": "obsidian-emerald",
        "mono": "obsidian-mono",
        "amethyst": "void-amethyst",
        "void": "void-amethyst",
        "pitch": "void-amethyst",
        "midnight": "midnight-blue",
        "mocha": "catppuccin-mocha",
        "latte": "catppuccin-latte",
        "frappe": "catppuccin-frappe",
        "macchiato": "catppuccin-macchiato",
        "gruvbox": "gruvbox-dark-hard",
        "tokyo-night": "tokyo-night-dark",
    }
    state.mkdir(parents=True, exist_ok=True)
    with (state / ".lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        scheme = args.scheme
        if args.restore:
            scheme = (
                json.loads((state / "theme.json").read_text())["slug"]
                if (state / "theme.json").exists()
                else args.default_scheme
            )
        scheme = aliases.get(scheme, scheme)
        selected = next(
            (theme for theme in catalog if scheme in (theme["slug"], theme["id"])), None
        )
        if selected is None:
            raise ValueError(f"Unknown theme: {scheme}. Use theme-set --list.")
        repos = data / "repos"
        repos.mkdir(parents=True, exist_ok=True)
        for name, source in [
            ("schemes", args.assets / "schemes"),
            ("desktop", args.assets / "template"),
        ]:
            link = repos / name
            if link.is_symlink():
                if link.resolve() == source.resolve():
                    continue
                link.unlink()
            elif link.exists():
                raise ValueError(f"Expected a managed repository link at {link}")
            link.symlink_to(source, target_is_directory=True)
        subprocess.run(
            [
                args.tinty,
                "--config",
                str(config / "desktop-theme/tinty.toml"),
                "--data-dir",
                str(data),
                "apply",
                selected["id"],
            ],
            check=True,
        )
        # Hooks in this Tinty version don't propagate their exit status; verify publication.
        if (
            not (state / "theme.json").exists()
            or json.loads((state / "theme.json").read_text())["id"] != selected["id"]
        ):
            raise ValueError(
                "The theme could not be applied; check the theme adapter output above."
            )


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"theme-set: {error}", file=sys.stderr)
        sys.exit(1)
