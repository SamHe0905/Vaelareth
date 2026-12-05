#!/usr/bin/env python3
"""Generates 4 distinct original 16-bit 48x48 enemy sprites for Act I & Prologue:
  - enemy_stalker.png  (Glacial Stalker: agile horned ice-claw hunter, cyan/navy)
  - enemy_archer.png   (Rime Archer: hooded ice-bow marksman, teal/silver)
  - enemy_golem.png    (Frost Golem: massive hulking stone-ice tank, slate/amber core)
  - enemy_chanter.png  (Rune Chanter: floating hooded support acolyte with violet/gold staff)
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
OUTLINE = (18, 18, 30, 255)


def finalize(hi: Image.Image) -> Image.Image:
    sm = hi.resize((48, 48), Image.Resampling.LANCZOS).convert("RGBA")
    pix = sm.load()
    for y in range(48):
        for x in range(48):
            r, g, b, a = pix[x, y]
            if a < 80:
                pix[x, y] = (0, 0, 0, 0)
            elif a >= 130:
                pix[x, y] = (r, g, b, 255)
    src = sm.copy()
    sp = src.load()
    for y in range(48):
        for x in range(48):
            if sp[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 48 and 0 <= ny < 48 and sp[nx, ny][3] == 255:
                        pix[x, y] = OUTLINE
                        break
    return sm


def build_stalker() -> None:
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Hunched agile ice-beast hunter with jagged icicle crest and twin frost claws
    d.polygon([(30, 62), (48, 34), (66, 62), (62, 84), (34, 84)], fill=(38, 62, 92, 255))
    d.polygon([(36, 60), (48, 38), (60, 60), (56, 78), (40, 78)], fill=(64, 108, 148, 255))
    # Legs crouched
    d.rounded_rectangle((32, 74, 44, 90), radius=4, fill=(32, 48, 72, 255))
    d.rounded_rectangle((52, 74, 64, 90), radius=4, fill=(32, 48, 72, 255))
    # Horned glacial skull/head
    d.ellipse((35, 22, 61, 46), fill=(116, 178, 214, 255))
    d.polygon([(36, 28), (24, 10), (42, 22)], fill=(184, 238, 255, 255))
    d.polygon([(60, 28), (72, 10), (54, 22)], fill=(184, 238, 255, 255))
    # Glowing crimson-amber predator eyes
    d.rectangle((40, 32, 45, 36), fill=(255, 86, 76, 255))
    d.rectangle((51, 32, 56, 36), fill=(255, 86, 76, 255))
    # Twin long frost claws
    d.polygon([(26, 48), (12, 68), (22, 72), (34, 56)], fill=(138, 234, 255, 255))
    d.polygon([(70, 48), (84, 68), (74, 72), (62, 56)], fill=(138, 234, 255, 255))
    finalize(im).save(SPRITES / "enemy_stalker.png")


def build_archer() -> None:
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Hooded frost ranger with luminous ice bow
    d.polygon([(34, 40), (62, 40), (68, 84), (28, 84)], fill=(34, 68, 78, 255))
    d.polygon([(38, 42), (58, 42), (62, 80), (34, 80)], fill=(58, 112, 124, 255))
    d.rectangle((38, 76, 46, 90), fill=(36, 44, 56, 255))
    d.rectangle((50, 76, 58, 90), fill=(36, 44, 56, 255))
    # Hood & glowing visor eyes
    d.polygon([(48, 14), (64, 34), (60, 46), (36, 46), (32, 34)], fill=(48, 94, 108, 255))
    d.ellipse((39, 26, 57, 42), fill=(22, 30, 44, 255))
    d.rectangle((42, 32, 46, 35), fill=(96, 244, 255, 255))
    d.rectangle((50, 32, 54, 35), fill=(96, 244, 255, 255))
    # Large crystalline bow held to the right
    d.arc((54, 26, 86, 78), -75, 75, fill=(142, 234, 255, 255), width=6)
    d.line((70, 30, 70, 74), fill=(220, 248, 255, 255), width=2)
    d.line((54, 52, 82, 52), fill=(255, 224, 116, 255), width=3)
    finalize(im).save(SPRITES / "enemy_archer.png")


def build_golem() -> None:
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Massive hulking stone & glacial-iron tank with glowing amber Core chest
    d.rounded_rectangle((22, 24, 74, 72), radius=12, fill=(64, 78, 98, 255))
    d.rounded_rectangle((26, 28, 70, 66), radius=10, fill=(98, 118, 144, 255))
    # Broad ice shoulders
    d.polygon([(14, 30), (30, 18), (36, 42), (16, 46)], fill=(154, 212, 244, 255))
    d.polygon([(82, 30), (66, 18), (60, 42), (80, 46)], fill=(154, 212, 244, 255))
    # Heavy arms & fists
    d.rounded_rectangle((10, 40, 28, 76), radius=6, fill=(78, 94, 116, 255))
    d.rounded_rectangle((68, 40, 86, 76), radius=6, fill=(78, 94, 116, 255))
    # Thick legs
    d.rounded_rectangle((28, 68, 44, 90), radius=5, fill=(52, 64, 82, 255))
    d.rounded_rectangle((52, 68, 68, 90), radius=5, fill=(52, 64, 82, 255))
    # Armored visor head & glowing Core furnace
    d.rounded_rectangle((36, 14, 60, 32), radius=6, fill=(76, 92, 116, 255))
    d.rectangle((41, 21, 55, 25), fill=(255, 182, 68, 255))
    d.ellipse((38, 40, 58, 58), fill=(224, 118, 42, 255))
    d.ellipse((43, 45, 53, 53), fill=(255, 224, 118, 255))
    finalize(im).save(SPRITES / "enemy_golem.png")


def build_chanter() -> None:
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Floating violet-gold rune support acolyte with halo & staff
    d.arc((32, 8, 64, 34), 180, 360, fill=(255, 210, 96, 255), width=4)
    d.polygon([(36, 36), (60, 36), (68, 82), (48, 74), (28, 82)], fill=(78, 42, 112, 255))
    d.polygon([(40, 38), (56, 38), (60, 74), (36, 74)], fill=(124, 68, 174, 255))
    d.rectangle((45, 42, 51, 70), fill=(242, 194, 86, 255))
    # Hooded head
    d.ellipse((36, 18, 60, 42), fill=(96, 52, 138, 255))
    d.ellipse((41, 24, 55, 38), fill=(26, 20, 42, 255))
    d.rectangle((44, 29, 52, 33), fill=(255, 222, 108, 255))
    # Staff with glowing violet-gold crystal
    d.line((72, 20, 72, 84), fill=(182, 144, 78, 255), width=4)
    d.ellipse((63, 12, 81, 30), fill=(214, 102, 255, 255))
    d.ellipse((68, 17, 76, 25), fill=(255, 244, 192, 255))
    finalize(im).save(SPRITES / "enemy_chanter.png")


def main() -> None:
    build_stalker()
    build_archer()
    build_golem()
    build_chanter()
    print("ACT1_ENEMIES_ART_OK")


if __name__ == "__main__":
    main()
