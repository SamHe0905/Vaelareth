#!/usr/bin/env python3
"""High-craft 16-bit animated spritesheet & VFX generator for Vaelareth.
Produces:
- 3 Kaelen Battle Style sheets (6 cols x 4 rows, 40x46/frame = 240x184, NO baked shadow):
    Row 0: Down (Idle1, Idle2, WalkContactL, WalkPassL, WalkContactR, WalkPassR)
    Row 1: Side-Right (Idle1, Idle2, WalkContactL, WalkPassL, WalkContactR, WalkPassR)
    Row 2: Up-Back (Idle1, Idle2, WalkContactL, WalkPassL, WalkContactR, WalkPassR)
    Row 3: Actions (AtkWindup, AtkStrike, AtkFollow, DashLean, HurtRecoil, DeathKneel)
- 5 Animated Enemy sheets (4 cols x 1 row, 40x44/frame = 160x44, NO baked shadow)
- Grounded entity_shadow.png, dust_puff.png (4 frames), impact_ring.png (4 frames),
  and upgraded multi-layered slash_arc.png (3 frames).
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"

OUTLINE = (16, 20, 36, 255)
SKIN_HI = (248, 214, 190, 255)
SKIN_MID = (224, 178, 152, 255)
SKIN_SH = (174, 126, 106, 255)
HAIR_HI = (118, 106, 128, 255)
HAIR_MID = (66, 52, 62, 255)
HAIR_SH = (34, 28, 44, 255)
SCARF_HI = (232, 238, 248, 255)
SCARF_MID = (164, 174, 192, 255)
SCARF_SH = (106, 118, 138, 255)
BOOT_HI = (84, 72, 68, 255)
BOOT_SH = (38, 34, 44, 255)


def add_selective_outline(img: Image.Image, col: tuple[int, int, int, int] = OUTLINE) -> None:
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


def quantize_frame(img: Image.Image, colors: int = 36) -> Image.Image:
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= 140 else 0)
    q = rgba.convert("RGB").quantize(
        colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    ).convert("RGBA")
    q.putalpha(alpha)
    return q


def draw_kaelen_frame(
    style: str,
    row: int,
    col: int,
) -> Image.Image:
    """Renders one 40x46 Kaelen frame (drawn at 80x92 -> quantized 40x46 with crisp outline).
    Feet plant cleanly near y=88 (y=44 in 40x46) so the grounded floor shadow aligns at y=0!
    """
    pal_map = {
        "espadachim": {
            "armor_hi": (146, 178, 208, 255),
            "armor_mid": (82, 108, 144, 255),
            "armor_sh": (42, 56, 82, 255),
            "accent_hi": (132, 246, 255, 255),
            "accent_mid": (46, 186, 224, 255),
            "blade_hi": (212, 252, 255, 255),
            "blade_mid": (92, 220, 246, 255),
        },
        "guerreiro": {
            "armor_hi": (176, 194, 218, 255),
            "armor_mid": (98, 118, 152, 255),
            "armor_sh": (48, 58, 84, 255),
            "accent_hi": (255, 216, 108, 255),
            "accent_mid": (212, 142, 46, 255),
            "blade_hi": (255, 236, 164, 255),
            "blade_mid": (228, 168, 62, 255),
        },
        "arcanista": {
            "armor_hi": (138, 128, 198, 255),
            "armor_mid": (74, 68, 128, 255),
            "armor_sh": (36, 32, 72, 255),
            "accent_hi": (196, 164, 255, 255),
            "accent_mid": (124, 84, 236, 255),
            "blade_hi": (224, 196, 255, 255),
            "blade_mid": (146, 104, 255, 255),
        },
    }
    p = pal_map[style]
    cw, ch = 80, 92
    img = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 40
    foot_y = 88

    # Determine stride, torso bob, arm swing, scarf flutter, pose offsets
    bob = 0
    leg_l = (0, 0)  # (dx, dy lift)
    leg_r = (0, 0)
    arm_l = (0, 0)
    arm_r = (0, 0)
    scarf_dx = 0
    torso_lean = 0
    kneel = False

    if row in (0, 1, 2):
        # 0: Idle1, 1: Idle2, 2: WalkContactL, 3: WalkPassL, 4: WalkContactR, 5: WalkPassR
        if col == 0:
            bob = 0
            scarf_dx = 0
        elif col == 1:
            bob = 1  # gentle breath down 0.5px
            scarf_dx = 2
        elif col == 2:
            # Contact Left forward, Right back — planted firm!
            bob = 1
            if row == 1:
                leg_l = (7, 0)
                leg_r = (-7, -1)
                arm_l = (-6, 0)
                arm_r = (6, -1)
            else:
                leg_l = (-1, 1)
                leg_r = (1, -5)
                arm_l = (0, -3)
                arm_r = (0, 3)
            scarf_dx = -3
        elif col == 3:
            # Passing Left — steady neutral height, right leg lifts past center
            bob = -2
            if row == 1:
                leg_l = (2, 0)
                leg_r = (-1, -4)
                arm_l = (-2, 0)
                arm_r = (2, 0)
            else:
                leg_l = (0, 0)
                leg_r = (0, -2)
            scarf_dx = -5
        elif col == 4:
            # Contact Right forward, Left back — planted firm!
            bob = 1
            if row == 1:
                leg_l = (-7, -1)
                leg_r = (7, 0)
                arm_l = (6, -1)
                arm_r = (-6, 0)
            else:
                leg_l = (-1, -5)
                leg_r = (1, 1)
                arm_l = (0, 3)
                arm_r = (0, -3)
            scarf_dx = -2
        elif col == 5:
            # Passing Right
            bob = -2
            if row == 1:
                leg_l = (-1, -4)
                leg_r = (2, 0)
                arm_l = (2, 0)
                arm_r = (-2, 0)
            else:
                leg_l = (0, -2)
                leg_r = (0, 0)
            scarf_dx = -4
    else:
        # Row 3: Action poses (facing right / 3-4)
        if col == 0:
            # Attack anticipation (coil back)
            bob = 3
            torso_lean = -5
            leg_l = (-6, 0)
            leg_r = (4, 0)
            arm_r = (-10, -4)
            scarf_dx = -6
        elif col == 1:
            # Attack strike (full lunge forward!)
            bob = 2
            torso_lean = 7
            leg_l = (-8, 0)
            leg_r = (9, 0)
            arm_r = (14, -2)
            scarf_dx = -10
        elif col == 2:
            # Attack follow-through
            bob = 1
            torso_lean = 3
            leg_l = (-4, 0)
            leg_r = (6, 0)
            arm_r = (10, 4)
            scarf_dx = -7
        elif col == 3:
            # Dash low aerodynamic lean
            bob = 4
            torso_lean = 9
            leg_l = (-10, -2)
            leg_r = (8, 0)
            arm_l = (-10, -2)
            arm_r = (-8, 2)
            scarf_dx = -14
        elif col == 4:
            # Hurt recoil
            bob = 2
            torso_lean = -6
            leg_l = (-4, 0)
            leg_r = (4, -2)
            arm_l = (-6, -8)
            arm_r = (6, -8)
            scarf_dx = 6
        elif col == 5:
            # Death / Kneel collapse
            kneel = True
            bob = 14
            torso_lean = 4
            scarf_dx = -4

    ty = 38 + bob
    hx = cx + torso_lean // 2
    hy = 12 + bob

    # --- LEGS & BOOTS (explicitly grounded!) ---
    if kneel:
        d.rectangle((cx - 12, foot_y - 12, cx + 10, foot_y), fill=BOOT_SH)
        d.rectangle((cx - 10, foot_y - 10, cx + 8, foot_y - 3), fill=BOOT_HI)
    elif row == 1 or row == 3:
        # Side / 3-4 profile legs (far leg darker, near leg brighter)
        # Back leg
        blx = cx + leg_r[0]
        bly = foot_y + leg_r[1]
        d.polygon([(cx - 2, ty + 24), (cx + 4, ty + 24), (blx + 4, bly - 8), (blx - 4, bly - 8)], fill=p["armor_sh"])
        d.rectangle((blx - 5, bly - 10, blx + 7, bly), fill=BOOT_SH)
        d.rectangle((blx - 3, bly - 8, blx + 5, bly - 3), fill=BOOT_HI)
        # Front leg
        flx = cx + leg_l[0]
        fly = foot_y + leg_l[1]
        d.polygon([(cx - 4, ty + 24), (cx + 3, ty + 24), (flx + 4, fly - 8), (flx - 4, fly - 8)], fill=p["armor_mid"])
        d.rectangle((flx - 5, fly - 10, flx + 8, fly), fill=BOOT_SH)
        d.rectangle((flx - 3, fly - 9, flx + 6, fly - 3), fill=BOOT_HI)
    else:
        # Front (row 0) or Back (row 2) dual boots with distinct stride
        lx = cx - 8 + leg_l[0]
        ly = foot_y + leg_l[1]
        rx = cx + 8 + leg_r[0]
        ry = foot_y + leg_r[1]
        # Trousers
        d.rectangle((lx - 4, ty + 22, lx + 4, ly - 8), fill=p["armor_sh"])
        d.rectangle((rx - 4, ty + 22, rx + 4, ry - 8), fill=p["armor_sh"])
        # Boots
        d.rectangle((lx - 5, ly - 10, lx + 5, ly), fill=BOOT_SH)
        d.rectangle((lx - 3, ly - 9, lx + 3, ly - 3), fill=BOOT_HI)
        d.rectangle((rx - 5, ry - 10, rx + 5, ry), fill=BOOT_SH)
        d.rectangle((rx - 3, ry - 9, rx + 3, ry - 3), fill=BOOT_HI)

    # --- BACK CAPE / FLUTTERING SCARF TAIL ---
    if row in (0, 1, 3):
        d.polygon(
            [
                (hx - 10, ty + 2),
                (hx - 18 + scarf_dx, ty + 18),
                (hx - 10 + scarf_dx, ty + 26),
                (hx - 2, ty + 12),
            ],
            fill=SCARF_SH,
        )
        d.polygon(
            [
                (hx - 8, ty + 2),
                (hx - 15 + scarf_dx, ty + 14),
                (hx - 9 + scarf_dx, ty + 20),
                (hx - 3, ty + 10),
            ],
            fill=SCARF_MID,
        )

    # --- TORSO / ARMOR / TUNIC ---
    t_w = 13 if (row == 1 or row == 3) else 15
    d.polygon(
        [
            (hx - t_w, ty),
            (hx + t_w, ty),
            (hx + t_w - 2, ty + 28),
            (hx - t_w + 2, ty + 28),
        ],
        fill=p["armor_sh"],
    )
    d.polygon(
        [
            (hx - t_w + 3, ty + 2),
            (hx + t_w - 3, ty + 2),
            (hx + t_w - 4, ty + 25),
            (hx - t_w + 4, ty + 25),
        ],
        fill=p["armor_mid"],
    )
    # Chest highlight plate / trim
    d.rectangle((hx - t_w + 6, ty + 4, hx + t_w - 6, ty + 14), fill=p["armor_hi"])
    # Belt & glowing Core buckle
    d.rectangle((hx - t_w + 2, ty + 20, hx + t_w - 2, ty + 25), fill=BOOT_SH)
    d.rectangle((hx - 3, ty + 20, hx + 3, ty + 25), fill=p["accent_hi"])

    # Heavy Guerreiro shoulder pauldrons
    if style == "guerreiro":
        d.ellipse((hx - t_w - 5, ty - 2, hx - t_w + 7, ty + 12), fill=p["armor_hi"])
        d.ellipse((hx + t_w - 7, ty - 2, hx + t_w + 5, ty + 12), fill=p["armor_hi"])
        d.rectangle((hx - t_w - 3, ty + 2, hx - t_w + 5, ty + 5), fill=p["accent_mid"])
        d.rectangle((hx + t_w - 5, ty + 2, hx + t_w + 3, ty + 5), fill=p["accent_mid"])

    # --- ARMS & WEAPON ---
    if row == 2:
        # Back view: weapon slung or held at side + flowing scarf over back
        d.rectangle((hx - 17, ty + 4 + arm_l[1], hx - 11, ty + 20 + arm_l[1]), fill=p["armor_mid"])
        d.rectangle((hx + 11, ty + 4 + arm_r[1], hx + 17, ty + 20 + arm_r[1]), fill=p["armor_mid"])
        # Back scarf ribbon
        d.polygon(
            [(hx - 12, ty), (hx + 12, ty), (hx + 10 + scarf_dx // 2, ty + 16), (hx - 10 + scarf_dx // 2, ty + 14)],
            fill=SCARF_MID,
        )
        d.rectangle((hx - 10, ty, hx + 10, ty + 6), fill=SCARF_HI)
        # Diagonal blade across back/right
        d.line([(hx + 14, ty + 18), (hx + 22, ty - 8)], fill=p["blade_mid"], width=4)
        d.line([(hx + 15, ty + 16), (hx + 22, ty - 8)], fill=p["blade_hi"], width=2)
    elif row == 0:
        # Front view: arms swing vertically, glowing weapon on right hand, runic spark on left
        d.rectangle((hx - 18, ty + 4 + arm_l[1], hx - 12, ty + 22 + arm_l[1]), fill=p["armor_mid"])
        d.rectangle((hx - 17, ty + 18 + arm_l[1], hx - 13, ty + 23 + arm_l[1]), fill=SKIN_MID)
        d.rectangle((hx + 12, ty + 4 + arm_r[1], hx + 18, ty + 22 + arm_r[1]), fill=p["armor_mid"])
        d.rectangle((hx + 13, ty + 18 + arm_r[1], hx + 17, ty + 23 + arm_r[1]), fill=SKIN_MID)
        # Style weapon
        if style == "arcanista":
            d.ellipse((hx + 16, ty + 10 + arm_r[1], hx + 26, ty + 20 + arm_r[1]), fill=p["blade_mid"])
            d.ellipse((hx + 19, ty + 13 + arm_r[1], hx + 23, ty + 17 + arm_r[1]), fill=p["blade_hi"])
        else:
            w_thick = 5 if style == "guerreiro" else 3
            d.line([(hx + 16, ty + 20 + arm_r[1]), (hx + 24, ty - 2 + arm_r[1])], fill=p["blade_mid"], width=w_thick)
            d.line([(hx + 16, ty + 19 + arm_r[1]), (hx + 24, ty - 2 + arm_r[1])], fill=p["blade_hi"], width=max(1, w_thick - 2))
    else:
        # Side-Right (Row 1) & Action (Row 3)
        # Near arm
        ax = hx + 6 + arm_r[0]
        ay = ty + 12 + arm_r[1]
        d.line([(hx + 4, ty + 6), (ax, ay)], fill=p["armor_hi"], width=6)
        d.ellipse((ax - 3, ay - 3, ax + 3, ay + 3), fill=SKIN_HI)
        # Weapon swing/carry
        if row == 3 and col == 1:
            # Extended heroic strike!
            if style == "arcanista":
                d.ellipse((ax + 4, ay - 8, ax + 18, ay + 6), fill=p["blade_mid"])
                d.ellipse((ax + 8, ay - 4, ax + 14, ay + 2), fill=p["blade_hi"])
            else:
                w_thick = 6 if style == "guerreiro" else 4
                d.line([(ax, ay), (min(cw - 3, ax + 20), ay - 8)], fill=p["blade_mid"], width=w_thick)
                d.line([(ax + 2, ay - 1), (min(cw - 3, ax + 20), ay - 8)], fill=p["blade_hi"], width=2)
        elif row == 3 and col == 0:
            # Windup behind shoulder
            d.line([(ax, ay), (max(4, ax - 14), ay - 14)], fill=p["blade_mid"], width=4)
            d.line([(ax, ay), (max(4, ax - 14), ay - 14)], fill=p["blade_hi"], width=2)
        elif style == "arcanista":
            d.ellipse((ax + 3, ay - 5, ax + 13, ay + 5), fill=p["blade_mid"])
            d.ellipse((ax + 6, ay - 2, ax + 10, ay + 2), fill=p["blade_hi"])
        else:
            w_thick = 5 if style == "guerreiro" else 3
            d.line([(ax, ay), (min(cw - 4, ax + 14), ay - 14)], fill=p["blade_mid"], width=w_thick)
            d.line([(ax, ay), (min(cw - 4, ax + 14), ay - 14)], fill=p["blade_hi"], width=2)

    # --- SCARF COLLAR ---
    d.rectangle((hx - 12, ty - 2, hx + 12, ty + 6), fill=SCARF_MID)
    d.rectangle((hx - 10, ty - 2, hx + 10, ty + 3), fill=SCARF_HI)

    # --- HEAD, HAIR, EYES & KAELEN'S SCAR ---
    d.ellipse((hx - 13, hy + 4, hx + 13, hy + 28), fill=SKIN_SH)
    d.ellipse((hx - 11, hy + 5, hx + 11, hy + 26), fill=SKIN_MID)
    d.ellipse((hx - 9, hy + 6, hx + 9, hy + 23), fill=SKIN_HI)

    if row == 0:
        # Front face: crisp eyes + scar on left cheek
        d.rectangle((hx - 7, hy + 15, hx - 3, hy + 19), fill=(22, 26, 42, 255))
        d.rectangle((hx - 6, hy + 16, hx - 4, hy + 18), fill=p["accent_hi"])
        d.rectangle((hx + 3, hy + 15, hx + 7, hy + 19), fill=(22, 26, 42, 255))
        d.rectangle((hx + 4, hy + 16, hx + 6, hy + 18), fill=p["accent_hi"])
        d.line([(hx - 8, hy + 19), (hx - 5, hy + 23)], fill=(196, 86, 72, 255), width=2)
    elif row == 1 or row == 3:
        # Side-right face: focused eye + scar
        d.rectangle((hx + 2, hy + 15, hx + 7, hy + 19), fill=(22, 26, 42, 255))
        d.rectangle((hx + 4, hy + 16, hx + 6, hy + 18), fill=p["accent_hi"])
        d.line([(hx + 1, hy + 20), (hx + 5, hy + 23)], fill=(196, 86, 72, 255), width=2)

    # Spiky heroic 16-bit hair
    if row == 2:
        # Full back of head hair
        d.ellipse((hx - 14, hy + 1, hx + 14, hy + 26), fill=HAIR_MID)
        d.polygon([(hx - 14, hy + 12), (hx - 10, hy), (hx + 10, hy), (hx + 14, hy + 12)], fill=HAIR_HI)
        d.polygon([(hx - 12, hy + 16), (hx + 12, hy + 16), (hx + 10, hy + 27), (hx - 10, hy + 27)], fill=HAIR_SH)
    else:
        d.polygon(
            [
                (hx - 15, hy + 16),
                (hx - 14, hy + 4),
                (hx - 4, hy - 1),
                (hx + 8, hy),
                (hx + 15, hy + 7),
                (hx + 14, hy + 16),
                (hx + 8, hy + 11),
                (hx, hy + 14),
                (hx - 8, hy + 11),
            ],
            fill=HAIR_MID,
        )
        d.polygon([(hx - 10, hy + 4), (hx + 6, hy + 2), (hx + 11, hy + 8), (hx - 6, hy + 9)], fill=HAIR_HI)
        d.polygon([(hx - 15, hy + 14), (hx - 10, hy + 10), (hx - 10, hy + 20)], fill=HAIR_SH)

    small = quantize_frame(img.resize((40, 46), Image.Resampling.LANCZOS), 36)
    add_selective_outline(small)
    return small


def build_kaelen_sheets() -> None:
    mapping = [
        ("espadachim", "kaelen_espadachim_anim.png"),
        ("guerreiro", "kaelen_guerreiro_anim.png"),
        ("arcanista", "kaelen_arcanista_anim.png"),
    ]
    for style, filename in mapping:
        sheet = Image.new("RGBA", (40 * 6, 46 * 4), (0, 0, 0, 0))
        for r in range(4):
            for c in range(6):
                fr = draw_kaelen_frame(style, r, c)
                sheet.paste(fr, (c * 40, r * 46))
        sheet.save(SPRITES / filename)
        print(f"SAVED {SPRITES / filename}")


def build_enemy_anim_sheets() -> None:
    """4-column animated sheets (Idle1, Stride2, Lunge, Hurt) without baked shadow."""
    specs = [
        ("frost_wraith_anim.png", (142, 232, 255, 255), (56, 146, 206, 255), (26, 62, 114, 255), (206, 252, 255, 255), "wraith"),
        ("desert_automaton_anim.png", (214, 168, 86, 255), (124, 92, 54, 255), (58, 42, 34, 255), (255, 198, 72, 255), "automaton"),
        ("spore_wraith_anim.png", (112, 248, 186, 255), (38, 154, 118, 255), (20, 74, 68, 255), (168, 255, 224, 255), "wraith"),
        ("eclipse_zealot_anim.png", (184, 52, 88, 255), (96, 24, 52, 255), (38, 14, 30, 255), (255, 84, 116, 255), "zealot"),
        ("ash_warden_anim.png", (166, 118, 214, 255), (84, 58, 122, 255), (38, 26, 58, 255), (228, 134, 255, 255), "zealot"),
    ]
    for filename, hi, mid, sh, glow, kind in specs:
        sheet = Image.new("RGBA", (40 * 4, 44), (0, 0, 0, 0))
        for col in range(4):
            cw, ch = 80, 88
            img = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            d = ImageDraw.Draw(img)
            cx = 40
            bob = 0 if col == 0 else (-4 if col == 1 else (3 if col == 2 else -2))
            lean = 0 if col < 2 else (7 if col == 2 else -6)
            hx = cx + lean // 2
            ty = 26 + bob

            if kind == "automaton":
                # Grounded mechanical legs with stride
                l_off = 5 if col == 1 else (-4 if col == 2 else 0)
                r_off = -5 if col == 1 else (5 if col == 2 else 0)
                d.rectangle((cx - 12 + l_off, 68, cx - 3 + l_off, 84), fill=sh)
                d.rectangle((cx + 3 + r_off, 68, cx + 12 + r_off, 84), fill=sh)
                d.polygon([(hx - 18, ty), (hx + 18, ty), (hx + 14, 70), (hx - 14, 70)], fill=mid)
                d.polygon([(hx - 13, ty + 4), (hx + 13, ty + 4), (hx + 10, 64), (hx - 10, 64)], fill=hi)
                d.ellipse((hx - 9, ty + 14, hx + 9, ty + 32), fill=sh)
                d.ellipse((hx - 5, ty + 18, hx + 5, ty + 28), fill=glow)
                d.rectangle((hx - 10, ty - 14, hx + 10, ty + 2), fill=mid)
                d.rectangle((hx - 6, ty - 8, hx + 6, ty - 4), fill=glow)
                # Halberd arm
                ax = hx + 18 + (6 if col == 2 else 0)
                d.line([(ax, ty - 14), (ax, 76)], fill=hi, width=4)
                d.polygon([(ax, ty - 16), (ax + 12, ty - 6), (ax, ty + 6)], fill=glow)
            elif kind == "zealot":
                # Grounded robed cultist stride
                l_off = 4 if col == 1 else (-3 if col == 2 else 0)
                d.rectangle((cx - 10 + l_off, 72, cx - 2 + l_off, 84), fill=sh)
                d.rectangle((cx + 2 - l_off, 72, cx + 10 - l_off, 84), fill=sh)
                d.polygon([(hx - 16, 78), (hx - 12, ty), (hx + 12, ty), (hx + 16, 78)], fill=sh)
                d.polygon([(hx - 11, 74), (hx - 8, ty + 2), (hx + 8, ty + 2), (hx + 11, 74)], fill=mid)
                d.polygon([(hx - 12, ty + 4), (hx - 9, ty - 16), (hx, ty - 20), (hx + 9, ty - 16), (hx + 12, ty + 4)], fill=hi)
                d.ellipse((hx - 7, ty - 12, hx + 7, ty + 2), fill=sh)
                d.rectangle((hx - 5, ty - 6, hx - 2, ty - 3), fill=glow)
                d.rectangle((hx + 2, ty - 6, hx + 5, ty - 3), fill=glow)
                ax = hx + 15 + (6 if col == 2 else 0)
                d.line([(ax, ty - 14), (ax, 78)], fill=mid, width=4)
                d.ellipse((ax - 6, ty - 20, ax + 6, ty - 8), fill=glow)
            else:
                # Floating spectral wraith (wisps sway, separate floor shadow stays pinned!)
                wisp_dx = -4 if col == 1 else (4 if col == 2 else 0)
                d.polygon([(hx - 16, ty + 8), (hx + 16, ty + 8), (hx + 8 + wisp_dx, 74), (hx, 64), (hx - 8 + wisp_dx, 74)], fill=sh)
                d.polygon([(hx - 13, ty + 4), (hx + 13, ty + 4), (hx + 6 + wisp_dx, 64), (hx - 6 + wisp_dx, 64)], fill=mid)
                d.ellipse((hx - 14, ty - 14, hx + 14, ty + 14), fill=hi)
                d.ellipse((hx - 9, ty - 8, hx + 9, ty + 8), fill=sh)
                d.rectangle((hx - 6, ty - 3, hx - 2, ty + 1), fill=glow)
                d.rectangle((hx + 2, ty - 3, hx + 6, ty + 1), fill=glow)
                # Spectral claws
                claw_x = hx + 18 + (6 if col == 2 else 0)
                d.polygon([(hx + 10, ty + 4), (claw_x, ty - 2), (hx + 14, ty + 12)], fill=glow)

            small = quantize_frame(img.resize((40, 44), Image.Resampling.LANCZOS), 32)
            add_selective_outline(small)
            sheet.paste(small, (col * 40, 0))
        sheet.save(SPRITES / filename)
        print(f"SAVED {SPRITES / filename}")


def build_vfx_sprites() -> None:
    # 1. Grounded soft elliptical entity shadow (26x10)
    sh = Image.new("RGBA", (26, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    d.ellipse((1, 1, 24, 8), fill=(10, 14, 28, 95))
    d.ellipse((4, 2, 21, 7), fill=(8, 12, 24, 155))
    sh.save(SPRITES / "entity_shadow.png")

    # 2. 4-frame pixel dust puff (32x8 -> 4 frames of 8x8)
    dust = Image.new("RGBA", (32, 8), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dust)
    dd.ellipse((2, 3, 5, 6), fill=(235, 242, 252, 220))
    dd.ellipse((9, 2, 14, 6), fill=(235, 242, 252, 200))
    dd.ellipse((17, 1, 22, 6), fill=(220, 232, 245, 140))
    dd.ellipse((25, 2, 30, 5), fill=(210, 224, 240, 75))
    dust.save(SPRITES / "dust_puff.png")

    # 3. 4-frame expanding impact ring (96x24 -> 4 frames of 24x24)
    ring = Image.new("RGBA", (96, 24), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    radii = [(4, 255, 2), (7, 215, 2), (9, 145, 1), (11, 70, 1)]
    for i, (rad, alpha, width) in enumerate(radii):
        cx = i * 24 + 12
        cy = 12
        rd.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), outline=(255, 255, 255, alpha), width=width)
    ring.save(SPRITES / "impact_ring.png")

    # 4. Upgraded crisp 3-frame curved crescent slash arc (96x32 -> 3 frames of 32x32)
    slash = Image.new("RGBA", (96, 32), (0, 0, 0, 0))
    sd = ImageDraw.Draw(slash)
    for i in range(3):
        ox = i * 32
        # Outer crescent smear
        span_start = -70 - i * 10
        span_end = 70 + i * 10
        sd.arc((ox + 2, 2, ox + 30, 30), span_start, span_end, fill=(210, 242, 255, 175), width=5 + i)
        # Bright hot leading edge
        sd.arc((ox + 4, 4, ox + 28, 28), span_start + 8, span_end - 8, fill=(255, 255, 255, 255), width=2 + (i // 2))
        if i == 2:
            # Finisher inner secondary crescent
            sd.arc((ox + 7, 7, ox + 25, 25), -65, 65, fill=(255, 246, 200, 220), width=2)
    slash.save(SPRITES / "slash_arc.png")
    print("VFX_SPRITES_OK")


def sanitize_alpha_fringes() -> None:
    """Removes stray faint-alpha noise pixels (0 < a < 100) from crisp sprite cutouts."""
    skip = {"glow_halo.png", "entity_shadow.png", "dust_puff.png", "impact_ring.png", "slash_arc.png", "kravok_shadow.png", "telegraph_ring.png"}
    cleaned = 0
    for folder in (SPRITES, ROOT / "src" / "assets" / "portraits"):
        for png in folder.glob("*.png"):
            if png.name in skip or png.name.endswith("_map.png") or png.name in ("world_map_bg.png", "title_bg.png", "logo_vaelareth.png"):
                continue
            img = Image.open(png).convert("RGBA")
            pix = img.load()
            w, h = img.size
            changed = False
            for y in range(h):
                for x in range(w):
                    r, g, b, a = pix[x, y]
                    # Keep grounded shadow ellipse pixels at bottom of legacy NPC sprites intact (y >= h-7)
                    if 0 < a < 85 and y < h - 7:
                        pix[x, y] = (0, 0, 0, 0)
                        changed = True
            if changed:
                img.save(png)
                cleaned += 1
    print(f"ALPHA_FRINGE_SANITIZED count={cleaned}")


if __name__ == "__main__":
    build_kaelen_sheets()
    build_enemy_anim_sheets()
    build_vfx_sprites()
    sanitize_alpha_fringes()
