#!/usr/bin/env python3
"""Builds true multi-pose 64x64 action spritesheets (1472x256, 23 cols x 4 rows)
for all 3 Kaelen battle styles (Espadachim, Guerreiro, Arcanista) using real
hand-illustrated walk cycles, raised-weapon attack windups, full-extension slashes,
and forward-leaning sprint dash poses.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
ARTIFACTS = Path(r"C:\Users\Samuel\.gemini\antigravity\brain\dc03ae23-4ad0-4d7e-8a48-3243a8bfa65d")

CELL = 64
FOOT_Y = 58
TARGET_BODY_H = 40.0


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

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r > 220 and b > 210 and g < 65:
                px[x, y] = (0, 0, 0, 0)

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


def strip_tiny_islands(im: Image.Image, min_pixels: int = 100) -> Image.Image:
    """Removes stray micro-islands AND disconnected edge-bleed slivers from adjacent cells."""
    w, h = im.size
    px = im.load()
    visited = bytearray(w * h)
    comps: list[list[tuple[int, int]]] = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0 or visited[y * w + x]:
                continue
            comp: list[tuple[int, int]] = []
            q: deque[tuple[int, int]] = deque([(x, y)])
            visited[y * w + x] = 1
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < w and 0 <= ny < h and not visited[ny * w + nx] and px[nx, ny][3] > 0:
                        visited[ny * w + nx] = 1
                        q.append((nx, ny))
            comps.append(comp)
    if not comps:
        return im
    largest = max(len(c) for c in comps)
    for comp in comps:
        xs = [p[0] for p in comp]
        touches_edge = min(xs) <= 1 or max(xs) >= w - 2
        if len(comp) < min_pixels or (touches_edge and len(comp) < largest * 0.18):
            for cx, cy in comp:
                px[cx, cy] = (0, 0, 0, 0)
    return im


def split_row_by_alpha(clean_im: Image.Image, expected: int) -> list[Image.Image]:
    w, h = clean_im.size
    px = clean_im.load()
    col_has = [any(px[x, y][3] > 20 for y in range(h)) for x in range(w)]
    spans: list[tuple[int, int]] = []
    in_s = False
    st = 0
    for x in range(w):
        if col_has[x] and not in_s:
            st = x
            in_s = True
        elif not col_has[x] and in_s:
            if x - st > 16:
                spans.append((st, x))
            in_s = False
    if in_s and w - st > 16:
        spans.append((st, w))

    while len(spans) > expected:
        best_i = min(range(len(spans) - 1), key=lambda i: spans[i + 1][0] - spans[i][1])
        spans[best_i] = (spans[best_i][0], spans[best_i + 1][1])
        spans.pop(best_i + 1)

    if len(spans) != expected:
        cw = w // expected
        return [clean_im.crop((i * cw, 0, (i + 1) * cw, h)) for i in range(expected)]
    return [clean_im.crop((x0, 0, x1, h)) for x0, x1 in spans]


def extract_4x2(path: Path) -> tuple[list[Image.Image], list[Image.Image]]:
    src = Image.open(path).convert("RGBA")
    w, h = src.size
    top = remove_magenta(src.crop((0, 0, w, h // 2)))
    bot = remove_magenta(src.crop((0, h // 2, w, h)))
    top_parts = [strip_tiny_islands(p, 90) for p in split_row_by_alpha(top, 4)]
    bot_parts = [strip_tiny_islands(p, 60) for p in split_row_by_alpha(bot, 4)]
    return top_parts, bot_parts


def place_in_cell(
    im: Image.Image, scale: float, max_w: int = 62, max_h: int = 60, foot_y: int = FOOT_Y
) -> Image.Image:
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    eff_scale = min(scale, max_w / max(1, im.width), max_h / max(1, im.height))
    nw = max(1, int(round(im.width * eff_scale)))
    nh = max(1, int(round(im.height * eff_scale)))
    res = im.resize((nw, nh), Image.Resampling.LANCZOS)
    px = res.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = px[x, y]
            px[x, y] = (0, 0, 0, 0) if a < 105 else (r, g, b, 255)
    canvas = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    ox = (CELL - nw) // 2
    oy = max(1, foot_y - nh)
    canvas.paste(res, (ox, oy), res)
    return canvas


def calibrate_scale(sprites: list[Image.Image], target_h: float = TARGET_BODY_H) -> float:
    heights = []
    for sp in sprites:
        bb = sp.getbbox()
        if bb:
            heights.append(bb[3] - bb[1])
    if not heights:
        return 0.12
    heights.sort()
    med_h = heights[len(heights) // 2]
    return target_h / float(max(1, med_h))


def make_idle_triad(base: Image.Image) -> list[Image.Image]:
    b1 = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    b1.paste(base.crop((0, 0, CELL, 38)), (0, 1), base.crop((0, 0, CELL, 38)))
    b1.paste(base.crop((0, 38, CELL, CELL)), (0, 38), base.crop((0, 38, CELL, CELL)))
    return [base.copy(), b1, base.copy()]


def make_hurt_pair(base: Image.Image) -> list[Image.Image]:
    out = []
    for f in range(2):
        t = base.copy()
        px = t.load()
        for y in range(CELL):
            for x in range(CELL):
                r, g, b, a = px[x, y]
                if a > 0:
                    if f == 0:
                        px[x, y] = (min(255, r + 95), max(0, g - 16), max(0, b - 16), 255)
                    else:
                        px[x, y] = (min(255, r + 36), g, b, 255)
        c = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        c.paste(t, (-2 if f == 0 else 1, -1 if f == 0 else 0), t)
        out.append(c)
    return out


def make_dead_triad(base: Image.Image) -> list[Image.Image]:
    frames = []
    for f in range(3):
        c = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        if f == 0:
            c.paste(base, (0, 3), base)
        elif f == 1:
            rot = base.rotate(48, resample=Image.Resampling.NEAREST, expand=False)
            c.paste(rot, (2, 8), rot)
        else:
            rot = base.rotate(90, resample=Image.Resampling.NEAREST, expand=False)
            c.paste(rot, (0, 14), rot)
        frames.append(c)
    return frames


def make_dash_pair(dash_pose: Image.Image, trail_col: tuple[int, int, int]) -> list[Image.Image]:
    out = []
    r, g, b = trail_col
    for f in range(2):
        c = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        ghost = dash_pose.copy()
        gpx = ghost.load()
        for y in range(CELL):
            for x in range(CELL):
                if gpx[x, y][3] > 0:
                    gpx[x, y] = (r, g, b, 95 if f == 0 else 130)
        c.paste(ghost, (-5 if f == 0 else -7, 0), ghost)
        c.paste(dash_pose, (1 if f == 1 else 0, -1 if f == 1 else 0), dash_pose)
        d = ImageDraw.Draw(c)
        for k in range(3):
            y0 = 24 + k * 9
            d.line((2 + f * 2, y0, 11 + f * 3, y0), fill=(r, g, b, 225), width=1)
        out.append(c)
    return out


def make_vertical_walk(base: Image.Image, facing_down: bool) -> list[Image.Image]:
    """Energetic 4-frame vertical walk (left knee lift + lean, contact, right knee lift + lean, contact)."""
    frames = []
    leg_y = 44
    mid_x = CELL // 2
    for step in range(4):
        if step in (0, 2):
            frames.append(base.copy())
            continue
        c = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        px = base.load()
        opx = c.load()
        sway = -1 if step == 1 else 1
        # Boots stride
        for y in range(leg_y, CELL):
            for x in range(18, 46):
                col = px[x, y]
                if col[3] == 0:
                    continue
                is_left = x < mid_x
                dy = (-3 if step == 1 else 1) if is_left else (-3 if step == 3 else 1)
                ny = y + dy
                if 0 <= ny < CELL:
                    opx[x, ny] = col
        # Upper body bounce + subtle shoulder sway
        for y in range(CELL):
            for x in range(CELL):
                if y >= leg_y and 18 <= x < 46:
                    continue
                col = px[x, y]
                if col[3] == 0:
                    continue
                nx = x + (sway if y < 38 else 0)
                ny = y - 1
                if 0 <= nx < CELL and 0 <= ny < CELL:
                    opx[nx, ny] = col
        frames.append(c)
    return frames


def make_vertical_attack(
    base: Image.Image, style_id: str, facing_down: bool, combo: int
) -> list[Image.Image]:
    """Dynamic 3-frame vertical attack with clear anticipation, lunge & luminous style VFX."""
    frames = []
    for ph in range(3):
        c = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        dy = (-3 if ph == 0 else (5 if ph == 1 else 2)) * (1 if facing_down else -1)
        dx = (-2 if ph == 0 else (2 if ph == 1 else 0)) * (1 if combo != 1 else -1)
        c.paste(base, (dx, dy), base)
        if ph >= 1:
            d = ImageDraw.Draw(c)
            alpha = 240 if ph == 1 else 125
            if style_id == "guerreiro_midreth":
                col = (255, 206, 78)
                box = (8, 34, 56, 62) if facing_down else (8, 4, 56, 34)
                a0, a1 = (10, 170) if facing_down else (190, 350)
                d.arc(box, a0, a1, fill=(col[0], col[1], col[2], alpha), width=4)
                if ph == 1:
                    d.arc((box[0] + 2, box[1] + 2, box[2] - 2, box[3] - 2), a0 + 8, a1 - 8, fill=(255, 252, 230, 245), width=2)
            elif style_id == "arcanista_forca":
                cy = 50 if facing_down else 14
                rad = 10 + combo * 2 if ph == 1 else 7
                d.ellipse((32 - rad, cy - rad, 32 + rad, cy + rad), outline=(108, 238, 255, alpha), width=2)
                if ph == 1:
                    d.ellipse((28, cy - 4, 36, cy + 4), fill=(245, 255, 255, 245))
                    d.line((32 - rad - 3, cy, 32 + rad + 3, cy), fill=(255, 255, 255, 230), width=2)
                    d.line((32, cy - rad - 3, 32, cy + rad + 3), fill=(255, 255, 255, 230), width=2)
            else:
                box = (10, 34, 54, 60) if facing_down else (10, 6, 54, 34)
                a0, a1 = (12, 168) if facing_down else (192, 348)
                d.arc(box, a0, a1, fill=(108, 238, 255, alpha), width=3)
                if ph == 1:
                    d.arc((box[0] + 2, box[1] + 2, box[2] - 2, box[3] - 2), a0 + 10, a1 - 10, fill=(255, 255, 255, 245), width=1)
        frames.append(c)
    return frames


def boost_finisher(slash_img: Image.Image, col: tuple[int, int, int]) -> Image.Image:
    out = slash_img.copy()
    d = ImageDraw.Draw(out)
    r, g, b = col
    d.arc((18, 12, 61, 56), -70, 70, fill=(r, g, b, 210), width=2)
    return out


def build_style(
    style_id: str,
    turn_path: Path,
    action_path: Path,
    anim_out: str,
    preview_out: str,
    trail_col: tuple[int, int, int],
    front_back_path: Path | None = None,
    arcanist_staff_fix: bool = False,
) -> list[list[Image.Image]]:
    # 1) Turnaround idle bases (down, up, right, left)
    turn_clean = remove_magenta(Image.open(turn_path))
    turn_parts = [strip_tiny_islands(p, 110) for p in split_row_by_alpha(turn_clean, 4)]
    t_scale = calibrate_scale(turn_parts, TARGET_BODY_H)
    idle_down = place_in_cell(turn_parts[0], t_scale)
    idle_up = place_in_cell(turn_parts[1], t_scale)
    idle_right = place_in_cell(turn_parts[2], t_scale)

    # Save crisp 48x48 menu preview sprite
    idle_down.crop((8, 12, 56, 60)).save(SPRITES / preview_out)

    # 2) Real multi-pose RIGHT action sheet (4x2)
    run_raw, act_raw = extract_4x2(action_path)
    a_scale = calibrate_scale(run_raw, TARGET_BODY_H)
    run_r = [place_in_cell(p, a_scale) for p in run_raw]
    if arcanist_staff_fix:
        # Col 3 missed staff; use Col 0, Col 1, Col 3, Col 1 for smooth 4-frame staff run!
        run_r = [run_r[0], run_r[1], run_r[3], run_r[1]]

    windup_r = place_in_cell(act_raw[0], a_scale)
    slash_r = place_in_cell(act_raw[1], a_scale)
    follow_r = place_in_cell(act_raw[2], a_scale)
    dash_r = place_in_cell(act_raw[3], a_scale)

    # Assemble 23-frame RIGHT row
    row_right: list[Image.Image] = []
    row_right.extend(make_idle_triad(idle_right))          # 0..2
    row_right.extend(run_r)                                # 3..6 (REAL 4-frame run!)
    row_right.extend([windup_r, slash_r, follow_r])        # 7..9 (attack1)
    row_right.extend([follow_r, slash_r, windup_r])        # 10..12 (attack2 reverse!)
    row_right.extend([windup_r, boost_finisher(slash_r, trail_col), follow_r])  # 13..15 (attack3!)
    row_right.extend(make_dash_pair(dash_r, trail_col))    # 16..17 (REAL sprint dash!)
    row_right.extend(make_hurt_pair(idle_right))           # 18..19
    row_right.extend(make_dead_triad(idle_right))          # 20..22

    # 3) LEFT row = crisp horizontal mirror of all 23 REAL RIGHT frames!
    row_left = [ImageOps.mirror(fr) for fr in row_right]

    # 4) DOWN and UP rows
    if front_back_path is not None:
        fb_top, fb_bot = extract_4x2(front_back_path)
        fb_scale = calibrate_scale([fb_top[0], fb_bot[0]], TARGET_BODY_H)
        # Front: alternate step L and mirrored step R for genuine lively leg swing!
        wd_l = place_in_cell(fb_top[0], fb_scale)
        wd_r = ImageOps.mirror(wd_l)
        ad_w = place_in_cell(fb_top[2], fb_scale)
        ad_s = place_in_cell(fb_top[3], fb_scale)
        ad_f = ImageOps.mirror(ad_w)
        # Back: real left/right steps + raised windup + wide cyan slash!
        wu_l = place_in_cell(fb_bot[0], fb_scale)
        wu_r = place_in_cell(fb_bot[1], fb_scale)
        au_w = place_in_cell(fb_bot[2], fb_scale)
        au_s = place_in_cell(fb_bot[3], fb_scale)
        au_f = ImageOps.mirror(au_w)

        row_down: list[Image.Image] = (
            make_idle_triad(idle_down)
            + [wd_l, idle_down.copy(), wd_r, idle_down.copy()]
            + [ad_w, ad_s, idle_down.copy()]
            + [ad_f, ImageOps.mirror(ad_s), idle_down.copy()]
            + [ad_w, ad_s, ad_f]
            + [wd_l, wd_r]
            + make_hurt_pair(idle_down)
            + make_dead_triad(idle_down)
        )
        row_up: list[Image.Image] = (
            make_idle_triad(idle_up)
            + [wu_l, idle_up.copy(), wu_r, idle_up.copy()]
            + [au_w, au_s, idle_up.copy()]
            + [au_f, ImageOps.mirror(au_s), idle_up.copy()]
            + [au_w, au_s, au_f]
            + [wu_l, wu_r]
            + make_hurt_pair(idle_up)
            + make_dead_triad(idle_up)
        )
    else:
        walk_d = make_vertical_walk(idle_down, True)
        walk_u = make_vertical_walk(idle_up, False)
        row_down = (
            make_idle_triad(idle_down)
            + walk_d
            + make_vertical_attack(idle_down, style_id, True, 0)
            + make_vertical_attack(idle_down, style_id, True, 1)
            + make_vertical_attack(idle_down, style_id, True, 2)
            + [walk_d[1], walk_d[3]]
            + make_hurt_pair(idle_down)
            + make_dead_triad(idle_down)
        )
        row_up = (
            make_idle_triad(idle_up)
            + walk_u
            + make_vertical_attack(idle_up, style_id, False, 0)
            + make_vertical_attack(idle_up, style_id, False, 1)
            + make_vertical_attack(idle_up, style_id, False, 2)
            + [walk_u[1], walk_u[3]]
            + make_hurt_pair(idle_up)
            + make_dead_triad(idle_up)
        )

    rows = [row_down, row_up, row_right, row_left]
    sheet = Image.new("RGBA", (CELL * 23, CELL * 4), (0, 0, 0, 0))
    for r_idx, row in enumerate(rows):
        assert len(row) == 23, f"Expected 23 frames, got {len(row)}"
        for c_idx, fr in enumerate(row):
            sheet.paste(fr, (c_idx * CELL, r_idx * CELL))

    sheet.save(SPRITES / anim_out)
    print(f"SAVED {SPRITES / anim_out} ({sheet.size[0]}x{sheet.size[1]})")
    return rows


def main() -> None:
    esp_turn = sorted(ARTIFACTS.glob("kaelen_turnaround_sheet_*.jpg"))[-1]
    war_turn = sorted(ARTIFACTS.glob("kaelen_midreth_heavy_warrior_turnaround_v2_*.jpg"))[-1]
    arc_turn = sorted(ARTIFACTS.glob("kaelen_force_arcanist_turnaround_v3_*.jpg"))[-1]

    esp_act = sorted(ARTIFACTS.glob("kaelen_arcane_swordsman_spritesheet_*.jpg"))[-1]
    war_act = sorted(ARTIFACTS.glob("kaelen_heavy_warrior_spritesheet_*.jpg"))[-1]
    arc_act = sorted(ARTIFACTS.glob("kaelen_force_arcanist_spritesheet_*.jpg"))[-1]
    fb_act = sorted(ARTIFACTS.glob("kaelen_spritesheet_front_back_*.jpg"))[-1]

    r_esp = build_style(
        "espadachim_arcano",
        esp_turn,
        esp_act,
        "kaelen_espadachim_anim.png",
        "kaelen_espadachim.png",
        (108, 238, 255),
        front_back_path=fb_act,
    )
    r_war = build_style(
        "guerreiro_midreth",
        war_turn,
        war_act,
        "kaelen_guerreiro_anim.png",
        "kaelen_guerreiro.png",
        (255, 206, 78),
    )
    r_arc = build_style(
        "arcanista_forca",
        arc_turn,
        arc_act,
        "kaelen_arcanista_anim.png",
        "kaelen_arcanista.png",
        (108, 238, 255),
        arcanist_staff_fix=True,
    )

    # Build a crisp visual QA strip: 3 styles x 8 iconic action poses (Right row: run0..3, windup, slash, follow, dash)
    qa = Image.new("RGBA", (CELL * 8, CELL * 4), (20, 26, 40, 255))
    picks = [3, 4, 5, 6, 7, 8, 9, 16]
    for row_i, style_rows in enumerate([r_esp, r_war, r_arc]):
        for ci, col_idx in enumerate(picks):
            fr = style_rows[2][col_idx]  # Right row
            qa.paste(fr, (ci * CELL, row_i * CELL), fr)
    # Row 4: Espadachim front & back action highlights
    fb_picks = [(0, 3), (0, 5), (0, 7), (0, 8), (1, 3), (1, 5), (1, 7), (1, 8)]
    for ci, (ri, col_idx) in enumerate(fb_picks):
        fr = r_esp[ri][col_idx]
        qa.paste(fr, (ci * CELL, 3 * CELL), fr)

    qa.resize((qa.width * 2, qa.height * 2), Image.Resampling.NEAREST).save(
        ARTIFACTS / "kaelen_real_action_qa.png"
    )
    print("REAL_ACTION_SHEETS_OK")


if __name__ == "__main__":
    main()
