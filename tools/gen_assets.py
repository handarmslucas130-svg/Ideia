#!/usr/bin/env python3
"""Gera os recursos derivados do jogo a partir dos 50 personagens e das 400 habilidades.
- data/characters.json (junção dos 50 personagens com as classes/habilidades)
- assets/icons/skills/{classe}_{slot}.png (400 ícones recortados das sprite sheets 4x2)
- assets/tiles/tileset.png, sprites de inimigos, objetos e ícones de itens
- assets/audio/*.wav (trilhas e efeitos sonoros gerados por síntese simples)
"""
import json
import math
import os
import random
import struct
import wave

from PIL import Image, ImageDraw, ImageFilter

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(BASE)


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# --------------------------------------------------------------------------
# 1. data/characters.json
# --------------------------------------------------------------------------
def build_characters():
    habs = json.load(open("data/habilidades.json", encoding="utf-8"))
    char_files = [f for f in os.listdir("assets/characters") if f.endswith(".jpg")]
    matched = {}
    for f in char_files:
        stem = f[:-4]
        if " - " not in stem:
            continue
        nome, classe = stem.split(" - ", 1)
        matched[classe.strip()] = (nome.strip(), f)
    chars = []
    for c in habs:
        classe = c["classe"]
        if classe not in matched:
            raise SystemExit(f"Classe sem personagem correspondente: {classe}")
        nome, fname = matched[classe]
        sheet = os.path.basename(c["sprite_sheet"])
        chars.append({
            "id": c["id"],
            "nome": nome,
            "classe": classe,
            "categoria": c["categoria"],
            "imagem": f"res://assets/characters/{fname}",
            "perfil": f"res://assets/characters/profiles/{fname}",
            "sprite_sheet": f"res://assets/sprite_sheets_pixel/{sheet}",
            "habilidades": c["habilidades"],
        })
    missing = set(matched) - {c["classe"] for c in habs}
    if missing:
        print("Aviso: classes de personagem sem habilidades:", missing)
    if len(chars) != 50:
        raise SystemExit(f"Esperado 50 personagens, obtido {len(chars)}")
    json.dump(chars, open("data/characters.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("data/characters.json:", len(chars), "personagens,", sum(len(c["habilidades"]) for c in chars), "habilidades")
    return chars


# --------------------------------------------------------------------------
# 2. Ícones de habilidade (recorte 4x2 das sprite sheets)
# --------------------------------------------------------------------------
def build_skill_icons(chars):
    out = "assets/icons/skills"
    os.makedirs(out, exist_ok=True)
    count = 0
    for c in chars:
        path = c["sprite_sheet"].replace("res://", "")
        im = Image.open(path).convert("RGBA")
        w, h = im.size
        cw, ch = w // 4, h // 2
        for i in range(8):
            col, row = i % 4, i // 4
            icon = im.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
            icon = icon.resize((128, 128), Image.LANCZOS)
            icon.save(f"{out}/{c['id']:02d}_{i + 1}.png")
            count += 1
    print("skill icons:", count)


# --------------------------------------------------------------------------
# 3. Tileset 64x64 (4 colunas x 2 linhas = 8 tiles)
# --------------------------------------------------------------------------
def noise_texture(size, base, dots, rng, dot_size=(2, 5), n=90):
    im = Image.new("RGBA", (size, size), hexc(base))
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x = rng.randrange(size)
        y = rng.randrange(size)
        s = rng.randrange(dot_size[0], dot_size[1] + 1)
        d.rectangle([x, y, x + s - 1, y + s - 1], fill=hexc(rng.choice(dots)))
    return im


def build_tiles():
    os.makedirs("assets/tiles", exist_ok=True)
    rng = random.Random(42)
    T = 64
    tiles = []
    # 0 grama
    tiles.append(noise_texture(T, "#3f6b35", ["#4d7d3f", "#355c2c", "#58893f"], rng))
    # 1 grama com flores
    g = noise_texture(T, "#44713a", ["#4d7d3f", "#355c2c"], rng)
    d = ImageDraw.Draw(g)
    for _ in range(6):
        x, y = rng.randrange(6, T - 6), rng.randrange(6, T - 6)
        d.rectangle([x, y, x + 2, y + 2], fill=hexc("#e8d36a"))
        d.rectangle([x + 3, y + 1, x + 4, y + 2], fill=hexc("#c9754a"))
    tiles.append(g)
    # 2 terra
    tiles.append(noise_texture(T, "#6b5236", ["#7a5e3f", "#5a4429", "#876b46"], rng))
    # 3 água
    w = Image.new("RGBA", (T, T), hexc("#2f5f88"))
    d = ImageDraw.Draw(w)
    for y in range(0, T, 8):
        for x in range(-8, T, 16):
            off = (y // 8 % 2) * 8
            d.line([(x + off, y + 4), (x + off + 8, y + 4)], fill=hexc("#3f7aa8"), width=2)
            d.line([(x + off + 4, y), (x + off + 12, y)], fill=hexc("#27506f"), width=1)
    tiles.append(w)
    # 4 pedra / calçada
    s = Image.new("RGBA", (T, T), hexc("#6e6a66"))
    d = ImageDraw.Draw(s)
    for gy in range(0, T, 16):
        for gx in range(0, T, 16):
            off = 8 if (gy // 16) % 2 else 0
            d.rectangle([gx + off, gy, gx + off + 14, gy + 14], outline=hexc("#4d4a47"), fill=hexc(rng.choice(["#7a7671", "#6a6662", "#847f79"])))
    tiles.append(s)
    # 5 muralha de pedra
    m = Image.new("RGBA", (T, T), hexc("#4a4642"))
    d = ImageDraw.Draw(m)
    for gy in range(0, T, 16):
        for gx in range(0, T, 24):
            off = 12 if (gy // 16) % 2 else 0
            d.rectangle([gx + off, gy, gx + off + 22, gy + 14], fill=hexc(rng.choice(["#5b5651", "#625c56", "#54504b"])), outline=hexc("#37342f"))
    tiles.append(m)
    # 6 areia
    tiles.append(noise_texture(T, "#b8a06b", ["#c7b07c", "#a48d59", "#d1bd8c"], rng))
    # 7 grama escura (bosque)
    tiles.append(noise_texture(T, "#2c4b27", ["#345c2f", "#223e1e", "#3e6b35"], rng))
    atlas = Image.new("RGBA", (T * 4, T * 2), (0, 0, 0, 0))
    for i, t in enumerate(tiles):
        atlas.paste(t, ((i % 4) * T, (i // 4) * T))
    atlas.save("assets/tiles/tileset.png")
    print("tileset.png ok")


# --------------------------------------------------------------------------
# 4. Sprites de inimigos, objetos e itens
# --------------------------------------------------------------------------
def build_sprites():
    os.makedirs("assets/sprites/enemies", exist_ok=True)
    os.makedirs("assets/sprites/objects", exist_ok=True)
    os.makedirs("assets/icons/items", exist_ok=True)

    def save(im, path):
        im.save(path)

    # --- slime 48x48 ---
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([4, 18, 44, 44], fill=hexc("#4fae4f"), outline=hexc("#2e6e2e"), width=2)
    d.ellipse([12, 26, 20, 34], fill=hexc("#ffffff")); d.ellipse([28, 26, 36, 34], fill=hexc("#ffffff"))
    d.ellipse([15, 29, 18, 32], fill=hexc("#1a1a1a")); d.ellipse([31, 29, 34, 32], fill=hexc("#1a1a1a"))
    d.arc([16, 34, 32, 42], 20, 160, fill=hexc("#123512"), width=2)
    d.ellipse([10, 22, 18, 26], fill=hexc("#8fe08f"))
    save(im, "assets/sprites/enemies/slime.png")

    # --- lobo 56x48 ---
    im = Image.new("RGBA", (56, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([8, 18, 48, 42], fill=hexc("#7a7a82"), outline=hexc("#3d3d44"), width=2)  # corpo
    d.polygon([(6, 20), (16, 8), (20, 22)], fill=hexc("#7a7a82"), outline=hexc("#3d3d44"))  # orelha
    d.polygon([(40, 20), (48, 8), (50, 22)], fill=hexc("#7a7a82"), outline=hexc("#3d3d44"))
    d.ellipse([18, 18, 42, 34], fill=hexc("#90909a"))  # cabeça
    d.ellipse([24, 23, 29, 28], fill=hexc("#f2c94c")); d.ellipse([34, 23, 39, 28], fill=hexc("#f2c94c"))
    d.ellipse([26, 25, 28, 27], fill=hexc("#111111")); d.ellipse([36, 25, 38, 27], fill=hexc("#111111"))
    d.ellipse([30, 30, 36, 35], fill=hexc("#222222"))
    d.rectangle([8, 38, 14, 46], fill=hexc("#5b5b62")); d.rectangle([42, 38, 48, 46], fill=hexc("#5b5b62"))
    save(im, "assets/sprites/enemies/wolf.png")

    # --- esqueleto 48x56 ---
    im = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([12, 2, 36, 24], fill=hexc("#e8e4d8"), outline=hexc("#8d897d"), width=2)
    d.rectangle([18, 10, 23, 15], fill=hexc("#1a1a1a")); d.rectangle([27, 10, 32, 15], fill=hexc("#1a1a1a"))
    d.rectangle([20, 18, 30, 20], fill=hexc("#1a1a1a"))
    d.rectangle([18, 25, 30, 40], fill=hexc("#d8d4c8"), outline=hexc("#8d897d"))
    for yy in range(28, 39, 4):
        d.line([20, yy, 28, yy], fill=hexc("#8d897d"), width=1)
    d.rectangle([8, 26, 16, 36], fill=hexc("#d8d4c8"), outline=hexc("#8d897d"))
    d.rectangle([32, 26, 40, 36], fill=hexc("#d8d4c8"), outline=hexc("#8d897d"))
    d.rectangle([20, 41, 23, 53], fill=hexc("#d8d4c8")); d.rectangle([26, 41, 29, 53], fill=hexc("#d8d4c8"))
    save(im, "assets/sprites/enemies/skeleton.png")

    # --- chefe cavaleiro das sombras 90x90 ---
    im = Image.new("RGBA", (90, 90), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([18, 40, 72, 86], fill=hexc("#3b2a52"), outline=hexc("#1c1229"), width=3)  # manto
    d.ellipse([26, 14, 64, 50], fill=hexc("#2e2440"), outline=hexc("#120d1c"), width=3)  # capacete
    d.polygon([(32, 14), (36, 2), (42, 14)], fill=hexc("#2e2440")); d.polygon([(48, 14), (54, 2), (58, 14)], fill=hexc("#2e2440"))
    d.rectangle([38, 28, 46, 34], fill=hexc("#d94a4a")); d.rectangle([50, 28, 58, 34], fill=hexc("#d94a4a"))
    d.rectangle([44, 38, 52, 44], fill=hexc("#120d1c"))
    d.line([70, 60, 86, 36], fill=hexc("#9b7bd4"), width=4)  # espada
    d.line([68, 62, 74, 68], fill=hexc("#6b4e9c"), width=5)
    save(im, "assets/sprites/enemies/boss.png")

    # --- objetos ---
    # árvore 64x80
    im = Image.new("RGBA", (64, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([28, 50, 36, 78], fill=hexc("#5a3d24"), outline=hexc("#3b2715"))
    d.ellipse([4, 6, 60, 58], fill=hexc("#2f6b34"), outline=hexc("#1e4422"), width=2)
    d.ellipse([10, 10, 40, 40], fill=hexc("#3f8544"))
    d.ellipse([26, 18, 56, 48], fill=hexc("#357a3b"))
    save(im, "assets/sprites/objects/tree.png")
    # rocha 56x48
    im = Image.new("RGBA", (56, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 42), (12, 16), (30, 8), (48, 20), (52, 42)], fill=hexc("#7c7770"), outline=hexc("#44403b"))
    d.polygon([(14, 34), (18, 20), (30, 14), (34, 26), (26, 34)], fill=hexc("#928c84"))
    save(im, "assets/sprites/objects/rock.png")
    # baú 48x40
    im = Image.new("RGBA", (48, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 14, 44, 36], fill=hexc("#8a5a2b"), outline=hexc("#4a2c12"), width=2)
    d.pieslice([4, 4, 44, 26], 180, 360, fill=hexc("#a06a34"), outline=hexc("#4a2c12"))
    d.rectangle([20, 18, 28, 26], fill=hexc("#e6c34d"), outline=hexc("#8a6b1d"))
    save(im, "assets/sprites/objects/chest.png")
    # santuário 64x84
    im = Image.new("RGBA", (64, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 70, 54, 82], fill=hexc("#77726a"), outline=hexc("#3c3934"))
    d.rectangle([18, 26, 46, 72], fill=hexc("#d8d2c2"), outline=hexc("#5b564a"), width=2)  # obelisco
    d.polygon([(18, 26), (32, 4), (46, 26)], fill=hexc("#c9c2b0"), outline=hexc("#5b564a"))
    d.ellipse([26, 36, 38, 48], fill=hexc("#67c7e8"))  # cristal brilhante
    d.ellipse([29, 39, 35, 45], fill=hexc("#d6f3ff"))
    save(im, "assets/sprites/objects/shrine.png")
    # castelo 160x140
    im = Image.new("RGBA", (160, 140), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([24, 50, 136, 136], fill=hexc("#5b5651"), outline=hexc("#2e2b28"), width=3)
    for x in range(24, 137, 28):
        d.rectangle([x, 34, x + 14, 50], fill=hexc("#5b5651"), outline=hexc("#2e2b28"))
    d.rectangle([66, 86, 94, 136], fill=hexc("#2e2018"), outline=hexc("#1a120d"), width=2)  # portão
    d.rectangle([58, 44, 76, 64], fill=hexc("#3b2a52")); d.rectangle([84, 44, 102, 64], fill=hexc("#3b2a52"))
    d.polygon([(18, 50), (18, 26), (32, 38)], fill=hexc("#3b2a52"))
    d.polygon([(142, 50), (142, 26), (128, 38)], fill=hexc("#3b2a52"))
    save(im, "assets/sprites/objects/castle.png")
    # NPC ancião 44x56
    im = Image.new("RGBA", (44, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([10, 6, 34, 30], fill=hexc("#e8c9a5"), outline=hexc("#7a5c3c"))
    d.polygon([(10, 20), (34, 20), (30, 50), (14, 50)], fill=hexc("#7c6ba8"), outline=hexc("#3f355e"))  # manto
    d.polygon([(8, 10), (22, 0), (36, 10), (36, 16), (8, 16)], fill=hexc("#c8c3b8"))  # chapéu
    d.ellipse([19, 34, 25, 46], fill=hexc("#cfc8b8"))  # barba
    d.rectangle([16, 16, 19, 19], fill=hexc("#1a1a1a")); d.rectangle([25, 16, 28, 19], fill=hexc("#1a1a1a"))
    save(im, "assets/sprites/objects/npc_elder.png")
    # NPC mercador 44x56
    im = Image.new("RGBA", (44, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([10, 6, 34, 30], fill=hexc("#d9a877"), outline=hexc("#7a5c3c"))
    d.polygon([(10, 24), (34, 24), (32, 52), (12, 52)], fill=hexc("#9c6b3a"), outline=hexc("#4d3218"))
    d.ellipse([4, 24, 18, 42], fill=hexc("#b8804a"))  # saco
    d.rectangle([16, 16, 19, 19], fill=hexc("#1a1a1a")); d.rectangle([25, 16, 28, 19], fill=hexc("#1a1a1a"))
    save(im, "assets/sprites/objects/npc_merchant.png")

    # --- itens 32x32 ---
    # poção vermelha
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([12, 4, 20, 10], fill=hexc("#8a6b3d"))
    d.ellipse([7, 10, 25, 28], fill=hexc("#d94a4a"), outline=hexc("#5c1f1f"), width=2)
    d.ellipse([11, 14, 16, 19], fill=hexc("#ff9a9a"))
    save(im, "assets/icons/items/potion.png")
    # moeda
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([4, 4, 28, 28], fill=hexc("#e6c34d"), outline=hexc("#8a6b1d"), width=2)
    d.ellipse([9, 9, 23, 23], outline=hexc("#b8902a"), width=2)
    d.rectangle([14, 10, 18, 22], fill=hexc("#b8902a"))
    save(im, "assets/icons/items/coin.png")
    # espada de ataque (ícone)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line([6, 26, 24, 8], fill=hexc("#cfd6dd"), width=4)
    d.line([24, 8, 27, 5], fill=hexc("#f2f6fa"), width=3)
    d.line([4, 22, 10, 28], fill=hexc("#8a6b3d"), width=3)
    d.line([9, 20, 12, 23], fill=hexc("#e6c34d"), width=3)
    save(im, "assets/icons/items/sword.png")
    # escudo (ícone)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 5), (28, 5), (26, 18), (16, 29), (6, 18)], fill=hexc("#4b6e9c"), outline=hexc("#1f3550"))
    d.line([16, 6, 16, 27], fill=hexc("#e6c34d"), width=2)
    save(im, "assets/icons/items/shield.png")
    # cristal (item de descoberta)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(16, 2), (27, 14), (16, 30), (5, 14)], fill=hexc("#67c7e8"), outline=hexc("#1f5a75"))
    d.polygon([(16, 2), (21, 14), (16, 30), (11, 14)], fill=hexc("#b6ecfa"))
    save(im, "assets/icons/items/crystal.png")
    print("sprites e itens ok")


# --------------------------------------------------------------------------
# 5. Áudio WAV (síntese simples)
# --------------------------------------------------------------------------
RATE = 22050


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32000)) for s in samples))


def tone(freq, dur, vol=0.4, wave_type="sine"):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, i / 200.0) * max(0.0, 1.0 - i / n) ** 0.6
        if wave_type == "sine":
            s = math.sin(2 * math.pi * freq * t)
        elif wave_type == "square":
            s = 1.0 if math.sin(2 * math.pi * freq * t) > 0 else -1.0
        elif wave_type == "triangle":
            s = 2 * abs(2 * ((freq * t) % 1) - 1) - 1
        else:
            s = math.sin(2 * math.pi * freq * t)
        out.append(s * vol * env)
    return out


def mix(tracks, total_dur):
    n = int(RATE * total_dur)
    out = [0.0] * n
    for start, samples in tracks:
        s = int(start * RATE)
        for i, v in enumerate(samples):
            if s + i < n:
                out[s + i] += v
    return out


def build_audio():
    # SFX
    write_wav("assets/audio/sfx/ui.wav", tone(880, 0.08, 0.35, "triangle"))
    write_wav("assets/audio/sfx/hit.wav", mix([(0, tone(220, 0.12, 0.5, "square")), (0.02, tone(140, 0.12, 0.35, "square"))], 0.16))
    write_wav("assets/audio/sfx/hurt.wav", mix([(0, tone(160, 0.2, 0.45, "square")), (0.05, tone(110, 0.2, 0.35, "triangle"))], 0.28))
    write_wav("assets/audio/sfx/coin.wav", mix([(0, tone(1200, 0.1, 0.3, "sine")), (0.08, tone(1600, 0.12, 0.3, "sine"))], 0.22))
    write_wav("assets/audio/sfx/skill.wav", mix([(0, tone(440, 0.15, 0.3, "triangle")), (0.08, tone(660, 0.15, 0.3, "triangle")), (0.16, tone(880, 0.2, 0.3, "triangle"))], 0.36))
    write_wav("assets/audio/sfx/step.wav", tone(90, 0.05, 0.18, "triangle"))
    write_wav("assets/audio/sfx/levelup.wav", mix([(i * 0.09, tone(f, 0.14, 0.35, "triangle")) for i, f in enumerate([523, 659, 784, 1047])], 0.5))
    write_wav("assets/audio/sfx/victory.wav", mix([(i * 0.13, tone(f, 0.2, 0.35, "triangle")) for i, f in enumerate([523, 659, 784, 1047, 1319])], 0.8))
    write_wav("assets/audio/sfx/gameover.wav", mix([(i * 0.16, tone(f, 0.24, 0.35, "triangle")) for i, f in enumerate([392, 330, 262, 196])], 0.9))

    # Música: arranjos simples em loop (escala menor / maior)
    def melody_track(notes, step_dur, vol=0.22, wave_type="triangle"):
        tracks = []
        t = 0.0
        for f in notes:
            if f > 0:
                tracks.append((t, tone(f, step_dur * 0.95, vol, wave_type)))
            t += step_dur
        return tracks, t

    # menu: ~8s
    notes = [392, 0, 440, 494, 523, 0, 494, 440, 392, 0, 330, 392, 440, 0, 392, 0,
             294, 0, 330, 392, 440, 0, 392, 330, 294, 0, 330, 294, 262, 0, 294, 0]
    tr, dur = melody_track(notes, 0.25, 0.2)
    bass, _ = melody_track([98, 98, 0, 98, 73, 73, 0, 73] * 4, 0.5, 0.12, "sine")
    write_wav("assets/audio/music/menu.wav", mix(tr + bass, dur))

    # campo: ~10s
    notes = [262, 330, 392, 0, 440, 392, 330, 0, 294, 349, 440, 0, 523, 440, 349, 0,
             262, 330, 392, 0, 440, 523, 587, 0, 523, 440, 392, 330, 294, 262, 0, 0]
    tr, dur = melody_track(notes, 0.25, 0.18)
    bass, _ = melody_track([131, 0, 131, 0, 98, 0, 98, 0, 110, 0, 110, 0, 147, 0, 147, 0] * 2, 0.5, 0.1, "sine")
    write_wav("assets/audio/music/field.wav", mix(tr + bass, dur))

    # chefe: ~8s, mais rápido e tenso
    notes = [220, 220, 262, 220, 196, 220, 262, 294, 220, 220, 262, 220, 196, 220, 294, 262,
             220, 220, 262, 220, 196, 220, 262, 294, 330, 294, 262, 220, 196, 174, 196, 220]
    tr, dur = melody_track(notes, 0.18, 0.2, "square")
    bass, _ = melody_track([73, 73, 73, 73, 87, 87, 87, 87, 65, 65, 65, 65, 73, 73, 82, 82] * 2, 0.36, 0.13, "triangle")
    write_wav("assets/audio/music/boss.wav", mix(tr + bass, dur))
    print("audio ok")


if __name__ == "__main__":
    chars = build_characters()
    build_skill_icons(chars)
    build_tiles()
    build_sprites()
    build_audio()
    print("Concluído.")
