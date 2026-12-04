#!/usr/bin/env python3
"""Procedural 16-bit hybrid SPC700 + YM2612 campaign SFX & soundtrack synthesizer
for Vaelareth (Acts II-V + Warp/Forge/Syllable/Eclipse SFX).
Outputs WAV (SFX) and looping OGG Vorbis (Music) via ffmpeg.
"""

from __future__ import annotations

import math
import random
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SFX = ROOT / "src" / "assets" / "sfx"
MUSIC = ROOT / "src" / "assets" / "music"
SR = 22050


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            buf.extend(struct.pack("<h", int(clamped * 32767.0)))
        wf.writeframes(bytes(buf))


def wav_to_ogg(samples: list[float], ogg_path: Path) -> None:
    ogg_path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        tmp_wav = Path(td) / "tmp.wav"
        write_wav(tmp_wav, samples)
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-loglevel",
                "error",
                "-i",
                str(tmp_wav),
                "-c:a",
                "libvorbis",
                "-q:a",
                "4",
                str(ogg_path),
            ],
            check=True,
        )
    print(f"SAVED {ogg_path}")


def tri(phase: float) -> float:
    return (2.0 / math.pi) * math.asin(math.sin(phase))


def sq(phase: float) -> float:
    return 1.0 if math.sin(phase) >= 0.0 else -1.0


def fm(t: float, freq: float, ratio: float = 2.0, idx: float = 2.0) -> float:
    return math.sin(2.0 * math.pi * freq * t + idx * math.sin(2.0 * math.pi * freq * ratio * t))


def midi_to_hz(note: int) -> float:
    return 440.0 * (2.0 ** ((note - 69) / 12.0))


def synth_loop(
    bpm: float,
    melody: list[int],
    bass: list[int],
    arp: list[int],
    lead_ratio: float = 2.0,
    lead_idx: float = 1.8,
    perc_level: float = 0.16,
    seed: int = 101,
) -> list[float]:
    rng = random.Random(seed)
    step_sec = 60.0 / bpm / 2.0  # eighth notes
    steps = len(melody)
    total_sec = steps * step_sec
    n = int(SR * total_sec)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        st = min(steps - 1, int(t / step_sec))
        lt = t - st * step_sec
        val = 0.0

        m_note = melody[st]
        if m_note > 0:
            mf = midi_to_hz(m_note)
            m_env = min(1.0, lt / 0.015) * math.exp(-lt * 4.2)
            val += 0.34 * fm(t, mf, lead_ratio, lead_idx) * m_env

        b_note = bass[st % len(bass)]
        if b_note > 0:
            bf = midi_to_hz(b_note)
            b_env = min(1.0, lt / 0.01) * math.exp(-lt * 5.5)
            val += 0.32 * (0.65 * tri(2.0 * math.pi * bf * t) + 0.35 * fm(t, bf, 1.0, 1.4)) * b_env

        a_note = arp[st % len(arp)]
        if a_note > 0:
            af = midi_to_hz(a_note)
            a_env = math.exp(-lt * 9.0)
            val += 0.16 * tri(2.0 * math.pi * af * t) * a_env

        if perc_level > 0.0:
            if st % 4 == 0:
                k_f = 110.0 * math.exp(-lt * 22.0) + 38.0
                val += perc_level * math.sin(2.0 * math.pi * k_f * lt) * math.exp(-lt * 16.0)
            elif st % 4 == 2:
                val += perc_level * 0.7 * rng.uniform(-1.0, 1.0) * math.exp(-lt * 24.0)

        out[i] = val * 0.72
    return out


def generate_campaign_sfx() -> None:
    rng = random.Random(909)
    # 1. Warp Portal shimmer whoosh
    n = int(SR * 0.65)
    warp = []
    for i in range(n):
        t = i / SR
        f = 260.0 + 920.0 * (t / 0.65)
        env = min(1.0, t / 0.08) * math.exp(-t * 2.6)
        v = 0.48 * fm(t, f, 2.0, 2.5) + 0.25 * math.sin(2.0 * math.pi * f * 1.5 * t)
        warp.append(v * env * 0.72)
    write_wav(SFX / "sfx_warp.wav", warp)

    # 2. Core Forge metallic anvil clang + astral ring
    n = int(SR * 0.60)
    forge = []
    for i in range(n):
        t = i / SR
        hit = (0.55 * fm(t, 880.0, 2.76, 4.0) + 0.35 * fm(t, 1320.0, 1.41, 3.0)) * math.exp(-t * 6.5)
        spark = 0.28 * rng.uniform(-1.0, 1.0) * math.exp(-t * 26.0)
        forge.append((hit + spark) * 0.75)
    write_wav(SFX / "sfx_forge.wav", forge)

    # 3. Draconic Syllable resonance chime
    n = int(SR * 0.95)
    notes = (440.0, 554.37, 659.25, 880.0)
    syl = []
    for i in range(n):
        t = i / SR
        idx = min(3, int(t / 0.16))
        f = notes[idx]
        env = min(1.0, t / 0.05) * math.exp(-t * 2.2)
        v = 0.45 * math.sin(2.0 * math.pi * f * t) + 0.32 * fm(t, f * 0.5, 1.0, 1.5)
        syl.append(v * env * 0.74)
    write_wav(SFX / "sfx_syllable.wav", syl)

    # 4. Eclipse dark blast
    n = int(SR * 0.45)
    blast = []
    for i in range(n):
        t = i / SR
        f = 180.0 - 110.0 * (t / 0.45)
        env = math.exp(-t * 6.2)
        v = 0.55 * fm(t, f, 1.62, 4.8) + 0.40 * rng.uniform(-1.0, 1.0) * math.exp(-t * 10.0)
        blast.append(v * env * 0.78)
    write_wav(SFX / "sfx_eclipse_blast.wav", blast)
    print("CAMPAIGN_SFX_OK")


def generate_campaign_music() -> None:
    # Act II — Dunas do Clamor (Phrygian dominant desert march, 118 BPM)
    wav_to_ogg(
        synth_loop(
            118.0,
            [62, 0, 63, 66, 69, 67, 66, 63, 62, 0, 66, 69, 70, 69, 66, 63,
             62, 66, 69, 74, 73, 70, 69, 66, 67, 66, 63, 62, 60, 62, 0, 0],
            [38, 38, 45, 38, 39, 39, 45, 39, 38, 38, 45, 38, 43, 42, 39, 38],
            [50, 54, 57, 62, 51, 55, 58, 63],
            lead_ratio=3.0, lead_idx=2.2, perc_level=0.22, seed=201,
        ),
        MUSIC / "bgm_dunas.ogg",
    )
    # Act II — Selva do Lamento (Mystic bioluminescent Dorian, 108 BPM)
    wav_to_ogg(
        synth_loop(
            108.0,
            [64, 67, 71, 74, 73, 71, 69, 67, 64, 0, 67, 69, 71, 69, 67, 64,
             69, 71, 74, 76, 74, 73, 71, 69, 67, 69, 71, 67, 64, 0, 62, 64],
            [40, 47, 40, 47, 43, 50, 45, 52, 40, 47, 45, 52, 43, 47, 40, 40],
            [52, 55, 59, 64, 57, 61, 64, 69],
            lead_ratio=2.0, lead_idx=1.1, perc_level=0.14, seed=202,
        ),
        MUSIC / "bgm_selva.ogg",
    )
    # Act II — Porto Brasa (Warm sunset harbor waltz/ballad, 96 BPM)
    wav_to_ogg(
        synth_loop(
            96.0,
            [60, 64, 67, 72, 71, 67, 64, 0, 65, 69, 72, 74, 72, 69, 67, 0,
             64, 67, 71, 76, 74, 72, 71, 67, 65, 64, 62, 64, 60, 0, 0, 0],
            [48, 55, 52, 55, 45, 52, 48, 52, 41, 48, 45, 48, 43, 50, 48, 43],
            [60, 64, 67, 72, 57, 60, 64, 69],
            lead_ratio=1.0, lead_idx=0.9, perc_level=0.08, seed=203,
        ),
        MUSIC / "bgm_porto_brasa.ogg",
    )
    # Act II — Bastiao Quebrado (Solemn ruined citadel, 102 BPM)
    wav_to_ogg(
        synth_loop(
            102.0,
            [57, 0, 60, 64, 63, 64, 60, 57, 55, 0, 59, 62, 64, 62, 59, 57,
             64, 67, 69, 67, 64, 60, 62, 59, 57, 0, 55, 57, 57, 0, 0, 0],
            [33, 40, 33, 40, 31, 38, 33, 40, 29, 36, 31, 38, 33, 40, 33, 33],
            [45, 48, 52, 57, 43, 47, 50, 55],
            lead_ratio=2.0, lead_idx=1.6, perc_level=0.18, seed=204,
        ),
        MUSIC / "bgm_bastiao.ogg",
    )
    # Act III — Forja de Ferro (Industrial FM metal anthem, 134 BPM)
    wav_to_ogg(
        synth_loop(
            134.0,
            [52, 52, 55, 59, 58, 55, 52, 50, 52, 52, 59, 64, 63, 62, 59, 55,
             57, 57, 60, 64, 63, 60, 57, 55, 59, 58, 55, 52, 50, 52, 0, 0],
            [28, 28, 35, 28, 31, 31, 35, 33, 28, 28, 35, 28, 33, 35, 31, 28],
            [40, 47, 52, 55, 45, 52, 57, 60],
            lead_ratio=2.5, lead_idx=3.4, perc_level=0.28, seed=301,
        ),
        MUSIC / "bgm_forja.ogg",
    )
    # Act III — Trono das Brumas (Majestic dragon peak, 92 BPM)
    wav_to_ogg(
        synth_loop(
            92.0,
            [62, 0, 69, 67, 65, 64, 62, 0, 60, 0, 67, 65, 64, 62, 60, 0,
             62, 65, 69, 74, 72, 69, 67, 65, 64, 65, 67, 64, 62, 0, 0, 0],
            [38, 45, 50, 45, 36, 43, 48, 43, 34, 41, 46, 41, 33, 40, 38, 38],
            [50, 57, 62, 65, 48, 55, 60, 64],
            lead_ratio=1.0, lead_idx=1.2, perc_level=0.10, seed=302,
        ),
        MUSIC / "bgm_trono_brumas.ogg",
    )
    # Act IV — Canion das Nevoas (Flowing waterfall sanctuary, 112 BPM)
    wav_to_ogg(
        synth_loop(
            112.0,
            [67, 71, 74, 79, 78, 74, 71, 67, 64, 67, 71, 76, 74, 71, 69, 67,
             69, 72, 76, 79, 78, 76, 74, 71, 72, 71, 69, 67, 67, 0, 0, 0],
            [43, 50, 47, 50, 40, 47, 43, 47, 45, 52, 48, 52, 42, 49, 43, 43],
            [55, 59, 62, 67, 52, 55, 59, 64],
            lead_ratio=2.0, lead_idx=1.0, perc_level=0.14, seed=401,
        ),
        MUSIC / "bgm_canion.ogg",
    )
    # Act IV — Limiar das Cinzas (Tense obsidian fortress, 122 BPM)
    wav_to_ogg(
        synth_loop(
            122.0,
            [55, 58, 62, 61, 58, 55, 54, 55, 55, 58, 65, 63, 62, 58, 55, 0,
             60, 63, 67, 66, 63, 60, 58, 55, 62, 61, 58, 55, 54, 55, 0, 0],
            [31, 31, 38, 37, 34, 34, 38, 31, 36, 36, 43, 41, 38, 37, 34, 31],
            [43, 46, 50, 55, 48, 51, 55, 60],
            lead_ratio=2.0, lead_idx=2.8, perc_level=0.24, seed=402,
        ),
        MUSIC / "bgm_limiar.ogg",
    )
    # Act V — Fenda do Vestigio (Climactic dimensional march, 142 BPM)
    wav_to_ogg(
        synth_loop(
            142.0,
            [62, 65, 69, 74, 73, 70, 69, 65, 67, 70, 74, 77, 76, 74, 70, 69,
             74, 73, 70, 69, 67, 65, 64, 62, 69, 67, 65, 64, 62, 0, 61, 62],
            [38, 38, 45, 38, 34, 34, 41, 34, 36, 36, 43, 36, 33, 33, 40, 38],
            [50, 53, 57, 62, 55, 58, 62, 67],
            lead_ratio=2.0, lead_idx=3.0, perc_level=0.30, seed=501,
        ),
        MUSIC / "bgm_fenda.ogg",
    )
    # Act V — Final Boss Valkharon (Epic 156 BPM FM/SPC700 finale)
    wav_to_ogg(
        synth_loop(
            156.0,
            [64, 67, 71, 76, 75, 76, 79, 76, 74, 71, 72, 69, 71, 67, 66, 64,
             76, 75, 76, 79, 81, 79, 76, 75, 74, 72, 71, 69, 67, 66, 64, 71],
            [28, 28, 35, 28, 31, 31, 38, 35, 33, 33, 40, 36, 35, 35, 30, 28],
            [52, 55, 59, 64, 57, 60, 64, 69],
            lead_ratio=3.0, lead_idx=3.6, perc_level=0.34, seed=502,
        ),
        MUSIC / "bgm_final_boss.ogg",
    )
    # Epilogue & Credits (Hopeful bittersweet dawn theme, 90 BPM)
    wav_to_ogg(
        synth_loop(
            90.0,
            [62, 66, 69, 74, 73, 71, 69, 66, 67, 69, 71, 74, 73, 69, 66, 0,
             64, 67, 71, 76, 74, 73, 71, 69, 67, 66, 64, 66, 62, 0, 0, 0],
            [38, 45, 50, 45, 43, 50, 55, 50, 40, 47, 52, 47, 45, 52, 38, 38],
            [50, 54, 57, 62, 55, 59, 62, 67],
            lead_ratio=1.0, lead_idx=0.8, perc_level=0.06, seed=503,
        ),
        MUSIC / "bgm_epilogue.ogg",
    )
    print("CAMPAIGN_MUSIC_OK")


if __name__ == "__main__":
    generate_campaign_sfx()
    generate_campaign_music()
