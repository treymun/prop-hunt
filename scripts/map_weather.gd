class_name MapWeather
extends Node3D
## What rain, snow and night do to a map (1.22.0).
##  - `dress`: wet, shiny ground with puddles, or snow lying on everything under the open sky. These are a
##    few big decals cut to shape by MapGround's "open sky" picture, so nothing is wet or white indoors.
##    They go by place, not by object: a fake prop and a player in the same spot always look the same.
##    The same on every graphics setting. Hunters and guns stay out of it (see `dry`).
##  - `particles`: the streaks or flakes around the local camera (game.gd moves them and adds the roof map).
##  - splashes: little rings where drops land, found with a few rays a frame. Never on a prop, real or fake.
##  - in snow: loose snow drifting over the ground, and hunters leave prints that fill up again. Props
##    leave none: a disguise that gave itself away by its tracks would be a new rule.
##  - `lamps`: soft light cones and halos under the outdoor lamps at night.

const SNOW_LAMP := 0.4 # outdoor lamps on lying snow at night
const SNOW_DEPTH := 3.5 # snow lies on things up to this high above the ground (roofs have their own)
const SPLASHES := [50, 110, 170] # rings at once on Low, Medium, High
const SPLASH_TIME := 0.3
const SPLASH_REACH := 9.0
const RAIN_DROPS := 2800 # in the air at once. The same on every setting (1.28.0): they hide people far away a little, and Low saw
const SNOW_FLAKES := 4600 # through a snowfall that had less than half of them

const FALL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, blend_mix;
uniform vec4 tint : source_color; uniform float width = 0.007; uniform float len = 0.5; uniform bool flake = false;
varying float fade;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 to = CAMERA_POSITION_WORLD - c; float dist = length(to);
	float px = dist * 1.3 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1] * -0.5 * -1.0); // metres per pixel there
	px = abs(px);
	vec3 up = flake ? normalize(INV_VIEW_MATRIX[1].xyz) : normalize(vec3(0.05, 1.0, 0.03));
	vec3 side = normalize(cross(up, to));
	float w = width * size; float real = w;
	w = max(w, px * (flake ? 0.9 : 0.6)); // never thinner than a pixel: fainter instead, or it crawls
	fade = min(1.0, real / w) * smoothstep(flake ? 0.3 : 0.6, flake ? 1.0 : 2.2, dist);
	vec3 p = c + side * VERTEX.x * 2.0 * w + up * VERTEX.y * 2.0 * (flake ? w : len * size * 0.5);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = flake ? smoothstep(1.0, 0.25, length(q)) : (1.0 - q.x * q.x) * smoothstep(1.0, 0.3, abs(q.y)) * mix(1.0, 0.55, UV.y);
	ALBEDO = tint.rgb; ALPHA = tint.a * a * fade;
}
"""

## Loose snow sliding over the ground: a thin sheet just above it, cut to where the sky is open.
const DRIFT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D open : repeat_disable, filter_linear;
uniform vec4 tint : source_color; uniform float reach = 30.0; uniform float shift = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; vec2 wind = normalize(vec2(1.0, 0.35)); vec2 across = vec2(-wind.y, wind.x);
	vec2 q = vec2(dot(p, wind), dot(p, across)); float t = TIME * 2.1 + shift * 37.0;
	q.y += sin(q.x * 0.35 + t * 0.3) * 0.5;
	float band = texture(noise, vec2((q.x - t * 0.8) * 0.02, q.y * 0.05 + shift)).r; // gusts
	float wisp = texture(noise, vec2((q.x - t) * 0.07, q.y * 0.55 + shift)).r * 0.65 + texture(noise, vec2((q.x - t * 1.3) * 0.19, q.y * 1.5)).r * 0.35;
	float a = smoothstep(0.52, 0.85, wisp) * smoothstep(0.42, 0.68, band);
	float sky = texture(open, p / (reach * 2.0) + 0.5).r;
	float far = length(wp - CAMERA_POSITION_WORLD);
	ALBEDO = tint.rgb; ALPHA = a * tint.a * smoothstep(0.6, 1.0, sky) * smoothstep(0.6, 2.5, far) * smoothstep(45.0, 25.0, far);
}
"""

## A boot print: darkens what it lies on, with a lighter rim, and fills up again.
const PRINT := """
shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float now = 0.0; uniform float life = 30.0;
varying float k;
void vertex() {
	k = (now - INSTANCE_CUSTOM.x - INSTANCE_CUSTOM.z) / life;
	if (k > 1.0 || k < 0.0) { VERTEX = vec3(0.0); }
	// paths and mats are drawn up to 6 cm above the ground that feet stand on: pull the print towards the
	// camera until it is on top of them (it stays at the same place on the screen)
	float high = CAMERA_POSITION_WORLD.y - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * (1.0 - clamp(0.06 / max(high, 0.01), 0.0, 0.25));
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
float blob(vec2 p, vec2 c, vec2 r) { return length((p - c) / r) - 1.0; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = min(blob(p, vec2(0.06, -0.3), vec2(0.62, 0.52)), blob(p, vec2(0.0, 0.58), vec2(0.46, 0.3))); // sole and heel
	d = min(d, max(abs(p.x) - 0.34, abs(p.y - 0.25) - 0.25));
	float tread = 0.9 + 0.1 * step(0.5, fract(p.y * 5.0));
	float inside = smoothstep(0.08, -0.16, d); float rim = smoothstep(0.34, 0.1, d) * (1.0 - inside);
	float there = (1.0 - smoothstep(0.35, 1.0, k)) * smoothstep(26.0, 12.0, length(VERTEX));
	vec3 hole = vec3(0.5, 0.59, 0.74) * tread;
	ALBEDO = mix(vec3(1.0), mix(vec3(1.0 + rim * 0.1), hole, inside), there);
}
"""

const SPLASH := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color; uniform float now = 0.0; uniform float life = 0.3;
varying float k; varying float kind;
void vertex() {
	k = (now - INSTANCE_CUSTOM.x - INSTANCE_CUSTOM.z) / life; kind = UV2.x;
	float r = INSTANCE_CUSTOM.y * (kind < 0.5 ? mix(0.25, 1.0, sqrt(clamp(k, 0.0, 1.0))) : mix(0.5, 1.0, k));
	VERTEX.xz *= r; VERTEX.y *= INSTANCE_CUSTOM.y * 4.0 * k * (1.0 - k) * 1.6;
	if (k > 1.0 || k < 0.0) { VERTEX = vec3(0.0); }
}
void fragment() {
	float a;
	if (kind < 0.5) { float d = length(UV * 2.0 - 1.0); a = smoothstep(0.14, 0.0, abs(d - 0.84)) * 0.9; }
	else { vec2 c = vec2(UV.x * 2.0 - 1.0, UV.y); a = smoothstep(0.5, 0.0, abs(abs(c.x) - 0.75 + c.y * 0.35)) * (1.0 - c.y * 0.3) * 0.35; }
	ALBEDO = tint.rgb; ALPHA = tint.a * a * (1.0 - k);
}
"""

const BEAM := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color; uniform float strength = 0.1; uniform bool halo = false;
varying vec3 vn; varying vec3 vp;
void vertex() {
	if (halo) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
	vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float a;
	if (halo) { float d = length(UV * 2.0 - 1.0); a = pow(max(1.0 - d, 0.0), 2.6); }
	else {
		float edge = abs(dot(normalize(vn), normalize(-vp))); // soft sides
		a = pow(1.0 - UV.y * 2.0 < 0.0 ? 0.0 : 1.0 - UV.y * 2.0, 1.4) * smoothstep(0.0, 0.85, edge) * smoothstep(0.4, 1.6, -vp.z);
	}
	ALBEDO = tint.rgb * strength * a; ALPHA = 1.0;
}
"""

var _mm: MultiMesh = null
var _mat: ShaderMaterial = null
var _next := 0
var _due := 0.0
var _open: Image = null # in snow: where the sky is open, for the prints
var _half := 0.0
var _prints: MultiMesh = null
var _print_mat: ShaderMaterial = null
static var _here: MapWeather = null # the one on this screen


## Keeps snow and wet shine off hunters and guns: they would turn white under the sky and back indoors.
static func dry(node: Node) -> void:
	if node is VisualInstance3D and not (node is Light3D):
		(node as VisualInstance3D).layers = 2
	for c in node.get_children():
		dry(c)


# ------------------------------------------------------------------ ground, roofs

static func dress(map: Node3D, d: Dictionary, weather: int, night := false) -> void:
	var old := map.get_node_or_null("WeatherSkin")
	if old:
		map.remove_child(old)
		old.queue_free()
	_dim_lamps(map, d, night and weather == PH.WEATHER_SNOW)
	if weather == PH.WEATHER_OFF or DisplayServer.get_name() == "headless":
		return
	var snow := weather == PH.WEATHER_SNOW
	var root := MapWeather.new()
	root.name = "WeatherSkin"
	map.add_child(root)
	var s := MapGround.of(map, d)
	var reach: float = s["half"]
	var top := float(d["wall_h"])
	var open: Image = (s["open"] as Image).duplicate()
	var n := open.get_width() / 2
	open.resize(n, n, Image.INTERPOLATE_BILINEAR)
	var grass: Image = (s["grass"] as Image).duplicate()
	grass.resize(n, n, Image.INTERPOLATE_BILINEAR)
	var o := open.get_data()
	var g := grass.get_data()
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var blot := noise.get_image(n, n, false, false, true).get_data()
	var colour := PackedByteArray()
	var orm := PackedByteArray()
	colour.resize(n * n * 4)
	orm.resize(n * n * 3)
	for i in n * n:
		var sky := o[i] / 255.0
		var b := blot[i] / 255.0
		var lawn := g[i * 4 + 3] / 255.0
		var a: float
		var rough: float
		if snow:
			a = clampf(sky * 1.5 - 0.25 - b * 0.35, 0.0, 1.0) * 0.97
			rough = 0.8
			var v := 0.9 + b * 0.08
			colour[i * 4] = int(v * 246)
			colour[i * 4 + 1] = int(v * 250)
			colour[i * 4 + 2] = 254
		else:
			var puddle := smoothstep(0.54, 0.6, b) * (1.0 - lawn)
			a = sky * lerpf(lerpf(0.78, 0.5, lawn), 1.0, puddle)
			rough = lerpf(lerpf(0.24, 0.55, lawn), 0.03, puddle)
			colour[i * 4] = int(lerpf(10, 138, puddle))
			colour[i * 4 + 1] = int(lerpf(11, 146, puddle))
			colour[i * 4 + 2] = int(lerpf(13, 158, puddle))
			orm[i * 3 + 2] = int(puddle * 190) # half a mirror: shows the sky
		colour[i * 4 + 3] = int(a * 255)
		orm[i * 3] = 255
		orm[i * 3 + 1] = int(rough * 255)
	var col_tex := _tex(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, colour))
	var orm_tex := _tex(Image.create_from_data(n, n, false, Image.FORMAT_RGB8, orm))
	var mix := 1.0 if snow else 0.5
	var high := SNOW_DEPTH if snow else 1.4
	root._decal(Vector3.ZERO, Vector3(reach * 2.0, high * 2.0, reach * 2.0), col_tex, orm_tex, mix, 0.5)
	# everything past the edge of the map, from the ground up to the far roofs
	var flat_c := Color(0.94, 0.96, 1.0) if snow else Color(0.05, 0.055, 0.065)
	var flat_a := 0.95 if snow else 0.6
	var m := 256
	var world := 420.0
	var ring := Image.create(m, m, false, Image.FORMAT_RGBA8)
	ring.fill(Color(flat_c, flat_a))
	var hole := int((reach - 1.0) / world * 2.0 * m)
	ring.fill_rect(Rect2i((m - hole) / 2, (m - hole) / 2, hole, hole), Color(flat_c, 0.0))
	var one := Image.create(4, 4, false, Image.FORMAT_RGB8)
	one.fill(Color(1.0, 0.8 if snow else 0.35, 0.0))
	var one_tex := _tex(one)
	root._decal(Vector3.ZERO, Vector3(world, 90.0, world), _tex(ring), one_tex, mix, 0.0)
	# the main roof, then the lower ones (garage, porches, sheds)
	var full := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	full.fill(Color(flat_c, flat_a))
	var full_tex := _tex(full)
	var lids: Array = s["roofs"]
	if not lids.is_empty():
		root._decal(Vector3(0, top + 5.9, 0), Vector3(reach * 2.0 - 1.0, 12.0, reach * 2.0 - 1.0), full_tex, one_tex, mix, 0.0)
	var low := 0
	for b: AABB in lids:
		if b.end.y < top - 0.15 and low < 14:
			low += 1
			root._decal(Vector3(b.get_center().x, b.end.y + 0.2, b.get_center().z), Vector3(b.size.x + 0.05, 0.6, b.size.z + 0.05),
				full_tex, one_tex, mix, 0.0)
	if not snow:
		root._start_splashes()
		return
	root._open = s["open"]
	root._half = reach
	_here = root
	root._start_prints()
	if Materials.quality() >= Materials.QUALITY_MEDIUM:
		for i in 2:
			root._drift(i, reach, _tex((s["open"] as Image).duplicate()))


## Fresh snow throws back two to three times as much light as grass or asphalt: at full strength the
## lanterns burned it out to plain white. Same on every quality. Indoor lamps stay as they are.
static func _dim_lamps(map: Node3D, d: Dictionary, snowy_night: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var s := MapGround.of(map, d)
	for c in map.get_children():
		if not (c is OmniLight3D and c.has_meta("room_lamp")):
			continue
		var lamp := c as OmniLight3D
		if not lamp.has_meta("full"):
			lamp.set_meta("full", lamp.light_energy)
		var dim := snowy_night and _under_sky(s, lamp.position)
		lamp.light_energy = float(lamp.get_meta("full")) * (SNOW_LAMP if dim else 1.0)


## When an instance appeared, for its shader. These four numbers are kept with 11 bits each, so the
## seconds and their fraction go in separately (in one number, every splash was half a second off after a few minutes).
static func _born(now: float, size: float) -> Color:
	return Color(floorf(now), size, now - floorf(now), 0.0)


static func _under_sky(s: Dictionary, at: Vector3) -> bool:
	var open: Image = s["open"]
	var px := Vector2i(((Vector2(at.x, at.z) + Vector2.ONE * float(s["half"])) * MapGround.PX).round())
	return Rect2i(Vector2i.ZERO, open.get_size()).has_point(px) and open.get_pixelv(px).r >= 0.5


static func _tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _decal(at: Vector3, size: Vector3, colour: Texture2D, orm: Texture2D, mix: float, up_fade: float) -> void:
	var d := Decal.new()
	d.size = size
	d.position = at
	d.texture_albedo = colour
	d.texture_orm = orm
	d.albedo_mix = mix
	# never exactly 0: zero to the power zero is a broken pixel on the graphics card, and the glow
	# smears one broken pixel into a white flash as big as a plate (seen in rain and snow until 1.23.0)
	d.upper_fade = maxf(up_fade, 0.001)
	d.lower_fade = 0.001
	d.normal_fade = 0.72 # only what faces up
	d.cull_mask = MapLight.DECALS_ON
	add_child(d)


# ------------------------------------------------------------------ loose snow and boot prints

func _drift(i: int, reach: float, open: Texture2D) -> void:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("drift", DRIFT)
	m.set_shader_parameter("noise", MapSky.noise_tex())
	m.set_shader_parameter("open", open)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("shift", i * 0.37)
	var lit := lerpf(Fx.ambient, 1.0, 0.25)
	m.set_shader_parameter("tint", Color(0.96 * lit, 0.98 * lit, lit, 0.42))
	var mi := MeshInstance3D.new()
	mi.name = "Drift%d" % i
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * reach * 2.0
	mi.mesh = pm
	mi.material_override = m
	mi.position.y = 0.09 + i * 0.13
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2
	add_child(mi)


func _start_prints() -> void:
	_prints = MultiMesh.new()
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.use_custom_data = true
	var q := PlaneMesh.new()
	q.size = Vector2(0.15, 0.34)
	_prints.mesh = q
	_prints.instance_count = 260
	for i in _prints.instance_count:
		_prints.set_instance_custom_data(i, Color(-100, 0, 0))
	_print_mat = ShaderMaterial.new()
	_print_mat.shader = Fx.shader("print", PRINT)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Prints"
	mi.multimesh = _prints
	mi.material_override = _print_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 60, 400))
	mi.layers = 2
	add_child(mi)


## A hunter put a foot down: a print if snow lies there. `heading` = the way it walks.
static func step(at: Vector3, heading: Vector3, left: bool) -> void:
	if _here == null or not is_instance_valid(_here) or _here._prints == null or heading.length() < 0.01:
		return
	if not _under_sky({"open": _here._open, "half": _here._half}, at) or at.y > SNOW_DEPTH:
		return
	var ahead := Vector3(heading.x, 0, heading.z).normalized()
	var from := at + ahead.cross(Vector3.UP) * (-0.11 if left else 0.11) + Vector3.UP * 0.4
	var hit := _here.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.8, PH.LAYER_WORLD))
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.75:
		return
	var o := hit["collider"] as Node
	if o == null or o.is_in_group("decoy") or o.has_meta("look_id") or o.has_meta("prop_id"):
		return
	var up: Vector3 = hit["normal"]
	var right := ahead.cross(up).normalized()
	var t := Transform3D(Basis(right * (-1.0 if left else 1.0), up, right.cross(up)), hit["position"] as Vector3 + up * 0.02)
	_here._prints.set_instance_transform(_here._next, t)
	_here._prints.set_instance_custom_data(_here._next, _born(float(Time.get_ticks_msec() % 1000000) * 0.001, 0.0))
	_here._next = (_here._next + 1) % _here._prints.instance_count


# ------------------------------------------------------------------ splashes

func _start_splashes() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(pts: Array, kind: float) -> void:
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[i])
			st.set_uv2(Vector2(kind, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[i])
	put.call([Vector3(-1, 0.02, -1), Vector3(1, 0.02, -1), Vector3(1, 0.02, 1), Vector3(-1, 0.02, 1)], 0.0)
	for a: float in [0.4, 1.97]: # two upright cards of droplets
		var s := Vector3(cos(a), 0, sin(a)) * 0.8
		put.call([Vector3.UP * 1.2 - s, Vector3.UP * 1.2 + s, s, -s], 1.0)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = st.commit()
	_mm.instance_count = SPLASHES[Materials.quality()]
	for i in _mm.instance_count:
		_mm.set_instance_custom_data(i, Color(-10, 0, 0))
	_mat = ShaderMaterial.new()
	_mat.shader = Fx.shader("splash", SPLASH)
	_mat.set_shader_parameter("life", SPLASH_TIME)
	_mat.set_shader_parameter("tint", Color(0.8, 0.86, 0.95, 0.5) * Color(Fx.ambient, Fx.ambient, Fx.ambient, 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Splashes"
	mi.multimesh = _mm
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 60, 400))
	mi.layers = 2
	add_child(mi)


func _physics_process(delta: float) -> void:
	if _print_mat != null:
		_print_mat.set_shader_parameter("now", float(Time.get_ticks_msec() % 1000000) * 0.001)
	if _mm == null:
		return
	var now := float(Time.get_ticks_msec() % 1000000) * 0.001
	_mat.set_shader_parameter("now", now)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_due = minf(_due + float(_mm.instance_count) / SPLASH_TIME * delta, 24.0)
	var space := get_world_3d().direct_space_state
	var c := cam.global_position - cam.global_basis.z * 4.0 # mostly in front
	while _due >= 1.0:
		_due -= 1.0
		var r := SPLASH_REACH * sqrt(randf())
		var t := randf() * TAU
		var p := Vector3(c.x + cos(t) * r, c.y + 9.0, c.z + sin(t) * r)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 30.0,
			PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.8:
			continue
		var o := hit["collider"] as Node
		if o == null or o is CharacterBody3D or o.is_in_group("decoy") or o.has_meta("look_id") or o.has_meta("prop_id"):
			continue # never on a prop or a person: rings would tell the two apart
		_mm.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, t), hit["position"] as Vector3 + Vector3.UP * 0.035))
		_mm.set_instance_custom_data(_next, _born(now, randf_range(0.025, 0.06)))
		_next = (_next + 1) % _mm.instance_count


# ------------------------------------------------------------------ streaks and flakes

## Sets up the look of the particles: soft thin streaks or round flakes.
static func particles(fx: GPUParticles3D, pm: ParticleProcessMaterial, rain: bool) -> void:
	fx.amount = RAIN_DROPS if rain else SNOW_FLAKES
	pm.scale_min = 0.75 if rain else 0.55
	pm.scale_max = 1.3 if rain else 1.5
	if not rain:
		pm.turbulence_enabled = true # flakes wander
		pm.turbulence_noise_strength = 0.35
		pm.turbulence_noise_scale = 3.0
		pm.turbulence_influence_min = 0.02
		pm.turbulence_influence_max = 0.06
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("fall", FALL)
	m.set_shader_parameter("flake", not rain)
	m.set_shader_parameter("width", PH.RAIN_STREAK.x if rain else PH.SNOW_FLAKE)
	m.set_shader_parameter("len", PH.RAIN_STREAK.y)
	var c := PH.RAIN_COLOR if rain else PH.SNOW_COLOR
	var k := Fx.ambient if rain else lerpf(Fx.ambient, 1.0, 0.35)
	m.set_shader_parameter("tint", Color(c.r * k, c.g * k, c.b * k, c.a))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = m
	fx.draw_pass_1 = q


# ------------------------------------------------------------------ lamps at night

## A soft cone of light under every outdoor lamp and a glow around the bulb. Only for lamps under the
## open sky: indoors the ceiling and walls already show where the light is.
static func lamps(map: Node3D, d: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var s := MapGround.of(map, d)
	var root := Node3D.new()
	root.name = "LampGlow"
	map.add_child(root)
	var n := 0
	for l: Array in (d.get("lights", []) as Array) + (d.get("night_lamps", []) as Array):
		var at: Vector3 = l[0]
		if at.y < 1.6 or not _under_sky(s, at):
			continue
		n += 1
		var tint: Color = (l[1] as Color) * Color(1.0, 0.92, 0.78)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = minf(at.y * 0.55, 2.2)
		cm.height = at.y
		cm.radial_segments = 28
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		cone.position = at - Vector3(0, at.y * 0.5, 0)
		cone.material_override = _beam(tint, 0.15, false)
		var glow := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.5)
		glow.mesh = q
		glow.position = at
		glow.material_override = _beam(tint, 0.4, true)
		for mi: MeshInstance3D in [cone, glow]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 60.0
			mi.layers = 2
			root.add_child(mi)
	print("[PH] light: %d outdoor lamps glow" % n)


static func _beam(tint: Color, strength: float, halo: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("beam", BEAM)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("halo", halo)
	return m
