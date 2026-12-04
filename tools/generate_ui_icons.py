#!/usr/bin/env python3
"""Generates crisp 16-bit HUD & UI micro-icons for Vaelareth."""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "src" / "assets" / "sprites"
OUT.mkdir(parents=True, exist_ok=True)

NAVY = (14, 18, 32, 255)
GOLD_HI = (255, 228, 128, 255)
GOLD_MID = (212, 162, 54, 255)
GOLD_SH = (128, 86, 28, 255)
CYAN_HI = (206, 252, 255, 255)
CYAN_MID = (68, 218, 246, 255)
CYAN_SH = (26, 126, 178, 255)
RUBY_HI = (255, 146, 156, 255)
RUBY_MID = (224, 54, 72, 255)
RUBY_SH = (132, 22, 42, 255)


def make_icons() -> None:
    # 1. Ruby Heart / HP icon (9x9)
    hp = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    pts = [
        (2, 1), (3, 1), (5, 1), (6, 1),
        (1, 2), (2, 2), (3, 2), (4, 2), (5, 2), (6, 2), (7, 2),
        (1, 3), (2, 3), (3, 3), (4, 3), (5, 3), (6, 3), (7, 3),
        (2, 4), (3, 4), (4, 4), (5, 4), (6, 4),
        (3, 5), (4, 5), (5, 5),
        (4, 6),
    ]
    for x, y in pts:
        hp.putpixel((x, y), RUBY_MID)
    hp.putpixel((2, 2), RUBY_HI)
    hp.putpixel((3, 2), RUBY_HI)
    hp.putpixel((2, 3), RUBY_HI)
    for x, y in ((6, 3), (5, 4), (4, 5), (4, 6)):
        hp.putpixel((x, y), RUBY_SH)
    hp.save(OUT / "icon_hp.png")

    # 2. Force / Core Diamond icon (9x9)
    fc = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    d = ImageDraw.Draw(fc)
    d.polygon([(4, 0), (8, 4), (4, 8), (0, 4)], fill=CYAN_MID, outline=NAVY)
    d.polygon([(4, 2), (6, 4), (4, 6), (2, 4)], fill=CYAN_HI)
    fc.save(OUT / "icon_force.png")

    # 3. Gold Core Shard / Currency icon (9x9)
    cr = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    d = ImageDraw.Draw(cr)
    d.polygon([(4, 0), (7, 4), (4, 8), (1, 4)], fill=GOLD_MID, outline=NAVY)
    d.polygon([(4, 2), (5, 4), (4, 6), (3, 4)], fill=GOLD_HI)
    cr.save(OUT / "icon_core.png")

    # 4. Ornate HUD Portrait Frame (34x34 dark bevel + gold corner gems)
    fr = Image.new("RGBA", (34, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(fr)
    d.polygon([(4, 0), (29, 0), (33, 4), (33, 29), (29, 33), (4, 33), (0, 29), (0, 4)], fill=(12, 16, 28, 225), outline=GOLD_MID)
    d.polygon([(5, 1), (28, 1), (32, 5), (32, 28), (28, 32), (5, 32), (1, 28), (1, 5)], outline=GOLD_SH)
    for cx, cy in ((3, 3), (30, 3), (3, 30), (30, 30)):
        fr.putpixel((cx, cy), GOLD_HI)
    fr.save(OUT / "hud_portrait_frame.png")

    # 5. Chained Echoes Dialogue Speech Tail (12x10 pointing left toward portrait)
    tl = Image.new("RGBA", (12, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(tl)
    d.polygon([(0, 8), (11, 1), (11, 9)], fill=(242, 235, 219, 250))
    d.line([(0, 8), (11, 1)], fill=(61, 41, 33, 255), width=2)
    d.line([(0, 8), (11, 9)], fill=(61, 41, 33, 255), width=2)
    tl.save(OUT / "dialogue_tail.png")

    print("UI_ICONS_OK")


if __name__ == "__main__":
    make_icons()
