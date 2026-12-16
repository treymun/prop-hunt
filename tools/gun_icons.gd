extends SceneTree
## Photographs every gun from the side for the shooter modes' HUD (windowed run, not --headless):
##   godot --path . -s tools/gun_icons.gd
## assets/art/gun_<kind>.png = the gun in colour on nothing, gun_<kind>_w.png = its outline filled white (kill list, ammo).
## Kinds as in Arsenal; "g" is the grenade; --only=11,12 for just these. Run it again after changing scripts/weapons.gd, then --import.

const BIG := Vector2i(640, 256)
var _jobs: Array = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, "g"]
var _vp: SubViewport
var _cam: Camera3D
var _it: Node3D
var _wait := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): # --only=11,12: just these (1.31.0)
		if a.begins_with("--only="):
			_jobs = Array(a.substr(7).split(",")).map(func(k: String) -> Variant: return k if k == "g" else int(k))
	_vp = SubViewport.new()
	_vp.size = BIG * 2
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_8X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_vp)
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


func _next() -> void:
	if _it != null:
		_it.queue_free()
		_it = null
	if _jobs.is_empty():
		quit()
		return
	var what: Variant = _jobs[0]
	_it = GrenadeLook.make_model() if what is String else Weapons.make(what, false)
	_vp.add_child(_it)
	var box := AABB()
	var first := true
	for m: MeshInstance3D in _it.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree():
			continue
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var c := box.get_center()
	# the muzzle to the left: seen from the gun's left side (it points to -Z)
	_cam.look_at_from_position(c + Vector3.LEFT * 3.0, c, Vector3.UP)
	_cam.size = maxf(box.size.y, box.size.z * BIG.y / BIG.x) * 1.04
	_wait = 0


func _process(_delta: float) -> bool:
	if _it == null:
		_next()
		return false
	_wait += 1
	if _wait < 8:
		return false
	var img := _vp.get_texture().get_image()
	img.resize(BIG.x, BIG.y, Image.INTERPOLATE_LANCZOS)
	var used := img.get_used_rect()
	img = img.get_region(used)
	var base := "res://assets/art/gun_%s" % str(_jobs[0])
	img.save_png(base + ".png")
	var white := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			white.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
	white.resize(maxi(img.get_width() * 3 / 10, 1), maxi(img.get_height() * 3 / 10, 1), Image.INTERPOLATE_LANCZOS)
	white.save_png(base + "_w.png")
	print("[PH] gun icon %s: %s" % [str(_jobs[0]), img.get_size()])
	_jobs.pop_front()
	_next()
	return false
