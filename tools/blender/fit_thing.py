# A Tripo object for one of the modes (bomb, crate, machines): the right size, standing on the floor, front to -Z in the
# game, lighter, with 2K textures (1.30.0).
#   blender -b --python tools/blender/fit_thing.py -- raw.glb out.glb size=1.9 axis=z tris=15000 [yaw=90] [preview.png] [lid=0.42]
#     [tex=4096] [most=0.92,0.98] [cut=1.71] [top=topper.glb top_size=0.4 top_at=0,0.02,1.70 top_yaw=90 top_tris=14000]
#     [part=Press:-0.19,0.31,-0.05,0.25,0.815,1.10]
# size is the length along `axis` (z = height, x = width). lid cuts everything above that height off as the node "Lid",
# hinged at the back edge. tex is the size of the colour picture (the others stay 2K). most = the widest and deepest it
# may be: it is squeezed to fit. cut throws away everything above that height, top puts another model in its place (1.31.0).
# floor=0.14 throws away everything under that height (a helmet's face guard). tip=-90 turns it about X first.
# part=Name:x0,x1,y0,y1,z0,z1 makes the faces in that box (after fitting; +Y is the front) a node of their own, to move in the game, with its
# origin at the middle of the box's top (the forge's hammer, 1.31.0).
import bpy, math, sys
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[:2]
opt = lambda k, d: next((a[len(k) + 1:] for a in argv if a.startswith(k + "=")), d)
PREVIEW = next((a for a in argv[2:] if a.endswith(".png")), "")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
o = max((x for x in bpy.data.objects if x.type == "MESH"), key=lambda x: len(x.data.polygons))
mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
for x in list(bpy.data.objects):
	if x != o: bpy.data.objects.remove(x)
bpy.context.view_layer.objects.active = o; o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
o.data.transform(Matrix.Rotation(math.radians(float(opt("yaw", 90))), 4, "Z"))
o.data.transform(Matrix.Rotation(math.radians(float(opt("tip", 0))), 4, "X")) # (1.31.0: a wreath made standing up lies down)
def box(me):
	return [min(v.co[i] for v in me.vertices) for i in range(3)], [max(v.co[i] for v in me.vertices) for i in range(3)]
lo, hi = box(o.data)
ax = "xyz".index(opt("axis", "z"))
k = float(opt("size", 1)) / (hi[ax] - lo[ax])
o.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.00002); bpy.ops.object.mode_set(mode="OBJECT")
d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1.0, float(opt("tris", 15000)) / len(o.data.polygons)); d.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="d")
for p in o.data.polygons: p.use_smooth = True
o.name = "Body"; o.data.name = "Body"
most = opt("most", "")
if most:
	lo2, hi2 = box(o.data)
	sq = [min(1.0, float(m) / (hi2[i] - lo2[i])) for i, m in enumerate(most.split(","))]
	print("squeezed", [round(x, 3) for x in sq], "was", [round(hi2[i] - lo2[i], 3) for i in range(3)])
	o.data.transform(Matrix.Diagonal((*sq, *[1] * (4 - len(sq))))) # (1.33.0: a third number squeezes the height too)
cut = float(opt("cut", 0))
if cut:
	import bmesh
	bm = bmesh.new(); bm.from_mesh(o.data)
	bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, cut), plane_no=(0, 0, 1), dist=1e-5, clear_outer=True)
	bm.to_mesh(o.data); bm.free()
floor = float(opt("floor", 0))
if floor: # (1.31.0: the face guard of a helmet) everything under that height goes, and what is left stands on the floor again
	import bmesh
	bm = bmesh.new(); bm.from_mesh(o.data)
	bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, floor), plane_no=(0, 0, 1), dist=1e-5, clear_inner=True)
	bm.to_mesh(o.data); bm.free()
	o.data.transform(Matrix.Translation((0, 0, -floor)))
if opt("top", ""):
	was = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=opt("top", ""))
	new = [x for x in bpy.data.objects if x not in was]
	t = max((x for x in new if x.type == "MESH"), key=lambda x: len(x.data.polygons))
	mw = t.matrix_world.copy(); t.parent = None; t.matrix_world = mw
	for x in new:
		if x != t: bpy.data.objects.remove(x)
	bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = t; t.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	t.data.transform(Matrix.Rotation(math.radians(float(opt("top_yaw", 90))), 4, "Z"))
	a, b = box(t.data)
	at = [float(x) for x in opt("top_at", "0,0,1.7").split(",")]
	foot = [v.co for v in t.data.vertices if v.co.z < a[2] + 0.08 * (b[2] - a[2])] # (its foot goes on top_at: a fuse or a handle sticking out must not move it)
	fx, fy = (min(c.x for c in foot) + max(c.x for c in foot)) / 2, (min(c.y for c in foot) + max(c.y for c in foot)) / 2
	t.data.transform(Matrix.Translation(at) @ Matrix.Scale(float(opt("top_size", 0.4)) / (b[2] - a[2]), 4) @ Matrix.Translation((-fx, -fy, -a[2])))
	bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.00002); bpy.ops.object.mode_set(mode="OBJECT")
	d = t.modifiers.new("d", "DECIMATE"); d.ratio = min(1.0, float(opt("top_tris", 14000)) / len(t.data.polygons)); d.use_collapse_triangulate = True
	bpy.ops.object.modifier_apply(modifier="d")
	for p in t.data.polygons: p.use_smooth = True
	if t.data.uv_layers[0].name != o.data.uv_layers[0].name: t.data.uv_layers[0].name = o.data.uv_layers[0].name
	for q in list(t.material_slots): # its pictures may be smaller: it is a small thing
		for n in q.material.node_tree.nodes:
			if n.type == "TEX_IMAGE" and n.image: n.image["small"] = 1
	bpy.ops.object.select_all(action="DESELECT"); t.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.join()
lid = float(opt("lid", 0))
if lid:
	import bmesh
	bm = bmesh.new(); bm.from_mesh(o.data)
	bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, lid), plane_no=(0, 0, 1), dist=1e-5)
	for f in bm.faces: f.select = f.calc_center_median().z > lid
	bm.to_mesh(o.data); bm.free()
	bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
	l = next(x for x in bpy.data.objects if x.type == "MESH" and x != o)
	l.name = "Lid"; l.data.name = "Lid"
	llo, lhi = box(l.data)
	dark = bpy.data.materials.new("Inside"); dark.use_nodes = True
	pr = next(n for n in dark.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); pr.inputs["Base Color"].default_value = (0.05, 0.034, 0.02, 1); pr.inputs["Roughness"].default_value = 0.95
	# a dark box inside, a rim around it, and a flat dark underside for the lid
	ring = [v.co for v in o.data.vertices if abs(v.co.z - lid) < 1e-4]
	m = 0.06
	x0, x1 = min(c.x for c in ring), max(c.x for c in ring); y0, y1 = min(c.y for c in ring), max(c.y for c in ring)
	def piece(owner, verts, faces):
		me = bpy.data.meshes.new("p"); me.from_pydata(verts, [], faces)
		me.materials.append(dark); me.uv_layers.new(name=owner.data.uv_layers[0].name)
		q = bpy.data.objects.new("p", me); bpy.context.scene.collection.objects.link(q)
		bpy.ops.object.select_all(action="DESELECT"); q.select_set(True); owner.select_set(True); bpy.context.view_layer.objects.active = owner; bpy.ops.object.join()
	rect = lambda i, z: [(x0 + i, y0 + i, z), (x1 - i, y0 + i, z), (x1 - i, y1 - i, z), (x0 + i, y1 - i, z)]
	piece(l, rect(0.045, lid + 0.004), [(3, 2, 1, 0)])
	n4 = lambda f: [tuple(f(i, (i + 1) % 4)) for i in range(4)]
	piece(o, rect(0.045, lid - 0.004) + rect(m + 0.02, lid - 0.004) + rect(m + 0.02, 0.12), n4(lambda i, j: (i, j, 4 + j, 4 + i)) + n4(lambda i, j: (4 + i, 4 + j, 8 + j, 8 + i)) + [(8, 9, 10, 11)])
	hinge = Vector((0, llo[1] + 0.03, lid)) # (the front is +Y: the hinge is at the back)
	l.data.transform(Matrix.Translation(-hinge)); l.location = hinge
if opt("part", ""):
	name, b6 = opt("part", "").split(":")
	x0, x1, y0, y1, z0, z1 = [float(v) for v in b6.split(",")]
	inside = lambda c: x0 <= c.x <= x1 and y0 <= c.y <= y1 and z0 <= c.z <= z1
	import bmesh
	bm = bmesh.new(); bm.from_mesh(o.data)
	for v in bm.verts: v.select = False
	for e in bm.edges: e.select = False
	for f in bm.faces: f.select = inside(f.calc_center_median())
	bm.select_flush_mode(); bm.to_mesh(o.data); bm.free()
	bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
	bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
	q = next(x for x in bpy.data.objects if x.type == "MESH" and x != o and x.name != "Lid")
	q.name = name; q.data.name = name
	pivot = Vector(((x0 + x1) / 2, (y0 + y1) / 2, z1))
	q.data.transform(Matrix.Translation(-pivot)); q.location = pivot
	plo, phi = box(q.data)
	print("PART", name, len(q.data.polygons), "faces, from", [round(v + pivot[i], 3) for i, v in enumerate(plo)], "to", [round(v + pivot[i], 3) for i, v in enumerate(phi)])
colour = {l.from_node.image for m in bpy.data.materials if m.use_nodes for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED" for l in n.inputs["Base Color"].links if l.from_node.type == "TEX_IMAGE"}
for im in bpy.data.images:
	side = int(opt("tex", 2048)) if im in colour else 2048
	if "small" in im: side //= 2
	if im.size[0] > side: im.scale(side, side)
print("THING", DST, [(x.name, len(x.data.polygons)) for x in bpy.data.objects if x.type == "MESH"], "size", [round(a, 3) for a in (lambda b: [b[1][i] - b[0][i] for i in range(3)])(box(o.data))])
bpy.ops.export_scene.gltf(filepath=DST, export_format="GLB", export_yup=True, export_tangents=True, export_image_format="JPEG", export_image_quality=92)
if PREVIEW:
	sc = bpy.context.scene
	sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
	sc.render.resolution_x, sc.render.resolution_y = 700, 600
	if lid: bpy.data.objects["Lid"].rotation_mode = "XYZ"; bpy.data.objects["Lid"].rotation_euler.x = math.radians(float(opt("open", 65)))
	cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
	big = max(hi[i] - lo[i] for i in range(3)) * k
	way = Vector((-0.45, float(opt('from', -1)), -0.6))
	cam.data.type = "ORTHO"; cam.data.ortho_scale = big * 1.5; cam.data.clip_end = 100
	cam.location = Vector((0, 0, (hi[2] - lo[2]) * k / 2)) - way.normalized() * 10; cam.rotation_euler = way.to_track_quat("-Z", "Y").to_euler()
	sc.render.filepath = PREVIEW; bpy.ops.render.render(write_still=True)
