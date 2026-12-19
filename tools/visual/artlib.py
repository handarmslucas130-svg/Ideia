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
    def __init__(self, scale=1.0):
        self.s = float(scale)
        self.size = int(round(BASE * self.s))
        self.img = Image.new("RGBA", (self.size, self.size), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def _p(self, x, y):
        return (x * self.s, y * self.s)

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
        box = [ax * s, ay * s, bx_ * s, by * s]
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
        box = [(cx - r) * s, (cy - r) * s, (cx + r) * s, (cy + r) * s]
        self.d.arc(box, a0, a1, fill=fill, width=max(1, int(round(width * s))))

    def ring(self, cx, cy, r, fill, width=3.0):
        s = self.s
        box = [(cx - r) * s, (cy - r) * s, (cx + r) * s, (cy + r) * s]
        self.d.ellipse(box, outline=fill, width=max(1, int(round(width * s))))

    def ering(self, cx, cy, rx, ry, fill, width=3.0):
        """Anel eliptico (rx, ry)."""
        s = self.s
        rx, ry = abs(rx), abs(ry)
        if rx < 0.5 or ry < 0.5:
            return
        box = [(cx - rx) * s, (cy - ry) * s, (cx + rx) * s, (cy + ry) * s]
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
        self.img.alpha_composite(fl, (int((cx - w / 2) * s), int((cy - h / 2) * s)))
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
        self.img = self.img.rotate(deg, resample=Image.BICUBIC, center=(self.size * 0.5, self.size * 0.86))
        self.d = ImageDraw.Draw(self.img)

    def fall(self, rot_deg):
        """Queda (morte): gira em torno dos pes, reduz e reposiciona para nao cortar o corpo."""
        if abs(rot_deg) < 0.01:
            return
        r = math.radians(rot_deg)
        px, py = BASE * 0.5, BASE * 0.86
        im = self.img.rotate(-rot_deg, resample=Image.BICUBIC, center=(px * self.s, py * self.s))
        k = 1.0 - 0.42 * math.sin(r)
        new_px = px - 150.0 * math.sin(r)
        new_py = py - 6.0 * math.sin(r)
        target_w = max(1, int(round(self.size * k)))
        im = im.resize((target_w, target_w), Image.LANCZOS)
        out = Image.new("RGBA", (self.size, self.size), (0, 0, 0, 0))
        ox = int(round(new_px * self.s - px * self.s * k))
        oy = int(round(new_py * self.s - py * self.s * k))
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
