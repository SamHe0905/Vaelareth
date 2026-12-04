#!/usr/bin/env python3
"""Enforces production 16-bit Godot 4.7 import settings across .import files:
- PNG: compress/mode=0 (Lossless), mipmaps/generate=false, process/fix_alpha_border=true
- WAV: force/mono=true, compress/mode=0 (uncompressed PCM low-latency)
- OGG: loop=true
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "src" / "assets"


def patch_key(text: str, key: str, value: str) -> str:
    pattern = re.compile(rf"^{re.escape(key)}=.*$", re.MULTILINE)
    if pattern.search(text):
        return pattern.sub(f"{key}={value}", text)
    return text


def main() -> None:
    updated = 0
    for imp in ROOT.rglob("*.import"):
        orig = imp.read_text(encoding="utf-8")
        text = orig
        if imp.name.endswith(".png.import"):
            text = patch_key(text, "compress/mode", "0")
            text = patch_key(text, "mipmaps/generate", "false")
            text = patch_key(text, "process/fix_alpha_border", "true")
        elif imp.name.endswith(".wav.import"):
            text = patch_key(text, "force/mono", "true")
            text = patch_key(text, "compress/mode", "0")
        elif imp.name.endswith(".ogg.import"):
            text = patch_key(text, "loop", "true")
        elif imp.name.endswith(".ttf.import"):
            text = patch_key(text, "antialiasing", "0")
            text = patch_key(text, "subpixel_positioning", "0")
            text = patch_key(text, "generate_mipmaps", "false")
        if text != orig:
            imp.write_text(text, encoding="utf-8", newline="\n")
            updated += 1
    print(f"IMPORTS_PATCHED count={updated}")


if __name__ == "__main__":
    main()
