# Turns a Tripo gun (a million triangles, made from the pictures gun_refs.py draws) into the game's gun (1.23.0).
#   blender -b --python tools/blender/fit_tripo_gun.py -- raw.glb ref.blend ak47|shotgun|sniper|pistol|smg|carbine|marksman|lmg|magnum|autoshot|raygun|bullpup|battle|pdw|double|mpistol|cannon OUTDIR
#       [tris=42000] [size=4096] [mirror=1] [align]
#   align = only line it up and write OUTDIR/<gun>_align*.png. mirror = Tripo built it left-handed (look where the
#   port and the bolt are): swap the sides.
# raw.glb has to be a plain GLB (tools/blender/decompress_glb.py). What it does:
#   1. turns, scales and moves the model onto the drawing it was made from, so the trigger is the origin, the
#      bore is level and every part is where the hands, the sights and the muzzle flash expect it;
#   2. cuts the part that moves loose ("Mag", "Pump" or "Bolt"), by which drawn part each triangle lies on, and
#      closes what that uncovers with the drawing's own hidden parts (tube and barrel, bolt body, magazine well);
#   3. makes a light copy and bakes colour, surface direction, shine and metal from the full model onto it.
# Writes OUTDIR/<gun>.glb with the moving part as a node of its own, its origin at the gun's.
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

args = sys.argv[sys.argv.index("--") + 1:]
RAW, REF, GUN, OUT = args[:4]
OPT = dict(a.split("=") for a in args[4:] if "=" in a)
TRIS, SIZE = int(OPT.get("tris", 42000)), int(OPT.get("size", 4096))
OUT = OUT.rstrip("/\\") + "/"
SCALE, BORE = {"ak47": (1.41, 0.012), "shotgun": (1.257, 0.030), "sniper": (1.28, 0.045), "pistol": (1.30, 0.020), "smg": (1.32, 0.016),
	"carbine": (1.34, 0.014), "marksman": (1.28, 0.030), "lmg": (1.30, 0.016), "magnum": (1.34, 0.026), "autoshot": (1.28, 0.018), "raygun": (1.30, 0.020),
	"bullpup": (1.34, 0.016), "battle": (1.28, 0.016), "pdw": (1.34, 0.016), "double": (1.26, 0.030), "mpistol": (1.30, 0.020), "cannon": (1.32, 0.024),
	"coil": (1.30, 0.020), "cryo": (1.30, 0.020), "tide": (1.30, 0.020)}[GUN] # (as in gun_refs.py)
RAYLIKE = ("raygun", "coil", "cryo", "tide") # (1.33.0: the wonder weapons are built on the ray gun's frame, grip and cell)
# node in the game: (its parts in the drawing, the smallest share of the model that is not just a crumb)
MOVING = {"ak47": {"Mag": ("Mag_", 0.01), "Handle": ("Receiver_handle", 0.001)}, "shotgun": {"Pump": ("Pump", 0.01)}, "sniper": {"Bolt": ("Bolt_", 0.002)},
	"pistol": {"Slide": ("Slide_", 0.01), "Mag": ("Mag_", 0.002)}, "smg": {"Mag": ("Mag_", 0.01), "Handle": ("Handle_", 0.0008)},
	"carbine": {"Mag": ("Mag_", 0.01)}, "marksman": {"Mag": ("Mag_", 0.01), "Handle": ("Handle_", 0.0008)}, "lmg": {"Mag": ("Mag_", 0.002), "Handle": ("Handle_", 0.0005)},
	"magnum": {"Mag": ("Mag_", 0.004)}, "autoshot": {"Mag": ("Mag_", 0.01), "Handle": ("Handle_", 0.0005)}, "raygun": {"Mag": ("Mag_", 0.004)},
	"bullpup": {"Mag": ("Mag_", 0.01), "Handle": ("Handle_", 0.0005)}, "battle": {"Mag": ("Mag_", 0.01), "Handle": ("Handle_", 0.0005)},
	"pdw": {"Mag": ("Mag_", 0.004), "Handle": ("Handle", 0.0005)}, "double": {"Barrels": ("Barrels_", 0.02)},
	"mpistol": {"Slide": ("Slide_", 0.01), "Mag": ("Mag_", 0.002)}, "cannon": {"Slide": ("Slide_", 0.01), "Mag": ("Mag_", 0.002)},
	"coil": {"Mag": ("Mag_", 0.004)}, "cryo": {"Mag": ("Mag_", 0.004)}, "tide": {"Mag": ("Mag_", 0.004)}}[GUN]
# hidden parts of the drawing to add: (name, colour, metal, shine)
FILL = {"ak47": [], "shotgun": [("Tube", (0.085, 0.089, 0.098), 0.85, 0.36), ("Barrel", (0.085, 0.089, 0.098), 0.85, 0.36)],
	"sniper": [],
	"pistol": [("Barrel", (0.34, 0.35, 0.37), 1.0, 0.32), ("Barrel_hood", (0.34, 0.35, 0.37), 1.0, 0.32), ("Frame", (0.05, 0.052, 0.058), 0.8, 0.5)],
	"smg": [("Barrel_tube", (0.05, 0.052, 0.058), 0.8, 0.45)], "marksman": [("Receiver", (0.13, 0.135, 0.14), 0.75, 0.5)], "lmg": [("Receiver", (0.13, 0.135, 0.14), 0.75, 0.5)],
	"magnum": [("Frame", (0.46, 0.47, 0.49), 1.0, 0.34)],
	"mpistol": [("Barrel", (0.34, 0.35, 0.37), 1.0, 0.32), ("Barrel_hood", (0.34, 0.35, 0.37), 1.0, 0.32), ("Frame", (0.05, 0.052, 0.058), 0.2, 0.6)],
	"cannon": [("Frame", (0.05, 0.052, 0.058), 0.8, 0.5)], "double": [("Action", (0.46, 0.47, 0.49), 1.0, 0.30)]}.get(GUN, [])
# ...and to the part that moves: what the rest of the gun hid until now
DARK, NICKEL, BRASS = ((0.07, 0.072, 0.08), 0.9, 0.42), ((0.46, 0.47, 0.49), 1.0, 0.30), ((0.62, 0.42, 0.16), 1.0, 0.32)
INSIDE = {"pistol": [("Mag_body", (0.10, 0.105, 0.115), 1.0, 0.36)], "mpistol": [("Mag_body", (0.10, 0.105, 0.115), 1.0, 0.36)],
	"cannon": [("Mag_body", (0.10, 0.105, 0.115), 1.0, 0.36)], "pdw": [("Mag_body", (0.10, 0.105, 0.115), 1.0, 0.36)],
	"double": [("Barrels_breech", (0.085, 0.089, 0.098), 0.85, 0.36)], "lmg": [("Mag_lid", (0.070, 0.095, 0.045), 0.3, 0.6)], "autoshot": [("Mag_neck", *DARK)], "raygun": [("Mag_cap", *BRASS)],
	"coil": [("Mag_cap", *BRASS)], "cryo": [("Mag_cap", *NICKEL)], "tide": [("Mag_cap", *BRASS)],
	"magnum": [("Mag_cylinder", *NICKEL), ("Mag_axis", *NICKEL), ("Mag_star", *NICKEL), ("Mag_crane", *NICKEL)] + [("Mag_head%d" % i, *BRASS) for i in range(6)]
		+ [("Mag_primer%d" % i, (0.62, 0.26, 0.13), 1.0, 0.3) for i in range(6)]}.get(GUN, [])
if GUN == "ak47": # seen when the handle slides away
	FILL = [("Receiver_carrier", (0.30, 0.31, 0.33), 1.0, 0.32)]


# stretches Tripo made ragged: the drawing's own part goes in instead: (part, from, to, colour, metal, shine)
SWAP = {"sniper": [("Barrel", 0.215, 0.6005, (0.36, 0.366, 0.378), 1.0, 0.36)]}.get(GUN, [])


def log(*a):
	print("GUN", *a, flush=True)


# ------------------------------------------------------------------ read both

bpy.ops.wm.open_mainfile(filepath=REF)
dg = bpy.context.evaluated_depsgraph_get()
ref = {}
for ob in bpy.data.objects:
	if ob.type != "MESH" or ob.hide_render:
		continue
	me = ob.evaluated_get(dg).to_mesh()
	me.calc_loop_triangles()
	V = np.zeros(len(me.vertices) * 3)
	me.vertices.foreach_get("co", V)
	T = np.zeros(len(me.loop_triangles) * 3, int)
	me.loop_triangles.foreach_get("vertices", T)
	ref[ob.name] = (V.reshape(-1, 3), T.reshape(-1, 3))
	ob.evaluated_get(dg).to_mesh_clear()

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=RAW)
parts = [o for o in bpy.data.objects if o.type == "MESH"]
for o in bpy.data.objects:
	o.select_set(o in parts)
bpy.context.view_layer.objects.active = parts[0]
if len(parts) > 1:
	bpy.ops.object.join()
high = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.data.objects):
	if o != high:
		bpy.data.objects.remove(o)
high.name = "High"
me = high.data
HV = np.zeros(len(me.vertices) * 3)
me.vertices.foreach_get("co", HV)
HV = HV.reshape(-1, 3)
bpy.ops.mesh.customdata_custom_splitnormals_clear()
if OPT.get("mirror") == "1":
	HV[:, 0] *= -1
	me.vertices.foreach_set("co", HV.ravel())
	me.flip_normals()
log("model", len(me.polygons), "triangles", "from", HV.min(0).round(3), "to", HV.max(0).round(3), [m.name for m in me.materials])


def spread(V, T, n, seed=0):
	"""n points spread evenly over the surface."""
	a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
	w = np.linalg.norm(np.cross(b - a, c - a), axis=1)
	r = np.random.default_rng(seed)
	i = r.choice(len(T), n, p=w / w.sum())
	u, v = r.random((2, n))
	k = u + v > 1
	u[k], v[k] = 1 - u[k], 1 - v[k]
	return a[i] + (b - a)[i] * u[:, None] + (c - a)[i] * v[:, None]


# ------------------------------------------------------------------ 1. onto the drawing

RV = np.concatenate([v for v, _ in ref.values()])
off = np.cumsum([0] + [len(v) for v, _ in ref.values()])
RT = np.concatenate([t + o for (_, t), o in zip(ref.values(), off)])
names = list(ref)
owner = np.concatenate([np.full(len(t), i) for i, (_, t) in enumerate(ref.values())])
tree = BVHTree.FromPolygons([tuple(v) for v in RV], [tuple(int(i) for i in t) for t in RT])
rlo, rhi = RV.min(0), RV.max(0)
me.calc_loop_triangles()
HT = np.zeros(len(me.loop_triangles) * 3, int)
me.loop_triangles.foreach_get("vertices", HT)
HT = HT.reshape(-1, 3)
sample = spread(HV, HT, 4000)
rsample = spread(RV, RT, 30000)
kd = KDTree(len(rsample))
for i, p in enumerate(rsample):
	kd.insert(p, i)
kd.balance()


def apart(P):
	return float(np.mean([min(kd.find(p)[2], 0.03) for p in P]))


best = None
for ax in ((0, 1, 2), (0, 2, 1), (1, 0, 2), (1, 2, 0), (2, 0, 1), (2, 1, 0)):
	for s in range(8):
		R = np.zeros((3, 3))
		for i, a in enumerate(ax):
			R[i, a] = -1 if s >> i & 1 else 1
		if np.linalg.det(R) < 0:
			continue
		P, A = sample @ R.T, HV @ R.T
		lo, hi = A.min(0), A.max(0)
		k = (rhi[1] - rlo[1]) / (hi[1] - lo[1])
		Q = (P - (lo + hi) / 2) * k + (rlo + rhi) / 2
		d = apart(Q[::4])
		if best is None or d < best[0]:
			best = (d, R, k, (lo + hi) / 2)
d, R, k, c = best
log("turned", R.astype(int).tolist(), "scale", round(k, 4), "mm apart", round(d * 1000, 2))
HV = (HV @ R.T - c) * k + (rlo + rhi) / 2
sample = (sample @ R.T - c) * k + (rlo + rhi) / 2
# small corrections: turn, shift and a scale per axis, by matching each point with the nearest on the drawing
M, t = np.eye(3), np.zeros(3)
for step in range(40):
	P = sample @ M.T + t
	N = np.array([tree.find_nearest(Vector(p))[0] for p in P])
	e = np.linalg.norm(P - N, axis=1)
	w = e < max(np.quantile(e, 0.85), 0.0005)
	X = np.c_[sample[w], np.ones(w.sum())]
	A = np.linalg.lstsq(X, N[w], rcond=None)[0].T
	G = A[:, :3]
	U, S, Wt = np.linalg.svd(G)
	rot = U @ Wt
	sc = np.clip(np.diag(rot.T @ G), 0.70, 1.30) # no shear: a turn, then a scale along each axis
	M = rot @ np.diag(sc)
	t = N[w].mean(0) - M @ sample[w].mean(0)
log("fine fit: scale", np.linalg.norm(M, axis=0).round(4), "mm apart", (float(np.median(e)) * 1000).__round__(2), "worst tenth", round(float(np.quantile(e, 0.9)) * 1000, 2))
HV = HV @ M.T + t
for y0, y1, z0, z1 in {"shotgun": [(-14, 59, -13, 13)]}.get(GUN, []): # creases on sides that should be flat (mm)
	for side in (1, -1):
		w = (HV[:, 1] * 1000 > y0) & (HV[:, 1] * 1000 < y1) & (HV[:, 2] * 1000 > z0) & (HV[:, 2] * 1000 < z1) & (HV[:, 0] * side > 0.012)
		skin = np.quantile(np.abs(HV[w, 0]), 0.95) # (there is a second skin inside: leave that one)
		log("side", side, "depths mm", np.histogram(np.abs(HV[w, 0]) * 1000, bins=8)[0].tolist(), round(float(skin) * 1000, 2))
		w &= np.abs(HV[:, 0]) > skin - 0.0018
		HV[w, 0] = side * np.median(np.abs(HV[w, 0]))
me.vertices.foreach_set("co", HV.ravel())
me.update()
log("lined up from", (HV.min(0) * 1000).round(1), "to", (HV.max(0) * 1000).round(1), "drawing", (rlo * 1000).round(1), (rhi * 1000).round(1))


def stage(ortho, size=(1800, 900)):
	sc = bpy.context.scene
	sc.render.engine = "BLENDER_WORKBENCH"
	sc.display.shading.light = "STUDIO"
	sc.display.shading.color_type = "TEXTURE"
	sc.display.shading.show_cavity = True
	sc.render.resolution_x, sc.render.resolution_y = size
	cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
	sc.collection.objects.link(cam)
	sc.camera = cam
	cam.data.type = "ORTHO"
	cam.data.ortho_scale = ortho
	cam.data.clip_start = 0.01
	return sc, cam


def look(cam, at, d, dist=2.0):
	d = Vector(d).normalized()
	cam.location = Vector(at) + d * dist
	cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()


if "align" in args:
	sc, cam = stage((rhi[1] - rlo[1]) * 1.05)
	mid = (rlo + rhi) / 2
	for i, d in enumerate(((1, 0, 0), (-1, 0, 0), (1, 0.7, 0.5), (0.7, -0.9, 0.9))):
		look(cam, mid, d)
		sc.render.filepath = OUT + "%s_align%d.png" % (GUN, i)
		bpy.ops.render.render(write_still=True)
	sys.exit()

# ------------------------------------------------------------------ 2. the part that moves

bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6) # UV seams split the corners; the cut needs them joined
bm.faces.ensure_lookup_table()
near = [names[owner[tree.find_nearest(f.calc_center_median())[2]]] for f in bm.faces]
around = [[g.index for e in f.edges for g in e.link_faces if g is not f] for f in bm.faces]
label = np.zeros(len(near), int)
for num, (nm, (prefix, crumb)) in enumerate(MOVING.items(), 1):
	sub = np.array([n.startswith(prefix) for n in near])
	for _ in range(14): # smooth the line between the two, so the cut is clean
		sub = np.array([(sub[i] + sum(sub[j] for j in a)) / (1 + len(a)) > 0.5 for i, a in enumerate(around)])
	seen = np.zeros(len(sub), bool) # islands of the wrong kind go with what surrounds them
	for i0 in range(len(sub)):
		if seen[i0]:
			continue
		pile, isl = [i0], []
		seen[i0] = True
		while pile:
			i = pile.pop()
			isl.append(i)
			for j in around[i]:
				if not seen[j] and sub[j] == sub[i0]:
					seen[j] = True
					pile.append(j)
		if sub[i0] and len(isl) < len(sub) * crumb:
			sub[isl] = False
		elif not sub[i0] and len(isl) < len(sub) * 0.0005:
			sub[isl] = True
	label[sub] = num
	log(nm, int(sub.sum()), "of", len(sub), "triangles")
fits = {} # where the model's own part really sits: middle and size across, against the drawing's
for part, y0, y1, *_ in SWAP:
	def ends(P):
		P = P[(P[:, 1] > y1 - 0.15) & (P[:, 1] < y1 - 0.01)][:, [0, 2]] # the free stretch near the end
		return np.quantile(P, 0.004, 0), np.quantile(P, 0.996, 0)
	mine = [i for i in range(len(near)) if near[i] == part and label[i] == 0]
	C = np.array([bm.faces[i].calc_center_median() for i in mine])
	(lo, hi), (rl, rh) = ends(C), ends(spread(*ref[part], 60000))
	fits[part] = ((lo + hi) / 2, (hi - lo) / (rh - rl))
	log(part, "middle mm", (fits[part][0] * 1000).round(2), "size", fits[part][1].round(3))
	n = 0
	for i, (x, y, z) in zip(mine, C):
		if not y0 < y < y1 or abs(bm.faces[i].normal.y) > 0.55:
			continue
		# not the walls that close off the stock and the muzzle brake around it
		wide = 1.3 if z > 0 and y < y1 - 0.006 else 1.06
		q = (np.array([x, z]) - fits[part][0]) / (np.hypot(*ref[part][0][np.abs(ref[part][0][:, 1] - y0) < 0.04][:, [0, 2]].T).max() * fits[part][1])
		if np.hypot(*q) < wide:
			label[i] = -1
			n += 1
	log(part, "swapped for the drawing's:", n, "triangles out")
lay = bm.faces.layers.int.new("moving")
bm.faces.ensure_lookup_table() # (a new layer makes the old face handles stale)
for f, v in zip(bm.faces, label):
	f[lay] = int(v)
	f.smooth = True
bm.to_mesh(me)
bm.free()


def take(src, name, val):
	ob = src.copy()
	ob.data = src.data.copy()
	ob.name = ob.data.name = name
	bpy.context.scene.collection.objects.link(ob)
	b = bmesh.new()
	b.from_mesh(ob.data)
	l = b.faces.layers.int["moving"]
	bmesh.ops.delete(b, geom=[f for f in b.faces if f[l] != val], context="FACES")
	# drop loose crumbs
	seen, keep = set(), []
	for f0 in b.faces:
		if f0 in seen:
			continue
		pile, isl = [f0], []
		seen.add(f0)
		while pile:
			f = pile.pop()
			isl.append(f)
			for e in f.edges:
				for g in e.link_faces:
					if g not in seen:
						seen.add(g)
						pile.append(g)
		if len(isl) < 250:
			keep += isl
	bmesh.ops.delete(b, geom=keep, context="FACES")
	b.to_mesh(ob.data)
	b.free()
	return ob


def flat(name, V, T, col, metal, rough):
	m = bpy.data.meshes.new(name)
	m.from_pydata([tuple(v) for v in V], [], [tuple(int(i) for i in q) for q in T])
	mt = bpy.data.materials.new(name)
	mt.use_nodes = True
	b = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
	b.inputs["Base Color"].default_value = (*col, 1)
	b.inputs["Metallic"].default_value = metal
	b.inputs["Roughness"].default_value = rough
	m.materials.append(mt)
	m.polygons.foreach_set("use_smooth", [True] * len(m.polygons))
	ob = bpy.data.objects.new(name, m)
	bpy.context.scene.collection.objects.link(ob)
	b = bmesh.new()
	b.from_mesh(m)
	bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-6)
	b.to_mesh(m)
	b.free()
	return ob


pieces = [take(high, "Body", 0)] + [take(high, n, i) for i, n in enumerate(MOVING, 1)]
highs = {p.name: [p] for p in pieces}
fills = []
for n, col, metal, rough in FILL:
	V, T = ref[n]
	V = V.copy()
	mid = np.array([(V[:, 0].min() + V[:, 0].max()) / 2, (V[:, 2].min() + V[:, 2].max()) / 2])
	V[:, [0, 2]] = (V[:, [0, 2]] - mid) * 0.965 + mid # a hair inside the real one
	fills.append(flat("Fill_" + n, V, T, col, metal, rough))
for n, y0, y1, col, metal, rough in SWAP:
	mid, size = fits[n]
	V = ref[n][0].copy()
	V[:, [0, 2]] = V[:, [0, 2]] * size + mid
	ob = flat("Fill_" + n, V, ref[n][1], col, metal, rough)
	b = bmesh.new()
	b.from_mesh(ob.data)
	for y, side in ((y0 - 0.004, 1), (y1 + 0.002, -1)):
		bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=(0, y, 0), plane_no=(0, -side, 0), clear_outer=True)
	b.to_mesh(ob.data)
	b.free()
	fills.append(ob)
	ring, seg = [(-5, 0.2), (-4.2, 1.1), (4.2, 1.1), (5, 0.2)], 48 # a steel collar over the seam
	hit = [v for v in ref[n][0] if abs(v[1] - y0) < 0.03]
	rad = np.hypot(*np.array(hit)[:, [0, 2]].T) if hit else np.array([0.0135])
	rad = float(np.quantile(rad, 0.9))
	V = [(math.sin(a) * (rad + h / 1000) * size[0] + mid[0], y0 + y / 1000, math.cos(a) * (rad + h / 1000) * size[1] + mid[1]) for y, h in ring for a in np.linspace(0, math.tau, seg, endpoint=False)]
	T = []
	for k in range(len(ring) - 1):
		for i in range(seg):
			a, b2, c2, d2 = k * seg + i, k * seg + (i + 1) % seg, (k + 1) * seg + i, (k + 1) * seg + (i + 1) % seg
			T += [(a, b2, c2), (b2, d2, c2)]
	log("collar radius mm", round(rad * 1000, 2))
	fills.append(flat("Fill_collar", V, T, col, metal, rough))
if GUN == "ak47": # dark well where the magazine goes in, and a lid on the magazine
	fills.append(flat("Fill_well", np.array([(x, y, -0.0405) for x in (-0.0135, 0.0135) for y in (0.024, 0.097)]), [(0, 1, 3), (0, 3, 2)], (0.01, 0.01, 0.011), 0.3, 0.8))
WELL = {"smg": (0.0115, 0.055, 0.101, -0.050), "pistol": (0.0075, -0.086, -0.050, -0.1175), "carbine": (0.0115, 0.048, 0.104, -0.048),
	"marksman": (0.0125, 0.047, 0.126, -0.036), "lmg": (0.0160, 0.053, 0.135, -0.036), "autoshot": (0.0165, 0.053, 0.119, -0.044), "raygun": (0.0138, 0.046, 0.074, -0.0325),
	"coil": (0.0138, 0.046, 0.074, -0.0325), "cryo": (0.0138, 0.046, 0.074, -0.0325), "tide": (0.0138, 0.046, 0.074, -0.0325),
	"bullpup": (0.0190, -0.225, -0.131, -0.022), "battle": (0.0150, 0.047, 0.119, -0.035), "pdw": (0.0085, -0.073, -0.035, -0.150),
	"mpistol": (0.0080, -0.108, -0.069, -0.136), "cannon": (0.0100, -0.121, -0.068, -0.141)} # half width, from, to, how high
if GUN in WELL:
	w, y0, y1, z = WELL[GUN]
	fills.append(flat("Fill_well", np.array([(x, y, z) for x in (-w, w) for y in (y0, y1)]), [(0, 1, 3), (0, 3, 2)], (0.01, 0.01, 0.011), 0.3, 0.8))
for n, col, metal, rough in INSIDE: # (the pistol's magazine above its floor plate sits inside the grip: only the drawing has it)
	V, T = ref[n]
	mid = np.array([(V[:, 0].min() + V[:, 0].max()) / 2, 0, (V[:, 2].min() + V[:, 2].max()) / 2])
	highs[next((k for k in highs if n.startswith(k)), "Mag")].append(flat("Fill_" + n, (V - mid) * (1 if GUN == "pistol" else [0.97, 1, 0.97]) + mid, T, col, metal, rough))
if GUN == "sniper":
	V, T = ref["Receiver_boltbody"]
	bb = flat("Fill_bolt", V * [0.94, 1, 0.94], T, (0.34, 0.35, 0.37), 1.0, 0.3)
	highs["Bolt"].append(bb)

# ------------------------------------------------------------------ 3. the light copy

total = sum(len(p.data.polygons) for p in pieces)
lows = []
for p in pieces:
	extra = [f for f in (fills if p.name == "Body" else highs[p.name][1:])]
	q = p.copy()
	q.data = p.data.copy()
	bpy.context.scene.collection.objects.link(q)
	share = len(p.data.polygons) / total
	want = max(int(TRIS * share), {"Mag": 5200, "Pump": 6500, "Bolt": 2200, "Handle": 900, "Slide": 7000}.get(p.name, 0))
	md = q.modifiers.new("d", "DECIMATE")
	md.ratio = min(1.0, want / len(p.data.polygons))
	md.use_collapse_triangulate = True
	bpy.context.view_layer.objects.active = q
	for o in bpy.data.objects:
		o.select_set(o == q)
	bpy.ops.object.modifier_apply(modifier="d")
	for f in extra:
		g = f.copy()
		g.data = f.data.copy()
		bpy.context.scene.collection.objects.link(g)
		g.select_set(True)
		highs[p.name] = highs[p.name] + ([f] if f not in highs[p.name] else [])
	if extra:
		bpy.ops.object.join()
	q.name = q.data.name = p.name + "_low"
	log(p.name, len(p.data.polygons), "->", len(q.data.polygons))
	lows.append(q)

for q in lows:
	m = q.data
	while m.uv_layers:
		m.uv_layers.remove(m.uv_layers[0])
	m.uv_layers.new(name="UVMap")
	m.materials.clear()
	m.polygons.foreach_set("use_smooth", [True] * len(m.polygons))
	m.polygons.foreach_set("material_index", [0] * len(m.polygons))
for o in bpy.data.objects:
	o.select_set(o in lows)
bpy.context.view_layer.objects.active = lows[0]
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.0012, area_weight=0.6, correct_aspect=True, scale_to_bounds=False)
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(rotate=True, margin=0.0016, shape_method="CONCAVE")
bpy.ops.object.mode_set(mode="OBJECT")

# ------------------------------------------------------------------ baking

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 1
pr = bpy.context.preferences.addons["cycles"].preferences
for dev in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
	try:
		pr.compute_device_type = dev
		pr.get_devices()
		if any(x.type == dev for x in pr.devices):
			for x in pr.devices:
				x.use = True
			sc.cycles.device = "GPU"
			break
	except TypeError:
		pass
sc.render.bake.use_selected_to_active = True
sc.render.bake.cage_extrusion = 0.0016
sc.render.bake.max_ray_distance = 0.0045
sc.render.bake.margin = 12
sc.render.bake.margin_type = "EXTEND"

mat = bpy.data.materials.new("gun_" + GUN)
mat.use_nodes = True
NT = mat.node_tree
for q in lows:
	q.data.materials.append(mat)
tex = NT.nodes.new("ShaderNodeTexImage")
NT.nodes.active = tex


def sources():
	for hs in highs.values():
		for h in hs:
			for m in h.data.materials:
				yield m


def emit(channel):
	"""Make the full model glow with one of its own values, so that value can be baked untouched."""
	done = set()
	for m in sources():
		if m.name in done:
			continue
		done.add(m.name)
		nt = m.node_tree
		b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
		out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
		e = nt.nodes.get("bake_emit") or nt.nodes.new("ShaderNodeEmission")
		e.name = "bake_emit"
		for l in list(e.inputs[0].links):
			nt.links.remove(l)
		s = b.inputs[channel]
		if s.links:
			nt.links.new(s.links[0].from_socket, e.inputs[0])
		else:
			v = s.default_value
			e.inputs[0].default_value = tuple(v) if hasattr(v, "__len__") else (v, v, v, 1)
		nt.links.new(e.outputs[0], out.inputs[0])


def unglow():
	for m in sources():
		nt = m.node_tree
		b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
		nt.links.new(b.outputs[0], next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs[0])


def bake(kind, name, size, colour=False):
	im = bpy.data.images.new(name, size, size, alpha=False, float_buffer=False)
	im.colorspace_settings.name = "sRGB" if colour else "Non-Color"
	tex.image = im
	for i, q in enumerate(lows):
		for o in bpy.data.objects:
			o.hide_render = True
			o.select_set(False)
		for h in highs[q.name[:-4]]:
			h.hide_render = False
			h.select_set(True)
		q.hide_render = False
		q.select_set(True)
		bpy.context.view_layer.objects.active = q
		sc.render.bake.use_clear = i == 0
		bpy.ops.object.bake(type=kind, use_clear=i == 0)
	return im


def pixels(im):
	a = np.zeros(len(im.pixels), np.float32)
	im.pixels.foreach_get(a)
	return a.reshape(im.size[1], im.size[0], 4)


high.hide_render = True
emit("Base Color")
base = bake("EMIT", "base", SIZE, True)
emit("Metallic")
metal = bake("EMIT", "metal", SIZE // 2)
emit("Roughness")
rough = bake("EMIT", "rough", SIZE // 2)
unglow()
nor = bake("NORMAL", "normal", SIZE)
# shade in the corners, from the light copy itself
sc.cycles.samples = 48
sc.render.bake.use_selected_to_active = False
if sc.world is None:
	sc.world = bpy.data.worlds.new("w")
sc.world.light_settings.distance = 0.02
ao = bpy.data.images.new("ao", SIZE // 2, SIZE // 2)
ao.colorspace_settings.name = "Non-Color"
tex.image = ao
for i, q in enumerate(lows):
	for o in bpy.data.objects:
		o.hide_render = o not in lows
		o.select_set(o == q)
	bpy.context.view_layer.objects.active = q
	bpy.ops.object.bake(type="AO", use_clear=i == 0)
orm = np.ones((SIZE // 2, SIZE // 2, 4), np.float32)
orm[..., 0] = pixels(ao)[..., 0]
orm[..., 1] = np.clip(pixels(rough)[..., 0], 0.2, 1)
orm[..., 2] = pixels(metal)[..., 0]
# The steel: Tripo gives it a blue or violet cast, and the sniper's far too bright.
full = pixels(base)
m2 = np.repeat(np.repeat(orm[..., 2], 2, 0), 2, 1)[..., None]
if GUN in ("ak47", "marksman", "magnum"): # wood is not metal, and its edges came out a glowing orange
	rgb = full[..., :3]
	warm = np.clip((rgb[..., :1] - rgb[..., 2:3]) * 8 - 0.8, 0, 1)
	m2 = m2 * (1 - warm)
	orm[..., 2] *= 1 - warm[::2, ::2, 0]
	top = rgb.max(-1, keepdims=True)
	rich = (top - rgb.min(-1, keepdims=True)) / np.maximum(top, 1e-3)
	rgb = top + (rgb - top) * np.minimum(1, 0.6 / np.maximum(rich, 1e-3))
	full[..., :3] = rgb * (1 - warm * 0.5 * np.clip((rich - 0.64) * 12, 0, 1))
lum = (full[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32))[..., None]
sat = full[..., :3].max(-1, keepdims=True) - full[..., :3].min(-1, keepdims=True)
cold = np.clip((full[..., 2:3] - full[..., 1:2]) * 25, 0, 1) # bluer than green: never wood or olive paint
grey = np.clip(np.maximum(m2 * (sat < 0.12), cold), 0, 1) * 0.85
col = full[..., :3] * (1 - grey) + lum * np.array([0.985, 1.0, 1.03], np.float32) * grey
dark = {"ak47": 1.1, "shotgun": 1.15, "sniper": 0.68, "pistol": 1.0, "smg": 1.0}.get(GUN, 1.0) # on the sRGB values (the game has little to reflect: a true black goes flat)
steel = np.clip(m2 * 1.4 - 0.2, 0, 1)
# wood and paint come out too bright and too colourful: (value, saturation)
val, vivid = {"ak47": (0.80, 0.88), "shotgun": (0.88, 0.95), "sniper": (0.78, 0.78), "pistol": (0.86, 0.9), "smg": (0.95, 0.95), "marksman": (0.82, 0.88), "magnum": (0.82, 0.88), "raygun": (0.96, 1.0), "coil": (0.94, 0.98), "cryo": (0.97, 1.0), "tide": (0.96, 1.0)}.get(GUN, (0.92, 0.93))
soft = (lum + (col - lum) * vivid) * val
soft = col * steel + soft * (1 - steel)
tint = np.clip((sat - 0.02) / 0.06, 0, 1) # greys stay as they are
col = col * (1 - tint) + soft * tint
full[..., :3] = col * (1 - steel * (1 - dark))
base.pixels.foreach_set(np.clip(full, 0, 1).ravel())
# blued steel has a soft sheen: as smooth as Tripo made it, the whole side flashed white in the sun
steel = np.clip(orm[..., 2] * 2 - 0.4, 0, 1)
orm[..., 1] = orm[..., 1] * (1 - steel) + (0.6 + (orm[..., 1] - 0.36) * 0.8).clip(0.5, 1) * steel if GUN not in ("magnum", "raygun", "coil", "tide") else orm[..., 1].clip(0.30, 1) # (those are polished)
orm[..., 2] *= 0.55 # half of what it shows is its own dark grey, so it still reads as steel in the shade
log("metal", orm[..., 2].mean().round(3), "rough", orm[..., 1].mean().round(3))
oi = bpy.data.images.new("orm", SIZE // 2, SIZE // 2, alpha=False)
oi.colorspace_settings.name = "Non-Color"
oi.pixels.foreach_set(orm.ravel())
imgs = {"basecolor": base, "normal": nor, "orm": oi}
if GUN in RAYLIKE: # the glass is lit from within: green (the ray gun), blue (the Coil), cyan (the Cryo-Blaster), sea green (the Tidebreaker)
	c = full[::4, ::4, :3]
	r, g, b = c[..., 0], c[..., 1], c[..., 2]
	if GUN == "raygun":
		lit = np.clip((g - np.maximum(r, b) - 0.16) * 6, 0, 1) * np.clip(g * 2 - 0.3, 0, 1)
	elif GUN == "coil": # (Tripo paints its core a pale ice blue: bright, and blue a little over red)
		lit = np.clip((b - r - 0.04) * 10, 0, 1) * np.clip(b * 2.5 - 1.4, 0, 1)
	elif GUN == "cryo": # the ice-blue glass (not the white enamel, the steel or the deep blue flash)
		lit = np.clip((np.minimum(g, b) - r - 0.1) * 6, 0, 1) * np.clip((np.minimum(g, b) - 0.72) * 6, 0, 1)
	else: # the Tidebreaker's bright sea glass (not the duller verdigris of its barrel)
		lit = np.clip((np.minimum(g, b) - r - 0.28) * 6, 0, 1) * np.clip((np.minimum(g, b) - 0.8) * 9, 0, 1)
	px = np.ones((*lit.shape, 4), np.float32)
	px[..., :3] = c * lit[..., None]
	GLOW = {"coil": (0.32, 0.6, 1.0), "cryo": (0.45, 0.92, 1.0), "tide": (0.25, 1.0, 0.82)} # they glow stronger than they are painted
	if GUN in GLOW:
		px[..., :3] = np.array(GLOW[GUN], np.float32) * lit[..., None]
	log("glass", round(float(lit.mean()) * 100, 2), "% of the picture")
	ei = bpy.data.images.new("glow", lit.shape[1], lit.shape[0], alpha=False)
	ei.pixels.foreach_set(px.ravel())
	imgs["glow"] = ei
sc.render.image_settings.file_format = "JPEG"
for n, im in imgs.items():
	im.filepath_raw = OUT + "gun_%s_%s.jpg" % (GUN, n)
	im.file_format = "JPEG"
	im.save(quality=94)
	imgs[n] = bpy.data.images.load(im.filepath_raw)
	if n not in ("basecolor", "glow"):
		imgs[n].colorspace_settings.name = "Non-Color"

# ------------------------------------------------------------------ the finished gun

NT.nodes.clear()
o = NT.nodes.new("ShaderNodeOutputMaterial")
b = NT.nodes.new("ShaderNodeBsdfPrincipled")
NT.links.new(b.outputs[0], o.inputs[0])
tx = {}
for n, im in imgs.items():
	tx[n] = NT.nodes.new("ShaderNodeTexImage")
	tx[n].image = im
NT.links.new(tx["basecolor"].outputs[0], b.inputs["Base Color"])
sp = NT.nodes.new("ShaderNodeSeparateColor")
NT.links.new(tx["orm"].outputs[0], sp.inputs[0])
NT.links.new(sp.outputs[1], b.inputs["Roughness"])
NT.links.new(sp.outputs[2], b.inputs["Metallic"])
if "glow" in tx:
	NT.links.new(tx["glow"].outputs[0], b.inputs["Emission Color"])
	b.inputs["Emission Strength"].default_value = 1.0
nm = NT.nodes.new("ShaderNodeNormalMap")
NT.links.new(tx["normal"].outputs[0], nm.inputs["Color"])
NT.links.new(nm.outputs[0], b.inputs["Normal"])
gr = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree") # tells the exporter about the corner shade
gr.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
gn = NT.nodes.new("ShaderNodeGroup")
gn.node_tree = gr
NT.links.new(sp.outputs[0], gn.inputs[0])
mat.use_backface_culling = False

for p in list(bpy.data.objects):
	if p not in lows:
		bpy.data.objects.remove(p)
for q in lows:
	q.hide_render = False
	q.name = q.data.name = q.name[:-4]
	q.data.transform(Matrix.Translation((0, 0, BORE)) @ Matrix.Scale(SCALE, 4))
	q.data.update()
	a = np.array([v.co for v in q.data.vertices])
	log(q.name, len(q.data.polygons), "in the game from", a.min(0).round(3), "to", a.max(0).round(3))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT + GUN + ".glb", export_format="GLB", export_yup=True, export_tangents=True, export_image_format="JPEG", export_image_quality=94)
bpy.ops.wm.save_as_mainfile(filepath=OUT + GUN + "_fit.blend")
log("written", OUT + GUN + ".glb", os.path.getsize(OUT + GUN + ".glb") // 1024, "KB")
