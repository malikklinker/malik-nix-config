"""Render hand-tuned monochromatic/analogous OLED glass palettes."""

import json
from pathlib import Path
import sys

PALETTES = {
    "crimson": {
        "name": "Obsidian Crimson",
        "bg": "#020204",
        "surface": "#0a080a",
        "overlay": "#1a1216",
        "muted": "#594850",
        "subtext": "#99858d",
        "text": "#ebe3e6",
        "accent": "#e11d48",
        "tone2": "#fb7185",
        "tone3": "#f5a3b0",
        "tone4": "#b84a68",
        "tone5": "#b89da6",
        "red": "#f43f5e",
        "keyboard": "#e11d48",
    },
    "glacier": {
        "name": "Obsidian Glacier",
        "bg": "#020305",
        "surface": "#080b10",
        "overlay": "#131c26",
        "muted": "#475769",
        "subtext": "#8498ad",
        "text": "#e2eaf2",
        "accent": "#38bdf8",
        "tone2": "#7dd3fc",
        "tone3": "#b6e3fa",
        "tone4": "#5b8fd9",
        "tone5": "#94abc2",
        "red": "#7dd3fc",
        "keyboard": "#38bdf8",
    },
    "violet": {
        "name": "Obsidian Violet",
        "bg": "#020205",
        "surface": "#09070f",
        "overlay": "#171226",
        "muted": "#50466b",
        "subtext": "#8f84ab",
        "text": "#e6e1f2",
        "accent": "#a855f7",
        "tone2": "#c084fc",
        "tone3": "#d8b4fe",
        "tone4": "#7c6be6",
        "tone5": "#a59bc2",
        "red": "#c084fc",
        "keyboard": "#7c3aed",
    },
    "emerald": {
        "name": "Obsidian Emerald",
        "bg": "#020403",
        "surface": "#070c0a",
        "overlay": "#111f1a",
        "muted": "#445c52",
        "subtext": "#809c90",
        "text": "#e1ede8",
        "accent": "#10b981",
        "tone2": "#34d399",
        "tone3": "#8ce6c3",
        "tone4": "#2b9e88",
        "tone5": "#8fb0a2",
        "red": "#34d399",
        "keyboard": "#10b981",
    },
    "mono": {
        "name": "Obsidian Mono",
        "bg": "#020203",
        "surface": "#0a0a0c",
        "overlay": "#18181c",
        "muted": "#52525b",
        "subtext": "#8e8e98",
        "text": "#e4e4e7",
        "accent": "#f4f4f5",
        "tone2": "#d4d4d8",
        "tone3": "#a1a1aa",
        "tone4": "#b8b8c2",
        "tone5": "#7c7c86",
        "red": "#d4d4d8",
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
        p["tone2"] = palette_name.lower()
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
        "{{colors.secondary.default.hex}}": p["tone2"],
        "{{colors.secondary.default.hex_stripped}}": p["tone2"][1:],
        "{{colors.tertiary.default.hex}}": p["tone3"],
        "{{colors.tertiary.default.hex_stripped}}": p["tone3"][1:],
        "{{colors.tone4.hex}}": p["tone4"],
        "{{colors.tone5.hex}}": p["tone5"],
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

    (state_dir / "gtk4.css").write_text((state_dir / "gtk3.css").read_text())


if __name__ == "__main__":
    render_all(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]))
