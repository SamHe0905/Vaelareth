#!/usr/bin/env python3
"""Generates 4 new 16-bit painterly 768x512 region maps for Vaelareth's expanded 10-12h campaign:
- vigilia_norte_map.png (Prologue: Tower Outpost & Reactor North Crater)
- subsolo_bastiao_map.png (Act II: Caldris's Underground Clone Lab)
- raizes_submersas_map.png (Act IV: Bioluminescent Submerged Dragon Roots)
- cidadela_eclipse_map.png (Act V: Inner Citadel of the Seven Broken Crowns)
"""

from __future__ import annotations

import math
import random
from PIL import Image, ImageDraw

from generate_campaign_art import SPRITES, quantize_map


def draw_stone_tiles(
    d: ImageDraw.ImageDraw,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    base: tuple[int, int, int, int],
    hi: tuple[int, int, int, int],
    sh: tuple[int, int, int, int],
    step: int = 32,
) -> None:
    d.rectangle((x0, y0, x1, y1), fill=base)
    for y in range(y0, y1, step):
        d.line([(x0, y), (x1, y)], fill=sh, width=2)
        d.line([(x0, y + 2), (x1, y + 2)], fill=hi, width=1)
        off = (step // 2) if ((y // step) % 2 == 1) else 0
        for x in range(x0 + off, x1, step):
            d.line([(x, y), (x, min(y + step, y1))], fill=sh, width=2)


def draw_vigilia_norte() -> None:
    rng = random.Random(101)
    img = Image.new("RGBA", (768, 512), (24, 34, 52, 255))
    d = ImageDraw.Draw(img)

    # Twilight snowfield background
    for y in range(512):
        t = y / 512.0
        r = int(28 + 26 * t)
        g = int(40 + 34 * t)
        b = int(64 + 42 * t)
        d.line([(0, y), (768, y)], fill=(r, g, b, 255))

    # Snow drifts & frozen cliff border
    for _ in range(180):
        x = rng.randint(20, 748)
        y = rng.randint(40, 490)
        rx = rng.randint(18, 54)
        ry = rng.randint(8, 22)
        col = (190, 212, 232, 255) if y > 230 else (152, 178, 208, 255)
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # Paved Tower Outpost courtyard (south) & stone causeway (center)
    draw_stone_tiles(d, 150, 290, 618, 488, (76, 86, 108, 255), (104, 118, 142, 255), (46, 54, 72, 255))
    draw_stone_tiles(d, 336, 180, 432, 300, (70, 80, 102, 255), (96, 110, 134, 255), (44, 50, 68, 255))

    # Northern Reactor North Crater (vitrified dark obsidian & warm ember fissures)
    d.ellipse((230, 56, 538, 210), fill=(36, 30, 44, 255))
    d.ellipse((268, 76, 500, 188), fill=(52, 36, 48, 255))
    d.ellipse((326, 98, 442, 166), fill=(78, 44, 54, 255))
    for ang in range(0, 360, 40):
        rad = math.radians(ang)
        x2 = int(384 + math.cos(rad) * 110)
        y2 = int(132 + math.sin(rad) * 52)
        d.line([(384, 132), (x2, y2)], fill=(230, 88, 62, 255), width=3)
    d.ellipse((358, 114, 410, 150), fill=(255, 146, 74, 255))
    d.ellipse((370, 122, 398, 142), fill=(255, 224, 150, 255))

    # Outpost battlements & watchtowers on west/east edges
    for bx in (24, 676):
        d.rectangle((bx, 240, bx + 68, 486), fill=(48, 56, 76, 255), outline=(22, 26, 40, 255), width=3)
        d.rectangle((bx + 8, 250, bx + 60, 310), fill=(64, 76, 102, 255))

    # Courtyard campfire hearth
    d.ellipse((356, 376, 412, 408), fill=(44, 48, 64, 255))
    d.ellipse((368, 384, 400, 402), fill=(246, 138, 54, 255))
    d.ellipse((376, 388, 392, 398), fill=(255, 228, 142, 255))

    quantize_map(img, 128).save(SPRITES / "vigilia_norte_map.png")
    print("SAVED vigilia_norte_map.png")


def draw_subsolo_bastiao() -> None:
    rng = random.Random(202)
    img = Image.new("RGBA", (768, 512), (16, 22, 36, 255))
    d = ImageDraw.Draw(img)

    # Metallic Concordia vault floor
    draw_stone_tiles(d, 40, 48, 728, 492, (34, 44, 64, 255), (52, 68, 96, 255), (20, 26, 40, 255), 36)

    # Glowing cyan Core power conduits leading north to the stasis chambers
    for cx in (224, 384, 544):
        d.rectangle((cx - 5, 84, cx + 5, 460), fill=(28, 140, 178, 255))
        d.rectangle((cx - 2, 84, cx + 2, 460), fill=(116, 240, 255, 255))

    # 4 Stasis Clone Vats along the northern gallery
    for idx, vx in enumerate((174, 314, 454, 594)):
        d.rectangle((vx - 34, 62, vx + 34, 152), fill=(24, 34, 52, 255), outline=(88, 138, 172, 255), width=3)
        tank_col = (196, 62, 118, 255) if idx == 3 else (52, 204, 228, 255)
        d.rectangle((vx - 22, 74, vx + 22, 138), fill=tank_col)
        d.rectangle((vx - 10, 82, vx + 10, 128), fill=(214, 248, 255, 255))

    # Central broken bridge & side consoles
    d.rectangle((48, 226, 212, 304), fill=(22, 28, 44, 255), outline=(66, 94, 128, 255), width=2)
    d.rectangle((556, 226, 720, 304), fill=(22, 28, 44, 255), outline=(66, 94, 128, 255), width=2)
    for _ in range(90):
        px = rng.randint(60, 708)
        py = rng.randint(160, 470)
        d.rectangle((px, py, px + 4, py + 3), fill=(58, 74, 102, 255))

    quantize_map(img, 128).save(SPRITES / "subsolo_bastiao_map.png")
    print("SAVED subsolo_bastiao_map.png")


def draw_raizes_submersas() -> None:
    rng = random.Random(303)
    img = Image.new("RGBA", (768, 512), (14, 34, 44, 255))
    d = ImageDraw.Draw(img)

    # Bioluminescent subterranean water & mossy stone islands
    for y in range(512):
        g = int(42 + 22 * math.sin(y * 0.02))
        b = int(66 + 24 * math.cos(y * 0.015))
        d.line([(0, y), (768, y)], fill=(14, g, b, 255))

    # Central ancient stone sanctuary & root walkways
    d.ellipse((120, 74, 648, 466), fill=(30, 62, 68, 255))
    draw_stone_tiles(d, 180, 120, 588, 456, (38, 72, 76, 255), (62, 112, 114, 255), (22, 46, 52, 255), 32)

    # Glowing turquoise dragon-root veins spiraling into the Living Reactor
    for i in range(12):
        ang = i * (math.tau / 12.0)
        x2 = int(384 + math.cos(ang) * 280)
        y2 = int(176 + math.sin(ang) * 180)
        d.line([(384, 176), (x2, y2)], fill=(48, 224, 192, 255), width=6)
        d.line([(384, 176), (x2, y2)], fill=(168, 255, 236, 255), width=2)

    # Living Sap Reactor pool in center-north
    d.ellipse((326, 126, 442, 226), fill=(26, 154, 152, 255), outline=(144, 255, 234, 255), width=4)
    d.ellipse((352, 148, 416, 204), fill=(116, 255, 226, 255))

    # Glowing flora bulbs
    for _ in range(70):
        fx = rng.randint(68, 700)
        fy = rng.randint(68, 468)
        d.ellipse((fx - 4, fy - 4, fx + 4, fy + 4), fill=(84, 248, 204, 255))

    quantize_map(img, 128).save(SPRITES / "raizes_submersas_map.png")
    print("SAVED raizes_submersas_map.png")


def draw_cidadela_eclipse() -> None:
    rng = random.Random(404)
    img = Image.new("RGBA", (768, 512), (24, 12, 28, 255))
    d = ImageDraw.Draw(img)

    # Obsidian hall floor with wine-red carpet aisle
    draw_stone_tiles(d, 56, 48, 712, 492, (40, 26, 46, 255), (62, 40, 72, 255), (24, 14, 30, 255), 32)
    d.rectangle((328, 72, 440, 486), fill=(92, 22, 44, 255), outline=(210, 154, 72, 255), width=3)
    d.rectangle((344, 72, 424, 486), fill=(122, 28, 54, 255))

    # Seven Broken Crown pedestals flanking the nave
    pedestals = [
        (168, 160), (600, 160),
        (168, 260), (600, 260),
        (168, 360), (600, 360),
        (384, 118),
    ]
    for px, py in pedestals:
        d.ellipse((px - 28, py - 20, px + 28, py + 20), fill=(58, 34, 68, 255), outline=(240, 72, 112, 255), width=3)
        d.ellipse((px - 14, py - 10, px + 14, py + 10), fill=(246, 78, 116, 255))

    # Crimson runic circle in the trial arena
    d.ellipse((244, 168, 524, 362), outline=(228, 56, 98, 255), width=4)
    d.ellipse((276, 192, 492, 338), outline=(172, 48, 124, 255), width=2)

    for _ in range(85):
        ex = rng.randint(76, 692)
        ey = rng.randint(64, 474)
        d.rectangle((ex, ey, ex + 3, ey + 3), fill=(196, 52, 92, 255))

    quantize_map(img, 128).save(SPRITES / "cidadela_eclipse_map.png")
    print("SAVED cidadela_eclipse_map.png")


def main() -> None:
    draw_vigilia_norte()
    draw_subsolo_bastiao()
    draw_raizes_submersas()
    draw_cidadela_eclipse()


if __name__ == "__main__":
    main()
