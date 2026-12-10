# Turns a rigged character GLB (e.g. Tripo multiview -> rig) into the game's hunter layout:
# top-level meshes Torso, Hips, Neck, Head and limb pivots ArmL/ArmR (at the shoulder joints) and
# LegL/LegR (at the hip joints) holding the arm / leg meshes, so player.gd's walk cycle and the gun
# attachment work exactly like with the box human. No skin or bones are exported.
#
#   blender -b --python tools/blender/tripo_character.py -- in.glb out.glb [preview.png] [yaw=90] [hold=ak|sniper]
#
# hold=ak / hold=sniper bakes a two-handed aiming pose instead of arms-down: the torso turns (left
# shoulder forward, head kept facing front), the gun's butt goes to the right shoulder and a two-bone
# IK bends each elbow so the right hand lands on the grip and the left on the handguard. A "GunMount"
# node is exported where the gun goes (its -Z is the barrel, scaled to real size); the game attaches
# the gun there and leaves the arms still.
#
# Steps: scale to HEIGHT with feet on the floor, pose both arms straight down (photo references often
# have hands on hips), bake the pose into the mesh, then split it by each vertex's strongest bone.
# Blender +Y is the character's front (= Godot -Z after glTF export); right hand = +X.
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[0], argv[1]
PREVIEW = argv[2] if len(argv) > 2 and argv[2].endswith(".png") else ""
# Tripo exports face +X; FACE_YAW turns that to +Y (the game front). Override with yaw=<deg>.
FACE_YAW = next((float(a[4:]) for a in argv if a.startswith("yaw=")), 90.0)
HEIGHT = 1.8
ARM_OUT = 0.12
HOLD = next((a[5:] for a in argv if a.startswith("hold=")), "")
# Gun-space points (Godot: barrel -Z, up +Y, metres, as fitted by fit_gun.py) and third-person scale.
GUNS = {
	"ak": {"grip": (0, -0.19, 0.16), "fore": (0, -0.07, -0.28), "butt": (0, -0.17, 0.48), "scale": 0.72},
	"sniper": {"grip": (0, -0.10, 0.20), "fore": (0, -0.04, -0.33), "butt": (0, -0.10, 0.50), "scale": 0.8},
}
TWIST_DEG = 30.0 # torso turn for the aiming stance (left shoulder forward)
PITCH_DEG = 4.0 # barrel dips slightly below level
STRETCH_MAX = 2.5 # faces stretched more than this by the arm pose are removed
ARM_PURITY = float(next((a[7:] for a in argv if a.startswith("purity=")), "0.9")) # sideways lean of the hanging arms (x per unit down)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm_obj = next(o for o in bpy.data.objects if o.type == "ARMATURE")
meshes = [o for o in bpy.data.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)]
for o in [o for o in bpy.data.objects if o.type == "MESH" and o not in meshes]:
	bpy.data.objects.remove(o) # Tripo rigs ship a stray unskinned icosphere
bpy.context.view_layer.update()


def classify(name):
	n = name.lower().replace("mixamorig:", "").replace("_", "")
	side = "L" if ("left" in n or n.startswith("l") and n[1:2].isupper()) else ("R" if "right" in n else "")
	if any(k in n for k in ("upleg", "thigh", "upperleg", "calf", "shin", "foot", "toe", "knee")) \
			or (n.endswith("leg") and "up" not in n):
		return "Leg", side
	if any(k in n for k in ("arm", "elbow", "hand", "thumb", "index", "middle", "ring", "pinky", "finger", "wrist")):
		return "Arm", side
	if "head" in n or "eye" in n or "jaw" in n:
		return "Head", ""
	if "neck" in n:
		return "Neck", ""
	if "hip" in n or "pelvis" in n or n == "root":
		return "Hips", ""
	return "Torso", "" # spine, chest, shoulders / clavicles


# --- 1) Normalise: feet at 0, centred, HEIGHT tall, facing +Y.
def world_bounds():
	lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
	dg = bpy.context.evaluated_depsgraph_get()
	for o in meshes:
		ev = o.evaluated_get(dg)
		for v in ev.to_mesh().vertices:
			w = o.matrix_world @ v.co
			lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
		ev.to_mesh_clear()
	return lo, hi

root_objs = [o for o in bpy.data.objects if o.parent is None]
lo, hi = world_bounds()
s = HEIGHT / (hi.z - lo.z)
fix = Matrix.Scale(s, 4) @ Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
fix = Matrix.Rotation(math.radians(FACE_YAW), 4, "Z") @ fix
for o in root_objs:
	o.matrix_world = fix @ o.matrix_world
bpy.context.view_layer.update()

# Rest-pose elbow and wrist per side (world), to tell sleeve cuffs (along the forearm) from clothing
# the fingers/palm touched (beyond the wrist).
_mw0 = arm_obj.matrix_world.copy()
forearm_axis = {}
for b in arm_obj.data.bones:
	nm = b.name.lower().replace("mixamorig:", "")
	for side, word in (("L", "left"), ("R", "right")):
		if nm == word + "forearm":
			forearm_axis.setdefault(side, {})["elbow"] = _mw0 @ b.head_local
		elif nm == word + "hand":
			forearm_axis.setdefault(side, {})["wrist"] = _mw0 @ b.head_local
			forearm_axis[side]["hand_end"] = _mw0 @ b.tail_local


SLEEVE_MARGIN = {}  # per side: how far past the wrist joint the sleeve reaches (long sleeves: cuff)


def beyond_wrist(side, p, margin=None):
	if margin is None:
		margin = SLEEVE_MARGIN.get(side, 0.01)
	ax = forearm_axis.get(side, {})
	if "elbow" not in ax or "wrist" not in ax:
		return True
	d = ax["wrist"] - ax["elbow"]
	return (p - ax["elbow"]).dot(d) / max(d.length_squared, 1e-9) > 1.0 + margin / max(d.length, 1e-6)


# --- 2) Pose the arms straight down.
bpy.context.view_layer.objects.active = arm_obj
bpy.ops.object.mode_set(mode="POSE")
mw = arm_obj.matrix_world
inv = mw.inverted()


def chain_bones(side):
	out = []
	for pb in arm_obj.pose.bones:
		k, sd = classify(pb.name)
		if k != "Arm":
			continue
		head_w = mw @ pb.head
		sd = sd or ("R" if head_w.x > 0 else "L")
		if sd == side:
			out.append(pb)
	return out


for side, sx in (("L", -1.0), ("R", 1.0)):
	bones = chain_bones(side)
	# Upper arm = the arm bone whose parent is not an arm bone; then follow its main child chain.
	upper = [b for b in bones if b.parent is None or classify(b.parent.name)[0] != "Arm"]
	if not upper:
		continue
	chain = [upper[0]]
	while True:
		kids = [c for c in chain[-1].children if c in bones]
		if not kids:
			break
		# the child that continues furthest (forearm, then hand) rather than a finger
		kids.sort(key=lambda c: -len(c.children_recursive))
		chain.append(kids[0])
		if len(chain) >= 3:
			break
	target = Vector((ARM_OUT * sx, 0.0, -1.0)).normalized()
	for pb in chain:
		bpy.context.view_layer.update()
		h = mw @ pb.head; t = mw @ pb.tail
		cur = (t - h).normalized()
		rot = cur.rotation_difference(target).to_matrix().to_4x4()
		m_w = mw @ pb.matrix
		m_w = Matrix.Translation(h) @ rot @ Matrix.Translation(-h) @ m_w
		pb.matrix = inv @ m_w
bpy.context.view_layer.update()


def pbone(name):
	for pb in arm_obj.pose.bones:
		if pb.name.lower().replace("mixamorig:", "") == name.lower():
			return pb
	return None


def rotate_about(pb, pivot, rot):
	bpy.context.view_layer.update()
	m_w = Matrix.Translation(pivot) @ rot.to_4x4() @ Matrix.Translation(-pivot) @ (mw @ pb.matrix)
	pb.matrix = inv @ m_w
	bpy.context.view_layer.update()


def aim_bone(pb, target_dir):
	bpy.context.view_layer.update()
	h = mw @ pb.head; t_ = mw @ pb.tail
	rotate_about(pb, h, (t_ - h).normalized().rotation_difference(target_dir.normalized()).to_matrix())


gun_mount = None
if HOLD:
	g = GUNS[HOLD]
	# Torso turn spread over the spine, head turned back to the front.
	spine = [b for b in (pbone("Spine1"), pbone("Spine2")) if b] or [b for b in (pbone("Spine"),) if b]
	for b in spine:
		rotate_about(b, mw @ b.head, Matrix.Rotation(math.radians(-TWIST_DEG / len(spine)), 3, "Z"))
	neck = pbone("Neck")
	if neck:
		rotate_about(neck, mw @ neck.head, Matrix.Rotation(math.radians(TWIST_DEG), 3, "Z"))
	bpy.context.view_layer.update()
	sR = mw @ pbone("RightArm").head
	# Gun frame in Blender: local +Y barrel (forward, dipping by PITCH), local +Z up.
	pr = math.radians(PITCH_DEG)
	gy = Vector((0, math.cos(pr), -math.sin(pr))); gz = Vector((0, math.sin(pr), math.cos(pr)))
	gx = gy.cross(gz)
	R = Matrix((gx, gy, gz)).transposed()
	s_g = g["scale"]

	def gun_pt(o, p):
		return o + R @ (Vector((p[0], -p[2], p[1])) * s_g)
	butt_at = sR + Vector((-0.07, 0.07, -0.04)) # shoulder pocket, just inside and in front of the joint
	origin = butt_at - (gun_pt(Vector(), g["butt"]))
	gun_mount = (origin, R, s_g)
	targets = {"R": gun_pt(origin, g["grip"]), "L": gun_pt(origin, g["fore"])}
	poles = {"R": Vector((0.8, -0.1, -0.6)), "L": Vector((-0.35, 0.0, -1.0))}
	for side, word in (("R", "Right"), ("L", "Left")):
		up, fo, ha = pbone(word + "Arm"), pbone(word + "ForeArm"), pbone(word + "Hand")
		if not (up and fo and ha):
			continue
		bpy.context.view_layer.update()
		S = mw @ up.head; E0 = mw @ fo.head; W0 = mw @ ha.head
		a_len = (E0 - S).length; b_len = (W0 - E0).length
		P = targets[side]
		T = P - (P - S).normalized() * 0.075 # wrist sits a palm short of the grip point
		d = (T - S).length
		reach = (a_len + b_len) * 0.995
		if d > reach:
			print("hold: %s hand short by %.3f m" % (side, d - reach))
			T = S + (T - S).normalized() * reach; d = reach
		n = (T - S).normalized()
		pole = poles[side] - n * poles[side].dot(n)
		pole = pole.normalized() if pole.length > 1e-6 else Vector((0, 0, -1))
		cos_a = max(-1.0, min(1.0, (a_len * a_len + d * d - b_len * b_len) / (2 * a_len * d)))
		E = S + n * a_len * cos_a + pole * a_len * math.sqrt(max(0.0, 1 - cos_a * cos_a))
		aim_bone(up, E - S)
		aim_bone(fo, T - (mw @ fo.head))
		aim_bone(ha, (T - (mw @ fo.head)) + gy * 0.15) # wrist turned a little toward the barrel
		print("hold: %s hand error %.3f m" % (side, ((mw @ ha.head) - T).length))
bpy.ops.object.mode_set(mode="OBJECT")

# Joint positions (world) for the pivots, after posing.
joints = {}
for pb in arm_obj.pose.bones:
	k, sd = classify(pb.name)
	if k not in ("Arm", "Leg"):
		continue
	head_w = mw @ pb.head
	sd = sd or ("R" if head_w.x > 0 else "L")
	parent_k = classify(pb.parent.name)[0] if pb.parent else ""
	if parent_k != k: # first bone of the limb = shoulder / hip joint
		joints[k + sd] = head_w.copy()

# --- 3) Bake the pose and split each mesh by strongest bone.
bone_kind = {}
for b in arm_obj.data.bones:
	k, sd = classify(b.name)
	if k in ("Arm", "Leg"):
		hw = mw @ b.head_local
		sd = sd or ("R" if hw.x > 0 else "L")
		k = k + sd
	bone_kind[b.name] = k

def vertex_colors(o):
	"""Average base-colour texel per vertex (None if the mesh has no image texture)."""
	img = None
	for slot in o.material_slots:
		if slot.material and slot.material.use_nodes:
			for n in slot.material.node_tree.nodes:
				if n.type == "TEX_IMAGE" and n.image:
					img = n.image; break
		if img:
			break
	if img is None or not o.data.uv_layers:
		return None
	w, h = img.size
	px = img.pixels[:]
	uv = o.data.uv_layers.active.data
	acc = [[0.0, 0.0, 0.0, 0] for _ in o.data.vertices]
	for loop in o.data.loops:
		u, vv = uv[loop.index].uv
		x = min(w - 1, max(0, int(u % 1.0 * w))); y = min(h - 1, max(0, int(vv % 1.0 * h)))
		i = (y * w + x) * 4
		a = acc[loop.vertex_index]
		a[0] += px[i]; a[1] += px[i + 1]; a[2] += px[i + 2]; a[3] += 1
	return [(a[0] / a[3], a[1] / a[3], a[2] / a[3]) if a[3] else (1, 1, 1) for a in acc]


def is_skin(c):
	r, g, b = c # linear-ish image values; skin is warm, light-ish and not strongly saturated
	return r > 0.25 and g > 0.35 * r and r >= g >= b * 0.85 and (r - b) < 0.7 * r + 0.05


DEBUG_HOLES = False


def near_rest_hand(p, radius=0.11):
	"""Is world point p within radius of where a hand rested (wrist to hand-bone tip, rest pose)?"""
	for ax in forearm_axis.values():
		if "wrist" not in ax or "hand_end" not in ax:
			continue
		a, b = ax["wrist"], ax["hand_end"]
		d = b - a
		tt = max(0.0, min(1.0, (p - a).dot(d) / max(d.length_squared, 1e-9)))
		if (p - (a + d * tt)).length < radius:
			return True
	return False


def patch_hand_holes(bm, klayer=None, img_info=None, max_perimeter=1.4, radius=0.14, min_near=0.6):
	"""Close the openings left in the body where a resting hand was attached (the scan has no cloth
	under the hand). Only boundary loops lying wholly next to the rest-pose hand are closed, with a fan
	from their centre; each new corner borrows the UV of the nearest cloth corner."""
	uv = bm.loops.layers.uv.active
	seen = set(); done = 0
	for e0 in [e for e in bm.edges if e.is_boundary]:
		if e0 in seen:
			continue
		ring = [e0.verts[0]]; seen.add(e0); v = e0.verts[1]; ok = False
		for _ in range(2000):
			if v is ring[0]:
				ok = True
				break
			ring.append(v)
			nxt = [x for x in v.link_edges if x.is_boundary and x not in seen]
			if not nxt:
				break
			seen.add(nxt[0]); v = nxt[0].other_vert(v)
		if not ok or len(ring) < 3:
			if DEBUG_HOLES:
				print("HOLE open", len(ring), tuple(round(x, 2) for x in ring[0].co))
			continue
		per = sum((ring[i].co - ring[i - 1].co).length for i in range(len(ring)))
		if DEBUG_HOLES:
			print("HOLE", len(ring), round(per, 2), round(sum(near_rest_hand(rv.co, radius) for rv in ring) / len(ring), 2),
				tuple(round(x, 2) for x in sum((rv.co for rv in ring), Vector()) / len(ring)))
		if per > max_perimeter or sum(near_rest_hand(rv.co, radius) for rv in ring) < min_near * len(ring):
			continue
		kinds = {}
		if klayer is not None:
			for i in range(len(ring)):
				for e in ring[i].link_edges:
					if e.other_vert(ring[i]) is ring[i - 1]:
						for lf in e.link_faces:
							kinds[lf[klayer]] = kinds.get(lf[klayer], 0) + 1
		k = max(kinds, key=kinds.get) if kinds else 0
		c = sum((rv.co for rv in ring), Vector()) / len(ring)
		# Bulge the centre outward along the surrounding faces' normal, so the patch follows the body.
		nrm = Vector()
		for rv in ring:
			for lf in rv.link_faces:
				nrm += lf.normal
		if nrm.length > 1e-9:
			nrm.normalize()
			rad = sum((rv.co - c).length for rv in ring) / len(ring)
			c = c + nrm * (0.3 * rad)
		cv = bm.verts.new(c)
		def corner_uv(rv):
			for l in rv.link_loops:
				return l[uv].uv.copy()
			return None
		cuv = corner_uv(ring[0]) if uv else None
		if uv and img_info:
			# One flat colour per patch: the ring corner closest to the median surrounding colour
			# (skin from the old hand contact and blank texels are left out where possible).
			px, w, h = img_info
			def texel(u):
				x = min(w - 1, max(0, int((u.x % 1.0) * w))); y = min(h - 1, max(0, int((u.y % 1.0) * h)))
				i = (y * w + x) * 4
				return (px[i], px[i + 1], px[i + 2])
			cands = [(l[uv].uv.copy(), texel(l[uv].uv)) for rv in ring for l in rv.link_loops]
			good = [c for c in cands if not is_skin(c[1]) and min(c[1]) < 0.6] or cands
			if good:
				med = [sorted(c[1][k] for c in good)[len(good) * 2 // 5] for k in range(3)]
				cuv = min(good, key=lambda c: sum((c[1][k] - med[k]) ** 2 for k in range(3)))[0]
		for i in range(len(ring)):
			a, b = ring[i - 1], ring[i]
			try:
				f = bm.faces.new((a, b, cv))
			except ValueError:
				continue
			f.smooth = True
			if klayer is not None:
				f[klayer] = k
			if uv:
				for l in f.loops:
					if cuv is not None:
						l[uv].uv = cuv
		done += 1
	bm.normal_update()
	return done


def base_image(o):
	for slot in o.material_slots:
		if slot.material and slot.material.use_nodes:
			for n in slot.material.node_tree.nodes:
				if n.type == "TEX_IMAGE" and n.image:
					return n.image
	return None


def recolor_blank_hand_patches(bm, img_info, mwd, anywhere=False):
	"""Tripo leaves surfaces hidden in the photo pose (inner elbow/forearm, body under the palm)
	untextured (white). Give such faces the UV of the nearest properly textured face."""
	uv = bm.loops.layers.uv.active
	if uv is None or img_info is None:
		return 0
	px, w, h = img_info
	def col(u):
		x = min(w - 1, max(0, int((u.x % 1.0) * w))); y = min(h - 1, max(0, int((u.y % 1.0) * h)))
		i = (y * w + x) * 4
		return px[i], px[i + 1], px[i + 2]
	def blank(f):
		cs = [col(l[uv].uv) for l in f.loops]
		r = sum(c[0] for c in cs) / len(cs); g = sum(c[1] for c in cs) / len(cs); b = sum(c[2] for c in cs) / len(cs)
		mx, mn = max(r, g, b), min(r, g, b)
		return mx > 0.55 and (mx - mn) < 0.18 * mx
	bad = {f for f in bm.faces if (anywhere or near_rest_hand(mwd @ f.calc_center_median(), 0.14)) and blank(f)}
	if not bad:
		return 0
	fixed = {}
	frontier = [f for f in bad if any(g not in bad for e in f.edges for g in e.link_faces)]
	for f in frontier:
		src = next(g for e in f.edges for g in e.link_faces if g not in bad)
		fixed[f] = sum((l[uv].uv for l in src.loops), Vector((0, 0))) / len(src.loops)
	while frontier:
		nxt = []
		for f in frontier:
			for e in f.edges:
				for g in e.link_faces:
					if g in bad and g not in fixed:
						fixed[g] = fixed[f]; nxt.append(g)
		frontier = nxt
	for f, u in fixed.items():
		for l in f.loops:
			l[uv].uv = u
	return len(fixed)


parts = {}
for o in meshes:
	bpy.context.view_layer.objects.active = o
	gi = {g.index: bone_kind.get(g.name, "Torso") for g in o.vertex_groups}
	hand_g = {g.index for g in o.vertex_groups if any(k in g.name.lower() for k in ("hand", "thumb", "index", "middle", "ring", "pinky"))}
	vcol = vertex_colors(o)
	# Long sleeves (forearm mostly cloth) have a cuff hanging past the wrist joint; bare forearms don't.
	if vcol is not None:
		for side, word in (("L", "left"), ("R", "right")):
			fg = {g.index for g in o.vertex_groups if g.name.lower().replace("mixamorig:", "") == word + "forearm"}
			fv = [v.index for v in o.data.vertices if any(g.group in fg and g.weight > 0.8 for g in v.groups)]
			if fv:
				cloth = sum(1 for i in fv if not is_skin(vcol[i])) / len(fv)
				SLEEVE_MARGIN[side] = 0.06 if cloth > 0.6 else 0.01
				print("forearm", side, "cloth", round(cloth, 2), "cuff margin", SLEEVE_MARGIN[side])
	labels = []
	for v in o.data.vertices:
		best, bw = "Torso", -1.0
		acc = {}
		for g in v.groups:
			k = gi.get(g.group, "Torso")
			acc[k] = acc.get(k, 0.0) + g.weight
		for k, w in acc.items():
			if w > bw:
				best, bw = k, w
		# Hands resting on the body (hands-on-hips photos) drag shirt/trouser bits along with
		# them; such vertices are only partly arm-weighted, so give them to the body instead.
		total = sum(acc.values()) or 1.0
		if best.startswith("Arm") and bw / total < ARM_PURITY:
			rest = {k: w for k, w in acc.items() if not k.startswith("Arm")}
			if rest:
				best = max(rest, key=rest.get)
		# Hands are bare skin: a non-skin vertex weighted to the hand is clothing it touched.
		if best.startswith("Arm") and vcol is not None:
			hw = sum(g.weight for g in v.groups if g.group in hand_g)
			if hw > 0.5 * total and not is_skin(vcol[v.index]) 					and beyond_wrist(best[-1], o.matrix_world @ v.co):
				rest = {k: w for k, w in acc.items() if not k.startswith("Arm")}
				best = max(rest, key=rest.get) if rest else ("Hips" if (o.matrix_world @ v.co).z < 1.0 else "Torso")
		# ...and the reverse: skin-coloured fingers fused to the hip go with the hand.
		if not best.startswith("Arm") and vcol is not None and is_skin(vcol[v.index]):
			hw = sum(g.weight for g in v.groups if g.group in hand_g)
			arm_k = {k: w for k, w in acc.items() if k.startswith("Arm")}
			if hw > 0.2 * total and arm_k:
				best = max(arm_k, key=arm_k.get)
		labels.append(best)
	# Bake the arm pose rigidly per part: a body vertex keeps no arm weight (so shirt bits a resting
	# hand touched stay put) and an arm vertex keeps only arm weights.
	mw_o = o.matrix_world.copy()
	for v, lab in zip(o.data.vertices, labels):
		is_arm = lab.startswith("Arm")
		drop = [g.group for g in v.groups if gi.get(g.group, "Torso").startswith("Arm") != is_arm]
		for gidx in drop:
			o.vertex_groups[gidx].remove([v.index])
	near_hand = {v.index for v in o.data.vertices if any(g.group in hand_g and g.weight > 0.05 for g in v.groups)}
	forearm_g = {g.index for g in o.vertex_groups if "forearm" in g.name.lower()}
	near_hand |= {v.index for v in o.data.vertices if any(g.group in forearm_g and g.weight > 0.3 for g in v.groups)}
	rest_len = [max((o.data.vertices[e[0]].co - o.data.vertices[e[1]].co).length for e in poly.edge_keys)
		for poly in o.data.polygons]
	for mod in list(o.modifiers):
		if mod.type == "ARMATURE":
			bpy.ops.object.modifier_apply(modifier=mod.name)
	o.parent = None
	o.matrix_world = mw_o
	# Faces joining a moved hand to the body it rested on get stretched into streaks: drop them.
	stretched = {i for i, poly in enumerate(o.data.polygons)
		if any(vi in near_hand for vi in poly.vertices) and max((o.data.vertices[e[0]].co - o.data.vertices[e[1]].co).length for e in poly.edge_keys)
			> STRETCH_MAX * max(rest_len[i], 1e-6)}
	print("stretched faces removed:", len(stretched))
	# Each face goes to the part most of its corners belong to, so parts meet without gaps.
	flab = []
	for poly in o.data.polygons:
		cnt = {}
		for vi in poly.vertices:
			cnt[labels[vi]] = cnt.get(labels[vi], 0) + 1
		flab.append(max(cnt, key=cnt.get))
	_img = base_image(o)
	img_info = (_img.pixels[:], _img.size[0], _img.size[1]) if _img else None
	kinds = sorted(set(flab))
	kid = {k: i for i, k in enumerate(kinds)}
	# Whole body (everything but the arms) first, so holes straddling a part seam can be closed.
	body = bmesh.new(); body.from_mesh(o.data)
	body.faces.ensure_lookup_table()
	kl = body.faces.layers.int.new("kind")
	for i, (f, lab) in enumerate(zip(body.faces, flab)):
		f[kl] = kid[lab]
	bmesh.ops.delete(body, geom=[f for i, (f, lab) in enumerate(zip(body.faces, flab))
		if lab.startswith("Arm") or i in stretched], context="FACES")
	mwd = o.matrix_world.copy()
	for bv in body.verts:
		bv.co = mwd @ bv.co
	# GLB import splits vertices along UV seams; weld them so only real openings are boundaries.
	bmesh.ops.remove_doubles(body, verts=body.verts[:], dist=1e-5)
	n = patch_hand_holes(body, kl, img_info)
	m = recolor_blank_hand_patches(body, img_info, Matrix.Identity(4))
	print("body: closed hand holes", n, "recoloured", m)
	inv_m = mwd.inverted()
	for bv in body.verts:
		bv.co = inv_m @ bv.co
	for kind in kinds:
		arm = kind.startswith("Arm")
		dup = o.copy(); dup.data = o.data.copy()
		bpy.context.scene.collection.objects.link(dup)
		if arm:
			bm = bmesh.new(); bm.from_mesh(dup.data)
			bm.faces.ensure_lookup_table()
			bmesh.ops.delete(bm, geom=[f for i, (f, lab) in enumerate(zip(bm.faces, flab))
				if lab != kind or i in stretched], context="FACES")
			m = recolor_blank_hand_patches(bm, img_info, Matrix.Identity(4), anywhere=True)
			if m:
				print("recoloured blank faces", kind, m)
		else:
			bm = body.copy()
			kl2 = bm.faces.layers.int.get("kind")
			bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[kl2] != kid[kind]], context="FACES")
			bm.faces.layers.int.remove(kl2)
		bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
		bm.to_mesh(dup.data); bm.free()
		dup.vertex_groups.clear()
		parts.setdefault(kind, []).append(dup)
	body.free()
	bpy.data.objects.remove(o)

bpy.data.objects.remove(arm_obj)
for o in list(bpy.data.objects):
	if o.type == "EMPTY":
		bpy.data.objects.remove(o)

# Join per part, set names, make pivots.
final = {}
for kind, objs in parts.items():
	bpy.ops.object.select_all(action="DESELECT")
	for o in objs:
		o.select_set(True)
	bpy.context.view_layer.objects.active = objs[0]
	if len(objs) > 1:
		bpy.ops.object.join()
	o = bpy.context.view_layer.objects.active
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	final[kind] = o

for kind in ("Torso", "Hips", "Neck", "Head"):
	if kind in final:
		final[kind].name = kind
for limb in ("ArmL", "ArmR", "LegL", "LegR"):
	piv = bpy.data.objects.new(limb, None)
	bpy.context.scene.collection.objects.link(piv)
	piv.location = joints.get(limb, Vector((0.35 if limb[-1] == "R" else -0.35, 0, 1.4)))
	bpy.context.view_layer.update()
	if limb in final:
		m = final[limb]
		m.name = limb + "Mesh"
		m.parent = piv
		m.matrix_parent_inverse = piv.matrix_world.inverted()
	print("pivot", limb, tuple(round(c, 3) for c in piv.location))

# Double-sided, so the few small holes left where a resting hand was cut free show the cloth's
# inside instead of the background.
for m in bpy.data.materials:
	m.use_backface_culling = False

if gun_mount:
	o_, R_, s_ = gun_mount
	gm = bpy.data.objects.new("GunMount", None)
	bpy.context.scene.collection.objects.link(gm)
	gm.matrix_world = Matrix.Translation(o_) @ R_.to_4x4() @ Matrix.Scale(s_, 4)
	print("GunMount", tuple(round(c, 3) for c in o_), "scale", s_)
bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_apply=True, export_yup=True,
	export_cameras=False, export_lights=False, export_skins=False, export_animations=False)
print("exported", DST, sorted(final))

if PREVIEW:
	scn = bpy.context.scene
	scn.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
	scn.render.resolution_x, scn.render.resolution_y = 500, 900
	scn.view_settings.view_transform = "Standard"
	scn.world = bpy.data.worlds.new("w")
	scn.world.use_nodes = True
	scn.world.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.65, 0.7, 1)
	scn.world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
	sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
	sun.data.energy = 2.5
	sun.rotation_euler = (math.radians(45), 0, math.radians(200))
	scn.collection.objects.link(sun)
	cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
	scn.collection.objects.link(cam)
	scn.camera = cam
	cam.data.lens = 50
	for i, yaw in enumerate((0, 90, 180, 270)):
		a = math.radians(yaw)
		cam.location = (math.sin(a) * 4.2, math.cos(a) * 4.2, 1.0)
		d = Vector((0, 0, 0.9)) - cam.location
		cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
		scn.render.filepath = PREVIEW.replace(".png", "_%d.png" % i)
		bpy.ops.render.render(write_still=True)
