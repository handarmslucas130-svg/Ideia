#!/usr/bin/env python3
"""Gera os assets visuais finais de "Coroa de Eldergard".

Pipeline procedural deterministico (PIL puro + stdlib). Saidas:
  assets/characters/miniatures/char_XX.png             (1024x1024 RGBA)
  assets/characters/miniatures/ui/char_XX_256.png       (256x256)
  assets/characters/miniatures/ui/char_XX_96.png        (96x96)
  assets/animations/heroes/hero_XX.png                  (6 col x 16 linhas, celula 96)
  assets/animations/enemies/<kind>.png                  (6 col x 10/16 linhas, celula 96/160)
  assets/sprites/enemies/<kind>.png                     (1024x1024)
  assets/audio/sfx/vfx_<elemento>.wav                   (12 SFX)
  data/visual_manifest.json                             (inventario + hashes)

Uso:
  python3 tools/visual/build_visual_assets.py [--only all|miniatures|heroes|monsters|sfx]
      [--ids 1,12] [--jobs 4] [--scale 2.0]
"""
import argparse
import hashlib
import json
import math
import os
import random
import shutil
import struct
import sys
import time
import wave
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

from PIL import Image  # noqa: E402

import heroes  # noqa: E402
import monsters  # noqa: E402
from artlib import face_from_portrait, resolve  # noqa: E402

HERO_CELL = 96
MINI_SIZE = 1024
MINI_UI = (256, 96)
ELEMENTS = ["steel", "fire", "ice", "lightning", "earth", "wind", "water", "dark", "light", "nature", "arcane", "void"]
SFX_RATE = 22050

DIR_MINI = os.path.join(ROOT, "assets", "characters", "miniatures")
DIR_MINI_UI = os.path.join(DIR_MINI, "ui")
DIR_HEROES = os.path.join(ROOT, "assets", "animations", "heroes")
DIR_ENEMIES = os.path.join(ROOT, "assets", "animations", "enemies")
DIR_STILLS = os.path.join(ROOT, "assets", "sprites", "enemies")
DIR_SFX = os.path.join(ROOT, "assets", "audio", "sfx")
DIR_BACKUP = os.path.join(ROOT, "backups", "visual_assets_prev")
MANIFEST = os.path.join(ROOT, "data", "visual_manifest.json")


def load_chars():
    with open(os.path.join(ROOT, "data", "characters.json"), encoding="utf-8") as fh:
        return json.load(fh)


def sha1_file(path):
    h = hashlib.sha1()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def backup_prev(path):
    """Guarda uma copia do asset original antes da primeira substituicao."""
    if not os.path.exists(path):
        return
    rel = os.path.relpath(path, ROOT)
    dst = os.path.join(DIR_BACKUP, rel)
    if os.path.exists(dst):
        return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(path, dst)


def save_png(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    backup_prev(path)
    tmp = path + ".tmp"
    img.save(tmp, format="PNG", optimize=True)
    os.replace(tmp, path)


def _char_art(nome, classe, perfil, cid):
    spec = heroes.CLASS_SPECS[classe]
    face = face_from_portrait(perfil)
    pal = heroes.make_palette(spec, perfil, cid)
    return spec, face, pal


def _hero_job(job):
    """Worker: gera miniatura ou folha de animacao de um personagem."""
    kind, cid, nome, classe, perfil, scale = job
    spec, face, pal = _char_art(nome, classe, perfil, cid)
    t0 = time.time()
    if kind == "mini":
        img = heroes.render_miniature(nome, spec, face, pal, seed=cid, size=MINI_SIZE)
        path = os.path.join(DIR_MINI, "char_%02d.png" % cid)
        save_png(img, path)
        for s in MINI_UI:
            up = os.path.join(DIR_MINI_UI, "char_%02d_%d.png" % (cid, s))
            save_png(img.resize((s, s), Image.LANCZOS), up)
        return (kind, cid, time.time() - t0)
    frames = []
    for row in heroes.HERO_ROWS:
        for f in range(6):
            frames.append(heroes.render_hero_frame(nome, spec, face, pal, row, f, seed=cid,
                                                   out_size=HERO_CELL, scale=scale))
    sheet = heroes.make_sheet(frames, 6, len(heroes.HERO_ROWS), HERO_CELL) if hasattr(heroes, "make_sheet") else None
    if sheet is None:
        from artlib import make_sheet
        sheet = make_sheet(frames, 6, len(heroes.HERO_ROWS), HERO_CELL)
    path = os.path.join(DIR_HEROES, "hero_%02d.png" % cid)
    save_png(sheet, path)
    return (kind, cid, time.time() - t0)


# ------------------------------------------------------------------ SFX procedural (Onda 1)
def synth_sfx(name, dur=0.42):
    """Gera um efeito sonoro deterministico e distinto por elemento."""
    rnd = random.Random("vfx_" + name)
    n = int(SFX_RATE * dur)
    params = {
        "steel": (1650.0, 2400.0, 0.55, 0.20, "ring"),
        "fire": (90.0, 220.0, 0.15, 0.85, "noise_fire"),
        "ice": (2500.0, 3900.0, 0.70, 0.25, "shimmer"),
        "lightning": (140.0, 1800.0, 0.35, 0.75, "zap"),
        "earth": (52.0, 96.0, 0.80, 0.45, "rumble"),
        "wind": (300.0, 900.0, 0.20, 0.90, "whoosh"),
        "water": (420.0, 640.0, 0.75, 0.40, "bubble"),
        "dark": (82.0, 150.0, 0.85, 0.35, "growl"),
        "light": (880.0, 1320.0, 0.85, 0.05, "chime"),
        "nature": (560.0, 990.0, 0.50, 0.35, "chirp"),
        "arcane": (260.0, 1450.0, 0.60, 0.20, "sweep"),
        "void": (48.0, 760.0, 0.60, 0.40, "downsweep"),
    }
    f0, f1, tonal, noisy, shape = params.get(name, (440.0, 660.0, 0.6, 0.3, "sweep"))
    out = []
    lp = 0.0
    phase = 0.0
    chirp_acc = 0.0
    for i in range(n):
        t = i / float(n)
        env = min(1.0, t / 0.04) * math.exp(-3.4 * t) * (1.0 - max(0.0, (t - 0.9) / 0.1))
        f = f0 + (f1 - f0) * t
        if shape == "ring":
            f = f0 * (1.0 + 0.06 * t)
            v = math.sin(math.tau * phase) + 0.5 * math.sin(math.tau * phase * 1.51) + 0.3 * math.sin(math.tau * phase * 2.27)
            phase += f / SFX_RATE
        elif shape == "shimmer":
            f = f0 + 500.0 * math.sin(math.tau * 9.0 * t)
            v = math.sin(math.tau * phase) + 0.4 * math.sin(math.tau * phase * 2.0)
            phase += f / SFX_RATE
        elif shape == "zap":
            gate = 1.0 if (int(t * 34) % 3) != 0 else 0.15
            v = (math.sin(math.tau * phase) * gate + rnd.uniform(-1, 1) * gate)
            phase += (f0 + (f1 - f0) * t) / SFX_RATE
        elif shape == "rumble":
            v = math.sin(math.tau * phase) + 0.5 * math.sin(math.tau * phase * 0.5)
            phase += (f0 + 10.0 * math.sin(math.tau * 7 * t)) / SFX_RATE
        elif shape == "bubble":
            v = math.sin(math.tau * phase) + 0.35 * math.sin(math.tau * phase * 2.6)
            phase += (f0 + 160.0 * math.sin(math.tau * 11.0 * t)) / SFX_RATE
        elif shape == "growl":
            v = math.sin(math.tau * phase) + 0.5 * math.sin(math.tau * phase * 0.5) + 0.3 * math.sin(math.tau * phase * 3)
            phase += (f0 + 18.0 * math.sin(math.tau * 13 * t)) / SFX_RATE
        elif shape == "chime":
            v = 0.6 * math.sin(math.tau * phase) + 0.35 * math.sin(math.tau * phase * 1.5) + 0.25 * math.sin(math.tau * phase * 2.0)
            phase += (f0 + (f1 - f0) * math.sin(math.pi * t)) / SFX_RATE
        elif shape == "chirp":
            chirp_acc += 1.0 if (t * 8) % 1.0 < 0.5 else 0.3
            v = math.sin(math.tau * phase)
            phase += (f0 + (f1 - f0) * (0.5 + 0.5 * math.sin(math.tau * 6 * t))) / SFX_RATE
        elif shape == "downsweep":
            v = math.sin(math.tau * phase) + 0.4 * math.sin(math.tau * phase * 0.5)
            phase += (f0 + (f1 - f0) * (1.0 - t) ** 1.6) / SFX_RATE
        else:  # sweep / whoosh / noise_fire
            v = math.sin(math.tau * phase)
            phase += f / SFX_RATE
        nz = rnd.uniform(-1.0, 1.0)
        lp += (nz - lp) * (0.10 + 0.55 * t if shape in ("noise_fire", "whoosh", "rumble") else 0.45)
        v = v * tonal + lp * noisy * 1.4
        if shape == "noise_fire" and rnd.random() < 0.012:
            v += rnd.uniform(-1, 1) * 1.6
        out.append(int(max(-1.0, min(1.0, v * env * 0.82)) * 32767))
    return out


def build_sfx():
    os.makedirs(DIR_SFX, exist_ok=True)
    res = []
    for el in ELEMENTS:
        path = os.path.join(DIR_SFX, "vfx_%s.wav" % el)
        backup_prev(path)
        tmp = path + ".tmp"
        with wave.open(tmp, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SFX_RATE)
            w.writeframes(struct.pack("<%dh" % (len(s := synth_sfx(el))), *s))
        os.replace(tmp, path)
        res.append(el)
    return res


# ------------------------------------------------------------------ monstros
def build_monsters():
    os.makedirs(DIR_ENEMIES, exist_ok=True)
    os.makedirs(DIR_STILLS, exist_ok=True)
    res = []
    for kind in monsters.ANIM_KINDS:
        t0 = time.time()
        sheet = monsters.render_monster_sheet(kind, scale=2.0)
        sp = os.path.join(DIR_ENEMIES, "%s.png" % kind)
        save_png(sheet, sp)
        still = monsters.render_monster_still(kind, size=1024)
        stp = os.path.join(DIR_STILLS, "%s.png" % kind)
        save_png(still, stp)
        res.append((kind, sheet.size, round(time.time() - t0, 1)))
    return res


# ------------------------------------------------------------------ manifesto
def make_manifest(chars, kinds_done=None):
    man = {"pipeline": "procedural PIL (tools/visual)", "generated_at": time.strftime("%Y-%m-%d %H:%M:%S"),
           "hero_cell": HERO_CELL, "hero_rows": heroes.HERO_ROWS,
           "miniature_size": MINI_SIZE, "miniature_ui": list(MINI_UI),
           "monster_rows": monsters.MONSTER_ROWS, "boss_rows": monsters.BOSS_ROWS,
           "anim_specs": {k: {"cell": v[0], "rows": v[1]} for k, v in monsters.ANIM_SPECS.items()},
           "elements": ELEMENTS, "chars": {}, "monsters": {}, "sfx": {}}
    for c in chars:
        cid = int(c["id"])
        mp = os.path.join(DIR_MINI, "char_%02d.png" % cid)
        hp = os.path.join(DIR_HEROES, "hero_%02d.png" % cid)
        if not os.path.exists(mp):
            continue
        e = {"nome": c["nome"], "classe": c["classe"], "mini": "res://assets/characters/miniatures/char_%02d.png" % cid,
             "mini_sha1": sha1_file(mp)[:16], "mini_bytes": os.path.getsize(mp),
             "ui": ["res://assets/characters/miniatures/ui/char_%02d_%d.png" % (cid, s) for s in MINI_UI]}
        if os.path.exists(hp):
            e["sheet"] = "res://assets/animations/heroes/hero_%02d.png" % cid
            e["sheet_sha1"] = sha1_file(hp)[:16]
        man["chars"][str(cid)] = e
    for kind in monsters.ANIM_KINDS:
        sp = os.path.join(DIR_ENEMIES, "%s.png" % kind)
        stp = os.path.join(DIR_STILLS, "%s.png" % kind)
        if not os.path.exists(sp):
            continue
        im = Image.open(sp)
        man["monsters"][kind] = {"sheet": "res://assets/animations/enemies/%s.png" % kind, "size": list(im.size),
                                 "cell": monsters.ANIM_SPECS[kind][0], "rows": monsters.ANIM_SPECS[kind][1],
                                 "sheet_sha1": sha1_file(sp)[:16], "still": "res://assets/sprites/enemies/%s.png" % kind,
                                 "still_sha1": sha1_file(stp)[:16] if os.path.exists(stp) else ""}
    for el in ELEMENTS:
        p = os.path.join(DIR_SFX, "vfx_%s.wav" % el)
        if os.path.exists(p):
            man["sfx"][el] = {"path": "res://assets/audio/sfx/vfx_%s.wav" % el, "bytes": os.path.getsize(p),
                              "sha1": sha1_file(p)[:16]}
    os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
    tmp = MANIFEST + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(man, fh, ensure_ascii=False, indent=1)
    os.replace(tmp, MANIFEST)
    return man


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="all", choices=["all", "miniatures", "heroes", "monsters", "sfx", "manifest"])
    ap.add_argument("--ids", default="")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--scale", type=float, default=2.0)
    args = ap.parse_args()
    chars = load_chars()
    if args.ids:
        want = {int(x) for x in args.ids.split(",") if x.strip()}
        chars_sel = [c for c in chars if int(c["id"]) in want]
    else:
        chars_sel = chars
    os.makedirs(DIR_MINI, exist_ok=True)
    os.makedirs(DIR_MINI_UI, exist_ok=True)
    os.makedirs(DIR_HEROES, exist_ok=True)
    t_all = time.time()
    jobs = []
    if args.only in ("all", "miniatures"):
        for c in chars_sel:
            jobs.append(("mini", int(c["id"]), c["nome"], c["classe"], resolve(c["perfil"]), args.scale))
    if args.only in ("all", "heroes"):
        for c in chars_sel:
            jobs.append(("sheet", int(c["id"]), c["nome"], c["classe"], resolve(c["perfil"]), args.scale))
    if jobs:
        done = 0
        with Pool(max(1, args.jobs)) as pool:
            for kind, cid, dt in pool.imap_unordered(_hero_job, jobs):
                done += 1
                print("[%3d/%3d] %-5s %02d  %.1fs" % (done, len(jobs), kind, cid, dt), flush=True)
    if args.only in ("all", "monsters"):
        for kind, size, dt in build_monsters():
            print("monstro %-18s %s  %.1fs" % (kind, size, dt), flush=True)
    if args.only in ("all", "sfx"):
        els = build_sfx()
        print("sfx:", len(els), "arquivos", flush=True)
    if args.only in ("all", "miniatures", "heroes", "monsters", "sfx", "manifest"):
        man = make_manifest(chars)
        # duplicatas de miniaturas
        seen = {}
        dup = []
        for cid, e in man["chars"].items():
            h = e.get("mini_sha1")
            if h in seen:
                dup.append((seen[h], cid))
            seen[h] = cid
        print("manifesto: %d miniaturas, %d folhas de heroi, %d monstros, %d sfx; duplicatas=%s" % (
            len(man["chars"]), sum(1 for e in man["chars"].values() if "sheet" in e), len(man["monsters"]),
            len(man["sfx"]), dup or "nenhuma"), flush=True)
    print("tempo total %.1fs" % (time.time() - t_all), flush=True)


if __name__ == "__main__":
    main()
