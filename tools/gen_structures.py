#!/usr/bin/env python3
"""Gera os assets das estruturas da praça central (vila do Ancião).

Uso: python3 tools/gen_structures.py
Saída: assets/sprites/structures/*.png (RGBA, fundo transparente).

Direção de arte: RPG 2D top-down, fantasia/anime, contornos limpos, luz superior
esquerda, sombras quentes e detalhes em ouro/pedra/madeira. Os desenhos são feitos
em 3x e reduzidos com LANCZOS para contornos suaves.
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(BASE, "assets", "sprites", "structures")
os.makedirs(OUT, exist_ok=True)

S = 3

# paleta do projeto
INK = "#1d1814"
STONE_D = "#3c3834"
STONE = "#5b5651"
STONE_M = "#6e6a66"
STONE_L = "#8d8780"
STONE_H = "#b3ada4"
WOOD_D = "#3d2412"
WOOD = "#7a4a22"
WOOD_M = "#9a6532"
WOOD_L = "#c18a4c"
GOLD_D = "#8a6b1d"
GOLD = "#e6c34d"
GOLD_L = "#fff0a6"
ROOF_D = "#1f2545"
ROOF = "#31407a"
ROOF_L = "#5268b5"
RED_D = "#6d1f24"
RED = "#b83a3a"
RED_L = "#e36a5c"
TEAL_D = "#17484f"
TEAL = "#2b7a80"
TEAL_L = "#54b1b0"
CYAN = "#67c7e8"
CYAN_L = "#d2f5ff"
PURPLE_D = "#241333"
PURPLE = "#4b2a6b"
PURPLE_L = "#8d5bc4"
MAGENTA = "#d05bd0"
GREEN_D = "#1e4422"
GREEN = "#2f6b34"
GREEN_L = "#4c914d"
CREAM = "#e8dcc0"
SHADOW = (10, 8, 12, 110)


def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class C:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.glow = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        self.gd = ImageDraw.Draw(self.glow)

    def _s(self, pts):
        return [(float(x) * S, float(y) * S) for x, y in pts]

    def poly(self, pts, fill, outline=None, width=2):
        p = self._s(pts)
        self.d.polygon(p, fill=fill)
        if outline:
            self.d.line(p + [p[0]], fill=outline, width=max(1, int(width * S)), joint="curve")

    def ell(self, box, fill, outline=None, width=2):
        x0, y0, x1, y1 = box
        self.d.ellipse([x0 * S, y0 * S, x1 * S, y1 * S], fill=fill,
                       outline=outline, width=max(1, int(width * S)))

    def rect(self, box, fill, outline=None, width=2, r=0):
        x0, y0, x1, y1 = box
        b = [x0 * S, y0 * S, x1 * S, y1 * S]
        w = max(1, int((width or 1) * S)) if outline is not None else 0
        if r > 0:
            self.d.rounded_rectangle(b, radius=r * S, fill=fill, outline=outline, width=w)
        else:
            self.d.rectangle(b, fill=fill, outline=outline, width=w)

    def line(self, pts, fill, width=2):
        self.d.line(self._s(pts), fill=fill, width=max(1, int(width * S)), joint="curve")

    def arc(self, box, start, end, fill, width=2):
        x0, y0, x1, y1 = box
        self.d.arc([x0 * S, y0 * S, x1 * S, y1 * S], start, end, fill=fill,
                   width=max(1, int(width * S)))

    def rpol(self, box, start, end, fill, outline=None, width=2):
        x0, y0, x1, y1 = box
        self.d.pieslice([x0 * S, y0 * S, x1 * S, y1 * S], start, end, fill=fill,
                        outline=outline, width=max(1, int(width * S)))

    def glow_ell(self, box, fill, blur=10):
        x0, y0, x1, y1 = box
        self.gd.ellipse([x0 * S, y0 * S, x1 * S, y1 * S], fill=fill)
        _ = blur

    def glow_poly(self, pts, fill):
        self.gd.polygon(self._s(pts), fill=fill)

    def shadow(self, box):
        x0, y0, x1, y1 = box
        self.ell((x0, y0, x1, y1), SHADOW)

    def save(self, name):
        # brilho suave atrás dos elementos mágicos
        g = self.glow.filter(ImageFilter.GaussianBlur(7 * S))
        comp = Image.alpha_composite(g, self.im)
        comp = Image.alpha_composite(Image.alpha_composite(Image.new("RGBA", comp.size), comp), self.im)
        out = comp.resize((self.w, self.h), Image.LANCZOS)
        out.save(os.path.join(OUT, name))
        print("  ", name)


# ------------------------------------------------------------------ blocos comuns
def stone_block(c, x0, y0, x1, y1, blocks=None, edge=INK):
    c.rect([x0, y0, x1, y1], STONE_M, edge, 2)
    h = 14
    y = y0 + 3
    i = 0
    while y + h <= y1 - 1:
        x = x0 + 3 if i % 2 == 0 else x0 - 6
        while x < x1 - 2:
            bx0 = max(x0 + 3, x)
            bx1 = min(x1 - 3, x + 28)
            if bx1 - bx0 > 5:
                tone = blocks[i % len(blocks)] if blocks else STONE
                c.rect([bx0, y, bx1, min(y1 - 3, y + h - 2)], tone, None, r=2)
                c.line([(bx0 + 2, y + 1), (bx1 - 2, y + 1)], STONE_H, 1)
            x += 30
        y += h
        i += 1


def window(c, x, y, w=18, h=26, warm=True):
    c.rect([x - 3, y - 3, x + w + 3, y + h + 3], STONE_D, INK, 2, r=3)
    c.rect([x, y, x + w, y + h], "#ffd77a" if warm else CYAN, GOLD_D, 2, r=2)
    c.line([(x + w / 2, y), (x + w / 2, y + h)], WOOD_D, 2)
    c.line([(x, y + h * 0.45), (x + w, y + h * 0.45)], WOOD_D, 2)
    if warm:
        c.glow_ell([x - 6, y - 6, x + w + 6, y + h + 6], (255, 190, 90, 90))


def banner(c, x, y, w=20, h=42, color=RED, trim=GOLD):
    c.line([(x, y - 8), (x, y + 2)], WOOD_D, 4)
    c.line([(x + w, y - 8), (x + w, y + 2)], WOOD_D, 4)
    c.rect([x - 4, y - 10, x + w + 4, y - 4], WOOD_M, INK, 2, r=2)
    c.poly([(x, y), (x + w, y), (x + w, y + h), (x + w / 2, y + h - 9), (x, y + h)],
           color, INK, 2)
    c.line([(x + 3, y + 3), (x + w - 3, y + 3)], trim, 2)
    c.line([(x + 3, y + h - 6), (x + w / 2, y + h - 2), (x + w - 3, y + h - 6)], trim, 2)
    c.poly([(x + w / 2, y + 8), (x + w / 2 + 5, y + 15), (x + w / 2, y + 22), (x + w / 2 - 5, y + 15)], trim, GOLD_D, 1)


def flag(c, x, y, color=RED, dir=1):
    c.line([(x, y), (x, y + 34)], WOOD_D, 3)
    c.ell([x - 3, y - 3, x + 3, y + 3], GOLD, GOLD_D, 1)
    c.poly([(x, y + 2), (x + dir * 28, y + 9), (x, y + 18)], color, INK, 2)
    c.line([(x + dir * 4, y + 6), (x + dir * 20, y + 9)], GOLD_L, 1)


def lantern(c, x, y, warm=True):
    c.line([(x, y - 14), (x, y - 4)], INK, 3)
    c.rect([x - 8, y - 4, x + 8, y + 12], GOLD_D, INK, 2, r=3)
    c.rect([x - 5, y, x + 5, y + 9], "#ffe08a" if warm else CYAN_L, None, r=2)
    c.glow_ell([x - 15, y - 10, x + 15, y + 22], (255, 196, 96, 110) if warm else (120, 220, 255, 110))


def ivy(c, x, y, steps=6):
    for i in range(steps):
        px = x + (i % 2) * 5 - 2
        py = y + i * 9
        c.ell([px - 5, py - 3, px + 5, py + 4], GREEN, GREEN_D, 1)
        c.ell([px - 2, py - 2, px + 1, py], GREEN_L)


# ------------------------------------------------------------------ A. Torre
def tower():
    c = C(200, 292)
    c.shadow([18, 250, 182, 282])
    c.glow_ell([74, 46, 126, 98], (110, 200, 255, 70))

    # base rochosa
    c.poly([(26, 252), (40, 228), (160, 228), (176, 252), (168, 268), (34, 268)], STONE, INK, 3)
    c.poly([(40, 228), (160, 228), (166, 240), (34, 240)], STONE_L, None)
    stone_block(c, 46, 236, 154, 264, [STONE, STONE_M, STONE_D])
    # escadaria
    for i in range(4):
        y = 262 + i * 6
        w = 34 + i * 7
        c.rect([100 - w, y, 100 + w, y + 8], STONE_M if i % 2 else STONE_L, INK, 2, r=2)
    # corpo principal
    stone_block(c, 58, 122, 142, 232, [STONE_M, STONE, "#64605b", STONE_L])
    c.rect([54, 118, 146, 132], STONE_L, INK, 3, r=3)
    c.rect([54, 128, 146, 133], STONE_D, None)
    # janelas laterais e porta
    window(c, 66, 150, 16, 24)
    window(c, 118, 150, 16, 24)
    window(c, 91, 146, 18, 22)
    c.rpol([80, 188, 120, 230], 180, 360, STONE_D, INK, 3)
    c.rect([80, 207, 120, 232], STONE_D, INK, 3)
    c.rpol([86, 195, 114, 227], 180, 360, "#26334f", INK, 2)
    c.rect([86, 211, 114, 232], "#26334f", None)
    c.line([(100, 198), (100, 232)], "#141c2f", 2)
    c.ell([97, 215, 103, 221], GOLD, GOLD_D, 1)
    # segundo andar
    stone_block(c, 68, 68, 132, 122, [STONE, STONE_M, STONE_L])
    c.rect([64, 64, 136, 76], STONE_L, INK, 3, r=3)
    window(c, 83, 84, 16, 24)
    window(c, 101, 84, 16, 24)
    # ameias
    for x in range(62, 140, 13):
        c.rect([x, 54, x + 8, 68], STONE_L, INK, 2)
    # telhado cone
    c.poly([(60, 60), (100, 6), (140, 60)], ROOF, INK, 3)
    c.poly([(60, 60), (100, 6), (100, 60)], ROOF_L, None)
    c.poly([(100, 6), (140, 60), (112, 60)], ROOF_D, None)
    c.line([(62, 54), (100, 10), (138, 54)], ROOF_L, 2)
    c.rect([94, 2, 106, 12], GOLD, GOLD_D, 2, r=3)
    c.line([(100, 2), (100, -8)], GOLD, 3)
    # pináculo menor
    c.poly([(44, 128), (58, 88), (72, 128)], ROOF_D, INK, 3)
    c.poly([(128, 128), (142, 88), (156, 128)], ROOF_D, INK, 3)
    c.line([(58, 88), (58, 78)], GOLD, 2)
    c.line([(142, 88), (142, 78)], GOLD, 2)
    flag(c, 58, 76, RED, -1)
    flag(c, 142, 76, RED, 1)
    banner(c, 89, 106, 22, 30, PURPLE_L, GOLD)
    ivy(c, 60, 160, 7)
    ivy(c, 138, 150, 6)
    lantern(c, 72, 226)
    lantern(c, 128, 226)
    c.save("tower.png")


# ------------------------------------------------------------------ B. Arena
def arena():
    c = C(310, 232)
    c.shadow([16, 188, 294, 224])
    # arquibancada externa
    c.ell([18, 70, 292, 206], STONE_D, INK, 4)
    c.ell([26, 74, 284, 194], STONE_M, INK, 3)
    c.ell([34, 80, 276, 186], "#5a5040", INK, 3)
    # arena de areia
    c.ell([50, 96, 260, 184], "#d9b676", INK, 3)
    c.ell([62, 104, 244, 172], "#e8c98e", None)
    c.arc([62, 104, 244, 172], 190, 350, "#f4ddb0", 3)
    c.arc([76, 110, 230, 166], 20, 160, "#c49e5c", 2)
    # linhas decorativas no chão
    c.ell([143, 130, 167, 150], None, "#c49e5c", 2)
    c.line([(155, 118), (155, 160)], "#c49e5c", 2)
    # arquibancadas em degraus (arcos)
    c.arc([22, 58, 288, 190], 195, 345, STONE_L, 4)
    c.arc([32, 68, 278, 184], 198, 342, "#7d7568", 3)
    for i in range(9):
        a = math.radians(205 + i * 16)
        x = 155 + math.cos(a) * 131
        y = 128 + math.sin(a) * 64
        c.line([(x, y - 8), (x, y + 8)], STONE_D, 2)
    # torres-portão laterais
    for tx in (22, 258):
        c.rect([tx, 70, tx + 30, 170], STONE, INK, 3, r=3)
        c.rect([tx + 3, 76, tx + 12, 164], STONE_L, None)
        for yy in range(88, 160, 22):
            c.line([(tx + 4, yy), (tx + 26, yy)], STONE_D, 2)
        for bxp in range(tx - 2, tx + 31, 11):
            c.rect([bxp, 60, bxp + 8, 74], STONE_L, INK, 2)
        c.poly([(tx - 4, 60), (tx + 15, 38), (tx + 34, 60)], ROOF, INK, 3)
        c.line([(tx + 15, 40), (tx + 15, 28)], GOLD, 2)
        flag(c, tx + 15, 28, RED, 1 if tx < 100 else -1)
        banner(c, tx + 6, 96, 18, 34, RED, GOLD)
    # portão central (frente)
    c.rpol([122, 144, 188, 220], 180, 360, STONE_D, INK, 4)
    c.rect([122, 180, 188, 222], STONE_D, INK, 4)
    c.rpol([132, 154, 178, 216], 180, 360, "#191318", INK, 3)
    c.rect([132, 184, 178, 222], "#191318", None)
    for x in range(138, 178, 10):
        c.line([(x, 158), (x, 222)], "#6b5a44", 3)
        c.ell([x - 3, 156, x + 3, 162], GOLD, GOLD_D, 1)
    c.line([(132, 184), (178, 184)], "#6b5a44", 4)
    # arco do portão
    c.arc([122, 144, 188, 220], 180, 360, STONE_L, 5)
    c.poly([(132, 140), (155, 118), (178, 140)], GOLD_D, INK, 3)
    c.ell([147, 120, 163, 136], GOLD, GOLD_D, 2)
    c.line([(155, 123), (155, 133)], GOLD_D, 2)
    # tochas
    lantern(c, 104, 182)
    lantern(c, 206, 182)
    # estandartes extras
    banner(c, 70, 100, 16, 28, ROOF, GOLD)
    banner(c, 224, 100, 16, 28, ROOF, GOLD)
    c.save("arena.png")


# ------------------------------------------------------------------ C. Portal das Dungeons
def portal_energy():
    c = C(132, 132)
    cx, cy = 66, 66
    # halo externo
    c.glow_ell([10, 10, 122, 122], (110, 210, 255, 150))
    # anéis de energia
    rings = [(12, 56, CYAN, 5), (24, 90, MAGENTA, 4), (38, 122, PURPLE_L, 3), (52, 160, CYAN_L, 2)]
    for inset, a, col, wd in rings:
        c.arc([inset, inset, 132 - inset, 132 - inset], a, a + 210, rgb(col, 230), wd)
        c.arc([inset, inset, 132 - inset, 132 - inset], a + 180, a + 330, rgb(col, 150), max(1, wd - 2))
    # espirais
    for k in range(3):
        pts = []
        for i in range(26):
            t = i / 25.0
            ang = t * 4.2 + k * 2.1
            rad = 8 + t * 46
            pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad * 0.72))
        c.line(pts, rgb(CYAN_L, 170), 2)
    # núcleo
    c.ell([48, 42, 84, 90], rgb(CYAN_L, 235), rgb(CYAN, 255), 2)
    c.ell([56, 50, 76, 78], "#ffffff", None)
    c.ell([58, 42, 82, 68], rgb(MAGENTA, 110), None)
    # brilhos
    for x, y, r in [(28, 34, 3), (104, 42, 2), (36, 98, 2), (98, 100, 3), (66, 18, 2)]:
        c.poly([(x, y - r * 2), (x + r, y), (x, y + r * 2), (x - r, y)], "#ffffff", CYAN, 1)
    c.save("portal_energy.png")


def portal_spark():
    c = C(28, 28)
    c.glow_ell([2, 2, 26, 26], (130, 220, 255, 180))
    c.poly([(14, 1), (19, 14), (14, 27), (9, 14)], CYAN_L, CYAN, 1)
    c.poly([(1, 14), (14, 9), (27, 14), (14, 19)], rgb(CYAN_L, 190), None)
    c.ell([11, 11, 17, 17], "#ffffff", None)
    c.save("portal_spark.png")


def dungeon_portal():
    c = C(236, 240)
    c.shadow([22, 204, 214, 236])
    c.glow_ell([52, 30, 186, 164], (100, 190, 255, 90))
    # degraus circulares
    c.ell([24, 184, 212, 230], STONE_D, INK, 4)
    c.ell([34, 176, 202, 220], STONE_M, INK, 3)
    c.ell([48, 168, 188, 210], STONE_L, INK, 3)
    c.ell([64, 162, 172, 202], STONE_M, INK, 2)
    # runas no chão
    for i in range(8):
        a = math.radians(i * 45)
        x = 118 + math.cos(a) * 62
        y = 190 + math.sin(a) * 17
        c.poly([(x, y - 5), (x + 4, y), (x, y + 5), (x - 4, y)], None, CYAN, 2)
    # pilares / arco de pedra
    def pillar(px, flip=1):
        c.rect([px, 62, px + 34, 194], STONE_M, INK, 3, r=4)
        c.rect([px + 4, 68, px + 14, 188], STONE_L, None, r=3)
        c.rect([px - 6, 184, px + 40, 200], STONE_L, INK, 3, r=3)
        c.rect([px - 5, 52, px + 39, 68], STONE_L, INK, 3, r=3)
        for yy in range(84, 180, 24):
            c.rect([px + 16, yy, px + 28, yy + 12], "#22344e", GOLD_D, 2, r=2)
            c.ell([px + 20, yy + 3, px + 24, yy + 8], CYAN_L, None)
        c.poly([(px - 4, 52), (px + 14, 22), (px + 34, 52)], ROOF_D, INK, 3)
        c.poly([(px - 4, 52), (px + 14, 22), (px + 17, 52)], ROOF, None)
        c.ell([px + 11, 17, px + 23, 29], GOLD, GOLD_D, 2)
    pillar(42)
    pillar(160)
    # arco superior
    c.arc([56, 28, 180, 154], 180, 360, STONE_D, 7)
    c.arc([56, 28, 180, 154], 180, 360, STONE_L, 3)
    c.poly([(100, 24), (118, 2), (136, 24)], ROOF, INK, 3)
    c.ell([111, 10, 125, 24], GOLD, GOLD_D, 2)
    c.poly([(118, 13), (121, 18), (118, 22), (115, 18)], CYAN_L, CYAN, 1)
    # cristais flutuantes
    for x, y, sc in [(70, 44, 1.0), (170, 62, 0.8), (50, 116, 0.7), (190, 124, 0.75)]:
        c.glow_ell([x - 16 * sc, y - 22 * sc, x + 16 * sc, y + 22 * sc], (150, 220, 255, 110))
        c.poly([(x, y - 16 * sc), (x + 9 * sc, y - 2 * sc), (x, y + 16 * sc), (x - 9 * sc, y - 2 * sc)], CYAN, CYAN_L, 2)
        c.poly([(x, y - 16 * sc), (x + 9 * sc, y - 2 * sc), (x, y + 16 * sc)], CYAN_L, None)
    # placa/runas no pedestal
    c.rect([92, 202, 144, 222], STONE_D, INK, 2, r=3)
    c.ell([104, 207, 132, 218], None, GOLD, 2)
    c.save("dungeon_portal.png")


# ------------------------------------------------------------------ D. Salão dos Personagens
def hero_hall():
    c = C(204, 218)
    c.shadow([14, 186, 190, 212])
    # corpo de madeira e pedra
    c.rect([34, 98, 170, 192], CREAM, INK, 3, r=4)
    c.rect([34, 166, 170, 192], STONE_M, INK, 3)
    stone_block(c, 40, 170, 164, 190, [STONE, STONE_M, STONE_L])
    # vigas de madeira
    for x in (38, 82, 122, 166):
        c.rect([x - 3, 102, x + 3, 168], WOOD, INK, 1)
    c.line([(38, 112), (166, 112)], WOOD, 5)
    c.line([(38, 152), (166, 152)], WOOD, 4)
    c.line([(38, 104), (80, 152)], WOOD, 4)
    c.line([(166, 104), (124, 152)], WOOD, 4)
    # telhado
    c.poly([(18, 104), (60, 42), (144, 42), (186, 104)], ROOF, INK, 4)
    c.poly([(18, 104), (60, 42), (102, 42), (102, 104)], ROOF_L, None)
    c.poly([(102, 42), (144, 42), (186, 104), (102, 104)], ROOF_D, None)
    c.line([(22, 100), (102, 46), (182, 100)], GOLD_D, 2)
    c.rect([56, 36, 148, 48], WOOD, INK, 3, r=3)
    # emblema de elmo/coroa
    c.ell([84, 60, 120, 96], GOLD, GOLD_D, 3)
    c.ell([91, 67, 113, 89], ROOF_D, INK, 2)
    c.poly([(102, 69), (108, 79), (102, 87), (96, 79)], GOLD_L, GOLD_D, 1)
    c.line([(86, 96), (118, 96)], GOLD_D, 3)
    # chaminés
    c.rect([136, 44, 150, 72], STONE, INK, 3, r=2)
    c.rect([132, 38, 154, 48], STONE_L, INK, 2, r=2)
    # porta dupla arqueada
    c.rpol([76, 134, 128, 194], 180, 360, WOOD_D, INK, 3)
    c.rect([76, 164, 128, 194], WOOD_D, INK, 3)
    c.rpol([82, 140, 102, 180], 180, 360, WOOD_M, INK, 2)
    c.rect([82, 160, 102, 194], WOOD_M, INK, 2)
    c.rect([102, 140, 122, 194], WOOD, INK, 2)
    c.ell([92, 163, 99, 170], GOLD, GOLD_D, 1)
    c.ell([106, 163, 113, 170], GOLD, GOLD_D, 1)
    c.arc([70, 128, 134, 198], 180, 360, STONE_L, 5)
    # janelas
    window(c, 48, 128, 18, 24)
    window(c, 138, 128, 18, 24)
    # estandartes e lanternas
    banner(c, 56, 110, 18, 34, TEAL, GOLD)
    banner(c, 130, 110, 18, 34, TEAL, GOLD)
    lantern(c, 68, 180)
    lantern(c, 136, 180)
    # pequenos escudos decorativos
    for sx, sy in [(34, 118), (154, 118)]:
        c.poly([(sx, sy - 10), (sx + 12, sy - 10), (sx + 12, sy + 4), (sx + 6, sy + 12), (sx, sy + 4)], ROOF_L, INK, 2)
        c.line([(sx + 6, sy - 8), (sx + 6, sy + 8)], GOLD, 2)
    c.save("hero_hall.png")


# ------------------------------------------------------------------ E. Mercado
def market():
    c = C(230, 190)
    c.shadow([16, 158, 214, 186])
    # estrutura de madeira
    c.rect([28, 74, 202, 168], WOOD, INK, 3, r=4)
    for x in range(36, 202, 28):
        c.line([(x, 82), (x, 166)], WOOD_D, 3)
        c.line([(x + 2, 84), (x + 2, 164)], WOOD_L, 1)
    # balcão
    c.rect([22, 132, 208, 170], WOOD_M, INK, 3, r=3)
    c.rect([22, 132, 208, 144], WOOD_L, INK, 2, r=3)
    for x in range(34, 205, 34):
        c.line([(x, 146), (x, 166)], WOOD_D, 2)
    # interior escuro com prateleiras/mercadorias
    c.rect([38, 88, 192, 132], "#3a2415", INK, 2, r=2)
    for row, y in enumerate((98, 114)):
        c.rect([42, y, 188, y + 8], WOOD_D, None, r=1)
        for i, col in enumerate((RED, GOLD, TEAL_L, PURPLE_L, CYAN)):
            x = 50 + i * 28 + row * 8
            c.ell([x - 6, y - 8, x + 6, y + 3], col, INK, 1)
            c.ell([x - 3, y - 6, x - 1, y - 4], "#ffffff", None)
    # toldo listrado
    c.poly([(12, 86), (40, 36), (190, 36), (218, 86)], RED, INK, 4)
    for i in range(6):
        x0 = 28 + i * 30
        x1 = x0 + 15
        c.poly([(x0, 86), (x0 + 14, 36), (x1 + 14, 36), (x1, 86)], CREAM, None)
    c.poly([(12, 86), (40, 36), (190, 36), (218, 86)], None, INK, 4)
    # recortes do toldo
    for i in range(7):
        x = 14 + i * 30
        c.rpol([x, 76, x + 30, 100], 0, 180, RED if i % 2 == 0 else CREAM, INK, 2)
    c.line([(40, 36), (190, 36)], GOLD, 3)
    # postes
    for x in (22, 208):
        c.rect([x - 5, 76, x + 5, 170], WOOD_D, INK, 2, r=2)
    # placa com moeda
    c.line([(188, 94), (214, 94)], WOOD_D, 4)
    c.line([(210, 94), (210, 110)], WOOD_D, 3)
    c.ell([194, 108, 226, 140], GOLD, INK, 3)
    c.ell([201, 115, 219, 133], None, GOLD_D, 2)
    c.rect([208, 116, 212, 132], GOLD_D, None)
    # caixas e barris na frente
    def crate(x, y, w=30, h=26):
        c.rect([x, y, x + w, y + h], WOOD_M, INK, 2, r=2)
        c.line([(x + 3, y + 3), (x + w - 3, y + h - 3)], WOOD_D, 2)
        c.line([(x + w - 3, y + 3), (x + 3, y + h - 3)], WOOD_D, 2)
        c.rect([x + 3, y + 3, x + w - 3, y + 7], WOOD_L, None)
    crate(28, 160, 34, 26)
    crate(58, 166, 28, 22)
    c.rect([172, 158, 200, 184], "#7d4a22", INK, 3, r=5)
    c.ell([172, 152, 200, 166], WOOD_L, INK, 2)
    c.line([(176, 166), (196, 166)], GOLD_D, 2)
    c.line([(176, 178), (196, 178)], GOLD_D, 2)
    # saco e poção na bancada
    c.ell([78, 118, 98, 142], "#c49a5e", INK, 2)
    c.line([(82, 120), (88, 114), (94, 120)], WOOD_D, 3)
    c.ell([108, 116, 122, 138], RED, INK, 2)
    c.rect([112, 111, 118, 119], WOOD_D, INK, 1)
    c.ell([112, 120, 116, 125], "#ffb3a8", None)
    lantern(c, 44, 52)
    lantern(c, 186, 52)
    c.save("market.png")


# ------------------------------------------------------------------ F. Salão da Equipe
def team_hall():
    c = C(196, 208)
    c.shadow([14, 178, 182, 202])
    # corpo em pedra clara
    c.rect([32, 92, 164, 182], "#cfc6b4", INK, 3, r=4)
    stone_block(c, 38, 150, 158, 180, [STONE_M, STONE, STONE_L])
    # telhado curvo
    c.poly([(14, 100), (46, 46), (98, 28), (150, 46), (182, 100)], TEAL, INK, 4)
    c.poly([(14, 100), (46, 46), (98, 28), (98, 100)], TEAL_L, None)
    c.poly([(98, 28), (150, 46), (182, 100), (98, 100)], TEAL_D, None)
    c.line([(16, 96), (48, 48), (98, 32), (148, 48), (180, 96)], GOLD, 2)
    # cumeeira
    c.rect([88, 20, 108, 34], WOOD, INK, 2, r=3)
    c.line([(98, 20), (98, 8)], GOLD, 3)
    c.ell([92, 4, 104, 16], GOLD, GOLD_D, 2)
    # emblema: escudo com três estrelas
    c.poly([(84, 54), (112, 54), (112, 78), (98, 94), (84, 78)], ROOF, INK, 3)
    c.poly([(88, 58), (108, 58), (108, 76), (98, 88), (88, 76)], GOLD, GOLD_D, 2)
    for x, y in [(93, 66), (103, 66), (98, 76)]:
        c.poly([(x, y - 5), (x + 2, y - 1), (x + 5, y), (x + 2, y + 2), (x, y + 5), (x - 2, y + 2), (x - 5, y), (x - 2, y - 1)], ROOF_D, None)
    # porta de arco
    c.rpol([74, 130, 122, 188], 180, 360, WOOD_D, INK, 3)
    c.rect([74, 158, 122, 188], WOOD_D, INK, 3)
    c.rpol([80, 136, 122, 190], 180, 360, WOOD_M, INK, 2)
    c.line([(101, 140), (101, 190)], WOOD_D, 2)
    c.line([(88, 168), (94, 168)], GOLD, 3)
    c.line([(108, 168), (114, 168)], GOLD, 3)
    c.arc([68, 124, 128, 194], 180, 360, GOLD_D, 4)
    # estandartes
    banner(c, 44, 110, 20, 38, ROOF, GOLD)
    banner(c, 132, 110, 20, 38, ROOF, GOLD)
    # janelas redondas
    for cx in (52, 144):
        c.ell([cx - 11, 92, cx + 11, 114], "#ffe08a", GOLD_D, 3)
        c.glow_ell([cx - 16, 87, cx + 16, 119], (255, 200, 110, 90))
        c.line([(cx, 94), (cx, 112)], WOOD_D, 2)
        c.line([(cx - 9, 103), (cx + 9, 103)], WOOD_D, 2)
    # lanternas
    lantern(c, 64, 170)
    lantern(c, 132, 170)
    c.save("team_hall.png")


# ------------------------------------------------------------------ G. Outros sistemas
def achievements_shrine():
    c = C(156, 176)
    c.shadow([18, 146, 138, 172])
    c.glow_ell([40, 16, 116, 92], (255, 210, 100, 80))
    # pedestal
    c.rect([30, 120, 126, 162], STONE_M, INK, 3, r=4)
    c.rect([38, 110, 118, 128], STONE_L, INK, 3, r=3)
    c.rect([46, 150, 110, 168], STONE, INK, 3, r=3)
    c.rect([44, 128, 112, 138], GOLD_D, INK, 2, r=2)
    c.rect([52, 131, 104, 135], GOLD, None, r=1)
    # estela de pedra
    c.rpol([42, 34, 114, 110], 180, 360, STONE_L, INK, 3)
    c.rect([42, 70, 114, 118], STONE_L, INK, 3)
    c.rpol([48, 40, 94, 92], 180, 360, STONE_H, None)
    # livro/placa de ouro
    c.rpol([54, 56, 102, 100], 180, 360, GOLD, GOLD_D, 3)
    c.rect([54, 78, 102, 104], GOLD, GOLD_D, 3)
    c.line([(78, 62), (78, 100)], GOLD_D, 2)
    for yy in (72, 82, 92):
        c.line([(61, yy), (73, yy)], GOLD_D, 2)
        c.line([(83, yy), (95, yy)], GOLD_D, 2)
    # estrela no topo
    star(c, 78, 30, 14, GOLD, GOLD_D, 2)
    # louros
    for side in (-1, 1):
        for i in range(5):
            x = 78 + side * (18 + i * 4)
            y = 48 + i * 7
            c.ell([x - 7, y - 4, x + 7, y + 4], GOLD_L if i % 2 else GOLD, GOLD_D, 1)
    # velas
    for x in (36, 120):
        c.rect([x - 4, 104, x + 4, 128], CREAM, INK, 2, r=2)
        c.glow_ell([x - 10, 86, x + 10, 110], (255, 190, 80, 130))
        c.rpol([x - 3, 90, x + 3, 106], 180, 360, "#ffd66b", GOLD_D, 1)
    c.save("achievements_shrine.png")


def star(c, cx, cy, r, fill, outline, wd=2):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rad = r if i % 2 == 0 else r * 0.44
        pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    c.poly(pts, fill, outline, wd)


def ranking_obelisk():
    c = C(128, 168)
    c.shadow([16, 140, 112, 164])
    c.glow_ell([40, 26, 88, 86], (255, 220, 120, 60))
    # base em degraus
    c.rect([20, 132, 108, 158], STONE, INK, 3, r=3)
    c.rect([28, 122, 100, 138], STONE_M, INK, 3, r=3)
    c.rect([36, 112, 92, 128], STONE_L, INK, 2, r=3)
    # obelisco
    c.poly([(42, 118), (46, 44), (64, 14), (82, 44), (86, 118)], STONE_L, INK, 3)
    c.poly([(42, 118), (46, 44), (64, 14), (64, 118)], STONE_H, None)
    c.poly([(64, 14), (82, 44), (86, 118), (64, 118)], STONE_M, None)
    c.poly([(42, 118), (86, 118), (92, 124), (36, 124)], "#c9c2b4", INK, 2)
    # plaqueta de ouro e coroa
    c.rect([50, 62, 78, 102], GOLD, GOLD_D, 3, r=3)
    for yy in (72, 82, 92):
        c.line([(55, yy), (73, yy)], GOLD_D, 2)
    c.poly([(52, 62), (52, 48), (58, 54), (64, 44), (70, 54), (76, 48), (76, 62)], GOLD_L, GOLD_D, 2)
    # estrela no topo
    star(c, 64, 28, 9, GOLD_L, GOLD_D, 2)
    # runas laterais
    for yy in (52, 72, 92):
        c.line([(48, yy), (48, yy + 8)], GOLD_D, 2)
        c.line([(80, yy), (80, yy + 8)], GOLD_D, 2)
    c.save("ranking_obelisk.png")


def gear(c, cx, cy, r, fill, outline):
    pts = []
    for i in range(16):
        a = i * math.pi / 8
        rad = r if i % 2 == 0 else r * 0.78
        pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    c.poly(pts, fill, outline, 2)
    c.ell([cx - r * 0.38, cy - r * 0.38, cx + r * 0.38, cy + r * 0.38], outline, None)
    c.ell([cx - r * 0.22, cy - r * 0.22, cx + r * 0.22, cy + r * 0.22], fill, None)


def options_kiosk():
    c = C(136, 168)
    c.shadow([16, 140, 120, 164])
    # base
    c.rect([26, 130, 110, 158], STONE_M, INK, 3, r=3)
    c.rect([32, 120, 104, 136], STONE_L, INK, 3, r=3)
    # painel de madeira
    c.rect([34, 58, 102, 124], WOOD_M, INK, 3, r=4)
    for x in (40, 96):
        c.rect([x - 4, 54, x + 4, 128], WOOD_D, INK, 2, r=2)
    c.rect([42, 66, 94, 118], "#2b3444", GOLD_D, 3, r=4)
    c.rect([46, 70, 90, 114], "#203042", CYAN_D if False else "#162536", None, r=3)
    # engrenagens e cristal
    gear(c, 58, 84, 12, GOLD, GOLD_D)
    gear(c, 78, 100, 15, STONE_L, STONE_D)
    c.glow_ell([62, 74, 88, 100], (120, 220, 255, 100))
    c.poly([(73, 74), (82, 88), (73, 104), (64, 88)], CYAN, CYAN_L, 2)
    c.poly([(73, 74), (82, 88), (73, 104)], CYAN_L, None)
    # telhado
    c.poly([(16, 62), (68, 22), (120, 62)], ROOF, INK, 4)
    c.poly([(16, 62), (68, 22), (68, 62)], ROOF_L, None)
    c.line([(20, 58), (68, 26), (116, 58)], GOLD, 2)
    c.ell([61, 14, 75, 28], GOLD, GOLD_D, 2)
    # pequena placa/coroa
    c.rect([54, 40, 82, 55], GOLD, GOLD_D, 2, r=2)
    c.line([(60, 47), (76, 47)], GOLD_D, 2)
    lantern(c, 26, 118)
    lantern(c, 110, 118)
    c.save("options_kiosk.png")


def credits_monument():
    c = C(144, 168)
    c.glow_ell([36, 18, 108, 90], (255, 230, 170, 60))
    c.shadow([14, 140, 130, 164])
    # pedestal
    c.rect([22, 128, 122, 158], STONE, INK, 3, r=4)
    c.rect([30, 116, 114, 134], STONE_M, INK, 3, r=3)
    c.rect([36, 106, 108, 122], STONE_L, INK, 2, r=3)
    # placa de pedra com livro aberto
    c.rpol([34, 54, 110, 112], 0, 360, STONE_M, INK, 3)
    c.rect([34, 82, 110, 112], STONE_M, INK, 3)
    c.poly([(40, 84), (72, 78), (72, 108), (40, 112)], CREAM, INK, 2)
    c.poly([(104, 84), (72, 78), (72, 108), (104, 112)], "#d9ccb0", INK, 2)
    for yy in (88, 95, 102):
        c.line([(46, yy), (67, yy - 2)], WOOD_D, 2)
        c.line([(77, yy - 2), (98, yy)], WOOD_D, 2)
    c.line([(72, 78), (72, 108)], GOLD_D, 2)
    # pena e tinteiro
    c.line([(100, 96), (118, 74)], CREAM, 4)
    c.poly([(118, 74), (126, 64), (120, 72), (122, 78), (116, 82)], CYAN_L, INK, 1)
    c.rect([94, 104, 108, 114], GOLD_D, INK, 2, r=2)
    # estatueta/chama no topo
    c.poly([(58, 56), (64, 34), (72, 24), (80, 34), (86, 56)], GOLD, GOLD_D, 2)
    c.ell([66, 40, 78, 54], GOLD_L, None)
    star(c, 72, 24, 8, GOLD_L, GOLD_D, 1)
    # colunas
    for x in (28, 110):
        c.rect([x - 5, 78, x + 5, 128], STONE_L, INK, 2, r=2)
        c.rect([x - 8, 74, x + 8, 82], GOLD_D, INK, 2, r=2)
        c.rect([x - 8, 124, x + 8, 132], GOLD_D, INK, 2, r=2)
    c.save("credits_monument.png")


def postgame_altar():
    c = C(164, 164)
    c.shadow([18, 134, 146, 160])
    c.glow_ell([42, 18, 122, 100], (170, 90, 255, 120))
    # degraus de obsidiana
    c.poly([(14, 140), (36, 116), (128, 116), (150, 140), (140, 154), (24, 154)], "#1c1426", INK, 3)
    c.poly([(28, 116), (44, 100), (120, 100), (136, 116)], "#2b2038", INK, 3)
    c.line([(30, 114), (46, 102), (118, 102), (134, 114)], PURPLE_L, 2)
    # runas no chão
    for i in range(5):
        x = 42 + i * 20
        c.line([(x, 142), (x + 6, 150)], PURPLE_L, 2)
        c.line([(x + 6, 142), (x, 150)], MAGENTA, 2)
    # pedra do altar
    c.rect([46, 72, 118, 108], "#241a30", INK, 3, r=3)
    c.rect([52, 78, 112, 84], PURPLE_L, None, r=2)
    c.poly([(54, 104), (62, 92), (102, 92), (110, 104)], "#3a2a50", INK, 2)
    c.line([(66, 98), (98, 98)], MAGENTA, 2)
    # taça / braseiro
    c.rpol([62, 46, 102, 86], 0, 180, PURPLE_D, INK, 3)
    c.rect([58, 42, 106, 54], PURPLE_L, INK, 3, r=3)
    c.rect([74, 84, 90, 102], PURPLE_D, INK, 2, r=2)
    c.ell([62, 86, 102, 104], PURPLE_D, INK, 2)
    # chama violeta
    c.glow_ell([56, 12, 108, 60], (190, 110, 255, 160))
    c.poly([(82, 10), (92, 30), (88, 44), (82, 48), (74, 42), (74, 28)], MAGENTA, PURPLE_D, 2)
    c.poly([(82, 18), (87, 32), (84, 42), (82, 44), (78, 38), (79, 28)], PURPLE_L, None)
    c.poly([(82, 26), (85, 36), (82, 42), (79, 35)], "#f3d9ff", None)
    # pedras flutuantes
    for x, y in [(36, 48), (128, 54), (30, 84), (134, 90)]:
        c.poly([(x, y - 8), (x + 7, y), (x, y + 8), (x - 7, y)], PURPLE, PURPLE_L, 2)
        c.glow_ell([x - 10, y - 10, x + 10, y + 10], (170, 90, 255, 90))
    c.save("postgame_altar.png")


# ------------------------------------------------------------------ decoração
def fountain():
    c = C(156, 148)
    c.shadow([12, 112, 144, 140])
    # tanque externo
    c.ell([16, 76, 140, 136], STONE_M, INK, 3)
    c.ell([24, 74, 132, 118], STONE_L, INK, 2)
    c.ell([32, 80, 124, 110], CYAN, INK, 2)
    c.ell([40, 84, 112, 104], "#8fdcf2", None)
    c.arc([42, 86, 110, 104], 200, 340, CYAN_L, 2)
    # coluna central e taça
    c.rect([70, 44, 86, 96], STONE_L, INK, 3, r=3)
    c.ell([58, 36, 98, 54], STONE_M, INK, 3)
    c.ell([64, 38, 92, 48], CYAN_L, INK, 1)
    c.ell([74, 30, 82, 40], GOLD, GOLD_D, 2)
    # água caindo
    for x in (62, 68, 88, 94):
        c.line([(x, 46), (x, 78)], CYAN_L, 2)
        c.ell([x - 3, 74, x + 3, 82], CYAN_L, None)
    # jatos
    c.arc([52, 16, 74, 48], 250, 80, CYAN_L, 2)
    c.arc([82, 16, 104, 48], 100, 290, CYAN_L, 2)
    for x, y in [(62, 18), (78, 12), (94, 18)]:
        c.ell([x - 3, y - 3, x + 3, y + 3], "#ffffff", CYAN, 1)
    # detalhes de pedra
    for x in range(30, 132, 22):
        c.line([(x, 112), (x, 128)], STONE_D, 2)
    c.glow_ell([36, 76, 120, 118], (120, 210, 250, 50))
    c.save("fountain.png")


def lamp_post():
    c = C(44, 104)
    c.shadow([10, 90, 34, 100])
    c.rect([17, 88, 27, 98], STONE_D, INK, 2, r=2)
    c.rect([19, 42, 25, 90], "#2b2a30", INK, 2, r=2)
    c.line([(21, 44), (21, 88)], STONE_L, 1)
    c.line([(20, 44), (10, 34)], "#2b2a30", 3)
    c.line([(24, 44), (34, 34)], "#2b2a30", 3)
    c.arc([12, 20, 32, 40], 180, 360, GOLD_D, 2)
    c.ell([16, 6, 28, 20], GOLD_D, INK, 2)
    c.ell([18, 9, 26, 18], "#ffe08a", None)
    c.glow_ell([2, 0, 42, 36], (255, 200, 110, 150))
    # pendurar lanternas laterais
    for x in (10, 34):
        c.rect([x - 4, 34, x + 4, 46], GOLD_D, INK, 1, r=2)
        c.rect([x - 2, 36, x + 2, 42], "#ffe08a", None)
        c.glow_ell([x - 10, 28, x + 10, 50], (255, 196, 96, 100))
    c.save("lamp_post.png")


def bench():
    c = C(88, 48)
    c.shadow([6, 34, 82, 46])
    c.rect([8, 10, 80, 22], WOOD_M, INK, 2, r=3)
    for x in (22, 44, 66):
        c.line([(x, 12), (x, 20)], WOOD_D, 2)
    c.rect([6, 20, 82, 32], WOOD_L, INK, 2, r=3)
    c.line([(8, 24), (80, 24)], WOOD_M, 2)
    for x in (14, 68):
        c.rect([x, 30, x + 6, 42], "#2b2a30", INK, 2, r=2)
        c.line([(x + 1, 32), (x + 1, 40)], STONE_L, 1)
    c.save("bench.png")


# ------------------------------------------------------------------ placas
SIGNS = {
    "tower": (ROOF_L, "tower"),
    "arena": (RED, "sword"),
    "portal": (CYAN, "portal"),
    "hall": (TEAL, "helm"),
    "market": (GOLD, "coin"),
    "team": (ROOF, "shield"),
    "achievements": (GOLD, "star"),
    "ranking": (GOLD_L, "cup"),
    "options": (STONE_L, "gear"),
    "credits": (CREAM, "book"),
    "postgame": (PURPLE_L, "flame"),
}


def sign_icon(c, kind, cx, cy):
    if kind == "tower":
        c.poly([(cx - 9, cy + 8), (cx - 6, cy - 5), (cx, cy - 10), (cx + 6, cy - 5), (cx + 9, cy + 8)], CREAM, INK, 2)
        for x in (cx - 3, cx + 4):
            c.rect([x - 2, cy + 1, x + 2, cy + 7], ROOF_D, None)
        c.line([(cx, cy - 10), (cx, cy - 13)], GOLD, 2)
    elif kind == "sword":
        c.line([(cx - 7, cy + 8), (cx + 6, cy - 7)], CREAM, 4)
        c.line([(cx + 5, cy - 8), (cx + 9, cy - 11)], GOLD_L, 3)
        c.line([(cx - 8, cy + 3), (cx - 2, cy + 9)], GOLD, 3)
    elif kind == "portal":
        for r, col in ((10, CYAN_L), (6, MAGENTA), (2, "#ffffff")):
            c.ell([cx - r, cy - r, cx + r, cy + r], None, col, 2)
    elif kind == "helm":
        c.rpol([cx - 9, cy - 9, cx + 9, cy + 7], 180, 360, GOLD_L, INK, 2)
        c.rect([cx - 9, cy - 1, cx + 9, cy + 8], GOLD_L, INK, 2)
        c.line([(cx, cy - 8), (cx, cy + 7)], INK, 2)
        c.line([(cx - 5, cy + 2), (cx - 2, cy + 2)], INK, 2)
        c.line([(cx + 2, cy + 2), (cx + 5, cy + 2)], INK, 2)
    elif kind == "coin":
        c.ell([cx - 9, cy - 9, cx + 9, cy + 9], GOLD_L, INK, 2)
        c.ell([cx - 5, cy - 5, cx + 5, cy + 5], None, GOLD_D, 2)
        c.rect([cx - 1, cy - 4, cx + 2, cy + 5], GOLD_D, None)
    elif kind == "shield":
        c.poly([(cx - 9, cy - 8), (cx + 9, cy - 8), (cx + 9, cy + 2), (cx, cy + 10), (cx - 9, cy + 2)], CREAM, INK, 2)
        c.line([(cx, cy - 6), (cx, cy + 7)], GOLD, 3)
    elif kind == "star":
        star(c, cx, cy, 11, GOLD_L, INK, 2)
    elif kind == "cup":
        c.rpol([cx - 7, cy - 9, cx + 7, cy + 3], 0, 180, GOLD_L, INK, 2)
        c.rect([cx - 7, cy - 9, cx + 7, cy - 5], GOLD_L, INK, 2)
        c.arc([cx - 12, cy - 7, cx - 5, cy + 1], 90, 270, INK, 2)
        c.arc([cx + 5, cy - 7, cx + 12, cy + 1], 270, 90, INK, 2)
        c.rect([cx - 2, cy + 3, cx + 2, cy + 7], GOLD, INK, 1)
        c.rect([cx - 6, cy + 7, cx + 6, cy + 10], GOLD, INK, 2, r=2)
    elif kind == "gear":
        gear(c, cx, cy, 10, GOLD_L, INK)
    elif kind == "book":
        c.poly([(cx - 10, cy - 6), (cx, cy - 9), (cx + 10, cy - 6), (cx + 10, cy + 7), (cx, cy + 5), (cx - 10, cy + 7)], CREAM, INK, 2)
        c.line([(cx, cy - 8), (cx, cy + 5)], INK, 2)
    elif kind == "flame":
        c.poly([(cx, cy - 11), (cx + 7, cy - 1), (cx + 5, cy + 6), (cx, cy + 9), (cx - 5, cy + 6), (cx - 7, cy - 1)], MAGENTA, INK, 2)
        c.poly([(cx, cy - 4), (cx + 3, cy + 2), (cx, cy + 6), (cx - 3, cy + 2)], CREAM, None)


def signs():
    for name, (bg, icon) in SIGNS.items():
        c = C(48, 60)
        c.shadow([8, 46, 40, 56])
        # poste
        c.rect([21, 30, 27, 56], WOOD_D, INK, 2, r=2)
        # tábua com topo arredondado
        c.rpol([4, 22, 44, 46], 180, 360, WOOD_M, INK, 2)
        c.rect([4, 34, 44, 48], WOOD_M, INK, 2, r=3)
        c.rect([8, 26, 40, 44], rgb(bg), INK, 2, r=3)
        c.rect([8, 26, 40, 30], rgb(bg, 150), None, r=3)
        # pregos
        for x, y in ((10, 28), (38, 28), (10, 42), (38, 42)):
            c.ell([x - 1.5, y - 1.5, x + 1.5, y + 1.5], GOLD, GOLD_D, 1)
        sign_icon(c, icon, 24, 35)
        c.save("sign_" + name + ".png")


def main():
    print("Gerando estruturas...")
    tower()
    arena()
    dungeon_portal()
    portal_energy()
    portal_spark()
    hero_hall()
    market()
    team_hall()
    achievements_shrine()
    ranking_obelisk()
    options_kiosk()
    credits_monument()
    postgame_altar()
    fountain()
    lamp_post()
    bench()
    signs()
    print("Concluído:", len(os.listdir(OUT)), "arquivos em", OUT)


if __name__ == "__main__":
    main()
