#!/usr/bin/env python3
"""Generate anti-aliased 9-slice PNG assets for the Zephyrus GRUB theme.

Uses only the Python standard library so the Nix derivation needs no extra
imaging dependencies.
"""

import argparse
import math
import struct
import zlib
from pathlib import Path


def parse_hex(color: str) -> tuple[int, int, int]:
    color = color.lstrip("#")
    if len(color) != 6:
        raise ValueError(f"Expected 6-digit hex color, got {color!r}")
    return int(color[0:2], 16), int(color[2:4], 16), int(color[4:6], 16)


def write_png(path: Path, width: int, height: int, rgba: bytearray) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)  # Filter type 0 (None)
        raw.extend(rgba[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    path.write_bytes(png)


def rounded_rect_sdf(px: float, py: float, w: float, h: float, r: float) -> float:
    """Signed distance to a rounded rectangle centered in [0, w] x [0, h]."""
    cx = px - w * 0.5
    cy = py - h * 0.5
    qx = abs(cx) - (w * 0.5 - r)
    qy = abs(cy) - (h * 0.5 - r)
    outside = math.hypot(max(qx, 0.0), max(qy, 0.0))
    inside = min(max(qx, qy), 0.0)
    return outside + inside - r


def blend_over(
    dst: tuple[float, float, float, float], src: tuple[float, float, float, float]
) -> tuple[float, float, float, float]:
    sr, sg, sb, sa = src
    dr, dg, db, da = dst
    out_a = sa + da * (1.0 - sa)
    if out_a <= 1e-6:
        return (0.0, 0.0, 0.0, 0.0)
    out_r = (sr * sa + dr * da * (1.0 - sa)) / out_a
    out_g = (sg * sa + dg * da * (1.0 - sa)) / out_a
    out_b = (sb * sa + db * da * (1.0 - sa)) / out_a
    return (out_r, out_g, out_b, out_a)


def clamp(v: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if v < lo else hi if v > hi else v


def render_box(
    width: int,
    height: int,
    radius: float,
    fill_rgb: tuple[int, int, int],
    fill_alpha: float,
    border_rgb: tuple[int, int, int] | None = None,
    border_alpha: float = 0.0,
    border_width: float = 1.0,
    top_highlight_rgb: tuple[int, int, int] | None = None,
    top_highlight_alpha: float = 0.0,
    left_bar_rgb: tuple[int, int, int] | None = None,
    left_bar_width: float = 0.0,
) -> bytearray:
    buf = bytearray(width * height * 4)
    for y in range(height):
        for x in range(width):
            px = x + 0.5
            py = y + 0.5
            d = rounded_rect_sdf(px, py, float(width), float(height), radius)
            # Anti-aliased coverage for the rounded rectangle
            cov = clamp(0.5 - d)
            if cov <= 0.0:
                continue

            col = (fill_rgb[0] / 255.0, fill_rgb[1] / 255.0, fill_rgb[2] / 255.0, fill_alpha)

            # Optional left accent bar clipped inside the rounded rect
            if left_bar_rgb is not None and left_bar_width > 0.0:
                bar_cov = clamp(left_bar_width - x)
                if bar_cov > 0.0:
                    col = blend_over(
                        col,
                        (
                            left_bar_rgb[0] / 255.0,
                            left_bar_rgb[1] / 255.0,
                            left_bar_rgb[2] / 255.0,
                            0.95 * bar_cov,
                        ),
                    )

            # Optional 1px border along the inner edge
            if border_rgb is not None and border_alpha > 0.0 and border_width > 0.0:
                # Inner edge distance: -border_width .. 0
                inner_cov = clamp(d + border_width)
                if inner_cov > 0.0:
                    col = blend_over(
                        col,
                        (
                            border_rgb[0] / 255.0,
                            border_rgb[1] / 255.0,
                            border_rgb[2] / 255.0,
                            border_alpha * inner_cov,
                        ),
                    )

            # Subtle glass specular highlight along the very top inner edge
            if top_highlight_rgb is not None and top_highlight_alpha > 0.0 and y <= 2:
                edge_fade = 1.0 if y == 1 else (0.5 if y == 0 else 0.25)
                col = blend_over(
                    col,
                    (
                        top_highlight_rgb[0] / 255.0,
                        top_highlight_rgb[1] / 255.0,
                        top_highlight_rgb[2] / 255.0,
                        top_highlight_alpha * edge_fade,
                    ),
                )

            final_a = col[3] * cov
            idx = (y * width + x) * 4
            buf[idx] = int(round(clamp(col[0]) * 255))
            buf[idx + 1] = int(round(clamp(col[1]) * 255))
            buf[idx + 2] = int(round(clamp(col[2]) * 255))
            buf[idx + 3] = int(round(clamp(final_a) * 255))
    return buf


def slice_9(
    out_dir: Path,
    prefix: str,
    width: int,
    height: int,
    rgba: bytearray,
    slice_w: int,
    slice_h: int,
) -> None:
    xs = [(0, slice_w), (slice_w, width - slice_w), (width - slice_w, width)]
    ys = [(0, slice_h), (slice_h, height - slice_h), (height - slice_h, height)]
    names = [
        ["nw", "n", "ne"],
        ["w", "c", "e"],
        ["sw", "s", "se"],
    ]
    for row_i, (y0, y1) in enumerate(ys):
        for col_i, (x0, x1) in enumerate(xs):
            sw = x1 - x0
            sh = y1 - y0
            sub = bytearray(sw * sh * 4)
            for y in range(sh):
                src_off = ((y0 + y) * width + x0) * 4
                dst_off = y * sw * 4
                sub[dst_off : dst_off + sw * 4] = rgba[src_off : src_off + sw * 4]
            write_png(out_dir / f"{prefix}_{names[row_i][col_i]}.png", sw, sh, sub)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--bg", required=True)
    parser.add_argument("--surface", required=True)
    parser.add_argument("--overlay", required=True)
    parser.add_argument("--border", required=True)
    parser.add_argument("--bright", required=True)
    parser.add_argument("--accent", required=True)
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    surface = parse_hex(args.surface)
    overlay = parse_hex(args.overlay)
    border = parse_hex(args.border)
    bright = parse_hex(args.bright)
    accent = parse_hex(args.accent)

    # 1. Floating sharp-edged obsidian glass panel (boot_menu & terminal-box)
    panel = render_box(
        width=36,
        height=36,
        radius=0.0,
        fill_rgb=surface,
        fill_alpha=0.82,
        border_rgb=border,
        border_alpha=0.90,
        border_width=1.2,
        top_highlight_rgb=accent,
        top_highlight_alpha=0.55,
    )
    slice_9(args.out, "panel", 36, 36, panel, 10, 10)

    # 2. Sharp selected boot entry bar with 3px left accent rail (matches Walker)
    select = render_box(
        width=32,
        height=28,
        radius=0.0,
        fill_rgb=accent,
        fill_alpha=0.16,
        border_rgb=accent,
        border_alpha=0.38,
        border_width=1.0,
        left_bar_rgb=accent,
        left_bar_width=3.0,
    )
    slice_9(args.out, "select", 32, 28, select, 8, 8)

    # 3. Razor-thin sharp progress bar track
    bar_track = render_box(
        width=16,
        height=6,
        radius=0.0,
        fill_rgb=overlay,
        fill_alpha=0.70,
        border_rgb=border,
        border_alpha=0.50,
        border_width=1.0,
    )
    slice_9(args.out, "bar", 16, 6, bar_track, 4, 2)

    # 4. Progress bar accent fill
    bar_fill = render_box(
        width=16,
        height=6,
        radius=0.0,
        fill_rgb=accent,
        fill_alpha=0.95,
    )
    slice_9(args.out, "bar_hl", 16, 6, bar_fill, 4, 2)

    # 5. Sharp minimal scrollbar thumb
    thumb = render_box(
        width=6,
        height=18,
        radius=0.0,
        fill_rgb=accent,
        fill_alpha=0.60,
    )
    slice_9(args.out, "thumb", 6, 18, thumb, 2, 4)


if __name__ == "__main__":
    main()
