class_name MapRooms
extends Node3D
## Life inside the rooms (1.23.0; only the trees used to move): lamps and hanging signs sway a little and swing
## after a grenade, one lamp on each map flickers now and then, curtains stir, dust drifts through the
## sunbeams, the serving line steams, the freezers smoke, and the papers on the boards flap when a hunter
## runs past. Scenery only: never anything a prop can turn into, and no prop ever sets anything moving.

const FLICKER := { # map -> about where the tired lamp hangs (a store room or a corridor)
	0: Vector3(-12.5, 3.5, 25.5), 1: Vector3(-21.5, 3.0, -13.0), 2: Vector3(-9.7, 2.9, -1.2), 3: Vector3(-17.0, 3.5, -13.5),
	5: Vector3(9.8, 3.5, -1.8),
}
## map -> [middle of the bottom, half its size, height it rises to, colour, how many, drift, how big a puff gets (m)]
const WISPS := {
	3: [[Vector3(-7.4, 0.12, -16.5), Vector3(3.6, 0, 0.12), 0.1, Color(0.86, 0.94, 1.0, 0.3), 30, Vector3(0.1, 0, 0.9), 0.95], # cold air rolls out over the floor
		[Vector3(7.4, 0.12, -16.5), Vector3(3.6, 0, 0.12), 0.1, Color(0.86, 0.94, 1.0, 0.3), 30, Vector3(-0.1, 0, 0.9), 0.95]],
	5: [[Vector3(-18.25, 1.05, 7.4), Vector3(0.12, 0, 0.5), 0.6, Color(1.0, 0.99, 0.96, 0.32), 12, Vector3(0.05, 0, 0.0), 0.42],
		[Vector3(-18.25, 1.05, 9.1), Vector3(0.12, 0, 0.5), 0.6, Color(1.0, 0.99, 0.96, 0.32), 12, Vector3(0.05, 0, 0.0), 0.42],
		[Vector3(-18.25, 1.05, 10.8), Vector3(0.12, 0, 0.5), 0.6, Color(1.0, 0.99, 0.96, 0.32), 12, Vector3(0.05, 0, 0.0), 0.42]],
}
const FAR := 26.0 # metres: what hangs further from the camera than this hangs still

const DRAPE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 tone;
void vertex() { // built 1 x 1 hanging from its top; each window gives it its own size and colour
	float low = UV.y * UV.y;
	vec3 at = MODEL_MATRIX[3].xyz;
	float n = at.x * 0.7 + at.z * 1.1;
	float air = sin(TIME * 0.55 + n) * 0.6 + sin(TIME * 0.23 + n * 2.0) * 0.4;
	VERTEX.z += low * (0.35 * air + 0.16 * sin(TIME * 1.7 + UV.x * 5.0 + n));
	VERTEX.x += low * 0.03 * sin(TIME * 0.8 + n + UV.x * 2.0);
	tone = COLOR.rgb;
}
void fragment() {
	vec3 t = texture(weave, UV * vec2(1.2, 5.0)).rgb;
	ALBEDO = tone * mix(vec3(1.0), t * 1.5, 0.45);
	ROUGHNESS = 0.95; SPECULAR = 0.15;
	BACKLIGHT = tone * 0.35; // daylight comes through the cloth
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""
const DUST := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform vec4 tint = vec4(1.0, 0.93, 0.78, 0.5);
varying float a;
void vertex() { // VERTEX = its place in the beam (0 to 1 each way), UV2 = numbers of its own
	float s = UV2.x; float q = UV2.y;
	vec3 p = VERTEX;
	p.x = fract(p.x + TIME * (0.006 + 0.010 * s) + 0.03 * sin(TIME * 0.4 + q * 40.0));
	p.y = fract(p.y - TIME * (0.004 + 0.007 * q) + 0.02 * sin(TIME * 0.33 + s * 40.0));
	p.z = fract(p.z + TIME * (0.003 + 0.006 * q));
	vec3 e = smoothstep(vec3(0.0), vec3(0.12), p) * smoothstep(vec3(1.0), vec3(0.8), p);
	vec4 v = MODELVIEW_MATRIX * vec4(p, 1.0);
	float d = -v.z;
	a = e.x * e.y * e.z * smoothstep(0.25, 0.8, d) * smoothstep(9.0, 5.0, d) * (0.45 + 0.55 * sin(TIME * (0.6 + s) + q * 30.0));
	v.xy += (UV - 0.5) * mix(0.006, 0.014, s * s) * (1.0 + d * 0.12);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = max(a, 0.0) * tint.a * smoothstep(0.5, 0.15, distance(UV, vec2(0.5)));
}
"""
const WISP := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint; uniform vec3 size; uniform vec3 drift; uniform float rise; uniform float puff; uniform float light = 1.0;
varying float a; varying vec2 own; varying float dist;
void vertex() { // VERTEX = where over the surface it starts (-1 to 1), UV2 = numbers of its own
	float life = fract(TIME * (0.16 + 0.10 * UV2.x) + UV2.y);
	vec3 p = VERTEX * size + drift * life + vec3(0.03 * sin(TIME * 0.9 + UV2.y * 20.0), rise * life, 0.03 * sin(TIME * 0.7 + UV2.x * 20.0));
	vec4 v = MODELVIEW_MATRIX * vec4(p, 1.0);
	v.xy += (UV - 0.5) * puff * (0.4 + 0.6 * life) * vec2(1.0, rise < 0.3 ? 0.45 : 1.0);
	a = smoothstep(0.0, 0.25, life) * smoothstep(1.0, 0.4, life) * smoothstep(22.0, 14.0, -v.z);
	own = UV2; dist = -v.z;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float soft = clamp((-w.z / w.w - dist) / 0.12, 0.0, 1.0); // no hard line where it meets the counter
	float n = texture(noise, UV * 0.35 + own * 3.0 + vec2(0.0, TIME * 0.05)).r;
	ALBEDO = tint.rgb * light;
	ALPHA = a * tint.a * soft * smoothstep(0.5, 0.1, distance(UV, vec2(0.5))) * smoothstep(0.1, 0.6, n);
}
"""

static var _here: MapRooms
static var _drape_mesh: Mesh

var _hung: Array = [] # [node, place of its pivot, middle below it, angle (Vector2), speed (Vector2), stiffness, how far, own number, rest basis, flat?]
var _drapes: Array = [] # [Transform3D, Color]
var _tired: OmniLight3D
var _tired_energy := 0.0
var _tired_mat: StandardMaterial3D
var _tired_glow := 0.0
var _haunted: Array = [] # lamps a ghost is at: [lamp, its strength, seconds in, seconds in all, bulb, its look, the copy, glow, own number]
var _next_fit := 5.0
var _fit := -1.0
var _blows := {} # board -> how hard its papers flap
var _dust: Array[MeshInstance3D] = []
var _wisps: Array[ShaderMaterial] = []


static func of(map: Node3D) -> MapRooms:
	return map.get_node_or_null("Life/Rooms") as MapRooms


static func begin(life: MapLife) -> void:
	var r := MapRooms.new()
	r.name = "Rooms"
	life.add_child(r)
	_here = r


## `node` hangs from a point `drop` above its origin. `far` = how many degrees the air moves it.
## `flat` = a board on two rods, which can only swing to its front and back.
func swing(node: Node3D, drop: float, far: float, flat := false) -> void:
	var up := Vector3.UP * drop
	_hung.append([node, node.position + up, drop, Vector2.ZERO, Vector2.ZERO, 9.8 / clampf(drop, 0.35, 2.5), deg_to_rad(far),
		node.position.x * 1.7 + node.position.z * 2.3, node.basis, flat])


## A pair of curtains beside a window: `top` = the rail above one edge, `out` = into the room.
func drape(top: Vector3, out: Vector3, width: float, drop: float, colour: Color) -> void:
	var right := Vector3.UP.cross(out).normalized()
	_drapes.append([Transform3D(Basis(right * width, Vector3.UP * drop, out * 0.045), top), colour])


## Last step of the build.
func finish(map: Node3D, map_id: int) -> void:
	_hang_drapes()
	if FLICKER.has(map_id):
		var best := 5.0
		for c in map.get_children():
			if c is OmniLight3D and c.has_meta("bulb"):
				var d := (c as OmniLight3D).position.distance_to(FLICKER[map_id])
				if d < best:
					best = d
					_tired = c
		if _tired:
			_tired_energy = _tired.light_energy
			var bulb := _tired.get_meta("bulb") as MeshInstance3D
			var m := bulb.material_override as StandardMaterial3D
			if m:
				_tired_mat = m.duplicate()
				_tired_glow = m.emission_energy_multiplier
				bulb.material_override = _tired_mat
		else:
			push_warning("[PH] rooms: map %d has no lamp near %s" % [map_id, FLICKER[map_id]])
	for w: Array in WISPS.get(map_id, []):
		_wisp(w)


## The sun's way through the windows, for the dust: called whenever the weather is set.
static func weather(map: Node3D, d: Dictionary, kind: int, night: bool) -> void:
	var me := of(map)
	if me == null:
		return
	for m in me._dust:
		m.queue_free()
	me._dust.clear()
	for m in me._wisps:
		m.set_shader_parameter("light", 0.3 if night else 0.8)
	if night or kind != PH.WEATHER_OFF:
		return
	var sun: DirectionalLight3D = null
	for c in map.get_children():
		if c is DirectionalLight3D:
			sun = c
			break
	if sun == null or sun.light_energy < 0.2:
		return
	var way := -sun.global_basis.z if sun.is_inside_tree() else -sun.basis.z
	for w: Array in d.get("windows", []):
		if w.size() < 4 or not ((w[3] is bool and bool(w[3])) or (w[3] is int and int(w[3]) >= 2)):
			continue # a pane on a solid wall: no sun comes through
		var n := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(float(w[2])))
		var slant := way.dot(n)
		if absf(slant) < 0.2:
			continue
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		if c.y < 0.2 or s.x > 12.0 or not MapDetail._indoor(d, MapBuilder._build_id, c + n * signf(slant) * 1.2):
			continue
		var right := Vector3.UP.cross(n)
		var reach := minf((c.y + 0.2) / maxf(-way.y, 0.15), 4.0) # to the floor
		me._beam(Transform3D(Basis(right * s.x, Vector3.UP * s.y, way * reach), c - right * s.x * 0.5 - Vector3.UP * s.y * 0.5), s.x * s.y * reach)


## A hunter takes a running step: papers on the boards it passes lift.
static func passing(at: Vector3, speed: float) -> void:
	if _here == null or not is_instance_valid(_here) or speed < 2.0:
		return
	var life := _here.get_parent() as MapLife
	for b: Array in life.notes:
		var mi: MeshInstance3D = b[0]
		if not is_instance_valid(mi):
			continue
		var o := at - (b[1] as Vector3)
		var out := o.dot(b[2])
		var side := maxf((o - (b[2] as Vector3) * out).slide(Vector3.UP).length() - float(b[3]), 0.0)
		if out < -0.1 or out > 2.2 or side > 1.2 or absf(o.y) > 3.0:
			continue
		var hard := clampf(speed / 6.5, 0.0, 1.0) * smoothstep(2.4, 0.6, out + side)
		_here._blows[mi] = maxf(float(_here._blows.get(mi, 0.0)), hard)


## A grenade went off: what hangs near it swings away.
static func blast(at: Vector3) -> void:
	if _here == null or not is_instance_valid(_here):
		return
	for h: Array in _here._hung:
		var o: Vector3 = (h[1] as Vector3) - at
		var d := o.length()
		if d < 14.0:
			var way := Vector2(o.x, o.z).normalized()
			h[4] += way * 2.6 * pow(1.0 - d / 14.0, 1.5)
	var life := _here.get_parent() as MapLife
	for b: Array in life.notes:
		if is_instance_valid(b[0]) and (b[1] as Vector3).distance_to(at) < 9.0:
			_here._blows[b[0]] = 1.0


## The lamps near a spot, nearest first (two at most).
static func _lamps_near(at: Vector3) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	if _here == null or not is_instance_valid(_here):
		return out
	for c in _here.get_parent().get_parent().get_children():
		if c is OmniLight3D and c.has_meta("room_lamp") and (c as OmniLight3D).position.distance_to(at) < PH.HAUNT_LAMP_REACH:
			out.append(c)
	out.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
		return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	return out.slice(0, 2)


static func has_lamp(at: Vector3) -> bool:
	return not _lamps_near(at).is_empty()


## A ghost is at the lamps near `at`: they stutter and go dark a few times, then burn on.
static func haunt(at: Vector3, seconds: float) -> void:
	for l in _lamps_near(at):
		if _here._haunted.any(func(h: Array) -> bool: return h[0] == l):
			continue
		var bulb := l.get_meta("bulb") as MeshInstance3D if l.has_meta("bulb") else null
		var look: StandardMaterial3D = null
		var glow := 0.0
		if bulb and bulb.material_override is StandardMaterial3D:
			look = bulb.material_override.duplicate()
			glow = look.emission_energy_multiplier
			_here._haunted.append([l, l.light_energy, 0.0, seconds, bulb, bulb.material_override, look, glow, randf() * 9.0])
			bulb.material_override = look
		else:
			_here._haunted.append([l, l.light_energy, 0.0, seconds, null, null, null, 0.0, randf() * 9.0])


func _haunt_step(dt: float) -> void:
	for i in range(_haunted.size() - 1, -1, -1):
		var h: Array = _haunted[i]
		if not is_instance_valid(h[0]):
			_haunted.remove_at(i)
			continue
		h[2] += dt
		var t: float = h[2]
		var over: bool = t >= float(h[3])
		var n: float = h[8]
		var f := sin(t * 43.0 + n) * sin(t * 19.0 + n * 2.0) + 0.5 * sin(t * 7.0 + n)
		var k := 1.0 if over else lerpf(0.04 if f > -0.12 else 0.75 + 0.5 * absf(f), 1.0, smoothstep(float(h[3]) - 0.35, float(h[3]), t))
		(h[0] as OmniLight3D).light_energy = float(h[1]) * k
		if h[4] != null and is_instance_valid(h[4]):
			(h[6] as StandardMaterial3D).emission_energy_multiplier = float(h[7]) * k
			if over:
				(h[4] as MeshInstance3D).material_override = h[5]
		if over:
			_haunted.remove_at(i)


func _process(delta: float) -> void:
	if not _haunted.is_empty():
		_haunt_step(delta)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var now := Time.get_ticks_msec() * 0.001
	var dt := minf(delta, 0.05)
	for h: Array in _hung:
		var node: Node3D = h[0]
		if not is_instance_valid(node) or (h[1] as Vector3).distance_squared_to(eye) > FAR * FAR:
			continue
		var a: Vector2 = h[3]
		var v: Vector2 = h[4]
		if a != Vector2.ZERO or v != Vector2.ZERO:
			v += (-a * float(h[5]) - v * 0.55) * dt
			a += v * dt
			if a.length_squared() < 0.000002 and v.length_squared() < 0.00001:
				a = Vector2.ZERO
				v = Vector2.ZERO
			h[3] = a.limit_length(0.7)
			h[4] = v
		var n: float = h[7]
		var w := sqrt(float(h[5])) * 0.55
		a += Vector2(sin(now * w + n), sin(now * w * 0.83 + n * 1.7)) * float(h[6]) * (0.65 + 0.35 * sin(now * 0.21 + n))
		var rest: Basis = h[8]
		var b := Basis.from_euler(Vector3(-a.y, 0, a.x)) * rest # a = how far it hangs out to +x and +z
		if h[9]:
			b = rest * Basis(Vector3.RIGHT, -a.dot(Vector2(rest.z.x, rest.z.z)))
		node.transform = Transform3D(b, (h[1] as Vector3) - b * Vector3(0, float(h[2]), 0))
	for mi: MeshInstance3D in _blows.keys():
		if not is_instance_valid(mi):
			_blows.erase(mi)
			continue
		var want: float = _blows[mi]
		var g := lerpf(float(mi.get_meta("gust", 0.0)), want, 1.0 - exp(-dt * 12.0))
		mi.set_meta("gust", g)
		mi.set_instance_shader_parameter("gust", g)
		want -= dt * 0.9
		if want <= 0.0 and g < 0.004:
			mi.set_instance_shader_parameter("gust", 0.0)
			_blows.erase(mi)
		else:
			_blows[mi] = maxf(want, 0.0)
	_flicker(dt)


## A tired lamp: every now and then it dips a few times, never right off, then burns on.
func _flicker(dt: float) -> void:
	if _tired == null or not is_instance_valid(_tired) or not _haunted.is_empty():
		return
	if _fit < 0.0:
		_next_fit -= dt
		if _next_fit <= 0.0:
			_fit = 0.0
			_next_fit = randf_range(7.0, 18.0)
		return
	_fit += dt
	var k := 1.0
	if _fit < 0.9:
		var f := sin(_fit * 31.0) * sin(_fit * 17.0 + 1.0)
		k = 1.0 - 0.45 * smoothstep(0.1, 0.5, f)
	else:
		_fit = -1.0
	_tired.light_energy = _tired_energy * k
	if _tired_mat:
		_tired_mat.emission_energy_multiplier = _tired_glow * k * k


# ---------------------------------------------------------------- meshes

func _hang_drapes() -> void:
	if _drapes.is_empty():
		return
	if _drape_mesh == null:
		_drape_mesh = _folds()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _drape_mesh
	mm.instance_count = _drapes.size()
	for i in _drapes.size():
		mm.set_instance_transform(i, _drapes[i][0])
		mm.set_instance_color(i, (_drapes[i][1] as Color).srgb_to_linear())
	var mi := MultiMeshInstance3D.new()
	mi.name = "Curtains"
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("drape", DRAPE)
	m.set_shader_parameter("weave", load("res://assets/surfaces/fabric.png"))
	mi.material_override = m
	mi.layers = MapLight.SWAYING
	mi.extra_cull_margin = 0.1
	add_child(mi)


## Cloth gathered on a rail: 1 wide, 1 long (hanging down), folds 1 deep.
static func _folds() -> Mesh:
	const ACROSS := 28
	const DOWN := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in DOWN + 1:
		for i in ACROSS + 1:
			var u := float(i) / ACROSS
			var v := float(j) / DOWN
			var open := lerpf(0.55, 1.0, sqrt(v)) # the folds open out below the rail
			var z := (sin(u * TAU * 4.0) + 0.35 * sin(u * TAU * 7.0 + 1.0)) * 0.5 * open + 0.5
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3((u - 0.5) * lerpf(0.86, 1.0, v), -v, z))
	for j in DOWN:
		for i in ACROSS:
			var a := j * (ACROSS + 1) + i
			for k: int in [a, a + 1, a + ACROSS + 2, a, a + ACROSS + 2, a + ACROSS + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


func _specks(count: int, seed_: int, flat: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var p := Vector3(rng.randf(), rng.randf(), rng.randf())
		if flat:
			p = Vector3(p.x * 2.0 - 1.0, 0, p.z * 2.0 - 1.0)
		var own := Vector2(rng.randf(), rng.randf())
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(c)
			st.set_uv2(own)
			st.add_vertex(p)
	return st.commit()


func _beam(xf: Transform3D, volume: float) -> void:
	if _dust.size() >= 24:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Dust"
	mi.mesh = _specks(clampi(roundi(volume * 14.0), 24, 110), 3 + _dust.size(), false)
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("dust", DUST)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ZERO, Vector3.ONE)
	mi.visibility_range_end = 14.0
	mi.transform = xf
	add_child(mi)
	_dust.append(mi)


func _wisp(w: Array) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Steam"
	mi.mesh = _specks(int(w[4]), 40 + _wisps.size(), true)
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("wisp", WISP)
	m.set_shader_parameter("noise", MapSky.noise_tex())
	m.set_shader_parameter("tint", w[3])
	m.set_shader_parameter("size", w[1])
	m.set_shader_parameter("rise", w[2])
	m.set_shader_parameter("drift", w[5])
	m.set_shader_parameter("puff", w[6])
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s: Vector3 = w[1]
	mi.custom_aabb = AABB(Vector3(-s.x, 0, -s.z), Vector3(s.x * 2.0, float(w[2]), s.z * 2.0)).grow(0.5)
	mi.position = w[0]
	add_child(mi)
	_wisps.append(m)
