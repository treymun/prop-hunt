# Fit a Tripo gun model to the game's gun space (see scripts/weapons.gd).
#
#   blender -b --python tools/blender/fit_gun.py -- in.glb out.glb ZMIN ZMAX MUZZLE_Y [flip_up] [flip_dir]
#       [--mag XMIN YMIN ZMIN XMAX YMAX ZMAX] [--cut XMIN YMIN ZMIN XMAX YMAX ZMAX] [--preview out.png]
#
# Godot gun space: barrel along -Z, up +Y, origin at the trigger. ZMIN..ZMAX is the old gun's
# length span in Godot Z (muzzle at ZMIN) and MUZZLE_Y the height of its muzzle marker: the new
# barrel tip is put there, so sights, view-model framing and the muzzle flash stay where they were. The model is turned so its
# longest axis is the barrel and the thinner end is the muzzle, scaled uniformly to that length and
# centred. flip_up / flip_dir (0/1) override the automatic up and muzzle guesses.
# --mag: a Godot-space box; faces inside it become a separate "Mag" node (the AK reload drops it).
# --cut: a Godot-space box; faces inside it are deleted (e.g. a deployed bipod).
import bpy, bmesh, sys
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
preview = None
mag_box = None
cut_box = None
if "--cut" in argv:
	i = argv.index("--cut"); cut_box = [float(v) for v in argv[i + 1:i + 7]]; del argv[i:i + 7]
if "--preview" in argv:
	i = argv.index("--preview"); preview = argv[i + 1]; del argv[i:i + 2]
if "--mag" in argv:
	i = argv.index("--mag"); mag_box = [float(v) for v in argv[i + 1:i + 7]]; del argv[i:i + 7]
src, dst = argv[0], argv[1]
zmin, zmax, ycen = float(argv[2]), float(argv[3]), float(argv[4])
flip_up = len(argv) > 5 and argv[5] == "1"
flip_dir = len(argv) > 6 and argv[6] == "1"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in bpy.data.objects:
	o.select_set(o in meshes)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
	bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.data.objects):
	if o != ob:
		bpy.data.objects.remove(o)
me = ob.data


def bounds():
	vs = [v.co for v in me.vertices]
	lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
	hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
	return lo, hi


# 1) Longest axis -> Blender +Y (= Godot -Z, the barrel); vertical = the larger remaining axis -> Z.
lo, hi = bounds(); size = hi - lo
order = sorted(range(3), key=lambda k: -size[k])
long_ax, up_ax, side_ax = order[0], order[1], order[2]
basis = [Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))]
# rows of the rotation: new x = side, new y = long, new z = up
rot = Matrix((basis[side_ax], basis[long_ax], basis[up_ax])).to_4x4()
if rot.determinant() < 0:
	rot = Matrix((-basis[side_ax], basis[long_ax], basis[up_ax])).to_4x4()
me.transform(rot)

# 2) Muzzle = the thinner end (smaller vertical spread in the last 12% of the length).
lo, hi = bounds(); L = hi.y - lo.y


def slice_stats(a, b):
	zs = [v.co.z for v in me.vertices if a <= v.co.y <= b]
	return (max(zs) - min(zs), sum(zs) / len(zs)) if zs else (0.0, 0.0)


lo_spread, _ = slice_stats(lo.y, lo.y + 0.12 * L)
hi_spread, _ = slice_stats(hi.y - 0.12 * L, hi.y)
muzzle_at_hi = hi_spread < lo_spread
if flip_dir:
	muzzle_at_hi = not muzzle_at_hi
if not muzzle_at_hi:
	me.transform(Matrix.Rotation(3.14159265, 4, "Z"))

# 3) Up: grips and magazines hang below the barrel line, so the muzzle sits in the upper part.
lo, hi = bounds(); L = hi.y - lo.y
_, muzzle_z = slice_stats(hi.y - 0.08 * L, hi.y)
if (muzzle_z < (lo.z + hi.z) * 0.5) != flip_up:
	me.transform(Matrix.Rotation(3.14159265, 4, "Y"))

# 4) Scale to the old length and place: Blender y = -Godot z, Blender z = Godot y.
lo, hi = bounds()
s = (zmax - zmin) / (hi.y - lo.y)
me.transform(Matrix.Scale(s, 4))
lo, hi = bounds()
_, mz = slice_stats(hi.y - 0.03 * (hi.y - lo.y), hi.y)
me.transform(Matrix.Translation(Vector((-(lo.x + hi.x) * 0.5, -zmin - hi.y, ycen - mz))))
me.update()


def godot_box_test(box):
	gx0, gy0, gz0, gx1, gy1, gz1 = box
	return lambda p: gx0 <= p.x <= gx1 and -gz1 <= p.y <= -gz0 and gy0 <= p.z <= gy1


if cut_box:
	inside_cut = godot_box_test(cut_box)
	bm = bmesh.new(); bm.from_mesh(me)
	dead = [f for f in bm.faces if all(inside_cut(v.co) for v in f.verts)]
	print("cut faces", len(dead))
	bmesh.ops.delete(bm, geom=dead, context="FACES")
	bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
	bm.to_mesh(me); bm.free()

# 5) Optional magazine split.
objs = [ob]
ob.name = "Body"
if mag_box:
	gx0, gy0, gz0, gx1, gy1, gz1 = mag_box
	bx0, bx1 = gx0, gx1
	by0, by1 = -gz1, -gz0
	bz0, bz1 = gy0, gy1

	def inside(p):
		return bx0 <= p.x <= bx1 and by0 <= p.y <= by1 and bz0 <= p.z <= bz1
	bm = bmesh.new(); bm.from_mesh(me)
	mag_faces = [f for f in bm.faces if all(inside(v.co) for v in f.verts)]
	print("mag faces", len(mag_faces), "of", len(bm.faces))
	bm.free()
	if mag_faces:
		bpy.ops.object.select_all(action="DESELECT")
		ob.select_set(True); bpy.context.view_layer.objects.active = ob
		bpy.ops.object.mode_set(mode="EDIT")
		bpy.ops.mesh.select_mode(type="FACE")
		bpy.ops.mesh.select_all(action="DESELECT")
		bpy.ops.object.mode_set(mode="OBJECT")
		for p in me.polygons:
			p.select = all(inside(me.vertices[v].co) for v in p.vertices)
		bpy.ops.object.mode_set(mode="EDIT")
		bpy.ops.mesh.separate(type="SELECTED")
		bpy.ops.object.mode_set(mode="OBJECT")
		mag = [o for o in bpy.data.objects if o != ob and o.type == "MESH"][0]
		mag.name = "Mag"
		objs.append(mag)

for o in objs:
	for slot in o.material_slots:
		if slot.material:
			slot.material.use_backface_culling = False

lo, hi = bounds()
print("fitted", dst, "godot z", round(-hi.y, 3), "..", round(-lo.y, 3), "y", round(lo.z, 3), "..", round(hi.z, 3))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_yup=True, use_selection=False)

if preview:
	scn = bpy.context.scene
	scn.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
	scn.render.resolution_x, scn.render.resolution_y = 1400, 500
	scn.world = bpy.data.worlds.new("W"); scn.world.color = (0.8, 0.83, 0.87)
	cam = bpy.data.objects.new("C", bpy.data.cameras.new("C")); scn.collection.objects.link(cam)
	cam.data.type = "ORTHO"; cam.data.ortho_scale = (zmax - zmin) * 1.15
	cam.location = (3, (-(zmin + zmax)) * 0.5, ycen); cam.rotation_euler = (1.5708, 0, 1.5708)
	scn.camera = cam
	sun = bpy.data.objects.new("S", bpy.data.lights.new("S", "SUN")); scn.collection.objects.link(sun)
	sun.rotation_euler = (0.6, 0.3, 1.2); sun.data.energy = 3
	scn.render.filepath = preview
	bpy.ops.render.render(write_still=True)
