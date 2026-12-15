# Turns a rigged Tripo character (mixamo bones) into one of the game's zombies (1.30.0): one skinned mesh on the same
# bones as the people (scripts/hunter_body.gd), scaled to 1.8 m and facing +Y, with the fingers hooked like claws.
#
#   blender -b --python tools/blender/rig_zombie.py -- plain.glb out.glb [preview.png] [tris=20000] [claw=1.0] [yaw=90]
#
# scripts/zombie_body.gd poses the first six from code; the ones of 1.33.0 play clips (scripts/zombie_moves.gd). The brute is as
# tall as everybody here and drawn larger in the game.
import bpy, math, sys
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[0], argv[1]
PREVIEW = next((a for a in argv[2:] if a.endswith(".png")), "")
opt = lambda k, d: float(next((a[len(k) + 1:] for a in argv if a.startswith(k + "=")), d))
TRIS, CLAW, YAW = opt("tris", 20000), opt("claw", 1.0), opt("yaw", 90)
HEIGHT = 1.8
MAP = {"Hips": "Hips", "Spine": "Spine", "Spine1": "Spine", "Spine2": "Chest", "Neck": "Neck", "Head": "Head", "HeadTop_End": "Head"}
for s, S in (("Left", "L"), ("Right", "R")):
	MAP.update({s + "Shoulder": "Chest", s + "Arm": "UpperArm" + S, s + "ForeArm": "LowerArm" + S, s + "Hand": "Hand" + S,
		s + "UpLeg": "UpperLeg" + S, s + "Leg": "LowerLeg" + S, s + "Foot": "Foot" + S, s + "ToeBase": "Foot" + S, s + "Toe_End": "Foot" + S})
	for f in ("Thumb", "Index", "Middle", "Ring", "Pinky"):
		for k in "1234": MAP["%sHand%s%s" % (s, f, k)] = "Hand" + S
BONES = [("Hips", None, "Hips"), ("Spine", "Hips", "Spine1"), ("Chest", "Spine", "Spine2"), ("Neck", "Chest", "Neck"), ("Head", "Neck", "Head")]
for s, S in (("Left", "L"), ("Right", "R")):
	BONES += [("UpperArm" + S, "Chest", s + "Arm"), ("LowerArm" + S, "UpperArm" + S, s + "ForeArm"), ("Hand" + S, "LowerArm" + S, s + "Hand"),
		("UpperLeg" + S, "Hips", s + "UpLeg"), ("LowerLeg" + S, "UpperLeg" + S, s + "Leg"), ("Foot" + S, "LowerLeg" + S, s + "Foot")]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = next(o for o in bpy.data.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers))
for o in list(bpy.data.objects):
	if o not in (arm, body): bpy.data.objects.remove(o)
P = lambda n: arm.pose.bones["mixamorig:" + n]
bpy.context.view_layer.update()

# --- claws: every finger bends towards the palm
for s in ("Left", "Right"):
	hand = P(s + "Hand").head
	way = (P(s + "HandMiddle1").head - hand).normalized()
	across = P(s + "HandIndex1").head - P(s + "HandPinky1").head
	palm = way.cross(across).normalized() * (1 if s == "Left" else -1)
	axis = way.cross(palm).normalized()
	for f, angles in {"Index": (14, 34, 30), "Middle": (20, 38, 30), "Ring": (24, 38, 30), "Pinky": (22, 34, 28), "Thumb": (0, 12, 16)}.items():
		for k, a in enumerate(angles):
			b = P("%sHand%s%d" % (s, f, k + 1))
			at = b.head.copy()
			b.matrix = Matrix.Translation(at) @ Matrix.Rotation(math.radians(a * CLAW), 4, axis) @ Matrix.Translation(-at) @ b.matrix
			bpy.context.view_layer.update()

# --- bake that pose, then turn, scale and put the feet on the floor
joint = {b.name.split(":")[1]: arm.matrix_world @ b.head for b in arm.pose.bones}
tip = {b.name.split(":")[1]: arm.matrix_world @ b.tail for b in arm.pose.bones}
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True); bpy.context.view_layer.objects.active = body
for m in [m for m in body.modifiers if m.type == "ARMATURE"]: bpy.ops.object.modifier_apply(modifier=m.name)
mw = body.matrix_world.copy(); body.parent = None; body.matrix_world = mw
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
R = Matrix.Rotation(math.radians(YAW), 4, "Z")
zs = [v.co.z for v in body.data.vertices]
k = HEIGHT / (max(zs) - min(zs))
hips = joint["Hips"]
T = Matrix.Scale(k, 4) @ R @ Matrix.Translation((-hips.x, -hips.y, -min(zs)))
body.data.transform(T)
joint = {n: T @ v for n, v in joint.items()}
tip = {n: T @ v for n, v in tip.items()}

# --- lighter
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.00002); bpy.ops.object.mode_set(mode="OBJECT")
d = body.modifiers.new("d", "DECIMATE"); d.ratio = min(1.0, TRIS / len(body.data.polygons)); d.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="d")
for p in body.data.polygons: p.use_smooth = True

# --- our bones
names = {g.index: g.name.split(":")[-1] for g in body.vertex_groups}
# Tripo ties coat tails and skirts to the arms: a coat that lifts when the hands reach out. What lies far from the arm and nearer
# the body or a leg goes with that instead (clips, 1.33.0).
def chain(*ns):
	return [joint[n] for n in ns if n in joint]
TRUNK = [("Hips", chain("Hips", "Spine1")), ("Spine", chain("Spine1", "Spine2")), ("Chest", chain("Spine2", "Neck")),
	("Neck", chain("Neck", "Head")), ("Head", chain("Head", "HeadTop_End"))]
for s, S in (("Left", "L"), ("Right", "R")):
	TRUNK += [("UpperLeg" + S, chain(s + "UpLeg", s + "Leg")), ("LowerLeg" + S, chain(s + "Leg", s + "Foot")), ("Foot" + S, chain(s + "Foot", s + "ToeBase"))]
ARMS = {S: [chain(s + "Arm", s + "ForeArm"), chain(s + "ForeArm", s + "Hand"), chain(s + "Hand", s + "HandMiddle1")] for s, S in (("Left", "L"), ("Right", "R"))}
def to_segment(p, ab):
	if len(ab) < 2: return 9.0
	a, b = ab
	t = max(0.0, min(1.0, (p - a).dot(b - a) / max((b - a).length_squared, 1e-9)))
	return (p - (a + (b - a) * t)).length
def ease(a, b, x):
	t = max(0.0, min(1.0, (x - a) / (b - a)))
	return t * t * (3 - 2 * t)
moved = 0
W = []
WS = []
for v in body.data.vertices:
	w = {}
	for g in v.groups:
		n = MAP.get(names[g.group])
		if n: w[n] = w.get(n, 0.0) + g.weight
	WS.append(w)
for v in body.data.vertices:
	w = WS[v.index]
	for S in "LR":
		on_arm = sum(w.get(n + S, 0.0) for n in ("UpperArm", "LowerArm", "Hand"))
		if on_arm <= 0.0: continue
		d_arm = min(to_segment(v.co, ab) for ab in ARMS[S])
		d_body, near = min((to_segment(v.co, ab), n) for n, ab in TRUNK)
		f = max(ease(1.0, 1.5, d_arm / max(d_body, 1e-6)) * ease(0.05, 0.09, d_arm), ease(0.13, 0.2, d_arm))
		if f <= 0.0: continue
		for n in ("UpperArm", "LowerArm", "Hand"):
			if n + S in w: w[n + S] *= 1.0 - f
		w[near] = w.get(near, 0.0) + on_arm * f
		moved += 1
	best = sorted(w.items(), key=lambda x: -x[1])[:4]
	t = sum(x[1] for x in best) or 1.0
	W.append([(n, x / t) for n, x in best])
# Where a hand rested on the coat or the thigh in the picture the model was made from, the two grew into one surface and the
# weights fade from hand to leg across it: a sail between them as soon as the hand leaves. Each point goes with its own limb
# only (the one that pulls it most), and the triangles between an arm and anything else below its elbow go (above it that is
# the shoulder). Left and right legs may share a skirt. (Butler, digger, gravekeeper: 1.33.0.)
import bmesh
LIMB = {}
for S in "LR":
	for n in ("UpperArm", "LowerArm", "Hand"): LIMB[n + S] = "arm" + S
	for n in ("UpperLeg", "LowerLeg", "Foot"): LIMB[n + S] = "leg" + S
ELBOW = {S: joint[s + "ForeArm"].z for s, S in (("Left", "L"), ("Right", "R"))}
def fights(a, b, z):
	if a == b or (a[:3] == "leg" and b[:3] == "leg"): return False
	if a[:3] == "arm" and b[:3] == "arm": return True
	return (a[:3] == "arm" and z < ELBOW[a[-1]]) or (b[:3] == "arm" and z < ELBOW[b[-1]]) or {a[:3], b[:3]} == {"arm", "leg"}
own = []
untangled = 0
for i, ws in enumerate(W):
	t = {}
	for n, x in ws: t[LIMB.get(n, "trunk")] = t.get(LIMB.get(n, "trunk"), 0.0) + x
	l = max(t.items(), key=lambda kv: kv[1])[0] if t else "trunk"
	z = body.data.vertices[i].co.z
	keep = [(n, x) for n, x in ws if not fights(l, LIMB.get(n, "trunk"), z)]
	if len(keep) < len(ws):
		untangled += 1
		k = sum(x for _, x in keep) or 1.0
		W[i] = [(n, x / k) for n, x in keep]
	own.append(l)
bm = bmesh.new(); bm.from_mesh(body.data)
web = []
for f in bm.faces:
	ls = sorted({own[v.index] for v in f.verts})
	if len(ls) < 2: continue
	z = f.calc_center_median().z
	if any(fights(a, b, z) for a in ls for b in ls): web.append(f)
bmesh.ops.delete(bm, geom=web, context="FACES_ONLY")
bm.to_mesh(body.data); bm.free()
by_cloth = len(web)
body.vertex_groups.clear()
bpy.data.objects.remove(arm)
ad = bpy.data.armatures.new("Skeleton"); rig = bpy.data.objects.new("Skeleton", ad)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for n, par, src in BONES:
	b = ad.edit_bones.new(n); b.head = joint[src]; b.tail = joint[src] + Vector((0, 0, 0.1))
	if par: b.parent = ad.edit_bones[par]
bpy.ops.object.mode_set(mode="OBJECT")
g = {n: body.vertex_groups.new(name=n) for n, _, _ in BONES}
for i, ws in enumerate(W):
	for n, x in ws or [("Hips", 1.0)]: g[n].add([i], x, "REPLACE")
body.name = "Body"; body.data.name = "Body"
m = body.modifiers.new("Armature", "ARMATURE"); m.object = rig
body.parent = rig

# --- textures: 2K is what one sees of somebody who comes this close
for im in bpy.data.images:
	if im.size[0] > 2048: im.scale(2048, 2048)
print("ZOMBIE", DST, len(body.data.polygons), "triangles,", len(body.data.vertices), "points,", moved, "off the arms, %d points untangled, %d web triangles cut; ankles" % (untangled, by_cloth), [round(joint[s + "Foot"].z, 3) for s in ("Left", "Right")],
	"toes", [tuple(round(c, 3) for c in joint[s + "ToeBase"] - joint[s + "Foot"]) for s in ("Left", "Right")], "shoulder", [round(c, 3) for c in joint["LeftArm"]],
	"arm", round((joint["LeftForeArm"] - joint["LeftArm"]).length + (joint["LeftHand"] - joint["LeftForeArm"]).length, 3), "leg", round(joint["LeftUpLeg"].z, 3))
bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_yup=True, export_tangents=True, export_image_format="JPEG", export_image_quality=92, export_animations=False)
if PREVIEW:
	sc = bpy.context.scene
	sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
	sc.render.resolution_x, sc.render.resolution_y = 700, 760
	cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
	cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.0
	way = Vector((-0.25, -1, -0.1))
	cam.location = Vector((0, 0, 0.9)) - way.normalized() * 5; cam.rotation_euler = way.to_track_quat("-Z", "Y").to_euler()
	sc.render.filepath = PREVIEW; bpy.ops.render.render(write_still=True)
