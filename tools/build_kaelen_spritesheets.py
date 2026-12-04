#!/usr/bin/env python3
"""Generates original 16-bit 4-direction multi-frame spritesheets (48x48 per cell, 23 cols x 4 rows)
for Kaelen's 3 combat styles: Espadachim Arcano, Guerreiro de Midreth, and Arcanista da Forca.

Row layout (4 directions):
  0 = down, 1 = up, 2 = right, 3 = left

Column layout (23 frames per direction):
  0..2   : idle (3)
  3..6   : walk (4)
  7..9   : attack1 (3)
  10..12 : attack2 (3)
  13..15 : attack3 (3)
  16..17 : dash (2)
  18..19 : hurt (2)
  20..22 : dead (3)
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"

CELL = 48
SCALE = 2
HI = CELL * SCALE  # 96x96 super-sampled canvas -> crisp 48x48 16-bit pixel art
COLS = 23
ROWS = 4

OUTLINE = (20, 18, 30, 255)

PALETTES: dict[str, dict[str, tuple[int, int, int, int]]] = {
    "espadachim": {
        "hair_hi": (122, 78, 56, 255),
        "hair_mid": (82, 48, 36, 255),
        "hair_sh": (48, 28, 24, 255),
        "skin_hi": (236, 198, 174, 255),
        "skin_mid": (208, 162, 138, 255),
        "skin_sh": (162, 114, 98, 255),
        "cloth_hi": (128, 144, 162, 255),
        "cloth_mid": (84, 96, 114, 255),
        "cloth_sh": (48, 56, 72, 255),
        "accent_hi": (106, 224, 248, 255),
        "accent_mid": (52, 152, 204, 255),
        "accent_sh": (28, 92, 142, 255),
        "cape_hi": (118, 134, 152, 255),
        "cape_mid": (74, 86, 104, 255),
        "cape_sh": (44, 52, 68, 255),
        "pants_mid": (46, 54, 72, 255),
        "pants_sh": (28, 34, 48, 255),
        "boot_hi": (116, 76, 54, 255),
        "boot_sh": (64, 40, 30, 255),
        "blade_hi": (234, 246, 255, 255),
        "blade_mid": (154, 182, 206, 255),
        "blade_sh": (78, 100, 126, 255),
        "glow": (84, 236, 255, 255),
        "glow_core": (235, 252, 255, 255),
    },
    "guerreiro": {
        "hair_hi": (118, 72, 48, 255),
        "hair_mid": (76, 44, 32, 255),
        "hair_sh": (44, 26, 22, 255),
        "skin_hi": (234, 194, 168, 255),
        "skin_mid": (204, 156, 130, 255),
        "skin_sh": (156, 108, 92, 255),
        "cloth_hi": (182, 198, 214, 255),
        "cloth_mid": (122, 138, 158, 255),
        "cloth_sh": (68, 80, 98, 255),
        "accent_hi": (244, 210, 128, 255),
        "accent_mid": (196, 146, 72, 255),
        "accent_sh": (124, 84, 42, 255),
        "cape_hi": (196, 68, 62, 255),
        "cape_mid": (146, 42, 42, 255),
        "cape_sh": (92, 24, 28, 255),
        "pants_mid": (78, 88, 108, 255),
        "pants_sh": (44, 52, 68, 255),
        "boot_hi": (148, 162, 182, 255),
        "boot_sh": (72, 82, 102, 255),
        "blade_hi": (240, 248, 255, 255),
        "blade_mid": (168, 188, 210, 255),
        "blade_sh": (88, 104, 128, 255),
        "glow": (255, 206, 92, 255),
        "glow_core": (255, 248, 212, 255),
    },
    "arcanista": {
        "hair_hi": (116, 76, 54, 255),
        "hair_mid": (74, 44, 34, 255),
        "hair_sh": (42, 24, 22, 255),
        "skin_hi": (240, 202, 176, 255),
        "skin_mid": (212, 168, 140, 255),
        "skin_sh": (166, 120, 100, 255),
        "cloth_hi": (108, 118, 176, 255),
        "cloth_mid": (66, 74, 126, 255),
        "cloth_sh": (38, 42, 82, 255),
        "accent_hi": (122, 226, 255, 255),
        "accent_mid": (72, 148, 232, 255),
        "accent_sh": (42, 86, 164, 255),
        "cape_hi": (92, 102, 158, 255),
        "cape_mid": (56, 62, 110, 255),
        "cape_sh": (32, 36, 72, 255),
        "pants_mid": (40, 44, 74, 255),
        "pants_sh": (24, 26, 48, 255),
        "boot_hi": (88, 66, 78, 255),
        "boot_sh": (46, 34, 48, 255),
        "blade_hi": (182, 242, 255, 255),
        "blade_mid": (92, 188, 248, 255),
        "blade_sh": (48, 106, 186, 255),
        "glow": (92, 224, 255, 255),
        "glow_core": (238, 252, 255, 255),
    },
}


def pose_params(col: int) -> dict[str, float | str]:
    if col <= 2:
        # idle (0..2)
        bob = (0.0, -1.5, -0.5)[col]
        cape = (0.0, 2.5, -1.5)[col]
        return {"kind": "idle", "bob": bob, "l_leg": 0.0, "r_leg": 0.0, "l_arm": 0.0, "r_arm": 0.0, "cape": cape, "lean": 0.0, "phase": float(col)}
    if col <= 6:
        # walk (3..6): stride L, pass, stride R, pass
        idx = col - 3
        l_leg = (8.0, 1.0, -8.0, -1.0)[idx]
        r_leg = (-8.0, -1.0, 8.0, 1.0)[idx]
        bob = (-3.0, 0.0, -3.0, 0.0)[idx]
        cape = (5.0, 2.0, 6.0, 1.5)[idx]
        return {"kind": "walk", "bob": bob, "l_leg": l_leg, "r_leg": r_leg, "l_arm": -l_leg * 0.75, "r_arm": -r_leg * 0.75, "cape": cape, "lean": 3.0, "phase": float(idx)}
    if col <= 9:
        # attack1 (7..9)
        idx = col - 7
        return {"kind": "attack1", "bob": (0.0, -2.0, 0.0)[idx], "l_leg": (-4.0, 7.0, 5.0)[idx], "r_leg": (4.0, -5.0, -3.0)[idx], "l_arm": (-4.0, 6.0, 3.0)[idx], "r_arm": (-10.0, 14.0, 8.0)[idx], "cape": (-4.0, 9.0, 5.0)[idx], "lean": (-5.0, 8.0, 4.0)[idx], "phase": float(idx)}
    if col <= 12:
        # attack2 (10..12)
        idx = col - 10
        return {"kind": "attack2", "bob": (0.0, -2.5, 0.0)[idx], "l_leg": (5.0, -6.0, -3.0)[idx], "r_leg": (-4.0, 8.0, 5.0)[idx], "l_arm": (6.0, -8.0, -3.0)[idx], "r_arm": (12.0, -14.0, -6.0)[idx], "cape": (4.0, -8.0, -4.0)[idx], "lean": (5.0, -6.0, -2.0)[idx], "phase": float(idx)}
    if col <= 15:
        # attack3 (13..15) heavy finisher
        idx = col - 13
        return {"kind": "attack3", "bob": (2.0, -4.0, 1.0)[idx], "l_leg": (-5.0, 10.0, 7.0)[idx], "r_leg": (5.0, -7.0, -5.0)[idx], "l_arm": (-8.0, 12.0, 7.0)[idx], "r_arm": (-14.0, 18.0, 11.0)[idx], "cape": (-6.0, 13.0, 8.0)[idx], "lean": (-7.0, 11.0, 5.0)[idx], "phase": float(idx)}
    if col <= 17:
        # dash (16..17)
        idx = col - 16
        return {"kind": "dash", "bob": (-3.0, -4.5)[idx], "l_leg": (10.0, 12.0)[idx], "r_leg": (-10.0, -12.0)[idx], "l_arm": (-10.0, -12.0)[idx], "r_arm": (-8.0, -10.0)[idx], "cape": (14.0, 17.0)[idx], "lean": (12.0, 14.0)[idx], "phase": float(idx)}
    if col <= 19:
        # hurt (18..19)
        idx = col - 18
        return {"kind": "hurt", "bob": (-2.0, 0.0)[idx], "l_leg": (-5.0, -2.0)[idx], "r_leg": (4.0, 2.0)[idx], "l_arm": (-10.0, -5.0)[idx], "r_arm": (10.0, 4.0)[idx], "cape": (-10.0, -5.0)[idx], "lean": (-10.0, -4.0)[idx], "phase": float(idx)}
    # dead (20..22)
    idx = col - 20
    return {"kind": "dead", "bob": 0.0, "l_leg": 0.0, "r_leg": 0.0, "l_arm": 0.0, "r_arm": 0.0, "cape": 0.0, "lean": 0.0, "phase": float(idx)}


def draw_orb(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, pal: dict[str, tuple[int, int, int, int]]) -> None:
    d.ellipse((cx - r * 1.4, cy - r * 1.4, cx + r * 1.4, cy + r * 1.4), fill=(pal["glow"][0], pal["glow"][1], pal["glow"][2], 95))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=pal["glow"])
    d.ellipse((cx - r * 0.48, cy - r * 0.48, cx + r * 0.48, cy + r * 0.48), fill=pal["glow_core"])


def draw_sword(
    d: ImageDraw.ImageDraw,
    hx: float,
    hy: float,
    ang_deg: float,
    length: float,
    width: float,
    pal: dict[str, tuple[int, int, int, int]],
    glow_edge: bool = False,
) -> None:
    rad = math.radians(ang_deg)
    dx, dy = math.cos(rad), math.sin(rad)
    px, py = -dy, dx
    # Pommel & grip
    d.line((hx - dx * 6, hy - dy * 6, hx + dx * 3, hy + dy * 3), fill=pal["boot_sh"], width=4)
    # Crossguard
    d.line((hx + dx * 3 - px * (width * 1.5), hy + dy * 3 - py * (width * 1.5),
            hx + dx * 3 + px * (width * 1.5), hy + dy * 3 + py * (width * 1.5)), fill=pal["accent_hi"], width=4)
    # Blade polygon (tapered tip)
    b0 = (hx + dx * 4 - px * width * 0.65, hy + dy * 4 - py * width * 0.65)
    b1 = (hx + dx * 4 + px * width * 0.65, hy + dy * 4 + py * width * 0.65)
    t0 = (hx + dx * (length - 5) + px * width * 0.45, hy + dy * (length - 5) + py * width * 0.45)
    tip = (hx + dx * length, hy + dy * length)
    t1 = (hx + dx * (length - 5) - px * width * 0.45, hy + dy * (length - 5) - py * width * 0.45)
    d.polygon([b0, b1, t0, tip, t1], fill=pal["blade_mid"])
    d.line((hx + dx * 5 + px * width * 0.25, hy + dy * 5 + py * width * 0.25, tip[0], tip[1]), fill=pal["blade_hi"], width=max(2, int(width * 0.45)))
    d.line((hx + dx * 5 - px * width * 0.35, hy + dy * 5 - py * width * 0.35, t1[0], t1[1]), fill=pal["blade_sh"], width=2)
    if glow_edge:
        d.line((hx + dx * 6, hy + dy * 6, tip[0], tip[1]), fill=pal["glow"], width=max(2, int(width * 0.55)))


def draw_slash_arc(
    d: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    direction: str,
    kind: str,
    pal: dict[str, tuple[int, int, int, int]],
) -> None:
    col_outer = (pal["glow"][0], pal["glow"][1], pal["glow"][2], 195)
    col_inner = (pal["glow_core"][0], pal["glow_core"][1], pal["glow_core"][2], 235)
    r = 30 if kind == "attack3" else 24
    if direction == "down":
        start, end = (15, 165) if kind != "attack2" else (165, 345)
        ox, oy = cx, cy + 8
    elif direction == "up":
        start, end = (195, 345) if kind != "attack2" else (180, 360)
        ox, oy = cx, cy - 12
    else:  # right
        start, end = (-70, 70) if kind != "attack2" else (-85, 85)
        ox, oy = cx + 10, cy - 2
    bbox = (ox - r, oy - r, ox + r, oy + r)
    d.arc(bbox, start, end, fill=col_outer, width=7 if kind == "attack3" else 5)
    d.arc((ox - r + 3, oy - r + 3, ox + r - 3, oy + r - 3), start + 8, end - 8, fill=col_inner, width=3)


def draw_dead_frame(
    d: ImageDraw.ImageDraw,
    style: str,
    phase: int,
    pal: dict[str, tuple[int, int, int, int]],
) -> None:
    cx, ground = 48.0, 86.0
    if phase == 0:
        # Kneeling / collapsing
        d.polygon([(cx - 18, ground - 26), (cx + 18, ground - 26), (cx + 22, ground - 4), (cx - 22, ground - 4)], fill=pal["cape_sh"])
        d.rounded_rectangle((cx - 12, ground - 38, cx + 12, ground - 16), radius=5, fill=pal["cloth_mid"])
        d.rectangle((cx - 8, ground - 34, cx + 8, ground - 24), fill=pal["accent_mid"])
        d.rounded_rectangle((cx - 14, ground - 16, cx - 2, ground - 2), radius=3, fill=pal["boot_sh"])
        d.rounded_rectangle((cx + 2, ground - 16, cx + 14, ground - 2), radius=3, fill=pal["boot_sh"])
        # Head bowed forward
        d.ellipse((cx - 11, ground - 56, cx + 11, ground - 34), fill=pal["skin_mid"])
        d.ellipse((cx - 13, ground - 60, cx + 13, ground - 41), fill=pal["hair_mid"])
        d.ellipse((cx - 9, ground - 59, cx + 6, ground - 47), fill=pal["hair_hi"])
    elif phase == 1:
        # Falling onto side
        d.polygon([(cx - 28, ground - 20), (cx + 24, ground - 24), (cx + 28, ground - 4), (cx - 26, ground - 2)], fill=pal["cape_mid"])
        d.rounded_rectangle((cx - 14, ground - 26, cx + 16, ground - 10), radius=5, fill=pal["cloth_mid"])
        d.rectangle((cx - 6, ground - 24, cx + 8, ground - 14), fill=pal["accent_mid"])
        d.rounded_rectangle((cx + 14, ground - 20, cx + 28, ground - 8), radius=3, fill=pal["boot_sh"])
        d.ellipse((cx - 28, ground - 32, cx - 8, ground - 12), fill=pal["skin_sh"])
        d.ellipse((cx - 30, ground - 34, cx - 10, ground - 16), fill=pal["hair_mid"])
    else:
        # Fallen flat on ground
        d.polygon([(cx - 32, ground - 14), (cx + 30, ground - 14), (cx + 32, ground - 2), (cx - 30, ground - 2)], fill=pal["cape_sh"])
        d.rounded_rectangle((cx - 14, ground - 17, cx + 18, ground - 4), radius=4, fill=pal["cloth_sh"])
        d.rectangle((cx - 8, ground - 15, cx + 8, ground - 7), fill=pal["accent_sh"])
        d.rounded_rectangle((cx + 18, ground - 14, cx + 32, ground - 4), radius=3, fill=pal["boot_sh"])
        d.ellipse((cx - 32, ground - 20, cx - 13, ground - 3), fill=pal["hair_sh"])
        d.ellipse((cx - 26, ground - 17, cx - 14, ground - 5), fill=pal["skin_sh"])
        if style != "arcanista":
            draw_sword(d, cx - 4, ground - 3, 4.0, 26.0, 4.0, pal)


def render_frame(style: str, direction: str, col: int) -> Image.Image:
    pal = PALETTES[style]
    p = pose_params(col)
    kind = str(p["kind"])
    phase = int(p["phase"])

    img = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if kind == "dead":
        draw_dead_frame(d, style, phase, pal)
        return finalize_cell(img, flip_x=(direction == "left"))

    # Render 'left' by mirroring 'right' cleanly at the end!
    draw_dir = "right" if direction == "left" else direction
    bob = float(p["bob"])
    l_leg = float(p["l_leg"])
    r_leg = float(p["r_leg"])
    l_arm = float(p["l_arm"])
    r_arm = float(p["r_arm"])
    cape_sway = float(p["cape"])
    lean = float(p["lean"])

    cx = 48.0 + (lean * 0.45 if draw_dir == "right" else 0.0)
    ground = 88.0
    hip_y = ground - 24.0 + bob
    torso_top = hip_y - 22.0
    head_cy = torso_top - 13.0
    is_warrior = style == "guerreiro"
    is_arcanist = style == "arcanista"
    torso_w = 14.0 if is_warrior else (12.0 if is_arcanist else 11.5)
    if draw_dir == "right":
        torso_w *= 0.80

    # --- 1. BACK LAYER: Cape & Rear Weapon (when facing down/right) ---
    if draw_dir == "down":
        cape_w = torso_w + (6.0 if is_warrior else 4.0)
        cape_bot = ground - 5.0 + bob * 0.5
        d.polygon([
            (cx - cape_w + 2, torso_top + 4),
            (cx + cape_w - 2, torso_top + 4),
            (cx + cape_w + 4 + cape_sway * 0.4, cape_bot),
            (cx - cape_w - 4 + cape_sway * 0.4, cape_bot),
        ], fill=pal["cape_sh"])
        d.polygon([
            (cx - cape_w + 4, torso_top + 5),
            (cx + cape_w - 4, torso_top + 5),
            (cx + cape_w + cape_sway * 0.3, cape_bot - 2),
            (cx - cape_w + cape_sway * 0.3, cape_bot - 2),
        ], fill=pal["cape_mid"])
    elif draw_dir == "right":
        # Flowing cloak trailing behind left side
        d.polygon([
            (cx - 4, torso_top + 3),
            (cx - 12 - cape_sway * 0.65, hip_y + 2),
            (cx - 17 - cape_sway * 0.95, ground - 6 + bob * 0.4),
            (cx - 2 - cape_sway * 0.25, ground - 9 + bob * 0.4),
        ], fill=pal["cape_sh"])
        d.polygon([
            (cx - 3, torso_top + 4),
            (cx - 10 - cape_sway * 0.5, hip_y),
            (cx - 13 - cape_sway * 0.75, ground - 9 + bob * 0.4),
            (cx - 1, ground - 11 + bob * 0.4),
        ], fill=pal["cape_mid"])

    # --- 2. LEGS & BOOTS (Articulated real stepping!) ---
    if draw_dir in ("down", "up"):
        lx = cx - 5.5
        rx = cx + 5.5
        ly_foot = ground - max(0.0, l_leg * 0.55)
        ry_foot = ground - max(0.0, r_leg * 0.55)
        # Left leg
        d.rounded_rectangle((lx - 4.0, hip_y - 2, lx + 3.5, ly_foot - 6), radius=3, fill=pal["pants_sh"])
        d.rounded_rectangle((lx - 3.0, hip_y - 1, lx + 2.5, ly_foot - 7), radius=2, fill=pal["pants_mid"])
        d.rounded_rectangle((lx - 4.5, ly_foot - 8, lx + 4.0, ly_foot), radius=3, fill=pal["boot_sh"])
        d.rectangle((lx - 3.0, ly_foot - 7, lx + 2.5, ly_foot - 4), fill=pal["boot_hi"])
        # Right leg
        d.rounded_rectangle((rx - 3.5, hip_y - 2, rx + 4.0, ry_foot - 6), radius=3, fill=pal["pants_sh"])
        d.rounded_rectangle((rx - 2.5, hip_y - 1, rx + 3.0, ry_foot - 7), radius=2, fill=pal["pants_mid"])
        d.rounded_rectangle((rx - 4.0, ry_foot - 8, rx + 4.5, ry_foot), radius=3, fill=pal["boot_sh"])
        d.rectangle((rx - 2.5, ry_foot - 7, rx + 3.0, ry_foot - 4), fill=pal["boot_hi"])
    else:
        # Side profile: rear leg (darker) + front leg (brighter) swinging horizontally!
        back_x = cx + r_leg * 0.95
        front_x = cx + l_leg * 0.95
        back_y = ground - max(0.0, abs(r_leg) * 0.25)
        front_y = ground - max(0.0, abs(l_leg) * 0.25)
        # Back leg
        d.line((cx - 1, hip_y + 1, back_x, back_y - 5), fill=pal["pants_sh"], width=7)
        d.rounded_rectangle((back_x - 4.0, back_y - 8, back_x + 6.0, back_y), radius=3, fill=pal["boot_sh"])
        # Front leg
        d.line((cx + 1, hip_y + 1, front_x, front_y - 5), fill=pal["pants_mid"], width=7)
        d.rounded_rectangle((front_x - 4.0, front_y - 8, front_x + 6.5, front_y), radius=3, fill=pal["boot_sh"])
        d.rectangle((front_x - 2.5, front_y - 7, front_x + 4.5, front_y - 4), fill=pal["boot_hi"])

    # --- 3. TORSO / ARMOR / COAT ---
    if is_arcanist:
        # Long coat tails
        d.polygon([
            (cx - torso_w, torso_top + 2),
            (cx + torso_w, torso_top + 2),
            (cx + torso_w + 5, ground - 10 + bob * 0.5),
            (cx - torso_w - 5, ground - 10 + bob * 0.5),
        ], fill=pal["cloth_sh"])
        d.polygon([
            (cx - torso_w + 2, torso_top + 2),
            (cx + torso_w - 2, torso_top + 2),
            (cx + torso_w + 2, ground - 12 + bob * 0.5),
            (cx - torso_w - 2, ground - 12 + bob * 0.5),
        ], fill=pal["cloth_mid"])
    else:
        d.rounded_rectangle((cx - torso_w, torso_top, cx + torso_w, hip_y + 3), radius=5, fill=pal["cloth_sh"])
        d.rounded_rectangle((cx - torso_w + 2, torso_top + 1, cx + torso_w - 2, hip_y + 1), radius=4, fill=pal["cloth_mid"])

    # Chestplate / Scarf / Trim
    if draw_dir != "up":
        if is_warrior:
            d.rounded_rectangle((cx - torso_w + 2, torso_top + 2, cx + torso_w - 2, torso_top + 13), radius=4, fill=pal["cloth_hi"])
            d.rectangle((cx - torso_w + 1, hip_y - 3, cx + torso_w - 1, hip_y + 1), fill=pal["accent_mid"])
            d.rectangle((cx - 3, hip_y - 3, cx + 3, hip_y + 1), fill=pal["accent_hi"])
        elif is_arcanist:
            d.polygon([(cx - 4, torso_top + 3), (cx + 4, torso_top + 3), (cx + 2, hip_y + 6), (cx - 2, hip_y + 6)], fill=pal["accent_mid"])
            d.line((cx, torso_top + 5, cx, hip_y + 4), fill=pal["accent_hi"], width=2)
            # High collar
            d.rounded_rectangle((cx - torso_w + 1, torso_top - 2, cx + torso_w - 1, torso_top + 6), radius=3, fill=pal["cloth_hi"])
        else:
            # Espadachim: cyan chest emblem + scarf + belt
            d.polygon([(cx - 7, torso_top + 5), (cx + 7, torso_top + 5), (cx + 4, torso_top + 16), (cx - 4, torso_top + 16)], fill=pal["accent_mid"])
            d.rectangle((cx - 4, torso_top + 6, cx + 4, torso_top + 11), fill=pal["accent_hi"])
            d.rounded_rectangle((cx - torso_w + 1, torso_top - 1, cx + torso_w - 1, torso_top + 5), radius=3, fill=pal["cloth_hi"])
            d.rectangle((cx - torso_w + 1, hip_y - 3, cx + torso_w - 1, hip_y + 1), fill=pal["boot_sh"])
    else:
        # Back view: full cape draped over back & shoulders!
        cape_w = torso_w + (6.0 if is_warrior else 4.0)
        d.polygon([
            (cx - cape_w + 2, torso_top + 2),
            (cx + cape_w - 2, torso_top + 2),
            (cx + cape_w + 3 + cape_sway * 0.45, ground - 9 + bob * 0.4),
            (cx - cape_w - 3 + cape_sway * 0.45, ground - 9 + bob * 0.4),
        ], fill=pal["cape_mid"])
        d.polygon([
            (cx - cape_w + 5, torso_top + 3),
            (cx + cape_w - 5, torso_top + 3),
            (cx + cape_w - 2 + cape_sway * 0.35, ground - 13 + bob * 0.4),
            (cx - cape_w + 2 + cape_sway * 0.35, ground - 13 + bob * 0.4),
        ], fill=pal["cape_hi"])

    # Shoulder pauldrons
    pauldron_r = 6.5 if is_warrior else 5.0
    if draw_dir in ("down", "up"):
        d.ellipse((cx - torso_w - 4, torso_top - 1, cx - torso_w + pauldron_r * 1.5, torso_top + pauldron_r * 1.6), fill=pal["cloth_hi"] if is_warrior else pal["cloth_mid"])
        d.ellipse((cx + torso_w - pauldron_r * 1.5, torso_top - 1, cx + torso_w + 4, torso_top + pauldron_r * 1.6), fill=pal["accent_mid"] if style == "espadachim" else pal["cloth_hi"])
    else:
        d.ellipse((cx - 5, torso_top - 1, cx + pauldron_r + 2, torso_top + pauldron_r * 1.6), fill=pal["accent_mid"] if style == "espadachim" else pal["cloth_hi"])

    # --- 4. HEAD, FACE, SCAR & HAIR ---
    head_r = 12.5
    head_x = cx + (1.5 if draw_dir == "right" else 0.0)
    # Neck
    d.rectangle((head_x - 3, torso_top - 4, head_x + 3, torso_top + 2), fill=pal["skin_sh"])
    # Face / Cranium
    d.ellipse((head_x - head_r, head_cy - head_r, head_x + head_r, head_cy + head_r - 1), fill=pal["skin_mid"])
    d.ellipse((head_x - head_r + 2, head_cy - head_r + 2, head_x + head_r - 2, head_cy + head_r - 3), fill=pal["skin_hi"])

    if draw_dir == "down":
        # Eyes (crisp 16-bit anime/JRPG eyes)
        eye_y = head_cy + 1.5
        if kind == "hurt":
            d.line((head_x - 6, eye_y - 2, head_x - 2, eye_y + 1), fill=OUTLINE, width=2)
            d.line((head_x + 2, eye_y + 1, head_x + 6, eye_y - 2), fill=OUTLINE, width=2)
        else:
            d.rectangle((head_x - 6, eye_y - 2, head_x - 3, eye_y + 3), fill=(26, 32, 54, 255))
            d.rectangle((head_x + 3, eye_y - 2, head_x + 6, eye_y + 3), fill=(26, 32, 54, 255))
            d.rectangle((head_x - 5, eye_y - 1, head_x - 4, eye_y), fill=(235, 248, 255, 255))
            d.rectangle((head_x + 4, eye_y - 1, head_x + 5, eye_y), fill=(235, 248, 255, 255))
        # Subtle cheek scar
        d.line((head_x - 7, eye_y + 4, head_x - 3, eye_y + 5), fill=pal["skin_sh"], width=1)
        # Spiky brown hair cap & bangs
        d.pieslice((head_x - head_r - 2, head_cy - head_r - 4, head_x + head_r + 2, head_cy + 5), 180, 360, fill=pal["hair_mid"])
        d.polygon([
            (head_x - head_r - 2, head_cy - 3),
            (head_x - 8, head_cy - head_r - 5),
            (head_x - 1, head_cy - head_r - 7),
            (head_x + 8, head_cy - head_r - 4),
            (head_x + head_r + 2, head_cy - 2),
            (head_x + 8, head_cy - 1),
            (head_x + 2, head_cy - 5),
            (head_x - 4, head_cy),
            (head_x - 10, head_cy - 2),
        ], fill=pal["hair_mid"])
        d.polygon([
            (head_x - 7, head_cy - head_r - 2),
            (head_x + 4, head_cy - head_r - 4),
            (head_x + 6, head_cy - 7),
            (head_x - 5, head_cy - 7),
        ], fill=pal["hair_hi"])
    elif draw_dir == "up":
        # Back of head completely covered by layered spiky hair
        d.ellipse((head_x - head_r - 1, head_cy - head_r - 3, head_x + head_r + 1, head_cy + head_r - 2), fill=pal["hair_sh"])
        d.ellipse((head_x - head_r, head_cy - head_r - 4, head_x + head_r, head_cy + head_r - 5), fill=pal["hair_mid"])
        d.polygon([
            (head_x - 8, head_cy - head_r - 3),
            (head_x, head_cy - head_r - 7),
            (head_x + 9, head_cy - head_r - 2),
            (head_x + 6, head_cy - 4),
            (head_x - 6, head_cy - 4),
        ], fill=pal["hair_hi"])
    else:
        # Side profile facing RIGHT
        eye_y = head_cy + 1.5
        if kind == "hurt":
            d.line((head_x + 3, eye_y - 2, head_x + 7, eye_y + 1), fill=OUTLINE, width=2)
        else:
            d.rectangle((head_x + 4, eye_y - 2, head_x + 7, eye_y + 3), fill=(26, 32, 54, 255))
            d.rectangle((head_x + 5, eye_y - 1, head_x + 6, eye_y), fill=(235, 248, 255, 255))
        # Profile hair sweeping back to left
        d.polygon([
            (head_x - head_r - 4, head_cy + 2),
            (head_x - head_r - 2, head_cy - head_r),
            (head_x - 2, head_cy - head_r - 6),
            (head_x + 9, head_cy - head_r - 3),
            (head_x + head_r + 2, head_cy - 2),
            (head_x + 5, head_cy - 3),
            (head_x - 1, head_cy + 3),
            (head_x - 8, head_cy + 5),
        ], fill=pal["hair_mid"])
        d.polygon([
            (head_x - 8, head_cy - head_r - 1),
            (head_x + 5, head_cy - head_r - 3),
            (head_x + 4, head_cy - 6),
            (head_x - 7, head_cy - 5),
        ], fill=pal["hair_hi"])

    # --- 5. ARMS, WEAPONS & RUNIC ORBS ---
    is_attack = kind.startswith("attack")
    strike_frame = is_attack and phase == 1
    windup_frame = is_attack and phase == 0

    if draw_dir == "down":
        # Left hand (viewer's right) + Right hand (viewer's left)
        rh_x = cx - torso_w - 2
        rh_y = torso_top + 16 + r_arm * 0.45
        lh_x = cx + torso_w + 2
        lh_y = torso_top + 16 + l_arm * 0.45
        d.line((cx - torso_w + 1, torso_top + 6, rh_x, rh_y), fill=pal["cloth_mid"], width=6)
        d.ellipse((rh_x - 3.5, rh_y - 3.5, rh_x + 3.5, rh_y + 3.5), fill=pal["skin_mid"])
        d.line((cx + torso_w - 1, torso_top + 6, lh_x, lh_y), fill=pal["cloth_mid"], width=6)
        d.ellipse((lh_x - 3.5, lh_y - 3.5, lh_x + 3.5, lh_y + 3.5), fill=pal["skin_mid"])

        if is_arcanist:
            orb_r = 5.5 if strike_frame else (4.5 + 0.6 * math.sin(phase * 1.6))
            ox_off = 8.0 if strike_frame else 4.0
            draw_orb(d, rh_x - ox_off, rh_y - (6.0 if strike_frame else 3.0), orb_r, pal)
            draw_orb(d, lh_x + ox_off, lh_y - (6.0 if strike_frame else 3.0), orb_r, pal)
        else:
            if is_warrior:
                ang = -35.0 if not is_attack else (-120.0 if windup_frame else (38.0 if strike_frame else 16.0))
                if kind == "attack2" and strike_frame:
                    ang = 142.0
                draw_sword(d, rh_x, rh_y, ang, 34.0, 6.2, pal, glow_edge=strike_frame)
            else:
                ang = 28.0 if not is_attack else (-115.0 if windup_frame else (65.0 if strike_frame else 42.0))
                if kind == "attack2" and strike_frame:
                    ang = 128.0
                draw_sword(d, rh_x, rh_y, ang, 28.0, 4.4, pal, glow_edge=strike_frame)
                draw_orb(d, lh_x + 3.0, lh_y + 1.0, 4.2 + (1.2 if strike_frame else 0.0), pal)
    elif draw_dir == "up":
        rh_x = cx + torso_w + 2
        rh_y = torso_top + 14 + r_arm * 0.45
        lh_x = cx - torso_w - 2
        lh_y = torso_top + 14 + l_arm * 0.45
        d.line((cx + torso_w - 1, torso_top + 6, rh_x, rh_y), fill=pal["cloth_sh"], width=6)
        d.line((cx - torso_w + 1, torso_top + 6, lh_x, lh_y), fill=pal["cloth_sh"], width=6)
        if is_arcanist:
            orb_r = 5.5 if strike_frame else 4.2
            draw_orb(d, rh_x + 4, rh_y - (8 if strike_frame else 2), orb_r, pal)
            draw_orb(d, lh_x - 4, lh_y - (8 if strike_frame else 2), orb_r, pal)
        else:
            ang = -45.0 if not is_attack else (-140.0 if windup_frame else (-75.0 if strike_frame else -55.0))
            if kind == "attack2" and strike_frame:
                ang = -115.0
            draw_sword(d, rh_x, rh_y, ang, 32.0 if is_warrior else 27.0, 6.0 if is_warrior else 4.2, pal, glow_edge=strike_frame)
    else:
        # Side profile RIGHT: front arm + weapon clearly readable!
        fh_x = cx + 7.0 + r_arm * 0.7
        fh_y = torso_top + 15.0 - (6.0 if strike_frame else 0.0)
        d.line((cx + 1, torso_top + 6, fh_x, fh_y), fill=pal["cloth_mid"], width=6)
        d.ellipse((fh_x - 3.5, fh_y - 3.5, fh_x + 3.5, fh_y + 3.5), fill=pal["skin_mid"])
        if is_arcanist:
            orb_r = 6.0 if strike_frame else 4.6
            draw_orb(d, fh_x + (10.0 if strike_frame else 5.0), fh_y - 2.0, orb_r, pal)
        else:
            if is_warrior:
                ang = -142.0 if not is_attack else (-162.0 if windup_frame else (12.0 if strike_frame else 28.0))
                if kind == "attack2" and strike_frame:
                    ang = -24.0
                sx = fh_x - (4.0 if not is_attack else 0.0)
                sy = fh_y - (3.0 if not is_attack else 0.0)
                draw_sword(d, sx, sy, ang, 34.0, 6.2, pal, glow_edge=strike_frame)
            else:
                ang = 18.0 if not is_attack else (-130.0 if windup_frame else (4.0 if strike_frame else 24.0))
                if kind == "attack2" and strike_frame:
                    ang = -26.0
                draw_sword(d, fh_x, fh_y, ang, 28.0, 4.4, pal, glow_edge=strike_frame)
                draw_orb(d, cx - 5.0, torso_top + 16.0, 3.8, pal)

    # --- 6. STRIKE ARC / DASH SPEEDLINES ---
    if strike_frame:
        draw_slash_arc(d, cx, torso_top + 10.0, draw_dir, kind, pal)
    elif kind == "dash":
        trail_col = (pal["glow"][0], pal["glow"][1], pal["glow"][2], 180)
        for dy in (-10, 2, 14):
            if draw_dir == "right":
                d.line((cx - 32, torso_top + 14 + dy, cx - 14, torso_top + 14 + dy), fill=trail_col, width=3)
            elif draw_dir == "down":
                d.line((cx + dy, max(4, head_cy - head_r - 14), cx + dy, max(8, head_cy - head_r - 4)), fill=trail_col, width=3)
            else:
                d.line((cx + dy, ground - 2, cx + dy, ground - 16), fill=trail_col, width=3)

    return finalize_cell(img, flip_x=(direction == "left"))


def finalize_cell(hi_img: Image.Image, flip_x: bool = False) -> Image.Image:
    # Downscale 96x96 -> 48x48 with crisp alpha + 1px dark hue-shifted outline
    small = hi_img.resize((CELL, CELL), Image.Resampling.LANCZOS)
    if flip_x:
        small = small.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    alpha = small.getchannel("A").point(lambda a: 255 if a >= 115 else 0)
    # Preserve semi-transparent glow pixels around slash/orb while snapping character body crisp
    rgba = small.convert("RGBA")
    pix = rgba.load()
    apix = alpha.load()
    for y in range(CELL):
        for x in range(CELL):
            r, g, b, a = pix[x, y]
            if a < 40:
                pix[x, y] = (0, 0, 0, 0)
            elif apix[x, y] == 255:
                pix[x, y] = (r, g, b, 255)

    # 1px dark outline around solid body pixels
    src = rgba.copy()
    sp = src.load()
    for y in range(CELL):
        for x in range(CELL):
            if sp[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < CELL and 0 <= ny < CELL and sp[nx, ny][3] == 255:
                        pix[x, y] = OUTLINE
                        break
    return rgba


def build_sheet(style: str, out_name: str) -> Image.Image:
    sheet = Image.new("RGBA", (CELL * COLS, CELL * ROWS), (0, 0, 0, 0))
    dirs = ("down", "up", "right", "left")
    for row, direction in enumerate(dirs):
        for col in range(COLS):
            cell = render_frame(style, direction, col)
            sheet.paste(cell, (col * CELL, row * CELL))
    out_path = SPRITES / out_name
    sheet.save(out_path)
    print(f"SAVED {out_path} ({sheet.size[0]}x{sheet.size[1]})")
    return sheet


def main() -> None:
    s1 = build_sheet("espadachim", "kaelen_espadachim_anim.png")
    s2 = build_sheet("guerreiro", "kaelen_guerreiro_anim.png")
    s3 = build_sheet("arcanista", "kaelen_arcanista_anim.png")

    # Export compact visual QA preview sheet (key poses across all 3 styles, zoomed 3x)
    preview_cols = (0, 3, 5, 8, 14, 16, 18, 22)  # idle, walkL, walkR, atk1, atk3, dash, hurt, dead
    pw = len(preview_cols) * CELL
    ph = 6 * CELL  # 2 rows (down + right) per style
    prev = Image.new("RGBA", (pw, ph), (28, 34, 48, 255))
    for s_idx, sh in enumerate((s1, s2, s3)):
        for r_off, src_row in enumerate((0, 2)):  # down & right
            for c_idx, src_col in enumerate(preview_cols):
                crop = sh.crop((src_col * CELL, src_row * CELL, (src_col + 1) * CELL, (src_row + 1) * CELL))
                prev.alpha_composite(crop, (c_idx * CELL, (s_idx * 2 + r_off) * CELL))
    prev_big = prev.resize((pw * 3, ph * 3), Image.Resampling.NEAREST)
    qa_path = Path(
        r"C:\Users\Samuel\.gemini\antigravity\brain\dc03ae23-4ad0-4d7e-8a48-3243a8bfa65d\kaelen_spritesheet_qa.png"
    )
    prev_big.save(qa_path)
    print(f"QA PREVIEW {qa_path}")


if __name__ == "__main__":
    main()
