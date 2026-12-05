#!/usr/bin/env python3
"""Processes the high-detail 16-bit art overhaul for Vaelareth Vertical Slice:
  1) Crops & magenta-keys the 6 Prologue portraits (Lorian, Elara, Kora, Vaelor, Lyra, Varek)
     to match portrait_kaelen.png's exact dimensions.
  2) Resizes the illustrated Vigilia do Norte map to 1152x768 (vigilia_norte_map.png).
  3) Extracts Kaelen's 4 illustrated turnaround views and synthesizes genuine articulated
     23-column x 4-row (1104x192) animated spritesheets for all 3 styles (Espadachim,
     Guerreiro, Arcanista) with crisp 16-bit shading matching the NPCs.
"""

from __future__ import annotations

from collections import deque
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
PORTRAITS = ROOT / "src" / "assets" / "portraits"
ARTIFACTS = Path(r"C:\Users\Samuel\.gemini\antigravity\brain\dc03ae23-4ad0-4d7e-8a48-3243a8bfa65d")


def remove_magenta(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()

    def is_bg(r: int, g: int, b: int) -> bool:
        return r > 165 and b > 155 and g < 115 and (r + b - 2 * g) > 165

    visited = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                visited[y * w + x] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y * w + x]:
                r, g, b, _ = px[x, y]
                if is_bg(r, g, b):
                    visited[y * w + x] = 1
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny * w + nx]:
                r, g, b, _ = px[nx, ny]
                if is_bg(r, g, b):
                    visited[ny * w + nx] = 1
                    q.append((nx, ny))

    # Clear enclosed pure magenta pockets (between limbs/cloaks)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r > 220 and b > 210 and g < 65:
                px[x, y] = (0, 0, 0, 0)

    # Trim adjacent magenta fringe
    for _pass in range(2):
        to_clear: list[tuple[int, int]] = []
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                adj = (
                    px[x - 1, y][3] == 0
                    or px[x + 1, y][3] == 0
                    or px[x, y - 1][3] == 0
                    or px[x, y + 1][3] == 0
                )
                if adj and r > 130 and b > 120 and g < 105 and (r + b - 2 * g) > 100:
                    to_clear.append((x, y))
        for cx, cy in to_clear:
            px[cx, cy] = (0, 0, 0, 0)

    # Despill edges
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            adj = (
                px[x - 1, y][3] == 0
                or px[x + 1, y][3] == 0
                or px[x, y - 1][3] == 0
                or px[x, y + 1][3] == 0
            )
            if adj and r > g + 35 and b > g + 35:
                px[x, y] = (int(r * 0.45), int(g * 0.65), int(b * 0.45), a)
    return im


def fit_pixel_art(im: Image.Image, target_w: int, target_h: int, pad: int = 1) -> Image.Image:
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    aw, ah = target_w - pad * 2, target_h - pad * 2
    scale = min(aw / im.width, ah / im.height)
    nw = max(1, int(round(im.width * scale)))
    nh = max(1, int(round(im.height * scale)))
    res = im.resize((nw, nh), Image.Resampling.LANCZOS)
    px = res.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = px[x, y]
            px[x, y] = (0, 0, 0, 0) if a < 110 else (r, g, b, 255)
    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    out.paste(res, ((target_w - nw) // 2, target_h - nh), res)
    return out


def process_portraits() -> None:
    ref = Image.open(PORTRAITS / "portrait_kaelen.png")
    pw, ph = ref.size
    print(f"Reference portrait_kaelen.png size: {pw}x{ph}")

    grid_path = sorted(ARTIFACTS.glob("character_portraits_grid_*.jpg"))[-1]
    grid = Image.open(grid_path).convert("RGBA")
    gw, gh = grid.size
    cw, ch = gw // 3, gh // 2

    names = [
        ("portrait_lorian.png", 0, 0),
        ("portrait_elara.png", 1, 0),
        ("portrait_kora.png", 2, 0),
        ("portrait_vaelor.png", 0, 1),
        ("portrait_lyra.png", 1, 1),
        ("portrait_varek.png", 2, 1),
    ]
    for fname, c, r in names:
        sub = grid.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
        clean = remove_magenta(sub)
        fitted = fit_pixel_art(clean, pw, ph, pad=1)
        fitted.save(PORTRAITS / fname)
        print(f"SAVED {PORTRAITS / fname}")


def process_prologue_map() -> None:
    map_path = sorted(ARTIFACTS.glob("vigilia_do_norte_overworld_map_*.jpg"))[-1]
    im = Image.open(map_path).convert("RGBA")
    resized = im.resize((1152, 768), Image.Resampling.LANCZOS)
    resized.save(SPRITES / "vigilia_norte_map.png")
    print(f"SAVED {SPRITES / 'vigilia_norte_map.png'} (1152x768)")


def recolor_style(base: Image.Image, style_id: str) -> Image.Image:
    if style_id == "espadachim_arcano":
        return base.copy()
    im = base.copy()
    w, h = im.size
    px = im.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = int(0.30 * r + 0.59 * g + 0.11 * b)
            is_skin = r > 150 and g > 95 and b < 130 and (r - b) > 40 and y < h * 0.45
            is_hair = r > 45 and r > b + 12 and g < r and y < h * 0.34
            is_cyan_glow = b > 175 and g > 150 and r < 155
            is_cloth_blue = b > r + 8 and lum > 36 and not is_cyan_glow
            is_dark_cloak = lum <= 62 and b >= r - 2 and y >= h * 0.25 and not is_hair
            if is_skin or is_hair:
                continue
            if style_id == "guerreiro_midreth":
                if is_cyan_glow:
                    # Golden warrior aura / hilt glow
                    px[x, y] = (min(255, lum + 55), min(255, int(lum * 0.92 + 25)), 72, 255)
                elif is_dark_cloak and y > h * 0.28 and (x < w * 0.30 or x > w * 0.70 or y > h * 0.55):
                    # Crimson Midreth cloak
                    px[x, y] = (min(255, int(lum * 2.4 + 45)), max(18, int(lum * 0.55)), max(22, int(lum * 0.65)), 255)
                elif is_cloth_blue:
                    # Bright polished silver-steel plate
                    v = min(238, int(lum * 1.28 + 24))
                    px[x, y] = (v, v, min(250, v + 12), 255)
            elif style_id == "arcanista_forca":
                if is_cyan_glow:
                    px[x, y] = (145, 245, 255, 255)
                elif is_cloth_blue or is_dark_cloak:
                    # Deep royal sapphire / violet-indigo arcane robes
                    px[x, y] = (
                        min(255, int(lum * 0.72 + 16)),
                        min(255, int(lum * 0.76 + 14)),
                        min(255, int(lum * 1.55 + 42)),
                        255,
                    )
    return im


def make_walk_frame(base: Image.Image, step: int, dir_idx: int) -> Image.Image:
    """Articulates upper body bob + alternating lower-leg stride cleanly on the 48x48 cell."""
    w, h = base.size
    split_y = int(h * 0.68)  # hip/knee split
    upper = base.crop((0, 0, w, split_y))
    lower = base.crop((0, split_y, w, h))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    bob_y = -1 if (step % 2 == 1) else 0
    if dir_idx in (0, 1):  # front / back: alternate left & right leg lift
        mid_x = w // 2
        left_leg = lower.crop((0, 0, mid_x, lower.height))
        right_leg = lower.crop((mid_x, 0, w, lower.height))
        ly = -2 if step == 1 else (1 if step == 3 else 0)
        ry = -2 if step == 3 else (1 if step == 1 else 0)
        out.paste(left_leg, (0, split_y + ly), left_leg)
        out.paste(right_leg, (mid_x, split_y + ry), right_leg)
        out.paste(upper, (0, bob_y), upper)
    else:  # side profile: shift feet horizontally in opposite stride phases
        sx = 2 if step == 1 else (-2 if step == 3 else 0)
        mid_x = w // 2
        front_half = lower.crop((0, 0, mid_x, lower.height))
        back_half = lower.crop((mid_x, 0, w, lower.height))
        out.paste(front_half, (sx, split_y + (0 if step % 2 == 0 else -1)), front_half)
        out.paste(back_half, (mid_x - sx, split_y), back_half)
        lean_x = 1 if (step == 1 and dir_idx == 2) else (-1 if (step == 1 and dir_idx == 3) else 0)
        out.paste(upper, (lean_x, bob_y), upper)
    return out


def draw_attack_arc(canvas: Image.Image, dir_idx: int, phase: int, combo: int, color: tuple[int, int, int]) -> None:
    if phase == 0:
        return
    d = ImageDraw.Draw(canvas)
    r, g, b = color
    alpha = 235 if phase == 1 else 135
    cx, cy = 24, 27
    if dir_idx == 0:  # down
        box = (10, 24, 38, 44)
        a0, a1 = (15, 165) if combo != 1 else (25, 175)
    elif dir_idx == 1:  # up
        box = (10, 8, 38, 28)
        a0, a1 = (195, 345)
    elif dir_idx == 2:  # right
        box = (20, 12, 46, 40)
        a0, a1 = (-70, 70)
    else:  # left
        box = (2, 12, 28, 40)
        a0, a1 = (110, 250)
    d.arc(box, a0, a1, fill=(r, g, b, alpha), width=3 if combo == 2 else 2)
    if phase == 1:
        d.arc((box[0] + 1, box[1] + 1, box[2] - 1, box[3] - 1), a0 + 8, a1 - 8, fill=(255, 255, 255, 240), width=1)


def make_attack_frame(base: Image.Image, dir_idx: int, phase: int, combo: int, arc_col: tuple[int, int, int]) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dx, dy = 0, 0
    if phase == 0:  # windup pull back
        dx = -2 if dir_idx == 2 else (2 if dir_idx == 3 else 0)
        dy = -1 if dir_idx == 0 else (1 if dir_idx == 1 else 0)
    elif phase == 1:  # active lunge forward!
        dx = 4 if dir_idx == 2 else (-4 if dir_idx == 3 else 0)
        dy = 3 if dir_idx == 0 else (-3 if dir_idx == 1 else 0)
    else:  # follow-through
        dx = 2 if dir_idx == 2 else (-2 if dir_idx == 3 else 0)
        dy = 1 if dir_idx == 0 else (-1 if dir_idx == 1 else 0)
    out.paste(base, (dx, dy), base)
    draw_attack_arc(out, dir_idx, phase, combo, arc_col)
    return out


def make_dash_frame(base: Image.Image, dir_idx: int, f: int, col: tuple[int, int, int]) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # Subtle motion-blur ghost behind + speed streaks
    ghost = base.copy()
    gpx = ghost.load()
    r, g, b = col
    for y in range(h):
        for x in range(w):
            if gpx[x, y][3] > 0:
                gpx[x, y] = (r, g, b, 110)
    ox = -4 if dir_idx == 2 else (4 if dir_idx == 3 else 0)
    oy = -3 if dir_idx == 0 else (3 if dir_idx == 1 else 0)
    out.paste(ghost, (ox, oy), ghost)
    out.paste(base, (0, -1 if f == 0 else -2), base)
    d = ImageDraw.Draw(out)
    for k in range(3):
        if dir_idx in (2, 3):
            y0 = 16 + k * 8
            x0 = 3 if dir_idx == 2 else 36
            d.line((x0, y0, x0 + 8, y0), fill=(r, g, b, 220), width=1)
        else:
            x0 = 16 + k * 8
            y0 = 6 if dir_idx == 0 else 36
            d.line((x0, y0, x0, y0 + 7), fill=(r, g, b, 220), width=1)
    return out


def make_hurt_frame(base: Image.Image, f: int) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tinted = base.copy()
    px = tinted.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                if f == 0:
                    px[x, y] = (min(255, r + 90), max(0, g - 20), max(0, b - 20), 255)
                else:
                    px[x, y] = (min(255, r + 35), g, b, 255)
    out.paste(tinted, (-2 if f == 0 else 1, -1 if f == 0 else 0), tinted)
    return out


def make_dead_frame(base: Image.Image, f: int) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if f == 0:
        out.paste(base, (0, 3), base)
    elif f == 1:
        rot = base.rotate(48, resample=Image.Resampling.NEAREST, expand=False)
        out.paste(rot, (2, 8), rot)
    else:
        rot = base.rotate(90, resample=Image.Resampling.NEAREST, expand=False)
        out.paste(rot, (0, 14), rot)
    return out


def build_kaelen_sheets() -> None:
    turn_path = sorted(ARTIFACTS.glob("kaelen_turnaround_sheet_*.jpg"))[-1]
    sheet_src = Image.open(turn_path).convert("RGBA")
    sw, sh = sheet_src.size
    cw = sw // 4

    # Extract the 4 illustrated views (down, up, right, left) fitted into 48x48 cells (40px tall)
    base_views: list[Image.Image] = []
    for idx in range(4):
        sub = sheet_src.crop((idx * cw, 0, (idx + 1) * cw, sh))
        clean = remove_magenta(sub)
        fitted = fit_pixel_art(clean, 48, 48, pad=4)
        base_views.append(fitted)

    styles = [
        ("espadachim_arcano", "kaelen_espadachim_anim.png", "kaelen_espadachim.png", (100, 236, 255)),
        ("guerreiro_midreth", "kaelen_guerreiro_anim.png", "kaelen_guerreiro.png", (255, 214, 94)),
        ("arcanista_forca", "kaelen_arcanista_anim.png", "kaelen_arcanista.png", (152, 232, 255)),
    ]

    qa = Image.new("RGBA", (48 * 8, 48 * 6), (26, 32, 46, 255))
    qa_row = 0

    for sid, anim_name, icon_name, arc_col in styles:
        styled_views = [recolor_style(v, sid) for v in base_views]
        # Update single preview sprite too so Menu & HUD preview match 100%!
        styled_views[0].save(SPRITES / icon_name)

        full = Image.new("RGBA", (48 * 23, 48 * 4), (0, 0, 0, 0))
        for d_idx, v in enumerate(styled_views):
            frames: list[Image.Image] = []
            # 0..2: idle (subtle 1px breathing)
            idle0 = v.copy()
            idle1 = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
            idle1.paste(v.crop((0, 0, 48, 30)), (0, 1), v.crop((0, 0, 48, 30)))
            idle1.paste(v.crop((0, 30, 48, 48)), (0, 30), v.crop((0, 30, 48, 48)))
            frames.extend([idle0, idle1, idle0])
            # 3..6: walk (4 articulated frames)
            for s in range(4):
                frames.append(make_walk_frame(v, s, d_idx))
            # 7..15: attack1, attack2, attack3 (3 frames each)
            for combo in range(3):
                for ph in range(3):
                    frames.append(make_attack_frame(v, d_idx, ph, combo, arc_col))
            # 16..17: dash
            frames.append(make_dash_frame(v, d_idx, 0, arc_col))
            frames.append(make_dash_frame(v, d_idx, 1, arc_col))
            # 18..19: hurt
            frames.append(make_hurt_frame(v, 0))
            frames.append(make_hurt_frame(v, 1))
            # 20..22: dead
            for df in range(3):
                frames.append(make_dead_frame(v, df))

            for col_i, fr in enumerate(frames):
                full.paste(fr, (col_i * 48, d_idx * 48))

            if d_idx in (0, 2):
                pick = [0, 4, 6, 8, 14, 16, 18, 22]
                for qi, ci in enumerate(pick):
                    qa.paste(frames[ci], (qi * 48, qa_row * 48), frames[ci])
                qa_row += 1

        full.save(SPRITES / anim_name)
        print(f"SAVED {SPRITES / anim_name} ({full.size[0]}x{full.size[1]})")

    qa.resize((qa.width * 2, qa.height * 2), Image.Resampling.NEAREST).save(
        ARTIFACTS / "kaelen_spritesheet_qa.png"
    )
    print("VISUAL_OVERHAUL_PROCESSING_OK")


def main() -> None:
    process_portraits()
    process_prologue_map()
    build_kaelen_sheets()


if __name__ == "__main__":
    main()
