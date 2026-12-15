class_name Hats
extends Node3D
## The hats of the locker (Progress.HATS): most are Tripo models (1.31.0, assets/hats), the propeller cap and the halo are built in
## code. Origin = where the hat sits on a head 0.2 m wide. The halo, the devil horns and the inferno crown are alive (FX): sparkles,
## embers and flames, all moved by one shader, the same on every quality setting.
##   People wear them in every scene; on a prop only those see one who may know who it is (player.gd `_show_hat`).

const HEAD := 0.2
## The hats that are models: id -> [assets/hats/hat_NAME.glb, how far it sinks onto the head (m), degrees it is turned round,
## (how much taller it is made: the laurel's leaves stand up)]
const MODELS := {1: ["party", 0.02, 0.0], 2: ["cone", 0.07, 0.0], 3: ["cowboy", 0.095, 0.0], 4: ["chef", 0.075, 0.0], 6: ["viking", 0.085, 0.0],
	7: ["tophat", 0.06, 0.0], 8: ["wizard", 0.065, 0.0], 9: ["crown", 0.045, 0.0], 11: ["pirate", 0.08, 0.0], 12: ["samurai", 0.065, 0.0],
	13: ["jester", 0.06, 0.0], 14: ["gradcap", 0.07, 0.0], 15: ["laurel", 0.03, 0.0, 2.4], 16: ["centurion", 0.07, 0.0], 17: ["horns", 0.1, 0.0],
	18: ["inferno", 0.045, 0.0]}
## The living hats: id -> [[what (FX_SHADER kind), how many, colour, colour as it dies, size, speed], ...]
const FX := {
	10: [[0, 16, Color(1.0, 0.95, 0.7), Color(1.0, 0.75, 0.25), 0.022, 0.45]],
	17: [[1, 18, Color(1.0, 0.62, 0.12), Color(0.9, 0.08, 0.02), 0.016, 0.55]],
	18: [[2, 14, Color(1.0, 0.85, 0.35), Color(1.0, 0.2, 0.02), 0.03, 0.9], [3, 14, Color(1.0, 0.6, 0.12), Color(0.85, 0.08, 0.02), 0.014, 0.5]],
}
const FX_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// Each quad of the mesh is one bit (COLOR.r = which, COLOR.g = its own random): 0 sparkles round a ring, 1 embers from two points,
// 2 flames round a ring, 3 embers round a ring. at_a is the ring's middle or the first point, at_b the second point.
uniform int kind = 0;
uniform vec3 at_a = vec3(0.0);
uniform vec3 at_b = vec3(0.0);
uniform float radius = 0.1;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 tint2 : source_color = vec4(1.0);
uniform float size = 0.02;
uniform float speed = 0.5;
varying float life;
varying float rnd;

void vertex() {
	float id = COLOR.r;
	rnd = COLOR.g;
	life = fract(TIME * speed * (0.75 + 0.5 * rnd) + rnd * 7.13);
	vec3 p;
	vec2 sz = vec2(size);
	if (kind == 0) {
		float a = id * 6.2832 + TIME * 0.45 + sin(TIME * 0.7 + rnd * 9.0) * 0.25;
		p = at_a + vec3(sin(a) * radius, life * 0.07 - 0.015, cos(a) * radius);
		sz *= sin(life * 3.1416) * (0.5 + 0.9 * fract(rnd * 13.7));
	} else if (kind == 1 || kind == 3) {
		vec3 o = at_a;
		if (kind == 1) {
			o = id < 0.5 ? at_a : at_b;
		} else {
			float a = id * 6.2832 + rnd * 2.0;
			o = at_a + vec3(sin(a), 0.0, cos(a)) * radius;
		}
		float sway = life * life;
		p = o + vec3(sin(TIME * 2.3 + rnd * 20.0) * 0.025 * sway, life * 0.2, cos(TIME * 1.9 + rnd * 11.0) * 0.025 * sway);
		sz *= (1.0 - life) * (0.5 + fract(rnd * 31.0));
	} else {
		float a = id * 6.2832 + sin(rnd * 40.0) * 0.12;
		float r = radius * (1.0 - 0.2 * life);
		p = at_a + vec3(sin(a) * r, life * 0.05, cos(a) * r);
		sz = vec2(size * (1.0 - 0.45 * life) * (0.7 + 0.6 * fract(rnd * 17.0)), size * 2.3 * (1.0 - 0.35 * life));
	}
	float scale = length(MODEL_MATRIX[0].xyz);
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 up = kind == 2 ? normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) : vec3(0.0, 1.0, 0.0);
	vec3 side = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
	VERTEX += side * (UV.x - 0.5) * sz.x * scale + up * (UV.y - 0.5) * sz.y * scale;
}

void fragment() {
	vec2 q = UV - 0.5;
	float a;
	vec3 col;
	if (kind == 2) { // a tongue of flame: round at the foot, a flickering point at the top, white-yellow at heart
		float y = UV.y;
		float n = sin(y * 11.0 - TIME * 10.0 + rnd * 20.0) * 0.08 * y + sin(y * 23.0 - TIME * 17.0 + rnd * 9.0) * 0.03 * y;
		float w = 0.46 * pow(max(1.0 - y, 0.0), 0.75) * smoothstep(-0.12, 0.28, y);
		float d = abs(q.x + n) / max(w, 0.001);
		a = smoothstep(1.0, 0.15, d) * (1.0 - life * 0.6);
		float heat = clamp(1.0 - d * 0.8 - y * 0.9 + 0.25, 0.0, 1.0);
		col = mix(tint2.rgb * 1.8, tint.rgb * 2.4, heat) + vec3(1.0, 0.9, 0.6) * pow(heat, 5.0) * 0.6;
	} else {
		float d = length(q) * 2.0;
		a = pow(max(1.0 - d, 0.0), 2.2);
		col = mix(tint.rgb, tint2.rgb, life) * 2.4;
		if (kind == 0) { // a sparkle: a little cross of light that twinkles
			float tw = 0.6 + 0.4 * sin(TIME * 13.0 + rnd * 50.0);
			a += (max(0.0, 1.0 - abs(q.x) * 16.0) * max(0.0, 1.0 - abs(q.y) * 2.1) + max(0.0, 1.0 - abs(q.y) * 16.0) * max(0.0, 1.0 - abs(q.x) * 2.1)) * 0.8 * tw;
		}
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
## The glow round the halo: a fat ring seen through, bright at its edges.
const SHELL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.4, 1.0);
void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = tint.rgb * 2.0;
	ALPHA = clamp(pow(rim, 2.0) * 0.5 * (0.8 + 0.2 * sin(TIME * 2.4)), 0.0, 1.0);
}
"""

static var _meshes := {} # hat -> [Mesh, propeller Mesh or null]
static var _crowns := {} # mesh path / prop -> where its top is
static var _fx_mats := {} # hat -> [ShaderMaterial, ...] (one per FX layer)
static var _fx_mesh := {} # how many bits -> ArrayMesh
static var _fx_shader: Shader

var _spin: MeshInstance3D
var _bob: Node3D # (the halo floats)
var _t := 0.0


static func make(id: int) -> Hats:
	if id <= 0 or id >= Progress.HATS.size() or DisplayServer.get_name() == "headless":
		return null
	if not _meshes.has(id) and not MODELS.has(id):
		_meshes[id] = _build(id)
	var h := Hats.new()
	h.name = "Hat"
	if MODELS.has(id):
		var m := (load("res://assets/hats/hat_%s.glb" % MODELS[id][0]) as PackedScene).instantiate() as Node3D
		m.position.y = -float(MODELS[id][1])
		m.rotation.y = deg_to_rad(float(MODELS[id][2]))
		if MODELS[id].size() > 3:
			m.scale.y = float(MODELS[id][3])
		h.add_child(m)
		_add_fx(h, id, m)
		MapWeather.dry(h)
		return h
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[id][0]
	h.add_child(mi)
	if id == 10:
		h._bob = mi
	if _meshes[id][1] != null:
		h._spin = MeshInstance3D.new()
		h._spin.mesh = _meshes[id][1]
		h._spin.position.y = 0.135
		h.add_child(h._spin)
	_add_fx(h, id, mi)
	MapWeather.dry(h)
	return h


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _spin != null:
		_spin.rotate_y(delta * 7.0)
	if _bob != null:
		_t += delta
		_bob.position.y = sin(_t * 1.8) * 0.007


## The sparkles, embers and flames of a living hat (FX), placed from its model: the halo's ring, the tips of the horns, the top of
## the crown.
static func _add_fx(h: Hats, id: int, model: Node3D) -> void:
	if not FX.has(id):
		return
	if not _fx_mats.has(id):
		if _fx_shader == null:
			_fx_shader = Shader.new()
			_fx_shader.code = FX_SHADER
		var where := _fx_where(id, model)
		var mats: Array = []
		for layer: Array in FX[id]:
			var m := ShaderMaterial.new()
			m.shader = _fx_shader
			m.set_shader_parameter("kind", int(layer[0]))
			m.set_shader_parameter("tint", layer[2])
			m.set_shader_parameter("tint2", layer[3])
			m.set_shader_parameter("size", float(layer[4]))
			m.set_shader_parameter("speed", float(layer[5]))
			m.set_shader_parameter("at_a", where[0])
			m.set_shader_parameter("at_b", where[1])
			m.set_shader_parameter("radius", float(where[2]))
			mats.append(m)
		_fx_mats[id] = mats
	for i in FX[id].size():
		var n := int(FX[id][i][1])
		if not _fx_mesh.has(n):
			_fx_mesh[n] = _bits(n)
		var mi := MeshInstance3D.new()
		mi.name = "Fx%d" % i
		mi.mesh = _fx_mesh[n]
		mi.material_override = _fx_mats[id][i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-0.35, -0.1, -0.35), Vector3(0.7, 0.7, 0.7))
		h.add_child(mi)


## [point or ring middle, second point, ring radius] for a living hat, in the hat's own space.
static func _fx_where(id: int, model: Node3D) -> Array:
	if id == 10:
		return [Vector3(0, 0.165, 0), Vector3.ZERO, 0.1]
	var pts := PackedVector3Array()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var at := model.transform * _local(model, mi as MeshInstance3D)
		for k in (mi as MeshInstance3D).mesh.get_surface_count():
			for v: Vector3 in (mi as MeshInstance3D).mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
				pts.append(at * v)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for v in pts:
		lo = lo.min(v)
		hi = hi.max(v)
	if id == 17: # the horns: the highest point on each side
		var tip := [Vector3(0, -INF, 0), Vector3(0, -INF, 0)]
		for v in pts:
			var side := 0 if v.x < 0.0 else 1
			if absf(v.x) > (hi.x - lo.x) * 0.12 and v.y > (tip[side] as Vector3).y:
				tip[side] = v
		return [tip[0], tip[1], 0.0]
	var mid := (lo + hi) * 0.5 # the crown: round its top
	return [Vector3(mid.x, hi.y - (hi.y - lo.y) * 0.28, mid.z), Vector3.ZERO, minf(hi.x - lo.x, hi.z - lo.z) * 0.4]


static func _local(top: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != top:
		if at is Node3D:
			t = (at as Node3D).transform * t
		at = at.get_parent()
	return t


## n quads, each with its number and a random in COLOR (FX_SHADER puts them where they go).
static func _bits(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337 + n
	for i in n:
		var c := Color(float(i) / n, rng.randf(), 0.0, 1.0)
		var base := i * 4
		for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_color(c)
			st.set_uv(uv)
			st.add_vertex(Vector3.ZERO)
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_index(base + k)
	return st.commit()


## Puts a hat on someone's head (or takes it off): it follows the head bone.
static func on_person(body: Node3D, sk: Skeleton3D, mesh: MeshInstance3D, id: int) -> void:
	var old := sk.get_node_or_null("HatBone")
	if old:
		sk.remove_child(old)
		old.queue_free()
	var hat := make(id)
	if hat == null:
		return
	var bone := sk.find_bone("Head")
	if bone < 0:
		hat.free()
		return
	var b := BoneAttachment3D.new()
	b.name = "HatBone"
	sk.add_child(b)
	b.bone_idx = bone
	b.add_child(hat)
	var top := _top(mesh.mesh, mesh.mesh.resource_path + str(body.get_child(0).scene_file_path), 0.05)
	var rest := sk.get_bone_global_rest(bone)
	var seat := Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, (top[0] as Vector3).y - 0.055, lerpf(rest.origin.z, (top[0] as Vector3).z, 0.6)))
	hat.transform = rest.affine_inverse() * seat


## A hat for a prop of kind `form`, standing on its highest part. The caller adds it to the model.
static func for_prop(vis: Node3D, form: int, id: int) -> Hats:
	var hat := make(id)
	if hat == null:
		return null
	var key := "prop%d" % form
	if not _crowns.has(key):
		var best := Vector3(0, -1, 0)
		var wide := 0.0
		for mi: MeshInstance3D in vis.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var t := _top(mi.mesh, "", 0.04)
			var x := Transform3D.IDENTITY
			var n: Node = mi
			while n != vis and n is Node3D:
				x = (n as Node3D).transform * x
				n = n.get_parent()
			var p: Vector3 = x * (t[0] as Vector3)
			if p.y > best.y:
				best = p
				wide = float(t[1]) * x.basis.get_scale().x
		if best.y < 0.0:
			best = Vector3(0, PropLibrary.size(form).y, 0)
		_crowns[key] = [best, wide]
	var s := PropLibrary.size(form)
	var fit := clampf(minf(s.x, s.z) * 0.62 / HEAD, 0.35, 1.9)
	hat.scale = Vector3.ONE * minf(fit, maxf(float(_crowns[key][1]) * 2.2 / HEAD, 0.5))
	hat.position = (_crowns[key][0] as Vector3) - Vector3.UP * 0.012 * hat.scale.y
	# A head goes up into a hat; a flat top wider than the hat's opening (a barrel, a box) does not: the brim sat inside it.
	# Lifted by how far the hat sinks onto a head, all of it once the top is as wide as the opening.
	if MODELS.has(id):
		var open := float(_crowns[key][1]) / (HEAD * hat.scale.x)
		hat.position.y += float(MODELS[id][1]) * hat.scale.y * clampf((open - 0.5) / 0.45, 0.0, 1.0)
	return hat


## [the middle of the highest `band` metres of a mesh, how wide that part is]
static func _top(m: Mesh, key: String, band: float) -> Array:
	if key != "" and _crowns.has(key):
		return _crowns[key]
	var high := -INF
	var all: Array[PackedVector3Array] = []
	for i in m.get_surface_count():
		var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		all.append(v)
		for p in v:
			high = maxf(high, p.y)
	var lo := Vector3(INF, high, INF)
	var hi := Vector3(-INF, high, -INF)
	for v in all:
		for p in v:
			if p.y > high - band:
				lo = Vector3(minf(lo.x, p.x), high, minf(lo.z, p.z))
				hi = Vector3(maxf(hi.x, p.x), high, maxf(hi.z, p.z))
	var out := [(lo + hi) * 0.5, maxf(minf(hi.x - lo.x, hi.z - lo.z), 0.02)]
	if key != "":
		_crowns[key] = out
	return out


# ------------------------------------------------------------------ the workshop

static func _mat(c: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## Turns a profile of (radius, height) points round the Y axis. `bend` moves each finished point.
static func _lathe(out: ArrayMesh, mat: Material, profile: Array, bend := Callable(), slices := Vector2i(0, 1), round_n := 40) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := profile.size()
	for s in round_n + 1:
		var a := TAU * s / round_n
		for r in rows:
			var q: Vector2 = profile[r]
			var p := Vector3(sin(a) * q.x, q.y, cos(a) * q.x)
			if bend.is_valid():
				p = bend.call(p, a)
			st.set_uv(Vector2(float(s) / round_n, float(r) / maxi(rows - 1, 1)))
			st.add_vertex(p)
	for s in round_n:
		if slices.y > 1 and (s * slices.y / round_n) % 2 != slices.x: # only every other slice (a cap in two colours)
			continue
		for r in rows - 1:
			var i := s * rows + r
			for k: int in [i, i + rows, i + 1, i + 1, i + rows, i + rows + 1]:
				st.add_index(k)
	st.generate_normals()
	st.set_material(mat)
	st.commit(out)


static func _add(out: ArrayMesh, mat: Material, m: Mesh, at: Transform3D) -> void:
	var st := SurfaceTool.new()
	st.append_from(m, 0, at)
	st.set_material(mat)
	st.commit(out)


static func _ball(r: float) -> Mesh:
	return PropLibrary.part_mesh("sphere", Vector3(r * 2.0, r * 2.0, r * 2.0))


static func _build(id: int) -> Array:
	var out := ArrayMesh.new()
	var spin: ArrayMesh = null
	match id:
		5: # propeller cap
			var dome: Array = []
			for i in 9:
				var t := i / 8.0 * PI * 0.5
				dome.append(Vector2(cos(t) * 0.108, sin(t) * 0.105))
			_lathe(out, _mat(Color(0.86, 0.13, 0.1), 0.85), dome, Callable(), Vector2i(0, 8))
			_lathe(out, _mat(Color(0.98, 0.8, 0.1), 0.85), dome, Callable(), Vector2i(1, 8))
			_lathe(out, _mat(Color(0.1, 0.3, 0.75), 0.85), [Vector2(0.1, 0.004), Vector2(0.1, 0.012)], Callable(), Vector2i(0, 1))
			var peak := func(p: Vector3, _a: float) -> Vector3: # only the front half sticks out
				var f := maxf(-p.z, 0.0) / 0.11
				return Vector3(p.x, p.y - 0.02 * f, p.z * (1.0 + 0.75 * f) if p.z < 0.0 else p.z * 0.9)
			_lathe(out, _mat(Color(0.1, 0.3, 0.75), 0.8), [Vector2(0.09, 0.006), Vector2(0.112, 0.004), Vector2(0.112, 0.012), Vector2(0.09, 0.014)], peak)
			_add(out, _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), PropLibrary.part_mesh("cyl", Vector3(0.008, 0.04, 0.008)), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)))
			spin = ArrayMesh.new()
			for side in 2:
				_add(spin, _mat(Color(0.1, 0.6, 0.25) if side == 0 else Color(0.1, 0.3, 0.75), 0.5), PropLibrary.part_mesh("box", Vector3(0.085, 0.004, 0.026)),
					Transform3D(Basis(Vector3.UP, PI * side) * Basis(Vector3.RIGHT, 0.4), Vector3(0.045 * (1 - 2 * side), 0, 0)))
			_add(spin, _mat(Color(0.86, 0.13, 0.1), 0.5), _ball(0.011), Transform3D.IDENTITY)
		10: # halo
			var ring := TorusMesh.new()
			ring.inner_radius = 0.085
			ring.outer_radius = 0.112
			ring.rings = 40
			ring.ring_segments = 12
			_add(out, _mat(Color(1.0, 0.86, 0.35), 0.3, 0.2, 2.2), ring, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.16, 0)))
			var shell := TorusMesh.new()
			shell.inner_radius = 0.083
			shell.outer_radius = 0.115
			shell.rings = 48
			shell.ring_segments = 16
			var glow := ShaderMaterial.new()
			glow.shader = Shader.new()
			glow.shader.code = SHELL_SHADER
			_add(out, glow, shell, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.16, 0)))
	return [out, spin]
