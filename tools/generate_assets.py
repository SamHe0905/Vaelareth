#!/usr/bin/env python3
"""Deterministic 16-bit pixel art & hybrid SPC700/YM2612 procedural audio generator
for Vaelareth: Vestigio do Terceiro Despertar (Act I - Geada Rubra).
Uses Pillow for crisp pixel art with selective outlines and Python stdlib (wave, struct, math) for audio.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "src" / "assets"
SPRITES = ASSETS / "sprites"
PORTRAITS = ASSETS / "portraits"
TILESETS = ASSETS / "tilesets"
SFX = ASSETS / "sfx"
MUSIC = ASSETS / "music"

# Cohesive 16-bit Vaelareth / Geada Rubra Palette (RGBA)
PAL = {
    "trans": (0, 0, 0, 0),
    # Selective outlines (no flat pure black)
    "out_navy": (18, 24, 42, 255),
    "out_slate": (28, 36, 54, 255),
    "out_brown": (46, 28, 22, 255),
    "out_gold": (68, 48, 20, 255),
    "out_ice": (22, 42, 68, 255),
    # Snow & Ice
    "snow_hi": (238, 246, 255, 255),
    "snow_mid": (205, 224, 242, 255),
    "snow_sh": (158, 184, 214, 255),
    "ice_hi": (146, 226, 248, 255),
    "ice_mid": (82, 168, 214, 255),
    "ice_sh": (44, 102, 152, 255),
    "ice_dk": (26, 56, 92, 255),
    # Stone & Metal
    "stone_hi": (132, 144, 162, 255),
    "stone_mid": (90, 102, 122, 255),
    "stone_sh": (56, 66, 84, 255),
    "stone_dk": (34, 42, 56, 255),
    "steel_hi": (162, 184, 208, 255),
    "steel_mid": (96, 120, 150, 255),
    "steel_sh": (54, 70, 96, 255),
    "graphite": (44, 50, 66, 255),
    # Wood & Rust
    "wood_hi": (146, 98, 66, 255),
    "wood_mid": (106, 66, 44, 255),
    "wood_sh": (68, 40, 28, 255),
    "rust_hi": (196, 86, 62, 255),
    "rust_mid": (146, 54, 42, 255),
    # Pine / Nature
    "pine_hi": (66, 118, 96, 255),
    "pine_mid": (40, 82, 70, 255),
    "pine_sh": (24, 52, 48, 255),
    # Skin & Hair
    "skin_hi": (248, 214, 190, 255),
    "skin_mid": (224, 178, 152, 255),
    "skin_sh": (176, 128, 108, 255),
    "blush": (222, 144, 138, 255),
    "hair_hi": (118, 108, 124, 255),
    "hair_mid": (74, 56, 56, 255),
    "hair_sh": (42, 34, 48, 255),
    # Gold / Ivory / Robe
    "ivory_hi": (246, 240, 224, 255),
    "ivory_mid": (214, 204, 184, 255),
    "ivory_sh": (162, 150, 132, 255),
    "gold_hi": (252, 224, 116, 255),
    "gold_mid": (214, 166, 54, 255),
    "gold_sh": (146, 102, 28, 255),
    "royal_blue": (46, 88, 172, 255),
    "royal_dk": (28, 52, 114, 255),
    # Runic / Core Glow
    "cyan_hi": (200, 252, 255, 255),
    "cyan_mid": (74, 224, 246, 255),
    "cyan_sh": (28, 136, 184, 255),
    "crimson_hi": (236, 78, 92, 255),
    "crimson_mid": (168, 36, 56, 255),
    "amber_hi": (255, 212, 108, 255),
    "amber_mid": (232, 134, 48, 255),
    "scarf_hi": (210, 216, 228, 255),
    "scarf_mid": (152, 160, 176, 255),
    "scarf_sh": (104, 112, 130, 255),
    "shadow": (14, 22, 38, 135),
}


def ensure_dirs() -> None:
    for d in (SPRITES, PORTRAITS, TILESETS, SFX, MUSIC):
        d.mkdir(parents=True, exist_ok=True)


def px(img: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def rect(img: Image.Image, x: int, y: int, w: int, h: int, col: tuple[int, int, int, int]) -> None:
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(img, xx, yy, col)


def add_selective_outline(
    img: Image.Image, outline_col: tuple[int, int, int, int], box: tuple[int, int, int, int] | None = None
) -> None:
    x0, y0, x1, y1 = box if box else (0, 0, img.width, img.height)
    src = img.copy()
    for y in range(y0, y1):
        for x in range(x0, x1):
            if src.getpixel((x, y))[3] == 0:
                has_opaque = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if x0 <= nx < x1 and y0 <= ny < y1:
                        if src.getpixel((nx, ny))[3] > 200:
                            has_opaque = True
                            break
                if has_opaque:
                    img.putpixel((x, y), outline_col)


def extrude_tile(tile: Image.Image) -> Image.Image:
    """Extrude 16x16 tile by 1px border -> 18x18 cell for seamless Godot TileSetAtlasSource."""
    out = Image.new("RGBA", (18, 18), PAL["trans"])
    out.paste(tile, (1, 1))
    # Top & bottom edges
    for x in range(16):
        out.putpixel((x + 1, 0), tile.getpixel((x, 0)))
        out.putpixel((x + 1, 17), tile.getpixel((x, 15)))
    # Left & right edges
    for y in range(16):
        out.putpixel((0, y + 1), tile.getpixel((0, y)))
        out.putpixel((17, y + 1), tile.getpixel((15, y)))
    # Corners
    out.putpixel((0, 0), tile.getpixel((0, 0)))
    out.putpixel((17, 0), tile.getpixel((15, 0)))
    out.putpixel((0, 17), tile.getpixel((0, 15)))
    out.putpixel((17, 17), tile.getpixel((15, 15)))
    return out


def generate_tileset() -> None:
    cols, rows = 8, 3
    atlas = Image.new("RGBA", (cols * 18, rows * 18), PAL["trans"])
    rng = random.Random(1616)

    def place(cx: int, cy: int, tile: Image.Image) -> None:
        atlas.paste(extrude_tile(tile), (cx * 18, cy * 18))

    # (0,0) Clean snow
    t = Image.new("RGBA", (16, 16), PAL["snow_mid"])
    for y in range(16):
        for x in range(16):
            v = (x * 7 + y * 13) % 19
            if v in (0, 1, 6):
                px(t, x, y, PAL["snow_hi"])
            elif v in (11, 17):
                px(t, x, y, PAL["snow_sh"])
    place(0, 0, t)

    # (1,0) Snow with wind ripples
    t = Image.new("RGBA", (16, 16), PAL["snow_mid"])
    for x in range(16):
        px(t, x, 3 + (x // 4) % 2, PAL["snow_hi"])
        px(t, x, 4 + (x // 4) % 2, PAL["snow_sh"])
        px(t, x, 11 + ((x + 2) // 4) % 2, PAL["snow_hi"])
        px(t, x, 12 + ((x + 2) // 4) % 2, PAL["snow_sh"])
    place(1, 0, t)

    # (2,0) Glacial Ice
    t = Image.new("RGBA", (16, 16), PAL["ice_mid"])
    for i in range(16):
        px(t, i, (i + 2) % 16, PAL["ice_hi"])
        px(t, (i + 7) % 16, i, PAL["ice_sh"])
    rect(t, 3, 5, 4, 2, PAL["ice_hi"])
    rect(t, 10, 11, 3, 2, PAL["ice_hi"])
    place(2, 0, t)

    # (3,0) Snowy Cobblestone Path
    t = Image.new("RGBA", (16, 16), PAL["stone_sh"])
    stones = [(1, 1, 6, 5), (8, 1, 7, 4), (1, 7, 5, 4), (7, 6, 8, 5), (1, 12, 7, 3), (9, 12, 6, 3)]
    for sx, sy, sw, sh in stones:
        rect(t, sx, sy, sw, sh, PAL["stone_mid"])
        rect(t, sx, sy, sw, 1, PAL["stone_hi"])
        px(t, sx, sy, PAL["snow_hi"])
    place(3, 0, t)

    # (4,0) Mine stone floor
    t = Image.new("RGBA", (16, 16), PAL["stone_dk"])
    for y in range(16):
        for x in range(16):
            if rng.random() < 0.25:
                px(t, x, y, PAL["stone_sh"])
            elif rng.random() < 0.08:
                px(t, x, y, PAL["stone_mid"])
    place(4, 0, t)

    # (5,0) Mine rail horizontal
    t = Image.new("RGBA", (16, 16), PAL["stone_dk"])
    for x in range(1, 16, 4):
        rect(t, x, 2, 2, 12, PAL["wood_mid"])
        rect(t, x, 2, 1, 12, PAL["wood_hi"])
    rect(t, 0, 4, 16, 2, PAL["steel_mid"])
    rect(t, 0, 4, 16, 1, PAL["steel_hi"])
    rect(t, 0, 10, 16, 2, PAL["steel_mid"])
    rect(t, 0, 10, 16, 1, PAL["steel_hi"])
    place(5, 0, t)

    # (6,0) Mine rail vertical
    t = Image.new("RGBA", (16, 16), PAL["stone_dk"])
    for y in range(1, 16, 4):
        rect(t, 2, y, 12, 2, PAL["wood_mid"])
        rect(t, 2, y, 12, 1, PAL["wood_hi"])
    rect(t, 4, 0, 2, 16, PAL["steel_mid"])
    rect(t, 4, 0, 1, 16, PAL["steel_hi"])
    rect(t, 10, 0, 2, 16, PAL["steel_mid"])
    rect(t, 10, 0, 1, 16, PAL["steel_hi"])
    place(6, 0, t)

    # (7,0) Runic Stone Platform
    t = Image.new("RGBA", (16, 16), PAL["stone_sh"])
    rect(t, 1, 1, 14, 14, PAL["stone_mid"])
    rect(t, 2, 2, 12, 12, PAL["stone_sh"])
    # Glowing cyan rune sigil
    for i in range(4, 12):
        px(t, i, 4, PAL["cyan_sh"])
        px(t, i, 11, PAL["cyan_sh"])
    px(t, 7, 6, PAL["cyan_mid"])
    px(t, 8, 6, PAL["cyan_mid"])
    px(t, 7, 7, PAL["cyan_hi"])
    px(t, 8, 8, PAL["cyan_mid"])
    px(t, 7, 9, PAL["cyan_mid"])
    place(7, 0, t)

    # ROW 1: SOLID WALLS / OBSTACLES
    # (0,1) Glacial Cliff Wall
    t = Image.new("RGBA", (16, 16), PAL["ice_dk"])
    rect(t, 0, 0, 16, 5, PAL["snow_hi"])
    rect(t, 0, 4, 16, 2, PAL["snow_sh"])
    rect(t, 0, 6, 16, 10, PAL["stone_sh"])
    for x in (2, 7, 12):
        rect(t, x, 6, 3, 8, PAL["ice_sh"])
        rect(t, x, 6, 1, 6, PAL["ice_mid"])
    rect(t, 0, 14, 16, 2, PAL["out_navy"])
    place(0, 1, t)

    # (1,1) Dark Mine Rock Wall
    t = Image.new("RGBA", (16, 16), PAL["out_navy"])
    rect(t, 0, 0, 16, 4, PAL["stone_mid"])
    rect(t, 0, 4, 16, 10, PAL["stone_dk"])
    for sx, sy in ((2, 5), (6, 8), (11, 6), (4, 11), (10, 11)):
        rect(t, sx, sy, 3, 2, PAL["stone_sh"])
        px(t, sx, sy, PAL["stone_mid"])
    rect(t, 0, 14, 16, 2, PAL["out_navy"])
    place(1, 1, t)

    # (2,1) Fortified Colony Timber & Iron Wall
    t = Image.new("RGBA", (16, 16), PAL["wood_sh"])
    for x in range(0, 16, 4):
        rect(t, x, 2, 3, 14, PAL["wood_mid"])
        rect(t, x, 2, 1, 14, PAL["wood_hi"])
    rect(t, 0, 0, 16, 3, PAL["snow_hi"])
    rect(t, 0, 6, 16, 2, PAL["steel_sh"])
    rect(t, 0, 12, 16, 2, PAL["rust_mid"])
    px(t, 2, 6, PAL["steel_hi"])
    px(t, 10, 6, PAL["steel_hi"])
    place(2, 1, t)

    # (3,1) Snow Boulder
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 2, 5, 12, 9, PAL["stone_sh"])
    rect(t, 3, 4, 10, 8, PAL["stone_mid"])
    rect(t, 4, 3, 8, 4, PAL["snow_hi"])
    rect(t, 3, 6, 10, 2, PAL["snow_mid"])
    add_selective_outline(t, PAL["out_navy"])
    place(3, 1, t)

    # (4,1) Honorable Age Runic Pillar
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 3, 1, 10, 14, PAL["stone_mid"])
    rect(t, 4, 1, 3, 14, PAL["stone_hi"])
    rect(t, 10, 1, 3, 14, PAL["stone_sh"])
    rect(t, 2, 1, 12, 2, PAL["steel_hi"])
    rect(t, 2, 13, 12, 2, PAL["steel_sh"])
    rect(t, 7, 4, 2, 7, PAL["cyan_mid"])
    px(t, 7, 5, PAL["cyan_hi"])
    add_selective_outline(t, PAL["out_navy"])
    place(4, 1, t)

    # (5,1) Mining Crate
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 2, 3, 12, 11, PAL["wood_mid"])
    rect(t, 2, 3, 12, 2, PAL["wood_hi"])
    rect(t, 2, 12, 12, 2, PAL["wood_sh"])
    rect(t, 2, 3, 2, 11, PAL["rust_mid"])
    rect(t, 12, 3, 2, 11, PAL["rust_mid"])
    rect(t, 4, 7, 8, 2, PAL["steel_sh"])
    add_selective_outline(t, PAL["out_brown"])
    place(5, 1, t)

    # (6,1) Glacial Crystal Cluster
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 6, 2, 4, 12, PAL["ice_mid"])
    rect(t, 7, 2, 2, 11, PAL["cyan_hi"])
    rect(t, 3, 6, 3, 8, PAL["ice_sh"])
    rect(t, 4, 6, 1, 7, PAL["ice_hi"])
    rect(t, 10, 5, 3, 9, PAL["ice_mid"])
    rect(t, 11, 5, 1, 8, PAL["ice_hi"])
    add_selective_outline(t, PAL["out_ice"])
    place(6, 1, t)

    # (7,1) Abyssal Ice Chasm
    t = Image.new("RGBA", (16, 16), PAL["out_navy"])
    rect(t, 0, 0, 16, 3, PAL["ice_dk"])
    for x in range(1, 15, 3):
        px(t, x, 5, PAL["ice_dk"])
        px(t, x + 1, 10, PAL["ice_dk"])
    place(7, 1, t)

    # ROW 2: DECORATION / PROPS
    # (0,2) Snowy Pine Top
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    for y in range(2, 16):
        half = min(6, 1 + (y - 2) // 2)
        rect(t, 8 - half, y, half * 2, 1, PAL["pine_mid"])
        if y % 3 == 0:
            rect(t, 8 - half, y, half * 2, 1, PAL["snow_hi"])
        else:
            rect(t, 8 - half, y, max(1, half - 1), 1, PAL["pine_hi"])
    add_selective_outline(t, PAL["out_navy"])
    place(0, 2, t)

    # (1,2) Snowy Pine Base
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    for y in range(0, 10):
        half = min(7, 4 + y // 3)
        rect(t, 8 - half, y, half * 2, 1, PAL["pine_mid"])
        if y in (2, 7):
            rect(t, 8 - half, y, half * 2, 1, PAL["snow_mid"])
    rect(t, 6, 10, 4, 5, PAL["wood_sh"])
    rect(t, 7, 10, 1, 5, PAL["wood_mid"])
    add_selective_outline(t, PAL["out_navy"])
    place(1, 2, t)

    # (2,2) Iron Lantern with Amber Flame
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 7, 6, 2, 9, PAL["steel_sh"])
    rect(t, 5, 14, 6, 2, PAL["steel_mid"])
    rect(t, 5, 2, 6, 5, PAL["steel_sh"])
    rect(t, 6, 3, 4, 3, PAL["amber_mid"])
    rect(t, 7, 3, 2, 2, PAL["amber_hi"])
    add_selective_outline(t, PAL["out_navy"])
    place(2, 2, t)

    # (3,2) Tower of Sages Banner
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 3, 1, 2, 14, PAL["steel_mid"])
    rect(t, 5, 2, 8, 9, PAL["royal_blue"])
    rect(t, 5, 2, 8, 2, PAL["gold_mid"])
    rect(t, 8, 5, 2, 3, PAL["gold_hi"])
    rect(t, 6, 11, 6, 2, PAL["royal_dk"])
    add_selective_outline(t, PAL["out_navy"])
    place(3, 2, t)

    # (4,2) Ground Glowing Runes
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    for x, y in ((4, 5), (5, 4), (6, 5), (7, 6), (8, 5), (9, 4), (10, 5), (7, 8), (7, 9), (6, 10), (8, 10)):
        px(t, x, y, PAL["cyan_mid"])
    px(t, 7, 6, PAL["cyan_hi"])
    px(t, 7, 8, PAL["cyan_hi"])
    place(4, 2, t)

    # (5,2) Frozen Snow Bush
    t = Image.new("RGBA", (16, 16), PAL["trans"])
    rect(t, 3, 7, 10, 6, PAL["pine_sh"])
    rect(t, 4, 6, 8, 5, PAL["pine_mid"])
    rect(t, 5, 5, 6, 3, PAL["snow_hi"])
    add_selective_outline(t, PAL["out_navy"])
    place(5, 2, t)

    atlas.save(TILESETS / "geada_rubra_tileset.png")


def draw_kaelen_frame(
    direction: str, action: str, frame_idx: int
) -> Image.Image:
    """32x32 16-bit sprite of Kaelen (Espadachim Arcano) with selective navy outline."""
    img = Image.new("RGBA", (32, 32), PAL["trans"])
    bob = 1 if (action == "idle" and frame_idx == 1) else 0
    step = 0
    if action == "walk":
        step = -1 if frame_idx == 0 else 1
    elif action == "dash":
        step = 2

    # Ground shadow
    rect(img, 10, 27, 12, 3, PAL["shadow"])

    # Legs / boots
    l_leg_y = 22 + (1 if step < 0 else 0)
    r_leg_y = 22 + (1 if step > 0 else 0)
    rect(img, 12, l_leg_y, 3, 6, PAL["graphite"])
    rect(img, 17, r_leg_y, 3, 6, PAL["graphite"])
    rect(img, 12, l_leg_y + 3, 3, 3, PAL["steel_sh"])
    rect(img, 17, r_leg_y + 3, 3, 3, PAL["steel_sh"])
    px(img, 12, l_leg_y + 3, PAL["steel_hi"])
    px(img, 17, r_leg_y + 3, PAL["steel_hi"])

    # Torso (Battlesuit graphite + steel chest plate)
    ty = 14 + bob
    rect(img, 11, ty, 10, 9, PAL["graphite"])
    rect(img, 12, ty + 1, 8, 5, PAL["steel_mid"])
    rect(img, 13, ty + 1, 6, 2, PAL["steel_hi"])
    # Belt with cyan Core buckle
    rect(img, 11, ty + 7, 10, 2, PAL["wood_sh"])
    rect(img, 15, ty + 7, 2, 2, PAL["cyan_mid"])

    # Left shoulder asymmetric armor plate
    if direction in ("down", "left"):
        rect(img, 9, ty, 4, 4, PAL["steel_mid"])
        rect(img, 9, ty, 3, 2, PAL["steel_hi"])
    else:
        rect(img, 19, ty, 4, 4, PAL["steel_mid"])
        rect(img, 20, ty, 3, 2, PAL["steel_hi"])

    # Flowing grey scarf (animated tail)
    rect(img, 12, ty - 1, 8, 2, PAL["scarf_hi"])
    tail_x = 8 if direction != "left" else 20
    tail_shift = 1 if frame_idx == 1 or action == "dash" else 0
    rect(img, tail_x - tail_shift, ty, 3, 4, PAL["scarf_mid"])
    rect(img, tail_x - 1 - tail_shift, ty + 3, 2, 3, PAL["scarf_sh"])

    # Arms + glowing cyan rune on right forearm
    rect(img, 9, ty + 3, 2, 5, PAL["graphite"])
    rect(img, 21, ty + 3, 2, 5, PAL["graphite"])
    px(img, 21, ty + 5, PAL["cyan_mid"])
    px(img, 21, ty + 6, PAL["cyan_hi"])

    # Katana + Force Orb
    if action == "attack":
        if direction == "right":
            rect(img, 22, ty + 2, 9, 2, PAL["steel_hi"])
            rect(img, 24, ty + 1, 6, 1, PAL["cyan_hi"])
        elif direction == "left":
            rect(img, 1, ty + 2, 9, 2, PAL["steel_hi"])
            rect(img, 2, ty + 1, 6, 1, PAL["cyan_hi"])
        elif direction == "up":
            rect(img, 19, 3, 2, 10, PAL["steel_hi"])
            rect(img, 18, 4, 1, 7, PAL["cyan_hi"])
        else:
            rect(img, 11, ty + 6, 10, 2, PAL["steel_hi"])
            rect(img, 12, ty + 8, 8, 1, PAL["cyan_hi"])
    else:
        # Katana at hip + floating orb on left glove
        if direction == "right":
            rect(img, 22, ty + 1, 2, 8, PAL["steel_hi"])
        elif direction == "left":
            rect(img, 8, ty + 1, 2, 8, PAL["steel_hi"])
        else:
            rect(img, 22, ty + 2, 2, 8, PAL["steel_hi"])
        # Floating cyan-gold Force Orb
        orb_y = ty + 2 + (0 if frame_idx == 0 else -1)
        rect(img, 6, orb_y, 3, 3, PAL["cyan_mid"])
        px(img, 7, orb_y + 1, PAL["cyan_hi"])

    # Head (4-direction readable 16-bit head)
    hy = 5 + bob
    rect(img, 11, hy, 10, 9, PAL["skin_mid"])
    rect(img, 12, hy + 1, 8, 6, PAL["skin_hi"])
    # Hair (layered dark brown with cool silver highlight)
    rect(img, 10, hy - 1, 12, 4, PAL["hair_mid"])
    rect(img, 11, hy - 2, 10, 2, PAL["hair_sh"])
    rect(img, 12, hy - 1, 5, 1, PAL["hair_hi"])
    rect(img, 10, hy + 2, 2, 5, PAL["hair_sh"])
    rect(img, 20, hy + 2, 2, 5, PAL["hair_sh"])

    if direction == "up":
        rect(img, 11, hy, 10, 8, PAL["hair_mid"])
        rect(img, 12, hy + 1, 8, 3, PAL["hair_sh"])
        rect(img, 13, hy, 4, 1, PAL["hair_hi"])
    elif direction == "down":
        # Bangs + silver-cyan eyes + subtle scar
        rect(img, 15, hy + 2, 3, 2, PAL["hair_mid"])
        rect(img, 12, hy + 4, 2, 2, PAL["steel_hi"])
        px(img, 13, hy + 5, PAL["cyan_mid"])
        rect(img, 18, hy + 4, 2, 2, PAL["steel_hi"])
        px(img, 18, hy + 5, PAL["cyan_mid"])
        px(img, 12, hy + 7, PAL["blush"])
    elif direction == "right":
        rect(img, 10, hy + 1, 5, 7, PAL["hair_mid"])
        rect(img, 17, hy + 4, 2, 2, PAL["steel_hi"])
        px(img, 18, hy + 5, PAL["cyan_mid"])
    elif direction == "left":
        rect(img, 17, hy + 1, 5, 7, PAL["hair_mid"])
        rect(img, 13, hy + 4, 2, 2, PAL["steel_hi"])
        px(img, 13, hy + 5, PAL["cyan_mid"])

    add_selective_outline(img, PAL["out_navy"], (0, 0, 32, 27))
    return img


def generate_kaelen_sheet() -> None:
    dirs = ("down", "up", "left", "right")
    cols = [("idle", 0), ("idle", 1), ("walk", 0), ("walk", 1), ("attack", 0), ("dash", 0)]
    sheet = Image.new("RGBA", (32 * len(cols), 32 * len(dirs)), PAL["trans"])
    for r, d in enumerate(dirs):
        for c, (act, idx) in enumerate(cols):
            sheet.paste(draw_kaelen_frame(d, act, idx), (c * 32, r * 32))
    sheet.save(SPRITES / "kaelen_sheet.png")


def generate_aldric_sheet() -> None:
    sheet = Image.new("RGBA", (64, 32), PAL["trans"])
    for f in range(2):
        img = Image.new("RGBA", (32, 32), PAL["trans"])
        bob = f
        rect(img, 9, 27, 14, 3, PAL["shadow"])
        # Ceremonial ivory & gold robe
        rect(img, 10, 14 + bob, 12, 13, PAL["ivory_mid"])
        rect(img, 11, 14 + bob, 10, 12, PAL["ivory_hi"])
        rect(img, 14, 15 + bob, 4, 12, PAL["royal_blue"])
        rect(img, 15, 16 + bob, 2, 10, PAL["gold_mid"])
        # Gold shoulder pauldrons & crescent collar
        rect(img, 8, 12 + bob, 5, 4, PAL["gold_mid"])
        rect(img, 9, 12 + bob, 3, 2, PAL["gold_hi"])
        rect(img, 19, 12 + bob, 5, 4, PAL["gold_mid"])
        rect(img, 20, 12 + bob, 3, 2, PAL["gold_hi"])
        rect(img, 10, 8 + bob, 12, 4, PAL["gold_sh"])
        # Head + long white hair & beard with gold rings
        rect(img, 11, 5 + bob, 10, 8, PAL["skin_mid"])
        rect(img, 12, 6 + bob, 8, 5, PAL["skin_hi"])
        rect(img, 10, 4 + bob, 12, 3, PAL["snow_hi"])
        rect(img, 12, 11 + bob, 8, 6, PAL["snow_hi"])
        rect(img, 13, 13 + bob, 6, 5, PAL["snow_mid"])
        rect(img, 14, 14 + bob, 4, 1, PAL["gold_hi"])
        # Eyes: left ice-blue, right glowing sapphire Core Eye
        px(img, 13, 9 + bob, PAL["ice_mid"])
        rect(img, 17, 8 + bob, 2, 2, PAL["gold_hi"])
        px(img, 18, 9 + bob, PAL["cyan_hi"])
        # Golden staff with spinning sapphire crystal
        rect(img, 25, 6 + bob, 2, 21, PAL["gold_mid"])
        rect(img, 24, 3 + (1 - f), 4, 4, PAL["cyan_mid"])
        px(img, 25, 4 + (1 - f), PAL["cyan_hi"])
        add_selective_outline(img, PAL["out_gold"], (0, 0, 32, 27))
        sheet.paste(img, (f * 32, 0))
    sheet.save(SPRITES / "aldric_sheet.png")


def generate_frost_wraith_sheet() -> None:
    sheet = Image.new("RGBA", (128, 32), PAL["trans"])
    for f in range(4):
        img = Image.new("RGBA", (32, 32), PAL["trans"])
        float_y = (0, -2, -1, 1)[f]
        rect(img, 10, 27, 12, 3, PAL["shadow"])
        # Tattered frost cloak
        rect(img, 9, 13 + float_y, 14, 12, PAL["ice_dk"])
        rect(img, 10, 12 + float_y, 12, 10, PAL["ice_sh"])
        rect(img, 12, 12 + float_y, 8, 6, PAL["ice_mid"])
        # Jagged lower hem
        for x in (9, 13, 17, 21):
            rect(img, x, 24 + float_y, 2, 3, PAL["ice_dk"])
        # Hood & cracked ice mask
        rect(img, 10, 4 + float_y, 12, 9, PAL["ice_dk"])
        rect(img, 12, 6 + float_y, 8, 6, PAL["snow_mid"])
        rect(img, 13, 6 + float_y, 6, 4, PAL["snow_hi"])
        # Glowing cyan eyes
        rect(img, 13, 8 + float_y, 2, 2, PAL["cyan_hi"])
        rect(img, 17, 8 + float_y, 2, 2, PAL["cyan_hi"])
        # Crystal claws (extended on frame 3 attack)
        reach = 3 if f == 3 else 0
        rect(img, 6 - reach, 15 + float_y, 4, 3, PAL["ice_hi"])
        rect(img, 22 + reach, 15 + float_y, 4, 3, PAL["ice_hi"])
        if f == 3:
            rect(img, 5 - reach, 14 + float_y, 2, 5, PAL["cyan_hi"])
            rect(img, 25 + reach, 14 + float_y, 2, 5, PAL["cyan_hi"])
        add_selective_outline(img, PAL["out_ice"], (0, 0, 32, 27))
        sheet.paste(img, (f * 32, 0))
    sheet.save(SPRITES / "frost_wraith_sheet.png")


def generate_kravok_veyr_parts() -> None:
    """Multi-part articulated 16-bit glacial dragon boss (Kravok-Veyr)."""
    # Body (64x48)
    body = Image.new("RGBA", (64, 48), PAL["trans"])
    d = ImageDraw.Draw(body)
    d.ellipse((10, 8, 54, 42), fill=PAL["ice_dk"])
    d.ellipse((14, 10, 50, 38), fill=PAL["stone_sh"])
    d.ellipse((18, 12, 46, 34), fill=PAL["steel_mid"])
    # Chest ice core glowing rune
    d.polygon([(32, 16), (38, 24), (32, 34), (26, 24)], fill=PAL["cyan_mid"])
    d.polygon([(32, 19), (35, 24), (32, 30), (29, 24)], fill=PAL["cyan_hi"])
    # Dorsal ice ridges
    for x in (22, 32, 42):
        d.polygon([(x, 4), (x + 3, 12), (x - 3, 12)], fill=PAL["ice_hi"])
    add_selective_outline(body, PAL["out_navy"])
    body.save(SPRITES / "kravok_body.png")

    # Head (44x36)
    head = Image.new("RGBA", (44, 36), PAL["trans"])
    d = ImageDraw.Draw(head)
    # Curved glacial horns
    d.polygon([(6, 2), (16, 10), (12, 15)], fill=PAL["snow_hi"])
    d.polygon([(38, 2), (28, 10), (32, 15)], fill=PAL["snow_hi"])
    # Skull & snout
    d.polygon([(12, 8), (32, 8), (36, 20), (28, 32), (16, 32), (8, 20)], fill=PAL["stone_sh"])
    d.polygon([(15, 10), (29, 10), (32, 20), (26, 29), (18, 29), (12, 20)], fill=PAL["steel_mid"])
    d.polygon([(18, 12), (26, 12), (24, 26), (20, 26)], fill=PAL["steel_hi"])
    # Glowing eyes & icy jaw fissures
    rect(head, 14, 17, 4, 2, PAL["cyan_hi"])
    rect(head, 26, 17, 4, 2, PAL["cyan_hi"])
    rect(head, 19, 27, 6, 3, PAL["cyan_mid"])
    rect(head, 20, 28, 4, 2, PAL["cyan_hi"])
    add_selective_outline(head, PAL["out_navy"])
    head.save(SPRITES / "kravok_head.png")

    # Wing Left (60x44) — Right wing mirrors horizontally in Godot
    wing = Image.new("RGBA", (60, 44), PAL["trans"])
    d = ImageDraw.Draw(wing)
    # Wing membrane
    d.polygon([(56, 20), (16, 4), (4, 22), (14, 38), (28, 30), (42, 36), (54, 28)], fill=PAL["ice_dk"])
    d.polygon([(52, 20), (18, 8), (10, 22), (18, 32), (30, 26), (44, 30)], fill=PAL["ice_sh"])
    # Glowing draconic runes on membrane
    rect(wing, 22, 18, 8, 2, PAL["cyan_mid"])
    rect(wing, 34, 22, 6, 2, PAL["cyan_mid"])
    # Wing bone ridge + ice claw spur
    d.line([(56, 18), (16, 4), (4, 22)], fill=PAL["steel_hi"], width=3)
    d.polygon([(12, 2), (20, 4), (16, 10)], fill=PAL["snow_hi"])
    add_selective_outline(wing, PAL["out_navy"])
    wing.save(SPRITES / "kravok_wing.png")

    # Tail (48x24)
    tail = Image.new("RGBA", (48, 24), PAL["trans"])
    d = ImageDraw.Draw(tail)
    d.polygon([(24, 2), (30, 14), (24, 22), (18, 14)], fill=PAL["stone_sh"])
    d.polygon([(24, 4), (28, 14), (24, 20), (20, 14)], fill=PAL["ice_mid"])
    d.polygon([(24, 14), (32, 22), (24, 19), (16, 22)], fill=PAL["ice_hi"])
    add_selective_outline(tail, PAL["out_navy"])
    tail.save(SPRITES / "kravok_tail.png")

    # Ground shadow (96x32)
    sh = Image.new("RGBA", (96, 32), PAL["trans"])
    d = ImageDraw.Draw(sh)
    d.ellipse((6, 4, 90, 28), fill=(12, 18, 32, 120))
    sh.save(SPRITES / "kravok_shadow.png")

    # Frost Bolt projectile (16x16)
    bolt = Image.new("RGBA", (16, 16), PAL["trans"])
    d = ImageDraw.Draw(bolt)
    d.ellipse((2, 2, 14, 14), fill=PAL["ice_mid"])
    d.ellipse((4, 4, 12, 12), fill=PAL["cyan_mid"])
    d.ellipse((6, 6, 10, 10), fill=PAL["cyan_hi"])
    add_selective_outline(bolt, PAL["out_ice"])
    bolt.save(SPRITES / "frost_bolt.png")


def generate_props_and_vfx() -> None:
    # Word Wall (2 frames: 0=dormant, 1=awakened glow) -> 128x48
    ww = Image.new("RGBA", (128, 48), PAL["trans"])
    for f in range(2):
        tile = Image.new("RGBA", (64, 48), PAL["trans"])
        d = ImageDraw.Draw(tile)
        # Carved ancient stone arch
        d.polygon([(6, 44), (10, 12), (22, 4), (42, 4), (54, 12), (58, 44)], fill=PAL["stone_dk"])
        d.polygon([(10, 42), (14, 14), (24, 7), (40, 7), (50, 14), (54, 42)], fill=PAL["stone_sh"])
        d.polygon([(16, 40), (19, 16), (26, 10), (38, 10), (45, 16), (48, 40)], fill=PAL["stone_mid"])
        # Snow cap
        rect(tile, 20, 4, 24, 4, PAL["snow_hi"])
        rect(tile, 12, 10, 8, 3, PAL["snow_mid"])
        rect(tile, 44, 10, 8, 3, PAL["snow_mid"])
        # Draconic Runes
        r_col = PAL["cyan_hi"] if f == 1 else PAL["cyan_sh"]
        r_glow = PAL["gold_hi"] if f == 1 else PAL["ice_dk"]
        for rx in (22, 30, 38):
            rect(tile, rx, 17, 4, 16, r_glow)
            rect(tile, rx + 1, 18, 2, 14, r_col)
            rect(tile, rx - 1, 21, 6, 2, r_col)
            rect(tile, rx, 27, 5, 2, r_col)
        add_selective_outline(tile, PAL["out_navy"])
        ww.paste(tile, (f * 64, 0))
    ww.save(SPRITES / "word_wall.png")

    # Checkpoint Core Crystal (2 frames -> 48x32)
    cp = Image.new("RGBA", (48, 32), PAL["trans"])
    for f in range(2):
        tile = Image.new("RGBA", (24, 32), PAL["trans"])
        d = ImageDraw.Draw(tile)
        rect(tile, 4, 24, 16, 6, PAL["stone_sh"])
        rect(tile, 6, 22, 12, 4, PAL["steel_mid"])
        dy = -2 if f == 1 else 0
        c_mid = PAL["gold_mid"] if f == 1 else PAL["cyan_mid"]
        c_hi = PAL["gold_hi"] if f == 1 else PAL["cyan_hi"]
        d.polygon([(12, 4 + dy), (18, 13 + dy), (12, 21 + dy), (6, 13 + dy)], fill=c_mid)
        d.polygon([(12, 6 + dy), (15, 13 + dy), (12, 18 + dy), (9, 13 + dy)], fill=c_hi)
        add_selective_outline(tile, PAL["out_navy"])
        cp.paste(tile, (f * 24, 0))
    cp.save(SPRITES / "checkpoint_crystal.png")

    # Core Shard Pickup (4 frames -> 64x16)
    cs = Image.new("RGBA", (64, 16), PAL["trans"])
    widths = (5, 4, 2, 4)
    for f, w in enumerate(widths):
        tile = Image.new("RGBA", (16, 16), PAL["trans"])
        d = ImageDraw.Draw(tile)
        d.polygon([(8, 2), (8 + w, 8), (8, 14), (8 - w, 8)], fill=PAL["cyan_mid"])
        d.polygon([(8, 4), (8 + max(1, w - 2), 8), (8, 12), (8 - max(1, w - 2), 8)], fill=PAL["cyan_hi"])
        add_selective_outline(tile, PAL["out_ice"])
        cs.paste(tile, (f * 16, 0))
    cs.save(SPRITES / "core_shard.png")

    # Slash Arc VFX (3 frames -> 96x32)
    sl = Image.new("RGBA", (96, 32), PAL["trans"])
    for f in range(3):
        tile = Image.new("RGBA", (32, 32), PAL["trans"])
        d = ImageDraw.Draw(tile)
        col_outer = PAL["cyan_mid"] if f < 2 else PAL["gold_mid"]
        col_inner = PAL["cyan_hi"] if f < 2 else PAL["gold_hi"]
        d.arc((2, 2, 30, 30), start=300, end=60, fill=col_outer, width=5 - f)
        d.arc((5, 5, 27, 27), start=310, end=50, fill=col_inner, width=3 - (f // 2))
        sl.paste(tile, (f * 32, 0))
    sl.save(SPRITES / "slash_arc.png")


def generate_portraits() -> None:
    # 1. Kaelen Portrait 64x64
    p = Image.new("RGBA", (64, 64), PAL["out_navy"])
    d = ImageDraw.Draw(p)
    # Subtle icy backdrop
    rect(p, 2, 2, 60, 60, PAL["ice_dk"])
    rect(p, 4, 4, 56, 56, PAL["stone_dk"])
    # Shoulders & Battlesuit + asymmetric left pauldron
    d.polygon([(8, 62), (14, 44), (50, 44), (56, 62)], fill=PAL["graphite"])
    d.polygon([(18, 46), (46, 46), (48, 62), (16, 62)], fill=PAL["steel_mid"])
    rect(p, 8, 42, 14, 10, PAL["steel_hi"])
    rect(p, 10, 45, 10, 6, PAL["steel_mid"])
    # Scarf around neck
    rect(p, 18, 40, 28, 8, PAL["scarf_mid"])
    rect(p, 20, 41, 24, 4, PAL["scarf_hi"])
    # Neck & angular face
    rect(p, 26, 34, 12, 8, PAL["skin_sh"])
    d.polygon([(20, 16), (44, 16), (44, 32), (36, 40), (28, 40), (20, 32)], fill=PAL["skin_mid"])
    d.polygon([(22, 18), (42, 18), (42, 31), (35, 38), (29, 38), (22, 31)], fill=PAL["skin_hi"])
    # Subtle cold blush & diagonal scar on left cheek
    rect(p, 23, 30, 4, 2, PAL["blush"])
    rect(p, 37, 30, 4, 2, PAL["blush"])
    d.line([(23, 29), (27, 33)], fill=PAL["rust_hi"], width=1)
    # Silver-grey eyes with 1x1 cyan center glow
    rect(p, 23, 25, 6, 3, PAL["out_navy"])
    rect(p, 24, 25, 4, 3, PAL["steel_hi"])
    px(p, 26, 26, PAL["cyan_hi"])
    rect(p, 35, 25, 6, 3, PAL["out_navy"])
    rect(p, 36, 25, 4, 3, PAL["steel_hi"])
    px(p, 37, 26, PAL["cyan_hi"])
    # Eyebrows & mouth
    rect(p, 23, 22, 6, 2, PAL["hair_sh"])
    rect(p, 35, 22, 6, 2, PAL["hair_sh"])
    rect(p, 29, 35, 6, 1, PAL["skin_sh"])
    # Layered dark-brown spiky hair with front lock
    d.polygon([(16, 26), (16, 12), (26, 6), (42, 6), (48, 14), (48, 28), (43, 24), (42, 16), (22, 16)], fill=PAL["hair_mid"])
    d.polygon([(20, 10), (36, 8), (44, 14), (36, 16), (22, 14)], fill=PAL["hair_sh"])
    rect(p, 24, 10, 12, 2, PAL["hair_hi"])
    d.polygon([(33, 14), (39, 14), (36, 24)], fill=PAL["hair_mid"])
    # Glowing cyan rune accent in corner
    rect(p, 52, 50, 4, 8, PAL["cyan_mid"])
    rect(p, 53, 52, 2, 4, PAL["cyan_hi"])
    # Gold/Steel frame
    d.rectangle((0, 0, 63, 63), outline=PAL["steel_hi"], width=2)
    p.save(PORTRAITS / "portrait_kaelen.png")

    # 2. Sabio Aldric Portrait 64x64
    p = Image.new("RGBA", (64, 64), PAL["out_gold"])
    d = ImageDraw.Draw(p)
    rect(p, 2, 2, 60, 60, PAL["royal_dk"])
    rect(p, 4, 4, 56, 56, PAL["out_navy"])
    # Crescent golden collar
    d.arc((8, 18, 56, 58), start=180, end=360, fill=PAL["gold_mid"], width=5)
    # Ivory robe & golden pauldrons
    d.polygon([(6, 62), (14, 42), (50, 42), (58, 62)], fill=PAL["ivory_mid"])
    d.polygon([(22, 44), (42, 44), (44, 62), (20, 62)], fill=PAL["royal_blue"])
    rect(p, 8, 42, 14, 12, PAL["gold_mid"])
    rect(p, 42, 42, 14, 12, PAL["gold_mid"])
    rect(p, 10, 44, 10, 4, PAL["gold_hi"])
    rect(p, 44, 44, 10, 4, PAL["gold_hi"])
    # Aged solemn face
    d.polygon([(21, 14), (43, 14), (43, 34), (32, 42), (21, 34)], fill=PAL["skin_mid"])
    d.polygon([(23, 16), (41, 16), (41, 32), (32, 38), (23, 32)], fill=PAL["skin_hi"])
    # White swept hair + long white beard with 2 gold rings
    d.polygon([(16, 30), (17, 10), (32, 6), (47, 10), (48, 30), (42, 26), (42, 15), (22, 15), (22, 26)], fill=PAL["snow_hi"])
    d.polygon([(20, 31), (44, 31), (40, 56), (32, 60), (24, 56)], fill=PAL["snow_hi"])
    d.polygon([(23, 35), (41, 35), (38, 54), (32, 57), (26, 54)], fill=PAL["snow_mid"])
    rect(p, 26, 44, 12, 3, PAL["gold_hi"])
    rect(p, 28, 51, 8, 3, PAL["gold_mid"])
    # Left natural ice-blue eye; Right golden sapphire Core Eye (2x2 glow)
    rect(p, 24, 24, 5, 3, PAL["ice_mid"])
    px(p, 26, 25, PAL["snow_hi"])
    d.ellipse((34, 21, 42, 29), fill=PAL["gold_mid"], outline=PAL["gold_hi"])
    rect(p, 37, 24, 2, 2, PAL["cyan_hi"])
    d.rectangle((0, 0, 63, 63), outline=PAL["gold_mid"], width=2)
    p.save(PORTRAITS / "portrait_aldric.png")

    # 3. Kravok-Veyr Portrait 64x64
    p = Image.new("RGBA", (64, 64), PAL["out_ice"])
    d = ImageDraw.Draw(p)
    rect(p, 2, 2, 60, 60, PAL["out_navy"])
    # Horns
    d.polygon([(6, 6), (24, 18), (18, 28)], fill=PAL["snow_hi"])
    d.polygon([(58, 6), (40, 18), (46, 28)], fill=PAL["snow_hi"])
    # Dragon skull
    d.polygon([(14, 18), (50, 18), (54, 36), (42, 56), (22, 56), (10, 36)], fill=PAL["stone_sh"])
    d.polygon([(18, 20), (46, 20), (48, 36), (38, 52), (26, 52), (16, 36)], fill=PAL["steel_mid"])
    # Glowing eyes & icy fangs
    d.polygon([(18, 30), (28, 34), (20, 36)], fill=PAL["cyan_hi"])
    d.polygon([(46, 30), (36, 34), (44, 36)], fill=PAL["cyan_hi"])
    rect(p, 24, 44, 16, 6, PAL["cyan_mid"])
    rect(p, 26, 46, 12, 3, PAL["cyan_hi"])
    d.rectangle((0, 0, 63, 63), outline=PAL["cyan_mid"], width=2)
    p.save(PORTRAITS / "portrait_kravok.png")


# ---------------------------------------------------------------------------
# Procedural 16-Bit Hybrid Audio (SPC700 warm samples + YM2612 FM synthesis)
# ---------------------------------------------------------------------------
SR = 22050


def write_wav(path: Path, samples: list[float]) -> None:
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            buf.extend(struct.pack("<h", int(clamped * 32767.0)))
        wf.writeframes(bytes(buf))


def sq(phase: float) -> float:
    return 1.0 if math.sin(phase) >= 0.0 else -1.0


def tri(phase: float) -> float:
    return (2.0 / math.pi) * math.asin(math.sin(phase))


def fm_tone(t: float, freq: float, mod_ratio: float = 2.0, mod_index: float = 2.2) -> float:
    """YM2612-style 2-operator FM synthesis."""
    return math.sin(2.0 * math.pi * freq * t + mod_index * math.sin(2.0 * math.pi * freq * mod_ratio * t))


def generate_sfx() -> None:
    rng = random.Random(472)

    # 3 escalating combo sword slashes
    for idx, base_f in enumerate((340.0, 410.0, 520.0), start=1):
        dur = 0.14 if idx < 3 else 0.22
        n = int(SR * dur)
        out = []
        for i in range(n):
            t = i / SR
            env = math.exp(-t * (18.0 if idx < 3 else 11.0))
            f = base_f * (1.4 - 0.8 * (t / dur))
            val = 0.45 * fm_tone(t, f, 2.5, 3.0) + 0.35 * (rng.uniform(-1, 1) * math.exp(-t * 25.0))
            if idx == 3:
                val += 0.3 * math.sin(2.0 * math.pi * 1046.5 * t) * math.exp(-t * 14.0)
            out.append(val * env * 0.75)
        write_wav(SFX / f"sfx_attack_{idx}.wav", out)

    # Dash whoosh
    n = int(SR * 0.16)
    write_wav(
        SFX / "sfx_dash.wav",
        [
            (0.55 * rng.uniform(-1, 1) + 0.35 * tri(2.0 * math.pi * (460 - 280 * (i / n)) * (i / SR)))
            * math.exp(-(i / SR) * 16.0)
            * 0.65
            for i in range(n)
        ],
    )

    # Enemy hit impact
    n = int(SR * 0.14)
    write_wav(
        SFX / "sfx_hit.wav",
        [
            (0.55 * sq(2.0 * math.pi * (190 - 110 * (i / n)) * (i / SR)) + 0.45 * rng.uniform(-1, 1))
            * math.exp(-(i / SR) * 20.0)
            * 0.75
            for i in range(n)
        ],
    )

    # Player hurt
    n = int(SR * 0.22)
    write_wav(
        SFX / "sfx_player_hurt.wav",
        [
            (0.6 * fm_tone(i / SR, 160 - 70 * (i / n), 1.5, 4.0) + 0.3 * rng.uniform(-1, 1))
            * math.exp(-(i / SR) * 12.0)
            * 0.8
            for i in range(n)
        ],
    )

    # Core Shard Pickup (crystalline chime)
    n = int(SR * 0.26)
    out = []
    for i in range(n):
        t = i / SR
        f = 784.0 if t < 0.08 else 1174.66
        env = math.exp(-t * 10.0)
        out.append((0.6 * tri(2.0 * math.pi * f * t) + 0.3 * math.sin(4.0 * math.pi * f * t)) * env * 0.7)
    write_wav(SFX / "sfx_pickup.wav", out)

    # Save Checkpoint chime
    n = int(SR * 0.55)
    notes = (523.25, 659.25, 783.99, 1046.5)
    out = []
    for i in range(n):
        t = i / SR
        note_i = min(len(notes) - 1, int(t / 0.11))
        f = notes[note_i]
        env = math.exp(-max(0.0, t - note_i * 0.11) * 7.0)
        out.append((0.55 * math.sin(2.0 * math.pi * f * t) + 0.25 * tri(4.0 * math.pi * f * t)) * env * 0.65)
    write_wav(SFX / "sfx_save.wav", out)

    # BM3 / Terceiro Despertar (0.2s bass suction + Core crystal shock + metallic thunder)
    n = int(SR * 0.85)
    out = []
    for i in range(n):
        t = i / SR
        if t < 0.20:
            # Bass suction rising
            f = 55.0 + 180.0 * (t / 0.20)
            v = 0.65 * math.sin(2.0 * math.pi * f * t) * (t / 0.20)
        else:
            dt = t - 0.20
            crystal = 0.45 * fm_tone(dt, 1318.5, 2.0, 3.2) * math.exp(-dt * 8.0)
            thunder = 0.55 * fm_tone(dt, 73.42, 1.41, 4.5) * math.exp(-dt * 3.2)
            noise = 0.30 * rng.uniform(-1, 1) * math.exp(-dt * 6.0)
            v = crystal + thunder + noise
        out.append(v * 0.8)
    write_wav(SFX / "sfx_bm3_activate.wav", out)

    # Word Wall harmonic bell + low choral resonance
    n = int(SR * 1.1)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.06) * math.exp(-t * 2.2)
        bell = 0.45 * math.sin(2.0 * math.pi * 587.33 * t) + 0.25 * math.sin(2.0 * math.pi * 880.0 * t)
        choir = 0.35 * fm_tone(t, 146.83, 1.0, 1.6) + 0.2 * math.sin(2.0 * math.pi * 220.0 * t)
        out.append((bell + choir) * env * 0.72)
    write_wav(SFX / "sfx_word_wall.wav", out)

    # Dragon Roar (granular sub-bass + ice crackle)
    n = int(SR * 0.95)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.05) * math.exp(-t * 2.4)
        freq = 92.0 - 38.0 * (t / 0.95) + 8.0 * math.sin(2.0 * math.pi * 24.0 * t)
        growl = 0.6 * fm_tone(t, freq, 1.7, 5.0)
        crackle = 0.35 * rng.uniform(-1, 1) * (0.6 + 0.4 * sq(2.0 * math.pi * 18.0 * t))
        out.append((growl + crackle) * env * 0.8)
    write_wav(SFX / "sfx_dragon_roar.wav", out)

    # UI SFX (zero-latency crisp WAV)
    n = int(SR * 0.06)
    write_wav(
        SFX / "sfx_ui_move.wav",
        [0.5 * tri(2.0 * math.pi * 660.0 * (i / SR)) * math.exp(-(i / SR) * 35.0) for i in range(n)],
    )
    n = int(SR * 0.14)
    write_wav(
        SFX / "sfx_ui_confirm.wav",
        [
            0.55 * tri(2.0 * math.pi * (587.33 if i < n // 2 else 880.0) * (i / SR))
            * math.exp(-(i / SR) * 14.0)
            for i in range(n)
        ],
    )
    n = int(SR * 0.12)
    write_wav(
        SFX / "sfx_ui_cancel.wav",
        [0.5 * sq(2.0 * math.pi * (330.0 - 120.0 * (i / n)) * (i / SR)) * math.exp(-(i / SR) * 18.0) for i in range(n)],
    )
    n = int(SR * 0.65)
    go_notes = (329.63, 293.66, 261.63, 220.0)
    write_wav(
        SFX / "sfx_gameover.wav",
        [
            0.55
            * fm_tone(i / SR, go_notes[min(3, int((i / SR) / 0.15))], 1.0, 1.5)
            * math.exp(-((i / SR) % 0.15) * 6.0)
            for i in range(n)
        ],
    )


def generate_music() -> None:
    """Short seamless looping 16-bit hybrid tracks (SPC700 warm chords + YM2612 FM bass/lead)."""
    # 1. Menu Theme: Eco da Fenda (88 BPM, D Dorian, 8 bars -> ~10.9s)
    beat = 60.0 / 88.0
    total_beats = 16
    dur = beat * total_beats
    n = int(SR * dur)
    chords = [
        (146.83, 220.00, 261.63, 329.63),  # Dm7
        (130.81, 196.00, 261.63, 329.63),  # C
        (116.54, 174.61, 220.00, 293.66),  # Bbmaj7
        (110.00, 164.81, 220.00, 261.63),  # Am
    ]
    arp = [293.66, 329.63, 349.23, 440.0, 392.0, 349.23, 329.63, 261.63]
    out = []
    for i in range(n):
        t = i / SR
        b = t / beat
        c_idx = int(b / 4.0) % len(chords)
        chord = chords[c_idx]
        # Warm SPC700 pad
        pad = sum(math.sin(2.0 * math.pi * f * t) for f in chord) * 0.10
        # Harp/bell arpeggio
        step = int(b * 2.0) % len(arp)
        step_t = (b * 2.0) % 1.0
        harp = 0.16 * tri(2.0 * math.pi * arp[step] * t) * math.exp(-step_t * 4.5)
        # YM2612 FM Bass pulse
        bass_t = b % 1.0
        bass = 0.22 * fm_tone(t, chord[0] * 0.5, 2.0, 1.8) * math.exp(-bass_t * 3.0)
        # Smooth loop fade
        fade = min(1.0, t / 0.04, (dur - t) / 0.04)
        out.append((pad + harp + bass) * fade * 0.72)
    write_wav(MUSIC / "bgm_menu.wav", out)

    # 2. Geada Rubra Exploration (96 BPM, A Minor, 16 beats = 10.0s)
    beat = 60.0 / 96.0
    dur = beat * 16
    n = int(SR * dur)
    roots = [110.0, 87.31, 130.81, 98.0]  # Am, F, C, G
    mel = [440.0, 523.25, 493.88, 392.0, 329.63, 392.0, 440.0, 329.63]
    out = []
    for i in range(n):
        t = i / SR
        b = t / beat
        r = roots[int(b / 4.0) % 4]
        # Crystalline snow piano
        m_idx = int(b * 2.0) % len(mel)
        m_t = (b * 2.0) % 1.0
        piano = (0.18 * math.sin(2.0 * math.pi * mel[m_idx] * t) + 0.06 * tri(4.0 * math.pi * mel[m_idx] * t)) * math.exp(-m_t * 4.0)
        # Soft FM bass groove
        b_t = (b * 2.0) % 1.0
        bass = 0.20 * fm_tone(t, r, 1.0, 1.5) * math.exp(-b_t * 3.5)
        # Cold string pad
        pad = 0.11 * (math.sin(2.0 * math.pi * r * 2.0 * t) + math.sin(2.0 * math.pi * r * 3.0 * t))
        fade = min(1.0, t / 0.04, (dur - t) / 0.04)
        out.append((piano + bass + pad) * fade * 0.70)
    write_wav(MUSIC / "bgm_geada_rubra.wav", out)

    # 3. Dragon Battle: Despertar das Asas (144 BPM, D Minor, 16 beats)
    beat = 60.0 / 144.0
    dur = beat * 16
    n = int(SR * dur)
    rng = random.Random(909)
    riff = [146.83, 146.83, 174.61, 164.81, 146.83, 130.81, 146.83, 220.0]
    out = []
    for i in range(n):
        t = i / SR
        b = t / beat
        idx = int(b * 2.0) % len(riff)
        bt = (b * 2.0) % 1.0
        # Aggressive YM2612 FM guitar riff
        guitar = 0.26 * fm_tone(t, riff[idx], 3.0, 3.8) * math.exp(-bt * 3.5)
        # Taiko drum on beats
        drum_t = b % 1.0
        taiko = 0.28 * math.sin(2.0 * math.pi * (95.0 - 45.0 * drum_t) * drum_t) * math.exp(-drum_t * 10.0)
        # Heroic SPC700 brass/choir fifths
        choir = 0.14 * (math.sin(2.0 * math.pi * 293.66 * t) + math.sin(2.0 * math.pi * 440.0 * t))
        hihat = 0.06 * rng.uniform(-1, 1) * math.exp(-((b * 4.0) % 1.0) * 18.0)
        fade = min(1.0, t / 0.03, (dur - t) / 0.03)
        out.append((guitar + taiko + choir + hihat) * fade * 0.74)
    write_wav(MUSIC / "bgm_dragon_battle.wav", out)

    # 4. Blizzard Wind Ambience (6.0s smooth filtered noise loop)
    dur = 6.0
    n = int(SR * dur)
    rng = random.Random(77)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    # Simple 2-pass moving average low-pass filter for wintry wind
    lp = 0.0
    out = []
    for i in range(n):
        t = i / SR
        lp = lp * 0.94 + raw[i] * 0.06
        swell = 0.55 + 0.45 * math.sin(2.0 * math.pi * (t / dur))
        fade = min(1.0, t / 0.2, (dur - t) / 0.2)
        out.append(lp * swell * fade * 0.75)
    write_wav(MUSIC / "amb_blizzard.wav", out)


def main() -> None:
    ensure_dirs()
    generate_tileset()
    generate_kaelen_sheet()
    generate_aldric_sheet()
    generate_frost_wraith_sheet()
    generate_kravok_veyr_parts()
    generate_props_and_vfx()
    generate_portraits()
    generate_sfx()
    generate_music()
    print("ASSETS_GENERATED_OK")


if __name__ == "__main__":
    main()
