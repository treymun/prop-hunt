# Step 3 of the first-person arms: the pair on its skeleton, with the shirt's sleeves, a wristwatch and a cord bracelet.
#   blender -b --python fit_arms.py -- WORKDIR out.glb
# The skeleton is the hunters' own (assets/hunters/hunter_tee.glb), only with the upper arms nearly straight at rest,
# so HunterBody's solver and every grip of HandPoses work on it unchanged.
import bpy, bmesh, sys, os, time, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arm_shape as A
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
WORK, DST = args[0].rstrip("/") + "/", args[1]
S = 1.14 # fit_grips.py SCALE
MIR = np.array((-1.0, 1, 1))
BEND = math.radians(24)
D = np.load(WORK + "arm.npz")
SKIN = [str(n) for n in D["names"]]
t0 = time.time()
say = lambda *a: print("FIT", round(time.time() - t0), "s", *a, flush=True)


def smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


unit = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)

# ------------------------------------------------------------------ the skeleton
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="C:/PropHunt/assets/hunters/hunter_tee.glb")
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
	bpy.data.objects.remove(o)
bn = {b.name: (np.array(b.head_local), np.array(b.matrix_local.to_3x3())) for b in rig.data.bones}
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
eb = rig.data.edit_bones
SIDE = {}
for side in "LR":
	U, E, O = bn["UpperArm" + side][0], bn["LowerArm" + side][0], bn["Hand" + side][0]
	F = bn["Hand" + side][1]
	sh = F.T @ (U - E)
	p = unit(np.array((sh[0], 0, sh[2])))
	way = np.array((0, -math.cos(BEND), 0)) + p * math.sin(BEND)
	b = eb["UpperArm" + side]
	b.head = Vector(E + F @ way * np.linalg.norm(U - E))
	b.tail = Vector(E)
	SIDE[side] = (E, O, F, p)
bpy.ops.object.mode_set(mode="OBJECT")


def arm_share(V, side):
	"""What each bone of the arm (not the hand) has of points in fitted hand axes, before the elbow's bend."""
	E, O, F, p = SIDE[side]
	Le = np.linalg.norm(O - E)
	u = (V[:, 1] + Le) / Le # 0 elbow .. 1 wrist
	up = 1 - smooth(-0.13, 0.13, u)
	wa, wb = smooth(0.06, 0.50, u), smooth(0.45, 0.92, u)
	return np.stack([up, (1 - up) * (1 - wa), (1 - up) * wa * (1 - wb), (1 - up) * wa * wb], 1)


def fit(V, N, side):
	"""From the one right arm of arm_shape.py to this skeleton's: (points, normals, bone shares)."""
	E, O, F, p = SIDE[side]
	sg = MIR if side == "L" else np.ones(3)
	V, N = V * S * sg, N * sg
	Le = np.linalg.norm(O - E)
	y = V[:, 1]
	V[:, 1] = np.where(y < 0, y * (1 + (Le / (A.L * S) - 1) * smooth(0.0, -A.L * S * 0.5, y)), y)
	share = arm_share(V, side)
	ang = BEND * share[:, 0]
	q = V - np.array((0, -Le, 0))
	al, ac = -q[:, 1], q @ p
	ca, sa = np.cos(ang), np.sin(ang)
	turn = lambda a, c: (a * ca - c * sa - a, a * sa + c * ca - c)
	da, dc = turn(al, ac)
	V = V + np.outer(da, (0, -1, 0)) + np.outer(dc, p)
	da, dc = turn(-N[:, 1], N @ p)
	N = N + np.outer(da, (0, -1, 0)) + np.outer(dc, p)
	return O + V @ F.T, unit(N @ F.T), share


def build(name, parts, mat, sides="LR"):
	"""One skinned mesh from parts [(V, N, faces, loop uv, shares or None, colour or None)] in the right arm's axes.
	`shares` = the skin's own weights (columns of SKIN); without them a part hangs on the arm's bones by its place."""
	verts, norms, uvs, cols, wts, tris = [], [], [], [], [], []
	for side in sides:
		for V, N, T, UV, W, C in parts:
			P, Q, share = fit(V.copy(), N.copy(), side)
			seen = {}
			for f, c3 in zip(T, UV):
				ids = []
				for i, c in zip(f, c3):
					key = (int(i), round(float(c[0]), 5), round(float(c[1]), 5))
					if key not in seen:
						seen[key] = len(verts)
						verts.append(tuple(P[i]))
						norms.append(tuple(Q[i]))
						uvs.append((float(c[0]), float(c[1])))
						cols.append(float(C[i]) if C is not None else 1.0)
						w = {}
						arm = W[i, SKIN.index("Arm")] if W is not None else 1.0
						for b, x in zip(("UpperArm", "LowerArm", "TwistA", "TwistB"), share[i]):
							if x * arm > 0.002:
								w[b + side] = x * arm
						if W is not None:
							for b, x in zip(SKIN, W[i]):
								if b != "Arm" and x > 0.002:
									w[b + side] = x
						wts.append(w)
					ids.append(seen[key])
				tris.append(tuple(ids if side == "R" else ids[::-1]))
	me = bpy.data.meshes.new(name)
	me.from_pydata(verts, [], tris)
	me.polygons.foreach_set("use_smooth", [True] * len(tris))
	lv = np.array([l.vertex_index for l in me.loops])
	me.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(uvs, np.float32)[lv].ravel())
	ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
	g = np.array(cols, np.float32)
	ca.data.foreach_set("color", np.stack([g, g, g, np.ones_like(g)], 1).ravel())
	me.normals_split_custom_set_from_vertices(norms)
	me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
	ob = bpy.data.objects.new(name, me)
	bpy.context.scene.collection.objects.link(ob)
	vg = {}
	for i, w in enumerate(wts):
		best = sorted(w.items(), key=lambda kv: -kv[1])[:4]
		tot = sum(x for _, x in best) or 1.0
		for n, x in best:
			if n not in vg:
				vg[n] = ob.vertex_groups.new(name=n)
			vg[n].add([i], x / tot, "REPLACE")
	ob.parent = rig
	ob.modifiers.new("Armature", "ARMATURE").object = rig
	say(name, len(verts), "verts", sum(len(t) - 2 for t in tris), "tris")
	return ob


def grid_normals(P, loop_u=True):
	"""Normals of a (rings, around, 3) grid that runs around the arm; they look away from its middle."""
	du = np.roll(P, -1, 1) - np.roll(P, 1, 1)
	dv = np.empty_like(P)
	dv[1:-1] = P[2:] - P[:-2]
	dv[0], dv[-1] = P[1] - P[0], P[-1] - P[-2]
	return unit(np.cross(du, dv))


def grid(P, N, u_rep, v_at, flip=False):
	"""Faces and uvs of such a grid; v_at = the v of each ring."""
	R, K = P.shape[:2]
	T, UV = [], []
	for i in range(R - 1):
		for j in range(K):
			a, b = i * K + j, i * K + (j + 1) % K
			u0, u1 = j / K * u_rep, (j + 1) / K * u_rep
			f, c = [a, b, b + K, a + K], [(u0, v_at[i]), (u1, v_at[i]), (u1, v_at[i + 1]), (u0, v_at[i + 1])]
			T.append(f[::-1] if flip else f)
			UV.append(c[::-1] if flip else c)
	return P.reshape(-1, 3), N.reshape(-1, 3), T, UV


def outwards(P, N, T, mid):
	"""True if the faces of T look the way N does."""
	a = P[[t[0] for t in T]]
	n = np.cross(P[[t[1] for t in T]] - a, P[[t[2] for t in T]] - a)
	return (n * N[[t[0] for t in T]]).sum() > 0


def tube_part(P, v_at, u_rep=1, colour=None):
	N = grid_normals(P)
	mid = P.mean(1, keepdims=True)
	if (N * (P - mid)).sum() < 0:
		N = -N
	V, n, T, UV = grid(P, N, u_rep, v_at)
	if not outwards(V, n, T, mid):
		T, UV = [t[::-1] for t in T], [c[::-1] for c in UV]
	return (V, n, T, UV, None, colour)


# ------------------------------------------------------------------ skin: the hands, and the rest apart (a sleeve hides it)
V, N, T, UV, W = D["V"], D["N"], D["T"], D["UV"], D["W"]
low = V[T][:, :, 1].mean(1) < -0.030
build("Hands", [(V, N, T[~low], UV[~low], W, None)], "skin")
build("Forearms", [(V, N, T[low], UV[low], W, None)], "skin")

# ------------------------------------------------------------------ the sleeves of a black shirt
P = np.load(WORK + "sleeve.npy")
full = P.copy()
P = P[::2, ::2] # every other point; the folds' shading comes from all of them
Nf = grid_normals(full)
if (Nf * (full - full.mean(1, keepdims=True))).sum() < 0:
	Nf = -Nf
soft = full.copy()
for _ in range(60):
	soft = 0.5 * soft + 0.25 * (np.roll(soft, 1, 1) + np.roll(soft, -1, 1))
	soft[1:-1] = 0.5 * soft[1:-1] + 0.25 * (soft[2:] + soft[:-2])
deep = ((soft - full) * Nf).sum(-1) # metres below the general surface
shade = np.clip(1.0 - smooth(-0.0005, 0.0060, deep) * 0.62, 0.3, 1.0)
run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=-1).mean(1))]) / 0.29
keep = P[..., 1].mean(1) > -0.30
Vs, Ns, Ts, Us = grid(P, Nf[::2, ::2], 1, run)
if not outwards(Vs, Ns, Ts, None):
	Ts, Us = [t[::-1] for t in Ts], [c[::-1] for c in Us]
cloth = (Vs, Ns, Ts, Us, None, shade[::2, ::2].ravel())


def ring(y, a, b, n=72, off=0.0, seam=None, e=2.25):
	"""A closed cross-section: superellipse of half width a and half thickness b, with an overlapping end at `seam`."""
	w = np.arange(n) / n * 2 * math.pi
	c, s = np.cos(w), np.sin(w)
	r = (np.abs(c / (a + off)) ** e + np.abs(s / (b + off)) ** e) ** (-1 / e)
	if seam is not None: # the buttoned end lies on top of the other
		d = (w - seam + math.pi) % (2 * math.pi) - math.pi
		r = r + 0.0016 * smooth(-0.02, 0.02, d) * smooth(1.1, 0.55, d)
	return np.stack([r * c, np.full(n, y), r * s - 0.001], 1)


A0, B0, SEAM = 0.0368, 0.0305, math.radians(-62)
prof = [ # (y, outwards) round the cuff: outside, over the edge and back inside
	(-0.0520, -0.0012), (-0.0505, 0.0012), (-0.0470, 0.0018), (-0.0400, 0.0019), (-0.0250, 0.0017), (-0.0120, 0.0016), (-0.0030, 0.0017),
	(0.0015, 0.0016), (0.0032, 0.0007), (0.0034, -0.0005), (0.0020, -0.0013), (-0.0100, -0.0014), (-0.0300, -0.0012)]
cuff = np.array([ring(y, A0 + 0.0012 * smooth(-0.03, 0.0, y), B0 + 0.0012 * smooth(-0.03, 0.0, y), off=o, seam=SEAM) for y, o in prof])
cN = grid_normals(cuff)
mid = cuff[1:7]
if (cN[1:7] * (mid - mid.mean(1, keepdims=True))).sum() < 0:
	cN = -cN
run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(cuff, axis=0), axis=-1).mean(1))]) / 0.29
Vc, Nc, Tc, Uc = grid(cuff, cN, 1, run)
if not outwards(Vc, Nc, Tc, None):
	Tc, Uc = [t[::-1] for t in Tc], [c[::-1] for c in Uc]
w = np.arange(72) / 72 * 2 * math.pi
edge = (w - SEAM + math.pi) % (2 * math.pi) - math.pi
cshade = np.ones((len(prof), 72)) - 0.45 * np.exp(-((edge + 0.03) / 0.03) ** 2)[None]
cshade[0] *= 0.45
cshade[-4:] *= np.array([0.8, 0.6, 0.35, 0.2])[:, None]


def solid(make, at, frame, uv=0.0, colour=1.0, sub=0):
	"""A bmesh thing placed at `at` with the columns of `frame` as its axes."""
	bm = bmesh.new()
	make(bm)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
	me = bpy.data.meshes.new("t")
	bm.to_mesh(me)
	bm.free()
	me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
	me.set_sharp_from_angle(angle=math.radians(40))
	P_, N_, T_, U_ = [], [], [], []
	cn = me.corner_normals
	for p_ in me.polygons: # every corner its own point: flat and round faces side by side
		f = []
		for li in p_.loop_indices:
			v = me.vertices[me.loops[li].vertex_index].co
			P_.append(at + frame @ np.array(v))
			N_.append(frame @ np.array(cn[li].vector))
			f.append(len(P_) - 1)
		T_.append(f)
		U_.append([(uv, 0.5)] * len(f))
	return (np.array(P_), np.array(N_), T_, U_, None, np.full(len(P_), colour))


def lathe(prof_, n=24):
	def make(bm):
		rings = [[bm.verts.new((r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z)) for j in range(n)] for r, z in prof_]
		for a, b in zip(rings[:-1], rings[1:]):
			for j in range(n):
				bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
		bm.faces.new(rings[0][::-1])
		bm.faces.new(rings[-1])
	return make


def on_arm(theta, y, a, b, off):
	"""A place on the superellipse round the wrist and the axes there: (across, along the arm, outwards)."""
	p0 = ring(y, a, b, 720, off)
	i = int(round(theta / (2 * math.pi) * 720)) % 720
	t = unit(p0[(i + 1) % 720] - p0[i - 1])
	up = np.array((0.0, 1.0, 0.0))
	out = unit(np.cross(up, t)) # right-handed: t, up, out
	if out @ (p0[i] - p0.mean(0)) < 0:
		out = -out
	return p0[i], np.stack([np.cross(up, out), up, out], 1)


at, fr = on_arm(SEAM + 0.26, -0.024, A0, B0, 0.0036)
button = [solid(lathe([(0.0046, 0.0), (0.0054, 0.0007), (0.0054, 0.0014), (0.0046, 0.0021), (0.0036, 0.0017), (0.0006, 0.0015)], 22), at, fr, colour=0.9)]
for hx in (-1, 1):
	for hy in (-1, 1):
		button.append(solid(lathe([(0.0006, 0.0), (0.0006, 0.00172)], 8), at + fr @ np.array((hx * 0.0012, hy * 0.0012, 0)), fr, colour=0.08))
build("Sleeves", [cloth, (Vc, Nc, Tc, Uc, None, cshade.ravel())], "shirt")
build("Buttons", button, "button")


# ------------------------------------------------------------------ things on the left wrist
def wrist_line(y, n=96, off=0.0):
	"""The arm's own outline there, with its dents bridged as a strap does."""
	w = np.arange(n) / n * 2 * math.pi
	dr = np.stack([np.cos(w), np.zeros(n), np.sin(w)], 1)
	lo, hi = np.full(n, 0.005), np.full(n, 0.06)
	for _ in range(22):
		m = (lo + hi) / 2
		ins = A.field(dr * m[:, None] + np.array((0, y, 0))) < 0
		lo, hi = np.where(ins, m, lo), np.where(ins, hi, m)
	q = dr * lo[:, None]
	# convex hull seen from the middle
	best = np.zeros(n)
	for k in range(n):
		nrm = dr[k]
		h = (q @ nrm).max() # support in that direction
		best[k] = h
	r = np.array([min((best[k] / max(dr[k] @ d, 1e-6)) for k in range(n) if dr[k] @ d > 0.2) for d in dr])
	return dr * (r + off)[:, None] + np.array((0, y, 0))


YW = -0.034
half = 0.0088
outline = [(-half, 0.0002), (-half, 0.0020), (-half + 0.0008, 0.0029), (-0.0040, 0.0031), (0.0, 0.0032), (0.0040, 0.0031), (half - 0.0008, 0.0029), (half, 0.0020), (half, 0.0002)]
TURN = math.radians(256) # where on the wrist the watch sits: 90 = straight on the back, 180 = over the thumb, 270 = on the inside
# (worn on the inside, as shooters do: there the player can read it past the gun)
strap = []
ww = np.arange(96) / 96 * 2 * math.pi
near = np.abs((ww - TURN + math.pi) % (2 * math.pi) - math.pi)
taper = 1.0 + 0.24 * smooth(1.2, 0.3, near)
lines = {}
for y, o in outline:
	base = wrist_line(YW + y, off=0.0) if y not in lines else lines[y]
	lines[y] = base
	mean = base.copy()
	mean[:, 1] = YW + y * taper
	d = unit(mean * np.array((1, 0, 1)))
	strap.append(mean + d * o)
strap = np.array(strap)
holes = np.ones(strap.shape[:2])
part_strap = tube_part(strap, [0.0] * len(strap), 1, holes.ravel())
b0 = wrist_line(YW)
i = int(round(TURN / (2 * math.pi) * 96)) % 96
dirn = unit(b0[i] * np.array((1, 0, 1)))
outn = unit(np.cross(np.array((0, 1.0, 0)), b0[(i + 1) % 96] - b0[i - 1]))
if outn @ dirn < 0:
	outn = -outn
fw = np.stack([unit(np.cross(np.array((0, 1.0, 0)), outn)), np.array((0, 1.0, 0)), outn], 1)
aw = b0[i] + outn * 0.0008


def box(sx, sy, sz, bevel, seg=3):
	def make(bm):
		bmesh.ops.create_cube(bm, size=1.0)
		for v in bm.verts:
			v.co = (v.co.x * sx, v.co.y * sy, v.co.z * sz)
		bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=bevel, segments=seg, affect="EDGES", profile=0.6)
	return make


def corner_box(sx, sy, z0, z1, cut, bevel):
	"""A case with its corners cut off, like the plastic watches of the eighties."""
	def make(bm):
		pts = [(sx, sy - cut), (sx - cut, sy), (cut - sx, sy), (-sx, sy - cut), (-sx, cut - sy), (cut - sx, -sy), (sx - cut, -sy), (sx, cut - sy)]
		a = [bm.verts.new((x, y, z0)) for x, y in pts]
		b = [bm.verts.new((x, y, z1)) for x, y in pts]
		bm.faces.new(a[::-1])
		bm.faces.new(b)
		for j in range(8):
			bm.faces.new((a[j], a[(j + 1) % 8], b[(j + 1) % 8], b[j]))
		bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES", profile=0.6)
	return make


P0 = lambda x, y, z: aw + fw @ np.array((x, y, z))
body = [part_strap,
	solid(corner_box(0.0172, 0.0185, -0.0010, 0.0066, 0.0050, 0.0009), aw, fw, colour=1.0),
	solid(corner_box(0.0150, 0.0150, 0.0060, 0.0086, 0.0040, 0.0006), aw, fw, colour=0.8),
	solid(box(0.0150, 0.0060, 0.0055, 0.0014), P0(0, 0.0185, 0.0012), fw), solid(box(0.0150, 0.0060, 0.0055, 0.0014), P0(0, -0.0185, 0.0012), fw)]
build("WatchBody", body, "watch_plastic", "L")
metal = []
for sx in (-1, 1):
	for y in (-0.0085, 0.0085):
		rot = fw @ np.array(((0, 0, sx), (0, 1, 0), (-sx, 0, 0)), float)
		metal.append(solid(lathe([(0.0019, 0.0), (0.0019, 0.0013), (0.0015, 0.0017)], 14), P0(sx * 0.0170, y, 0.0032), rot))
for sx in (-1, 1):
	for y in (-0.0158, 0.0158):
		metal.append(solid(lathe([(0.0009, 0.0), (0.0009, 0.0004), (0.0007, 0.0005)], 10), P0(sx * 0.0112, y, 0.0064), fw))
# buckle on the inside of the wrist
j = int(round(((TURN + math.pi) % (2 * math.pi)) / (2 * math.pi) * 96)) % 96
qn = unit(b0[j] * np.array((1, 0, 1)))
fb = np.stack([unit(np.cross(np.array((0, 1.0, 0)), qn)), np.array((0, 1.0, 0)), qn], 1)
for x in (-0.0062, 0.0062):
	metal.append(solid(box(0.0020, 0.0225, 0.0020, 0.0006, 2), b0[j] + fb @ np.array((x, 0, 0.0040)), fb))
for y in (-0.0105, 0.0105):
	metal.append(solid(box(0.0140, 0.0020, 0.0020, 0.0006, 2), b0[j] + fb @ np.array((0, y, 0.0040)), fb))
metal.append(solid(box(0.0120, 0.0016, 0.0014, 0.0005, 2), b0[j] + fb @ np.array((0, 0, 0.0046)), fb))
build("WatchMetal", metal, "watch_metal", "L")
fx, fy = 0.0128, 0.0128
thumb = b0[48] - b0.mean(0)
up = fw[:, 0] if fw[:, 0] @ thumb > 0 else -fw[:, 0] # 12 o'clock is towards the thumb, so the figures run along the arm
rt = np.cross(up, outn)
mid = P0(0, 0, 0.0096) # (all of this is mirrored for the left arm, so the picture is written mirrored here)
q = np.array([mid - rt * fx - up * fy, mid + rt * fx - up * fy, mid + rt * fx + up * fy, mid - rt * fx + up * fy])
build("WatchFace", [(q, np.repeat(outn[None], 4, 0), [[0, 1, 2, 3]], [[(1, 0), (0, 0), (0, 1), (1, 1)]], None, None)], "watch_face", "L")

# the sniper's bracelet: three strands of cord, plaited
n = 182
th = np.arange(n) / n * 2 * math.pi
YB = -0.030
bl = wrist_line(YB, n)
dr = unit(bl * np.array((1, 0, 1)))
cords = []
for k in range(3):
	ph = 13 * th + 2 * math.pi * k / 3
	c = bl + dr * (0.0030 + 0.0019 * np.sin(2 * ph))[:, None] + np.array((0, 1.0, 0)) * (0.0056 * np.sin(ph))[:, None]
	tn = unit(np.roll(c, -1, 0) - np.roll(c, 1, 0))
	s1 = unit(np.cross(tn, dr))
	s2 = np.cross(s1, tn)
	ang = np.arange(6) / 6 * 2 * math.pi
	P = c[None] + 0.00235 * (np.cos(ang)[:, None, None] * s1[None] + np.sin(ang)[:, None, None] * s2[None])
	nn = np.cos(ang)[:, None, None] * s1[None] + np.sin(ang)[:, None, None] * s2[None]
	V_, T_, U_ = P.reshape(-1, 3), [], []
	for a in range(6):
		for j in range(n):
			f = [a * n + j, a * n + (j + 1) % n, (a + 1) % 6 * n + (j + 1) % n, (a + 1) % 6 * n + j]
			T_.append(f)
			U_.append([(j * 0.5, a / 8), ((j + 1) * 0.5, a / 8), ((j + 1) * 0.5, (a + 1) / 8), (j * 0.5, (a + 1) / 8)])
	if not outwards(V_, nn.reshape(-1, 3), T_, None):
		T_, U_ = [t[::-1] for t in T_], [u[::-1] for u in U_]
	lowc = np.repeat(np.sin(2 * ph)[None], 6, 0) * 0.5 + 0.5
	cords.append((V_, nn.reshape(-1, 3), T_, U_, None, (0.55 + 0.45 * lowc).ravel() * (1.0 if k < 2 else 0.999)))
build("Bracelet", cords[:2], "cord", "L")
build("BraceletMark", cords[2:], "cord_mark", "L")

bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_yup=True, export_skins=True, export_animations=False,
	export_cameras=False, export_lights=False, export_def_bones=False, export_rest_position_armature=True, export_tangents=True, export_materials="EXPORT",
	export_vertex_color="ACTIVE", export_all_vertex_colors=True)
say("exported", DST, os.path.getsize(DST) // 1024, "KB")
