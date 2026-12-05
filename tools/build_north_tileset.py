#!/usr/bin/env python3
"""Builds a rich 16-bit painted/shaded 16x16 tileset (256x48) for Vigilia do Norte
matching the cohesive 16-bit palette, ink outlines, and textures of Geada Rubra,
plus upgrades glowing combat VFX sprites (slash_arc.png, impact_ring.png).
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"

T = 16
COLS = 16
ROWS = 3

rng = random.Random(42)


def _tile_from_map(src: Image.Image, x: int, y: int, size: int = 24) -> Image.Image:
    patch = src.crop((x, y, x + size, y + size)).resize((T, T), Image.Resampling.LANCZOS)
    return patch.convert("RGBA")


def _make_seamless(tile: Image.Image) -> Image.Image:
    """Blends opposing 2px borders subtly so repeated 16x16 tiles flow organically."""
    w, h = tile.size
    src = tile.load()
    out = tile.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if x == 0 or x == w - 1:
                r2, g2, b2, _ = src[(x + w // 2) % w, y]
                r, g, b = (r * 2 + r2) // 3, (g * 2 + g2) // 3, (b * 2 + b2) // 3
            if y == 0 or y == h - 1:
                r2, g2, b2, _ = src[x, (y + h // 2) % h]
                r, g, b = (r * 2 + r2) // 3, (g * 2 + g2) // 3, (b * 2 + b2) // 3
            dst[x, y] = (r, g, b, a)
    return out


def cell() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def put(sheet: Image.Image, im: Image.Image, col: int, row: int) -> None:
    sheet.paste(im, (col * T, row * T))


def build_tileset() -> Image.Image:
    gmap = Image.open(SPRITES / "geada_rubra_map.png").convert("RGBA")
    sheet = Image.new("RGBA", (COLS * T, ROWS * T), (0, 0, 0, 0))

    # --- ROW 0: GROUND TILES (sampled & harmonised from painted 16-bit Geada Rubra!) ---
    # 0,1,2: Rich painted snow variants
    snow_coords = [(160, 382), (176, 396), (220, 390)]
    for v, (sx, sy) in enumerate(snow_coords):
        im = _make_seamless(_tile_from_map(gmap, sx, sy, 28))
        if v == 1:
            d = ImageDraw.Draw(im)
            d.arc((2, 4, 13, 12), 15, 165, fill=(138, 168, 202, 255))
            d.arc((3, 5, 12, 11), 20, 160, fill=(228, 240, 252, 255))
        elif v == 2:
            d = ImageDraw.Draw(im)
            d.ellipse((4, 6, 11, 10), fill=(224, 238, 252, 255))
            d.line((5, 11, 11, 11), fill=(132, 162, 198, 255))
        put(sheet, im, v, 0)

    # 3,4,5: Rich painted cobblestone variants
    cobble_coords = [(380, 412), (416, 428), (376, 332)]
    for v, (cx, cy) in enumerate(cobble_coords):
        im = _make_seamless(_tile_from_map(gmap, cx, cy, 26))
        if v == 2:
            d = ImageDraw.Draw(im)
            d.polygon([(0, 0), (6, 0), (4, 3), (0, 5)], fill=(208, 226, 244, 255))
            d.line((0, 5, 5, 2), fill=(142, 172, 206, 255))
        put(sheet, im, 3 + v, 0)

    # 6: Bridge horizontal / 7: Bridge vertical (detailed aged timber + iron studs + snow rail)
    for horiz, col_idx in ((True, 6), (False, 7)):
        im, d = cell()
        d.rectangle((0, 0, 15, 15), fill=(52, 36, 28, 255))
        for p in (0, 4, 8, 12):
            c_hi = (146, 108, 76, 255) if (p // 4) % 2 == 0 else (132, 96, 68, 255)
            c_mid = (112, 80, 56, 255)
            c_lo = (76, 52, 38, 255)
            if horiz:
                d.rectangle((p, 2, p + 2, 13), fill=c_mid)
                d.line((p, 2, p, 13), fill=c_hi)
                d.line((p + 2, 2, p + 2, 13), fill=c_lo)
                im.putpixel((p + 1, 3), (38, 30, 32, 255))
                im.putpixel((p + 1, 12), (38, 30, 32, 255))
            else:
                d.rectangle((2, p, 13, p + 2), fill=c_mid)
                d.line((2, p, 13, p), fill=c_hi)
                d.line((2, p + 2, 13, p + 2), fill=c_lo)
                im.putpixel((3, p + 1), (38, 30, 32, 255))
                im.putpixel((12, p + 1), (38, 30, 32, 255))
        if horiz:
            d.rectangle((0, 0, 15, 1), fill=(198, 218, 238, 255))
            d.line((0, 2, 15, 2), fill=(62, 74, 96, 255))
            d.rectangle((0, 14, 15, 15), fill=(86, 102, 126, 255))
        else:
            d.rectangle((0, 0, 1, 15), fill=(198, 218, 238, 255))
            d.line((2, 0, 2, 15), fill=(62, 74, 96, 255))
            d.rectangle((14, 0, 15, 15), fill=(86, 102, 126, 255))
        put(sheet, im, col_idx, 0)

    # 8: Glacial Chasm / 9: Frozen Ice Lake (sampled directly from Geada Rubra's ice lake!)
    chasm = ImageEnhance.Brightness(_tile_from_map(gmap, 310, 224, 30)).enhance(0.55)
    put(sheet, _make_seamless(chasm), 8, 0)
    lake = _make_seamless(_tile_from_map(gmap, 300, 220, 32))
    put(sheet, lake, 9, 0)

    # 10: Crater Dark Basalt (sampled from Geada Rubra mine arena!) / 11: Molten Reactor Fissure
    basalt = _make_seamless(_tile_from_map(gmap, 360, 132, 32))
    put(sheet, basalt, 10, 0)

    glow = basalt.copy()
    gd = ImageDraw.Draw(glow)
    # Organic cracked ember magma vein (connects smoothly along vertical/horizontal seams)
    pts = [(8, 0), (6, 4), (9, 8), (7, 12), (8, 15)]
    for i in range(len(pts) - 1):
        gd.line((pts[i], pts[i + 1]), fill=(120, 42, 26, 255), width=4)
        gd.line((pts[i], pts[i + 1]), fill=(214, 96, 36, 255), width=2)
        gd.line((pts[i], pts[i + 1]), fill=(255, 198, 92, 255), width=1)
    gd.line(((9, 8), (13, 6)), fill=(196, 84, 34, 255), width=1)
    gd.line(((6, 4), (3, 7)), fill=(196, 84, 34, 255), width=1)
    put(sheet, glow, 11, 0)

    # 12: Packed Snow Trail / 13: Rune Plaza Floor / 14: Royal Carpet / 15: Carved Stone Stairs
    trail = _make_seamless(_tile_from_map(gmap, 404, 308, 24))
    put(sheet, trail, 12, 0)

    rune_fl = basalt.copy()
    rd = ImageDraw.Draw(rune_fl)
    rd.rectangle((1, 1, 14, 14), outline=(92, 116, 152, 255))
    rd.ellipse((3, 3, 12, 12), outline=(64, 206, 244, 255), width=2)
    rd.ellipse((5, 5, 10, 10), outline=(172, 244, 255, 255))
    put(sheet, rune_fl, 13, 0)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(124, 34, 48, 255))
    d.rectangle((0, 0, 15, 2), fill=(228, 182, 78, 255))
    d.rectangle((0, 13, 15, 15), fill=(228, 182, 78, 255))
    for x in range(2, 15, 4):
        d.rectangle((x, 6, x + 1, 9), fill=(168, 52, 68, 255))
    put(sheet, im, 14, 0)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(52, 62, 80, 255))
    for y in (0, 4, 8, 12):
        d.rectangle((0, y, 15, y + 2), fill=(116, 132, 156, 255))
        d.line((0, y, 15, y), fill=(162, 180, 204, 255))
        d.line((0, y + 3, 15, y + 3), fill=(34, 40, 56, 255))
    put(sheet, im, 15, 0)

    # --- ROW 1: SOLID WALLS, GLACIAL CLIFFS, LAYERED PINES, NORDIC HOUSES ---
    # 0,1,2: Beveled Snow-Capped Stone Battlements
    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(48, 58, 78, 255))
    d.polygon([(0, 0), (15, 0), (15, 6), (11, 7), (6, 5), (0, 7)], fill=(216, 232, 248, 255))
    d.line((0, 7, 6, 5), fill=(154, 182, 214, 255))
    d.line((6, 5, 11, 7), fill=(154, 182, 214, 255))
    for x0, x1 in ((1, 6), (9, 14)):
        d.rectangle((x0, 8, x1, 14), fill=(92, 106, 130, 255))
        d.line((x0, 8, x1, 8), fill=(134, 150, 176, 255))
        d.line((x0, 14, x1, 14), fill=(34, 42, 58, 255))
    put(sheet, im, 0, 1)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(36, 44, 62, 255))
    for row_y, off in ((1, 0), (6, 4), (11, 0)):
        for bx in range(-4, 16, 8):
            x0, x1 = max(0, bx + off), min(15, bx + off + 6)
            if x1 > x0:
                d.rectangle((x0, row_y, x1, row_y + 3), fill=(84, 98, 122, 255))
                d.line((x0, row_y, x1, row_y), fill=(124, 140, 166, 255))
                d.line((x0, row_y + 3, x1, row_y + 3), fill=(52, 62, 82, 255))
    put(sheet, im, 1, 1)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(46, 56, 76, 255))
    d.polygon([(0, 0), (15, 0), (15, 5), (9, 4), (4, 6), (0, 4)], fill=(218, 234, 248, 255))
    d.line((5, 7, 10, 13), fill=(24, 30, 44, 255), width=2)
    d.line((6, 7, 11, 12), fill=(96, 112, 138, 255))
    put(sheet, im, 2, 1)

    # 3,4,5: Painted Glacial Ice Cliffs (sampled from Geada Rubra's crystal cliff!)
    put(sheet, _tile_from_map(gmap, 276, 198, 26), 3, 1)
    put(sheet, _tile_from_map(gmap, 558, 196, 28), 4, 1)
    put(sheet, _tile_from_map(gmap, 710, 196, 28), 5, 1)

    # 6,7: Lush Layered Snowy Evergreen Pine (ink outline + rich depth shading)
    im, d = cell()
    d.polygon([(8, 0), (14, 8), (2, 8)], fill=(14, 26, 34, 255))
    d.polygon([(8, 1), (13, 8), (3, 8)], fill=(26, 68, 66, 255))
    d.polygon([(8, 1), (11, 5), (5, 5)], fill=(224, 240, 252, 255))
    d.polygon([(8, 5), (15, 15), (1, 15)], fill=(14, 26, 34, 255))
    d.polygon([(8, 6), (14, 14), (2, 14)], fill=(22, 58, 58, 255))
    d.polygon([(8, 6), (12, 10), (4, 10)], fill=(198, 224, 244, 255))
    d.line((4, 11, 12, 11), fill=(116, 158, 188, 255))
    put(sheet, im, 6, 1)

    im, d = cell()
    d.polygon([(8, 0), (15, 11), (1, 11)], fill=(14, 26, 34, 255))
    d.polygon([(8, 1), (14, 10), (2, 10)], fill=(20, 52, 54, 255))
    d.polygon([(8, 1), (12, 6), (4, 6)], fill=(208, 230, 246, 255))
    d.line((3, 7, 13, 7), fill=(118, 160, 192, 255))
    d.rectangle((5, 11, 10, 15), fill=(32, 22, 18, 255))
    d.rectangle((6, 11, 9, 15), fill=(86, 54, 38, 255))
    d.line((7, 11, 7, 15), fill=(118, 78, 54, 255))
    put(sheet, im, 7, 1)

    # 8,9,10: Rich Nordic Timber Roof with Shingles & Thick Snow Overhang
    for idx in range(3):
        im, d = cell()
        d.rectangle((0, 0, 15, 15), fill=(58, 38, 34, 255))
        for ry in (6, 10, 13):
            d.line((0, ry, 15, ry), fill=(34, 22, 22, 255))
            for sx in range((ry % 4), 16, 4):
                d.rectangle((sx, ry + 1, min(15, sx + 2), min(15, ry + 2)), fill=(82, 54, 46, 255))
        d.polygon([(0, 0), (15, 0), (15, 7), (12, 9), (8, 6), (4, 8), (0, 6)], fill=(224, 238, 252, 255))
        d.line((0, 7, 4, 9), fill=(138, 170, 204, 255))
        d.line((4, 9, 8, 7), fill=(138, 170, 204, 255))
        d.line((8, 7, 12, 10), fill=(138, 170, 204, 255))
        d.line((12, 10, 15, 8), fill=(138, 170, 204, 255))
        if idx == 0:
            d.rectangle((0, 0, 1, 15), fill=(32, 22, 24, 255))
        elif idx == 2:
            d.rectangle((14, 0, 15, 15), fill=(32, 22, 24, 255))
        put(sheet, im, 8 + idx, 1)

    # 11: Framed Timber Wall / 12: Warm Glowing Multi-Pane Window / 13-14: Arched Door / 15: Fence
    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(98, 72, 54, 255))
    for y in (3, 7, 11):
        d.line((2, y, 13, y), fill=(76, 54, 40, 255))
    d.rectangle((0, 0, 2, 15), fill=(52, 36, 28, 255))
    d.rectangle((13, 0, 15, 15), fill=(52, 36, 28, 255))
    d.rectangle((0, 12, 15, 15), fill=(72, 84, 106, 255))
    d.line((0, 12, 15, 12), fill=(108, 124, 148, 255))
    put(sheet, im, 11, 1)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(98, 72, 54, 255))
    d.rectangle((2, 2, 13, 11), fill=(40, 28, 24, 255))
    d.rectangle((3, 3, 12, 10), fill=(255, 212, 102, 255))
    d.rectangle((4, 4, 11, 8), fill=(255, 242, 176, 255))
    d.line((7, 3, 7, 10), fill=(52, 34, 28, 255))
    d.line((3, 6, 12, 6), fill=(52, 34, 28, 255))
    d.rectangle((2, 11, 13, 12), fill=(198, 218, 238, 255))
    d.rectangle((0, 13, 15, 15), fill=(72, 84, 106, 255))
    put(sheet, im, 12, 1)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(98, 72, 54, 255))
    d.pieslice((1, 1, 14, 16), 180, 360, fill=(44, 30, 24, 255), outline=(26, 18, 16, 255))
    d.rectangle((2, 8, 13, 15), fill=(74, 48, 34, 255))
    d.line((7, 4, 7, 15), fill=(46, 30, 22, 255))
    put(sheet, im, 13, 1)

    im, d = cell()
    d.rectangle((0, 0, 15, 15), fill=(72, 84, 106, 255))
    d.rectangle((2, 0, 13, 15), fill=(74, 48, 34, 255), outline=(28, 18, 16, 255))
    d.line((7, 0, 7, 14), fill=(46, 30, 22, 255))
    d.rectangle((10, 6, 11, 8), fill=(248, 206, 94, 255))
    put(sheet, im, 14, 1)

    im, d = cell()
    d.rectangle((1, 4, 3, 14), fill=(68, 44, 30, 255))
    d.rectangle((12, 4, 14, 14), fill=(68, 44, 30, 255))
    d.rectangle((0, 6, 15, 8), fill=(128, 90, 60, 255))
    d.line((0, 6, 15, 6), fill=(166, 124, 86, 255))
    d.rectangle((0, 11, 15, 13), fill=(114, 78, 52, 255))
    d.line((1, 4, 3, 4), fill=(214, 232, 246, 255))
    d.line((12, 4, 14, 4), fill=(214, 232, 246, 255))
    put(sheet, im, 15, 1)

    # --- ROW 2: DECOR / PROPS ---
    # 0: Snowy boulder / 1: Warm iron lantern / 2: Tower banner / 3: Glowing ice crystal / 4: Brazier
    im, d = cell()
    d.ellipse((2, 5, 13, 14), fill=(68, 80, 102, 255), outline=(22, 28, 42, 255))
    d.arc((3, 6, 12, 11), 180, 360, fill=(220, 236, 250, 255), width=2)
    put(sheet, im, 0, 2)

    im, d = cell()
    d.rectangle((7, 5, 8, 15), fill=(36, 42, 56, 255))
    d.rectangle((4, 1, 11, 6), fill=(36, 42, 56, 255))
    d.rectangle((5, 2, 10, 5), fill=(255, 212, 92, 255))
    d.rectangle((6, 3, 9, 4), fill=(255, 248, 200, 255))
    put(sheet, im, 1, 2)

    im, d = cell()
    d.rectangle((2, 1, 13, 13), fill=(38, 84, 148, 255), outline=(232, 192, 86, 255))
    d.polygon([(3, 13), (8, 15), (12, 13)], fill=(38, 84, 148, 255))
    d.rectangle((6, 4, 9, 9), fill=(138, 236, 255, 255))
    put(sheet, im, 2, 2)

    im, d = cell()
    d.polygon([(8, 1), (13, 9), (10, 15), (5, 15), (3, 9)], fill=(66, 190, 236, 255), outline=(22, 54, 86, 255))
    d.polygon([(8, 2), (10, 9), (8, 13), (6, 9)], fill=(198, 248, 255, 255))
    put(sheet, im, 3, 2)

    im, d = cell()
    d.rectangle((3, 9, 12, 15), fill=(58, 64, 80, 255), outline=(22, 26, 38, 255))
    d.polygon([(3, 9), (8, 1), (12, 9)], fill=(255, 118, 38, 255))
    d.polygon([(5, 9), (8, 4), (10, 9)], fill=(255, 234, 124, 255))
    put(sheet, im, 4, 2)

    out_path = SPRITES / "north_tileset_16.png"
    sheet.save(out_path)
    print(f"SAVED {out_path} ({sheet.size[0]}x{sheet.size[1]})")
    return sheet


def upgrade_vfx_sprites() -> None:
    """Upgrades slash_arc.png (3 frames, 120x40) & impact_ring.png (4 frames, 160x40)
    with bright layered luminous 16-bit arcs and rings."""
    # Slash arc: 3 frames of 40x40 = 120x40
    sw, sh = 40, 40
    slash = Image.new("RGBA", (sw * 3, sh), (0, 0, 0, 0))
    for f in range(3):
        fr = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        r_outer = 15 + f * 2
        r_inner = 10 + f
        cx, cy = 15, 20
        ang_span = 72 + f * 12
        for deg in range(-ang_span, ang_span + 1, 2):
            rad = math.radians(deg)
            t = 1.0 - abs(deg) / float(ang_span)
            for rr in range(r_inner, r_outer + 1):
                x = int(round(cx + math.cos(rad) * rr))
                y = int(round(cy + math.sin(rad) * rr))
                if 0 <= x < sw and 0 <= y < sh:
                    norm_r = (rr - r_inner) / max(1.0, float(r_outer - r_inner))
                    if norm_r > 0.52 and t > 0.25:
                        col = (255, 255, 255, int(255 * min(1.0, t * 1.4)))
                    elif norm_r > 0.24:
                        col = (182, 240, 255, int(235 * min(1.0, t * 1.25)))
                    else:
                        col = (118, 206, 255, int(155 * t))
                    fr.putpixel((x, y), col)
        # Trailing sparks on combo 2 & 3
        if f >= 1:
            for sx, sy in ((28, 9), (32, 18), (27, 31)):
                d.rectangle((sx, sy, sx + 1, sy + 1), fill=(255, 250, 205, 235))
        slash.paste(fr, (f * sw, 0))
    slash.save(SPRITES / "slash_arc.png")

    # Impact ring: 4 frames of 40x40 = 160x40
    ring = Image.new("RGBA", (160, 40), (0, 0, 0, 0))
    for f in range(4):
        fr = Image.new("RGBA", (40, 40), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        rad = 6 + f * 4
        alpha_o = max(70, 245 - f * 52)
        alpha_i = max(45, 210 - f * 55)
        d.ellipse(
            (20 - rad, 20 - rad, 20 + rad, 20 + rad),
            outline=(255, 255, 255, alpha_o),
            width=max(1, 3 - f // 2),
        )
        if rad >= 8:
            d.ellipse(
                (20 - rad + 2, 20 - rad + 2, 20 + rad - 2, 20 + rad - 2),
                outline=(180, 238, 255, alpha_i),
                width=1,
            )
        ring.paste(fr, (f * 40, 0))
    ring.save(SPRITES / "impact_ring.png")
    print("VFX_SPRITES_UPGRADED_OK")


if __name__ == "__main__":
    build_tileset()
    upgrade_vfx_sprites()
