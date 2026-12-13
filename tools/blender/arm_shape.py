# The shape of the first-person arms: the game's own hand (tools/blender/hand_shape.py) on a real forearm, as one
# distance field. Hand axes and units as there: wrist = origin, +Y = fingers, +Z = back of the hand, -X = thumb side.
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hand_shape as H
from hand_shape import smin, smax, cone, blob, gauss, unit

L = 0.219 # wrist to elbow
END = 0.310 # the mesh runs on this far up the upper arm, out of sight


def line(P, pts, rad):
	"""A bent tube through `pts` with a radius at each."""
	d = None
	for k in range(len(pts) - 1):
		a = cone(P, pts[k], pts[k + 1], rad[k], rad[k + 1])
		d = a if d is None else np.minimum(d, a)
	return d


# veins: points in the hand's axes, laid on the skin (z is worked out from the surface), and how thick
VEINS = [
	[(-0.012, 0.074), (-0.010, 0.050), (-0.016, 0.026), (-0.021, 0.000), (-0.027, -0.040), (-0.026, -0.085), (-0.020, -0.130)],
	[(0.010, 0.076), (0.013, 0.052), (0.007, 0.030), (0.010, 0.004), (0.017, -0.035), (0.013, -0.075), (0.018, -0.120)],
	[(0.013, 0.052), (0.024, 0.066)],
	[(-0.010, 0.050), (0.002, 0.038), (0.007, 0.030)],
	[(0.017, -0.035), (-0.004, -0.062), (-0.026, -0.085)],
]


def vein_dist(P):
	"""Distance on the plan (x, y) to the nearest vein of the back of the arm."""
	q = P[..., :2]
	best = np.full(P.shape[:-1], 9.0, np.float32)
	for v in VEINS:
		v = np.array(v, np.float32)
		for a, b in zip(v[:-1], v[1:]):
			ab = b - a
			t = np.clip(((q - a) @ ab) / float(ab @ ab), 0, 1)
			# a little wander, so no vein is a straight line
			o = q - a - t[..., None] * ab
			best = np.minimum(best, np.hypot(o[..., 0] + 0.0011 * np.sin(q[..., 1] * 210 + v[0, 0] * 900), o[..., 1]))
	return best


def palm_lines(P):
	"""The three lines of the palm, 0..1: round the ball of the thumb, and two across."""
	x, y = P[..., 0], P[..., 1]
	low = np.clip(-P[..., 2] / 0.003 - 0.6, 0, 1)
	cx, cy = x + 0.0400, y - 0.0285
	ang = np.degrees(np.arctan2(cy, cx))
	life = np.hypot(cx, cy) - 0.0355
	m = gauss(life, 0.0010) * np.clip((ang + 34) / 22, 0, 1) * np.clip((80 - ang) / 10, 0, 1)
	u = x + 0.0310
	head = y - (0.0635 - u * 0.22 - 3.6 * np.clip(u, 0, 1) ** 2)
	m = np.maximum(m, gauss(head, 0.0009) * np.clip(u / 0.004, 0, 1) * np.clip((0.026 - x) / 0.012, 0, 1) * 0.85)
	v = np.clip((0.041 - x) / 0.053, 0, 1.2)
	heart = y - (0.0585 + 0.0225 * v ** 1.7)
	m = np.maximum(m, gauss(heart, 0.0009) * np.clip((x + 0.013) / 0.008, 0, 1) * 0.9)
	return m * low


def finger_field(P, f):
	"""The finger of hand_shape.py with fuller, less ringed bones (the same joints, so every grip still fits)."""
	pts, fr = H.chain(f)
	r = H.radii(f)
	d = None
	for k in range(3):
		end = pts[k + 1]
		if k == 2:
			end = pts[3] - fr[2][:, 1] * r[3] * 0.95
		a = cone(P, pts[k], end, r[k] * (1.0 if k else 0.98), r[k + 1])
		Lk = H.lengths(f)[k]
		mid = pts[k] + fr[k][:, 1] * Lk * (0.5 if k < 2 else 0.55)
		rp = (r[k] + r[k + 1]) * 0.5
		pad = blob(P, mid - fr[k][:, 2] * rp * (0.22 if k < 2 else 0.20), fr[k], (rp * 1.00, Lk * 0.56, rp * 0.95))
		a = smin(a, pad, 0.0085)
		d = a if d is None else smin(d, a, 0.0050)
	for k in (1, 2):
		kn = blob(P, pts[k] + (fr[k - 1][:, 2] + fr[k][:, 2]) * 0.5 * r[k] * 0.13, fr[k], (r[k] * 1.01, r[k] * 1.35, r[k] * 0.96))
		d = smin(d, kn, 0.0060)
	for k in (1, 2):
		n = unit(fr[k - 1][:, 1] + fr[k][:, 1])
		along = (P - pts[k]) @ n
		up = (P - pts[k]) @ ((fr[k - 1][:, 2] + fr[k][:, 2]) * 0.5)
		side = np.linalg.norm(P - pts[k] - along[..., None] * n, axis=-1)
		near = np.linalg.norm(P - pts[k], axis=-1) < r[k] * 2.0
		under = np.clip(-up / r[k] * 1.5 - 0.15, 0, 1)
		d = d + near * under * 0.00042 * (gauss(along, 0.0006) + (0.6 * gauss(along + 0.0021, 0.0005) if k == 1 else 0.0))
		w = np.clip(np.clip(up / r[k], 0, 1) * 1.8 - 0.6, 0, 1) * (1.0 if k == 1 else 0.55)
		bow = along + 0.0006 * np.cos(side * 900)
		for o, g in ((0.0, 1.0), (0.0021, 0.8), (-0.0021, 0.8), (0.0041, 0.5), (-0.0039, 0.45)):
			d = d + near * w * 0.00030 * g * gauss(bow - o, 0.00048)
	u, v, w = H.nail_uv(P, f)
	e = H.nail_edge(u, v)
	up = w > -r[3] * 0.7
	bed = np.maximum(np.abs(w + 0.0021) - 0.0021, (0.10 - e) * H.half_nail(f)[0])
	d = smin(d, np.where(up, bed, 1.0), 0.0014)
	d = d + np.where(up, gauss(e + 0.10, 0.09), 0.0) * 0.00045 * (v < 0.75)
	plate = np.maximum(np.abs(w) - 0.00045, -e * H.half_nail(f)[0])
	return np.minimum(d, np.where(up, plate, 1.0))


H.finger_field = finger_field
H.palm_lines = palm_lines


def forearm(P):
	"""Two bones' worth of flat wrist that swells into three muscle groups and narrows to the elbow."""
	s = -P[..., 1]
	e = np.array((0.0, -L, -0.001))
	q = P * np.array((1 / 1.26, 1.0, 1.0), np.float32)
	core = cone(q, (0.0, 0.006, 0.0), (0.0, -0.095, -0.001), 0.0190, 0.0252)
	core = smin(core, cone(P, (0.0, -0.150, -0.001), e, 0.0310, 0.0345), 0.030)
	# the muscle on the thumb side, from the elbow to the wrist bone
	d = smin(core, blob(P, (-0.0135, -0.158, 0.0045), H.rot((0, 0, 1), -6) @ H.rot((1, 0, 0), 2), (0.0215, 0.098, 0.0215)), 0.026)
	# the mass on the palm side and the one along the back
	d = smin(d, blob(P, (0.0085, -0.160, -0.0115), H.rot((0, 0, 1), 6), (0.0250, 0.102, 0.0205)), 0.026)
	d = smin(d, blob(P, (0.0055, -0.160, 0.0120), H.rot((0, 0, 1), 4), (0.0210, 0.092, 0.0185)), 0.024)
	# the elbow: its point lies to the back on the little-finger side
	d = smin(d, blob(P, (0.0140, -L - 0.004, 0.0130), np.eye(3), (0.0190, 0.0230, 0.0190)), 0.016)
	d = smin(d, cone(P, e, (0.0, -END - 0.05, 0.0), 0.0375, 0.0460), 0.022)
	d = smin(d, blob(P, (0.0, -0.320, -0.0140), np.eye(3), (0.0330, 0.070, 0.0360)), 0.020) # biceps
	# the furrow along the outer bone, between the two masses
	furrow = gauss(P[..., 0] - 0.0270, 0.0060) * gauss(P[..., 2] - 0.0060, 0.0060) * np.clip((s - 0.035) / 0.05, 0, 1) * np.clip((0.20 - s) / 0.04, 0, 1)
	d = d + 0.0013 * furrow
	# cords on the inside of the wrist
	inside = np.clip(-P[..., 2] / 0.010, 0, 1) * np.clip((s + 0.004) / 0.012, 0, 1) * np.clip((0.085 - s) / 0.05, 0, 1)
	d = d - inside * (0.0011 * gauss(P[..., 0] + 0.0020 + s * 0.02, 0.0026) + 0.0010 * gauss(P[..., 0] + 0.0098 + s * 0.04, 0.0026))
	# creases where the wrist bends
	low = np.clip(-P[..., 2] / 0.008, 0, 1)
	for y0, deep in ((0.0040, 0.00075), (-0.0035, 0.00050)):
		d = d + low * deep * gauss(P[..., 1] - y0 - 0.0016 * np.cos(P[..., 0] * 95), 0.0011) * (np.abs(P[..., 0]) < 0.027)
	return d


def field(P):
	P = P.astype(np.float32)
	near_hand = P[..., 1] > -0.050
	d = forearm(P)
	if near_hand.any():
		h = np.full(P.shape[:-1], 0.05, np.float32)
		h[near_hand] = H.field(P[near_hand])
		# the old straight stub of the wrist hands over to the real forearm
		h = smax(h, -(P[..., 1] + 0.016), 0.016)
		d = smin(d, h, 0.010)
	top = np.clip(P[..., 2] / 0.010, 0, 1) * np.clip((0.082 - P[..., 1]) / 0.012, 0, 1) * np.clip((P[..., 1] + 0.150) / 0.07, 0, 1)
	if (top > 0).any():
		d = d - 0.00050 * top * gauss(vein_dist(P), 0.0024)
	return d


def surface(vox, lo, hi, block=24, f=field):
	"""The surface as quads: the field is worked out only in blocks the surface passes through."""
	import openvdb
	lo, hi = np.asarray(lo, float), np.asarray(hi, float)
	step = vox * block
	n = np.ceil((hi - lo) / step).astype(int)
	mid = [lo[i] + (np.arange(n[i]) + 0.5) * step for i in range(3)]
	C = np.stack(np.meshgrid(*mid, indexing="ij"), -1).reshape(-1, 3)
	D = f(C)
	hit = np.nonzero(np.abs(D) < step * 0.95 + 0.006)[0]
	idx = np.stack(np.unravel_index(hit, n), -1)
	g = openvdb.FloatGrid(0.02)
	off = np.stack(np.meshgrid(*[np.arange(block)] * 3, indexing="ij"), -1)
	for i in idx:
		o = i * block
		v = f((lo + (o + off) * vox).astype(np.float32))
		g.copyFromArray(np.clip(v, -0.02, 0.02).astype(np.float32), ijk=tuple(int(x) for x in o))
	pts, _, quads = g.convertToPolygons(0.0, 0.0)
	pts = pts * vox + lo
	a, b, c = pts[quads[::97, 0]], pts[quads[::97, 1]], pts[quads[::97, 2]]
	n = np.cross(b - a, c - a)
	out = np.stack([f(a + np.eye(3)[k] * vox) - f(a - np.eye(3)[k] * vox) for k in range(3)], -1)
	if np.median((n * out).sum(-1)) < 0: # faces look outwards
		quads = quads[:, ::-1]
	return pts, quads, len(idx)
