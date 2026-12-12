# The shape of the game's hands (1.23.0): one right hand, described as a distance field (bones, pads, tendons,
# knuckles, nails), and its skeleton. make_hands.py turns it into a mesh, bakes it and puts a pair on every
# hunter model; fit_grips.py closes the same fingers round the guns. Metres.
#
# Hand axes: origin = wrist, +Y = towards the fingers, +Z = back of the hand, +X = towards the little finger
# on this RIGHT hand (the thumb is at -X). The left hand is the same thing with X mirrored.
# A joint bends (towards the palm) by a turn of -angle about its own +X; a finger spreads by a turn about +Z.
import math
import numpy as np

# finger: knuckle position, spread in degrees (positive = towards the little finger), bone lengths, radii at the
# four joints, bend of the three joints in the modelled pose
FINGERS = {
	"Index": ((-0.0275, 0.0890, 0.0010), -5.0, (0.0430, 0.0265, 0.0215), (0.0104, 0.0091, 0.0081, 0.0068), (14, 20, 12)),
	"Middle": ((-0.0055, 0.0935, 0.0032), -0.5, (0.0475, 0.0300, 0.0225), (0.0106, 0.0093, 0.0083, 0.0070), (14, 22, 12)),
	"Ring": ((0.0155, 0.0885, 0.0020), 4.0, (0.0440, 0.0280, 0.0225), (0.0100, 0.0088, 0.0078, 0.0067), (15, 24, 12)),
	"Little": ((0.0345, 0.0785, -0.0025), 10.0, (0.0350, 0.0205, 0.0195), (0.0089, 0.0077, 0.0069, 0.0059), (16, 24, 12)),
}
# thumb: base, direction, "back of the thumb" direction, lengths, radii, bend of the three joints
THUMB = ((-0.0215, 0.0215, -0.0085), (-0.62, 0.70, -0.36), (-0.62, -0.30, 0.46), (0.0430, 0.0330, 0.0255),
	(0.0150, 0.0118, 0.0104, 0.0080), (0, 8, 10))
NAMES = ["Thumb", "Index", "Middle", "Ring", "Little"]


def unit(v):
	v = np.asarray(v, float)
	return v / np.linalg.norm(v)


def rot(axis, deg):
	a = unit(axis)
	t = math.radians(deg)
	K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
	return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * (K @ K)


def base_frame(f):
	"""Columns X (hinge), Y (along), Z (back) of a finger with all joints straight."""
	if f == "Thumb":
		y = unit(THUMB[1])
		z = np.array(THUMB[2], float)
		z = unit(z - y * z.dot(y))
		return np.column_stack([np.cross(y, z), y, z])
	return rot((0, 0, 1), -FINGERS[f][1])


def rest_bend(f):
	return THUMB[5] if f == "Thumb" else FINGERS[f][4]


def lengths(f):
	return THUMB[3] if f == "Thumb" else FINGERS[f][2]


def radii(f):
	return THUMB[4] if f == "Thumb" else FINGERS[f][3]


def chain(f, bend=None, spread=0.0, roll=0.0):
	"""Joint positions (4) and frames (3) of a finger. `bend` = the three joints in degrees, `spread` extra spread,
	`roll` turns the thumb about its own length (towards the fingers)."""
	p = np.array(THUMB[0] if f == "Thumb" else FINGERS[f][0], float)
	R = base_frame(f) @ rot((0, 0, 1), -spread) @ rot((0, 1, 0), roll)
	pts, frames = [p], []
	for k in range(3):
		R = R @ rot((1, 0, 0), -(rest_bend(f) if bend is None else bend)[k])
		frames.append(R)
		p = p + R[:, 1] * lengths(f)[k]
		pts.append(p)
	return pts, frames


# ------------------------------------------------------------------ the field

def smin(a, b, k):
	h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
	return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
	return -smin(-a, -b, k)


def cone(P, a, b, ra, rb):
	"""A tapered capsule."""
	a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
	ab = b - a
	t = np.clip(((P - a) @ ab) / float(ab @ ab), 0, 1)
	return np.linalg.norm(P - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)


def blob(P, c, R, r):
	"""An ellipsoid with axes R (columns) and radii r."""
	q = (P - np.asarray(c, np.float32)) @ np.asarray(R, np.float32)
	r = np.asarray(r, np.float32)
	k0 = np.linalg.norm(q / r, axis=-1)
	k1 = np.linalg.norm(q / (r * r), axis=-1) + 1e-9
	return k0 * (k0 - 1.0) / k1


def gauss(x, w):
	return np.exp(-(x / w) ** 2)


def finger_field(P, f):
	pts, fr = chain(f)
	r = radii(f)
	d = None
	for k in range(3):
		end = pts[k + 1]
		if k == 2:
			end = pts[3] - fr[2][:, 1] * r[3] * 0.95 # the round end lands on the fingertip
		a = cone(P, pts[k], end, r[k] * (1.0 if k else 0.97), r[k + 1])
		# the soft pad on the palm side of each bone; the back stays flatter
		L = lengths(f)[k]
		mid = pts[k] + fr[k][:, 1] * L * (0.5 if k < 2 else 0.52)
		rp = (r[k] + r[k + 1]) * 0.5
		pad = blob(P, mid - fr[k][:, 2] * rp * (0.30 if k < 2 else 0.24), fr[k], (rp * 0.98, L * 0.46, rp * (0.92 if k < 2 else 0.95)))
		a = smin(a, pad, 0.0060)
		d = a if d is None else smin(d, a, 0.0045)
	for k in (1, 2): # the knuckles: a little wider, higher on the back
		kn = blob(P, pts[k] + (fr[k - 1][:, 2] + fr[k][:, 2]) * 0.5 * r[k] * 0.14, fr[k], (r[k] * 1.0, r[k] * 1.25, r[k] * 0.97))
		d = smin(d, kn, 0.0050)
	# creases: on the palm side at each joint, wrinkles on the back of the middle joint
	for k in (1, 2):
		n = unit(fr[k - 1][:, 1] + fr[k][:, 1])
		along = (P - pts[k]) @ n
		up = (P - pts[k]) @ ((fr[k - 1][:, 2] + fr[k][:, 2]) * 0.5)
		near = np.linalg.norm(P - pts[k], axis=-1) < r[k] * 2.0
		d = d + near * (np.clip(-up / r[k] * 1.6 - 0.2, 0, 1) * 0.00060 * gauss(along, 0.0009))
		w = np.clip(up / r[k], 0, 1) * (1.0 if k == 1 else 0.6)
		w = np.clip(w * 1.7 - 0.7, 0, 1)
		d = d + near * w * 0.00040 * (gauss(along, 0.0006) + gauss(along - 0.0028, 0.0006) + gauss(along + 0.0028, 0.0006))
	# the nail: a shallow bed with a plate standing a hair above it, free at the tip
	u, v, w = nail_uv(P, f)
	e = nail_edge(u, v)
	up = w > -radii(f)[3] * 0.7
	bed = np.maximum(np.abs(w + 0.0021) - 0.0021, (0.10 - e) * half_nail(f)[0])
	d = smin(d, np.where(up, bed, 1.0), 0.0014) # skin reaches up to it, all the way to the free edge
	d = d + np.where(up, gauss(e + 0.10, 0.09), 0.0) * 0.00045 * (v < 0.75) # the fold round it
	plate = np.maximum(np.abs(w) - 0.00045, -e * half_nail(f)[0])
	return np.minimum(d, np.where(up, plate, 1.0))


def half_nail(f):
	"""Half the nail's width and half its length."""
	r, L = radii(f)[3], lengths(f)[2]
	return r * (0.80 if f != "Thumb" else 0.90), L * (0.27 if f != "Thumb" else 0.30)


def nail_uv(P, f):
	"""Position on the nail: u -1..1 across, v -1 (root) .. 1 (free edge), w = height above its curved face."""
	pts, fr = chain(f)
	r, r1 = radii(f)[3], radii(f)[2]
	hw, hl = half_nail(f)
	q = (P - pts[3]) @ fr[2]
	y = q[..., 1] + hl + 0.0004
	top = r + (r1 - r) * 0.28 - 0.0002 # height of the middle of the nail above the bone
	R = r * 1.02 # how round it is across
	x = np.clip(q[..., 0], -R * 0.98, R * 0.98)
	face = top - R + np.sqrt(R * R - x * x) - (y / hl) * (r1 - r) * 0.22 - 0.00035 * (y / hl) ** 2
	return q[..., 0] / hw, y / hl, q[..., 2] - face


def nail_edge(u, v):
	"""Signed distance-ish to the nail outline (positive inside), in nail units."""
	return 1.0 - (np.abs(u) ** 3.2 + np.abs(v) ** 4.0) ** (1 / 3.4)


def nail_mask(u, v):
	return np.clip(nail_edge(u, v) / 0.06, 0, 1)


def palm_field(P):
	I = np.eye(3)
	wr = [(-0.0165, -0.002, 0.000), (-0.0055, 0.000, 0.0018), (0.0060, 0.000, 0.0012), (0.0165, -0.002, -0.0015)]
	fs = ["Index", "Middle", "Ring", "Little"]
	d = None
	for k, f in enumerate(fs): # four rays from the wrist to the knuckles
		p, r = np.array(FINGERS[f][0]), FINGERS[f][3][0]
		a = cone(P, wr[k], p + np.array((0, 0.001, -0.0012)), 0.0148, r * 1.12)
		d = a if d is None else smin(d, a, 0.012)
	d = smin(d, blob(P, (0.001, 0.052, -0.0035), I, (0.0370, 0.0440, 0.0125)), 0.010) # the middle of the hand
	d = smin(d, blob(P, (0.0270, 0.0390, -0.0085), rot((0, 0, 1), -9), (0.0135, 0.0360, 0.0125)), 0.010) # little-finger side
	for f in fs: # the pads under the knuckles, and the knuckles themselves
		p, r = np.array(FINGERS[f][0]), FINGERS[f][3][0]
		d = smin(d, blob(P, p + np.array((0.0, -0.008, -0.0055)), base_frame(f), (r * 1.10, 0.0125, r * 0.95)), 0.007)
		d = smin(d, blob(P, p + np.array((0.0, -0.001, 0.0035)), base_frame(f), (r * 0.82, 0.0100, r * 0.86)), 0.005)
	# the wrist: wider than it is thick, running back into the forearm
	s = P * np.array((1 / 1.34, 1.0, 1.0), np.float32)
	arm = np.sqrt(s[..., 0] ** 2 + s[..., 2] ** 2) - (0.0192 + np.clip(-P[..., 1] - 0.012, 0, 1) * 0.075)
	arm = smax(arm, P[..., 1] - 0.030, 0.030)
	d = smin(d, arm, 0.014)
	d = smin(d, blob(P, (0.0215, -0.015, 0.0075), I, (0.0055, 0.0085, 0.0062)), 0.010) # the bone on the outside of the wrist
	# the hollow of the palm
	d = d + 0.0030 * gauss(P[..., 0] - 0.003, 0.016) * gauss(P[..., 1] - 0.050, 0.024) * (P[..., 2] < 0)
	# tendons fanning out over the back, and a vein or two
	back = np.clip(P[..., 2] / 0.006, 0, 1)
	for k, f in enumerate(fs):
		a, b = np.array(wr[k])[:2], np.array(FINGERS[f][0])[:2]
		t = np.clip(((P[..., :2] - a) @ (b - a)) / float((b - a) @ (b - a)), 0, 1)
		off = np.linalg.norm(P[..., :2] - a - t[..., None] * (b - a), axis=-1)
		d = d - back * 0.0010 * gauss(off, 0.0026) * np.clip(t * 3, 0, 1) * np.clip((1.05 - t) * 4, 0, 1)
	vein = P[..., 0] - 0.013 - 0.006 * np.sin(P[..., 1] * 75) + (P[..., 1] - 0.05) * 0.25
	d = d - back * 0.0006 * gauss(vein, 0.0018) * gauss(P[..., 1] - 0.045, 0.030)
	return d


def palm_lines(P):
	"""How deep the lines of the palm are here (0..1): the life line round the thumb and two across."""
	x, y = P[..., 0], P[..., 1]
	low = P[..., 2] < -0.002
	life = np.abs(np.hypot((x + 0.036) / 1.0, (y - 0.026) / 1.35) - 0.034)
	head = np.abs(y - (0.064 - (x + 0.028) * 0.42 - 7.0 * (x + 0.028) ** 2))
	heart = np.abs(y - (0.072 + 0.012 * np.clip((0.02 - x) / 0.05, 0, 1) ** 1.5 * 1.2))
	m = gauss(life, 0.0011) * (y > 0.014) * (x > -0.034) * (y < 0.074)
	m = np.maximum(m, gauss(head, 0.0010) * (x > -0.030) * (x < 0.026) * 0.9)
	m = np.maximum(m, gauss(heart, 0.0010) * (x > -0.018) * (x < 0.040))
	return m * low


def field(P):
	P = P.astype(np.float32)
	d = palm_field(P)
	pts, fr = chain("Thumb")
	ball = blob(P, (pts[0] + pts[1]) * 0.5 + np.array((0.0050, -0.004, -0.0035)), fr[0], (0.0150, 0.0310, 0.0135)) # the ball of the thumb
	d = smin(d, ball, 0.011)
	d = smin(d, finger_field(P, "Thumb"), 0.0085)
	web = cone(P, (-0.0275, 0.060, -0.003), pts[1] * 0.72 + np.array(FINGERS["Index"][0]) * 0.28, 0.0062, 0.0062) # skin between thumb and finger
	d = smin(d, web, 0.014)
	rest = None
	for f in ("Index", "Middle", "Ring", "Little"):
		a = finger_field(P, f)
		rest = a if rest is None else smin(rest, a, 0.0012)
	d = smin(d, rest, 0.0060)
	return d + palm_lines(P) * 0.0006


def closest_finger(P):
	"""Which finger each point belongs to (index in NAMES) and how far outside that finger's skin it is."""
	D = []
	for f in NAMES:
		pts, _ = chain(f)
		r = radii(f)
		D.append(np.minimum.reduce([cone(P, pts[k], pts[k + 1], r[k], r[k + 1]) for k in range(3)]))
	D = np.stack(D, -1)
	return D.argmin(-1), D.min(-1)
