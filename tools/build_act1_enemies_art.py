#!/usr/bin/env python3
"""Processes high-detail 16-bit illustrated enemy sprites for Vaelareth Act I:
  - enemy_archer.png  : RimeArcher (from illustrated magenta-keyed source)
  - enemy_chanter.png : RuneChanter (from illustrated magenta-keyed source)
  - enemy_golem.png   : FrostGolem (frost-forged re-palette of illustrated armored construct)
  - enemy_stalker.png : GlacialStalker (glacial-crimson re-palette of illustrated clawed stalker)
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "src" / "assets" / "sprites"
ARTIFACTS = Path(r"C:\Users\Samuel\.gemini\antigravity\brain\dc03ae23-4ad0-4d7e-8a48-3243a8bfa65d")


def key_magenta_and_fit(src_path: Path, target_size: tuple[int, int], pad: int = 2) -> Image.Image:
    im = Image.open(src_path).convert("RGBA")
    w, h = im.size
    px = im.load()

    def is_bg(r: int, g: int, b: int) -> bool:
        return r > 165 and b > 155 and g < 115 and (r + b - 2 * g) > 170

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

    # Clear enclosed pockets of pure background magenta (e.g. inside RuneChanter's halo)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and r > 222 and b > 222 and g < 60:
                px[x, y] = (0, 0, 0, 0)

    # Only remove magenta fringe pixels directly adjacent to transparent background!
    to_clear: list[tuple[int, int]] = []
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            adj_clear = (
                px[x - 1, y][3] == 0
                or px[x + 1, y][3] == 0
                or px[x, y - 1][3] == 0
                or px[x, y + 1][3] == 0
            )
            if adj_clear and r > 135 and b > 125 and g < 100 and (r + b - 2 * g) > 120:
                to_clear.append((x, y))
    for cx, cy in to_clear:
        px[cx, cy] = (0, 0, 0, 0)

    # Despill residual purple/pink tint on border pixels adjacent to transparency
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            adj_clear = (
                px[x - 1, y][3] == 0
                or px[x + 1, y][3] == 0
                or px[x, y - 1][3] == 0
                or px[x, y + 1][3] == 0
            )
            if adj_clear and r > g + 35 and b > g + 35:
                px[x, y] = (int(r * 0.45), int(g * 0.65), int(b * 0.45), a)

    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)

    tw, th = target_size
    avail_w = tw - pad * 2
    avail_h = th - pad * 2
    scale = min(avail_w / im.width, avail_h / im.height)
    nw = max(1, int(round(im.width * scale)))
    nh = max(1, int(round(im.height * scale)))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)

    # Harden semi-transparent edge pixels for crisp 16-bit pixel art
    rpx = resized.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = rpx[x, y]
            if a < 115:
                rpx[x, y] = (0, 0, 0, 0)
            else:
                rpx[x, y] = (r, g, b, 255)

    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    ox = (tw - nw) // 2
    oy = th - nh - pad
    canvas.paste(resized, (ox, oy), resized)
    return canvas


def strip_bottom_shadow(im: Image.Image) -> Image.Image:
    out = im.copy().convert("RGBA")
    w, h = out.size
    px = out.load()
    for y in range(h - 11, h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and abs(r - g) < 28 and abs(g - b) < 28 and 35 <= r <= 195:
                px[x, y] = (0, 0, 0, 0)
    return out


def build_frost_golem() -> Image.Image:
    src = strip_bottom_shadow(Image.open(SPRITES / "desert_automaton_sprite.png"))
    w, h = src.size
    px = src.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 90:
                px[x, y] = (0, 0, 0, 0)
                continue
            # Keep glowing golden/amber core & visor bright orange-gold
            if r > 175 and g > 130 and b < 110:
                px[x, y] = (min(255, r + 24), min(255, g + 10), max(35, b), 255)
            # Keep purple/magenta core accents as molten amber-orange
            elif r > 110 and b > 105 and g < 95:
                px[x, y] = (242, 134, 42, 255)
            else:
                # Re-palette bronze/brown armor into cold glacial steel + ice crystal shoulder sheen
                lum = int(0.30 * r + 0.59 * g + 0.11 * b)
                if y < h * 0.42 and lum > 105:
                    # Frosted icy-cyan shoulders & helmet crest
                    nr = min(255, int(lum * 0.72))
                    ng = min(255, int(lum * 1.05 + 22))
                    nb = min(255, int(lum * 1.25 + 38))
                else:
                    # Heavy dark-slate / glacial iron plate
                    nr = min(255, int(lum * 0.68))
                    ng = min(255, int(lum * 0.84 + 8))
                    nb = min(255, int(lum * 1.06 + 22))
                px[x, y] = (nr, ng, nb, 255)

    bbox = src.getbbox()
    if bbox:
        src = src.crop(bbox)
    # Slightly broader & taller heavy tank presence (52x52)
    tw, th = 52, 52
    scale = min((tw - 4) / src.width, (th - 4) / src.height)
    nw = max(1, int(round(src.width * scale * 1.08)))
    nh = max(1, int(round(src.height * scale)))
    nw = min(tw - 2, nw)
    res = src.resize((nw, nh), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(res, ((tw - nw) // 2, th - nh - 2), res)
    return canvas


def build_glacial_stalker() -> Image.Image:
    src = strip_bottom_shadow(Image.open(SPRITES / "spore_wraith_sprite.png"))
    w, h = src.size
    px = src.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 90:
                px[x, y] = (0, 0, 0, 0)
                continue
            lum = int(0.25 * r + 0.62 * g + 0.13 * b)
            # Crisp twin glowing crimson predator eyes only
            if (13 <= y <= 15) and ((17 <= x <= 18) or (22 <= x <= 23)):
                px[x, y] = (255, 72, 82, 255)
            # Lower claws / arms: sharp glowing cyan ice-blades
            elif y >= h * 0.56 and (x < w * 0.34 or x > w * 0.66) and lum > 95:
                px[x, y] = (
                    min(255, int(lum * 0.58 + 30)),
                    min(255, int(lum * 1.08 + 42)),
                    min(255, int(lum * 1.25 + 65)),
                    255,
                )
            else:
                # Deep midnight-navy & frost-sapphire crystalline carapace
                nr = min(255, int(lum * 0.42))
                ng = min(255, int(lum * 0.78 + 12))
                nb = min(255, int(lum * 1.16 + 26))
                px[x, y] = (nr, ng, nb, 255)

    bbox = src.getbbox()
    if bbox:
        src = src.crop(bbox)
    tw, th = 46, 46
    scale = min((tw - 4) / src.width, (th - 4) / src.height)
    nw = max(1, int(round(src.width * scale)))
    nh = max(1, int(round(src.height * scale)))
    res = src.resize((nw, nh), Image.Resampling.NEAREST)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(res, ((tw - nw) // 2, th - nh - 2), res)
    return canvas


def main() -> None:
    archer_src = sorted(ARTIFACTS.glob("raw_enemy_archer_*.jpg"))[-1]
    chanter_src = sorted(ARTIFACTS.glob("raw_enemy_chanter_*.jpg"))[-1]

    key_magenta_and_fit(archer_src, (46, 46), pad=2).save(SPRITES / "enemy_archer.png")
    key_magenta_and_fit(chanter_src, (46, 46), pad=2).save(SPRITES / "enemy_chanter.png")
    build_frost_golem().save(SPRITES / "enemy_golem.png")
    build_glacial_stalker().save(SPRITES / "enemy_stalker.png")
    print("ACT1_ENEMIES_ART_UPGRADED_OK")


if __name__ == "__main__":
    main()
