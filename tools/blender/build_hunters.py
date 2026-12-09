# Builds the two hunter characters as GLBs for Godot, with photo-textured heads.
# 1) python tools/blender/prep_hunter_textures.py <frames_dir> <tex_dir>   (cuts head/logo textures)
# 2) blender --background --python tools/blender/build_hunters.py -- <out_dir> <tex_dir> [<preview_dir>]
#
# Layout matches PropLibrary.make_human_visual: top-level nodes Torso, Hips, Neck, Head and the
# limb pivots ArmL/ArmR (shoulders, z 1.4) and LegL/LegR (hips, z 0.86), so player.gd's walk cycle and
# the AK attachment keep working. Blender +Y is the character's front (= Godot -Z after glTF export).
#
# Heads: a rounded box sized from the photos (the turntable frames share one pixel scale), UV-projected
# from the front, back and side crops by each face's main direction - so the real face, hair and ears
# show up from every angle. Clothes are modelled, with colours sampled from the reference frames.
import bpy, bmesh, json, math, os, sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else os.path.abspath("assets/hunters")
TEX = argv[1] if len(argv) > 1 else os.path.abspath("assets/hunters/src")
PREVIEW = argv[2] if len(argv) > 2 else ""
os.makedirs(OUT, exist_ok=True)

HEAD_HEIGHT = 0.27 # metres, top of hair to chin (slightly heroic for readability at range)
CHIN_Z = 1.515


def lin(c):
	"""sRGB (photo samples) -> linear (Blender base colour)."""
	return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def mat(name, srgb, rough=0.7, metal=0.0):
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	b = m.node_tree.nodes["Principled BSDF"]
	b.inputs["Base Color"].default_value = (*lin(srgb), 1.0)
	b.inputs["Roughness"].default_value = rough
	b.inputs["Metallic"].default_value = metal
	return m


def img_mat(name, path, rough=0.75):
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	nt = m.node_tree
	b = nt.nodes["Principled BSDF"]
	b.inputs["Roughness"].default_value = rough
	t = nt.nodes.new("ShaderNodeTexImage")
	t.image = bpy.data.images.load(path)
	t.extension = "EXTEND"
	nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
	return m


def _finish(o, material, parent, smooth):
	o.data.materials.append(material)
	for p in o.data.polygons:
		p.use_smooth = smooth
	if parent:
		o.parent = parent
	return o


def rbox(name, size, loc, material, parent=None, bevel=0.03, rot=(0, 0, 0), smooth=True):
	"""Rounded box. size/loc in metres (x right, y front, z up); loc is local to the parent."""
	bpy.ops.mesh.primitive_cube_add(size=1.0)
	o = bpy.context.active_object
	o.name = name
	o.scale = size
	bpy.ops.object.transform_apply(scale=True)
	if bevel > 0:
		m = o.modifiers.new("bevel", "BEVEL")
		m.width = min(bevel, min(size) * 0.48)
		m.segments = 3
		m.limit_method = "NONE"
	o.location = loc
	o.rotation_euler = [math.radians(a) for a in rot]
	return _finish(o, material, parent, smooth)


def limb(name, r_top, r_bot, length, loc, material, parent=None, verts=14, rot=(0, 0, 0), sx=1.0):
	"""Tapered cylinder along Z (centre at loc); sx squashes it front-to-back for flatter shapes."""
	bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r_bot, radius2=r_top, depth=length)
	o = bpy.context.active_object
	o.name = name
	o.scale = (1.0, sx, 1.0)
	bpy.ops.object.transform_apply(scale=True)
	m = o.modifiers.new("bevel", "BEVEL")
	m.width = min(r_top, r_bot) * 0.35
	m.segments = 2
	m.limit_method = "ANGLE"
	o.location = loc
	o.rotation_euler = [math.radians(a) for a in rot]
	return _finish(o, material, parent, True)


def ball(name, radius, loc, material, parent=None, scale=(1, 1, 1)):
	bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=radius)
	o = bpy.context.active_object
	o.name = name
	o.scale = scale
	bpy.ops.object.transform_apply(scale=True)
	o.location = loc
	return _finish(o, material, parent, True)


def pivot(name, loc):
	o = bpy.data.objects.new(name, None)
	bpy.context.collection.objects.link(o)
	o.location = loc
	return o


def clear():
	bpy.ops.object.select_all(action="SELECT")
	bpy.ops.object.delete()
	for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.curves):
		for block in list(coll):
			coll.remove(block)


def photo_head(prefix, info):
	"""Rounded head sized from the photo crops, UV-projected front / back / side."""
	b = info["boxes"]
	px = info["head_px"]
	w_px = b["front"][2] - b["front"][0]
	d_px = b["side"][2] - b["side"][0]
	s = HEAD_HEIGHT / px
	W, D, H = w_px * s, d_px * s, HEAD_HEIGHT
	bpy.ops.mesh.primitive_cube_add(size=1.0)
	head = bpy.context.active_object
	head.name = "Head"
	head.scale = (W, D, H)
	bpy.ops.object.transform_apply(scale=True)
	# rounded box: a flat front keeps the photo face undistorted, bevelled edges keep it head-shaped
	bev = head.modifiers.new("bevel", "BEVEL")
	bev.width = min(W, D) * 0.2
	bev.segments = 4
	bev.limit_method = "NONE"
	bpy.ops.object.modifier_apply(modifier="bevel")
	mats = {}
	for view in ("front", "back", "side"):
		mats[view] = img_mat("%s_%s" % (prefix, view), os.path.join(TEX, "%s_head_%s.png" % (prefix, view)))
		head.data.materials.append(mats[view])
	slot = {"front": 0, "back": 1, "side": 2}
	bm = bmesh.new()
	bm.from_mesh(head.data)
	uv = bm.loops.layers.uv.verify()
	for f in bm.faces:
		n = f.normal
		c = f.calc_center_median()
		ax = max(range(3), key=lambda i: abs(n[i]))
		if ax == 0:
			view = "side"
		elif ax == 1:
			view = "front" if n.y > 0 else "back"
		else:
			view = "front" if c.y > -D * 0.1 else "back"
		f.material_index = slot[view]
		for loop in f.loops:
			p = loop.vert.co
			v = (p.z + H / 2) / H
			if view == "front": # seen from +Y: image right is the character's left (-x)
				u = (W / 2 - p.x) / W
			elif view == "back": # seen from -Y: image right is +x
				u = (p.x + W / 2) / W
			else: # right profile photo faces image-right (+y); reused mirrored for the left side
				u = (p.y + D / 2) / D
			loop[uv].uv = (min(max(u, 0.0), 1.0), min(max(v, 0.0), 1.0))
	bm.to_mesh(head.data)
	bm.free()
	for p in head.data.polygons:
		p.use_smooth = True
	head.location = (0, 0, CHIN_Z + H / 2)
	return head, W, D


def logo_decal(name, path, size_px, width_m, loc, parent):
	"""Thin plane on the chest showing a crop of the real shirt print."""
	w = width_m
	h = width_m * size_px[1] / size_px[0]
	bpy.ops.mesh.primitive_plane_add(size=1.0)
	o = bpy.context.active_object
	o.name = name
	me = o.data
	bm = bmesh.new()
	bm.from_mesh(me)
	bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=__import__("mathutils").Matrix.Rotation(math.radians(-90), 3, "X"))
	bmesh.ops.scale(bm, vec=(w, 1, h), verts=bm.verts)
	uv = bm.loops.layers.uv.verify()
	for f in bm.faces:
		for loop in f.loops:
			p = loop.vert.co
			loop[uv].uv = ((w / 2 - p.x) / w, (p.z + h / 2) / h)
	bm.to_mesh(me)
	bm.free()
	o.location = loc
	return _finish(o, img_mat(name, path, 0.8), parent, False)


def body(c, skin, shirt_mat, pants_mat, shoe_mat, short_sleeves, sole_mat=None):
	"""Shared rounded body. c = dict of materials; returns the torso for chest details."""
	torso = rbox("Torso", (0.46, 0.24, 0.52), (0, 0, 1.2), shirt_mat, None, 0.055)
	for s in (-1, 1): # rounded shoulders blend the torso into the arms
		ball("Shoulder", 0.075, (0.215 * s, 0, 0.2), shirt_mat, torso, (1.0, 1.25, 0.9))
	hips = rbox("Hips", (0.38, 0.24, 0.2), (0, 0, 0.9), pants_mat, None, 0.06)
	neck = limb("Neck", 0.058, 0.066, 0.1, (0, -0.01, 1.505), skin)
	for s, side in ((-1, "L"), (1, "R")):
		arm = pivot("Arm" + side, (0.31 * s, 0, 1.4))
		if short_sleeves:
			limb("Sleeve", 0.088, 0.078, 0.2, (0, 0, -0.08), shirt_mat, arm)
			limb("UpperArm", 0.058, 0.052, 0.12, (0, 0, -0.22), skin, arm)
			limb("Forearm", 0.052, 0.042, 0.28, (0, 0, -0.41), skin, arm)
		else:
			limb("Sleeve", 0.068, 0.056, 0.5, (0, 0, -0.25), shirt_mat, arm)
			limb("Cuff", 0.05, 0.05, 0.05, (0, 0, -0.5), shirt_mat, arm)
		rbox("Hand", (0.085, 0.1, 0.12), (0, 0.005, -0.585), skin, arm, 0.035)
		rbox("Thumb", (0.03, 0.035, 0.06), (-0.045 * s, 0.03, -0.56), skin, arm, 0.012)
		leg = pivot("Leg" + side, (0.105 * s, 0, 0.86))
		limb("Thigh", 0.095, 0.082, 0.42, (0, 0, -0.2), pants_mat, leg, sx=1.05)
		limb("Shin", 0.078, 0.065, 0.38, (0, 0, -0.58), pants_mat, leg)
		rbox("Shoe", (0.12, 0.27, 0.1), (0, 0.05, -0.81), shoe_mat, leg, 0.045)
		if sole_mat:
			rbox("Sole", (0.125, 0.275, 0.03), (0, 0.05, -0.85), sole_mat, leg, 0.012)
	return torso, hips


def hunter_tie(info):
	"""Short brown hair, black dress shirt, red tie, black slacks and dress shoes."""
	col = info["colors"]
	skin = mat("skin", col["skin"], 0.55)
	shirt = mat("shirt", (0.075, 0.07, 0.075), 0.5)
	tie = mat("tie", (0.55, 0.05, 0.1), 0.35)
	pants = mat("pants", (0.085, 0.065, 0.065), 0.65)
	leather = mat("leather", (0.06, 0.045, 0.04), 0.22)
	buckle = mat("buckle", (0.75, 0.75, 0.78), 0.25, 1.0)
	button = mat("button", (0.02, 0.02, 0.02), 0.3)
	torso, hips = body(col, skin, shirt, pants, leather, False)
	for s in (-1, 1): # pointed collar wings
		rbox("Collar", (0.075, 0.025, 0.05), (0.045 * s, 0.11, 0.25), shirt, torso, 0.01, (0, 25 * s, 0))
	rbox("TieKnot", (0.05, 0.03, 0.05), (0, 0.122, 0.225), tie, torso, 0.012)
	rbox("TieUpper", (0.055, 0.018, 0.2), (0, 0.122, 0.11), tie, torso, 0.008)
	rbox("TieBlade", (0.075, 0.018, 0.2), (0, 0.122, -0.07), tie, torso, 0.008)
	rbox("TieTip", (0.053, 0.018, 0.053), (0, 0.122, -0.175), tie, torso, 0.006, (0, 45, 0))
	for z in (0.05, -0.08, -0.2):
		ball("Button", 0.008, (0.055, 0.12, z), button, torso)
	rbox("Belt", (0.39, 0.25, 0.045), (0, 0, 0.08), leather, hips, 0.015)
	rbox("Buckle", (0.06, 0.02, 0.04), (0, 0.128, 0.08), buckle, hips, 0.005)
	photo_head("hunter_tie", info)


def hunter_tee(info):
	"""Blond hair, glasses, red "Haymaker Basketball" tee, navy joggers and dark sneakers."""
	col = info["colors"]
	skin = mat("skin", col["arm"], 0.55)
	tee = mat("tee", col["shirt"], 0.8)
	trim = mat("tee_trim", tuple(v * 0.85 for v in col["shirt"]), 0.8)
	joggers = mat("joggers", col["pants"], 0.85)
	cord = mat("cord", (0.85, 0.85, 0.85), 0.7)
	shoe = mat("sneaker", (0.14, 0.16, 0.22), 0.7)
	sole = mat("sole", (0.88, 0.88, 0.86), 0.6)
	torso, hips = body(col, skin, tee, joggers, shoe, True, sole)
	limb("Collar", 0.075, 0.075, 0.025, (0, -0.005, 0.255), trim, torso)
	logo_decal("Logo", os.path.join(TEX, "hunter_tee_logo.png"), info["logo_px"], 0.27,
		(0, 0.1215, 0.07), torso)
	rbox("Waistband", (0.39, 0.25, 0.05), (0, 0, 0.08), joggers, hips, 0.015)
	for x in (-0.025, 0.025):
		rbox("Drawstring", (0.012, 0.01, 0.09), (x, 0.124, 0.03), cord, hips, 0.0)
	for s in (-1, 1): # elastic jogger cuffs
		leg = bpy.data.objects["Leg" + ("L" if s < 0 else "R")]
		limb("AnkleCuff", 0.066, 0.066, 0.06, (0, 0, -0.735), joggers, leg)
	photo_head("hunter_tee", info)


def laststand(info):
	"""The Last Stand sniper: brown hair, glasses, big black headphones, black slogan tee and trousers."""
	col = info["colors"]
	skin = mat("skin", col["skin"], 0.55)
	tee = mat("tee", col["shirt"], 0.85)
	trim = mat("tee_trim", (0.05, 0.05, 0.055), 0.85)
	pants = mat("pants", (0.05, 0.05, 0.055), 0.8)
	shoe = mat("shoe", (0.3, 0.28, 0.27), 0.6)
	sole = mat("sole", (0.18, 0.17, 0.16), 0.7)
	phones = mat("headphones", (0.04, 0.04, 0.045), 0.35)
	pad = mat("ear_pad", (0.08, 0.08, 0.085), 0.8)
	torso, hips = body(col, skin, tee, pants, shoe, True, sole)
	limb("Collar", 0.075, 0.075, 0.025, (0, -0.005, 0.255), trim, torso)
	logo_decal("Logo", os.path.join(TEX, "laststand_logo.png"), info["logo_px"], 0.3,
		(0, 0.1215, 0.1), torso)
	rbox("Waistband", (0.39, 0.25, 0.05), (0, 0, 0.08), pants, hips, 0.015)
	head, W, D = photo_head("laststand", info)
	# over-ear headphones: two cups, a padded band over the top, sliders joining them
	H = HEAD_HEIGHT
	for s in (-1, 1):
		limb("Cup", 0.06, 0.06, 0.05, (s * (W / 2 + 0.02), -0.005, -0.015), phones, head, 20, (0, 90, 0))
		limb("CupPad", 0.052, 0.052, 0.02, (s * (W / 2 + 0.002), -0.005, -0.015), pad, head, 20, (0, 90, 0))
		rbox("Slider", (0.016, 0.028, 0.075), (s * (W / 2 + 0.018), -0.005, 0.07), phones, head, 0.006)
	# padded band: an elliptical arc that hugs the top of the head, many overlapping segments
	ax, az, z0 = W / 2 + 0.018, 0.055, H / 2 - 0.03
	steps = 18
	seg = math.pi * (ax + az) / 2 / steps * 1.6
	for i in range(steps + 1):
		t = math.pi * i / steps
		x, z = math.cos(t) * ax, z0 + math.sin(t) * az
		tang = math.atan2(math.cos(t) * az, -math.sin(t) * ax)
		rbox("Band", (seg, 0.034, 0.02), (x, -0.005, z), phones, head, 0.007, (0, -math.degrees(tang), 0))


def preview(path):
	scn = bpy.context.scene
	scn.render.engine = "BLENDER_EEVEE"
	scn.render.resolution_x, scn.render.resolution_y = 900, 900
	scn.view_settings.view_transform = "Standard"
	world = bpy.data.worlds.new("w") if not scn.world else scn.world
	scn.world = world
	world.use_nodes = True
	world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.56, 0.62, 1)
	world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
	sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
	sun.data.energy = 3.0
	sun.rotation_euler = (math.radians(50), 0, math.radians(160))
	scn.collection.objects.link(sun)
	cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
	scn.collection.objects.link(cam)
	scn.camera = cam
	shots = [(20, 4.2, 1.1, 50, 0.95), (0, 1.3, 1.65, 60, 1.63), (90, 1.3, 1.65, 60, 1.63), (180, 1.3, 1.65, 60, 1.63)]
	for i, (yaw, dist, z, lens, aim) in enumerate(shots):
		a = math.radians(yaw)
		cam.data.lens = lens
		cam.location = (math.sin(a) * dist, math.cos(a) * dist, z)
		d = Vector((0, 0, aim)) - cam.location
		cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
		scn.render.filepath = path.replace(".png", "_%d.png" % (i + 1))
		bpy.ops.render.render(write_still=True)
	bpy.data.objects.remove(sun)
	bpy.data.objects.remove(cam)


for name, build in (("hunter_tie", hunter_tie), ("hunter_tee", hunter_tee), ("laststand", laststand)):
	clear()
	with open(os.path.join(TEX, name + "_info.json")) as f:
		info = json.load(f)
	build(info)
	bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
		export_apply=True, export_yup=True, export_cameras=False, export_lights=False)
	print("exported", name)
	if PREVIEW:
		preview(os.path.join(PREVIEW, name + ".png"))
