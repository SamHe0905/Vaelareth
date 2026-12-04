#!/usr/bin/env python3
"""Smart 16-bit pixel-art post-processor for Vaelareth (Chained Echoes / Sea of Stars style).
Takes generated master images, performs flood-fill magenta chroma-key removal with edge despill,
crops tightly, quantizes to clean 16-bit palettes with crisp binary alpha, adds grounded
elliptical drop-shadows to overworld sprites, and outputs Godot-ready PNGs.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
PORTRAITS = ROOT / "src" / "assets" / "portraits"


def is_magenta(r: int, g: int, b: int, tol: int = 55) -> bool:
    return r > 135 and b > 135 and g < 125 and (r - g) > tol and (b - g) > tol


def remove_magenta_bg(img: Image.Image) -> Image.Image:
    rgba = img.convert("RGBA")
    w, h = rgba.size
    pix = rgba.load()
    visited = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()

    # Seed flood-fill from border pixels + slightly inside
    for x in range(w):
        for y in (0, 1, h - 2, h - 1):
            r, g, b, _ = pix[x, y]
            if is_magenta(r, g, b, 45) and not visited[y][x]:
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, 1, w - 2, w - 1):
            r, g, b, _ = pix[x, y]
            if is_magenta(r, g, b, 45) and not visited[y][x]:
                visited[y][x] = True
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        pix[cx, cy] = (0, 0, 0, 0)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _ = pix[nx, ny]
                if is_magenta(r, g, b, 42):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Second pass: remove any enclosed bright-magenta holes (e.g. between legs/arms/wings)
    for y in range(h):
        for x in range(w):
            r, g, b, a = pix[x, y]
            if a > 0 and r > 185 and b > 185 and g < 85 and abs(r - b) < 55:
                pix[x, y] = (0, 0, 0, 0)

    # Third pass: 1-pixel fringe cleanup / despill on pixels touching transparency
    to_clear: list[tuple[int, int]] = []
    to_darken: list[tuple[int, int]] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = pix[x, y]
            if a == 0:
                continue
            touches_trans = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and pix[nx, ny][3] == 0:
                    touches_trans = True
                    break
            if touches_trans and (r - g > 28 and b - g > 28):
                if r > 125 and b > 125 and g < 115:
                    to_clear.append((x, y))
                else:
                    to_darken.append((x, y))

    for x, y in to_clear:
        pix[x, y] = (0, 0, 0, 0)
    for x, y in to_darken:
        pix[x, y] = (20, 26, 44, 255)

    return rgba


def quantize_preserve_alpha(img: Image.Image, colors: int = 32) -> Image.Image:
    rgba = img.convert("RGBA")
    w, h = rgba.size
    alpha = rgba.getchannel("A")
    # Crisp binary alpha
    bin_alpha = alpha.point(lambda a: 255 if a >= 140 else 0)
    rgb = rgba.convert("RGB")
    q = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.putalpha(bin_alpha)
    return q


def fit_sprite(
    cutout: Image.Image,
    target_w: int,
    target_h: int,
    pad: int = 2,
    colors: int = 32,
    add_shadow: bool = False,
    align_bottom: bool = True,
) -> Image.Image:
    bbox = cutout.getbbox()
    if bbox is None:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    cropped = cutout.crop(bbox)
    cw, ch = cropped.size
    avail_w = target_w - pad * 2
    avail_h = target_h - pad * 2 - (3 if add_shadow else 0)
    scale = min(avail_w / max(1, cw), avail_h / max(1, ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    resized = quantize_preserve_alpha(resized, colors=colors)

    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - nw) // 2
    oy = (target_h - nh - (2 if add_shadow else 0)) if align_bottom else (target_h - nh) // 2

    if add_shadow:
        sh = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
        d = ImageDraw.Draw(sh)
        sw = max(8, int(nw * 0.68))
        sx0 = (target_w - sw) // 2
        sy0 = target_h - 6
        d.ellipse((sx0, sy0, sx0 + sw, target_h - 1), fill=(12, 18, 34, 130))
        out = Image.alpha_composite(out, sh)

    out = Image.alpha_composite(out, _paste_rgba(target_w, target_h, resized, ox, oy))
    return out


def _paste_rgba(w: int, h: int, src: Image.Image, ox: int, oy: int) -> Image.Image:
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.paste(src, (ox, oy))
    return canvas


def split_2x2(img: Image.Image) -> tuple[Image.Image, Image.Image, Image.Image, Image.Image]:
    w, h = img.size
    mx, my = w // 2, h // 2
    return (
        img.crop((0, 0, mx, my)),
        img.crop((mx, 0, w, my)),
        img.crop((0, my, mx, h)),
        img.crop((mx, my, w, h)),
    )


def process_all(
    map_path: Path,
    portraits_path: Path,
    chars_path: Path,
    dragon_path: Path,
    props_path: Path,
) -> None:
    # 1. Painted Overworld Map (768x512 exact 3:2, 128 colors crisp 16-bit painterly look)
    m_img = Image.open(map_path).convert("RGB").resize((768, 512), Image.Resampling.LANCZOS)
    m_q = m_img.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    m_q.save(SPRITES / "geada_rubra_map.png")

    # 2. 4 Cutout Portraits (64x64 transparent busts, Chained Echoes style!)
    p_quads = split_2x2(Image.open(portraits_path))
    p_names = ("portrait_kaelen.png", "portrait_aldric.png", "portrait_kravok.png", "portrait_caldris.png")
    for quad, name in zip(p_quads, p_names):
        cut = remove_magenta_bg(quad)
        out = fit_sprite(cut, 64, 64, pad=1, colors=48, add_shadow=False, align_bottom=True)
        out.save(PORTRAITS / name)

    # 3. 4 Character Sprites (40x46 heroic Chained Echoes/CrossCode sprites with grounded shadow!)
    c_quads = split_2x2(Image.open(chars_path))
    c_names = ("kaelen_espadachim.png", "kaelen_guerreiro.png", "kaelen_arcanista.png", "aldric_sprite.png")
    for quad, name in zip(c_quads, c_names):
        cut = remove_magenta_bg(quad)
        out = fit_sprite(cut, 40, 46, pad=2, colors=40, add_shadow=True, align_bottom=True)
        out.save(SPRITES / name)

    # 4. Colossal Kravok-Veyr Boss Sprite (176x132 richly shaded Chained Echoes dragon!)
    d_cut = remove_magenta_bg(Image.open(dragon_path))
    d_out = fit_sprite(d_cut, 176, 132, pad=3, colors=64, add_shadow=False, align_bottom=False)
    d_out.save(SPRITES / "kravok_boss.png")

    # 5. Frost Wraith + Props (2x2)
    pr_quads = split_2x2(Image.open(props_path))
    fit_sprite(remove_magenta_bg(pr_quads[0]), 40, 44, pad=2, colors=36, add_shadow=True).save(
        SPRITES / "frost_wraith_sprite.png"
    )
    fit_sprite(remove_magenta_bg(pr_quads[1]), 32, 42, pad=2, colors=36, add_shadow=True).save(
        SPRITES / "checkpoint_sprite.png"
    )
    fit_sprite(remove_magenta_bg(pr_quads[2]), 26, 26, pad=2, colors=32, add_shadow=True).save(
        SPRITES / "crate_sprite.png"
    )
    fit_sprite(remove_magenta_bg(pr_quads[3]), 18, 22, pad=1, colors=28, add_shadow=True).save(
        SPRITES / "elixir_sprite.png"
    )
    print("PROCESS_ART_OK")


if __name__ == "__main__":
    import sys
    if len(sys.argv) != 6:
        raise SystemExit("Usage: process_art.py <map> <portraits> <chars> <dragon> <props>")
    process_all(*(Path(a) for a in sys.argv[1:6]))
