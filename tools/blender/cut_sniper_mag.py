# Cuts the magazine of assets/guns/sniper.glb loose, so it can be changed (1.30.0).
# Run: blender -b --python tools/blender/cut_sniper_mag.py -- IN.glb OUT.glb
# The magazine hangs under the stock; everything in the box below becomes the node "Mag". Both sides of the cut get a
# dark lid, so one never looks into a hollow gun.
import bpy, bmesh, sys
from mathutils import Vector
SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
LO, HI = Vector((-0.05, 0.050, -0.09)), Vector((0.05, 0.172, -0.0215)) # Blender axes: forward = +Y, up = +Z
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
body = bpy.data.objects["Body"]
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True); bpy.context.view_layer.objects.active = body
bm = bmesh.new(); bm.from_mesh(body.data)
inv = body.matrix_world.inverted()
# a clean cut along the underside of the stock, only through what belongs to the magazine
near = [f for f in bm.faces if LO.y < (body.matrix_world @ f.calc_center_median()).y < HI.y and abs((body.matrix_world @ f.calc_center_median()).z - HI.z) < 0.012]
geom = list({v for f in near for v in f.verts}) + list({e for f in near for e in f.edges}) + near
bmesh.ops.bisect_plane(bm, geom=geom, plane_co=inv @ Vector((0, 0, HI.z)), plane_no=(inv.to_3x3() @ Vector((0, 0, 1))).normalized(), dist=1e-6)
inside = lambda f: all(LO[i] < (body.matrix_world @ f.calc_center_median())[i] < HI[i] for i in range(3))
for f in bm.faces: f.select = inside(f)
print("CUT faces", sum(f.select for f in bm.faces), "of", len(bm.faces))
bm.to_mesh(body.data); bm.free()
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
mag = [o for o in bpy.context.selected_objects if o != body][0]
mag.name = "Mag"; mag.data.name = "Mag"
dark = bpy.data.materials.new("Well"); dark.use_nodes = True
p = next(n for n in dark.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
p.inputs["Base Color"].default_value = (0.012, 0.012, 0.013, 1); p.inputs["Roughness"].default_value = 0.8
bb = [mag.matrix_world @ v.co for v in mag.data.vertices]
lo = Vector([min(v[i] for v in bb) for i in range(3)]); hi = Vector([max(v[i] for v in bb) for i in range(3)])
print("CUT mag", lo, hi)
top = [v for v in bb if HI.z - 0.03 < v.z < HI.z - 0.004]
tl = Vector([min(v[i] for v in top) for i in range(3)]); th = Vector([max(v[i] for v in top) for i in range(3)])
def lid(owner, z, up, grow):
	v = [(tl.x - grow, tl.y - grow, z), (th.x + grow, tl.y - grow, z), (th.x + grow, th.y + grow, z), (tl.x - grow, th.y + grow, z)]
	me = bpy.data.meshes.new("lid"); me.from_pydata([owner.matrix_world.inverted() @ Vector(c) for c in v], [], [(0, 1, 2, 3) if up else (3, 2, 1, 0)])
	me.materials.append(dark); o = bpy.data.objects.new("lid", me); o.matrix_world = owner.matrix_world; bpy.context.scene.collection.objects.link(o)
	uv = me.uv_layers.new(name=owner.data.uv_layers[0].name)
	bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); owner.select_set(True); bpy.context.view_layer.objects.active = owner; bpy.ops.object.join()
lid(mag, HI.z - 0.0004, True, -0.0012)
lid(body, HI.z + 0.0004, False, -0.0012)
bpy.ops.object.select_all(action="SELECT")
for o in bpy.data.objects: print("CUT", o.name, o.parent and o.parent.name, len(o.data.polygons) if o.type == "MESH" else "")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_tangents=True, export_image_format="JPEG", export_image_quality=94)
