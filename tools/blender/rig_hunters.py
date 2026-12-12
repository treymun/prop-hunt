# Gives the game's hunter models real joints (1.22.0): reads a GLB made by tripo_character.py (separate
# Torso/Hips/Neck/Head/limb meshes baked in the two-handed aiming pose) and writes one skinned mesh with a
# 16-bone skeleton in that same pose. The look, the texture and the rest pose do not change.
#
#   blender -b --python tools/blender/rig_hunters.py -- in.glb out.glb [preview.png]
#
# Bones: Hips, Spine, Chest, Neck, Head, and per side UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot
# (suffix L / R). scripts/hunter_body.gd poses them from code; there are no animation clips.
# Joints: shoulders and hips come from the old pivots; elbows and wrists from the arm's own centre line
# (walking distance over the surface from the shoulder); knees and ankles from slices of the trouser leg.
# Weights: a soft split at each joint, then smoothed over the surface across the old part seams, so the
# shoulders and hips bend without opening. Vertex colour red = shirt (so the lobby can tint it).
import bpy, math, sys, heapq
from mathutils import Vector, Matrix, kdtree

# (inputs: the GLBs as of 1.21.0, e.g. `git show ced8f8d:assets/hunters/hunter_tee.glb > in.glb`)
argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[0], argv[1]
PREVIEW = argv[2] if len(argv) > 2 else ""
HAND_LEN = 0.17

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ob = {o.name: o for o in bpy.data.objects}
piv = {k: ob[k].matrix_world.translation.copy() for k in ("ArmL", "ArmR", "LegL", "LegR")}
mount = ob["GunMount"].matrix_world.copy()
parts = {"Torso": ob["Torso"], "Hips": ob["Hips"], "Neck": ob["Neck"], "Head": ob["Head"]}
for k in piv:
	parts[k] = ob[k + "Mesh"]

# --- one mesh, remembering which part each vertex came from
for name, o in parts.items():
	mw = o.matrix_world.copy()
	o.parent = None
	o.matrix_world = mw
	o.vertex_groups.clear()
	g = o.vertex_groups.new(name="part_" + name)
	g.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
bpy.ops.object.select_all(action="DESELECT")
for o in parts.values():
	o.select_set(True)
body = parts["Torso"]
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
body.name = "Body"
me = body.data
gname = {g.index: g.name[5:] for g in body.vertex_groups}
part = [gname[v.groups[0].group] for v in me.vertices]
co = [v.co.copy() for v in me.vertices]
N = len(co)

# --- weld by position: UV seams and the old part seams become one surface again
kd = kdtree.KDTree(N)
for i, c in enumerate(co):
	kd.insert(c, i)
kd.balance()
rep = list(range(N))


def touching(i, j):
	"""Forearms and hands that lie against the body in the aiming pose are not part of it."""
	a, b = part[i], part[j]
	if a == b or not (a.startswith("Arm") or b.startswith("Arm")):
		return False
	k = a if a.startswith("Arm") else b
	return (co[i] - piv[k]).length > 0.16


for i in range(N):
	if rep[i] != i:
		continue
	for _, j, _ in kd.find_range(co[i], 0.0006):
		if j > i and rep[j] == j and not touching(i, j):
			rep[j] = i
adj = {}
for e in me.edges:
	a, b = rep[e.vertices[0]], rep[e.vertices[1]]
	if a != b:
		adj.setdefault(a, set()).add(b)
		adj.setdefault(b, set()).add(a)


def walk_from(src, allowed):
	"""Distance over the surface from the vertices in src, staying inside allowed."""
	dist = {i: 0.0 for i in src}
	q = [(0.0, i) for i in src]
	heapq.heapify(q)
	while q:
		d, i = heapq.heappop(q)
		if d > dist.get(i, 1e9):
			continue
		for j in adj.get(i, ()):
			if j not in allowed:
				continue
			nd = d + (co[i] - co[j]).length
			if nd < dist.get(j, 1e9):
				dist[j] = nd
				heapq.heappush(q, (nd, j))
	return dist


J = {}
arm_t = {} # vertex -> distance along its arm
for s in "LR":
	k = "Arm" + s
	mine = {rep[i] for i in range(N) if part[i] == k}
	S = piv[k]
	near = sorted(mine, key=lambda i: (co[i] - S).length)[:40]
	dist = walk_from(near, mine)
	far = max(dist.values())
	bins = {}
	for i, d in dist.items():
		bins.setdefault(int(d / 0.02), []).append(co[i])
	line = [(b * 0.02, sum(v, Vector()) / len(v)) for b, v in sorted(bins.items()) if len(v) >= 3]
	tip = max(dist, key=dist.get)
	tipc = sum((co[i] for i, d in dist.items() if d > far - 0.02), Vector()) / max(1, sum(d > far - 0.02 for d in dist.values()))
	wrist_d = far - HAND_LEN
	W = min(line, key=lambda p: abs(p[0] - wrist_d))[1]
	ax = (W - S).normalized()
	E = max((p for p in line if p[0] < wrist_d), key=lambda p: ((p[1] - S) - ax * (p[1] - S).dot(ax)).length)
	# The surface line cuts the corner; push the elbow a little out along the bend.
	out = (E[1] - S) - ax * (E[1] - S).dot(ax)
	Ep = E[1] + out.normalized() * 0.012
	J["UpperArm" + s], J["LowerArm" + s], J["Hand" + s], J["HandEnd" + s] = S, Ep, W, tipc
	print("arm", s, "upper %.3f lower %.3f hand %.3f bend %.0f deg" % ((Ep - S).length, (W - Ep).length, (tipc - W).length,
		math.degrees((Ep - S).angle(W - Ep))), "line", len(line), "reached", len(dist), "of", len(mine))
	for i in mine:
		c = co[i]
		# position along the two-bone chain by projection
		def proj(a, b):
			d = b - a
			return max(0.0, min(1.0, (c - a).dot(d) / d.length_squared))
		arm_t[i] = dist.get(i, 0.0)
for s in "LR":
	k = "Leg" + s
	H = piv[k]
	mine = [i for i in range(N) if part[i] == k]

	def centre(z, h=0.02):
		v = [co[i] for i in mine if abs(co[i].z - z) < h]
		lo = Vector(map(min, *[tuple(c) for c in v])); hi = Vector(map(max, *[tuple(c) for c in v]))
		return (lo + hi) / 2
	base = min(co[i].z for i in mine)
	A = centre(base + 0.12)
	A.z = base + 0.085
	K = centre(base + (H.z - base) * 0.53)
	K.y += 0.012 # a hair forward: tells the solver which way a knee bends
	toe = [co[i] for i in mine if co[i].z < base + 0.07]
	fwd = max(toe, key=lambda c: (c - A).xy.length)
	J["UpperLeg" + s], J["LowerLeg" + s], J["Foot" + s] = H, K, A
	J["FootEnd" + s] = Vector((fwd.x, fwd.y, base + 0.02))
	print("leg", s, "thigh %.3f shin %.3f" % ((K - H).length, (A - K).length), "foot", tuple(round(c, 2) for c in (fwd - A)))
hipc = (piv["LegL"] + piv["LegR"]) / 2
neck = [co[i] for i in range(N) if part[i] == "Neck"]
nc = sum(neck, Vector()) / len(neck)
J["Hips"] = Vector((hipc.x, hipc.y - 0.01, hipc.z + 0.03))
J["Spine"] = Vector((hipc.x, hipc.y - 0.015, hipc.z + 0.14))
J["Chest"] = Vector((hipc.x, hipc.y - 0.02, hipc.z + 0.33))
J["Neck"] = Vector((nc.x, nc.y - 0.005, 1.49))
J["Head"] = Vector((nc.x, nc.y + 0.01, 1.575))
J["HeadEnd"] = Vector((nc.x, nc.y + 0.01, 1.79))


def smooth(a, b, x):
	t = max(0.0, min(1.0, (x - a) / (b - a)))
	return t * t * (3 - 2 * t)


def chain(c, names, soft):
	"""Weights along a chain of joints by which side of each joint's plane the point is on."""
	w = {names[0]: 1.0}
	for k in range(1, len(names) - 1):
		a, b, d = J[names[k - 1]], J[names[k]], J[names[k + 1]]
		n = ((b - a).normalized() + (d - b).normalized()).normalized()
		t = smooth(-soft[k - 1], soft[k - 1], (c - b).dot(n))
		keep = w[names[k - 1]]
		w[names[k - 1]] = keep * (1 - t)
		w[names[k]] = keep * t
	return w


W = []
for i in range(N):
	if rep[i] != i:
		W.append(None)
		continue
	c = co[i]
	p = part[i]
	if p.startswith("Arm"):
		s = p[-1]
		w = chain(c, ["UpperArm" + s, "LowerArm" + s, "Hand" + s, "HandEnd" + s], [0.045, 0.03])
		# the first centimetres of sleeve still belong to the shoulder
		t = smooth(-0.02, 0.075, (c - J["UpperArm" + s]).dot((J["LowerArm" + s] - J["UpperArm" + s]).normalized()))
		w = {k: v * t for k, v in w.items()}
		w["Chest"] = 1.0 - t
	elif p.startswith("Leg"):
		s = p[-1]
		w = chain(c, ["UpperLeg" + s, "LowerLeg" + s, "Foot" + s, "FootEnd" + s], [0.06, 0.035])
		t = smooth(J["UpperLeg" + s].z + 0.085, J["UpperLeg" + s].z - 0.06, c.z) if False else 1.0 - smooth(J["UpperLeg" + s].z - 0.06, J["UpperLeg" + s].z + 0.085, c.z)
		w = {k: v * t for k, v in w.items()}
		w["Hips"] = w.get("Hips", 0.0) + 1.0 - t
	else:
		z = c.z
		a = smooth(J["Spine"].z - 0.06, J["Spine"].z + 0.06, z)
		b = smooth(J["Chest"].z - 0.07, J["Chest"].z + 0.07, z)
		w = {"Hips": 1 - a, "Spine": a * (1 - b), "Chest": a * b}
		if p == "Neck":
			t = smooth(1.485, 1.56, z)
			w = {"Chest": (1 - t) * 0.5, "Neck": 1 - (1 - t) * 0.5 - t * 0.4, "Head": t * 0.4}
		elif p == "Head":
			t = smooth(1.54, 1.60, z)
			w = {"Neck": 1 - t, "Head": t}
	W.append(w)

# --- smooth over the welded surface (this is what closes the shoulder and hip seams)
for it in range(7):
	new = [None] * N
	for i in range(N):
		if W[i] is None:
			continue
		nb = adj.get(i, ())
		if not nb:
			new[i] = W[i]
			continue
		acc = {k: v * 0.5 for k, v in W[i].items()}
		f = 0.5 / len(nb)
		for j in nb:
			for k, v in W[j].items():
				acc[k] = acc.get(k, 0.0) + v * f
		new[i] = acc
	W = new

BONES = ["Hips", "Spine", "Chest", "Neck", "Head"] + [b + s for s in "LR" for b in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]
PARENT = {"Spine": "Hips", "Chest": "Spine", "Neck": "Chest", "Head": "Neck"}
TAIL = {"Hips": "Spine", "Spine": "Chest", "Chest": "Neck", "Neck": "Head", "Head": "HeadEnd"}
for s in "LR":
	PARENT.update({"UpperArm" + s: "Chest", "LowerArm" + s: "UpperArm" + s, "Hand" + s: "LowerArm" + s,
		"UpperLeg" + s: "Hips", "LowerLeg" + s: "UpperLeg" + s, "Foot" + s: "LowerLeg" + s})
	TAIL.update({"UpperArm" + s: "LowerArm" + s, "LowerArm" + s: "Hand" + s, "Hand" + s: "HandEnd" + s,
		"UpperLeg" + s: "LowerLeg" + s, "LowerLeg" + s: "Foot" + s, "Foot" + s: "FootEnd" + s})

# --- shirt mask for tinting: torso and sleeve vertices whose texel is not skin (or tie)
img = next((n.image for m in me.materials if m and m.use_nodes for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image), None)
mask = [0.0] * N
if img:
	w_, h_ = img.size
	px = img.pixels[:]
	uv = me.uv_layers.active.data
	col = {}
	for l in me.loops:
		u, v = uv[l.index].uv
		x = min(w_ - 1, max(0, int((u % 1.0) * w_))); y = min(h_ - 1, max(0, int((v % 1.0) * h_)))
		o = (y * w_ + x) * 4
		col.setdefault(l.vertex_index, []).append((px[o], px[o + 1], px[o + 2]))
	shirt = []
	DARK = "tee" not in SRC
	belt = J["Spine"].z - 0.03

	def skin(c):
		r, g, b = c
		return r > 0.3 and g > 0.38 * r and r >= g >= b * 0.85 and (r - b) < 0.62 * r + 0.05
	for i in range(N):
		cs = col.get(i)
		if not cs or not (part[i].startswith("Arm") or part[i] in ("Torso", "Neck", "Hips")):
			continue
		c = [sum(x[k] for x in cs) / len(cs) for k in range(3)]
		red = c[0] > 0.22 and c[0] > 1.9 * c[1]
		if (part[i] == "Hips" or co[i].z < belt) and (DARK or (not red and max(c) < 0.3)): # the T-shirt hangs over the belt, the trousers are dark
			continue
		if red and DARK and not part[i].startswith("Arm"): # a red tie on a black shirt stays red
			continue
		if part[i].startswith("Arm"):
			s = part[i][-1]
			hw = W[rep[i]].get("Hand" + s, 0.0)
			if hw > 0.5 or skin(c):
				continue
		elif skin(c) and co[i].z > 1.36: # the throat; lower down it is print or a smudge on the shirt
			continue
		mask[i] = 1.0
		shirt.append(0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2])
	shirt.sort()
	print("shirt vertices", len(shirt), "median brightness", round(shirt[len(shirt) // 2], 3) if shirt else 0)
	mr = [0.0] * N
	cnt = [0] * N
	for i in range(N):
		mr[rep[i]] += mask[i]; cnt[rep[i]] += 1
	mask = [1.0 if mr[rep[i]] > 0 and mr[rep[i]] >= cnt[rep[i]] * 0.5 else 0.0 for i in range(N)]
for a in list(me.color_attributes):
	me.color_attributes.remove(a)
ca = me.color_attributes.new(name="Color", type="BYTE_COLOR", domain="POINT")
for i in range(N):
	ca.data[i].color = (mask[i], 0.0, 0.0, 1.0)

# --- armature
arm = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
eb = {}
for b in BONES:
	e = arm.edit_bones.new(b)
	e.head = J[b]
	e.tail = J[TAIL[b]]
	if (e.tail - e.head).length < 0.02:
		e.tail = e.head + Vector((0, 0, 0.05))
	eb[b] = e
for b, p in PARENT.items():
	eb[b].parent = eb[p]
bpy.ops.object.mode_set(mode="OBJECT")
body.vertex_groups.clear()
vg = {b: body.vertex_groups.new(name=b) for b in BONES}
for i in range(N):
	w = sorted(W[rep[i]].items(), key=lambda kv: -kv[1])[:4]
	tot = sum(v for _, v in w) or 1.0
	for k, v in w:
		if v / tot > 0.004:
			vg[k].add([i], v / tot, "REPLACE")
body.parent = rig
mod = body.modifiers.new("Armature", "ARMATURE")
mod.object = rig
for p in me.polygons:
	p.use_smooth = True
for o in list(bpy.data.objects):
	if o not in (rig, body) and o.name != "GunMount":
		bpy.data.objects.remove(o)
gm = bpy.data.objects["GunMount"]
gm.parent = None
gm.matrix_world = mount
bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_yup=True, export_skins=True, export_animations=False,
	export_cameras=False, export_lights=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
	export_def_bones=False, export_rest_position_armature=True)
print("exported", DST, N, "verts")
