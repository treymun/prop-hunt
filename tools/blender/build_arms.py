# Step 1 of the first-person arms: mesh, weights and baked detail of one right arm from arm_shape.py.
#   blender -b --python build_arms.py -- WORKDIR [quick]
import bpy, bmesh, sys, os, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arm_shape as A
import hand_shape as H
from mathutils import Vector
from mathutils.kdtree import KDTree

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0].rstrip("/") + "/"
QUICK = "quick" in args
TRIS = 20000
SIZE = 1024 if QUICK else 2048
LO, HI = (-0.100, -A.END, -0.080), (0.080, 0.205, 0.070)
t0 = time.time()
say = lambda *a: print("ARMS", round(time.time() - t0), "s", *a, flush=True)


def mesh(name, pts, quads):
	me = bpy.data.meshes.new(name)
	me.from_pydata(pts.tolist(), [], quads.tolist())
	me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
	ob = bpy.data.objects.new(name, me)
	bpy.context.scene.collection.objects.link(ob)
	bm = bmesh.new()
	bm.from_mesh(me)
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < LO[1] + 0.003], context="FACES") # the open end
	bm.to_mesh(me)
	bm.free()
	return ob


bpy.ops.wm.read_factory_settings(use_empty=True)
hi = mesh("hi", *A.surface(0.0007 if QUICK else 0.00042, LO, HI)[:2])
say("hi", len(hi.data.polygons))
low = mesh("low", *A.surface(0.0013, LO, HI)[:2])
say("low", len(low.data.polygons))
bpy.context.view_layer.objects.active = low
low.select_set(True)
# fewer faces up the arm than on the hand
g = low.vertex_groups.new(name="dense")
for v in low.data.vertices:
	g.add([v.index], float(np.clip(0.62 - (v.co.y + 0.075) / 0.085 * 0.30, 0.32, 0.62)), "REPLACE")
m = low.modifiers.new("d", "DECIMATE")
m.ratio = TRIS / (2.0 * len(low.data.polygons))
m.use_collapse_triangulate = True
m.vertex_group = "dense"
m.vertex_group_factor = 1.0
m.invert_vertex_group = False
bpy.ops.object.modifier_apply(modifier="d")
low.vertex_groups.clear()
bm = bmesh.new()
bm.from_mesh(low.data)
for y in np.arange(-0.33, -0.03, 0.02): # even rings, so that twisting the forearm stays smooth
	bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=0.0012, plane_co=(0, y, 0), plane_no=(0, 1, 0))
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
if sum(f.calc_area() * f.normal.dot(f.calc_center_median() - Vector((0, 0.0, 0))) for f in bm.faces) < 0:
	bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
bm.to_mesh(low.data)
bm.free()
say("low", len(low.data.vertices), "verts", len(low.data.polygons), "tris; below the wrist", sum(1 for p in low.data.polygons if p.center.y < -0.02))
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=0.96, island_margin=0.003, scale_to_bounds=False)
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(rotate=True, margin=0.004, shape_method="CONCAVE")
bpy.ops.object.mode_set(mode="OBJECT")

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 4
pm = bpy.data.materials.new("pos")
pm.use_nodes = True
nt = pm.node_tree
nt.nodes.clear()
geo = nt.nodes.new("ShaderNodeNewGeometry")
em = nt.nodes.new("ShaderNodeEmission")
mo = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(geo.outputs["Position"], em.inputs["Color"])
nt.links.new(em.outputs["Emission"], mo.inputs["Surface"])
hi.data.materials.append(pm)
lm = bpy.data.materials.new("low")
lm.use_nodes = True
low.data.materials.append(lm)
tex = lm.node_tree.nodes.new("ShaderNodeTexImage")
lm.node_tree.nodes.active = tex
hi.select_set(True)
low.select_set(True)
bpy.context.view_layer.objects.active = low
bk = dict(use_selected_to_active=True, cage_extrusion=0.0022, max_ray_distance=0.005, margin=8)


def bake(name, kind, samples, **more):
	im = bpy.data.images.new(name, SIZE, SIZE, float_buffer=True, is_data=True)
	tex.image = im
	sc.cycles.samples = samples
	bpy.ops.object.bake(type=kind, **bk, **more)
	px = np.empty(SIZE * SIZE * 4, np.float32)
	im.pixels.foreach_get(px)
	np.save(OUT + "arm_%s.npy" % name, px.reshape(SIZE, SIZE, 4)[..., :3])
	say("baked", name)


bake("pos", "EMIT", 1)
bake("normal", "NORMAL", 8, normal_space="TANGENT")
wn = [n for n in nt.nodes if n.type == "NEW_GEOMETRY"][0]
add = nt.nodes.new("ShaderNodeVectorMath")
add.operation = "MULTIPLY_ADD"
add.inputs[1].default_value = add.inputs[2].default_value = (0.5, 0.5, 0.5)
nt.links.new(wn.outputs["Normal"], add.inputs[0])
nt.links.new(add.outputs[0], em.inputs["Color"])
bake("wnormal", "EMIT", 4)
w = bpy.data.worlds.new("w")
sc.world = w
w.light_settings.distance = 0.028
bake("ao", "AO", 24 if QUICK else 64)

# --- weights (as build_hand.py; the forearm's share is split over its twist bones later)
me = low.data
V = np.array([v.co for v in me.vertices])
T = np.array([p.vertices[:] for p in me.polygons])
UV = np.empty(len(me.loops) * 2, np.float32)
me.uv_layers.active.data.foreach_get("uv", UV)
UV = UV.reshape(-1, 3, 2)
names = ["Arm", "Hand"] + [f + str(k) for f in H.NAMES for k in (1, 2, 3)]
W = np.zeros((len(V), len(names)))


def smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


who, off = H.closest_finger(V)
for fi, f in enumerate(H.NAMES):
	pts, fr = H.chain(f)
	mine = who == fi
	base = H.base_frame(f)
	soft = (0.012, 0.0062, 0.0052) if f != "Thumb" else (0.016, 0.0080, 0.0066)
	keep = np.ones(len(V))
	prev = "Hand"
	for k in range(3):
		n = H.unit((fr[k - 1] if k else base)[:, 1] + fr[k][:, 1])
		t = smooth(-soft[k], soft[k], (V - pts[k]) @ n)
		if k == 0 and f == "Thumb":
			t = t * (1 - smooth(0.0035, 0.0200, off))
		elif k == 0:
			t = t * (1 - smooth(0.004, 0.012, off))
		here = keep * t
		W[mine, names.index(prev)] += (keep - here)[mine]
		keep = here
		prev = f + str(k + 1)
	W[mine, names.index(prev)] += keep[mine]
t = smooth(-0.024, 0.016, V[:, 1])
W[:, 0] = W[:, 1] * (1 - t)
W[:, 1] *= t
adj = [set() for _ in V]
for a, b, c in T:
	adj[a] |= {b, c}
	adj[b] |= {a, c}
	adj[c] |= {a, b}
for _ in range(4):
	W = np.array([0.5 * W[i] + 0.5 * W[list(adj[i])].mean(0) if adj[i] else W[i] for i in range(len(V))])
top = np.sort(W, 1)[:, -4][:, None]
W = np.where(W >= np.maximum(top, 0.01), W, 0)
W /= W.sum(1, keepdims=True)
# normals straight from the shape, so that the decimated mesh shades like the fine one
N = np.zeros_like(V)
h = 0.0006
for k in range(3):
	e = np.zeros(3)
	e[k] = h
	N[:, k] = A.field(V + e) - A.field(V - e)
N /= np.linalg.norm(N, axis=1, keepdims=True)
np.savez(OUT + "arm.npz", V=V, T=T, UV=UV, W=W, N=N, names=np.array(names))
say("done")
