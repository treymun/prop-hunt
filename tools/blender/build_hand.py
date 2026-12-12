# Step 1 of the hands (1.23.0): mesh, skin weights and baked detail of one right hand from hand_shape.py.
#   blender -b --python tools/blender/build_hand.py -- WORKDIR
# Writes WORKDIR/hand.npz (mesh, UVs, weights) and WORKDIR/hand_pos.npy, hand_normal.png (baked at 1024 px).
import bpy, sys, os, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hand_shape as H
import openvdb
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1].rstrip("/") + "/"
TRIS = 5200
SIZE = 1024
LO, HI = np.array((-0.095, -0.062, -0.065)), np.array((0.072, 0.205, 0.040))


def surface(vox):
	n = np.ceil((HI - LO) / vox).astype(int)
	ax = [LO[i] + np.arange(n[i]) * vox for i in range(3)]
	v = np.empty(n, np.float32)
	for i in range(0, n[0], 12):
		v[i:i + 12] = H.field(np.stack(np.meshgrid(ax[0][i:i + 12], ax[1], ax[2], indexing="ij"), -1))
	g = openvdb.FloatGrid(0.02)
	g.copyFromArray(np.clip(v, -0.02, 0.02))
	pts, _, quads = g.convertToPolygons(0.0, 0.0)
	pts = pts * vox + LO
	return pts, quads[:, ::-1]


def mesh(name, pts, quads):
	me = bpy.data.meshes.new(name)
	me.from_pydata([tuple(p) for p in pts], [], [tuple(q) for q in quads])
	me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
	ob = bpy.data.objects.new(name, me)
	bpy.context.scene.collection.objects.link(ob)
	return ob


bpy.ops.wm.read_factory_settings(use_empty=True)
t0 = time.time()
hi = mesh("hi", *surface(0.0007))
low = mesh("low", *surface(0.0016))
print("surfaces", len(hi.data.polygons), len(low.data.polygons), round(time.time() - t0), "s")
bpy.context.view_layer.objects.active = low
low.select_set(True)
# the cap at the arm end goes: it ends inside the sleeve or the old arm
import bmesh
for ob in (hi, low):
	bm = bmesh.new()
	bm.from_mesh(ob.data)
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < LO[1] + 0.0025], context="FACES")
	bm.to_mesh(ob.data)
	bm.free()
m = low.modifiers.new("d", "DECIMATE")
m.ratio = TRIS / (2.0 * len(low.data.polygons))
m.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="d")
bm = bmesh.new()
bm.from_mesh(low.data)
for y in np.arange(-0.056, 0.006, 0.0055): # even rings round the wrist: add_hands.py bends them to the old arm
	bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=0.0006, plane_co=(0, y, 0), plane_no=(0, 1, 0))
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
if sum(f.calc_area() * f.normal.dot(f.calc_center_median() - Vector((0, 0.05, 0))) for f in bm.faces) < 0:
	bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
bm.to_mesh(low.data)
bm.free()
print("low", len(low.data.vertices), "verts", len(low.data.polygons), "tris")
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=1.22, island_margin=0.012, scale_to_bounds=False)
bpy.ops.object.mode_set(mode="OBJECT")

# --- bake: positions (the skin colour is worked out from them) and the fine shape
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 4
sc.cycles.device = "CPU"
pm = bpy.data.materials.new("pos")
pm.use_nodes = True
nt = pm.node_tree
nt.nodes.clear()
g = nt.nodes.new("ShaderNodeNewGeometry")
e = nt.nodes.new("ShaderNodeEmission")
o = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(g.outputs["Position"], e.inputs["Color"])
nt.links.new(e.outputs["Emission"], o.inputs["Surface"])
hi.data.materials.append(pm)
lm = bpy.data.materials.new("low")
lm.use_nodes = True
low.data.materials.append(lm)
tex = lm.node_tree.nodes.new("ShaderNodeTexImage")
lm.node_tree.nodes.active = tex
hi.select_set(True)
low.select_set(True)
bpy.context.view_layer.objects.active = low
bk = dict(use_selected_to_active=True, cage_extrusion=0.0016, max_ray_distance=0.004, margin=10)
pos = bpy.data.images.new("pos", SIZE, SIZE, float_buffer=True, is_data=True)
tex.image = pos
bpy.ops.object.bake(type="EMIT", **bk)
px = np.empty(SIZE * SIZE * 4, np.float32)
pos.pixels.foreach_get(px)
np.save(OUT + "hand_pos.npy", px.reshape(SIZE, SIZE, 4))
nrm = bpy.data.images.new("nrm", SIZE, SIZE, is_data=True)
tex.image = nrm
sc.cycles.samples = 16
bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", **bk)
nrm.filepath_raw = OUT + "hand_normal.png"
nrm.file_format = "PNG"
nrm.save()
print("baked", round(time.time() - t0), "s")

# --- weights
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
		if k == 0 and f == "Thumb": # the ball of the thumb goes with it, fading out into the palm
			t = t * (1 - smooth(0.0035, 0.0200, off))
		elif k == 0:
			t = t * (1 - smooth(0.004, 0.012, off))
		here = keep * t
		W[mine, names.index(prev)] += (keep - here)[mine]
		keep = here
		prev = f + str(k + 1)
	W[mine, names.index(prev)] += keep[mine]
t = smooth(-0.020, 0.016, V[:, 1])
W[:, 0] = W[:, 1] * (1 - t)
W[:, 1] *= t
adj = [set() for _ in V]
for a, b, c in T:
	adj[a] |= {b, c}
	adj[b] |= {a, c}
	adj[c] |= {a, b}
for _ in range(3):
	W = np.array([0.5 * W[i] + 0.5 * W[list(adj[i])].mean(0) if adj[i] else W[i] for i in range(len(V))])
top = np.sort(W, 1)[:, -4][:, None]
W = np.where(W >= np.maximum(top, 0.01), W, 0)
W /= W.sum(1, keepdims=True)
N = np.array([v.normal for v in me.vertices])
np.savez(OUT + "hand.npz", V=V, T=T, UV=UV, W=W, N=N, names=np.array(names))
print("done", round(time.time() - t0), "s")
