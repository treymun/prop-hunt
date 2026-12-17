# Clangor icon: a kraft card with masking tape, a marker "C" in ink and a red marker swoosh (the main menu's look).
# Run: python tools/icon/make_icon.py . assets/icon.png assets/icon.ico  (needs Pillow; also writes assets/icon_512.png: delete it)
import sys, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
root, out_png, out_ico = sys.argv[1], sys.argv[2], sys.argv[3]
S = 1024
c = lambda r, g, b, a=1.0: (int(r * 255), int(g * 255), int(b * 255), int(a * 255))
KRAFT, KRAFT_DARK, INK, RED, TAPE = c(.74, .58, .39), c(.4, .3, .2), c(.13, .11, .1), c(.8, .14, .1), c(.93, .87, .68, .92)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
# shadow
sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(sh).rounded_rectangle([90, 110, S - 70, S - 50], 120, fill=(0, 0, 0, 110))
img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(24)))
card = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(card)
d.rounded_rectangle([70, 70, S - 70, S - 70], 120, fill=KRAFT, outline=KRAFT_DARK, width=10)
# paper fibres
import random
random.seed(7)
for _ in range(260):
    x, y = random.randint(90, S - 90), random.randint(90, S - 90)
    l = random.randint(6, 22)
    a = random.uniform(0, math.pi)
    d.line([x, y, x + l * math.cos(a), y + l * math.sin(a)], fill=(110, 80, 50, random.randint(14, 34)), width=2)
img.alpha_composite(card)
d = ImageDraw.Draw(img)
# red swoosh under the letter
sw = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ds = ImageDraw.Draw(sw)
for i in range(0, 801):
    t = i / 800
    x = 250 + t * 540
    y = 845 - 95 * t + 28 * math.sin(t * math.pi)
    r = 34 - 12 * t
    ds.ellipse([x - r, y - r, x + r, y + r], fill=RED)
img.alpha_composite(sw)
# the C
f = ImageFont.truetype(root + "/assets/fonts/PermanentMarker-Regular.ttf", 640)
txt = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dt = ImageDraw.Draw(txt)
bb = dt.textbbox((0, 0), "C", font=f)
w, h = bb[2] - bb[0], bb[3] - bb[1]
dt.text(((S - w) / 2 - bb[0], (S - h) / 2 - bb[1] - 60), "C", font=f, fill=INK, stroke_width=6, stroke_fill=INK)
txt = txt.rotate(-4, center=(S / 2, S / 2), resample=Image.BICUBIC)
ib = txt.getbbox()
img.alpha_composite(txt, (int(S / 2 - (ib[0] + ib[2]) / 2), int(470 - (ib[1] + ib[3]) / 2)))
# masking tape on the top corners
for cx, ang in ((180, 38), (S - 180, -38)):
    tp = Image.new("RGBA", (300, 92), TAPE)
    ImageDraw.Draw(tp).rectangle([0, 0, 299, 91], outline=(200, 185, 140, 160), width=3)
    tp = tp.rotate(ang, expand=True, resample=Image.BICUBIC)
    img.alpha_composite(tp, (int(cx - tp.width / 2), int(150 - tp.height / 2)))
img.resize((256, 256), Image.LANCZOS).save(out_png)
img.save(out_ico, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
img.resize((512, 512), Image.LANCZOS).save(out_png.replace(".png", "_512.png"))
