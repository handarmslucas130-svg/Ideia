"""Primitivas de pintura vetorial com PIL para os assets visuais (sem dependencias externas).
Espaco logico: 512 x 512. O desenho e feito em escala `s` e reduzido com LANCZOS,
produzindo contornos suaves (antisserrilhados)."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

BASE = 512.0


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(round(c1[i] * (1 - t) + c2[i] * t)) for i in range(4))


def dark(c, f):
    return (int(c[0] * f), int(c[1] * f), int(c[2] * f), c[3])


def light(c, f):
    return (min(255, int(c[0] + (255 - c[0]) * f)), min(255, int(c[1] + (255 - c[1]) * f)),
            min(255, int(c[2] + (255 - c[2]) * f)), c[3])


def with_a(c, a):
    return (c[0], c[1], c[2], int(max(0, min(255, a))))


def rot(x, y, deg):
    r = math.radians(deg)
    return (x * math.cos(r) - y * math.sin(r), x * math.sin(r) + y * math.cos(r))


def sat_val(c):
    r, g, b = c[0] / 255.0, c[1] / 255.0, c[2] / 255.0
    mx, mn = max(r, g, b), min(r, g, b)
    return (0 if mx == 0 else (mx - mn) / mx), mx


def palette_from_image(path, n=3):
    """Extrai cores de destaque do retrato original (identidade cromatica do personagem)."""
    try:
        im = Image.open(path).convert("RGB").resize((80, 80))
    except Exception:
        return [hx("#7f8ea3")] * n
    q = im.quantize(colors=14, method=2)
    pal = q.getpalette()[: 14 * 3]
    counts = sorted(q.getcolors(), reverse=True)
    cand = []
    for cnt, idx in counts:
        r, g, b = pal[idx * 3: idx * 3 + 3]
        s, v = sat_val((r, g, b, 255))
        if s > 0.22 and 0.16 < v < 0.92:
            cand.append((cnt, (r, g, b, 255)))
    if not cand:
        cand = [(c, (p[0], p[1], p[2], 255)) for c, i in counts[:3] for p in [pal[i * 3: i * 3 + 3]]]
    out = []
    for _, c in cand:
        if all(abs(c[0] - o[0]) + abs(c[1] - o[1]) + abs(c[2] - o[2]) > 42 for o in out):
            out.append(c)
        if len(out) >= n:
            break
    while len(out) < n:
        out.append(hx("#6f7f96"))
    return out


class Art:
    def __init__(self, scale=1.0, base=None, offset=0.0):
        self.s = float(scale)
        self.base = BASE if base is None else float(base)
        self.offset = float(offset)
        self.size = int(round(self.base * self.s))
        self.img = Image.new("RGBA", (self.size, self.size), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def _p(self, x, y):
        return ((x + self.offset) * self.s, (y + self.offset) * self.s)

    def pts(self, points):
        return [self._p(x, y) for x, y in points]

    def poly(self, points, fill):
        if len(points) >= 3:
            self.d.polygon(self.pts(points), fill=fill)

    def ellipse(self, cx, cy, rx, ry, fill, outline=None, width=0):
        s = self.s
        rx, ry = abs(rx), abs(ry)
        if rx < 0.3 or ry < 0.3:
            return
        x0, y0 = self._p(cx - rx, cy - ry)
        x1, y1 = self._p(cx + rx, cy + ry)
        self.d.ellipse([x0, y0, x1, y1], fill=fill, outline=outline,
                       width=max(1, int(round(width * s))) if width else 0)

    def circle(self, cx, cy, r, fill, outline=None, width=0):
        self.ellipse(cx, cy, r, r, fill, outline, width)

    def rect(self, x0, y0, x1, y1, fill, radius=0):
        s = self.s
        ax, bx_ = min(x0, x1), max(x0, x1)
        ay, by = min(y0, y1), max(y0, y1)
        if bx_ - ax < 0.1 or by - ay < 0.1:
            return
        (px0, py0), (px1, py1) = self._p(ax, ay), self._p(bx_, by)
        box = [px0, py0, px1, py1]
        if radius > 0:
            radius = min(radius, (bx_ - ax) * 0.5, (by - ay) * 0.5)
            self.d.rounded_rectangle(box, radius=max(1.0, radius * s), fill=fill)
        else:
            self.d.rectangle(box, fill=fill)

    def line(self, points, fill, width=2.0, cap=True):
        pts = self.pts(points)
        w = max(1, int(round(width * self.s)))
        self.d.line(pts, fill=fill, width=w, joint="curve")
        if cap and w >= 3:
            r = w / 2.0
            for x, y in pts:
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=fill)

    def capsule(self, p0, p1, w0, w1, fill):
        """Membro afilado com pontas arredondadas (sem cortes nas articulacoes)."""
        x0, y0 = p0
        x1, y1 = p1
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy)
        if L < 0.001:
            self.ellipse(x0, y0, max(w0, w1) / 2, max(w0, w1) / 2, fill)
            return
        nx, ny = -dy / L, dx / L
        quad = [
            (x0 + nx * w0 / 2, y0 + ny * w0 / 2),
            (x1 + nx * w1 / 2, y1 + ny * w1 / 2),
            (x1 - nx * w1 / 2, y1 - ny * w1 / 2),
            (x0 - nx * w0 / 2, y0 - ny * w0 / 2),
        ]
        self.poly(quad, fill)
        self.ellipse(x0, y0, w0 / 2, w0 / 2, fill)
        self.ellipse(x1, y1, w1 / 2, w1 / 2, fill)

    def shaded_capsule(self, p0, p1, w0, w1, fill):
        self.capsule(p0, p1, w0, w1, dark(fill, 0.72))
        self.capsule((p0[0] - 1.5, p0[1] - 1.5), (p1[0] - 1.5, p1[1] - 1.5), w0 * 0.82, w1 * 0.82, fill)
        self.capsule((p0[0] - 3.0, p0[1] - 2.5), (p1[0] - 3.0, p1[1] - 2.5), w0 * 0.34, w1 * 0.34,
                     with_a(light(fill, 0.45), 150))

    def arc(self, cx, cy, r, a0, a1, fill, width=3.0):
        s = self.s
        (x0, y0), (x1, y1) = self._p(cx - r, cy - r), self._p(cx + r, cy + r)
        box = [x0, y0, x1, y1]
        self.d.arc(box, a0, a1, fill=fill, width=max(1, int(round(width * s))))

    def ring(self, cx, cy, r, fill, width=3.0):
        s = self.s
        (x0, y0), (x1, y1) = self._p(cx - r, cy - r), self._p(cx + r, cy + r)
        box = [x0, y0, x1, y1]
        self.d.ellipse(box, outline=fill, width=max(1, int(round(width * s))))

    def ering(self, cx, cy, rx, ry, fill, width=3.0):
        """Anel eliptico (rx, ry)."""
        s = self.s
        rx, ry = abs(rx), abs(ry)
        if rx < 0.5 or ry < 0.5:
            return
        (x0, y0), (x1, y1) = self._p(cx - rx, cy - ry), self._p(cx + rx, cy + ry)
        box = [x0, y0, x1, y1]
        self.d.ellipse(box, outline=fill, width=max(1, int(round(width * s))))

    def polygon_rot(self, cx, cy, points, fill, deg=0.0):
        rp = []
        for x, y in points:
            rx, ry = rot(x, y, deg)
            rp.append((cx + rx, cy + ry))
        self.poly(rp, fill)

    def paste_face(self, face_rgba, cx, cy, w, h):
        s = self.s
        fl = face_rgba.resize((max(1, int(w * s)), max(1, int(h * s))), Image.LANCZOS)
        px, py = self._p(cx - w / 2, cy - h / 2)
        self.img.alpha_composite(fl, (int(px), int(py)))
        self.d = ImageDraw.Draw(self.img)

    def add_layer(self, layer, dx=0, dy=0, alpha=1.0):
        """Compoe uma camada (mesmo tamanho) sobre a imagem."""
        if layer.size != self.img.size:
            layer = layer.resize(self.img.size, Image.LANCZOS)
        if alpha < 1.0:
            a = layer.getchannel("A").point(lambda v: int(v * alpha))
            layer.putalpha(a)
        self.img.alpha_composite(layer, (int(dx * self.s), int(dy * self.s)))
        self.d = ImageDraw.Draw(self.img)

    def rotated_whole(self, deg):
        """Rotaciona a arte inteira ao redor do centro (queda/morte)."""
        if abs(deg) < 0.01:
            return
        cx, cy = self._p(BASE * 0.5, BASE * 0.86)
        self.img = self.img.rotate(deg, resample=Image.BICUBIC, center=(cx, cy))
        self.d = ImageDraw.Draw(self.img)

    def fall(self, rot_deg):
        """Queda (morte): gira em torno dos pes, reduz e reposiciona para nao cortar o corpo."""
        if abs(rot_deg) < 0.01:
            return
        r = math.radians(rot_deg)
        px, py = self._p(BASE * 0.5, BASE * 0.86)
        im = self.img.rotate(-rot_deg, resample=Image.BICUBIC, center=(px, py))
        k = 1.0 - 0.42 * math.sin(r)
        sn = math.sin(r)
        tx, ty = self._p(BASE * 0.5 - 150.0 * sn, BASE * 0.86 - 6.0 * sn - 30.0 * sn * sn)
        target_w = max(1, int(round(self.size * k)))
        im = im.resize((target_w, target_w), Image.LANCZOS)
        out = Image.new("RGBA", (self.size, self.size), (0, 0, 0, 0))
        ox = int(round(tx - px * k))
        oy = int(round(ty - py * k))
        out.alpha_composite(im, (ox, oy))
        self.img = out
        self.d = ImageDraw.Draw(self.img)

    def outlined(self, color=(18, 14, 24, 255), grow=2):
        """Aplica contorno escuro suave ao redor da silhueta (antisserrilhado)."""
        alpha = self.img.getchannel("A")
        g = grow * 2 + 1
        dil = alpha.filter(ImageFilter.MaxFilter(g))
        base = Image.new("RGBA", self.img.size, color[:3] + (0,))
        base.putalpha(dil)
        # escurece levemente a borda interna para dar profundidade
        base.alpha_composite(self.img)
        self.img = base
        self.d = ImageDraw.Draw(self.img)

    def glow(self, radius=10, strength=0.9):
        """Halo suave a partir do canal alfa (usado em auras e VFX)."""
        alpha = self.img.getchannel("A")
        bl = alpha.filter(ImageFilter.GaussianBlur(radius * self.s))
        bl = bl.point(lambda v: int(min(255, v * strength)))
        layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        layer.putalpha(bl)
        colored = Image.composite(Image.new("RGBA", self.img.size, (255, 255, 255, 255)), layer, bl)
        return colored

    def to_rgba(self, alpha=1.0):
        im = self.img
        if alpha < 0.999:
            a = im.getchannel("A").point(lambda v: int(v * alpha))
            im = im.copy()
            im.putalpha(a)
        return im


def face_from_portrait(path, cx=128, cy=104, rx=53, ry=64):
    """Recorta o rosto (com cabelo) do retrato original em mascara oval de borda suave."""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    sx, sy = w / 256.0, h / 256.0
    box = (int((cx - rx) * sx), int((cy - ry) * sy), int((cx + rx) * sx), int((cy + ry) * sy))
    crop = im.crop(box).resize((256, 300), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (256, 300), 0)
    ImageDraw.Draw(mask).ellipse([6, 6, 250, 294], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(7))
    inner = Image.new("L", (256, 300), 0)
    ImageDraw.Draw(inner).ellipse([26, 26, 230, 274], fill=255)
    inner = inner.filter(ImageFilter.GaussianBlur(10))
    mask = Image.composite(mask, inner, mask)
    crop.putalpha(mask)
    return crop


def finish(img, out_size, alpha=1.0):
    if alpha < 0.999:
        a = img.getchannel("A").point(lambda v: int(v * alpha))
        img = img.copy()
        img.putalpha(a)
    return img.resize((out_size, out_size), Image.LANCZOS)


MINI_MARGIN = 64
MINI_TARGET_COV = 0.30
MINI_OUTLINE = (20, 15, 28, 255)


def _alpha_bbox(img, thr=16):
    a = img.getchannel("A")
    return a.point(lambda v: 255 if v > thr else 0).getbbox()


def normalize_miniature(img, size=1024, margin=MINI_MARGIN, target=MINI_TARGET_COV,
                        tol=0.004, max_grow=24):
    """Normaliza a miniatura: recorta a silhueta, encaixa na caixa fixa
    (size - 2*margin) centralizada com margem igual nas bordas e ajusta a
    cobertura de tinta (pixels com alfa > 16 / size*) para ~target.
    Silhuetas leves tem o contorno engrossado dentro da caixa; silhuetas
    pesadas sao reduzidas para nao passar de target."""
    if img.size != (1024, 1024):
        img = img.resize((1024, 1024), Image.LANCZOS)
    bb = _alpha_bbox(img)
    if bb is None:
        return Image.new("RGBA", (size, size), (0, 0, 0, 0))
    crop = img.crop(bb)
    box = size - 2 * margin

    def fit(c, k_max=1.0):
        w, h = c.size
        k = box * k_max / float(max(w, h))
        nw, nh = max(1, int(round(w * k))), max(1, int(round(h * k)))
        return c.resize((nw, nh), Image.LANCZOS)

    def coverage(c):
        a = c.getchannel("A").point(lambda v: 255 if v > 16 else 0)
        return sum(a.histogram()[255:]) / float(size * size)

    def dilate_once(c):
        """Cresce 1 px (no espaco do crop) de contorno escuro ao redor da silhueta."""
        dil = c.getchannel("A").filter(ImageFilter.MaxFilter(3))
        base = Image.new("RGBA", c.size, MINI_OUTLINE[:3] + (0,))
        base.putalpha(dil)
        base.alpha_composite(c)
        bb2 = _alpha_bbox(base)
        return base.crop(bb2)

    fitted = fit(crop)
    cov = coverage(fitted)
    if cov > target + tol:
        # reduz a escala ate a cobertura alvo (permanece dentro da caixa fixa)
        k = min(1.0, math.sqrt(target / cov))
        for _ in range(4):
            fitted = fit(crop, k)
            c_now = coverage(fitted)
            if abs(c_now - target) <= tol:
                break
            k = min(1.0, k * math.sqrt(target / c_now))
    elif cov < target - tol:
        # ja ocupa a caixa fixa: engrossa o contorno ate atingir a cobertura alvo
        g = crop
        for _ in range(max_grow):
            g = dilate_once(g)
            cand = fit(g)
            fitted = cand
            if coverage(cand) >= target - tol:
                break
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ox = (size - fitted.size[0]) // 2
    oy = (size - fitted.size[1]) // 2
    out.alpha_composite(fitted, (ox, oy))
    return out


def make_sheet(frames, cols, rows, cell):
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        r, c = divmod(i, cols)
        if fr.size != (cell, cell):
            fr = fr.resize((cell, cell), Image.LANCZOS)
        sheet.alpha_composite(fr, (c * cell, r * cell))
    return sheet


ROOT_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def resolve(path):
    """Converte caminhos res:// em caminhos reais do projeto."""
    if path.startswith("res://"):
        path = path[6:]
    if not os.path.isabs(path):
        path = os.path.join(ROOT_DIR, path)
    return path
