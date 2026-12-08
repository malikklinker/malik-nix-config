"""Render exact hand-tuned OLED glass palettes (zero Material 3 pastel washout)."""

import json
from pathlib import Path
import sys

PALETTES = {
    "crimson": {
        "name": "Obsidian Crimson",
        "bg": "#020204",
        "surface": "#0a090c",
        "overlay": "#18141a",
        "muted": "#525263",
        "subtext": "#8e8ea0",
        "text": "#e4e4ec",
        "accent": "#f43f5e",
        "secondary": "#94a3b8",
        "red": "#f43f5e",
        "keyboard": "#e11d48",
    },
    "glacier": {
        "name": "Obsidian Glacier",
        "bg": "#020305",
        "surface": "#080c12",
        "overlay": "#141d29",
        "muted": "#4c596d",
        "subtext": "#8896ab",
        "text": "#e2e8f0",
        "accent": "#38bdf8",
        "secondary": "#7dd3fc",
        "red": "#f43f5e",
        "keyboard": "#38bdf8",
    },
    "violet": {
        "name": "Obsidian Violet",
        "bg": "#020205",
        "surface": "#090810",
        "overlay": "#161324",
        "muted": "#524c6b",
        "subtext": "#8d86a8",
        "text": "#e4e2f0",
        "accent": "#a855f7",
        "secondary": "#2dd4bf",
        "red": "#f43f5e",
        "keyboard": "#7c3aed",
    },
    "emerald": {
        "name": "Obsidian Emerald",
        "bg": "#020403",
        "surface": "#070d0b",
        "overlay": "#12201b",
        "muted": "#475e55",
        "subtext": "#829c91",
        "text": "#e2ece8",
        "accent": "#10b981",
        "secondary": "#38bdf8",
        "red": "#f43f5e",
        "keyboard": "#10b981",
    },
    "mono": {
        "name": "Obsidian Mono",
        "bg": "#020203",
        "surface": "#0a0a0c",
        "overlay": "#18181c",
        "muted": "#52525b",
        "subtext": "#9494a0",
        "text": "#e4e4e7",
        "accent": "#e4e4e7",
        "secondary": "#a1a1aa",
        "red": "#f43f5e",
        "keyboard": "#d4d4d8",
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
        p["keyboard"] = palette_name.lower()
        slug = "custom"
    else:
        raise SystemExit(f"Unknown palette: {palette_name}")

    state_dir.mkdir(parents=True, exist_ok=True)
    tokens = {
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
        "{{colors.secondary.default.hex}}": p["secondary"],
        "{{colors.secondary.default.hex_stripped}}": p["secondary"][1:],
        "{{colors.tertiary.default.hex}}": p["secondary"],
        "{{colors.tertiary.default.hex_stripped}}": p["secondary"][1:],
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

    # gtk4 shares gtk3
    (state_dir / "gtk4.css").write_text((state_dir / "gtk3.css").read_text())


if __name__ == "__main__":
    render_all(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]))
