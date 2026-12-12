# Step 3 of the hands (1.23.0): cuts the old one-piece hands off a hunter model at the wrist and puts on the
# pair made by build_hand.py, with finger bones, forearm twist bones and the person's own skin colour.
#   blender -b --python tools/blender/add_hands.py -- WORKDIR in.glb out.glb
# in.glb = the 1.22.0 model (git show 08eb6a6:assets/hunters/hunter_tee.glb > in.glb). Needs WORKDIR/hand.npz,
# hand_pos.npy (build_hand.py) and grips.json (fit_grips.py). The rest of the body is not touched.
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hand_shape as H

WORK, SRC, DST = sys.argv[sys.argv.index("--") + 1:][:3]
WORK = WORK.rstrip("/") + "/"
D = np.load(WORK + "hand.npz")
GR = json.load(open(WORK + "grips.json"))
S = GR["scale"]
MIR = np.array((-1.0, 1, 1))
TEX = 1024


def smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig)
mount = bpy.data.objects["GunMount"].matrix_world.copy()
me = body.data
MW = np.array(body.matrix_world)
assert np.allclose(MW, np.eye(4), atol=1e-4), MW
bones = {b.name: (np.array(b.head_local), np.array(b.tail_local), np.array(b.matrix_local.to_3x3())) for b in rig.data.bones}
img = next(n.image for m in me.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
tw, th = img.size
px = np.empty(tw * th * 4, np.float32)
img.pixels.foreach_get(px)
px = px.reshape(th, tw, 4)[..., :3] # sRGB values as stored


def texel(uv):
	x = np.clip((uv[..., 0] % 1.0 * tw).astype(int), 0, tw - 1)
	y = np.clip((uv[..., 1] % 1.0 * th).astype(int), 0, th - 1)
	return px[y, x]


# --- everything per vertex (the importer already splits vertices at UV seams)
nv = len(me.vertices)
gi = {g.index: g.name for g in body.vertex_groups}
WT = {n: np.zeros(nv) for n in gi.values()}
for v in me.vertices:
	for g in v.groups:
		WT[gi[g.group]][v.index] = g.weight
co = np.array([v.co for v in me.vertices])
NO = np.zeros((nv, 3))
uv = np.zeros((nv, 2))
for p in me.polygons:
	for li in p.loop_indices:
		vi = me.loops[li].vertex_index
		uv[vi] = me.uv_layers.active.data[li].uv
		NO[vi] = me.corner_normals[li].vector
colr = np.zeros(nv)
ca = me.color_attributes[0]
for l in me.loops:
	colr[l.vertex_index] = ca.data[l.index if ca.domain == "CORNER" else l.vertex_index].color[0]
T = np.array([p.vertices[:] for p in me.polygons])
skin_like = lambda c: (c[..., 0] > 0.42) & (c[..., 0] > c[..., 1] * 1.08) & (c[..., 1] > 0.62 * c[..., 0] - 0.06) & (c[..., 1] >= c[..., 2] * 0.9)
drop_face = np.zeros(len(T), bool)
new_v, new_t, new_uv, new_n, new_c, new_w = [co], [], [uv], [NO], [colr], []
weights = {k: v.copy() for k, v in WT.items()}
new_bones = {}
atlas = np.zeros((TEX, TEX * 2, 3), np.float32)
hand_parts = []
cuts = []
pos_map = np.load(WORK + "hand_pos.npy")

for side in "LR":
	E, W0, Hb = bones["LowerArm" + side][0], bones["Hand" + side][0], WT["Hand" + side]
	a = H.unit(W0 - E)
	arm_w = WT["LowerArm" + side] + Hb
	t = (co - W0) @ a
	on = arm_w > 0.5
	c = texel(uv)
	# where the hand starts: the edge of a long sleeve, or else the thinnest place
	prof = []
	for d in np.arange(-0.085, 0.0, 0.004):
		m = on & (np.abs(t - d) < 0.006)
		if m.sum() < 5:
			continue
		q = co[m] - W0
		q = q - np.outer(q @ a, a)
		mid = (q.max(0) + q.min(0)) / 2
		r = np.linalg.norm(q - mid, axis=1)
		prof.append((d, r.mean(), skin_like(c[m]).mean(), mid))
	sleeve = np.mean([p[2] for p in prof[:6]]) < 0.4
	if sleeve:
		i = next((i for i, p in enumerate(prof) if p[2] > 0.5), len(prof) - 6)
		i = max(i - 1, 0)
	else:
		i = min(range(len(prof)), key=lambda i: prof[i][1] + abs(prof[i][0] + 0.045) * 0.08)
	cut, mid = prof[i][0], prof[i][3]
	O = W0 + mid * (1.0 if not sleeve else 0.8) + a * (cut + (0.036 if not sleeve else 0.030)) # the new wrist
	ax = H.unit(O - E)
	print("%s%s: %s, cut %.0f mm before the old joint, forearm %.3f -> %.3f m" % (os.path.basename(SRC), side, "sleeve" if sleeve else "bare arm",
		-cut * 1000, np.linalg.norm(W0 - E), np.linalg.norm(O - E)))
	# the way the palm faces at rest: as it does on the AK, so that the wrist is hardly twisted there
	g = GR["ak_left" if side == "L" else "ak_right"]
	Q = np.array(g["axes"])
	if side == "L":
		Q = (Q * MIR[:, None]) * MIR[None, :]
	Q = np.array(mount.to_3x3()) @ Q
	q = Vector(Q[:, 1]).rotation_difference(Vector(ax))
	Z = np.array(q @ Vector(Q[:, 2]))
	Z = H.unit(Z - ax * (Z @ ax))
	F = np.column_stack([np.cross(ax, Z), ax, Z]) # the hand's own axes
	sg = MIR if side == "L" else np.ones(3)

	# the old arm's surface, for the join and the colour
	armf = [k for k, f in enumerate(T) if on[f].all()]
	tree = BVHTree.FromPolygons([tuple(p) for p in co], [tuple(int(i) for i in T[k]) for k in armf])
	yc = cut + 0.0 # along a, from W0

	def blend_at(hit):
		f = T[armf[hit[2]]]
		A, B, C = co[f]
		v0, v1, v2 = B - A, C - A, np.array(hit[0]) - A
		d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1
		den = d00 * d11 - d01 * d01 or 1e-12
		v, w = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den
		return f, 1 - v - w, v, w

	def old_colour(p):
		f, x, y, z = blend_at(tree.find_nearest(Vector(p)))
		return texel(uv[f[0]] * x + uv[f[1]] * y + uv[f[2]] * z)

	def old_normal(hit, out):
		f, x, y, z = blend_at(hit)
		n = H.unit(NO[f[0]] * x + NO[f[1]] * y + NO[f[2]] * z)
		return n if n @ out > 0.2 else out

	V = D["V"] * S * sg
	N = D["N"] * sg
	P = O + V @ F.T
	N = N @ F.T
	if not sleeve: # the stump takes on the arm's own outline, then flows into the hand
		cen0 = W0 + mid + a * yc # centre of the arm where it is cut
		for k in range(len(P)):
			s = (P[k] - W0) @ a - yc # metres past the cut
			if s > 0.030:
				continue
			cen = cen0 + a * min(s, 0.0)
			axis_pt = O + ax * ((P[k] - O) @ ax)
			out = P[k] - axis_pt
			out = H.unit(out - a * (out @ a))
			hit = tree.ray_cast(Vector(cen + out * 0.09), Vector(-out))
			if hit[0] is None:
				continue
			r = np.array(hit[0]) + a * max(s, 0.0) - out * (0.0007 if s < 0.002 else 0.0)
			k2 = smooth(0.002, 0.030, s)
			P[k] = r * (1 - k2) + P[k] * k2
			N[k] = H.unit(old_normal(hit, out) * (1 - k2) + N[k] * k2)
	else: # inside the sleeve it must not poke through
		for k in range(len(P)):
			s = (P[k] - W0) @ a - yc
			if s < 0.010:
				axis_pt = O + ax * ((P[k] - O) @ ax)
				P[k] = axis_pt + (P[k] - axis_pt) * (1 - 0.30 * smooth(0.010, -0.010, s))
	keep = np.array([(p - W0) @ a - yc > (-0.018 if not sleeve else -0.030) for p in P])

	# colour: the person's own skin, worked into a hand
	near = on & (t < cut - 0.03) & (t > cut - 0.12) if not sleeve else (Hb > 0.6) & skin_like(c)
	cols = c[near & (skin_like(c) if not sleeve else True)]
	base = np.median(cols, axis=0)
	if sleeve: # the old painted hands were far too pink: lean on the face instead
		face = c[(WT["Head"] > 0.8) & skin_like(c)]
		face = face[face.sum(1) > np.median(face.sum(1))] # the lit half of it
		base = base * 0.15 + np.median(face, axis=0) * 0.85
	print("   skin", (base * 255).round().astype(int), "from", len(cols))
	pm = pos_map[..., :3]
	ok = np.abs(pm).sum(-1) > 1e-6
	X = pm[ok]
	lin = lambda v: np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)
	srgb = lambda v: np.where(v <= 0.0031308, v * 12.92, 1.055 * np.clip(v, 1e-9, None) ** (1 / 2.4) - 0.055)
	k = np.ones((len(X), 3))
	who, _ = H.closest_finger(X)
	g0 = H.gauss
	col = lambda m, rgb: 1 + m[:, None] * (np.array(rgb) - 1)
	palm = smooth(0.0, -0.009, X[:, 2] + 0.10 * np.clip(X[:, 1] - 0.09, 0, 1))
	k *= col(palm, (1.06, 0.97, 0.94))
	rng = np.random.default_rng(3)
	for fr_, am in ((55, 0.035), (140, 0.025), (420, 0.018)): # nobody's skin is one colour
		ph = rng.uniform(0, 6.28, (6, 1))
		dr = rng.normal(size=(6, 3))
		dr = dr / np.linalg.norm(dr, axis=1, keepdims=True) * fr_ * rng.uniform(0.7, 1.5, (6, 1))
		n = np.sin(X @ dr.T * 6.28 / 6.0 + ph.T).mean(1) * 2.0
		k *= 1 + n[:, None] * am * np.array((0.7, 1.15, 1.1))
	for fi, f in enumerate(H.NAMES):
		pts, fr = H.chain(f)
		rad = H.radii(f)
		mine = (who == fi).astype(float)
		for j in (0, 1, 2):
			d = np.linalg.norm(X - pts[j], axis=1)
			up = (X - pts[j]) @ fr[j][:, 2]
			k *= col(g0(d, rad[j] * (1.5 if j else 1.25)) * smooth(0.0, rad[j] * 0.7, up) * (0.9 if j else 0.6), (1.00, 0.80, 0.78)) # red knuckles
			if j:
				n = H.unit(fr[j - 1][:, 1] + fr[j][:, 1])
				al = (X - pts[j]) @ n
				k *= col(mine * g0(al, 0.0010) * smooth(0.2, -0.6, up / rad[j]) * 0.75, (0.80, 0.62, 0.58)) # creases
				for o_ in (-0.0028, 0.0, 0.0028):
					k *= col(mine * g0(al - o_, 0.0007) * smooth(0.5, 1.0, up / rad[j]) * 0.35, (0.84, 0.70, 0.66))
		tip = np.linalg.norm(X - (pts[3] - fr[2][:, 1] * rad[3]), axis=1)
		k *= col(mine * g0(tip, rad[3] * 1.5) * 0.8, (1.03, 0.84, 0.82))
		u, v, w = H.nail_uv(X, f)
		e = H.nail_edge(u, v)
		on_nail = mine * (np.abs(w) < 0.0011) * np.clip(e / 0.05 + 0.6, 0, 1)
		fold = mine * (np.abs(w) < 0.0030) * g0(e + 0.07, 0.07) * (v < 0.8)
		k *= col(fold * 0.7, (0.86, 0.66, 0.62))
		nail = np.array((1.10, 0.98, 0.98)) * np.ones((len(X), 3))
		nail *= col(g0(v + 1.0, 0.42) * smooth(0.95, 0.3, np.abs(u)), (1.10, 1.22, 1.24)) # the pale moon
		nail *= col(smooth(0.66, 0.80, v), (1.10, 1.34, 1.36)) # the free edge
		k = k * (1 - on_nail[:, None]) + nail * on_nail[:, None]
	k *= col(H.palm_lines(X), (0.78, 0.62, 0.58))
	back = smooth(0.004, 0.011, X[:, 2])
	vein = X[:, 0] - 0.013 - 0.006 * np.sin(X[:, 1] * 75) + (X[:, 1] - 0.05) * 0.25
	k *= col(back * g0(vein, 0.0030) * g0(X[:, 1] - 0.045, 0.035) * 0.6, (0.90, 0.97, 1.02))
	rgb = lin(base) * k
	if not sleeve: # at the join it is the arm's own colour
		Pw = O + (X * S * sg) @ F.T
		s = (Pw - W0) @ a - yc
		mix = smooth(0.034, 0.004, s)
		idx = np.nonzero(mix > 0.004)[0]
		oc = np.array([old_colour(Pw[i] + a * min(0.0, 0.0 - s[i])) for i in idx])
		rgb[idx] = rgb[idx] * (1 - mix[idx, None]) + lin(oc) * mix[idx, None]
	im = np.zeros((TEX, TEX, 3), np.float32)
	im[ok] = np.clip(srgb(np.clip(rgb, 0, 1)), 0, 1)
	for _ in range(6): # bleed past the edges of the UV islands
		bad = ~ok
		acc, cnt = np.zeros_like(im), np.zeros((TEX, TEX, 1), np.float32)
		for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
			o2 = np.roll(ok, (dy, dx), (0, 1))
			acc += np.roll(im, (dy, dx), (0, 1)) * o2[..., None]
			cnt += o2[..., None]
		fill = bad & (cnt[..., 0] > 0)
		im[fill] = (acc / np.maximum(cnt, 1))[fill]
		ok = ok | fill
	im[~ok] = base
	off = 0 if side == "L" else 1
	atlas[:, off * TEX:(off + 1) * TEX] = im
	hand_parts.append((side, P, N, keep, F, O, E, ax, sg, off))

	# the old forearm: the turn of the wrist spreads along it
	u = (co - E) @ ax / np.linalg.norm(O - E)
	wa, wb = smooth(0.06, 0.45, u), smooth(0.48, 0.90, u)
	fore = arm_w.copy()
	weights["LowerArm" + side] = fore * (1 - wa)
	weights["TwistA" + side] = fore * wa * (1 - wb)
	weights["TwistB" + side] = fore * wa * wb
	weights["Hand" + side] = np.zeros(nv)
	cuts.append((side, W0 + a * yc, a, {int(i) for k in armf for i in T[k]}))

# --- cut the old hands off
NAMES = list(weights)
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
lay_n = bm.verts.layers.float_vector.new("n0")
lay_u = bm.verts.layers.float_vector.new("uv0")
lay_w = [bm.verts.layers.float.new("w_" + n) for n in NAMES]
for i, v in enumerate(bm.verts):
	v[lay_n] = NO[i]
	v[lay_u] = (uv[i][0], uv[i][1], colr[i])
	for l, n in zip(lay_w, NAMES):
		v[l] = weights[n][i]
marks = bm.faces.layers.int.new("arm")
for f in bm.faces:
	for k, (_, _, _, vs) in enumerate(cuts):
		if all(v.index in vs for v in f.verts):
			f[marks] = k + 1
for k, (side, at, a, _) in enumerate(cuts):
	fs = [f for f in bm.faces if f[marks] == k + 1]
	geom = fs + list({e for f in fs for e in f.edges}) + list({v for f in fs for v in f.verts})
	bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=Vector(at), plane_no=Vector(a), clear_outer=False)
	gone = [f for f in bm.faces if f[marks] == k + 1 and (f.calc_center_median() - Vector(at)).dot(Vector(a)) > 0]
	bmesh.ops.delete(bm, geom=gone, context="FACES")
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
# anything of the old hands that is still about (loose flaps hung on both hand and body)
bm.verts.index_update()
bm.verts.ensure_lookup_table()
B_co = [v.co[:] for v in bm.verts]
B_n = [v[lay_n][:] for v in bm.verts]
B_u = [v[lay_u][:] for v in bm.verts]
B_w = [[v[l] for l in lay_w] for v in bm.verts]
B_t = [tuple(v.index for v in f.verts) for f in bm.faces]
bm.free()
print("body", nv, "->", len(B_co), "verts,", len(T), "->", len(B_t), "tris")

# --- the new mesh: body (material 0) + both hands (material 1)
fingers = [f + str(k) for f in H.NAMES for k in (1, 2, 3)]
ALL = NAMES + [f + s for s in "LR" for f in fingers]
verts, norms, uvs, cols, wts, tris, mats = list(B_co), list(B_n), [u[:2] for u in B_u], [u[2] for u in B_u], [], list(B_t), [0] * len(B_t)
for w in B_w:
	wts.append({n: x for n, x in zip(NAMES, w) if x > 0.002})
hn = list(D["names"])
for side, P, N, keep, F, O, E, ax, sg, off in hand_parts:
	u = (P - E) @ ax / np.linalg.norm(O - E)
	wa, wb = smooth(0.06, 0.45, u), smooth(0.48, 0.90, u)
	index = {}

	def vert(i, uvc):
		key = (int(i), round(float(uvc[0]), 5), round(float(uvc[1]), 5))
		if key not in index:
			index[key] = len(verts)
			verts.append(tuple(P[i]))
			norms.append(tuple(N[i]))
			uvs.append(((float(uvc[0]) + off) * 0.5, float(uvc[1])))
			cols.append(0.0)
			w = {}
			for n, x in zip(hn, D["W"][i]):
				if x <= 0.002:
					continue
				if n == "Arm":
					for m, y in (("LowerArm", 1 - wa[i]), ("TwistA", wa[i] * (1 - wb[i])), ("TwistB", wa[i] * wb[i])):
						if y * x > 0.002:
							w[m + side] = w.get(m + side, 0) + x * y
				else:
					w[n + side] = w.get(n + side, 0) + x
			wts.append(w)
		return index[key]
	for f, c3 in zip(D["T"], D["UV"]):
		if not keep[f].all():
			continue
		ids = [vert(i, c3[j]) for j, i in enumerate(f)]
		tris.append(tuple(ids if side == "R" else ids[::-1]))
		mats.append(1)
nm = bpy.data.meshes.new("Body")
nm.from_pydata([tuple(v) for v in verts], [], tris)
nm.materials.append(me.materials[0])
hm = bpy.data.materials.new("hands")
hm.use_nodes = True
bs = hm.node_tree.nodes["Principled BSDF"]
bs.inputs["Roughness"].default_value = 0.6
ai = bpy.data.images.new("hands_" + os.path.basename(DST).split(".")[0], TEX * 2, TEX)
ai.pixels.foreach_set(np.concatenate([atlas, np.ones((TEX, TEX * 2, 1), np.float32)], -1).ravel())
ai.filepath_raw = WORK + ai.name + ".jpg"
ai.file_format = "JPEG"
bpy.context.scene.render.image_settings.quality = 92
ai.save()
ai.pack()
tn = hm.node_tree.nodes.new("ShaderNodeTexImage")
tn.image = ai
hm.node_tree.links.new(tn.outputs["Color"], bs.inputs["Base Color"])
nm.materials.append(hm)
nm.polygons.foreach_set("material_index", mats)
nm.polygons.foreach_set("use_smooth", [True] * len(tris))
ul = nm.uv_layers.new(name="UVMap")
lv = np.array([l.vertex_index for l in nm.loops])
ul.data.foreach_set("uv", np.array(uvs, np.float32)[lv].ravel())
ca = nm.color_attributes.new(name="Color", type="BYTE_COLOR", domain="POINT")
ca.data.foreach_set("color", np.array([(c, 0, 0, 1) for c in cols], np.float32).ravel())
nm.normals_split_custom_set_from_vertices([tuple(H.unit(n)) if np.linalg.norm(n) > 1e-6 else (0, 0, 1) for n in norms])

# --- bones
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
eb = rig.data.edit_bones


def bone(name, parent, head, axes, length):
	b = eb.get(name) or eb.new(name)
	b.head = Vector(head)
	b.tail = Vector(np.asarray(head) + axes[:, 1] * length)
	b.align_roll(Vector(axes[:, 2]))
	b.parent = eb[parent]
	b.use_connect = False


for side, P, N, keep, F, O, E, ax, sg, off in hand_parts:
	lo = eb["LowerArm" + side]
	lo.tail = Vector(O)
	bone("TwistA" + side, "LowerArm" + side, E, F, 0.1)
	bone("TwistB" + side, "LowerArm" + side, E + ax * 0.12, F, 0.08)
	bone("Hand" + side, "LowerArm" + side, O, F, 0.09)
	for f in H.NAMES:
		pts, fr = H.chain(f)
		for k in range(3):
			A = np.asarray(fr[k])
			if side == "L":
				A = (A * MIR[:, None]) * MIR[None, :]
			bone(f + str(k + 1) + side, "Hand" + side if k == 0 else f + str(k) + side, O + F @ (pts[k] * S * sg), F @ A, H.lengths(f)[k] * S)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.data.objects.remove(body)
ob = bpy.data.objects.new("Body", nm)
bpy.context.scene.collection.objects.link(ob)
vg = {n: ob.vertex_groups.new(name=n) for n in ALL}
for i, w in enumerate(wts):
	top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
	tot = sum(x for _, x in top) or 1.0
	for n, x in top:
		vg[n].add([i], x / tot, "REPLACE")
ob.parent = rig
ob.modifiers.new("Armature", "ARMATURE").object = rig
bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_yup=True, export_skins=True, export_animations=False,
	export_cameras=False, export_lights=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
	export_def_bones=False, export_rest_position_armature=True, export_jpeg_quality=92)
print("exported", DST, len(verts), "verts", len(tris), "tris", len(rig.data.bones), "bones")
