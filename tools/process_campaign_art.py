#!/usr/bin/env python3
"""Modular 16-bit pixel-art processor for Vaelareth campaign assets (Marcos 1-5).
Reuses flood-fill magenta chroma-key removal & 16-bit quantization from process_art.py,
adding inset quadrant cropping so divider lines on 2x2 generated sheets are cleanly stripped.
"""

from __future__ import annotations

import argparse
from pathlib import Path
from PIL import Image

from process_art import (
    PORTRAITS,
    SPRITES,
    fit_sprite,
    remove_magenta_bg,
)


def split_2x2_inset(img: Image.Image, margin_ratio: float = 0.045) -> list[Image.Image]:
    w, h = img.size
    mx, my = w // 2, h // 2
    dx = int(w * margin_ratio)
    dy = int(h * margin_ratio)
    return [
        img.crop((dx, dy, mx - dx, my - dy)),
        img.crop((mx + dx, dy, w - dx, my - dy)),
        img.crop((dx, my + dy, mx - dx, h - dy)),
        img.crop((mx + dx, my + dy, w - dx, h - dy)),
    ]


def process_world_map(src: Path, out_name: str = "world_map_bg.png") -> None:
    img = Image.open(src).convert("RGB").resize((480, 270), Image.Resampling.LANCZOS)
    q = img.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.save(SPRITES / out_name)
    print(f"SAVED {SPRITES / out_name}")


def process_region_map(src: Path, out_name: str) -> None:
    img = Image.open(src).convert("RGB").resize((768, 512), Image.Resampling.LANCZOS)
    q = img.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.save(SPRITES / out_name)
    print(f"SAVED {SPRITES / out_name}")


def process_portraits_2x2(src: Path, names: list[str], margin: float = 0.04) -> None:
    quads = split_2x2_inset(Image.open(src), margin)
    for quad, name in zip(quads, names):
        if not name or name == "-":
            continue
        cut = remove_magenta_bg(quad)
        out = fit_sprite(cut, 64, 64, pad=1, colors=48, add_shadow=False, align_bottom=True)
        out.save(PORTRAITS / name)
        print(f"SAVED {PORTRAITS / name}")


def process_sprites_2x2(
    src: Path,
    names: list[str],
    w: int = 40,
    h: int = 46,
    colors: int = 40,
    shadow: bool = True,
    margin: float = 0.045,
) -> None:
    quads = split_2x2_inset(Image.open(src), margin)
    for quad, name in zip(quads, names):
        if not name or name == "-":
            continue
        cut = remove_magenta_bg(quad)
        out = fit_sprite(cut, w, h, pad=2, colors=colors, add_shadow=shadow, align_bottom=True)
        out.save(SPRITES / name)
        print(f"SAVED {SPRITES / name}")


def process_single_sprite(
    src: Path,
    out_dir: Path,
    out_name: str,
    w: int,
    h: int,
    colors: int = 64,
    shadow: bool = False,
    align_bottom: bool = False,
) -> None:
    cut = remove_magenta_bg(Image.open(src))
    out = fit_sprite(cut, w, h, pad=2, colors=colors, add_shadow=shadow, align_bottom=align_bottom)
    out.save(out_dir / out_name)
    print(f"SAVED {out_dir / out_name}")


def main() -> None:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_wm = sub.add_parser("worldmap")
    p_wm.add_argument("src", type=Path)
    p_wm.add_argument("--out", default="world_map_bg.png")

    p_rm = sub.add_parser("regionmap")
    p_rm.add_argument("src", type=Path)
    p_rm.add_argument("out")

    p_pt = sub.add_parser("portraits2x2")
    p_pt.add_argument("src", type=Path)
    p_pt.add_argument("names", nargs=4)

    p_sp = sub.add_parser("sprites2x2")
    p_sp.add_argument("src", type=Path)
    p_sp.add_argument("names", nargs=4)
    p_sp.add_argument("--w", type=int, default=40)
    p_sp.add_argument("--h", type=int, default=46)
    p_sp.add_argument("--colors", type=int, default=40)
    p_sp.add_argument("--no-shadow", action="store_true")

    p_one = sub.add_parser("single")
    p_one.add_argument("src", type=Path)
    p_one.add_argument("out")
    p_one.add_argument("--w", type=int, default=176)
    p_one.add_argument("--h", type=int, default=132)
    p_one.add_argument("--colors", type=int, default=64)
    p_one.add_argument("--shadow", action="store_true")
    p_one.add_argument("--portrait", action="store_true")

    args = ap.parse_args()
    if args.cmd == "worldmap":
        process_world_map(args.src, args.out)
    elif args.cmd == "regionmap":
        process_region_map(args.src, args.out)
    elif args.cmd == "portraits2x2":
        process_portraits_2x2(args.src, args.names)
    elif args.cmd == "sprites2x2":
        process_sprites_2x2(
            args.src,
            args.names,
            w=args.w,
            h=args.h,
            colors=args.colors,
            shadow=not args.no_shadow,
        )
    elif args.cmd == "single":
        out_dir = PORTRAITS if args.portrait else SPRITES
        process_single_sprite(
            args.src,
            out_dir,
            args.out,
            w=args.w,
            h=args.h,
            colors=args.colors,
            shadow=args.shadow,
            align_bottom=args.portrait or args.shadow,
        )


if __name__ == "__main__":
    main()
