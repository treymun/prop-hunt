"""Paints the pictures and posters that hang on the maps' walls (1.22.0): assets/art/pictures.png (4:3, 4 x 5)
and assets/art/posters.png (5:7, 6 x 4). Run: python tools/bake_art.py . All drawn here, with the game's own fonts.
The cell numbers are used by scripts/map_art.gd."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "art")
BOLD = os.path.join(ROOT, "assets", "fonts", "BarlowCondensed-SemiBold.ttf")
HAND = os.path.join(ROOT, "assets", "fonts", "PermanentMarker-Regular.ttf")
S = 2  # drawn at twice the size, then scaled down


class Art:
    def __init__(self, w, h, bg):
        self.w, self.h = w * S, h * S
        self.im = Image.new("RGB", (self.w, self.h), bg)
        self.d = ImageDraw.Draw(self.im)

    def p(self, pts):
        return [(x * self.w, y * self.h) for x, y in pts]

    def poly(self, pts, c):
        self.d.polygon(self.p(pts), fill=c)

    def box(self, x0, y0, x1, y1, c, r=0.0):
        b = [x0 * self.w, y0 * self.h, x1 * self.w, y1 * self.h]
        self.d.rounded_rectangle(b, r * self.h, fill=c) if r else self.d.rectangle(b, fill=c)

    def dot(self, x, y, r, c, ry=None):
        rx, ry = r * self.h, (ry or r) * self.h
        self.d.ellipse([x * self.w - rx, y * self.h - ry, x * self.w + rx, y * self.h + ry], fill=c)

    def line(self, pts, c, t=0.01):
        self.d.line(self.p(pts), fill=c, width=max(1, int(t * self.h)), joint="curve")

    def arc(self, x, y, r, a0, a1, c, t):
        b = [x * self.w - r * self.h, y * self.h - r * self.h, x * self.w + r * self.h, y * self.h + r * self.h]
        self.d.arc(b, a0, a1, fill=c, width=int(t * self.h))

    def fade(self, top, bottom, y0=0.0, y1=1.0):
        a, b = int(y0 * self.h), int(y1 * self.h)
        for y in range(a, b):
            k = (y - a) / max(b - a, 1)
            self.d.line([(0, y), (self.w, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * k) for i in range(3)))

    def text(self, x, y, s, size, c, font=BOLD, fit=0.9):
        f = ImageFont.truetype(font, int(size * self.h))
        while f.getlength(s) > self.w * fit and f.size > 8:
            f = ImageFont.truetype(font, f.size - 2)
        self.d.text((x * self.w, y * self.h), s, font=f, fill=c, anchor="mm")

    def hills(self, base, amp, c, seed, waves=3):
        r = random.Random(seed)
        ph = [(r.uniform(0.6, 1.4) * (i + 1), r.uniform(0, 6.28), 1.0 / (i + 1)) for i in range(waves)]
        pts = [(x / 60, base - amp * sum(math.sin(x / 60 * 6.28 * f * 0.6 + p) * a for f, p, a in ph) * 0.5) for x in range(61)]
        self.poly(pts + [(1, 1), (0, 1)], c)

    def peaks(self, base, amp, c, snow, seed, n=5):
        r = random.Random(seed)
        for i in range(n):
            x = (i + r.uniform(0.2, 0.8)) / n
            h = amp * r.uniform(0.6, 1.0)
            w = h * r.uniform(0.75, 1.0)
            self.poly([(x - w, base), (x, base - h), (x + w, base)], c)
            if snow:
                k = 0.3
                self.poly([(x - w * k, base - h * (1 - k)), (x, base - h), (x + w * k, base - h * (1 - k)), (x + w * k * 0.4, base - h * 0.62),
                           (x, base - h * 0.72), (x - w * k * 0.5, base - h * 0.6)], snow)

    def pine(self, x, y, h, c):
        self.box(x - h * 0.03, y - h * 0.15, x + h * 0.03, y, (70, 50, 35))
        for i in range(3):
            t = y - h * (0.12 + i * 0.25)
            w = h * (0.24 - i * 0.06)
            self.poly([(x - w, t), (x, t - h * 0.42), (x + w, t)], c)

    def done(self, w, h, grain=5, seed=1):
        im = self.im.resize((w, h), Image.LANCZOS)
        n = Image.effect_noise((w, h), grain).convert("L")
        return Image.blend(im, Image.merge("RGB", [Image.blend(c, n, 0.5) for c in im.split()]), 0.12)


def pictures():
    W, H = 512, 384
    out = []

    def new(bg):
        a = Art(W, H, bg)
        out.append(a)
        return a

    a = new((0, 0, 0)); a.fade((120, 170, 215), (245, 214, 180), 0, 0.62)  # 0 mountain lake
    a.dot(0.72, 0.3, 0.07, (255, 244, 214)); a.peaks(0.62, 0.42, (92, 112, 146), (238, 242, 250), 4); a.peaks(0.62, 0.22, (70, 92, 112), None, 9, 7)
    a.fade((104, 140, 170), (52, 84, 112), 0.62, 1)
    for i in range(16): a.line([(0.1 + (i * 37 % 80) / 100, 0.66 + i * 0.02), (0.2 + (i * 37 % 80) / 100, 0.66 + i * 0.02)], (150, 182, 204), 0.005)
    for i in range(7): a.pine(0.04 + i * 0.05, 1.0 - i * 0.025, 0.36 - i * 0.02, (28, 58, 50))
    a = new((0, 0, 0)); a.fade((62, 52, 108), (250, 140, 84), 0, 0.55); a.dot(0.5, 0.52, 0.13, (255, 224, 140))  # 1 sunset and boat
    a.fade((206, 106, 88), (40, 42, 86), 0.55, 1)
    for i in range(12): a.line([(0.5 - 0.02 - i * 0.012, 0.57 + i * 0.03), (0.5 + 0.02 + i * 0.012, 0.57 + i * 0.03)], (255, 214, 150), 0.008)
    a.poly([(0.22, 0.68), (0.4, 0.68), (0.37, 0.74), (0.25, 0.74)], (34, 26, 44)); a.poly([(0.31, 0.4), (0.31, 0.66), (0.4, 0.66)], (250, 236, 214)); a.poly([(0.3, 0.45), (0.3, 0.66), (0.23, 0.66)], (232, 206, 190))
    a = new((0, 0, 0)); a.fade((206, 220, 206), (150, 180, 160))  # 2 misty forest
    for k, c in enumerate([(148, 178, 162), (100, 140, 122), (58, 100, 84), (24, 58, 50)]):
        r = random.Random(k)
        a.hills(0.68 + k * 0.08, 0.06, c, k + 2)
        for i in range(12 - k * 2): a.pine((i + r.random()) / (12 - k * 2), 0.74 + k * 0.08, 0.3 + k * 0.1, c)
    a = new((0, 0, 0)); a.fade((250, 190, 120), (252, 226, 178), 0, 0.7); a.dot(0.2, 0.25, 0.09, (255, 246, 214))  # 3 desert
    a.poly([(0.55, 0.62), (0.6, 0.34), (0.8, 0.34), (0.86, 0.62)], (196, 104, 72)); a.poly([(0.6, 0.34), (0.8, 0.34), (0.81, 0.4), (0.59, 0.4)], (216, 126, 84))
    a.hills(0.64, 0.05, (222, 146, 92), 3); a.hills(0.8, 0.08, (196, 116, 74), 8)
    for x, y, h in [(0.3, 0.86, 0.36), (0.82, 0.9, 0.24)]:
        g = (62, 112, 74)
        a.line([(x, y), (x, y - h)], g, 0.06 * h / 0.36); a.line([(x, y - h * 0.4), (x - 0.06, y - h * 0.4), (x - 0.06, y - h * 0.7)], g, 0.035); a.line([(x, y - h * 0.3), (x + 0.055, y - h * 0.3), (x + 0.055, y - h * 0.62)], g, 0.035)
    a = new((0, 0, 0)); a.fade((24, 30, 66), (110, 84, 140)); a.dot(0.8, 0.2, 0.06, (250, 244, 220))  # 4 city at night
    r = random.Random(5)
    for layer, c in [(0, (58, 54, 104)), (1, (30, 30, 62))]:
        for i in range(11):
            x, h = i / 11, r.uniform(0.25, 0.6) - layer * 0.08
            a.box(x, 1 - h, x + 0.085, 1, c)
            for wy in range(int(h * 22)):
                for wx in range(3):
                    if r.random() < 0.45: a.box(x + 0.012 + wx * 0.024, 1 - h + 0.03 + wy * 0.045, x + 0.024 + wx * 0.024, 1 - h + 0.052 + wy * 0.045, (255, 214, 120) if layer else (150, 130, 160))
    a = new((0, 0, 0)); a.fade((150, 206, 236), (232, 244, 246), 0, 0.6)  # 5 fields and windmill
    for x, y in [(0.2, 0.18), (0.75, 0.24)]:
        for k in range(4): a.dot(x + k * 0.04, y - (k % 2) * 0.02, 0.045, (255, 255, 255))
    a.hills(0.58, 0.05, (150, 184, 96), 1); a.hills(0.68, 0.05, (226, 190, 84), 5); a.hills(0.82, 0.06, (112, 158, 76), 7)
    a.poly([(0.6, 0.66), (0.62, 0.34), (0.68, 0.34), (0.7, 0.66)], (240, 234, 222)); a.poly([(0.61, 0.35), (0.65, 0.27), (0.69, 0.35)], (170, 74, 58))
    for k in range(4):
        t = 0.5 + k * math.pi / 2; a.line([(0.65, 0.36), (0.65 + math.cos(t) * 0.15, 0.36 + math.sin(t) * 0.2)], (96, 74, 60), 0.014)
    a = new((240, 228, 208))  # 6 arcs
    for i, c in enumerate([(206, 92, 64), (236, 164, 80), (64, 112, 120), (32, 58, 78)]): a.arc(0.35, 1.0, 0.82 - i * 0.18, 180, 360, c, 0.13)
    a.dot(0.8, 0.28, 0.12, (206, 92, 64))
    a = new((244, 240, 230))  # 7 blocks
    for b in [(0, 0, .3, .55, (214, 54, 44)), (.3, .7, .62, 1, (36, 78, 158)), (.8, 0, 1, .3, (246, 198, 52)), (.62, .7, 1, 1, (244, 240, 230)), (0, .55, .3, .78, (246, 198, 52))]: a.box(*b)
    for l in [((.3, 0), (.3, 1)), ((0, .55), (1, .55)), ((.62, .55), (.62, 1)), ((.8, 0), (.8, .55)), ((.3, .7), (1, .7)), ((0, .78), (.3, .78)), ((.8, .3), (1, .3))]: a.line(l, (24, 24, 26), 0.03)
    a = new((232, 222, 210))  # 8 shapes
    a.dot(0.36, 0.48, 0.34, (56, 96, 92), 0.28); a.dot(0.62, 0.4, 0.22, (224, 138, 104)); a.dot(0.56, 0.72, 0.16, (240, 198, 110)); a.arc(0.6, 0.5, 0.36, 20, 250, (34, 40, 48), 0.014); a.line([(0.1, 0.86), (0.9, 0.2)], (34, 40, 48), 0.01)
    a = new((214, 190, 160)); a.box(0, 0.66, 1, 1, (132, 88, 60))  # 9 fruit bowl
    for x, y, r, c in [(.38, .5, .12, (214, 60, 48)), (.52, .46, .13, (236, 148, 46)), (.64, .5, .11, (124, 166, 60)), (.45, .4, .1, (240, 190, 60))]: a.dot(x, y, r, c); a.dot(x - .02, y - .04, r * .25, tuple(min(255, v + 50) for v in c))
    a.d.pieslice([0.26 * a.w, 0.3 * a.h, 0.76 * a.w, 0.84 * a.h], 0, 180, fill=(70, 104, 150)); a.box(.42, .82, .6, .86, (54, 84, 126))
    a = new((56, 80, 92)); a.box(0, 0.74, 1, 1, (38, 54, 62))  # 10 flowers
    for i, (x, y, c) in enumerate([(.36, .34, (238, 110, 90)), (.5, .22, (250, 206, 100)), (.64, .34, (240, 232, 224)), (.43, .46, (236, 160, 170)), (.58, .47, (238, 110, 90))]):
        a.line([(.5, .66), (x, y)], (96, 150, 100), 0.014)
        for k in range(6): a.dot(x + math.cos(k * 1.047) * .04, y + math.sin(k * 1.047) * .052, .042, c)
        a.dot(x, y, .03, (120, 70, 40))
    a.poly([(.42, .6), (.58, .6), (.62, .86), (.38, .86)], (206, 190, 166)); a.box(.4, .68, .6, .72, (166, 90, 66))
    a = new((118, 142, 128)); a.box(0, 0.82, 1, 1, (92, 70, 54))  # 11 cat asleep on a chair
    a.box(.28, .2, .72, .62, (176, 84, 66), .04); a.box(.22, .56, .78, .76, (194, 98, 76), .04); a.box(.26, .74, .31, .9, (60, 44, 36)); a.box(.69, .74, .74, .9, (60, 44, 36))
    a.dot(.5, .52, .13, (70, 66, 70), .09); a.dot(.38, .5, .075, (70, 66, 70)); a.poly([(.33, .46), (.335, .38), (.37, .43)], (70, 66, 70)); a.poly([(.39, .43), (.425, .38), (.43, .46)], (70, 66, 70)); a.arc(.5, .54, .16, 10, 120, (70, 66, 70), .04)
    a = new((36, 54, 72)); a.dot(.5, .42, .3, (54, 78, 100))  # 12 portrait of a duck
    a.dot(.5, .88, .34, (238, 186, 44), .26); a.dot(.5, .42, .18, (246, 202, 60)); a.dot(.44, .38, .022, (30, 26, 24)); a.dot(.56, .38, .022, (30, 26, 24)); a.dot(.5, .47, .07, (232, 110, 40), .035); a.poly([(.44, .62), (.5, .66), (.44, .7)], (170, 40, 44)); a.poly([(.56, .62), (.5, .66), (.56, .7)], (170, 40, 44))
    a = new((86, 66, 52)); a.dot(.5, .45, .34, (112, 88, 66))  # 13 portrait of a gnome
    a.box(.3, .78, .7, 1.1, (46, 88, 140), .08); a.dot(.5, .56, .15, (236, 190, 160)); a.poly([(.34, .5), (.5, .06), (.66, .5)], (190, 44, 40)); a.poly([(.35, .58), (.5, 1.0), (.65, .58), (.5, .66)], (240, 238, 232)); a.dot(.5, .58, .04, (226, 150, 124)); a.dot(.45, .53, .014, (30, 26, 24)); a.dot(.55, .53, .014, (30, 26, 24))
    a = new((0, 0, 0)); a.fade((130, 170, 200), (222, 230, 226), 0, .62); a.fade((64, 112, 140), (30, 66, 94), .62, 1)  # 14 lighthouse
    a.poly([(.5, .74), (.62, .6), (1, .56), (1, .86)], (88, 84, 78)); a.poly([(.72, .6), (.745, .24), (.805, .24), (.83, .6)], (244, 240, 232))
    for k in (0, 2): a.poly([(.725 + k * .003, .54 - k * .09), (.73 + k * .003, .45 - k * .09), (.82 - k * .003, .45 - k * .09), (.825 - k * .003, .54 - k * .09)], (200, 56, 48))
    a.box(.745, .17, .805, .24, (250, 224, 130)); a.poly([(.735, .17), (.775, .1), (.815, .17)], (200, 56, 48)); a.poly([(.745, .2), (0, .1), (0, .24)], (206, 214, 208))
    a = new((0, 0, 0)); a.fade((244, 236, 220), (236, 214, 186)); a.dot(.74, .26, .12, (206, 74, 54))  # 15 waves
    for i in range(5):
        c = [(54, 108, 138), (84, 146, 166), (34, 78, 112), (116, 176, 184), (22, 54, 86)][i]
        pts = [(x / 50, .56 + i * .1 + math.sin(x / 50 * 12.5 + i * 1.7) * .045) for x in range(51)]
        a.poly(pts + [(1, 1.2), (0, 1.2)], c); a.line(pts, (240, 244, 240), .008)
    paper = (250, 248, 240)

    def crayon(b, pts, c, t=.018, seed=0):
        r = random.Random(seed)
        for k in range(3): b.line([(x + r.uniform(-.004, .004), y + r.uniform(-.005, .005)) for x, y in pts], c, t * .6)

    def scribble(b, x0, y0, x1, y1, c, seed=0, step=.022):
        r = random.Random(seed); y = y0; pts = []; side = 0
        while y < y1: pts.append(((x0 if side else x1) + r.uniform(-.012, .012), y)); y += step; side ^= 1
        b.line(pts, c, .014)

    def person(b, x, y, h, c, seed):
        b.arc(x, y - h, h * .22, 0, 360, (60, 44, 40), .012); crayon(b, [(x, y - h * .78), (x, y - h * .35)], c, .03, seed); crayon(b, [(x - h * .2, y - h * .55), (x + h * .2, y - h * .6)], c, .02, seed); crayon(b, [(x - h * .14, y), (x, y - h * .35), (x + h * .14, y)], (50, 60, 110), .02, seed); b.arc(x, y - h, h * .1, 20, 160, (200, 60, 60), .01)
    a = new(paper)  # 16 my house
    scribble(a, .02, .78, .98, .97, (84, 168, 78), 1); crayon(a, [(.3, .8), (.3, .48), (.66, .48), (.66, .8), (.3, .8)], (190, 70, 50), .02); scribble(a, .31, .5, .65, .79, (236, 170, 120), 2); crayon(a, [(.25, .5), (.48, .24), (.71, .5), (.25, .5)], (110, 60, 150), .022); scribble(a, .36, .38, .6, .49, (150, 100, 190), 3); a.box(.44, .62, .52, .8, (90, 60, 40)); a.box(.34, .55, .41, .64, (120, 190, 236)); a.dot(.88, .16, .08, (252, 210, 60))
    for k in range(9): t = k * .7; crayon(a, [(.88 + math.cos(t) * .08, .16 + math.sin(t) * .105), (.88 + math.cos(t) * .12, .16 + math.sin(t) * .16)], (250, 190, 40), .014, k)
    a.text(.2, .12, "MY HOUSE", .09, (60, 90, 190), HAND, .4)
    a = new(paper)  # 17 family and rainbow
    for k, c in enumerate([(226, 62, 56), (244, 150, 50), (250, 214, 70), (90, 180, 90), (70, 130, 220), (140, 80, 180)]): a.arc(.5, .74, .64 - k * .035, 180, 360, c, .03)
    scribble(a, .02, .82, .98, .97, (84, 168, 78), 4)
    for i, (x, h, c) in enumerate([(.3, .34, (60, 120, 200)), (.44, .31, (220, 90, 140)), (.58, .2, (90, 170, 90)), (.68, .15, (240, 160, 60))]): person(a, x, .86, h, c, i)
    a = new(paper)  # 18 dinosaur
    scribble(a, .02, .84, .98, .97, (200, 160, 90), 5); g = (88, 172, 96); a.dot(.5, .62, .18, g, .14); a.poly([(.6, .6), (.74, .24), (.8, .24), (.7, .68)], g); a.dot(.79, .25, .075, g, .05); a.poly([(.38, .55), (.08, .74), (.42, .72)], g)
    for x in (.42, .5, .57): a.box(x, .68, x + .04, .86, (70, 148, 80), .01)
    for k in range(6): a.poly([(.34 + k * .05, .5), (.365 + k * .05, .42), (.39 + k * .05, .5)], (236, 130, 60))
    a.dot(.805, .235, .012, (20, 20, 20)); a.text(.28, .16, "RAAAR!", .13, (210, 70, 60), HAND, .5)
    a = new((34, 38, 84))  # 19 rocket
    r = random.Random(3)
    for _ in range(50): a.dot(r.random(), r.random(), r.uniform(.003, .009), (250, 244, 200))
    a.dot(.18, .74, .16, (226, 150, 90)); a.arc(.18, .74, .24, 160, 20, (240, 206, 150), .02); a.poly([(.5, .62), (.44, .84), (.56, .72), (.6, .9), (.62, .7), (.7, .8), (.64, .58)], (250, 160, 50)); a.poly([(.48, .62), (.5, .3), (.6, .12), (.68, .32), (.66, .62)], (236, 238, 242)); a.poly([(.53, .25), (.6, .1), (.655, .25)], (214, 60, 56)); a.dot(.59, .37, .05, (110, 180, 230)); a.poly([(.48, .62), (.4, .7), (.49, .46)], (214, 60, 56)); a.poly([(.66, .62), (.75, .68), (.67, .46)], (214, 60, 56))
    sheet = Image.new("RGB", (W * 4, H * 5))
    for i, a in enumerate(out): sheet.paste(a.done(W, H), ((i % 4) * W, (i // 4) * H))
    sheet.save(os.path.join(OUT, "pictures.png"), optimize=True)


def posters():
    W, H = 340, 476
    out = []

    def new(bg):
        a = Art(W, H, bg)
        out.append(a)
        return a
    K, WHT = (30, 32, 36), (248, 246, 238)
    Y = (250, 200, 44)

    def band(a, s, c, bg, y=.88, size=.1):
        a.box(0, y - .09, 1, 1, bg); a.text(.5, y, s, size, c)
    a = new(Y); a.d.pieslice([.2 * a.w, .24 * a.h, .8 * a.w, .74 * a.h], 180, 360, fill=WHT); a.box(.12, .48, .88, .54, WHT, .02); a.box(.46, .22, .54, .48, (226, 226, 220), .02); a.text(.5, .12, "SAFETY", .17, K); band(a, "FIRST, LAST, ALWAYS", Y, K, .86, .075)  # 0
    a = new((40, 92, 150)); a.box(.5, .58, .82, .8, (196, 146, 92)); a.line([(.5, .69), (.82, .69)], (150, 106, 62), .02); a.dot(.36, .3, .065, WHT); a.line([(.35, .38), (.27, .58), (.42, .66), (.36, .84)], WHT, .05); a.line([(.35, .4), (.56, .58)], WHT, .035); a.text(.5, .1, "LIFT WITH YOUR", .09, WHT); a.text(.5, .19, "LEGS", .12, Y); band(a, "not your back", K, WHT, .92, .07)  # 1
    a = new(WHT); a.poly([(.5, .12), (.92, .62), (.08, .62)], K); a.poly([(.5, .19), (.84, .59), (.16, .59)], Y); a.line([(.36, .55), (.46, .55), (.46, .48), (.55, .48), (.55, .41)], K, .02); a.dot(.52, .28, .025, K); a.line([(.52, .31), (.46, .42), (.4, .5)], K, .022); a.text(.5, .76, "WATCH", .14, K); a.text(.5, .89, "YOUR STEP", .13, (206, 52, 44))  # 2
    a = new((226, 92, 42)); a.box(.1, .2, .3, .7, WHT); a.box(.7, .2, .9, .7, WHT); a.poly([(.38, .7), (.46, .3), (.54, .3), (.62, .7)], (250, 214, 150)); a.poly([(.5, .22), (.43, .34), (.57, .34)], (250, 214, 150)); a.text(.5, .1, "KEEP AISLES", .11, WHT); band(a, "CLEAR", (226, 92, 42), WHT, .87, .16)  # 3
    a = new((0, 0, 0)); a.fade((240, 170, 120), (250, 224, 190), 0, .7); a.peaks(.72, .42, (84, 96, 130), WHT, 12, 3); a.box(0, .7, 1, 1, (28, 34, 52)); a.text(.5, .81, "TEAMWORK", .12, WHT); a.text(.5, .91, "because somebody has to hide", .045, (200, 206, 220))  # 4
    a = new((36, 44, 58))
    for k, c in enumerate([WHT, (206, 60, 52)] * 3): a.dot(.5, .4, .27 - k * .048, c)
    a.line([(.84, .16), (.52, .39)], Y, .016); a.text(.5, .82, "FOCUS", .17, WHT)  # 5
    a = new((236, 222, 200)); a.box(.26, .4, .66, .74, (186, 66, 52), .04); a.arc(.68, .56, .09, 270, 90, (186, 66, 52), .035); a.dot(.46, .41, .135, (70, 44, 32), .035)
    for x in (.36, .46, .56): a.line([(x, .34), (x + .03, .29), (x - .02, .24), (x + .02, .18)], (150, 120, 100), .014)
    a.text(.5, .1, "COFFEE", .14, (70, 44, 32)); a.text(.5, .87, "THEN MEETINGS", .1, (70, 44, 32))  # 6
    a = new((96, 170, 180)); a.line([(0, .22), (1, .18)], (110, 76, 50), .035); a.dot(.5, .52, .11, (232, 148, 66), .15); a.dot(.5, .36, .095, (232, 148, 66)); a.line([(.42, .44), (.4, .2)], (232, 148, 66), .045); a.line([(.58, .44), (.6, .19)], (232, 148, 66), .045); a.poly([(.4, .32), (.41, .22), (.49, .29)], (232, 148, 66)); a.poly([(.51, .29), (.59, .22), (.6, .32)], (232, 148, 66)); a.dot(.46, .35, .014, K); a.dot(.54, .35, .014, K); a.line([(.5, .66), (.56, .74), (.5, .8)], (232, 148, 66), .03); a.text(.5, .91, "NEARLY FRIDAY", .1, WHT)  # 7
    a = new((74, 60, 130)); a.poly([(.5, .42), (.1, .34), (.1, .66), (.5, .74)], WHT); a.poly([(.5, .42), (.9, .34), (.9, .66), (.5, .74)], (226, 222, 236))
    for k in range(5): a.line([(.16, .41 + k * .05), (.45, .47 + k * .05)], (170, 160, 190), .008); a.line([(.84, .41 + k * .05), (.55, .47 + k * .05)], (170, 160, 190), .008)
    for x, y, c in [(.3, .25, Y), (.5, .3, (240, 110, 110)), (.7, .23, (120, 210, 190))]: a.dot(x, y, .028, c)
    a.text(.5, .13, "READ", .18, Y); a.text(.5, .88, "something new today", .07, WHT)  # 8
    a = new((18, 20, 46)); a.dot(.5, -.02, .2, Y); r = random.Random(1)  # 9 solar system
    for _ in range(60): a.dot(r.random(), .2 + r.random() * .8, .003, WHT)
    for i, (x, y, s, c, n) in enumerate([(.2, .28, .022, (180, 160, 140), "Mercury"), (.7, .31, .034, (230, 190, 120), "Venus"), (.34, .41, .036, (80, 150, 220), "Earth"), (.74, .46, .028, (214, 96, 60), "Mars"), (.3, .58, .075, (222, 176, 136), "Jupiter"), (.72, .64, .06, (232, 206, 150), "Saturn"), (.28, .78, .045, (150, 214, 222), "Uranus"), (.7, .82, .044, (70, 100, 210), "Neptune")]):
        if n == "Saturn": a.arc(x, y, .095, 150, 30, (200, 170, 120), .012)
        a.dot(x, y, s, c); a.text(x, y + s + .025, n, .035, WHT)
    a = new(WHT)  # 10 alphabet
    cols = [(222, 70, 60), (240, 150, 50), (80, 160, 90), (60, 120, 200), (140, 80, 170)]
    a.text(.5, .07, "ALPHABET", .09, K)
    for i in range(26): a.text(.14 + (i % 5) * .18, .2 + (i // 5) * .14, chr(65 + i), .12, cols[(i * 3) % 5])
    a = new((58, 160, 150)); a.poly([(.44, .24), (.56, .24), (.56, .44), (.76, .74), (.24, .74), (.44, .44)], WHT); a.poly([(.36, .56), (.64, .56), (.74, .72), (.26, .72)], (240, 120, 80)); a.box(.41, .21, .59, .25, WHT, .01)  # 11
    for x, y, s in [(.46, .63, .02), (.56, .67, .026), (.5, .5, .014), (.6, .16, .016), (.5, .13, .022)]: a.dot(x, y, s, (255, 220, 160))
    a.text(.5, .84, "SCIENCE FAIR", .12, WHT); a.text(.5, .93, "Friday, main hall", .055, WHT)
    a = new((30, 60, 120)); a.dot(.5, .46, .25, (232, 124, 50)); a.line([(.5, .21), (.5, .71)], K, .012); a.line([(.15, .46), (.85, .46)], K, .012); a.arc(.02, .46, .28, 300, 60, K, .012); a.arc(.98, .46, .28, 120, 240, K, .012); a.text(.5, .11, "GO TEAM", .16, WHT); a.text(.5, .86, "PRACTICE AFTER CLASS", .08, Y)  # 12
    a = new((224, 240, 246)); a.box(.3, .12, .7, .2, (150, 164, 176), .02); a.box(.6, .18, .68, .3, (150, 164, 176), .01)  # 13
    for k in range(4): a.dot(.64, .35 + k * .05, .014, (80, 160, 220))
    a.dot(.42, .56, .1, (240, 196, 160), .07); a.dot(.58, .58, .1, (226, 176, 140), .07)
    for x, y, s in [(.3, .48, .03), (.36, .42, .02), (.7, .5, .026), (.5, .47, .024), (.72, .62, .018)]: a.dot(x, y, s, WHT); a.arc(x, y, s, 0, 360, (140, 190, 220), .004)
    a.text(.5, .78, "WASH YOUR", .12, (30, 90, 150)); a.text(.5, .9, "HANDS", .16, (30, 90, 150))
    a = new((240, 206, 140)); a.dot(.5, .5, .23, (190, 112, 50), .13); a.dot(.5, .48, .22, (214, 138, 66), .115)  # 14
    for x in (.34, .5, .66): a.line([(x - .06, .42), (x + .04, .54)], (246, 208, 140), .02)
    a.text(.5, .15, "FRESH", .17, (110, 56, 26)); a.text(.5, .8, "BREAD", .18, (110, 56, 26)); a.text(.5, .92, "baked this morning", .055, (110, 56, 26))
    a = new((206, 42, 44)); a.dot(.5, .42, .3, Y); a.text(.5, .36, "2 for 1", .2, (206, 42, 44)); a.text(.5, .5, "THIS WEEK ONLY", .06, K); band(a, "SNACKS", WHT, K, .88, .12)  # 15
    a = new((90, 170, 220)); a.poly([(.34, .34), (.5, .22), (.66, .34)], (226, 232, 236)); a.box(.34, .34, .66, .78, WHT); a.box(.34, .46, .66, .62, (40, 100, 180)); a.text(.5, .54, "MILK", .11, WHT, fit=.3); a.text(.5, .12, "GOOD", .13, WHT); a.text(.5, .89, "every morning", .08, WHT)  # 16
    a = new((252, 240, 210))  # 17
    for x, y, s in [(.36, .42, .14), (.64, .46, .14), (.5, .62, .14)]: a.dot(x, y, s, (240, 138, 30)); a.dot(x - .03, y - .04, s * .3, (252, 182, 80)); a.poly([(x, y - s), (x + .1, y - s - .06), (x + .03, y - s + .01)], (80, 150, 70))
    a.text(.5, .13, "ORANGES", .15, (214, 104, 20)); a.text(.5, .88, "SWEET AND SQUEEZY", .08, (80, 130, 60))
    a = new((250, 206, 50)); a.poly([(.5 + math.cos(k * .2618) * (.46 if k % 2 else .37), .46 + math.sin(k * .2618) * (.33 if k % 2 else .27)) for k in range(24)], (214, 40, 44)); a.text(.5, .4, "BIG", .15, WHT); a.text(.5, .53, "SALE", .18, WHT); a.text(.5, .9, "UP TO HALF PRICE", .085, K)  # 18
    a = new((58, 38, 30)); a.box(.3, .34, .7, .76, (244, 238, 226), .02); a.box(.27, .28, .73, .36, (120, 80, 56), .015); a.box(.31, .48, .69, .64, (186, 120, 70)); a.dot(.5, .56, .05, (90, 56, 38), .065); a.text(.5, .14, "HOT COFFEE", .13, (244, 224, 190)); a.text(.5, .88, "BY THE DOOR", .09, (244, 224, 190))  # 19
    a = new(WHT); a.text(.5, .1, "LOST", .19, (206, 44, 40)); a.box(.36, .24, .4, .6, (140, 88, 50)); a.box(.36, .42, .66, .47, (160, 104, 60)); a.box(.62, .42, .66, .6, (140, 88, 50)); a.box(.36, .24, .4, .42, (160, 104, 60)); a.box(.36, .27, .42, .4, (160, 104, 60)); a.text(.5, .7, "ONE CHAIR", .11, K); a.text(.5, .8, "last seen standing very still", .05, K); a.text(.5, .88, "in the corner", .05, K)  # 20
    a = new((70, 130, 90)); a.dot(.5, .5, .16, (246, 202, 60), .11); a.dot(.64, .36, .075, (246, 202, 60)); a.poly([(.72, .35), (.82, .38), (.72, .41)], (232, 110, 40)); a.dot(.66, .345, .012, K); a.dot(.5, .45, .3, None) if False else None; a.arc(.52, .45, .27, 0, 360, (214, 44, 40), .03); a.line([(.25, .6), (.78, .29)], (214, 44, 40), .03); a.text(.5, .1, "PLEASE DO NOT", .1, WHT); a.text(.5, .85, "FEED THE DUCKS", .1, WHT)  # 21
    a = new((222, 196, 150)); a.text(.5, .1, "WANTED", .17, (70, 44, 30)); a.box(.2, .2, .8, .62, (196, 168, 122)); a.box(.3, .34, .7, .56, (150, 152, 158), .03); a.box(.36, .31, .46, .35, K); a.box(.54, .31, .64, .35, K); a.box(.7, .4, .73, .48, K); a.dot(.4, .46, .014, K); a.dot(.56, .46, .014, K); a.arc(.48, .48, .035, 20, 160, K, .008); a.text(.5, .71, "ONE TOASTER", .1, (70, 44, 30)); a.text(.5, .81, "answers to nothing", .055, (70, 44, 30)); a.text(.5, .91, "REWARD: TOAST", .08, (150, 40, 30))  # 22
    a = new((34, 40, 52)); a.box(.36, .3, .64, .62, (206, 160, 104)); a.line([(.36, .4), (.64, .4)], (170, 126, 76), .012); a.box(.47, .3, .53, .62, (226, 190, 130)); a.dot(.44, .5, .014, WHT); a.dot(.56, .5, .014, WHT); a.text(.5, .14, "STAY", .17, Y); a.text(.5, .76, "STILL", .2, WHT); a.text(.5, .9, "nobody notices a box", .055, (190, 198, 212))  # 23
    sheet = Image.new("RGB", (W * 6, H * 4))
    for i, a in enumerate(out): sheet.paste(a.done(W, H), ((i % 6) * W, (i // 6) * H))
    sheet.save(os.path.join(OUT, "posters.png"), optimize=True)
    print(len(out), "posters")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    pictures()
    posters()
