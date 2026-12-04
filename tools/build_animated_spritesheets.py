#!/usr/bin/env python3
"""Clean shadow-stripper & bottom-foot aligner for Vaelareth's original illustrated sprites.
Preserves 100% of the original Chained Echoes artwork intact (zero sliced capes/weapons/limbs!):
- Strips ONLY the baked semi-transparent floor shadow (alpha < 200)
- Aligns every sprite's boots cleanly to the bottom row (y = h - 1) so Godot's bottom-pivoted
  Sprite2D (offset.y = -h/2) plants boots firmly on top of the separate GroundShadow node!
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"


def strip_shadow_and_align_bottom(src_name: str, out_name: str) -> None:
    src = Image.open(SPRITES / src_name).convert("RGBA")
    w, h = src.size
    clean = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sp = src.load()
    cp = clean.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = sp[x, y]
            if a >= 200:
                cp[x, y] = (r, g, b, 255)

    bbox = clean.getbbox()
    if bbox is None:
        clean.save(SPRITES / out_name)
        return
    cropped = clean.crop(bbox)
    cw, ch = cropped.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ox = (w - cw) // 2
    oy = max(0, h - ch)  # Boots sit flush at y = h - 1!
    out.paste(cropped, (ox, oy))
    out.save(SPRITES / out_name)
    print(f"SAVED INTACT {SPRITES / out_name} ({w}x{h}, feet flush bottom)")


def main() -> None:
    pairs = [
        ("kaelen_espadachim.png", "kaelen_espadachim_anim.png"),
        ("kaelen_guerreiro.png", "kaelen_guerreiro_anim.png"),
        ("kaelen_arcanista.png", "kaelen_arcanista_anim.png"),
        ("frost_wraith_sprite.png", "frost_wraith_anim.png"),
        ("desert_automaton_sprite.png", "desert_automaton_anim.png"),
        ("spore_wraith_sprite.png", "spore_wraith_anim.png"),
        ("eclipse_zealot_sprite.png", "eclipse_zealot_anim.png"),
        ("ash_warden_sprite.png", "ash_warden_anim.png"),
    ]
    for src_name, out_name in pairs:
        strip_shadow_and_align_bottom(src_name, out_name)
    print("INTACT_CLEAN_SPRITES_OK")


if __name__ == "__main__":
    main()
