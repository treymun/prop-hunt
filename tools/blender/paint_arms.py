# Step 2 of the first-person arms: paints the skin of one look (tee, tie or laststand).
#   blender -b --python paint_arms.py -- WORKDIR LOOK OUTDIR
import bpy, bmesh, sys, os, time, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arm_shape as A
import hand_shape as H
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
WORK, LOOK, DST = args[0].rstrip("/") + "/", args[1], args[2].rstrip("/") + "/"
t0 = time.time()
say = lambda *a: print("PAINT", round(time.time() - t0), "s", *a, flush=True)
# sRGB skin of each look (sampled from the people), how hairy, how freckled, the hair's colour
LOOKS = {
	"tee": dict(skin=(214, 163, 137), hair=0.5, hair_col=(0.62, 0.44, 0.24), freckles=0.7),
	"tie": dict(skin=(205, 152, 124), hair=0.8, hair_col=(0.16, 0.10, 0.07), freckles=0.15),
	"laststand": dict(skin=(198, 146, 118), hair=1.0, hair_col=(0.12, 0.08, 0.06), freckles=0.2),
}
K = LOOKS[LOOK]


def smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


lin = lambda v: np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)
srgb = lambda v: np.where(v <= 0.0031308, v * 12.92, 1.055 * np.clip(v, 1e-9, None) ** (1 / 2.4) - 0.055)
rng = np.random.default_rng(5)
g0 = H.gauss


def waves(X, freq, n=8, seed=0):
	"""Soft blotches with about `freq` of them per metre."""
	r = np.random.default_rng(seed)
	d = r.normal(size=(n, 3))
	d = d / np.linalg.norm(d, axis=1, keepdims=True) * freq * 2 * math.pi * r.uniform(0.6, 1.5, (n, 1))
	return np.sin(X @ d.T + r.uniform(0, 6.28, n)).sum(1) / math.sqrt(n / 2)


class Cells:
	"""Points sorted into small cubes, to find the ones near a place quickly."""

	def __init__(self, P, size):
		self.lo, self.size = P.min(0) - size * 6, size
		self.n = np.ceil((P.max(0) - self.lo) / size).astype(np.int64) + 8
		code = self.code(np.floor((P - self.lo) / size).astype(np.int64))
		self.order = np.argsort(code)
		self.sorted = code[self.order]

	def code(self, i):
		return (i[..., 0] * self.n[1] + i[..., 1]) * self.n[2] + i[..., 2]

	def near(self, Q, r):
		"""(which of Q, which point) for all points within `r` cubes."""
		a = np.arange(-r, r + 1)
		o = np.stack(np.meshgrid(a, a, a, indexing="ij"), -1).reshape(-1, 3)
		c = self.code(np.floor((Q - self.lo) / self.size).astype(np.int64)[:, None] + o[None])
		s, e = np.searchsorted(self.sorted, c.ravel(), "left"), np.searchsorted(self.sorted, c.ravel(), "right")
		n = e - s
		q = np.repeat(np.repeat(np.arange(len(Q)), len(o)), n)
		start = np.repeat(s - np.concatenate(([0], np.cumsum(n)[:-1])), n)
		return q, self.order[start + np.arange(n.sum())]


def worley(P):
	"""Distance to the second nearest random point less that to the nearest (0 on the borders between cells)."""
	out = np.empty(len(P), np.float32)
	nb = [(a, b, c) for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1)]
	for s in range(0, len(P), 400000):
		q = P[s:s + 400000]
		i = np.floor(q).astype(np.int64)
		f = (q - i).astype(np.float32)
		d1, d2 = np.full(len(q), 9.0, np.float32), np.full(len(q), 9.0, np.float32)
		for o in nb:
			j = i + np.array(o)
			h = (j[:, 0] * 73856093) ^ (j[:, 1] * 19349663) ^ (j[:, 2] * 83492791)
			r = np.zeros(len(q), np.float32)
			for k_ in range(3):
				h = (h * 1103515245 + 12345) & 0x7FFFFFFF
				r += (o[k_] + (h >> 8) % 4096 / 4096.0 - f[:, k_]).astype(np.float32) ** 2
			d = np.sqrt(r)
			d2 = np.where(d < d1, d1, np.minimum(d2, d))
			d1 = np.minimum(d1, d)
		out[s:s + 400000] = d2 - d1
	return out


# ------------------------------------------------------------------ the skin, worked out where each texel lies on the arm
pos = np.load(WORK + "arm_pos.npy")
nrm = np.load(WORK + "arm_normal.npy")
wnr = np.load(WORK + "arm_wnormal.npy")
ao = np.load(WORK + "arm_ao.npy")[..., 0]
SZ = pos.shape[0]
ok = np.abs(pos).sum(-1) > 1e-6
X = pos[ok].astype(np.float64)
NW = wnr[ok].astype(np.float64) * 2 - 1
NW /= np.linalg.norm(NW, axis=1, keepdims=True) + 1e-9
who, off = H.closest_finger(X)
fin = smooth(0.006, 0.001, off) # 1 = on a finger
col = lambda m, rgb: 1 + m[:, None] * (np.array(rgb) - 1)
k = np.ones((len(X), 3))
rough = np.full(len(X), 0.53)
height = np.zeros(len(X)) # extra relief in metres
palm = smooth(0.15, -0.45, NW[:, 2]) * smooth(-0.030, 0.030, X[:, 1]) # the inside of the hand
inner = smooth(0.2, -0.6, NW[:, 2]) * smooth(0.020, -0.050, X[:, 1]) # the paler inside of the forearm
k *= col(palm, (1.08, 0.90, 0.86))
k *= col(inner, (1.07, 1.06, 1.05))
k *= col(1 - np.maximum(palm, inner), (0.97, 0.95, 0.93))
for fr, am, sd in ((28, 0.032, 1), (75, 0.026, 2), (190, 0.018, 3), (430, 0.010, 4)): # nobody's skin is one colour
	n = waves(X, fr, 9, sd)
	k *= 1 + n[:, None] * am * np.array((0.55, 1.15, 1.20))
# blood under the skin: knuckles, fingertips, the side of the palm
for fi, f in enumerate(H.NAMES):
	pts, frm = H.chain(f)
	rad = H.radii(f)
	mine = (who == fi).astype(float)
	for j in (0, 1, 2):
		d = np.linalg.norm(X - pts[j], axis=1)
		up = (X - pts[j]) @ frm[j][:, 2]
		k *= col(g0(d, rad[j] * (1.5 if j else 1.35)) * smooth(0.0, rad[j] * 0.7, up) * (0.75 if j else 0.55), (1.00, 0.80, 0.77))
		if j:
			n = H.unit(frm[j - 1][:, 1] + frm[j][:, 1])
			al = (X - pts[j]) @ n
			k *= col(mine * g0(al, 0.0009) * smooth(0.2, -0.6, up / rad[j]) * 0.65, (0.82, 0.64, 0.60))
			for o_ in (-0.0039, -0.0021, 0.0, 0.0021, 0.0041):
				k *= col(mine * g0(al - o_, 0.0006) * smooth(0.4, 1.0, up / rad[j]) * 0.30, (0.84, 0.70, 0.66))
	tip = np.linalg.norm(X - (pts[3] - frm[2][:, 1] * rad[3]), axis=1)
	k *= col(mine * g0(tip, rad[3] * 1.5) * 0.8, (1.04, 0.84, 0.81))
	u, v, w = H.nail_uv(X, f)
	e = H.nail_edge(u, v)
	on = mine * (np.abs(w) < 0.0011) * np.clip(e / 0.05 + 0.6, 0, 1)
	fold = mine * (np.abs(w) < 0.0030) * g0(e + 0.07, 0.07) * (v < 0.8)
	k *= col(fold * 0.7, (0.86, 0.64, 0.60))
	nail = np.array((1.08, 0.94, 0.93)) * np.ones((len(X), 3))
	nail *= 1 + 0.03 * np.sin(u * 34)[:, None] # fine ridges along it
	nail *= col(g0(v + 1.0, 0.42) * smooth(0.95, 0.3, np.abs(u)), (1.08, 1.20, 1.22))
	nail *= col(smooth(0.66, 0.80, v), (1.08, 1.32, 1.34))
	k = k * (1 - on[:, None]) + nail * on[:, None]
	rough = rough * (1 - on) + 0.27 * on
	fin = np.maximum(fin, on * 0) * (1 - on) # no pores on a nail
	height[on > 0.5] = 0
	NAIL = on if fi == 0 else np.maximum(NAIL, on)
k *= col(A.palm_lines(X), (0.80, 0.62, 0.57))
# veins: blue-green, deep in the skin
vd = A.vein_dist(X)
top = smooth(0.15, 0.6, NW[:, 2]) * smooth(0.088, 0.070, X[:, 1]) * smooth(-0.19, -0.08, X[:, 1])
k *= col(top * g0(vd, 0.0030) * 0.55, (0.84, 0.96, 1.02))
wrist = smooth(-0.1, -0.7, NW[:, 2]) * smooth(0.004, -0.012, X[:, 1]) * smooth(-0.11, -0.05, X[:, 1])
for x0, wob, ph in ((-0.0145, 0.0030, 0.4), (0.0060, 0.0036, 2.0), (0.0015, 0.0022, 4.0)):
	k *= col(wrist * g0(X[:, 0] - x0 - wob * np.sin(X[:, 1] * 62 + ph), 0.0016) * 0.6, (0.82, 0.95, 1.06))
# freckles and a mole or two
arm = smooth(0.06, 0.0, X[:, 1]) * smooth(-0.5, 0.3, NW[:, 2])
n_f = int(260 * K["freckles"]) + 14
pick = X[rng.choice(len(X), n_f, p=(arm + 0.02) / (arm + 0.02).sum())]
spot = np.zeros(len(X))
GRID = Cells(X, 0.0007)
for q, si in zip(pick, rng.uniform(0.0005, 0.0011, n_f)):
	i = GRID.near(q[None], 4)[1]
	spot[i] = np.maximum(spot[i], g0(np.linalg.norm(X[i] - q, axis=1), si))
k *= col(spot * 0.55, (0.80, 0.66, 0.56))
# --- relief: the fine cells of skin, finer folds over the knuckles, and pores
groove = 1 - smooth(0.0, 0.24, worley(X / 0.00135))
say("skin cells")
amount = (0.55 + 0.45 * smooth(0.2, 0.7, NW[:, 2])) * (1 - NAIL) * (1 - 0.5 * palm)
height -= groove * 0.000050 * amount
k *= 1 - (groove * 0.055 * amount)[:, None]
rough += groove * 0.05 * amount + waves(X, 160, 8, 9) * 0.02 - palm * 0.03
# the ridges of palm and fingertips
ridge = np.sin((X[:, 1] * 1.0 + 0.35 * X[:, 0] + 0.0016 * np.sin(X[:, 0] * 260)) * 2 * math.pi / 0.00085)
height += ridge * 0.0000022 * smooth(-0.15, -0.6, NW[:, 2]) * palm * (1 - NAIL)
# --- hairs: short dark strokes along the forearm, a few on the back of the hand
hair = np.zeros(len(X))
if K["hair"] > 0:
	zone = smooth(0.030, -0.04, X[:, 1]) * smooth(-0.35, 0.35, NW[:, 2]) + 0.22 * smooth(0.2, 0.8, NW[:, 2]) * smooth(0.075, 0.05, X[:, 1]) * smooth(0.0, 0.02, X[:, 1])
	zone *= (X[:, 1] > -0.24)
	roots = rng.choice(len(X), int(2300 * K["hair"]), p=zone / zone.sum())
	strokes, fade = [], []
	for r0 in roots:
		p0, n0 = X[r0], NW[r0]
		dr = np.array((0.75 * np.sign(X[r0, 0] + 0.004) + rng.normal(0, 0.35), -1.0 + rng.normal(0, 0.3), rng.normal(0, 0.2))) # lies towards the elbow's outer side
		dr[1] = -dr[1] * 1.0 # towards the hand
		dr -= n0 * (dr @ n0)
		dr /= np.linalg.norm(dr)
		ln = rng.uniform(0.005, 0.011)
		bend = np.cross(n0, dr) * rng.normal(0, 0.25)
		ts = np.linspace(0, 1, 26)
		st = p0 + dr * (ts * ln)[:, None] + bend * (ts ** 2 * ln)[:, None]
		strokes.append(st)
		fade.append(1 - 0.75 * ts)
	strokes, fade = np.concatenate(strokes), np.concatenate(fade)
	for a in range(0, len(strokes), 4000):
		who_, idx_ = GRID.near(strokes[a:a + 4000], 1)
		dist = np.linalg.norm(X[idx_] - strokes[a + who_], axis=1)
		np.maximum.at(hair, idx_, (1 - smooth(0.00010, 0.00028, dist)) * fade[a + who_])
	say("hairs", len(roots))
base = lin(np.array(K["skin"]) / 255.0) * np.array((0.73, 0.77, 0.81))
# The game lights the hands mostly with flat light from all round: what a photo gets from its lamp has to be painted.
tone = waves(X, 22, 8, 21) * 0.5 + waves(X, 55, 8, 22) * 0.5
k = k ** 1.5 * (1 + tone[:, None] * 0.050 * np.array((0.6, 1.2, 1.3)))
rgb = base * k
rgb = rgb * (1 - hair[:, None] * 0.62) + np.array(K["hair_col"]) ** 2.2 * hair[:, None] * 0.62
a_ = ao[ok]
rgb *= (0.45 + 0.55 * np.clip(a_, 0, 1) ** 1.3)[:, None]
rgb *= col(1 - smooth(0.0, 0.9, a_), (0.80, 0.56, 0.52)) # light that reached a fold has been through skin: red, not grey


def fill(img, good, steps):
	"""Bleed past the edges of the UV islands."""
	img, good = img.copy(), good.copy()
	for _ in range(steps):
		acc, cnt = np.zeros_like(img), np.zeros(good.shape + (1,), np.float32)
		for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
			o = np.roll(good, (dy, dx), (0, 1))
			acc += np.roll(img, (dy, dx), (0, 1)) * o[..., None]
			cnt += o[..., None]
		new = ~good & (cnt[..., 0] > 0)
		img[new] = (acc / np.maximum(cnt, 1))[new]
		good |= new
	return img, good


# relief -> the normal map: slope of `height` along the picture's two directions
hm = np.zeros((SZ, SZ, 1), np.float64)
hm[ok] = height[:, None]
P3 = pos.astype(np.float64)
dh = [np.zeros((SZ, SZ)), np.zeros((SZ, SZ))]
for a, ax in ((0, 1), (1, 0)): # u = columns, v = rows (row 0 is the bottom in Blender)
	f, b = np.roll(ok, -1, ax) & ok, np.roll(ok, 1, ax) & ok
	both = f & b
	dp = np.linalg.norm(np.roll(P3, -1, ax) - np.roll(P3, 1, ax), axis=-1)
	s_ = (np.roll(hm[..., 0], -1, ax) - np.roll(hm[..., 0], 1, ax)) / np.maximum(dp, 1e-5)
	dh[a] = np.where(both & (dp < 0.004), s_, 0)
N = nrm.astype(np.float64) * 2 - 1
N[..., 0] -= dh[0] * 1.8
N[..., 1] -= dh[1] * 1.8
N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
N[~ok] = (0, 0, 1)


def image(name, data, good, noncolor=False, file_format="PNG"):
	im, g2 = fill(data.astype(np.float32), good, 10)
	im[~g2] = data[good].mean(0)
	out = bpy.data.images.new(name, SZ, SZ, is_data=noncolor)
	out.pixels.foreach_set(np.concatenate([np.clip(im, 0, 1), np.ones((SZ, SZ, 1), np.float32)], -1).ravel())
	out.filepath_raw = DST + name + (".png" if file_format == "PNG" else ".jpg")
	out.file_format = file_format
	out.save()
	return out


full = np.zeros((SZ, SZ, 3), np.float32)
full[ok] = srgb(np.clip(rgb, 0, 1))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.image_settings.quality = 95
image("skin_%s" % LOOK, full, ok, file_format="JPEG")
if LOOK == "tee": # one relief for all three
	image("skin_normal", N * 0.5 + 0.5, ok, True)
orm = np.zeros((SZ, SZ, 3), np.float32)
orm[ok] = np.stack([a_, np.clip(rough, 0.05, 1), hair * 0], -1)
if LOOK == "tee":
	image("skin_orm", orm, ok, True, "JPEG")
say("painted")
