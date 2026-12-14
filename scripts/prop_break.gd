class_name PropBreak
extends MeshInstance3D
## A found prop coming apart (1.29.0). The pieces were cut beforehand (BreakData, assets/breaks/; a prop without gets BreakFallback's), so
## they are closed, have a thickness and show what is inside. One node and one mesh for all of them: the shader moves every corner with its
## piece, and the little simulation below flies them (the physics engine cannot: it knows nothing of HunterBody.pace, the films' slow
## motion). Only a picture: pieces touch nobody, and all of them are gone after PH.BREAK_TIME, so none can be taken for a prop.

const MOST := 32 # pieces (the size of the shader's lists, and MOST in tools/blender/break_props.py)

## What a piece is made of, in the order of STUFF in tools/blender/break_props.py:
## [how much it bounces, how it grips the floor, how the air slows it, how easily it is thrown about]
const STUFF := [
	[0.28, 0.5, 0.15, 1.0], # wood
	[0.30, 0.35, 0.35, 1.0], # sheet metal
	[0.34, 0.35, 0.1, 0.9], # bar, tube
	[0.16, 0.5, 0.0, 0.7], # iron, stone
	[0.40, 0.4, 0.3, 1.1], # plastic
	[0.50, 0.8, 0.1, 0.9], # rubber
	[0.18, 0.45, 0.05, 1.05], # china
	[0.14, 0.55, 0.05, 1.0], # clay
	[0.20, 0.35, 0.05, 1.05], # glass
	[0.10, 0.6, 1.6, 1.15], # cardboard
	[0.05, 0.6, 2.6, 1.1], # paper
	[0.25, 0.8, 1.0, 1.1], # foam
	[0.05, 0.9, 1.8, 1.1], # stuffing
	[0.03, 0.9, 0.1, 0.8], # soil
	[0.08, 0.7, 0.05, 0.9], # flesh of fruit
	[0.08, 0.8, 0.5, 1.0], # crumb
	[0.05, 0.7, 3.0, 1.1], # leaf
	[0.03, 0.9, 2.2, 1.0], # cloth
]

## The crumbs of each stuff: [style of Fx.bit_mesh, the colour of its inside, how many of them show the piece's own colour instead]
const CRUMBS := [
	["splinter", Color(0.88, 0.7, 0.47), 0.2], ["chip", Color(0.7, 0.72, 0.76), 0.5], ["chip", Color(0.66, 0.68, 0.72), 0.4], ["chip", Color(0.5, 0.5, 0.52), 0.5],
	["chip", Color(0.85, 0.85, 0.86), 0.9], ["chip", Color(0.12, 0.12, 0.12), 0.5], ["chip", Color(0.95, 0.94, 0.9), 0.4], ["chip", Color(0.9, 0.84, 0.76), 0.6],
	["shard", Color(0.78, 0.94, 0.9), 0.0], ["scrap", Color(0.74, 0.57, 0.38), 0.3], ["scrap", Color(0.96, 0.95, 0.9), 0.15], ["fluff", Color(0.95, 0.84, 0.55), 0.0],
	["fluff", Color(0.96, 0.95, 0.92), 0.0], ["chip", Color(0.2, 0.13, 0.08), 0.0], ["chip", Color(0.9, 0.8, 0.6), 0.8], ["chip", Color(0.97, 0.9, 0.72), 0.2],
	["scrap", Color(0.22, 0.46, 0.14), 0.2], ["scrap", Color(0.85, 0.84, 0.82), 0.85],
]

const SHADER := "shader_type spatial;
render_mode cull_back;
uniform vec4 place[32]; // xyz = where each piece is, w = its size (1, at the end 0)
uniform vec4 turn[32]; // how it is turned
uniform vec4 rest[32]; // where it sat in the whole prop
uniform vec4 bow_turn[32]; // how it buckles, see BreakData
uniform vec4 bow_shape[32];
uniform float bent = 0.0; // 0 = still as it was in the prop, 1 = buckled
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec2 skin_shift = vec2(0.0);
uniform float skin_rough = 0.5;
uniform float skin_metal = 0.0;
uniform float skin_shine = 0.5;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float bump = 0.0;
uniform float bump_scale = 1.0;
uniform sampler2DArray insides : source_color, filter_linear_mipmap, repeat_enable;
const float METAL[16] = float[](0.0, 0.0, 0.6, 0.15, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
const float SHINE[16] = float[](0.5, 0.25, 0.6, 0.45, 0.1, 0.1, 0.4, 0.5, 0.15, 0.15, 0.1, 0.5, 0.15, 0.5, 0.35, 0.8);
varying flat int layer;
varying vec3 spot; // in the whole prop, for the fine grain
varying vec3 blend;
vec3 about(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}
float bow(vec2 at, vec4 b) { // the height over the flat side of a piece: one bend, a twist, three dents, some waves (Bow in tools/blender/break_props.py)
	float r = min(b.x, b.y * 1.6);
	float u = at.x / b.x;
	float v = at.y / b.y;
	float a = b.y < b.x * 0.45 ? (fract(b.w * 127.1) - 0.5) * 0.5 : fract(b.w * 127.1) * 3.1416;
	float s = u * cos(a) + v * (b.y / b.x) * sin(a);
	float h = b.x * (0.1 + 0.1 * fract(b.w * 311.7)) * (fract(b.w * 74.7) > 0.5 ? 1.0 : -1.0) * (s * s - 0.33) + b.y * (fract(b.w * 269.5) - 0.5) * 0.24 * u * v;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		vec2 q = vec2(u, v) - (fract(b.w * vec2(183.3 + 31.7 * k, 246.1 + 57.3 * k)) * 1.8 - 0.9);
		q *= b.xy;
		float w = (0.16 + 0.18 * fract(b.w * (113.5 + 43.1 * k))) * r;
		h += (0.03 + 0.05 * fract(b.w * (371.9 + 71.9 * k))) * r * (fract(b.w * (419.2 + 23.3 * k)) > 0.5 ? 1.0 : -1.0) * exp(-dot(q, q) / (w * w));
		h += 0.012 * r * sin(u * (8.0 + 7.0 * fract(b.w * (91.3 + 37.9 * k))) + at.y / b.x * (14.0 * fract(b.w * (153.7 + 61.1 * k)) - 7.0) + 6.28 * fract(b.w * (203.9 + 19.7 * k)));
	}
	return h * b.z;
}
void vertex() {
	int p = int(CUSTOM0.x * 255.0 + 0.5);
	layer = int(COLOR.a * 255.0 + 0.5);
	spot = (VERTEX + rest[p].xyz) * bump_scale * vec3(1.0, -1.0, 1.0);
	blend = abs(NORMAL);
	blend /= blend.x + blend.y + blend.z;
	vec3 n = NORMAL;
	vec3 at = VERTEX;
	vec4 b = bow_shape[p];
	if (b.z > 0.0 && bent > 0.0) {
		vec3 along = about(bow_turn[p], vec3(1.0, 0.0, 0.0));
		vec3 across = about(bow_turn[p], vec3(0.0, 1.0, 0.0));
		vec3 up = cross(along, across);
		vec2 f = vec2(dot(at, along), dot(at, across));
		float e = b.x * 0.01;
		float h = bow(f, b);
		vec2 slope = (vec2(bow(f + vec2(e, 0.0), b), bow(f + vec2(0.0, e), b)) - h) / e * bent;
		at += up * h * bent;
		n = normalize(n - (slope.x * along + slope.y * across) * dot(n, up));
	}
	TANGENT = about(turn[p], normalize(vec3(0.0, 0.0, -1.0) * blend.x + vec3(1.0, 0.0, 0.0) * (blend.y + blend.z)));
	BINORMAL = about(turn[p], normalize(vec3(0.0, 1.0, 0.0) * (blend.x + blend.z) + vec3(0.0, 0.0, -1.0) * blend.y));
	NORMAL = about(turn[p], n);
	VERTEX = place[p].xyz + about(turn[p], at * place[p].w);
}
void fragment() {
	if (layer == 0) {
		ALBEDO = texture(skin, UV + skin_shift).rgb * skin_tint.rgb;
		ROUGHNESS = skin_rough;
		METALLIC = skin_metal;
		SPECULAR = skin_shine;
		if (bump > 0.0) {
			NORMAL_MAP = texture(bumps, spot.xy).rgb * blend.z + texture(bumps, spot.xz).rgb * blend.y + texture(bumps, spot.zy * vec2(-1.0, 1.0)).rgb * blend.x;
			NORMAL_MAP_DEPTH = bump;
		}
	} else {
		vec4 t = texture(insides, vec3(UV * 8.0, float(layer)));
		vec3 tint = COLOR.rgb;
		ALBEDO = t.rgb * mix(tint / 12.92, pow((tint + 0.055) / 1.055, vec3(2.4)), step(0.04045, tint));
		ROUGHNESS = t.a;
		METALLIC = METAL[layer];
		SPECULAR = SHINE[layer];
	}
}"


## The pieces and the looks of one kind of prop. Whoever can break holds on to it (PropAnim), so it is there when it is needed and gone later.
class Kit extends RefCounted:
	var id := -1
	var data: BreakData
	var looks: Array = [] # per surface of the prop: its material
	var waiting := false # still on its way from the disk

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and waiting: # (the loader keeps what nobody fetches)
			ResourceLoader.load_threaded_get(BreakData.path(id))


static var _kits := {} # prop id -> WeakRef of its Kit
static var _recent: Array = [] # the last few, kept for whoever breaks next
static var _shader_: Shader
static var _insides_: TextureLayered

const KEEP := 10
const SPOTS := 5

var _n := 0
var _data: BreakData
var _pos := PackedVector3Array() # (all in the prop's own place, not turned: world directions)
var _was := PackedVector3Array()
var _vel := PackedVector3Array()
var _rot: Array[Quaternion] = []
var _rot_was: Array[Quaternion] = []
var _spin := PackedVector3Array()
var _pts: Array[PackedVector3Array] = []
var _size := PackedFloat32Array()
var _size_was := PackedFloat32Array()
var _ends := PackedFloat32Array() # when each piece starts to go
var _floor: Array[Plane] = [] # what is under it: SPOTS a piece, under its middle and under both ends and both sides of a big one
var _floor_at := PackedVector3Array() # where we last asked under all of them
var _wall: Array[Plane] = [] # what it runs into
var _wall_for := PackedFloat32Array()
var _beside: Array[Vector3] = [] # the ways to the walls right beside the prop
var _side: Array[Plane] = [] # how far each piece is from them (_beside.size() a piece)
var _side_for := PackedFloat32Array()
var _along: Array[Vector3] = [] # half its length, half its width (as it sat in the prop)
var _across: Array[Vector3] = []
var _thin: Array[Vector3] = [] # the way a flat piece is thin, zero for the others
var _push := PackedVector3Array() # m/s it moves on to make room for the person, on top of how it flies
var _aside := PackedInt32Array() # to which side of them it goes: 1, -1, 0 = not asked yet
var _falls := PackedFloat32Array() # s it has been made to fall over
var _still := PackedByteArray()
var _mats: Array[ShaderMaterial] = []
var _age := 0.0
var _life := 2.0
var _bend := 0.0
var _tick := 0
var _who: HunterBody # who tumbles out: pieces keep off them, and out of the line from the camera to them
var _who_at: Array[Vector3] = [] # their hips and head
var _view := Basis() # from the camera to them: x = left, y = up, z = the way there
var _view_box := Rect2() # what they cover as seen from there, in metres a metre away


# ------------------------------------------------------------------ the pieces, ready in time

## Starts loading the pieces of prop `id` in the background. Hold on to what comes back for as long as it may break.
static func kit(id: int) -> Kit:
	if Fx.off() or id < 0:
		return null
	var k: Kit = null
	if _kits.has(id):
		k = (_kits[id] as WeakRef).get_ref()
	if k == null:
		k = Kit.new()
		k.id = id
		_kits[id] = weakref(k)
		var ours := ResourceLoader.exists(BreakData.path(id))
		var vis := PropLibrary.make_visual(id)
		var src: Array = []
		Fx._collect(vis, Transform3D(), src, not ours)
		for part: Array in src:
			k.looks.append(part[2])
		vis.free()
		if ours:
			k.waiting = ResourceLoader.load_threaded_request(BreakData.path(id)) == OK
		else:
			BreakFallback.start(k, src)
	_recent.erase(k)
	_recent.append(k)
	if _recent.size() > KEEP:
		_recent.pop_front()
	return k


## The pieces themselves; waits for them only when a prop breaks in the very moment it was put on.
static func _pieces(k: Kit) -> BreakData:
	if k.data == null and k.waiting:
		k.waiting = false
		k.data = ResourceLoader.load_threaded_get(BreakData.path(k.id)) as BreakData
	if k.data == null:
		k.data = BreakFallback.finish(k)
	return k.data


## What flies about between the pieces of prop `k`: [style, colour, where in the prop]. Any of the bigger ones (number >= 0), or (-1) the one at `near`.
static func crumb(k: Kit, number: int, near := Vector3.ZERO) -> Array:
	var d := _pieces(k)
	if d == null or d.stuff.is_empty():
		return [PropFeel.bit_style(k.id), PropFeel.bit_color(k.id), PropLibrary.size(k.id) * Vector3(0, 0.5, 0)]
	var i := number % d.stuff.size()
	if number >= 0: # (the bigger of two: mostly what the prop is mostly made of, seldom its eyes or its foot)
		var j := randi() % d.stuff.size()
		i = j if d.mass[j] > d.mass[i] else i
	else:
		i = 0
		for j in d.centre.size():
			if d.centre[j].distance_to(near) - d.reach[j] * 0.5 < d.centre[i].distance_to(near) - d.reach[i] * 0.5:
				i = j
	var row: Array = CRUMBS[d.stuff[i]]
	return [row[0], d.tone[i] if randf() < float(row[2]) else row[1], d.centre[i]]


static func forget() -> void:
	_recent.clear()


static func shutdown() -> void:
	forget()
	_insides_ = null


static func _code() -> Shader:
	if _shader_ == null:
		_shader_ = Shader.new()
		_shader_.code = SHADER
	return _shader_


static func _insides() -> TextureLayered:
	if _insides_ == null:
		_insides_ = load(BreakData.DIR + "insides.png")
	return _insides_


## The shader with the look of one surface of the prop.
static func _look(from: Material, label: int, kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _code()
	m.set_shader_parameter("insides", _insides())
	var b := from as StandardMaterial3D
	if b == null:
		return m
	if b.albedo_texture: # (none = white)
		m.set_shader_parameter("skin", b.albedo_texture)
	m.set_shader_parameter("skin_tint", b.albedo_color)
	m.set_shader_parameter("skin_rough", b.roughness)
	m.set_shader_parameter("skin_metal", b.metallic)
	m.set_shader_parameter("skin_shine", b.metallic_specular)
	var shift := Vector2(b.uv1_offset.x, b.uv1_offset.y)
	if b.resource_name == "label":
		shift.y += float(label) / PropLibrary.LABELS
	m.set_shader_parameter("skin_shift", shift)
	if b.detail_enabled and b.detail_normal:
		m.set_shader_parameter("bumps", b.detail_normal)
		m.set_shader_parameter("bump", b.normal_scale)
		m.set_shader_parameter("bump_scale", float((PropLibrary.FINISH.get(kind, PropLibrary.FINISH["plastic"]) as Array)[4]))
	return m


## While the map loads: one tiny triangle in this shader, drawn with everything else that must be ready (Fx.warm).
static func warm(holder: Node, at: Vector3) -> void:
	var m := ArrayMesh.new()
	var n := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	BreakData.add_surface(m, BreakData.surface(PackedVector3Array([Vector3.ZERO, Vector3(0, 1, 0), Vector3(1, 0, 0)]), n, PackedVector2Array([Vector2.ZERO, Vector2.DOWN,
		Vector2.RIGHT]), PackedColorArray([Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.01)]), PackedInt32Array([0, 0, 0]), PackedInt32Array([0, 1, 2])))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var look := _look(null, 0, "plastic")
	var place := PackedVector4Array()
	var turn := PackedVector4Array()
	for i in MOST:
		place.append(Vector4(0, 0, 0, 0.01))
		turn.append(Vector4(0, 0, 0, 1))
	look.set_shader_parameter("place", place)
	look.set_shader_parameter("turn", turn)
	mi.material_override = look
	mi.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	holder.add_child(mi)
	mi.global_position = at


# ------------------------------------------------------------------ breaking

## Prop `k` standing at `xf` breaks. `from` -> `at` = the way the hit came and where it landed (`at` INF = the middle), `how` = "bullet", "shot"
## (a load of pellets) or "blast", `power` 0..1.
static func start(parent: Node, k: Kit, xf: Transform3D, at: Vector3, dir: Vector3, how: String, power: float, label := 0) -> PropBreak:
	var d := _pieces(k)
	if d == null or d.mesh == null:
		return null
	var n := PropBreak.new()
	n.name = "PropBreak"
	n.mesh = d.mesh
	n._data = d
	n._n = mini(d.centre.size(), MOST)
	n.extra_cull_margin = 0.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Materials.quality() >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in d.mesh.get_surface_count():
		var of := int(d.mesh.surface_get_name(s))
		var m := _look(k.looks[of] if of < k.looks.size() else null, label, PropFeel.material(k.id))
		n._mats.append(m)
		n.set_surface_override_material(s, m)
	n._launch(xf, PropLibrary.size(k.id), at, dir, how, power)
	parent.add_child(n)
	n.global_position = xf.origin
	n._ask_walls()
	n._fit()
	n._show(1.0)
	return n


## `who` fell out of it: the pieces must not hide them.
func keep_off(who: HunterBody) -> void:
	_who = who


func count() -> int:
	return _n


## Everything that is still flying goes away at once (new map, a film starts).
static func clear(parent: Node) -> void:
	for c in parent.get_children():
		if c is PropBreak:
			c.queue_free()


func _launch(xf: Transform3D, size: Vector3, at: Vector3, dir: Vector3, how: String, power: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_life = PH.BREAK_TIME
	var q := xf.basis.get_rotation_quaternion()
	var mid := Vector3(0, size.y * 0.5, 0)
	var big := size.length()
	var hit := q * mid
	if at != Vector3.INF: # (never beside it: lag, a hit on something that stands out)
		var room := AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
		hit = q * (q.inverse() * (at - xf.origin)).clamp(room.position, room.end)
	var way := dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	var heavy := 0.0
	for i in _n:
		heavy = maxf(heavy, _data.mass[i])
	var rest := PackedVector4Array()
	_pos.resize(_n)
	_was.resize(_n)
	_vel.resize(_n)
	_spin.resize(_n)
	_floor_at.resize(_n)
	_size.resize(_n)
	_size_was.resize(_n)
	_ends.resize(_n)
	_wall_for.resize(_n)
	_push.resize(_n)
	_aside.resize(_n)
	_falls.resize(_n)
	_still.resize(_n)
	for i in _n:
		var c := _data.centre[i]
		var p := q * c
		var kind: Array = STUFF[_data.stuff[i]]
		var light: float = float(kind[3]) * clampf(pow(heavy / maxf(_data.mass[i], 0.001), 0.16), 1.0, 1.7) # small ones fly further
		var out := p - q * mid
		out = Vector3(out.x, out.y * 0.6, out.z) / maxf(big * 0.5, 0.15) # 0 in the middle .. 1 at the edge
		var v := out * PH.BREAK_BURST + Vector3.UP * rng.randf_range(0.5, 1.0) * PH.BREAK_LIFT
		var push := Vector3.ZERO
		var arm := p - hit
		match how:
			"blast": # away from the grenade, the near side hardest
				var far := p + way * (dir.length() if dir.length() > 0.01 else 1.0)
				push = (far.normalized() if far.length() > 0.01 else Vector3.UP) * PH.BREAK_BLAST * clampf(1.6 / (0.8 + dir.length() * 0.5), 0.5, 1.3)
				push.y = absf(push.y) * 0.5 + PH.BREAK_BLAST * 0.28
			"shot": # the whole thing is blown away, most where the pellets went in
				var near := exp(-arm.length_squared() / pow(0.45 * big + 0.15, 2.0))
				push = way * PH.BREAK_SHOT * lerpf(0.5, 1.0, power) * lerpf(0.55, 1.15, near)
			_: # one bullet: it pops round the hole, the rest falls apart
				var beside := arm - way * arm.dot(way)
				var near := exp(-beside.length_squared() / pow(0.3 * big + 0.1, 2.0))
				push = way * PH.BREAK_BULLET * lerpf(0.7, 1.5, power) * lerpf(0.3, 1.0, near) + beside.normalized() * PH.BREAK_BULLET * 0.45 * near
		push.y = maxf(push.y, -0.5) # (a shot from above does not nail it to the floor)
		var shake := Vector3(rng.randfn(), rng.randfn(), rng.randfn())
		_vel[i] = (v + push * rng.randf_range(0.8, 1.2)) * light + shake * 0.35
		if _vel[i].y > PH.BREAK_HIGH: # (all of them must come down again before they go)
			_vel[i].y = PH.BREAK_HIGH + (_vel[i].y - PH.BREAK_HIGH) * 0.15
		var r := maxf(_data.spread[i], 0.02)
		var torque := arm.cross(push) * 0.35 / maxf(r * r, 0.01)
		_spin[i] = (torque + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * PH.BREAK_SPIN / sqrt(maxf(r, 0.04) * 4.0)).limit_length(PH.BREAK_SPIN * 2.6 / sqrt(maxf(r, 0.05) * 4.0))
		_pos[i] = p
		_was[i] = p
		_rot.append(q)
		_rot_was.append(q)
		_pts.append(_data.points.slice(i * BreakData.POINTS, (i + 1) * BreakData.POINTS))
		var lie := Quaternion(_data.bow_turn[i].x, _data.bow_turn[i].y, _data.bow_turn[i].z, _data.bow_turn[i].w)
		_along.append(lie * Vector3(_data.bow_shape[i].x, 0, 0))
		_across.append(lie * Vector3(0, _data.bow_shape[i].y, 0))
		var thin := lie * Vector3.BACK
		var thick := 0.0
		for c2 in _pts[i]:
			thick = maxf(thick, absf(c2.dot(thin)))
		_thin.append(thin if thick < _data.bow_shape[i].y * 0.4 else Vector3.ZERO)
		var leaf := q * _thin[i] # which way it faces
		if _thin[i] != Vector3.ZERO and absf(leaf.y) < 0.6 and maxf(absf((q * _along[i]).y), absf((q * _across[i]).y)) > 0.22:
			# the side of a box opens outwards like a petal: standing, it would hide whoever falls out
			var over := Vector3(leaf.x, 0, leaf.z).normalized()
			if over.dot(out + push * 0.02) < 0.0:
				over = -over
			_spin[i] = _spin[i] * 0.3 + Vector3.UP.cross(over) * rng.randf_range(PH.BREAK_OPEN * 0.8, PH.BREAK_OPEN * 1.25)
		_size[i] = 1.0
		_size_was[i] = 1.0
		# the small ones go first; the last is gone at _life
		_ends[i] = _life - PH.BREAK_FADE - rng.randf_range(0.0, 0.35) * (1.0 - clampf(_data.reach[i] / maxf(big * 0.4, 0.05), 0.0, 1.0)) - rng.randf_range(0.0, 0.12)
		for k in SPOTS:
			_floor.append(Plane(Vector3.UP, 0.0))
		_floor_at[i] = Vector3.INF
		_wall.append(Plane(Vector3.UP, -100.0))
		rest.append(Vector4(c.x, c.y, c.z, 0))
	for m in _mats:
		m.set_shader_parameter("rest", _filled(rest))
		m.set_shader_parameter("bow_turn", _filled(_data.bow_turn))
		m.set_shader_parameter("bow_shape", _filled(_data.bow_shape))


static func _filled(a: PackedVector4Array) -> PackedVector4Array:
	var out := a.duplicate()
	out.resize(MOST)
	return out


func _ask_walls() -> void:
	var mid := Vector3.UP * 0.1
	for p in _pos:
		mid.y = maxf(mid.y, minf(p.y, 1.0))
	var far := 0.0
	for i in _n:
		far = maxf(far, Vector2(_pos[i].x, _pos[i].z).length() + _data.reach[i])
	for k in 8:
		var way := Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0))
		var hit := _ray(mid, mid + way * (far + 0.8))
		if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.3:
			continue
		var to := -(hit["normal"] as Vector3)
		if _beside.size() < 4 and not _beside.any(func(b: Vector3) -> bool: return b.dot(to) > 0.95):
			_beside.append(to)
	_side.resize(_n * _beside.size())
	_side_for.resize(_n * _beside.size())
	for i in _n:
		_ask_floors(i)
		_ask_wall(i, 0.1)
		for k in _beside.size():
			_ask_side(i, k)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var here := global_position
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(here + from, here + to, PH.LAYER_WORLD))


## How many places under piece `i` count: a small one has the same floor everywhere.
func _spots(i: int) -> int:
	return SPOTS if _data.reach[i] > 0.2 else 1


func _ask_floors(i: int) -> void:
	_floor_at[i] = _pos[i]
	for k in _spots(i):
		_ask_floor(i, k)


## What is under piece `i`: under its middle (k = 0), its ends, its sides. A board over the edge of a table has the table under one end only.
func _ask_floor(i: int, k: int) -> void:
	var at := _pos[i]
	if k > 0:
		at += _rot[i] * ((_along[i] if k < 3 else _across[i]) * (0.85 if k % 2 == 1 else -0.85))
	var known := _floor[i * SPOTS + k]
	var up := 0.05 + clampf(-known.distance_to(at), 0.0, 1.0) # (a fast one may be under the floor for a moment: look from above it)
	var hit := _ray(at + Vector3.UP * up, at + Vector3.DOWN * 6.0)
	if hit.is_empty():
		known = Plane(Vector3.UP, -100.0)
	elif (hit["normal"] as Vector3).y > 0.3: # (inside something: what we knew stays)
		known = Plane(hit["normal"], (hit["position"] as Vector3) - global_position)
	_floor[i * SPOTS + k] = known


## Is there something in the way of piece `i` within the next `ahead` seconds?
func _ask_wall(i: int, ahead: float) -> void:
	var v := _vel[i] + _push[i]
	var l := v.length()
	if l < 0.2:
		return
	var hit := _ray(_pos[i], _pos[i] + v * (ahead + _data.reach[i] / l))
	if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.7 and (hit["normal"] as Vector3).dot(v) < 0.0:
		_wall[i] = Plane(hit["normal"], (hit["position"] as Vector3) - global_position)
		_wall_for[i] = 0.3


## How far is piece `i` from the `k`th wall beside the prop? (One that slides along it or turns does not run into it, but its corners do.)
func _ask_side(i: int, k: int) -> void:
	var j := i * _beside.size() + k
	var hit := _ray(_pos[i], _pos[i] + _beside[k] * (_data.reach[i] + 0.1))
	_side_for[j] = 0.0
	if not hit.is_empty() and (hit["normal"] as Vector3).dot(_beside[k]) < -0.7:
		_side[j] = Plane(hit["normal"], (hit["position"] as Vector3) - global_position)
		_side_for[j] = 0.1


func _physics_process(delta: float) -> void:
	var dt := delta * HunterBody.pace
	_age += dt
	if _age >= _life:
		queue_free()
		return
	_tick += 1
	_bend = minf(_age / PH.BREAK_BEND, 1.0)
	var eye := Vector3.INF
	var cam := get_viewport().get_camera_3d()
	if cam:
		eye = cam.global_position - global_position
	_who_at.clear()
	if is_instance_valid(_who) and _age > 0.05:
		for bone: String in ["Hips", "Head"]:
			_who_at.append(_who.sk.global_transform * _who.sk.get_bone_global_pose(_who.sk.find_bone(bone)).origin - global_position)
		if eye != Vector3.INF:
			_look_at_them(eye)
	for i in _n:
		_was[i] = _pos[i]
		_rot_was[i] = _rot[i]
		_size_was[i] = _size[i]
		if _age > _ends[i]:
			_size[i] = clampf(1.0 - (_age - _ends[i]) / PH.BREAK_FADE, 0.0, 1.0)
		if eye != Vector3.INF:
			_make_room(i, eye, dt)
		if _still[i] == 0:
			_fly(i, dt)
	_fit()


func _fly(i: int, dt: float) -> void:
	var kind: Array = STUFF[_data.stuff[i]]
	var v := _vel[i]
	var w := _spin[i]
	v.y -= 9.8 * dt
	v *= maxf(1.0 - float(kind[2]) * dt, 0.0)
	w *= maxf(1.0 - (0.4 + float(kind[2]) * 0.6) * dt, 0.0)
	_vel[i] = v
	var step := (v + _push[i]) * dt
	var reach := _data.reach[i]
	if (_tick + i) % 4 == 0 or step.length() > minf(reach, 0.06): # (a fast one every time: it must not jump through)
		_ask_wall(i, 0.08)
	var p := _pos[i] + step
	var turn := w.length()
	if turn > 0.01:
		_rot[i] = (Quaternion(w / turn, turn * dt) * _rot[i]).normalized()
	var spots := _spots(i)
	_ask_floor(i, (_tick + i) % spots if spots > 1 else 0)
	var walls := _beside.size()
	if walls > 0:
		_ask_side(i, (_tick + i) % walls)
	_wall_for[i] -= dt
	var k2 := maxf(_data.spread[i] * _data.spread[i], 0.0004)
	var pts := PackedVector3Array()
	var stands := false
	var leans := Vector3.ZERO # away from the wall it touches
	var feet := PackedVector3Array()
	var ends := _rot[i] * _along[i]
	var flanks := _rot[i] * _across[i]
	for side in walls + 2: # the floor, what it runs into, the walls beside it
		if side == 1 and _wall_for[i] <= 0.0 or side > 1 and _side_for[i * walls + side - 2] <= 0.0:
			continue
		var plane: Plane = _floor[i * SPOTS] if side == 0 else (_wall[i] if side == 1 else _side[i * walls + side - 2])
		if side > 0:
			var off := plane.distance_to(p)
			if off < 0.01 and off > -1.0: # its middle never gets behind a wall
				p += plane.normal * (0.01 - off)
			elif off > reach or off < -1.0:
				continue
		elif spots == 1 and (plane.distance_to(p) > reach or plane.distance_to(p) < -1.0):
			continue
		if pts.is_empty():
			pts = Transform3D(Basis(_rot[i]), Vector3.ZERO) * _pts[i]
		var deep := 0.0
		var n := plane.normal
		for r in pts:
			if side == 0 and spots > 1: # the floor under this corner
				var a := r.dot(ends) / maxf(ends.length_squared(), 0.0001)
				var b := r.dot(flanks) / maxf(flanks.length_squared(), 0.0001)
				var k := 0
				if maxf(absf(a), absf(b)) > 0.45:
					k = (1 if a > 0.0 else 2) if absf(a) > absf(b) else (3 if b > 0.0 else 4)
				plane = _floor[i * SPOTS + k]
				n = plane.normal
			var h := plane.distance_to(p + r)
			if h > 0.004 or h < -0.6:
				continue
			if side == 0:
				feet.append(r)
			else:
				leans = n
			deep = minf(deep, h)
			var u := v + w.cross(r)
			var into := u.dot(n)
			if into < 0.0:
				var rn := r.cross(n)
				var bounce: float = float(kind[0]) if into < -0.7 else 0.0
				var j := -(1.0 + bounce) * into / (1.0 + rn.length_squared() / k2)
				v += n * j
				w += rn * (j / k2)
				var along := u - n * into
				var speed := along.length()
				if speed > 0.001:
					var t := along / speed
					var rt := r.cross(t)
					var f := minf(float(kind[1]) * j, speed / (1.0 + rt.length_squared() / k2))
					v -= t * f
					w -= rt * (f / k2)
		p -= n * deep * 0.6
		stands = side == 0 and not feet.is_empty() or stands
	if stands:
		var flat := _rot[i] * _thin[i]
		var upright := absf(flat.y) < 0.8 if _thin[i] != Vector3.ZERO else absf(ends.y) > 0.25
		upright = upright and _falls[i] < 0.9 # (something round, or wedged in, cannot)
		if upright: # a sheet on its edge, or anything that stands taller than half a metre: over it goes
			var over := flat if flat.y < 0.0 else -flat # the way its top goes
			if _thin[i] == Vector3.ZERO:
				over = Vector3(ends.x, 0, ends.z) * signf(ends.y)
				over = (over if over.length() > 0.02 else flanks).normalized()
			if leans.dot(over) < -0.1: # (off the wall, into the room)
				over = -over
			w += Vector3.UP.cross(over) * PH.BREAK_FALL * dt
			_falls[i] += dt
		var calm := 1.0 + maxf(_age - 0.8, 0.0) * 4.0 # (all must lie still before they go)
		w *= maxf(1.0 - (1.0 if upright else 5.0 * calm) * dt, 0.0)
		v *= maxf(1.0 - 1.2 * calm * dt, 0.0)
		if v.length() < 0.5 and w.length() < 1.5 and not upright:
			var tips := _tips(feet, Vector3.UP, _data.spread[i] * 0.15) if leans == Vector3.ZERO else Vector3.ZERO
			if tips != Vector3.ZERO: # standing on a corner, or half over the edge of a table
				w += Vector3.UP.cross(tips) * 9.0 * dt
			elif v.length() < 0.35 and w.length() < 1.2 and _push[i].length_squared() < 0.01:
				if _floor_at[i].distance_squared_to(p) > 0.0001: # is all of that still under it?
					_pos[i] = p
					_ask_floors(i)
				else:
					_still[i] = 1
	_pos[i] = p
	_vel[i] = v
	_spin[i] = w


## The way something standing on `feet` (from its middle) falls over: zero = it stands well, at least `firm` beyond the middle on every side.
static func _tips(feet: PackedVector3Array, n: Vector3, firm: float) -> Vector3:
	var a := n.cross(Vector3.RIGHT if absf(n.x) < 0.7 else Vector3.BACK).normalized()
	var b := n.cross(a)
	var least := firm
	var out := Vector3.ZERO
	for way: Vector3 in [a, b, -a, -b, (a + b) * 0.707, (a - b) * 0.707, (b - a) * 0.707, (a + b) * -0.707]:
		var far := -INF
		for f in feet:
			far = maxf(far, f.dot(way))
		if far < least:
			least = far
			out = way
	return out


## Where the one who fell out is, as the camera sees them.
func _look_at_them(eye: Vector3) -> void:
	var way := (_who_at[0] + _who_at[1]) * 0.5 - eye
	if way.length() < 0.4:
		way = Vector3.FORWARD * 0.4
	way = way.normalized()
	var left := Vector3.UP.cross(way)
	left = left.normalized() if left.length() > 0.05 else Vector3.RIGHT
	_view = Basis(left, way.cross(left), way)
	for k in _who_at.size():
		var q := (_who_at[k] - eye) * _view # (how far left, up and away)
		var at := Vector2(q.x, q.y) / maxf(q.z, 0.3)
		var body := Rect2(at, Vector2.ZERO).grow(0.2 / maxf(q.z, 0.3))
		_view_box = body if k == 0 else _view_box.merge(body)


## The one who tumbles out must stay in the picture: a piece on top of them or between them and the camera moves off to the side, one right
## at the camera shrinks. (_fly moves it, so that it stops at walls.)
func _make_room(i: int, eye: Vector3, dt: float) -> void:
	var reach := _data.reach[i]
	var near := _pos[i].distance_to(eye)
	if near < reach + 0.45:
		_size[i] = minf(_size[i], clampf((near - 0.25) / (reach + 0.2), 0.0, 1.0))
	var want := Vector3.ZERO
	if not _who_at.is_empty() and near < 12.0 and reach > 0.07: # (crumbs hide nobody)
		var off := _pos[i] - Geometry3D.get_closest_point_to_segment(_pos[i], _who_at[0], _who_at[1])
		var room := minf(reach * 0.5, 0.35) + 0.2
		if off.length() < room:
			var flat := Vector3(off.x, 0, off.z)
			want = (flat.normalized() if flat.length() > 0.03 else _view.x * (1.0 if i % 2 == 0 else -1.0)) * (room - off.length()) * 8.0
		var lo := Vector3.INF
		var hi := -Vector3.INF
		var top := -INF
		for c in Transform3D(Basis(_rot[i]), _pos[i]) * _pts[i]:
			var q := (c - eye) * _view
			if q.z > 0.15:
				q = Vector3(q.x / q.z, q.y / q.z, q.z)
				lo = lo.min(q)
				hi = hi.max(q)
				top = maxf(top, c.y)
		var them := minf(((_who_at[0] - eye) * _view).z, ((_who_at[1] - eye) * _view).z)
		if lo.z < them and top > minf(_who_at[0].y, _who_at[1].y) and Rect2(lo.x, lo.y, hi.x - lo.x, hi.y - lo.y).intersects(_view_box):
			var away := (lo.z + hi.z) * 0.5
			var go_left := (_view_box.end.x - lo.x) * away
			var go_right := (hi.x - _view_box.position.x) * away
			if _aside[i] == 0:
				_aside[i] = 1 if go_left < go_right else -1
			if _blocked(i, _view.x * _aside[i]) and not _blocked(i, _view.x * -_aside[i]):
				_aside[i] = -_aside[i]
			want += _view.x * _aside[i] * clampf((go_left if _aside[i] > 0 else go_right) * 6.0, 0.5, PH.BREAK_ASIDE)
	_push[i] = _push[i].lerp(want.limit_length(PH.BREAK_ASIDE), minf(12.0 * dt, 1.0))
	if want != Vector3.ZERO:
		_still[i] = 0


## Does piece `i` touch a wall that way?
func _blocked(i: int, way: Vector3) -> bool:
	for k in _beside.size():
		var j := i * _beside.size() + k
		if _side_for[j] > 0.0 and _beside[k].dot(way) > 0.5 and _side[j].distance_to(_pos[i]) < _data.reach[i] * 0.6 + 0.05:
			return true
	return _wall_for[i] > 0.0 and _wall[i].normal.dot(way) < -0.5 and _wall[i].distance_to(_pos[i]) < _data.reach[i] * 0.6 + 0.05


## The box round all pieces, no bigger than it must be: every lamp with a shadow that it touches has to draw its shadows again.
func _fit() -> void:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in _n:
		var r := Vector3.ONE * (_data.reach[i] * 1.1)
		lo = lo.min(_pos[i].min(_was[i]) - r)
		hi = hi.max(_pos[i].max(_was[i]) + r)
	custom_aabb = AABB(lo, hi - lo)


func _process(_delta: float) -> void:
	_show(Engine.get_physics_interpolation_fraction())


func _show(f: float) -> void:
	var place := PackedVector4Array()
	var turn := PackedVector4Array()
	place.resize(MOST)
	turn.resize(MOST)
	for i in _n:
		var p := _was[i].lerp(_pos[i], f)
		var q := _rot_was[i].slerp(_rot[i], f)
		place[i] = Vector4(p.x, p.y, p.z, lerpf(_size_was[i], _size[i], f))
		turn[i] = Vector4(q.x, q.y, q.z, q.w)
	for m in _mats:
		m.set_shader_parameter("place", place)
		m.set_shader_parameter("turn", turn)
		m.set_shader_parameter("bent", _bend)
