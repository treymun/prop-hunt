extends "res://tools/streak_preview.gd"
## A showcase film of all twelve score streaks (1.35.0; the first cut, 1.34.0, had seven) on a real map, with sound: each streak
## called in and doing its whole thing to real soldiers, its card on screen, letterboxed. Windowed, with Godot's movie writer:
##   godot --path . --resolution 1920x1080 --position 4000,4000 --write-movie C:/dir/reel.avi --fixed-fps 30 -s tools/run_tool.gd -- --tool=res://tools/streak_reel.gd [--shots=a,b]
## Shots: open sweep jam smoke drop drone shield sentry rocket dogs mortar gunrun emp end. (Then ffmpeg lays the music under it and makes an mp4.)

const REEL := ["open", "sweep", "jam", "smoke", "drop", "drone", "shield", "sentry", "rocket", "dogs", "mortar", "gunrun", "emp", "end"]
const LENGTH := {"open": 3.8, "sweep": 4.6, "jam": 4.4, "smoke": 5.6, "drop": 6.8, "drone": 5.6, "shield": 5.4, "sentry": 7.4,
	"rocket": 6.2, "dogs": 5.2, "mortar": 7.6, "gunrun": 6.4, "emp": 6.0, "end": 5.0}
const KIND := {"sweep": Streaks.SWEEP, "jam": Streaks.JAM, "smoke": Streaks.SMOKE, "drop": Streaks.DROP, "drone": Streaks.DRONE,
	"shield": Streaks.SHIELD, "sentry": Streaks.SENTRY, "rocket": Streaks.ROCKET, "dogs": Streaks.DOGS, "mortar": Streaks.MORTAR,
	"gunrun": Streaks.GUNRUN, "emp": Streaks.EMP}
const MAP := 10 # the Old Town Plaza
const SPOT := Vector3(25.5, 0, -26.5) # the Market Courtyard (Site B): open sky, the stalls, house fronts all round (clear of the 1.35.0 crates)
## Shots filmed somewhere else than SPOT: the dogs along the courtyard's south side, the Gun Run's line in over the roofs.
const AT := {"dogs": Vector3(18.5, 0, -31.0), "gunrun": Vector3(31.5, 0, -12.5)}
const RUN_WAY := Vector3(0.618, 0, 0.786) # the Gun Run's line: from the south-west roofs into the courtyard's north-east corner
const RED := Color(0.62, 0.13, 0.11)
const BLUE := Color(0.16, 0.34, 0.72)
const WIDE := 2.39 # the film's shape: black bars above and below

var _map_root: Node3D
var _c := Vector3.ZERO # the floor at this shot's spot
var _ui: CanvasLayer
var _title: Label
var _sub: Label
var _line: Label
var _over: Control # the bars, the card's colour strip and icon, the jammer's static, the rocket's camera
var _over_kind := ""
var _done := {}
var _shake := 0.0
var _cam_at := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _wait := 4 # frames for the map's bodies to settle
var _v: Dictionary = {} # this shot's things by name
var _blasts: Array = [] # [time, where, kind]
var _men: Array = [] # [HunterBody, velocity]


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
	_title.label_settings = UiTheme.marker_settings(72, Color.WHITE, 10, Color(0.05, 0.04, 0.03, 0.85))
	_ui.add_child(_title)
	_sub = _label(30, Color(1, 0.95, 0.85))
	_line = _label(24, Color(0.92, 0.9, 0.86, 0.9))


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.9))
	_ui.add_child(l)
	return l


## The shot's own things live under a node that goes with it; the map stays.
func _build() -> void:
	if _stage != null:
		_stage.queue_free()
	_things.clear()
	_v.clear()
	_blasts.clear()
	_done.clear()
	_men.clear()
	_over_kind = ""
	_stage = Node3D.new()
	_map_root.add_child(_stage)
	_game = _fake_game()
	_stage.add_child(_game)
	if _cam == null:
		_cam = Camera3D.new()
		_map_root.add_child(_cam)
		_cam.make_current()
		var at := CameraAttributesPractical.new() # a little softness far off, as a film lens has
		at.dof_blur_far_enabled = true
		at.dof_blur_far_distance = 55.0
		at.dof_blur_far_transition = 40.0
		at.dof_blur_amount = 0.05
		_cam.attributes = at
	_cam.fov = 58.0


func _floor_at(at: Vector3) -> Vector3:
	var space := get_root().get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 30.0, at.z), Vector3(at.x, -10.0, at.z), PH.LAYER_WORLD))
	return Vector3(at.x, (hit["position"] as Vector3).y if not hit.is_empty() else 0.0, at.z)


func _once(key: String, at: float) -> bool:
	if _t >= at and not _done.has(key):
		_done[key] = true
		return true
	return false


## A soldier (one of the game's own two), in the enemy's red or a friend's blue, holding a rifle.
func _man(at: Vector3, yaw: float, shirt: Color, look := 0) -> HunterBody:
	var b := PropLibrary.make_hunter_visual(look, 0)
	_stage.add_child(b)
	b.global_position = _floor_at(at)
	b.rotation.y = yaw
	b.tint(shirt)
	_men.append([b, Vector3.ZERO])
	return b


func _run(b: HunterBody, vel: Vector3) -> void:
	for m: Array in _men:
		if m[0] == b:
			m[1] = vel
			if vel.length() > 0.1:
				b.rotation.y = atan2(-vel.x, -vel.z)


## A soldier goes down, thrown away from `from` (the game's own fall: a limp body on the map).
func _kill(b: HunterBody, from: Vector3, power := 1.0) -> void:
	if b == null or not b.visible:
		return
	var way := b.global_position - from
	way.y = 0.0
	b.fall_copy(_stage, way.normalized() if way.length() > 0.05 else Vector3.FORWARD, 6.0, power)
	b.visible = false


## Every soldier in `r` m of `at` goes down.
func _kill_near(at: Vector3, r: float) -> void:
	for m: Array in _men:
		var b: HunterBody = m[0]
		if b.visible and b.global_position.distance_to(at) < r:
			_kill(b, at, 1.0)


func _name(title: String, sub: String, line := "") -> void:
	_title.text = title
	_sub.text = sub
	_line.text = line


func _setup(name: String) -> void:
	_build()
	_len = float(LENGTH.get(name, 4.0))
	_c = _floor_at(AT.get(name, SPOT))
	var c := _c
	if KIND.has(name):
		var k: int = KIND[name]
		_name(String(Streaks.NAMES[k]).to_upper(), "%d points" % int(Streaks.COST[k]), String(Streaks.LINES[k]))
	match name:
		"open":
			var t := StreakLook.model("tablet", 0.27, 180.0, true)
			StreakLook.light_screen(t)
			_stage.add_child(t)
			t.global_position = c + Vector3(1.0, 1.45, -3.0)
			t.rotation_degrees.x = -28
			_v["tablet"] = t
			_name("SCORE STREAKS", "Twelve of them.  Earn them.  Call them in.")
		"sweep":
			_v["plane"] = _thing(Streaks.SWEEP, c + Vector3(-80, 17, 4), PI * 0.5 + PI, 0.0, 0.0, Vector3(26, 0, 0))
			_man(c + Vector3(-3, 0, -9), 0.3, BLUE, 1)
		"jam":
			_v["plane"] = _thing(Streaks.JAM, c + Vector3(70, 15, -2), PI * 0.5, 0.0, 0.0, Vector3(-24, 0, 0))
		"smoke":
			for k in 3:
				_man(c + Vector3(-4 + k * 3.5, 0, -12 - (k % 2) * 1.5), 0.0, RED, k % 2)
			_man(c + Vector3(-3.0, 0, 4.0), PI * 0.9, BLUE, 1)
		"drop":
			_v["crate"] = _thing(Streaks.DROP, c + Vector3(0, 16, 0), 0.4, 0.0, 0.0, Vector3(0, -3.4, 0))
			StreakLook.flyover(_game, c + Vector3(0, 12, 0), PI * 0.5, true)
			_v["mate"] = _man(c + Vector3(-5, 0, 6), 0.0, BLUE, 0)
		"drone":
			_v["drone"] = _thing(Streaks.DRONE, c + Vector3(-8, 1.7, 6), 0.0, -0.05, 1.0)
			_v["target"] = _man(c + Vector3(3, 0, -2), 0.0, RED, 1)
			_run(_v["target"], Vector3(-1.3, 0, -0.2))
		"shield":
			_v["mate"] = _man(c, PI * 0.15, BLUE, 0)
			_v["shield"] = _thing(Streaks.SHIELD, c + Vector3(0.62, 2.05, 0.35), PI * 0.15, 0.0, 1.0)
		"sentry":
			_v["sentry"] = _thing(Streaks.SENTRY, c, PI, 0.0, 1.0)
			for k in 3: # (they come out of the courtyard's west side one after another: see _step)
				_v["man%d" % k] = _man(c + Vector3(-12.3, 0, -6.0 + k * 1.3), -PI * 0.5, RED, k % 2)
		"rocket":
			var from := c + Vector3(14, 46, 30)
			var dir := (c - from).normalized()
			_v["rocket"] = _thing(Streaks.ROCKET, from, atan2(-dir.x, -dir.z), asin(dir.y), 0.0, dir * 15.0)
			_v["dir"] = dir
			for k in 4:
				_man(c + Vector3(cos(k * 1.6) * 2.2, 0, sin(k * 1.6) * 2.2), k * 1.3, RED, k % 2)
			_over_kind = "pilot"
		"dogs":
			_v["prey"] = _man(c, -PI * 0.5, RED, 0)
			_v["dog0"] = _thing(Streaks.DOGS, c + Vector3(-5.7, 0, 0.7), -PI * 0.5, 0.0, 1.0)
			_v["dog1"] = _thing(Streaks.DOGS, c + Vector3(-6.1, 0, -0.9), -PI * 0.5, 0.0, 1.0)
		"mortar":
			var spots: Array = []
			for k in 3:
				spots.append(_floor_at(c + Vector3(-7 + k * 7, 0, -2 + (k % 2) * 4)))
				for n in 2:
					_man((spots[k] as Vector3) + Vector3(n * 1.6 - 0.8, 0, n * 1.1), k * 1.1 + n, RED, (k + n) % 2)
			_v["spots"] = spots
		"gunrun":
			var b := c
			var dir := RUN_WAY
			var a := b - dir * Streaks.GUNRUN_LENGTH
			_v["a"] = a
			_v["dir"] = dir
			var line := StreakLook.aim_line(Streaks.GUNRUN_LENGTH)
			_stage.add_child(line)
			line.global_position = (a + b) * 0.5 + Vector3.UP * 0.05
			line.rotation.y = atan2(-dir.x, -dir.z)
			line.visible = false
			_v["line"] = line
			var speed := Streaks.GUNRUN_LENGTH / Streaks.GUNRUN_TIME
			var start := a - dir * (Streaks.GUNRUN_LEAD + speed * 2.5) + Vector3.UP * Streaks.GUNRUN_HIGH
			_v["jet"] = _thing(Streaks.GUNRUN, start, atan2(-dir.x, -dir.z), -0.08, 0.0, dir * speed)
			for k in 5: # (the far part of the line is over the roofs: the men stand in the courtyard)
				_man(b - dir * (4.0 + k * 5.0) + dir.cross(Vector3.UP) * (1.3 if k % 2 == 0 else -1.1), k * 1.7, RED, k % 2)
		"emp":
			_v["emp"] = _thing(Streaks.EMP, c, 0.6, 0.0, 0.0)
			_v["foe"] = _thing(Streaks.DRONE, c + Vector3(-5, 2.2, -6), 0.8, 0.0, 1.0)
			_v["foe2"] = _thing(Streaks.SENTRY, _floor_at(c + Vector3(6, 0, -7)), 2.6, 0.0, 1.0)
		"end":
			StreakLook.blast(_game, c + Vector3(0, 0, -4), Streaks.ROCKET)
			_name("PROP HUNT 1.35.0", "Twelve score streaks.  Out now.")
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_line.modulate.a = 0.0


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
	for m: Array in _men:
		var b: HunterBody = m[0]
		if b.visible:
			var vel: Vector3 = m[1]
			b.global_position += vel * delta
			b.step(delta, vel, false, 0.0, b.rotation.y, false)
	for b: Array in _blasts.duplicate():
		if _t >= float(b[0]):
			_blasts.erase(b)
			StreakLook.blast(_game, b[1], int(b[2]))
			Sfx.play_at(_game, "streak_blast", b[1], 4.0, 30.0)
			_kill_near(b[1], 5.0 if int(b[2]) != Streaks.ROCKET else 8.0)
			_shake = maxf(_shake, 0.4 if int(b[2]) == Streaks.ROCKET else 0.25)
	# the card: in, held, out; bottom left above the bar, with a little slide
	var a := clampf((_t - 0.3) / 0.35, 0.0, 1.0) * clampf((_len - _t) / 0.45, 0.0, 1.0)
	var sz := get_root().get_visible_rect().size
	var bar := _bar(sz)
	for l: Label in [_title, _sub, _line]:
		l.modulate.a = a
	var x := 214.0 - (1.0 - a) * 40.0
	_title.position = Vector2(x, sz.y - bar - 232.0)
	_sub.position = Vector2(x + 4.0, sz.y - bar - 142.0)
	_line.position = Vector2(x + 4.0, sz.y - bar - 96.0)
	if name == "open" or name == "end":
		_title.position = Vector2(sz.x * 0.5 - _title.size.x * 0.5, sz.y * 0.25 - (1.0 - a) * 20.0)
		_sub.position = Vector2(sz.x * 0.5 - _sub.size.x * 0.5, sz.y * 0.25 + 100.0)
	_shake = move_toward(_shake, 0.0, delta * 0.6)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.25
	var hand := Vector3(sin(_t * 0.9) * 0.02, sin(_t * 1.3 + 1.0) * 0.015, 0.0) # a camera operator's hands
	_cam.global_position = _cam_at + jolt + hand
	if _cam_look.distance_to(_cam_at) > 0.01:
		_cam.look_at(_cam_look + jolt * 0.5, Vector3.UP)
	_over.queue_redraw()
	return


func _bar(sz: Vector2) -> float:
	return maxf((sz.y - sz.x / WIDE) * 0.5, 0.0)


## The camera goes smoothly to where it should be (`k` how fast; the first frame of a shot jumps).
func _ease_cam(at: Vector3, look: Vector3, delta: float, k := 4.0) -> void:
	if _t <= delta * 1.5:
		_cam_at = at
		_cam_look = look
		return
	_cam_at = _cam_at.lerp(at, 1.0 - exp(-delta * k))
	_cam_look = _cam_look.lerp(look, 1.0 - exp(-delta * k * 1.4))


## Each shot's camera and what happens when.
func _step(name: String, delta: float) -> void:
	var c := _c
	var t := _t
	if KIND.has(name) and _once("vo", 0.25):
		Sfx.play_voice(_game, Streaks.VOICE[KIND[name]])
	match name:
		"open":
			var tab: Node3D = _v["tablet"]
			var k := smoothstep(0.0, _len, t)
			_cam_look = tab.global_position + Vector3(0, 0.16, -0.12) # (the tablet low in the frame, under the title)
			_cam_at = tab.global_position + Vector3(0.0, 0.55 - k * 0.2, 0.95 - k * 0.45)
			if _once("beep", 0.9) or _once("beep2", 1.15):
				Sfx.play_at(_game, "tablet_beep", tab.global_position, -2.0)
			if _once("ready", 2.2):
				Sfx.play_at(_game, "streak_ready", tab.global_position, 0.0)
		"sweep", "jam":
			var p: Node3D = _v["plane"]
			var base := c + (Vector3(-2, 1.5, 9) if name == "sweep" else Vector3(-4, 1.2, 6))
			_ease_cam(base + Vector3(t * 0.25, 0, 0), p.global_position, delta, 6.0)
			if name == "sweep" and _once("ping", 2.4):
				Sfx.play_at(_game, "sweep_ping", c, 0.0, 40.0)
			if name == "jam":
				_over_kind = "jam" if t > 2.6 else ""
		"smoke":
			# five canisters come down in a line across the courtyard; the wall of smoke hides the enemy behind it
			for k in Streaks.SMOKE_CANS:
				var at := _floor_at(c + Vector3(-8.8 + k * Streaks.SMOKE_GAP, 0, -6.5))
				if _once("can%d" % k, 0.5 + k * 0.16):
					StreakLook.canister(_game, at, Streaks.SMOKE_FALL)
				if _once("pop%d" % k, 0.5 + k * 0.16 + Streaks.SMOKE_FALL):
					Sfx.play_at(_game, "smoke_shell", at, 3.0, 14.0)
					SmokeCloud.pop(_game, at + Vector3.UP * 0.1)
			var k2 := smoothstep(0.0, _len, t)
			_ease_cam(c + Vector3(-5.0 + k2 * 1.2, 1.6, 8.5 - k2 * 2.0), c + Vector3(-1.0, 1.4, -10), delta)
		"drop":
			var v: Node3D = _v["crate"]
			var st: Array = _things[0][2]
			if (st[3] as Vector3).y <= c.y and not _done.has("land"):
				_done["land"] = true
				_things[0][3] = Vector3.ZERO
				st[3] = Vector3(c.x, c.y, c.z)
				st[6] = 1.0
				StreakLook.landed(v)
				Sfx.play_at(_game, "crate_land", c, 2.0)
				Fx.floor_dust(_game, c, 2.2, 1.4)
				_shake = 0.12
			var mate: HunterBody = _v["mate"]
			if _once("walk", 4.4):
				_run(mate, (c + Vector3(-1.2, 0, 1.4) - mate.global_position).normalized() * 2.2)
			if _once("stop", 6.0):
				_run(mate, Vector3.ZERO)
			if _once("open", 6.0):
				Sfx.play_at(_game, "crate_open", c, 0.0)
				StreakLook.opened(_game, c, Streaks.SENTRY)
			var ang := 0.6 + t * 0.06
			_cam_at = c + Vector3(sin(ang) * 9.0, 1.5, cos(ang) * 9.0)
			_cam_look = (v.global_position + Vector3.UP * 0.6).lerp(c + Vector3.UP * 0.8, clampf((t - 3.8) / 1.5, 0.0, 1.0))
		"drone":
			var d: Node3D = _v["drone"]
			var target: HunterBody = _v["target"]
			var st: Array = _things[0][2]
			var goal := target.global_position + Vector3.UP * 1.2
			var to: Vector3 = goal - (st[3] as Vector3)
			if not _done.has("boom"):
				_things[0][3] = to.normalized() * (Streaks.DRONE_SPEED if t > 0.6 else 0.0)
				st[4] = atan2(-to.x, -to.z)
				if fmod(t, 0.5) < delta:
					Sfx.play_at(_game, "drone_beep", d.global_position, -4.0)
				if to.length() < 1.1:
					_done["boom"] = true
					_things[0][3] = Vector3.ZERO
					d.visible = false
					_blasts.append([t, target.global_position + Vector3.UP * 0.6, Streaks.DRONE])
			var side := Vector3(-2.0, 0.5, 2.6) if not _done.has("boom") else Vector3(-4.0, 1.4, 5.0)
			var focus := d.global_position if d.visible else target.global_position
			_ease_cam(focus + side, focus, delta, 3.0)
		"shield":
			# an enemy out of shot empties a magazine at a friend: the drone's shield takes it, flaring where each round hits
			var mate: HunterBody = _v["mate"]
			var v: Node3D = _v["shield"]
			var foe := c + Vector3(-9, 1.4, -11)
			var mid := mate.global_position + Vector3.UP * 1.05
			if t > 1.2 and t < 4.2 and fmod(t, 0.11) < delta:
				var hit := mid + ((foe - mid).normalized() + Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.3), randf_range(-0.25, 0.25))).normalized() * 1.1
				Fx.tracer(_game, foe, hit, Color(1.0, 0.8, 0.45), 0.025, 0.9)
				StreakLook.shield_hit(v, hit)
				Sfx.play_at(_game, "shield_hit", hit, -4.0, 6.0)
				Sfx.play_at(_game, "ak", foe, -10.0, 12.0)
			var ang := 0.9 + t * 0.14
			_ease_cam(mate.global_position + Vector3(sin(ang) * 3.6, 1.6, cos(ang) * 3.6), mid + Vector3.UP * 0.2, delta, 5.0)
		"sentry":
			var s: Node3D = _v["sentry"]
			var st: Array = _things[0][2]
			for k in 3:
				if _once("go%d" % k, 0.3 + k * 0.8):
					_run(_v["man%d" % k], Vector3(4.2, 0, 0.25))
			var aim: HunterBody = null
			for m: Array in _men:
				if (m[0] as HunterBody).visible and (m[0] as HunterBody).global_position.x > c.x - 11.0:
					aim = m[0]
					break
			if aim != null and t > 1.0:
				var to := aim.global_position - c
				st[4] = atan2(-to.x, -to.z)
				if fmod(t, Streaks.SENTRY_EVERY) < delta:
					var dir := (aim.global_position + Vector3.UP * 1.1 - (s.global_position + Vector3.UP * 0.95)).normalized()
					var from := s.global_position + Vector3.UP * 0.95 + dir * 0.4
					Sfx.play_at(_game, "sentry_fire", from, -2.0, 9.0)
					Fx.muzzle_flash(_game, from + dir * 0.55, dir, 0.7, false)
					Fx.tracer(_game, from + dir * 0.6, aim.global_position + Vector3.UP * 1.1, Color(1.0, 0.85, 0.5), 0.03, 0.9)
					var right := dir.cross(Vector3.UP).normalized()
					Fx.emit(_game, from + right * 0.12, Fx.bit_mesh("scrap"), {"amount": 1, "exact": true, "life": 0.9, "dir": (right + Vector3.UP * 0.8).normalized(),
						"spread": 15.0, "vel": Vector2(2.0, 3.2), "grav": Vector3(0, -9.8, 0), "scale": Vector2(1.6, 1.9), "spin": 900.0,
						"ramp": [Color(0.85, 0.65, 0.25), Color(0.75, 0.55, 0.2)]})
					StreakLook.kick(s)
					var hits: int = aim.get_meta("hits", 0) + 1
					aim.set_meta("hits", hits)
					if hits >= 6:
						_kill(aim, s.global_position, 0.5)
			if _once("hit1", 5.4):
				st[6] = 0.45
			if t > 5.4 and t < 6.9 and fmod(t, 0.2) < delta:
				Sfx.play_at(_game, "impact_metal", s.global_position + Vector3.UP, -2.0)
				st[6] = maxf(float(st[6]) - 0.03, 0.05)
			if _once("pop", 7.0):
				s.visible = false
				StreakLook.wreck(_game, s.global_position + Vector3.UP * 0.6, Streaks.SENTRY)
				_blasts.append([t, s.global_position + Vector3.UP * 0.4, Streaks.DRONE])
			var ang := 0.45 + t * 0.05 # over its shoulder: the gun in front, the men running across beyond it
			_ease_cam(c + Vector3(sin(ang) * 3.0, 1.35, cos(ang) * 3.0), c + Vector3(-3, 0.8, -6), delta, 5.0)
		"rocket":
			var r: Node3D = _v["rocket"]
			var dir: Vector3 = _v["dir"]
			var st: Array = _things[0][2]
			if _once("launch", 0.15):
				Sfx.play_at(_game, "rocket_launch", r.global_position, 2.0, 40.0)
			if _once("boost", 2.0):
				_things[0][3] = dir * Streaks.ROCKET_BOOST
				st[6] = 1.0
				Sfx.play_at(_game, "rocket_boost", r.global_position, 4.0, 40.0)
			var pos: Vector3 = st[3]
			if pos.y <= c.y + 0.4 and not _done.has("boom"):
				_done["boom"] = true
				_things[0][3] = Vector3.ZERO
				r.visible = false
				_blasts.append([t, Vector3(pos.x, c.y, pos.z), Streaks.ROCKET])
				_over_kind = ""
			if not _done.has("boom"):
				_cam.fov = lerpf(_cam.fov, 78.0 if t > 2.0 else 62.0, 1.0 - exp(-delta * 5.0))
				_cam_at = pos + dir * 0.4 + Vector3.UP * 0.05 # the rocket's own camera
				_cam_look = pos + dir * 10.0
			else:
				_cam.fov = 58.0
				_cam_at = c + Vector3(-12, 3.0, 11)
				_cam_look = c + Vector3.UP * 1.5
		"dogs":
			var prey: HunterBody = _v["prey"]
			for n in 2:
				var dog: Node3D = _v["dog%d" % n]
				var st: Array = _things[n][2]
				var to: Vector3 = prey.global_position + Vector3(-0.6, 0, 0.6 * (n * 2 - 1)) - (st[3] as Vector3)
				to.y = 0.0
				if _once("flee", 0.5):
					_run(prey, Vector3(3.6, 0, 0.15))
				if prey.visible and t > 0.9:
					var spd := Streaks.DOG_SPEED if to.length() > 1.4 else 2.0
					_things[n][3] = to.normalized() * spd
					st[4] = atan2(-to.x, -to.z)
					st[5] = spd
					if to.length() < 1.5 and _once("bite%d" % n, 0.0):
						st[5] = 99.5
						StreakLook.pounce(dog)
						Sfx.play_at(_game, "dog_attack", prey.global_position, 2.0, 9.0)
						if n == 0:
							_kill(prey, dog.global_position, 0.6)
				else:
					_things[n][3] = Vector3.ZERO
					st[5] = 0.0
				if _once("bark%d" % n, 0.6 + n * 0.35) or _once("bark2%d" % n, 4.4 + n * 0.3):
					Sfx.play_at(_game, "dog_bark", dog.global_position, 0.0, 10.0)
					StreakLook.bark(dog)
			var lead: Node3D = _v["dog0"]
			_ease_cam(lead.global_position + Vector3(1.2, 0.5, -2.8), lead.global_position.lerp(prey.global_position, 0.6) + Vector3.UP * 0.6, delta, 4.0)
		"mortar":
			var spots: Array = _v["spots"]
			for k in 3:
				if _once("mark%d" % k, 0.6 + k * 0.45):
					var ring := StreakLook.aim_ring()
					_stage.add_child(ring)
					ring.global_position = (spots[k] as Vector3) + Vector3.UP * 0.08
					Sfx.play_at(_game, "tablet_beep", spots[k], 0.0)
				for n in 3:
					if _once("shell%d_%d" % [k, n], 2.2 + k * 0.5 + n * 0.55):
						var at: Vector3 = (spots[k] as Vector3) + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
						StreakLook.shell(_game, at, 1.4)
						Sfx.play_at(_game, "mortar_whistle", at + Vector3.UP * 8.0, 0.0, 30.0)
						_blasts.append([t + 1.4, at, Streaks.MORTAR])
			var k2 := smoothstep(0.0, _len, t)
			_ease_cam(c + Vector3(-8 + k2 * 4.0, 6.0 - k2 * 1.8, 13 - k2 * 3.0), c + Vector3(0, 1.0, 0), delta)
		"gunrun":
			var a: Vector3 = _v["a"]
			var dir: Vector3 = _v["dir"]
			var jet: Node3D = _v["jet"]
			var st: Array = _things[0][2]
			var fire_at := 2.5
			st[6] = 1.0 if t > fire_at - 0.1 and t < fire_at + Streaks.GUNRUN_TIME else 0.0
			if _once("cannon", fire_at - 0.25):
				Sfx.play_at(_game, "gunrun_cannon", a + dir * Streaks.GUNRUN_LENGTH * 0.5 + Vector3.UP * 10.0, 8.0, 160.0)
			for k in Streaks.GUNRUN_SHOTS:
				var f := float(k) / float(Streaks.GUNRUN_SHOTS - 1)
				if _once("round%d" % k, fire_at + Streaks.GUNRUN_TIME * f):
					var at := _floor_at(a + dir * Streaks.GUNRUN_LENGTH * f + dir.cross(Vector3.UP) * randf_range(-1.2, 1.2))
					StreakLook.gun_round(_game, at, jet.global_position, k % 3 == 0)
					_kill_near(at, 2.4)
					if k % 4 == 0:
						_shake = maxf(_shake, 0.12)
			if _once("show", 0.4):
				(_v["line"] as Node3D).visible = true
			if _once("unline", fire_at):
				(_v["line"] as Node3D).visible = false
			# low at the far end of the line, looking back up it: the rounds walk towards the camera, the jet roars over
			var end := a + dir * (Streaks.GUNRUN_LENGTH + 3.5) + dir.cross(Vector3.UP) * 2.0
			var look := a + dir * Streaks.GUNRUN_LENGTH * 0.55 + Vector3.UP * 3.0
			if t > 3.6:
				look = look.lerp(jet.global_position, clampf((t - 3.6) / 1.2, 0.0, 0.85))
			_ease_cam(end + Vector3.UP * 2.9, look, delta, 6.0) # (over the barrels in the corner)
		"emp":
			var e: Node3D = _v["emp"]
			var st: Array = _things[0][2]
			var fs: Array = _things[1][2]
			if t < 2.7:
				st[6] = clampf(t / 2.7, 0.0, 1.0) * 0.5
			if _once("charge", 1.15):
				Sfx.play_at(_game, "emp_charge", e.global_position, 2.0, 12.0)
			if _once("blast", 2.7):
				st[6] = 1.0
				StreakLook.emp_blast(_game, e.global_position)
				Sfx.play_at(_game, "emp_blast", e.global_position, 6.0, 40.0)
				_shake = 0.3
				fs[6] = 0.1
				_things[1][3] = Vector3(0, -1.2, 0) # the enemy's drone loses power and drops
				(_things[2][2] as Array)[6] = 0.1
			if t > 2.7 and not _done.has("crash"):
				var d: Node3D = _v["foe"]
				_things[1][3] = (_things[1][3] as Vector3) + Vector3(0, -9.8, 0) * delta
				if (fs[3] as Vector3).y < _floor_at(fs[3]).y + 0.3:
					_done["crash"] = true
					_things[1][3] = Vector3.ZERO
					d.visible = false
					StreakLook.wreck(_game, fs[3], Streaks.DRONE)
					Sfx.play_at(_game, "impact_metal", fs[3], 2.0)
			var k2 := smoothstep(0.0, 2.7, t)
			var at := c + Vector3(2.6 - k2 * 1.2, 1.0 + k2 * 0.4, 3.0 - k2 * 1.2) if t < 2.7 else c + Vector3(-3.0, 3.0, 8.0)
			_ease_cam(at, c + Vector3(0, 0.6 if t < 2.7 else 1.2, -2.0 if t >= 2.7 else 0.0), delta, 3.0 if t < 2.7 else 2.4)
		"end":
			_cam_at = c + Vector3(-4 + t * 0.6, 2.4, 9 - t * 0.5)
			_cam_look = c + Vector3(0, 2.5, -4)


## The bars; the card's strip and icon; the jammer's static; the rocket's green camera; the twelve icons.
func _draw_over() -> void:
	var sz := _over.size
	var bar := _bar(sz)
	var name: String = _jobs[_i] if _i >= 0 and _i < _jobs.size() else ""
	if _over_kind == "jam":
		var k := clampf((_t - 2.6) / 0.3, 0.0, 1.0)
		for i in 160:
			var y := randf() * sz.y
			var h := randf_range(1.0, 7.0)
			_over.draw_rect(Rect2(randf() * sz.x * 0.4, y, randf_range(sz.x * 0.2, sz.x), h), Color(1, 1, 1, randf_range(0.05, 0.35) * k))
		_over.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.35, 0.2, 0.5, 0.22 * k))
		_over.draw_string(UiTheme.marker(), Vector2(sz.x * 0.5 - 220, sz.y * 0.34), "SIGNAL JAMMED", HORIZONTAL_ALIGNMENT_LEFT, -1, 70,
			Color(1, 0.4, 0.9, k * (0.6 + 0.4 * sin(_t * 30.0))))
	elif _over_kind == "pilot":
		_over.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.2, 0.9, 0.35, 0.12))
		var y := 0.0
		while y < sz.y:
			_over.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.1), 1.0)
			y += 4.0
		var m := sz * 0.5
		var g := Color(0.75, 1.0, 0.75, 0.9)
		_over.draw_arc(m, 46, 0, TAU, 40, g, 2.0)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_over.draw_line(m + d * 60.0, m + d * 110.0, g, 2.0)
		var alt := 0.0
		if not _things.is_empty():
			alt = ((_things[0][2] as Array)[3] as Vector3).y - _c.y
		_over.draw_string(UiTheme.marker(), Vector2(sz.x - 330, bar + 90), "ALT %d m" % roundi(alt), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, g)
		if _t > 2.0:
			_over.draw_string(UiTheme.marker(), Vector2(120, bar + 90), "BOOST", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.8, 0.4, 0.6 + 0.4 * sin(_t * 20.0)))
		for cx: float in [-1.0, 1.0]:
			for cy: float in [-1.0, 1.0]:
				var o := m + Vector2(cx * sz.x * 0.36, cy * (sz.y * 0.5 - bar - 60.0))
				_over.draw_line(o, o - Vector2(cx * 60, 0), g, 3.0)
				_over.draw_line(o, o - Vector2(0, cy * 60), g, 3.0)
	# the card: a strip of the streak's colour and its icon left of the name
	var a := _title.modulate.a
	if KIND.has(name) and a > 0.01:
		var k: int = KIND[name]
		var col: Color = Streaks.COLORS[k]
		var top := _title.position.y + 14.0
		var x := _title.position.x - 124.0
		_over.draw_rect(Rect2(x - 22.0, top - 6.0, 6.0, 210.0), Color(col, a))
		_over.draw_rect(Rect2(x, top, 100.0, 100.0), Color(0.05, 0.05, 0.06, 0.55 * a))
		var tex := StreakLook.icon_tex(k, true)
		if tex != null:
			_over.draw_texture_rect(tex, Rect2(x + 10.0, top + 10.0, 80.0, 80.0), false, Color(col.lightened(0.3), a))
	if name == "open" or name == "end": # the twelve under the title
		var w := 74.0
		var x0 := sz.x * 0.5 - Streaks.COUNT * w * 0.5
		var y0 := sz.y * 0.25 + 160.0
		for k in Streaks.COUNT:
			var ak := a * clampf((_t - 0.5 - k * 0.07) / 0.25, 0.0, 1.0)
			var col: Color = Streaks.COLORS[k]
			_over.draw_rect(Rect2(x0 + k * w + 4.0, y0, w - 8.0, w - 8.0), Color(0.05, 0.05, 0.06, 0.6 * ak))
			var tex := StreakLook.icon_tex(k, true)
			if tex != null:
				_over.draw_texture_rect(tex, Rect2(x0 + k * w + 12.0, y0 + 8.0, w - 24.0, w - 24.0), false, Color(col.lightened(0.25), ak))
	# a cut from black at the start of each shot (and to black at the very end), and the bars over everything
	var fade := 1.0 - clampf(_t / 0.18, 0.0, 1.0)
	if name == "end":
		fade = maxf(fade, clampf((_t - (_len - 0.8)) / 0.8, 0.0, 1.0))
	if fade > 0.0:
		_over.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, fade))
	_over.draw_rect(Rect2(0, 0, sz.x, bar), Color.BLACK)
	_over.draw_rect(Rect2(0, sz.y - bar, sz.x, bar), Color.BLACK)
