"""Render hand-tuned OLED glass palettes using harmonious analogous triads."""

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
        "accent": "#f43f5e",     # keywords: ruby crimson
        "tone2": "#b678d9",      # functions: dusk plum-violet
        "tone3": "#fb7185",      # constants/numbers: crisp rose
        "tone4": "#e295b3",      # types: dusty orchid
        "tone5": "#8eaec9",      # strings: twilight steel-blue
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
        "accent": "#38bdf8",     # keywords: glacier cyan
        "tone2": "#818cf8",      # functions: arctic indigo
        "tone3": "#c084fc",      # constants/numbers: aurora violet
        "tone4": "#7dd3fc",      # types: ice blue
        "tone5": "#67c7c2",      # strings: frosted sea-teal
        "red": "#f43f5e",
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
        "accent": "#a855f7",     # keywords: deep violet
        "tone2": "#818cf8",      # functions: indigo-periwinkle
        "tone3": "#e07bb8",      # constants/numbers: orchid-magenta
        "tone4": "#c4b5fd",      # types: soft lilac
        "tone5": "#7bb8d9",      # strings: cool misty blue
        "red": "#ec6a98",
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
        "accent": "#10b981",     # keywords: deep emerald
        "tone2": "#58a6d8",      # functions: boreal sky
        "tone3": "#8c96e8",      # constants/numbers: night indigo
        "tone4": "#5eead4",      # types: jade-teal
        "tone5": "#86d4b2",      # strings: soft pine-mint
        "red": "#ec6a98",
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
        "accent": "#f4f4f5",     # keywords: bright chalk
        "tone2": "#a5b4c7",      # functions: cool slate-silver
        "tone3": "#c4b8cf",      # constants/numbers: muted ash-lilac
        "tone4": "#d4d4d8",      # types: silver
        "tone5": "#8fa8a8",      # strings: muted stone-teal
        "red": "#e07088",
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
