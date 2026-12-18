#!/usr/bin/env python3
"""Gera os recursos de animação e de parallax a partir dos sprites existentes.

Saídas (determinísticas, podem ser regeradas a qualquer momento):
- assets/animations/heroes/hero_XX.png
    Folha 6 colunas × 4 linhas (célula 64×64) por personagem, a partir do
    retrato em assets/characters/profiles/. Linhas: idle, walk, attack, death.
- assets/animations/enemies/{slime,wolf,skeleton,boss}.png
    Mesma grade 6×4 a partir dos sprites em assets/sprites/enemies/.
    Célula 96×96 (160×160 para o chefe).
- assets/parallax/{far_haze,mid_shade,near_mist}.png
    Camadas tileáveis 1024×1024 com alfa para o parallax do cenário.

Uso: python3 tools/gen_animations.py
"""
import glob
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(BASE)

FRAMES = 6
ROWS = ["idle", "walk", "attack", "death"]
NUM_ROWS = len(ROWS)

# célula e tamanho do sprite desenhado em cada célula
HERO_CELL = 64
HERO_DRAW = 56
ENEMY_SPECS = {
    "slime": (96, 48, 48),
    "wolf": (96, 56, 48),
    "skeleton": (96, 48, 56),
    "boss": (160, 90, 90),
}
BOSS_SCALE = 1.6


# --------------------------------------------------------------------------
# utilidades de composição
# --------------------------------------------------------------------------
def _transform(base: Image.Image, size, scale_x=1.0, scale_y=1.0, rot=0.0,
               dx=0.0, dy=0.0, alpha=1.0, bottom_anchor=False) -> Image.Image:
    """Aplica escala/rotação/deslocamento/alfa a `base` e centraliza em `size`."""
    w = max(1, int(round(base.width * scale_x)))
    h = max(1, int(round(base.height * scale_y)))
    im = base.resize((w, h), Image.BILINEAR)
    if abs(rot) > 0.01:
        im = im.rotate(rot, resample=Image.BICUBIC, expand=True)
        # mantém o conteúdo rotacionado dentro do tamanho nominal
        im.thumbnail((max(1, int(round(base.width * max(scale_x, 0.55)))),
                      max(1, int(round(base.height * max(scale_y, 0.55))))), Image.BILINEAR)
    if alpha < 0.999:
        a = im.getchannel("A").point(lambda v: int(v * alpha))
        im.putalpha(a)
    cell = Image.new("RGBA", size, (0, 0, 0, 0))
    cx = size[0] * 0.5 + dx
    if bottom_anchor:
        cy = size[1] * 0.5 + (base.height * 0.5 - h * 0.5) + dy
    else:
        cy = size[1] * 0.5 + dy
    cell.alpha_composite(im, (int(round(cx - im.width * 0.5)), int(round(cy - im.height * 0.5))))
    return cell


def _draw_slash(cell: Image.Image, strength: float, reach: int = 26) -> None:
    """Arco de golpe (usado nos quadros de ataque do herói)."""
    if strength <= 0.0:
        return
    overlay = Image.new("RGBA", cell.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    cx, cy = cell.size[0] * 0.5 + 4, cell.size[1] * 0.5 - 2
    r = reach
    a = int(210 * strength)
    d.arc((cx - r, cy - r, cx + r, cy + r), start=-70, end=45,
          fill=(255, 235, 160, a), width=4)
    r2 = r - 5
    d.arc((cx - r2, cy - r2, cx + r2, cy + r2), start=-55, end=30,
          fill=(255, 250, 220, int(a * 0.6)), width=2)
    cell.alpha_composite(overlay.filter(ImageFilter.GaussianBlur(0.4)))


def _draw_burst(cell: Image.Image, strength: float, cx: int, cy: int, radius: int = 12) -> None:
    """Estrela de impacto (usada nos quadros de ataque dos inimigos)."""
    if strength <= 0.0:
        return
    overlay = Image.new("RGBA", cell.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    a = int(200 * strength)
    for i in range(8):
        ang = i * math.pi / 4.0 + 0.35
        r0 = radius * 0.35
        r1 = radius * (1.0 if i % 2 == 0 else 0.7)
        d.line((cx + math.cos(ang) * r0, cy + math.sin(ang) * r0,
                cx + math.cos(ang) * r1, cy + math.sin(ang) * r1),
               fill=(255, 240, 190, a), width=2)
    d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=(255, 255, 235, a))
    cell.alpha_composite(overlay)


# --------------------------------------------------------------------------
# heróis
# --------------------------------------------------------------------------
def hero_frames(base: Image.Image, cell: int) -> Image.Image:
    sheet = Image.new("RGBA", (cell * FRAMES, cell * NUM_ROWS), (0, 0, 0, 0))
    size = (cell, cell)

    # idle: respiração suave (sobe/desce e escala levemente)
    idle_y = [0.0, -1.0, -2.0, -2.0, -1.0, 0.0]
    idle_s = [1.0, 1.012, 1.022, 1.022, 1.012, 1.0]
    for i in range(FRAMES):
        sheet.paste(_transform(base, size, idle_s[i], idle_s[i], 0.0, 0.0, idle_y[i]), (i * cell, 0))

    # walk: balanço lateral + quique
    walk_y = [0.0, -3.0, -4.0, -2.0, 0.0, -2.0]
    walk_rot = [-4.0, -2.0, 2.0, 4.0, 2.0, -2.0]
    for i in range(FRAMES):
        sheet.paste(_transform(base, size, 1.0, 1.0, walk_rot[i], 0.0, walk_y[i]), (i * cell, cell))

    # attack: prepara, golpeia com arco, recupera
    atk = [
        (0.96, 1.04, -8.0, -3.0, 0.0, 0.0),
        (1.08, 1.00, 10.0, 4.0, -2.0, 1.0),
        (1.04, 1.00, 6.0, 5.0, 1.0, 0.55),
        (1.00, 1.00, 2.0, 2.0, 0.0, 0.0),
        (1.00, 1.00, 0.0, 0.0, 0.0, 0.0),
        (1.00, 1.00, 0.0, 0.0, 0.0, 0.0),
    ]
    for i, (sx, sy, rot, dx, dy, sl) in enumerate(atk):
        fr = _transform(base, size, sx, sy, rot, dx, dy)
        _draw_slash(fr, sl)
        sheet.paste(fr, (i * cell, 2 * cell))

    # death: tomba, encolhe e desaparece
    dead_rot = [10.0, 25.0, 45.0, 65.0, 80.0, 88.0]
    dead_y = [1.0, 3.0, 5.0, 7.0, 9.0, 11.0]
    dead_a = [1.0, 0.95, 0.85, 0.70, 0.50, 0.22]
    for i in range(FRAMES):
        fr = _transform(base, size, 1.0, 1.0, dead_rot[i], 0.0, dead_y[i], dead_a[i])
        sheet.paste(fr, (i * cell, 3 * cell))
    return sheet


def build_heroes() -> int:
    out = "assets/animations/heroes"
    os.makedirs(out, exist_ok=True)
    # limpa folhas antigas para não deixar arquivos órfãos
    for old in glob.glob(os.path.join(out, "hero_*.png")):
        os.remove(old)
    profiles = sorted(
        p for p in glob.glob("assets/characters/profiles/*.jpg")
        if not p.endswith(".import")
    )
    assert len(profiles) == 50, f"esperado 50 perfis, obtido {len(profiles)}"
    for idx, path in enumerate(profiles, start=1):
        src = Image.open(path).convert("RGB")
        base = src.resize((HERO_DRAW, HERO_DRAW), Image.LANCZOS).convert("RGBA")
        sheet = hero_frames(base, HERO_CELL)
        sheet.save(os.path.join(out, f"hero_{idx:02d}.png"), optimize=True)
    print(f"animações de heróis: {len(profiles)} folhas {HERO_CELL * FRAMES}x{HERO_CELL * len(ROWS)} em {out}")
    return len(profiles)


# --------------------------------------------------------------------------
# inimigos
# --------------------------------------------------------------------------
def enemy_frames(base: Image.Image, cell: int) -> Image.Image:
    sheet = Image.new("RGBA", (cell * FRAMES, cell * NUM_ROWS), (0, 0, 0, 0))
    size = (cell, cell)

    # idle: respiração
    idle_y = [0.0, -1.0, -2.0, -2.0, -1.0, 0.0]
    for i in range(FRAMES):
        sy = 1.0 + (0.03 if i in (2, 3) else 0.0)
        sheet.paste(_transform(base, size, 1.0, sy, 0.0, 0.0, idle_y[i], alpha=1.0, bottom_anchor=True), (i * cell, 0))

    # walk: pulinho com squash & stretch
    walk_y = [0.0, -3.0, -5.0, -3.0, 0.0, -2.0]
    sq = [(1.06, 0.94), (1.0, 1.02), (0.94, 1.06), (1.0, 1.02), (1.06, 0.94), (1.0, 1.04)]
    for i in range(FRAMES):
        sx, sy = sq[i]
        sheet.paste(_transform(base, size, sx, sy, 0.0, 0.0, walk_y[i], bottom_anchor=True), (i * cell, cell))

    # attack: recua, avança e bate
    atk = [
        (0.96, 1.04, -2.0, 0.0, 0.0),
        (1.06, 0.98, -1.0, 2.0, 1.0),
        (1.12, 0.94, 3.0, 6.0, 0.0),
        (1.06, 0.98, 2.0, 8.0, 0.45),
        (1.00, 1.00, 0.0, 5.0, 0.0),
        (1.00, 1.00, 0.0, 2.0, 0.0),
    ]
    for i, (sx, sy, dx, dy, burst) in enumerate(atk):
        fr = _transform(base, size, sx, sy, 0.0, dx, dy, bottom_anchor=True)
        if burst > 0.0:
            _draw_burst(fr, burst, int(cell * 0.5 + dx + base.width * 0.55), int(cell * 0.5 + dy), radius=13)
        sheet.paste(fr, (i * cell, 2 * cell))

    # death: achata no chão e some
    dead = [
        (1.06, 0.86, 0.0, 1.0),
        (1.16, 0.66, 0.0, 0.92),
        (1.26, 0.46, 1.0, 0.80),
        (1.32, 0.30, 2.0, 0.62),
        (1.34, 0.18, 2.0, 0.40),
        (1.34, 0.08, 3.0, 0.16),
    ]
    for i, (sx, sy, dx, alpha) in enumerate(dead):
        fr = _transform(base, size, sx, sy, 0.0, dx, 3.0, alpha, bottom_anchor=True)
        sheet.paste(fr, (i * cell, 3 * cell))
    return sheet


def build_enemies() -> int:
    out = "assets/animations/enemies"
    os.makedirs(out, exist_ok=True)
    for kind, (cell, sw, sh) in ENEMY_SPECS.items():
        src = Image.open(f"assets/sprites/enemies/{kind}.png").convert("RGBA")
        scale = BOSS_SCALE if kind == "boss" else 1.0
        w, h = max(1, int(round(sw * scale))), max(1, int(round(sh * scale)))
        base = src.resize((w, h), Image.NEAREST if scale == 1.0 else Image.LANCZOS)
        sheet = enemy_frames(base, cell)
        sheet.save(os.path.join(out, f"{kind}.png"), optimize=True)
        print(f"animação de inimigo: {kind} folha {sheet.width}x{sheet.height} célula {cell}")
    return len(ENEMY_SPECS)


# --------------------------------------------------------------------------
# parallax (texturas tileáveis 1024×1024 com alfa)
# --------------------------------------------------------------------------
TEX = 1024


def _tileable_blobs(seed: int, blobs, blur: float) -> Image.Image:
    """blobs: lista de (cx, cy, rx, ry, (r,g,b), alpha). Repete nas bordas."""
    rnd = random.Random(seed)
    layer = Image.new("RGBA", (TEX, TEX), (0, 0, 0, 0))
    for (cx, cy, rx, ry, color, alpha) in blobs:
        mask = Image.new("L", (TEX, TEX), 0)
        d = ImageDraw.Draw(mask)
        for ox in (-TEX, 0, TEX):
            for oy in (-TEX, 0, TEX):
                x, y = cx + ox, cy + oy
                if x + rx * 2 < 0 or x - rx * 2 > TEX or y + ry * 2 < 0 or y - ry * 2 > TEX:
                    continue
                d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=int(alpha * 255))
        mask = mask.filter(ImageFilter.GaussianBlur(blur))
        tint = Image.new("RGBA", (TEX, TEX), (color[0], color[1], color[2], 255))
        tint.putalpha(mask)
        layer = Image.alpha_composite(layer, tint)
    return layer.filter(ImageFilter.GaussianBlur(max(1.0, blur * 0.35)))


def build_parallax() -> int:
    out = "assets/parallax"
    os.makedirs(out, exist_ok=True)

    # --- camada distante: névoa fria azul-petróleo (move bem devagar)
    rnd = random.Random(4401)
    blobs = []
    for i in range(15):
        r = rnd.randint(190, 330)
        blobs.append((rnd.randint(0, TEX), rnd.randint(0, TEX), r, int(r * rnd.uniform(0.55, 0.9)),
                      (52, 86, 132) if i % 3 else (88, 128, 160),
                      rnd.uniform(0.07, 0.14)))
    far = _tileable_blobs(4401, blobs, 38.0)
    # véu de luz suave
    veil = _tileable_blobs(4402, [(rnd.randint(0, TEX), rnd.randint(0, TEX), rnd.randint(220, 340), rnd.randint(140, 220),
                                   (210, 226, 240), rnd.uniform(0.03, 0.06)) for _ in range(6)], 46.0)
    far = Image.alpha_composite(far, veil)
    far.save(os.path.join(out, "far_haze.png"), optimize=True)

    # --- camada média: manchas de copa/sombra verde-escuras
    rnd = random.Random(7711)
    blobs = []
    for i in range(26):
        r = rnd.randint(70, 150)
        blobs.append((rnd.randint(0, TEX), rnd.randint(0, TEX), r, int(r * rnd.uniform(0.6, 0.95)),
                      (18, 58, 44) if i % 2 else (28, 72, 52),
                      rnd.uniform(0.09, 0.16)))
    mid = _tileable_blobs(7711, blobs, 18.0)
    # folhinhas/arbustos recortados por cima das manchas
    d = ImageDraw.Draw(mid)
    for i in range(90):
        cx, cy = rnd.randint(0, TEX), rnd.randint(0, TEX)
        r = rnd.randint(6, 14)
        col = (24, 66, 46, rnd.randint(40, 80)) if i % 3 else (46, 92, 58, rnd.randint(30, 55))
        for ox in (-TEX, 0, TEX):
            for oy in (-TEX, 0, TEX):
                d.ellipse((cx + ox - r, cy + oy - r * 0.7, cx + ox + r, cy + oy + r * 0.7), fill=col)
    mid = mid.filter(ImageFilter.GaussianBlur(1.2))
    mid.save(os.path.join(out, "mid_shade.png"), optimize=True)

    # --- camada próxima: névoa clara e poeira dourada (acompanha quase a câmera)
    rnd = random.Random(9911)
    blobs = []
    for i in range(30):
        w = rnd.randint(60, 130)
        h = int(w * rnd.uniform(0.28, 0.45))
        blobs.append((rnd.randint(0, TEX), rnd.randint(0, TEX), w, h,
                      (226, 238, 232), rnd.uniform(0.05, 0.10)))
    near = _tileable_blobs(9911, blobs, 14.0)
    d = ImageDraw.Draw(near)
    for i in range(45):
        cx, cy = rnd.randint(0, TEX), rnd.randint(0, TEX)
        r = rnd.choice([2, 2, 3])
        col = (255, 226, 150, rnd.randint(90, 150))
        for ox in (-TEX, 0, TEX):
            for oy in (-TEX, 0, TEX):
                d.ellipse((cx + ox - r, cy + oy - r, cx + ox + r, cy + oy + r), fill=col)
    near.save(os.path.join(out, "near_mist.png"), optimize=True)
    print(f"parallax: 3 camadas {TEX}x{TEX} em {out}")
    return 3


def main() -> None:
    heroes = build_heroes()
    enemies = build_enemies()
    layers = build_parallax()
    print(f"OK: {heroes} heróis, {enemies} inimigos, {layers} camadas de parallax")


if __name__ == "__main__":
    main()
