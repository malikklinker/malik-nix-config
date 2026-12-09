"""Render hand-tuned frosted-glass OLED palettes with cohesive analogous syntax."""

import json
from pathlib import Path
import sys

PALETTES = {
    "crimson": {
        "name": "Obsidian Crimson",
        "bg": "#060407",
        "surface": "#100a0f",
        "overlay": "#21141e",
        "muted": "#826b76",
        "subtext": "#a68f9a",
        "text": "#f7eef0",
        "accent": "#ff2e63",     # UI accent: luminous ruby
        "syn_kw": "#ff477e",     # keywords: vivid crimson-rose
        "syn_fn": "#ff8fab",     # functions: soft rose pink
        "syn_type": "#d8b4fe",   # types: velvet plum-lavender
        "syn_num": "#f43f5e",    # numbers & constants: deep ruby
        "syn_str": "#ffd6e0",    # strings: blush pearl
        "syn_prop": "#f9a8d4",   # properties & fields: petal pink
        "red": "#ff2e63",
        "ok": "#fda4af",
        "keyboard": "#ff2e63",
    },
    "glacier": {
        "name": "Obsidian Glacier",
        "bg": "#04070d",
        "surface": "#0a0f19",
        "overlay": "#152033",
        "muted": "#6d829e",
        "subtext": "#8ea4bf",
        "text": "#eef6fc",
        "accent": "#38bdf8",     # UI accent: glacier sky
        "syn_kw": "#38bdf8",     # keywords: crisp glacier blue
        "syn_fn": "#93c5fd",     # functions: clear sky blue
        "syn_type": "#a5b4fc",   # types: arctic periwinkle
        "syn_num": "#60a5fa",    # numbers & constants: bright cobalt
        "syn_str": "#e0f2fe",    # strings: diamond frost
        "syn_prop": "#bae6fd",   # properties & fields: ice mist
        "red": "#fb7185",
        "ok": "#7dd3fc",
        "keyboard": "#38bdf8",
    },
    "violet": {
        "name": "Obsidian Violet",
        "bg": "#05040b",
        "surface": "#0d0a18",
        "overlay": "#1c1532",
        "muted": "#7a6e99",
        "subtext": "#9a8eb8",
        "text": "#f4f0fc",
        "accent": "#a855f7",     # UI accent: vivid amethyst
        "syn_kw": "#c084fc",     # keywords: luminous violet
        "syn_fn": "#f472b6",     # functions: orchid pink
        "syn_type": "#a5b4fc",   # types: soft indigo-periwinkle
        "syn_num": "#e879f9",    # numbers & constants: electric orchid
        "syn_str": "#ede9fe",    # strings: moonstone lavender
        "syn_prop": "#f5d0fe",   # properties & fields: pale orchid
        "red": "#fb7185",
        "ok": "#c4b5fd",
        "keyboard": "#9333ea",
    },
    "emerald": {
        "name": "Obsidian Emerald",
        "bg": "#040806",
        "surface": "#09110e",
        "overlay": "#13241c",
        "muted": "#6b8777",
        "subtext": "#8ba697",
        "text": "#edf7f1",
        "accent": "#22c55e",     # UI accent: vivid emerald
        "syn_kw": "#4ade80",     # keywords: crisp jade
        "syn_fn": "#86efac",     # functions: bright mint
        "syn_type": "#a7f3d0",   # types: frosted pale emerald
        "syn_num": "#34d399",    # numbers & constants: deep jewel green
        "syn_str": "#dcfce7",    # strings: dewdrop white-green
        "syn_prop": "#bbf7d0",   # properties & fields: soft mint
        "red": "#fb7185",
        "ok": "#4ade80",
        "keyboard": "#22c55e",
    },
    "sakura": {
        "name": "Obsidian Sakura",
        "bg": "#07040a",
        "surface": "#120c16",
        "overlay": "#23162b",
        "muted": "#857080",
        "subtext": "#a891a2",
        "text": "#faf2f6",
        "accent": "#f472b6",     # UI accent: cherry blossom
        "syn_kw": "#f472b6",     # keywords: sakura pink
        "syn_fn": "#f9a8d4",     # functions: soft blossom
        "syn_type": "#d8b4fe",   # types: wisteria lilac
        "syn_num": "#fb7185",    # numbers & constants: rosebud
        "syn_str": "#fce7f3",    # strings: porcelain blush
        "syn_prop": "#f5d0fe",   # properties & fields: orchid petal
        "red": "#fb7185",
        "ok": "#fbcfe8",
        "keyboard": "#f472b6",
    },
    "mono": {
        "name": "Obsidian Mono",
        "bg": "#050507",
        "surface": "#0f0f13",
        "overlay": "#1e1e24",
        "muted": "#71717a",
        "subtext": "#94949e",
        "text": "#e4e4e7",
        "accent": "#ffffff",     # UI accent: pure light
        "syn_kw": "#ffffff",     # keywords: stark white
        "syn_fn": "#e4e4e7",     # functions: chrome
        "syn_type": "#a1a1aa",   # types: brushed silver
        "syn_num": "#d4d4d8",    # numbers & constants: cool platinum
        "syn_str": "#f4f4f5",    # strings: frosted quartz
        "syn_prop": "#cbd5e1",   # properties & fields: alabaster
        "red": "#fb7185",
        "ok": "#e4e4e7",
        "keyboard": "#e4e4e7",
    },
}


def render_all(palette_name, templates_dir, state_dir):
    if palette_name in PALETTES:
        p = dict(PALETTES[palette_name])
        slug = palette_name
    elif palette_name.startswith("#") and len(palette_name) == 7:
        p = dict(PALETTES["mono"])
        p["name"] = f"Obsidian {palette_name}"
        p["accent"] = palette_name.lower()
        p["syn_kw"] = palette_name.lower()
        p["keyboard"] = palette_name.lower()
        slug = "custom"
    else:
        raise SystemExit(f"Unknown palette: {palette_name}")

    state_dir.mkdir(parents=True, exist_ok=True)
    tokens = {
        "{{colors.background.hex}}": p["bg"],
        "{{colors.surface_container_high.default.hex}}": p["surface"],
        "{{colors.surface_container_high.default.hex_stripped}}": p["surface"][1:],
        "{{colors.surface_container_highest.default.hex}}": p["overlay"],
        "{{colors.surface_container_highest.default.hex_stripped}}": p["overlay"][1:],
        "{{colors.outline_variant.default.hex}}": p["muted"],
        "{{colors.outline_variant.default.hex_stripped}}": p["muted"][1:],
        "{{colors.on_surface_variant.default.hex}}": p["subtext"],
        "{{colors.on_surface_variant.default.hex_stripped}}": p["subtext"][1:],
        "{{colors.on_surface.default.hex}}": p["text"],
        "{{colors.on_surface.default.hex_stripped}}": p["text"][1:],
        "{{colors.primary.default.hex}}": p["accent"],
        "{{colors.primary.default.hex_stripped}}": p["accent"][1:],
        "{{colors.secondary.default.hex}}": p["syn_kw"],
        "{{colors.secondary.default.hex_stripped}}": p["syn_kw"][1:],
        "{{colors.tertiary.default.hex}}": p["syn_type"],
        "{{colors.tertiary.default.hex_stripped}}": p["syn_type"][1:],
        "{{colors.syn_kw.hex}}": p["syn_kw"],
        "{{colors.syn_fn.hex}}": p["syn_fn"],
        "{{colors.syn_type.hex}}": p["syn_type"],
        "{{colors.syn_num.hex}}": p["syn_num"],
        "{{colors.syn_str.hex}}": p["syn_str"],
        "{{colors.syn_prop.hex}}": p["syn_prop"],
        "{{colors.ok.hex}}": p["ok"],
        "{{colors.error.default.hex}}": p["red"],
        "{{colors.error.default.hex_stripped}}": p["red"][1:],
        "{{colors.source_color.default.hex}}": p["keyboard"],
    }

    mapping = {
        "theme.json": "theme.json",
        "hyprland.lua": "hyprland.lua",
        "hyprlock-colors.conf": "hyprlock-colors.conf",
        "ghostty.conf": "ghostty.conf",
        "walker.css": "walker.css",
        "mako.conf": "mako.conf",
        "gtk.css": "gtk3.css",
        "helix.toml": "helix.toml",
        "zed.json": "zed.json",
        "firefox-palette.css": "firefox-palette.css",
        "tridactyl.css": "tridactyl.css",
        "pear.css": "pear.css",
    }

    for src_name, dst_name in mapping.items():
        text = (templates_dir / src_name).read_text()
        for k, v in tokens.items():
            text = text.replace(k, v)
        if src_name == "theme.json":
            data = json.loads(text)
            data["slug"] = slug
            data["name"] = p["name"]
            text = json.dumps(data, indent=2) + "\n"
        (state_dir / dst_name).write_text(text)

    (state_dir / "gtk4.css").write_text((state_dir / "gtk3.css").read_text())

    # Theme Antigravity IDE (VS Code-based) cleanly while preserving user settings.
    agy_settings = Path.home() / ".config/Antigravity IDE/User/settings.json"
    if agy_settings.parent.exists():
        try:
            current = json.loads(agy_settings.read_text()) if agy_settings.exists() else {}
        except (OSError, json.JSONDecodeError):
            current = {}
        current["editor.fontFamily"] = "'GeistMono Nerd Font', monospace"
        current["terminal.integrated.fontFamily"] = "'GeistMono Nerd Font', monospace"
        current["workbench.colorCustomizations"] = {
            "editor.background": p["bg"],
            "editor.foreground": p["text"],
            "editorGutter.background": p["bg"],
            "editor.lineHighlightBackground": p["surface"],
            "editor.selectionBackground": p["overlay"],
            "editorCursor.foreground": p["accent"],
            "editorLineNumber.foreground": p["muted"],
            "editorLineNumber.activeForeground": p["text"],
            "sideBar.background": p["surface"],
            "sideBar.foreground": p["text"],
            "sideBar.border": p["overlay"],
            "activityBar.background": p["bg"],
            "activityBar.foreground": p["text"],
            "activityBar.inactiveForeground": p["muted"],
            "activityBar.border": p["overlay"],
            "activityBarBadge.background": p["accent"],
            "activityBarBadge.foreground": p["bg"],
            "titleBar.activeBackground": p["bg"],
            "titleBar.activeForeground": p["text"],
            "titleBar.inactiveBackground": p["bg"],
            "titleBar.border": p["overlay"],
            "editorGroupHeader.tabsBackground": p["bg"],
            "tab.activeBackground": p["surface"],
            "tab.activeForeground": p["text"],
            "tab.activeBorderTop": p["accent"],
            "tab.inactiveBackground": p["bg"],
            "tab.inactiveForeground": p["subtext"],
            "tab.border": p["bg"],
            "panel.background": p["bg"],
            "panel.border": p["overlay"],
            "terminal.background": p["bg"],
            "terminal.foreground": p["text"],
            "statusBar.background": p["bg"],
            "statusBar.foreground": p["subtext"],
            "statusBar.border": p["overlay"],
            "input.background": p["surface"],
            "input.border": p["overlay"],
            "focusBorder": p["accent"],
            "list.activeSelectionBackground": p["overlay"],
            "list.hoverBackground": p["surface"],
        }
        current["editor.tokenColorCustomizations"] = {
            "textMateRules": [
                {"scope": ["comment", "punctuation.definition.comment"], "settings": {"foreground": p["muted"], "fontStyle": "italic"}},
                {"scope": ["keyword", "storage"], "settings": {"foreground": p["syn_kw"]}},
                {"scope": ["entity.name.function", "support.function"], "settings": {"foreground": p.get("syn_fn", p["syn_kw"])}},
                {"scope": ["entity.name.type", "support.type"], "settings": {"foreground": p["syn_type"]}},
                {"scope": ["constant.numeric", "constant.language", "variable.language"], "settings": {"foreground": p.get("syn_num", p["syn_type"])}},
                {"scope": ["string", "string.quoted"], "settings": {"foreground": p["syn_str"]}},
                {"scope": ["variable", "variable.parameter", "meta.object-literal.key"], "settings": {"foreground": p.get("syn_prop", p["text"])}},
            ]
        }
        agy_settings.write_text(json.dumps(current, indent=2) + "\n")


if __name__ == "__main__":
    render_all(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]))
