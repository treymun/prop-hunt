"""Drawing kit for the maps' own signs, posters, murals and floor pictures (1.25.0). Everything is SVG drawn here,
in centimetres, and turned into one picture sheet per map by bake_flavor.py. The files m0.py to m5.py hold each map's
pieces. Text is measured with the real font files, so it never runs out of its box."""
import html
import math
import os
import random

from PIL import ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WIN = "C:/Windows/Fonts/"
FONTS = {  # name: file (the first two ship with the game; the others only leave their shapes in the pictures)
    "bc": os.path.join(ROOT, "assets/fonts/BarlowCondensed-SemiBold.ttf"), "pen": os.path.join(ROOT, "assets/fonts/PermanentMarker-Regular.ttf"),
    "imp": WIN + "impact.ttf", "geo": WIN + "georgia.ttf", "geob": WIN + "georgiab.ttf", "geoi": WIN + "georgiai.ttf",
    "rock": WIN + "ROCKEB.TTF", "sten": WIN + "STENCIL.TTF", "brush": WIN + "BRUSHSCI.TTF", "hand": WIN + "segoeprb.ttf",
    "mono": WIN + "courbd.ttf", "show": WIN + "SHOWG.TTF", "cg": WIN + "GOTHICB.TTF", "forte": WIN + "FORTE.TTF",
    "bauh": WIN + "BAUHS93.TTF", "bahn": WIN + "bahnschrift.ttf", "black": WIN + "ariblk.ttf", "play": WIN + "PLAYBILL.TTF",
    "kid": WIN + "comicbd.ttf", "ink": WIN + "Inkfree.ttf",
}
_meas = {}


def width(s, size, font):
    if font not in _meas:
        _meas[font] = ImageFont.truetype(FONTS[font], 200)
    return _meas[font].getlength(s) * size / 200.0


class Item:
    def __init__(self, name, w, h, body, **o):
        """w, h in metres. Options: kind (wall, paint, floor, cloth), y (middle, metres), frame, px (per metre), glow, alpha."""
        self.name, self.w, self.h, self.body = name, w, h, body
        self.kind = o.get("kind", "wall")
        self.y = o.get("y", 0.0)
        self.frame = o.get("frame", "")
        self.glow = o.get("glow", 0.0)
        self.alpha = o.get("alpha", self.kind in ("paint", "floor", "cloth"))
        big = max(w, h)
        self.px = o.get("px", 560 if big <= 1.0 else 440 if big <= 1.6 else 300 if big <= 2.6 else 220)


SHEET = []  # the pieces of the map being drawn


def item(name, w, h, body, **o):
    SHEET.append(Item(name, w, h, body, **o))


# ------------------------------------------------------------------ text and simple shapes (units: cm)

def T(x, y, s, size, c="#222", f="bc", a="middle", fit=None, ls=0.0, rot=0, o=1.0, stroke=None, sw=0.0):
    """Text with its middle line at y; `fit` = widest it may get."""
    w = width(s, size, f) + ls * len(s)
    if fit and w > fit:
        size *= fit / w
        ls *= fit / w
    r = ' transform="rotate(%s %s %s)"' % (rot, x, y) if rot else ""
    st = ' stroke="%s" stroke-width="%s" paint-order="stroke" stroke-linejoin="round"' % (stroke, sw) if stroke else ""
    return '<text x="%.3f" y="%.3f" font-family="%s" font-size="%.3f" fill="%s" text-anchor="%s" letter-spacing="%.3f" opacity="%s"%s%s>%s</text>' % (
        x, y + size * 0.345, f, size, c, a, ls, o, st, r, html.escape(s, quote=False))


def lines(x, y, rows, size, lh, c="#222", f="bc", a="middle", fit=None, **k):
    return "".join(T(x, y + i * lh, r, size, c, f, a, fit, **k) for i, r in enumerate(rows))


def wrap(x, y, w, text, size, lh, c="#222", f="bc", a="middle", **k):
    """Words broken over as many lines as they need, starting at y."""
    rows, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if cur and width(t, size, f) > w:
            rows.append(cur)
            cur = word
        else:
            cur = t
    rows.append(cur)
    return lines(x, y, rows, size, lh, c, f, a, None, **k)


def R(x, y, w, h, c, r=0, s=None, sw=0, o=1, rot=0):
    st = ' stroke="%s" stroke-width="%s"' % (s, sw) if s else ""
    t = ' transform="rotate(%s %.3f %.3f)"' % (rot, x + w / 2, y + h / 2) if rot else ""
    return '<rect x="%.3f" y="%.3f" width="%.3f" height="%.3f" rx="%s" fill="%s" opacity="%s"%s%s/>' % (x, y, w, h, r, c, o, st, t)


def C(x, y, r, c, s=None, sw=0, o=1, ry=None):
    st = ' stroke="%s" stroke-width="%s"' % (s, sw) if s else ""
    return '<ellipse cx="%.3f" cy="%.3f" rx="%.3f" ry="%.3f" fill="%s" opacity="%s"%s/>' % (x, y, r, ry if ry is not None else r, c, o, st)


def P(d, c="none", s=None, sw=0, o=1, cap="round", dash=None):
    st = ' stroke="%s" stroke-width="%s" stroke-linecap="%s" stroke-linejoin="round"' % (s, sw, cap) if s else ""
    if dash:
        st += ' stroke-dasharray="%s"' % dash
    return '<path d="%s" fill="%s" opacity="%s"%s/>' % (d, c, o, st)


def L(x0, y0, x1, y1, c, w, o=1, dash=None, cap="round"):
    return P("M%.3f %.3fL%.3f %.3f" % (x0, y0, x1, y1), "none", c, w, o, cap, dash)


def poly(pts, c, s=None, sw=0, o=1):
    return P("M" + "L".join("%.3f %.3f" % p for p in pts) + "Z", c, s, sw, o)


def G(body, x=0, y=0, k=1, rot=0, o=1, f=None, flip=False):
    return '<g transform="translate(%.3f %.3f) rotate(%s) scale(%s %s)" opacity="%s"%s>%s</g>' % (
        x, y, rot, -k if flip else k, k, o, ' filter="url(#%s)"' % f if f else "", body)


def star(x, y, r, c, n=5, inner=0.42, rot=-90, s=None, sw=0):
    return poly([(x + (r if i % 2 == 0 else r * inner) * math.cos(math.radians(rot + i * 180 / n)),
                  y + (r if i % 2 == 0 else r * inner) * math.sin(math.radians(rot + i * 180 / n))) for i in range(n * 2)], c, s, sw)


def grad(name, a, b, vert=True, mid=None):
    m = '<stop offset="0.5" stop-color="%s"/>' % mid if mid else ""
    return '<linearGradient id="%s" x1="0" y1="0" x2="%d" y2="%d"><stop offset="0" stop-color="%s"/>%s<stop offset="1" stop-color="%s"/></linearGradient>' % (
        name, 0 if vert else 1, 1 if vert else 0, a, m, b)


def rays(x, y, r, n, c, o=1, rot=0):
    out = ""
    for i in range(n):
        a0, a1 = math.radians(rot + i * 360 / n), math.radians(rot + (i + 0.5) * 360 / n)
        out += poly([(x, y), (x + r * math.cos(a0), y + r * math.sin(a0)), (x + r * math.cos(a1), y + r * math.sin(a1))], c, o=o)
    return out


def hazard(x, y, w, h, a="#f5b921", b="#1d1d1f", step=None):
    step = step or h
    out = R(x, y, w, h, a)
    i = -h
    while i < w + h:
        x0, x1 = x + i, x + i + step * 0.9
        pts = [(x0, y + h), (x0 + h, y), (x1 + h, y), (x1, y + h)]
        out += poly([(min(max(px, x), x + w), py) for px, py in pts], b)
        i += step * 1.9
    return out


def tape(x, y, w, h, rot=0, c="#efe3b4"):
    return R(x - w / 2, y - h / 2, w, h, c, o=0.82, rot=rot)


def pin(x, y, c="#d8372c", r=0.9):
    return C(x + r * 0.35, y + r * 0.5, r, "#000", o=0.25) + C(x, y, r, c) + C(x - r * 0.3, y - r * 0.3, r * 0.35, "#fff", o=0.7)


def shade(c, k):
    """A colour made darker (k < 1) or lighter (k > 1)."""
    v = [int(c[i:i + 2], 16) for i in (1, 3, 5)] if len(c) == 7 else [int(ch * 2, 16) for ch in c[1:4]]
    v = [int(a * k) if k <= 1 else int(a + (255 - a) * (k - 1)) for a in v]
    return "#%02x%02x%02x" % tuple(max(0, min(255, a)) for a in v)


# ------------------------------------------------------------------ the cast. x = middle, y = where it stands, h = height

def eyes(x, y, r, gap=2.3, look=0.25, lid=0.0, c="#fff"):
    out = ""
    for s in (-1, 1):
        ex = x + s * gap * r / 2
        out += C(ex, y, r, c, "#1b1b1b", r * 0.16) + C(ex + look * r, y + r * 0.1, r * 0.46, "#1b1b1b") + C(ex + look * r - r * 0.14, y - r * 0.08, r * 0.15, "#fff")
        if lid:
            out += P("M%.3f %.3fA%.3f %.3f 0 0 1 %.3f %.3fZ" % (ex - r, y, r, r, ex + r, y), shade("#b9854e", 0.9), "#1b1b1b", r * 0.16)
    return out


def chair(x, y, h, c="#b5703a", face=False, flip=False):
    k = h / 100.0
    d, li = shade(c, 0.68), shade(c, 1.25)
    b = R(-19, -97, 6, 97, d) + R(20, -50, 6, 50, d)  # far legs
    b += poly([(-26, -50), (22, -50), (30, -42), (-18, -42)], li) + poly([(-18, -42), (30, -42), (30, -35), (-18, -35)], c) + poly([(-26, -50), (-18, -42), (-18, -35), (-26, -43)], d)
    b += R(-26, -100, 6, 100, c, 1.5) + R(-18, -40, 6, 40, c, 1) + R(24, -40, 6, 40, c, 1)
    b += poly([(-24, -98), (-15, -94), (-15, -82), (-24, -86)], li) + poly([(-24, -78), (-15, -74), (-15, -64), (-24, -68)], li)
    if face:
        b += eyes(4, -62, 6)
    return G(b, x, y, k, flip=flip)


def stool(x, y, h, c="#c23b2e"):
    k = h / 60.0
    return G(L(-12, -50, -18, 0, "#8b8f94", 3.4) + L(12, -50, 18, 0, "#8b8f94", 3.4) + L(0, -50, 0, -1, "#767a80", 3.4) + P("M-15.5 -20L15.5 -20", "none", "#a5a9ae", 2.6) +
             C(0, -52, 19, shade(c, 0.7), ry=5.5) + C(0, -56, 19, c, ry=5.5) + C(-4, -57, 11, shade(c, 1.25), ry=2.6, o=0.7), x, y, k)


def crate(x, y, h, c="#c98b4b", face=False, mark=None):
    k = h / 60.0
    d, li = shade(c, 0.72), shade(c, 1.2)
    b = R(-32, -60, 64, 60, d, 2) + "".join(R(-28, -56 + i * 13.3, 56, 11.8, c if i % 2 else shade(c, 1.08), 0.6) for i in range(4))
    b += P("M-27 -55L27 -5", "none", d, 9) + P("M-27 -55L27 -5", "none", li, 6)
    b += R(-32, -60, 7, 60, li, 1) + R(25, -60, 7, 60, li, 1) + R(-32, -60, 64, 7, li, 1) + R(-32, -7, 64, 7, li, 1)
    b += "".join(C(px, py, 1.1, d) for px in (-28.5, 28.5) for py in (-56.5, -3.5))
    if face:
        b += R(-17, -42, 34, 14, "#241a12", 4) + eyes(0, -35, 5.4, 2.5)
    if mark:
        b += T(0, -20, mark, 11, d, "sten")
    return G(b, x, y, k)


def box(x, y, h, c="#c99a62", face=False):
    k = h / 50.0
    d, li = shade(c, 0.75), shade(c, 1.2)
    b = poly([(-34, -40), (26, -40), (26, 0), (-34, 0)], c) + poly([(26, -40), (38, -50), (38, -10), (26, 0)], d) + poly([(-34, -40), (-22, -50), (38, -50), (26, -40)], li)
    b += poly([(-8, -40), (4, -50), (12, -50), (0, -40)], "#e9d3a0") + R(-8, -40, 8, 12, "#e9d3a0")
    if face:
        b += R(-22, -24, 32, 11, "#2a1d10", 3) + eyes(-6, -18.5, 4.6, 2.5)
    return G(b, x, y, k)


def lamp(x, y, h, c="#e8c86a", on=True):
    k = h / 100.0
    b = (poly([(-20, -74), (20, -74), (46, -10), (-46, -10)], "#ffe9a0", o=0.28) if on else "")
    b += C(0, -2, 16, "#4d4a46", ry=4) + R(-2.2, -72, 4.4, 70, "#5b5753") + poly([(-13, -100), (13, -100), (24, -70), (-24, -70)], c) + poly([(-13, -100), (-4, -100), (-10, -70), (-24, -70)], shade(c, 1.35), o=0.7)
    return G(b, x, y, k)


def plant(x, y, h, c="#4f9a52", pot="#c5653a"):
    k = h / 100.0
    b = ""
    for i, (a, ln) in enumerate([(-64, 52), (-40, 62), (-16, 70), (12, 70), (36, 62), (62, 52), (-80, 38), (80, 38)]):
        ca, sa = math.sin(math.radians(a)), -math.cos(math.radians(a))
        px, py = ca * ln, sa * ln - 34
        nx, ny = -sa * 8, ca * 8
        b += P("M0 -32Q%.2f %.2f %.2f %.2fQ%.2f %.2f 0 -32Z" % (ca * ln * 0.5 + nx, sa * ln * 0.5 - 34 + ny, px, py, ca * ln * 0.5 - nx, sa * ln * 0.5 - 34 - ny), shade(c, 0.78 + 0.12 * (i % 4)))
    b += poly([(-19, -34), (19, -34), (14, 0), (-14, 0)], pot) + R(-21, -38, 42, 8, shade(pot, 1.18), 1.5) + poly([(8, -30), (17, -30), (13, 0), (6, 0)], shade(pot, 0.78))
    return G(b, x, y, k)


def sofa(x, y, h, c="#b8412f", face=False):
    k = h / 60.0
    d, li = shade(c, 0.7), shade(c, 1.18)
    b = R(-52, -58, 104, 34, c, 8) + R(-48, -54, 46, 26, li, 6) + R(2, -54, 46, 26, li, 6) + R(-50, -32, 100, 20, shade(c, 1.08), 5) + R(-50, -16, 100, 10, d, 2)
    b += R(-60, -42, 15, 37, shade(c, 0.9), 6) + R(45, -42, 15, 37, shade(c, 0.9), 6) + R(-54, -6, 6, 6, "#3a281c") + R(48, -6, 6, 6, "#3a281c")
    if face:
        b += eyes(0, -44, 6.2)
    return G(b, x, y, k)


def mug(x, y, h, c="#f2efe6", mark=None, mc="#b5352b"):
    k = h / 30.0
    b = P("M12 -24C24 -24 24 -6 11 -7", "none", shade(c, 0.85), 4) + poly([(-13, -29), (13, -29), (11, 0), (-11, 0)], c) + C(0, -29, 13, shade(c, 0.8), ry=3) + C(0, -28.6, 11, "#5a3520", ry=2.2) + poly([(6, -27), (12, -27), (10.5, 0), (5, 0)], shade(c, 0.88))
    if mark:
        b += T(-1.5, -13, mark, 9, mc, "pen", fit=18)
    return G(b, x, y, k)


def cat(x, y, h, c="#3c3a3d"):
    k = h / 60.0
    b = P("M14 -4C34 -6 34 -28 24 -34", "none", c, 5.5) + P("M-16 0C-20 -26 -12 -36 0 -36C12 -36 20 -24 16 0Z", c) + C(0, -44, 13, c, ry=11.5)
    b += poly([(-12, -49), (-11, -62), (-3, -54)], c) + poly([(12, -49), (11, -62), (3, -54)], c) + C(-5, -45, 2.6, "#e9d36a") + C(5, -45, 2.6, "#e9d36a") + C(-5, -45, 0.9, "#111", ry=2.2) + C(5, -45, 0.9, "#111", ry=2.2)
    b += poly([(-1.4, -41), (1.4, -41), (0, -39)], "#d98f8a") + L(-4, -39, -15, -41, "#ddd", 0.5) + L(4, -39, 15, -41, "#ddd", 0.5) + L(-4, -38, -15, -36, "#ddd", 0.5) + L(4, -38, 15, -36, "#ddd", 0.5)
    return G(b, x, y, k)


def duck(x, y, h, c="#f6c92f", flip=False):
    k = h / 50.0
    b = P("M-30 -18C-36 -30 -22 -24 -12 -25C0 -26 4 -22 12 -24C26 -22 26 0 4 0L-12 0C-24 0 -28 -8 -30 -18Z", c) + C(14, -35, 13, c) + P("M25 -38C34 -38 38 -33 35 -31C31 -29 26 -30 24 -32Z", "#ee7d22") + C(18, -39, 2.5, "#1b1b1b") + C(18.8, -39.8, 0.8, "#fff")
    b += P("M-18 -14C-10 -6 4 -6 10 -14C4 -18 -10 -20 -18 -14Z", shade(c, 0.86))
    return G(b, x, y, k, flip=flip)


def teddy(x, y, h, c="#a8683a"):
    k = h / 70.0
    d, li = shade(c, 0.8), "#dfb583"
    b = C(-18, -8, 11, d, ry=9) + C(18, -8, 11, d, ry=9) + C(0, -20, 19, c, ry=20) + C(0, -18, 11, li, ry=12) + C(-19, -28, 7, d, ry=11) + C(19, -28, 7, d, ry=11)
    b += C(-13, -62, 7, d) + C(13, -62, 7, d) + C(-13, -62, 3.6, li) + C(13, -62, 3.6, li) + C(0, -50, 17, c, ry=15) + C(0, -45, 7.5, li, ry=6) + C(-6, -53, 1.9, "#111") + C(6, -53, 1.9, "#111") + C(0, -48, 2.4, "#2a1a12", ry=1.7) + P("M-4 -43Q0 -40 4 -43", "none", "#2a1a12", 0.9)
    return G(b, x, y, k)


def gnome(x, y, h, c="#c8322a"):
    k = h / 100.0
    b = R(-11, -10, 9, 10, "#4a3424", 3) + R(2, -10, 9, 10, "#4a3424", 3) + P("M-20 -8C-22 -34 -14 -44 0 -44C14 -44 22 -34 20 -8Z", "#3b64a6") + R(-20, -20, 40, 5, "#2b1d14") + R(-4, -21, 8, 7, "#e0b441", 1)
    b += C(0, -52, 13, "#eab98f") + P("M-14 -52C-16 -30 -6 -22 0 -20C6 -22 16 -30 14 -52C8 -46 -8 -46 -14 -52Z", "#f4f1ea") + C(0, -51, 3.6, "#dd9a78") + C(-5, -56, 1.5, "#222") + C(5, -56, 1.5, "#222")
    b += P("M-17 -59C-10 -66 -4 -88 4 -100C8 -86 12 -68 17 -59C8 -64 -8 -64 -17 -59Z", c) + P("M-17 -59C-8 -64 8 -64 17 -59L16 -55C8 -60 -8 -60 -16 -55Z", shade(c, 0.75))
    return G(b, x, y, k)


def hunter(x, y, h, c="#20242c", beam=True, flip=False):
    """A seeker with a torch, as a silhouette."""
    k = h / 100.0
    b = poly([(24, -64), (110, -96), (110, -38)], "#ffe79a", o=0.35) if beam else ""
    b += C(0, -90, 9, c) + P("M-10 -96C-8 -104 8 -104 10 -96L18 -94L-10 -93Z", c) + P("M-13 -78C-8 -82 8 -82 13 -78L11 -42L-11 -42Z", c) + P("M-9 -44L-15 -2L-6 0L0 -34L8 -2L18 -3L10 -44Z", c)
    b += P("M9 -76L22 -64L20 -58L6 -66Z", c) + R(18, -67, 10, 6, c, 1) + P("M-12 -76L-19 -56L-12 -52L-8 -66Z", c)
    return G(b, x, y, k, flip=flip)


def chameleon(x, y, h, c="#5cae4a", c2="#f2c230", flip=False):
    """The school's mascot: looks right, tail curled."""
    k = h / 100.0
    d = shade(c, 0.72)
    b = P("M-46 -34C-78 -34 -92 -14 -80 2C-72 12 -56 8 -58 -4C-60 -12 -70 -10 -69 -4", "none", c, 11)
    b += P("M-48 -30C-44 -66 -8 -82 22 -70C32 -84 50 -88 58 -76L70 -58C84 -52 86 -38 74 -34C58 -30 46 -30 34 -24C10 -14 -30 -14 -48 -30Z", c)
    b += P("M-40 -50C-28 -72 2 -80 22 -70", "none", c2, 4) + "".join(poly([(-38 + i * 8.5, -53 - 18 * math.sin(i * 0.36)), (-34 + i * 8.5, -64 - 18 * math.sin(i * 0.39)), (-28 + i * 8.5, -55 - 18 * math.sin(i * 0.42))], d) for i in range(7))
    b += "".join(P("M%d -62C%d -50 %d -36 %d -22" % (v, v + 5, v + 4, v - 2), "none", c2, 4.2, 0.85) for v in (-26, -9, 8))
    b += P("M-28 -24L-34 -6L-44 0M-30 -8L-22 0", "none", d, 7) + P("M22 -28L30 -8L20 0M30 -9L42 0", "none", d, 7)
    b += C(52, -62, 12.5, shade(c, 1.22)) + C(52, -62, 8.5, c2) + C(55, -62, 4.8, "#151515") + C(56.5, -64, 1.5, "#fff") + P("M50 -40C60 -38 70 -40 78 -45", "none", shade(c, 0.5), 2)
    return G(b, x, y, k, flip=flip)


def toilet_roll(x, y, h):
    k = h / 30.0
    return G(R(-13, -28, 26, 26, "#f3f1ec") + C(0, -2, 13, "#f3f1ec", ry=4) + C(0, -28, 13, "#e2dfd8", ry=4) + C(0, -28, 5, "#b98d5f", ry=1.6) + P("M13 -28L13 -4L20 -2L20 -24Z", "#e9e6df"), x, y, k)


def person(x, y, h, skin="#e7b48d", hair="#5a3a22", top="#3f7fb0", legs="#2f3b52", style=0, smile=True):
    """A friendly cut-out figure for photos and posters. style: 0 short, 1 long, 2 bun, 3 bald on top."""
    k = h / 100.0
    b = R(-9, -42, 8, 42, legs, 3) + R(1, -42, 8, 42, legs, 3) + P("M-15 -40C-17 -70 -10 -74 0 -74C10 -74 17 -70 15 -40Z", top) + P("M-13 -70L-21 -44M13 -70L21 -44", "none", shade(top, 0.85), 7)
    b += (P("M-14 -66C-20 -106 20 -106 14 -66Z", hair) if style == 1 else "") + C(-21, -42, 3.6, skin) + C(21, -42, 3.6, skin) + R(-4, -80, 8, 9, shade(skin, 0.88)) + C(0, -87, 11.5, skin, ry=12.5)
    if style == 2:
        b += C(0, -102, 6, hair)
    if style == 3:
        b += P("M-12 -88C-13 -94 -11 -97 -9 -98M12 -88C13 -94 11 -97 9 -98", "none", hair, 3.4)
    else:
        b += P("M-12.5 -86C-15 -104 15 -104 12.5 -86C8 -95 -6 -96 -12.5 -86Z", hair)
    b += C(-4, -87, 1.3, "#222") + C(4, -87, 1.3, "#222") + (P("M-4 -82Q0 -78.5 4 -82", "none", "#7c3b2c", 1.1) if smile else L(-3, -81, 3, -81, "#7c3b2c", 1))
    return G(b, x, y, k)


def speech(x, y, w, h, c="#fff", tail=0.0, s="#222", sw=0.5):
    """A speech bubble with its middle at x, y; tail = which way it leans (-1 to 1)."""
    return P("M%.2f %.2fh%.2fa3 3 0 0 1 3 3v%.2fa3 3 0 0 1 -3 3h%.2fl%.2f 6l%.2f -6h%.2fa3 3 0 0 1 -3 -3v%.2fa3 3 0 0 1 3 -3Z" % (
        x - w / 2 + 3, y - h / 2, w - 6, h - 6, -(w / 2 - 5), -2 + tail * 5, -2 - tail * 5, -(w / 2 - 5), -(h - 6)), c, s, sw)


# ------------------------------------------------------------------ whole pieces that share a look

def paper(w, h, c="#f6f1e4", edge=True):
    return R(0, 0, w, h, c) + (R(0.35, 0.35, w - 0.7, h - 0.7, "none", s=shade(c, 0.86), sw=0.25) if edge else "")


def inset(x, y, w, h, vw, vh, art, extra=""):
    """`art` drawn on vw x vh, fitted into a box."""
    return '<svg x="%.3f" y="%.3f" width="%.3f" height="%.3f" viewBox="0 0 %s %s" preserveAspectRatio="xMidYMid slice" %s>%s</svg>' % (x, y, w, h, vw, vh, extra, art)


def motiv(name, title, sub, art, sky=("#22384f", "#d8a15c"), w=0.62, h=0.78):
    """A framed black "motivational" poster; `art` is drawn on 50 x 48."""
    W, H = w * 100, h * 100
    b = "<defs>" + grad("g_" + name, sky[0], sky[1]) + "</defs>" + R(0, 0, W, H, "#0c0c0e") + R(6, 6, W - 12, H * 0.62, "url(#g_%s)" % name)
    b += inset(6, 6, W - 12, H * 0.62, 50, 48, art)
    b += R(6, 6, W - 12, H * 0.62, "none", s="#e9e4d6", sw=0.35) + T(W / 2, H * 0.785, title, 7.4, "#f1ead8", "geo", fit=W - 12, ls=1.2)
    b += wrap(W / 2, H * 0.872, W - 10, sub, 2.75, 3.3, "#c9c2b0", "geo")
    item(name, w, h, b, frame="black")


def safety(name, head, text, art, c="#f5b921", ink="#1b1b1d", w=0.5, h=0.7, headc=None):
    """A safety notice: a coloured head, a picture (44 x 34), plain words."""
    W, H = w * 100, h * 100
    b = R(0, 0, W, H, "#f7f5ee") + R(0, 0, W, H * 0.2, c) + T(W / 2, H * 0.105, head, H * 0.135, headc or ink, "imp", fit=W - 6, ls=0.3)
    b += inset(3, H * 0.225, W - 6, H * 0.47, 44, 34, art, 'overflow="visible"')
    b += wrap(W / 2, H * 0.775, W - 7, text, 4.1, 4.6, ink, "bc") + R(0.5, 0.5, W - 1, H - 1, "none", 0, ink, 0.9)
    item(name, w, h, b, frame="sheet")


def portrait(name, art, plate, w=0.7, h=0.9, bg=("#6b4629", "#1d120b"), frame="gold"):
    """An oil painting with a brass name plate. `art` is drawn 100 wide."""
    W, H = w * 100, h * 100
    b = '<defs><radialGradient id="p_%s" cx="0.45" cy="0.35" r="0.8"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient></defs>' % (name, bg[0], bg[1])
    b += R(0, 0, W, H, "url(#p_%s)" % name) + '<g filter="url(#oil)">' + inset(0, 0, W, H, 100, round(100.0 * h / w, 2), art) + "</g>"
    b += R(0, 0, W, H, "url(#vig)") + R(W * 0.18, H - 8.2, W * 0.64, 5.4, "#c9a24a", 0.6, "#7d5f20", 0.3) + T(W / 2, H - 5.5, plate, 3.3, "#3a2a0c", "geob", fit=W * 0.6)
    item(name, w, h, b, frame=frame)


def suit(x, y, c="#26303f", tie="#9c2f2a", shirt="#ece8de"):
    """Shoulders, shirt and tie for a portrait 100 wide; y = the top of the collar."""
    b = P("M%.1f 160C%.1f %.1f %.1f %.1f %.1f %.1fL%.1f %.1fC%.1f %.1f %.1f %.1f %.1f 160Z" % (x - 46, x - 46, y + 26, x - 34, y + 12, x - 13, y + 5, x + 13, y + 5, x + 34, y + 12, x + 46, y + 26, x + 46), c)
    b += poly([(x - 13, y + 5), (x, y + 40), (x + 13, y + 5), (x + 6, y - 2), (x - 6, y - 2)], shirt) + poly([(x - 4, y + 8), (x + 4, y + 8), (x + 6, y + 36), (x, y + 44), (x - 6, y + 36)], tie) + poly([(x - 4, y + 3), (x + 4, y + 3), (x + 3, y + 9), (x - 3, y + 9)], shade(tie, 0.8))
    b += poly([(x - 13, y + 5), (x - 20, y + 18), (x - 12, y + 22), (x, y + 44)], shade(c, 1.15)) + poly([(x + 13, y + 5), (x + 20, y + 18), (x + 12, y + 22), (x, y + 44)], shade(c, 1.15))
    return b


def photo(x, y, w, h, art, rot=0, cap=None, capc="#333", bg="#b9cbd6", frame="#f8f6f0"):
    """A print with a white border, for walls of photos. `art` is drawn on 40 x 30."""
    b = R(-w / 2 + 0.4, -h / 2 + 0.6, w, h, "#000", o=0.25) + R(-w / 2, -h / 2, w, h, frame)
    foot = h * 0.2 if cap else h * 0.06
    iw, ih = w * 0.88, h - w * 0.06 - foot
    b += inset(-iw / 2, -h / 2 + w * 0.06, iw, ih, 40, 30, R(-20, -20, 80, 80, bg) + art)
    if cap:
        b += T(0, h / 2 - foot / 2, cap, foot * 0.62, capc, "hand", fit=w * 0.9)
    return G(b, x, y, 1, rot)


def cert(name, head, who, why, w=0.55, h=0.4, c="#8a6a1f", frame="wood"):
    W, H = w * 100, h * 100
    b = R(0, 0, W, H, "#f4ecd2") + R(1.6, 1.6, W - 3.2, H - 3.2, "none", 1, c, 0.5) + R(2.5, 2.5, W - 5, H - 5, "none", 0.6, c, 0.2)
    b += T(W / 2, 7.5, head, 4.2, "#3a3222", "geob", fit=W - 10, ls=0.25) + T(W / 2, 12.6, "awarded to", 2.1, "#6d6040", "geoi") + T(W / 2, 17.8, who, 5.2, "#24356b", "brush", fit=W - 12)
    b += L(9, 21.4, W - 9, 21.4, c, 0.2) + wrap(W / 2, 25, W - 12, why, 2.35, 2.9, "#5a4d30", "geo")
    b += poly([(W - 11, H - 5.5), (W - 12, H - 1.8), (W - 9.5, H - 3.5)], "#b5352b") + poly([(W - 7, H - 5.5), (W - 6, H - 1.8), (W - 8.5, H - 3.5)], "#b5352b")
    b += C(W - 9, H - 8, 3.4, "#b5352b") + C(W - 9, H - 8, 2.6, "none", "#e9c9a0", 0.25) + star(W - 9, H - 8, 1.8, "#f0d9a0")
    b += P("M6 %.1fC9 %.1f 11 %.1f 13 %.1fC15 %.1f 17 %.1f 20 %.1f" % (H - 5, H - 9, H - 2, H - 6, H - 9, H - 3, H - 6), "none", "#24356b", 0.35)
    item(name, w, h, b, frame=frame)


def crayon_house(x, y, k=1.0):
    return G(poly([(-12, 0), (-12, -14), (12, -14), (12, 0)], "#f0a05a", "#8c3b2a", 1) + poly([(-15, -14), (0, -27), (15, -14)], "#c8473a", "#7c231d", 1) + R(-3, -9, 6, 9, "#6b4a2d") + R(-10, -11, 5, 5, "#9fd4ea", s="#444", sw=0.5) + R(5, -11, 5, 5, "#9fd4ea", s="#444", sw=0.5), x, y, k)


def stains(name, w, h, c, blobs, o=0.5, seed=1, kind="floor", **k):
    """An old stain: soft blobs, darker at the rim."""
    r = random.Random(seed)
    W, H = w * 100, h * 100
    b = ""
    for i in range(blobs):
        a, d = r.uniform(0, 6.28), r.uniform(0, 0.28)
        x, y, s = W * (0.5 + d * math.cos(a)), H * (0.5 + d * math.sin(a)), min(W, H) * r.uniform(0.08, 0.2)
        b += C(x, y, s, c, o=o * 0.75) + C(x, y, s * 0.96, "none", shade(c, 0.7), s * 0.05, o * 0.5)
    for i in range(blobs * 3):
        a, d = r.uniform(0, 6.28), r.uniform(0.2, 0.44)
        b += C(W * (0.5 + d * math.cos(a)), H * (0.5 + d * math.sin(a)), min(W, H) * r.uniform(0.004, 0.02), c, o=o)
    item(name, w, h, '<g filter="url(#worn)">%s</g>' % b, kind=kind, px=k.pop("px", 260), **k)


DEFS = """<defs>
<filter id="rough" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="3" seed="4"/><feDisplacementMap in="SourceGraphic" scale="7" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="worn" x="-2%" y="-2%" width="104%" height="104%"><feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves="4" seed="9" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  -7 0 0 0 5.7" result="m"/><feDisplacementMap in="SourceGraphic" in2="n" scale="1.8" result="d"/><feComposite in="d" in2="m" operator="in"/></filter>
<filter id="veryworn" x="-2%" y="-2%" width="104%" height="104%"><feTurbulence type="fractalNoise" baseFrequency="0.028" numOctaves="5" seed="21" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  -9 0 0 0 5.9" result="m"/><feDisplacementMap in="SourceGraphic" in2="n" scale="3" result="d"/><feComposite in="d" in2="m" operator="in"/></filter>
<filter id="chalk" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency="0.22" numOctaves="3" seed="3" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  -6 0 0 0 4.0" result="m"/><feDisplacementMap in="SourceGraphic" in2="n" scale="1.6" result="d"/><feComposite in="d" in2="m" operator="in"/></filter>
<filter id="crayon" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency="0.4" numOctaves="3" seed="8" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  -5 0 0 0 3.7" result="m"/><feDisplacementMap in="SourceGraphic" in2="n" scale="0.9" result="d"/><feComposite in="d" in2="m" operator="in"/></filter>
<filter id="oil" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.05 0.09" numOctaves="2" seed="5"/><feDisplacementMap in="SourceGraphic" scale="6" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="5"/></filter>
<filter id="glow" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="6" result="b"/><feComponentTransfer in="b" result="b2"><feFuncA type="linear" slope="0.62"/></feComponentTransfer><feMerge><feMergeNode in="b2"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="spray" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.6" result="b"/><feTurbulence type="fractalNoise" baseFrequency="0.5" numOctaves="2" seed="2" result="n"/><feDisplacementMap in="b" in2="n" scale="7"/></filter>
<radialGradient id="vig" cx="0.5" cy="0.45" r="0.75"><stop offset="0.55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.5"/></radialGradient>
</defs>"""
