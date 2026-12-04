#!/usr/bin/env python3
"""Pixel-preserving skeletal-band animator for Vaelareth's original Chained Echoes sprites.
Preserves 100% of the handcrafted/illustrated sprite pixels:
- Strips ONLY the baked semi-transparent floor shadow (alpha < 200) cleanly
- Segments each original sprite into anatomical pixel bands (legs L/R, torso/arms, head)
- Composites seamless multi-frame walk, idle, attack, dash, and hurt frames directly from
  the original artwork's own pixels (zero crude redrawing, zero gaps, planted boots!)
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"


def strip_baked_shadow(img: Image.Image) -> Image.Image:
    """Removes the semi-transparent floor shadow ellipse (alpha ~130) while keeping 100% of solid sprite art."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sp = rgba.load()
    dp = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = sp[x, y]
            if a >= 200:
                dp[x, y] = (r, g, b, 255)
    return out


def blit_region(
    dst: Image.Image,
    src: Image.Image,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    dx: int = 0,
    dy: int = 0,
    row_shear: dict[int, int] | None = None,
) -> None:
    w, h = dst.size
    sp = src.load()
    dp = dst.load()
    for y in range(max(0, y0), min(h, y1)):
        sx_off = dx + (row_shear.get(y, 0) if row_shear else 0)
        ny = y + dy
        if not (0 <= ny < h):
            continue
        for x in range(max(0, x0), min(w, x1)):
            r, g, b, a = sp[x, y]
            if a > 0:
                nx = x + sx_off
                if 0 <= nx < w:
                    dp[nx, ny] = (r, g, b, a)


def compose_humanoid_frame(
    clean: Image.Image,
    leg_y: int,
    head_y: int,
    mid_x: int,
    leg_l_off: tuple[int, int] = (0, 0),
    leg_r_off: tuple[int, int] = (0, 0),
    torso_off: tuple[int, int] = (0, 0),
    head_off: tuple[int, int] = (0, 0),
    shear_top_dx: int = 0,
) -> Image.Image:
    w, h = clean.size
    frame = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    # Build optional per-row horizontal shear for dynamic lunge/dash/recoil
    shear: dict[int, int] = {}
    if shear_top_dx != 0:
        for y in range(0, leg_y + 2):
            ratio = 1.0 - (y / max(1.0, float(leg_y + 2)))
            shear[y] = int(round(shear_top_dx * ratio))

    # 1. Draw Legs (overlapping 2px into hip band so lifting a leg NEVER creates a gap!)
    # Draw lifted leg first (behind), planted leg second (in front)
    l_up = leg_l_off[1] < leg_r_off[1]
    order = (
        [(0, mid_x, leg_l_off), (mid_x, w, leg_r_off)]
        if l_up
        else [(mid_x, w, leg_r_off), (0, mid_x, leg_l_off)]
    )
    for x0, x1, (lx, ly) in order:
        blit_region(frame, clean, x0, leg_y - 2, x1, h, lx, ly)

    # 2. Draw Torso + Arms + Weapon (overlapping 1px below hip to bridge cleanly)
    blit_region(
        frame, clean, 0, head_y, w, leg_y + 1, torso_off[0], torso_off[1], row_shear=shear
    )

    # 3. Draw Head + Hair (overlapping 1px into neck)
    blit_region(
        frame, clean, 0, 0, w, head_y + 2, head_off[0], head_off[1], row_shear=shear
    )
    return frame


def build_kaelen_sheet_from_original(src_name: str, out_name: str) -> None:
    src = Image.open(SPRITES / src_name)
    clean = strip_baked_shadow(src)
    w, h = clean.size
    bbox = clean.getbbox()
    assert bbox is not None
    y_top, y_bot = bbox[1], bbox[3]
    char_h = y_bot - y_top
    head_y = y_top + int(char_h * 0.36)
    leg_y = y_top + int(char_h * 0.72)
    mid_x = (bbox[0] + bbox[2]) // 2

    # 10 crisp frames preserving 100% of the original illustrated artwork:
    # 0: Idle1 (exact original), 1: Idle2 (breath),
    # 2: Walk Contact L, 3: Walk Pass L, 4: Walk Contact R, 5: Walk Pass R,
    # 6: Atk Windup, 7: Atk Strike, 8: Dash Lean, 9: Hurt/Kneel
    frames = [
        clean.copy(),
        compose_humanoid_frame(clean, leg_y, head_y, mid_x, torso_off=(0, 1), head_off=(0, 1)),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(1, 0), leg_r_off=(-2, -2), torso_off=(1, 1), head_off=(1, 1)
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(0, 0), leg_r_off=(0, -2), torso_off=(0, -1), head_off=(0, -1)
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(-2, -2), leg_r_off=(1, 0), torso_off=(1, 1), head_off=(1, 1)
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(0, -2), leg_r_off=(0, 0), torso_off=(0, -1), head_off=(0, -1)
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(-1, 0), leg_r_off=(1, 0), torso_off=(-2, 1), head_off=(-2, 1), shear_top_dx=-1
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(-1, 0), leg_r_off=(2, 0), torso_off=(2, 1), head_off=(2, 1), shear_top_dx=2
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(-2, -2), leg_r_off=(2, 0), torso_off=(2, 1), head_off=(3, 1), shear_top_dx=3
        ),
        compose_humanoid_frame(
            clean, leg_y, head_y, mid_x,
            leg_l_off=(0, 0), leg_r_off=(1, -1), torso_off=(-2, 1), head_off=(-2, 1), shear_top_dx=-2
        ),
    ]

    sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, (i * w, 0))
    sheet.save(SPRITES / out_name)
    print(f"SAVED {SPRITES / out_name} ({sheet.size[0]}x{sheet.size[1]})")


def build_enemy_sheet_from_original(src_name: str, out_name: str, floating: bool = False) -> None:
    src = Image.open(SPRITES / src_name)
    clean = strip_baked_shadow(src)
    w, h = clean.size
    bbox = clean.getbbox()
    assert bbox is not None
    y_top, y_bot = bbox[1], bbox[3]
    char_h = y_bot - y_top
    head_y = y_top + int(char_h * 0.36)
    leg_y = y_top + int(char_h * 0.72)
    mid_x = (bbox[0] + bbox[2]) // 2

    if floating:
        # Ethereal wraiths: sway bottom wisps gently while preserving 100% original art!
        frames = [
            clean.copy(),
            compose_humanoid_frame(
                clean, leg_y, head_y, mid_x,
                leg_l_off=(-1, -1), leg_r_off=(-1, -1), torso_off=(0, -1), head_off=(0, -1)
            ),
            compose_humanoid_frame(
                clean, leg_y, head_y, mid_x,
                leg_l_off=(-2, 0), leg_r_off=(-1, 0), torso_off=(2, 0), head_off=(2, 0), shear_top_dx=2
            ),
            compose_humanoid_frame(
                clean, leg_y, head_y, mid_x,
                leg_l_off=(0, 0), leg_r_off=(0, 0), torso_off=(-2, 1), head_off=(-2, 1), shear_top_dx=-2
            ),
        ]
    else:
        # Grounded bipedal enemies (Automaton, Zealot, Warden): real alternating steps!
        frames = [
            clean.copy(),
            compose_humanoid_frame(
                clean, leg_y, head_y, mid_x,
                leg_l_off=(1, 0), leg_r_off=(-2, -2), torso_off=(1, 1), head_off=(1, 1)
            ),
            compose_humanoid_frame(
                clean, leg_y, head_y, mid_x,
                leg_l_off=(-2, -2), leg_r_off=(1, 0), torso_off=(2, 0), head_off=(2, 0), shear_top_dx=2
            ),
            compose_humanoid_frame(
                clean, leg_y, head_y, mid_x,
                leg_l_off=(0, 0), leg_r_off=(1, -1), torso_off=(-2, 1), head_off=(-2, 1), shear_top_dx=-2
            ),
        ]

    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, (i * w, 0))
    sheet.save(SPRITES / out_name)
    print(f"SAVED {SPRITES / out_name} ({sheet.size[0]}x{sheet.size[1]})")


def main() -> None:
    build_kaelen_sheet_from_original("kaelen_espadachim.png", "kaelen_espadachim_anim.png")
    build_kaelen_sheet_from_original("kaelen_guerreiro.png", "kaelen_guerreiro_anim.png")
    build_kaelen_sheet_from_original("kaelen_arcanista.png", "kaelen_arcanista_anim.png")

    build_enemy_sheet_from_original("frost_wraith_sprite.png", "frost_wraith_anim.png", floating=True)
    build_enemy_sheet_from_original("desert_automaton_sprite.png", "desert_automaton_anim.png", floating=False)
    build_enemy_sheet_from_original("spore_wraith_sprite.png", "spore_wraith_anim.png", floating=True)
    build_enemy_sheet_from_original("eclipse_zealot_sprite.png", "eclipse_zealot_anim.png", floating=False)
    build_enemy_sheet_from_original("ash_warden_sprite.png", "ash_warden_anim.png", floating=False)
    print("PIXEL_PRESERVING_SHEETS_OK")


if __name__ == "__main__":
    main()
