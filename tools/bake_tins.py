"""Draws the tins' labels (1.23.0): tools/blender/tins/labels.png, six strips of 1024 x 341.3, each twice round
a tin, and tin.png, the bare metal. Then tools/blender/make_tins.py builds assets/props/can_stack.glb from them.
python tools/bake_tins.py"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

from bake_boards import K, PEN, TYPE, Page

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender", "tins")
W, H = 512, 2048 / 6
CREAM = (252, 246, 230)


def oval(p, x, y, rx, ry, fill, edge=None, lw=3):
    p.d.ellipse([(x - rx) * K, (y - ry) * K, (x + rx) * K, (y + ry) * K], fill=fill, outline=edge, width=int(lw * K))


def peas(p, x, y):
    p.d.pieslice([(x - 92) * K, (y - 62) * K, (x + 92) * K, (y + 62) * K], 0, 180, fill=(70, 140, 50))
    for i in range(5):
        oval(p, x - 60 + i * 30, y - 2 - 8 * math.cos((i - 2) * 0.8), 20, 20, (150, 208, 84), (64, 126, 44))
        oval(p, x - 66 + i * 30, y - 9 - 8 * math.cos((i - 2) * 0.8), 5, 5, (224, 246, 180))


def beans(p, x, y):
    for i, (dx, dy) in enumerate(((-50, 8), (-8, -22), (40, 4), (-18, 26), (28, 34))):
        oval(p, x + dx, y + dy, 33, 21, (196, 92, 42), (120, 48, 24))
        oval(p, x + dx - 10, y + dy - 8, 9, 5, (244, 176, 120))


def corn(p, x, y):
    oval(p, x, y, 40, 66, (250, 206, 58), (190, 132, 24))
    for r in range(-4, 5):
        for c in range(-2, 3):
            if (c * 15 / 36) ** 2 + (r * 13 / 60) ** 2 < 0.9:
                oval(p, x + c * 15, y + r * 13, 6, 5, (255, 228, 120))
    for s in (-1, 1):
        p.d.polygon([((x + s * 18) * K, (y + 68) * K), ((x + s * 72) * K, (y - 22) * K), ((x + s * 34) * K, (y + 8) * K)], fill=(84, 152, 58))


def tomato(p, x, y):
    oval(p, x, y + 6, 66, 58, (222, 48, 34), (146, 22, 20))
    oval(p, x - 26, y - 14, 13, 9, (255, 168, 150))
    for a in range(5):
        t = -math.pi / 2 + (a - 2) * 0.62
        p.d.polygon([((x - 6) * K, (y - 44) * K), ((x + 6) * K, (y - 44) * K), ((x + math.cos(t) * 46) * K, (y - 44 - math.sin(t) * -14 + 10) * K)], fill=(58, 130, 48))
    p.d.line([(x * K, (y - 44) * K), ((x + 6) * K, (y - 70) * K)], fill=(58, 130, 48), width=8 * K)


def soup(p, x, y):
    for i in range(3):
        p.line([(x - 34 + i * 34, y - 34), (x - 26 + i * 34, y - 50), (x - 40 + i * 34, y - 64), (x - 32 + i * 34, y - 80)], (170, 176, 190), 5, 0)
    p.d.pieslice([(x - 84) * K, (y - 76) * K, (x + 84) * K, (y + 74) * K], 0, 180, fill=(250, 250, 250), outline=(60, 84, 140), width=3 * K)
    oval(p, x, y, 84, 20, (234, 132, 44), (60, 84, 140))


def peach(p, x, y):
    oval(p, x, y + 4, 64, 62, (252, 168, 96), (206, 92, 60))
    p.d.pieslice([(x - 62) * K, (y - 56) * K, (x + 62) * K, (y + 64) * K], 300, 60, fill=(246, 118, 92))
    p.line([(x + 4, y - 56), (x - 12, y - 8), (x + 2, y + 62)], (206, 92, 60), 4, 0)
    p.d.polygon([(x * K, (y - 54) * K), ((x + 58) * K, (y - 82) * K), ((x + 30) * K, (y - 44) * K)], fill=(84, 152, 58))


# name, small print, ground, band, picture
LABELS = [
    ("PEAS & QUIET", "best left alone", (44, 118, 62), (236, 226, 120), peas),
    ("HIDDEN BEANS", "you will never find them", (222, 108, 34), (90, 42, 26), beans),
    ("SWEET CORNER", "golden corn, sits still", (250, 196, 40), (38, 92, 60), corn),
    ("TOMATO", "just a tomato. Honest.", (206, 38, 34), (250, 240, 214), tomato),
    ("STILL SOUP", "has not moved since 1998", (36, 84, 160), (250, 206, 70), soup),
    ("PEACHES", "soft, sweet, very quiet", (232, 96, 108), (255, 232, 196), peach),
]


def strip(name, small, ground, band, picture):
    p = Page(W * 2, int(math.ceil(H)), ground)
    for side in range(2):
        x0 = side * W
        for y, h in ((0, 22), (H - 22, 23)):
            p.d.rectangle([x0 * K, y * K, (x0 + W) * K, (y + h) * K], fill=band)
        p.d.rectangle([x0 * K, 30 * K, (x0 + W) * K, 34 * K], fill=band)
        p.d.rectangle([x0 * K, (H - 34) * K, (x0 + W) * K, (H - 30) * K], fill=band)
        oval(p, x0 + W / 2, 112, 132, 74, CREAM, band, 5)
        picture(p, x0 + W / 2, 116)
        p.d.rectangle([x0 * K, 196 * K, (x0 + W) * K, 272 * K], fill=CREAM)
        p.text(x0 + W / 2, 235, name, 78, ground if sum(ground) < 450 else band, TYPE, "mm", fit=430)
        p.text(x0 + W / 2, 290, small, 25, CREAM if sum(ground) < 450 else band, TYPE, "mm")
        for s in (-1, 1):
            p.text(x0 + W / 2 + s * 206, 112, "NET 400 g", 24, CREAM if sum(ground) < 450 else band, TYPE, "mm")
    return p


def metal():
    s = 256
    im = Image.new("RGB", (s * 4, s * 4), (176, 178, 180))
    d = ImageDraw.Draw(im)
    c = s * 2
    for r, v in ((500, 150), (488, 206), (470, 140), (452, 188), (360, 150), (350, 208), (338, 182), (250, 152), (242, 206), (230, 184)):
        d.ellipse([c - r, c - r, c + r, c + r], fill=(v, v + 1, v + 3))
    d.rounded_rectangle([c - 60, c - 190, c + 60, c - 20], 56, fill=(206, 208, 210), outline=(128, 130, 132), width=8) # the ring pull
    d.ellipse([c - 34, c - 176, c + 34, c - 108], fill=(150, 152, 154), outline=(120, 122, 124), width=6)
    d.ellipse([c - 14, c - 62, c + 14, c - 34], fill=(140, 142, 144))
    return im.filter(ImageFilter.GaussianBlur(2)).resize((s, s), Image.LANCZOS)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGB", (1024, 2048))
    for i, l in enumerate(LABELS):
        y0, y1 = round(i * H), round((i + 1) * H)
        sheet.paste(strip(*l).done().resize((1024, y1 - y0), Image.LANCZOS), (0, y0))
    sheet.save(os.path.join(OUT, "labels.png"), optimize=True)
    metal().save(os.path.join(OUT, "tin.png"), optimize=True)
    print("labels", sheet.size)
