class_name ViewArms
extends HunterBody
## The local player's own arms (1.26.0: their own model, assets/arms, made by tools/blender/build_arms.py and
## friends; before that they were cut out of the character others see). One pair for everybody: bare with a
## watch, in a black shirt, or bare with a cord bracelet, each with its own skin. Lives under the camera in ViewGun.
## The skeleton and every grip are HunterBody's. Only the elbows are free: each forearm runs partly straight on
## from the hand, partly towards a point below the screen. There is no shoulder: the upper arm is always out of view.

const MODEL := "res://assets/arms/arms.glb"
const DIR := "res://assets/arms/"
const SHOULDER_L := Vector3(-0.30, -0.62, 0.02)
const SHOULDER_R := Vector3(0.34, -0.50, 0.12)
## What each person wears: parts of the model.
const WEARS := {
	"tee": ["Hands", "Forearms", "WatchBody", "WatchMetal", "WatchFace"],
	"tie": ["Hands", "Sleeves", "Buttons"],
	"laststand": ["Hands", "Forearms", "Bracelet", "BraceletMark"],
}

## The watch: an LCD that shows what is left of the round, drawn by the shader (no font, no viewport).
const WATCH_SHADER := "shader_type spatial;
render_mode specular_schlick_ggx;
uniform float fov_override = 54.0;
uniform float z_clip_scale = 0.5;
uniform int seconds = 0;
uniform float hurry = 0.0;
void vertex() {
	float aspect = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
	float f = sign(PROJECTION_MATRIX[1][1]) / tan(fov_override * PI / 360.0);
	PROJECTION_MATRIX[0][0] = f / aspect;
	PROJECTION_MATRIX[1][1] = f;
	Z_CLIP_SCALE = z_clip_scale;
}
float bar(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	vec2 q = abs(p - a - d * t);
	return 1.0 - smoothstep(0.085, 0.115, q.x + q.y);
}
float digit(vec2 p, int n) { // p: 0..1 across, 0..2 down
	int on[10] = int[10](119, 36, 93, 109, 46, 107, 123, 37, 127, 111);
	int s = on[clamp(n, 0, 9)];
	float v = 0.0;
	if ((s & 1) != 0) v = max(v, bar(p, vec2(0.22, 0.1), vec2(0.78, 0.1)));
	if ((s & 2) != 0) v = max(v, bar(p, vec2(0.1, 0.22), vec2(0.1, 0.88)));
	if ((s & 4) != 0) v = max(v, bar(p, vec2(0.9, 0.22), vec2(0.9, 0.88)));
	if ((s & 8) != 0) v = max(v, bar(p, vec2(0.22, 1.0), vec2(0.78, 1.0)));
	if ((s & 16) != 0) v = max(v, bar(p, vec2(0.1, 1.12), vec2(0.1, 1.78)));
	if ((s & 32) != 0) v = max(v, bar(p, vec2(0.9, 1.12), vec2(0.9, 1.78)));
	if ((s & 64) != 0) v = max(v, bar(p, vec2(0.22, 1.9), vec2(0.78, 1.9)));
	return v;
}
void fragment() {
	vec2 p = vec2(UV.x, UV.y);
	vec3 glass = mix(vec3(0.46, 0.53, 0.42), vec3(0.40, 0.47, 0.37), p.y);
	float ink = 0.0;
	int m = seconds / 60;
	int s = seconds % 60;
	vec2 q = (p - vec2(0.10, 0.30)) / vec2(0.185, 0.21);
	ink = max(ink, digit(q, m % 10));
	ink = max(ink, digit(q - vec2(1.72, 0.0), s / 10));
	ink = max(ink, digit(q - vec2(2.98, 0.0), s % 10));
	vec2 c = abs(q - vec2(1.36, 0.65));
	vec2 c2 = abs(q - vec2(1.36, 1.35));
	ink = max(ink, max(step(max(c.x, c.y), 0.10), step(max(c2.x, c2.y), 0.10)) * step(0.5, fract(TIME)));
	float frame = max(step(abs(p.y - 0.23), 0.010), step(abs(p.y - 0.79), 0.010)) * step(abs(p.x - 0.5), 0.43);
	ink = max(ink, frame);
	float tick = step(abs(p.y - 0.885), 0.030) * step(0.07, p.x) * step(p.x, 0.07 + 0.86 * float(s) / 59.0) * step(0.25, fract(p.x * 22.0));
	ink = max(ink, tick);
	float top = step(abs(p.y - 0.13), 0.035) * step(abs(p.x - 0.5), 0.16) * step(0.35, fract(p.x * 17.0));
	ink = max(ink, top * 0.9);
	vec3 col = mix(glass, vec3(0.05, 0.06, 0.05), ink * 0.88);
	float edge = max(abs(p.x - 0.5), abs(p.y - 0.5));
	col = mix(col, vec3(0.02), smoothstep(0.465, 0.485, edge));
	ALBEDO = col;
	EMISSION = mix(vec3(0.10, 0.16, 0.12), vec3(0.50, 0.10, 0.04), hurry) * (1.0 - ink) * step(edge, 0.47) * 0.5;
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}"

const SICK := "_sick" # on a look's name: infected, with a green shirt like others see (PropLibrary.INFECTED_SHIRT)
static var _looks := {} # name -> material

var _watch: ShaderMaterial = null


static func make_arms(look: String) -> ViewArms:
	var a := ViewArms.new()
	a.name = "Arms"
	var m := (load(MODEL) as PackedScene).instantiate()
	a.add_child(m)
	a._bind(m)
	a._wear(look)
	for i in COUNT: # bones nothing is skinned to stay out of the way
		a._d[i] = Transform3D.IDENTITY
	return a


## "tee", "tie" or "laststand" for a character scene.
static func look_of(scene: PackedScene) -> String:
	for k: String in WEARS:
		if scene.resource_path.contains(k):
			return k
	return "tee"


func _dress(_m: Material) -> void:
	pass # (see _wear)


func _wear(look: String) -> void:
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		mi.visible = str(mi.name) in (WEARS[bare(look)] as Array)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		var part := str(mi.name)
		if part == "WatchFace":
			_watch = ShaderMaterial.new()
			_watch.shader = Fx.shader("watch", WATCH_SHADER)
			_watch.set_shader_parameter("z_clip_scale", ViewGun.CLIP)
			mi.set_surface_override_material(0, _watch)
		else:
			mi.set_surface_override_material(0, _look_material(part, look))


## The look without what was added to its name: SICK, or ":rrggbb", a shirt dyed in that colour (the shooter modes' sides).
static func bare(look: String) -> String:
	return look.get_slice(":", 0).trim_suffix(SICK)


static func _look_material(part: String, look: String) -> Material:
	var key := part
	var dyed := look.get_slice(":", 1) if ":" in look else ""
	look = look.get_slice(":", 0)
	if part == "Hands" or part == "Forearms":
		key = "skin_" + look
	elif part == "Buttons":
		key = "button"
	elif part == "Sleeves" and dyed != "":
		key += ":" + dyed
	elif part == "Sleeves" and look.ends_with(SICK):
		key += SICK
	if _looks.has(key):
		return _looks[key]
	var m := StandardMaterial3D.new()
	var sick := key.ends_with(SICK)
	match bare(key):
		"skin_tee", "skin_tie", "skin_laststand":
			m.albedo_texture = load(DIR + key.trim_suffix(SICK) + ".jpg")
			if sick:
				m.albedo_color = Color(0.70, 0.92, 0.60)
			m.normal_enabled = true
			m.normal_texture = load(DIR + "skin_normal.png")
			m.normal_scale = 1.15
			var orm: Texture2D = load(DIR + "skin_orm.jpg")
			m.roughness_texture = orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.ao_enabled = true
			m.ao_texture = orm
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.ao_light_affect = 0.35
			m.metallic_specular = 0.42
			# (No subsurface scattering: side by side nobody could tell, but the first picture with it makes the engine
			# compile every material of the map again. That was a frozen screen of 4 s the first time you hunted.)
			m.rim_enabled = true # the soft light skin catches at its edge
			m.rim = 0.12
			m.rim_tint = 0.7
		"Sleeves":
			m.albedo_color = Color(0.20, 0.38, 0.07) if sick else (Color(0.175, 0.175, 0.20) if dyed == "" else Color.html(dyed) * 1.15)
			m.albedo_texture = cloth()[0]
			m.normal_enabled = true
			m.normal_texture = cloth()[1]
			m.normal_scale = 0.55
			m.uv1_scale = Vector3(34, 34, 1)
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.82
			m.metallic_specular = 0.3
			m.rim_enabled = true # a little fluff on the cloth: its edge is never quite black
			m.rim = 0.35
			m.rim_tint = 0.2
		"button":
			m.albedo_color = Color(0.2, 0.2, 0.21)
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.28
		"WatchBody":
			m.albedo_color = Color(0.05, 0.052, 0.058)
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.46
		"WatchMetal":
			m.albedo_color = Color(0.72, 0.73, 0.75)
			m.metallic = 1.0
			m.roughness = 0.3
		"Bracelet", "BraceletMark":
			m.albedo_color = Color(0.25, 0.28, 0.14) if key == "Bracelet" else Color(0.9, 0.42, 0.08)
			m.albedo_texture = cord()
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.9
	_looks[key] = ViewGun.lens(m)
	return _looks[key]


## A fine twill: [colour, bumps], made once.
static var _cloth: Array = []


static func cloth() -> Array:
	if _cloth.is_empty():
		var n := 64
		var h := Image.create(n, n, false, Image.FORMAT_RF)
		var c := Image.create(n, n, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for y in n:
			for x in n:
				var warp := posmod(x / 4 + y / 4, 4) < 2 # two over, two under, one step on in every row
				var u := (x % 4 + 0.5) / 4.0
				var v := (y % 4 + 0.5) / 4.0
				var k := sin(u * PI) if warp else sin(v * PI)
				h.set_pixel(x, y, Color(k * (1.0 if warp else 0.7) * 0.5, 0, 0))
				var g := (0.72 + 0.28 * k) * rng.randf_range(0.9, 1.0)
				c.set_pixel(x, y, Color(g, g, g))
		var b := Image.create(n, n, false, Image.FORMAT_RGB8)
		for y in n:
			for x in n:
				var dx := h.get_pixel(posmod(x + 1, n), y).r - h.get_pixel(posmod(x - 1, n), y).r
				var dy := h.get_pixel(x, posmod(y + 1, n)).r - h.get_pixel(x, posmod(y - 1, n)).r
				var nn := Vector3(-dx, dy, 0.7).normalized()
				b.set_pixel(x, y, Color(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, nn.z * 0.5 + 0.5))
		c.generate_mipmaps()
		b.generate_mipmaps()
		_cloth = [ImageTexture.create_from_image(c), ImageTexture.create_from_image(b)]
	return _cloth


## Strands that run aslant round a cord.
static var _cord: Texture2D = null


static func cord() -> Texture2D:
	if _cord == null:
		var n := 32
		var c := Image.create(n, n, false, Image.FORMAT_RGB8)
		for y in n:
			for x in n:
				var k := absf(sin((x + y) * PI / 8.0)) * 0.45 + 0.55
				c.set_pixel(x, y, Color(k, k, k))
		c.generate_mipmaps()
		_cord = ImageTexture.create_from_image(c)
	return _cord


## What is left of the round, on the wrist.
func set_watch(seconds: float, fov: float) -> void:
	if _watch:
		_watch.set_shader_parameter("seconds", clampi(ceili(seconds), 0, 599))
		_watch.set_shader_parameter("hurry", 1.0 if seconds < 30.0 and fmod(seconds, 1.0) > 0.5 else 0.0)
		_watch.set_shader_parameter("fov_override", fov)


## Both hands where `hand_l` and `hand_r` say (the bones, in camera space), elbows to suit.
## `bend_l`: 0 = the left forearm runs on straight from the hand, 1 = it points at the shoulder.
## `wing_r` (not zero) raises the right elbow out to the side by that much, the way a rifle held by the wrist of
## its stock is shouldered; otherwise that forearm fills the corner of the screen when aiming (1.31.0).
## `elbow_l` (not zero) does the same for the left elbow, for a hand that holds the handguard from its side (1.37.0).
func reach(bend_l := 0.62, bend_r := 0.62, wing_r := Vector3.ZERO, elbow_l := Vector3.ZERO) -> void:
	_reach(B.UAR, _hand_r, SHOULDER_R + wing_r, bend_r if wing_r == Vector3.ZERO else 1.0)
	_reach(B.UAL, _hand_l, SHOULDER_L + elbow_l, bend_l if elbow_l == Vector3.ZERO else maxf(bend_l, 0.95))
	_apply()


func left() -> Transform3D:
	return _hand_l


func right() -> Transform3D:
	return _hand_r


func move_hand(side: int, t: Transform3D, pose: PackedFloat32Array, by: float) -> void:
	_to_hand(side, t, pose, by)


## Bend the fingers of one hand some of the way to another pose.
func pose_fingers(side: int, pose: PackedFloat32Array, by: float) -> void:
	for i in 25:
		_f_now[side][i] = lerpf(_f_now[side][i], pose[i], by)


func grenade(throw_t: float) -> void:
	if throw_t >= 0.0:
		var go := smoothstep(0.2, THROW_RELEASE + 0.06, throw_t)
		var p := Vector3(-0.25, -0.15, -0.37).lerp(Vector3(-0.10, -0.035, -0.53), go)
		var way := hand_basis(Vector3(0.25, 0.95, 0.15).lerp(Vector3(0.2, 0.25, -1.0), go), Vector3(-0.75, 0.0, 0.65).lerp(Vector3(-0.35, 1.0, 0.2), go))
		_throw_hand(Transform3D(way, p), throw_t)
	var had := ball != null
	_hold_ball(throw_t >= 0.0 and throw_t < THROW_RELEASE)
	if ball != null and not had:
		ViewGun.through_lens(ball)
		ViewGun._own_layer(ball)


## Hand where `h` says, forearm towards `to`, upper arm on from there.
func _reach(ua: int, h: Transform3D, to: Vector3, bend: float) -> void:
	var wrist := h.origin
	var l1 := _j[ua].distance_to(_j[ua + 1])
	var l2 := _j[ua + 1].distance_to(_j[ua + 2])
	var elbow := wrist + ((to - wrist).normalized() * bend - h.basis.y * (1.0 - bend)).normalized() * l2
	var down := ((to - elbow).normalized() + Vector3(0, -0.5, 0.5)).normalized()
	var shoulder := elbow + down * l1
	var ax := (wrist - shoulder).normalized()
	var pole := elbow - shoulder
	pole -= ax * pole.dot(ax)
	if pole.length() < 0.01:
		pole = Vector3(-1 if ua == B.UAL else 1, 0, 0)
	var r := place(_j[ua], _j[ua + 1], _j[ua + 2], _elbow_rest(ua), shoulder, elbow, wrist, pole.normalized())
	_d[ua] = r[0]
	_d[ua + 1] = r[1]
	_set_hand(ua, h)
