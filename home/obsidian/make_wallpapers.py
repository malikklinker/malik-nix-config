"""Generate 2560x1600 matte OLED ambient light-field wallpapers (zero 3D gloss)."""

from pathlib import Path
import sys

import numpy as np
from PIL import Image


WALLPAPERS = {
    "obsidian-crimson": {
        "bg": (3, 3, 5),
        "orbs": [
            # (cx, cy, rx, ry, rgb, intensity)
            (0.22, 0.28, 0.38, 0.34, (190, 24, 65), 0.24),
            (0.78, 0.72, 0.42, 0.36, (120, 20, 55), 0.18),
            (0.54, 0.44, 0.30, 0.22, (244, 63, 94), 0.08),
        ],
    },
    "obsidian-glacier": {
        "bg": (3, 4, 6),
        "orbs": [
            (0.20, 0.25, 0.40, 0.35, (29, 78, 216), 0.22),
            (0.78, 0.74, 0.42, 0.36, (14, 165, 233), 0.20),
            (0.50, 0.42, 0.32, 0.22, (99, 102, 241), 0.11),
        ],
    },
    "obsidian-violet": {
        "bg": (2, 2, 4),
        "orbs": [
            (0.24, 0.26, 0.38, 0.34, (91, 33, 182), 0.17),
            (0.76, 0.74, 0.40, 0.34, (17, 94, 89), 0.12),
            (0.52, 0.44, 0.28, 0.20, (124, 58, 237), 0.08),
        ],
    },
    "obsidian-emerald": {
        "bg": (2, 5, 4),
        "orbs": [
            (0.22, 0.30, 0.40, 0.35, (6, 120, 88), 0.24),
            (0.76, 0.70, 0.42, 0.36, (14, 116, 144), 0.18),
            (0.50, 0.45, 0.30, 0.22, (52, 211, 153), 0.09),
        ],
    },
    "obsidian-sakura": {
        "bg": (5, 3, 7),
        "orbs": [
            (0.72, 0.26, 0.40, 0.34, (236, 72, 153), 0.23),
            (0.24, 0.74, 0.42, 0.36, (126, 34, 206), 0.19),
            (0.48, 0.46, 0.30, 0.22, (244, 114, 182), 0.10),
        ],
    },
}


def generate(name, spec, out_dir, width=2560, height=1600):
    rng = np.random.default_rng(abs(hash(name)) % (2**32))
    x = np.linspace(0.0, 1.0, width, dtype=np.float32)[None, :]
    y = np.linspace(0.0, 1.0, height, dtype=np.float32)[:, None]

    img = np.zeros((height, width, 3), dtype=np.float32)
    img[:, :, 0] = spec["bg"][0]
    img[:, :, 1] = spec["bg"][1]
    img[:, :, 2] = spec["bg"][2]

    # Soft diffused ambient light pools (matches the Linear / mockup aesthetic)
    for cx, cy, rx, ry, rgb, strength in spec["orbs"]:
        dist2 = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
        glow = np.exp(-dist2 * 1.45)
        img += glow[:, :, None] * np.array(rgb, dtype=np.float32) * strength

    # Deep OLED vignette anchoring corners & edges to near-true black
    vignette = 1.0 - 0.55 * (((x - 0.5) * 1.35) ** 2 + ((y - 0.5) * 1.35) ** 2)
    vignette = np.clip(vignette, 0.18, 1.0)
    img *= vignette[:, :, None]

    # Subtle matte editorial film grain (eliminates OLED banding + adds tactile depth)
    grain = rng.normal(0.0, 1.6, size=(height, width, 1)).astype(np.float32)
    img = np.clip(img + grain, 0, 255).astype(np.uint8)

    out_path = out_dir / f"{name}.png"
    Image.fromarray(img, mode="RGB").save(out_path, optimize=True)


def main():
    out_dir = Path(sys.argv[1])
    out_dir.mkdir(parents=True, exist_ok=True)
    for name, spec in WALLPAPERS.items():
        generate(name, spec, out_dir)


if __name__ == "__main__":
    main()
