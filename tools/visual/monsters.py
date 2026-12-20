"""Monstros e criaturas procedurais (16 tipos) para "Coroa de Eldergard".
Cada criatura tem anatomia, silhueta, paleta e animacoes proprias (9 linhas;
chefes com 15 linhas). Espaco logico 512x512, pes em GROUND, facing +x.
Nao usa numpy: apenas PIL + stdlib."""
import math
import random
from PIL import Image
from artlib import Art, hx, mix, dark, light, with_a, finish, make_sheet

GROUND = 472.0

MONSTER_ROWS = ["idle", "walk", "run", "attack", "special_attack", "hit", "stun", "death", "spawn"]
BOSS_ROWS = MONSTER_ROWS + ["intro", "windup", "special_a", "phase", "fury", "special_death"]

# kind -> (celula, linhas, fps base)
ANIM_SPECS = {
    "slime": (96, 9), "wolf": (96, 9), "skeleton": (96, 9), "goblin": (96, 9), "orc": (96, 9),
    "zombie": (96, 9), "spider": (96, 9), "troll": (160, 9), "golem": (160, 9), "demon": (160, 9),
    "dragon": (160, 15), "ice_elemental": (160, 9), "fire_elemental": (160, 9), "wraith": (96, 9),
    "corrupted_knight": (96, 9), "boss": (160, 15),
}
ANIM_KINDS = list(ANIM_SPECS.keys())

FX_COLORS = {
    "steel": ("#d8dee8", "#9aa8bc"), "fire": ("#ffd166", "#ff7a2e"), "ice": ("#e0f7ff", "#7fd4ff"),
    "lightning": ("#fff6a8", "#ffe066"), "earth": ("#e0c080", "#a8844e"), "wind": ("#e8fff0", "#9ae6c0"),
    "water": ("#c8f0ff", "#4fb6f0"), "dark": ("#c08ae0", "#7a3fa8"), "light": ("#fff6d0", "#ffd870"),
    "nature": ("#d8f5a0", "#7fc85a"), "arcane": ("#e0d0ff", "#9a7aff"), "void": ("#c8a8ff", "#6a3fc8"),
}
FXC = {k: (hx(v[0]), hx(v[1])) for k, v in FX_COLORS.items()}


def _mm(row, f, kind=""):
    p = f * math.tau / 6.0
    sn, cs = math.sin(p), math.cos(p)
    m = dict(row=row, f=f, t=f / 6.0, sn=sn, cs=cs, bob=0.0, dy=0.0, dx=0.0, lean=6.0 * sn, stride=sn,
             glow=0.35 + 0.12 * sn, fx=0.0, fx_kind="", alpha=1.0, fall=0.0, tint=0.0, sw=0.0,
             rise=0.0, rush=0.0, open=0.0, dmg=0.0, rot=0.0)
    if row == "idle":
        # termo em cos: quebra a simetria do seno (6 quadros diferentes, nao 3)
        m["bob"] = 3 * sn + 1.5 * cs
    elif row == "walk":
        m["bob"] = -5 * abs(cs) + 2.0 * cs; m["lean"] = 4 + 2.5 * cs
    elif row == "run":
        m["bob"] = -10 * abs(sn) + 3.0 * cs; m["lean"] = 14 + 3.0 * cs
        m["stride"] = sn * 1.45 + 0.12 * cs; m["rush"] = 1.0
    elif row == "attack":
        m["lean"] = [10, 22, 26, 16, 8, 2][f]; m["dx"] = [0, 4, 16, 22, 10, 2][f]
        m["fx"] = [0.0, 0.2, 0.9, 1.0, 0.5, 0.0][f]; m["fx_kind"] = "hit"
    elif row == "special_attack":
        m["lean"] = [4, 0, -10, 20, 24, 12][f]; m["dx"] = [0, 0, 0, 10, 18, 6][f]
        m["fx"] = [0.0, 0.3, 0.5, 1.0, 0.9, 0.4][f]; m["fx_kind"] = "special"
    elif row == "hit":
        m["lean"] = [-22, -26, -18, -10, -4, 0][f]; m["dx"] = [-10, -14, -10, -6, -2, 0][f]
        m["tint"] = [0.0, 0.36, 0.36, 0.3, 0.14, 0.0][f]; m["fx"] = [0.0, 0.8, 0.6, 0.3, 0.0, 0.0][f]
        m["fx_kind"] = "impact"
    elif row == "stun":
        m["lean"] = 10 * sn; m["sw"] = 16 * sn; m["dy"] = 4; m["fx"] = 0.7; m["fx_kind"] = "dizzy"
    elif row == "death":
        m["fall"] = [24, 46, 66, 82, 90, 90][f]; m["alpha"] = [1, 1, 1, 1, 0.92, 0.8][f]
    elif row == "spawn":
        m["rise"] = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0][f]; m["alpha"] = [0.3, 0.45, 0.6, 0.75, 0.9, 1.0][f]
        m["open"] = 1.0 - f / 5.0; m["fx"] = 1.0 - f / 5.0; m["fx_kind"] = "summon"
    elif row == "skill":
        m["lean"] = [-6, -8, 6, 18, 14, 4][f]; m["fx"] = [0.2, 0.5, 0.8, 1.0, 0.8, 0.4][f]
        m["fx_kind"] = "skill"
    elif row == "intro":
        m["alpha"] = [0.0, 0.3, 0.6, 0.85, 1.0, 1.0][f]; m["dx"] = [-40, -24, -10, 0, 6, 0][f]
        m["fx"] = [0.2, 0.5, 0.8, 1.0, 0.7, 0.3][f]; m["fx_kind"] = "summon"
    elif row == "windup":
        m["lean"] = [-12, -16, -18, -14, 6, 22][f]; m["dx"] = [-8, -12, -14, -8, 6, 18][f]
        m["fx"] = [0.2, 0.4, 0.7, 0.9, 1.0, 0.8][f]; m["fx_kind"] = "charge"
    elif row == "special_a":
        m["lean"] = [0, 10, 22, 24, 14, 4][f]; m["dx"] = [0, 6, 12, 18, 12, 2][f]
        m["fx"] = [0.2, 0.6, 1.0, 1.0, 0.8, 0.4][f]; m["fx_kind"] = "big"
    elif row == "phase":
        m["lean"] = [-10, -14, -6, 8, 4, 0][f]; m["dy"] = [-10, -14, -8, 0, 0, 0][f]
        m["fx"] = [0.3, 0.7, 1.0, 0.9, 0.5, 0.2][f]; m["fx_kind"] = "burst"
    elif row == "fury":
        m["lean"] = [10, 14, 8, 16, 12, 6][f]; m["dx"] = 3 * abs(sn)
        m["fx"] = [0.5, 0.8, 1.0, 0.9, 1.0, 0.7][f]; m["fx_kind"] = "rage"
    elif row == "special_death":
        m["fall"] = [10, 26, 46, 68, 86, 92][f]; m["alpha"] = [1, 1, 0.95, 0.85, 0.6, 0.3][f]
        m["fx"] = [0.4, 0.8, 1.0, 0.9, 0.6, 0.2][f]; m["fx_kind"] = "burst"
    return m


# ------------------------------------------------------------------ helpers
def _limb(a, p0, deg, L, w0, w1, col):
    """Membro reto: deg 0 = para baixo, 90 = para frente (+x)."""
    r = math.radians(deg)
    p1 = (p0[0] + math.sin(r) * L, p0[1] + math.cos(r) * L)
    a.shaded_capsule(p0, p1, w0, w1, col)
    return p1


def _arm(a, sh, deg, bend, L1, L2, w0, w1, col):
    el = _limb(a, sh, deg, L1, w0, (w0 + w1) * 0.5, col)
    ha = _limb(a, el, deg + bend, L2, (w0 + w1) * 0.5, w1, col)
    return el, ha


def _claw(a, p, deg, L, col, n=3, spread=24, w=7):
    for i in range(n):
        d = deg + (i - (n - 1) / 2.0) * spread
        tip = _limb(a, p, d, L, w, 2.5, col)
        _ = tip


def _eye(a, x, y, r, col, glow=1.0, slit=False):
    if glow > 0:
        a.circle(x, y, r * 1.9, with_a(col, int(70 * glow)))
    a.ellipse(x, y, r * (0.8 if slit else 1.0), r, col)
    if slit:
        a.ellipse(x, y, r * 0.28, r * 0.92, (20, 12, 20, 255))
    else:
        a.circle(x - r * 0.3, y - r * 0.3, r * 0.3, (255, 255, 255, 230))


def _glow_dot(a, x, y, r, col, alpha=160):
    a.circle(x, y, r * 2.0, with_a(col, int(alpha * 0.28)))
    a.circle(x, y, r * 1.4, with_a(col, int(alpha * 0.55)))
    a.circle(x, y, r, col)


def _fx_cast(a, m, x, y, col, col2, kind=None, size=1.0, rnd=None):
    """Efeitos genericos de ataque/habilidade (desenhados sobre o corpo, sem o cobrir)."""
    k = m.get("fx_kind") if kind is None else kind
    fx = m.get("fx", 0.0)
    if k != "dizzy" and fx <= 0.01:
        return
    rnd = rnd or random.Random(7)
    if k in ("hit", "big"):
        r = (40 + 22 * fx) * size
        a.arc(x, y, r, -70, 50, with_a(col, int(235 * fx)), 10 * size)
        a.arc(x, y, r * 0.72, -40, 70, with_a(col2, int(210 * fx)), 6 * size)
        for i in range(5):
            ang = -1.1 + i * 0.55 + rnd.uniform(-0.1, 0.1)
            p0 = (x + math.cos(ang) * r * 0.5, y + math.sin(ang) * r * 0.5)
            p1 = (x + math.cos(ang) * r * (1.15 + 0.25 * fx), y + math.sin(ang) * r * (1.15 + 0.25 * fx))
            a.line([p0, p1], with_a(col, int(220 * fx)), 4 * size)
    elif k == "special":
        r = (34 + 34 * fx) * size
        a.ring(x, y, r, with_a(col, int(220 * fx)), 6 * size)
        a.ring(x, y, r * 0.62, with_a(col2, int(200 * fx)), 4 * size)
        for i in range(6):
            ang = i * math.tau / 6 + m["t"] * 3
            _glow_dot(a, x + math.cos(ang) * r, y + math.sin(ang) * r, 5 * size, col, 220)
    elif k == "skill":
        r = (30 + 26 * fx) * size
        a.ring(x, y, r, with_a(col2, int(210 * fx)), 5 * size)
        for i in range(3):
            ang = m["t"] * math.tau + i * math.tau / 3
            _glow_dot(a, x + math.cos(ang) * r * 0.8, y + math.sin(ang) * r * 0.8, 5 * size, col, 210)
    elif k == "charge":
        r = (60 - 30 * fx) * size
        a.ring(x, y, r, with_a(col, int(200 * fx + 60)), 4 * size)
        for i in range(4):
            ang = i * math.tau / 4 + 0.4
            _glow_dot(a, x + math.cos(ang) * r, y + math.sin(ang) * r, 5 * size * fx + 1, col2, 200)
        _glow_dot(a, x, y, 8 * fx * size + 2, col, 180)
    elif k in ("burst", "summon"):
        r = (30 + 60 * fx) * size
        a.ring(x, y, r, with_a(col, int(200 * fx)), 6 * size)
        if k == "burst":
            a.ring(x, y, r * 0.55, with_a(col2, int(180 * fx)), 4 * size)
            for i in range(8):
                ang = i * math.tau / 8
                a.line([(x + math.cos(ang) * r * 0.5, y + math.sin(ang) * r * 0.5),
                        (x + math.cos(ang) * r * 1.2, y + math.sin(ang) * r * 1.2)],
                       with_a(col, int(190 * fx)), 4 * size)
        else:
            a.poly([(x - 16 * size, y - 120 * size), (x + 16 * size, y - 120 * size),
                    (x + 26 * size, y), (x - 26 * size, y)], with_a(col, int(70 * fx)))
            a.line([(x, y - 130 * size), (x, y)], with_a(col2, int(160 * fx)), 5 * size)
    elif k == "rage":
        for i in range(5):
            ang = i * math.tau / 5 + m["t"] * 2
            px, py = x + math.cos(ang) * 46 * size, y + math.sin(ang) * 30 * size - 10
            a.poly([(px - 8 * size, py + 18 * size), (px + 8 * size, py + 18 * size), (px, py - 20 * fx * size)],
                   with_a(col if i % 2 else col2, int(200 * fx)))
    elif k == "impact":
        r = (18 + 26 * fx) * size
        a.ring(x, y, r, with_a(col, int(220 * fx)), 5 * size)
        for i in range(6):
            ang = i * math.tau / 6 + 0.3
            a.line([(x + math.cos(ang) * r * 0.7, y + math.sin(ang) * r * 0.7),
                    (x + math.cos(ang) * r * 1.35, y + math.sin(ang) * r * 1.35)], with_a(col2, int(220 * fx)), 4 * size)
    elif k == "dizzy":
        for i in range(3):
            ang = m["t"] * math.tau + i * math.tau / 3
            _glow_dot(a, x + math.cos(ang) * 30, y + math.sin(ang) * 10, 5, col, 230)
            a.polygon_rot(x + math.cos(ang) * 30, y + math.sin(ang) * 10, [(0, -11), (3, -3), (11, 0), (3, 3), (0, 11), (-3, 3), (-11, 0), (-3, -3)], col, 20)


def _finish_creature(art, m, out_size, scale, fxc):
    if m.get("fall", 0.0):
        art.fall(m["fall"])
    art.outlined((16, 12, 22, 255), 2)
    img = finish(art.img, out_size, m.get("alpha", 1.0))
    tk = m.get("tint", 0.0)
    if tk > 0.01:
        r, g, b, al = img.split()
        img = Image.merge("RGBA", (r.point(lambda v: min(255, int(v * (1 - tk) + 255 * tk))),
                                    g.point(lambda v: int(v * (1 - tk * 0.75))),
                                    b.point(lambda v: int(v * (1 - tk * 0.75))), al))
    return img


def _pivot_art(a, m, px=256.0, py=None):
    """Aplica agachamento/altura (spawn) deslocando a arte inteira para baixo."""
    rise = m.get("rise", 0.0)
    if rise < 0.999 and m.get("row") == "spawn":
        s = a.s
        cut = int((0.72 - 0.72 * rise) * a.size)
        out = Image.new("RGBA", (a.size, a.size), (0, 0, 0, 0))
        # recorta a parte visivel abaixo de uma linha que sobe
        src = a.img
        band = Image.new("RGBA", (a.size, a.size), (0, 0, 0, 0))
        band.alpha_composite(src, (0, 0))
        mask = Image.new("L", (a.size, a.size), 0)
        from PIL import ImageDraw as _ID
        _ID.Draw(mask).rectangle([0, int(a.size * (1.0 - max(0.05, rise * 0.92))), a.size, a.size], fill=255)
        band.putalpha(Image.composite(band.getchannel("A"), Image.new("L", (a.size, a.size), 0), mask))
        out.alpha_composite(band, (0, 0))
        a.img = out
        from PIL import ImageDraw as _ID2
        a.d = _ID2.Draw(a.img)


# ------------------------------------------------------------------ slime
def draw_slime(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]
    g, gd, hl = hx("#63c98a"), hx("#2c7f5c"), hx("#d8ffe4")
    w, h = 116.0, 96.0
    dy = m["bob"]; dx = m["dx"]
    mouth = 0.0; spit = 0.0
    if row == "idle":
        w += 9 * sn; h -= 9 * sn
    elif row == "walk":
        cs = m["cs"]
        dy = -14 * abs(sn) + 2 * cs; w += 12 * sn + 4 * cs; h -= 10 * abs(sn) - 3 * cs
    elif row == "run":
        cs = m["cs"]
        dy = -30 * abs(sn) + 3 * cs; w -= 14 * abs(sn) + 6 * cs; h += 16 * abs(sn) + 5 * cs; dx = 8
    elif row == "attack":
        w = [116, 140, 130, 100, 112, 118][f]; h = [96, 66, 72, 110, 96, 92][f]; dx = [0, -6, 2, 28, 16, 4][f]
        mouth = [0, 0, 0.4, 1.0, 0.6, 0.2][f]
    elif row == "special_attack":
        dy = [0, -18, -58, -44, -4, 0][f]; w = [116, 100, 92, 100, 150, 124][f]
        h = [96, 108, 118, 112, 68, 88][f]; dx = [0, 0, 4, 12, 22, 8][f]; mouth = 0.6
    elif row == "hit":
        w = [116, 136, 128, 120, 118, 116][f]; h = [96, 74, 80, 90, 94, 96][f]
    elif row == "stun":
        w = 138 + 6 * sn; h = 72 - 4 * sn; dy = 4
    elif row == "death":
        w = [130, 146, 164, 176, 182, 182][f]; h = [74, 48, 30, 20, 14, 12][f]
    elif row == "spawn":
        r = m["rise"]; w = 90 + 40 * r; h = 20 + 78 * r; dy = 0
    elif row == "skill":
        w = [116, 124, 112, 104, 112, 118][f]; h = [96, 92, 104, 110, 98, 94][f]; mouth = [0, 0.3, 0.8, 1.0, 0.8, 0.3][f]
        spit = [0, 0, 0.3, 0.7, 1.0, 0.5][f]
    cx = 256 + dx; cy = G - h * 0.5 + dy
    # sombra
    a.ellipse(cx, G + 4, w * 0.5, 10, (20, 16, 28, 70))
    a.ellipse(cx, cy, w * 0.5, h * 0.5, gd)
    a.ellipse(cx - 3, cy - 3, w * 0.5 - 8, h * 0.5 - 8, g)
    a.ellipse(cx - w * 0.17, cy - h * 0.2, w * 0.2, h * 0.16, with_a(hl, 150))
    # nucleo
    a.ellipse(cx + 6, cy + h * 0.1, w * 0.2, h * 0.22, with_a(gd, 150))
    ey = cy - h * 0.06; ex = cx + w * 0.2
    if row == "stun":
        for i in range(3):
            ang = m["t"] * math.tau + i * math.tau / 3
            _glow_dot(a, ex - 8 + math.cos(ang) * 22, ey - h * 0.42 + math.sin(ang) * 7, 5, hx("#fff0a0"), 230)
    else:
        _eye(a, ex - 16, ey, 8, hx("#fff6c0"), m["glow"])
        _eye(a, ex + 12, ey, 8, hx("#fff6c0"), m["glow"])
    if mouth > 0.05:
        a.ellipse(cx + w * 0.3, cy + h * 0.16, 16 * mouth, 9 * mouth, (30, 30, 46, 235))
    if row == "spawn":
        _fx_cast(a, m, cx, G - 8, hx("#c8ffd8"), hx("#63c98a"), "summon", 1.0)
    if row in ("attack", "special_attack", "special_a"):
        fx = m["fx"]
        for i in range(5):
            ang = -1.0 - i * 0.32
            px = cx + w * 0.4 + math.cos(ang) * (30 + 34 * fx); py = cy + math.sin(ang) * (22 + 24 * fx) - 6
            a.circle(px, py, 7 - i * 0.8, with_a(hx("#b8ffd0"), int(230 * max(fx, 0.3))))
    if row == "skill" and spit > 0.05:
        px = cx + 46 + spit * 78; py = cy - 6 - 10 * math.sin(spit * math.pi)
        _glow_dot(a, px, py, 9, hx("#9dff8a"), 240)
        a.circle(px - 4, py - 4, 3, (255, 255, 255, 200))
    _ = sn


# ------------------------------------------------------------------ wolf
def draw_wolf(a, m):
    G = GROUND; sn, cs = m["sn"], m["cs"]; st = m["stride"]; row = m["row"]; f = m["f"]
    # marrom quente para contrastar em matiz com o golem (cinza)
    fur, fd, bel = hx("#9a5a34"), hx("#4f2c18"), hx("#e8cfa8")
    cx = 244 + m["dx"]; cy = G - 132 + m["bob"] + m["dy"]
    ph = m["t"] * math.tau
    far = row in ("walk", "run"); sw = 30 if row == "walk" else 48
    if row == "attack":
        cx += [0, -16, 10, 34, 20, 4][f]; cy += [0, -8, 12, 4, 0, 0][f]
    elif row == "special_attack":
        cy += [0, -14, -22, 6, 10, 0][f]; cx += [0, -8, -14, 14, 30, 10][f]
    elif row == "run":
        cy += -8 * abs(sn)
    elif row == "stun":
        cy += 16; cx += 4 * sn
    elif row == "death":
        cy += [10, 24, 36, 44, 46, 46][f]
    # cauda
    wag = 16 * sn + (18 if row == "fury" else 0)
    tp = (cx - 72, cy - 10)
    tail = [tp, (tp[0] - 30, tp[1] - 16 + wag * 0.4), (tp[0] - 56, tp[1] - 30 - wag * 0.6), (tp[0] - 66, tp[1] - 18 - wag)]
    a.shaded_capsule(tp, tail[1], 34, 26, fd); a.shaded_capsule(tail[1], tail[2], 26, 16, fur); a.shaded_capsule(tail[2], tail[3], 16, 5, bel)
    # pernas traseiras (par escuro)
    for i, (hx_, sgn) in enumerate(((cx - 50, 0), (cx + 34, 1))):
        for layer in (0, 1):
            if layer == 0 and not far:
                continue
            col = fd if layer == 0 else fur
            if far:
                ang = math.sin(ph + (0 if layer == 0 else math.pi) + i * math.pi) * sw
            elif row == "attack" and i == 1:
                ang = [20, -40, -50, -30, 20, 12][f]
            elif row == "special_attack" and i == 1:
                ang = [10, -20, -40, 20, 30, 14][f]
            elif row == "hit":
                ang = [-24, -30, -16, -6, 0, 0][f]
            elif row == "stun":
                ang = 16
            else:
                ang = 4 * math.sin(ph + i) + 6
            top = (hx_ + (10 if layer else 0), cy + 14)
            mid = _limb(a, top, ang, 38, 28, 20, col)
            mid = _limb(a, mid, ang - 34 if far else ang + (14 if i == 1 and row == "attack" and f in (2, 3) else 0), 36, 20, 14, col)
            a.ellipse(mid[0] + 6, mid[1] + 3, 14, 8, bel if layer else fd)
    # tronco
    a.ellipse(cx, cy, 70, 42, fd)
    a.ellipse(cx - 2, cy - 4, 66, 36, fur)
    a.ellipse(cx + 24, cy - 14, 40, 24, light(fur, 0.12))
    a.ellipse(cx - 4, cy + 20, 48, 16, bel)
    # pelo do peito (pontas)
    for i in range(4):
        px = cx - 40 + i * 22
        a.poly([(px, cy + 18), (px + 10, cy + 34 + 4 * sn), (px + 20, cy + 18)], bel)
    # cabeca
    hdx = cx + 64 + [0, -8, 6, 22, 12, 4][f] if row == "attack" else cx + 64
    hdy = cy - 34 - [0, 4, -4, 6, 2, 0][f] if row == "attack" else cy - 34
    if row in ("special_attack", "skill"):
        hdy = cy - 40 - [0, 8, 20, 12, 6, 2][f]; hdx = cx + [62, 58, 54, 66, 76, 68][f]
    if row == "stun":
        hdx = cx + 56; hdy = cy + 6
    # orelhas
    a.poly([(hdx - 20, hdy - 26), (hdx - 14, hdy - 62), (hdx + 2, hdy - 32)], fd)
    a.poly([(hdx + 2, hdy - 28), (hdx + 16, hdy - 60), (hdx + 26, hdy - 26)], fur)
    a.poly([(hdx - 10, hdy - 34), (hdx - 10, hdy - 52), (hdx - 2, hdy - 34)], hx("#d98a8a"))
    # cranio + focinho
    a.ellipse(hdx, hdy, 36, 32, fd)
    a.ellipse(hdx + 2, hdy - 2, 32, 28, fur)
    a.poly([(hdx + 20, hdy - 10), (hdx + 62, hdy - 2), (hdx + 60, hdy + 12), (hdx + 18, hdy + 16)], fur)
    a.ellipse(hdx + 58, hdy + 4, 9, 8, (24, 22, 30, 255))
    # mandibula aberta
    jaw = 0
    if row in ("attack", "special_attack", "skill"):
        jaw = [4, 12, 20, 18, 10, 4][f]
    a.poly([(hdx + 18, hdy + 14), (hdx + 60, hdy + 12), (hdx + 56, hdy + 20 + jaw), (hdx + 22, hdy + 24 + jaw)], fd)
    for i in range(4):
        tx = hdx + 30 + i * 8
        a.poly([(tx, hdy + 12), (tx + 4, hdy + 22), (tx + 8, hdy + 12)], (245, 240, 228, 255))
        if jaw > 4:
            a.poly([(tx, hdy + 20 + jaw), (tx + 4, hdy + 10 + jaw), (tx + 8, hdy + 20 + jaw)], (245, 240, 228, 255))
    # olho
    if row == "stun":
        a.line([(hdx + 6, hdy - 8), (hdx + 18, hdy), (hdx + 6, hdy + 6)], (20, 20, 28, 255), 3)
    else:
        _eye(a, hdx + 12, hdy - 6, 5.5, hx("#ffd24a") if row not in ("fury", "rage") else hx("#ff5a3a"), m["glow"] * 1.4, slit=True)
    # pernas dianteiras
    for i, (hx_, layer) in enumerate(((cx + 34, 0), (cx + 48, 1))):
        col = fd if layer == 0 else fur
        if far:
            ang = math.sin(ph + (math.pi if layer == 0 else 0)) * sw
        elif row == "attack":
            ang = [-10, -46, -54, -16, 14, 8][f] if layer else [10, -30, -40, 0, 24, 12][f]
        elif row == "special_attack":
            ang = [-10, -36, -50, 16, 30, 16][f] if layer else [8, -24, -34, 22, 34, 18][f]
        elif row == "hit":
            ang = [-30, -38, -18, -6, 0, 0][f]
        elif row == "stun":
            ang = 14
        else:
            ang = 5 * math.sin(ph + i) + 4
        top = (hx_, cy + 16)
        mid = _limb(a, top, ang, 40, 30, 22, col)
        mid = _limb(a, mid, ang + (10 if layer else -6), 38, 22, 15, col)
        a.ellipse(mid[0] + 6, mid[1] + 3, 15, 9, bel if layer else fd)
        for k in range(3):
            a.poly([(mid[0] + 10, mid[1] + 2), (mid[0] + 22, mid[1] + 4 + k * 4), (mid[0] + 12, mid[1] + 8)], (235, 232, 220, 255))
    # efeitos
    fx, fc = FXC["ice"]
    if row in ("attack", "special_attack", "special_a"):
        _fx_cast(a, m, hdx + 58, hdy + 6, fc, fx, "hit" if row == "attack" else "big", 0.95)
    elif row == "skill":
        for i in range(3):
            r = 26 + i * 16 + 30 * m["fx"]
            a.arc(hdx + 50, hdy + 4, r, -46, 46, with_a(fx, int(220 * m["fx"])), 6)
        _fx_cast(a, m, hdx + 60, hdy + 4, fx, fc, "skill", 0.75)
    elif row == "phase":
        _fx_cast(a, m, cx, cy - 20, hx("#d8e8ff"), hx("#7fb8ff"), "burst", 1.1)
    elif row == "fury":
        _fx_cast(a, m, cx, cy - 30, hx("#ffd166"), hx("#ff6a2e"), "rage", 1.0)
    else:
        _fx_cast(a, m, hdx + 40, hdy, fx, fc, None, 0.8)


_pivot_art_tag = None


def _blade(a, hand, deg, L, blade, edge, guard=None, w=13, hilt=22):
    """Lamina reta: deg 0 = para cima, 90 = para frente (+x). Retorna a ponta."""
    r = math.radians(deg); ux, uy = math.sin(r), -math.cos(r); vx, vy = math.cos(r), math.sin(r)
    def P(l, s=0.0):
        return (hand[0] + ux * l + vx * s, hand[1] + uy * l + vy * s)
    tip = P(L)
    a.poly([P(hilt, -w / 2), P(L - w * 1.6, -w / 2), tip, P(L - w * 1.6, w / 2), P(hilt, w / 2)], blade)
    a.poly([P(hilt, -w / 2), P(L - w * 1.6, -w / 2), tip, P(L - w * 1.6, -w / 2 + max(2.0, w * 0.22)), P(hilt, -w / 2 + max(2.0, w * 0.22))], edge)
    if guard:
        a.capsule(P(hilt, -w * 1.3), P(hilt, w * 1.3), w * 0.42, w * 0.42, guard)
    a.capsule(P(hilt, 0), P(-hilt * 0.55, 0), w * 0.5, w * 0.42, hx("#4f3322"))
    a.circle(P(hilt, 0)[0], P(hilt, 0)[1], w * 0.5, guard or hx("#4f3322"))
    return tip


def _axe(a, hand, deg, L, blade, edge, wood, big=1.0):
    r = math.radians(deg); ux, uy = math.sin(r), -math.cos(r); vx, vy = math.cos(r), math.sin(r)
    def P(l, s=0.0):
        return (hand[0] + ux * l + vx * s, hand[1] + uy * l + vy * s)
    a.capsule(P(-L * 0.32, 0), P(L, 0), 10 * big, 9 * big, dark(wood, 0.75))
    a.capsule(P(-L * 0.34, 0), P(L - 2, 0), 8 * big, 7 * big, wood)
    a.poly([P(L - 40 * big, 3), P(L - 30 * big, 48 * big), P(L - 2 * big, 62 * big), P(L + 12 * big, 32 * big), P(L + 14 * big, 2), P(L + 2, 0)], blade)
    a.poly([P(L - 2 * big, 62 * big), P(L + 12 * big, 32 * big), P(L + 14 * big, 2), P(L + 6, 4), P(L + 5 * big, 32 * big), P(L - 9 * big, 55 * big)], edge)
    a.rect(P(L - 16 * big, -7)[0], P(L - 16 * big, -7)[1], P(L - 8 * big, 7)[0], P(L - 8 * big, 7)[1], dark(wood, 0.7), 3)
    return P(L - 10 * big, 44 * big)


# ------------------------------------------------------------------ esqueleto
def draw_skeleton(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    bone, bd, rust = hx("#e8e2d0"), hx("#8f8876"), hx("#8a5a3a")
    cx = 254 + m["dx"] - lean * 0.5
    hip_y = G - 112 + m["bob"] + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    for front, off in ((False, -13), (True, 13)):
        if row in ("walk", "run"):
            ang = (26 if row == "walk" else 40) * st * (1 if front else -1)
        elif atk:
            ang = (24 if front else -22) + [0, 4, 10, 8, 4, 0][f]
        elif row == "stun":
            ang = 12 if front else -10
        else:
            ang = 8 if front else -6
        kn = _limb(a, (cx + off, hip_y), ang, 56, 14, 11, bd)
        a.circle(kn[0], kn[1], 8, bone); a.circle(kn[0], kn[1], 4, bd)
        ft = _limb(a, kn, ang + (-20 if front else 16), 54, 11, 9, bone)
        a.ellipse(ft[0] + 8, ft[1] + 3, 16, 7, bone)
    # pelve e coluna
    a.ellipse(cx, hip_y - 4, 30, 16, bd); a.ellipse(cx, hip_y - 6, 25, 11, bone)
    sh = (cx + lean * 1.0 + 6, hip_y - 98)
    a.capsule((cx, hip_y - 8), sh, 14, 12, bd)
    a.capsule((cx - 2, hip_y - 8), sh, 9, 8, bone)
    # costelas
    for i in range(4):
        ry = sh[1] + 22 + i * 12
        rw = 35 - i * 2
        a.ellipse(cx + 5 + lean * 0.4, ry, rw, 8, bd)
        a.ellipse(cx + 5 + lean * 0.4, ry - 1.5, rw - 4, 5, bone)
        a.ellipse(cx + 5 + lean * 0.4, ry + 1.5, rw - 13, 3, (84, 74, 66, 220))
    # escudo redondo (braco de tras)
    shb = (sh[0] - 30, sh[1] + 12)
    _, hb = _arm(a, shb, -24 + 8 * sn, 56, 44, 42, 15, 12, bd)
    a.circle(hb[0] - 2, hb[1] + 6, 38, hx("#4a3524")); a.circle(hb[0] - 4, hb[1] + 4, 34, hx("#7a5a36"))
    a.ring(hb[0] - 4, hb[1] + 4, 23, hx("#5a4028"), 4); a.circle(hb[0] - 4, hb[1] + 4, 11, rust)
    a.line([(hb[0] - 20, hb[1] - 16), (hb[0] + 12, hb[1] + 18)], hx("#5a4028"), 3)
    # braco da espada
    if atk:
        ad, ab = [(-118, 56), (-150, 40), (58, 10), (102, 0), (80, 10), (40, 30)][f]
    elif row in ("skill", "windup"):
        ad, ab = [(-128, 40), (-140, 30), (-116, 40), (86, 6), (104, 0), (90, 10)][f]
    elif row == "hit":
        ad, ab = [-42 + 10 * f, 30]
    elif row == "run":
        ad, ab = 42 + 30 * sn, 30
    elif row == "walk":
        ad, ab = 20 - 24 * sn, 28
    elif row == "stun":
        ad, ab = 6, 20
    else:
        ad, ab = 18 + 8 * sn, 36
    sha = (sh[0] + 24, sh[1] + 10)
    _, ha = _arm(a, sha, ad, ab, 46, 44, 16, 13, bone)
    wd = 4
    if atk:
        wd = [-36, -64, 66, 110, 86, 46][f]
    elif row in ("skill", "windup"):
        wd = [-26, -34, -16, 22, 12, 2][f]
    elif row == "run":
        wd = 34
    elif row == "hit":
        wd = -30
    tip = _blade(a, ha, wd, 96, hx("#c8ccd4"), hx("#f0f2f6"), rust, 15, 20)
    # cranio
    hd = (sh[0] + 8 + lean * 0.8, sh[1] - 38)
    if row == "stun":
        hd = (hd[0] + 9 * sn, hd[1] + 7 + 3 * m["cs"])
    a.ellipse(hd[0], hd[1], 32, 31, bd); a.ellipse(hd[0] - 1, hd[1] - 2, 29, 28, bone)
    a.rect(hd[0] - 16, hd[1] + 16, hd[0] + 24, hd[1] + 36, bone, 6)
    for i in range(4):
        tx = hd[0] - 6 + i * 8
        a.line([(tx, hd[1] + 26), (tx, hd[1] + 36)], bd, 2.4)
    a.line([(hd[0] - 8, hd[1] + 27), (hd[0] + 22, hd[1] + 27)], bd, 2.4)
    for ex in (hd[0] - 3, hd[0] + 18):
        a.ellipse(ex, hd[1] - 3, 8.5, 10, (18, 14, 22, 255))
        _glow_dot(a, ex + 2, hd[1] - 2, 3.6, hx("#ff5a3a"), int(180 * m["glow"] + 50))
    a.poly([(hd[0] + 7, hd[1] + 2), (hd[0] + 11, hd[1] + 11), (hd[0] + 15, hd[1] + 2)], (30, 24, 30, 255))
    if row in ("attack", "special_attack", "special_a"):
        fx1, fx2 = FXC["steel"] if row == "attack" else FXC["dark"]
        _fx_cast(a, m, tip[0], tip[1], fx1, fx2, "hit" if row == "attack" else "big", 0.95)
    elif row == "skill":
        _glow_dot(a, tip[0], tip[1] - 4, 11, hx("#8aff9a"), 220)
        _fx_cast(a, m, tip[0], tip[1] - 4, hx("#8aff9a"), hx("#3fa86a"), "skill", 0.8)
    elif row == "windup":
        _fx_cast(a, m, tip[0], tip[1], hx("#8aff9a"), hx("#3fa86a"), "charge", 0.8)
    elif row in ("stun", "hit", "phase"):
        _fx_cast(a, m, hd[0], hd[1] - 8, hx("#fff0a0") if row == "stun" else hx("#c8a8ff"), hx("#7a4ac8"), None, 0.8)
    else:
        _fx_cast(a, m, hd[0] + 12, hd[1] - 6, *FXC["dark"], None, 0.75)


# ------------------------------------------------------------------ goblin
def draw_goblin(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    g, gd, gd2 = hx("#7fb645"), hx("#3f6a22"), hx("#5a8a30")
    lea, lea2 = hx("#8a6440"), hx("#4f3924")
    cx = 254 + m["dx"] - lean * 0.45
    hip_y = G - 98 + m["bob"] + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    for front, off in ((False, -11), (True, 11)):
        if row in ("walk", "run"):
            ang = (34 if row == "walk" else 52) * st * (1 if front else -1)
        elif atk:
            ang = (30 if front else -26) + [0, 6, 10, 8, 4, 0][f]
        elif row == "stun":
            ang = 12 if front else -10
        else:
            ang = 12 if front else -8
        kn = _limb(a, (cx + off, hip_y), ang, 44, 28, 21, gd)
        ft = _limb(a, kn, ang + (-36 if front else 22), 40, 21, 16, gd2)
        a.ellipse(ft[0] + 8, ft[1] + 2, 18, 8, lea)
    a.ellipse(cx, hip_y - 30, 43, 48, gd); a.ellipse(cx - 3, hip_y - 33, 39, 43, g)
    a.ellipse(cx - 12, hip_y - 44, 20, 24, light(g, 0.2))
    a.poly([(cx - 38, hip_y + 4), (cx + 38, hip_y + 4), (cx + 30, hip_y + 32), (cx + 12, hip_y + 20), (cx - 6, hip_y + 34), (cx - 26, hip_y + 24)], lea2)
    a.rect(cx - 39, hip_y - 2, cx + 39, hip_y + 9, lea, 4)
    a.circle(cx + 8, hip_y + 3, 6, hx("#d8b060"))
    shb = (cx - 30, hip_y - 66)
    _, hb = _arm(a, shb, -34 + 16 * sn, 44, 42, 40, 24, 17, gd)
    _blade(a, hb, 150, 48, hx("#c8ced8"), hx("#f0f3f8"), lea, 10, 10)
    hd = (cx + 10 + lean * 0.9, hip_y - 100)
    if row == "stun":
        hd = (hd[0] + 6 * sn, hd[1] + 4 + 2 * m["cs"])
    a.poly([(hd[0] - 24, hd[1] - 10), (hd[0] - 86, hd[1] - 32), (hd[0] - 28, hd[1] + 14)], gd)
    a.poly([(hd[0] - 30, hd[1] - 8), (hd[0] - 72, hd[1] - 25), (hd[0] - 32, hd[1] + 6)], hx("#b86a6a"))
    a.poly([(hd[0] + 22, hd[1] - 16), (hd[0] + 64, hd[1] - 46), (hd[0] + 36, hd[1] + 2)], g)
    a.poly([(hd[0] + 28, hd[1] - 18), (hd[0] + 57, hd[1] - 38), (hd[0] + 36, hd[1] - 6)], hx("#b86a6a"))
    a.ellipse(hd[0], hd[1], 40, 36, gd); a.ellipse(hd[0] + 2, hd[1] - 2, 37, 33, g)
    a.ellipse(hd[0] - 8, hd[1] - 16, 18, 12, light(g, 0.22))
    a.poly([(hd[0] + 22, hd[1] - 4), (hd[0] + 48, hd[1] + 9), (hd[0] + 22, hd[1] + 12)], gd2)
    for ex in (hd[0] + 6, hd[0] + 28):
        if row == "stun":
            a.line([(ex - 6, hd[1] - 10), (ex, hd[1] - 4), (ex + 6, hd[1] - 10)], (30, 24, 30, 255), 3)
        else:
            _eye(a, ex, hd[1] - 8, 8, hx("#ffe14a"), m["glow"] * 1.3, slit=True)
    op = [4, 4, 12, 18, 10, 4][f] if atk else 3
    a.ellipse(hd[0] + 20, hd[1] + 18 + op * 0.3, 18, 5 + op * 0.3, (40, 20, 24, 255))
    a.poly([(hd[0] + 8, hd[1] + 15), (hd[0] + 12, hd[1] + 28), (hd[0] + 16, hd[1] + 15)], (250, 245, 230, 255))
    a.poly([(hd[0] + 26, hd[1] + 15), (hd[0] + 30, hd[1] + 26), (hd[0] + 34, hd[1] + 15)], (250, 245, 230, 255))
    sha = (cx + 26, hip_y - 62)
    if atk:
        ad, ab = [(-110, 50), (-140, 40), (56, 10), (100, 0), (78, 10), (38, 30)][f]
    elif row == "skill":
        ad, ab = [(-60, 50), (-84, 40), (-40, 50), (60, 16), (84, 6), (62, 20)][f]
    elif row == "hit":
        ad, ab = [-30, 20]
    elif row == "run":
        ad, ab = 46 + 30 * sn, 28
    elif row == "walk":
        ad, ab = 18 - 24 * sn, 30
    else:
        ad, ab = 22 + 8 * sn, 40
    _, ha = _arm(a, sha, ad, ab, 40, 38, 26, 19, g)
    wd = 10
    if atk:
        wd = [-40, -70, 64, 108, 84, 46][f]
    elif row == "skill":
        wd = [-70, -84, -50, 24, 66, 52][f]
    elif row == "run":
        wd = 40
    elif row == "hit":
        wd = -40
    tip = _blade(a, ha, wd, 54, hx("#c8ced8"), hx("#f0f3f8"), lea, 12, 10)
    if row == "skill":
        fx1, fx2 = FXC["fire"]
        if m["fx"] > 0.45:
            px = ha[0] + 30 + 44 * m["fx"]; py = ha[1] - 8
            _glow_dot(a, px, py, 11, fx1, 230); a.circle(px - 3, py - 3, 4, fx2)
        _fx_cast(a, m, ha[0], ha[1], fx1, fx2, "skill", 0.8)
    elif atk:
        _fx_cast(a, m, tip[0] + 4, tip[1] + 4, *FXC["steel"], "hit" if row == "attack" else "big", 0.85)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 48, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.0)
    else:
        _fx_cast(a, m, hd[0] + 16, hd[1] + 4, *FXC["earth"], None, 0.7)


# ------------------------------------------------------------------ orc
def draw_orc(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    g, gd, gd2 = hx("#5e8f48"), hx("#2f5226"), hx("#4a7a38")
    iron = hx("#5a606c"); wood = hx("#6a4a2c"); steel, edge = hx("#c4cbd6"), hx("#eef2f8")
    cx = 250 + m["dx"] - lean * 0.5
    hip_y = G - 122 + m["bob"] + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    for front, off in ((False, -20), (True, 20)):
        if row in ("walk", "run"):
            ang = (26 if row == "walk" else 40) * st * (1 if front else -1)
        elif atk:
            ang = (26 if front else -24) + [0, 4, 10, 8, 4, 0][f]
        elif row == "stun":
            ang = 12 if front else -10
        else:
            ang = 14 if front else -12
        kn = _limb(a, (cx + off, hip_y), ang, 54, 42, 34, gd2)
        a.ellipse(kn[0], kn[1], 18, 16, iron); a.ellipse(kn[0] - 3, kn[1] - 3, 11, 9, hx("#77808f"))
        ft = _limb(a, kn, ang + (-22 if front else 14), 52, 34, 26, gd)
        a.ellipse(ft[0] + 8, ft[1] + 4, 26, 12, hx("#3a2c22"))
        a.rect(ft[0] - 8, ft[1] - 12, ft[0] + 28, ft[1] - 2, iron, 3)
    a.ellipse(cx, hip_y - 42, 58, 62, gd); a.ellipse(cx - 3, hip_y - 46, 53, 56, g)
    a.ellipse(cx - 16, hip_y - 62, 26, 30, light(g, 0.16))
    # cinto, fivela e tanga de couro
    a.rect(cx - 52, hip_y - 8, cx + 52, hip_y + 12, hx("#3a2a20"), 6)
    a.rect(cx - 17, hip_y - 6, cx + 17, hip_y + 10, hx("#b08a44"), 4)
    a.circle(cx, hip_y + 2, 8, hx("#d8b060"))
    a.poly([(cx - 42, hip_y + 8), (cx + 42, hip_y + 8), (cx + 34, hip_y + 46), (cx + 10, hip_y + 32), (cx - 12, hip_y + 48), (cx - 36, hip_y + 34)], hx("#4a3626"))
    # ombreira de ferro
    a.ellipse(cx - 46, hip_y - 92, 31, 25, iron); a.ellipse(cx - 46, hip_y - 96, 24, 17, hx("#7a828f"))
    for k in range(3):
        a.circle(cx - 62 + k * 16, hip_y - 84, 4, hx("#c8ced8"))
    # cabeca com mandibula prognata
    hd = (cx + 12 + lean * 0.9, hip_y - 132)
    if row == "stun":
        hd = (hd[0] + 8 * sn, hd[1] + 6 + 2 * m["cs"])
    a.poly([(hd[0] - 12, hd[1] - 32), (hd[0] + 4, hd[1] - 54), (hd[0] + 14, hd[1] - 30)], gd)
    a.ellipse(hd[0], hd[1], 38, 36, gd); a.ellipse(hd[0], hd[1] - 2, 35, 33, g)
    a.ellipse(hd[0] - 12, hd[1] - 18, 16, 10, light(g, 0.2))
    op = [2, 2, 10, 16, 8, 2][f] if atk else 2
    a.ellipse(hd[0] + 10, hd[1] + 24 + op * 0.4, 29, 14, gd2)
    a.ellipse(hd[0] + 10, hd[1] + 21 + op * 0.4, 25, 10, g)
    a.ellipse(hd[0] + 14, hd[1] + 15 + op * 0.5, 21, 4 + op * 0.5, (40, 18, 22, 255))
    for px in (hd[0] + 2, hd[0] + 26):
        a.poly([(px, hd[1] + 13), (px + 4, hd[1] - 9), (px + 9, hd[1] + 13)], (250, 244, 228, 255))
    a.poly([(hd[0] + 14, hd[1] - 8), (hd[0] + 27, hd[1] + 6), (hd[0] + 14, hd[1] + 8)], gd2)
    for ex in (hd[0] + 1, hd[0] + 24):
        a.ellipse(ex, hd[1] - 14, 13, 8, gd)
        if row == "stun":
            a.line([(ex - 7, hd[1] - 6), (ex, hd[1]), (ex + 7, hd[1] - 6)], (30, 20, 24, 255), 3.5)
        else:
            _eye(a, ex, hd[1] - 5, 6, hx("#ffb03a") if row not in ("fury",) else hx("#ff4a2a"), m["glow"] * 1.3)
    # braco de tras (punho cerrado)
    shb = (cx - 44, hip_y - 80)
    ah = [-28 + 12 * sn, 50] if not atk else [-60, 60]
    _, hb = _arm(a, shb, ah[0], ah[1], 52, 48, 40, 30, gd)
    a.circle(hb[0], hb[1], 20, gd2); a.circle(hb[0] - 4, hb[1] - 4, 12, g)
    for k in range(3):
        a.line([(hb[0] + 2 + k * 7, hb[1] + 10), (hb[0] + 4 + k * 7, hb[1] + 20)], (225, 220, 206, 255), 4)
    # braco do machado
    sha = (cx + 36, hip_y - 78)
    if atk:
        ad, ab = [(-116, 50), (-150, 36), (56, 8), (102, 0), (78, 10), (40, 28)][f]
    elif row in ("skill", "windup"):
        ad = [-120, -132, -100, 96, 106, 90][f]; ab = [36, 30, 34, 6, 0, 8][f]
    elif row == "hit":
        ad, ab = [-31 + 10 * f, 26]
    elif row == "run":
        ad, ab = 30 + 30 * sn, 40
    elif row == "walk":
        ad, ab = 14 - 22 * sn, 40
    elif row == "stun":
        ad, ab = 8, 20
    else:
        ad, ab = 16 + 8 * sn, 42
    _, ha = _arm(a, sha, ad, ab, 54, 50, 42, 32, g)
    a.circle(ha[0], ha[1], 21, gd2); a.circle(ha[0] - 4, ha[1] - 4, 12, g)
    wd = 8
    if atk:
        wd = [-40, -70, 62, 106, 82, 44][f]
    elif row in ("skill", "windup"):
        wd = [-30, -50, -30, 24, 18, 10][f]
    elif row == "run":
        wd = 24
    elif row == "hit":
        wd = -34
    tip = _axe(a, ha, wd, 152, steel, edge, wood, 1.15)
    fx1, fx2 = FXC["earth"]
    if atk:
        _fx_cast(a, m, tip[0], tip[1], hx("#f0d8b0") if row == "attack" else fx1, fx2, "hit" if row == "attack" else "big", 1.1)
    elif row in ("skill", "windup"):
        _fx_cast(a, m, tip[0], tip[1], fx1, fx2, "skill" if row == "skill" else "charge", 1.0)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 56, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.1)
    elif row == "fury":
        _fx_cast(a, m, cx, hip_y - 60, hx("#ffb03a"), hx("#d84a2a"), "rage", 1.25)
    else:
        _fx_cast(a, m, hd[0] + 18, hd[1] + 10, fx1, fx2, None, 0.9)


# ------------------------------------------------------------------ zumbi
def draw_zombie(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    sk, skd, cl, cld = hx("#93a67e"), hx("#55664a"), hx("#4f5f72"), hx("#2f3a48")
    cx = 250 + m["dx"] - lean * 0.5
    hip_y = G - 110 + m["bob"] + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    for front, off in ((False, -15), (True, 15)):
        if row in ("walk", "run"):
            ang = (22 if row == "walk" else 34) * st * (1 if front else -1)
        elif atk:
            ang = (24 if front else -18) + [0, 4, 8, 8, 4, 0][f]
        elif row == "stun":
            ang = 12 if front else -12
        else:
            ang = 10 if front else -5
        kn = _limb(a, (cx + off, hip_y), ang, 52, 30, 24, cld if front else skd)
        if front:
            a.ellipse(kn[0], kn[1], 15, 13, skd); a.ellipse(kn[0] + 2, kn[1] - 3, 7, 6, sk)
        ft = _limb(a, kn, ang + (14 if front else -12), 52, 24, 19, skd)
        if front:
            a.ellipse(ft[0] + 4, ft[1] + 1, 11, 9, sk)
        a.ellipse(ft[0] + 9, ft[1] + 5, 21, 9, hx("#3a3632"))
    # tronco curvado
    sh = (cx + 24 + lean * 1.1, hip_y - 86)
    a.poly([(cx - 34, hip_y + 4), (cx + 36, hip_y + 4), (sh[0] + 30, sh[1] - 8), (sh[0] - 30, sh[1] - 4)], cld)
    a.poly([(cx - 30, hip_y - 2), (cx + 30, hip_y - 2), (sh[0] + 25, sh[1] - 6), (sh[0] - 24, sh[1] - 4)], cl)
    a.poly([(cx - 12, hip_y + 4), (cx - 2, hip_y + 4), (cx - 8, hip_y + 30)], cld)
    a.poly([(cx + 18, hip_y + 4), (cx + 29, hip_y + 4), (cx + 23, hip_y + 24)], cld)
    # ferida com costelas expostas
    a.poly([(sh[0] - 20, sh[1] - 4), (sh[0] - 2, sh[1] - 10), (sh[0] - 6, sh[1] + 14), (sh[0] - 22, sh[1] + 10)], (110, 28, 34, 255))
    for k in range(3):
        a.line([(sh[0] - 18 + k * 5, sh[1] - 7), (sh[0] - 19 + k * 5, sh[1] + 11)], (232, 226, 208, 255), 4)
    # bracos esticados para frente
    for layer in (0, 1):
        shp = (sh[0] - 12 + layer * 22, sh[1] - 8 + layer * 10)
        if atk:
            ad, ab = [(-30, 60), (-50, 50), (50, 20), (78, 10), (70, 12), (30, 30)][f]
        elif row == "hit":
            ad, ab = -20, 30
        elif row == "stun":
            ad, ab = 20, 10
        elif row == "run":
            ad, ab = 58 + 16 * sn, 16
        else:
            ad, ab = 66 + 8 * sn, 12 + 6 * layer
        col = sk if layer else skd
        el, ha = _arm(a, shp, ad, ab, 44, 44, 28 if layer else 23, 22, col)
        a.circle(ha[0], ha[1], 14, col)
        for k in range(3):
            _claw(a, (ha[0] + 7, ha[1] + (k - 1) * 6), 96 + (k - 1) * 22, 19, (222, 216, 198, 255), 1, 0, 6)
        if layer == 0:
            a.ellipse(el[0], el[1], 10, 10, (232, 226, 208, 255)); a.ellipse(el[0] + 4, el[1] - 3, 5, 5, sk)
    # cabeca pende para frente
    hd = (sh[0] + 12 + lean * 0.8, sh[1] - 28)
    if row == "stun":
        hd = (hd[0] + 8 * sn, hd[1] + 6 + 2 * m["cs"])
    a.ellipse(hd[0], hd[1], 34, 34, skd); a.ellipse(hd[0] + 2, hd[1] - 2, 32, 31, sk)
    a.poly([(hd[0] - 27, hd[1] - 12), (hd[0] - 12, hd[1] - 34), (hd[0] - 2, hd[1] - 18), (hd[0] - 14, hd[1] - 8)], hx("#2e3628"))
    a.line([(hd[0] - 4, hd[1] - 24), (hd[0] + 6, hd[1] - 12)], (110, 28, 34, 255), 4)
    if row == "stun":
        for ex in (hd[0] + 10, hd[0] + 26):
            a.line([(ex - 5, hd[1] - 9), (ex, hd[1] - 4), (ex + 5, hd[1] - 9)], (30, 24, 30, 255), 3)
    else:
        _eye(a, hd[0] + 10, hd[1] - 5, 7, hx("#ffe14a"), m["glow"] * 1.4)
        _eye(a, hd[0] + 26, hd[1] - 3, 4.5, hx("#ffe14a"), m["glow"] * 1.4)
    op = [4, 4, 12, 18, 10, 4][f] if atk else 5
    a.ellipse(hd[0] + 18, hd[1] + 16 + op * 0.3, 16, 5 + op * 0.4, (40, 22, 26, 255))
    for k in range(3):
        a.rect(hd[0] + 6 + k * 9, hd[1] + 11 + op * 0.3, hd[0] + 11 + k * 9, hd[1] + 17 + op * 0.3, (236, 228, 210, 255))
    a.line([(hd[0] + 22, hd[1] + 22 + op * 0.3), (hd[0] + 24, hd[1] + 34 + op * 0.6)], (140, 200, 110, 210), 3)
    if atk:
        _fx_cast(a, m, hd[0] + 48, hd[1] + 10, hx("#b8e07a"), hx("#5a9a3a"), "hit" if row == "attack" else "big", 0.95)
    elif row == "skill":
        _fx_cast(a, m, hd[0] + 30, hd[1] - 8, hx("#b8e07a"), hx("#5a9a3a"), "skill", 0.9)
    else:
        _fx_cast(a, m, hd[0] + 16, hd[1] - 4, *FXC["nature"], None, 0.8)


# ------------------------------------------------------------------ aranha gigante
def draw_spider(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    # ambar/marrom para contrastar em matiz com o chefe (violeta)
    bd, body, mark = hx("#3a2a12"), hx("#8a5a1e"), hx("#ffe066")
    legc, legd, eyec = hx("#9a6a1e"), hx("#4a3010"), hx("#9ae8ff")
    atk = row in ("attack", "special_attack", "special_a", "skill")
    cx = 250 + m["dx"] - lean * 0.4
    cy = G - 96 + m["bob"] + m["dy"]
    if row == "attack":
        cy += [0, 8, -12, -6, 2, 0][f]
    elif row == "special_attack":
        cy += [0, -6, -16, -8, 4, 0][f]
    elif row == "stun":
        cy += 14
    elif row == "run":
        cy += -6 * abs(sn)

    def leg(hip, foot, lift, col, w):
        kx = (hip[0] + foot[0]) * 0.5
        ky = min(hip[1], foot[1]) - 48 - lift
        a.shaded_capsule(hip, (kx, ky), w, w * 0.76, col)
        a.capsule((kx, ky), foot, w * 0.76, 3.0, col)
        a.circle(kx, ky, w * 0.42, col)

    for side in (-1, 1):
        for i in range(4):
            col = legd if side == -1 else legc
            hip = (cx + [-30, -4, 18, 36][i], cy + 6 + side * 3)
            bx = [-124, -68, 62, 122][i]
            fy = G - 4 + side * 3
            fx_ = cx + bx + (12 if side == 1 else -10)
            lift = 0.0
            if row in ("walk", "run"):
                sw = (18 if row == "walk" else 30) * st
                fx_ += sw * (1 if i % 2 == 0 else -1) * (1 if side == 1 else -1) * 0.7
                lift = max(0.0, math.sin(ph + i * 1.3 + (0 if side == 1 else 0.5))) * (8 if row == "walk" else 16)
            if atk and i >= 2:
                fx_ += [0, -14, 26, 34, 16, 4][f]; fy -= [0, 26, 54, 48, 16, 0][f]; lift = [0, 14, 30, 26, 8, 0][f]
            if row == "death":
                fy = G - [4, 26, 48, 62, 66, 66][f] + side * 8
                fx_ = cx + bx * [1, 0.84, 0.72, 0.64, 0.6, 0.6][f]
                lift = [0, 24, 40, 46, 48, 48][f]
            if row == "stun":
                fy = G + 2
            leg(hip, (fx_, fy), lift, col, 13 if side == 1 else 11)
    # abdomen com marcas
    ab = (cx - 58, cy - 16)
    a.ellipse(ab[0], ab[1], 70, 60, bd)
    a.ellipse(ab[0] - 2, ab[1] - 3, 65, 55, body)
    a.ellipse(ab[0] - 16, ab[1] - 22, 36, 24, light(body, 0.16))
    a.poly([(ab[0] - 30, ab[1] - 44), (ab[0] - 10, ab[1] + 20), (ab[0] + 8, ab[1] - 44)], mark)
    a.ellipse(ab[0] - 10, ab[1] - 8, 11, 17, hx("#fff0a0"))
    for k in range(3):
        a.arc(ab[0] + 14, ab[1] - 40 + k * 6, 44 - k * 8, 20, 70, with_a(bd, 230), 5)
    for k in range(5):
        ang = 2.2 + k * 0.34
        a.line([(ab[0] + math.cos(ang) * 66, ab[1] + math.sin(ang) * 55), (ab[0] + math.cos(ang) * 84, ab[1] + math.sin(ang) * 74)], bd, 4)
    # cefalotorax
    ce = (cx + 18, cy + 2)
    a.ellipse(ce[0], ce[1], 50, 42, bd)
    a.ellipse(ce[0] - 1, ce[1] - 2, 46, 38, body)
    a.ellipse(ce[0] - 8, ce[1] - 14, 24, 14, light(body, 0.2))
    # olhos (8)
    for ex, ey, r in ((40, -12, 7.5), (52, -16, 5.5), (48, -4, 5), (60, -6, 4), (32, -18, 4), (58, 4, 3.4), (38, -2, 4), (64, -14, 3.4)):
        a.circle(ce[0] + ex - 12, ce[1] + ey, r * 1.5, with_a(eyec, 60))
        a.circle(ce[0] + ex - 12, ce[1] + ey, r, eyec)
        a.circle(ce[0] + ex - 13, ce[1] + ey - r * 0.3, r * 0.34, (255, 235, 220, 230))
    # queliceras (presas)
    op = [0, 6, 14, 18, 10, 3][f] if atk else 2
    for sgn in (-1, 1):
        bx0, by0 = ce[0] + 30, ce[1] + 16
        a.capsule((bx0, by0 - sgn * 6), (bx0 + 16, by0 + 18 + op * 0.8 + sgn * 4), 16, 9, bd)
        a.capsule((bx0 + 1, by0 - sgn * 6), (bx0 + 17, by0 + 16 + op * 0.8 + sgn * 4), 12, 6, body)
        a.poly([(bx0 + 10, by0 + 12 + op * 0.8 + sgn * 4), (bx0 + 30, by0 + 30 + op + sgn * 2), (bx0 + 20, by0 + 8 + op * 0.8 + sgn * 4)], (42, 28, 14, 255))
    # efeitos
    if row == "skill":
        fxv = m["fx"]
        for k in range(4):
            a.line([(ce[0] + 46, ce[1] + 14), (ce[0] + 80 + 96 * fxv, ce[1] - 22 + k * 16)], with_a(hx("#eef4ff"), int(210 * (0.35 + fxv))), 3.4)
        _fx_cast(a, m, ce[0] + 112, ce[1], hx("#eef4ff"), hx("#a8bcdc"), "skill", 0.85)
    elif atk:
        _fx_cast(a, m, ce[0] + 62, ce[1] + 14, hx("#d8ffe0") if row == "attack" else hx("#ffe08a"), hx("#6a8a3a") if row == "attack" else hx("#7a4a1a"), "hit" if row == "attack" else "big", 0.9)
    elif row == "stun":
        _fx_cast(a, m, ce[0], ce[1] - 56, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.0)
    else:
        _fx_cast(a, m, ce[0] + 20, ce[1] - 18, hx("#ffd27a"), hx("#c87a1e"), None, 0.8)


# ------------------------------------------------------------------ troll
def _club(a, hand, deg, L, wood, wood_d, iron=None):
    r = math.radians(deg); ux, uy = math.sin(r), -math.cos(r); vx, vy = math.cos(r), math.sin(r)
    def P(l, s=0.0):
        return (hand[0] + ux * l + vx * s, hand[1] + uy * l + vy * s)
    a.shaded_capsule(P(-L * 0.2, 0), P(L * 0.7, 0), 19, 34, wood_d)
    a.capsule(P(-L * 0.2, 0), P(L * 0.72, 0), 15, 29, wood)
    a.capsule(P(L * 0.1, 0), P(L * 0.66, -6), 7, 13, light(wood, 0.22))
    if iron:
        for k, ll in enumerate((0.34, 0.5, 0.66)):
            for s_ in (-1, 1):
                p = P(L * ll, s_ * (19 + 8 * k))
                a.circle(p[0], p[1], 5.5, dark(iron, 0.7)); a.circle(p[0] - 1, p[1] - 1, 3.6, iron)
    return P(L * 0.86, 0)


def draw_troll(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    sk, skd, skl = hx("#6f9a86"), hx("#3c6053"), hx("#a8cfb4")
    hide, hided = hx("#6b4c30"), hx("#3f2c1c")
    wood, woodd = hx("#7a5a38"), hx("#4a3420"); iron = hx("#7a828f")
    hair = hx("#d8642e")
    cx = 240 + m["dx"] - lean * 0.5
    hip_y = G - 128 + m["bob"] + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    for front, off in ((False, -26), (True, 24)):
        if row in ("walk", "run"):
            ang = (22 if row == "walk" else 34) * st * (1 if front else -1)
        elif atk:
            ang = (24 if front else -22) + [0, 4, 10, 8, 4, 0][f]
        elif row == "stun":
            ang = 12 if front else -12
        else:
            ang = 12 if front else -10
        kn = _limb(a, (cx + off, hip_y), ang, 62, 56, 44, skd)
        a.ellipse(kn[0], kn[1], 24, 21, skd); a.ellipse(kn[0] - 4, kn[1] - 5, 15, 12, sk)
        ft = _limb(a, kn, ang + (-18 if front else 12), 60, 44, 34, sk)
        a.ellipse(ft[0] + 14, ft[1] + 4, 32, 14, skd)
        for k in range(3):
            a.circle(ft[0] + 30 + k * 8, ft[1] + 8, 7, (226, 214, 190, 255))
    # tronco e barriga
    a.ellipse(cx, hip_y - 46, 68, 72, skd); a.ellipse(cx - 4, hip_y - 50, 62, 66, sk)
    a.ellipse(cx + 10, hip_y - 26, 44, 46, skl)
    a.ellipse(cx + 2, hip_y - 58, 34, 26, light(sk, 0.12))
    # tanga de peles
    a.poly([(cx - 62, hip_y + 4), (cx + 62, hip_y + 4), (cx + 54, hip_y + 54), (cx + 30, hip_y + 40), (cx + 10, hip_y + 62), (cx - 14, hip_y + 44), (cx - 34, hip_y + 58), (cx - 54, hip_y + 40)], hide)
    for k in range(7):
        px = cx - 48 + k * 16
        a.poly([(px, hip_y + 30), (px + 8, hip_y + 56 + (k % 3) * 6), (px + 14, hip_y + 30)], hided)
    a.rect(cx - 64, hip_y - 4, cx + 64, hip_y + 10, hided, 5)
    # verrugas
    for wxp, wyp, wr in ((-34, -78, 8), (-16, -96, 6), (26, -88, 7), (-44, -48, 6)):
        a.circle(cx + wxp, hip_y + wyp, wr, skd); a.circle(cx + wxp - 2, hip_y + wyp - 2, wr * 0.5, light(sk, 0.3))
    # cabeca
    hd = (cx + 20 + lean * 0.9, hip_y - 128)
    if row == "stun":
        hd = (hd[0] + 8 * sn, hd[1] + 8 + 3 * m["cs"])
    a.ellipse(hd[0] - 34, hd[1] - 2, 14, 20, skd)
    a.poly([(hd[0] - 34, hd[1] - 22), (hd[0] - 62, hd[1] - 16), (hd[0] - 38, hd[1] + 2)], sk)
    a.ellipse(hd[0], hd[1], 42, 40, skd); a.ellipse(hd[0] - 2, hd[1] - 2, 39, 37, sk)
    a.ellipse(hd[0] - 14, hd[1] - 18, 18, 12, light(sk, 0.18))
    # cabelo e orelha
    for k in range(4):
        a.poly([(hd[0] - 26 + k * 13, hd[1] - 32), (hd[0] - 16 + k * 13, hd[1] - 62 - (k % 2) * 10), (hd[0] - 6 + k * 13, hd[1] - 32)], hair)
    a.poly([(hd[0] + 30, hd[1] - 10), (hd[0] + 58, hd[1] - 22), (hd[0] + 36, hd[1] + 6)], sk)
    # mandibula saliente
    op = [3, 3, 14, 22, 12, 4][f] if atk else 4
    a.ellipse(hd[0] + 12, hd[1] + 24, 34, 17, skd)
    a.ellipse(hd[0] + 12, hd[1] + 22, 30, 13, sk)
    a.ellipse(hd[0] + 16, hd[1] + 14 + op * 0.6, 26, 5 + op * 0.6, (38, 20, 24, 255))
    for px, s_ in ((hd[0] + 2, 1), (hd[0] + 30, -1)):
        a.poly([(px - 6, hd[1] + 14), (px, hd[1] + 2 - 9 * s_), (px + 7, hd[1] + 14)], (244, 236, 214, 255))
    a.ellipse(hd[0] + 18, hd[1] - 2, 15, 12, skd); a.ellipse(hd[0] + 16, hd[1] - 5, 9, 7, light(sk, 0.2))
    for ex in (hd[0] + 2, hd[0] + 28):
        if row == "stun":
            a.line([(ex - 7, hd[1] - 14), (ex, hd[1] - 8), (ex + 7, hd[1] - 14)], (30, 24, 30, 255), 3.5)
        else:
            a.ellipse(ex, hd[1] - 14, 12, 7, skd)
            _eye(a, ex, hd[1] - 9, 5.5, hx("#ffd24a") if row != "fury" else hx("#ff5a2e"), m["glow"] * 1.3)
    # braco de tras
    shb = (cx - 50, hip_y - 94)
    _, hb = _arm(a, shb, -26 + 10 * sn, 46, 64, 62, 46, 36, skd)
    a.circle(hb[0], hb[1], 23, sk); a.circle(hb[0] - 5, hb[1] - 5, 13, light(sk, 0.16))
    # braco do cajado
    sha = (cx + 42, hip_y - 92)
    if atk:
        ad, ab = [(-110, 46), (-146, 34), (52, 10), (98, 0), (74, 12), (36, 28)][f]
    elif row in ("skill", "windup"):
        ad = [-116, -130, -104, 92, 104, 88][f]; ab = [34, 28, 32, 6, 0, 8][f]
    elif row == "hit":
        ad, ab = [-30 + 10 * f, 26]
    elif row == "run":
        ad, ab = 28 + 28 * sn, 40
    elif row == "walk":
        ad, ab = 14 - 20 * sn, 40
    elif row == "stun":
        ad, ab = 8, 20
    else:
        ad, ab = 18 + 8 * sn, 42
    _, ha = _arm(a, sha, ad, ab, 66, 64, 48, 38, sk)
    a.circle(ha[0], ha[1], 24, sk); a.circle(ha[0] - 5, ha[1] - 5, 14, light(sk, 0.16))
    wd = 14
    if atk:
        wd = [-38, -68, 58, 100, 78, 42][f]
    elif row in ("skill", "windup"):
        wd = [-30, -46, -28, 20, 16, 8][f]
    elif row == "run":
        wd = 26
    elif row == "hit":
        wd = -36
    tip = _club(a, ha, wd, 186, wood, woodd, iron)
    if atk:
        _fx_cast(a, m, tip[0], tip[1], hx("#f0d8b0") if row == "attack" else hx("#c8a878"), hx("#7a5a34"), "hit" if row == "attack" else "big", 1.35)
    elif row in ("skill", "windup"):
        _fx_cast(a, m, tip[0], tip[1], hx("#ffd166"), hx("#a8844e"), "skill" if row == "skill" else "charge", 1.2)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 66, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.25)
    elif row == "fury":
        _fx_cast(a, m, cx, hip_y - 70, hx("#ffb03a"), hx("#d84a2a"), "rage", 1.45)
    else:
        _fx_cast(a, m, hd[0] + 18, hd[1] + 8, hx("#d8c090"), hx("#7a5a34"), None, 1.0)


# ------------------------------------------------------------------ golem de pedra
def draw_golem(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    st1, st2, st3 = hx("#8a9098"), hx("#4f555f"), hx("#b8bec8")
    rune, rune2 = hx("#ffb347"), hx("#fff0a0"); moss = hx("#5f8f4c")
    cx = 250 + m["dx"] - lean * 0.4
    hip_y = G - 108 + m["bob"] * 0.5 + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    rk = min(1.0, 0.4 + 0.4 * m["glow"] + (0.35 if row in ("skill", "fury", "phase", "windup", "special_a") else 0.0))

    def block(x0, y0, x1, y1, c, r=9):
        a.rect(x0 - 4, y0 - 4, x1 + 4, y1 + 4, st2, r + 3)
        a.rect(x0, y0, x1, y1, c, r)
        a.rect(x0 + 7, y0 + 6, x1 - 14, y0 + 16, light(c, 0.24), r - 3)
        a.rect(x1 - 14, y0 + 14, x1 - 5, y1 - 8, dark(c, 0.8), r - 3)

    for front, off in ((False, -28), (True, 28)):
        if row in ("walk", "run"):
            ang = (16 if row == "walk" else 26) * st * (1 if front else -1)
        elif atk:
            ang = (16 if front else -12) + [0, 4, 8, 8, 4, 0][f]
        elif row == "death":
            ang = [2, 10, 18, 24, 28, 28][f] * (1 if front else -0.4)
        elif row == "stun":
            ang = 8 if front else -8
        else:
            ang = 4 if front else -4
        kn = _limb(a, (cx + off, hip_y + 4), ang, 46, 58, 48, st2)
        a.rect(kn[0] - 26, kn[1] - 12, kn[0] + 26, kn[1] + 12, st1, 6)
        ft = _limb(a, kn, ang - 12 if front else ang + 8, 50, 46, 50, st1)
        a.poly([(ft[0] - 32, ft[1] - 22), (ft[0] + 36, ft[1] - 22), (ft[0] + 46, ft[1] + 12), (ft[0] - 36, ft[1] + 12)], st2)
        a.poly([(ft[0] - 27, ft[1] - 19), (ft[0] + 32, ft[1] - 19), (ft[0] + 38, ft[1] + 5), (ft[0] - 30, ft[1] + 5)], st1)
    # quadril e tronco
    block(cx - 48, hip_y - 22, cx + 48, hip_y + 26, st1, 10)
    tl = cx - lean * 0.8
    block(tl - 68, hip_y - 146, tl + 60, hip_y - 22, st1, 14)
    a.poly([(tl - 76, hip_y - 112), (tl - 52, hip_y - 156), (tl + 46, hip_y - 158), (tl + 72, hip_y - 118), (tl + 60, hip_y - 100), (tl - 64, hip_y - 98)], st2)
    a.poly([(tl - 68, hip_y - 116), (tl - 48, hip_y - 150), (tl + 42, hip_y - 152), (tl + 64, hip_y - 120), (tl + 54, hip_y - 106), (tl - 58, hip_y - 104)], st1)
    a.poly([(tl - 52, hip_y - 146), (tl + 40, hip_y - 148), (tl + 46, hip_y - 136), (tl - 56, hip_y - 134)], st3)
    # musgo no ombro e rachaduras
    a.ellipse(tl - 54, hip_y - 138, 26, 13, moss); a.ellipse(tl - 66, hip_y - 128, 16, 12, dark(moss, 0.8))
    for k in range(3):
        a.circle(tl - 70 + k * 13, hip_y - 121, 5, moss)
    a.line([(tl + 20, hip_y - 40), (tl + 34, hip_y - 66), (tl + 26, hip_y - 88)], st2, 4)
    a.line([(tl - 46, hip_y - 52), (tl - 34, hip_y - 70), (tl - 40, hip_y - 84)], st2, 4)
    # nucleo runico
    a.circle(tl - 2, hip_y - 86, 30, with_a(rune, int(70 * rk)))
    a.circle(tl - 2, hip_y - 86, 21, with_a(rune, int(140 * rk)))
    a.circle(tl - 2, hip_y - 86, 14, with_a(rune, int(220 * rk)))
    a.polygon_rot(tl - 2, hip_y - 86, [(0, -16), (12, 0), (0, 16), (-12, 0)], rune2, m["t"] * 90)
    a.circle(tl - 2, hip_y - 86, 6, (255, 250, 230, 255))
    # raios runicos no peito
    a.line([(tl - 2, hip_y - 72), (tl - 30, hip_y - 44), (tl - 22, hip_y - 30)], with_a(rune, int(220 * rk)), 4)
    a.line([(tl - 2, hip_y - 72), (tl + 28, hip_y - 50), (tl + 22, hip_y - 34)], with_a(rune, int(220 * rk)), 4)
    # cabeca
    hd = (tl + 14, hip_y - 182)
    if row == "stun":
        hd = (hd[0] + 7 * sn, hd[1] + 5)
    block(hd[0] - 34, hd[1] - 31, hd[0] + 34, hd[1] + 27, st1, 8)
    a.rect(hd[0] - 26, hd[1] - 30, hd[0] + 30, hd[1] - 18, st3, 4)
    a.rect(hd[0] - 20, hd[1] - 8, hd[0] + 28, hd[1] + 6, (18, 18, 26, 255), 3)
    if row == "stun":
        for ex in (hd[0] - 8, hd[0] + 16):
            a.line([(ex - 6, hd[1] - 5), (ex, hd[1] + 2), (ex + 6, hd[1] - 5)], rune2, 3)
    else:
        hex_ = (hd[0] - 6, hd[1] - 1); hx2 = (hd[0] + 16, hd[1] - 1)
        a.circle(hex_[0], hex_[1], 10, with_a(rune, int(90 * rk))); a.circle(hex_[0], hex_[1], 5.5, rune2)
        a.circle(hx2[0], hx2[1], 10, with_a(rune, int(90 * rk))); a.circle(hx2[0], hx2[1], 5.5, rune2)
    # braco de tras
    shb = (tl - 58, hip_y - 124)
    if atk or row in ("skill", "windup"):
        bd_, bb_ = [-118, -146, -40, 62, 78, 56][f], [44, 34, 42, 14, 6, 18][f]
        if row in ("skill", "windup"):
            bd_, bb_ = [-110, -124, -100, 66, 74, 66][f], [38, 30, 34, 12, 8, 14][f]
    elif row == "run":
        bd_, bb_ = 28 + 26 * sn, 34
    elif row == "walk":
        bd_, bb_ = 12 - 20 * sn, 36
    else:
        bd_, bb_ = 14 + 6 * sn, 38
    a.circle(shb[0], shb[1], 35, st2); a.circle(shb[0] - 2, shb[1] - 3, 29, st1); a.ellipse(shb[0] - 8, shb[1] - 12, 16, 9, st3)
    eb = _limb(a, shb, bd_, 62, 42, 38, st1)
    hb = _limb(a, eb, bd_ + bb_, 58, 52, 60, st2)
    a.circle(hb[0], hb[1], 32, st1); a.circle(hb[0] - 6, hb[1] - 7, 19, st3)
    # braco da frente
    sha = (tl + 52, hip_y - 122)
    if atk or row in ("skill", "windup"):
        ad, ab = [-118, -146, -40, 62, 78, 56][f], [44, 34, 42, 14, 6, 18][f]
        if row in ("skill", "windup"):
            ad, ab = [-110, -124, -100, 66, 74, 66][f], [38, 30, 34, 12, 8, 14][f]
    elif row == "run":
        ad, ab = 30 + 26 * sn, 34
    elif row == "walk":
        ad, ab = 14 - 20 * sn, 36
    elif row == "hit":
        ad, ab = -24 + 8 * f, 28
    elif row == "stun":
        ad, ab = 6, 14
    else:
        ad, ab = 16 + 6 * sn, 38
    a.circle(sha[0], sha[1], 37, st2); a.circle(sha[0] - 2, sha[1] - 3, 31, st1); a.ellipse(sha[0] - 8, sha[1] - 12, 17, 10, st3)
    ea = _limb(a, sha, ad, 62, 44, 40, st1)
    ha = _limb(a, ea, ad + ab, 58, 54, 62, st2)
    a.circle(ha[0], ha[1], 34, st1); a.circle(ha[0] - 6, ha[1] - 7, 20, st3)
    a.line([(ha[0] + 10, ha[1] + 14), (ha[0] + 22, ha[1] + 30)], st2, 5)
    # efeitos
    fx1, fx2 = FXC["earth"]
    if atk:
        _fx_cast(a, m, ha[0] + 16, ha[1] + 20, hx("#ffe0a8") if row == "attack" else fx1, fx2, "hit" if row == "attack" else "big", 1.4)
    elif row == "skill":
        _fx_cast(a, m, tl - 2, hip_y - 86, rune, rune2, "skill", 1.25)
        a.line([(tl - 2, hip_y - 86), (tl + 120 + 90 * m["fx"], hip_y - 86)], with_a(rune2, int(230 * m["fx"])), 16)
        a.line([(tl - 2, hip_y - 86), (tl + 120 + 90 * m["fx"], hip_y - 86)], with_a((255, 255, 255, 255), int(200 * m["fx"])), 6)
    elif row == "windup":
        _fx_cast(a, m, tl - 2, hip_y - 86, rune, rune2, "charge", 1.2)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 52, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.2)
    elif row == "phase":
        _fx_cast(a, m, tl - 2, hip_y - 86, rune2, rune, "burst", 1.5)
        for k in range(6):
            ang = k * math.tau / 6 + 0.4
            px, py = tl - 2 + math.cos(ang) * 110, hip_y - 100 + math.sin(ang) * 80
            a.polygon_rot(px, py, [(0, -14), (12, -4), (9, 10), (-8, 11), (-12, -2)], st1, k * 30 + 20 * m["t"])
    else:
        _fx_cast(a, m, tl - 2, hip_y - 150, rune, rune2, None, 1.0)
    # pedras flutuantes orbitando
    for k in range(3):
        ang = m["t"] * math.tau + k * math.tau / 3
        px = tl - 2 + math.cos(ang) * 122
        py = hip_y - 96 + math.sin(ang * 2) * 16 - (22 if row == "fury" else 0)
        a.polygon_rot(px, py, [(0, -13), (11, -5), (9, 9), (-8, 10), (-12, -2)], st1, ang * 40)
        a.polygon_rot(px, py, [(0, -8), (6, -2), (4, 5), (-5, 5), (-7, -1)], with_a(rune, int(140 * rk)), ang * 40)


# ------------------------------------------------------------------ demonio
def _wing(a, root, deg, sc, mem, bone, shade=0.0):
    """Asa de morcego: local +x = para tras/esquerda, -y = para cima; deg > 0 abaixa a asa."""
    r = math.radians(deg); cr, sr = math.cos(r), math.sin(r)
    def T(p):
        x, y = p[0] * sc, p[1] * sc
        return (root[0] + x * cr - y * sr, root[1] + x * sr + y * cr)
    top = [(0, 0), (34, -64), (94, -98), (156, -72)]
    trail = [(140, -20), (104, -30), (74, 2), (40, -10)]
    a.poly([T(p) for p in top] + [T(p) for p in trail], with_a(mem, 232))
    a.poly([T((0, 0)), T((34, -64)), T((94, -98)), T((156, -72)), T((140, -20)), T((104, -30))], with_a(dark(mem, 0.78 + 0.1 * shade), 235))
    for i in range(len(top) - 1):
        a.capsule(T(top[i]), T(top[i + 1]), 11 * sc, 8 * sc, bone)
    for p in trail[:3]:
        a.capsule(T((34, -64)), T(p), 7 * sc, 4 * sc, bone)
    a.polygon_rot(*T((34, -64)), [(-5 * sc, -8 * sc), (7 * sc, 0), (-5 * sc, 8 * sc)], (240, 232, 210, 255), deg - 30)


def draw_demon(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    sk, skd, skl = hx("#b8362c"), hx("#6a1a1c"), hx("#e86a50")
    horn, membran, membd = hx("#3a2e2e"), hx("#7a2432"), hx("#4a1620")
    gold, cloth = hx("#d8a844"), hx("#3a2630")
    cx = 248 + m["dx"] - lean * 0.5; hip_y = G - 126 + m["bob"] * 0.6 + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    flock = row in ("special_attack", "special_a", "fury", "phase", "skill", "windup")
    flap = 6 * sn - (20 if row == "run" else 0) - (26 if row == "hit" else 0)
    if row == "stun":
        flap = 26
    elif row == "death":
        flap = [0, 14, 28, 42, 52, 58][f]
    elif atk:
        flap = [4, -14, -30, -22, -6, 4][f]
    wr = (cx - 10, hip_y - 98)
    _wing(a, (wr[0] - 12, wr[1] + 8), flap - 10, 1.08 if flock else 0.96, membd, dark(horn, 1.2), 0.4)
    _wing(a, (wr[0] + 6, wr[1]), flap + 6, 1.16 if flock else 1.02, membran, horn, 0.0)
    # cauda com ponta em lanca
    tw = 18 * sn
    t0 = (cx - 34, hip_y + 18)
    t1 = (t0[0] - 44, t0[1] + 18 + tw * 0.5); t2 = (t1[0] - 44, t1[1] - 28 - tw); t3 = (t2[0] - 30, t2[1] - 14 - tw * 0.6)
    a.shaded_capsule(t0, t1, 22, 16, skd); a.capsule(t1, t2, 16, 10, sk); a.capsule(t2, t3, 10, 5, skd)
    a.polygon_rot(t3[0], t3[1], [(0, 0), (22, -16), (32, 0), (22, 16)], skd, 200 + tw)
    # pernas digitigradas
    for front, off in ((False, -20), (True, 20)):
        if row in ("walk", "run"):
            ang = (26 if row == "walk" else 40) * st * (1 if front else -1)
        elif atk:
            ang = (24 if front else -24) + [0, 4, 10, 8, 4, 0][f]
        elif row == "stun":
            ang = 12 if front else -10
        else:
            ang = 14 if front else -10
        kn = _limb(a, (cx + off, hip_y), ang, 58, 38, 28, skd)
        a.ellipse(kn[0], kn[1], 15, 13, skd); a.ellipse(kn[0] - 3, kn[1] - 4, 9, 8, sk)
        ft = _limb(a, kn, ang - (32 if front else 38), 56, 26, 20, sk)
        a.ellipse(ft[0] + 10, ft[1] + 4, 20, 10, skd)
        for k in range(3):
            a.poly([(ft[0] + 22, ft[1] + 2 + k * 3), (ft[0] + 40, ft[1] + 6 + k * 5), (ft[0] + 22, ft[1] + 10 + k * 3)], (236, 226, 204, 255))
    # tronco esguio e musculoso
    a.ellipse(cx, hip_y - 44, 46, 60, skd); a.ellipse(cx - 3, hip_y - 48, 41, 54, sk)
    a.ellipse(cx - 12, hip_y - 62, 22, 24, light(sk, 0.16))
    a.ellipse(cx + 10, hip_y - 36, 22, 30, skl)
    for k in range(3):
        a.arc(cx + 2, hip_y - 62 + k * 13, 22, 0.3, 1.1, skd, 3)
    # tanga e cinto dourado
    a.poly([(cx - 42, hip_y + 2), (cx + 42, hip_y + 2), (cx + 30, hip_y + 44), (cx + 10, hip_y + 26), (cx - 8, hip_y + 50), (cx - 28, hip_y + 30)], cloth)
    a.rect(cx - 44, hip_y - 8, cx + 44, hip_y + 8, gold, 5); a.circle(cx + 4, hip_y, 9, skd)
    a.polygon_rot(cx + 4, hip_y, [(0, -6), (6, 0), (0, 6), (-6, 0)], hx("#fff0a0"), 0)
    # cabeca
    hd = (cx + 12 + lean * 0.9, hip_y - 118)
    if row == "stun":
        hd = (hd[0] + 8 * sn, hd[1] + 7 + 2 * m["cs"])
    # chifres curvos
    for s_, dxo in ((1, 0), (-1, -22)):
        p0 = (hd[0] + dxo - 4, hd[1] - 26)
        p1 = (p0[0] - 22, p0[1] - 20); p2 = (p1[0] - 18, p1[1] - 34); p3 = (p2[0] + 6, p2[1] - 34)
        a.capsule(p0, p1, 18, 13, dark(horn, 1.3)); a.capsule(p1, p2, 13, 9, horn); a.capsule(p2, p3, 9, 4, light(horn, 0.35 if s_ == 1 else 0.15))
    a.ellipse(hd[0], hd[1], 35, 36, skd); a.ellipse(hd[0] + 1, hd[1] - 2, 32, 33, sk)
    a.ellipse(hd[0] - 10, hd[1] - 16, 16, 11, light(sk, 0.2))
    # orelha pontuda
    a.poly([(hd[0] - 28, hd[1] - 4), (hd[0] - 62, hd[1] - 18), (hd[0] - 26, hd[1] + 10)], skd)
    # sobrancelhas e olhos
    op = [3, 3, 12, 20, 12, 4][f] if atk else 4
    a.poly([(hd[0] + 6, hd[1] + 8), (hd[0] + 40, hd[1] + 6), (hd[0] + 36, hd[1] + 22 + op), (hd[0] + 10, hd[1] + 20 + op)], skd)
    a.poly([(hd[0] + 10, hd[1] + 14), (hd[0] + 38, hd[1] + 12), (hd[0] + 35, hd[1] + 19 + op), (hd[0] + 12, hd[1] + 18 + op)], (34, 14, 20, 255))
    for k in range(4):
        px = hd[0] + 13 + k * 6
        a.poly([(px, hd[1] + 12), (px + 3, hd[1] + 21 + op * 0.5), (px + 6, hd[1] + 12)], (244, 236, 214, 255))
        a.poly([(px, hd[1] + 19 + op), (px + 3, hd[1] + 11 + op), (px + 6, hd[1] + 19 + op)], (244, 236, 214, 255))
    for ex in (hd[0] + 6, hd[0] + 26):
        a.poly([(ex - 12, hd[1] - 14), (ex + 10, hd[1] - 6), (ex + 8, hd[1] - 12), (ex - 10, hd[1] - 20)], horn)
        if row == "stun":
            a.line([(ex - 6, hd[1] - 9), (ex, hd[1] - 3), (ex + 6, hd[1] - 9)], (30, 20, 24, 255), 3)
        else:
            _eye(a, ex, hd[1] - 7, 6, hx("#ffd43a") if row != "fury" else hx("#ff5a2e"), m["glow"] * 1.5, slit=True)
    # braco de tras (garras)
    shb = (cx - 36, hip_y - 84)
    if atk or row in ("skill", "windup"):
        bd_, bb_ = [-110, -146, -20, 70, 86, 60][f], [50, 36, 56, 16, 6, 22][f]
        if row in ("skill", "windup"):
            bd_, bb_ = [-80, -100, -70, 74, 84, 70][f], [40, 30, 40, 10, 4, 14][f]
    elif row == "run":
        bd_, bb_ = 34 + 28 * sn, 34
    elif row == "walk":
        bd_, bb_ = 16 - 22 * sn, 40
    elif row == "hit":
        bd_, bb_ = -26 + 8 * f, 30
    else:
        bd_, bb_ = 20 + 8 * sn, 42
    _, hb = _arm(a, shb, bd_, bb_, 48, 46, 30, 22, skd)
    a.circle(hb[0], hb[1], 14, skd)
    for k in range(3):
        _claw(a, (hb[0] + 8, hb[1] + (k - 1) * 6), 100 + (k - 1) * 26, 26, (30, 24, 28, 255), 1, 0, 9)
        _claw(a, (hb[0] + 8, hb[1] + (k - 1) * 6), 100 + (k - 1) * 26, 20, (236, 226, 204, 255), 1, 0, 5)
    # braco da frente
    sha = (cx + 36, hip_y - 82)
    ad, ab = bd_, bb_
    _, ha = _arm(a, sha, ad, ab, 50, 48, 32, 24, sk)
    a.circle(ha[0], ha[1], 15, sk)
    for k in range(3):
        _claw(a, (ha[0] + 9, ha[1] + (k - 1) * 6), 100 + (k - 1) * 26, 28, (30, 24, 28, 255), 1, 0, 9)
        _claw(a, (ha[0] + 9, ha[1] + (k - 1) * 6), 100 + (k - 1) * 26, 22, (236, 226, 204, 255), 1, 0, 5)
    # fogo das maos/pes
    ff1, ff2 = FXC["fire"]
    if row in ("attack", "special_attack", "special_a"):
        for k in range(2):
            px = ha[0] + 40 + k * 16; py = ha[1] + 6 - k * 12
            _glow_dot(a, px, py, 12 - k * 3, ff2 if k else ff1, 220)
        _fx_cast(a, m, ha[0] + 34, ha[1] + 4, ff1, ff2, "hit" if row == "attack" else "big", 1.25)
    elif row == "skill":
        px = ha[0] + 30 + 74 * m["fx"]; py = ha[1] - 4
        _glow_dot(a, px, py, 15, ff1, 240); _glow_dot(a, px, py, 9, ff2, 250)
        a.line([(ha[0] + 8, ha[1]), (px, py)], with_a(ff2, int(200 * m["fx"])), 8)
        _fx_cast(a, m, ha[0] + 20, ha[1], ff1, ff2, "skill", 1.0)
    elif row == "fury":
        _fx_cast(a, m, cx, hip_y - 60, ff1, ff2, "rage", 1.5)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 58, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.15)
    else:
        _fx_cast(a, m, hd[0] + 12, hd[1] + 4, ff1, ff2, None, 0.9)


# ------------------------------------------------------------------ espectro
def _scythe(a, hand, deg, L, blade, glow, wood, woodl):
    r = math.radians(deg); dx_, dy_ = math.sin(r), -math.cos(r); px_, py_ = math.cos(r), math.sin(r)
    def P(l, w):
        return (hand[0] + dx_ * l + px_ * w, hand[1] + dy_ * l + py_ * w)
    outer = [P(L + 8, 0), P(L + 16, 22), P(L + 10, 46), P(L - 8, 64)]
    inner = [P(L - 16, 54), P(L - 4, 32), P(L - 2, 12), P(L - 8, -2)]
    a.capsule(hand, P(L + 4, 0), 10, 8, wood)
    a.capsule((hand[0] - dx_ * 14, hand[1] - dy_ * 14), (hand[0] + dx_ * 6, hand[1] + dy_ * 6), 11, 10, woodl)
    a.poly([P(L + 8 + 6, -6)] + [P(L + 22, 22), P(L + 14, 50), P(L - 10, 70)] + [P(L - 20, 58), P(L - 8, 32)] + [P(L - 6, -6)], with_a(glow, 90))
    a.poly(outer + inner, blade)
    a.poly([P(L + 12, 4), P(L + 18, 22), P(L + 12, 44), P(L - 2, 58)] + [P(L - 8, 50), P(L + 2, 32), P(L + 4, 14)] , light(blade, 0.35))
    a.shaded_capsule(hand, P(L + 2, 0), 7, 7, woodl)
    return P(L + 2, 30)


def draw_wraith(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    rbd, rb, rbl = hx("#1e2038"), hx("#3a406c"), hx("#6a72b4")
    trim, ghost, ghost2 = hx("#7ae0c8"), hx("#6ae4d4"), hx("#dcfff6")
    wood, woodl = hx("#2a2a3c"), hx("#5a5a7c")
    blade = hx("#8af0e0")
    cx = 250 + m["dx"] - lean * 0.6
    atk = row in ("attack", "special_attack", "special_a")
    hover = 12 * math.sin(ph)
    if row == "spawn":
        hover += 46 * (1.0 - f / 5.0)
    elif row == "death":
        hover += [0, 6, 14, 24, 36, 48][f]
    elif row == "stun":
        hover = 6 * m["cs"] + 4
    elif row == "run":
        hover += 6
    by = G - 150 + hover + m["dy"] + m["bob"] * 0.5
    # cauda da tunica esvoacante
    wv = [math.sin(ph + k * 1.25) * 11 for k in range(5)]
    trail = -26 if row == "run" else (-10 if atk else 0)
    tail = [(cx - 50, by + 14), (cx + 48, by + 14),
            (cx + 62 + wv[0] + trail * 0.4, by + 70), (cx + 46 + wv[1] + trail, by + 104),
            (cx + 20 + wv[2] + trail * 0.5, by + 80), (cx + 4 + wv[3] + trail * 1.4, by + 122),
            (cx - 20 + wv[1] + trail, by + 86), (cx - 46 + wv[2] + trail, by + 112),
            (cx - 66 + wv[0] + trail * 0.4, by + 68)]
    a.poly(tail, with_a(rbd, 226))
    a.poly([(cx - 34, by + 16), (cx + 32, by + 16), (cx + 44 + wv[0] + trail * 0.4, by + 62), (cx + 26 + wv[2] + trail * 0.6, by + 78), (cx + 6 + wv[2] + trail, by + 64), (cx - 14 + wv[1] + trail * 0.6, by + 80), (cx - 44 + wv[0] + trail * 0.4, by + 58)], with_a(rb, 190))
    for k in range(5):
        wx_ = cx - 44 + k * 24 + wv[k] * 1.4 + trail; wy_ = by + 108 + (k % 2) * 14
        _glow_dot(a, wx_, wy_, 9 - (k % 2) * 3, ghost, 90)
        _glow_dot(a, wx_ + wv[k] * 0.6, wy_ + 15, 5, ghost2, 60)
    # manto/torso
    a.poly([(cx - 58, by - 56), (cx - 20, by - 84), (cx + 30, by - 80), (cx + 54, by - 46), (cx + 48, by + 22), (cx - 52, by + 22)], rbd)
    a.poly([(cx - 48, by - 50), (cx - 16, by - 76), (cx + 24, by - 72), (cx + 46, by - 42), (cx + 40, by + 16), (cx - 44, by + 16)], rb)
    a.poly([(cx - 40, by - 48), (cx - 14, by - 70), (cx + 4, by - 68), (cx - 16, by - 30), (cx - 42, by - 20)], rbl)
    for k in range(3):
        a.line([(cx - 34 + k * 26, by - 40), (cx - 30 + k * 26, by + 14)], rbd, 3)
    a.line([(cx - 46, by + 18), (cx + 42, by + 18)], trim, 5)
    for k in range(5):
        a.polygon_rot(cx - 32 + k * 18, by + 28, [(0, -6), (6, 0), (0, 6), (-6, 0)], trim, 0)
    a.poly([(cx - 4, by - 54), (cx + 14, by - 34), (cx + 8, by - 8), (cx - 10, by - 14)], hx("#141626"))
    a.circle(cx + 2, by - 32, 5, trim)
    # capuz
    hd = (cx + 8 + lean * 0.8, by - 96)
    if row == "stun":
        hd = (hd[0] + 9 * sn, hd[1] + 8 + 2 * m["cs"])
    elif atk:
        hd = (hd[0] + 6, hd[1] + [0, -2, 4, 10, 12, 8][f])
    a.poly([(hd[0] - 56, hd[1] + 6), (hd[0] - 34, hd[1] - 30), (hd[0] - 8, hd[1] - 52), (hd[0] + 22, hd[1] - 34), (hd[0] + 30, hd[1] + 4), (hd[0] + 26, hd[1] + 34), (hd[0] - 12, hd[1] + 44), (hd[0] - 48, hd[1] + 32)], rbd)
    a.poly([(hd[0] - 46, hd[1] + 6), (hd[0] - 28, hd[1] - 24), (hd[0] - 6, hd[1] - 42), (hd[0] + 16, hd[1] - 28), (hd[0] + 22, hd[1] + 2), (hd[0] + 18, hd[1] + 26), (hd[0] - 12, hd[1] + 34), (hd[0] - 40, hd[1] + 24)], rb)
    a.poly([(hd[0] - 40, hd[1] - 16), (hd[0] - 8, hd[1] - 40), (hd[0] + 4, hd[1] - 30), (hd[0] - 28, hd[1] - 10)], rbl)
    a.line([(hd[0] + 26, hd[1] + 32), (hd[0] + 30, hd[1] - 2), (hd[0] + 24, hd[1] - 32)], trim, 4)
    # vazio interior do capuz
    a.ellipse(hd[0] + 6, hd[1] + 2, 22, 27, hx("#0c0e1c"))
    wail = row == "special_attack" or row == "special_a"
    if row == "stun":
        for ex in (hd[0], hd[0] + 16):
            a.line([(ex - 6, hd[1] + 2), (ex, hd[1] + 8), (ex + 6, hd[1] + 2)], ghost2, 3)
    else:
        for ex, ew in ((hd[0], 8), (hd[0] + 15, 6)):
            _glow_dot(a, ex, hd[1] - 2, ew + 3, ghost, 110)
            a.ellipse(ex, hd[1] - 2, ew * 0.6, ew * 0.95, ghost2 if not wail else hx("#ffffff"))
    if wail:
        a.ellipse(hd[0] + 10, hd[1] + 16, 10, 12 + 3 * m["open"], hx("#04060c"))
        _glow_dot(a, hd[0] + 10, hd[1] + 16, 6, ghost, 120)
        for k in range(3):
            rr_ = 30 + k * 26 + 16 * m["fx"]
            a.ering(hd[0] + 14, hd[1] + 8, rr_, rr_ * 0.82, with_a(ghost2, int(170 * m["fx"] / (1 + k * 0.5))), 5)
    # maos esqueleticas
    shb = (cx - 44, by - 44); sha = (cx + 44, by - 40)
    # mao de tras
    if atk:
        bd_, bb_ = [-84, -116, -20, 76, 96, 70][f], [42, 40, 62, 18, 4, 20][f]
    elif wail:
        bd_, bb_ = [-150 + 8 * f, 30 - 4 * f][0], [30, 26, 22, 20, 20, 22][f]
        bd_ = -156 + 6 * f
    elif row == "run":
        bd_, bb_ = 44 + 24 * sn, 40
    elif row == "walk":
        bd_, bb_ = 20 - 20 * sn, 46
    elif row == "hit":
        bd_, bb_ = -24 + 6 * f + 10, 34
    elif row == "stun":
        bd_, bb_ = 8, 12
    else:
        bd_, bb_ = 20 + 8 * sn, 46
    _, hb = _arm(a, shb, bd_, bb_, 46, 44, 20, 15, rbd)
    a.circle(hb[0], hb[1], 11, hx("#c8ccd8"))
    for k in range(3):
        _claw(a, (hb[0] + 4, hb[1] + (k - 1) * 5), 96 + (k - 1) * 28, 22, hx("#d8dce8"), 1, 0, 6 + 3)
    # foice etérea + mao da frente
    held = not wail
    if atk:
        ad, ab = [-70, -100, -40, 64, 84, 62][f], [40, 34, 50, 14, 4, 16][f]
    elif wail:
        ad, ab = -150 + 5 * f, [22, 20, 18, 16, 16, 18][f]
    elif row == "run":
        ad, ab = 50 + 20 * sn, 30
    elif row == "walk":
        ad, ab = 24 - 20 * sn, 40
    elif row == "hit":
        ad, ab = -20 + 5 * f + 8, 30
    elif row == "stun":
        ad, ab = 10, 10
    else:
        ad, ab = 30 + 8 * sn, 44
    if held:
        sd = [4, -30, -52, 40, 104, 92][f] if atk else (68 if row == "run" else 22 + 6 * sn)
        tip = _scythe(a, (sha[0] - 10, by - 24), sd, 108, blade, ghost, wood, woodl)
        _, ha = _arm(a, sha, ad, ab, 46, 44, 20, 15, rb)
    else:
        _, ha = _arm(a, sha, ad, ab, 46, 44, 20, 15, rb)
    a.circle(ha[0], ha[1], 11, hx("#c8ccd8"))
    for k in range(3):
        _claw(a, (ha[0] + 4, ha[1] + (k - 1) * 5), 96 + (k - 1) * 28, 22, hx("#d8e0ec"), 1, 0, 6 + 3)
    # efeitos
    if atk:
        _fx_cast(a, m, ha[0] + 26, ha[1] - 10, ghost, ghost2, "hit" if row == "attack" else "big", 1.3 if row == "attack" else 1.6)
    elif wail:
        _fx_cast(a, m, hd[0] + 26, hd[1] + 6, ghost, ghost2, "special", 1.5)
    elif row == "skill":
        px = ha[0] + 36 + 70 * m["fx"]; py = ha[1] - 6
        _glow_dot(a, px, py, 15, ghost, 230); _glow_dot(a, px, py, 8, ghost2, 250)
        a.line([(ha[0] + 6, ha[1]), (px, py)], with_a(ghost2, int(190 * m["fx"])), 7)
        _fx_cast(a, m, ha[0] + 18, ha[1], ghost, ghost2, "skill", 1.0)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 62, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.15)
    elif row == "spawn":
        for k in range(3):
            rr_ = 30 + k * 24 + 70 * (f / 5.0)
            a.ering(cx, G - 8, rr_, rr_ * 0.34, with_a(ghost, int(150 * (1 - f / 6.0))), 5)
    elif row == "death":
        for k in range(4):
            _glow_dot(a, cx - 44 + k * 30 + 12 * math.sin(ph + k), by + 20 - k * 26 - f * 9, 12 - k, ghost, 120 - f * 14)
    else:
        _glow_dot(a, cx - 6, by - 140, 9, ghost, 70)


# ------------------------------------------------------------------ espada grande / cavaleiro corrompido
def _greatsword(a, hand, deg, L, blade, edge, glow, w=19, hilt=26, dark_=None):
    r = math.radians(deg); dx_, dy_ = math.sin(r), -math.cos(r); px_, py_ = math.cos(r), math.sin(r)
    def P(l, s):
        return (hand[0] + dx_ * l + px_ * s, hand[1] + dy_ * l + py_ * s)
    grip = dark_ or hx("#2a2433")
    a.capsule(P(-hilt, 0), P(8, 0), 11, 10, grip)
    for k in range(3):
        a.capsule(P(-hilt + 6 + k * 8, 0), P(-hilt + 11 + k * 8, 0), 12, 12, light(grip, 0.25))
    a.circle(*P(-hilt - 6, 0), 12, edge); a.circle(*P(-hilt - 6, 0), 6, glow)
    half = w / 2.0
    # guarda e pontas
    a.capsule(P(4, -w - 12), P(4, w + 12), 19, 14, edge)
    a.capsule(P(4, -w - 10), P(4, w + 10), 12, 9, light(edge, 0.25))
    for sgn in (-1, 1):
        a.polygon_rot(*P(6, sgn * (w + 20)), [(12, 0), (0, -13), (-12, 0), (0, 13)], edge, deg + 90)
    lp = [(10, -half), (L * 0.5, -half - 2), (L * 0.66, -half + 5), (L * 0.76, -half + 1), (L * 0.86, -half + 4), (L, 0)]
    rp = [(L * 0.86, half - 4), (L * 0.76, half - 1), (L * 0.66, half - 5), (L * 0.5, half + 2), (10, half)]
    a.poly([P(l, s) for l, s in lp + rp], blade)
    a.poly([P(l, s) for l, s in [(12, -half + 6), (L * 0.5, -half + 5), (L * 0.86, -3), (L * 0.86, 2), (L * 0.5, 3), (12, 2)]], light(blade, 0.2))
    a.poly([P(l, s) for l, s in [(12, half - 8), (L * 0.5, half - 1), (L * 0.86, 4), (L * 0.5, half + 2), (12, half)]], dark(blade, 0.78))
    a.capsule(P(14, 0), P(L * 0.9, 0), 6, 3, with_a(glow, 190))
    for k in range(3):
        l0 = L * (0.24 + 0.2 * k)
        a.polygon_rot(*P(l0, 0), [(0, -9), (5, 0), (0, 9), (-5, 0)], glow, deg + 90)
    a.capsule(P(10, -half + 2), P(10, half - 2), 8, 7, edge)
    return P(L, 0)


def draw_corrupted_knight(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    pl, pld, pll = hx("#3c3f56"), hx("#1c1e2c"), hx("#7278a0")
    glow, glow2 = hx("#a24ae8"), hx("#ecc8ff"); trim, rust = hx("#9a8650"), hx("#5a4a3a")
    cape, caped = hx("#3a1c44"), hx("#22102a")
    cx = 250 + m["dx"] - lean * 0.45; hip_y = G - 116 + m["bob"] * 0.5 + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    # capa rasgada atras
    wv = [math.sin(ph + k * 1.4) * 9 for k in range(4)]
    a.poly([(cx - 30, hip_y - 152), (cx - 74, hip_y - 132), (cx - 104 + wv[0], hip_y - 70), (cx - 116 + wv[1], hip_y + 8), (cx - 92 + wv[2], hip_y - 6), (cx - 84 + wv[3], hip_y + 36), (cx - 64 + wv[1], hip_y + 4), (cx - 50 + wv[0], hip_y + 30), (cx - 34, hip_y - 10)], caped)
    a.poly([(cx - 32, hip_y - 146), (cx - 68, hip_y - 126), (cx - 92 + wv[0], hip_y - 66), (cx - 100 + wv[1], hip_y - 6), (cx - 80 + wv[2], hip_y - 18), (cx - 70 + wv[3], hip_y + 10), (cx - 54 + wv[1], hip_y - 14), (cx - 40 + wv[0], hip_y + 4), (cx - 30, hip_y - 14)], cape)
    # escudo nas costas (kite)
    sx_, sy_ = cx - 62, hip_y - 78
    a.poly([(sx_ - 20, sy_ - 62), (sx_ + 34, sy_ - 54), (sx_ + 36, sy_ + 8), (sx_ + 6, sy_ + 54), (sx_ - 22, sy_ + 12)], pld)
    a.poly([(sx_ - 16, sy_ - 56), (sx_ + 28, sy_ - 49), (sx_ + 30, sy_ + 4), (sx_ + 5, sy_ + 44), (sx_ - 17, sy_ + 8)], pl)
    a.poly([(sx_ - 6, sy_ - 40), (sx_ + 16, sy_ - 36), (sx_ + 8, sy_ + 10), (sx_ + 4, sy_ + 24), (sx_ - 6, sy_ + 6)], with_a(glow, 150))
    a.line([(sx_ - 14, sy_ - 44), (sx_ + 24, sy_ - 40)], trim, 5)
    a.line([(sx_ + 4, sy_ - 26), (sx_ + 14, sy_ - 6), (sx_ + 2, sy_ + 10), (sx_ + 8, sy_ + 24)], glow2, 4)
    # pernas com grevas
    for front, off in ((False, -22), (True, 22)):
        if row in ("walk", "run"):
            ang = (22 if row == "walk" else 32) * st * (1 if front else -1)
        elif atk:
            ang = (20 if front else -14) + [0, 4, 8, 10, 6, 0][f]
        elif row == "death":
            ang = [2, 8, 16, 22, 26, 26][f] * (1 if front else -0.4)
        elif row == "stun":
            ang = 8 if front else -6
        else:
            ang = 6 if front else -6
        col = pll if front else pl
        kn = _limb(a, (cx + off, hip_y + 2), ang, 56, 40, 32, pld)
        a.capsule((cx + off - 16, hip_y - 2), kn, 38, 30, col) if False else None
        kn2 = _limb(a, (cx + off, hip_y + 2), ang, 52, 34, 28, col)
        a.circle(kn[0], kn[1], 19, pld); a.circle(kn[0], kn[1], 14, pll)
        a.polygon_rot(kn[0] + 12, kn[1] - 4, [(0, -9), (20, 0), (0, 9)], trim, ang)
        ft = _limb(a, kn, ang - 8 if front else ang + 6, 52, 32, 36, col)
        a.poly([(ft[0] - 24, ft[1] - 18), (ft[0] + 38, ft[1] - 16), (ft[0] + 46, ft[1] + 6), (ft[0] + 30, ft[1] + 18), (ft[0] - 26, ft[1] + 18)], pld)
        a.poly([(ft[0] - 20, ft[1] - 15), (ft[0] + 34, ft[1] - 13), (ft[0] + 38, ft[1] + 2), (ft[0] - 22, ft[1] + 4)], col)
        a.line([(ft[0] - 18, ft[1] + 8), (ft[0] + 36, ft[1] + 8)], trim, 4)
    # saiote e tronco
    for k in range(3):
        tx0 = cx - 42 + k * 28
        a.rect(tx0, hip_y - 14, tx0 + 30, hip_y + 34, pld, 6); a.rect(tx0 + 2, hip_y - 12, tx0 + 26, hip_y + 28, pl, 5)
        a.line([(tx0 + 4, hip_y + 24), (tx0 + 24, hip_y + 24)], trim, 3)
    tl = cx - lean * 0.7
    a.poly([(tl - 48, hip_y - 148), (tl + 44, hip_y - 148), (tl + 52, hip_y - 96), (tl + 42, hip_y - 30), (tl + 20, hip_y - 60), (tl, hip_y - 26), (tl - 22, hip_y - 58), (tl - 44, hip_y - 30), (tl - 54, hip_y - 98)], pld)
    a.poly([(tl - 42, hip_y - 142), (tl + 38, hip_y - 142), (tl + 44, hip_y - 96), (tl + 36, hip_y - 42), (tl + 16, hip_y - 66), (tl - 2, hip_y - 38), (tl - 20, hip_y - 64), (tl - 38, hip_y - 44), (tl - 46, hip_y - 96)], pl)
    a.poly([(tl - 36, hip_y - 136), (tl + 4, hip_y - 136), (tl - 2, hip_y - 70), (tl - 30, hip_y - 84)], pll)
    a.ellipse(tl + 18, hip_y - 104, 22, 30, dark(pl, 0.85))
    # rachaduras brilhantes no peito
    for k, (x0, y0, x1, y1, x2, y2) in enumerate([(tl + 6, hip_y - 134, tl + 16, hip_y - 100, tl + 8, hip_y - 76), (tl - 26, hip_y - 122, tl - 14, hip_y - 96, tl - 24, hip_y - 74), (tl + 30, hip_y - 120, tl + 24, hip_y - 100, tl + 34, hip_y - 86)]):
        a.line([(x0, y0), (x1, y1), (x2, y2)], with_a(glow, 170), 7)
        a.line([(x0, y0), (x1, y1), (x2, y2)], glow2, 3)
    a.rect(tl - 50, hip_y - 24, tl + 48, hip_y - 6, pld, 6); a.rect(tl - 46, hip_y - 22, tl + 44, hip_y - 9, trim, 4)
    a.polygon_rot(tl - 2, hip_y - 15, [(0, -12), (12, 0), (0, 12), (-12, 0)], glow2, 0)
    a.polygon_rot(tl - 2, hip_y - 15, [(0, -7), (7, 0), (0, 7), (-7, 0)], glow, 0)
    # ombreiras
    shb = (tl - 46, hip_y - 132)
    a.ellipse(shb[0] - 6, shb[1] + 6, 36, 28, pld); a.ellipse(shb[0] - 4, shb[1] + 2, 32, 24, dark(pl, 0.9))
    sha = (tl + 40, hip_y - 132)
    a.poly([(sha[0] - 30, sha[1] + 20), (sha[0] - 34, sha[1] - 14), (sha[0] - 6, sha[1] - 34), (sha[0] + 32, sha[1] - 26), (sha[0] + 42, sha[1] + 6), (sha[0] + 26, sha[1] + 24)], pld)
    a.poly([(sha[0] - 26, sha[1] + 16), (sha[0] - 28, sha[1] - 10), (sha[0] - 6, sha[1] - 28), (sha[0] + 26, sha[1] - 21), (sha[0] + 34, sha[1] + 4), (sha[0] + 20, sha[1] + 18)], pll)
    a.line([(sha[0] - 22, sha[1] - 8), (sha[0] - 4, sha[1] - 22), (sha[0] + 22, sha[1] - 16)], trim, 5)
    a.polygon_rot(sha[0] + 26, sha[1] - 36, [(0, 16), (10, -14), (-10, -14)], pld, 20)
    # elmo com chifres
    hd = (tl + 10 + lean * 0.8, hip_y - 182)
    if row == "stun":
        hd = (hd[0] + 9 * sn, hd[1] + 6 + 2 * m["cs"])
    for sgn, dxo in ((1, 0), (-1, -16)):
        pts = [(hd[0] + dxo - 10, hd[1] - 36), (hd[0] + dxo - 40, hd[1] - 44), (hd[0] + dxo - 62, hd[1] - 28), (hd[0] + dxo - 70, hd[1] - 2)]
        a.capsule(pts[0], pts[1], 22, 16, pld); a.capsule(pts[1], pts[2], 16, 11, pll if sgn == 1 else pl); a.capsule(pts[2], pts[3], 11, 5, trim)
    a.poly([(hd[0] - 40, hd[1] - 26), (hd[0] - 22, hd[1] - 44), (hd[0] + 22, hd[1] - 42), (hd[0] + 40, hd[1] - 20), (hd[0] + 44, hd[1] + 14), (hd[0] + 30, hd[1] + 38), (hd[0] - 8, hd[1] + 44), (hd[0] - 36, hd[1] + 22)], pld)
    a.poly([(hd[0] - 34, hd[1] - 22), (hd[0] - 18, hd[1] - 38), (hd[0] + 18, hd[1] - 36), (hd[0] + 34, hd[1] - 18), (hd[0] + 38, hd[1] + 12), (hd[0] + 26, hd[1] + 32), (hd[0] - 8, hd[1] + 38), (hd[0] - 30, hd[1] + 18)], pl)
    a.poly([(hd[0] - 30, hd[1] - 18), (hd[0] + 2, hd[1] - 34), (hd[0] + 14, hd[1] - 28), (hd[0] - 16, hd[1] - 12)], pll)
    a.capsule((hd[0] - 18, hd[1] - 34), (hd[0] - 4, hd[1] - 66), 16, 8, trim)
    # viseira em T com brilho
    vis = [3, 3, 10, 18, 10, 4][f] if atk else 4
    a.rect(hd[0] - 6, hd[1] - 8, hd[0] + 34, hd[1] + 2 + vis * 0.4, hx("#120c1c"), 3)
    a.rect(hd[0] + 12, hd[1] - 6, hd[0] + 20, hd[1] + 26, hx("#120c1c"), 2)
    if row != "stun":
        a.rect(hd[0] + 4, hd[1] - 4, hd[0] + 30, hd[1] - 0 + vis * 0.3, glow, 2)
        a.rect(hd[0] + 8, hd[1] - 3, hd[0] + 26, hd[1] - 1 + vis * 0.2, glow2, 2)
        _glow_dot(a, hd[0] + 18, hd[1] + 2, 12, glow, 80)
    else:
        for ex in (hd[0] + 6, hd[0] + 26):
            a.line([(ex - 6, hd[1] - 2), (ex, hd[1] + 4), (ex + 6, hd[1] - 2)], glow2, 3)
    # braco de tras (punho fechado)
    if atk:
        bd_, bb_ = [-70, -100, -30, 66, 84, 62][f], [50, 40, 54, 18, 6, 20][f]
    elif row in ("skill", "windup"):
        bd_, bb_ = [-60, -80, -70, 70, 84, 70][f], [44, 36, 44, 14, 8, 18][f]
    elif row == "run":
        bd_, bb_ = 34 + 26 * sn, 36
    elif row == "walk":
        bd_, bb_ = 14 - 20 * sn, 40
    elif row == "hit":
        bd_, bb_ = -20 + 8 * f, 30
    elif row == "stun":
        bd_, bb_ = 6, 12
    else:
        bd_, bb_ = 16 + 8 * sn, 40
    eb = _limb(a, shb, bd_, 54, 34, 30, pl)
    a.circle(eb[0], eb[1], 17, pld); a.circle(eb[0] - 2, eb[1] - 2, 12, pll)
    hb = _limb(a, eb, bd_ + bb_, 52, 36, 32, pld)
    a.circle(hb[0], hb[1], 20, pl); a.circle(hb[0] - 4, hb[1] - 4, 14, pll)
    # braco da frente + espada grande
    if atk:
        ad, ab = [-74, -102, -34, 60, 78, 58][f], [46, 40, 52, 16, 6, 18][f]
    elif row in ("skill", "windup"):
        ad, ab = [-70, -88, -74, 66, 78, 66][f], [42, 36, 42, 14, 8, 16][f]
    elif row == "run":
        ad, ab = 30 + 24 * sn, 34
    elif row == "walk":
        ad, ab = 12 - 20 * sn, 38
    elif row == "hit":
        ad, ab = -18 + 8 * f, 28
    elif row == "stun":
        ad, ab = 4, 10
    else:
        ad, ab = 22 + 8 * sn, 50
    ea = _limb(a, sha, ad, 54, 36, 32, pll)
    a.circle(ea[0], ea[1], 18, pld); a.circle(ea[0] - 2, ea[1] - 2, 13, pll)
    ha = _limb(a, ea, ad + ab, 52, 38, 34, pl)
    a.circle(ha[0], ha[1], 21, pl); a.circle(ha[0] - 4, ha[1] - 4, 15, pll)
    if atk:
        sdeg = [-60, -96, -30, 76, 112, 96][f]
    elif row in ("skill", "windup"):
        sdeg = [-30, -38, -30, 70, 100, 84][f]
    elif row == "run":
        sdeg = 96
    elif row == "walk":
        sdeg = 34
    elif row == "hit":
        sdeg = 54 + 6 * math.sin(m["cs"] * 2)
    elif row == "stun":
        sdeg = 82
    elif row == "death":
        sdeg = 60 + f * 12
    elif row == "spawn":
        sdeg = 12 + 18 * (1 - f / 5.0)
    else:
        sdeg = 20 + 6 * sn
    tip = _greatsword(a, (ha[0] + 2, ha[1] - 2), sdeg, 132, hx("#4a4560"), trim, glow2, 22, 30, hx("#241e2e"))
    # efeitos
    vf1, vf2 = FXC["void"]
    pf1, pf2 = hx("#c47af0"), hx("#f4e0ff")
    if atk:
        _fx_cast(a, m, tip[0], tip[1], pf1, pf2, "hit" if row == "attack" else "special", 1.3 if row == "attack" else 1.65)
    elif row in ("skill", "windup"):
        _fx_cast(a, m, tip[0], tip[1], pf1, pf2, "charge" if row == "windup" else "skill", 1.2)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 64, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.15)
    elif row == "spawn":
        for k in range(3):
            rr_ = 34 + k * 22 + 52 * (f / 5.0)
            a.ering(cx, G - 6, rr_, rr_ * 0.3, with_a(vf1, int(150 * (1 - f / 6.0))), 5)
        _fx_cast(a, m, cx, hip_y - 90, vf1, glow2, None, 1.0)
    elif row == "death":
        _glow_dot(a, tl, hip_y - 96, 30 + f * 10, vf1, 110 - f * 16)
        for k in range(3):
            _glow_dot(a, cx - 40 + k * 40, hip_y - 20 - k * 30 - f * 8, 10, vf2, 130 - f * 18)
    else:
        _glow_dot(a, tl, hip_y - 96, 22, vf1, 55)
        _glow_dot(a, tip[0], tip[1], 10, glow2, 70)


# ------------------------------------------------------------------ dragao
def _reach(a, sh, target, L1, L2, w0, w1, col):
    vx, vy = target[0] - sh[0], target[1] - sh[1]; d = max(1.0, math.hypot(vx, vy))
    ux, uy = vx / d, vy / d
    ex, ey = sh[0] + ux * L1 * 0.62 - uy * L1 * 0.42, sh[1] + uy * L1 * 0.62 + ux * L1 * 0.42
    a.capsule(sh, (ex, ey), w0, (w0 + w1) * 0.5, col)
    a.capsule((ex, ey), target, (w0 + w1) * 0.5, w1, col)
    a.circle(ex, ey, (w0 + w1) * 0.25, light(col, 0.18))
    return (ex, ey)


def draw_dragon(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    # verde-esmeralda para contrastar em matiz com o demonio (vermelho)
    sc, scd, scl = hx("#2f7a4a"), hx("#1a4630"), hx("#5fb46e")
    belly, bone = hx("#d8a25a"), hx("#e8dcc0")
    mem, memd = hx("#3a9a6a"), hx("#1e5a3e")
    ff1, ff2 = FXC["fire"]; ff3 = hx("#fff2c0")
    cx = 232 + m["dx"] - lean * 0.5; hip_y = G - 128 + m["bob"] * 0.6 + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    fl = row in ("fury", "phase", "windup", "special_a", "skill")
    maw = 0.0
    if row in ("skill", "special_attack", "special_a", "windup", "intro"):
        maw = [0.0, 0.3, 0.8, 1.0, 0.9, 0.5][f]
    elif row == "fury":
        maw = [0.5, 0.8, 1.0, 0.9, 0.8, 0.5][f]
    elif row == "attack":
        maw = [0.0, 0.4, 0.8, 0.5, 0.2, 0.0][f]
    elif row == "special_death":
        maw = [0.6, 0.8, 1.0, 0.8, 0.5, 0.3][f]
    # asa distante
    flap = 8 * sn - (16 if row == "run" else 0) - (26 if row == "hit" else 0) + 8 * math.sin(ph + 0.6)
    if row == "stun":
        flap = 30
    elif atk:
        flap = [6, -18, -40, -26, -6, 6][f]
    elif row in ("intro", "fury", "phase", "windup"):
        flap = -34 + 10 * sn
    elif row == "special_death":
        flap = [0, 16, 30, 42, 52, 58][f]
    elif row == "spawn":
        flap = 40 - 8 * f
    wr = (cx - 28, hip_y - 128)
    _wing(a, (wr[0] - 16, wr[1] + 14), flap - 12, 1.72 if fl else 1.5, memd, dark(sc, 1.1), 0.5)
    # cauda
    tw = 22 * sn + (12 if row == "stun" else 0)
    px_, py_ = cx - 58, hip_y + 18
    seg = [(px_, py_)]
    for k in range(6):
        px_ -= 40 - k * 2; py_ += (14 if k < 2 else 4) - tw * (0.25 + 0.14 * k) * (1 if k % 2 == 0 else 0.6)
        seg.append((px_, py_))
    for k in range(len(seg) - 1):
        w_ = 62 - k * 8
        a.shaded_capsule(seg[k], seg[k + 1], w_, max(10, w_ - 9), scd if k % 2 == 0 else sc)
    for k in range(1, len(seg) - 1):
        px0, py0 = seg[k]
        a.poly([(px0 - 10, py0 - 22), (px0 - 4, py0 - 44), (px0 + 12, py0 - 26)], bone)
    tipx, tipy = seg[-1]
    a.polygon_rot(tipx - 12, tipy, [(0, -30), (20, -8), (34, 6), (16, 12), (2, 24), (-8, 6)], bone, 200)
    # perna distante
    for front, off, col in ((False, -34, scd), (True, 24, sc)):
        if row in ("walk", "run"):
            ang = (24 if row == "walk" else 36) * st * (1 if front else -1)
        elif atk:
            ang = (20 if front else -18) + [0, 4, 10, 8, 4, 0][f]
        elif row == "stun":
            ang = 10 if front else -8
        elif row == "spawn":
            ang = (8 + 6 * f) if front else (-8 - 4 * f)
        else:
            ang = 10 if front else -10
        hp = (cx + off, hip_y + 2 + (m["sw"] if front else 0))
        kn = _limb(a, hp, ang + 16, 58, 68, 44, col)
        a.ellipse(kn[0] - 4, kn[1], 26, 24, col); a.ellipse(kn[0] - 10, kn[1] - 8, 14, 12, light(col, 0.18))
        sh_ = _limb(a, kn, ang - 26, 56, 34, 26, col)
        a.ellipse(sh_[0] + 12, sh_[1] + 6, 28, 16, col)
        for k in range(3):
            dx_ = sh_[0] + 28, sh_[1] + 4 + k * 4
            a.poly([(dx_[0], dx_[1]), (dx_[0] + 26, dx_[1] + 8 + k * 4), (dx_[0] + 2, dx_[1] + 10 + k * 4)], bone)
    # corpo
    a.ellipse(cx - 6, hip_y - 42, 84, 62, scd); a.ellipse(cx, hip_y - 48, 78, 56, sc)
    a.ellipse(cx - 18, hip_y - 70, 46, 22, scl)
    a.ellipse(cx + 10, hip_y - 32, 56, 30, belly)
    for k in range(4):
        a.arc(cx - 14 + k * 18, hip_y - 28, 30, 0.5, 1.4, dark(belly, 0.78), 4)
    for k in range(4):
        a.poly([(cx - 50 + k * 22, hip_y - 96), (cx - 40 + k * 22, hip_y - 122), (cx - 28 + k * 22, hip_y - 94)], bone if k % 2 else scl)
    # braco dianteiro (garra)
    shf = (cx + 44, hip_y - 40)
    if atk:
        fd, fb = [-50, -90, -20, 66, 80, 50][f], [40, 36, 44, 16, 10, 24][f]
    elif row in ("skill", "windup", "fury"):
        fd, fb = [-60, -74, -66, 20, 40, -20][f], [42, 38, 40, 30, 26, 34][f]
    else:
        fd, fb = 26 + 10 * sn, 46
    _, fh = _arm(a, shf, fd, fb, 38, 34, 26, 20, sc)
    a.circle(fh[0], fh[1], 15, sc)
    for k in range(3):
        _claw(a, (fh[0] + 8, fh[1] + (k - 1) * 6), 96 + (k - 1) * 24, 24, bone, 1, 0, 8)
    # pescoco e cabeca
    hd_base = (cx + 56, hip_y - 118)
    hd_off = [0, -4, 8, 16, 12, 4][f] if atk else ([10, 14, 18, 14, 8, 2][f] if row in ("skill", "special_attack", "special_a", "windup") else 0)
    hd = (hd_base[0] + 54 + hd_off + lean * 0.6, hd_base[1] - 86 + (10 * m["cs"] if row == "stun" else 0) + (8 if row in ("hit",) else 0) - (14 if row == "fury" else 0))
    nk = []
    for k in range(5):
        t_ = k / 4.0
        nk.append((hd_base[0] + (hd[0] - 26 - hd_base[0]) * t_, hd_base[1] + (hd[1] + 18 - hd_base[1]) * t_ - 18 * math.sin(t_ * math.pi)))
    for k in range(len(nk) - 1):
        a.shaded_capsule(nk[k], nk[k + 1], 58 - k * 7, 52 - k * 7, sc if k % 2 == 0 else scd)
    for k in range(1, len(nk) - 1):
        a.ellipse(nk[k][0] - 16, nk[k][1] + 4, 16, 12, dark(belly, 0.9))
    # cabeca
    a.poly([(hd[0] - 40, hd[1] - 20), (hd[0] - 14, hd[1] - 38), (hd[0] + 26, hd[1] - 34), (hd[0] + 46, hd[1] - 20), (hd[0] + 48, hd[1] - 4), (hd[0] + 18, hd[1] + 4), (hd[0] - 18, hd[1] + 6), (hd[0] - 40, hd[1] + 6)], sc)
    a.poly([(hd[0] - 34, hd[1] - 20), (hd[0] - 10, hd[1] - 34), (hd[0] + 20, hd[1] - 30), (hd[0] + 10, hd[1] - 16), (hd[0] - 22, hd[1] - 10)], scl)
    # chifres
    for sgn, yoff in ((1, 0), (-1, 10)):
        p0 = (hd[0] - 22, hd[1] - 28 + yoff); p1 = (p0[0] - 34, p0[1] - 14); p2 = (p1[0] - 34, p1[1] + 4)
        a.capsule(p0, p1, 16, 11, bone if sgn == 1 else dark(bone, 0.85)); a.capsule(p1, p2, 11, 4, bone if sgn == 1 else dark(bone, 0.85))
    for k in range(3):
        p0 = (hd[0] - 8 - k * 12, hd[1] - 30)
        a.poly([p0, (p0[0] - 4, p0[1] - 18), (p0[0] + 10, p0[1] - 4)], bone)
    # mandibula
    op = maw * 26
    jaw = [(hd[0] - 22, hd[1] + 4), (hd[0] + 14, hd[1] + 2), (hd[0] + 46, hd[1] - 2 + op * 0.2), (hd[0] + 44, hd[1] + 8 + op), (hd[0] + 16, hd[1] + 14 + op), (hd[0] - 20, hd[1] + 14 + op * 0.6)]
    a.poly(jaw, dark(belly, 0.92))
    for k in range(4):
        tx_ = hd[0] + 12 + k * 9
        a.poly([(tx_, hd[1] - 2 + op * 0.2), (tx_ + 4, hd[1] + 8 + op * 0.2), (tx_ + 8, hd[1] - 2 + op * 0.2)], bone)
        a.poly([(tx_ + 2, hd[1] + 2 + op), (tx_ + 6, hd[1] - 6 + op), (tx_ + 10, hd[1] + 2 + op)], bone)
    if maw > 0.15:
        a.poly([(hd[0] + 4, hd[1] + 2), (hd[0] + 46, hd[1] - 2 + op * 0.2), (hd[0] + 44, hd[1] + 8 + op), (hd[0] + 12, hd[1] + 10 + op * 0.7)], hx("#0e2a1c"))
        _glow_dot(a, hd[0] + 32, hd[1] + 6 + op * 0.5, 8 + 6 * maw, ff1, 180)
        _glow_dot(a, hd[0] + 34, hd[1] + 6 + op * 0.5, 5 + 3 * maw, ff2, 230)
    # narina e olho
    a.circle(hd[0] + 34, hd[1] - 20, 4, hx("#123020"))
    brow = [0, 0, -4, -8, -4, 0][f] if atk else 0
    _eye(a, hd[0] + 10, hd[1] - 24, 7, hx("#ffd23a") if row != "stun" else hx("#7a7a8a"), 1.4, slit=True)
    a.capsule((hd[0] - 12, hd[1] - 36 + brow), (hd[0] + 26, hd[1] - 30 + brow), 12, 7, scd)
    if row == "stun":
        a.line([(hd[0] + 2, hd[1] - 28), (hd[0] + 10, hd[1] - 20), (hd[0] + 18, hd[1] - 28)], bone, 3)
    # asa proxima (sobre o corpo)
    _wing(a, (wr[0] + 10, wr[1] + 4), flap + 8, 1.92 if fl else 1.66, mem, bone, 0.0)
    # fogo
    if row in ("skill", "special_attack", "special_a", "fury") and maw > 0.3:
        bx, by = hd[0] + 46, hd[1] + 4 + op * 0.5
        ln = 64 + 80 * m["fx"]
        a.poly([(bx, by - 8 - 6 * maw), (bx + ln * 0.5, by - 20 * maw), (bx + ln, by - 4), (bx + ln * 0.5, by + 18 * maw), (bx, by + 10 + 6 * maw)], with_a(ff1, 200))
        a.poly([(bx, by - 4 - 4 * maw), (bx + ln * 0.45, by - 12 * maw), (bx + ln * 0.86, by - 2), (bx + ln * 0.45, by + 10 * maw), (bx, by + 4 + 4 * maw)], with_a(ff2, 220))
        a.poly([(bx, by - 2), (bx + ln * 0.42, by - 5), (bx + ln * 0.66, by), (bx + ln * 0.42, by + 5), (bx, by + 2)], with_a(ff3, 240))
        _fx_cast(a, m, bx + ln * 0.8, by, ff1, ff2, "special" if row != "skill" else "big", 1.6)
    elif atk:
        _fx_cast(a, m, fh[0] + 20, fh[1] + 4, ff1, ff2, "hit" if row == "attack" else "big", 1.4)
    elif row == "hit":
        _fx_cast(a, m, cx + 30, hip_y - 70, hx("#fff0c0"), hx("#ff9a5a"), "impact", 1.3)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 70, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.3)
    elif row == "spawn":
        for k in range(3):
            rr_ = 46 + k * 30 + 70 * (f / 5.0)
            a.ering(cx + 10, G - 6, rr_, rr_ * 0.32, with_a(ff1, int(160 * (1 - f / 6.0))), 6)
        _fx_cast(a, m, cx + 6, hip_y - 60, ff1, ff2, None, 1.4)
    elif row == "fury":
        _fx_cast(a, m, cx + 6, hip_y - 96, ff1, ff2, "rage", 1.9)
    elif row == "phase":
        _fx_cast(a, m, cx + 6, hip_y - 96, ff2, ff1, "burst", 1.9)
    elif row == "special_death":
        _fx_cast(a, m, cx + 10, hip_y - 70, ff1, ff2, "burst", 2.0)
        for k in range(4):
            _glow_dot(a, cx - 50 + k * 34, hip_y - 30 - k * 26 - f * 12, 14 - k * 2, ff2 if k % 2 else ff1, 160 - f * 20)
    elif row == "intro":
        _fx_cast(a, m, hd[0] + 30, hd[1] - 10, ff1, ff2, "summon", 1.5)
    elif row == "windup":
        _fx_cast(a, m, hd[0] + 40, hd[1] + 4, ff1, ff3, "charge", 1.6)
    elif row == "death":
        _fx_cast(a, m, cx + 10, hip_y - 70, ff1, ff2, "burst", 1.3)
    else:
        _glow_dot(a, hd[0] + 42, hd[1] + 2, 7, ff1, 80)


# ------------------------------------------------------------------ elementais (gelo e fogo)
def _shard(a, x, y, w, h, ca, cb, cl, deg=0.0):
    pts = [(0, -h), (w, -h * 0.25), (w * 0.8, h * 0.72), (0, h), (-w * 0.8, h * 0.72), (-w, -h * 0.25)]
    a.polygon_rot(x, y, pts, cb, deg)
    a.polygon_rot(x, y, [(0, -h), (w * 0.82, -h * 0.25), (w * 0.66, h * 0.62), (0, h * 0.86), (-w * 0.24, -h * 0.2)], ca, deg)
    a.polygon_rot(x, y, [(0, -h * 0.92), (w * 0.34, -h * 0.2), (w * 0.14, h * 0.3), (-w * 0.14, -h * 0.1)], cl, deg)


def draw_ice_elemental(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    deep, mid, lt, wh = hx("#22608e"), hx("#58b4e2"), hx("#aeeafc"), hx("#effcff")
    ic1, ic2 = FXC["ice"]
    cx = 252 + m["dx"] - lean * 0.6
    atk = row in ("attack", "special_attack", "special_a")
    hover = 14 * math.sin(ph)
    if row == "spawn":
        hover += 48 * (1.0 - f / 5.0)
    elif row == "death":
        hover += [0, 6, 16, 28, 40, 52][f]
    elif row == "stun":
        hover = 6 + 2 * m["cs"]
    by = G - 150 + hover + m["dy"] + m["bob"] * 0.5
    sink = f / 5.0 if row == "spawn" else 0.0
    # nevoa e cristais no chao
    for k in range(3):
        a.ellipse(cx + (k - 1) * 38, G - 6, 52 - k * 6, 12, with_a(ic1, 70))
    if row not in ("death", "spawn") or row == "spawn":
        for k, (ox, hh, deg) in enumerate(((-64, 26, -18), (-38, 38, -8), (62, 30, 16), (40, 22, 8))):
            if row == "spawn" and k % 2 == 0:
                hh *= 0.4 + 0.6 * sink
            _shard(a, cx + ox, G - hh * 0.5 + 4, 10, hh, with_a(mid, 210), with_a(deep, 220), with_a(lt, 220), deg + (0 if row != "spawn" else 0))
    # anel de estilhacos orbitando
    n_orb = 4
    for k in range(n_orb):
        ang = ph + k * math.tau / n_orb
        ox = cx + math.cos(ang) * 96
        oy = by - 54 + math.sin(ang) * 26
        sz = 13 + 3 * math.sin(ang)
        if row == "death":
            ox += (k - 1.5) * 28 * (f / 5.0); oy += 30 * (f / 5.0) ** 2
        if row == "special_attack" or row == "special_a":
            rr_ = 66 + f * 18
            ox = cx + math.cos(k * math.tau / 4 + 0.4) * rr_; oy = by - 50 + math.sin(k * math.tau / 4 + 0.4) * rr_ * 0.7
        _shard(a, ox, oy, sz, sz * 2.1, mid, deep, wh, math.degrees(ang) * 0.4 + k * 30)
    # corpo: cristal central + ombros
    a.polygon_rot(cx, by - 4, [(-26, 34), (-42, -30), (-30, -74), (0, -96), (34, -72), (44, -28), (26, 36), (0, 48)], deep)
    a.polygon_rot(cx, by - 4, [(-30, 28), (-36, -28), (-26, -70), (0, -90), (28, -68), (36, -26), (20, 28), (-2, 40)], mid)
    a.polygon_rot(cx - 8, by - 22, [(-16, 20), (-20, -26), (-10, -58), (6, -74), (14, -42), (2, -12), (-2, 22)], lt)
    a.polygon_rot(cx - 6, by - 30, [(0, -22), (8, -4), (2, 16), (-8, 0)], with_a(wh, 235))
    if row != "stun":
        _glow_dot(a, cx + 4, by - 40, 22, ic1, 110)
        _glow_dot(a, cx + 4, by - 40, 11, wh, 230)
    # cabeca de cristal
    hd = (cx + 8 + lean * 0.8, by - 106)
    if row == "stun":
        hd = (hd[0] + 8 * sn, hd[1] + 7)
    _shard(a, hd[0], hd[1], 27, 38, mid, deep, lt, 0 if row != "stun" else 14 * sn)
    a.poly([(hd[0] - 16, hd[1] - 28), (hd[0] - 8, hd[1] - 54), (hd[0] + 2, hd[1] - 30)], lt)
    a.poly([(hd[0] + 10, hd[1] - 30), (hd[0] + 20, hd[1] - 50), (hd[0] + 24, hd[1] - 24)], mid)
    if row == "stun":
        for ex in (hd[0] - 4, hd[0] + 14):
            a.line([(ex - 5, hd[1] - 2), (ex, hd[1] + 4), (ex + 5, hd[1] - 2)], wh, 3)
    else:
        for ex, ew in ((hd[0] - 2, 5), (hd[0] + 14, 4)):
            _glow_dot(a, ex, hd[1] - 2, ew + 4, ic2, 120)
            a.ellipse(ex, hd[1] - 2, ew * 0.62, ew, wh if row != "fury" else (255, 255, 255, 255))
    # bracos: cachos de estilhacos flutuantes
    for side, shx, shy in ((-1, cx - 56, by - 46), (1, cx + 54, by - 44)):
        if side == 1:
            if atk:
                ad, ab = [-84, -114, -24, 62, 82, 58][f], [46, 40, 56, 18, 6, 20][f]
            elif row in ("skill", "windup"):
                ad, ab = [-70, -86, -74, 22, 36, 4][f], [40, 34, 42, 30, 24, 36][f]
            elif row == "run":
                ad, ab = 40 + 22 * sn, 34
            elif row == "walk":
                ad, ab = 20 - 18 * sn, 40
            elif row == "hit":
                ad, ab = -22 + 7 * f, 30
            elif row == "stun":
                ad, ab = 6, 12
            else:
                ad, ab = 24 + 9 * sn, 44
            ex_, hx_ = _arm(a, (shx, shy), ad, ab, 42, 40, 18, 13, mid)
            hnd = (hx_[0], hx_[1])
        else:
            if atk:
                bd_ = [-70, -100, -30, 60, 78, 56][f]
            elif row == "run":
                bd_ = 34 + 24 * sn
            elif row == "walk":
                bd_ = 14 - 18 * sn
            elif row == "hit":
                bd_ = -18 + 6 * f
            elif row == "stun":
                bd_ = 4
            else:
                bd_ = 16 + 9 * sn
            ex_, hx_ = _arm(a, (shx, shy), bd_, 40, 42, 40, 18, 13, deep)
            hnd = (hx_[0], hx_[1])
        a.circle(ex_[0], ex_[1], 10, lt)
        _shard(a, hnd[0] + (side * 6), hnd[1] + 4, 14, 26, lt, mid, wh, side * 16 + (10 * sn if not atk else [0, 0, 20, 60, 70, 40][f]))
        _shard(a, hnd[0] + side * 4, hnd[1] + 22, 8, 15, wh, lt, wh, side * 30)
        if side == 1:
            hand = (hnd[0] + 10, hnd[1])
    # efeitos
    if atk:
        _fx_cast(a, m, hand[0] + 10, hand[1] + 6, ic1, ic2, "hit" if row == "attack" else "big", 1.3 if row == "attack" else 1.6)
        if row != "attack":
            for k in range(2):
                rr_ = 40 + k * 26 + 44 * m["fx"]
                a.ering(cx + 10, by - 40, rr_, rr_ * 0.7, with_a(wh, int(160 * m["fx"])), 5)
    elif row == "skill":
        px = hand[0] + 26 + 76 * m["fx"]; py = hand[1] - 2
        _glow_dot(a, px, py, 15, ic1, 210); _glow_dot(a, px, py, 8, wh, 240)
        a.polygon_rot(px + 6, py, [(0, -13), (20, 0), (0, 13), (-8, 0)], wh, 0)
        a.line([(hand[0] + 6, hand[1]), (px, py)], with_a(wh, int(200 * m["fx"])), 7)
        _fx_cast(a, m, hand[0] + 18, hand[1], ic1, ic2, "skill", 1.0)
    elif row in ("windup",):
        _fx_cast(a, m, cx + 4, by - 40, ic1, ic2, "charge", 1.2)
    elif row == "fury":
        _fx_cast(a, m, cx + 4, by - 60, ic2, wh, "rage", 1.4)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 48, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.1)
    elif row == "spawn":
        for k in range(3):
            rr_ = 34 + k * 22 + 54 * (f / 5.0)
            a.ering(cx, G - 6, rr_, rr_ * 0.3, with_a(wh, int(170 * (1 - f / 6.0))), 5)
        _fx_cast(a, m, cx, by - 30, ic1, ic2, None, 1.0)
    elif row == "death":
        _fx_cast(a, m, cx, by - 30, ic1, ic2, "burst", 1.2)
        for k in range(4):
            _glow_dot(a, cx - 40 + k * 26, by + 10 - k * 12 + f * 8, 9, wh, 130 - f * 20)
    else:
        for k in range(3):
            _glow_dot(a, cx - 34 + k * 32 + 8 * math.sin(ph + k), by - 114 - 6 * math.sin(ph * 1.3 + k), 4, wh, 90)


def _flame_shape(a, x, y, w, h, co, cm, ci, ph=0.0, sway=0.0):
    def L(t, side):
        wid = w * 0.5 * (1 - t) ** 0.85
        wob = math.sin(ph + t * 5.2) * w * 0.16 * t + sway * t * t
        return (x + side * wid + wob, y - h * t)
    for col, kk in ((co, 1.0), (cm, 0.74), (ci, 0.5)):
        ts = [0, 0.14, 0.28, 0.42, 0.56, 0.7, 0.84, 0.95]
        tip = (L(1.0, 0)[0] + math.sin(ph + 1.3) * w * 0.2, y - h * (1.0 + 0.12 * (1 - kk)) * (0.94 + 0.06 * kk))
        pts = [L(t, -1) for t in ts] + [tip] + [L(t, 1) for t in reversed(ts)]
        pts = [(x + (px_ - x) * kk - sway * (1 - kk) * 0.4, y - (y - py_) * (0.4 + 0.6 * kk)) for px_, py_ in pts]
        a.poly(pts, col)


def draw_fire_elemental(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    red, org, yel, wh = hx("#c43a14"), hx("#ff7a1e"), hx("#ffd24a"), hx("#fff6c8")
    rock, rockl = hx("#3a2420"), hx("#6a4636")
    ff1, ff2 = FXC["fire"]
    cx = 250 + m["dx"] - lean * 0.6
    atk = row in ("attack", "special_attack", "special_a")
    hover = 12 * math.sin(ph)
    scale_ = 1.0
    if row == "spawn":
        hover += 34 * (1.0 - f / 5.0); scale_ = 0.35 + 0.65 * (f / 5.0)
    elif row == "death":
        hover += [0, 4, 10, 18, 28, 38][f]; scale_ = 1.0 - 0.11 * f
    elif row == "stun":
        hover = 5 + 2 * m["cs"]; scale_ = 0.92
    elif row == "fury":
        scale_ = 1.1 + 0.03 * sn
    by = G - 58 + hover + m["dy"] + m["bob"] * 0.5
    # chamas no chao
    for k in range(3):
        fx_ = cx - 42 + k * 42
        _flame_shape(a, fx_, G - 2, 34, 46 - k % 2 * 12 + 8 * math.sin(ph + k), with_a(org, 200), with_a(yel, 170), wh if k == 1 else wh, ph + k * 1.2)
    # pedras magmaticas orbitando
    for k in range(3):
        ang = ph * 1.0 + k * math.tau / 3
        ox = cx + math.cos(ang) * 100; oy = by - 110 + math.sin(ang * 0.9) * 22 - (m["bob"] * 0.3)
        if row == "death":
            oy += 60 * (f / 5.0); ox += (k - 1) * 22 * (f / 5.0)
        sz = 13 + 2 * math.sin(ang * 2)
        a.polygon_rot(ox, oy, [(-sz, -sz * 0.5), (0, -sz), (sz, -sz * 0.3), (sz * 0.7, sz * 0.8), (-sz * 0.6, sz)], rock, k * 30)
        a.line([(ox - sz * 0.5, oy - sz * 0.2), (ox, oy + sz * 0.2), (ox + sz * 0.5, oy - sz * 0.3)], ff1, 4)
        a.line([(ox, oy + sz * 0.2), (ox + sz * 0.2, oy + sz * 0.6)], ff2, 3)
    # corpo em chamas
    bw, bh = 104 * scale_, 150 * scale_
    _flame_shape(a, cx, by + 20, bw, bh, with_a(red, 235), org, yel, ph, 0.0)
    _flame_shape(a, cx + 4, by + 18, bw * 0.7, bh * 0.74, with_a(org, 240), yel, wh, ph + 0.8, 0.0)
    _flame_shape(a, cx + 2, by + 14, bw * 0.42, bh * 0.48, yel, wh, (255, 255, 255, 255), ph + 1.6, 0.0)
    # nucleo
    if row != "stun":
        _glow_dot(a, cx + 2, by - 40 * scale_, 24 * scale_, ff2, 90)
        a.circle(cx + 2, by - 40 * scale_, 11 * scale_, (255, 250, 230, 255))
    # cabeca de chama
    hd = (cx + 6 + lean * 0.8, by - 118 * scale_)
    if row == "stun":
        hd = (hd[0] + 8 * sn, hd[1] + 8)
    _flame_shape(a, hd[0], hd[1] + 30, 58 * scale_, 74 * scale_, red, org, yel, ph + 2.2, 0.0)
    _flame_shape(a, hd[0] + 2, hd[1] + 26, 36 * scale_, 48 * scale_, org, yel, wh, ph + 2.9, 0.0)
    if row == "stun":
        for ex in (hd[0] - 4, hd[0] + 14):
            a.line([(ex - 5, hd[1] - 6), (ex, hd[1] + 1), (ex + 5, hd[1] - 6)], hx("#3a1408"), 4)
    else:
        for ex, ew in ((hd[0] - 2, 5), (hd[0] + 14, 4)):
            a.ellipse(ex, hd[1] - 4, ew * 0.8, ew * 1.25, hx("#3a1408"))
            a.ellipse(ex, hd[1] - 4, ew * 0.5, ew * 0.95, wh)
    # bracos de chama
    for side, shx, shy in ((-1, cx - 44, by - 34), (1, cx + 44, by - 32)):
        if side == 1:
            if atk:
                ad, ab = [-84, -116, -24, 60, 82, 58][f], [44, 40, 54, 18, 6, 20][f]
            elif row in ("skill", "windup"):
                ad, ab = [-70, -84, -72, 12, 30, 2][f], [38, 32, 40, 34, 30, 40][f]
            elif row == "run":
                ad, ab = 44 + 20 * sn, 26
            elif row == "walk":
                ad, ab = 20 - 18 * sn, 36
            elif row == "hit":
                ad, ab = -22 + 7 * f, 30
            elif row == "stun":
                ad, ab = 6, 12
            else:
                ad, ab = 26 + 10 * sn, 38
            _, hx_ = _arm(a, (shx, shy), ad, ab, 40, 38, 20, 15, org)
        else:
            if atk:
                bd_ = [-70, -100, -30, 58, 76, 54][f]
            elif row == "run":
                bd_ = 36 + 22 * sn
            elif row == "walk":
                bd_ = 14 - 18 * sn
            elif row == "hit":
                bd_ = -18 + 6 * f
            elif row == "stun":
                bd_ = 4
            else:
                bd_ = 18 + 10 * sn
            _, hx_ = _arm(a, (shx, shy), bd_, 38, 40, 38, 20, 15, org)
        _flame_shape(a, hx_[0] + (side * 8), hx_[1] + 12, 34, 52, with_a(org, 235), yel, wh, ph + side * 1.3)
        a.circle(hx_[0] + side * 4, hx_[1], 12, yel)
        if side == 1:
            hand = (hx_[0] + 4, hx_[1])
    # faiscas
    for k in range(5):
        px_ = cx - 46 + k * 23 + 12 * math.sin(ph * 1.3 + k * 1.7)
        py_ = by - 60 * scale_ - (k * 17 + 14 * ((m["t"] * 2 + k * 0.2) % 1.0)) * scale_
        if row == "death":
            py_ -= f * 16
        _glow_dot(a, px_, py_, 4 + (k % 2), yel if k % 2 else org, 150 - f * 20 if row == "death" else 150)
    # efeitos
    if atk:
        _fx_cast(a, m, hand[0] + 14, hand[1] + 2, ff1, ff2, "hit" if row == "attack" else "big", 1.3 if row == "attack" else 1.6)
        if row != "attack":
            for k in range(2):
                rr_ = 40 + k * 28 + 48 * m["fx"]
                a.ering(cx + 4, G - 8, rr_, rr_ * 0.32, with_a(ff2, int(170 * m["fx"])), 6)
    elif row == "skill":
        px = hand[0] + 28 + 78 * m["fx"]; py = hand[1] - 2
        _glow_dot(a, px, py, 17, ff1, 220); _glow_dot(a, px, py, 10, ff2, 245); _glow_dot(a, px, py, 5, wh, 250)
        a.line([(hand[0] + 6, hand[1]), (px, py)], with_a(ff2, int(210 * m["fx"])), 8)
        _fx_cast(a, m, hand[0] + 18, hand[1], ff1, ff2, "skill", 1.0)
    elif row == "windup":
        _fx_cast(a, m, cx + 4, by - 60, ff1, ff2, "charge", 1.2)
    elif row == "fury":
        _fx_cast(a, m, cx + 4, by - 70, ff1, ff2, "rage", 1.5)
    elif row == "phase":
        _fx_cast(a, m, cx + 4, by - 70, ff2, ff1, "burst", 1.5)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 58, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.15)
    elif row == "spawn":
        for k in range(3):
            rr_ = 34 + k * 24 + 56 * (f / 5.0)
            a.ering(cx, G - 6, rr_, rr_ * 0.32, with_a(ff2, int(170 * (1 - f / 6.0))), 5)
        _fx_cast(a, m, cx, by - 30, ff1, ff2, None, 1.0)
    elif row == "death":
        _fx_cast(a, m, cx, by - 40, ff1, ff2, "burst", 1.3)
    else:
        _glow_dot(a, cx + 2, by - 150 * scale_, 9, ff2, 70)


# ------------------------------------------------------------------ chefe: Cavaleiro das Sombras
def draw_boss(a, m):
    G = GROUND; row = m["row"]; f = m["f"]; sn = m["sn"]; st = m["stride"]; lean = m["lean"]
    ph = m["t"] * math.tau
    ak, am, ah = hx("#1e1a30"), hx("#36305c"), hx("#6c64a4")
    trim, triml = hx("#9a8cc4"), hx("#d4c8f4")
    glow1, glow2 = hx("#b04ae8"), hx("#f0c8ff")
    sh1, sh2 = hx("#3c2474"), hx("#1a1038")
    cx = 244 + m["dx"] - lean * 0.4; hip_y = G - 130 + m["bob"] * 0.5 + m["dy"]
    atk = row in ("attack", "special_attack", "special_a")
    fury = row in ("fury", "phase")
    # poça de sombra e labaredas
    for k, rr_ in enumerate((106, 78)):
        a.ellipse(cx - 8, G - 4, rr_ + 4 * math.sin(ph + k), rr_ * 0.27, with_a(sh1 if k else sh2, 95 if k else 160))
    for k in range(5):
        bx = cx - 80 + k * 40
        hh = (28 + 18 * math.sin(ph * 1.5 + k * 1.4)) * (1.55 if fury else 1.0)
        a.poly([(bx - 16, G - 2), (bx - 4 + 8 * math.sin(ph + k), G - hh), (bx + 2, G - hh * 0.5), (bx + 16, G - 2)], with_a(glow1, 120))
        a.poly([(bx - 8, G - 2), (bx + 6 * math.sin(ph + k * 1.3), G - hh * 0.6), (bx + 9, G - 2)], with_a(glow2, 130))
    # manto de sombras esfarrapado
    fl = 12 * math.sin(ph) * (1.4 if fury else 1.0)
    a.poly([(cx - 22, hip_y - 188), (cx - 76, hip_y - 208 + fl * 0.4), (cx - 142, hip_y - 174 + fl * 0.7), (cx - 160, hip_y - 112 + fl), (cx - 118, hip_y - 130 + fl * 0.9), (cx - 136, hip_y - 64 + fl * 1.2), (cx - 90, hip_y - 98 + fl * 0.8), (cx - 84, hip_y - 26 + fl), (cx - 48, hip_y - 68), (cx - 22, hip_y - 14)], sh2)
    a.poly([(cx - 26, hip_y - 182), (cx - 72, hip_y - 198 + fl * 0.4), (cx - 130, hip_y - 168 + fl * 0.7), (cx - 144, hip_y - 120 + fl), (cx - 108, hip_y - 134 + fl * 0.9), (cx - 120, hip_y - 82 + fl * 1.1), (cx - 82, hip_y - 106 + fl * 0.8), (cx - 76, hip_y - 50 + fl), (cx - 48, hip_y - 82), (cx - 26, hip_y - 32)], sh1)
    a.line([(cx - 26, hip_y - 186), (cx - 76, hip_y - 206 + fl * 0.4), (cx - 140, hip_y - 173 + fl * 0.7), (cx - 158, hip_y - 114 + fl)], with_a(glow1, 180), 5)
    a.line([(cx - 44, hip_y - 160), (cx - 96, hip_y - 128 + fl * 0.5), (cx - 86, hip_y - 78)], with_a(glow2, 130), 4)
    # pernas com grevas e esporoes
    for front, off in ((False, -26), (True, 26)):
        if row in ("walk", "run"):
            ang = (22 if row == "walk" else 32) * st * (1 if front else -1)
        elif atk:
            ang = (22 if front else -16) + [0, 4, 8, 10, 6, 0][f]
        elif row == "death" or row == "special_death":
            ang = [2, 8, 16, 22, 26, 26][f] * (1 if front else -0.4)
        elif row == "stun":
            ang = 8 if front else -6
        elif row == "spawn":
            ang = (6 + 5 * f) if front else (-6 - 3 * f)
        else:
            ang = 6 if front else -6
        col, coll = (ah if front else am), (triml if front else ah)
        kn = _limb(a, (cx + off, hip_y + 2), ang, 62, 44, 32, ak)
        _limb(a, (cx + off, hip_y + 2), ang, 56, 36, 28, col)
        a.circle(kn[0], kn[1], 21, ak); a.circle(kn[0], kn[1], 15, coll)
        a.polygon_rot(kn[0] + 13, kn[1] - 4, [(0, -10), (24, 0), (0, 10)], trim, ang)
        a.polygon_rot(kn[0] - 6, kn[1], [(0, -9), (-18, 0), (0, 9)], ak, ang + 180)
        ft = _limb(a, kn, ang - 8 if front else ang + 6, 58, 34, 38, col)
        a.poly([(ft[0] - 26, ft[1] - 20), (ft[0] + 42, ft[1] - 18), (ft[0] + 52, ft[1] + 6), (ft[0] + 34, ft[1] + 20), (ft[0] - 28, ft[1] + 20)], ak)
        a.poly([(ft[0] - 22, ft[1] - 16), (ft[0] + 38, ft[1] - 14), (ft[0] + 42, ft[1] + 2), (ft[0] - 24, ft[1] + 4)], col)
        a.line([(ft[0] - 20, ft[1] + 9), (ft[0] + 40, ft[1] + 9)], triml, 4)
    # saiote e couraça
    for k in range(4):
        tx0 = cx - 58 + k * 30
        a.rect(tx0 - 2, hip_y - 18, tx0 + 32, hip_y + 40, ak, 6); a.rect(tx0, hip_y - 16, tx0 + 28, hip_y + 34, am if k % 2 else ah, 5)
        a.line([(tx0 + 4, hip_y + 28), (tx0 + 24, hip_y + 28)], triml, 3)
    tl = cx - lean * 0.7
    a.poly([(tl - 54, hip_y - 166), (tl + 50, hip_y - 166), (tl + 58, hip_y - 108), (tl + 46, hip_y - 30), (tl + 22, hip_y - 64), (tl - 2, hip_y - 26), (tl - 26, hip_y - 62), (tl - 48, hip_y - 30), (tl - 60, hip_y - 110)], ak)
    a.poly([(tl - 48, hip_y - 160), (tl + 44, hip_y - 160), (tl + 50, hip_y - 108), (tl + 40, hip_y - 44), (tl + 18, hip_y - 72), (tl - 2, hip_y - 40), (tl - 22, hip_y - 70), (tl - 42, hip_y - 46), (tl - 52, hip_y - 108)], am)
    a.poly([(tl - 40, hip_y - 152), (tl + 6, hip_y - 152), (tl - 4, hip_y - 80), (tl - 36, hip_y - 96)], ah)
    a.ellipse(tl + 20, hip_y - 112, 26, 34, ak)
    a.ellipse(tl + 20, hip_y - 112, 18, 24, am)
    for k, (x0, y0, x1, y1, x2, y2) in enumerate([(tl + 6, hip_y - 148, tl + 18, hip_y - 108, tl + 8, hip_y - 80), (tl - 30, hip_y - 136, tl - 16, hip_y - 104, tl - 28, hip_y - 78), (tl + 34, hip_y - 132, tl + 26, hip_y - 108, tl + 38, hip_y - 90)]):
        a.line([(x0, y0), (x1, y1), (x2, y2)], with_a(glow1, 180), 8)
        a.line([(x0, y0), (x1, y1), (x2, y2)], glow2, 3)
    a.rect(tl - 56, hip_y - 26, tl + 54, hip_y - 4, ak, 7); a.rect(tl - 52, hip_y - 23, tl + 50, hip_y - 8, trim, 5)
    a.polygon_rot(tl - 2, hip_y - 16, [(0, -15), (15, 0), (0, 15), (-15, 0)], triml, 0)
    a.polygon_rot(tl - 2, hip_y - 16, [(0, -9), (9, 0), (0, 9), (-9, 0)], glow1, 0)
    _glow_dot(a, tl - 2, hip_y - 16, 20, glow1, 90)
    # ombreiras enormes com espinhos
    shb = (tl - 52, hip_y - 152)
    a.ellipse(shb[0] - 8, shb[1] + 6, 42, 32, ak); a.ellipse(shb[0] - 6, shb[1] + 2, 36, 26, am)
    a.poly([(shb[0] - 30, shb[1] - 16), (shb[0] - 58, shb[1] - 54), (shb[0] - 8, shb[1] - 30)], trim)
    sha = (tl + 44, hip_y - 150)
    a.poly([(sha[0] - 36, sha[1] + 24), (sha[0] - 40, sha[1] - 16), (sha[0] - 6, sha[1] - 40), (sha[0] + 38, sha[1] - 30), (sha[0] + 50, sha[1] + 8), (sha[0] + 32, sha[1] + 28)], ak)
    a.poly([(sha[0] - 30, sha[1] + 20), (sha[0] - 33, sha[1] - 12), (sha[0] - 6, sha[1] - 33), (sha[0] + 32, sha[1] - 25), (sha[0] + 42, sha[1] + 6), (sha[0] + 26, sha[1] + 22)], ah)
    a.line([(sha[0] - 26, sha[1] - 10), (sha[0] - 4, sha[1] - 26), (sha[0] + 28, sha[1] - 19)], triml, 5)
    a.polygon_rot(sha[0] + 30, sha[1] - 44, [(0, 20), (12, -18), (-12, -18)], trim, 24)
    a.polygon_rot(sha[0] - 20, sha[1] - 48, [(0, 18), (10, -16), (-10, -16)], trim, -16)
    # elmo com coroa de espinhos
    hd = (tl + 10 + lean * 0.8, hip_y - 204)
    if row == "stun":
        hd = (hd[0] + 9 * sn, hd[1] + 7 + 2 * m["cs"])
    for k, (ox, hh, deg) in enumerate(((-34, 44, -26), (-18, 60, -12), (0, 74, 0), (18, 60, 12), (34, 44, 26))):
        a.polygon_rot(hd[0] + ox, hd[1] - 46, [(0, -hh * 0.62), (11, hh * 0.38), (0, hh * 0.2), (-11, hh * 0.38)], trim if k != 2 else triml, deg)
        a.polygon_rot(hd[0] + ox, hd[1] - 46, [(0, -hh * 0.44), (5, hh * 0.28), (0, hh * 0.12), (-5, hh * 0.28)], hx("#241a44"), deg)
    a.poly([(hd[0] - 42, hd[1] - 30), (hd[0] - 22, hd[1] - 48), (hd[0] + 24, hd[1] - 46), (hd[0] + 44, hd[1] - 22), (hd[0] + 48, hd[1] + 16), (hd[0] + 32, hd[1] + 42), (hd[0] - 8, hd[1] + 48), (hd[0] - 38, hd[1] + 26)], ak)
    a.poly([(hd[0] - 36, hd[1] - 26), (hd[0] - 18, hd[1] - 42), (hd[0] + 20, hd[1] - 40), (hd[0] + 38, hd[1] - 20), (hd[0] + 42, hd[1] + 14), (hd[0] + 28, hd[1] + 36), (hd[0] - 8, hd[1] + 42), (hd[0] - 32, hd[1] + 22)], am)
    a.poly([(hd[0] - 32, hd[1] - 22), (hd[0] + 2, hd[1] - 38), (hd[0] + 16, hd[1] - 32), (hd[0] - 18, hd[1] - 16)], ah)
    a.ellipse(hd[0] + 2, hd[1] - 50, 9, 10, triml)
    vis = [3, 3, 10, 18, 10, 4][f] if atk else 4
    a.rect(hd[0] - 8, hd[1] - 8, hd[0] + 38, hd[1] + 2 + vis * 0.4, hx("#0c0818"), 4)
    a.rect(hd[0] + 12, hd[1] - 6, hd[0] + 22, hd[1] + 30, hx("#0c0818"), 3)
    if row != "stun":
        a.rect(hd[0] + 2, hd[1] - 4, hd[0] + 34, hd[1] + 0 + vis * 0.3, glow1, 3)
        a.rect(hd[0] + 6, hd[1] - 3, hd[0] + 30, hd[1] - 1 + vis * 0.2, glow2, 2)
        _glow_dot(a, hd[0] + 20, hd[1] + 3, 16 if fury else 12, glow1, 90 if fury else 70)
    else:
        for ex in (hd[0] + 4, hd[0] + 26):
            a.line([(ex - 7, hd[1] - 2), (ex, hd[1] + 5), (ex + 7, hd[1] - 2)], glow2, 3)
    # braco de tras (segura o cabo)
    def arm_tbl(row_, f_):
        if row_ == "attack":
            return [-74, -104, -36, 60, 80, 60][f_], [46, 40, 52, 16, 6, 18][f_]
        if row_ == "special_attack":
            return [-96, -124, -70, 70, 84, 70][f_], [40, 34, 40, 14, 8, 16][f_]
        if row_ == "skill":
            return [-70, -88, -76, 64, 80, 66][f_], [42, 36, 42, 14, 8, 16][f_]
        if row_ == "intro":
            return [8, 14, 22, 30, 24, 20][f_], [40, 38, 36, 34, 40, 46][f_]
        if row_ == "windup":
            return [-70, -96, -112, -108, -90, -40][f_], [40, 36, 34, 32, 34, 44][f_]
        if row_ == "special_a":
            return [-80, -100, -30, 74, 106, 92][f_], [46, 40, 50, 16, 6, 18][f_]
        if row_ == "phase":
            return [-50, -70, -20, 40, 20, 14][f_], [40, 36, 40, 26, 34, 44][f_]
        if row_ == "fury":
            return [-40, -72, -34, 66, 100, 88][f_], [46, 42, 50, 16, 8, 18][f_]
        if row_ == "special_death":
            return [30, 40, 52, 64, 74, 80][f_], [44, 42, 40, 38, 36, 36][f_]
        if row_ == "hit":
            return -18 + 8 * f_, 30
        if row_ == "stun":
            return 10, 12
        if row_ == "death":
            return 34 + f_ * 6, 40 + f_ * 4
        if row_ == "run":
            return 32 + 24 * sn, 34
        if row_ == "walk":
            return 14 - 20 * sn, 38
        if row_ == "spawn":
            return 8 + 4 * f_, 38
        return 24 + 7 * sn, 46
    ad, ab = arm_tbl(row, f)
    if row == "attack":
        sdeg = [-60, -96, -30, 74, 110, 94][f]
    elif row == "special_attack":
        sdeg = [-96, -120, -64, 80, 98, 84][f]
    elif row == "skill":
        sdeg = [-40, -50, -40, 72, 100, 86][f]
    elif row == "intro":
        sdeg = [64, 56, 44, 32, 24, 20][f]
    elif row == "windup":
        sdeg = [-70, -100, -110, -104, -80, -30][f]
    elif row == "special_a":
        sdeg = [-70, -92, -20, 78, 114, 98][f]
    elif row == "phase":
        sdeg = [34, 16, -12, 44, 30, 20][f]
    elif row == "fury":
        sdeg = [-44, -74, -32, 70, 104, 90][f]
    elif row == "special_death":
        sdeg = [30, 44, 58, 70, 80, 88][f]
    elif row == "hit":
        sdeg = 52 + 6 * math.sin(m["cs"] * 2)
    elif row == "stun":
        sdeg = 84
    elif row == "death":
        sdeg = 55 + f * 10
    elif row == "spawn":
        sdeg = 12 + 18 * (1 - f / 5.0)
    elif row == "run":
        sdeg = 82
    elif row == "walk":
        sdeg = 32
    else:
        sdeg = 20 + 5 * sn
    ea = _limb(a, sha, ad, 62, 40, 34, ah)
    a.circle(ea[0], ea[1], 21, ak); a.circle(ea[0], ea[1], 15, triml)
    ha = _limb(a, ea, ad + ab, 60, 42, 36, am)
    a.circle(ha[0], ha[1], 23, ak); a.circle(ha[0] - 3, ha[1] - 3, 16, ah)
    rr = math.radians(sdeg); ddx, ddy = math.sin(rr), -math.cos(rr)
    grip_back = (ha[0] - ddx * 34, ha[1] - ddy * 34)
    eb = _limb(a, shb, [ad, ad][0] * 0.9, 58, 38, 32, am)
    a.circle(eb[0], eb[1], 20, ak); a.circle(eb[0], eb[1], 14, ah)
    _reach(a, eb, grip_back, 56, 54, 34, 30, ah)
    a.circle(grip_back[0], grip_back[1], 21, ak); a.circle(grip_back[0] - 2, grip_back[1] - 2, 15, ah)
    tip = _greatsword(a, (ha[0] + 4, ha[1] - 4), sdeg, 172, hx("#2c2648"), trim, glow2, 30, 54, hx("#1a1428"))
    mid_l = (ha[0] + 4 + ddx * 96, ha[1] - 4 + ddy * 96)
    _glow_dot(a, mid_l[0], mid_l[1], 30, glow1, 70)
    _glow_dot(a, mid_l[0], mid_l[1], 14, glow2, 110)
    # efeitos por linha
    if atk:
        _fx_cast(a, m, tip[0], tip[1], glow1, glow2, "big" if row != "attack" else "hit", 1.5 if row == "attack" else 1.9)
    elif row in ("skill", "windup"):
        _fx_cast(a, m, tip[0], tip[1], glow1, glow2, "charge" if row == "windup" else "skill", 1.25)
    elif row == "fury":
        _fx_cast(a, m, tl, hip_y - 110, glow1, glow2, "rage", 1.8)
    elif row == "phase":
        _fx_cast(a, m, tl, hip_y - 110, glow1, glow2, "burst", 1.9)
        for k in range(4):
            rr_ = 62 + k * 26 + 60 * m["fx"]
            a.ering(cx, hip_y - 70, rr_, rr_ * 0.78, with_a(glow2, int(150 * m["fx"] / (1 + k * 0.4))), 6)
    elif row == "spawn":
        for k in range(4):
            rr_ = 44 + k * 28 + 76 * (f / 5.0)
            a.ering(cx, G - 6, rr_, rr_ * 0.3, with_a(glow1, int(170 * (1 - f / 6.0))), 6)
        _fx_cast(a, m, cx, hip_y - 90, glow1, glow2, None, 1.2)
    elif row == "intro":
        _fx_cast(a, m, cx, hip_y - 110, glow1, glow2, "summon", 1.5)
        for k in range(4):
            _glow_dot(a, cx - 60 + k * 40 + 14 * math.sin(ph + k), hip_y - 40 - k * 20 - 60 * (1 - f / 5.0), 11, glow2, 150)
    elif row == "special_death":
        _fx_cast(a, m, cx, hip_y - 100, glow1, glow2, "burst", 2.0)
        for k in range(5):
            _glow_dot(a, cx - 70 + k * 34, hip_y - 40 - k * 24 - f * 14, 14 - k, glow2 if k % 2 else glow1, 160 - f * 22)
    elif row == "death":
        _fx_cast(a, m, tl, hip_y - 100, glow1, glow2, "burst", 1.4)
        for k in range(4):
            _glow_dot(a, cx - 50 + k * 34, hip_y - 30 - k * 26 - f * 10, 11, glow2, 130 - f * 18)
    elif row == "stun":
        _fx_cast(a, m, hd[0], hd[1] - 84, hx("#fff0a0"), hx("#ffd24a"), "dizzy", 1.3)
    elif row == "hit":
        _fx_cast(a, m, tl, hip_y - 110, glow2, glow1, "impact", 1.3)
    else:
        _glow_dot(a, tl, hip_y - 110, 26, glow1, 60)
        _glow_dot(a, tip[0], tip[1], 11, glow2, 80)


DRAW = {
    "slime": draw_slime, "wolf": draw_wolf, "skeleton": draw_skeleton, "boss": draw_boss,
    "goblin": draw_goblin, "orc": draw_orc, "zombie": draw_zombie, "spider": draw_spider,
    "troll": draw_troll, "golem": draw_golem, "demon": draw_demon, "dragon": draw_dragon,
    "ice_elemental": draw_ice_elemental, "fire_elemental": draw_fire_elemental,
    "wraith": draw_wraith, "corrupted_knight": draw_corrupted_knight,
}


def anim_rows(kind):
    # boss e dragon usam a folha de chefe (15 linhas: intro, windup, special_a,
    # phase, fury, special_death), igual a ANIM_SPECS e ao manifesto.
    return BOSS_ROWS if kind in ("boss", "dragon") else MONSTER_ROWS


def render_monster_frame(kind, row, f, out_size=None, scale=1.0):
    """Um quadro de animacao (celula padrao do tipo ou out_size)."""
    cell = ANIM_SPECS[kind][0] if out_size is None else out_size
    art = Art(scale)
    m = _mm(row, f, kind)
    DRAW[kind](art, m)
    if row == "spawn":
        _pivot_art(art, m)
    return _finish_creature(art, m, cell, scale, FXC)


def render_monster_sheet(kind, cell=None, scale=1.0):
    cell = ANIM_SPECS[kind][0] if cell is None else cell
    rows = anim_rows(kind)
    frames = []
    for row in rows:
        for f in range(6):
            frames.append(render_monster_frame(kind, row, f, cell, scale))
    return make_sheet(frames, 6, len(rows), cell)


def render_monster_still(kind, size=1024, scale=5.0):
    """Imagem estatica (pose idle): recorta a silhueta, centraliza e aplica contorno de 3 px."""
    art = Art(scale)
    m = _mm("idle", 0, kind)
    m["bob"] = 0.0; m["lean"] = 0.0
    DRAW[kind](art, m)
    img = art.img
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
    box = int(size * 0.88)
    k = min(box / float(img.width), box / float(img.height))
    nw, nh = max(1, int(round(img.width * k))), max(1, int(round(img.height * k)))
    img = img.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(img, ((size - nw) // 2, (size - nh) // 2))
    out = Art(1.0)
    out.img = canvas
    out.outlined((16, 16, 26, 255), 3)
    return out.img


if __name__ == "__main__":
    import os, sys, time
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/vis_sample"
    os.makedirs(out, exist_ok=True)
    only = sys.argv[2].split(",") if len(sys.argv) > 2 else ANIM_KINDS
    t0 = time.time()
    for kind in only:
        t1 = time.time()
        sh = render_monster_sheet(kind)
        sh.save(os.path.join(out, "sheet_%s.png" % kind))
        st = render_monster_still(kind, 1024 if len(only) == 1 else 512)
        st.save(os.path.join(out, "still_%s.png" % kind))
        print("%-18s %4dx%-4d  %.1fs" % (kind, sh.width, sh.height, time.time() - t1), flush=True)
    print("total %.1fs" % (time.time() - t0))
