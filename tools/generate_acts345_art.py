#!/usr/bin/env python3
"""Generates Act III, IV & V 16-bit painterly 768x512 region maps, humanoid/enemy sprites,
colossal bosses, and final portraits matching Vaelareth's Chained Echoes / Sea of Stars style.
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

from generate_campaign_art import (
    OUTLINE,
    PORTRAITS,
    SPRITES,
    add_outline,
    draw_bust_portrait,
    draw_dragon_portrait,
    draw_golem_portrait,
    quantize_map,
    quantize_rgba,
)


def add_ground_shadow(img: Image.Image) -> Image.Image:
    w, h = img.size
    sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    sw = max(14, int(w * 0.56))
    x0 = (w - sw) // 2
    d.ellipse((x0, h - 7, x0 + sw, h - 1), fill=(12, 16, 30, 135))
    return Image.alpha_composite(sh, img)


def draw_humanoid_sprite(
    out_name: str,
    cloak_hi: tuple[int, int, int, int],
    cloak_mid: tuple[int, int, int, int],
    cloak_sh: tuple[int, int, int, int],
    accent_hi: tuple[int, int, int, int],
    accent_mid: tuple[int, int, int, int],
    head_col: tuple[int, int, int, int],
    eye_col: tuple[int, int, int, int],
    weapon_col: tuple[int, int, int, int],
    w: int = 40,
    h: int = 46,
    style: str = "standard",
) -> None:
    """High-craft 16-bit sprite rendered at 2x then quantized cleanly with selective outline."""
    cw, ch = w * 2, h * 2
    img = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = cw // 2

    # Boots
    d.rectangle((cx - 12, ch - 18, cx - 3, ch - 6), fill=cloak_sh)
    d.rectangle((cx + 3, ch - 18, cx + 12, ch - 6), fill=cloak_sh)
    # Flowing cloak / armor body
    d.polygon(
        [(cx - 18, ch - 14), (cx - 14, 34), (cx + 14, 34), (cx + 18, ch - 14)],
        fill=cloak_sh,
    )
    d.polygon(
        [(cx - 14, ch - 16), (cx - 11, 36), (cx + 11, 36), (cx + 14, ch - 16)],
        fill=cloak_mid,
    )
    d.polygon([(cx - 6, ch - 18), (cx - 5, 38), (cx + 5, 38), (cx + 6, ch - 18)], fill=cloak_hi)
    # Shoulder pads & sash
    d.ellipse((cx - 20, 32, cx - 6, 46), fill=accent_mid)
    d.ellipse((cx + 6, 32, cx + 20, 46), fill=accent_mid)
    d.rectangle((cx - 12, 48, cx + 12, 54), fill=accent_hi)

    # Head / Mask / Crown
    if style == "vaelor":
        # Hood + cracked crimson/bone mask
        d.polygon([(cx - 14, 36), (cx - 12, 10), (cx, 4), (cx + 12, 10), (cx + 14, 36)], fill=cloak_sh)
        d.polygon([(cx - 9, 14), (cx + 9, 14), (cx + 8, 32), (cx, 36), (cx - 8, 32)], fill=head_col)
        d.polygon([(cx + 1, 14), (cx + 9, 14), (cx + 8, 28), (cx, 32)], fill=accent_mid)
        d.rectangle((cx - 6, 22, cx - 2, 25), fill=eye_col)
        d.rectangle((cx + 2, 22, cx + 6, 25), fill=eye_col)
        # Crimson scythe/blade
        d.line([(cx + 16, 12), (cx + 22, ch - 10)], fill=weapon_col, width=4)
        d.polygon([(cx + 12, 10), (cx + 28, 16), (cx + 18, 28)], fill=accent_hi)
    elif style == "caldris":
        # Crystallized half-mask + glowing cyan crystal shoulder
        d.ellipse((cx - 11, 12, cx + 11, 36), fill=head_col)
        d.rectangle((cx - 10, 14, cx + 10, 24), fill=(196, 206, 224, 255))
        d.rectangle((cx - 6, 20, cx - 2, 23), fill=eye_col)
        d.polygon([(cx - 22, 34), (cx - 14, 16), (cx - 8, 34)], fill=accent_hi)
        d.polygon([(cx + 12, 28), (cx + 22, 14), (cx + 20, 38)], fill=weapon_col)
    elif style == "lorian_boss":
        # Corrupted Royal Two-Faced King with jagged crown & twin crimson/violet aura blades
        d.ellipse((cx - 11, 16, cx + 11, 38), fill=head_col)
        d.polygon(
            [(cx - 12, 18), (cx - 8, 4), (cx - 2, 14), (cx, 2), (cx + 2, 14), (cx + 8, 4), (cx + 12, 18)],
            fill=accent_hi,
        )
        d.rectangle((cx - 6, 24, cx - 2, 27), fill=(255, 68, 92, 255))
        d.rectangle((cx + 2, 24, cx + 6, 27), fill=(186, 86, 255, 255))
        d.line([(cx - 22, 16), (cx - 16, ch - 12)], fill=(174, 72, 255, 255), width=5)
        d.line([(cx + 22, 16), (cx + 16, ch - 12)], fill=weapon_col, width=5)
    else:
        # Zealot / Warden hooded figure
        d.polygon([(cx - 13, 36), (cx - 10, 10), (cx, 5), (cx + 10, 10), (cx + 13, 36)], fill=cloak_mid)
        d.ellipse((cx - 8, 16, cx + 8, 32), fill=head_col)
        d.rectangle((cx - 5, 22, cx - 2, 25), fill=eye_col)
        d.rectangle((cx + 2, 22, cx + 5, 25), fill=eye_col)
        d.line([(cx + 15, 14), (cx + 17, ch - 8)], fill=weapon_col, width=4)
        d.ellipse((cx + 10, 8, cx + 22, 20), fill=accent_hi)

    small = quantize_rgba(img.resize((w, h), Image.Resampling.LANCZOS), 40)
    add_outline(small)
    final = add_ground_shadow(small)
    final.save(SPRITES / out_name)
    print(f"SAVED {SPRITES / out_name}")


def draw_colossal_dragon(
    out_name: str,
    scale_hi: tuple[int, int, int, int],
    scale_mid: tuple[int, int, int, int],
    scale_sh: tuple[int, int, int, int],
    wing_mem: tuple[int, int, int, int],
    glow_hi: tuple[int, int, int, int],
    glow_mid: tuple[int, int, int, int],
    w: int = 176,
    h: int = 132,
    broken_left_horn: bool = False,
) -> None:
    cw, ch = w * 2, h * 2
    img = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = cw // 2, ch // 2

    # Sweeping wings left & right
    for side in (-1, 1):
        d.polygon(
            [
                (cx + side * 26, cy - 10),
                (cx + side * 144, cy - 92),
                (cx + side * 164, cy - 16),
                (cx + side * 124, cy + 44),
                (cx + side * 66, cy + 24),
            ],
            fill=wing_mem,
        )
        # Wing ribs & bone arms
        d.line([(cx + side * 26, cy - 12), (cx + side * 144, cy - 92)], fill=scale_hi, width=10)
        d.line([(cx + side * 144, cy - 92), (cx + side * 162, cy - 16)], fill=scale_mid, width=6)
        d.line([(cx + side * 102, cy - 58), (cx + side * 124, cy + 40)], fill=scale_sh, width=5)
        d.line([(cx + side * 68, cy - 32), (cx + side * 86, cy + 30)], fill=scale_sh, width=5)

    # Tail curving behind
    d.polygon(
        [(cx - 18, cy + 36), (cx + 18, cy + 36), (cx + 34, ch - 18), (cx, ch - 6), (cx - 26, ch - 20)],
        fill=scale_sh,
    )
    d.polygon([(cx - 10, cy + 38), (cx + 10, cy + 38), (cx + 6, ch - 16), (cx - 6, ch - 16)], fill=scale_mid)

    # Armored torso & glowing Core chest
    d.ellipse((cx - 46, cy - 34, cx + 46, cy + 54), fill=scale_sh)
    d.ellipse((cx - 38, cy - 26, cx + 38, cy + 46), fill=scale_mid)
    d.polygon([(cx - 18, cy - 8), (cx + 18, cy - 8), (cx + 12, cy + 36), (cx - 12, cy + 36)], fill=glow_mid)
    d.polygon([(cx - 10, cy - 2), (cx + 10, cy - 2), (cx + 6, cy + 28), (cx - 6, cy + 28)], fill=glow_hi)

    # Neck & fierce dragon head
    d.polygon([(cx - 24, cy - 24), (cx + 24, cy - 24), (cx + 18, cy - 72), (cx - 18, cy - 72)], fill=scale_mid)
    # Horns
    if broken_left_horn:
        d.polygon([(cx - 16, cy - 72), (cx - 34, cy - 92), (cx - 22, cy - 98), (cx - 8, cy - 76)], fill=(224, 212, 184, 255))
        d.line([(cx - 34, cy - 92), (cx - 22, cy - 98)], fill=glow_hi, width=5)
    else:
        d.polygon([(cx - 16, cy - 72), (cx - 52, cy - 114), (cx - 34, cy - 118), (cx - 6, cy - 76)], fill=(224, 212, 184, 255))
    d.polygon([(cx + 16, cy - 72), (cx + 52, cy - 114), (cx + 34, cy - 118), (cx + 6, cy - 76)], fill=(224, 212, 184, 255))

    d.polygon(
        [(cx - 28, cy - 68), (cx - 14, cy - 88), (cx + 14, cy - 88), (cx + 28, cy - 68), (cx + 18, cy - 32), (cx, cy - 22), (cx - 18, cy - 32)],
        fill=scale_hi,
    )
    d.polygon([(cx - 18, cy - 62), (cx - 6, cy - 56), (cx - 14, cy - 52)], fill=glow_hi)
    d.polygon([(cx + 18, cy - 62), (cx + 6, cy - 56), (cx + 14, cy - 52)], fill=glow_hi)

    small = quantize_rgba(img.resize((w, h), Image.Resampling.LANCZOS), 64)
    add_outline(small)
    small.save(SPRITES / out_name)
    print(f"SAVED {SPRITES / out_name}")


def draw_golem_boss() -> None:
    """128x112 massive Golem Arcano da Furia boss sprite."""
    w, h = 128, 112
    cw, ch = w * 2, h * 2
    img = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = cw // 2
    # Legs
    d.rectangle((cx - 44, 152, cx - 12, 212), fill=(52, 58, 76, 255))
    d.rectangle((cx + 12, 152, cx + 44, 212), fill=(52, 58, 76, 255))
    # Huge stone-iron arms
    d.polygon([(cx - 104, 68), (cx - 62, 54), (cx - 56, 158), (cx - 108, 168)], fill=(68, 74, 96, 255))
    d.polygon([(cx + 104, 68), (cx + 62, 54), (cx + 56, 158), (cx + 108, 168)], fill=(68, 74, 96, 255))
    d.rectangle((cx - 102, 134, cx - 64, 162), fill=(246, 102, 54, 255))
    d.rectangle((cx + 64, 134, cx + 102, 162), fill=(246, 102, 54, 255))
    # Massive armored torso
    d.polygon([(cx - 64, 52), (cx + 64, 52), (cx + 50, 162), (cx - 50, 162)], fill=(84, 92, 116, 255))
    d.polygon([(cx - 48, 62), (cx + 48, 62), (cx + 38, 148), (cx - 38, 148)], fill=(118, 126, 150, 255))
    # Glowing reactor chest core
    d.ellipse((cx - 24, 86, cx + 24, 134), fill=(236, 72, 48, 255))
    d.ellipse((cx - 14, 96, cx + 14, 124), fill=(255, 226, 116, 255))
    # Head monolith + glowing visor
    d.polygon([(cx - 26, 16), (cx + 26, 16), (cx + 32, 56), (cx - 32, 56)], fill=(96, 104, 128, 255))
    d.rectangle((cx - 20, 32, cx + 20, 44), fill=(255, 92, 52, 255))
    d.rectangle((cx - 12, 35, cx + 12, 41), fill=(255, 232, 140, 255))
    small = quantize_rgba(img.resize((w, h), Image.Resampling.LANCZOS), 56)
    add_outline(small)
    small.save(SPRITES / "golem_boss.png")
    print(f"SAVED {SPRITES / 'golem_boss.png'}")


def generate_forja_map() -> None:
    """768x512 industrial iron citadel with glowing magma channels (Forja de Ferro)."""
    rng = random.Random(301)
    img = Image.new("RGB", (768, 512), (28, 24, 34))
    d = ImageDraw.Draw(img)

    # Molten magma abyss around left/right pits
    d.rectangle((0, 0, 768, 512), fill=(46, 18, 24))
    for _ in range(360):
        x, y = rng.randint(0, 768), rng.randint(0, 512)
        rx, ry = rng.randint(16, 52), rng.randint(8, 24)
        col = rng.choice([(176, 48, 28), (226, 92, 34), (252, 168, 56), (118, 28, 26)])
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # Heavy riveted steel citadel floor decks (south entry + wide center bridge + north ambush arena)
    decks = [
        (92, 340, 676, 496),
        (274, 210, 494, 360),
        (92, 58, 676, 224),
    ]
    for x0, y0, x1, y1 in decks:
        d.rectangle((x0, y0, x1, y1), fill=(58, 62, 76), outline=(22, 24, 34), width=4)
        for gx in range(x0 + 16, x1, 32):
            d.line([(gx, y0), (gx, y1)], fill=(44, 48, 60), width=2)
        for gy in range(y0 + 16, y1, 32):
            d.line([(x0, gy), (x1, gy)], fill=(44, 48, 60), width=2)
        # Hazard brass trim
        d.rectangle((x0 + 4, y0 + 4, x1 - 4, y0 + 10), fill=(176, 118, 44))
        d.rectangle((x0 + 4, y1 - 10, x1 - 4, y1 - 4), fill=(176, 118, 44))

    # Eclipse crimson magic sigil on north arena floor
    d.ellipse((288, 76, 480, 198), outline=(196, 38, 64), width=4)
    d.ellipse((320, 96, 448, 178), outline=(246, 86, 98), width=2)
    d.line([(384, 76), (384, 198)], fill=(154, 32, 56), width=2)
    d.line([(288, 137), (480, 137)], fill=(154, 32, 56), width=2)

    quantize_map(img, 128).save(SPRITES / "forja_ferro_map.png")
    print(f"SAVED {SPRITES / 'forja_ferro_map.png'}")


def generate_trono_map() -> None:
    """768x512 snowy mountain summit sanctuary above golden-blue mist (Trono das Brumas)."""
    rng = random.Random(302)
    img = Image.new("RGB", (768, 512), (48, 64, 92))
    d = ImageDraw.Draw(img)

    # Cloud sea surrounding the peak
    for _ in range(420):
        x, y = rng.randint(0, 768), rng.randint(0, 512)
        rx, ry = rng.randint(24, 68), rng.randint(14, 36)
        col = rng.choice([(136, 158, 188), (176, 194, 218), (214, 224, 238), (94, 118, 152)])
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # High ancient granite peak plateau & grand stairway
    d.ellipse((124, 48, 644, 276), fill=(112, 122, 142), outline=(44, 52, 70), width=4)
    d.ellipse((150, 64, 618, 256), fill=(162, 174, 194))
    d.ellipse((202, 82, 566, 236), fill=(214, 226, 240))
    # Stone stair leading south
    d.polygon([(304, 236), (464, 236), (528, 496), (240, 496)], fill=(122, 132, 152), outline=(42, 48, 64))
    for sy in range(252, 490, 16):
        d.line([(256, sy), (512, sy)], fill=(86, 96, 116), width=2)
        d.line([(258, sy + 2), (510, sy + 2)], fill=(204, 218, 236), width=2)

    # Warm amber dragon braziers flanking the summit
    for bx, by in ((232, 162), (536, 162), (274, 340), (494, 340)):
        d.ellipse((bx - 16, by - 12, bx + 16, by + 12), fill=(58, 52, 64), outline=(26, 24, 34))
        d.ellipse((bx - 9, by - 7, bx + 9, by + 7), fill=(255, 178, 62))
        d.ellipse((bx - 4, by - 3, bx + 4, by + 3), fill=(255, 242, 184))

    quantize_map(img, 128).save(SPRITES / "trono_brumas_map.png")
    print(f"SAVED {SPRITES / 'trono_brumas_map.png'}")


def generate_canion_map() -> None:
    """768x512 hidden waterfall river canyon with 3 syllable sanctuaries (Canion das Nevoas)."""
    rng = random.Random(401)
    img = Image.new("RGB", (768, 512), (22, 56, 76))
    d = ImageDraw.Draw(img)

    # Turquoise canyon river & waterfall pools
    for _ in range(360):
        x, y = rng.randint(0, 768), rng.randint(0, 512)
        rx, ry = rng.randint(20, 56), rng.randint(10, 26)
        col = rng.choice([(24, 96, 126), (38, 138, 166), (78, 198, 212), (18, 72, 98)])
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # Canyon stone islands connected by walkable stone causeways (West, North, East sanctuaries + South landing)
    islands = [
        (240, 368, 528, 496),  # South landing
        (56, 152, 276, 336),   # West syllable shrine
        (260, 54, 508, 224),   # North syllable shrine
        (492, 152, 712, 336),  # East syllable shrine
    ]
    for x0, y0, x1, y1 in islands:
        d.rounded_rectangle((x0, y0, x1, y1), radius=24, fill=(92, 114, 116), outline=(32, 48, 58), width=4)
        d.rounded_rectangle((x0 + 10, y0 + 10, x1 - 10, y1 - 10), radius=18, fill=(122, 148, 142))

    # Stone causeways connecting all 4 islands seamlessly
    d.rectangle((344, 196, 424, 412), fill=(134, 148, 146), outline=(44, 56, 62), width=2)
    d.rectangle((224, 216, 544, 286), fill=(134, 148, 146), outline=(44, 56, 62), width=2)

    # Glowing mist waterfalls at top corners
    for wx in (86, 642):
        d.rectangle((wx, 0, wx + 44, 154), fill=(154, 242, 250))
        d.rectangle((wx + 12, 0, wx + 32, 154), fill=(224, 255, 255))

    quantize_map(img, 128).save(SPRITES / "canion_nevoas_map.png")
    print(f"SAVED {SPRITES / 'canion_nevoas_map.png'}")


def generate_limiar_map() -> None:
    """768x512 obsidian ash plain & Truce Council bastion (Limiar das Cinzas)."""
    rng = random.Random(402)
    img = Image.new("RGB", (768, 512), (28, 26, 38))
    d = ImageDraw.Draw(img)

    # Obsidian volcanic ash plain
    for _ in range(520):
        x, y = rng.randint(0, 768), rng.randint(0, 512)
        rx, ry = rng.randint(16, 48), rng.randint(10, 28)
        col = rng.choice([(36, 34, 48), (48, 44, 62), (26, 24, 34), (62, 54, 74)])
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # Glowing ash fissures on outer borders
    for fy in range(60, 480, 90):
        d.line([(16, fy), (96, fy + 24)], fill=(196, 68, 134), width=3)
        d.line([(672, fy + 24), (752, fy)], fill=(196, 68, 134), width=3)

    # Central stone road + Truce Council circular plaza (West) + Eclipse Ritual Platform (East) + Rift Gate (North)
    d.rectangle((328, 60, 440, 496), fill=(76, 74, 92), outline=(34, 32, 46), width=3)
    d.ellipse((78, 162, 336, 344), fill=(88, 86, 108), outline=(168, 134, 212), width=3)
    d.ellipse((432, 162, 690, 344), fill=(78, 56, 78), outline=(218, 54, 88), width=3)
    # Council table banner markings
    d.ellipse((154, 212, 260, 294), fill=(116, 112, 138), outline=(242, 206, 98), width=2)

    quantize_map(img, 128).save(SPRITES / "limiar_cinzas_map.png")
    print(f"SAVED {SPRITES / 'limiar_cinzas_map.png'}")


def generate_fenda_map() -> None:
    """768x512 dimensional rift plain split by violet-crimson fissures (Fenda do Vestigio)."""
    rng = random.Random(501)
    img = Image.new("RGB", (768, 512), (24, 14, 38))
    d = ImageDraw.Draw(img)

    # Violet-crimson dimensional void
    for _ in range(420):
        x, y = rng.randint(0, 768), rng.randint(0, 512)
        rx, ry = rng.randint(18, 56), rng.randint(10, 30)
        col = rng.choice([(52, 20, 82), (96, 26, 92), (146, 32, 74), (30, 16, 52)])
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # Shattered obsidian causeway & two colossal combat arenas (South Golem / North Vaelor)
    d.polygon([(110, 496), (658, 496), (618, 316), (150, 316)], fill=(64, 58, 82), outline=(186, 72, 216))
    d.rectangle((296, 224, 472, 344), fill=(78, 68, 98), outline=(244, 92, 126), width=3)
    d.ellipse((104, 52, 664, 248), fill=(58, 48, 76), outline=(232, 62, 92), width=4)
    d.ellipse((184, 82, 584, 218), outline=(255, 112, 146), width=2)

    quantize_map(img, 128).save(SPRITES / "fenda_vestigio_map.png")
    print(f"SAVED {SPRITES / 'fenda_vestigio_map.png'}")


def generate_altar_map() -> None:
    """768x512 celestial obsidian-gold sanctum inside the Rift (Altar da Eternidade)."""
    rng = random.Random(502)
    img = Image.new("RGB", (768, 512), (16, 12, 30))
    d = ImageDraw.Draw(img)

    # Starry rift nebula background
    for _ in range(380):
        x, y = rng.randint(0, 768), rng.randint(0, 512)
        r = rng.randint(1, 3)
        col = rng.choice([(255, 226, 146), (196, 134, 255), (255, 112, 146), (124, 232, 255)])
        d.ellipse((x - r, y - r, x + r, y + r), fill=col)

    # Grand floating celestial octagon-circle obsidian & gold Altar arena
    d.ellipse((68, 42, 700, 486), fill=(44, 38, 62), outline=(238, 192, 82), width=5)
    d.ellipse((98, 68, 670, 460), fill=(62, 54, 84), outline=(176, 128, 54), width=3)
    d.ellipse((182, 128, 586, 400), outline=(252, 212, 102), width=3)
    d.ellipse((268, 186, 500, 342), outline=(218, 76, 168), width=2)
    # Cardinal arcane gold inlays
    d.line([(384, 68), (384, 460)], fill=(198, 152, 64), width=3)
    d.line([(98, 264), (670, 264)], fill=(198, 152, 64), width=3)

    quantize_map(img, 128).save(SPRITES / "altar_eternidade_map.png")
    print(f"SAVED {SPRITES / 'altar_eternidade_map.png'}")


def generate_act3_art() -> None:
    generate_forja_map()
    generate_trono_map()
    draw_humanoid_sprite(
        "vaelor_sprite.png",
        (114, 28, 48, 255), (62, 18, 34, 255), (28, 12, 22, 255),
        (255, 76, 94, 255), (186, 30, 52, 255),
        (244, 236, 222, 255), (255, 62, 78, 255), (236, 64, 82, 255),
        w=44, h=50, style="vaelor",
    )
    draw_humanoid_sprite(
        "eclipse_zealot_sprite.png",
        (124, 36, 66, 255), (72, 22, 48, 255), (34, 14, 30, 255),
        (238, 72, 122, 255), (146, 34, 96, 255),
        (36, 20, 34, 255), (255, 86, 128, 255), (184, 72, 214, 255),
        w=40, h=44, style="zealot",
    )
    draw_colossal_dragon(
        "solvyrn_boss.png",
        (184, 190, 204, 255), (122, 128, 144, 255), (68, 74, 88, 255),
        (92, 98, 114, 255), (255, 204, 88, 255), (236, 134, 48, 255),
        w=176, h=132, broken_left_horn=True,
    )


def generate_act4_art() -> None:
    generate_canion_map()
    generate_limiar_map()
    draw_humanoid_sprite(
        "caldris_sprite.png",
        (164, 174, 194, 255), (104, 112, 132, 255), (56, 62, 78, 255),
        (106, 242, 255, 255), (48, 168, 214, 255),
        (178, 168, 158, 255), (92, 244, 255, 255), (124, 236, 255, 255),
        w=40, h=46, style="caldris",
    )
    draw_humanoid_sprite(
        "ash_warden_sprite.png",
        (114, 98, 132, 255), (64, 54, 82, 255), (34, 28, 46, 255),
        (216, 112, 255, 255), (138, 52, 186, 255),
        (42, 34, 54, 255), (236, 128, 255, 255), (196, 86, 236, 255),
        w=40, h=44, style="zealot",
    )


def generate_act5_art() -> None:
    generate_fenda_map()
    generate_altar_map()
    draw_golem_boss()
    draw_golem_portrait()
    draw_humanoid_sprite(
        "lorian_boss.png",
        (146, 88, 178, 255), (84, 54, 118, 255), (36, 24, 56, 255),
        (238, 72, 108, 255), (156, 46, 188, 255),
        (236, 208, 196, 255), (255, 72, 108, 255), (246, 68, 96, 255),
        w=56, h=64, style="lorian_boss",
    )
    draw_bust_portrait(
        "portrait_lorian_boss.png",
        (240, 208, 194, 255), (212, 174, 158, 255), (162, 122, 112, 255),
        (124, 86, 162, 255), (64, 42, 98, 255), (32, 20, 56, 255),
        (156, 56, 106, 255), (82, 36, 98, 255), (36, 18, 52, 255),
        (255, 76, 104, 255), (168, 46, 186, 255), (255, 68, 98, 255),
        style="lorian_boss",
    )
    draw_colossal_dragon(
        "valkharon_boss.png",
        (88, 66, 108, 255), (46, 34, 62, 255), (22, 16, 34, 255),
        (68, 20, 56, 255), (255, 84, 118, 255), (196, 42, 168, 255),
        w=192, h=144, broken_left_horn=False,
    )
    draw_dragon_portrait(
        "portrait_valkharon.png",
        (96, 72, 118, 255), (50, 36, 68, 255), (24, 16, 36, 255),
        (196, 54, 96, 255), (255, 72, 108, 255), (214, 52, 186, 255),
        broken_left_horn=False,
    )


if __name__ == "__main__":
    import sys
    mode = sys.argv[1] if len(sys.argv) > 1 else "act3"
    if mode == "act3":
        generate_act3_art()
    elif mode == "act4":
        generate_act4_art()
    elif mode == "act5":
        generate_act5_art()
    elif mode == "all":
        generate_act3_art()
        generate_act4_art()
        generate_act5_art()
