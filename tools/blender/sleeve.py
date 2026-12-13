# The black shirt's sleeve: a tube of cloth longer than the arm is pushed up against the wrist, so that it falls into
# real folds (Blender's cloth solver), then gets a stiff cuff with a button. Same axes and units as arm_shape.py.
#   blender -b --python sleeve.py -- WORKDIR
import bpy, bmesh, sys, os, time, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arm_shape as A
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1].rstrip("/") + "/"
t0 = time.time()
say = lambda *a: print("SLEEVE", round(time.time() - t0), "s", *a, flush=True)
UP = 10.0 # the solver works on an arm ten times as large
TOP, CUFF = -0.300, -0.040 # upper end; where the cuff begins
EXTRA = 1.30 # this much more cloth than arm
RINGS, AROUND = 74, 60


def radius(y):
	"""Half width (x) and half thickness (z) of the cloth there: clear of the arm, narrow at the cuff."""
	s = -y
	t = np.clip((s - 0.03) / 0.15, 0, 1)
	t = t * t * (3 - 2 * t)
	return 0.0365 + 0.0185 * t, 0.0300 + 0.0230 * t


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
p, q, _ = A.surface(0.003, (-0.07, -0.308, -0.07), (0.07, 0.02, 0.07))
me = bpy.data.meshes.new("arm")
me.from_pydata((p * UP).tolist(), [], q.tolist())
arm = bpy.data.objects.new("arm", me)
sc.collection.objects.link(arm)
arm.modifiers.new("c", "COLLISION")
arm.collision.thickness_outer = 0.010
arm.collision.cloth_friction = 12

V0, V1 = [], []
rng = np.random.default_rng(2)
for i in range(RINGS):
	v = i / (RINGS - 1)
	y1 = CUFF + (TOP - CUFF) * v
	y0 = CUFF + (TOP - CUFF) * EXTRA * v
	a, b = radius(y1)
	for j in range(AROUND):
		w = 2 * math.pi * j / AROUND
		n = 1 + 0.030 * math.sin(v * 31 + 2.0 * math.sin(w + 1.0) + 1.3 * math.sin(2 * w + v * 9)) * min(v * 6, 1)
		V0.append((a * math.cos(w) * n, y0, b * math.sin(w) * n - 0.001))
		V1.append((a * math.cos(w), y1, b * math.sin(w) - 0.001))
F = [(i * AROUND + j, i * AROUND + (j + 1) % AROUND, (i + 1) * AROUND + (j + 1) % AROUND, (i + 1) * AROUND + j) for i in range(RINGS - 1) for j in range(AROUND)]
me = bpy.data.meshes.new("cloth")
me.from_pydata((np.array(V0) * UP).tolist(), [], F)
cloth = bpy.data.objects.new("cloth", me)
sc.collection.objects.link(cloth)
pin = cloth.vertex_groups.new(name="pin")
pin.add(list(range(AROUND * 2)), 1.0, "REPLACE")
pin.add(list(range(AROUND * (RINGS - 2), AROUND * RINGS)), 1.0, "REPLACE")
cloth.shape_key_add(name="Basis")
kb = cloth.shape_key_add(name="short")
kb.data.foreach_set("co", (np.array(V1) * UP).astype(np.float32).ravel())
kb.value = 0.0
kb.keyframe_insert("value", frame=1)
kb.value = 1.0
kb.keyframe_insert("value", frame=46)
m = cloth.modifiers.new("cloth", "CLOTH")
c = m.settings
c.quality = 10
c.mass = 0.25
c.tension_stiffness = c.compression_stiffness = 80
c.shear_stiffness = 14
c.bending_stiffness = 2.2
c.tension_damping = c.compression_damping = c.shear_damping = 8
c.air_damping = 1.5
c.vertex_group_mass = "pin"
c.pin_stiffness = 1.0
m.collision_settings.collision_quality = 4
m.collision_settings.distance_min = 0.010
m.collision_settings.use_self_collision = True
m.collision_settings.self_distance_min = 0.012
sc.gravity = (0, 0, -4.0)
sc.frame_start, sc.frame_end = 1, 75
m.point_cache.frame_start, m.point_cache.frame_end = 1, 75
for f in range(1, 76):
	sc.frame_set(f)
	if f % 25 == 0:
		say("frame", f)
dg = bpy.context.evaluated_depsgraph_get()
ev = cloth.evaluated_get(dg).to_mesh()
P = np.array([v.co for v in ev.vertices]) / UP
P = P.reshape(RINGS, AROUND, 3)
for _ in range(1): # a breath of smoothing takes out the solver's noise
	L = (np.roll(P, 1, 1) + np.roll(P, -1, 1)) * 0.25 + 0.5 * P
	L[1:-1] = L[1:-1] * 0.5 + 0.25 * (P[2:] + P[:-2])
	P = L
# finer cloth from the solved one (Catmull-Rom both ways)
def finer(P, ax, loop):
	n = P.shape[ax]
	g = lambda o: np.take(P, (np.arange(n) + o) % n if loop else np.clip(np.arange(n) + o, 0, n - 1), ax)
	mid = (-g(-1) + 9 * P + 9 * g(1) - g(2)) / 16
	out = np.stack([P, mid], ax + 1).reshape(*P.shape[:ax], n * 2, *P.shape[ax + 1:])
	return out if loop else np.take(out, np.arange(n * 2 - 1), ax)


P = finer(finer(P, 1, True), 0, False)
RINGS, AROUND = P.shape[:2]
F = [(i * AROUND + j, i * AROUND + (j + 1) % AROUND, (i + 1) * AROUND + (j + 1) % AROUND, (i + 1) * AROUND + j) for i in range(RINGS - 1) for j in range(AROUND)]
np.save(OUT + "sleeve.npy", P)
say("folds", P.reshape(-1, 3).min(0).round(3), P.reshape(-1, 3).max(0).round(3))

# a look at it
for o in (arm, cloth):
	bpy.data.objects.remove(o)
me = bpy.data.meshes.new("look")
me.from_pydata(P.reshape(-1, 3).tolist(), [], F)
me.polygons.foreach_set("use_smooth", [True] * len(F))
ob = bpy.data.objects.new("look", me)
ob.color = (0.25, 0.25, 0.28, 1)
sc.collection.objects.link(ob)
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "OBJECT"
sc.display.shading.show_cavity = True
sc.render.resolution_x, sc.render.resolution_y = 500, 900
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = 0.30
cam.data.clip_start = 0.01
from mathutils import Matrix
for i, d in enumerate(((0, 0, 1), (-1, 0, 0.25), (0, 0, -1))):
	z = Vector(d).normalized()
	x = Vector((0, 1, 0)).cross(z).normalized()
	cam.location = Vector((0, -0.17, 0)) + z
	cam.rotation_euler = Matrix((x, z.cross(x), z)).transposed().to_euler()
	sc.render.filepath = OUT + "sleeve_%d.png" % i
	bpy.ops.render.render(write_still=True)
