"""Draws what is written on the maps' boards (1.23.0), with the game's own fonts:

    assets/art/boards.png    8 whiteboards, 2 across and 4 down, each 1024 x 480
    assets/art/notes.png     the papers on the notice boards: 10 upright, 8 lying, 8 sticky (see MapBoards.NOTES)
    assets/art/screens.png   5 slides for the wall screens, then 3 menus; 2 across and 4 down, each 768 x 432

    python tools/bake_boards.py, then --import, python tools/fix_texture_imports.py, --import
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
PEN = os.path.join(ROOT, "fonts", "PermanentMarker-Regular.ttf")
TYPE = os.path.join(ROOT, "fonts", "BarlowCondensed-SemiBold.ttf")
K = 2
R = random.Random(12)
BLACK, BLUE, RED, GREEN, PURPLE, ORANGE = (35, 38, 48), (28, 72, 168), (196, 44, 40), (30, 128, 66), (116, 56, 150), (222, 112, 28)
_fonts = {}


def font(path, px):
    key = (path, int(px * K))
    if key not in _fonts:
        _fonts[key] = ImageFont.truetype(path, int(px * K))
    return _fonts[key]


class Page:
    def __init__(self, w, h, back):
        self.w, self.h = w, h
        self.im = Image.new("RGB", (w * K, h * K), back)
        self.d = ImageDraw.Draw(self.im)

    def text(self, x, y, s, px, col=BLACK, f=PEN, anchor="lm", fit=None):
        while fit and font(f, px).getlength(s) > fit * K:
            px *= 0.95
        self.d.text((x * K, y * K), s, fill=col, font=font(f, px), anchor=anchor)

    def line(self, pts, col=BLACK, w=4.0, shaky=1.2):
        out = []
        for (a, b) in zip(pts, pts[1:]):
            n = max(2, int(math.dist(a, b) / 14))
            for i in range(n):
                t = i / n
                out.append(((a[0] + (b[0] - a[0]) * t + R.gauss(0, shaky * 0.5)) * K, (a[1] + (b[1] - a[1]) * t + R.gauss(0, shaky * 0.5)) * K))
        out.append((pts[-1][0] * K, pts[-1][1] * K))
        self.d.line(out, fill=col, width=int(w * K), joint="curve")
        for p in (out[0], out[-1]):
            r = w * K / 2
            self.d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=col)

    def ring(self, x, y, rx, ry=None, col=BLACK, w=4.0, a0=0.0, a1=360.0):
        ry = ry or rx
        n = 34
        self.line([(x + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * rx, y + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)], col, w, 0.6)

    def box(self, x, y, w, h, col=BLACK, lw=4.0, fill=None):
        if fill:
            self.d.rectangle([x * K, y * K, (x + w) * K, (y + h) * K], fill=fill)
        if col:
            self.line([(x, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y)], col, lw)

    def arrow(self, a, b, col=BLACK, w=4.0):
        self.line([a, b], col, w)
        t = math.atan2(b[1] - a[1], b[0] - a[0])
        for s in (-0.5, 0.5):
            self.line([b, (b[0] - math.cos(t + s) * 18, b[1] - math.sin(t + s) * 18)], col, w)

    def done(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


# ------------------------------------------------------------------ doodles

def chair(p, x, y, s, col=BLACK, legs=False, w=4.0):
    """A little chair with its feet at (x, y); `legs` = it is running away."""
    p.line([(x - s * 0.3, y - s * 0.45), (x + s * 0.3, y - s * 0.45)], col, w)
    p.line([(x - s * 0.3, y - s * 0.45), (x - s * 0.36, y - s * 1.05), (x - s * 0.1, y - s * 1.05), (x - s * 0.06, y - s * 0.47)], col, w)
    if legs:
        p.line([(x - s * 0.22, y - s * 0.45), (x - s * 0.5, y - s * 0.2), (x - s * 0.72, y - s * 0.25)], col, w)
        p.line([(x + s * 0.22, y - s * 0.45), (x + s * 0.48, y - s * 0.22), (x + s * 0.42, y), (x + s * 0.6, y)], col, w)
        for i in range(3):
            p.line([(x - s * (0.8 + 0.1 * i), y - s * (0.9 - 0.25 * i)), (x - s * (1.15 + 0.1 * i), y - s * (0.9 - 0.25 * i))], col, w * 0.7)
        eyes(p, x - s * 0.2, y - s * 0.84, s * 0.07, col)
    else:
        for lx in (-0.26, 0.26):
            p.line([(x + s * lx, y - s * 0.45), (x + s * lx, y)], col, w)


def eyes(p, x, y, r, col=BLACK):
    for s in (-1, 1):
        p.d.ellipse([(x + s * r * 1.3 - r) * K, (y - r) * K, (x + s * r * 1.3 + r) * K, (y + r) * K], fill=(255, 255, 255), outline=col, width=int(K * 1.5))
        p.d.ellipse([(x + s * r * 1.3 - r * 0.1) * K, (y - r * 0.4) * K, (x + s * r * 1.3 + r * 0.8) * K, (y + r * 0.5) * K], fill=col)


def crate(p, x, y, s, col=BLACK, look=False, w=4.0):
    p.box(x - s / 2, y - s, s, s, col, w)
    p.line([(x - s / 2, y - s), (x + s / 2, y)], col, w * 0.8)
    if look:
        eyes(p, x, y - s * 0.62, s * 0.09, col)


def lamp(p, x, y, s, col=BLACK, on=True, w=4.0):
    p.line([(x - s * 0.2, y), (x + s * 0.2, y)], col, w)
    p.line([(x, y), (x, y - s * 0.6)], col, w)
    p.line([(x - s * 0.26, y - s * 0.6), (x + s * 0.26, y - s * 0.6), (x + s * 0.15, y - s), (x - s * 0.15, y - s), (x - s * 0.26, y - s * 0.6)], col, w)
    if on:
        for a in (-0.7, -0.2, 0.3):
            p.line([(x + s * 0.34 + s * 0.04, y - s * (0.75 + a * 0.2)), (x + s * 0.52, y - s * (0.78 + a * 0.4))], ORANGE, w * 0.8)


def plant(p, x, y, s, col=GREEN, w=4.0):
    p.line([(x - s * 0.18, y - s * 0.35), (x + s * 0.18, y - s * 0.35), (x + s * 0.12, y), (x - s * 0.12, y), (x - s * 0.18, y - s * 0.35)], ORANGE, w)
    for a in (-0.9, -0.45, 0.0, 0.45, 0.9):
        p.line([(x, y - s * 0.35), (x + math.sin(a) * s * 0.25, y - s * 0.7), (x + math.sin(a) * s * 0.5, y - s * (0.7 + 0.25 * math.cos(a)))], col, w)


def cat(p, x, y, s, col=BLACK, w=4.0):
    p.ring(x, y - s * 0.35, s * 0.36, s * 0.3, col, w)
    p.ring(x, y - s * 0.82, s * 0.22, s * 0.2, col, w)
    for k in (-1, 1):
        p.line([(x + k * s * 0.2, y - s * 0.9), (x + k * s * 0.2, y - s * 1.16), (x + k * s * 0.05, y - s * 1.0)], col, w)
    eyes(p, x, y - s * 0.84, s * 0.05, col)
    p.line([(x + s * 0.34, y - s * 0.25), (x + s * 0.6, y - s * 0.3), (x + s * 0.58, y - s * 0.62)], col, w)


def table(p, x, y, w, h, heads, rows, px, col=BLACK, f=PEN, first=0.3, tint=None, lw=2.5):
    cols = len(heads)
    xs = [x, x + w * first] + [x + w * first + w * (1 - first) * (i + 1) / (cols - 1) for i in range(cols - 1)]
    rh = h / (len(rows) + 1)
    for i in range(len(rows) + 2):
        p.line([(x, y + rh * i), (x + w, y + rh * i)], col, lw, 0.6)
    for v in xs:
        p.line([(v, y), (v, y + h)], col, lw, 0.6)
    for r, row in enumerate([heads] + rows):
        for c, cell in enumerate(row):
            if tint and r and c and cell:
                q = tint[(r * 3 + c * 5) % len(tint)]
                p.d.rectangle([(xs[c] + 2) * K, (y + rh * r + 2) * K, (xs[c + 1] - 2) * K, (y + rh * (r + 1) - 2) * K], fill=q)
            p.text((xs[c] + xs[c + 1]) / 2, y + rh * (r + 0.52), cell, px, BLUE if r == 0 else col, f, "mm", fit=xs[c + 1] - xs[c] - 6)


# ------------------------------------------------------------------ the whiteboards

def board():
    p = Page(1024, 480, (240, 242, 239))
    for i in range(16):  # what the sponge left
        x, y, v = R.uniform(0, 1024), R.uniform(0, 480), R.choice((234, 237, 244))
        p.d.line([(x * K, y * K), ((x + R.uniform(-260, 260)) * K, (y + R.uniform(-50, 50)) * K)], fill=(v, v + 1, v), width=R.randint(20, 60))
    return p


def boards():
    out = []
    p = board()  # 0 sums
    p.text(40, 62, "SUMS", 56, BLUE)
    p.line([(40, 92), (196, 94)], BLUE)
    for i, (s, c) in enumerate((("12 + 9 = 21", BLACK), ("7 x 8 = 56", BLACK), ("100 - 37 = 63", BLACK), ("48 : 6 = 8", BLACK))):
        p.text(52, 146 + i * 66, s, 44, c)
    p.line([(372, 60), (372, 430)], (150, 154, 160), 3)
    p.text(400, 66, "A crate moves 2 m", 38, GREEN)
    p.text(400, 112, "every time you blink.", 38, GREEN)
    p.text(400, 168, "You blink 3 times. How far?", 34, BLACK)
    p.text(430, 226, "2 + 2 + 2 = 6 m", 46, RED)
    p.ring(590, 228, 190, 36, RED, 3)
    for i in range(3):
        crate(p, 470 + i * 160, 400, 74, BLACK, i == 2)
        if i < 2:
            p.arrow((522 + i * 160, 372), (578 + i * 160, 372), ORANGE)
    p.text(880, 440, "?!", 60, PURPLE)
    out.append(p)
    p = board()  # 1 words
    p.text(40, 60, "WORD OF THE DAY", 40, PURPLE)
    p.text(40, 130, "cam-ou-flage", 72, BLACK)
    p.text(46, 198, "being very good at being a chair", 36, BLUE)
    for i in range(4):
        chair(p, 100 + i * 112, 400, 92, BLACK, False)
    chair(p, 600, 400, 92, RED, True)
    p.arrow((640, 258), (608, 292), RED)
    p.text(650, 244, "not a chair", 36, RED)
    p.text(756, 78, "Homework:", 38, GREEN)
    for i, s in enumerate(("write 20 x", "\"I am not", "  a lamp\"")):
        p.text(756, 126 + i * 44, s, 34)
    lamp(p, 900, 400, 110)
    out.append(p)
    p = board()  # 2 science
    p.text(40, 60, "THE WATER CYCLE", 46, BLUE)
    p.line([(60, 400), (200, 376), (330, 404), (480, 384), (620, 408)], BLUE, 6)
    p.ring(190, 160, 70, 34, BLACK), p.ring(250, 150, 60, 40, BLACK)
    for i in range(5):
        p.line([(150 + i * 34, 208), (140 + i * 34, 244)], BLUE)
    p.ring(520, 140, 40, 40, ORANGE, 5)
    for a in range(8):
        t = a * math.pi / 4
        p.line([(520 + math.cos(t) * 54, 140 + math.sin(t) * 54), (520 + math.cos(t) * 76, 140 + math.sin(t) * 76)], ORANGE)
    p.arrow((430, 360), (360, 190), RED), p.text(422, 270, "warm air", 28, RED), p.text(432, 302, "goes up", 28, RED)
    p.text(120, 290, "rain", 30, BLUE), p.text(250, 440, "sea", 32, BLUE)
    p.line([(660, 60), (660, 430)], (150, 154, 160), 3)
    p.text(690, 66, "TEST: is it a plant?", 36, GREEN, fit=310)
    for i, s in enumerate(("1  has leaves", "2  needs water", "3  does NOT sneeze")):
        p.text(700, 124 + i * 50, s, 34, fit=300)
    plant(p, 900, 420, 130)
    eyes(p, 900, 396, 8)
    p.text(690, 400, "hmm.", 44, RED)
    out.append(p)
    p = board()  # 3 the office's meeting
    p.text(40, 62, "Q3 CHAIR COUNT", 48, BLUE)
    p.line([(70, 110), (70, 400), (520, 400)], BLACK, 5)
    for i, (h, c) in enumerate(((120, BLUE), (126, BLUE), (122, BLUE), (250, RED))):
        p.box(100 + i * 104, 400 - h, 70, h, c, 4)
        for k in range(int(h / 18)):
            p.line([(104 + i * 104, 396 - k * 18), (166 + i * 104, 400 - min(h, k * 18 + 18))], c, 2)
        p.text(135 + i * 104, 428, ("Jul", "Aug", "Sep", "now")[i], 28, BLACK, PEN, "mm")
    p.text(470, 118, "???", 52, RED)
    p.text(580, 70, "TO DO", 46, GREEN)
    for i, s in enumerate(("count the chairs", "count them again", "look behind you")):
        p.box(588, 112 + i * 62, 30, 30, BLACK, 3)
        p.text(636, 128 + i * 62, s, 38)
        if i < 2:
            p.line([(592, 126 + i * 62), (602, 138 + i * 62), (626, 106 + i * 62)], GREEN, 5)
    p.text(590, 346, "Who moved the printer?", 36, PURPLE, fit=400)
    for g in range(3):
        for k in range(4):
            p.line([(604 + g * 78 + k * 13, 380), (602 + g * 78 + k * 13, 430)], BLACK, 4)
        p.line([(594 + g * 78, 424), (652 + g * 78, 388)], BLACK, 4)
    out.append(p)
    p = board()  # 4 the warehouse's shift board
    p.text(40, 56, "SHIFTS", 48, BLUE)
    table(p, 40, 92, 560, 340, ["", "Mon", "Tue", "Wed", "Thu", "Fri"],
          [["Forklift", "A", "A", "B", "B", "A"], ["Packing", "B", "C", "C", "A", "B"], ["Loading", "C", "B", "A", "C", "C"], ["Counting", "all", "all", "all", "all", "all"]], 32)
    p.text(640, 70, "DAYS SINCE A CRATE", 36, RED)
    p.text(640, 112, "MOVED BY ITSELF", 36, RED)
    p.box(700, 150, 170, 150, BLACK, 7)
    p.text(785, 228, "0", 130, RED, PEN, "mm")
    crate(p, 720, 430, 84, BLACK, True)
    p.text(790, 396, "it was not me", 32, BLACK)
    out.append(p)
    p = board()  # 5 a plan
    p.text(40, 60, "THE PLAN", 52, BLUE)
    p.box(60, 110, 360, 300, BLACK, 5)
    p.line([(60, 250), (220, 250)], BLACK, 5), p.line([(300, 110), (300, 300)], BLACK, 5)
    p.text(120, 180, "us", 36, GREEN), p.text(330, 170, "them", 34, RED)
    p.arrow((160, 200), (260, 330), GREEN, 5), p.arrow((260, 330), (370, 260), GREEN, 5)
    for x, y in ((100, 360), (240, 150), (380, 370), (130, 300)):
        p.line([(x - 10, y - 10), (x + 10, y + 10)], RED, 5), p.line([(x - 10, y + 10), (x + 10, y - 10)], RED, 5)
    for i, (s, c) in enumerate((("1  go in quietly", BLACK), ("2  find the thing that", BLACK), ("    was not there before", BLACK), ("3  say sorry if it is", BLACK), ("    really a fridge", BLACK))):
        p.text(470, 110 + i * 56, s, 40, c)
    p.text(470, 420, "Questions? Ask the plant.", 34, PURPLE, fit=410)
    plant(p, 950, 440, 100)
    out.append(p)
    p = board()  # 6 shapes
    p.text(40, 60, "SHAPES", 52, GREEN)
    p.box(60, 130, 120, 120, BLUE, 6), p.text(120, 286, "square", 32, BLACK, PEN, "mm")
    p.line([(300, 130), (370, 250), (230, 250), (300, 130)], RED, 6), p.text(300, 286, "triangle", 32, BLACK, PEN, "mm")
    p.ring(480, 190, 62, 62, GREEN, 6), p.text(480, 286, "circle", 32, BLACK, PEN, "mm")
    crate(p, 120, 440, 100), p.text(196, 396, "box", 32)
    crate(p, 400, 440, 100, BLACK, True), p.text(476, 396, "\"box\"", 32, RED)
    p.line([(620, 60), (620, 430)], (150, 154, 160), 3)
    p.text(650, 76, "Area of a rug:", 40, BLUE)
    p.text(660, 138, "3 m x 2 m = 6 m\u00b2", 42)
    p.text(650, 220, "Area of a rug", 36, BLUE), p.text(650, 262, "with somebody under it:", 36, BLUE, fit=350)
    p.line([(670, 380), (760, 374), (800, 330), (850, 326), (890, 374), (980, 380)], PURPLE, 6)
    p.text(800, 430, "6.5 m\u00b2 ?", 42, RED, PEN, "mm")
    out.append(p)
    p = board()  # 7 the staff's
    p.text(40, 62, "PLEASE REMEMBER", 50, RED)
    for i, s in enumerate(("cups go in the sink", "lights off at six", "the couch was red yesterday", "close the fridge")):
        p.text(70, 140 + i * 62, "-  " + s, 42, BLACK)
    p.ring(404, 264, 318, 34, RED, 3)
    p.arrow((640, 340), (612, 300), RED), p.text(560, 372, "so who is on it now?", 30, RED, fit=290)
    p.text(760, 76, "CAKE", 60, PURPLE), p.text(760, 130, "Friday, 3 pm", 36)
    p.line([(770, 250), (770, 190), (900, 170), (940, 200), (940, 256), (770, 250)], ORANGE, 5)
    p.line([(770, 190), (940, 200)], ORANGE, 5), p.line([(772, 222), (938, 228)], RED, 4)
    cat(p, 930, 452, 100)
    out.append(p)
    sheet = Image.new("RGB", (2048, 1920))
    for i, p in enumerate(out):
        sheet.paste(p.done(), ((i % 2) * 1024, (i // 2) * 480))
    return sheet


# ------------------------------------------------------------------ the notes

INK = (44, 46, 54)
SOFT = [(255, 214, 160), (190, 222, 250), (206, 238, 190), (246, 200, 214), (250, 240, 170)]


def paper(w, h, back=(250, 249, 244), pin=RED):
    p = Page(w, h, back)
    return p


def pin(p, col=RED):
    x, y = p.w / 2, 15
    p.d.ellipse([(x - 10) * K, (y - 8) * K, (x + 11) * K, (y + 13) * K], fill=(120, 110, 100))
    p.d.ellipse([(x - 10) * K, (y - 10) * K, (x + 10) * K, (y + 10) * K], fill=col)
    p.d.ellipse([(x - 6) * K, (y - 7) * K, (x - 1) * K, (y - 2) * K], fill=(255, 255, 255))


def upright():
    W, H = 384, 512
    out = []
    p = paper(W, H)
    p.text(W / 2, 62, "TIMETABLE", 50, BLUE, TYPE, "mm")
    table(p, 22, 98, 340, 380, ["", "MON", "TUE", "WED", "THU", "FRI"],
          [["8:30", "Math", "Art", "Math", "PE", "Music"], ["9:30", "PE", "Math", "Read", "Math", "Read"], ["10:30", "break"] + ["break"] * 4,
           ["11:00", "Read", "Sci", "Art", "Sci", "Math"], ["12:00", "lunch"] + ["lunch"] * 4, ["1:00", "Sci", "Hide", "Seek", "Hide", "Seek"]],
          26, INK, TYPE, 0.2, SOFT, 1.5)
    out.append(p)
    p = paper(W, H)
    p.text(W / 2, 74, "MISSING", 84, RED, TYPE, "mm")
    p.box(60, 124, 264, 200, INK, 3, (236, 238, 240))
    chair(p, 192, 310, 160, INK, False, 6)
    for i, s in enumerate(("One chair. Black.", "Answers to \"Steve\".", "Last seen: walking.")):
        p.text(W / 2, 362 + i * 46, s, 38, INK, TYPE, "mm")
    out.append(p)
    p = paper(W, H, (252, 246, 228))
    p.text(W / 2, 66, "LUNCH", 70, ORANGE, PEN, "mm")
    for i, (a, b) in enumerate((("Mon", "Tomato soup"), ("Tue", "Fish, probably"), ("Wed", "Pasta"), ("Thu", "More pasta"), ("Fri", "Chef's surprise"))):
        p.text(34, 136 + i * 62, a, 38, RED, TYPE), p.text(108, 136 + i * 62, b, 38, INK, TYPE)
        p.line([(34, 166 + i * 62), (350, 166 + i * 62)], (214, 204, 184), 2)
    p.text(W / 2, 466, "Do not eat the fruit bowl.", 32, INK, TYPE, "mm")
    out.append(p)
    p = paper(W, H, (212, 46, 40))
    p.text(W / 2, 78, "FIRE DRILL", 74, (255, 255, 255), TYPE, "mm")
    p.box(24, 130, 336, 356, None, 0, (255, 252, 246))
    for i, s in enumerate(("1  Stand up.", "2  Walk, do not run.", "3  Meet outside.", "4  Furniture: you too.")):
        p.text(44, 182 + i * 62, s, 42, INK, TYPE, fit=300)
    p.arrow((120, 446), (270, 446), GREEN, 12)
    out.append(p)
    p = paper(W, H)
    p.text(W / 2, 60, "CLEANING ROTA", 48, GREEN, TYPE, "mm")
    table(p, 22, 98, 340, 340, ["", "1", "2", "3", "4"], [[n, "", "", "", ""] for n in ("Floors", "Windows", "Sinks", "Bins", "Dust")], 32, INK, TYPE, 0.36, None, 2)
    for r in range(5):
        for c in range(4):
            if (r * 7 + c * 3) % 4 != 1:
                x, y = 22 + 340 * (0.36 + 0.16 * c + 0.08), 98 + 340 / 6 * (r + 1.5)
                p.line([(x - 12, y), (x - 3, y + 10), (x + 14, y - 14)], BLUE, 5)
    p.text(W / 2, 474, "Please do not dust Kevin.", 32, INK, TYPE, "mm")
    out.append(p)
    p = paper(W, H, (250, 240, 170))
    p.text(W / 2, 70, "LEARN TO", 50, INK, TYPE, "mm"), p.text(W / 2, 130, "STAND STILL", 66, RED, TYPE, "mm")
    p.text(W / 2, 190, "8 easy lessons", 40, INK, TYPE, "mm")
    lamp(p, 130, 370, 150, INK, True, 5), plant(p, 262, 370, 140, GREEN, 5)
    for i in range(7):
        x = 10 + i * 54
        p.line([(x, 400), (x, 512)], (170, 160, 110), 2)
        if i in (2, 5):  # torn off
            p.d.rectangle([(x + 1) * K, 404 * K, (x + 53) * K, 512 * K], fill=(150, 118, 78))
        else:
            t = Image.new("RGBA", (104 * K, 40 * K), (0, 0, 0, 0))
            ImageDraw.Draw(t).text((52 * K, 20 * K), "555-HIDE", fill=INK, font=font(TYPE, 28), anchor="mm")
            t = t.rotate(90, expand=True)
            p.im.paste(t, (int((x + 7) * K), int(404 * K)), t)
    p.line([(0, 400), (384, 400)], (170, 160, 110), 2)
    out.append(p)
    p = paper(W, H)
    p.text(W / 2, 70, "LOST CAT", 80, INK, TYPE, "mm")
    p.box(50, 122, 284, 230, INK, 3, (226, 236, 244))
    cat(p, 186, 332, 170, INK, 6)
    p.text(W / 2, 396, "Orange. Very loud.", 40, INK, TYPE, "mm")
    p.text(W / 2, 446, "NOT a teddy bear.", 44, RED, TYPE, "mm")
    out.append(p)
    p = paper(W, H, (224, 238, 250))
    p.text(W / 2, 66, "RULES", 76, BLUE, TYPE, "mm")
    for i, s in enumerate(("No running.", "No shouting.", "No food in here.", "No standing in the", "corner pretending", "to be a plant.")):
        p.text(84 if i < 4 else 84, 146 + i * 56, s, 42, INK, TYPE)
        if i < 4:
            p.ring(50, 146 + i * 56, 18, 18, RED, 5), p.line([(38, 158 + i * 56), (62, 134 + i * 56)], RED, 5)
    out.append(p)
    p = paper(W, H)
    p.d.rectangle([0, 0, W * K, 110 * K], fill=(40, 96, 160))
    p.text(W / 2, 60, "THIS MONTH", 58, (255, 255, 255), TYPE, "mm")
    for i in range(35):
        x, y = 30 + (i % 7) * 48, 134 + (i // 7) * 70
        p.box(x, y, 42, 60, (170, 176, 186), 2)
        if i < 31:
            p.text(x + 21, y + 24, str(i + 1), 28, RED if i % 7 == 6 else INK, TYPE, "mm")
        if i in (9, 17, 24):
            p.ring(x + 21, y + 26, 26, 26, RED, 4)
    out.append(p)
    p = paper(W, H, (252, 252, 250))  # a child's picture
    p.d.rectangle([0, 380 * K, W * K, H * K], fill=(126, 196, 92))
    p.ring(320, 70, 34, 34, ORANGE, 12)
    p.box(70, 230, 170, 160, RED, 7), p.line([(54, 232), (155, 130), (256, 232)], BLUE, 8)
    p.box(130, 310, 44, 80, PURPLE, 6), p.box(88, 256, 36, 36, BLUE, 5)
    crate(p, 310, 396, 74, ORANGE, True, 6)
    p.text(W / 2, 456, "my box", 52, INK, PEN, "mm")
    out.append(p)
    return out


def lying():
    W, H = 512, 384
    out = []
    p = paper(W, H, (206, 238, 190))
    p.text(W / 2, 66, "SPORTS DAY", 78, GREEN, TYPE, "mm")
    for i, s in enumerate(("Sack race", "Egg and spoon", "Statue contest (3 hours)")):
        p.text(W / 2, 148 + i * 54, s, 46, INK, TYPE, "mm")
    p.text(W / 2, 336, "FRIDAY  -  on the field", 42, RED, TYPE, "mm")
    out.append(p)
    p = paper(W, H, (250, 206, 50))
    p.d.rectangle([14 * K, 14 * K, (W - 14) * K, (H - 14) * K], outline=INK, width=8 * K)
    p.text(W / 2, 92, "WAS IT HERE", 70, INK, TYPE, "mm"), p.text(W / 2, 164, "YESTERDAY?", 80, INK, TYPE, "mm")
    p.text(W / 2, 250, "If not: do not sit on it.", 46, INK, TYPE, "mm")
    p.text(W / 2, 316, "Tell a hunter.", 46, RED, TYPE, "mm")
    out.append(p)
    p = paper(W, H)
    p.text(W / 2, 48, "THINGS THAT MOVED", 50, BLUE, TYPE, "mm")
    p.line([(60, 90), (60, 330), (480, 330)], INK, 4)
    p.line([(70, 310), (150, 296), (220, 300), (300, 240), (370, 170), (460, 100)], RED, 7)
    for i, s in enumerate(("Mon", "Tue", "Wed", "Thu", "Fri")):
        p.text(100 + i * 86, 356, s, 32, INK, TYPE, "mm")
    out.append(p)
    p = paper(W, H)
    p.text(W / 2, 46, "FLOOR PLAN", 50, INK, TYPE, "mm")
    p.box(50, 86, 412, 270, INK, 5), p.line([(190, 86), (190, 240)], INK, 5), p.line([(190, 290), (190, 356)], INK, 5)
    p.line([(320, 200), (462, 200)], INK, 5), p.line([(320, 200), (320, 300)], INK, 5)
    for (x, y, c) in ((60, 96, SOFT[0]), (330, 96, SOFT[1]), (330, 212, SOFT[2])):
        p.d.rectangle([x * K, y * K, (x + 118) * K, (y + 92) * K], fill=c)
    p.ring(252, 170, 14, 14, RED, 8), p.text(200, 218, "you are here", 28, RED, TYPE, fit=112), p.text(204, 246, "(probably)", 26, INK, TYPE, fit=108)
    out.append(p)
    p = paper(W, H, (196, 52, 48))
    p.text(W / 2, 130, "QUIET", 130, (255, 255, 255), TYPE, "mm")
    p.text(W / 2, 240, "somebody is concentrating", 46, (255, 255, 255), TYPE, "mm")
    p.text(W / 2, 300, "on being a bookshelf", 46, (255, 236, 150), TYPE, "mm")
    out.append(p)
    p = paper(W, H, (250, 214, 226))
    p.text(W / 2, 70, "BAKE SALE", 84, PURPLE, TYPE, "mm")
    for i, c in enumerate((ORANGE, RED, (130, 84, 50))):
        x = 120 + i * 136
        p.line([(x - 40, 190), (x - 28, 260), (x + 28, 260), (x + 40, 190)], INK, 5)
        p.ring(x, 186, 46, 34, c, 14, 180, 360), p.line([(x - 46, 188), (x + 46, 188)], c, 12)
        p.ring(x, 142, 7, 7, RED, 8)
    p.text(W / 2, 326, "Tuesday, main hall", 48, INK, TYPE, "mm")
    out.append(p)
    p = paper(W, H, (252, 248, 232))
    p.d.rectangle([16 * K, 16 * K, (W - 16) * K, (H - 16) * K], outline=(190, 150, 60), width=6 * K)
    p.text(W / 2, 74, "EMPLOYEE OF THE MONTH", 50, (150, 110, 30), TYPE, "mm")
    plant(p, W / 2, 262, 150, GREEN, 6)
    p.text(W / 2, 300, "The plant in the corner", 44, INK, TYPE, "mm"), p.text(W / 2, 340, "never late, never moved", 34, INK, TYPE, "mm")
    out.append(p)
    p = paper(W, H)
    p.d.rectangle([0, 0, W * K, 84 * K], fill=(30, 110, 90))
    p.text(W / 2, 44, "BUS  42", 56, (255, 255, 255), TYPE, "mm")
    table(p, 26, 104, 460, 256, ["", "am", "am", "noon", "pm"],
          [["Town", "7:10", "8:40", "12:05", "4:30"], ["Park", "7:22", "8:52", "12:17", "4:42"], ["School", "7:31", "9:01", "12:26", "4:51"], ["Depot", "7:45", "9:15", "12:40", "5:05"]],
          34, INK, TYPE, 0.28, None, 2)
    out.append(p)
    return out


def sticky():
    S = 256
    cols = [(255, 232, 110), (150, 214, 250), (255, 168, 180), (176, 236, 150)]
    say = [["buy", "milk"], ["who moved", "the couch?"], ["the lamp", "BLINKED"], ["back at", "2:30"], None, ["don't sit", "on the", "red one"], ["call the", "printer", "guy"], ["I saw", "nothing"]]
    out = []
    for i, s in enumerate(say):
        p = paper(S, S, cols[i % 4])
        p.d.rectangle([0, 0, S * K, 34 * K], fill=tuple(int(c * 0.93) for c in cols[i % 4]))
        if s is None:
            p.ring(128, 136, 76, 76, INK, 7), p.ring(128, 144, 42, 34, INK, 7, 10, 170)
            for k in (-1, 1):
                p.ring(128 + k * 28, 114, 5, 8, INK, 8)
        else:
            for k, t in enumerate(s):
                p.text(S / 2, S / 2 + 12 + (k - (len(s) - 1) / 2) * 62, t, 54, INK, PEN, "mm", fit=224)
        out.append(p)
    return out


def notes():
    sheet = Image.new("RGB", (2048, 2048), (240, 238, 230))
    for i, p in enumerate(upright()):
        pin(p, (RED, BLUE, GREEN, ORANGE)[i % 4])
        sheet.paste(p.done(), ((i % 5) * 384, (i // 5) * 512))
    for i, p in enumerate(lying()):
        pin(p, (GREEN, RED, ORANGE, BLUE)[i % 4])
        sheet.paste(p.done(), ((i % 4) * 512, 1024 + (i // 4) * 384))
    for i, p in enumerate(sticky()):
        sheet.paste(p.done(), (i * 256, 1792))
    return sheet


# ------------------------------------------------------------------ the screens

def screens():
    W, H = 768, 432
    out = []

    def slide(a, b, title, col=(255, 255, 255)):
        p = Page(W, H, a)
        for y in range(H):
            t = y / H
            p.d.rectangle([0, y * K, W * K, (y + 1) * K], fill=tuple(int(a[c] + (b[c] - a[c]) * t) for c in range(3)))
        p.text(40, 62, title, 64, col, TYPE)
        p.d.rectangle([40 * K, 100 * K, 200 * K, 106 * K], fill=(255, 200, 60))
        return p

    p = slide((24, 54, 104), (10, 24, 52), "WELCOME")
    for i, s in enumerate(("Please sign in at the desk.", "Please do not stare at the furniture.", "It is shy.")):
        p.text(40, 160 + i * 64, s, 48, (222, 232, 246), TYPE)
    chair(p, 650, 404, 120, (255, 200, 60), False, 7)
    out.append(p)
    p = slide((20, 92, 84), (8, 40, 44), "TODAY")
    for i, (a, b) in enumerate((("09:00", "Count everything"), ("11:00", "Coffee"), ("13:00", "Count everything again"), ("15:00", "Explain the difference"))):
        p.text(40, 160 + i * 64, a, 48, (255, 210, 90), TYPE), p.text(180, 160 + i * 64, b, 48, (228, 246, 240), TYPE)
    out.append(p)
    p = slide((70, 34, 88), (28, 14, 44), "DID YOU KNOW?")
    for i, s in enumerate(("A crate weighs 18 kg.", "A crate that breathes", "weighs a bit more.")):
        p.text(40, 176 + i * 66, s, 54, (240, 226, 250), TYPE)
    crate(p, 640, 380, 130, (255, 190, 90), True, 7)
    out.append(p)
    p = slide((18, 22, 30), (6, 8, 14), "THINGS IN THIS BUILDING", (150, 255, 190))
    p.line([(60, 140), (60, 380), (720, 380)], (90, 120, 110), 4)
    for i in range(12):
        h = 60 + 70 * abs(math.sin(i * 1.3)) + i * 3 + (30 if i == 9 else 0)
        p.d.rectangle([(80 + i * 53) * K, (380 - h) * K, (116 + i * 53) * K, 378 * K], fill=(60, 220, 130) if i != 9 else (255, 90, 80))
    p.text(470, 132, "one too many", 36, (255, 120, 110), TYPE), p.arrow((566, 152), (572, 186), (255, 120, 110), 4)
    out.append(p)
    p = slide((24, 70, 130), (120, 170, 210), "WEATHER")
    p.ring(150, 240, 56, 56, (255, 210, 70), 30)
    p.text(270, 220, "18\u00b0", 120, (255, 255, 255), TYPE), p.text(440, 200, "Sunny, with a chance", 44, (236, 244, 252), TYPE, fit=300)
    p.text(440, 246, "of moving bushes", 40, (236, 244, 252), TYPE, fit=300)
    for i, s in enumerate(("Tue 17", "Wed 15", "Thu 19", "Fri 16")):
        p.text(60 + i * 180, 380, s, 44, (20, 40, 80), TYPE)
    out.append(p)
    for a, b, title, lines in (
            ((122, 34, 26), (54, 12, 14), "SPECIALS", (("Soup of the day", "2.50"), ("Soup of yesterday", "1.50"), ("Cheese toastie", "3.20"), ("Fruit (checked twice)", "0.80"))),
            ((30, 78, 52), (10, 36, 28), "HOT FOOD", (("Pasta bake", "3.40"), ("Fish and chips", "4.10"), ("Beans, just beans", "1.20"), ("Pie. Do not ask.", "2.90"))),
            ((34, 48, 72), (14, 20, 36), "DRINKS & CAKE", (("Tea", "1.00"), ("Coffee", "1.40"), ("Very still water", "0.90"), ("Carrot cake", "1.80")))):
        p = slide(a, b, title)
        for i, (n, c) in enumerate(lines):
            p.text(40, 162 + i * 62, n, 48, (255, 244, 226), TYPE), p.text(728, 162 + i * 62, c, 48, (255, 210, 90), TYPE, "rm")
        out.append(p)
    sheet = Image.new("RGB", (W * 2, H * 4))
    for i, p in enumerate(out):
        sheet.paste(p.done(), ((i % 2) * W, (i // 2) * H))
    return sheet


if __name__ == "__main__":
    for name, im in (("boards", boards()), ("notes", notes()), ("screens", screens())):
        path = os.path.join(ROOT, "art", name + ".png")
        im.save(path, optimize=True)
        print(name, im.size, os.path.getsize(path) // 1024, "KB")
