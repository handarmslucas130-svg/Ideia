"""Ilustracoes e animacoes procedurais dos 50 heroes (estilo fantasia 2D vetorial).
Cada heroi usa o rosto/cabelo do retrato original (identidade preservada), paleta
extraida do retrato + cores da classe, equipamento e arma exclusivos da classe.
As animacoes sao desenhadas quadro a quadro com esqueleto articulado (poses)."""
import math
import random
import os
from PIL import Image, ImageDraw, ImageFilter
from artlib import (Art, hx, mix, dark, light, with_a, rot, palette_from_image,
                    face_from_portrait, finish, make_sheet, normalize_miniature)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

HERO_ROWS = ["idle", "walk", "run", "attack", "attack_combo", "skill_1", "skill_2", "skill_3",
             "ultimate", "hit", "death", "victory", "special"]

# classe: (build, outfit, main, off, head, aura, c1, c2, c3, style)
CLASS_SPECS = {
    "Guerreiro": ("heavy", "plate", "sword", "shield", "none", "steel", "#6d7c92", "#c9a45c", "#2c3f66", "melee"),
    "Berserker": ("heavy", "leather", "dual_axe", "none", "horned", "fire", "#8a3b2c", "#d8b26a", "#3b2320", "melee"),
    "Paladino": ("heavy", "plate", "hammer", "tower", "halo", "light", "#d6c08a", "#f2d27a", "#eef0f4", "melee"),
    "Cavaleiro": ("heavy", "plate", "spear", "shield", "helm", "steel", "#7a8798", "#b98c4e", "#354a7a", "melee"),
    "Gladiador": ("medium", "leather", "spear", "shield", "helm", "steel", "#b06a3f", "#d9c08a", "#7a2e2e", "melee"),
    "Espadachim": ("medium", "cloth", "katana", "none", "circlet", "wind", "#3f5f8a", "#e8e2d0", "#24324f", "melee"),
    "Lanceiro": ("medium", "plate", "spear", "none", "helm", "steel", "#587392", "#c7b087", "#31486b", "melee"),
    "Bárbaro": ("heavy", "leather", "greataxe", "none", "horned", "earth", "#6b4a2e", "#b0a080", "#3d2c1c", "melee"),
    "Monge": ("medium", "cloth", "staff", "none", "none", "wind", "#c98a3c", "#f0e0b8", "#8a3b1e", "melee"),
    "Guardião": ("heavy", "plate", "mace", "tower", "helm", "earth", "#6f7a6a", "#c2a45e", "#3a4030", "melee"),
    "Assassino": ("agile", "dark", "dagger", "dagger", "hood", "dark", "#2a2a38", "#8c2f3f", "#14141f", "agile"),
    "Ladrão": ("agile", "leather", "dagger", "dagger", "hood", "wind", "#4a3a2a", "#b08a3e", "#2a2118", "agile"),
    "Ninja": ("agile", "dark", "katana", "dagger", "ninja", "dark", "#1d2a4a", "#c8c8d8", "#101528", "agile"),
    "Arqueiro": ("agile", "leather", "bow", "none", "hood", "nature", "#3f5a35", "#c9a45c", "#28361f", "ranged"),
    "Atirador": ("agile", "leather", "gun", "none", "hood", "steel", "#4a4f58", "#b07a3e", "#23262c", "ranged"),
    "Caçador": ("medium", "leather", "bow", "none", "hood", "nature", "#3d5a3a", "#8a6a3c", "#2a3824", "ranged"),
    "Duelista": ("agile", "cloth", "rapier", "dagger", "none", "steel", "#7a2f45", "#e6d8b8", "#2a1a22", "agile"),
    "Acrobata": ("agile", "cloth", "dagger", "dagger", "none", "wind", "#c46a3a", "#f0d8a0", "#3a2a3f", "agile"),
    "Mago": ("robe", "robe", "staff", "orb", "wizard", "arcane", "#3d3f8a", "#d9c26a", "#22245c", "caster"),
    "Arquimago": ("robe", "robe", "staff", "orb", "crown", "arcane", "#5a3f9a", "#f0d27a", "#2a1f5a", "caster"),
    "Piromante": ("robe", "robe", "staff", "orb", "wizard", "fire", "#a83222", "#ffb347", "#4a1414", "caster"),
    "Criomante": ("robe", "robe", "staff", "orb", "circlet", "ice", "#3f78a8", "#c8f0ff", "#1c3550", "caster"),
    "Eletromante": ("robe", "robe", "staff", "orb", "wizard", "lightning", "#5a4fa8", "#ffe066", "#26204f", "caster"),
    "Geomante": ("robe", "robe", "staff", "orb", "none", "earth", "#7a5a34", "#d8b878", "#3b2c1e", "caster"),
    "Hidromante": ("robe", "robe", "staff", "orb", "circlet", "water", "#2f6f9a", "#a8e0ff", "#163a55", "caster"),
    "Necromante": ("robe", "dark", "staff", "orb", "hood", "dark", "#3a2a4a", "#7fbf6a", "#1a1422", "caster"),
    "Ilusionista": ("robe", "robe", "staff", "orb", "mask", "arcane", "#6a3a8a", "#e8c8ff", "#2c1a3a", "caster"),
    "Cronomante": ("robe", "robe", "staff", "orb", "circlet", "arcane", "#8a7a3a", "#e8e0b0", "#2a2a3a", "caster"),
    "Sacerdote": ("robe", "robe", "staff", "orb", "halo", "light", "#e8e2d0", "#f0c85a", "#d8d0b8", "support"),
    "Clérigo": ("medium", "plate", "mace", "round", "halo", "light", "#a8a8b8", "#e8c860", "#3a3a4a", "melee"),
    "Druida": ("robe", "robe", "staff", "orb", "antlers", "nature", "#3f6a3a", "#c9a45c", "#22381f", "caster"),
    "Bardo": ("agile", "cloth", "lute", "none", "circlet", "arcane", "#7a3a6a", "#f0c85a", "#2a1f3a", "support"),
    "Oráculo": ("robe", "robe", "orb", "none", "veil", "light", "#6a5a9a", "#e8e0ff", "#2a2445", "caster"),
    "Alquimista": ("medium", "cloth", "flask", "none", "hood", "nature", "#5a6a3a", "#d8c060", "#2a2f1c", "support"),
    "Xamã": ("medium", "cloth", "staff", "none", "antlers", "nature", "#5a4a2e", "#c85a3a", "#2c2618", "caster"),
    "Invocador": ("robe", "robe", "book", "orb", "hood", "arcane", "#3a4a7a", "#d8c070", "#1c243f", "caster"),
    "Domador": ("medium", "leather", "whip", "none", "hood", "nature", "#5a4630", "#c9a05a", "#2c2418", "melee"),
    "Espiritualista": ("robe", "robe", "staff", "orb", "veil", "light", "#7a8a9a", "#e8e0d0", "#2f3a4a", "caster"),
    "Demonologista": ("robe", "dark", "book", "orb", "horned", "dark", "#4a1f2a", "#d85a3a", "#180a10", "caster"),
    "Marionetista": ("agile", "cloth", "puppet", "none", "mask", "dark", "#4a3a5a", "#d8b0a0", "#1c1626", "support"),
    "Engenheiro Arcano": ("medium", "leather", "wrench", "none", "hood", "lightning", "#8a6a3a", "#f0c040", "#2a241c", "melee"),
    "Conjurador": ("robe", "robe", "staff", "orb", "hood", "arcane", "#3a5a8a", "#e0c8ff", "#1a2a45", "caster"),
    "Cavaleiro Arcano": ("heavy", "plate", "sword", "tower", "horned", "arcane", "#3a4470", "#b8c8ff", "#1c2248", "melee"),
    "Ceifador": ("robe", "dark", "scythe", "none", "hood", "dark", "#2a2a30", "#9a3a4a", "#121216", "melee"),
    "Espadachim Mágico": ("medium", "cloth", "sword", "dagger", "none", "arcane", "#3a4a8a", "#c8b0ff", "#20264a", "melee"),
    "Caçador de Dragões": ("heavy", "leather", "greatsword", "none", "horned", "fire", "#5a3a2a", "#d87a3a", "#2a1810", "melee"),
    "Vampiro": ("agile", "dark", "sword", "none", "none", "dark", "#2a1a24", "#a81f2f", "#160a10", "agile"),
    "Manipulador de Sombras": ("agile", "dark", "dagger", "dagger", "hood", "void", "#1c1c2a", "#7a4ac8", "#0e0e16", "agile"),
    "Transcendente": ("robe", "robe", "orb", "none", "halo", "light", "#e8e0c8", "#ffd870", "#b8a8e0", "caster"),
    "Soberano": ("heavy", "royal", "scepter", "none", "crown", "light", "#26305a", "#e8c86a", "#141a36", "noble"),
}
DEFAULT_SPEC = ("medium", "leather", "sword", "none", "none", "steel", "#6a7280", "#c9a45c", "#2a2f3a", "melee")

ELEMENT_COLORS = {
    "steel": ("#d8dee8", "#9aa8bc", "#6f7f96"),
    "fire": ("#ffd166", "#ff7a2e", "#c0261f"),
    "ice": ("#e0f7ff", "#7fd4ff", "#2e7fc0"),
    "lightning": ("#fff6a8", "#ffe066", "#7a5aff"),
    "earth": ("#e0c080", "#a8844e", "#5a3e24"),
    "wind": ("#e8fff0", "#9ae6c0", "#3f9a78"),
    "water": ("#c8f0ff", "#4fb6f0", "#1f5fa8"),
    "dark": ("#c08ae0", "#7a3fa8", "#251330"),
    "light": ("#fff6d0", "#ffd870", "#e8a838"),
    "nature": ("#d8f5a0", "#7fc85a", "#2f6a38"),
    "arcane": ("#e0d0ff", "#9a7aff", "#3f2f9a"),
    "void": ("#c8a8ff", "#6a3fc8", "#12081e"),
}


# Variantes de postura por arquetipo (style). Cada heroi recebe uma variante
# deterministica pelo id (seed) e um pequeno desvio proprio, para que herois do
# mesmo estilo tenham silhuetas diferentes em todas as linhas da folha.
# Chaves: deslocamentos dos angulos (graus), crouch/lean como em draw_hero,
# bulk multiplica a largura dos ombros, orb_dx/orb_dy deslocam o orbe.
POSE_VARIANTS = {
    "melee": [
        {"wa": -35, "af1": 18, "af2": -20, "ab1": -8, "ab2": -14, "off_deg": -18,
         "crouch": 0.08, "lean": -2, "lf1": 6, "lf2": -4, "lb1": -6, "bulk": 1.02},
        {"wa": -62, "af1": 30, "af2": 26, "ab1": -12, "ab2": 10, "off_deg": 10,
         "crouch": 0.04, "lean": -4, "lf1": -4, "lb1": 6, "bulk": 0.95},
        {"wa": 38, "af1": 16, "af2": -24, "ab1": 18, "ab2": -12, "off_deg": 24,
         "crouch": 0.12, "lean": 5, "lf1": 10, "lf2": -6, "lb1": -10, "bulk": 1.0},
        {"wa": 16, "af1": -12, "af2": 4, "ab1": -16, "ab2": 8, "off_deg": -26,
         "crouch": 0.25, "lean": 3, "lf1": 12, "lf2": -6, "lb1": -12, "lb2": -6, "bulk": 1.07},
        {"wa": -12, "af1": -8, "af2": -8, "ab1": 34, "ab2": -10, "off_deg": 35,
         "crouch": 0.1, "lean": 2, "lf1": 8, "lb1": -8, "bulk": 1.04},
        {"wa": 26, "af1": 8, "af2": 16, "ab1": 6, "ab2": 22, "off_deg": 0,
         "crouch": 0.32, "lean": 7, "lf1": 8, "lf2": -10, "lb1": -12, "lb2": -6,
         "head_dy": 2, "bulk": 0.97},
    ],
    "agile": [
        {"wa": -95, "af1": 24, "af2": 22, "ab1": 20, "ab2": 10, "off_deg": 85,
         "crouch": -0.05, "lean": 4, "lf1": 6, "bulk": 1.0},
        {"wa": 26, "af1": -16, "af2": -8, "ab1": -14, "ab2": -16, "off_deg": -28,
         "crouch": 0.35, "lean": 10, "lf1": 10, "lf2": -12, "lb1": -14, "lb2": -8,
         "head_dy": 3, "bulk": 0.94},
        {"wa": -30, "af1": 28, "af2": -26, "ab1": -30, "ab2": -22, "off_deg": 40,
         "crouch": 0.05, "lean": 2, "lf1": 12, "lb1": -12, "bulk": 1.02},
        {"wa": 15, "af1": -24, "af2": 6, "ab1": -26, "ab2": 8, "off_deg": -20,
         "crouch": 0.1, "lean": 12, "lf1": 16, "lf2": -10, "lb1": -18, "lb2": -4,
         "head_dx": 4, "bulk": 0.97},
        {"wa": -110, "af1": 34, "af2": -18, "ab1": 30, "ab2": -20, "off_deg": -70,
         "crouch": 0.15, "lean": 3, "lf1": 8, "lb1": -8, "bulk": 1.03},
        {"wa": 25, "af1": -20, "af2": -10, "ab1": 22, "ab2": 16, "off_deg": 30,
         "crouch": 0.2, "lean": -5, "lf1": -8, "lf2": -6, "lb1": 10, "lb2": -2,
         "head_dx": -3, "bulk": 0.9},
    ],
    "ranged": [
        {"wa": -14, "af1": 14, "af2": -10, "ab1": 6, "ab2": 14,
         "lean": -2, "lf1": 4, "lb1": -4, "head_dx": 2, "bulk": 1.0},
        {"wa": 22, "af1": -16, "af2": 16, "ab1": -8, "ab2": -12,
         "crouch": 0.25, "lean": 6, "lf1": 10, "lf2": -8, "lb1": -10, "head_dy": 3, "bulk": 0.96},
        {"wa": -8, "af1": 6, "af2": -18, "ab1": 10, "ab2": -18,
         "crouch": 0.5, "lean": 8, "lf1": 12, "lf2": -20, "lb1": -24, "lb2": -26, "bulk": 1.03},
    ],
    "caster": [
        {"wa": -14, "af1": 16, "af2": -14, "ab1": -10, "ab2": -18, "orb_dx": 12, "orb_dy": -30,
         "crouch": -0.05, "lean": -3, "lf1": 6, "lb1": -6, "bulk": 0.96},
        {"wa": 28, "af1": 30, "af2": -34, "ab1": 20, "ab2": -26, "orb_dx": 34, "orb_dy": 4,
         "crouch": 0.1, "lean": 5, "lf1": 12, "lf2": -10, "lb1": -12, "bulk": 1.0},
        {"wa": -34, "af1": -22, "af2": 18, "ab1": 26, "ab2": 34, "orb_dx": -34, "orb_dy": -6,
         "crouch": 0.08, "lean": -6, "lf1": -8, "lb1": 12, "bulk": 1.04},
        {"wa": -8, "af1": 44, "af2": 40, "ab1": 58, "ab2": -34, "orb_dx": -6, "orb_dy": 22,
         "crouch": 0.16, "lf1": 8, "lb1": -8, "bulk": 1.02},
        {"wa": 48, "af1": -18, "af2": 36, "ab1": -34, "ab2": -6, "orb_dx": 22, "orb_dy": 30,
         "crouch": 0.28, "lean": 8, "lf1": 12, "lb1": -14, "head_dy": 2, "bulk": 0.95},
        {"wa": -46, "af1": 8, "af2": 74, "ab1": -44, "ab2": 76, "orb_dx": 0, "orb_dy": -36,
         "crouch": -0.12, "lf1": 10, "lf2": -8, "lb1": -10, "lb2": -6, "head_dy": -2, "bulk": 1.05},
    ],
    "support": [
        {"wa": -12, "af1": 12, "af2": -18, "ab1": -6, "ab2": -24, "orb_dx": 14, "orb_dy": -24,
         "crouch": 0.04, "lean": -2, "bulk": 1.0},
        {"wa": 22, "af1": 34, "af2": -20, "ab1": 34, "ab2": -32, "orb_dx": 26, "orb_dy": -8,
         "crouch": 0.08, "lean": 3, "lf1": 8, "lb1": -8, "bulk": 1.03},
        {"wa": -28, "af1": -14, "af2": 20, "ab1": 10, "ab2": 26, "orb_dx": -20, "orb_dy": 8,
         "crouch": 0.2, "lf1": 10, "lb1": -10, "lf2": -6, "bulk": 0.97},
        {"wa": -6, "af1": 40, "af2": 20, "ab1": -36, "ab2": 40, "orb_dx": 4, "orb_dy": -38,
         "crouch": -0.04, "lean": -4, "lf1": 4, "lb1": -4, "head_dy": -3, "bulk": 1.04},
    ],
    "noble": [
        {"wa": -8, "af1": 10, "af2": -10, "ab1": -6, "ab2": -10, "crouch": -0.05, "lean": -2, "bulk": 1.04},
        {"wa": 18, "af1": 22, "af2": -18, "ab1": 14, "ab2": -20, "crouch": 0.08, "lean": 3,
         "lf1": 8, "lb1": -8, "bulk": 0.98},
        {"wa": -24, "af1": -10, "af2": 6, "ab1": -18, "ab2": 16, "crouch": 0.12, "lean": -4,
         "lf1": -6, "lb1": 10, "bulk": 1.02},
    ],
}


def _shift(pts, dx, dy):
    return [(x + dx, y + dy) for x, y in pts]


def _arm(shoulder, a1, a2, side=1):
    """a1/a2 em graus: 0 = para baixo, 90 = para frente (+x)."""
    r1 = math.radians(a1)
    ex = shoulder[0] + side * math.sin(r1) * 62
    ey = shoulder[1] + math.cos(r1) * 62
    r2 = math.radians(a1 + a2)
    hx_ = ex + side * math.sin(r2) * 58
    hy_ = ey + math.cos(r2) * 58
    return (ex, ey), (hx_, hy_)


def _wpt(hand, deg, ly, lx=0.0):
    """deg=0 aponta para cima; 90 para a direita; ly = distancia ate a ponta."""
    r = math.radians(deg)
    ux, uy = math.sin(r), -math.cos(r)
    vx, vy = math.cos(r), math.sin(r)
    return (hand[0] + ux * ly + vx * lx, hand[1] + uy * ly + vy * lx)


# ---------------------------------------------------------------- armas
def draw_weapon(a, kind, hand, deg, pal, style, t=0.0):
    if kind == "none" or kind is None:
        return
    blade, bdark, hilt = pal["blade"], pal["blade_dark"], pal["trim"]
    wood, leather, metal = pal["wood"], pal["leather"], pal["metal"]
    glow = pal["glow"]
    if kind in ("sword", "greatsword", "rapier", "katana"):
        L = {"sword": 128, "greatsword": 168, "rapier": 128, "katana": 142}[kind]
        wd = {"sword": 11, "greatsword": 20, "rapier": 5, "katana": 8}[kind]
        gr = 26 if kind in ("sword", "greatsword") else 14
        # lâmina
        pts = [_wpt(hand, deg, 16, -wd / 2), _wpt(hand, deg, L - 12, -wd / 2),
               _wpt(hand, deg, L, 0), _wpt(hand, deg, L - 12, wd / 2), _wpt(hand, deg, 16, wd / 2)]
        if kind == "katana":
            pts = [_wpt(hand, deg, 14, -wd / 2), _wpt(hand, deg, 70, -wd * 0.9), _wpt(hand, deg, L, -wd * 0.6),
                   _wpt(hand, deg, L + 4, 0), _wpt(hand, deg, L - 4, wd * 0.6), _wpt(hand, deg, 14, wd / 2)]
        a.poly(pts, blade)
        a.line([_wpt(hand, deg, 20, 0), _wpt(hand, deg, L - 16, 0)], with_a(light(blade, 0.6), 200), 2.0)
        a.poly([_wpt(hand, deg, 16, -wd / 2), _wpt(hand, deg, L - 12, -wd / 2), _wpt(hand, deg, L - 20, -wd * 0.1),
                _wpt(hand, deg, 16, -wd * 0.1)], bdark)
        # guarda e cabo
        a.capsule(_wpt(hand, deg, 12, -gr), _wpt(hand, deg, 12, gr), 7, 7, hilt)
        a.capsule(_wpt(hand, deg, -16, 0), _wpt(hand, deg, 10, 0), 8, 8, leather)
        a.circle(*_wpt(hand, deg, -18, 0), 6, hilt)
    elif kind in ("dagger",):
        pts = [_wpt(hand, deg, 10, -5), _wpt(hand, deg, 46, -2), _wpt(hand, deg, 58, 0), _wpt(hand, deg, 46, 4),
               _wpt(hand, deg, 10, 5)]
        a.poly(pts, blade)
        a.line([_wpt(hand, deg, 12, 0), _wpt(hand, deg, 50, 0)], with_a(light(blade, 0.6), 200), 1.6)
        a.capsule(_wpt(hand, deg, 8, -9), _wpt(hand, deg, 8, 9), 5, 5, hilt)
        a.capsule(_wpt(hand, deg, -10, 0), _wpt(hand, deg, 8, 0), 7, 7, leather)
    elif kind in ("axe", "dual_axe", "greataxe"):
        L = {"axe": 104, "dual_axe": 96, "greataxe": 158}[kind]
        a.capsule(_wpt(hand, deg, -22, 0), _wpt(hand, deg, L, 0), 8, 7, wood)
        for side in ([-1, 1] if kind == "dual_axe" else [1]):
            p0 = _wpt(hand, deg, L - 40, 0)
            p1 = _wpt(hand, deg, L - 44, 44 * side)
            p2 = _wpt(hand, deg, L - 20, 52 * side)
            p3 = _wpt(hand, deg, L - 2, 40 * side)
            p4 = _wpt(hand, deg, L - 18, 0)
            a.poly([p0, p1, p2, p3, p4], blade)
            a.line([p1, p2, p3], bdark, 3.0)
            a.line([_wpt(hand, deg, L - 34, 18 * side), _wpt(hand, deg, L - 16, 30 * side)],
                   with_a(light(blade, 0.5), 220), 2.0)
        if kind == "greataxe":
            a.circle(*_wpt(hand, deg, L, 0), 7, hilt)
    elif kind == "spear":
        a.capsule(_wpt(hand, deg, -68, 0), _wpt(hand, deg, 150, 0), 7, 6, wood)
        a.poly([_wpt(hand, deg, 144, -12), _wpt(hand, deg, 200, 0), _wpt(hand, deg, 144, 12)], blade)
        a.line([_wpt(hand, deg, 150, 0), _wpt(hand, deg, 194, 0)], with_a(light(blade, 0.5), 220), 2.0)
        a.capsule(_wpt(hand, deg, 132, -14), _wpt(hand, deg, 132, 14), 7, 7, hilt)
    elif kind in ("hammer", "mace"):
        L = 104 if kind == "hammer" else 86
        a.capsule(_wpt(hand, deg, -20, 0), _wpt(hand, deg, L, 0), 8, 7, wood if kind == "hammer" else metal)
        if kind == "hammer":
            c = _wpt(hand, deg, L, 0)
            _capped_rect(a, c, deg, 38, 58, metal, bdark)
            a.capsule(_wpt(hand, deg, L, -29), _wpt(hand, deg, L, 29), 5, 5, hilt)
        else:
            c = _wpt(hand, deg, L, 0)
            a.circle(c[0], c[1], 24, metal)
            for i in range(8):
                ang = i * 45
                px, py = rot(0, -24, ang)
                a.circle(c[0] + px, c[1] + py, 6, hilt if i % 2 == 0 else metal)
            a.circle(c[0], c[1], 9, hilt)
    elif kind == "staff":
        # cajado: ponta superior com orbe/cristal
        a.capsule(_wpt(hand, deg, -64, 0), _wpt(hand, deg, 122, 0), 8, 7, wood)
        c = _wpt(hand, deg, 130, 0)
        a.ring(c[0], c[1], 20, hilt, 5.0)
        a.circle(c[0], c[1], 13, glow)
        a.circle(c[0] - 3, c[1] - 3, 4, with_a(light(glow, 0.8), 230))
        a.poly([_wpt(hand, deg, 146, -8), _wpt(hand, deg, 170, 0), _wpt(hand, deg, 146, 8)], glow)
    elif kind == "scythe":
        a.capsule(_wpt(hand, deg, -78, 0), _wpt(hand, deg, 150, 0), 8, 7, dark(wood, 0.8))
        pts = []
        for i in range(9):
            ang = math.radians(250 + i * 12)
            rr = 82 - i * 3
            p = _wpt(hand, deg, 150 + math.sin(ang) * 16, 24 + (i / 8.0) * 82)
            pts.append(p)
        pts += [_wpt(hand, deg, 150, 20)]
        a.poly(pts, blade)
        a.line(pts[:9], with_a(light(glow, 0.4), 200), 3.0)
        a.circle(*_wpt(hand, deg, 146, 0), 9, hilt)
    elif kind == "scepter":
        a.capsule(_wpt(hand, deg, -20, 0), _wpt(hand, deg, 96, 0), 9, 7, hilt)
        c = _wpt(hand, deg, 112, 0)
        a.circle(c[0], c[1], 16, glow)
        a.ring(c[0], c[1], 22, hilt, 5.0)
        for dx in (-14, 0, 14):
            a.circle(c[0] + dx, c[1] - 26 + abs(dx) * 0.4, 6, hilt)
    elif kind == "bow":
        cx, cy = _wpt(hand, deg, 0, 34)
        a.arc(cx, cy, 74, -70, 70, wood, 7.0)
        ax, ay = _wpt(hand, deg, 0, 72)
        bx, by = _wpt(hand, deg, 0, -6)
        p1 = _wpt(hand, deg, 70, 34)
        p2 = _wpt(hand, deg, -70, 34)
        a.line([p1, ((p2[0] + p1[0]) / 2 + 0, (p2[1] + p1[1]) / 2), p2], with_a((240, 240, 230, 220), 220), 2.0)
        a.line([p1, p2], with_a((240, 240, 230, 200), 200), 2.0)
        a.line([_wpt(hand, deg, -62, 0), _wpt(hand, deg, 62, 0)], blade, 4.0)
        a.poly([_wpt(hand, deg, 68, -8), _wpt(hand, deg, 88, 0), _wpt(hand, deg, 68, 8)], blade)
    elif kind == "gun":
        a.capsule(_wpt(hand, deg, 0, -12), _wpt(hand, deg, 96, -12), 16, 11, metal)
        a.poly([_wpt(hand, deg, -6, -20), _wpt(hand, deg, -24, -28), _wpt(hand, deg, -24, -8), _wpt(hand, deg, -10, -6)], wood)
        a.capsule(_wpt(hand, deg, 30, -22), _wpt(hand, deg, 30, -4), 6, 6, hilt)
        a.circle(*_wpt(hand, deg, 86, -12), 8, hilt)
    elif kind == "lute":
        c = _wpt(hand, deg, 6, 14)
        a.ellipse(c[0], c[1], 40, 32, wood)
        a.circle(c[0], c[1] + 4, 11, dark(wood, 0.5))
        a.capsule(c, _wpt(hand, deg, 82, 40), 9, 7, dark(wood, 0.75))
        for i in range(4):
            a.line([_wpt(hand, deg, 6, 8 + i * 4), _wpt(hand, deg, 82, 38 + i * 2)], with_a((240, 240, 230, 220), 220), 1.4)
    elif kind == "flask":
        c = _wpt(hand, deg, 18, 0)
        a.circle(c[0], c[1], 24, with_a(glow, 230))
        a.circle(c[0], c[1], 24, None, outline=hilt, width=5)
        a.capsule((c[0], c[1] - 22), (c[0], c[1] - 42), 12, 10, hilt)
        a.circle(c[0] - 7, c[1] - 5, 6, with_a(light(glow, 0.7), 220))
    elif kind == "orb":
        c = _wpt(hand, deg, 22, 0)
        a.circle(c[0], c[1], 26, with_a(glow, 90))
        a.circle(c[0], c[1], 19, glow)
        a.circle(c[0] - 6, c[1] - 6, 6, with_a(light(glow, 0.8), 235))
        a.ring(c[0], c[1], 27, with_a(hilt, 180), 3.0)
    elif kind == "book":
        c = _wpt(hand, deg, 20, 0)
        a.polygon_rot(c[0], c[1], [(-34, -26), (34, -22), (34, 26), (-34, 26)], dark(hilt, 0.8), deg * 0.2)
        a.polygon_rot(c[0], c[1], [(-30, -22), (-2, -18), (-2, 22), (-30, 22)], pal["paper"], deg * 0.2)
        a.polygon_rot(c[0], c[1], [(2, -18), (30, -22), (30, 22), (2, 22)], pal["paper"], deg * 0.2)
        a.circle(c[0], c[1], 5, glow)
    elif kind == "whip":
        pts = [hand]
        for i in range(1, 9):
            u = i / 8.0
            pts.append((hand[0] + 30 + u * 100, hand[1] + 40 - math.sin(u * 6.0 + t * 6.0) * 34 * u - u * 20))
        a.line(pts, leather, 6.0)
        a.capsule(pts[-1], (pts[-1][0] + 12, pts[-1][1] + 8), 7, 4, hilt)
    elif kind == "puppet":
        top = _wpt(hand, deg, 60, 0)
        a.line([_wpt(hand, deg, 60, -46), _wpt(hand, deg, 60, 46)], wood, 6.0)
        a.line([_wpt(hand, deg, 60, 0), _wpt(hand, deg, 18, 0)], wood, 5.0)
        for s in (-46, 0, 46):
            a.line([_wpt(hand, deg, 60, s), _wpt(hand, deg, 6 + (s * 0.14), s)], with_a((240, 240, 220, 200), 200), 2.0)
        d = _wpt(hand, deg, -8, 0)
        a.circle(d[0], d[1], 11, pal["secondary"])
        a.circle(d[0], d[1] - 16, 9, light(pal["secondary"], 0.4))
    elif kind == "wrench":
        a.capsule(_wpt(hand, deg, -18, 0), _wpt(hand, deg, 88, 0), 10, 8, metal)
        c = _wpt(hand, deg, 96, 0)
        a.circle(c[0], c[1], 22, metal)
        a.circle(c[0] + 8, c[1] - 5, 10, (0, 0, 0, 0))
        a.circle(c[0], c[1], 8, hilt)
        a.circle(*_wpt(hand, deg, 20, 0), 11, glow)
    elif kind == "none_weapon":
        return


def _capped_rect(a, c, deg, w, h, fill, edge):
    pts = []
    for dx, dy in [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]:
        rx, ry = rot(dx, dy, deg)
        pts.append((c[0] + rx, c[1] + ry))
    a.poly(pts, fill)
    a.line(pts + [pts[0]], edge, 2.0)


def draw_shield(a, kind, hand, deg, pal):
    c = hand
    metal, trim, prim = pal["metal"], pal["trim"], pal["primary"]
    if kind in ("shield", "round"):
        r = 44
        a.circle(c[0], c[1], r, metal)
        a.ring(c[0], c[1], r, trim, 7.0)
        a.circle(c[0], c[1], r * 0.45, prim)
        a.circle(c[0], c[1], r * 0.18, trim)
    elif kind == "tower":
        pts = [(c[0] - 34, c[1] - 68), (c[0] + 34, c[1] - 68), (c[0] + 40, c[1] - 20),
               (c[0] + 34, c[1] + 56), (c[0], c[1] + 76), (c[0] - 34, c[1] + 56), (c[0] - 40, c[1] - 20)]
        a.poly(pts, metal)
        a.line(pts + [pts[0]], trim, 6.0)
        a.poly([(c[0], c[1] - 58), (c[0] + 14, c[1]), (c[0], c[1] + 54), (c[0] - 14, c[1])], prim)
        a.circle(c[0], c[1], 10, trim)


# ---------------------------------------------------------------- aura
def draw_aura(a, element, cx, cy, t, intensity=1.0, seed=0):
    cols = [hx(c) for c in ELEMENT_COLORS.get(element, ELEMENT_COLORS["steel"])]
    c1, c2, c3 = cols
    pulse = 0.5 + 0.5 * math.sin(t * math.tau)
    rnd = random.Random(seed * 131 + 7)
    # halo suave atras do corpo
    a.ellipse(cx, cy, 150, 170, with_a(c3, int(28 * intensity)))
    if element in ("fire", "void", "dark", "steel"):
        for i in range(5):
            x = cx - 110 + i * 55 + rnd.uniform(-12, 12)
            hgt = rnd.uniform(50, 110) * (0.75 + 0.35 * pulse * intensity)
            base = cy + 110
            a.poly([(x - 20, base), (x - 6, base - hgt * 0.55), (x + rnd.uniform(-14, 14), base - hgt),
                    (x + 16, base - hgt * 0.45), (x + 22, base)], with_a(c2 if element != "steel" else c1, int(120 * intensity)))
            a.poly([(x - 8, base), (x, base - hgt * 0.55), (x + 10, base)], with_a(c1, int(150 * intensity)))
    elif element in ("ice", "lightning"):
        for i in range(8):
            ang = rnd.uniform(0, math.tau)
            rr = rnd.uniform(120, 200)
            x, y = cx + math.cos(ang) * rr, cy - 40 + math.sin(ang) * rr * 0.8
            if element == "ice":
                pts = [(x, y - 16), (x + 9, y), (x, y + 16), (x - 9, y)]
            else:
                pts = [(x, y - 18), (x + 8, y - 4), (x + 1, y + 2), (x + 10, y + 16), (x - 8, y + 3), (x - 1, y - 2),
                       (x - 10, y - 12)]
            a.poly(pts, with_a(c1 if i % 2 == 0 else c2, int(150 * intensity)))
    elif element in ("light", "arcane"):
        for i in range(12):
            ang = i * math.tau / 12 + t * 0.6
            r0, r1 = 130, 190 + 14 * pulse
            a.line([(cx + math.cos(ang) * r0, cy - 20 + math.sin(ang) * r0),
                    (cx + math.cos(ang) * r1, cy - 20 + math.sin(ang) * r1)],
                   with_a(c1 if i % 2 == 0 else c2, int(110 * intensity)), 4.0)
        a.ring(cx, cy - 20, 160, with_a(c2, int(80 * intensity)), 3.0)
    elif element == "nature":
        for i in range(10):
            ang = rnd.uniform(0, math.tau)
            rr = rnd.uniform(100, 210)
            x, y = cx + math.cos(ang) * rr, cy + math.sin(ang) * rr * 0.9
            a.polygon_rot(x, y, [(0, -16), (9, 0), (0, 16), (-9, 0)], with_a(c2 if i % 2 else c1, int(140 * intensity)), rnd.uniform(0, 180))
    elif element in ("water", "wind"):
        for i in range(4):
            rr = 120 + i * 26 + 8 * pulse
            a.arc(cx, cy + 20, rr, 200 + i * 8, 340 - i * 8, with_a(c1 if i % 2 == 0 else c2, int(110 * intensity)), 5.0)
    else:  # earth / steel
        for i in range(7):
            ang = rnd.uniform(0, math.tau)
            rr = rnd.uniform(110, 200)
            x, y = cx + math.cos(ang) * rr, cy - 30 + math.sin(ang) * rr * 0.9
            a.polygon_rot(x, y, [(-12, -9), (11, -12), (14, 8), (-8, 12)], with_a(c2 if i % 2 else c3, int(120 * intensity)), rnd.uniform(0, 180))


# ---------------------------------------------------------------- cabeca
def draw_headgear(a, kind, cx, cy, pal, back_only=False):
    cloak, trim, metal = pal["cloak"], pal["trim"], pal["metal"]
    prim, sec = pal["primary"], pal["secondary"]
    if kind == "hood" or kind == "ninja":
        if back_only:
            a.ellipse(cx - 4, cy - 6, 88, 96, dark(cloak, 0.85))
            a.poly([(cx - 86, cy + 10), (cx - 70, cy + 120), (cx + 60, cy + 130), (cx + 78, cy + 20)], dark(cloak, 0.8))
        else:
            a.poly([(cx - 80, cy - 66), (cx - 10, cy - 100), (cx + 68, cy - 68), (cx + 84, cy - 8),
                    (cx + 70, cy - 44), (cx + 4, cy - 62), (cx - 62, cy - 44)], cloak)
            a.line([(cx - 76, cy - 60), (cx - 8, cy - 94), (cx + 64, cy - 66)], light(cloak, 0.25), 5.0)
            if kind == "ninja":
                a.poly([(cx - 60, cy + 26), (cx + 60, cy + 26), (cx + 50, cy + 64), (cx - 50, cy + 64)], dark(cloak, 0.9))
    elif kind == "wizard":
        if back_only:
            pass
        else:
            a.poly([(cx - 104, cy - 58), (cx + 88, cy - 62), (cx + 66, cy - 86), (cx + 20, cy - 180),
                    (cx - 10, cy - 150), (cx - 70, cy - 86)], prim)
            a.poly([(cx - 62, cy - 62), (cx + 50, cy - 66), (cx + 40, cy - 84), (cx - 50, cy - 82)], trim)
            a.circle(cx + 18, cy - 182, 8, pal["glow"])
            a.line([(cx, cy - 90), (cx - 4, cy - 148)], light(prim, 0.3), 4.0)
    elif kind == "crown":
        if back_only:
            a.ellipse(cx, cy - 60, 66, 64, with_a(prim, 160))
        else:
            pts = [(cx - 56, cy - 66), (cx - 60, cy - 112), (cx - 34, cy - 88), (cx - 14, cy - 122),
                   (cx, cy - 92), (cx + 14, cy - 122), (cx + 34, cy - 88), (cx + 60, cy - 112), (cx + 56, cy - 66)]
            a.poly(pts, trim)
            a.line(pts, light(trim, 0.45), 3.0)
            a.circle(cx, cy - 80, 7, hx("#e04444"))
            a.circle(cx - 32, cy - 78, 5, hx("#4a90e2"))
            a.circle(cx + 32, cy - 78, 5, hx("#4a90e2"))
    elif kind == "circlet":
        a.arc(cx, cy - 10, 58, 195, 345, trim, 7.0)
        a.circle(cx, cy - 68, 9, pal["glow"] if not back_only else with_a(pal["glow"], 0))
    elif kind == "halo":
        if not back_only:
            a.ring(cx, cy - 108, 46, with_a(trim, 235), 8.0)
            a.ring(cx, cy - 108, 54, with_a(light(trim, 0.5), 100), 3.0)
    elif kind == "horned":
        if back_only:
            for s in (-1, 1):
                a.poly([(cx + s * 44, cy - 44), (cx + s * 92, cy - 96), (cx + s * 112, cy - 142),
                        (cx + s * 70, cy - 100), (cx + s * 34, cy - 62)], hx("#d8cdb8"))
                a.poly([(cx + s * 44, cy - 44), (cx + s * 84, cy - 88), (cx + s * 94, cy - 100), (cx + s * 36, cy - 58)],
                       dark(hx("#d8cdb8"), 0.75))
        else:
            a.arc(cx, cy + 2, 66, 190, 350, dark(metal, 0.75), 18.0)
            a.circle(cx, cy - 64, 9, pal["glow"])
    elif kind == "helm":
        if back_only:
            pass
        else:
            a.poly([(cx - 68, cy - 18), (cx - 60, cy - 76), (cx, cy - 102), (cx + 60, cy - 76), (cx + 68, cy - 18),
                    (cx + 56, cy - 30), (cx, cy - 46), (cx - 56, cy - 30)], metal)
            a.line([(cx - 60, cy - 70), (cx, cy - 96), (cx + 60, cy - 70)], light(metal, 0.35), 5.0)
            a.capsule((cx + 6, cy - 46), (cx + 8, cy + 22), 9, 7, metal)
    elif kind == "antlers":
        if back_only:
            for s in (-1, 1):
                bx, by = cx + s * 38, cy - 62
                for dx, dy in [(40, -48), (74, -46), (66, -96)]:
                    a.capsule((bx, by), (cx + s * (38 + dx), cy - 62 + dy), 9, 5, pal["wood"])
                a.capsule((cx + s * 74, cy - 108), (cx + s * 96, cy - 128), 6, 4, pal["wood"])
                a.capsule((cx + s * 74, cy - 108), (cx + s * 56, cy - 146), 6, 4, pal["wood"])
    elif kind == "veil":
        if not back_only:
            a.poly([(cx - 78, cy - 40), (cx - 88, cy + 90), (cx - 40, cy + 70), (cx - 44, cy - 20)], with_a(pal["secondary"], 150))
            a.poly([(cx + 78, cy - 40), (cx + 88, cy + 90), (cx + 40, cy + 70), (cx + 44, cy - 20)], with_a(pal["secondary"], 150))
    elif kind == "mask":
        if not back_only:
            a.arc(cx, cy, 58, 200, 340, trim, 10.0)
            a.poly([(cx - 16, cy - 70), (cx, cy - 128), (cx + 22, cy - 70)], hx("#e8d8f0"))

    # mantos/ornatos de ombro para realeza e armaduras
    if not back_only and pal.get("outfit") == "royal":
        a.ellipse(cx - 52, cy + 108, 30, 20, hx("#f0ece0"))
        a.ellipse(cx + 52, cy + 108, 30, 20, hx("#f0ece0"))
        a.ellipse(cx - 52, cy + 102, 20, 10, hx("#d8d2c2"))
        a.ellipse(cx + 52, cy + 102, 20, 10, hx("#d8d2c2"))


# ---------------------------------------------------------------- figura
def draw_hero(art, spec, face, pal, pose, char_seed=1):
    build, outfit, main, off, head, aura, style = spec[:7]
    t = pose.get("t", 0.0)
    dx, dy = pose.get("dx", 0.0), pose.get("dy", 0.0)
    lean = pose.get("lean", 0.0)
    crouch = pose.get("crouch", 0.0)
    sway = pose.get("sway", 0.0)
    alpha = pose.get("alpha", 1.0)
    frame_fx = pose.get("fx", 0.0)
    w_def = pose.get("w_def", 1.0)
    widths = {"heavy": 112, "medium": 94, "slim": 84, "robe": 92, "agile": 80}
    shoulder_w = widths.get(build, 92) * pose.get("bulk", 1.0)
    waist_w = shoulder_w * (0.58 if build != "heavy" else 0.66)
    hip_w = shoulder_w * 0.52
    leg_len = 172 if build in ("heavy", "medium", "robe") else 162
    if build == "agile":
        leg_len = 166
    hip_y = 474 - leg_len + crouch * 18 + dy
    hip = (256 + dx, hip_y)
    torso_len = 116 - crouch * 6
    sh_y = hip[1] - torso_len
    lean_off = math.tan(math.radians(lean)) * torso_len * 0.5
    sh_c = (hip[0] + lean_off * 1.6, sh_y)
    shoulder_f = (sh_c[0] + shoulder_w * 0.48, sh_c[1] + 6)
    shoulder_b = (sh_c[0] - shoulder_w * 0.48, sh_c[1] + 6)
    head_dy = pose.get("head_dy", 0.0)
    head_c = (sh_c[0] + lean_off * 0.55 + pose.get("head_dx", 0.0), sh_c[1] - 62 + head_dy)

    # paleta
    primary = pal["primary"] if outfit in ("robe", "cloth", "leather", "royal", "dark") else mix(pal["metal"], pal["primary"], 0.25)
    if pal.get("outfit") in ("plate",):
        primary = pal["metal"]
    cloth = pal["cloth"]
    metal, trim, cloak = pal["metal"], pal["trim"], pal["cloak"]
    leather = pal["leather"]
    wood = pal["wood"]
    skin = hx("#e0b08a")

    # 1) aura atras do corpo
    if aura not in ("steel", None):
        draw_aura(art, aura, hip[0], hip[1] - 130, t, 0.65 + 0.5 * frame_fx, char_seed)

    # 2) capa / manto
    cape_len = 178 if outfit in ("royal", "dark", "robe") else 130
    cape_col = cloak if outfit not in ("royal",) else dark(hx("#8a1f2f"), 0.9)
    if outfit == "royal":
        a_pts = [(shoulder_b[0] - 10, sh_c[1] - 8), (shoulder_b[0] - 62, hip[1] - 30),
                 (shoulder_b[0] - 74 + sway, hip[1] + 96 + cape_len * 0.35),
                 (shoulder_b[0] - 26 + sway * 0.7, hip[1] + 86 + cape_len * 0.35),
                 (shoulder_f[0] + 10, sh_c[1])]
        art.poly(a_pts, cape_col)
        art.ellipse(sh_c[0], sh_c[1] - 2, shoulder_w * 0.72, 30, hx("#f0ece0"))
    elif outfit in ("dark", "robe", "plate", "leather", "cloth"):
        cape_drop = 1.0 if outfit == "dark" else 0.7
        pts = [(shoulder_b[0] - 6, sh_c[1] - 6), (sh_c[0] - shoulder_w * 0.62, hip[1] + 10),
               (sh_c[0] - shoulder_w * 0.5 - 26 + sway, hip[1] + cape_len * cape_drop),
               (sh_c[0] - shoulder_w * 0.12 + sway * 0.6, hip[1] + cape_len * cape_drop - 16),
               (sh_c[0] + shoulder_w * 0.16, hip[1] + 10), (shoulder_f[0] - 2, sh_c[1] - 2)]
        art.poly(pts, dark(cloak, 0.9))

    # 3) pernas
    lf1, lf2 = pose.get("lf1", 6.0), pose.get("lf2", -8.0)
    lb1, lb2 = pose.get("lb1", -8.0), pose.get("lb2", -8.0)
    leg_col = pal.get("pants", dark(cloth, 0.8))
    boot = pal.get("boots", leather)
    hip_f = (hip[0] + hip_w * 0.36, hip[1])
    hip_b = (hip[0] - hip_w * 0.36, hip[1])
    thigh = leg_len * 0.52
    shin = leg_len * 0.48

    def leg_points(hj, a1, a2, side):
        r1 = math.radians(a1)
        kx = hj[0] + side * math.sin(r1) * thigh
        ky = hj[1] + math.cos(r1) * thigh
        r2 = math.radians(a1 + a2)
        ax = kx + side * math.sin(r2) * shin
        ay = ky + math.cos(r2) * shin
        return (kx, ky), (ax, ay)

    if outfit == "robe":
        # corpo da túnica cobre as pernas; pés aparecem na barra
        hem_y = 470 + dy
        hem_w = shoulder_w * 0.78 + 20 + abs(sway) * 0.3
        robe_pts = [(sh_c[0] - shoulder_w * 0.46, sh_c[1] + 6), (sh_c[0] - waist_w * 0.55, hip[1] - 6),
                    (hip[0] - hem_w + sway, hem_y), (hip[0] - hem_w * 0.3 + sway * 0.6, hem_y + 10),
                    (hip[0] + hem_w * 0.2 + sway * 0.6, hem_y), (hip[0] + hem_w + sway, hem_y),
                    (sh_c[0] + waist_w * 0.55, hip[1] - 8), (sh_c[0] + shoulder_w * 0.46, sh_c[1] + 6)]
        robe_pts = _shift(robe_pts, 0, 0)
        art.poly(robe_pts, primary)
        # sombra e barra
        art.poly([(sh_c[0] - waist_w * 0.5, hip[1]), (hip[0] - hem_w * 0.92 + sway, hem_y - 8),
                  (hip[0] - hem_w * 0.45 + sway * 0.7, hem_y), (hip[0] - waist_w * 0.2, hip[1])], dark(primary, 0.75))
        art.line([(hip[0] - hem_w + sway, hem_y - 2), (hip[0] + hem_w + sway, hem_y - 2)], trim, 7.0)
        art.poly([(sh_c[0] + 2, sh_c[1] + 10), (sh_c[0] + waist_w * 0.32, hip[1] - 4),
                  (hip[0] + hem_w * 0.5 + sway * 0.7, hem_y - 10), (hip[0] + hem_w * 0.2 + sway * 0.6, hem_y - 10),
                  (sh_c[0] - waist_w * 0.1, hip[1] - 6)], dark(primary, 0.82))
        # faixa na cintura
        art.capsule((hip[0] - waist_w * 0.56, hip[1] - 6), (hip[0] + waist_w * 0.56, hip[1] - 12), 15, 15, trim)
        art.poly([(hip[0] - 10, hip[1] - 4), (hip[0] + 10, hip[1] - 4), (hip[0] + 16 + sway * 0.4, hem_y - 30),
                  (hip[0] - 6 + sway * 0.4, hem_y - 26)], sec_of(pal))
        # botas aparecendo
        kf, af = leg_points(hip_f, lf1 * 0.5, 0, 1)
        art.ellipse(af[0] + 10, 470 + dy, 26, 12, boot)
        kb, ab = leg_points(hip_b, lb1 * 0.5, 0, 1)
        art.ellipse(ab[0] - 8, 472 + dy, 24, 11, dark(boot, 0.85))
        fx_legs = None
    else:
        # perna de trás
        kb, ab = leg_points(hip_b, lb1, lb2, 1)
        art.shaded_capsule(hip_b, kb, 36, 29, leg_col)
        art.shaded_capsule(kb, ab, 28, 21, leg_col)
        art.capsule(ab, (ab[0] + 2, ab[1] + 16), 30, 28, dark(boot, 0.8))
        art.ellipse(ab[0] + 10, ab[1] + 28, 31, 14, dark(boot, 0.8))
        # perna da frente
        kf, af = leg_points(hip_f, lf1, lf2, 1)
        art.shaded_capsule(hip_f, kf, 38, 30, leg_col)
        art.shaded_capsule(kf, af, 29, 22, leg_col)
        if outfit in ("plate", "royal"):
            # grevas metalicas
            art.shaded_capsule((kf[0] + (af[0] - kf[0]) * 0.1, kf[1] + (af[1] - kf[1]) * 0.1),
                               (kf[0] + (af[0] - kf[0]) * 0.75, kf[1] + (af[1] - kf[1]) * 0.75), 30, 24, metal)
        art.capsule(af, (af[0] + 2, af[1] + 16), 31, 29, boot)
        art.ellipse(af[0] + 10, af[1] + 28, 33, 15, boot)
        art.line([(af[0] - 4, af[1] + 15), (af[0] + 28, af[1] + 21)], light(boot, 0.3), 4.0)
        # saia/avental de placas ou túnica
        if outfit in ("plate", "leather", "royal", "dark"):
            skirt_col = metal if outfit == "plate" else primary
            sk = [(hip[0] - hip_w * 0.62, hip[1] - 12), (hip[0] + hip_w * 0.62, hip[1] - 12),
                  (hip[0] + hip_w * 0.72 + sway * 0.25, hip[1] + 58), (hip[0] + hip_w * 0.1, hip[1] + 74),
                  (hip[0] - hip_w * 0.66 + sway * 0.25, hip[1] + 54)]
            art.poly(sk, skirt_col)
            art.line([(hip[0] - hip_w * 0.64, hip[1] + 54), (hip[0] + hip_w * 0.1, hip[1] + 72),
                      (hip[0] + hip_w * 0.7, hip[1] + 56)], trim, 5.0)
            if outfit == "plate":
                art.line([(hip[0] + 4, hip[1] - 10), (hip[0] + 4, hip[1] + 70)], dark(metal, 0.72), 4.0)
            else:
                art.ellipse(hip[0] - 4, hip[1] + 4, 13, 11, trim)
        else:
            art.capsule((hip[0] - hip_w * 0.56, hip[1] - 4), (hip[0] + hip_w * 0.56, hip[1] - 8), 16, 16, leather)
            art.circle(hip[0] - 4, hip[1] - 4, 9, trim)

    # 4) braço de trás + escudo/offhand
    ab1, ab2 = pose.get("ab1", -18.0), pose.get("ab2", 28.0)
    eb, hb = _arm(shoulder_b, ab1, ab2, 1)
    sleeve = dark(primary, 0.78) if outfit not in ("robe",) else dark(primary, 0.8)
    art.shaded_capsule(shoulder_b, eb, 30, 25, sleeve)
    art.shaded_capsule(eb, hb, 24, 20, sleeve if outfit != "plate" else mix(metal, primary, 0.3))
    art.circle(hb[0], hb[1], 12, leather if outfit != "plate" else metal)
    if off in ("shield", "round", "tower"):
        draw_shield(art, off, (hb[0] - 4, hb[1] - 8), pose.get("off_deg", 0.0), pal)
    elif off in ("dagger",):
        draw_weapon(art, "dagger", hb, pose.get("off_deg", 205.0), pal, style, t)
    elif off in ("sword",):
        draw_weapon(art, "sword", hb, pose.get("off_deg", 200.0), pal, style, t)
    elif off in ("orb",):
        if style in ("caster", "support"):
            oc = pose.get("orb_pos")
            c = (hb[0] + 12, hb[1] - 18) if oc is None else oc
            art.circle(c[0], c[1], 22, with_a(pal["glow"], 70))
            art.circle(c[0], c[1], 15, pal["glow"])
            art.circle(c[0] - 4, c[1] - 4, 5, with_a(light(pal["glow"], 0.8), 235))
    elif off in ("book",):
        draw_weapon(art, "book", hb, 200.0, pal, style, t)

    # 5) tronco
    waist_c = (hip[0], hip[1] - 8)
    art.poly([(shoulder_b[0] + 6, sh_c[1] - 2), (shoulder_f[0] - 4, sh_c[1] - 2),
              (hip[0] + waist_w * 0.5, waist_c[1] + 6), (hip[0] - waist_w * 0.5, waist_c[1] + 6)], primary)
    # volume do peito e sombra lateral
    art.poly([(shoulder_b[0] + 6, sh_c[1] - 2), (hip[0] - waist_w * 0.5, waist_c[1]),
              (hip[0] - waist_w * 0.2, waist_c[1]), (sh_c[0] - shoulder_w * 0.06, sh_c[1])], dark(primary, 0.74))
    art.poly([(sh_c[0] + shoulder_w * 0.04, sh_c[1] + 4), (shoulder_f[0] - 10, sh_c[1] + 8),
              (hip[0] + waist_w * 0.38, waist_c[1] - 6), (hip[0] + waist_w * 0.1, waist_c[1] - 4)], light(primary, 0.14))
    if outfit == "robe":
        # faixa/estola e runas
        art.poly([(sh_c[0] + 10, sh_c[1] + 2), (sh_c[0] + 26, sh_c[1] + 2), (hip[0] + 24, hip[1] - 14),
                  (hip[0] + 6, hip[1] - 14)], sec_of(pal))
        art.circle(sh_c[0] + 4, sh_c[1] + 34, 9, trim)
        art.circle(sh_c[0] + 2, hip[1] - 34, 7, pal["glow"])
    elif outfit == "plate":
        # peitoral: linha central, cinto, dragonas
        art.line([(sh_c[0] + 4, sh_c[1] + 6), (hip[0] + 4, hip[1] - 10)], dark(metal, 0.65), 5.0)
        art.capsule((hip[0] - waist_w * 0.52, hip[1] - 12), (hip[0] + waist_w * 0.52, hip[1] - 14), 15, 15, leather)
        art.rect(hip[0] - 10, hip[1] - 24, hip[0] + 10, hip[1] - 4, trim, 4)
        for sx, sy in ((shoulder_b[0] + 4, sh_c[1] + 2), (shoulder_f[0] - 4, sh_c[1] + 2)):
            art.ellipse(sx, sy, 38, 28, metal)
            art.ellipse(sx, sy - 5, 30, 15, light(metal, 0.3))
            art.arc(sx, sy + 2, 32, 20, 160, trim, 5.0)
        # tabardo
        art.poly([(sh_c[0] - 14, sh_c[1] + 6), (sh_c[0] + 22, sh_c[1] + 6), (hip[0] + 28, hip[1] + 54),
                  (hip[0] + 2, hip[1] + 64), (hip[0] - 16, hip[1] + 54)], sec_of(pal))
        art.circle(sh_c[0] + 4, sh_c[1] + 40, 11, trim)
    elif outfit == "leather":
        art.line([(sh_c[0] - 20, sh_c[1] + 16), (hip[0] + 30, hip[1] - 22)], dark(leather, 0.65), 9.0)
        art.capsule((hip[0] - waist_w * 0.52, hip[1] - 14), (hip[0] + waist_w * 0.52, hip[1] - 16), 17, 17, dark(leather, 0.7))
        art.circle(hip[0] + 2, hip[1] - 15, 10, trim)
        if build == "heavy":
            for sx in (shoulder_b[0] + 2,):
                art.ellipse(sx, sh_c[1] + 2, 34, 26, metal)
                art.circle(sx, sh_c[1] + 2, 9, trim)
    elif outfit == "cloth":
        art.line([(sh_c[0] - 26, sh_c[1] + 2), (hip[0] + 34, hip[1] - 28)], trim, 8.0)
        art.line([(sh_c[0] + 34, sh_c[1] + 4), (hip[0] - 20, hip[1] - 24)], trim, 7.0)
        art.capsule((hip[0] - waist_w * 0.5, hip[1] - 12), (hip[0] + waist_w * 0.5, hip[1] - 12), 13, 13, trim)
    elif outfit == "royal":
        art.poly([(sh_c[0] - 4, sh_c[1] + 2), (sh_c[0] + 22, sh_c[1] + 2), (hip[0] + 24, sh_c[1] + 110),
                  (hip[0] - 2, sh_c[1] + 118), (hip[0] - 18, sh_c[1] + 108)], hx("#f0ece0"))
        for i in range(4):
            yy = sh_c[1] + 24 + i * 22
            art.circle(sh_c[0] + 6, yy, 5, trim)
        art.capsule((hip[0] - waist_w * 0.54, hip[1] - 14), (hip[0] + waist_w * 0.54, hip[1] - 16), 16, 16, trim)
        art.circle(hip[0] + 2, hip[1] - 15, 12, hx("#3a6fd8"))
    elif outfit == "dark":
        art.line([(sh_c[0] - 6, sh_c[1] + 10), (hip[0] + 6, hip[1] - 20)], sec_of(pal), 5.0)
        art.capsule((hip[0] - waist_w * 0.5, hip[1] - 12), (hip[0] + waist_w * 0.5, hip[1] - 14), 14, 14, dark(leather, 0.7))
        art.circle(hip[0] + 2, hip[1] - 13, 8, sec_of(pal))

    # 6) cabeca: pescoco, parte de tras do capuz, rosto do retrato, adornos
    art.capsule((sh_c[0] + 2, sh_c[1] - 2), (head_c[0], head_c[1] + 40), 24, 20, dark(skin, 0.82))
    draw_headgear(art, head, head_c[0], head_c[1], pal, back_only=True)
    # forma da cabeca (cabelo/base, ligeiramente menor que o rosto para nao criar aro)
    art.ellipse(head_c[0], head_c[1], 54, 62, pal["hair"])
    face_w, face_h = 118, 138
    art.paste_face(face, head_c[0] - 2, head_c[1] - 2, face_w, face_h)
    draw_headgear(art, head, head_c[0], head_c[1], pal, back_only=False)
    if head in ("hood", "ninja"):
        # sombra suave da capuz sobre a testa
        art.arc(head_c[0], head_c[1], 60, 200, 340, with_a(dark(cloak, 0.6), 200), 9.0)

    # 7) braço da frente + arma principal
    af1, af2 = pose.get("af1", 22.0), pose.get("af2", 34.0)
    ef, hf = _arm(shoulder_f, af1, af2, 1)
    arm_col = primary if outfit != "plate" else mix(metal, primary, 0.35)
    art.shaded_capsule(shoulder_f, ef, 32, 26, arm_col)
    art.shaded_capsule(ef, hf, 25, 20, arm_col if outfit != "plate" else metal)
    # bracelete / manopla
    art.capsule(ef, (ef[0] + (hf[0] - ef[0]) * 0.35, ef[1] + (hf[1] - ef[1]) * 0.35), 27, 25, trim if outfit in ("robe", "royal") else dark(arm_col, 0.7))
    art.circle(hf[0], hf[1], 13, metal if outfit == "plate" else (leather if outfit != "robe" else skin))
    if outfit == "plate":
        art.ellipse(shoulder_f[0] - 2, sh_c[1] + 4, 36, 27, metal)
        art.ellipse(shoulder_f[0] - 2, sh_c[1] - 1, 28, 14, light(metal, 0.3))
    wa = pose.get("wa", 18.0)
    draw_weapon(art, main, (hf[0], hf[1]), wa, pal, style, t)

    # 8) efeitos de golpe / magia desenhados no proprio quadro
    fx_kind = pose.get("fx_kind", "")
    if frame_fx > 0.02 and fx_kind:
        ec = [hx(c) for c in ELEMENT_COLORS.get(aura if aura != "steel" else "steel", ELEMENT_COLORS["steel"])]
        c1, c2 = ec[0], ec[1]
        if fx_kind == "slash":
            tip = _wpt((hf[0], hf[1]), wa, 120)
            R = 108
            a0, a1 = -70 + frame_fx * 30, 50 + frame_fx * 30
            art.arc(hf[0], hf[1], R, a0, a1, with_a(c1, 210), 13.0 * frame_fx + 4)
            art.arc(hf[0], hf[1], R - 12, a0 + 10, a1 - 6, with_a(c2, 160), 7.0 * frame_fx + 2)
            art.arc(hf[0], hf[1], R + 14, a0 + 20, a1 - 16, with_a(c1, 100), 4.0)
        elif fx_kind == "cast":
            # circulo magico / brilho ao redor da arma ou das maos
            cdist = 118 if main == "staff" else (112 if main == "scepter" else (26 if main == "orb" else 40))
            cx, cy = _wpt((hf[0], hf[1]), wa, cdist)
            r = 30 + 22 * frame_fx
            art.circle(cx, cy, r * 0.55, with_a(c1, 170))
            art.circle(cx, cy, r * 0.32, with_a((255, 255, 255, 230), 230))
            art.ring(cx, cy, r, with_a(c2, 200), 5.0)
            for i in range(6):
                ang = i * math.tau / 6 + t * 2.0
                px, py = cx + math.cos(ang) * r, cy + math.sin(ang) * r
                art.circle(px, py, 6, with_a(c1, 220))
            # raios/faiscas
            for i in range(5):
                ang = i * 1.3 + t * 5.0
                art.line([(cx + math.cos(ang) * r * 0.8, cy + math.sin(ang) * r * 0.8),
                          (cx + math.cos(ang) * (r * 1.05), cy + math.sin(ang) * (r * 1.05))],
                         with_a(c1, 170), 4.0)
        elif fx_kind == "bolt":
            # projetil/energia disparado para frente
            ox, oy = hf[0] + 30 + 40 * frame_fx, hf[1] - 8
            art.circle(ox, oy, 20 + 8 * frame_fx, with_a(c1, 190))
            art.circle(ox, oy, 10, with_a((255, 255, 255, 230), 230))
            art.line([(hf[0] - 20, hf[1] - 6), (ox, oy)], with_a(c2, 150), 10.0)
            for i in range(4):
                art.line([(ox - i * 16, oy + (i % 2) * 10 - 5), (ox - 10 - i * 16, oy + (i % 2) * -8 + 4)],
                         with_a(c1, 150), 4.0)
        elif fx_kind == "heal":
            for i in range(5):
                ang = i * 1.25 + t * 3.0
                px, py = hf[0] + math.cos(ang) * 60, hf[1] - 20 + math.sin(ang) * 60
                art.capsule((px - 9, py), (px + 9, py), 7, 7, with_a(c1, 220))
                art.capsule((px, py - 9), (px, py + 9), 7, 7, with_a(c1, 220))
            art.arc(hip[0], 450, 100, 0, 360, with_a(c1, 130), 5.0)

    return {"hand": hf, "head": head_c, "hip": hip, "weapon_deg": wa}


def sec_of(pal):
    return pal["secondary"]


def make_palette(spec, portrait_path, char_id):
    build, outfit, main, off, head, aura, c1h, c2h, c3h, style = spec
    accents = palette_from_image(portrait_path, 3)
    c1, c2, c3 = hx(c1h), hx(c2h), hx(c3h)
    # mistura a identidade cromatica do retrato com as cores da classe
    primary = mix(c1, accents[0], 0.28)
    cloak = mix(c3, accents[1], 0.25)
    secondary = mix(c2, accents[2], 0.2)
    trim = hx("#d9b45a") if outfit in ("plate", "royal", "robe", "dark") else hx("#c9a45c")
    metal = mix(hx("#8e9aab") if outfit != "dark" else hx("#4c4658"), primary, 0.25)
    pal = {
        "primary": primary, "secondary": secondary, "trim": trim, "metal": metal,
        "metal_dark": dark(metal, 0.6), "cloak": cloak,
        "cloth": mix(primary, hx("#d8cfb8"), 0.35), "leather": mix(hx("#5a3f2a"), primary, 0.22),
        "wood": hx("#6a4a2c"), "boots": dark(mix(hx("#4a3424"), primary, 0.2), 0.9),
        "pants": dark(metal, 0.62) if outfit in ("plate", "royal") else dark(mix(primary, hx("#2a2a34"), 0.45), 0.92),
        "blade": hx("#d5dce8"), "blade_dark": hx("#8a94a8"),
        "glow": hx(ELEMENT_COLORS.get(aura, ELEMENT_COLORS["steel"])[1]),
        "paper": hx("#efe6cf"), "hair": mix(hx("#2a2020"), accents[0], 0.25),
        "outfit": outfit,
    }
    return pal


def apply_frame_tone(img, element_tint=None, hit=False):
    return img


# ---------------------------------------------------------------- poses
def _apply_pose_variant(pose, style, seed, caster):
    """Aplica a variante do arquetipo e um pequeno desvio proprio do heroi."""
    variants = POSE_VARIANTS.get(style) or POSE_VARIANTS["melee"]
    n = len(variants)
    v = variants[((seed - 1) * 5 + (seed - 1) // n) % n] if seed else variants[0]
    for k in ("af1", "af2", "ab1", "ab2", "wa", "off_deg", "lf1", "lf2", "lb1", "lb2",
              "lean", "crouch", "head_dx", "head_dy"):
        if k in v:
            pose[k] = pose.get(k, 0.0) + v[k]
    if "bulk" in v:
        pose["bulk"] = pose.get("bulk", 1.0) * v["bulk"]
    if caster and ("orb_dx" in v or "orb_dy" in v):
        oc = pose.get("orb_pos") or (280, 196)
        pose["orb_pos"] = (oc[0] + v.get("orb_dx", 0), oc[1] + v.get("orb_dy", 0))
    if seed:
        # desvio pequeno e deterministico: pares com a mesma variante nao coincidem
        rnd = random.Random(seed * 131 + 7)
        pose["wa"] += rnd.uniform(-6.0, 6.0)
        pose["af1"] += rnd.uniform(-5.0, 5.0)
        pose["ab1"] += rnd.uniform(-5.0, 5.0)
        pose["af2"] += rnd.uniform(-4.0, 4.0)
        pose["ab2"] += rnd.uniform(-4.0, 4.0)
        pose["lf1"] += rnd.uniform(-4.0, 4.0)
        pose["lb1"] += rnd.uniform(-4.0, 4.0)
        pose["crouch"] += rnd.uniform(-0.04, 0.06)
        pose["lean"] += rnd.uniform(-2.0, 2.0)
        pose["bulk"] = pose.get("bulk", 1.0) * rnd.uniform(0.96, 1.04)
        if caster:
            oc = pose.get("orb_pos") or (280, 196)
            pose["orb_pos"] = (oc[0] + rnd.uniform(-6.0, 6.0), oc[1] + rnd.uniform(-6.0, 6.0))
    pose["crouch"] = min(1.1, max(0.0, pose["crouch"]))


def hero_pose(row, f, style, seed=0, main=None):
    """Devolve a pose (esqueleto) do quadro f (0..5) para a linha de animacao."""
    p = f * math.tau / 6.0
    sn, cs = math.sin(p), math.cos(p)
    melee = style in ("melee", "agile", "noble")
    caster = style in ("caster", "support")
    ranged = style == "ranged"
    pose = {
        "t": f / 6.0, "dx": 0.0, "dy": 0.0, "lean": 0.0, "head_dy": 0.0, "head_dx": 0.0, "crouch": 0.0,
        "af1": 22.0, "af2": 34.0, "ab1": -18.0, "ab2": 28.0,
        "lf1": 6.0, "lf2": -8.0, "lb1": -8.0, "lb2": -8.0,
        "wa": 18.0, "off_deg": 0.0, "sway": 0.0, "fx": 0.0, "fx_kind": "", "alpha": 1.0,
        "w_def": 1.0, "orb_pos": None,
    }
    if caster:
        pose.update({"af1": 26.0, "af2": 62.0, "wa": 0.0, "ab1": -24.0, "ab2": 48.0})
    elif ranged:
        pose.update({"af1": 42.0, "af2": 40.0, "wa": 86.0, "ab1": -10.0, "ab2": 56.0, "lf1": 18.0, "lf2": -14.0, "lb1": -16.0, "lb2": -10.0})
    elif style == "agile":
        pose.update({"af1": 12.0, "af2": 48.0, "wa": 150.0, "ab1": -14.0, "ab2": 52.0, "off_deg": 200.0, "lf1": 18.0, "lf2": -22.0, "lb1": -18.0, "lb2": -18.0, "crouch": 0.35})
    elif style == "noble":
        pose.update({"af1": 30.0, "af2": 66.0, "wa": 0.0, "ab1": -20.0, "ab2": 30.0})
    else:
        pose.update({"crouch": 0.15, "lf1": 14.0, "lf2": -12.0, "lb1": -14.0, "lb2": -10.0})

    if row == "idle":
        pose["dy"] = 2.5 * sn
        pose["head_dy"] = 1.5 * sn
        pose["sway"] = 7.0 * math.sin(p + 0.7)
        pose["af1"] += 3.0 * sn
        pose["ab1"] -= 2.0 * sn
        pose["wa"] += 3.0 * sn
        pose["fx"] = 0.25 + 0.15 * sn
        pose["fx_kind"] = "cast" if caster else ""
        if caster:
            pose["orb_pos"] = (280 + 4 * sn, 196 - 6 * sn)
    elif row == "walk":
        # termos em sin e cos: 6 quadros todos diferentes (o cos quebra a simetria
        # esquerda/direita do ciclo, sem ele os quadros 1==2 e 4==5).
        pose["lf1"] = 30 * sn + 4 + 7 * cs
        pose["lf2"] = -12 - 22 * max(0.0, -sn) + 5 * cs
        pose["lb1"] = -30 * sn - 2 - 7 * cs
        pose["lb2"] = -12 - 22 * max(0.0, sn) - 5 * cs
        pose["af1"] = pose["af1"] - 12 * sn - 5 * cs
        pose["ab1"] = pose["ab1"] + 12 * sn + 5 * cs
        pose["dy"] = -4.0 * abs(cs) - 1.2 * cs
        pose["sway"] = 16.0 * sn + 6 * cs
        pose["wa"] = pose["wa"] + 4.0 * sn + 3 * cs
        pose["crouch"] = max(0.0, pose["crouch"] - 0.15) + 0.12
    elif row == "run":
        pose["lf1"] = 46 * sn + 6 + 9 * cs
        pose["lf2"] = -22 - 34 * max(0.0, -sn) + 6 * cs
        pose["lb1"] = -46 * sn - 4 - 9 * cs
        pose["lb2"] = -22 - 34 * max(0.0, sn) - 6 * cs
        pose["lean"] = 13.0
        pose["af1"] = pose["af1"] - 24 * sn - 8 * cs
        pose["ab1"] = pose["ab1"] + 24 * sn + 8 * cs
        pose["dy"] = -8.0 * abs(cs) - 2.5 * cs
        pose["sway"] = 28.0 * sn + 8 * cs
        pose["crouch"] = 0.15
        pose["wa"] = pose["wa"] + 8.0 * sn + 5 * cs
        pose["fx"] = 0.2
    elif row in ("attack",):
        if melee:
            seq = [(-34, 8, 34, -6, 0, 0.0), (-52, -12, 52, -8, -4, 0.1), (58, 10, 34, 10, 12, 0.9),
                   (132, 16, 22, 14, 16, 1.0), (118, 12, 26, 10, 8, 0.5), (56, 6, 32, 0, 2, 0.0)]
            wa, af1, af2, dx, lean, fx = seq[f]
            pose.update({"wa": wa, "af1": af1, "af2": af2, "dx": dx, "lean": lean, "fx": fx, "fx_kind": "slash",
                         "lf1": 26, "lf2": -18, "lb1": -28, "lb2": -14, "crouch": 0.4, "sway": -14 + f * 3,
                         "ab1": -30 - 8 * fx, "head_dx": 3})
        elif caster or style == "support":
            seq = [(0.0, 0.2), (-10.0, 0.5), (6.0, 0.9), (14.0, 1.0), (8.0, 0.6), (2.0, 0.2)]
            wa, fx = seq[f]
            pose.update({"wa": wa, "af1": pose["af1"] + 10, "fx": fx, "fx_kind": "cast", "lean": 3 + 4 * fx,
                         "dx": 3 * fx, "dy": -2 * fx})
            pose["orb_pos"] = (305 + fx * 14, 190 - fx * 14)
        else:  # ranged
            seq = [(0.2, 0.0, 0.0), (0.5, -3, 0.0), (0.9, 4, 0.2), (1.0, 8, 1.0), (0.5, 4, 0.5), (0.1, 0, 0.0)]
            fx, dx, rec = seq[f]
            pose.update({"fx": fx, "dx": dx, "ab1": -46 * fx + pose["ab1"] * (1 - fx), "ab2": 20, "lean": -2 + 6 * rec,
                         "fx_kind": "bolt" if f >= 3 else ""})
            if style == "ranged" and f in (2, 3):
                pose["af1"] = 10
                pose["wa"] = 100
    elif row == "attack_combo":
        if melee:
            seq = [(30, 10, 34, 0, 4, 0.0), (-70, -18, 50, -6, 10, 0.2), (70, 26, 30, 10, 18, 0.9),
                   (172, 22, 28, 16, 14, 1.0), (110, 26, 36, 14, 8, 0.7), (50, 12, 34, 2, 2, 0.0)]
            wa, af1, af2, dx, lean, fx = seq[f]
            pose.update({"wa": wa, "af1": af1, "af2": af2, "dx": dx, "lean": lean, "fx": fx, "fx_kind": "slash",
                         "lf1": 34, "lf2": -24, "lb1": -34, "lb2": -18, "crouch": 0.55, "sway": -20 + f * 6,
                         "ab1": -24 - 16 * fx})
        elif caster or style == "support":
            seq = [(0.0, 0.0), (0.4, -12), (0.8, 10), (1.0, 16), (0.9, -8), (0.3, 0)]
            fx, wa = seq[f]
            pose.update({"wa": wa, "fx": fx, "fx_kind": "cast", "lean": 2 + 5 * fx, "dx": 5 * fx,
                         "af1": pose["af1"] + 14 * fx, "dy": -4 * fx, "crouch": 0.2})
            pose["orb_pos"] = (308 + fx * 10, 188 - fx * 16)
        else:
            seq = [(0.7, 0), (1.0, -4), (0.9, 2), (1.0, 8), (0.7, 4), (0.2, 0)]
            fx, dx = seq[f]
            pose.update({"fx": fx, "dx": dx, "fx_kind": "bolt" if f in (2, 3) else "", "lean": -3 + 8 * fx})
    elif row in ("skill_1", "skill_2", "skill_3"):
        k = int(row[-1])
        if caster or style == "support":
            seq = [(0.2, 0), (0.6, -12), (0.9, -20), (1.0, 8), (0.8, 16), (0.3, 4)]
            fx, wa = seq[f]
            up = f in (1, 2, 3)
            pose.update({"wa": wa, "fx": fx, "fx_kind": "cast", "dy": -10 * fx if f in (2, 3) else 0,
                         "lean": -6 if f in (1, 2) else 6, "af1": 30 + 40 * fx, "af2": 62 - 24 * fx,
                         "ab1": -20 - 26 * fx, "ab2": 46, "sway": 14 * sn, "crouch": 0.1,
                         "head_dy": -2 * fx})
            pose["orb_pos"] = (316 + 22 * fx, 128 - 34 * fx) if up else (296, 176)
        elif melee:
            kseq = [(30, 20, 40, 0, 6, 0.0), (-40, -10, 50, -8, -6, 0.25), (40, 50, 30, 6, 14, 0.8),
                    (150, 70, 24, 14, 20, 1.0), (130, 56, 28, 10, 10, 0.5), (60, 26, 34, 2, 2, 0.0)]
            wa, af1, af2, dx, lean, fx = kseq[f]
            if k > 1:
                wa = wa * (1 if k == 2 else 0.6) + 15 * k
            pose.update({"wa": wa, "af1": af1, "af2": af2, "dx": dx, "lean": lean, "fx": fx, "fx_kind": "slash",
                         "lf1": 36, "lf2": -26, "lb1": -36, "lb2": -18, "crouch": 0.5, "sway": -18 + f * 6,
                         "dy": -6 * fx})
        else:
            seq = [(0.3, 0), (0.7, -3), (1.0, 2), (1.0, 7), (0.7, 3), (0.2, 0)]
            fx, dx = seq[f]
            pose.update({"fx": fx, "dx": dx, "fx_kind": "bolt", "lean": -2 + 6 * fx,
                         "af1": 42 - 24 * fx, "ab1": -44 * fx - 8})
    elif row == "ultimate":
        fx = [0.35, 0.7, 1.0, 1.0, 0.8, 0.4][f]
        if caster or style == "support":
            pose.update({"af1": 76, "af2": 18, "ab1": -72, "ab2": 18, "wa": 4 * sn, "fx": fx, "fx_kind": "cast",
                         "dy": -5 * fx, "lean": 0, "sway": 18 * sn, "head_dy": 0, "crouch": 0.0,
                         "lf1": 8, "lf2": -14, "lb1": -10, "lb2": -14})
            pose["orb_pos"] = (256, 104 - 16 * fx)
        else:
            pose.update({"wa": -10 + 12 * sn, "af1": 88, "af2": 24, "ab1": -70 + 8 * sn, "ab2": 26, "fx": fx,
                         "fx_kind": "slash" if melee else "bolt", "dy": -10 - 14 * fx, "lean": -4, "crouch": 0.1,
                         "lf1": 16, "lf2": -20, "lb1": -18, "lb2": -16, "sway": 22 * sn, "head_dy": -4})
    elif row == "hit":
        seq = [(-14, -8, -10, 0.8), (-18, -14, -14, 1.0), (-10, -10, -8, 0.7), (-4, -4, -2, 0.4), (2, 0, 2, 0.2), (0, 0, 0, 0.0)]
        lean, dx, hd, fx = seq[f]
        pose.update({"lean": lean, "dx": dx, "head_dx": hd, "head_dy": 4, "fx": fx, "fx_kind": "",
                     "af1": 38, "af2": 20, "ab1": -40, "ab2": 16, "lf1": 16, "lf2": -18, "lb1": -22, "lb2": -12,
                     "crouch": 0.45, "wa": 40, "sway": -18})
    elif row == "block":
        pose.update({"crouch": 0.7, "lean": 5, "lf1": 30, "lf2": -30, "lb1": -32, "lb2": -18,
                     "af1": 48, "af2": 54, "ab1": 52, "ab2": 60, "wa": 60, "off_deg": 0.0,
                     "fx": 0.5 + 0.2 * sn, "fx_kind": "cast", "dy": 2.0 * sn})
        pose["orb_pos"] = (330, 222)
    elif row == "dodge":
        seq = [(0.2, 10, 1.0), (0.5, 22, 1.0), (0.9, 32, 0.92), (1.0, 30, 0.9), (0.6, 18, 0.95), (0.1, 4, 1.0)]
        cr, dx, al = seq[f]
        pose.update({"lean": 16 + 14 * cr, "dx": dx, "crouch": 0.6 + 0.4 * cr, "alpha": al,
                     "lf1": 44, "lf2": -52, "lb1": -40, "lb2": -36, "af1": 16, "af2": 44,
                     "ab1": -46, "ab2": 26, "sway": -40, "wa": 130, "fx": 0.3, "dy": 8 * cr})
    elif row == "jump":
        seq = [(0, 0.0, 0.2), (-22, 0.3, 0.4), (-46, 0.7, 0.6), (-54, 1.0, 0.8), (-40, 0.7, 0.6), (-16, 0.3, 0.3)]
        jy, fx, cr = seq[f]
        pose.update({"dy": jy, "crouch": 0.2 + 0.4 * cr, "lf1": 34, "lf2": -48, "lb1": -28, "lb2": -38,
                     "af1": 40 + 20 * cr, "af2": 34, "ab1": -50, "ab2": 30, "fx": fx, "fx_kind": "cast" if caster else "",
                     "sway": 26 * math.sin(f * 1.6), "wa": 30})
        pose["orb_pos"] = (296, 150)
    elif row == "death":
        seq = [(1.0, 0.0, 0.1), (1.0, 20.0, 0.35), (0.95, 50.0, 0.6), (0.9, 76.0, 0.75), (0.7, 86.0, 0.85), (0.35, 88.0, 0.95)]
        al, fall, cr = seq[f]
        pose.update({"alpha": al, "fall_rot": fall, "crouch": 0.3 + 0.6 * cr, "lean": -8 - 10 * cr,
                     "af1": 24, "af2": 20, "ab1": -26, "ab2": 18, "lf1": 12, "lf2": -20, "lb1": -10, "lb2": -16,
                     "wa": 80, "head_dy": 6, "sway": 0})
    elif row == "victory":
        fx = [0.4, 0.8, 1.0, 1.0, 0.7, 0.3][f]
        bob = [-2, -10, -16, -10, -4, 0][f]
        pose.update({"dy": bob, "fx": fx, "fx_kind": "cast", "wa": 0 if (melee or caster or style == "noble") else 90,
                     "af1": 96 if (melee or caster or style == "noble") else 60, "af2": 22, "ab1": -84, "ab2": 24,
                     "lean": -3, "sway": 12 * sn, "crouch": 0.05, "lf1": 8, "lf2": -10, "lb1": -10, "lb2": -10})
        pose["orb_pos"] = (262, 86 - 10 * fx)
    elif row == "special":
        fx = [0.3, 0.6, 0.9, 1.0, 0.7, 0.3][f]
        if caster or style == "support":
            pose.update({"af1": 50 + 24 * sn, "af2": 50, "ab1": -44 - 18 * cs, "ab2": 40, "wa": 24 * sn,
                         "fx": fx, "fx_kind": "cast", "dy": -8 - 6 * fx, "sway": 22 * sn, "crouch": 0.0,
                         "lf1": 8, "lf2": -12, "lb1": -12, "lb2": -12})
            pose["orb_pos"] = (300 + 18 * sn, 150 + 12 * cs)
        else:
            pose.update({"af1": 40 + 34 * sn, "af2": 30, "ab1": -40 + 24 * sn, "ab2": 30, "wa": f * 60,
                         "fx": fx, "fx_kind": "slash" if melee else "bolt", "dy": -6 * abs(sn), "sway": 24 * sn,
                         "lf1": 24 * sn + 8, "lf2": -18, "lb1": -24 * sn - 4, "lb2": -16, "crouch": 0.3,
                         "dx": 6 * sn, "lean": 6 * sn})
    _apply_pose_variant(pose, style, seed, caster)
    if caster and row in ("ultimate", "victory", "skill_1", "skill_2", "skill_3", "special"):
        # limitar o braco para o cajado/orbe nao sair pelo topo da moldura
        pose["af1"] = min(pose["af1"], 72.0)
        pose["af2"] = min(pose["af2"], 32.0)
    if melee:
        # golpes/armas projectadas para a direita: recuar o corpo e curvar menos
        # para a arma e o rasto de FX ficarem dentro da moldura
        if row in ("attack", "attack_combo", "skill_1", "skill_2", "skill_3", "special") and pose.get("fx", 0.0) >= 0.4:
            k = pose["fx"]
            pose["dx"] -= 70.0 * k
            pose["lean"] *= 0.4
        elif row == "hit" and main in ("spear", "staff", "greataxe", "greatsword", "scythe", "whip"):
            pose["dx"] -= 10.0
    if caster and row == "victory":
        pose["dy"] *= 0.5
    return pose


def render_hero_frame(char, spec, face, pal, row, f, seed=0, out_size=96, mini=False, scale=1.0, frame_pad=96.0):
    art = Art(scale, base=512.0 + 2 * frame_pad, offset=frame_pad)
    pose = hero_pose(row, f, spec[9], seed, spec[2])
    pose["char_seed"] = seed
    # clone pal com outfit
    draw_hero(art, spec, face, pal, pose, seed)
    rot_deg = pose.get("fall_rot", 0.0)
    if rot_deg:
        art.fall(rot_deg)
    art.outlined((20, 15, 28, 255), 2 if not mini else 3)
    alpha = pose.get("alpha", 1.0)
    img = finish(art.img, out_size, alpha)
    if row == "hit" and f >= 1:
        k = 0.34 if f < 4 else 0.16
        r, g, b, al = img.split()
        tint = Image.merge("RGBA", (r.point(lambda v: min(255, int(v * (1 - k) + 255 * k))),
                                    g.point(lambda v: int(v * (1 - k * 0.75))),
                                    b.point(lambda v: int(v * (1 - k * 0.75))), al))
        img = tint
    return img


def render_miniature(char, spec, face, pal, seed=0, size=1024):
    """Miniatura individual em alta resolucao (pose heroica caracteristica da classe)."""
    art = Art(3.0)
    style = spec[9]
    row, f = "idle", 0
    pose = hero_pose(row, 0, style, seed, spec[2])
    # pose de miniatura: mais expressiva e com efeitos da classe
    if style == "noble":
        pose.update({"af1": 34, "af2": 58, "wa": 0, "fx": 0.55, "fx_kind": "cast", "ab1": -26, "ab2": 24,
                     "sway": 12, "crouch": 0.05, "w_def": 1.1})
    elif style == "caster" or style == "support":
        pose.update({"af1": 32, "af2": 60, "wa": 0, "fx": 0.6, "fx_kind": "cast", "ab1": -30, "ab2": 54,
                     "sway": 10, "orb_pos": (306, 142)})
    elif style == "ranged":
        pose.update({"af1": 46, "af2": 36, "wa": 84, "ab1": -6, "ab2": 60, "lf1": 20, "lf2": -16, "lb1": -18,
                     "lb2": -10, "fx": 0.25, "fx_kind": "", "sway": 10})
    elif style == "agile":
        pose.update({"af1": 20, "af2": 52, "wa": 145, "ab1": -20, "ab2": 58, "off_deg": 195, "lf1": 22,
                     "lf2": -26, "lb1": -22, "lb2": -20, "crouch": 0.45, "fx": 0.3, "fx_kind": ""})
        if spec[2] not in ("bow", "gun", "lute", "flask", "puppet"):
            pose["fx_kind"] = "slash"
    else:
        pose.update({"af1": 30, "af2": 36, "wa": 16 if spec[2] not in ("staff", "book") else 0, "ab1": -26, "ab2": 34,
                     "lf1": 20, "lf2": -16, "lb1": -20, "lb2": -12, "crouch": 0.25, "fx": 0.45 if style == "melee" else 0.0,
                     "fx_kind": "slash" if style == "melee" and spec[2] not in ("book", "lute", "flask") else "",
                     "sway": 12})
    draw_hero(art, spec, face, pal, pose, seed)
    # brilho/particulas de energia da classe ao redor
    el = spec[5]
    c1, c2 = [hx(c) for c in ELEMENT_COLORS.get(el, ELEMENT_COLORS["steel"])[:2]]
    rnd = random.Random(seed * 977 + 13)
    for i in range(14):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(150, 235)
        x, y = 256 + math.cos(ang) * rr, 270 + math.sin(ang) * rr
        if y < 262 and abs(x - 256) < 92:
            continue  # nao cobre o rosto
        sz = rnd.uniform(4, 10)
        art.polygon_rot(x, y, [(0, -sz * 1.6), (sz, 0), (0, sz * 1.6), (-sz, 0)],
                        with_a(c1 if i % 2 == 0 else c2, int(rnd.uniform(130, 220))), rnd.uniform(0, 90))
    art.outlined((20, 15, 28, 255), 4)
    # composicao final: 1024x1024, fundo transparente, caixa fixa (margem 64),
    # escala normalizada e cobertura de tinta ~30%
    base = art.img.resize((1024, 1024), Image.LANCZOS)
    out = normalize_miniature(base, size=1024)
    if size != 1024:
        out = out.resize((size, size), Image.LANCZOS)
    return out
