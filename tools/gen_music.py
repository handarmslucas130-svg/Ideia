#!/usr/bin/env python3
"""Gera as trilhas de música da expansão (WAV 16-bit mono 22050 Hz, 8 s, em loop).

Uso: python3 tools/gen_music.py
Arquivos gerados em assets/audio/music/: forest, plains, mountains, desert, ice,
swamp, dungeon, arena, tower.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
DUR = 8.0
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "music")

MODES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
    "pent_minor": [0, 3, 5, 7, 10, 12, 15],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
}

# nome: (bpm, root_midi, mode, progressao em graus, timbre, brilho, bateria, cor)
TRACKS = {
    "forest":     (96,  62, "lydian",    [0, 3, 4, 5], "flute",  0.30, "soft",   0.0),
    "plains":     (108, 60, "major",     [0, 4, 5, 3], "harp",   0.35, "soft",   0.0),
    "mountains":  (88,  57, "dorian",    [0, 6, 3, 4], "horn",   0.25, "march",  0.0),
    "desert":     (104, 58, "phrygian",  [0, 1, 0, 6], "pluck",  0.40, "shaker", 0.0),
    "ice":        (84,  64, "minor",     [0, 5, 3, 4], "glass",  0.55, "none",   0.0),
    "swamp":      (78,  55, "pent_minor",[0, 2, 0, 3], "reed",   0.20, "soft",   0.0),
    "dungeon":    (92,  50, "minor",     [0, 5, 3, 6], "bass",   0.22, "march",  0.0),
    "arena":      (132, 52, "minor",     [0, 6, 5, 4], "brass",  0.42, "war",    0.0),
    "tower":      (116, 54, "dorian",    [0, 3, 5, 6], "bell",   0.45, "war",    0.0),
}


def hz(midi):
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def env(t, dur, a, r):
    if t < 0 or t > dur:
        return 0.0
    if t < a:
        return t / a
    if t > dur - r:
        return max(0.0, (dur - t) / r)
    return 1.0


def wave_sample(phase, kind, bright):
    p = phase % 1.0
    if kind == "sine" or kind == "flute" or kind == "glass":
        s = math.sin(2 * math.pi * p)
        if kind == "flute":
            s = s * 0.85 + 0.15 * math.sin(2 * math.pi * p * 2.0)
        elif kind == "glass":
            s = s * 0.7 + 0.3 * math.sin(2 * math.pi * p * 3.0) * (0.5 + 0.5 * math.sin(2 * math.pi * phase * 0.5))
        return s
    if kind == "tri" or kind == "harp" or kind == "bell":
        s = 4.0 * abs(p - 0.5) - 1.0
        if kind == "bell":
            s = s * 0.6 + 0.4 * math.sin(2 * math.pi * p * 4.0) * (1.0 - p)
        return s
    if kind == "soft_square":
        s = 1.0 if p < 0.5 else -1.0
        s = s * 0.55 + 0.45 * math.sin(2 * math.pi * p)
        return s * bright + math.sin(2 * math.pi * p) * (1.0 - bright)
    if kind == "saw":
        s = 2.0 * p - 1.0
        return s * bright + math.sin(2 * math.pi * p) * (1.0 - bright)
    return math.sin(2 * math.pi * p)


TIMBRE = {
    "flute": ("sine", 0.4), "harp": ("tri", 0.5), "horn": ("saw", 1.0),
    "pluck": ("tri", 0.6), "glass": ("sine", 0.5), "reed": ("soft_square", 0.8),
    "bass": ("saw", 0.7), "brass": ("soft_square", 1.0), "bell": ("tri", 0.8),
}


def add_voice(buf, start, dur, freq, amp, kind, bright, a=0.02, r=0.08, vibrato=0.0, decay=0.0):
    i0 = int(start * RATE)
    n = int(dur * RATE)
    total = len(buf)
    for i in range(n):
        idx = (i0 + i) % total
        t = i / RATE
        e = env(t, dur, a, r)
        if decay > 0.0:
            e *= math.exp(-t * decay)
        if e <= 0.0:
            continue
        f = freq
        if vibrato > 0.0:
            f *= 1.0 + 0.006 * math.sin(2 * math.pi * 5.2 * t) * vibrato
        buf[idx] += amp * e * wave_sample(f * t, kind, bright)


def add_noise(buf, start, dur, amp, decay, rng, tone=0.0):
    i0 = int(start * RATE)
    n = int(dur * RATE)
    total = len(buf)
    prev = 0.0
    for i in range(n):
        idx = (i0 + i) % total
        t = i / RATE
        raw = rng.uniform(-1.0, 1.0)
        prev = prev * tone + raw * (1.0 - tone)
        e = math.exp(-t * decay)
        buf[idx] += amp * e * prev


def build(name, cfg, rng):
    bpm, root, mode_name, prog, timbre, bright, drums, _ = cfg
    scale = MODES[mode_name]
    kind, bh = TIMBRE[timbre]
    beat = 60.0 / bpm
    bars = 4
    bar_len = beat * 4.0
    # o loop tem 8 s; ajusta a duração da batida para caber exatamente
    scale_t = DUR / (bars * bar_len)
    beat *= scale_t
    bar_len *= scale_t
    buf = [0.0] * int(DUR * RATE)
    total = len(buf)

    def deg_note(deg, octave=0):
        d = deg % 7
        o = deg // 7 + octave
        return root + scale[d] + 12 * o

    # progressão: um acorde por compasso
    chords = [prog[b % len(prog)] for b in range(bars)]
    # pad sustentado
    for b in range(bars):
        t0 = b * bar_len
        for off in (0, 2, 4):
            midi = deg_note(chords[b] + off, 0 if off < 4 else 1)
            add_voice(buf, t0, bar_len * 0.98, hz(midi), 0.085, "sine", 0.5, a=bar_len * 0.25, r=bar_len * 0.35)
    # baixo
    for b in range(bars):
        t0 = b * bar_len
        midi = deg_note(chords[b], -1)
        for k in range(4):
            add_voice(buf, t0 + k * beat, beat * 0.9, hz(midi), 0.22, "tri", 0.3, a=0.01, r=0.06, decay=1.8)
            if k == 2:
                add_voice(buf, t0 + k * beat + beat * 0.5, beat * 0.4, hz(midi + 7), 0.10, "tri", 0.3, a=0.01, r=0.05, decay=3.0)
    # melodia: passeio determinístico pela escala, em colcheias
    steps = int(bars * 8)
    deg = 4
    for s in range(steps):
        t0 = s * (bar_len / 8.0)
        if s % 8 == 0:
            deg = chords[s // 8] + 2
        deg += rng.choice([-2, -1, -1, 0, 1, 1, 2, 3])
        deg = max(0, min(11, deg))
        if s % 4 == 3 and rng.random() < 0.35:
            continue
        midi = deg_note(deg, 1 if s % 8 in (0, 3, 6) else 0) + 12
        dur = bar_len / 8.0 * (1.6 if s % 4 == 0 else 0.95)
        add_voice(buf, t0, dur, hz(midi), 0.135, kind, min(1.0, bright + bh * 0.4),
                  a=0.015, r=0.07, vibrato=0.8 if timbre in ("flute", "horn", "reed") else 0.0,
                  decay=0.6 if timbre in ("harp", "pluck", "bell") else 0.0)
    # percussão
    if drums != "none":
        for b in range(bars):
            t0 = b * bar_len
            for k in range(8):
                t = t0 + k * bar_len / 8.0
                if drums in ("march", "war") and k in (0, 4):
                    add_voice(buf, t, 0.12, 62.0, 0.30, "sine", 0.2, a=0.002, r=0.05, decay=22.0)
                if drums == "war" and k in (2, 6):
                    add_noise(buf, t, 0.10, 0.20, 38.0, rng, tone=0.2)
                if drums in ("soft", "march", "war") and k in (2, 6):
                    add_noise(buf, t, 0.05, 0.09 if drums == "soft" else 0.13, 70.0, rng, tone=0.6)
                if drums == "shaker" and k % 2 == 1:
                    add_noise(buf, t, 0.05, 0.08, 90.0, rng, tone=0.1)
                if drums in ("war", "shaker") and k % 2 == 0:
                    add_noise(buf, t, 0.035, 0.05, 120.0, rng, tone=0.95)
    peak = max(1e-6, max(abs(x) for x in buf))
    gain = 0.82 / peak
    frames = bytearray()
    for i, x in enumerate(buf):
        # suaviza o começo/fim para o loop não estalar
        edge = 1.0
        if i < 300:
            edge = i / 300.0
        elif i > total - 300:
            edge = (total - i) / 300.0
        v = int(max(-1.0, min(1.0, x * gain * edge)) * 32767)
        frames += struct.pack("<h", v)
    return bytes(frames)


def main():
    os.makedirs(OUT, exist_ok=True)
    for idx, (name, cfg) in enumerate(TRACKS.items()):
        rng = random.Random(1000 + idx * 37)
        data = build(name, cfg, rng)
        path = os.path.join(OUT, name + ".wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(data)
        print("gerado", os.path.relpath(path), len(data), "bytes")


if __name__ == "__main__":
    main()
