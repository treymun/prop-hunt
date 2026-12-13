class_name MapTour
extends Node
## Photographs every room of the map that is loaded (1.25.0), for looking at a whole map in a minute:
##   godot --path . --resolution 1280x720 -- --host --name=Tour --map=N --hide-hud --tour=C:/out/folder [--tour-rooms=Garage,Attic]
##     [--tour-at=x,y,z,yaw_deg,pitch_deg;...]  (those places only) [--tour-shots=2] (pictures a room)
##     [--tour-speed] (with --vsync=0: measures frames per second at each spot instead of taking pictures; add --no-flavor
##     to compare against the map without MapFlavor)
## Each room is taken from the spots at eye height that see most of it. Files: m<map>_<room>_<n>.jpg. Quits when done.

const EYE := 1.62

var game: Node
var _cam: Camera3D
var _todo: Array = [] # [file name, Transform3D]
var _wait := 0
var _t0 := 0 # (--tour-speed) when the 30 frames being timed began
var _speeds: Array = [] # [milliseconds a frame, milliseconds on the graphics card, draw calls, place]


static func start(g: Node) -> void:
	var t := MapTour.new()
	t.game = g
	g.add_child(t)


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 75.0
	add_child(_cam)
	_cam.set_meta("debug", true)
	_plan.call_deferred()


func _plan() -> void:
	for i in 90: # (the map, its light and its textures settle)
		await get_tree().physics_frame
	var id: int = game.map_id
	if Net.args.has("tour-at"):
		var n := 0
		for s in str(Net.args["tour-at"]).split(";"):
			var v := s.split(",")
			var yaw := deg_to_rad(float(v[3]) if v.size() > 3 else 0.0)
			var pitch := deg_to_rad(float(v[4]) if v.size() > 4 else 0.0)
			_todo.append(["m%d_at_%d" % [id, n], Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), Vector3(float(v[0]), float(v[1]), float(v[2])))])
			n += 1
	else:
		var rects := {}
		for r in MapBuilder.defs()[id].get("room_names", []):
			if not rects.has(str(r[1])):
				rects[str(r[1])] = []
			(rects[str(r[1])] as Array).append(r)
		var only := str(Net.args.get("tour-rooms", "")).replace("_", " ").split(",", false)
		for name_ in rects:
			if only.is_empty() or name_ in only:
				_room(id, name_, rects[name_])
	print("[PH] tour: %d pictures" % _todo.size())


## The spots that see most of the room, each next one counting only what the ones before it missed.
func _room(id: int, name_: String, rects: Array) -> void:
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var floor_y := INF
	var goals: Array[Vector3] = []
	var spots: Array[Vector3] = []
	for r in rects:
		var rect: Rect2 = r[0]
		var low := maxf(float(r[2]), -0.5)
		var step := clampf(sqrt(rect.get_area()) / 9.0, 0.5, 2.5)
		var x := rect.position.x + step * 0.5
		while x < rect.end.x:
			var z := rect.position.y + step * 0.5
			while z < rect.end.y:
				var down := PhysicsRayQueryParameters3D.create(Vector3(x, low + 2.3, z), Vector3(x, low - 1.0, z), PH.LAYER_WORLD)
				var hit := space.intersect_ray(down)
				if not hit.is_empty():
					var y: float = (hit["position"] as Vector3).y
					goals.append(Vector3(x, y + 0.3, z))
					goals.append(Vector3(x, y + 1.5, z))
					floor_y = minf(floor_y, y)
				z += step
			x += step
		for k in 24: # round the edge of the room, half a metre in
			var u := float(k) / 24.0 * 4.0
			var t := fposmod(u, 1.0)
			var in_ := rect.grow(-0.55)
			var p := [Vector2(lerpf(in_.position.x, in_.end.x, t), in_.position.y), Vector2(in_.end.x, lerpf(in_.position.y, in_.end.y, t)),
				Vector2(lerpf(in_.end.x, in_.position.x, t), in_.end.y), Vector2(in_.position.x, lerpf(in_.end.y, in_.position.y, t))][int(u)] as Vector2
			spots.append(Vector3(p.x, 0, p.y))
	if goals.is_empty():
		return
	var ball := SphereShape3D.new()
	ball.radius = 0.25
	var taken := {}
	var shots := int(Net.args.get("tour-shots", 2))
	for n in shots:
		var best := Transform3D()
		var best_seen: Array[int] = []
		var best_worth := 0.0
		for s in spots:
			var eye := Vector3(s.x, floor_y + EYE, s.z)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = eye
			q.collision_mask = PH.LAYER_WORLD
			if not space.intersect_shape(q, 1).is_empty():
				continue
			var seen: Array[int] = []
			var mid := Vector3.ZERO
			for i in goals.size():
				if eye.distance_to(goals[i]) > 1.2 and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, goals[i], PH.LAYER_WORLD)).is_empty():
					seen.append(i)
					mid += (goals[i] - eye).normalized()
			if seen.is_empty():
				continue
			mid = mid.normalized()
			var yaw := atan2(-mid.x, -mid.z)
			var xf := Transform3D(Basis.from_euler(Vector3(-0.13, yaw, 0)), eye)
			var worth := 0.0
			var in_view: Array[int] = []
			for i in seen:
				if absf(angle_difference(yaw, atan2(-(goals[i].x - eye.x), -(goals[i].z - eye.z)))) < deg_to_rad(50.0):
					in_view.append(i)
					worth += 0.25 if taken.has(i) else 1.0
			if worth > best_worth:
				best_worth = worth
				best = xf
				best_seen = in_view
		if best_worth <= 0.0:
			return
		for i in best_seen:
			taken[i] = true
		_todo.append(["m%d_%s_%d" % [id, name_.to_lower().replace(" ", "-").replace("&", "and").replace("'", ""), n + 1], best])


func _process(_delta: float) -> void:
	if _todo.is_empty():
		return
	if _wait == 0:
		_cam.global_transform = _todo[0][1]
		_cam.make_current()
	_wait += 1
	if Net.args.has("tour-speed"):
		_measure()
		return
	if _wait < 14: # (moving scenery, shadows and the picture itself catch up)
		return
	_wait = 0
	var dir := str(Net.args["tour"])
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, _todo[0][0]], 0.9)
	var p: Transform3D = _todo[0][1]
	var e := p.basis.get_euler()
	print("[PH] tour: %s at %.1f,%.1f,%.1f,%.0f,%.0f" % [_todo[0][0], p.origin.x, p.origin.y, p.origin.z, rad_to_deg(e.y), rad_to_deg(e.x)])
	_todo.pop_front()
	if _todo.is_empty():
		print("[PH] tour: done")
		get_tree().create_timer(0.5).timeout.connect(func() -> void: get_tree().quit())


func _measure() -> void:
	var view := get_viewport().get_viewport_rid()
	if _wait == 1:
		RenderingServer.viewport_set_measure_render_time(view, true)
	if _wait == 20:
		_t0 = Time.get_ticks_usec()
	if _wait < 50:
		return
	_wait = 0
	_speeds.append([(Time.get_ticks_usec() - _t0) / 30000.0, RenderingServer.viewport_get_measured_render_time_gpu(view),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), _todo[0][0]])
	_todo.pop_front()
	if not _todo.is_empty():
		return
	var sum := 0.0
	var draws := 0.0
	for s in _speeds:
		sum += s[0]
		draws += s[2]
	_speeds.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("[PH] speed: map %d: %.0f fps on average, %.0f draws, slowest %s" % [game.map_id, 1000.0 * _speeds.size() / sum, draws / _speeds.size(),
			", ".join(_speeds.slice(0, 4).map(func(s: Array) -> String: return "%s %.0f fps (gpu %.1f ms, %d draws)" % [s[3], 1000.0 / s[0], s[1], s[2]]))])
	get_tree().quit()
