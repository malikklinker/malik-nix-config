"""Render hand-tuned OLED glass palettes with restrained 3-role code syntax."""

import json
from pathlib import Path
import sys

PALETTES = {
    "crimson": {
        "name": "Obsidian Crimson",
        "bg": "#020204",
        "surface": "#0a080b",
        "overlay": "#1a1217",
        "muted": "#5c4d55",
        "subtext": "#96858d",
        "text": "#dfd8dc",
        "accent": "#e11d48",     # UI accent (borders, active pill, cursor)
        "syn_kw": "#e87a90",     # keywords & functions: velvet rose-crimson
        "syn_type": "#c495d6",   # types, numbers, constants: dusk orchid
        "syn_str": "#8cb4c9",    # strings: cool twilight mist
        "red": "#e8647c",
        "keyboard": "#e11d48",
    },
    "glacier": {
        "name": "Obsidian Glacier",
        "bg": "#020305",
        "surface": "#080b10",
        "overlay": "#131c26",
        "muted": "#4b5a6b",
        "subtext": "#8597ab",
        "text": "#d8e0ea",
        "accent": "#38bdf8",
        "syn_kw": "#7cc4f0",     # keywords & functions: crisp glacier blue
        "syn_type": "#a99ce8",   # types, numbers, constants: arctic periwinkle
        "syn_str": "#7dc9c2",    # strings: frosted sea-mist
        "red": "#e07088",
        "keyboard": "#38bdf8",
    },
    "violet": {
        "name": "Obsidian Violet",
        "bg": "#020205",
        "surface": "#09070f",
        "overlay": "#171226",
        "muted": "#52476e",
        "subtext": "#8c81a8",
        "text": "#dad4e8",
        "accent": "#a855f7",
        "syn_kw": "#b486f5",     # keywords & functions: luminous amethyst
        "syn_type": "#e082be",   # types, numbers, constants: soft orchid
        "syn_str": "#82bfd6",    # strings: cool glacier mist
        "red": "#ec6a98",
        "keyboard": "#7c3aed",
    },
    "emerald": {
        "name": "Obsidian Emerald",
        "bg": "#020403",
        "surface": "#070c0a",
        "overlay": "#111f1a",
        "muted": "#465e54",
        "subtext": "#819c91",
        "text": "#d8e6e0",
        "accent": "#10b981",
        "syn_kw": "#68c79d",     # keywords & functions: soft boreal emerald
        "syn_type": "#7ab4db",   # types, numbers, constants: nordic sky
        "syn_str": "#a8c7e0",    # strings: pale frost
        "red": "#e07088",
        "keyboard": "#10b981",
    },
    "mono": {
        "name": "Obsidian Mono",
        "bg": "#020203",
        "surface": "#0a0a0c",
        "overlay": "#18181c",
        "muted": "#52525b",
        "subtext": "#8e8e98",
        "text": "#dcdce0",
        "accent": "#f4f4f5",
        "syn_kw": "#f4f4f6",     # keywords & functions: bright chalk
        "syn_type": "#b0b4c4",   # types, numbers, constants: cool silver
        "syn_str": "#8c9aa8",    # strings: slate mist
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
        p["syn_kw"] = palette_name.lower()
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
        "{{colors.secondary.default.hex}}": p["syn_kw"],
        "{{colors.secondary.default.hex_stripped}}": p["syn_kw"][1:],
        "{{colors.tertiary.default.hex}}": p["syn_type"],
        "{{colors.tertiary.default.hex_stripped}}": p["syn_type"][1:],
        "{{colors.syn_kw.hex}}": p["syn_kw"],
        "{{colors.syn_type.hex}}": p["syn_type"],
        "{{colors.syn_str.hex}}": p["syn_str"],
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
