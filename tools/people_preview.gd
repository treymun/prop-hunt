extends SceneTree
## Pictures of the three people standing somewhere in a real map (1.29.0): clothes, folds, the way light lies on them.
##   godot --path . --resolution 1000x1000 --position 4000,4000 -s tools/people_preview.gd -- --out=C:/dir --shots=LIST
##     [--map=0] [--night] [--quality=2] [--gun=0] (-1 empty hands) [--crouch] [--hands] the first-person gun and arms in front
##     [--measure] how bright the people are on average and how far they stand out, of the pixels they cover [--shader=FILE] try another shader
## LIST = name:who:side:height:metres:room[:shirt], comma separated. who tie|tee|last|all, side = degrees round them (0 = face),
## height = what the camera looks at (0 feet .. 1.8), room = how its name on the map begins, _ for a space (the spot is the same
## every time; add 2, 3 ... for other spots), shirt = lobby slot 0-9, or i (infected)

const WHO := ["tie", "tee", "last"]

var _opt := {}
var _shots: Array = []
var _people: Array[HunterBody] = []
var _cam: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	for s in str(_opt["shots"]).split(","):
		_shots.append(s.split(":"))
	_run.call_deferred()


func _run() -> void:
	get_root().get_node("Settings").set("graphics_quality", int(_opt.get("quality", 2)))
	MapBuilder.refresh_graphics()
	var m := int(_opt.get("map", 0))
	var holder := Node3D.new()
	get_root().add_child(holder)
	MapBuilder.build(holder, m, _opt.has("night"))
	_cam = Camera3D.new()
	_cam.fov = 75.0 if _opt.has("hands") else 40.0
	holder.add_child(_cam)
	_cam.make_current()
	if _opt.has("hands"):
		_first_person()
	for i in 6:
		await physics_frame
	for s: PackedStringArray in _shots:
		_pose(holder, s, m)
		for i in 40: # (lamps, reflections and textures settle)
			await process_frame
		await RenderingServer.frame_post_draw
		var a := get_root().get_texture().get_image()
		a.save_png("%s/%s.png" % [_opt["out"], s[0]])
		if _opt.has("measure"):
			var flat := StandardMaterial3D.new() # (a colour that is nowhere else finds the pixels they cover)
			flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flat.albedo_color = Color(1, 0, 1)
			flat.disable_fog = true
			for b in _people:
				b.mesh.material_override = flat
			for i in 3:
				await RenderingServer.frame_post_draw
			var where := get_root().get_texture().get_image()
			for b in _people:
				b.hide()
			for i in 4:
				await RenderingServer.frame_post_draw
			_tell(s[0], a, where, get_root().get_texture().get_image())
	print("[PH] people preview: %d pictures" % _shots.size())
	quit()


func _first_person() -> void:
	var g: Node3D = (load("res://scripts/view_gun.gd") as GDScript).new()
	_cam.add_child(g)
	g.cam = _cam
	g.kind = maxi(int(_opt.get("gun", 0)), 0)
	g.wear("tie")
	g.shown = true
	g.on_floor = true
	g._t = 3.0
	g.fresh()
	for i in 120:
		g.frame(1.0 / 120.0)


func _pose(holder: Node3D, s: PackedStringArray, m: int) -> void:
	for b in _people:
		b.get_parent().free()
	_people.clear()
	var dye := s[6] if s.size() > 6 else ""
	var gun := int(_opt.get("gun", 0))
	var who := [0, 1, 2] if s[1] == "all" else [WHO.find(s[1])]
	var far := float(s[4])
	var xf := _spot(m, s[5], far) # looking at the camera
	for k in who.size():
		var b := PropLibrary.make_laststand_visual() if who[k] == 2 else PropLibrary.make_hunter_visual(who[k], gun)
		if who[k] == 2 and gun < 0:
			b.set_gun(-1)
		var stand := Node3D.new() # (as in the game: the body itself moves up onto a coloured floor)
		holder.add_child(stand)
		stand.global_transform = xf * Transform3D(Basis(), Vector3((float(k) - (who.size() - 1) * 0.5) * -0.9, 0, 0))
		stand.rotate_y(deg_to_rad(float(s[2])))
		stand.add_child(b)
		b.set_process(false)
		b.floor_over = MapBuilder.floor_over(stand.global_position)
		if dye == "i":
			b.tint(PropLibrary.INFECTED_SHIRT)
		elif dye != "":
			b.tint(PropLibrary.SHIRTS[int(dye)])
		if _opt.has("shader"):
			(b.mesh.get_surface_override_material(0) as ShaderMaterial).shader = Fx.shader("trial", FileAccess.get_file_as_string(_opt["shader"]))
		for i in 60:
			b.step(1.0 / 60.0, Vector3.ZERO, false, 0.0, 0.0, _opt.has("crouch"))
		_people.append(b)
	var look := xf * Vector3(0, float(s[3]), 0)
	_cam.global_position = xf * Vector3(0, 1.62 if far > 3.0 or _opt.has("hands") else float(s[3]) + 0.06, -far)
	_cam.look_at(look)


## Where somebody can stand in that room with nothing between them and the camera; -Z is towards the camera.
func _spot(m: int, room: String, far: float) -> Transform3D:
	var skip := 1
	if room.right(1).is_valid_int():
		skip = int(room.right(1))
		room = room.left(-1)
	var space := get_root().get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = CapsuleShape3D.new()
	(body.shape as CapsuleShape3D).radius = 0.35
	(body.shape as CapsuleShape3D).height = 1.6
	body.collision_mask = PH.LAYER_WORLD
	for r: Array in MapBuilder.defs()[m]["room_names"]:
		if not str(r[1]).to_lower().begins_with(room.to_lower().replace("_", " ")):
			continue
		var rect: Rect2 = r[0]
		for i in 4000:
			var at := Vector3(rng.randf_range(rect.position.x, rect.end.x), maxf(float(r[2]), -0.5) + 1.2, rng.randf_range(rect.position.y, rect.end.y))
			var yaw := rng.randf() * TAU
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 2.2, PH.LAYER_WORLD))
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.9:
				continue
			var xf := Transform3D(Basis(Vector3.UP, yaw), hit["position"])
			var ok := true
			for p: Vector3 in [Vector3(0, 0.95, 0), Vector3(0.9, 0.95, 0), Vector3(-0.9, 0.95, 0), Vector3(0, 0.95, -far * 0.5), Vector3(0, 0.95, -far)]:
				body.transform = xf * Transform3D(Basis(), p)
				ok = ok and space.intersect_shape(body, 1).is_empty()
			if ok and space.intersect_ray(PhysicsRayQueryParameters3D.create(xf * Vector3(0, 1.3, 0), xf * Vector3(0, 1.6, -far), PH.LAYER_WORLD)).is_empty():
				skip -= 1
				if skip == 0:
					return xf
	print("[PH] people preview: no place in %s; rooms: %s" % [room, ", ".join((MapBuilder.defs()[m]["room_names"] as Array).map(func(r: Array) -> String: return str(r[1])))])
	return Transform3D()


## How bright they are, and how far they stand out from what is behind them (both 0..1).
func _tell(title: String, a: Image, where: Image, empty: Image) -> void:
	var sum := 0.0
	var out := 0.0
	var count := 0
	for y in a.get_height():
		for x in a.get_width():
			var w := where.get_pixel(x, y)
			if w.r - w.g < 0.35 or w.b - w.g < 0.35:
				continue
			var p := a.get_pixel(x, y)
			var q := empty.get_pixel(x, y)
			sum += p.get_luminance()
			out += sqrt(((p.r - q.r) ** 2 + (p.g - q.g) ** 2 + (p.b - q.b) ** 2) / 3.0)
			count += 1
	print("[PH] %s: brightness %.4f, stands out %.4f, %d pixels" % [title, sum / maxi(count, 1), out / maxi(count, 1), count])
