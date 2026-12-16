extends Node
## Photographs the score streaks' models for the HUD and the Locker (1.34.0; windowed run, not --headless):
##   godot --path . -s tools/run_tool.gd -- --tool=res://tools/streak_icons.gd [--only=7,8]
## assets/art/streak_<n>.png = in colour on nothing (the Locker), streak_<n>_w.png = filled white (the HUD's cards).
## n as in Streaks. The Jammer is the tablet with a jagged line through it, the Mortar Strike a drawn target. Then --import.

const BIG := Vector2i(512, 512)
var _jobs: Array = range(Streaks.COUNT)
var _vp: SubViewport
var _cam: Camera3D
var _it: Node3D
var _wait := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_jobs = Array(a.substr(7).split(",")).map(func(k: String) -> int: return int(k))
	_vp = SubViewport.new()
	_vp.size = BIG * 2
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_8X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().root.add_child.call_deferred(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.87, 0.92)
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_vp.add_child(env)
	for l: Array in [[Vector3(-35, 115, 0), 2.2], [Vector3(-10, 60, 0), 0.9], [Vector3(30, 100, 0), 0.6]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)


## The model of streak `s` and where it is seen from (a direction from its middle).
func _make(s: int) -> Array:
	var n := Node3D.new()
	match s:
		Streaks.SWEEP:
			n.add_child(StreakLook.model("plane", 7.5, 90.0, true))
			return [n, Vector3(0.0, 1.0, 0.02)]
		Streaks.JAM:
			var t := StreakLook.model("tablet", 0.27, 180.0, true)
			n.add_child(t)
			return [n, Vector3(0.0, 0.05, 1.0)]
		Streaks.DROP:
			n.add_child(StreakLook.model("crate", 1.35, 0.0))
			var c := StreakLook.model("chute", 2.6, 0.0)
			c.position.y = 0.95
			n.add_child(c)
			return [n, Vector3(-0.8, 0.25, -1.0)]
		Streaks.DRONE:
			n.add_child(StreakLook.model("drone", 0.85, 0.0, true))
			return [n, Vector3(-0.9, 0.7, -1.0)]
		Streaks.SENTRY:
			n.add_child(StreakLook.model("sentry", 1.5, 90.0))
			return [n, Vector3(-1.0, 0.25, -0.35)]
		Streaks.ROCKET:
			var r := StreakLook.model("rocket", 2.4, 0.0, true)
			r.rotation_degrees.x = -40.0
			n.add_child(r)
			return [n, Vector3(-1.0, 0.0, 0.0)]
		Streaks.SMOKE:
			var c := StreakLook.model("smokecan", 0.46, 0.0)
			c.rotation_degrees.z = -12.0
			n.add_child(c)
			return [n, Vector3(-1.0, 0.35, -0.6)]
		Streaks.SHIELD:
			n.add_child(StreakLook.model("shield", 0.72, 0.0, true))
			return [n, Vector3(-1.0, 0.45, -0.8)]
		Streaks.GUNRUN:
			var j := StreakLook.model("gunship", 13.0, StreakLook.YAW_GUNSHIP, true)
			j.rotation_degrees = Vector3(-18.0, 0.0, 22.0)
			n.add_child(j)
			return [n, Vector3(-0.5, 1.0, -0.3)]
		Streaks.EMP:
			n.add_child(StreakLook.model("emp", 0.95, StreakLook.YAW_EMP))
			return [n, Vector3(-1.0, 0.55, -0.9)]
		Streaks.DOGS:
			n.add_child(StreakLook.model("robodog", 1.05, StreakLook.YAW_DOG))
			return [n, Vector3(-1.0, 0.2, -0.55)]
	return [n, Vector3.LEFT]


func _next() -> void:
	if _it != null:
		_it.queue_free()
		_it = null
	if _jobs.is_empty():
		get_tree().quit()
		return
	if int(_jobs[0]) == Streaks.MORTAR:
		_drawn_target()
		_jobs.pop_front()
		_next()
		return
	var m: Array = _make(_jobs[0])
	_it = m[0]
	_vp.add_child(_it)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in _it.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var c := box.get_center()
	var from: Vector3 = (m[1] as Vector3).normalized()
	_cam.look_at_from_position(c + from * box.size.length() * 2.0, c, Vector3.UP if absf(from.y) < 0.95 else Vector3.FORWARD)
	_cam.size = box.size.length() * 0.9
	_wait = 0


func _process(_delta: float) -> void:
	if _it == null:
		_next()
		return
	_wait += 1
	if _wait < 10:
		return
	var img := _vp.get_texture().get_image()
	img.resize(BIG.x, BIG.y, Image.INTERPOLATE_LANCZOS)
	if int(_jobs[0]) == Streaks.JAM:
		_zigzag(img)
	img = img.get_region(img.get_used_rect())
	_save(int(_jobs[0]), img)
	_jobs.pop_front()
	_next()
	return


func _save(s: int, img: Image) -> void:
	var base := "res://assets/art/streak_%d" % s
	img.save_png(base + ".png")
	var white := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			white.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
	var k := 160.0 / maxf(img.get_width(), img.get_height())
	white.resize(maxi(roundi(img.get_width() * k), 1), maxi(roundi(img.get_height() * k), 1), Image.INTERPOLATE_LANCZOS)
	white.save_png(base + "_w.png")
	print("[PH] streak icon %d: %s" % [s, img.get_size()])


## The Jammer: a jagged cut across the tablet (see-through, so it shows in white too).
func _zigzag(img: Image) -> void:
	var used := img.get_used_rect()
	var pts: Array[Vector2] = []
	for i in 7:
		var x := used.position.x + used.size.x * (0.08 + 0.84 * i / 6.0)
		var y := used.position.y + used.size.y * (0.5 + (0.22 if i % 2 == 0 else -0.22))
		pts.append(Vector2(x, y))
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		for t in 200:
			var p := a.lerp(b, t / 199.0)
			for dy in range(-7, 8):
				for dx in range(-7, 8):
					if dx * dx + dy * dy <= 49:
						var q := Vector2i(roundi(p.x) + dx, roundi(p.y) + dy)
						if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
							img.set_pixelv(q, Color(0, 0, 0, 0))


## The Mortar Strike: a target with three marks on it.
func _drawn_target() -> void:
	var img := Image.create(BIG.x, BIG.y, false, Image.FORMAT_RGBA8)
	var c := Vector2(BIG) * 0.5
	var red := Color(0.78, 0.16, 0.1)
	for y in BIG.y:
		for x in BIG.x:
			var p := Vector2(x, y) - c
			var r := p.length()
			var on := (absf(r - 200.0) < 16.0) or (absf(r - 110.0) < 12.0) or (r < 22.0)
			on = on or ((absf(p.x) < 9.0 or absf(p.y) < 9.0) and r > 130.0 and r < 245.0)
			if on:
				img.set_pixel(x, y, red)
	for k in 3:
		var at := c + Vector2.from_angle(TAU * k / 3.0 - PI * 0.5) * 70.0
		for y in range(-30, 31):
			for x in range(-30, 31):
				if x * x + y * y <= 900:
					img.set_pixel(int(at.x) + x, int(at.y) + y, Color(0.2, 0.2, 0.2))
	_save(Streaks.MORTAR, img.get_region(img.get_used_rect()))
