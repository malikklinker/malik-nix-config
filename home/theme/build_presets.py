"""Build an offline Tinty repository and swatch catalog from pinned Base16 schemes."""

import json
from pathlib import Path
import re
import shutil
import sys

import yaml


source, output, custom = map(Path, sys.argv[1:])
main_themes = [
    "void-amethyst",
    "midnight-blue",
]
favorites = [
    *main_themes,
    "obsidian-crimson",
    "obsidian-glacier",
    "obsidian-violet",
    "obsidian-emerald",
    "obsidian-mono",
    "catppuccin-mocha",
    "catppuccin-latte",
    "catppuccin-frappe",
    "catppuccin-macchiato",
    "nord",
    "gruvbox-dark-hard",
    "tokyo-night-dark",
    "rose-pine",
    "everforest",
    "solarized-light",
]
roles = {
    "background": "base00",
    "surface": "base01",
    "overlay": "base02",
    "muted": "base03",
    "subtext": "base04",
    "text": "base05",
    "accent": "base0E",
    "secondary": "base0D",
    "red": "base08",
    "yellow": "base0A",
    "green": "base0B",
    "blue": "base0D",
    "cyan": "base0C",
}
schemes = output / "schemes/base16"
themes = output / "template/themes"
schemes.mkdir(parents=True)
themes.mkdir(parents=True)
catalog = []
files = {file.stem: file for file in source.glob("*.yaml")}
files.update({file.stem: file for file in custom.glob("*.yaml")})
for file in sorted(files.values()):
    data = yaml.safe_load(file.read_text())
    if data.get("system") != "base16":
        continue
    palette = {key: str(value).lower() for key, value in data["palette"].items()}
    if not all(
        re.fullmatch(r"#[0-9a-f]{6}", palette.get(f"base{i:02X}", ""))
        for i in range(16)
    ):
        raise ValueError(f"Invalid palette: {file.name}")
    keyboard = data.get("keyboard")
    if keyboard is not None:
        keyboard = str(keyboard).lower()
        if not re.fullmatch(r"#[0-9a-f]{6}", keyboard):
            raise ValueError(f"Invalid keyboard color: {file.name}")
    theme = {
        "id": f"base16-{file.stem}",
        "slug": file.stem,
        "name": data["name"],
        "variant": data.get("variant", "dark"),
        "main": file.stem in main_themes,
        **({"keyboard": keyboard} if keyboard is not None else {}),
        "palette": palette,
        "colors": {
            role: palette[key]
            for role, key in (roles | data.get("desktop-roles", {})).items()
        },
        "swatches": [
            palette[key]
            for key in ["base00", "base05", "base08", "base0B", "base0D", "base0E"]
        ],
    }
    shutil.copyfile(file, schemes / file.name)
    (themes / f"{theme['id']}.json").write_text(json.dumps(theme) + "\n")
    catalog.append(theme)
catalog.sort(
    key=lambda theme: (
        favorites.index(theme["slug"])
        if theme["slug"] in favorites
        else len(favorites),
        theme["name"].casefold(),
    )
)
(output / "catalog.json").write_text(json.dumps(catalog) + "\n")
assert [theme["slug"] for theme in catalog[: len(main_themes)]] == main_themes
