"""Generate restrained 2560x1600 OLED abstract frosted-glass wallpapers."""

from pathlib import Path
import sys

import numpy as np
from PIL import Image


WALLPAPERS = {
    "obsidian-crimson": {
        "bg": (2, 2, 4),
        "primary": (190, 18, 60),
        "secondary": (100, 116, 139),
        "highlight": (244, 63, 94),
    },
    "obsidian-glacier": {
        "bg": (2, 3, 5),
        "primary": (14, 116, 144),
        "secondary": (56, 189, 248),
        "highlight": (125, 211, 252),
    },
    "obsidian-violet": {
        "bg": (3, 2, 6),
        "primary": (109, 40, 217),
        "secondary": (20, 184, 166),
        "highlight": (168, 85, 247),
    },
    "obsidian-emerald": {
        "bg": (2, 4, 3),
        "primary": (5, 150, 105),
        "secondary": (14, 116, 144),
        "highlight": (52, 211, 153),
    },
    "obsidian-mono": {
        "bg": (2, 2, 3),
        "primary": (82, 82, 91),
        "secondary": (161, 161, 170),
        "highlight": (228, 228, 231),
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

    # Soft, low-luminance diagonal silk ribbons so frosted glass has subtle
    # light to refract while keeping >85% of the screen near true OLED black.
    wave1 = np.exp(-(((y - (0.32 + 0.14 * np.sin(x * 3.8 + 0.6))) / 0.22) ** 2))
    wave1 *= np.exp(-(((x - 0.28) / 0.42) ** 2))

    wave2 = np.exp(-(((y - (0.72 - 0.12 * np.cos(x * 3.1 - 0.4))) / 0.24) ** 2))
    wave2 *= np.exp(-(((x - 0.76) / 0.40) ** 2))

    # Crisp glass caustic arc cutting subtly across the lower-center horizon
    arc = np.exp(-(((y - (0.58 + 0.18 * (x - 0.5) ** 2 - 0.05 * x)) / 0.035) ** 2))
    arc *= np.exp(-(((x - 0.52) / 0.36) ** 2))

    # Subtle ambient top-center glow behind the Dynamic Island
    top_glow = np.exp(-(((x - 0.5) / 0.24) ** 2 + ((y - 0.0) / 0.16) ** 2))

    p = np.array(spec["primary"], dtype=np.float32)
    s = np.array(spec["secondary"], dtype=np.float32)
    h = np.array(spec["highlight"], dtype=np.float32)

    img += wave1[:, :, None] * p * 0.22
    img += wave2[:, :, None] * s * 0.16
    img += arc[:, :, None] * h * 0.12
    img += top_glow[:, :, None] * p * 0.09

    # Subtle edge vignette to anchor corners to true OLED black
    vignette = 1.0 - 0.45 * (((x - 0.5) * 1.35) ** 2 + ((y - 0.5) * 1.35) ** 2)
    vignette = np.clip(vignette, 0.25, 1.0)
    img *= vignette[:, :, None]

    # Fine triangular dither to eliminate 8-bit gradient banding on OLED panels
    dither = (rng.random((height, width, 3), dtype=np.float32) - 0.5) * 1.2
    img = np.clip(img + dither, 0, 255).astype(np.uint8)

    out_path = out_dir / f"{name}.png"
    Image.fromarray(img, mode="RGB").save(out_path, optimize=True)


def main():
    out_dir = Path(sys.argv[1])
    out_dir.mkdir(parents=True, exist_ok=True)
    for name, spec in WALLPAPERS.items():
        generate(name, spec, out_dir)


if __name__ == "__main__":
    main()
