class_name MapBuilder
extends RefCounted
## Builds maps in code from the definitions below. Every peer builds the same
## map because decoy placement uses each map's fixed random seed - keep it that way.
##
## To add a map: write a `_def_<name>()` returning the same kind of Dictionary,
## and append it to `defs()`. Map ids are synced, so only APPEND.
##
## Definition keys:
##   name, half (map is 2*half square), seed, wall_h, floor_color, wall_color
##   tints:  [[Rect2(x, z, w, d), Color]]          coloured floor areas (visual only)
##   walls:  [Vector4(cx, cz, size_x, size_z)]       full-height walls
##   blocks: [{"r": Vector4(cx, cz, sx, sz), "h": height, "color": Color,
##             "top": [prop ids], "n": count}]      solid furniture; "top"/"n" put decoys on it
##   rooms:  [[Rect2(x, z, w, d), count, [prop ids]]]   decoys scattered on the floor
##   prop_spawn, hunter_spawn: Vector3 (feet position)
##   sky_top, sky_horizon: Color;  sun_rot: Vector3 degrees;  sun_color: Color
##   lights: [[Vector3 pos, Color, range]] (optional)

static var _defs: Array = []
static var _grain: Texture2D


static func defs() -> Array:
	if _defs.is_empty():
		_defs = [_def_warehouse(), _def_office()]
	return _defs


static func count() -> int:
	return defs().size()


static func map_name(id: int) -> String:
	return str(defs()[clampi(id, 0, count() - 1)]["name"])


static func _def(id: int) -> Dictionary:
	return defs()[clampi(id, 0, count() - 1)]


# ---------------------------------------------------------------- map 0: Warehouse Block

static func _def_warehouse() -> Dictionary:
	return {
		"name": "Warehouse Block",
		"half": 30.0, "seed": 20261208, "wall_h": 4.0,
		"floor_color": Color(0.42, 0.47, 0.4), "wall_color": Color(0.82, 0.8, 0.74),
		"sky_top": Color(0.35, 0.55, 0.85), "sky_horizon": Color(0.75, 0.82, 0.9),
		"sun_rot": Vector3(-55, -35, 0), "sun_color": Color(1.0, 0.96, 0.88),
		"prop_spawn": Vector3(0, 1, 2), "hunter_spawn": Vector3(20, 1, -20),
		"tints": [
			[Rect2(10, 10, 20, 20), Color(0.75, 0.72, 0.62)], # kitchen tiles
			[Rect2(-30, 10, 20, 20), Color(0.55, 0.38, 0.3)], # living room wood
			[Rect2(-30, -30, 20, 20), Color(0.5, 0.5, 0.52)], # storage concrete
			[Rect2(10, -30, 20, 20), Color(0.5, 0.25, 0.22)], # hunter yard
		],
		"walls": [
			Vector4(10, 14, 0.4, 8), Vector4(10, 26, 0.4, 8), Vector4(14, 10, 8, 0.4), Vector4(26, 10, 8, 0.4),
			Vector4(-10, 14, 0.4, 8), Vector4(-10, 26, 0.4, 8), Vector4(-14, 10, 8, 0.4), Vector4(-26, 10, 8, 0.4),
			Vector4(-10, -14, 0.4, 8), Vector4(-10, -26, 0.4, 8), Vector4(-14, -10, 8, 0.4), Vector4(-26, -10, 8, 0.4),
		],
		"blocks": [
			{"r": Vector4(-24, -16, 0.8, 6), "h": 2.6, "top": [1, 13], "n": 3}, # storage shelves
			{"r": Vector4(-20, -16, 0.8, 6), "h": 2.6, "top": [1, 13], "n": 3},
			{"r": Vector4(-16, -24, 6, 0.8), "h": 2.6, "top": [1, 0], "n": 2},
			{"r": Vector4(27, 20, 1.5, 8), "h": 1.0, "color": Color(0.85, 0.85, 0.82), "top": [12, 13], "n": 4}, # kitchen counter
			{"r": Vector4(-20, 20, 3, 2), "h": 0.75, "top": [13, 18], "n": 2}, # living room table
			{"r": Vector4(0, 18, 4, 4), "h": 1.4, "color": Color(0.35, 0.5, 0.3), "top": [15], "n": 1}, # yard planter
			{"r": Vector4(-4, -18, 3, 3), "h": 2.0}, # yard shed
			{"r": Vector4(18, 0, 2, 6), "h": 1.2, "top": [1, 13], "n": 2}, # bench row
		],
		"rooms": [
			[Rect2(10, 10, 20, 20), 28, [5, 6, 7, 8, 1, 11, 12, 13, 20, 21]], # kitchen
			[Rect2(-30, 10, 20, 20), 26, [10, 11, 4, 7, 1, 13, 15, 19, 20]], # living room
			[Rect2(-30, -30, 20, 20), 30, [0, 1, 2, 9, 3, 13]], # storage
			[Rect2(-10, -30, 20, 60), 26, [3, 9, 2, 6, 0, 4]], # middle yard strip
			[Rect2(10, -10, 20, 20), 12, [3, 2, 0, 9]], # east yard
		],
	}


# ---------------------------------------------------------------- map 1: Office

static func _def_office() -> Dictionary:
	var walls := [
		# reception (hunters start here), door in the middle
		Vector4(-13, -16, 22, 0.4), Vector4(13, -16, 22, 0.4),
		# conference room (east), door at z -7..-3
		Vector4(14, -11.5, 0.4, 9), Vector4(14, -0.5, 0.4, 5), Vector4(19, 2, 10, 0.4),
		# storage (west)
		Vector4(-14, -11.5, 0.4, 9), Vector4(-14, -0.5, 0.4, 5), Vector4(-19, 2, 10, 0.4),
		# break room (north-west), door at z 14..18
		Vector4(-14, 11, 0.4, 6), Vector4(-14, 21, 0.4, 6), Vector4(-19, 8, 10, 0.4),
		# server room (north-east)
		Vector4(14, 11, 0.4, 6), Vector4(14, 21, 0.4, 6), Vector4(19, 8, 10, 0.4),
	]
	var partition := Color(0.45, 0.5, 0.62)
	var desk := Color(0.75, 0.68, 0.55)
	var blocks := [
		{"r": Vector4(-8, -20, 4, 1), "h": 1.1, "color": desk, "top": [18, 16], "n": 2}, # reception desk
		{"r": Vector4(19, -7, 6, 2.2), "h": 0.75, "color": Color(0.35, 0.25, 0.18), "top": [18, 16], "n": 3}, # conference table
		{"r": Vector4(-23, 16, 1, 8), "h": 0.95, "color": Color(0.85, 0.85, 0.82), "top": [12, 13], "n": 3}, # break room counter
		{"r": Vector4(-22, -12, 0.8, 7), "h": 2.4, "color": METAL_SHELF, "top": [1, 13], "n": 3}, # storage shelves
		{"r": Vector4(-18, -12, 0.8, 7), "h": 2.4, "color": METAL_SHELF, "top": [1, 0], "n": 2},
		{"r": Vector4(0, 17, 3, 1.2), "h": 0.45, "color": Color(0.35, 0.25, 0.18), "top": [13, 18], "n": 1}, # lounge coffee table
	]
	# Cubicle farm: 4 x 3 cubicles, each with low partitions and a desk.
	for cx: float in [-9.0, -3.0, 3.0, 9.0]:
		for cz: float in [-9.0, -3.0, 3.0]:
			blocks.append({"r": Vector4(cx, cz - 2.0, 4.4, 0.12), "h": 1.4, "color": partition})
			blocks.append({"r": Vector4(cx - 2.2, cz, 0.12, 4.0), "h": 1.4, "color": partition})
			blocks.append({"r": Vector4(cx + 0.2, cz - 1.45, 3.0, 0.8), "h": 0.75, "color": desk, "top": [18, 18, 16, 13], "n": 2})
	return {
		"name": "Office",
		"half": 24.0, "seed": 777, "wall_h": 3.4,
		"floor_color": Color(0.36, 0.4, 0.48), "wall_color": Color(0.88, 0.87, 0.84),
		"sky_top": Color(0.2, 0.3, 0.55), "sky_horizon": Color(0.85, 0.65, 0.5),
		"sun_rot": Vector3(-35, 60, 0), "sun_color": Color(1.0, 0.82, 0.62),
		"prop_spawn": Vector3(0, 1, 13), "hunter_spawn": Vector3(0, 1, -20),
		"tints": [
			[Rect2(-24, -24, 48, 8), Color(0.55, 0.48, 0.4)], # reception
			[Rect2(14, -16, 10, 18), Color(0.4, 0.3, 0.25)], # conference
			[Rect2(-24, 8, 10, 16), Color(0.8, 0.8, 0.76)], # break room
			[Rect2(14, 8, 10, 16), Color(0.25, 0.27, 0.3)], # server room
			[Rect2(-12, 10, 24, 14), Color(0.45, 0.32, 0.3)], # lounge carpet
		],
		"walls": walls,
		"blocks": blocks,
		"rooms": [
			[Rect2(-12, -12, 24, 18), 30, [14, 14, 6, 17, 15, 8, 1, 16]], # cubicle farm
			[Rect2(14, -16, 10, 18), 12, [14, 14, 15, 8, 6]], # conference
			[Rect2(-24, -16, 10, 18), 20, [0, 1, 2, 13, 17, 3]], # storage
			[Rect2(-24, 8, 10, 16), 15, [5, 8, 6, 20, 19, 15, 21]], # break room
			[Rect2(14, 8, 10, 16), 14, [22, 22, 22, 17, 1, 0]], # server room
			[Rect2(-12, 10, 24, 14), 18, [10, 11, 15, 20, 4, 19]], # lounge
			[Rect2(-24, -24, 48, 8), 6, [15, 8, 6, 14]], # reception
		],
		"lights": [
			[Vector3(19, 2.8, 16), Color(0.3, 1.0, 0.5), 9.0],
			[Vector3(-19, 2.8, 16), Color(1.0, 0.9, 0.7), 9.0],
		],
	}

const METAL_SHELF := Color(0.45, 0.47, 0.5)


# ---------------------------------------------------------------- building

static func build(root: Node3D, map_id: int) -> Node3D:
	var d := _def(map_id)
	var map := Node3D.new()
	map.name = "Map"
	root.add_child(map)
	_environment(map, d)
	var half: float = d["half"]
	var wall_h: float = d["wall_h"]

	_solid(map, Vector3(0, -0.5, 0), Vector3(half * 2, 1, half * 2), d["floor_color"])
	for t in d["tints"]:
		_floor_tint(map, t[0], t[1])

	var wall_color: Color = d["wall_color"]
	_solid(map, Vector3(0, wall_h / 2, -half), Vector3(half * 2, wall_h, 0.5), wall_color)
	_solid(map, Vector3(0, wall_h / 2, half), Vector3(half * 2, wall_h, 0.5), wall_color)
	_solid(map, Vector3(-half, wall_h / 2, 0), Vector3(0.5, wall_h, half * 2), wall_color)
	_solid(map, Vector3(half, wall_h / 2, 0), Vector3(0.5, wall_h, half * 2), wall_color)
	for w: Vector4 in d["walls"]:
		_solid(map, Vector3(w.x, wall_h / 2, w.y), Vector3(w.z, wall_h, w.w), wall_color)

	for l in d.get("lights", []):
		var light := OmniLight3D.new()
		light.position = l[0]
		light.light_color = l[1]
		light.omni_range = l[2]
		light.light_energy = 1.5
		map.add_child(light)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(d["seed"])
	var n := 0
	var occupied: Array = [] # [Vector2 pos, radius] circles or Rect2 areas
	for b: Dictionary in d["blocks"]:
		var r: Vector4 = b["r"]
		var h: float = b["h"]
		_solid(map, Vector3(r.x, h / 2, r.y), Vector3(r.z, h, r.w), b.get("color", Color(0.4, 0.32, 0.25)))
		occupied.append(Rect2(r.x - r.z / 2, r.y - r.w / 2, r.z, r.w))
		# Decoys on top of the block.
		if b.has("top"):
			var top_ids: Array = b["top"]
			var rect := Rect2(r.x - r.z / 2, r.y - r.w / 2, r.z, r.w)
			n += _scatter(map, rng, rect, h, int(b.get("n", 1)), top_ids, [], n, 0.05)
	var ps: Vector3 = d["prop_spawn"]
	var hs: Vector3 = d["hunter_spawn"]
	occupied.append([Vector2(ps.x, ps.z), 4.0])
	occupied.append([Vector2(hs.x, hs.z), 4.0])
	for room in d["rooms"]:
		n += _scatter(map, rng, room[0], 0.0, room[1], room[2], occupied, n, 1.0)
	return map


## Places up to `want` decoys inside `rect` at height `y`. Returns how many were placed.
static func _scatter(map: Node3D, rng: RandomNumberGenerator, rect: Rect2, y: float, want: int,
		ids: Array, occupied: Array, first_index: int, edge: float) -> int:
	var placed := 0
	var tries := 0
	while placed < want and tries < want * 40:
		tries += 1
		var id: int = ids[rng.randi() % ids.size()]
		var s := PropLibrary.size(id)
		var radius := Vector2(s.x, s.z).length() * 0.5
		var margin := radius + edge
		if rect.size.x < margin * 2 or rect.size.y < margin * 2:
			margin = minf(rect.size.x, rect.size.y) * 0.5 - 0.01
		var pos := Vector2(
			rng.randf_range(rect.position.x + margin, rect.end.x - margin),
			rng.randf_range(rect.position.y + margin, rect.end.y - margin))
		var yaw := rng.randf() * TAU
		if not _free(occupied, pos, radius):
			continue
		occupied.append([pos, radius])
		_decoy(map, id, Vector3(pos.x, y, pos.y), yaw, first_index + placed)
		placed += 1
	return placed


static func lobby_spawn(map_id: int, i: int) -> Vector3:
	var a := i * TAU / 8.0
	var center: Vector3 = _def(map_id)["prop_spawn"]
	return center + Vector3(cos(a), 0, sin(a)) * (2.0 + floori(i / 8.0) * 1.5)


static func prop_spawn(map_id: int, i: int) -> Vector3:
	return lobby_spawn(map_id, i)


static func hunter_spawn(map_id: int, i: int) -> Vector3:
	var center: Vector3 = _def(map_id)["hunter_spawn"]
	return center + Vector3((i % 3) * 1.5 - 1.5, 0, floori(i / 3.0) * 1.5)


static func _free(occupied: Array, pos: Vector2, radius: float) -> bool:
	for o in occupied:
		if o is Rect2:
			if (o as Rect2).grow(radius + 0.3).has_point(pos):
				return false
			continue
		var op: Vector2 = o[0]
		var orad: float = o[1]
		if pos.distance_to(op) < radius + orad + 0.4:
			return false
	return true


static func _environment(map: Node3D, d: Dictionary) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = d["sky_top"]
	sky_mat.sky_horizon_color = d["sky_horizon"]
	sky_mat.ground_horizon_color = d["sky_horizon"]
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	map.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = d["sun_rot"]
	sun.light_color = d["sun_color"]
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	map.add_child(sun)


## Subtle world-space grain so walls and floors aren't flat colour.
static func _surface_material(color: Color) -> Material:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08
		noise.fractal_octaves = 3
		var ramp := Gradient.new() # squeeze the noise into a narrow, light range
		ramp.set_color(0, Color(0.86, 0.86, 0.86))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		var tex := NoiseTexture2D.new()
		tex.noise = noise
		tex.color_ramp = ramp
		tex.seamless = true
		tex.width = 256
		tex.height = 256
		_grain = tex
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = _grain
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.3, 0.3, 0.3)
	mat.roughness = 0.9
	return mat


static func _solid(map: Node3D, center: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _surface_material(color)
	body.add_child(mi)
	map.add_child(body)


static func _floor_tint(map: Node3D, rect: Rect2, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(rect.size.x, 0.02, rect.size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _surface_material(color)
	mi.position = Vector3(rect.get_center().x, 0.01, rect.get_center().y)
	map.add_child(mi)


## A world prop that prop players can copy (and hunters get punished for shooting).
static func _decoy(map: Node3D, id: int, pos: Vector3, yaw: float, index: int) -> void:
	var s := PropLibrary.size(id)
	var body := StaticBody3D.new()
	body.name = "Decoy%d" % index
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	body.set_meta("prop_id", id)
	body.add_to_group("decoy")
	var cs := CollisionShape3D.new()
	cs.shape = PropLibrary.shape(id)
	cs.position.y = s.y * 0.5
	body.add_child(cs)
	body.add_child(PropLibrary.make_visual(id))
	map.add_child(body)
