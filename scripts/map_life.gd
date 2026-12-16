class_name MapLife
extends Node3D
## Scenery that moves (1.22.0): wind in leaves, hedges and grass, the pond, the washing line, wall clocks,
## ceiling fans, the cinema screen and blinking server lights. Only scenery moves: nothing here is a prop,
## with one exception, the rubber ducks on the pond, where look-alikes, fake props and players disguised
## as a duck all float by the same formula (bob()), so a duck's movement never gives anybody away.

const WIND := """
vec3 wind(vec3 p, float k) {
	float g = sin(TIME * 0.8 + p.x * 0.31 + p.z * 0.23) * 0.6 + sin(TIME * 0.37 + p.x * 0.11) * 0.4;
	float f = sin(TIME * 2.6 + p.x * 1.9 + p.z * 1.4 + p.y * 1.1);
	return vec3(0.65 * g + 0.22 * f, 0.06 * f, 0.4 * g - 0.25 * f) * k;
}
"""
const LEAF := """
shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float snow = 0.0;
varying vec3 wp; varying vec3 wn;
%s
void vertex() {
	wp = VERTEX; wn = NORMAL;
	VERTEX += wind(VERTEX, 0.085 * COLOR.a); // leaves are built in map coordinates; a = how freely they move
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	vec3 b = abs(normalize(wn)); b /= b.x + b.y + b.z;
	vec3 t = texture(tex, wp.zy * 0.42).rgb * b.x + texture(tex, wp.xz * 0.42).rgb * b.y + texture(tex, wp.xy * 0.42).rgb * b.z;
	float white = snow * smoothstep(0.25, 0.65, normalize(wn).y + (t.r - 0.6) * 0.5);
	ALBEDO = mix(COLOR.rgb * t * 1.4, vec3(0.86, 0.9, 0.95), white);
	ROUGHNESS = 0.95; SPECULAR = 0.12;
	BACKLIGHT = COLOR.rgb * 0.75 * (1.0 - white); // sun through the leaves
}
"""
const GRASS := """
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, shadows_disabled, diffuse_burley;
uniform sampler2D mask : source_color, filter_linear, repeat_disable;
uniform float reach; uniform float field;
uniform float snow = 0.0;
varying vec3 tone;
%s
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz;
	vec2 w = o + field * floor((CAMERA_POSITION_WORLD.xz - o) / field + 0.5); // the patch follows the camera
	vec4 m = textureLod(mask, (w + reach) / (reach * 2.0), 0.0);
	float far = distance(w, CAMERA_POSITION_WORLD.xz) / (field * 0.5);
	float k = step(0.9, m.a) * (1.0 - smoothstep(0.62, 0.98, far)) * step(abs(w.x), reach) * step(abs(w.y), reach);
	vec3 local = VERTEX - MODEL_MATRIX[3].xyz;
	float tip = clamp(local.y / 0.07, 0.0, 1.0);
	float patches = 0.72 + 0.5 * sin(w.x * 0.9 + sin(w.y * 0.7) * 2.0) * sin(w.y * 1.1 + w.x * 0.3);
	local *= k * clamp(patches, 0.45, 1.1);
	VERTEX = vec3(w.x, 0.02, w.y) + local + wind(vec3(w.x, 0.0, w.y), 0.03) * tip * k;
	tone = mix(m.rgb * mix(0.72, 1.3, tip), vec3(0.8, 0.85, 0.92), snow * smoothstep(0.3, 1.0, tip));
	NORMAL = normalize(vec3(0.0, 1.0, 0.0) + NORMAL * 0.15);
}
void fragment() { ALBEDO = tone; ROUGHNESS = 1.0; SPECULAR = 0.05; if (!FRONT_FACING) { NORMAL = -NORMAL; } }
"""
const HEDGE := """
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley;
// Small leaves on the faces of a hedge: pictures of them (Foliage.BOX), lying nearly flat on the green block.
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float snow = 0.0;
varying vec3 tone; varying float up;
%s
void vertex() {
	VERTEX += wind(VERTEX, 0.02) * (1.0 - UV.y);
	up = NORMAL.y;
	tone = pow(COLOR.rgb, vec3(2.2));
	UV = vec2(0.502, 0.502) + UV * 0.496;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 px = UV * vec2(textureSize(tex, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	float near = smoothstep(0.5, 1.25, length(VERTEX)); // leaves right at the camera dissolve: a prop beside a hedge sees past it
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	ALPHA = t.a * (1.0 + lod * 0.22) * step(grain, near);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float white = snow * smoothstep(0.35, 0.8, up + (t.g - 0.45) * 0.6);
	ALBEDO = mix(tone * t.rgb * 2.0, vec3(0.84, 0.88, 0.94), white);
	ROUGHNESS = 0.8; SPECULAR = 0.2;
	BACKLIGHT = tone * t.rgb * (1.0 - white);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""
const CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 tint : source_color;
uniform float height;
%s
void vertex() {
	float hang = 0.5 - VERTEX.y / height; // 0 at the line, 1 at the hem
	vec3 p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float g = wind(p, 1.0).z + 0.25;
	VERTEX.z += (g * 0.3 + sin(TIME * 3.1 + VERTEX.x * 9.0 + hang * 4.0 + p.x * 2.0) * 0.03) * hang;
	VERTEX.y += abs(g) * 0.05 * hang;
}
void fragment() { ALBEDO = tint; ROUGHNESS = 0.95; SPECULAR = 0.1; BACKLIGHT = tint * 0.3; if (!FRONT_FACING) { NORMAL = -NORMAL; } }
"""
const WATER := """
shader_type spatial;
render_mode world_vertex_coords, diffuse_burley;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float rain = 0.0; uniform float ice = 0.0;
uniform vec4 box; // centre x, centre z, half width, half depth
uniform vec3 ducks[24]; uniform int duck_count = 0; // x, z, how strong its rings are
varying vec3 wp;
void vertex() { wp = VERTEX; }
float h(vec2 p) {
	return texture(noise, p * 0.13 + vec2(TIME * 0.011, TIME * 0.007)).r + texture(noise, p * 0.21 - vec2(TIME * 0.009, -TIME * 0.013)).r * 0.7
		+ texture(noise, p * 0.6 + vec2(-TIME * 0.02, TIME * 0.016)).r * 0.2;
}
float drop(vec2 p) { // rings where rain lands
	vec2 c = floor(p); vec2 f = fract(p) - 0.5;
	float r = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5);
	float t = fract(TIME * 1.3 + r);
	float d = length(f - (vec2(fract(r * 57.0), fract(r * 91.0)) - 0.5) * 0.4);
	return sin((d - t * 0.45) * 60.0) * smoothstep(0.06, 0.0, abs(d - t * 0.45)) * (1.0 - t);
}
void fragment() {
	vec2 p = wp.xz; float e = 0.06;
	float a = h(p); vec2 g = vec2(h(p + vec2(e, 0.0)) - a, h(p + vec2(0.0, e)) - a) / e;
	if (rain > 0.0) { float r0 = drop(p * 2.2); g += vec2(drop((p + vec2(e, 0.0)) * 2.2) - r0, drop((p + vec2(0.0, e)) * 2.2) - r0) * 1.5 * rain; }
	vec2 rings = vec2(0.0); // round everything that bobs
	for (int i = 0; i < duck_count; i++) {
		vec2 to = p - ducks[i].xy; float d = length(to);
		if (d < 1.5) { rings += to / max(d, 0.01) * cos(d * 34.0 - TIME * 5.0) * smoothstep(0.1, 0.2, d) * pow(1.0 - d / 1.5, 2.0) * ducks[i].z; }
	}
	g += rings * 0.9 * (1.0 - ice);
	vec3 n = normalize(vec3(-g.x * 0.2, 1.0, -g.y * 0.2));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), ice * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 q = box.zw - abs(p - box.xy);
	float rim = min(q.x, q.y) + (a - 0.85) * 0.22;
	float edge = smoothstep(0.0, 1.3, rim); // shallow at the rim, deep in the middle
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 deep = mix(vec3(0.10, 0.20, 0.17), vec3(0.015, 0.075, 0.095), edge);
	deep += vec3(0.05, 0.09, 0.08) * smoothstep(1.05, 1.35, a);
	deep = mix(deep, vec3(0.62, 0.72, 0.78), ice * 0.75);
	// clear water over pebbles along the rim, seen a little bent by the ripples
	vec2 bed = p + g * 0.02;
	float stone = texture(noise, bed * 1.7).r * 0.6 + texture(noise, bed * 4.3).r * 0.4;
	vec3 pebbles = mix(vec3(0.07, 0.065, 0.045), vec3(0.3, 0.27, 0.2), smoothstep(0.3, 0.7, stone));
	float caustic = smoothstep(0.82, 1.0, 1.0 - abs(texture(noise, p * 0.9 + vec2(TIME * 0.03, 0.0)).r - texture(noise, p * 0.9 - vec2(0.0, TIME * 0.026)).r) * 2.2);
	pebbles += vec3(0.1, 0.11, 0.08) * caustic;
	deep = mix(deep, pebbles, (1.0 - smoothstep(0.1, 0.75, rim)) * 0.85 * (1.0 - ice));
	// foam lapping at the stones
	float lap = 0.015 + 0.03 * sin(TIME * 0.9 + (p.x + p.y) * 1.3);
	float froth = texture(noise, p * 2.6 + g * 0.05 + vec2(TIME * 0.02)).r;
	float foam = smoothstep(lap + 0.05, lap - 0.04, rim + (froth - 0.5) * 0.3) * smoothstep(0.35, 0.6, froth);
	foam += smoothstep(0.02, 0.0, abs(rim - lap * 2.6 - (froth - 0.5) * 0.12)) * 0.35;
	foam = clamp(foam, 0.0, 1.0) * (1.0 - ice);
	ALBEDO = mix(mix(deep, vec3(0.35, 0.5, 0.62), f * 0.35), vec3(0.5, 0.56, 0.58), foam * 0.75);
	ROUGHNESS = mix(mix(0.06, 0.28, ice), 0.8, foam); SPECULAR = 0.6; METALLIC = 0.0;
}
"""
const PAD := """
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_burley;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	VERTEX.y += sin(TIME * 1.3 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * 0.006 + 0.004;
	VERTEX.xz += vec2(sin(TIME * 0.4 + c.x * 3.0), cos(TIME * 0.33 + c.z * 2.0)) * 0.03;
}
void fragment() { ALBEDO = vec3(0.07, 0.2, 0.06) * (0.8 + 0.5 * length(UV - 0.5)); ROUGHNESS = 0.5; SPECULAR = 0.35; }
"""
const FAN := """
shader_type spatial;
uniform vec3 tint : source_color; uniform float speed = 2.4;
void vertex() {
	float a = TIME * speed; mat2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz; NORMAL.xz = r * NORMAL.xz;
}
void fragment() { ALBEDO = tint; ROUGHNESS = 0.6; }
"""
const FILM := """
shader_type spatial;
render_mode unshaded;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
float h1(float x) { return fract(sin(x * 91.7) * 4375.5); }
void fragment() { // an old film nobody is watching: hills, a moving sky, a new scene every few seconds
	float shot = floor(TIME / 5.0); float t = fract(TIME / 5.0) * 5.0;
	vec2 uv = UV; float hue = h1(shot);
	vec3 sky = mix(vec3(0.25, 0.4, 0.75), vec3(0.95, 0.55, 0.3), hue);
	vec3 land = mix(vec3(0.08, 0.2, 0.12), vec3(0.2, 0.1, 0.16), h1(shot + 3.0));
	float pan = uv.x + t * mix(-0.05, 0.05, h1(shot + 9.0)) + shot;
	float hill = 0.45 + texture(noise, vec2(pan * 0.35, 0.3)).r * 0.5;
	float near = 0.75 + texture(noise, vec2(pan * 0.9, 0.7)).r * 0.3;
	vec3 c = mix(sky * (1.15 - uv.y * 0.6), land * 1.7, smoothstep(hill, hill + 0.01, uv.y));
	c = mix(c, land * 0.5, smoothstep(near, near + 0.01, uv.y));
	c += vec3(1.0, 0.95, 0.8) * smoothstep(0.07, 0.06, distance(uv * vec2(1.75, 1.0), vec2(1.2, 0.28)));
	c *= 0.9 + 0.1 * sin(TIME * 23.0) * sin(TIME * 7.0);
	c = pow(max(c, vec3(0.0)), vec3(1.9)); // (the colours above are picked as seen on a screen)
	ALBEDO = c * smoothstep(0.0, 0.25, t) * smoothstep(5.0, 4.8, t) * step(0.08, uv.y) * step(uv.y, 0.92);
}
"""
const BLINK := """
shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color;
varying float seed;
void vertex() { seed = fract(sin(dot(floor(MODEL_MATRIX[3].xyz * 50.0), vec3(12.98, 78.2, 37.7))) * 437.5); }
void fragment() {
	float s = floor(TIME * (2.0 + seed * 5.0)); float on = step(0.35, fract(sin(s * 12.3 + seed * 100.0) * 43.7));
	ALBEDO = tint * mix(0.12, 1.7, max(on, step(0.75, seed)));
}
"""
## Rooms with a ceiling fan, per map: [room names, blade length, blades, turns speed, colour]
const FANS := {
	0: [["Break room", "Rec room", "Meeting room"], 0.75, 3, 3.2, Color(0.72, 0.74, 0.76)],
	1: [["Lounge", "Library", "Break room"], 0.7, 4, 2.6, Color(0.5, 0.36, 0.24)],
	2: [["Living room", "Family room", "Den", "Kitchen"], 0.62, 5, 2.4, Color(0.46, 0.31, 0.2)],
	3: [["Bakery & deli"], 0.8, 3, 3.0, Color(0.72, 0.74, 0.76)],
	5: [["Library", "Staff room", "Classroom A", "Classroom B"], 0.72, 3, 3.4, Color(0.85, 0.86, 0.86)],
}
const FIELD := 22.0 # metres across the patch of blades that follows the camera

static var _pond := Rect2()
static var _rings := {} # where something bobbed -> when (seconds); one that swims leaves a wake
var _water_mat: ShaderMaterial

var notes: Array = [] # the papers on the boards (MapBoards): [mesh, middle, out of the wall, half width]
var _hands: Array = [] # [node, 0 hour / 1 minute / 2 second]
var _ducks: Array = [] # [visual, body, rest position]
var _last_second := -1


static func quiet() -> bool:
	return DisplayServer.get_name() == "headless" or PropLibrary._bare_visuals()


## Material for tree crowns and bushes (Foliage).
static func leaf_material() -> Material:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("leaf", LEAF % WIND)
	if Materials.quality() >= Materials.QUALITY_MEDIUM:
		m.set_shader_parameter("tex", Materials._surface_texture("grass"))
	return m


## Where a duck floats on the pond at this spot and moment; nothing anywhere else.
static func bob(at: Vector3) -> Transform3D:
	if at.y > 0.2 or not _pond.has_point(Vector2(at.x, at.z)):
		return Transform3D.IDENTITY
	var t := Time.get_ticks_msec() * 0.001
	_rings[Vector2i(roundi(at.x * 12.0), roundi(at.z * 12.0))] = t # the water makes rings round whatever bobs
	var a := t * 1.35 + at.x * 1.7 + at.z * 1.3
	return Transform3D(Basis.from_euler(Vector3(sin(a * 0.83) * 0.035, sin(a * 0.31) * 0.05, cos(a) * 0.045)),
		Vector3(0, 0.02 + sin(a) * 0.014, 0))


static func of(map: Node3D) -> MapLife:
	return map.get_node_or_null("Life") as MapLife


## First step of a map build: the node that the clocks, fans and washing are hung on.
static func begin(map: Node3D, map_id: int) -> void:
	_pond = Rect2(16.2, 22.2, 9.6, 5.6) if map_id == 4 else Rect2()
	_rings.clear()
	if quiet():
		return
	var life := MapLife.new()
	life.name = "Life"
	map.add_child(life)
	MapRooms.begin(life)


## Last step: everything that needs the finished map.
static func finish(map: Node3D, d: Dictionary, map_id: int) -> void:
	var life := of(map)
	if life == null:
		return
	if Materials.quality() >= Materials.QUALITY_MEDIUM:
		life._grass(MapGround.of(map, d))
		life._hedges(map)
	if FANS.has(map_id):
		life._fans(map, d, FANS[map_id])
	MapRooms.of(map).finish(map, map_id)
	if map_id != 4:
		return
	life._water()
	var duck := PropLibrary.id_of("Rubber Duck")
	var all: Array = map.get_children()
	for group in ["ShelfStock", "SetDressing"]:
		var g := map.get_node_or_null(group)
		if g:
			all.append_array(g.get_children())
	for n: Node in all:
		if int(n.get_meta("prop_id", n.get_meta("look_id", -1))) == duck and _pond.has_point(Vector2(n.position.x, n.position.z)):
			var v := n.get_node_or_null("Visual") as Node3D
			if v:
				life._ducks.append([v, n, v.position])


func _process(_delta: float) -> void:
	if _water_mat != null and not _rings.is_empty():
		var now := Time.get_ticks_msec() * 0.001
		var list := PackedVector3Array()
		for k: Vector2i in _rings.keys():
			var left := 1.0 - (now - float(_rings[k])) / 0.6
			if left <= 0.0:
				_rings.erase(k)
			elif list.size() < 24:
				list.append(Vector3(k.x / 12.0, k.y / 12.0, left))
		_water_mat.set_shader_parameter("duck_count", list.size())
		list.resize(24)
		_water_mat.set_shader_parameter("ducks", list)
	for k: Array in _ducks:
		if is_instance_valid(k[0]) and is_instance_valid(k[1]):
			var v := k[0] as Node3D
			var b := bob((k[1] as Node3D).global_position)
			v.position = (k[2] as Vector3) + b.origin
			if absf(v.rotation.x) + absf(v.rotation.z) < 0.2: # a blast is rocking it: leave that alone
				v.basis = b.basis
	if _hands.is_empty():
		return
	var now := Time.get_time_dict_from_system()
	var sec := int(now["second"])
	if sec == _last_second:
		return
	_last_second = sec
	var minute := float(now["minute"]) + sec / 60.0
	var turn := [(float(int(now["hour"]) % 12) + minute / 60.0) / 12.0, minute / 60.0, sec / 60.0]
	for h: Array in _hands:
		(h[0] as Node3D).rotation.z = -float(turn[h[1]]) * TAU


# ---------------------------------------------------------------- grass and hedges

func _grass(ground: Dictionary) -> void:
	var img: Image = ground["grass"]
	if img.is_invisible():
		return
	var high := Materials.quality() >= Materials.QUALITY_HIGH
	var side := 175 if high else 115
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft(5 if high else 4)
	mm.instance_count = side * side
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var step := FIELD / float(side)
	for i in side * side:
		var p := Vector3((float(i % side) + rng.randf()) * step, 0, (float(i / side) + rng.randf()) * step)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.75, 1.2), p))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Grass"
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("grass", GRASS % WIND)
	m.set_shader_parameter("mask", ImageTexture.create_from_image(img))
	m.set_shader_parameter("reach", float(ground["half"]))
	m.set_shader_parameter("field", FIELD)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r := float(ground["half"])
	mi.custom_aabb = AABB(Vector3(-r, -1, -r), Vector3(r * 2, 2, r * 2))
	add_child(mi)


## A few short blades (7 cm: too low to hide any prop).
static func _tuft(blades: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in blades:
		var a := TAU * float(i) / float(blades) + rng.randf() * 0.8
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.0095
		var foot := out * rng.randf_range(0.01, 0.06)
		var tip := foot + out * rng.randf_range(0.015, 0.035) + Vector3(0, rng.randf_range(0.045, 0.07), 0)
		for v: Vector3 in [foot - side, foot + side, tip]:
			st.set_normal(out)
			st.add_vertex(v)
	return st.commit()


## Small leaves all over every hedge, a few centimetres proud of it, so the green boxes read as hedges.
func _hedges(map: Node3D) -> void:
	var high := Materials.quality() >= Materials.QUALITY_HIGH
	var per_m2 := 36.0 if high else 28.0
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.33
	mesh.orientation = PlaneMesh.FACE_Y
	var mat := ShaderMaterial.new()
	mat.shader = Fx.shader("hedge", HEDGE % WIND)
	mat.set_shader_parameter("tex", Materials._surface_texture("leaves"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var lim := 31.0
	var boxes: Array = [] # [AABB, colour]
	for c in map.get_children():
		var mi: MeshInstance3D = null
		if c is StaticBody3D:
			for k in c.get_children():
				if k is MeshInstance3D:
					mi = k
		elif c is MeshInstance3D:
			mi = c
		if mi == null or not (mi.mesh is BoxMesh) or mi.material_override == null or mi.material_override.resource_name != "mat_grass":
			continue
		var size := (mi.mesh as BoxMesh).size
		if size.y < 0.35 or (c as Node3D).position.y + size.y * 0.5 < 0.2 or (c as Node3D).rotation != Vector3.ZERO or minf(size.x, size.z) < 0.2:
			continue
		boxes.append([AABB((c as Node3D).position - size * 0.5, size), (mi.material_override as StandardMaterial3D).albedo_color])
	var total := 0
	for b: Array in boxes:
		var box: AABB = b[0]
		for f: Array in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
				[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
				[Vector3.UP, Vector3.RIGHT, Vector3.BACK]]:
			var n: Vector3 = f[0]
			var mid := box.get_center() + n * (box.size * 0.5).dot(n.abs())
			if absf(mid.x) > lim or absf(mid.z) > lim or (absf(mid.x) > lim - 1.6 and n.x * mid.x > 0.0) or (absf(mid.z) > lim - 1.6 and n.z * mid.z > 0.0):
				continue # the far side of the map edge: nobody gets there
			total += _leaf_face(rng, mesh, mat, mid, n, f[1], f[2], box.size, b[1], per_m2, 62.0 if high else 40.0)
	if total > 0:
		print("[PH] hedges: %d leaves on %d hedges" % [total, boxes.size()])


func _leaf_face(rng: RandomNumberGenerator, mesh: Mesh, mat: Material, mid: Vector3, n: Vector3, u: Vector3, v: Vector3,
		size: Vector3, col: Color, per_m2: float, seen: float) -> int:
	var w := size.dot(u)
	var h := size.dot(v)
	var parts := maxi(1, ceili(w / 10.0)) # pieces short enough to be skipped when out of view
	var pw := w / parts
	var count := mini(int(pw * h * per_m2), 2600)
	if count < 4:
		return 0
	var face := Basis(u, n, u.cross(n))
	for part in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = count
		var centre := mid + u * (-w * 0.5 + pw * (part + 0.5))
		for i in count:
			var p := u * rng.randf_range(-0.5, 0.5) * pw + v * rng.randf_range(-0.5, 0.5) * h + n * rng.randf_range(0.012, 0.034)
			var lean := Basis.from_euler(Vector3(rng.randf_range(-0.13, 0.13), 0, rng.randf_range(-0.13, 0.13))) * Basis(Vector3.UP, rng.randf() * TAU)
			mm.set_instance_transform(i, Transform3D(face * lean * rng.randf_range(0.8, 1.2), p))
			mm.set_instance_color(i, col.lerp(Color(0.45, 0.5, 0.15), rng.randf_range(0.0, 0.1)) * rng.randf_range(0.93, 1.07))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.position = centre
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = seen
		add_child(mi)
	return count * parts


# ------------------------------------------------------------------------ the pond

## (1.35.1) The pond's water for any still sheet a map lays down as "water" (the Sawmill's creek, the Manor's flooded
## crypt): ripples, pebbles and foam along its edge. They used to be a flat painted box.
static func still_water(rect: Rect2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "mat_water" # footsteps and bullet marks ask for it
	m.shader = Fx.shader("water", WATER)
	m.set_shader_parameter("noise", MapSky.noise_tex())
	var c := rect.get_center()
	m.set_shader_parameter("box", Vector4(c.x, c.y, rect.size.x * 0.5, rect.size.y * 0.5))
	return m


func _water() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Pond"
	var pm := PlaneMesh.new()
	pm.size = _pond.size + Vector2(0.3, 0.3)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("water", WATER)
	m.set_shader_parameter("noise", MapSky.noise_tex())
	var c := _pond.get_center()
	m.set_shader_parameter("box", Vector4(c.x, c.y, _pond.size.x * 0.5, _pond.size.y * 0.5))
	mi.material_override = m
	mi.position = Vector3(c.x, 0.046, c.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_water_mat = m
	if Materials.quality() >= Materials.QUALITY_MEDIUM: # trees and hedge mirrored in it, taken once
		var p := ReflectionProbe.new()
		p.name = "PondMirror"
		p.size = Vector3(_pond.size.x + 0.4, 1.2, _pond.size.y + 0.4)
		p.position = Vector3(c.x, 0.5, c.y)
		p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.cull_mask = 1 | MapLight.SWAYING
		p.max_distance = 90.0
		p.blend_distance = 0.0
		add_child(p)
	var pad := ShaderMaterial.new()
	pad.shader = Fx.shader("pad", PAD)
	var mesh := _pad_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for p: Vector2 in [Vector2(17.4, 24.4), Vector2(17.9, 24.7), Vector2(18.6, 26.2), Vector2(18.2, 26.6), Vector2(19.1, 26.4),
			Vector2(23.4, 25.9), Vector2(24.5, 23.2), Vector2(24.9, 23.6), Vector2(25.2, 26.8), Vector2(24.8, 27.1), Vector2(19.7, 23.1)]:
		var l := MeshInstance3D.new()
		l.mesh = mesh
		l.material_override = pad
		l.position = Vector3(p.x, 0.056, p.y)
		l.rotation.y = rng.randf() * TAU
		l.scale = Vector3.ONE * rng.randf_range(0.7, 1.2)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(l)


## A round lily pad with its notch.
static func _pad_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(0.25 + (TAU - 0.5) * float(i) / 14.0), Vector2.from_angle(0.25 + (TAU - 0.5) * float(i + 1) / 14.0)]:
			st.set_normal(Vector3.UP)
			st.set_uv(v * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(v.x, 0, v.y) * 0.21)
	return st.commit()


# ------------------------------------------------------------------------ hung on the map while it is built

## Hands for a wall clock, showing the real time, with a second hand that ticks.
func clock(centre: Vector3, out: Vector3, radius: float) -> void:
	var hub := Node3D.new()
	hub.basis = Basis.looking_at(-out, Vector3.UP)
	hub.position = centre
	add_child(hub)
	var ink := Color(0.14, 0.15, 0.17)
	for h: Array in [[0, 0.5, 0.032, 0.062, ink], [1, 0.74, 0.024, 0.068, ink], [2, 0.78, 0.01, 0.074, Color(0.75, 0.12, 0.1)]]:
		var pivot := Node3D.new()
		var long := radius * float(h[1])
		var mi := _box(Vector3(float(h[2]), long, 0.006), PropLibrary.color_material(h[4]))
		mi.position = Vector3(0, long * 0.42, float(h[3]))
		pivot.add_child(mi)
		hub.add_child(pivot)
		_hands.append([pivot, int(h[0])])


static func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A status light that flickers like a busy server's.
func blink(centre: Vector3, size: Vector3, colour: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("blink", BLINK)
	m.set_shader_parameter("tint", colour)
	var mi := _box(size, m)
	mi.position = centre
	add_child(mi)


## Washing on a line. `size` as in the map's panel list (thin along z).
func cloth(centre: Vector3, size: Vector3, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(size.x, size.y)
	pm.subdivide_width = 5
	pm.subdivide_depth = 7
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("cloth", CLOTH % WIND)
	m.set_shader_parameter("tint", colour)
	m.set_shader_parameter("height", size.y)
	mi.material_override = m
	mi.layers = MapLight.SWAYING
	mi.position = centre
	add_child(mi)


## A film running on a screen that faces `out`.
func film(centre: Vector3, size: Vector2, out: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("film", FILM)
	m.set_shader_parameter("noise", MapSky.noise_tex())
	mi.material_override = m
	mi.position = centre + out * 0.015
	mi.basis = Basis.looking_at(-out, Vector3.UP)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## One fan per listed room, as near its middle as the lamps, signs and beams allow.
func _fans(map: Node3D, d: Dictionary, spec: Array) -> void:
	var lamps: Array[Vector3] = []
	var tops: Array[float] = []
	for l: Array in d.get("ceiling_lights", []):
		lamps.append(l[0])
		tops.append((l[0] as Vector3).y)
	for l: Array in d.get("hang_lights", []):
		lamps.append(l[0])
		tops.append(float(l[4]) if l.size() > 4 else 4.1)
	var things: Array[AABB] = [] # whatever hangs at blade height
	for c in map.get_children():
		var mi := c as MeshInstance3D
		if mi == null and c is StaticBody3D:
			for k in c.get_children():
				if k is MeshInstance3D:
					mi = k
		if mi and mi.mesh and (c as Node3D).position.y > 1.2:
			things.append((c as Node3D).transform * mi.get_aabb() if c == mi else (c as Node3D).transform * (mi.transform * mi.get_aabb()))
	var r := float(spec[1])
	var placed := 0
	for room: Array in d.get("room_names", []):
		if not (spec[0] as Array).has(room[1]):
			continue
		var rect: Rect2 = room[0]
		var floor_y := maxf(float(room[2]), 0.0)
		var ceiling := 0.0
		for i in lamps.size():
			if rect.has_point(Vector2(lamps[i].x, lamps[i].z)) and lamps[i].y > floor_y + 1.5 and lamps[i].y < float(room[3]):
				ceiling = maxf(ceiling, tops[i])
		if ceiling <= 0.0:
			continue
		var best := Vector2.INF
		for ix in range(1, 12):
			for iz in range(1, 12):
				var p := rect.position + rect.size * Vector2(ix, iz) / 12.0
				var inner := rect.grow(-r - 0.25)
				if not inner.has_point(p) or p.distance_to(rect.get_center()) > best.distance_to(rect.get_center()):
					continue
				var y := ceiling - 0.42
				var zone := AABB(Vector3(p.x - r - 0.1, y - 0.12, p.y - r - 0.1), Vector3(r * 2 + 0.2, 0.24, r * 2 + 0.2))
				var free := true
				for l in lamps:
					if absf(l.y - y) < 1.2 and Vector2(l.x, l.z).distance_to(p) < r + 0.45:
						free = false
				for t in things:
					if free and t.intersects(zone):
						free = false
				if free:
					best = p
		if best != Vector2.INF:
			fan(Vector3(best.x, ceiling - 0.42, best.y), ceiling, r, int(spec[2]), float(spec[3]), spec[4])
			placed += 1
	print("[PH] ceiling fans: %d" % placed)


## A ceiling fan: rod, motor and turning blades. `r` = blade length.
func fan(at: Vector3, ceiling: float, r: float, blades: int, speed: float, colour: Color) -> void:
	var body := PropLibrary.color_material(Color(0.22, 0.22, 0.24))
	for part: Array in [[0.02, maxf(ceiling - at.y, 0.05), (ceiling - at.y) * 0.5], [0.11, 0.12, 0.0]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = part[0]
		cm.bottom_radius = part[0]
		cm.height = part[1]
		cm.radial_segments = 14
		mi.mesh = cm
		mi.material_override = body
		mi.position = at + Vector3(0, part[2], 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(r - 0.1, 0.012, 0.13)
	for i in blades:
		st.append_from(box, 0, Transform3D(Basis(Vector3.UP, TAU * float(i) / float(blades)), Vector3.ZERO)
			* Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.1 + (r - 0.1) * 0.5, 0, 0)))
	var turning := MeshInstance3D.new()
	turning.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("fan", FAN)
	m.set_shader_parameter("tint", colour)
	m.set_shader_parameter("speed", speed)
	turning.material_override = m
	turning.position = at
	turning.custom_aabb = AABB(Vector3(-r, -0.2, -r), Vector3(r * 2, 0.4, r * 2))
	turning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # a turning shadow looks like somebody moving
	add_child(turning)


## Snow on leaves, hedges and grass; rings or ice on the pond.
static func weather(map: Node3D, kind: int, night: bool) -> void:
	var snow := 1.0 if kind == PH.WEATHER_SNOW else 0.0
	var fill := 0.0 if Materials.quality() < Materials.QUALITY_MEDIUM else (0.02 if night else 0.4)
	var mirror := map.find_child("PondMirror", true, false) as ReflectionProbe
	if mirror: # moving it takes the picture again
		mirror.position.y = 0.5 + 0.01 * (kind + 1)
	for n: Node in map.find_children("*", "GeometryInstance3D", true, false):
		var m := (n as GeometryInstance3D).material_override as ShaderMaterial
		if m == null:
			continue
		if n.name == "Pond":
			m.set_shader_parameter("rain", 1.0 if kind == PH.WEATHER_RAIN else 0.0)
			m.set_shader_parameter("ice", snow)
		elif n.name != "CloudDome":
			m.set_shader_parameter("snow", snow)
			m.set_shader_parameter("fill", fill)
