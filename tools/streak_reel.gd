extends "res://tools/streak_preview.gd"
## A showcase film of the score streaks (1.34.0) on a real map, with sound: each streak called in and doing its whole thing,
## its name on screen. Windowed, with Godot's movie writer:
##   godot --path . --resolution 1920x1080 --position 4000,4000 --write-movie C:/dir/reel.avi --fixed-fps 30 -s tools/run_tool.gd -- --tool=res://tools/streak_reel.gd [--shots=a,b]
## Shots: open sweep jam drop drone sentry rocket mortar end. (Then ffmpeg makes it an mp4.)

const REEL := ["open", "sweep", "jam", "drop", "drone", "sentry", "rocket", "mortar", "end"]
const LENGTH := {"open": 3.2, "sweep": 5.2, "jam": 5.0, "drop": 7.6, "drone": 6.6, "sentry": 8.2, "rocket": 6.4, "mortar": 8.4, "end": 3.4}
const MAP := 10 # the Old Town Plaza
const SPOT := Vector3(26.0, 0, -21.0) # the Market Courtyard (Site B): open sky, the stalls, house fronts all round

var _map_root: Node3D
var _c := Vector3.ZERO # the floor at SPOT
var _ui: CanvasLayer
var _title: Label
var _sub: Label
var _over: Control # the jammer's static, the rocket's camera
var _over_kind := ""
var _done := {}
var _shake := 0.0
var _cam_at := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _wait := 4 # frames for the map's bodies to settle
var _v: Dictionary = {} # this shot's things by name
var _blasts: Array = [] # [time, where, kind]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_jobs = Array(a.substr(8).split(","))
	if _jobs.is_empty():
		_jobs = REEL.duplicate()
	_map_root = Node3D.new()
	get_root().add_child(_map_root)
	MapBuilder.build(_map_root, MAP)
	get_tree().current_scene = _map_root
	_ui = CanvasLayer.new()
	_ui.layer = 5
	get_root().add_child(_ui)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	_ui.add_child(_over)
	_title = Label.new()
	_title.label_settings = UiTheme.marker_settings(76, Color.WHITE, 10, Color(0.05, 0.04, 0.03, 0.85))
	_ui.add_child(_title)
	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 30)
	_sub.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	_sub.add_theme_constant_override("outline_size", 8)
	_sub.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.9))
	_ui.add_child(_sub)


## The shot's own things live under a node that goes with it; the map stays.
func _build() -> void:
	if _stage != null:
		_stage.queue_free()
	_things.clear()
	_v.clear()
	_blasts.clear()
	_done.clear()
	_over_kind = ""
	_stage = Node3D.new()
	_map_root.add_child(_stage)
	_game = _fake_game()
	_stage.add_child(_game)
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 60.0
		_map_root.add_child(_cam)
		_cam.make_current()
	_cam.fov = 60.0


func _floor_at(at: Vector3) -> Vector3:
	var space := get_root().get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 30.0, at.z), Vector3(at.x, -10.0, at.z), PH.LAYER_WORLD))
	return Vector3(at.x, (hit["position"] as Vector3).y if not hit.is_empty() else 0.0, at.z)


func _once(key: String, at: float) -> bool:
	if _t >= at and not _done.has(key):
		_done[key] = true
		return true
	return false


## A target dummy in the enemy's red: a torso, a head, a stand.
func _dummy(at: Vector3) -> Node3D:
	var n := Node3D.new()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.62, 0.12, 0.1)
	red.roughness = 0.7
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.32, 0.2)
	for part: Array in [[CapsuleMesh.new(), Vector3(0, 1.15, 0), red], [SphereMesh.new(), Vector3(0, 1.78, 0), red], [CylinderMesh.new(), Vector3(0, 0.35, 0), wood]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		if part[0] is CapsuleMesh:
			(part[0] as CapsuleMesh).radius = 0.26
			(part[0] as CapsuleMesh).height = 0.95
		elif part[0] is SphereMesh:
			(part[0] as SphereMesh).radius = 0.16
			(part[0] as SphereMesh).height = 0.32
		else:
			(part[0] as CylinderMesh).top_radius = 0.05
			(part[0] as CylinderMesh).bottom_radius = 0.22
			(part[0] as CylinderMesh).height = 0.7
		mi.position = part[1]
		mi.material_override = part[2]
		n.add_child(mi)
	_stage.add_child(n)
	n.global_position = at
	return n


func _name(title: String, sub: String) -> void:
	_title.text = title
	_sub.text = sub


func _setup(name: String) -> void:
	_build()
	_len = float(LENGTH.get(name, 4.0))
	_c = _floor_at(SPOT)
	var c := _c
	match name:
		"open":
			var t := StreakLook.model("tablet", 0.27, 180.0, true)
			StreakLook.light_screen(t)
			_stage.add_child(t)
			t.global_position = c + Vector3(0, 1.45, 6.0)
			t.rotation_degrees.x = -28
			_v["tablet"] = t
			_name("SCORE STREAKS", "Team Deathmatch  ·  Free for All  ·  Hold the Room")
		"sweep":
			_v["plane"] = _thing(Streaks.SWEEP, c + Vector3(-80, 17, 4), PI * 0.5 + PI, 0.0, 0.0, Vector3(26, 0, 0))
			_name("RECON SWEEP", "400  ·  every enemy on your map for 30 s")
		"jam":
			_v["plane"] = _thing(Streaks.JAM, c + Vector3(70, 15, -2), PI * 0.5, 0.0, 0.0, Vector3(-24, 0, 0))
			_name("JAMMER", "500  ·  the enemy's map turns to static")
		"drop":
			_v["crate"] = _thing(Streaks.DROP, c + Vector3(0, 16, 0), 0.4, 0.0, 0.0, Vector3(0, -3.4, 0))
			StreakLook.flyover(_game, c + Vector3(0, 12, 0), PI * 0.5, true)
			_name("SUPPLY DROP", "550  ·  a crate with a random streak inside")
		"drone":
			_v["drone"] = _thing(Streaks.DRONE, c + Vector3(-12, 1.7, 9), 0.0, -0.05, 1.0)
			_v["target"] = _dummy(c + Vector3(5, 0, -4))
			_name("SEEKER DRONE", "600  ·  hunts the nearest enemy and blows up")
		"sentry":
			_v["sentry"] = _thing(Streaks.SENTRY, c, PI, 0.0, 1.0)
			for k in 3:
				_dummy(_floor_at(c + Vector3(-7 + k * 7, 0, -9 - abs(k - 1) * 2.0)))
			_name("SENTRY GUN", "800  ·  guards a spot for a minute")
		"rocket":
			var from := c + Vector3(14, 46, 30)
			var dir := (c - from).normalized()
			var yaw := atan2(-dir.x, -dir.z)
			var pitch := asin(dir.y)
			_v["rocket"] = _thing(Streaks.ROCKET, from, yaw, pitch, 0.0, dir * 15.0)
			_v["dir"] = dir
			_dummy(c + Vector3(1.5, 0, 0.5))
			_dummy(c + Vector3(-1.2, 0, -1.0))
			_over_kind = "pilot"
			_name("SKY ROCKET", "900  ·  fly it down from the sky; click to boost")
		"mortar":
			var spots: Array = []
			for k in 3:
				spots.append(_floor_at(c + Vector3(-7 + k * 7, 0, -2 + (k % 2) * 4)))
			_v["spots"] = spots
			_name("MORTAR STRIKE", "1000  ·  mark three spots on the tablet")
		"end":
			StreakLook.blast(_game, c + Vector3(0, 0, -4), Streaks.ROCKET)
			_name("PROP HUNT 1.34.0", "Score streaks are in")
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0


func _process(delta: float) -> void:
	if _wait > 0:
		_wait -= 1
		return
	if _i < 0 or _t >= _len:
		_i += 1
		if _i >= _jobs.size():
			quit()
			return
		_t = 0.0
		_setup(_jobs[_i])
	_t += delta
	var name: String = _jobs[_i]
	_step(name, delta)
	for t: Array in _things:
		var st: Array = t[2]
		st[3] = (st[3] as Vector3) + (t[3] as Vector3) * delta
		StreakLook.update(t[0], t[1], st, delta, true)
	for b: Array in _blasts.duplicate():
		if _t >= float(b[0]):
			_blasts.erase(b)
			StreakLook.blast(_game, b[1], int(b[2]))
			Sfx.play_at(_game, "streak_blast", b[1], 4.0, 30.0)
			_shake = maxf(_shake, 0.35 if int(b[2]) == Streaks.ROCKET else 0.22)
	# the title: in, held, out; bottom left, with a little slide
	var a := clampf((_t - 0.25) / 0.35, 0.0, 1.0) * clampf((_len - _t) / 0.45, 0.0, 1.0)
	var sz := get_root().get_visible_rect().size
	_title.modulate.a = a
	_sub.modulate.a = a
	_title.position = Vector2(90.0 - (1.0 - a) * 40.0, sz.y - 230.0)
	_sub.position = Vector2(96.0 - (1.0 - a) * 40.0, sz.y - 125.0)
	if name == "open" or name == "end":
		_title.position = Vector2(sz.x * 0.5 - _title.size.x * 0.5, sz.y * 0.42 - (1.0 - a) * 20.0)
		_sub.position = Vector2(sz.x * 0.5 - _sub.size.x * 0.5, sz.y * 0.42 + 105.0)
	_shake = move_toward(_shake, 0.0, delta * 0.6)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.25
	_cam.global_position = _cam_at + jolt
	if _cam_look.distance_to(_cam_at) > 0.01:
		_cam.look_at(_cam_look + jolt * 0.5, Vector3.UP)
	_over.queue_redraw()
	return


## Each shot's camera and what happens when.
func _step(name: String, delta: float) -> void:
	var c := _c
	var t := _t
	match name:
		"open":
			var tab: Node3D = _v["tablet"]
			var k := smoothstep(0.0, _len, t)
			_cam_look = tab.global_position
			_cam_at = tab.global_position + Vector3(0.0, 0.55 - k * 0.2, 0.95 - k * 0.55)
			if _once("beep", 0.9) or _once("beep2", 1.15):
				Sfx.play_at(_game, "tablet_beep", tab.global_position, -2.0)
		"sweep", "jam":
			var p: Node3D = _v["plane"]
			if _once("vo", 0.3):
				Sfx.play_voice(_game, "vo_st_sweep" if name == "sweep" else "vo_st_jam")
			var base := c + (Vector3(-2, 1.7, 9) if name == "sweep" else Vector3(4, 1.2, 10))
			_cam_at = base
			_cam_look = _cam_look.lerp(p.global_position, 1.0 - exp(-delta * 6.0)) if _cam_look != Vector3.ZERO and t > 0.1 else p.global_position
			if name == "sweep" and _once("ping", 2.6):
				Sfx.play_at(_game, "sweep_ping", c, 0.0, 40.0)
			if name == "jam":
				_over_kind = "jam" if t > 2.6 else ""
		"drop":
			var v: Node3D = _v["crate"]
			var st: Array = _things[0][2]
			if _once("vo", 0.3):
				Sfx.play_voice(_game, "vo_st_drop")
			if (st[3] as Vector3).y <= c.y and not _done.has("land"):
				_done["land"] = true
				_things[0][3] = Vector3.ZERO
				st[3] = Vector3(c.x, c.y, c.z)
				st[6] = 1.0
				StreakLook.landed(v)
				Sfx.play_at(_game, "crate_land", c, 2.0)
				Fx.floor_dust(_game, c, 2.2, 1.4)
				_shake = 0.12
			if _once("open", 6.4):
				Sfx.play_at(_game, "crate_open", c, 0.0)
				StreakLook.opened(_game, c, Streaks.SENTRY)
			var ang := 0.6 + t * 0.06
			_cam_at = c + Vector3(sin(ang) * 9.0, 1.5, cos(ang) * 9.0)
			_cam_look = (v.global_position + Vector3.UP * 0.6).lerp(c + Vector3.UP * 0.8, clampf((t - 4.0) / 1.5, 0.0, 1.0))
		"drone":
			var d: Node3D = _v["drone"]
			var target: Node3D = _v["target"]
			var st: Array = _things[0][2]
			if _once("vo", 0.2):
				Sfx.play_voice(_game, "vo_st_drone")
			var goal := target.global_position + Vector3.UP * 1.2
			var to: Vector3 = goal - (st[3] as Vector3)
			if not _done.has("boom"):
				var speed := 5.5 if t > 0.6 else 0.0
				_things[0][3] = to.normalized() * speed
				st[4] = atan2(-to.x, -to.z)
				if fmod(t, 0.6) < delta:
					Sfx.play_at(_game, "drone_beep", d.global_position, -4.0)
				if to.length() < 1.1:
					_done["boom"] = true
					_things[0][3] = Vector3.ZERO
					d.visible = false
					target.visible = false
					_blasts.append([t, target.global_position + Vector3.UP * 0.6, Streaks.DRONE])
			var side := Vector3(2.6, 0.5, 2.2) if t < 3.4 else Vector3(-3.5, 1.2, 4.0)
			var want := (d.global_position if d.visible else target.global_position) + side
			_cam_at = _cam_at.lerp(want, 1.0 - exp(-delta * 3.0)) if t > 0.1 else want
			_cam_look = d.global_position if d.visible else target.global_position + Vector3.UP
		"sentry":
			var s: Node3D = _v["sentry"]
			var st: Array = _things[0][2]
			if _once("vo", 0.2):
				Sfx.play_voice(_game, "vo_st_sentry")
			if t > 1.2 and t < 5.6:
				var aim := c + Vector3(sin(t * 0.9) * 8.0, 1.2, -10.0) - c
				st[4] = atan2(-aim.x, -aim.z) # (it faces -z at yaw 0)
				if fmod(t, Streaks.SENTRY_EVERY) < delta and fmod(t, 1.4) < 0.9:
					var dir := (-s.global_basis.z).normalized()
					var from := s.global_position + Vector3.UP * 0.95 + dir * 0.4
					var hit := get_root().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + dir * 0.6, from + dir * 40.0, PH.LAYER_WORLD))
					var end: Vector3 = hit["position"] if not hit.is_empty() else from + dir * 40.0
					Sfx.play_at(_game, "sentry_fire", from, -2.0, 9.0)
					Fx.muzzle_flash(_game, from + dir * 0.55, dir, 0.7, false)
					Fx.tracer(_game, from + dir * 0.6, end, Color(1.0, 0.85, 0.5), 0.03, 0.9)
					var right := dir.cross(Vector3.UP).normalized()
					Fx.emit(_game, from + right * 0.12, Fx.bit_mesh("scrap"), {"amount": 1, "exact": true, "life": 0.9, "dir": (right + Vector3.UP * 0.8).normalized(),
						"spread": 15.0, "vel": Vector2(2.0, 3.2), "grav": Vector3(0, -9.8, 0), "scale": Vector2(1.6, 1.9), "spin": 900.0,
						"ramp": [Color(0.85, 0.65, 0.25), Color(0.75, 0.55, 0.2)]})
					if not hit.is_empty():
						GunFx.impact(_game, end, hit["normal"], "stone", false)
					StreakLook.kick(s)
			if _once("hit1", 5.8):
				st[6] = 0.45
			if _once("hit2", 6.5):
				st[6] = 0.2
			if t > 5.8 and t < 7.4 and fmod(t, 0.25) < delta:
				Sfx.play_at(_game, "impact_metal", s.global_position + Vector3.UP, -2.0)
				st[6] = maxf(float(st[6]) - 0.01, 0.05)
			if _once("pop", 7.5):
				s.visible = false
				_blasts.append([t, s.global_position + Vector3.UP * 0.4, Streaks.DRONE])
			var ang := 2.4 + t * 0.16
			_cam_at = c + Vector3(sin(ang) * 3.4, 1.35, cos(ang) * 3.4)
			_cam_look = c + Vector3.UP * 0.8
		"rocket":
			var r: Node3D = _v["rocket"]
			var dir: Vector3 = _v["dir"]
			var st: Array = _things[0][2]
			if _once("vo", 0.15):
				Sfx.play_voice(_game, "vo_st_rocket")
				Sfx.play_at(_game, "rocket_launch", r.global_position, 2.0, 40.0)
			if _once("boost", 2.0):
				_things[0][3] = dir * 44.0
				Sfx.play_at(_game, "rocket_boost", r.global_position, 4.0, 40.0)
				_cam.fov = 75.0
			var pos: Vector3 = st[3]
			if pos.y <= c.y + 0.4 and not _done.has("boom"):
				_done["boom"] = true
				_things[0][3] = Vector3.ZERO
				r.visible = false
				_blasts.append([t, Vector3(pos.x, c.y, pos.z), Streaks.ROCKET])
				_over_kind = ""
				_v["hit_t"] = t
			if not _done.has("boom") and t < 2.55:
				_cam_at = pos + dir * 0.4 + Vector3.UP * 0.05 # the rocket's own camera
				_cam_look = pos + dir * 10.0
			else:
				_over_kind = ""
				_cam.fov = 62.0
				_cam_at = c + Vector3(-12, 3.0, 11)
				_cam_look = c + Vector3.UP * 1.5
		"mortar":
			var spots: Array = _v["spots"]
			if _once("vo", 0.2):
				Sfx.play_voice(_game, "vo_st_mortar")
			for k in 3:
				if _once("mark%d" % k, 0.6 + k * 0.45):
					var ring := StreakLook.aim_ring()
					_stage.add_child(ring)
					ring.global_position = (spots[k] as Vector3) + Vector3.UP * 0.08
					Sfx.play_at(_game, "tablet_beep", spots[k], 0.0)
				for n in 3:
					if _once("shell%d_%d" % [k, n], 2.4 + k * 0.5 + n * 0.55):
						var at: Vector3 = (spots[k] as Vector3) + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
						StreakLook.shell(_game, at, 1.4)
						Sfx.play_at(_game, "mortar_whistle", at + Vector3.UP * 8.0, 0.0, 30.0)
						_blasts.append([t + 1.4, at, Streaks.MORTAR])
			var k2 := smoothstep(0.0, _len, t)
			_cam_at = c + Vector3(-15 + k2 * 4.0, 5.5 - k2 * 1.5, 15 - k2 * 3.0)
			_cam_look = c + Vector3(0, 1.0, 0)
		"end":
			_cam_at = c + Vector3(-10 + t * 0.8, 2.2, 10 - t * 0.6)
			_cam_look = c + Vector3(0, 2.5, -4)


## The jammer's torn static over the whole screen; the rocket's green camera with its lines and cross.
func _draw_over() -> void:
	var sz := _over.size
	if _over_kind == "jam":
		var k := clampf((_t - 2.6) / 0.3, 0.0, 1.0)
		for i in 160:
			var y := randf() * sz.y
			var h := randf_range(1.0, 7.0)
			_over.draw_rect(Rect2(randf() * sz.x * 0.4, y, randf_range(sz.x * 0.2, sz.x), h), Color(1, 1, 1, randf_range(0.05, 0.35) * k))
		_over.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.35, 0.2, 0.5, 0.22 * k))
		var font := UiTheme.marker()
		_over.draw_string(font, Vector2(sz.x * 0.5 - 220, sz.y * 0.3), "SIGNAL JAMMED", HORIZONTAL_ALIGNMENT_LEFT, -1, 70, Color(1, 0.4, 0.9, k * (0.6 + 0.4 * sin(_t * 30.0))))
	elif _over_kind == "pilot":
		_over.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.2, 0.9, 0.35, 0.16))
		var y := 0.0
		while y < sz.y:
			_over.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.12), 1.0)
			y += 4.0
		var m := sz * 0.5
		var g := Color(0.75, 1.0, 0.75, 0.9)
		_over.draw_arc(m, 46, 0, TAU, 40, g, 2.0)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_over.draw_line(m + d * 60.0, m + d * 110.0, g, 2.0)
		var alt := 0.0
		if not _things.is_empty():
			alt = ((_things[0][2] as Array)[3] as Vector3).y - _c.y
		_over.draw_string(UiTheme.marker(), Vector2(sz.x - 330, 120), "ALT %d m" % roundi(alt), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, g)
		for cx: float in [-1.0, 1.0]:
			for cy: float in [-1.0, 1.0]:
				var o := m + Vector2(cx * sz.x * 0.36, cy * sz.y * 0.34)
				_over.draw_line(o, o - Vector2(cx * 60, 0), g, 3.0)
				_over.draw_line(o, o - Vector2(0, cy * 60), g, 3.0)
