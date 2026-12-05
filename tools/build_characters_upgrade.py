#!/usr/bin/env python3
"""Upgrades all Vertical Slice characters to cohesive, high-detail 16-bit pixel art:
  1) Kaelen's 3 UNIQUE 4-dir animated spritesheets (1104x192, 48x48 cells, 23 cols x 4 dirs):
     - Espadachim Arcano (kaelen_espadachim_anim.png + preview)
     - Guerreiro de Midreth (kaelen_guerreiro_anim.png + preview, unique greatsword & plate!)
     - Arcanista da Forca (kaelen_arcanista_anim.png + preview, unique staff & sapphire coat!)
     Uses tear-free boot/stride animation so long capes NEVER split mid-thigh.
  2) 6 crisp Prologue & Act I NPC overworld sprites (no baked gray ground shadows):
     lorian_sprite, elara_sprite, kora_sprite, aldric_sprite, lyra_sprite, varek_sprite.
  3) Unique illustrated GlacialStalker (enemy_stalker.png) and FrostGolem (enemy_golem.png).
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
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

    # Clear enclosed pure magenta pockets between arms/legs/capes/staves
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r > 220 and b > 210 and g < 65:
                px[x, y] = (0, 0, 0, 0)

    # Trim adjacent magenta halo fringe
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

    # Despill residual magenta tint on boundary pixels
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


def split_horizontal_sprites(clean_im: Image.Image, expected: int) -> list[Image.Image]:
    """Splits a single-row sprite sheet by projecting alpha columns (handles uneven gaps cleanly)."""
    w, h = clean_im.size
    px = clean_im.load()
    col_has = [False] * w
    for x in range(w):
        for y in range(h):
            if px[x, y][3] > 20:
                col_has[x] = True
                break

    spans: list[tuple[int, int]] = []
    in_span = False
    start = 0
    for x in range(w):
        if col_has[x] and not in_span:
            start = x
            in_span = True
        elif not col_has[x] and in_span:
            if x - start > 18:
                spans.append((start, x))
            in_span = False
    if in_span and w - start > 18:
        spans.append((start, w))

    # Merge micro-gaps (e.g., floating orb detached slightly from hand!)
    while len(spans) > expected:
        best_i = 0
        best_gap = 10**9
        for i in range(len(spans) - 1):
            gap = spans[i + 1][0] - spans[i][1]
            if gap < best_gap:
                best_gap = gap
                best_i = i
        spans[best_i] = (spans[best_i][0], spans[best_i + 1][1])
        spans.pop(best_i + 1)

    if len(spans) != expected:
        cw = w // expected
        return [clean_im.crop((i * cw, 0, (i + 1) * cw, h)) for i in range(expected)]
    return [clean_im.crop((x0, 0, x1, h)) for x0, x1 in spans]


def fit_pixel_art(
    im: Image.Image, target_w: int, target_h: int, pad_x: int = 3, pad_y: int = 3
) -> Image.Image:
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    aw = target_w - pad_x * 2
    ah = target_h - pad_y * 2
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
    out.paste(res, ((target_w - nw) // 2, target_h - nh - pad_y), res)
    return out


def strip_tiny_artifacts(im: Image.Image, min_pixels: int = 80) -> Image.Image:
    """Removes stray detached micro-islands (like 2px tips from adjacent sprites) while
    preserving large detached elements such as floating arcane orbs."""
    w, h = im.size
    px = im.load()
    visited = bytearray(w * h)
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
            if len(comp) < min_pixels:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
    return im


def make_smooth_walk_frame(base: Image.Image, step: int, dir_idx: int) -> Image.Image:
    """Tear-free 4-frame 16-bit walk cycle:
    Only shifts boot pixels inside the leg column (x=15..32, y>=39) so long capes,
    greatsword tips, and arcane staves stay 100% unbroken during every stride!
    """
    if step == 0 or step == 2:
        return base.copy()
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = base.load()
    opx = out.load()

    # Copy upper body + capes + weapons with crisp 1px walk bounce (and 1px forward lean on profile)
    bob_y = -1
    lean_x = 0
    if dir_idx == 2 and step == 1:
        lean_x = 1
    elif dir_idx == 3 and step == 1:
        lean_x = -1

    leg_y0 = 39
    leg_x0, leg_x1 = (16, 32) if dir_idx in (0, 1) else (17, 30)

    # First pass: boots with alternating stride shift
    mid_x = w // 2
    for y in range(leg_y0, h):
        for x in range(leg_x0, leg_x1):
            c = px[x, y]
            if c[3] == 0:
                continue
            if dir_idx in (0, 1):
                dy = (-2 if step == 1 else 0) if x < mid_x else (-2 if step == 3 else 0)
                nx, ny = x, y + dy
            else:
                dx = (2 if step == 1 else -2) if x < mid_x else (-2 if step == 1 else 2)
                dy = (-1 if step == 1 else 0) if x < mid_x else (-1 if step == 3 else 0)
                nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h:
                opx[nx, ny] = c

    # Second pass: upper body, full capes, greatswords, and staves completely intact!
    for y in range(h):
        for x in range(w):
            if y >= leg_y0 and leg_x0 <= x < leg_x1:
                continue
            c = px[x, y]
            if c[3] == 0:
                continue
            nx, ny = x + lean_x, y + bob_y
            if 0 <= nx < w and 0 <= ny < h:
                opx[nx, ny] = c
    return out


def draw_style_attack_fx(
    canvas: Image.Image, style_id: str, dir_idx: int, phase: int, combo: int
) -> None:
    if phase == 0:
        return
    d = ImageDraw.Draw(canvas)
    if style_id == "guerreiro_midreth":
        col = (255, 206, 78)
        width = 4 if combo == 2 else 3
    elif style_id == "arcanista_forca":
        col = (108, 232, 255)
        width = 3
    else:
        col = (118, 240, 255)
        width = 3 if combo == 2 else 2

    alpha = 240 if phase == 1 else 130
    r, g, b = col

    if style_id == "arcanista_forca":
        # Glowing arcane burst ring + directional star flash ahead of staff!
        ox = 24 + (14 if dir_idx == 2 else (-14 if dir_idx == 3 else 0))
        oy = 26 + (12 if dir_idx == 0 else (-12 if dir_idx == 1 else 0))
        rad = 7 + combo * 2 if phase == 1 else 5 + combo
        d.ellipse((ox - rad, oy - rad, ox + rad, oy + rad), outline=(r, g, b, alpha), width=2)
        if phase == 1:
            d.ellipse((ox - 3, oy - 3, ox + 3, oy + 3), fill=(245, 255, 255, 240))
            d.line((ox - rad - 2, oy, ox + rad + 2, oy), fill=(255, 255, 255, 220), width=1)
            d.line((ox, oy - rad - 2, ox, oy + rad + 2), fill=(255, 255, 255, 220), width=1)
        return

    if dir_idx == 0:
        box = (8, 24, 40, 45) if style_id == "guerreiro_midreth" else (10, 24, 38, 44)
        a0, a1 = (10, 170) if combo != 1 else (20, 180)
    elif dir_idx == 1:
        box = (8, 6, 40, 28) if style_id == "guerreiro_midreth" else (10, 8, 38, 28)
        a0, a1 = (190, 350)
    elif dir_idx == 2:
        box = (18, 10, 46, 42) if style_id == "guerreiro_midreth" else (20, 12, 46, 40)
        a0, a1 = (-75, 75)
    else:
        box = (2, 10, 30, 42) if style_id == "guerreiro_midreth" else (2, 12, 28, 40)
        a0, a1 = (105, 255)

    d.arc(box, a0, a1, fill=(r, g, b, alpha), width=width)
    if phase == 1:
        d.arc(
            (box[0] + 1, box[1] + 1, box[2] - 1, box[3] - 1),
            a0 + 8,
            a1 - 8,
            fill=(255, 255, 248, 245),
            width=1,
        )


def make_attack_frame(
    base: Image.Image, style_id: str, dir_idx: int, phase: int, combo: int
) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    lunge = 5 if style_id == "guerreiro_midreth" else (3 if style_id == "arcanista_forca" else 4)
    dx, dy = 0, 0
    if phase == 0:
        dx = -2 if dir_idx == 2 else (2 if dir_idx == 3 else 0)
        dy = -1 if dir_idx == 0 else (1 if dir_idx == 1 else 0)
    elif phase == 1:
        dx = lunge if dir_idx == 2 else (-lunge if dir_idx == 3 else 0)
        dy = (lunge - 1) if dir_idx == 0 else (-(lunge - 1) if dir_idx == 1 else 0)
    else:
        dx = 2 if dir_idx == 2 else (-2 if dir_idx == 3 else 0)
        dy = 1 if dir_idx == 0 else (-1 if dir_idx == 1 else 0)
    out.paste(base, (dx, dy), base)
    draw_style_attack_fx(out, style_id, dir_idx, phase, combo)
    return out


def make_dash_frame(base: Image.Image, dir_idx: int, f: int, col: tuple[int, int, int]) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ghost = base.copy()
    gpx = ghost.load()
    r, g, b = col
    for y in range(h):
        for x in range(w):
            if gpx[x, y][3] > 0:
                gpx[x, y] = (r, g, b, 105)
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
                    px[x, y] = (min(255, r + 95), max(0, g - 18), max(0, b - 18), 255)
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


def extract_turnaround_views(
    img_path: Path, mirror_right_for_left: bool = False
) -> list[Image.Image]:
    clean = remove_magenta(Image.open(img_path))
    parts = [strip_tiny_artifacts(p, min_pixels=120) for p in split_horizontal_sprites(clean, 4)]
    fitted = [fit_pixel_art(p, 48, 48, pad_x=2, pad_y=3) for p in parts]
    if mirror_right_for_left:
        fitted[3] = ImageOps.mirror(fitted[2])
    return fitted


def build_all_kaelen_styles() -> None:
    esp_src = sorted(ARTIFACTS.glob("kaelen_turnaround_sheet_*.jpg"))[-1]
    war_src = sorted(ARTIFACTS.glob("kaelen_midreth_heavy_warrior_turnaround_v2_*.jpg"))[-1]
    arc_src = sorted(ARTIFACTS.glob("kaelen_force_arcanist_turnaround_v3_*.jpg"))[-1]

    styles = [
        (
            "espadachim_arcano",
            esp_src,
            False,
            "kaelen_espadachim_anim.png",
            "kaelen_espadachim.png",
            (108, 238, 255),
        ),
        (
            "guerreiro_midreth",
            war_src,
            True,  # Mirror unobstructed right-profile greatsword for crisp left-profile!
            "kaelen_guerreiro_anim.png",
            "kaelen_guerreiro.png",
            (255, 212, 88),
        ),
        (
            "arcanista_forca",
            arc_src,
            False,
            "kaelen_arcanista_anim.png",
            "kaelen_arcanista.png",
            (132, 232, 255),
        ),
    ]

    qa = Image.new("RGBA", (48 * 8, 48 * 6), (22, 28, 42, 255))
    qa_row = 0

    for sid, src_path, mirror_lr, anim_name, icon_name, dash_col in styles:
        views = extract_turnaround_views(src_path, mirror_lr)
        views[0].save(SPRITES / icon_name)

        full = Image.new("RGBA", (48 * 23, 48 * 4), (0, 0, 0, 0))
        for d_idx, v in enumerate(views):
            frames: list[Image.Image] = []
            # 0..2: idle (gentle 1px shoulder/chest breathing above waist)
            idle0 = v.copy()
            idle1 = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
            idle1.paste(v.crop((0, 0, 48, 26)), (0, 1), v.crop((0, 0, 48, 26)))
            idle1.paste(v.crop((0, 26, 48, 48)), (0, 26), v.crop((0, 26, 48, 48)))
            frames.extend([idle0, idle1, idle0])
            # 3..6: walk (tear-free!)
            for s in range(4):
                frames.append(make_smooth_walk_frame(v, s, d_idx))
            # 7..15: attack1, attack2, attack3
            for combo in range(3):
                for ph in range(3):
                    frames.append(make_attack_frame(v, sid, d_idx, ph, combo))
            # 16..17: dash
            frames.append(make_dash_frame(v, d_idx, 0, dash_col))
            frames.append(make_dash_frame(v, d_idx, 1, dash_col))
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
        print(f"SAVED {SPRITES / anim_name}")

    qa.resize((qa.width * 2, qa.height * 2), Image.Resampling.NEAREST).save(
        ARTIFACTS / "kaelen_spritesheet_qa.png"
    )


def build_crisp_npcs() -> None:
    npc_src = sorted(ARTIFACTS.glob("rpg_characters_3x2_clean_*.jpg"))[-1]
    grid = Image.open(npc_src).convert("RGBA")
    gw, gh = grid.size
    cw, ch = gw // 3, gh // 2

    specs = [
        ("lorian_sprite.png", 0, 0),
        ("elara_sprite.png", 1, 0),
        ("kora_sprite.png", 2, 0),
        ("aldric_sprite.png", 0, 1),
        ("lyra_sprite.png", 1, 1),
        ("varek_sprite.png", 2, 1),
    ]
    qa = Image.new("RGBA", (48 * 6, 48), (22, 28, 42, 255))
    for i, (fname, c, r) in enumerate(specs):
        sub = grid.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
        clean = remove_magenta(sub)
        fitted = fit_pixel_art(clean, 44, 44, pad_x=2, pad_y=2)
        fitted.save(SPRITES / fname)
        qa.paste(fitted, (i * 48 + 2, 2), fitted)
        print(f"SAVED {SPRITES / fname}")
    qa.resize((qa.width * 2, qa.height * 2), Image.Resampling.NEAREST).save(
        ARTIFACTS / "npcs_upgrade_qa.png"
    )


def build_stalker_and_golem() -> None:
    pair_src = sorted(ARTIFACTS.glob("frost_dungeon_enemies_pair_*.jpg"))[-1]
    clean = remove_magenta(Image.open(pair_src))
    parts = split_horizontal_sprites(clean, 2)
    stalker = fit_pixel_art(parts[0], 46, 46, pad_x=2, pad_y=2)
    golem = fit_pixel_art(parts[1], 54, 54, pad_x=2, pad_y=2)
    stalker.save(SPRITES / "enemy_stalker.png")
    golem.save(SPRITES / "enemy_golem.png")
    print("SAVED enemy_stalker.png & enemy_golem.png")


def main() -> None:
    build_all_kaelen_styles()
    build_crisp_npcs()
    build_stalker_and_golem()
    print("CHARACTERS_UPGRADE_ALL_OK")


if __name__ == "__main__":
    main()
