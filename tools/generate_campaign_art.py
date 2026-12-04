#!/usr/bin/env python3
"""High-craft 16-bit Chained Echoes / Sea of Stars pixel art generator for Vaelareth
campaign assets (painted 768x512 region maps, 64x64 transparent bust cutout portraits,
and detailed Act III-V sprites & colossal bosses).
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
PORTRAITS = ROOT / "src" / "assets" / "portraits"

OUTLINE = (16, 20, 34, 255)


def add_outline(img: Image.Image, col: tuple[int, int, int, int] = OUTLINE) -> None:
    src = img.copy()
    w, h = img.size
    sp = src.load()
    dp = img.load()
    for y in range(h):
        for x in range(w):
            if sp[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and sp[nx, ny][3] > 180:
                        dp[x, y] = col
                        break


def quantize_rgba(img: Image.Image, colors: int = 48) -> Image.Image:
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= 140 else 0)
    q = rgba.convert("RGB").quantize(
        colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    ).convert("RGBA")
    q.putalpha(alpha)
    return q


def quantize_map(img: Image.Image, colors: int = 128) -> Image.Image:
    return img.convert("RGB").quantize(
        colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    ).convert("RGBA")


def draw_bust_portrait(
    out_name: str,
    skin_hi: tuple[int, int, int, int],
    skin_mid: tuple[int, int, int, int],
    skin_sh: tuple[int, int, int, int],
    hair_hi: tuple[int, int, int, int],
    hair_mid: tuple[int, int, int, int],
    hair_sh: tuple[int, int, int, int],
    cloth_hi: tuple[int, int, int, int],
    cloth_mid: tuple[int, int, int, int],
    cloth_sh: tuple[int, int, int, int],
    accent_hi: tuple[int, int, int, int],
    accent_mid: tuple[int, int, int, int],
    eye_col: tuple[int, int, int, int],
    style: str = "standard",
) -> None:
    """Renders a 64x64 transparent Chained Echoes style bust portrait (drawn at 128x128 -> 64x64)."""
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Shoulders & Torso
    d.polygon([(14, 126), (26, 86), (102, 86), (114, 126)], fill=cloth_sh)
    d.polygon([(22, 126), (32, 88), (96, 88), (106, 126)], fill=cloth_mid)
    d.polygon([(38, 92), (90, 92), (94, 126), (34, 126)], fill=cloth_hi)
    # Shoulder pauldrons / mantle
    d.ellipse((14, 82, 48, 110), fill=accent_mid)
    d.ellipse((80, 82, 114, 110), fill=accent_mid)
    d.arc((16, 84, 46, 108), 180, 360, fill=accent_hi, width=4)
    d.arc((82, 84, 112, 108), 180, 360, fill=accent_hi, width=4)

    # Collar / Scarf / Pendant
    if style in ("kora", "lorian"):
        d.polygon([(34, 82), (94, 82), (88, 102), (40, 102)], fill=accent_mid)
        d.polygon([(38, 84), (90, 84), (84, 94), (44, 94)], fill=accent_hi)
    else:
        d.polygon([(46, 86), (64, 106), (82, 86)], fill=accent_mid)
        d.ellipse((58, 94, 70, 106), fill=accent_hi)

    # Back hair for longer styles
    if style in ("elara", "lyra", "vesper"):
        d.polygon([(24, 34), (104, 34), (108, 102), (20, 102)], fill=hair_sh)
        d.polygon([(28, 38), (100, 38), (102, 94), (26, 94)], fill=hair_mid)

    # Neck
    d.rectangle((54, 70, 74, 90), fill=skin_sh)
    d.rectangle((57, 70, 71, 86), fill=skin_mid)

    # Head / Face
    d.polygon([(38, 32), (90, 32), (90, 62), (76, 80), (52, 80), (38, 62)], fill=skin_sh)
    d.polygon([(41, 34), (87, 34), (87, 60), (74, 77), (54, 77), (41, 60)], fill=skin_mid)
    d.polygon([(44, 36), (84, 36), (84, 57), (72, 72), (56, 72), (44, 57)], fill=skin_hi)

    # Eyes
    for ex in (48, 70):
        d.rectangle((ex, 48, ex + 12, 56), fill=(24, 28, 42, 255))
        d.rectangle((ex + 2, 49, ex + 10, 55), fill=(242, 246, 255, 255))
        d.rectangle((ex + 4, 49, ex + 9, 55), fill=eye_col)
        d.rectangle((ex + 5, 50, ex + 7, 52), fill=(255, 255, 255, 255))
        # Eyebrow
        d.rectangle((ex - 1, 42, ex + 13, 45), fill=hair_sh)

    # Nose & Mouth
    d.line([(63, 56), (62, 63), (66, 63)], fill=skin_sh, width=2)
    d.line([(56, 70), (72, 70)], fill=(154, 96, 88, 255), width=2)

    # Style-specific details
    if style == "vesper":
        # Round glowing brass Core Lens spectacles
        d.ellipse((44, 43, 64, 61), outline=(232, 186, 76, 255), width=3)
        d.ellipse((66, 43, 86, 61), outline=(232, 186, 76, 255), width=3)
        d.line([(64, 51), (66, 51)], fill=(232, 186, 76, 255), width=2)
    elif style == "varek":
        # Battle scar across right cheek + silver stern lines
        d.line([(74, 42), (82, 68)], fill=(176, 84, 86, 255), width=3)
        d.rectangle((22, 74, 42, 92), fill=cloth_sh)
        d.rectangle((86, 74, 106, 92), fill=cloth_sh)
    elif style == "lyra":
        # Silver circlet with purple gem
        d.arc((36, 22, 92, 46), 180, 360, fill=(232, 238, 248, 255), width=4)
        d.polygon([(64, 22), (69, 30), (64, 36), (59, 30)], fill=accent_hi)
    elif style == "lorian_boss":
        # Cracked abyssal violet-crimson crown & glowing rift cracks
        d.polygon([(36, 28), (44, 10), (54, 26), (64, 6), (74, 26), (84, 10), (92, 28)], fill=(198, 42, 78, 255))
        d.line([(52, 42), (48, 72)], fill=(214, 72, 255, 255), width=2)
        d.line([(78, 44), (82, 70)], fill=(255, 76, 96, 255), width=2)

    # Front Hair / Bangs
    d.polygon(
        [(30, 50), (32, 22), (52, 12), (82, 12), (98, 24), (98, 52), (88, 42), (84, 30), (44, 30), (38, 44)],
        fill=hair_mid,
    )
    d.polygon([(36, 22), (56, 14), (80, 16), (92, 26), (74, 28), (46, 26)], fill=hair_hi)
    d.polygon([(54, 28), (64, 46), (72, 28)], fill=hair_sh)
    d.polygon([(40, 28), (46, 44), (52, 28)], fill=hair_mid)
    d.polygon([(76, 28), (82, 44), (88, 28)], fill=hair_mid)

    small = img.resize((64, 64), Image.Resampling.LANCZOS)
    small = quantize_rgba(small, colors=48)
    add_outline(small)
    small.save(PORTRAITS / out_name)
    print(f"SAVED {PORTRAITS / out_name}")


def draw_vaelor_portrait() -> None:
    """Vaelor, o Mascara-Carmesim (64x64 transparent bust)."""
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Hooded cloak
    d.polygon([(12, 126), (22, 62), (40, 14), (88, 14), (106, 62), (116, 126)], fill=(34, 14, 26, 255))
    d.polygon([(20, 126), (30, 68), (46, 22), (82, 22), (98, 68), (108, 126)], fill=(64, 20, 38, 255))
    d.polygon([(34, 86), (64, 114), (94, 86), (98, 126), (30, 126)], fill=(24, 12, 22, 255))
    # Crimson trim
    d.line([(36, 26), (26, 86)], fill=(196, 36, 56, 255), width=4)
    d.line([(92, 26), (102, 86)], fill=(196, 36, 56, 255), width=4)
    # Bone mask
    d.polygon([(40, 30), (88, 30), (92, 62), (64, 88), (36, 62)], fill=(214, 206, 194, 255))
    d.polygon([(44, 34), (84, 34), (86, 60), (64, 82), (42, 60)], fill=(244, 238, 226, 255))
    # Blood-crimson diagonal fracture stain
    d.polygon([(66, 30), (88, 30), (92, 58), (74, 74), (62, 54)], fill=(184, 28, 48, 255))
    d.line([(72, 30), (54, 82)], fill=(96, 14, 26, 255), width=3)
    # Glowing crimson eyes
    d.polygon([(44, 48), (58, 52), (48, 56)], fill=(255, 62, 82, 255))
    d.polygon([(84, 48), (70, 52), (80, 56)], fill=(255, 62, 82, 255))
    d.rectangle((50, 51, 53, 53), fill=(255, 226, 210, 255))
    d.rectangle((75, 51, 78, 53), fill=(255, 226, 210, 255))
    small = quantize_rgba(img.resize((64, 64), Image.Resampling.LANCZOS), 48)
    add_outline(small)
    small.save(PORTRAITS / "portrait_vaelor.png")
    print(f"SAVED {PORTRAITS / 'portrait_vaelor.png'}")


def draw_dragon_portrait(
    out_name: str,
    scale_hi: tuple[int, int, int, int],
    scale_mid: tuple[int, int, int, int],
    scale_sh: tuple[int, int, int, int],
    horn_col: tuple[int, int, int, int],
    eye_col: tuple[int, int, int, int],
    glow_col: tuple[int, int, int, int],
    broken_left_horn: bool = False,
) -> None:
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Neck
    d.polygon([(34, 126), (42, 76), (86, 76), (94, 126)], fill=scale_sh)
    d.polygon([(44, 126), (50, 82), (78, 82), (84, 126)], fill=scale_mid)
    # Horns (right intact, left optionally broken for Solvyrn!)
    if broken_left_horn:
        d.polygon([(38, 44), (20, 24), (34, 18), (48, 36)], fill=horn_col)
        d.line([(20, 24), (34, 18)], fill=glow_col, width=4)
    else:
        d.polygon([(40, 44), (10, 10), (26, 8), (50, 36)], fill=horn_col)
    d.polygon([(88, 44), (118, 10), (102, 8), (78, 36)], fill=horn_col)
    # Dragon skull & snout
    d.polygon([(26, 46), (46, 26), (82, 26), (102, 46), (92, 88), (64, 104), (36, 88)], fill=scale_sh)
    d.polygon([(32, 48), (50, 32), (78, 32), (96, 48), (86, 84), (64, 98), (42, 84)], fill=scale_mid)
    d.polygon([(46, 36), (82, 36), (76, 86), (64, 94), (52, 86)], fill=scale_hi)
    # Glowing draconic eyes
    d.polygon([(36, 54), (56, 62), (42, 66)], fill=eye_col)
    d.polygon([(92, 54), (72, 62), (86, 66)], fill=eye_col)
    # Maw energy glow
    d.polygon([(48, 84), (80, 84), (72, 94), (56, 94)], fill=glow_col)
    small = quantize_rgba(img.resize((64, 64), Image.Resampling.LANCZOS), 48)
    add_outline(small)
    small.save(PORTRAITS / out_name)
    print(f"SAVED {PORTRAITS / out_name}")


def draw_golem_portrait() -> None:
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(12, 126), (24, 72), (104, 72), (116, 126)], fill=(54, 58, 76, 255))
    d.polygon([(30, 20), (98, 20), (106, 76), (84, 96), (44, 96), (22, 76)], fill=(78, 84, 106, 255))
    d.polygon([(38, 28), (90, 28), (94, 72), (64, 88), (34, 72)], fill=(116, 124, 148, 255))
    # Glowing molten-gold/crimson rune visor
    d.rectangle((38, 48, 90, 62), fill=(32, 16, 26, 255))
    d.rectangle((44, 51, 84, 59), fill=(255, 88, 54, 255))
    d.rectangle((54, 53, 74, 57), fill=(255, 224, 118, 255))
    d.ellipse((52, 98, 76, 120), fill=(255, 112, 58, 255))
    d.ellipse((58, 104, 70, 114), fill=(255, 232, 140, 255))
    small = quantize_rgba(img.resize((64, 64), Image.Resampling.LANCZOS), 48)
    add_outline(small)
    small.save(PORTRAITS / "portrait_golem.png")
    print(f"SAVED {PORTRAITS / 'portrait_golem.png'}")


def generate_selva_map() -> None:
    """768x512 painted 16-bit bioluminescent jungle (Selva do Lamento)."""
    rng = random.Random(20202)
    img = Image.new("RGB", (768, 512), (16, 46, 48))
    d = ImageDraw.Draw(img)

    # Base lush jungle mossy floor with painterly patches
    for _ in range(900):
        x = rng.randint(0, 768)
        y = rng.randint(0, 512)
        rx = rng.randint(14, 48)
        ry = rng.randint(10, 34)
        col = rng.choice([(18, 56, 54), (24, 68, 60), (14, 42, 46), (30, 78, 64)])
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=col)

    # Bioluminescent turquoise river running horizontally across middle (y=226..284)
    d.rectangle((0, 226, 768, 286), fill=(14, 74, 92))
    d.rectangle((0, 234, 768, 278), fill=(26, 128, 148))
    for _ in range(180):
        rx = rng.randint(0, 740)
        ry = rng.randint(236, 274)
        d.rectangle((rx, ry, rx + rng.randint(10, 28), ry + 2), fill=(96, 238, 232))

    # Central walkable mossy cobblestone path (south clearing -> wooden bridge -> north sanctuary)
    d.polygon([(330, 512), (438, 512), (424, 156), (344, 156)], fill=(68, 86, 82))
    d.ellipse((200, 340, 568, 496), fill=(52, 82, 74))
    d.ellipse((220, 74, 548, 206), fill=(48, 84, 82))
    # Stone pavers along the path
    for _ in range(220):
        px = rng.randint(336, 432)
        py = rng.randint(160, 492)
        d.rectangle((px, py, px + rng.randint(8, 16), py + rng.randint(6, 10)), fill=(88, 106, 102), outline=(42, 58, 56))

    # Wooden Solaria bridge across river
    d.rectangle((328, 218, 440, 294), fill=(116, 78, 52), outline=(42, 26, 20), width=2)
    for by in range(224, 290, 8):
        d.line([(330, by), (438, by)], fill=(78, 48, 32), width=2)
    d.rectangle((326, 218, 334, 294), fill=(154, 114, 74))
    d.rectangle((434, 218, 442, 294), fill=(154, 114, 74))

    # Solaria white & purple diplomatic camp tent on SW clearing
    d.polygon([(128, 366), (176, 326), (224, 366), (216, 412), (136, 412)], fill=(224, 224, 236), outline=(44, 32, 62))
    d.polygon([(156, 366), (176, 328), (196, 366)], fill=(142, 76, 198))
    d.rectangle((164, 384, 188, 412), fill=(52, 34, 76))

    # Ancient luminous sanctuary floor circle at north clearing
    d.ellipse((308, 66, 460, 166), fill=(62, 82, 92), outline=(34, 52, 64), width=3)
    d.ellipse((326, 78, 442, 154), outline=(74, 244, 212), width=3)
    d.ellipse((352, 94, 416, 138), outline=(146, 255, 236), width=2)

    # Dense bioluminescent canopies, giant glowing mushrooms & vines framing borders
    canopy_spots = (
        [(x, y) for x in range(18, 760, 48) for y in (18, 42)]
        + [(x, y) for x in (20, 48, 720, 748) for y in range(60, 490, 44)]
        + [(x, y) for x in range(86, 290, 46) for y in (224, 266)]
        + [(x, y) for x in range(478, 690, 46) for y in (224, 266)]
    )
    for cx, cy in canopy_spots:
        r = rng.randint(24, 38)
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(14, 42, 40), outline=(10, 26, 28))
        d.ellipse((cx - r + 5, cy - r + 4, cx + r - 6, cy + r - 8), fill=(26, 76, 62))
        d.ellipse((cx - r + 10, cy - r + 8, cx + r - 14, cy + r - 16), fill=(42, 114, 86))
        if rng.random() < 0.45:
            mc = rng.choice([(66, 246, 216), (178, 112, 255), (104, 255, 174)])
            d.ellipse((cx - 8, cy - 4, cx + 8, cy + 6), fill=mc)

    quantize_map(img, 128).save(SPRITES / "selva_lamento_map.png")
    print(f"SAVED {SPRITES / 'selva_lamento_map.png'}")


def generate_act2_art() -> None:
    generate_selva_map()
    # 6 Act II portraits + Vaelor + Solvyrn portraits!
    draw_bust_portrait(
        "portrait_lorian.png",
        (246, 214, 192, 255), (222, 180, 156, 255), (174, 130, 112, 255),
        (92, 102, 132, 255), (48, 56, 84, 255), (28, 34, 54, 255),
        (232, 234, 240, 255), (104, 120, 152, 255), (56, 68, 96, 255),
        (216, 72, 112, 255), (132, 52, 148, 255), (196, 72, 138, 255),
        style="lorian",
    )
    draw_bust_portrait(
        "portrait_elara.png",
        (250, 222, 202, 255), (228, 190, 168, 255), (182, 142, 124, 255),
        (244, 248, 255, 255), (206, 218, 236, 255), (144, 162, 188, 255),
        (216, 238, 252, 255), (144, 192, 228, 255), (84, 128, 172, 255),
        (94, 246, 226, 255), (42, 178, 182, 255), (58, 196, 212, 255),
        style="elara",
    )
    draw_bust_portrait(
        "portrait_kora.png",
        (234, 186, 152, 255), (204, 152, 118, 255), (156, 108, 82, 255),
        (164, 78, 54, 255), (118, 48, 36, 255), (72, 28, 24, 255),
        (158, 104, 68, 255), (112, 68, 44, 255), (68, 40, 26, 255),
        (246, 152, 68, 255), (192, 96, 42, 255), (218, 144, 58, 255),
        style="kora",
    )
    draw_bust_portrait(
        "portrait_vesper.png",
        (248, 218, 198, 255), (224, 184, 160, 255), (176, 134, 114, 255),
        (68, 146, 148, 255), (36, 98, 104, 255), (20, 58, 66, 255),
        (242, 234, 214, 255), (48, 124, 126, 255), (28, 76, 82, 255),
        (234, 64, 88, 255), (168, 34, 56, 255), (76, 216, 198, 255),
        style="vesper",
    )
    draw_bust_portrait(
        "portrait_lyra.png",
        (248, 220, 200, 255), (226, 188, 166, 255), (180, 140, 122, 255),
        (248, 232, 166, 255), (214, 184, 104, 255), (156, 124, 62, 255),
        (248, 246, 252, 255), (214, 212, 228, 255), (154, 152, 178, 255),
        (194, 122, 252, 255), (124, 56, 186, 255), (154, 96, 224, 255),
        style="lyra",
    )
    draw_bust_portrait(
        "portrait_varek.png",
        (228, 190, 168, 255), (196, 154, 132, 255), (146, 108, 90, 255),
        (196, 204, 218, 255), (138, 146, 164, 255), (86, 94, 112, 255),
        (86, 92, 112, 255), (44, 48, 64, 255), (24, 26, 38, 255),
        (178, 106, 255, 255), (108, 46, 198, 255), (174, 114, 255, 255),
        style="varek",
    )
    draw_vaelor_portrait()
    draw_dragon_portrait(
        "portrait_solvyrn.png",
        (178, 184, 196, 255), (118, 124, 138, 255), (68, 74, 88, 255),
        (228, 214, 184, 255), (255, 194, 72, 255), (255, 166, 56, 255),
        broken_left_horn=True,
    )


if __name__ == "__main__":
    generate_act2_art()
