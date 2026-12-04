#!/usr/bin/env python3
"""Builds an original 16x16 pixel-art tileset (16 cols x 6 rows = 256x96)
for Vaelareth's Prologue (Vigilia do Norte) TileMapLayer:
  Row 0 (Ground): snow_0, snow_1, snow_2, cobble_0, cobble_1, cobble_2, bridge_h, bridge_v,
                  ice_chasm, ice_crack, crater_ash, crater_glow, dirt_path, rune_floor, rug_red, stairs
  Row 1 (Walls/Solid): wall_top, wall_front, wall_cracked, cliff_top, cliff_front, cliff_ice,
                       pine_top, pine_bot, house_roof_l, house_roof_m, house_roof_r,
                       house_wall, house_win, house_door_top, house_door_bot, fence_h
  Row 2 (Decor/Overlay): snow_tuft, rock_small, lantern_post, barrel, crate_prop, banner_tower,
                         crater_core_l, crater_core_r, ice_crystal, track_h, track_v,
                         flower_frost, torch_wall, shield_rack, arch_l, arch_r
"""

from __future__ import annotations

import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"

T = 16
COLS = 16
ROWS = 3

rng = random.Random(42)


def cell(sheet: Image.Image, col: int, row: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def put(sheet: Image.Image, im: Image.Image, col: int, row: int) -> None:
    sheet.paste(im, (col * T, row * T))


def build_tileset() -> Image.Image:
    sheet = Image.new("RGBA", (COLS * T, ROWS * T), (0, 0, 0, 0))

    # --- ROW 0: GROUND TILES ---
    # 0,1,2: Snow variants
    for v in range(3):
        im, d = cell(sheet, v, 0)
        d.rectangle((0, 0, 15, 15), fill=(198, 218, 236, 255))
        for _ in range(18):
            x, y = rng.randint(0, 15), rng.randint(0, 15)
            im.putpixel((x, y), (218, 234, 248, 255) if rng.random() > 0.45 else (166, 192, 218, 255))
        if v == 1:
            d.arc((2, 4, 12, 12), 0, 180, fill=(162, 188, 214, 255))
        elif v == 2:
            d.ellipse((4, 5, 10, 9), fill=(224, 238, 250, 255))
            d.line((5, 10, 11, 10), fill=(154, 180, 208, 255))
        put(sheet, im, v, 0)

    # 3,4,5: Tower Cobblestone variants
    for v in range(3):
        im, d = cell(sheet, 3 + v, 0)
        d.rectangle((0, 0, 15, 15), fill=(62, 72, 92, 255))
        stones = [
            (1, 1, 6, 6), (8, 1, 14, 6),
            (0, 8, 4, 14), (6, 8, 12, 14), (14, 8, 15, 14),
        ] if v != 1 else [
            (0, 1, 4, 6), (6, 1, 12, 6), (14, 1, 15, 6),
            (1, 8, 7, 14), (9, 8, 14, 14),
        ]
        for x0, y0, x1, y1 in stones:
            shade = (96, 108, 128, 255) if (x0 + y0 + v) % 2 == 0 else (84, 96, 116, 255)
            d.rectangle((x0, y0, x1, y1), fill=shade)
            d.line((x0, y0, x1, y0), fill=(122, 134, 156, 255))
        if v == 2:
            # Snow dusting on cobble corner
            d.polygon([(0, 0), (6, 0), (0, 5)], fill=(208, 224, 240, 255))
        put(sheet, im, 3 + v, 0)

    # 6: Bridge horizontal / 7: Bridge vertical (stone + timber planks)
    im, d = cell(sheet, 6, 0)
    d.rectangle((0, 0, 15, 15), fill=(96, 70, 52, 255))
    for x in (0, 4, 8, 12):
        d.rectangle((x, 1, x + 2, 14), fill=(124, 92, 68, 255))
        d.line((x + 3, 0, x + 3, 15), fill=(58, 40, 30, 255))
    d.rectangle((0, 0, 15, 1), fill=(148, 162, 182, 255))
    d.rectangle((0, 14, 15, 15), fill=(104, 118, 138, 255))
    put(sheet, im, 6, 0)

    im, d = cell(sheet, 7, 0)
    d.rectangle((0, 0, 15, 15), fill=(96, 70, 52, 255))
    for y in (0, 4, 8, 12):
        d.rectangle((1, y, 14, y + 2), fill=(124, 92, 68, 255))
        d.line((0, y + 3, 15, y + 3), fill=(58, 40, 30, 255))
    d.rectangle((0, 0, 1, 15), fill=(148, 162, 182, 255))
    d.rectangle((14, 0, 15, 15), fill=(104, 118, 138, 255))
    put(sheet, im, 7, 0)

    # 8: Ice Chasm (deep abyssal blue) / 9: Ice Crack
    im, d = cell(sheet, 8, 0)
    d.rectangle((0, 0, 15, 15), fill=(26, 48, 78, 255))
    d.line((2, 3, 13, 8), fill=(44, 78, 118, 255))
    d.line((1, 11, 10, 14), fill=(18, 34, 58, 255))
    put(sheet, im, 8, 0)

    im, d = cell(sheet, 9, 0)
    d.rectangle((0, 0, 15, 15), fill=(72, 132, 174, 255))
    d.line((1, 2, 7, 7), fill=(168, 224, 248, 255))
    d.line((7, 7, 14, 5), fill=(168, 224, 248, 255))
    d.line((7, 7, 10, 14), fill=(36, 76, 112, 255))
    put(sheet, im, 9, 0)

    # 10: Crater Ash / 11: Crater Glowing Fissure
    im, d = cell(sheet, 10, 0)
    d.rectangle((0, 0, 15, 15), fill=(52, 46, 58, 255))
    for _ in range(14):
        im.putpixel((rng.randint(0, 15), rng.randint(0, 15)), (74, 66, 82, 255))
    d.line((2, 6, 12, 11), fill=(34, 28, 40, 255))
    put(sheet, im, 10, 0)

    im, d = cell(sheet, 11, 0)
    d.rectangle((0, 0, 15, 15), fill=(48, 38, 52, 255))
    d.line((1, 2, 8, 8), fill=(218, 92, 42, 255), width=3)
    d.line((8, 8, 14, 13), fill=(218, 92, 42, 255), width=3)
    d.line((2, 3, 8, 8), fill=(255, 198, 88, 255), width=1)
    d.line((8, 8, 13, 12), fill=(255, 198, 88, 255), width=1)
    put(sheet, im, 11, 0)

    # 12: Packed Snow/Dirt Trail / 13: Rune Plaza Floor / 14: Carpet / 15: Stone Stairs
    im, d = cell(sheet, 12, 0)
    d.rectangle((0, 0, 15, 15), fill=(138, 148, 166, 255))
    for _ in range(16):
        im.putpixel((rng.randint(0, 15), rng.randint(0, 15)), (168, 182, 202, 255) if rng.random() > 0.5 else (112, 122, 142, 255))
    put(sheet, im, 12, 0)

    im, d = cell(sheet, 13, 0)
    d.rectangle((0, 0, 15, 15), fill=(68, 82, 108, 255))
    d.rectangle((1, 1, 14, 14), outline=(98, 120, 154, 255))
    d.ellipse((4, 4, 11, 11), outline=(74, 208, 238, 255))
    put(sheet, im, 13, 0)

    im, d = cell(sheet, 14, 0)
    d.rectangle((0, 0, 15, 15), fill=(118, 38, 48, 255))
    d.rectangle((0, 1, 15, 2), fill=(218, 174, 82, 255))
    d.rectangle((0, 13, 15, 14), fill=(218, 174, 82, 255))
    put(sheet, im, 14, 0)

    im, d = cell(sheet, 15, 0)
    d.rectangle((0, 0, 15, 15), fill=(76, 88, 108, 255))
    for y in (0, 4, 8, 12):
        d.rectangle((0, y, 15, y + 2), fill=(118, 132, 154, 255))
        d.line((0, y + 3, 15, y + 3), fill=(46, 54, 72, 255))
    put(sheet, im, 15, 0)

    # --- ROW 1: SOLID WALLS, CLIFFS, PINES, HOUSES ---
    # 0: Battlement Wall Top / 1: Stone Wall Front / 2: Snow-capped Wall
    im, d = cell(sheet, 0, 1)
    d.rectangle((0, 0, 15, 15), fill=(76, 88, 112, 255))
    d.rectangle((0, 0, 15, 5), fill=(208, 224, 240, 255))
    d.rectangle((1, 6, 6, 13), fill=(104, 118, 142, 255))
    d.rectangle((9, 6, 14, 13), fill=(104, 118, 142, 255))
    d.line((0, 15, 15, 15), fill=(32, 38, 54, 255))
    put(sheet, im, 0, 1)

    im, d = cell(sheet, 1, 1)
    d.rectangle((0, 0, 15, 15), fill=(52, 62, 82, 255))
    for row_y, off in ((1, 0), (6, 4), (11, 0)):
        for bx in range(-4, 16, 8):
            x0, x1 = max(0, bx + off), min(15, bx + off + 6)
            if x1 > x0:
                d.rectangle((x0, row_y, x1, row_y + 3), fill=(82, 94, 116, 255))
                d.line((x0, row_y, x1, row_y), fill=(108, 122, 146, 255))
    put(sheet, im, 1, 1)

    im, d = cell(sheet, 2, 1)
    d.rectangle((0, 0, 15, 15), fill=(58, 68, 88, 255))
    d.rectangle((0, 0, 15, 4), fill=(214, 230, 246, 255))
    d.line((4, 6, 9, 13), fill=(30, 36, 52, 255))
    put(sheet, im, 2, 1)

    # 3: Ice Cliff Top / 4: Ice Cliff Face / 5: Deep Glacial Rock
    im, d = cell(sheet, 3, 1)
    d.rectangle((0, 0, 15, 15), fill=(86, 122, 156, 255))
    d.polygon([(0, 0), (15, 0), (15, 9), (10, 11), (5, 8), (0, 10)], fill=(208, 226, 242, 255))
    d.line((0, 10, 5, 8), fill=(142, 178, 212, 255))
    put(sheet, im, 3, 1)

    im, d = cell(sheet, 4, 1)
    d.rectangle((0, 0, 15, 15), fill=(48, 76, 108, 255))
    d.polygon([(0, 0), (7, 0), (5, 15), (0, 15)], fill=(68, 106, 144, 255))
    d.polygon([(9, 0), (15, 0), (14, 15), (8, 15)], fill=(38, 62, 92, 255))
    d.line((7, 0, 6, 15), fill=(116, 172, 212, 255))
    put(sheet, im, 4, 1)

    im, d = cell(sheet, 5, 1)
    d.rectangle((0, 0, 15, 15), fill=(34, 52, 78, 255))
    d.polygon([(2, 14), (6, 4), (11, 14)], fill=(64, 108, 148, 255))
    d.polygon([(6, 4), (9, 14), (11, 14)], fill=(124, 188, 226, 255))
    put(sheet, im, 5, 1)

    # 6: Pine Tree Top / 7: Pine Tree Base (grounded on snow!)
    im, d = cell(sheet, 6, 1)
    d.polygon([(8, 0), (14, 9), (2, 9)], fill=(28, 64, 62, 255))
    d.polygon([(8, 5), (15, 15), (1, 15)], fill=(22, 52, 54, 255))
    d.polygon([(8, 1), (12, 6), (4, 6)], fill=(214, 232, 246, 255))
    d.polygon([(8, 6), (13, 11), (3, 11)], fill=(186, 214, 236, 255))
    put(sheet, im, 6, 1)

    im, d = cell(sheet, 7, 1)
    d.polygon([(8, 0), (15, 11), (1, 11)], fill=(24, 56, 56, 255))
    d.polygon([(8, 1), (13, 7), (3, 7)], fill=(198, 220, 238, 255))
    d.rectangle((6, 11, 9, 15), fill=(76, 48, 34, 255))
    d.line((7, 11, 7, 15), fill=(104, 68, 48, 255))
    put(sheet, im, 7, 1)

    # 8,9,10: House Roof (left, mid, right — timber + snow shingles)
    for idx in range(3):
        im, d = cell(sheet, 8 + idx, 1)
        d.rectangle((0, 0, 15, 15), fill=(68, 44, 38, 255))
        for y in (2, 7, 12):
            d.line((0, y, 15, y), fill=(46, 28, 26, 255))
        d.polygon([(0, 0), (15, 0), (15, 6), (11, 8), (6, 5), (0, 7)], fill=(216, 232, 246, 255))
        if idx == 0:
            d.rectangle((0, 0, 1, 15), fill=(44, 28, 24, 255))
        elif idx == 2:
            d.rectangle((14, 0, 15, 15), fill=(44, 28, 24, 255))
        put(sheet, im, 8 + idx, 1)

    # 11: House Timber Wall / 12: Warm Lit Window / 13: Door Top / 14: Door Bottom / 15: Fence
    im, d = cell(sheet, 11, 1)
    d.rectangle((0, 0, 15, 15), fill=(96, 72, 56, 255))
    d.rectangle((0, 0, 2, 15), fill=(62, 44, 34, 255))
    d.rectangle((13, 0, 15, 15), fill=(62, 44, 34, 255))
    d.rectangle((0, 13, 15, 15), fill=(72, 82, 102, 255))
    put(sheet, im, 11, 1)

    im, d = cell(sheet, 12, 1)
    d.rectangle((0, 0, 15, 15), fill=(96, 72, 56, 255))
    d.rectangle((3, 3, 12, 11), fill=(252, 206, 104, 255), outline=(48, 32, 26, 255))
    d.line((7, 3, 7, 11), fill=(48, 32, 26, 255))
    d.line((3, 7, 12, 7), fill=(48, 32, 26, 255))
    d.rectangle((0, 13, 15, 15), fill=(72, 82, 102, 255))
    put(sheet, im, 12, 1)

    im, d = cell(sheet, 13, 1)
    d.rectangle((0, 0, 15, 15), fill=(96, 72, 56, 255))
    d.pieslice((2, 2, 13, 16), 180, 360, fill=(54, 36, 28, 255), outline=(34, 22, 18, 255))
    d.rectangle((2, 8, 13, 15), fill=(68, 46, 34, 255))
    put(sheet, im, 13, 1)

    im, d = cell(sheet, 14, 1)
    d.rectangle((0, 0, 15, 15), fill=(72, 82, 102, 255))
    d.rectangle((2, 0, 13, 15), fill=(68, 46, 34, 255), outline=(34, 22, 18, 255))
    d.rectangle((10, 6, 11, 8), fill=(238, 198, 92, 255))
    put(sheet, im, 14, 1)

    im, d = cell(sheet, 15, 1)
    d.rectangle((1, 4, 3, 14), fill=(92, 62, 42, 255))
    d.rectangle((12, 4, 14, 14), fill=(92, 62, 42, 255))
    d.rectangle((0, 6, 15, 8), fill=(122, 86, 58, 255))
    d.rectangle((0, 11, 15, 13), fill=(112, 78, 52, 255))
    put(sheet, im, 15, 1)

    # --- ROW 2: DECOR / PROPS ---
    # 0: Snow rock / 1: Lantern Post / 2: Tower Banner / 3: Ice Crystal / 4: Brazier
    im, d = cell(sheet, 0, 2)
    d.ellipse((2, 6, 13, 14), fill=(76, 88, 108, 255), outline=(28, 34, 48, 255))
    d.arc((3, 7, 12, 12), 180, 360, fill=(212, 228, 244, 255), width=2)
    put(sheet, im, 0, 2)

    im, d = cell(sheet, 1, 2)
    d.rectangle((7, 4, 8, 15), fill=(48, 52, 66, 255))
    d.rectangle((5, 2, 10, 6), fill=(255, 206, 98, 255), outline=(42, 34, 32, 255))
    put(sheet, im, 1, 2)

    im, d = cell(sheet, 2, 2)
    d.rectangle((3, 1, 12, 13), fill=(44, 98, 156, 255), outline=(218, 182, 86, 255))
    d.polygon([(3, 13), (8, 15), (12, 13)], fill=(44, 98, 156, 255))
    d.rectangle((6, 4, 9, 9), fill=(122, 232, 255, 255))
    put(sheet, im, 2, 2)

    im, d = cell(sheet, 3, 2)
    d.polygon([(8, 1), (13, 9), (10, 15), (5, 15), (3, 9)], fill=(72, 194, 232, 255), outline=(28, 66, 98, 255))
    d.polygon([(8, 2), (10, 9), (8, 13), (6, 9)], fill=(184, 244, 255, 255))
    put(sheet, im, 3, 2)

    im, d = cell(sheet, 4, 2)
    d.rectangle((3, 9, 12, 15), fill=(68, 72, 86, 255), outline=(28, 30, 42, 255))
    d.polygon([(4, 9), (8, 2), (11, 9)], fill=(255, 128, 42, 255))
    d.polygon([(6, 9), (8, 5), (10, 9)], fill=(255, 224, 108, 255))
    put(sheet, im, 4, 2)

    out_path = SPRITES / "north_tileset_16.png"
    sheet.save(out_path)
    print(f"SAVED {out_path} ({sheet.size[0]}x{sheet.size[1]})")
    return sheet


if __name__ == "__main__":
    build_tileset()
