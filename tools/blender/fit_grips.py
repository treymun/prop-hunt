# Step 2 of the hands (1.23.0): closes the fingers of the hand from hand_shape.py round the three guns, the
# magazine, the bolt, the charging handle and a grenade until they touch, and writes the result as code.
#   blender -b --python tools/blender/fit_grips.py -- WORKDIR [only,these] [preview]
# Reads assets/guns/*.glb and WORKDIR/hand.npz. Writes WORKDIR/grips.json (add_hands.py and
# tools/blender/write_poses.py read it) and, with "preview", pictures of every grip.
#
# Everything here is in gun space with Blender's axes: muzzle = +Y, up = +Z, the shooter's right = +X.
# A left hand is solved as a right hand on the mirrored gun.
import bpy, sys, os, json, math, random
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hand_shape as H

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0].rstrip("/") + "/"
ONLY = [a for a in args[1:] if a != "preview"]
SCALE = 1.14 # the guns are drawn a good third over real size; the hands follow them part of the way
ROOT = os.path.dirname(os.path.dirname(HERE))


def R(yaw, pitch, roll):
	"""Hand turned from "fingers forward, back of the hand up": yaw left, pitch up, roll (right side down)."""
	return H.rot((0, 0, 1), yaw) @ H.rot((1, 0, 0), pitch) @ H.rot((0, 1, 0), roll)


def load(path, want=None, skip=None):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=path)
	V, T = [], []
	for o in bpy.data.objects:
		if o.type != "MESH" or (want and o.name != want) or o.name == skip:
			continue
		b = len(V)
		V += [tuple(o.matrix_world @ v.co) for v in o.data.vertices]
		o.data.calc_loop_triangles()
		T += [tuple(b + i for i in t.vertices) for t in o.data.loop_triangles]
	return np.array(V), T


def ball(r, c=(0, 0, 0), n=20):
	V, T = [], []
	for i in range(n + 1):
		for j in range(2 * n):
			a, b = math.pi * i / n, math.pi * j / n
			V.append((c[0] + r * math.sin(a) * math.cos(b), c[1] + r * math.sin(a) * math.sin(b), c[2] + r * math.cos(a)))
	for i in range(n):
		for j in range(2 * n):
			a, b = i * 2 * n + j, i * 2 * n + (j + 1) % (2 * n)
			T += [(a, b, a + 2 * n), (b, b + 2 * n, a + 2 * n)]
	return np.array(V), T


TAU = 2.0 * math.pi
KNOB = (0.065, -0.034, 0.0095) # weapons.gd BOLT_KNOB
THINGS = {
	"ak": lambda: load(ROOT + "/assets/guns/ak47.glb"),
	"mag": lambda: load(ROOT + "/assets/guns/ak47.glb", "Mag"),
	"shotgun": lambda: load(ROOT + "/assets/guns/shotgun.glb"),
	"sniper": lambda: load(ROOT + "/assets/guns/sniper.glb"),
	"knob": lambda: ball(0.0128, KNOB), # the end of the rifle's bolt handle
	"ball": lambda: ball(0.040),
	"pistol": lambda: load(ROOT + "/assets/guns/pistol.glb"),
	"pistolmag": lambda: load(ROOT + "/assets/guns/pistol.glb", "Mag"),
	"pistolhand": lambda: with_hand(load(ROOT + "/assets/guns/pistol.glb"), "pistol_right"), # the left hand closes round the right one
	"smg": lambda: load(ROOT + "/assets/guns/smg.glb"),
	"smgmag": lambda: load(ROOT + "/assets/guns/smg.glb", "Mag"),
	"shell": lambda: rod(0.0125, 0.075),
	"magnumhand": lambda: with_hand(load(ROOT + "/assets/guns/magnum.glb"), "magnum_right"),
	"raygunhand": lambda: with_hand(load(ROOT + "/assets/guns/raygun.glb"), "raygun_right"),
	"mpistolhand": lambda: with_hand(load(ROOT + "/assets/guns/mpistol.glb"), "mpistol_right"),
	"cannonhand": lambda: with_hand(load(ROOT + "/assets/guns/cannon.glb"), "cannon_right"),
	"bullpupbody": lambda: load(ROOT + "/assets/guns/bullpup.glb", skip="Mag"), # (its magazine sits right behind the grip: the palm would seat on it)
	"loader": lambda: both(rod(0.0205, 0.008), rod(0.0095, 0.020, at=-0.013)), # six rounds on a ring (weapons.gd make_loader), from behind
}
for k in ("carbine", "marksman", "lmg", "magnum", "autoshot", "raygun", "bullpup", "battle", "pdw", "double", "mpistol", "cannon"):
	THINGS[k] = lambda k=k: load(ROOT + "/assets/guns/%s.glb" % k)
	THINGS[k + "mag"] = lambda k=k: load(ROOT + "/assets/guns/%s.glb" % k, "Mag")


def both(a, b):
	return np.concatenate([a[0], b[0]]), list(a[1]) + [tuple(i + len(a[0]) for i in t) for t in b[1]]


def rod(r, length, n=24, at=0.0):
	"""A cartridge lying along the barrel."""
	V = [(r * math.cos(a * TAU / n), y + at, r * math.sin(a * TAU / n)) for y in (-length / 2, length / 2) for a in range(n)]
	T = [t for a in range(n) for t in ((a, (a + 1) % n, a + n), ((a + 1) % n, (a + 1) % n + n, a + n))]
	for k in (0, n):
		T += [(k, k + i, k + i + 1) for i in range(1, n - 1)]
	return np.array(V), T


def with_hand(thing, name):
	"""The thing with a hand already on it (its grip must have been fitted before)."""
	V, T = thing
	d = json.load(open(OUT + "grips.json"))[name]
	h = Hand(d["at"], d["axes"])
	h.pose = d["pose"]
	data = np.load(OUT + "hand.npz")
	S = skin(h, data)
	arm = data["W"][:, list(data["names"]).index("Arm")] > 0.5 # (the sleeve is not in the way)
	T = list(T) + [tuple(int(i) + len(V) for i in t) for t in data["T"] if not any(arm[int(i)] for i in t)]
	return np.concatenate([V, S]), T


class Solid:
	def __init__(self, V, T, mirror):
		self.V = V * np.array((-1, 1, 1)) if mirror else V
		self.T = T
		self.tree = BVHTree.FromPolygons([tuple(v) for v in self.V], T)

	def dist(self, p):
		hit = self.tree.find_nearest(Vector(p))
		return hit[3] if hit[0] is not None else 9.0


class Hand:
	"""A right hand at (origin p, axes Q) with a pose: finger -> [spread, roll, b0, b1, b2]."""

	def __init__(self, p, Q):
		self.p, self.Q = np.array(p, float), np.array(Q, float)
		self.pose = {f: [0.0, 0.0, 0.0, 0.0, 0.0] for f in H.NAMES}

	def out(self, q):
		return self.p + self.Q @ (np.asarray(q) * SCALE)

	def joints(self, f):
		s, r, *b = self.pose[f]
		pts, fr = H.chain(f, b, s, r)
		return [self.out(q) for q in pts], fr

	def samples(self, f, first=0):
		"""Points down the middle of the bones, with the skin's radius there."""
		pts, _ = self.joints(f)
		rad = H.radii(f)
		o = []
		for k in range(first, 3):
			for t in ((0.35, 0.7, 1.0) if k < 2 else (0.3, 0.6, 0.85)):
				o.append((pts[k] + (pts[k + 1] - pts[k]) * t, (rad[k] + (rad[k + 1] - rad[k]) * t) * SCALE, k))
		return o


PALM = [((x, y, -0.0135 + 0.0030 * math.exp(-((x - 0.003) / 0.016) ** 2 - ((y - 0.05) / 0.024) ** 2)), 0.0)
	for x in (-0.024, -0.008, 0.008, 0.024, 0.034) for y in (0.028, 0.048, 0.066, 0.082)]


def seat(h, solid, direction, press=0.002):
	"""Move the hand along `direction` until the palm rests on the thing."""
	d = H.unit(direction)
	h.p = h.p - d * 0.10
	for _ in range(400):
		if min(solid.dist(h.out(q)) for q, _ in PALM) <= 0.0015:
			break
		h.p = h.p + d * 0.0005
	h.p = h.p + d * press


def wrap(h, solid, f, spread=0.0, start=(-14, 0, 0), limit=(88, 105, 75), squash=0.90, gain=(1.0, 1.15, 0.8)):
	"""Close one finger until each bone touches."""
	h.pose[f] = [spread, 0.0, *start]
	free = [True] * 3
	for _ in range(90):
		for k in range(3):
			if not free[k]:
				continue
			old = h.pose[f][2 + k]
			h.pose[f][2 + k] = min(old + gain[k] * 1.5, limit[k])
			if old >= limit[k]:
				free[k] = False
			elif any(solid.dist(p) < r * squash for p, r, _ in h.samples(f, k)):
				h.pose[f][2 + k] = old
				touching = [b for p, r, b in h.samples(f, k) if solid.dist(p) < r * (squash + 0.16)]
				for j in range(k, (max(touching) if touching else k) + 1):
					free[j] = False
		if not any(free):
			break


def reach(h, solid, f, target, lo, hi, start, pad=None, squash=0.92, hug=0.15, tries=2600, seed=1):
	"""Put a fingertip on `target` (optionally with the pad facing along `pad`) without going through the thing."""
	rnd = random.Random(seed)
	target = np.array(target, float)

	def cost(x):
		h.pose[f] = list(x)
		pts, fr = h.joints(f)
		r = H.radii(f)[3] * SCALE
		tip = pts[3] - (h.Q @ fr[2][:, 1]) * r * 0.9
		c = (np.linalg.norm(tip - target) / 0.004) ** 2
		if pad is not None:
			c += 6.0 * (1.0 + float((h.Q @ fr[2][:, 2]) @ H.unit(pad))) ** 2
		for p, rr, k in h.samples(f):
			d = solid.dist(p)
			if d < rr * squash:
				c += ((rr * squash - d) / 0.0010) ** 2 * 2.0
			elif hug:
				c += hug * min((d - rr) / 0.006, 3.0) ** 2
		c += 0.0012 * sum((a - s) ** 2 for a, s in zip(x, start)) * 0.25
		return c
	best = list(start)
	bc = cost(best)
	step = [(b - a) * 0.35 for a, b in zip(lo, hi)]
	for i in range(tries):
		k = (1.0 - i / tries) ** 1.5 + 0.02
		x = [min(max(v + rnd.gauss(0, s * k), a), b) if rnd.random() < 0.7 else v for v, s, a, b in zip(best, step, lo, hi)]
		c = cost(x)
		if c < bc:
			best, bc = x, c
	h.pose[f] = best
	return bc


TH_LO, TH_HI = (-30, -25, -22, -5, -12), (45, 70, 45, 50, 45)
IN_LO, IN_HI = (-21, -8, -20, 0, 0), (14, 6, 80, 95, 60)
FOUR = ("Index", "Middle", "Ring", "Little")


def under(h, g):
	"""The four fingers of the hand that holds the gun up from below."""
	wrap(h, g, "Index", -3, (-14, 30, 16))
	wrap(h, g, "Middle", -1)
	wrap(h, g, "Ring", 1)
	wrap(h, g, "Little", 4, limit=(52, 62, 40))
	if h.pose["Index"][3] < 35: # its root touched before it could close: lay it beside the middle finger
		pts, fr = h.joints("Middle")
		tip = pts[3] - (h.Q @ fr[2][:, 1]) * H.radii("Middle")[3] * SCALE * 0.9
		reach(h, g, "Index", tip + np.array((0.0, 0.021, 0.0)), (-12, -8, -20, 10, 8), (6, 6, 70, 95, 65), (-3, 0, 14, 50, 45), None, tries=6000)


def across(p, yaw, pitch, roll, more):
	"""A hand under the gun turned `more` degrees further across it, with its palm in the same place."""
	a, b = R(yaw, pitch, roll), R(yaw + more, pitch, roll)
	mid = np.array((0.0, 0.058, 0.0)) * SCALE
	return Hand(np.array(p) + a @ mid - b @ mid, b)


ACROSS = 24 # enough for the first finger to come round the side as well
GRIPS = {}


def grip(name, thing, left=False):
	def deco(fn):
		GRIPS[name] = (thing, left, fn)
		return fn
	return deco


# ------------------------------------------------------------------ the grips (positions in gun space)

@grip("ak_right", "ak")
def ak_right(g):
	h = Hand((0.085, -0.170, -0.112), R(12, -9, 91))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -3), ("Ring", 0), ("Little", 2)):
		wrap(h, g, f, s, (14, 30, 15)) # (bent from the start: the magazine is close in front)
	reach(h, g, "Index", (0.008, 0.006, -0.066), IN_LO, IN_HI, (0, 0, 14, 45, 30), None, tries=6000)
	reach(h, g, "Thumb", (-0.030, -0.052, -0.070), TH_LO, TH_HI, (25, 35, 10, 20, 15), (1, 0, 0), tries=6000, hug=0.05)
	return h


@grip("ak_left", "ak", True)
def ak_left(g):
	return clamp(g, (0.082, 0.235, 0.012), (-0.004, 0.365, 0.058), -40)


@grip("mag_left", "mag", True)
def mag_left(g):
	h = Hand((0.070, 0.160, -0.215), H.rot((1, 0, 0), 20) @ R(93, -4, 96))
	seat(h, g, (-0.6, -0.75, 0.0), 0.002)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", (0.023, 0.085, -0.180), TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


@grip("shotgun_right", "shotgun")
def shotgun_right(g):
	h = Hand((0.095, -0.175, 0.012), R(17, -36, 93))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -2), ("Ring", 0), ("Little", 3)):
		wrap(h, g, f, s)
	reach(h, g, "Index", (0.006, 0.010, -0.042), IN_LO, IN_HI, (0, 0, 18, 40, 25), None)
	reach(h, g, "Thumb", (-0.014, -0.088, 0.030), TH_LO, TH_HI, (10, 20, 0, 15, 15), (0.5, 0, -1))
	return h


@grip("shotgun_left", "shotgun", True)
def shotgun_left(g):
	return clamp(g, (0.077, 0.250, 0.005), (-0.004, 0.375, 0.040), -40)
	h = across((0.088, 0.265, -0.080), 48, 4, 148, ACROSS)
	seat(h, g, (-0.45, 0, 0.9), 0.002)
	under(h, g)
	reach(h, g, "Thumb", (0.044, 0.385, 0.008), TH_LO, TH_HI, (-10, 10, -10, 12, 10), (-1, 0, 0))
	return h


@grip("sniper_right", "sniper")
def sniper_right(g):
	h = Hand((0.095, -0.177, -0.094), R(12, -2, 91))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -3), ("Ring", 0), ("Little", 2)):
		wrap(h, g, f, s)
	reach(h, g, "Index", (0.006, 0.009, -0.030), IN_LO, IN_HI, (0, 0, 18, 45, 25), None)
	reach(h, g, "Thumb", (0.034, -0.058, -0.030), TH_LO, TH_HI, (0, 15, 0, 10, 10), (-1, 0, 0), tries=6000) # along the side
	return h


@grip("sniper_left", "sniper", True)
def sniper_left(g):
	return clamp(g, (0.083, 0.205, 0.010), (-0.004, 0.335, 0.045), -40)
	h = Hand((0.084, 0.215, -0.085), R(48, 4, 148))
	seat(h, g, (-0.45, 0, 0.9), 0.002)
	under(h, g)
	reach(h, g, "Thumb", (0.044, 0.330, 0.010), TH_LO, TH_HI, (-10, 10, -10, 12, 10), (-1, 0, 0))
	return h


@grip("bolt_right", "knob")
def bolt_right(g):
	k = np.array(KNOB)
	Q = R(34, -14, 48)
	h = Hand(k - Q @ (np.array((-0.034, 0.102, -0.040)) * SCALE), Q) # the knob between thumb and first finger
	reach(h, g, "Index", k + (0.006, 0.017, 0.002), IN_LO, IN_HI, (0, 0, 35, 45, 25), None, hug=0)
	reach(h, g, "Thumb", k + (-0.002, -0.017, 0.000), TH_LO, TH_HI, (0, 10, 0, 15, 15), None, hug=0)
	for f, b in (("Middle", (48, 62, 34)), ("Ring", (56, 70, 38)), ("Little", (60, 72, 40))):
		h.pose[f] = [0, 0, *b]
	return h


@grip("ball_left", "ball", True)
def ball_left(g):
	h = Hand((0.0, -0.075, 0.050), R(0, -8, 0))
	seat(h, g, (0, 0.25, -1), 0.001)
	for f, s in (("Index", -4), ("Middle", -1), ("Ring", 2), ("Little", 6)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", (-0.041, 0.006, -0.016), TH_LO, TH_HI, (0, 20, 10, 15, 15), (1, 0, 0.3))
	return h


@grip("pistol_right", "pistol")
def pistol_right(g):
	h = Hand((0.080, -0.155, -0.062), R(10, -10, 90))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -3), ("Ring", 0), ("Little", 2)):
		wrap(h, g, f, s)
	reach(h, g, "Index", (0.006, 0.012, -0.025), IN_LO, IN_HI, (0, 0, 14, 45, 30), None, tries=6000)
	reach(h, g, "Thumb", (-0.022, 0.020, -0.012), TH_LO, TH_HI, (5, 20, 5, 10, 10), (1, 0, 0), tries=6000, hug=0.05)
	return h


@grip("pistol_left", "pistolhand", True)
def pistol_left(g):
	h = Hand((0.110, -0.105, -0.066), R(30, -24, 92))
	seat(h, g, (-1, 0, 0), 0.001)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 3)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", (0.022, 0.040, -0.016), TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


@grip("pistolmag_left", "pistolmag", True)
def pistolmag_left(g):
	h = Hand((0.070, -0.018, -0.128), H.rot((1, 0, 0), -14) @ R(88, 8, 96))
	seat(h, g, (-0.6, -0.75, 0.0), 0.001)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", (0.013, -0.085, -0.095), TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


@grip("smg_right", "smg")
def smg_right(g):
	h = Hand((0.085, -0.165, -0.098), R(12, -9, 91))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -3), ("Ring", 0), ("Little", 2)):
		wrap(h, g, f, s)
	reach(h, g, "Index", (0.008, 0.012, -0.058), IN_LO, IN_HI, (0, 0, 14, 45, 30), None, tries=6000)
	reach(h, g, "Thumb", (-0.030, -0.045, -0.052), TH_LO, TH_HI, (25, 35, 10, 20, 15), (1, 0, 0), tries=6000, hug=0.05)
	return h


@grip("smg_left", "smg", True)
def smg_left(g):
	return clamp(g, (0.077, 0.200, 0.015), (-0.004, 0.330, 0.055), -40)
	h = across((0.084, 0.215, -0.095), 42, 6, 148, ACROSS)
	seat(h, g, (-0.45, 0, 0.9), 0.002)
	under(h, g)
	reach(h, g, "Thumb", (0.036, 0.350, 0.000), TH_LO, TH_HI, (-10, 10, -10, 12, 10), (-1, 0, 0))
	return h


@grip("smgmag_left", "smgmag", True)
def smgmag_left(g):
	h = Hand((0.070, 0.158, -0.190), H.rot((1, 0, 0), 8) @ R(93, -4, 96))
	seat(h, g, (-0.6, -0.7, 0.0), 0.002)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", (0.018, 0.085, -0.150), TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


@grip("shell_left", "shell", True)
def shell_left(g):
	"""A shotgun shell between the thumb and two fingers, going up into the loading port."""
	Q = R(20, 30, 170)
	h = Hand(-Q @ (np.array((-0.020, 0.100, -0.040)) * SCALE), Q)
	reach(h, g, "Index", (-0.006, 0.014, -0.012), IN_LO, IN_HI, (0, 0, 35, 45, 25), None, hug=0)
	reach(h, g, "Middle", (-0.006, -0.010, -0.012), IN_LO, IN_HI, (0, 0, 38, 48, 25), None, hug=0)
	reach(h, g, "Thumb", (0.004, 0.002, 0.0125), TH_LO, TH_HI, (0, 10, 0, 15, 15), None, hug=0)
	for f, b in (("Ring", (52, 64, 36)), ("Little", (58, 70, 40))):
		h.pose[f] = [0, 0, *b]
	return h


# ------------------------------------------------------------------ the six guns of 1.31.0

def pistol_grip(g, at, trigger, thumb):
	"""The right hand on a rifle's pistol grip."""
	h = Hand(at, R(12, -9, 91))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -3), ("Ring", 0), ("Little", 2)):
		wrap(h, g, f, s)
	reach(h, g, "Index", trigger, IN_LO, IN_HI, (0, 0, 14, 45, 30), None, tries=6000)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (25, 35, 10, 20, 15), (1, 0, 0), tries=6000, hug=0.05)
	return h


def forend(g, at, thumb):
	"""The left hand under a rifle's handguard."""
	h = across(at, 42, 6, 148, ACROSS)
	seat(h, g, (-0.45, 0, 0.9), 0.002)
	under(h, g)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (-10, 10, -10, 12, 10), (-1, 0, 0))
	return h


def forend2(g, at, thumb):
	"""The left hand round a rifle's handguard (1.31.0): the palm up its near side, the fingers round the far side
	and the thumb along the top, so it holds the gun instead of carrying it on a flat palm."""
	h = across(at, 40, 8, 148, ACROSS + 18)
	seat(h, g, (-0.65, 0, 0.75), 0.002)
	under(h, g)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (-10, 10, -10, 12, 10), (-1, 0, 0))
	return h


def clamp(g, at, thumb, tilt=-48, yaw=8):
	"""The left hand round a rifle's handguard from its own side (1.37.0): the palm on the near side, the fingers
	round underneath and the thumb over the top, so the shooter sees the back of a hand that holds the gun
	(forend2's palm-up hold hid every finger behind the handguard and read as a flat palm from the eye)."""
	h = Hand(at, R(yaw, tilt, 92))
	seat(h, g, (-1, 0, 0.15), 0.002)
	for f, s in (("Index", -4), ("Middle", -1), ("Ring", 2), ("Little", 5)):
		wrap(h, g, f, s, (-6, 10, 10))
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (10, 20, 0, 15, 15), (0, 0, -1), tries=6000)
	return h


def front_of_mag(g, at, lean, thumb):
	"""The left hand round a box magazine, its palm on the front edge."""
	h = Hand(at, H.rot((1, 0, 0), lean) @ R(93, -4, 96))
	seat(h, g, (-0.6, -0.7, 0.0), 0.002)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


def below_mag(g, at, thumb):
	"""The left hand under a magazine too wide to grasp: a box of belt, a drum."""
	h = Hand(at, R(50, 4, 148))
	seat(h, g, (-0.35, 0, 0.94), 0.002)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (-10, 10, -10, 12, 10), (-1, 0, 0), tries=6000)
	return h


def pistol_mag(g, at, thumb):
	"""The left hand round a pistol's magazine, as pistolmag_left."""
	h = Hand(at, H.rot((1, 0, 0), -14) @ R(88, 8, 96))
	seat(h, g, (-0.6, -0.75, 0.0), 0.001)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


def handgun(g, at, trigger, thumb):
	h = Hand(at, R(10, -10, 90))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -3), ("Ring", 0), ("Little", 2)):
		wrap(h, g, f, s)
	reach(h, g, "Index", trigger, IN_LO, IN_HI, (0, 0, 14, 45, 30), None, tries=6000)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (5, 20, 5, 10, 10), (1, 0, 0), tries=6000, hug=0.05)
	return h


def other_hand(g, at, thumb):
	"""The left hand round the right one."""
	h = Hand(at, R(30, -24, 92))
	seat(h, g, (-1, 0, 0), 0.001)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 3)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (0, 10, 0, 10, 10), (-1, 0, 0), tries=6000)
	return h


GRIPS.update({
	"carbine_right": ("carbine", False, lambda g: pistol_grip(g, (0.085, -0.170, -0.101), (0.008, 0.012, -0.061), (-0.030, -0.048, -0.055))),
	"carbine_left": ("carbine", True, lambda g: clamp(g, (0.082, 0.200, 0.018), (-0.004, 0.330, 0.058), -40)),
	"carbinemag_left": ("carbinemag", True, lambda g: front_of_mag(g, (0.070, 0.172, -0.205), 8, (0.018, 0.085, -0.165))),
	"marksman_left": ("marksman", True, lambda g: clamp(g, (0.078, 0.235, 0.016), (-0.004, 0.365, 0.059), -40)),
	"marksmanmag_left": ("marksmanmag", True, lambda g: front_of_mag(g, (0.070, 0.182, -0.150), 3, (0.018, 0.095, -0.110))),
	"lmg_right": ("lmg", False, lambda g: pistol_grip(g, (0.085, -0.166, -0.098), (0.008, 0.012, -0.057), (-0.032, -0.046, -0.052))),
	"lmg_left": ("lmg", True, lambda g: clamp(g, (0.077, 0.262, 0.002), (-0.004, 0.392, 0.057), -40)),
	"lmgmag_left": ("lmgmag", True, lambda g: below_mag(g, (0.085, 0.060, -0.255), (0.057, 0.155, -0.130))),
	"magnum_right": ("magnum", False, lambda g: handgun(g, (0.080, -0.153, -0.066), (0.006, 0.011, -0.041), (-0.018, -0.020, -0.020))),
	"magnum_left": ("magnumhand", True, lambda g: other_hand(g, (0.110, -0.103, -0.070), (0.018, 0.030, -0.024))),
	"autoshot_right": ("autoshot", False, lambda g: pistol_grip(g, (0.085, -0.168, -0.100), (0.008, 0.012, -0.056), (-0.032, -0.046, -0.054))),
	"autoshot_left": ("autoshot", True, lambda g: clamp(g, (0.073, 0.225, 0.006), (-0.004, 0.355, 0.047), -40)),
	"autoshotmag_left": ("autoshotmag", True, lambda g: below_mag(g, (0.085, 0.035, -0.250), (0.046, 0.150, -0.120))),
	"raygun_right": ("raygun", False, lambda g: handgun(g, (0.080, -0.164, -0.066), (0.006, 0.010, -0.037), (-0.018, 0.005, -0.016))),
	"raygun_left": ("raygunhand", True, lambda g: other_hand(g, (0.110, -0.114, -0.070), (0.018, 0.030, -0.014))),
	"rayguncell_left": ("raygunmag", True, lambda g: front_of_mag(g, (0.060, 0.110, -0.135), 0, (0.018, 0.064, -0.085))),
})


def vertical_grip(g, at, thumb):
	"""The left hand round a short upright grip under the handguard."""
	h = Hand(at, R(12, -6, 91))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Index", -4), ("Middle", -1), ("Ring", 1), ("Little", 3)):
		wrap(h, g, f, s)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (25, 35, 10, 20, 15), (1, 0, 0), tries=6000, hug=0.05)
	return h


def stock_wrist(g, at, trigger, thumb):
	"""The right hand round the small of a shotgun's stock, the thumb over the top."""
	h = Hand(at, R(17, -36, 93))
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -2), ("Ring", 0), ("Little", 3)):
		wrap(h, g, f, s)
	reach(h, g, "Index", trigger, IN_LO, IN_HI, (0, 0, 18, 40, 25), None)
	reach(h, g, "Thumb", thumb, TH_LO, TH_HI, (10, 20, 0, 15, 15), (0.5, 0, -1))
	return h


GRIPS.update({ # (1.31.0, later: the guns for the custom classes)
	"bullpup_right": ("bullpupbody", False, lambda g: pistol_grip(g, (0.085, -0.146, -0.062), (0.008, 0.012, -0.046), (-0.030, -0.048, -0.047))),
	"bullpup_left": ("bullpup", True, lambda g: vertical_grip(g, (0.084, 0.176, -0.086), (-0.030, 0.276, -0.051))),
	"bullpupmag_left": ("bullpupmag", True, lambda g: front_of_mag(g, (0.070, -0.100, -0.203), 8, (0.018, -0.187, -0.163))),
	"battle_right": ("battle", False, lambda g: pistol_grip(g, (0.081, -0.170, -0.112), (0.008, 0.012, -0.056), (-0.029, -0.046, -0.050))),
	"battle_left": ("battle", True, lambda g: clamp(g, (0.080, 0.240, 0.020), (-0.004, 0.370, 0.058), -40)),
	"battlemag_left": ("battlemag", True, lambda g: front_of_mag(g, (0.067, 0.157, -0.129), 3, (0.017, 0.079, -0.091))),
	"pdw_right": ("pdw", False, lambda g: pistol_grip(g, (0.085, -0.125, -0.095), (0.008, 0.043, -0.048), (-0.030, -0.002, -0.050))),
	"pdw_left": ("pdw", True, lambda g: vertical_grip(g, (0.084, 0.060, -0.074), (-0.030, 0.163, -0.046))),
	"pdwmag_left": ("pdwmag", True, lambda g: front_of_mag(g, (0.072, -0.012, -0.213), -14, (0.013, -0.081, -0.179))),
	"double_right": ("double", False, lambda g: stock_wrist(g, (0.095, -0.189, 0.012), (0.006, -0.016, -0.033), (-0.014, -0.101, 0.030))),
	"double_left": ("double", True, lambda g: clamp(g, (0.082, 0.190, 0.015), (-0.004, 0.315, 0.054), -40)),
	"mpistol_right": ("mpistol", False, lambda g: handgun(g, (0.080, -0.155, -0.062), (0.006, 0.015, -0.025), (-0.022, 0.020, -0.012))),
	"mpistol_left": ("mpistolhand", True, lambda g: other_hand(g, (0.110, -0.105, -0.066), (0.022, 0.040, -0.016))),
	"mpistolmag_left": ("mpistolmag", True, lambda g: pistol_mag(g, (0.070, -0.058, -0.233), (0.013, -0.125, -0.200))),
	"cannon_right": ("cannon", False, lambda g: handgun(g, (0.085, -0.165, -0.066), (0.006, 0.017, -0.026), (-0.025, 0.020, -0.013))),
	"cannon_left": ("cannonhand", True, lambda g: other_hand(g, (0.116, -0.114, -0.068), (0.022, 0.041, -0.016))),
	"cannonmag_left": ("cannonmag", True, lambda g: pistol_mag(g, (0.071, -0.024, -0.141), (0.013, -0.092, -0.107))),
})


@grip("marksman_right", "marksman")
def marksman_right(g):
	h = Hand((0.095, -0.185, -0.004), R(17, -32, 93)) # the wrist of a rifle stock
	seat(h, g, (-1, 0, 0), 0.002)
	for f, s in (("Middle", -2), ("Ring", 0), ("Little", 3)):
		wrap(h, g, f, s)
	reach(h, g, "Index", (0.006, 0.010, -0.042), IN_LO, IN_HI, (0, 0, 18, 40, 25), None)
	reach(h, g, "Thumb", (0.034, -0.070, -0.004), TH_LO, TH_HI, (0, 15, 0, 10, 10), (-1, 0, 0), tries=6000) # along the side: over the top it hid the sights
	return h


@grip("wheel_left", "magnum", True)
def wheel_left(g):
	"""The magnum's cylinder lies in this hand when it is open, and the palm pushes it shut."""
	h = Hand((0.100, -0.080, 0.004), R(24, -6, 92))
	seat(h, g, (-1, 0, 0), 0.001)
	for f, s in (("Index", -3), ("Middle", -1), ("Ring", 1), ("Little", 4)):
		wrap(h, g, f, s, (4, 8, 4))
	reach(h, g, "Thumb", (0.021, 0.006, 0.030), TH_LO, TH_HI, (-10, 10, -5, 10, 10), (-0.7, 0, -0.7), tries=6000)
	return h


@grip("loader_left", "loader", True)
def loader_left(g):
	"""Six rounds on their ring between the thumb and two fingers, held from behind."""
	Q = R(0, -12, 14)
	h = Hand(-Q @ (np.array((-0.026, 0.106, -0.034)) * SCALE), Q)
	reach(h, g, "Index", (-0.002, 0.000, 0.0205), IN_LO, IN_HI, (0, 0, 30, 45, 25), None, hug=0)
	reach(h, g, "Middle", (0.017, 0.000, 0.0115), IN_LO, IN_HI, (0, 0, 34, 48, 25), None, hug=0)
	reach(h, g, "Thumb", (-0.013, 0.000, -0.0158), TH_LO, TH_HI, (0, 10, 0, 15, 15), None, hug=0)
	for f, b in (("Ring", (50, 62, 36)), ("Little", (56, 68, 40))):
		h.pose[f] = [0, 0, *b]
	return h


# ------------------------------------------------------------------ pictures

def skin(h, data):
	"""The hand mesh in this pose, in gun space."""
	V, W, names = data["V"], data["W"], list(data["names"])
	out = np.zeros_like(V)
	for i, n in enumerate(names):
		w = W[:, i:i + 1]
		if n in ("Arm", "Hand"):
			out += w * V
			continue
		f, k = n[:-1], int(n[-1]) - 1
		p0, f0 = H.chain(f)
		s, r, *b = h.pose[f]
		p1, f1 = H.chain(f, b, s, r)
		M = f1[k] @ f0[k].T
		out += w * ((V - p0[k]) @ M.T + p1[k])
	return np.array([h.out(q) for q in out])


def picture(name, h, solid, data):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	sc = bpy.context.scene

	def add(nm, V, T, col):
		me = bpy.data.meshes.new(nm)
		me.from_pydata([tuple(v) for v in V], [], [tuple(int(i) for i in t) for t in T])
		me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
		ob = bpy.data.objects.new(nm, me)
		sc.collection.objects.link(ob)
		ob.color = col
		return ob
	V = skin(h, data)
	add("gun", solid.V, solid.T, (0.22, 0.24, 0.28, 1))
	add("hand", V, data["T"], (0.95, 0.66, 0.52, 1))
	sc.render.engine = "BLENDER_WORKBENCH"
	sc.display.shading.light = "STUDIO"
	sc.display.shading.color_type = "OBJECT"
	sc.display.shading.show_cavity = True
	sc.display.shading.show_shadows = True
	sc.render.resolution_x = sc.render.resolution_y = 560
	cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
	sc.collection.objects.link(cam)
	sc.camera = cam
	cam.data.clip_start = 0.01
	cam.data.lens = 70
	c = Vector(V[V[:, 1] > -9].mean(0))
	for i, d in enumerate(((1, 0.15, 0.1), (-1, 0.15, 0.1), (0.1, 1, 0.1), (-0.35, -1, 0.75))):
		dv = Vector(d).normalized()
		cam.location = c + dv * 0.75
		cam.rotation_euler = dv.to_track_quat("Z", "Y").to_euler()
		sc.render.filepath = OUT + "grip_%s_%d.png" % (name, i)
		bpy.ops.render.render(write_still=True)


path = OUT + "grips.json"
res = json.load(open(path)) if os.path.exists(path) else {}
res["scale"] = SCALE
todo = [n for n in GRIPS if not ONLY or n in ONLY]
raw = {t: THINGS[t]() for t in {GRIPS[n][0] for n in todo}}
for n in todo:
	thing, left, fn = GRIPS[n]
	solid = Solid(*raw[thing], left)
	h = fn(solid)
	deep = {f: round(min((solid.dist(p) - r) * 1000 for p, r, _ in h.samples(f)), 1) for f in H.NAMES}
	print(n, "mm between skin and gun:", deep)
	for f in H.NAMES:
		print("   ", f, [round(x) for x in h.pose[f]])
	res[n] = {"left": left, "at": h.p.tolist(), "axes": h.Q.tolist(), "pose": h.pose}
	if "preview" in args:
		picture(n, h, solid, np.load(OUT + "hand.npz"))
json.dump(res, open(path, "w"), indent=1)
