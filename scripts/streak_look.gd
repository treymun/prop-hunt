class_name StreakLook
extends RefCounted
## What the score streaks look like and sound like (1.34.0; 1.35.0 adds the Smoke Screen, Shield Drone, Gun Run, EMP, Guard Dogs): the Tripo models in assets/streaks/ (a plain stand-in if one is
## missing), their engines, lights and smoke, and the icons on the HUD and in the Locker. Everything here is only looks: the
## server runs the streaks (Streaks). The same on Low, Medium and High.

## The model of each kind, how tall/long it is drawn (m) and the yaw that makes it face -Z (its front).
const MODELS := {
	Streaks.SWEEP: ["plane", 7.5, 90.0], Streaks.JAM: ["plane", 7.5, 90.0], Streaks.DROP: ["crate", 1.35, 0.0], Streaks.DRONE: ["drone", 0.85, 0.0],
	Streaks.SENTRY: ["sentry", 1.5, 90.0], Streaks.ROCKET: ["rocket", 2.4, 0.0],
	Streaks.SHIELD: ["shield", 0.72, 0.0], Streaks.GUNRUN: ["gunship", 13.0, YAW_GUNSHIP], Streaks.EMP: ["emp", 0.95, YAW_EMP],
	Streaks.DOGS: ["robodog", 1.05, YAW_DOG],
}
const YAW_GUNSHIP := 90.0 # (its nose is down +X as made)
const YAW_EMP := 0.0
const YAW_DOG := 0.0
const SMOKECAN := ["smokecan", 0.46]
const CHUTE := ["chute", 4.6, 0.0]

static var _loaded := {}


static func _scene(name: String) -> PackedScene:
	if _loaded.has(name):
		return _loaded[name]
	var path := "res://assets/streaks/%s.glb" % name
	var s: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
	_loaded[name] = s
	return s


## A model scaled so its biggest side is `size` m, its bottom at the origin (or its middle: `centre`), turned by `yaw` degrees.
static func model(name: String, size: float, yaw := 0.0, centre := false) -> Node3D:
	var holder := Node3D.new()
	var s := _scene(name)
	var it: Node3D = s.instantiate() as Node3D if s != null else _stand_in(name)
	holder.add_child(it)
	var box := AABB()
	var first := true
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		var b := m.transform * m.get_aabb()
		var n: Node = m.get_parent()
		while n != null and n != it:
			if n is Node3D:
				b = (n as Node3D).transform * b
			n = n.get_parent()
		box = b if first else box.merge(b)
		first = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var big := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var k := size / maxf(big, 0.001)
	it.scale = Vector3.ONE * k
	var c := box.get_center() * k
	it.position = -Vector3(c.x, (c.y if centre else box.position.y * k), c.z)
	holder.rotation_degrees.y = 0.0
	it.rotate_y(deg_to_rad(yaw))
	it.position = it.position.rotated(Vector3.UP, deg_to_rad(yaw))
	return holder


## While a model is missing: plain shapes of about the right size.
static func _stand_in(name: String) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = {"crate": Color(0.35, 0.4, 0.25), "chute": Color(0.7, 0.65, 0.5), "plane": Color(0.6, 0.62, 0.64)}.get(name, Color(0.25, 0.27, 0.28))
	match name:
		"rocket", "plane":
			var c := CapsuleMesh.new()
			c.radius = 0.12
			c.height = 1.0
			mi.mesh = c
			mi.rotation_degrees.x = 90.0
		"chute":
			var sp := SphereMesh.new()
			sp.radius = 1.0
			sp.height = 1.0
			sp.is_hemisphere = true
			mi.mesh = sp
		_:
			var b := BoxMesh.new()
			b.size = Vector3(1, 0.8, 1) if name != "drone" else Vector3(1, 0.3, 1)
			mi.mesh = b
	mi.material_override = mat
	n.add_child(mi)
	return n


static func _loop(parent: Node3D, kind: String, db: float, unit: float, reach: float) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.stream(kind)
	a.volume_db = db
	a.unit_size = unit
	a.max_distance = reach
	a.bus = Sfx.bus("Effects")
	a.autoplay = true
	parent.add_child(a)


static func _glow(color: Color, r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 3.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _endless(p: CPUParticles3D, life: float) -> void:
	if p == null:
		return
	p.one_shot = false
	p.explosiveness = 0.0
	p.preprocess = 0.0
	p.remove_from_group("drifts")
	p.restart()


## The box round every mesh under `root`, in `root`'s own space (the extras go where the model really is).
static func _box_in(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		var xf := m.transform
		var n: Node = m.get_parent()
		while n != null and n != root:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := xf * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## A thin bright line (laser sights): one unit long down -Z, scaled to its length each picture.
static func _beam(color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1, 1, 1)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dot := _glow(color, 0.04)
	dot.name = "Dot"
	mi.add_child(dot)
	return mi


## Lay a beam from `from` (local) along -Z of its parent up to the first wall, at most `reach` m.
static func _lay_beam(v: Node3D, beam: MeshInstance3D, from: Vector3, reach: float, thick: float) -> void:
	var start := v.global_transform * from
	var fwd := -v.global_basis.z.normalized()
	var hit := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + fwd * reach, PH.LAYER_WORLD | PH.LAYER_PLAYERS))
	var len_ := reach if hit.is_empty() else start.distance_to(hit["position"])
	var s := v.global_basis.get_scale()
	beam.position = from + Vector3(0, 0, -len_ * 0.5) / maxf(s.z, 0.001)
	beam.scale = Vector3(thick, thick, maxf(len_, 0.01))
	var dot := beam.get_node_or_null("Dot") as Node3D
	if dot != null:
		dot.position = Vector3(0, 0, -0.5)
		dot.scale = Vector3(1.0 / thick, 1.0 / thick, 1.0 / maxf(len_, 0.01)) * 1.0


## A blinking or steady coloured lamp: a glow and, if `reach` > 0, a small light.
static func _lamp(parent: Node3D, at: Vector3, color: Color, r: float, reach: float, name_: String) -> Node3D:
	var n := Node3D.new()
	n.name = name_
	n.position = at
	n.add_child(_glow(color, r))
	if reach > 0.0:
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 0.7
		l.omni_range = reach
		l.shadow_enabled = false
		n.add_child(l)
	parent.add_child(n)
	return n


## A plane's lights: red on the left wing tip, green on the right, a white strobe on the tail (where the model's box says).
static func _plane_lights(root: Node3D, body: Node3D) -> void:
	var box := _box_in(root)
	var y := box.get_center().y
	var z := box.get_center().z + box.size.z * 0.05
	var tips := [Vector3(box.position.x + 0.12, y, z), Vector3(box.end.x - 0.12, y, z)]
	_lamp(root, tips[0], Color(1.0, 0.12, 0.08), 0.13, 0.0, "PortLamp")
	_lamp(root, tips[1], Color(0.15, 1.0, 0.3), 0.13, 0.0, "StarLamp")
	_lamp(root, Vector3(0, box.end.y - 0.15, box.end.z - 0.2), Color(1, 1, 1), 0.16, 0.0, "Strobe")
	root.set_meta("tips", tips)
	var belly := _lamp(root, Vector3(0, box.position.y + 0.1, box.get_center().z), Color(1.0, 0.25, 0.1), 0.11, 0.0, "Beacon")
	belly.set_meta("beacon", true)
	body.set_meta("plane", true)


## Two white contrails off a plane's wing tips (once it is in the world).
static func _contrails(v: Node3D) -> void:
	if not v.has_meta("tips"):
		return
	for tip: Vector3 in v.get_meta("tips"):
		var t := Fx.emit(v, v.global_transform * tip, Fx.quad("smoke"), {"amount": 420, "exact": true, "life": 3.0, "life_rand": 0.05, "dir": Vector3.BACK,
			"spread": 2.0, "vel": Vector2(0.0, 0.2), "grav": Vector3.ZERO, "damp": 0.2, "scale": Vector2(1.3, 1.5), "grow": Vector2(0.55, 2.6), "spin": 6.0,
			"ramp": [Color(1, 1, 1, 0.0), Color(0.97, 0.97, 1.0, 0.32), Color(0.95, 0.95, 0.97, 0.16), Color(0.95, 0.95, 0.97, 0.0)]})
		_endless(t, 3.0)
		if t != null:
			t.position = tip


## Spinning blades in a drone's four ducts: see-through discs (a blade blur) at the corners of its box.
static func _rotors(root: Node3D) -> void:
	var box := _box_in(root)
	var r := minf(box.size.x, box.size.z) * 0.2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _blur_tex()
	m.albedo_color = Color(0.75, 0.78, 0.8, 0.55)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c := box.get_center()
	var y := box.position.y + box.size.y * 0.72
	var i := 0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(r * 2.0, r * 2.0)
			mi.mesh = q
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.rotation.x = -PI * 0.5
			var hub := Node3D.new()
			hub.name = "Rotor%d" % i
			hub.position = Vector3(c.x + sx * (box.size.x * 0.5 - r * 1.05), y, c.z + sz * (box.size.z * 0.5 - r * 1.05))
			hub.add_child(mi)
			root.add_child(hub)
			i += 1


static var _blur: Texture2D


## Two faint blades smeared round a circle, darker at the tips.
static func _blur_tex() -> Texture2D:
	if _blur != null:
		return _blur
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5)
			var r := d.length() / (n * 0.5)
			var a := 0.0
			if r < 1.0:
				var ang := fposmod(d.angle(), PI)
				a = (0.22 + 0.5 * pow(absf(cos(ang)), 6.0)) * smoothstep(1.0, 0.9, r) * (0.4 + 0.6 * r)
				if r < 0.12:
					a = 0.9
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_blur = ImageTexture.create_from_image(img)
	return _blur


## Everything a streak's thing is on every screen.
static func make(kind: int, owner: int, game: Node) -> Node3D:
	var root := Node3D.new()
	var m: Array = MODELS.get(kind, ["crate", 1.0, 0.0])
	var body := model(m[0], m[1], m[2], kind == Streaks.DRONE or kind == Streaks.ROCKET or kind == Streaks.SWEEP or kind == Streaks.JAM or kind == Streaks.SHIELD or kind == Streaks.GUNRUN)
	body.name = "Body"
	root.add_child(body)
	var me: Node = game.local_player()
	var friend: bool = me != null and (owner == me.peer_id or (me.side > 0 and game.get_player(owner) != null and game.get_player(owner).side == me.side))
	match kind:
		Streaks.SWEEP, Streaks.JAM:
			_loop(root, "plane_loop", -4.0, 40.0, 400.0)
			_plane_lights(root, body)
		Streaks.DROP:
			var chute := model(CHUTE[0], CHUTE[1], CHUTE[2])
			chute.name = "Chute"
			chute.position.y = 0.95 # (its lines end on the crate's lid)
			root.add_child(chute)
			_loop(root, "chute_loop", -8.0, 8.0, 60.0)
			root.set_meta("smoke", false)
			root.set_meta("friend", friend)
		Streaks.DRONE:
			_loop(root, "drone_loop", 0.0, 7.0, 70.0)
			var col := Color(1.0, 0.15, 0.1) if not friend else Color(0.3, 1.0, 0.4)
			_rotors(root)
			var box := _box_in(root)
			var eye := _lamp(root, Vector3(0, box.get_center().y, box.position.z + 0.04), col, 0.035, 1.6, "Eye")
			eye.set_meta("from", eye.position)
			var beam := _beam(Color(col, 0.55))
			beam.name = "Beam"
			root.add_child(beam)
		Streaks.SENTRY:
			var col := Color(1.0, 0.15, 0.1) if not friend else Color(0.3, 1.0, 0.4)
			var eye := _lamp(root, Vector3(0, 1.05, -0.25), col, 0.04, 0.0, "Eye")
			var beam := _beam(Color(col, 0.45))
			beam.name = "Beam"
			root.add_child(beam)
			eye.set_meta("from", eye.position)
			_loop(root, "sentry_hum_loop", -10.0, 4.0, 30.0)
			body.scale = Vector3.ONE * 0.05 # (it unfolds: see after)
		Streaks.ROCKET:
			_loop(root, "rocket_loop", 6.0, 30.0, 400.0)
			var tail := MeshInstance3D.new() # (1.35.0) a soft glow that faces the eye, not a hard ball
			var tq := QuadMesh.new()
			tq.size = Vector2.ONE * 1.1
			tail.mesh = tq
			tail.material_override = Fx._flash_mat("glow", Color(1.0, 0.7, 0.35, 0.9))
			tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tail.name = "Flame"
			tail.position = Vector3(0, 0, 1.25)
			root.add_child(tail)
			var core := _glow(Color(1.0, 0.95, 0.85), 0.11)
			core.position = Vector3(0, 0, 1.22)
			root.add_child(core)
			var light := OmniLight3D.new()
			light.name = "Light"
			light.light_color = Color(1.0, 0.6, 0.3)
			light.light_energy = 3.0
			light.omni_range = 12.0
			light.position = Vector3(0, 0, 1.5)
			root.add_child(light)
		Streaks.SHIELD:
			_loop(root, "shield_loop", -8.0, 4.0, 30.0)
			var col := Color(0.3, 1.0, 0.85)
			var l := OmniLight3D.new()
			l.name = "Light"
			l.light_color = col
			l.light_energy = 0.8
			l.omni_range = 3.0
			root.add_child(l)
			var dome := MeshInstance3D.new() # the shield round its owner: only seen as it flares (shield_hit)
			dome.name = "Dome"
			var sm := SphereMesh.new()
			sm.radius = 1.0
			sm.height = 2.0
			sm.radial_segments = 48
			sm.rings = 24
			dome.mesh = sm
			var dm := ShaderMaterial.new()
			dm.shader = Fx.shader("streak_shield", SHIELD_SHADER)
			dm.set_shader_parameter("flash", 0.0)
			dome.material_override = dm
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dome.position = Vector3(-0.62, -1.0, -0.35)
			dome.scale = Vector3(0.95, 1.25, 0.95)
			root.add_child(dome)
			var under := _glow(Color(col, 0.9), 0.06) # the light under it that keeps on its owner
			under.position = Vector3(0, -0.15, 0)
			root.add_child(under)
		Streaks.GUNRUN:
			_plane_lights(root, body)
			var box := _box_in(root)
			for sx: float in [-1.0, 1.0]: # the two engines' glow at the back
				var g := _glow(Color(1.0, 0.6, 0.3), 0.32)
				g.name = "Burner"
				g.position = Vector3(sx * box.size.x * 0.09, box.get_center().y + box.size.y * 0.1, box.end.z - 0.2)
				root.add_child(g)
			var muzzle := _lamp(root, Vector3(0, box.get_center().y - box.size.y * 0.15, box.position.z + 0.3), Color(1.0, 0.75, 0.35), 0.45, 30.0, "Muzzle")
			muzzle.visible = false
			var jet := AudioStreamPlayer3D.new() # (one pass, not a loop: the recording is the whole fly-by)
			jet.stream = Sfx.stream("gunrun_jet")
			jet.volume_db = 6.0
			jet.unit_size = 70.0
			jet.max_distance = 700.0
			jet.bus = Sfx.bus("Effects")
			jet.autoplay = true
			root.add_child(jet)
		Streaks.EMP:
			var box := _box_in(root)
			var col := Color(0.45, 0.65, 1.0)
			var coil := _lamp(root, Vector3(box.get_center().x, box.end.y - 0.05, box.get_center().z), col, 0.035, 4.0, "Coil")
			coil.set_meta("energy", 0.4)
			root.set_meta("col", col)
		Streaks.DOGS:
			var col := Color(1.0, 0.15, 0.1) if not friend else Color(0.3, 1.0, 0.4)
			var box := _box_in(root)
			for sx: float in [-1.0, 1.0]:
				_lamp(root, Vector3(sx * box.size.x * 0.12, box.position.y + box.size.y * 0.78, box.position.z + 0.06), col, 0.026, 0.0, "Eye")
			var trot := AudioStreamPlayer3D.new()
			trot.name = "Trot"
			trot.stream = Sfx.stream("dog_trot_loop")
			trot.volume_db = -40.0
			trot.unit_size = 5.0
			trot.max_distance = 40.0
			trot.bus = Sfx.bus("Effects")
			trot.autoplay = true
			root.add_child(trot)
			var anim := body.find_children("*", "AnimationPlayer", true, false)
			if not anim.is_empty():
				var ap := anim[0] as AnimationPlayer
				var names := ap.get_animation_list()
				if not names.is_empty():
					var a := ap.get_animation(names[0])
					a.loop_mode = Animation.LOOP_LINEAR
					ap.play(names[0])
					ap.speed_scale = 0.0
					root.set_meta("anim", ap)
	return root


## The Shield Drone's shield: hexagons and a bright rim, brightest where the hit came from; `flash` 0..1 as it flares.
const SHIELD_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.3, 1.0, 0.85, 1.0);
uniform float flash = 0.0;
uniform vec3 hit = vec3(0.0, 0.0, -1.0);
varying vec3 lp;
void vertex() { lp = VERTEX; }
float hexd(vec2 p) { p = abs(p); return max(dot(p, normalize(vec2(1.0, 1.732))), p.x); }
void fragment() {
	vec2 uv = UV * vec2(26.0, 13.0);
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	float edge = smoothstep(0.40, 0.49, hexd(g));
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	float near = 1.0 - smoothstep(0.0, 1.3, distance(normalize(lp), normalize(hit)));
	float k = flash * ((edge * 0.85 + 0.08) * (0.25 + near * 1.6) + rim * 0.6);
	ALBEDO = tint.rgb * (1.0 + near * flash);
	ALPHA = clamp(k, 0.0, 1.0);
}
"""


## Once it is in the world: what needs a place in it (a sound where it stands, the rocket's trail).
static func after(v: Node3D, kind: int, game: Node) -> void:
	if kind == Streaks.SWEEP or kind == Streaks.JAM:
		_contrails(v)
	elif kind == Streaks.SENTRY:
		Sfx.play_at(game, "sentry_deploy", v.global_position, 0.0)
		var body := v.get_node("Body") as Node3D
		var tw := body.create_tween()
		tw.tween_property(body, "scale", Vector3(1.0, 0.35, 1.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(body, "scale", Vector3.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.floor_dust(game, v.global_position, 1.3, 1.0)
		Fx.emit(game, v.global_position + Vector3.UP * 0.4, Fx.bit_mesh("spark"), {"amount": 14, "exact": true, "life": 0.5, "dir": Vector3.UP, "spread": 70.0,
			"vel": Vector2(1.5, 4.0), "grav": Vector3(0, -9, 0), "align": true, "ramp": [Color(0.7, 0.95, 1.0), Color(0.3, 0.6, 1.0, 0.0)]})
	elif kind == Streaks.GUNRUN:
		_contrails(v)
		for g in v.get_children(): # (1.35.0) the afterburners: a short flickering flame out of each engine
			if g.name.begins_with("Burner") and g is Node3D:
				var fl := Fx.emit(v, (g as Node3D).global_position, Fx.quad("fire"), {"amount": 30, "exact": true, "life": 0.12, "life_rand": 0.3,
					"dir": Vector3.BACK, "spread": 5.0, "vel": Vector2(10.0, 16.0), "grav": Vector3.ZERO, "damp": 5.0, "scale": Vector2(0.9, 1.4),
					"grow": Vector2(1.0, 0.2), "spin": 90.0, "ramp": [Color(1.0, 0.95, 0.85, 1.0), Color(1.0, 0.6, 0.25, 0.85), Color(0.8, 0.25, 0.08, 0.0)]})
				_endless(fl, 0.12)
				if fl != null:
					fl.local_coords = true
					fl.position = (g as Node3D).position
	elif kind == Streaks.EMP:
		Sfx.play_at(game, "emp_charge", v.global_position, 4.0, 18.0)
		Sfx.play_at(game, "sentry_deploy", v.global_position, -4.0)
		Fx.floor_dust(game, v.global_position, 1.2, 0.8)
	elif kind == Streaks.SHIELD:
		Fx.emit(game, v.global_position, Fx.bit_mesh("spark"), {"amount": 16, "exact": true, "life": 0.5, "spread": 180.0, "vel": Vector2(1.0, 3.0),
			"grav": Vector3.ZERO, "damp": 3.0, "align": true, "ramp": [Color(0.7, 1.0, 0.95), Color(0.2, 0.9, 0.8, 0.0)]})
	elif kind == Streaks.DOGS:
		Fx.floor_dust(game, v.global_position, 0.9, 0.7)
		Fx.emit(game, v.global_position + Vector3.UP * 0.5, Fx.bit_mesh("spark"), {"amount": 10, "exact": true, "life": 0.4, "spread": 120.0,
			"vel": Vector2(1.0, 3.0), "grav": Vector3(0, -8, 0), "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.15, 0.0)]})
	elif kind == Streaks.ROCKET:
		var fire := Fx.emit(v, v.global_position, Fx.quad("fire"), {"amount": 40, "exact": true, "life": 0.22, "life_rand": 0.3, "dir": Vector3.BACK, "spread": 6.0,
			"vel": Vector2(5.0, 9.0), "grav": Vector3.ZERO, "damp": 4.0, "scale": Vector2(0.35, 0.6), "grow": Vector2(1.0, 0.2), "spin": 120.0,
			"ramp": [Color(1.0, 0.97, 0.85, 1.0), Color(1.0, 0.65, 0.2, 0.9), Color(0.9, 0.25, 0.05, 0.0)]})
		_endless(fire, 0.22)
		if fire != null:
			fire.local_coords = true
			fire.position = Vector3(0, 0, 1.3)
		var sparks := Fx.emit(v, v.global_position, Fx.bit_mesh("spark"), {"amount": 30, "exact": true, "life": 0.7, "dir": Vector3.BACK, "spread": 20.0,
			"vel": Vector2(3.0, 8.0), "grav": Vector3(0, -6, 0), "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.15, 0.0)]})
		_endless(sparks, 0.7)
		if sparks != null:
			sparks.position = Vector3(0, 0, 1.3)
		var trail := Fx.emit(v, v.global_position + v.global_basis.z * 1.3, Fx.quad("smoke"), {"amount": 60, "exact": true, "life": 2.4, "dir": Vector3.BACK, "spread": 8.0,
			"vel": Vector2(0.4, 1.2), "grav": Vector3(0, 0.25, 0), "damp": 0.5, "scale": Vector2(0.5, 0.9), "grow": Vector2(0.6, 3.0),
			"ramp": [Color(1.0, 0.85, 0.6, 0.0), Color(0.75, 0.72, 0.7, 0.55), Color(0.6, 0.6, 0.6, 0.0)]})
		_endless(trail, 2.4)
		if trail != null:
			trail.position = Vector3(0, 0, 1.3)
		# (1.35.0) the boost: a long white-hot jet and a thick trail, lit when it kicks in (update)
		var jet := Fx.emit(v, v.global_position, Fx.quad("fire"), {"amount": 60, "exact": true, "life": 0.3, "life_rand": 0.3, "dir": Vector3.BACK, "spread": 4.0,
			"vel": Vector2(12.0, 20.0), "grav": Vector3.ZERO, "damp": 6.0, "scale": Vector2(0.55, 0.9), "grow": Vector2(1.0, 0.15), "spin": 90.0,
			"ramp": [Color(1.0, 1.0, 0.95, 1.0), Color(1.0, 0.78, 0.35, 0.95), Color(1.0, 0.35, 0.08, 0.0)]})
		_endless(jet, 0.3)
		var thick := Fx.emit(v, v.global_position, Fx.quad("smoke"), {"amount": 90, "exact": true, "life": 3.2, "dir": Vector3.BACK, "spread": 10.0,
			"vel": Vector2(0.5, 1.5), "grav": Vector3(0, 0.3, 0), "damp": 0.6, "scale": Vector2(0.8, 1.3), "grow": Vector2(0.6, 3.4),
			"ramp": [Color(1.0, 0.9, 0.7, 0.0), Color(0.82, 0.8, 0.78, 0.6), Color(0.66, 0.66, 0.66, 0.0)]})
		_endless(thick, 3.2)
		for e: CPUParticles3D in [jet, thick]:
			if e != null:
				e.position = Vector3(0, 0, 1.35)
				e.emitting = false
				e.name = "Boost" if e == jet else "BoostTrail"
		if jet != null:
			jet.local_coords = true


## Every frame: glide to where the server says, and the little things (blinking, the chute, the trail).
static func update(v: Node3D, kind: int, s: Array, delta: float, steered: bool) -> void:
	var to: Vector3 = s[3]
	var k := 1.0 - exp(-delta * (14.0 if kind != Streaks.ROCKET else 20.0))
	if v.global_position.distance_to(to) > 25.0:
		v.global_position = to
	else:
		v.global_position = v.global_position.lerp(to, k)
	var yaw := float(s[4])
	var pitch := float(s[5])
	var ms := Time.get_ticks_msec()
	match kind:
		Streaks.SWEEP, Streaks.JAM:
			v.rotation = Vector3(sin(ms * 0.0009) * 0.03, yaw, -0.35 + sin(ms * 0.0007) * 0.05) # (1.35.0) riding the air a little
			# (1.35.0) the Jammer crackles: violet arcs jump over its hull as it flies
			if kind == Streaks.JAM and not Fx.off() and v.is_inside_tree():
				var ct: float = v.get_meta("crackle", 0.0) - delta
				if ct <= 0.0:
					ct = randf_range(0.25, 0.55)
					var box: AABB = v.get_meta("box") if v.has_meta("box") else _box_in(v)
					v.set_meta("box", box)
					var a := v.global_transform * (box.get_center() + Vector3(randf_range(-0.5, 0.5) * box.size.x, randf_range(0.0, 0.5) * box.size.y, randf_range(-0.4, 0.4) * box.size.z))
					var b := a + Vector3(randf_range(-1.2, 1.2), randf_range(-0.6, 0.9), randf_range(-1.2, 1.2))
					_bolt(v.get_parent(), a, b, Color(0.8, 0.45, 1.0), 0.05, 0.12)
					Fx.emit(v.get_parent(), b, Fx.bit_mesh("spark"), {"amount": 6, "exact": true, "life": 0.25, "spread": 180.0, "vel": Vector2(1.0, 3.0),
						"grav": Vector3(0, -4, 0), "align": true, "ramp": [Color(1.0, 0.85, 1.0), Color(0.6, 0.3, 1.0, 0.0)]})
				v.set_meta("crackle", ct)
			var strobe := v.get_node_or_null("Strobe") as Node3D
			if strobe != null:
				strobe.visible = ms % 1100 < 70 or (ms % 1100 > 180 and ms % 1100 < 250)
			var beacon := v.get_node_or_null("Beacon") as Node3D
			if beacon != null:
				beacon.visible = ms % 900 < 450
			var pulse := float(v.get_meta("pulse", 0.0)) - delta # a ring goes out from the plane with every sweep
			if pulse <= 0.0:
				pulse = Streaks.SWEEP_PING
				var col := Color(0.35, 0.85, 1.0, 0.7) if kind == Streaks.SWEEP else Color(0.7, 0.35, 1.0, 0.7)
				Fx.ring(v.get_parent(), v.global_position + Vector3.DOWN * 1.5, col, 26.0, 1.4, 0.03)
			v.set_meta("pulse", pulse)
		Streaks.DROP:
			var chute := v.get_node_or_null("Chute") as Node3D
			if chute != null and not chute.has_meta("folding"):
				chute.visible = float(s[6]) < 0.1 # (indoors it falls from under the ceiling, without one)
				chute.rotation.z = sin(Time.get_ticks_msec() * 0.0021) * 0.06
			if not bool(v.get_meta("smoke")) and float(s[6]) < 0.1:
				v.set_meta("smoke", true)
				var ground := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to, to + Vector3.DOWN * 60.0, PH.LAYER_WORLD))
				if not ground.is_empty():
					var sm := Fx.emit(v.get_parent(), ground["position"], Fx.quad("smoke"), {"amount": 60, "exact": true, "life": 6.0, "dir": Vector3.UP,
						"spread": 10.0, "vel": Vector2(1.2, 2.2), "grav": Vector3(0.25, 0.2, 0.1), "damp": 0.1, "scale": Vector2(0.8, 1.3), "grow": Vector2(0.5, 3.6),
						"ramp": [Color(1.0, 0.35, 0.2, 0.0), Color(0.95, 0.3, 0.2, 0.55), Color(0.8, 0.45, 0.4, 0.0)]})
					_endless(sm, 5.0)
					if sm != null:
						v.set_meta("plume", sm)
						var held: WeakRef = weakref(sm) # (the plume may be gone by then)
						sm.get_tree().create_timer(Streaks.DROP_FALL + 6.0).timeout.connect(func() -> void:
							var left := held.get_ref() as CPUParticles3D
							if left != null:
								left.emitting = false
								left.one_shot = true)
		Streaks.DRONE:
			_hurt_look(v, float(s[6]))
			v.rotation = Vector3(pitch, yaw, sin(ms * 0.004) * 0.05)
			for i in 4:
				var rotor := v.get_node_or_null("Rotor%d" % i) as Node3D
				if rotor != null:
					rotor.rotation.y += delta * (38.0 if i % 3 == 0 else -38.0)
			var eye := v.get_node_or_null("Eye") as Node3D
			var beam := v.get_node_or_null("Beam") as MeshInstance3D
			if eye != null and beam != null:
				eye.visible = ms % 500 < 250
				_lay_beam(v, beam, eye.get_meta("from"), 9.0, 0.012)
			# (1.35.0) its rotors' downwash: dust blown out over the floor when it flies low
			var wt: float = v.get_meta("wash", 0.0) - delta
			if wt <= 0.0 and not Fx.off() and v.is_inside_tree():
				wt = 0.16
				var down := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(v.global_position, v.global_position + Vector3.DOWN * 3.2, PH.LAYER_WORLD))
				if not down.is_empty():
					var near := 1.0 - (v.global_position.y - (down["position"] as Vector3).y) / 3.2
					Fx.emit(v.get_parent(), (down["position"] as Vector3) + Vector3.UP * 0.08, Fx.quad("smoke"), {"amount": 6, "exact": true, "life": 0.9,
						"dir": Vector3.UP, "spread": 88.0, "vel": Vector2(1.5, 3.5) * (0.6 + near), "damp": 2.5, "grav": Vector3.ZERO,
						"scale": Vector2(0.3, 0.55), "grow": Vector2(0.6, 1.8), "ramp": [Color(0.6, 0.57, 0.52, 0.0), Color(0.6, 0.57, 0.52, 0.28 * near + 0.08), Color(0.6, 0.58, 0.55, 0.0)]})
			v.set_meta("wash", wt)
		Streaks.SENTRY:
			_hurt_look(v, float(s[6]))
			v.rotation.y = lerp_angle(v.rotation.y, yaw, 1.0 - exp(-delta * 16.0))
			var body := v.get_node("Body") as Node3D
			body.position.z = move_toward(body.position.z, 0.0, delta * 0.6)
			var eye := v.get_node_or_null("Eye") as Node3D
			var beam := v.get_node_or_null("Beam") as MeshInstance3D
			if eye != null and beam != null:
				_lay_beam(v, beam, eye.get_meta("from"), Streaks.SENTRY_REACH, 0.01)
		Streaks.ROCKET:
			v.rotation = Vector3(pitch, yaw, 0)
			var boosted := float(s[6]) > 0.5
			# (1.35.0) it moves 15-44 m a second and the server tells 15 times a second: lead it by the time since then
			var ahead := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)) * (Streaks.ROCKET_BOOST if boosted else Streaks.ROCKET_SPEED)
			var lead: Vector3 = to + ahead * clampf((ms - int(s[7])) * 0.001, 0.0, 0.12)
			v.global_position = v.global_position.lerp(lead, 1.0 - exp(-delta * 30.0)) if v.global_position.distance_to(lead) < 25.0 else lead
			var flame := v.get_node_or_null("Flame") as Node3D
			if flame != null:
				var f := 0.85 + 0.3 * sin(ms * 0.09) * sin(ms * 0.037)
				flame.scale = Vector3(f, f, f * 1.6) * (Vector3(1.15, 1.15, 2.2) if boosted else Vector3.ONE)
				var light := v.get_node_or_null("Light") as OmniLight3D
				if light != null:
					light.light_energy = (2.4 + f * 1.4) * (1.6 if boosted else 1.0)
			if boosted and not v.has_meta("boosted"):
				v.set_meta("boosted", true)
				for n: String in ["Boost", "BoostTrail"]:
					var e := v.get_node_or_null(n) as CPUParticles3D
					if e != null:
						e.emitting = true
				if not Fx.off(): # the kick: a flash and a ring of vapour round the tail
					var tail := v.global_position + v.global_basis.z * 1.4
					Fx._card(v.get_parent(), tail, Fx._flash_mat("glow", Color(1.0, 0.85, 0.6, 0.9)), 0.8, 5.0, 0.22, false, "albedo_color:a")
					Fx.emit(v.get_parent(), tail, Fx.quad("smoke"), {"amount": 16, "exact": true, "life": 1.1, "dir": v.global_basis.z, "spread": 80.0,
						"vel": Vector2(3.0, 5.0), "damp": 6.0, "grav": Vector3.ZERO, "scale": Vector2(0.45, 0.75), "grow": Vector2(0.5, 1.8),
						"ramp": [Color(0.95, 0.95, 0.95, 0.0), Color(0.9, 0.9, 0.9, 0.5), Color(0.85, 0.85, 0.85, 0.0)]})
			if steered:
				v.visible = not v.has_meta("piloted")
		Streaks.SHIELD:
			_hurt_look(v, float(s[6]))
			v.rotation = Vector3(0, yaw, sin(ms * 0.003) * 0.06)
			var l := v.get_node_or_null("Light") as OmniLight3D
			if l != null:
				l.light_energy = 0.6 + 0.25 * sin(ms * 0.008)
			# (1.35.0) the shield always shows faintly round its owner (a slow shimmer), flaring when hit (shield_hit)
			var dome := v.get_node_or_null("Dome") as MeshInstance3D
			if dome != null:
				var dm := dome.material_override as ShaderMaterial
				if float(dm.get_shader_parameter("flash")) < 0.12:
					dm.set_shader_parameter("flash", 0.045 + 0.02 * sin(ms * 0.004))
		Streaks.GUNRUN:
			v.rotation = Vector3(pitch, yaw, sin(ms * 0.0013) * 0.04)
			var fire := float(s[6]) > 0.5
			var muzzle := v.get_node_or_null("Muzzle") as Node3D
			if muzzle != null:
				muzzle.visible = fire and ms % 70 < 40
				# (1.35.0) gun smoke pouring back off the nose while the cannon fires
				var gt: float = v.get_meta("gunsmoke", 0.0) - delta
				if fire and gt <= 0.0 and not Fx.off() and v.is_inside_tree():
					gt = 0.05
					Fx.emit(v.get_parent(), muzzle.global_position, Fx.quad("smoke"), {"amount": 3, "exact": true, "life": 1.2, "dir": v.global_basis.z,
						"spread": 25.0, "vel": Vector2(4.0, 9.0), "damp": 2.0, "grav": Vector3(0, 0.3, 0), "scale": Vector2(0.6, 1.0), "grow": Vector2(0.6, 2.6),
						"ramp": [Color(0.7, 0.66, 0.6, 0.0), Color(0.62, 0.6, 0.56, 0.45), Color(0.6, 0.6, 0.58, 0.0)]})
				v.set_meta("gunsmoke", gt)
		Streaks.EMP:
			v.rotation.y = yaw
			var coil := v.get_node_or_null("Coil") as Node3D
			var charge := clampf(float(s[6]) * 2.0, 0.0, 1.0)
			if coil != null:
				var blown := float(s[6]) > 0.9
				coil.scale = Vector3.ONE * (1.0 + charge * 0.8 + 0.5 * sin(ms * 0.05) * charge) if not blown else Vector3.ONE * 0.5
				var l := coil.get_child(coil.get_child_count() - 1) as OmniLight3D
				if l != null:
					l.light_energy = (0.5 + charge * 4.0) if not blown else (0.15 if ms % 900 < 60 else 0.0)
				if not blown and randf() < delta * (4.0 + charge * 30.0) and not Fx.off(): # arcs off the coil as it charges
					Fx.emit(v.get_parent(), coil.global_position, Fx.bit_mesh("spark"), {"amount": 6, "exact": true, "life": 0.18, "spread": 180.0,
						"vel": Vector2(1.5, 3.5 + charge * 3.0), "grav": Vector3.ZERO, "align": true, "ramp": [Color(0.9, 0.95, 1.0), Color(0.4, 0.6, 1.0, 0.0)]})
				if blown and not v.has_meta("dead"): # spent: a wisp of smoke
					v.set_meta("dead", true)
					var sm := Fx.emit(v, coil.global_position, Fx.quad("smoke"), {"amount": 14, "exact": true, "life": 2.2, "dir": Vector3.UP, "spread": 12.0,
						"vel": Vector2(0.3, 0.8), "grav": Vector3(0, 0.4, 0), "scale": Vector2(0.2, 0.35), "grow": Vector2(0.5, 2.0),
						"ramp": [Color(0.2, 0.2, 0.22, 0.0), Color(0.25, 0.25, 0.27, 0.45), Color(0.35, 0.35, 0.36, 0.0)]})
					_endless(sm, 2.2)
					if sm != null:
						sm.position = coil.position
		Streaks.DOGS:
			v.set_meta("mid", 0.55)
			_hurt_look(v, float(s[6]))
			var spd := fmod(pitch, 100.0)
			var lunge := pitch >= 99.0
			v.rotation.y = lerp_angle(v.rotation.y, yaw, 1.0 - exp(-delta * 12.0))
			var ap: Variant = v.get_meta("anim") if v.has_meta("anim") else null
			if ap is AnimationPlayer and is_instance_valid(ap):
				(ap as AnimationPlayer).speed_scale = clampf(spd / 1.6, 0.0, 4.5) # (the walk, played faster: a mechanical trot)
			var trot := v.get_node_or_null("Trot") as AudioStreamPlayer3D
			if trot != null:
				trot.volume_db = lerpf(-40.0, -4.0, clampf(spd / 4.0, 0.0, 1.0))
				trot.pitch_scale = lerpf(0.9, 1.25, clampf(spd / Streaks.DOG_SPEED, 0.0, 1.0))
			var body := v.get_node("Body") as Node3D
			if not lunge and not v.has_meta("leaping"):
				body.rotation.x = lerpf(body.rotation.x, -0.06 * clampf(spd / 6.0, 0.0, 1.0), 1.0 - exp(-delta * 8.0)) # (leans into a run)
				body.position.y = absf(sin(ms * 0.012 * clampf(spd / 3.0, 0.0, 2.0))) * 0.03 * clampf(spd / 4.0, 0.0, 1.0)
			# (1.35.0) running hard, its feet kick up little puffs of dust behind it
			var kt: float = v.get_meta("kick", 0.0) - delta
			if spd > 3.5 and kt <= 0.0 and not Fx.off() and v.is_inside_tree():
				kt = 0.14
				Fx.emit(v.get_parent(), v.global_position + v.global_basis.z * 0.35 + Vector3.UP * 0.05, Fx.quad("smoke"), {"amount": 3, "exact": true, "life": 0.7,
					"dir": (v.global_basis.z + Vector3.UP).normalized(), "spread": 40.0, "vel": Vector2(0.6, 1.6), "damp": 3.0, "grav": Vector3.ZERO,
					"scale": Vector2(0.15, 0.3), "grow": Vector2(0.6, 1.8), "ramp": [Color(0.6, 0.56, 0.5, 0.0), Color(0.6, 0.56, 0.5, 0.3), Color(0.62, 0.6, 0.56, 0.0)]})
			v.set_meta("kick", kt)


static func landed(v: Node3D) -> void:
	var chute := v.get_node_or_null("Chute") as Node3D
	if chute != null and chute.visible and not chute.has_meta("folding"):
		# (1.35.0) the canopy sags, tips over to one side and folds down onto the ground instead of vanishing
		chute.set_meta("folding", true)
		var side := randf() * TAU
		var ct := chute.create_tween().set_parallel(true)
		ct.tween_property(chute, "scale", Vector3(1.15, 0.25, 1.15), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ct.tween_property(chute, "rotation", Vector3(cos(side) * 1.2, chute.rotation.y, sin(side) * 1.2), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ct.tween_property(chute, "position", chute.position + Vector3(sin(side) * 1.6, -0.7, cos(side) * 1.6), 0.9)
		ct.chain().tween_interval(1.6)
		ct.chain().tween_property(chute, "scale", Vector3(0.01, 0.01, 0.01), 0.5)
		ct.chain().tween_callback(func() -> void: chute.visible = false)
		if v.is_inside_tree() and not Fx.off():
			Fx.floor_dust(v.get_parent(), v.global_position, 1.6, 1.0)
	if not v.has_node("Beacon"): # a blinking lamp on the lid: green for one's own side's crate, red for the enemy's
		var col := Color(0.25, 1.0, 0.4) if bool(v.get_meta("friend", false)) else Color(1.0, 0.25, 0.15)
		var lamp := _lamp(v, Vector3(0, 1.0, 0), col, 0.06, 2.6, "Beacon")
		var tw := lamp.create_tween().set_loops()
		tw.tween_property(lamp, "scale", Vector3.ONE * 1.6, 0.12)
		tw.tween_property(lamp, "scale", Vector3.ONE * 0.4, 0.5)
		var body := v.get_node_or_null("Body") as Node3D
		if body != null: # a little bounce as it hits
			var bt := body.create_tween()
			bt.tween_property(body, "scale", Vector3(1.08, 0.88, 1.08), 0.08)
			bt.tween_property(body, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for c in v.get_children():
		if c is AudioStreamPlayer3D:
			(c as AudioStreamPlayer3D).stop()
	var sm: Variant = v.get_meta("plume") if v.has_meta("plume") else null
	if sm is CPUParticles3D and is_instance_valid(sm):
		(sm as CPUParticles3D).emitting = false
		(sm as CPUParticles3D).one_shot = true


## A sentry's shot pushes it back a little.
static func kick(v: Node3D) -> void:
	var body := v.get_node_or_null("Body") as Node3D
	if body != null:
		body.position.z = 0.035
	# (1.35.0) every few shots a wisp of gun smoke curls off the muzzle, thicker the longer it has been firing
	var n: int = v.get_meta("shots", 0) + 1
	var heat: float = minf(float(v.get_meta("heat", 0.0)) * exp(-(Time.get_ticks_msec() - int(v.get_meta("last", 0))) * 0.001) + 0.08, 1.0)
	v.set_meta("shots", n)
	v.set_meta("heat", heat)
	v.set_meta("last", Time.get_ticks_msec())
	if n % 3 == 0 and not Fx.off() and v.is_inside_tree():
		var tip := v.global_position + Vector3.UP * 0.95 - v.global_basis.z * 0.95
		Fx.emit(v.get_parent(), tip, Fx.quad("smoke"), {"amount": 2, "exact": true, "life": 1.4, "dir": Vector3.UP, "spread": 30.0, "vel": Vector2(0.2, 0.6),
			"damp": 1.0, "grav": Vector3(0, 0.5, 0), "scale": Vector2(0.12, 0.2), "grow": Vector2(0.6, 2.4),
			"ramp": [Color(0.75, 0.73, 0.7, 0.0), Color(0.72, 0.7, 0.68, 0.18 + heat * 0.3), Color(0.7, 0.7, 0.7, 0.0)]})


## A mortar shell comes down on `at` in `time` s: a dark streak with a smoke line.
static func shell(game: Node, at: Vector3, time: float) -> void:
	var n := Node3D.new()
	var mi := model("mortarshell", 0.62, 0.0, true) # (1.35.0) a real shell, nose first (was a grey capsule)
	n.add_child(mi)
	game.add_child(n)
	var from := at + Vector3(randf_range(-6, 6), 60.0, randf_range(-6, 6))
	var roof: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, from, PH.LAYER_WORLD))
	if not roof.is_empty(): # indoors: out of the ceiling, straight down
		from = at + Vector3.UP * maxf((roof["position"] as Vector3).y - at.y - 0.3, 0.5)
	n.global_position = from
	n.look_at(at, Vector3.FORWARD)
	mi.rotation_degrees.x = -90.0
	var hot := _glow(Color(1.0, 0.6, 0.3), 0.12)
	hot.position = Vector3(0, 0, 0.3) # (its tail burning)
	n.add_child(hot)
	var streak := MeshInstance3D.new() # a long soft streak of light behind it, so the eye can follow it down
	var sq := QuadMesh.new()
	sq.size = Vector2(0.28, 3.2)
	streak.mesh = sq
	streak.material_override = Fx._flash_mat("glow", Color(1.0, 0.72, 0.4, 0.75))
	(streak.material_override as BaseMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak.position = Vector3(0, 0, 1.8)
	streak.rotation_degrees.x = 90.0
	n.add_child(streak)
	var hl := OmniLight3D.new()
	hl.light_color = Color(1.0, 0.55, 0.25)
	hl.light_energy = 1.5
	hl.omni_range = 5.0
	n.add_child(hl)
	var warn := aim_ring() # where it lands, for everybody: a red ring that tightens and blinks faster
	warn.scale = Vector3(0.75, 0.05, 0.75)
	(warn.material_override as StandardMaterial3D).no_depth_test = false # (not through walls)
	game.add_child(warn)
	warn.global_position = at + Vector3.UP * 0.08
	var wt := warn.create_tween().set_parallel(true)
	wt.tween_property(warn, "scale", Vector3(0.3, 0.05, 0.3), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	wt.chain().tween_callback(warn.queue_free)
	var trail := Fx.emit(n, from, Fx.quad("smoke"), {"amount": 40, "exact": true, "life": 1.8, "dir": Vector3.UP, "spread": 6.0,
		"vel": Vector2(0.1, 0.4), "grav": Vector3(0, 0.2, 0), "damp": 0.5, "scale": Vector2(0.35, 0.6), "grow": Vector2(0.6, 2.4),
		"ramp": [Color(1.0, 0.75, 0.45, 0.0), Color(0.78, 0.76, 0.74, 0.5), Color(0.7, 0.7, 0.7, 0.0)]})
	_endless(trail, 1.8)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", at, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


## The red ring where the mortars will be marked.
## The mortar spot's beam: deep red, bright at the floor, gone at the top, pulsing.
const PILLAR := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
void fragment() {
	float up = clamp(UV.y, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.16, 0.05) * (1.4 + 0.6 * pow(up, 6.0));
	ALPHA = pow(up, 2.2) * (0.55 + 0.2 * sin(TIME * 9.0));
}
"""


static func aim_ring() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 2.9
	t.outer_radius = 3.2
	t.rings = 48
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.25, 0.15, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(1, 0.05, 1)
	# a beam of red light up from the middle, so the spot reads from eye level too
	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.14
	cyl.height = 7.0
	cyl.radial_segments = 12
	cyl.cap_top = false
	cyl.cap_bottom = false
	pillar.mesh = cyl
	var pm := ShaderMaterial.new()
	pm.shader = Fx.shader("streak_pillar", PILLAR)
	pillar.material_override = pm
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.position.y = 3.5 / 0.05 # (the ring is squashed flat: undo it for the beam)
	pillar.scale = Vector3(1, 1.0 / 0.05, 1)
	mi.add_child(pillar)
	return mi


static var _icons := {}


## At quit (main._exit_tree): textures and scenes held here must go before the renderer does.
static func clear_cache() -> void:
	_loaded.clear()
	_icons.clear()


## A streak's icon (assets/art/streak_N.png, white on nothing; tools/streak_icons.gd makes them).
static func icon_tex(s: int, white := false) -> Texture2D:
	var key := s + (100 if white else 0)
	if _icons.has(key):
		return _icons[key]
	var path := "res://assets/art/streak_%d%s.png" % [s, "_w" if white else ""]
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_icons[key] = t
	return t


static func icon(hud: Control, s: int, box: Rect2, c: Color) -> void:
	var tex := icon_tex(s, true)
	if tex == null:
		hud.draw_circle(box.get_center(), minf(box.size.x, box.size.y) * 0.32, c)
		return
	var k := minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
	var sz := Vector2(tex.get_width(), tex.get_height()) * k
	hud.draw_texture_rect(tex, Rect2(box.get_center() - sz * 0.5, sz), false, c)



## A streak's explosion, bigger than a grenade's: a fireball, a shock ring as wide as it hurts, a column of smoke, debris and
## embers, a flash that lights the room. The same on Low, Medium and High.
static func blast(game: Node, at: Vector3, kind: int) -> void:
	if Fx.off():
		return
	# (1.35.0) as big as what it hurts: a fireball as wide as its reach, a shock shell, a dust wave over the floor,
	# burning chunks trailing smoke, a rising column, a plume that hangs, and fires left burning
	var reach: float = (Streaks.BLAST_ROCKET if kind == Streaks.ROCKET else (Streaks.BLAST_SHELL if kind == Streaks.MORTAR else Streaks.BLAST_DRONE))[0]
	var big := reach / 6.0 # (rocket 1.25, shell 1, drone 0.75)
	Fx.explosion(game, at)
	var c := at + Vector3.UP * 0.6
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + Vector3.UP * 10.0, PH.LAYER_WORLD))
	var head := 10.0 if roof.is_empty() else maxf((roof["position"] as Vector3).y - c.y - 0.2, 1.2) # (indoors it all stays under the ceiling)
	Fx._card(game, c, Fx._flash_mat("glow", Color(1.0, 0.62, 0.3, 0.6)), reach * 0.5, reach * 2.4, 0.26, false, "albedo_color:a")
	Fx._card(game, c, Fx._flash_mat("star%d" % (randi() % 4), Color(1.0, 0.9, 0.7, 0.9)), reach * 0.4, reach * 1.6, 0.1, false, "albedo_color:a")
	Fx.light(game, c + Vector3.UP * 1.2, Color(1.0, 0.82, 0.6), 40.0 * big, reach * 5.0, 0.22)
	Fx.light(game, c + Vector3.UP * 0.8, Color(1.0, 0.5, 0.2), 12.0 * big, reach * 3.0, 2.4)
	Fx.ring(game, at + Vector3.UP * 0.08, Color(1.0, 0.85, 0.6, 0.9), reach, 0.28, 0.08)
	Fx.ring(game, at + Vector3.UP * 0.12, Color(1.0, 1.0, 1.0, 0.35), reach * 1.6, 0.5, 0.05)
	_wave(game, c, Color(1.0, 0.86, 0.66), minf(reach * 1.7, head * 2.2 + reach * 0.5), 0.32, 0.7)
	Fx.emit(game, c, Fx.quad("fire"), {"amount": 30, "exact": true, "life": 0.9, "life_rand": 0.4, "spread": 180.0, "vel": Vector2(reach * 0.35, reach * 1.1),
		"damp": 5.0, "grav": Vector3(0, 4.0, 0), "radius": reach * 0.18, "scale": Vector2(reach * 0.26, reach * 0.48), "grow": Vector2(0.7, 1.5), "spin": 60.0,
		"ramp": [Color(1.0, 0.8, 0.5, 0.75), Color(1.0, 0.48, 0.14, 0.6), Color(0.65, 0.18, 0.04, 0.4), Color(0.1, 0.04, 0.02, 0.0)]})
	Fx.emit(game, c, Fx.quad("smoke"), {"amount": 22, "exact": true, "life": 2.6, "life_rand": 0.4, "spread": 180.0, "vel": Vector2(reach * 0.25, reach * 0.8),
		"damp": 4.0, "grav": Vector3(0, 1.6, 0), "radius": reach * 0.2, "scale": Vector2(reach * 0.22, reach * 0.4), "grow": Vector2(0.5, 1.9), "spin": 30.0,
		"ramp": [Color(0.2, 0.12, 0.07, 0.0), Color(0.16, 0.1, 0.07, 0.85), Color(0.14, 0.12, 0.11, 0.6), Color(0.3, 0.29, 0.28, 0.0)]}) # dark billows in the fire
	if head > 2.5: # the column of fire that climbs out of it
		Fx.emit(game, c, Fx.quad("fire"), {"amount": 26, "exact": true, "life": 1.3, "dir": Vector3.UP, "spread": 14.0, "vel": Vector2(3.0, minf(9.0 * big, head * 1.3)),
			"damp": 2.5, "grav": Vector3(0, 2.0, 0), "radius": 0.5 * big, "scale": Vector2(1.2, 2.2) * big, "grow": Vector2(1.0, 2.0), "spin": 40.0,
			"ramp": [Color(1.0, 0.75, 0.4, 0.7), Color(1.0, 0.45, 0.12, 0.6), Color(0.45, 0.15, 0.04, 0.35), Color(0.1, 0.08, 0.07, 0.0)]})
	Fx.emit(game, c + Vector3.UP * 0.8, Fx.quad("smoke"), {"amount": 30, "exact": true, "life": 7.0, "life_rand": 0.3, "dir": Vector3.UP, "spread": 25.0,
		"vel": Vector2(1.5, minf(5.5 * big, head)), "damp": 0.9, "grav": Vector3(0.2, 0.5, 0.1), "radius": reach * 0.15, "scale": Vector2(1.6, 2.6) * big,
		"grow": Vector2(0.6, 3.0), "spin": 15.0, "ramp": [Color(0.12, 0.1, 0.09, 0.0), Color(0.1, 0.09, 0.08, 0.85), Color(0.22, 0.21, 0.2, 0.55), Color(0.35, 0.35, 0.35, 0.0)]})
	Fx.emit(game, at + Vector3.UP * 0.25, Fx.quad("smoke"), {"amount": 36, "exact": true, "life": 2.2, "dir": Vector3.UP, "spread": 87.0,
		"vel": Vector2(reach * 1.6, reach * 2.6), "damp": 4.5, "grav": Vector3(0, -3.0, 0), "radius": 0.6, "scale": Vector2(1.0, 1.8) * big, "grow": Vector2(0.5, 2.2),
		"ramp": [Color(0.62, 0.57, 0.5, 0.0), Color(0.6, 0.55, 0.48, 0.55), Color(0.6, 0.56, 0.5, 0.0)]}) # the dust thrown out over the floor
	Fx.emit(game, c, Fx.bit_mesh("chip"), {"amount": 34, "exact": true, "life": 2.2, "spread": 70.0, "dir": Vector3.UP, "vel": Vector2(5.0, 14.0) * big,
		"grav": Vector3(0, -16, 0), "scale": Vector2(1.5, 4.0), "spin": 400.0, "ramp": [Color(0.16, 0.14, 0.12), Color(0.12, 0.1, 0.09)]})
	Fx.emit(game, c, Fx.bit_mesh("spark"), {"amount": 60, "exact": true, "life": 1.8, "life_rand": 0.6, "spread": 75.0, "dir": Vector3.UP, "vel": Vector2(6.0, 18.0) * big,
		"grav": Vector3(0, -14, 0), "damp": 0.8, "scale": Vector2(0.8, 1.8), "align": true,
		"ramp": [Color(1.0, 0.92, 0.65), Color(1.0, 0.55, 0.15), Color(0.8, 0.2, 0.05, 0.0)]})
	_chunks(game, c, roundi(6 * big), big, head)
	var fires := Node3D.new() # what is left burning for a few seconds
	game.add_child(fires)
	for i in roundi(3 * big):
		var p := at + Vector3(randf_range(-1, 1), 0.6, randf_range(-1, 1)) * Vector3(reach * 0.35, 1.0, reach * 0.35)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 2.5, PH.LAYER_WORLD))
		if hit.is_empty():
			continue
		var f := Fx.emit(fires, hit["position"], Fx.quad("fire"), {"amount": 14, "exact": true, "life": 0.6, "dir": Vector3.UP, "spread": 12.0, "vel": Vector2(0.6, 1.6),
			"grav": Vector3(0, 1.2, 0), "radius": 0.25, "scale": Vector2(0.4, 0.8) * big, "grow": Vector2(1.0, 0.3),
			"ramp": [Color(1.0, 0.85, 0.5, 0.0), Color(1.0, 0.6, 0.18, 0.9), Color(0.7, 0.2, 0.04, 0.0)]})
		_endless(f, 0.6)
		var sm := Fx.emit(fires, (hit["position"] as Vector3) + Vector3.UP * 0.6, Fx.quad("smoke"), {"amount": 8, "exact": true, "life": 2.4, "dir": Vector3.UP, "spread": 15.0,
			"vel": Vector2(0.6, 1.4), "grav": Vector3(0.1, 0.4, 0), "scale": Vector2(0.5, 0.8), "grow": Vector2(0.6, 2.4),
			"ramp": [Color(0.15, 0.13, 0.12, 0.0), Color(0.14, 0.13, 0.12, 0.55), Color(0.3, 0.3, 0.3, 0.0)]})
		_endless(sm, 2.4)
		var burn := randf_range(3.0, 5.5)
		for e: CPUParticles3D in [f, sm]:
			if e != null:
				var et := e.create_tween()
				et.tween_interval(burn)
				et.tween_callback(func() -> void: e.emitting = false)
	var ft := fires.create_tween()
	ft.tween_interval(9.0)
	ft.tween_callback(fires.queue_free)
	for i in 3: # a wider scorch than a grenade's
		var o := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * reach * 0.22
		Fx.scorch(game, at + o)


## The shock of a blast: a shell of hot air that bends what is behind it, brightest at its edge.
const HEAT_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.66, 1.0);
uniform float flash = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec2 bend = NORMAL.xy * (0.035 * rim + 0.008) * flash;
	ALBEDO = texture(scr, SCREEN_UV - bend).rgb + tint.rgb * rim * flash * 0.35;
	ALPHA = clamp(flash * 1.4, 0.0, 1.0);
}
"""


## A shell of hot air thrown out from a blast.
static func _wave(game: Node, c: Vector3, col: Color, to: float, time: float, flash: float) -> void:
	var wave := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 32
	sm.rings = 16
	wave.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("streak_heat", HEAT_SHADER)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("flash", flash)
	wave.material_override = m
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(wave)
	wave.global_position = c
	wave.scale = Vector3.ONE * 0.4
	var tw := wave.create_tween().set_parallel(true)
	tw.tween_property(wave, "scale", Vector3.ONE * to, time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(f: float) -> void: m.set_shader_parameter("flash", f), flash, 0.0, time)
	tw.chain().tween_callback(wave.queue_free)


## Burning pieces thrown out of a blast, each trailing black smoke, falling back down (under the ceiling indoors).
static func _chunks(game: Node, c: Vector3, n: int, big: float, head: float) -> void:
	for i in n:
		var chunk := Node3D.new()
		game.add_child(chunk)
		chunk.global_position = c
		var core := _glow(Color(1.0, 0.62, 0.25), 0.08 * big)
		chunk.add_child(core)
		var tr := Fx.emit(chunk, c, Fx.quad("smoke"), {"amount": 40, "exact": true, "life": 1.4, "dir": Vector3.UP, "spread": 10.0, "vel": Vector2(0.1, 0.4),
			"grav": Vector3(0, 0.4, 0), "damp": 0.5, "scale": Vector2(0.35, 0.6) * big, "grow": Vector2(0.6, 2.2),
			"ramp": [Color(0.3, 0.26, 0.22, 0.0), Color(0.16, 0.14, 0.13, 0.7), Color(0.35, 0.34, 0.33, 0.0)]})
		_endless(tr, 1.4)
		var fl := Fx.emit(chunk, c, Fx.quad("fire"), {"amount": 20, "exact": true, "life": 0.25, "spread": 20.0, "vel": Vector2(0.1, 0.5), "grav": Vector3.ZERO,
			"scale": Vector2(0.4, 0.7) * big, "grow": Vector2(1.0, 0.2), "ramp": [Color(1.0, 0.9, 0.6, 1.0), Color(1.0, 0.5, 0.12, 0.0)]})
		_endless(fl, 0.25)
		var v0 := Vector3(randf_range(-1, 1), randf_range(0.9, 1.8), randf_range(-1, 1)).normalized() * randf_range(9.0, 15.0) * sqrt(big)
		v0.y = minf(v0.y, sqrt(maxf(head - 0.4, 0.3) * 14.0)) # (no higher than the ceiling: v² = 2 g h)
		var t := clampf(v0.y / 7.0, 0.5, 1.9)
		var land := func() -> void:
			core.visible = false
			for e: CPUParticles3D in [tr, fl]:
				if e != null:
					e.emitting = false
		var tw := chunk.create_tween()
		tw.tween_method(func(k: float) -> void: chunk.global_position = c + v0 * k + Vector3(0, -7.0, 0) * k * k, 0.0, t, t)
		tw.tween_callback(land)
		tw.tween_interval(1.6)
		tw.tween_callback(chunk.queue_free)


## (1.35.0) A streak machine shot down or burnt out: a flash, a ball of fire, metal flying, sparks and a black plume.
static func wreck(game: Node, at: Vector3, kind: int) -> void:
	if Fx.off():
		return
	var big := 1.0 if kind == Streaks.SENTRY or kind == Streaks.EMP or kind == Streaks.ROCKET else 0.75
	var c := at + Vector3.UP * 0.3
	Fx._card(game, c, Fx._flash_mat("glow", Color(1.0, 0.72, 0.42, 0.9)), 0.6, 4.2 * big, 0.2, false, "albedo_color:a")
	Fx._card(game, c, Fx._flash_mat("star%d" % (randi() % 4), Color(1.0, 0.9, 0.7)), 0.5, 2.6 * big, 0.1, false, "albedo_color:a")
	Fx.light(game, c + Vector3.UP * 0.6, Color(1.0, 0.6, 0.3), 14.0 * big, 10.0, 0.6)
	Fx.emit(game, c, Fx.quad("fire"), {"amount": 16, "exact": true, "life": 0.6, "spread": 180.0, "vel": Vector2(1.0, 4.0) * big, "damp": 6.0,
		"grav": Vector3(0, 3.0, 0), "radius": 0.3, "scale": Vector2(0.8, 1.5) * big, "grow": Vector2(0.6, 1.5), "spin": 80.0,
		"ramp": [Color(1.0, 0.85, 0.6, 0.8), Color(1.0, 0.55, 0.18, 0.7), Color(0.6, 0.2, 0.05, 0.35), Color(0.1, 0.05, 0.02, 0.0)]})
	Fx.emit(game, c, Fx.bit_mesh("scrap"), {"amount": 18, "exact": true, "life": 2.0, "spread": 80.0, "dir": Vector3.UP, "vel": Vector2(3.0, 9.0),
		"grav": Vector3(0, -16, 0), "scale": Vector2(1.2, 2.6), "spin": 600.0, "ramp": [Color(0.22, 0.23, 0.24), Color(0.16, 0.16, 0.17)]})
	Fx.emit(game, c, Fx.bit_mesh("spark"), {"amount": 40, "exact": true, "life": 1.0, "life_rand": 0.6, "spread": 180.0, "vel": Vector2(3.0, 10.0),
		"grav": Vector3(0, -12, 0), "damp": 1.0, "scale": Vector2(0.6, 1.4), "align": true,
		"ramp": [Color(1.0, 0.95, 0.75), Color(1.0, 0.55, 0.15), Color(0.8, 0.2, 0.05, 0.0)]})
	Fx.emit(game, c + Vector3.UP * 0.3, Fx.quad("smoke"), {"amount": 14, "exact": true, "life": 4.0, "life_rand": 0.3, "dir": Vector3.UP, "spread": 20.0,
		"vel": Vector2(1.0, 2.8), "damp": 1.0, "grav": Vector3(0.1, 0.5, 0), "radius": 0.3, "scale": Vector2(0.9, 1.4) * big, "grow": Vector2(0.6, 2.6),
		"ramp": [Color(0.1, 0.09, 0.08, 0.0), Color(0.09, 0.08, 0.08, 0.8), Color(0.3, 0.3, 0.3, 0.0)]})
	_chunks(game, c, 3, big * 0.7, 6.0)
	Fx.scorch(game, at)


## Outdoors a cargo plane passes over the spot a supply drop falls on (only a look: the crate is the server's).
static func flyover(game: Node, at: Vector3, yaw: float, friend: bool) -> void:
	if Fx.off():
		return
	var root := Node3D.new()
	var body := model("plane", 9.0, 90.0, true)
	body.name = "Body"
	root.add_child(body)
	_plane_lights(root, body)
	_loop(root, "plane_loop", 2.0, 50.0, 500.0)
	game.add_child(root)
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var high := at + Vector3.UP * 6.0 # (just over where the crate starts falling)
	root.global_position = high - dir * 140.0
	root.look_at(high, Vector3.UP)
	_contrails(root)
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", high + dir * 140.0, 7.0)
	tw.tween_callback(root.queue_free)
	var blink := root.create_tween().set_loops(14)
	blink.tween_callback(func() -> void:
		var st := root.get_node_or_null("Strobe") as Node3D
		if st != null:
			st.visible = not st.visible).set_delay(0.25)


## The tablet's screen lights up: its picture also glows, so it reads in a dark room.
static func light_screen(t: Node3D) -> void:
	for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		for i in m.get_surface_override_material_count():
			var mat := m.get_active_material(i) as StandardMaterial3D
			if mat == null or mat.albedo_texture == null:
				continue
			var lit := mat.duplicate() as StandardMaterial3D
			lit.emission_enabled = true
			lit.emission_texture = mat.albedo_texture
			lit.emission = Color(0.7, 1.0, 0.75)
			lit.emission_energy_multiplier = 0.12
			m.set_surface_override_material(i, lit)



## A drone or sentry being shot: sparks when it is hit, dark smoke below half, fire below a quarter (`hp` 0..1 from the server).
static func _hurt_look(v: Node3D, hp: float) -> void:
	var was := float(v.get_meta("hp", 1.0))
	v.set_meta("hp", hp)
	if hp >= was - 0.001 or Fx.off():
		return
	var mid := v.global_position + Vector3.UP * (float(v.get_meta("mid")) if v.has_meta("mid") else (1.0 if v.has_node("Beam") and not v.has_node("Rotor0") else 0.1))
	Fx.emit(v.get_parent(), mid, Fx.bit_mesh("spark"), {"amount": 9, "exact": true, "life": 0.35, "spread": 180.0, "vel": Vector2(2.0, 5.0),
		"grav": Vector3(0, -9, 0), "align": true, "ramp": [Color(1.0, 0.95, 0.7), Color(1.0, 0.55, 0.15, 0.0)]})
	if hp < 0.5 and not v.has_meta("smoking"):
		v.set_meta("smoking", true)
		var sm := Fx.emit(v, mid, Fx.quad("smoke"), {"amount": 26, "exact": true, "life": 1.8, "dir": Vector3.UP, "spread": 14.0, "vel": Vector2(0.6, 1.3),
			"grav": Vector3(0, 0.6, 0), "scale": Vector2(0.35, 0.6), "grow": Vector2(0.5, 2.4),
			"ramp": [Color(0.12, 0.11, 0.1, 0.0), Color(0.12, 0.11, 0.1, 0.6), Color(0.25, 0.24, 0.23, 0.0)]})
		_endless(sm, 1.8)
		if sm != null:
			sm.position = mid - v.global_position
	if hp < 0.25 and not v.has_meta("burning"):
		v.set_meta("burning", true)
		var fire := Fx.emit(v, mid, Fx.quad("fire"), {"amount": 20, "exact": true, "life": 0.5, "dir": Vector3.UP, "spread": 20.0, "vel": Vector2(0.5, 1.5),
			"grav": Vector3(0, 2.0, 0), "scale": Vector2(0.25, 0.45), "grow": Vector2(1.0, 0.3), "spin": 90.0,
			"ramp": [Color(1.0, 0.9, 0.6, 1.0), Color(1.0, 0.5, 0.12, 0.8), Color(0.5, 0.1, 0.02, 0.0)]})
		_endless(fire, 0.5)
		if fire != null:
			fire.position = mid - v.global_position


## A supply crate opened: a burst of light in the colour of what came out, and its icon rising out of the crate.
static func opened(game: Node, at: Vector3, s: int) -> void:
	if Fx.off():
		return
	var col: Color = Streaks.COLORS[s]
	Fx.light(game, at + Vector3.UP * 1.2, col, 8.0, 7.0, 0.9)
	Fx.ring(game, at + Vector3.UP * 0.06, Color(col, 0.9), 2.2, 0.4, 0.08)
	Fx.emit(game, at + Vector3.UP * 0.9, Fx.bit_mesh("spark"), {"amount": 24, "exact": true, "life": 0.8, "dir": Vector3.UP, "spread": 50.0,
		"vel": Vector2(2.0, 6.0), "grav": Vector3(0, -7, 0), "align": true, "ramp": [col.lightened(0.6), Color(col, 0.0)]})
	Fx.smoke(game, at + Vector3.UP * 0.6, 8, 0.6, Color(0.6, 0.58, 0.55, 0.45), 1.4, 0.6, 1.2)
	var tex := icon_tex(s, false)
	if tex == null:
		return
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 0.9 / float(tex.get_width())
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(sp)
	sp.global_position = at + Vector3.UP * 1.1
	sp.scale = Vector3.ONE * 0.2
	var tw := sp.create_tween().set_parallel(true)
	tw.tween_property(sp, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "global_position", at + Vector3.UP * 2.6, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "modulate:a", 0.0, 0.5).set_delay(1.1)
	tw.chain().tween_callback(sp.queue_free)


# ------------------------------------------------------------------ 1.35.0

## A Shield Drone took a hit: its shield flares, brightest towards `at`, with a spray of light where it struck.
static func shield_hit(v: Node3D, at: Vector3) -> void:
	if v == null or Fx.off():
		return
	var dome := v.get_node_or_null("Dome") as MeshInstance3D
	if dome != null:
		var m := dome.material_override as ShaderMaterial
		m.set_shader_parameter("hit", dome.to_local(at))
		m.set_shader_parameter("flash", 1.0)
		var tw := dome.create_tween()
		tw.tween_method(func(f: float) -> void: m.set_shader_parameter("flash", f), 1.0, 0.0, 0.5).set_ease(Tween.EASE_OUT)
		Fx.emit(v.get_parent(), dome.global_position + (at - dome.global_position).normalized() * 1.0, Fx.bit_mesh("spark"), {"amount": 8, "exact": true,
			"life": 0.3, "spread": 60.0, "dir": (at - dome.global_position).normalized(), "vel": Vector2(1.5, 4.0), "grav": Vector3.ZERO, "align": true,
			"ramp": [Color(0.8, 1.0, 0.95), Color(0.2, 0.95, 0.8, 0.0)]})
	var l := v.get_node_or_null("Light") as OmniLight3D
	if l != null:
		l.light_energy = 4.0


## A Shield Drone going down: a burst of cyan light and shards.
static func shield_break(game: Node, at: Vector3) -> void:
	if Fx.off():
		return
	Fx.light(game, at, Color(0.3, 1.0, 0.85), 10.0, 8.0, 0.5)
	Fx.ring(game, at, Color(0.3, 1.0, 0.85, 0.8), 2.4, 0.35, 0.05)
	Fx.emit(game, at, Fx.bit_mesh("shard"), {"amount": 22, "exact": true, "life": 1.2, "spread": 180.0, "vel": Vector2(2.0, 6.0), "grav": Vector3(0, -9, 0),
		"scale": Vector2(0.6, 1.4), "spin": 600.0, "ramp": [Color(0.6, 1.0, 0.95, 0.9), Color(0.2, 0.8, 0.7, 0.0)]})


## A guard dog lunges at somebody: its body springs forward and up, and settles.
static func pounce(v: Node3D) -> void:
	if v == null:
		return
	var body := v.get_node_or_null("Body") as Node3D
	if body == null:
		return
	v.set_meta("leaping", true)
	var tw := body.create_tween()
	tw.tween_property(body, "position", Vector3(0, 0.32, -0.55), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "rotation:x", 0.35, 0.12)
	tw.tween_property(body, "position", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(body, "rotation:x", 0.0, 0.28)
	tw.tween_callback(func() -> void: v.remove_meta("leaping"))


## A guard dog barks: its head (the whole body, it is one piece) jerks up.
static func bark(v: Node3D) -> void:
	if v == null or v.has_meta("leaping"):
		return
	var body := v.get_node_or_null("Body") as Node3D
	if body == null:
		return
	var tw := body.create_tween()
	tw.tween_property(body, "rotation:x", 0.14, 0.07)
	tw.tween_property(body, "rotation:x", 0.0, 0.2)


## A Smoke Screen canister comes down on `at` over `time` s (from under the ceiling indoors), trailing smoke; then it lies there hissing.
static func canister(game: Node, at: Vector3, time: float) -> void:
	if Fx.off():
		return
	var root := Node3D.new()
	var body := model(SMOKECAN[0], SMOKECAN[1], 0.0, true)
	root.add_child(body)
	game.add_child(root)
	var up := (game as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.UP * 40.0, PH.LAYER_WORLD))
	var top: float = minf(28.0, ((up["position"] as Vector3).y - at.y - 0.4) if not up.is_empty() else 28.0)
	root.global_position = at + Vector3.UP * top
	root.rotation = Vector3(randf() * 0.4, randf() * TAU, 0)
	var trail := Fx.emit(root, root.global_position, Fx.quad("smoke"), {"amount": 40, "exact": true, "life": 1.4, "dir": Vector3.UP, "spread": 20.0,
		"vel": Vector2(0.2, 0.8), "grav": Vector3(0, 0.3, 0), "scale": Vector2(0.25, 0.45), "grow": Vector2(0.6, 2.4),
		"ramp": [Color(0.85, 0.86, 0.88, 0.0), Color(0.82, 0.83, 0.85, 0.5), Color(0.8, 0.8, 0.82, 0.0)]})
	_endless(trail, 1.4)
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", at + Vector3.UP * 0.12, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		root.rotation = Vector3(PI * 0.5, root.rotation.y, 0) # (on its side)
		if trail != null:
			trail.emitting = false
		Fx.floor_dust(game, at, 1.4, 1.0)
		Fx.emit(game, at + Vector3.UP * 0.1, Fx.bit_mesh("spark"), {"amount": 8, "exact": true, "life": 0.3, "spread": 70.0, "vel": Vector2(1.0, 3.0),
			"grav": Vector3(0, -9, 0), "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.2, 0.0)]})
		# (1.35.0) lying there it spews: a hissing jet of smoke out of its end, and the red glow of the burning fill
		var way := Vector3(cos(root.rotation.y), 0.25, -sin(root.rotation.y)).normalized()
		var jet := Fx.emit(root, at + Vector3.UP * 0.15, Fx.quad("smoke"), {"amount": 36, "exact": true, "life": 1.6, "dir": way, "spread": 14.0,
			"vel": Vector2(2.5, 4.5), "damp": 2.2, "grav": Vector3(0, 0.6, 0), "scale": Vector2(0.25, 0.45), "grow": Vector2(0.6, 3.0),
			"ramp": [Color(0.95, 0.95, 0.96, 0.0), Color(0.9, 0.9, 0.92, 0.55), Color(0.85, 0.85, 0.87, 0.0)]})
		_endless(jet, 1.6)
		if jet != null:
			var jt := jet.create_tween()
			jt.tween_interval(3.2)
			jt.tween_callback(func() -> void: jet.emitting = false)
		var glow := _lamp(root, Vector3.ZERO, Color(1.0, 0.3, 0.12), 0.05, 2.2, "Flare")
		glow.global_position = at + Vector3.UP * 0.2
		_loop(root, "smoke_hiss_loop", -10.0, 3.0, 22.0))
	tw.tween_interval(SmokeCloud.LIFE - 1.0)
	tw.tween_callback(root.queue_free)


## An EMP goes off: a white-blue flash, a shell of light racing out over the map, rings on the ground, arcs and sparks.
static func emp_blast(game: Node, at: Vector3) -> void:
	if Fx.off():
		return
	var col := Color(0.55, 0.72, 1.0)
	var c := at + Vector3.UP * 0.8
	Fx.light(game, c + Vector3.UP * 1.5, col, 40.0, 60.0, 1.0)
	for k in 3:
		Fx.ring(game, at + Vector3.UP * (0.08 + k * 0.03), Color(col.lightened(0.3), 0.85 - k * 0.2), 18.0 + k * 22.0, 0.6 + k * 0.35, 0.12 - k * 0.03)
	var wave := MeshInstance3D.new() # the shell of light
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 48
	sm.rings = 24
	wave.mesh = sm
	var m := ShaderMaterial.new() # (1.35.0) crackling veins of charge and a bright rim, not the shield's hexagons
	m.shader = Fx.shader("streak_electric", ELECTRIC_SHADER)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("flash", 1.0)
	wave.material_override = m
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(wave)
	wave.global_position = c
	wave.scale = Vector3.ONE * 0.5
	var tw := wave.create_tween().set_parallel(true)
	tw.tween_property(wave, "scale", Vector3.ONE * 70.0, 1.1).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(f: float) -> void: m.set_shader_parameter("flash", f), 1.0, 0.0, 1.1)
	tw.chain().tween_callback(wave.queue_free)
	Fx.emit(game, c, Fx.bit_mesh("spark"), {"amount": 90, "exact": true, "life": 0.9, "life_rand": 0.5, "spread": 180.0, "vel": Vector2(4.0, 16.0),
		"grav": Vector3.ZERO, "damp": 4.0, "scale": Vector2(0.8, 1.8), "align": true, "ramp": [Color(1, 1, 1), Color(0.6, 0.75, 1.0), Color(0.3, 0.45, 1.0, 0.0)]})
	Fx.emit(game, c, Fx.quad("glow"), {"amount": 24, "exact": true, "life": 0.5, "spread": 180.0, "vel": Vector2(2.0, 9.0), "grav": Vector3.ZERO,
		"damp": 3.0, "scale": Vector2(0.6, 1.4), "grow": Vector2(1.0, 0.1), "ramp": [Color(0.9, 0.95, 1.0, 0.9), Color(0.4, 0.6, 1.0, 0.0)]})
	Fx.smoke(game, at + Vector3.UP * 0.3, 10, 0.7, Color(0.5, 0.55, 0.62, 0.4), 2.2, 0.6, 1.8)
	# (1.35.0) the air shocked by it, and lightning cracking out from the generator to the ground round it, three times
	_wave(game, c, col, 26.0, 0.9, 0.7)
	Fx.light(game, at + Vector3.UP * 0.2, col.lightened(0.2), 8.0, 22.0, 2.4)
	var space := (game as Node3D).get_world_3d().direct_space_state
	for k in 3:
		var tm := game.get_tree().create_timer(0.03 + k * 0.28)
		var wg: WeakRef = weakref(game) # (the match may be gone by then)
		tm.timeout.connect(func() -> void:
			var game_: Node = wg.get_ref() as Node
			if game_ == null or not game_.is_inside_tree():
				return
			for i in 7 - k * 2:
				var a := randf() * TAU
				var r := randf_range(4.0, 13.0 - k * 2.5)
				var far := at + Vector3(cos(a) * r, 0.0, sin(a) * r)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(far + Vector3.UP * 3.0, far + Vector3.DOWN * 6.0, PH.LAYER_WORLD))
				var end: Vector3 = (hit["position"] as Vector3) if not hit.is_empty() else far
				var side := space.intersect_ray(PhysicsRayQueryParameters3D.create(c, end, PH.LAYER_WORLD)) # (walls stop it)
				if not side.is_empty():
					end = side["position"]
				_bolt(game_, c + Vector3.UP * randf_range(-0.2, 0.6), end, col, 0.09 - k * 0.02, 0.35)
				Fx.emit(game_, end + Vector3.UP * 0.05, Fx.bit_mesh("spark"), {"amount": 10, "exact": true, "life": 0.4, "spread": 75.0, "dir": Vector3.UP,
					"vel": Vector2(2.0, 6.0), "grav": Vector3(0, -9, 0), "align": true, "ramp": [Color(1, 1, 1), Color(0.4, 0.6, 1.0, 0.0)]})
				Fx.light(game_, end + Vector3.UP * 0.5, col, 4.0, 6.0, 0.15))


## (1.35.0) A bolt of lightning from `from` to `to`: a jagged line (and a branch) that flickers and is gone in `life` s.
static func _bolt(game: Node, from: Vector3, to: Vector3, col: Color, width: float, life: float) -> void:
	var pts: Array[Vector3] = [from]
	var n := 8
	var d := to - from
	var side := d.cross(Vector3.UP).normalized() if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var lift := d.cross(side).normalized()
	for i in range(1, n):
		var t := float(i) / n
		var j := d.length() * 0.09 * sin(t * PI)
		pts.append(from + d * t + side * randf_range(-j, j) + lift * randf_range(-j, j))
	pts.append(to)
	var segs: Array[MeshInstance3D] = []
	for i in pts.size() - 1:
		segs.append(_seg(game, pts[i], pts[i + 1], col.lightened(0.5), width))
	var at := 2 + randi() % 4 # a branch off the middle
	var bd := (to - from).normalized().rotated(Vector3.UP, randf_range(-1.0, 1.0)) * d.length() * 0.3
	segs.append(_seg(game, pts[at], pts[at] + bd + Vector3.DOWN * d.length() * 0.1, col, width * 0.6))
	for sg: MeshInstance3D in segs:
		var m := sg.material_override as ShaderMaterial
		var tw := sg.create_tween()
		tw.tween_method(func(f: float) -> void: m.set_shader_parameter("fade", f * (0.45 + 0.55 * float(randi() % 2))), 1.0, 0.0, life)
		tw.tween_callback(sg.queue_free)


static func _seg(game: Node, a: Vector3, b: Vector3, col: Color, width: float) -> MeshInstance3D:
	var mi := Fx._ribbon_node(game, col, width)
	var dir := (b - a).normalized()
	var up := Vector3.RIGHT if absf(dir.y) > 0.99 else Vector3.UP
	mi.global_transform = Transform3D(Basis.looking_at(dir, up).scaled_local(Vector3(1, 1, maxf(a.distance_to(b), 0.02))), (a + b) * 0.5)
	return mi


## (1.35.0) The EMP's shell of charge: thin bright veins crawling over it, a hot rim, `flash` 1..0 as it fades.
const ELECTRIC_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.55, 0.72, 1.0, 1.0);
uniform float flash = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 q = normalize(lp) * 7.0;
	float t = TIME * 2.5;
	float v = n3(q + vec3(0.0, t, 0.0)) * 0.65 + n3(q * 2.3 - vec3(t, 0.0, t)) * 0.35;
	float vein = 1.0 - smoothstep(0.0, 0.012, abs(v - 0.5)); // (thin: from inside it is a sky of fine crackling lines, not ropes)
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	float k = flash * (vein * (0.12 + rim * 1.2) + rim * 0.8 + 0.03); // (the veins mostly along its edge: from inside only a faint crackle)
	ALBEDO = mix(tint.rgb, vec3(1.0), vein * rim * 0.5) * 1.6;
	ALPHA = clamp(k, 0.0, 1.0);
}
"""


## One Gun Run round: a tracer from the jet, a spurt of dirt and stone, sparks and a flash (`big`: dust over the floor too).
static func gun_round(game: Node, at: Vector3, from: Vector3, big: bool) -> void:
	if Fx.off():
		return
	Fx.tracer(game, from + (at - from).normalized() * 6.0, at, Color(1.0, 0.75, 0.35), 0.07, 0.6)
	Fx.light(game, at + Vector3.UP * 0.6, Color(1.0, 0.7, 0.35), 6.0, 7.0, 0.12)
	Fx.emit(game, at, Fx.bit_mesh("chip"), {"amount": 12, "exact": true, "life": 1.1, "spread": 35.0, "dir": Vector3.UP, "vel": Vector2(3.0, 9.0),
		"grav": Vector3(0, -16, 0), "scale": Vector2(1.2, 3.0), "spin": 500.0, "ramp": [Color(0.3, 0.27, 0.22), Color(0.22, 0.2, 0.17)]})
	Fx.emit(game, at, Fx.bit_mesh("spark"), {"amount": 10, "exact": true, "life": 0.45, "spread": 70.0, "dir": Vector3.UP, "vel": Vector2(3.0, 8.0),
		"grav": Vector3(0, -9, 0), "align": true, "ramp": [Color(1.0, 0.95, 0.7), Color(1.0, 0.5, 0.15, 0.0)]})
	Fx.emit(game, at + Vector3.UP * 0.3, Fx.quad("smoke"), {"amount": 5, "exact": true, "life": 2.0, "dir": Vector3.UP, "spread": 30.0, "vel": Vector2(1.0, 3.0),
		"damp": 1.5, "grav": Vector3(0, 0.4, 0), "scale": Vector2(0.8, 1.3), "grow": Vector2(0.5, 2.2),
		"ramp": [Color(0.45, 0.4, 0.35, 0.0), Color(0.42, 0.38, 0.33, 0.55), Color(0.5, 0.48, 0.45, 0.0)]})
	Fx._card(game, at + Vector3.UP * 0.3, Fx._flash_mat("glow", Color(1.0, 0.75, 0.4, 0.85)), 0.3, 2.2, 0.09, false, "albedo_color:a")
	Fx.emit(game, at + Vector3.UP * 0.2, Fx.quad("fire"), {"amount": 7, "exact": true, "life": 0.22, "spread": 70.0, "dir": Vector3.UP, "vel": Vector2(1.0, 3.5),
		"damp": 6.0, "grav": Vector3.ZERO, "scale": Vector2(0.5, 0.9), "grow": Vector2(0.8, 1.4), "ramp": [Color(1.0, 0.95, 0.75, 1.0), Color(1.0, 0.5, 0.12, 0.0)]})
	if big:
		Fx.floor_dust(game, at, 1.8, 1.0)
		Fx.scorch(game, at)


## The Gun Run's line while marking: a red strip on the ground as long as the run, with an arrow the way the jet goes.
static func aim_line(length: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.4, 0.02, length)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.35, 0.15, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5: # chevrons along it
		var ch := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.6, 1.2, 0.02)
		ch.mesh = pm
		ch.material_override = m
		ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ch.rotation = Vector3(-PI * 0.5, 0, 0)
		ch.position = Vector3(0, 0.02, length * 0.5 - length * (k + 0.5) / 5.0)
		mi.add_child(ch)
	return mi


## (1.35.0) The Sky Rocket's camera, like a thermal sight: black and white, hard contrast, a sharp edge, grain that crawls,
## a little lens bend and colour split at the edges, darker corners. Drawn under the HUD (a CanvasLayer of its own).
const PILOT_SHADER := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float kick = 0.0; // the boost: the picture shakes and blooms for a moment
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	float r2 = dot(c, c);
	vec2 uv = 0.5 + c * (1.0 - 0.07 * r2);
	vec2 px = SCREEN_PIXEL_SIZE;
	float ca = 0.006 * r2 + 0.002 * kick;
	vec3 col = vec3(texture(screen, uv + c * ca).r, texture(screen, uv).g, texture(screen, uv - c * ca).b);
	vec3 blur = (texture(screen, uv + vec2(px.x, 0.0)).rgb + texture(screen, uv - vec2(px.x, 0.0)).rgb
		+ texture(screen, uv + vec2(0.0, px.y)).rgb + texture(screen, uv - vec2(0.0, px.y)).rgb) * 0.25;
	col += (col - blur) * 0.7;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	l = smoothstep(0.03, 0.92, pow(clamp(l, 0.0, 1.0), 0.9));
	vec2 g = floor(SCREEN_UV / px / 1.5);
	l += (hash(g + fract(TIME * 7.13) * vec2(117.0, 59.0)) - 0.5) * 0.13;
	l += kick * 0.18;
	l *= 1.0 - smoothstep(0.08, 0.36, r2) * 0.7;
	COLOR = vec4(vec3(l) * vec3(0.93, 0.97, 1.0), 1.0);
}"""

const HOT_SHADER := """shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, fog_disabled, cull_back;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.7 + 0.7 * rim);
}"""


static func pilot_view(game: Node, layer: int) -> CanvasLayer:
	var cl := CanvasLayer.new()
	cl.layer = layer
	var r := ColorRect.new()
	r.name = "View"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("pilot_view", PILOT_SHADER)
	r.material = m
	cl.add_child(r)
	game.add_child(cl)
	return cl


## People glow white-hot on the missile camera (only there: the pilot's own screen, while steering).
static func hot_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Fx.shader("pilot_hot", HOT_SHADER)
	return m
