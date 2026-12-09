# Cuts hunter textures out of turntable reference frames (1080x1750, green-yellow gradient background).
# python tools/blender/prep_hunter_textures.py <frames_dir> <out_dir>
# Writes per hunter: <name>_head_front.png, _head_back.png, _head_side.png (right profile), an
# optional _logo.png, and <name>_info.json (head size in pixels + sampled clothing colours).
import json, os, sys
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

FR, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)

# Per hunter: source frames, a search window (x0, x1) for the head in each view, the head height in
# pixels (top of hair to chin, same scale in every frame), colour sample points and logo crop.
HUNTERS = {
	"hunter_tie": {
		"front": "c8f48062_t1.0.png", "back": "c8f48062_t0.0.png", "side": "c8f48062_t2.5.png",
		"win": {"front": (330, 610), "back": (420, 720), "side": (380, 660)},
		"head_px": 178,
		"samples": {"skin": (465, 175), "hair": (430, 60), "shirt": (330, 380), "tie": (430, 500),
			"pants": (380, 900), "shoes": (365, 1555)},
	},
	"hunter_tee": {
		"front": "6901f5c2_t1.0.png", "back": "6901f5c2_t0.0.png", "side": "6901f5c2_t2.5.png",
		"win": {"front": (330, 620), "back": (380, 680), "side": (380, 660)},
		"head_px": 182,
		"samples": {"skin": (470, 185), "hair": (430, 55), "shirt": (420, 330), "pants": (380, 950),
			"shoes": (420, 1540), "arm": (275, 450)},
		"logo": (362, 345, 585, 555), # x0, y0, x1, y1 in the front frame
	},
	"laststand": { # the Last Stand character: the lone armed prop turns into this person
		"front": "f4f9a1a2_t1.0.png", "back": "f4f9a1a2_t0.0.png", "side": "f4f9a1a2_t2.5.png",
		"win": {"front": (330, 640), "back": (420, 760), "side": (390, 720)},
		"head_px": 198,
		"samples": {"skin": (740, 560), "hair": (460, 75), "shirt": (470, 620), "pants": (430, 1150),
			"shoes": (380, 1555)},
		"logo": (335, 355, 605, 450),
	},
}


def load(name):
	return np.asarray(Image.open(os.path.join(FR, name)).convert("RGB")).astype(np.float32) / 255.0


def foreground(img):
	"""True where the pixel differs from the smooth studio gradient. The background is estimated per row
	by blending the mean colour of the left and right margins (the person never reaches them)."""
	h, w, _ = img.shape
	left = img[:, 20:200].mean(1)
	right = img[:, w - 200:w - 20].mean(1)
	t = np.linspace(0.0, 1.0, w)[None, :, None]
	bg = left[:, None, :] * (1 - t) + right[:, None, :] * t
	diff = np.abs(img - bg).max(-1)
	fg = diff > 0.2
	# clean specks: keep pixels with enough foreground neighbours
	pad = np.pad(fg, 2)
	cnt = sum(pad[2 + dy:h + 2 + dy, 2 + dx:w + 2 + dx] for dy in range(-2, 3) for dx in range(-2, 3))
	fg = fg & (cnt >= 13)
	# erode 4 px: drops the light halo the source video leaves around the silhouette
	for _ in range(4):
		p1 = np.pad(fg, 1)
		fg = fg & p1[:-2, 1:-1] & p1[2:, 1:-1] & p1[1:-1, :-2] & p1[1:-1, 2:]
	return fg


def fill_background(crop, mask, iters=80):
	"""Bleeds foreground colours outward over background pixels so edges have no green fringe."""
	c = crop.copy()
	m = mask.copy()
	h, w = m.shape
	for _ in range(iters):
		if m.all():
			break
		cp = np.pad(c, ((1, 1), (1, 1), (0, 0)))
		mp = np.pad(m, 1)
		acc = np.zeros_like(c)
		cnt = np.zeros(m.shape, np.float32)
		for dy in (-1, 0, 1):
			for dx in (-1, 0, 1):
				if dy == 0 and dx == 0:
					continue
				sm = mp[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx]
				acc += cp[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx] * sm[..., None]
				cnt += sm
		grow = (~m) & (cnt > 0)
		c[grow] = acc[grow] / cnt[grow][:, None]
		m = m | grow
	return c


def head_crop(img, win, head_px):
	fg = foreground(img)
	x0, x1 = win
	region = fg[:, x0:x1]
	rows = np.where(region[:400].sum(1) > 6)[0]
	top = max(0, int(rows[0]) - 4) # give back the 4 px the halo erosion took
	band = region[top:top + head_px]
	cols = np.where(band.sum(0) > 4)[0]
	l, r = x0 + int(cols[0]) - 4, x0 + int(cols[-1]) + 5
	crop = img[top:top + head_px, l:r]
	mask = fg[top:top + head_px, l:r]
	filled = fill_background(crop, mask)
	# soften the filled background: blur it strongly so the corners read as smooth hair/skin tones
	im = Image.fromarray((filled * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))
	blurred = np.asarray(im).astype(np.float32) / 255.0
	soft = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))) / 255.0
	out = filled * soft[..., None] + blurred * (1 - soft[..., None])
	return out, (l, top, r, top + head_px)


def sample(img, p, rad=6):
	x, y = p
	return [round(float(v), 4) for v in img[y - rad:y + rad, x - rad:x + rad].reshape(-1, 3).mean(0)]


def save(arr, path, size=None):
	im = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8))
	if size:
		im = im.resize(size, Image.LANCZOS)
	im.save(path)


for name, h in HUNTERS.items():
	info = {"head_px": h["head_px"], "boxes": {}, "colors": {}}
	imgs = {v: load(h[v]) for v in ("front", "back", "side")}
	for view in ("front", "back", "side"):
		crop, box = head_crop(imgs[view], h["win"][view], h["head_px"])
		info["boxes"][view] = box
		# 2x upscale + gentle sharpen/contrast: the video frames are soft
		im = Image.fromarray((np.clip(crop, 0, 1) * 255).astype(np.uint8))
		im = im.resize((im.width * 2, im.height * 2), Image.LANCZOS)
		im = im.filter(ImageFilter.UnsharpMask(radius=2.5, percent=110, threshold=2))
		im = ImageEnhance.Contrast(im).enhance(1.08)
		im.save(os.path.join(OUT, "%s_head_%s.png" % (name, view)))
	for k, p in h["samples"].items():
		info["colors"][k] = sample(imgs["front"], p)
	if "logo" in h:
		x0, y0, x1, y1 = h["logo"]
		save(imgs["front"][y0:y1, x0:x1], os.path.join(OUT, name + "_logo.png"))
		info["logo_px"] = [x1 - x0, y1 - y0]
	with open(os.path.join(OUT, name + "_info.json"), "w") as f:
		json.dump(info, f, indent=1)
	print(name, info["boxes"], info["colors"])
