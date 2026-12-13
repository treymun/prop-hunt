extends SceneTree
## Fair graphics check (1.28.0): do Low, Medium and High show a player the same things?
## Builds each map by day and by night on every setting and looks at it from the same spots:
##  1. the same objects: whatever stands on one setting stands on the others
##  2. the same light: no room is clearly brighter on one setting
##  3. the same chance to be seen: people and a small prop are put at the same places (near, far, on grass, beside bushes) and the
##     picture is compared with and without them: how much of them shows, and how far they stand out from what is behind them
## Needs a window (a headless run draws nothing), so it opens one outside the screen:
##   godot --path . --resolution 960x540 --position 4000,4000 -s tools/fair_check.gd -- [--maps=0,4] [--times=day,night]
##     [--settings=low,high] [--list] every room, not only the bad ones [--out=DIR] pictures of the bad places [--all] of every place
## Prints "[PH] fair check: OK (...)" or "[PH] fair check: UNFAIR ..." lines; the exit code is 1 then.

const NAMES := ["Low", "Medium", "High"]
const EYE := 1.62
const FAR: Array[float] = [4.0, 9.0, 20.0, 5.5] # m: three people and the small prop, as near to these as the spot allows
const SMALL := "Paint Bucket"
## What may be missing on one setting: thin decoration that nobody can hide behind (3. measures whether it does hide somebody).
const DECORATION := {"Life/Grass": "grass blades", "Life/MultiMeshInstance3D": "leaves round the hedges", "FloorDirt": "dirt along the walls"}
## Rooms where two pictures differ for another reason than the setting.
const MOVES := {"Home cinema": "a film runs on the screen"}
const ROOM_LIGHT := 1.22 # a room may be this many times brighter on one setting
const STAND_OUT := 1.45 # somebody in a room may stand out this many times better...
const NOTHING := 9.0 # ...unless the difference is less than this of 255, which nobody sees
const ALL_LIGHT := 1.12 # the same two for all rooms of a map together, where a setting that is a little off everywhere shows
const ALL_OUT := 1.16
const SHOWS := 1.12 # as many times more of them may show on one setting, over a whole map


var _set: Node # the game's own settings: changed for this run, never saved
var _cam: Camera3D
var _them: Array[Node3D] = []
var _bad := 0
var _out := ""
var _list := false
var _all := false
var _qs: Array = [0, 1, 2]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if DisplayServer.get_name() == "headless":
		print("[PH] fair check: cannot run without a window (leave out --headless)")
		quit(2)
		return
	_out = str(args.get("out", ""))
	_list = args.has("list")
	_all = args.has("all")
	if args.has("settings"):
		_qs = Array(str(args["settings"]).split(",")).map(func(s: String) -> int: return NAMES.find(s.capitalize()))
	var t0 := Time.get_ticks_msec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_set = get_root().get_node_or_null("Settings")
	if _set == null:
		print("[PH] fair check: UNFAIR: no settings to change")
		quit(1)
		return
	_cam = Camera3D.new()
	_cam.fov = 75.0
	get_root().add_child(_cam)
	var maps: Array = str(args.get("maps", "")).split(",", false)
	if maps.is_empty():
		maps = range(MapBuilder.count())
	var times: PackedStringArray = str(args.get("times", "day,night")).split(",")
	var looks := 0
	for m in maps:
		for t in times:
			looks += await _compare(int(m), t == "night")
	print("[PH] fair check: %s (%d maps, %d places, %d s)" % ["OK" if _bad == 0 else "UNFAIR in %d ways" % _bad, maps.size(), looks,
			(Time.get_ticks_msec() - t0) / 1000])
	quit(0 if _bad == 0 else 1)


func _unfair(what: String) -> void:
	_bad += 1
	print("[PH] fair check: UNFAIR %s" % what)


func _compare(m: int, night: bool) -> int:
	var title := "%s, %s" % [MapBuilder.map_name(m), "night" if night else "day"]
	var spots: Array = [] # [room, eye transform, places, under a roof]
	var got: Array = [] # per setting: {light: [per spot], seen: [per spot: [per target: [pixels, how far it stands out]]], things}
	for q: int in _qs:
		_set.set("graphics_quality", q)
		if Materials.quality() != q: # (or three times the same picture would pass as fair)
			_unfair("%s: the graphics setting did not change" % title)
			return 0
		MapBuilder.refresh_graphics()
		var holder := Node3D.new()
		get_root().add_child(holder)
		var map := MapBuilder.build(holder, m, night)
		for i in 4:
			await physics_frame
		if spots.is_empty():
			spots = _spots(m)
		_them.clear()
		for i in FAR.size():
			var v: Node3D = PropLibrary.make_hunter_visual(i, 0) if i < 3 else PropLibrary.make_visual(PropLibrary.id_of(SMALL))
			v.set_process(false)
			holder.add_child(v)
			v.hide()
			_them.append(v)
		for i in 30: # (lamps, reflections and textures settle)
			await process_frame
		var r := {"light": [], "seen": [], "things": _things(map), "shots": []}
		for s: Array in spots:
			await _look(s, r)
		got.append(r)
		holder.free()
		await process_frame
	_judge(title, spots, got)
	return spots.size()


func _look(s: Array, r: Dictionary) -> void:
	_cam.global_transform = s[1]
	_cam.make_current()
	for v in _them:
		v.hide()
	var a := await _shot(4)
	var places: Array = s[2]
	for i in _them.size():
		if places[i] != null:
			_them[i].show()
			_them[i].global_position = places[i]
			_them[i].rotation.y = float(i) * 1.1
	var b := await _shot(2)
	for v in _them:
		_paint(v, true)
	var c := await _shot(2)
	for v in _them:
		_paint(v, false)
	var small := Image.create_from_data(a.get_width(), a.get_height(), false, a.get_format(), a.get_data())
	small.resize(32, 18, Image.INTERPOLATE_LANCZOS)
	var sum := 0.0
	for y in 18:
		for x in 32:
			sum += small.get_pixel(x, y).get_luminance()
	(r["light"] as Array).append(sum / 576.0 * 255.0)
	var seen: Array = []
	for i in _them.size():
		seen.append(_stands_out(a, b, c, places[i], i) if places[i] != null else [0, 0.0])
	(r["seen"] as Array).append(seen)
	(r["shots"] as Array).append(b if _out != "" else null)


func _shot(frames: int) -> Image:
	for i in frames:
		await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


## Painted = one flat colour that is nowhere else, to find the pixels where somebody shows.
func _paint(v: Node3D, on: bool) -> void:
	for n: GeometryInstance3D in v.find_children("*", "GeometryInstance3D", true, false):
		if on:
			n.set_meta("look", n.material_override)
			n.material_override = _pink()
		else:
			n.material_override = n.get_meta("look")


var _pink_mat: StandardMaterial3D
func _pink() -> StandardMaterial3D:
	if _pink_mat == null:
		_pink_mat = StandardMaterial3D.new()
		_pink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pink_mat.albedo_color = Color(1, 0, 1)
		_pink_mat.disable_fog = true
	return _pink_mat


## [pixels that show, how far they are from what is behind them (0..255)]
func _stands_out(a: Image, b: Image, c: Image, at: Vector3, i: int) -> Array:
	var w := a.get_width()
	var h := a.get_height()
	var tall := 1.9 if i < 3 else 0.5
	var wide := 0.75 if i < 3 else 0.35
	var lo := Vector2(INF, INF)
	var hi := -lo
	var scale := Vector2(w, h) / get_root().get_visible_rect().size # (the window's own units are not the picture's)
	for dx: float in [-wide, wide]:
		for dy: float in [0.0, tall]:
			for dz: float in [-wide, wide]:
				var p := _cam.unproject_position(at + Vector3(dx, dy, dz)) * scale
				lo = lo.min(p)
				hi = hi.max(p)
	var da := a.get_data()
	var db := b.get_data()
	var dc := c.get_data()
	var n := 0
	var sum := 0.0
	for y in range(clampi(int(lo.y), 0, h), clampi(int(hi.y) + 1, 0, h)):
		for x in range(clampi(int(lo.x), 0, w), clampi(int(hi.x) + 1, 0, w)):
			var k := (y * w + x) * 3
			if dc[k] - dc[k + 1] < 90 or dc[k + 2] - dc[k + 1] < 90 or (absi(da[k] - dc[k]) < 12 and absi(da[k + 1] - dc[k + 1]) < 12):
				continue
			n += 1
			var r := float(db[k] - da[k])
			var g := float(db[k + 1] - da[k + 1])
			var u := float(db[k + 2] - da[k + 2])
			sum += sqrt((r * r + g * g + u * u) / 3.0)
	return [n, sum / n if n > 0 else 0.0]


## What stands on the map: kinds of things and how many of each.
func _things(map: Node) -> Dictionary:
	var out := {"solid": map.find_children("*", "CollisionObject3D", true, false).size()}
	for n in map.find_children("*", "VisualInstance3D", true, false):
		var key := ""
		var p := n
		while p != map and p != null:
			var nm := str(p.name)
			nm = p.get_class() if nm.begins_with("@") else nm.rstrip("0123456789_-")
			key = nm + ("/" + key if key != "" else "")
			p = p.get_parent()
		if n is Light3D or n is ReflectionProbe:
			continue
		out[key] = int(out.get(key, 0)) + 1
	return out


func _judge(title: String, spots: Array, got: Array) -> void:
	# 1. the same things
	var keys := {}
	for r: Dictionary in got:
		for k in r["things"]:
			keys[k] = true
	for k: String in keys:
		var n: Array = got.map(func(r: Dictionary) -> int: return int((r["things"] as Dictionary).get(k, 0)))
		if n.min() == n.max():
			continue
		if DECORATION.has(k):
			if _list:
				print("[PH] fair check:   %s: %s: %s" % [title, DECORATION[k], _row(n, "%d")])
		else:
			_unfair("%s: not the same things on every setting: %s %s" % [title, k, _row(n, "%d")])
	# 2. and 3. room by room
	var shows: Array = []
	var sums := {true: [], false: []} # under a roof or not -> per setting [light, rooms, stands out, rooms with somebody]
	for r: Dictionary in got:
		shows.append(0)
		for k: bool in sums:
			(sums[k] as Array).append([0.0, 0, 0.0, 0])
	for i in spots.size():
		var light: Array = got.map(func(r: Dictionary) -> float: return r["light"][i])
		var outs: Array = []
		for r: Dictionary in got:
			outs.append(0.0)
		var n := 0
		var which := ""
		for k in _them.size():
			var px: Array = got.map(func(r: Dictionary) -> int: return int(r["seen"][i][k][0]))
			if px.max() < 12:
				continue
			n += 1
			for q in got.size():
				shows[q] += px[q]
				outs[q] += got[q]["seen"][i][k][1]
			which += "  %s %s/%s" % [["near", "middle", "far", "thing"][k], _row(px, "%d"), _row(got.map(func(r: Dictionary) -> float: return r["seen"][i][k][1]), "%.0f")]
			if px.max() > 150 and px.max() > 2 * maxi(px.min(), 1):
				print("[PH] fair check:   %s: %s: the %s one shows %s pixels" % [title, spots[i][0], ["near", "middle", "far", "thing"][k], _row(px, "%d")])
		for q in got.size():
			var sum: Array = sums[spots[i][3]][q]
			sum[0] += light[q]
			sum[1] += 1
			if n > 0:
				outs[q] /= n
				sum[2] += outs[q]
				sum[3] += 1
		var bad := false
		if MOVES.has(spots[i][0]) and not _all:
			continue
		if light.max() > light.min() * ROOM_LIGHT and light.max() - light.min() > NOTHING:
			_unfair("%s: %s is brighter on one setting: %s" % [title, spots[i][0], _row(light, "%.0f")])
			bad = true
		if n > 0 and outs.max() > outs.min() * STAND_OUT and outs.max() - outs.min() > NOTHING:
			_unfair("%s: in %s people stand out more on one setting: %s" % [title, spots[i][0], _row(outs, "%.0f")])
			bad = true
		if _list:
			print("[PH] fair check:   %s: light %s, stand out %s |%s" % [spots[i][0], _row(light, "%.0f"), _row(outs, "%.0f"), which])
		if (bad or _all) and _out != "":
			DirAccess.make_dir_recursive_absolute(_out)
			for q in got.size():
				(got[q]["shots"][i] as Image).save_jpg("%s/%s_%s_%s.jpg" % [_out, title.to_lower().replace(", ", "_").replace(" ", "-"), str(spots[i][0]).to_lower().replace(" ", "-"), NAMES[_qs[q]].to_lower()], 0.9)
	if shows.max() > shows.min() * SHOWS:
		_unfair("%s: more of a person shows on one setting: %s pixels" % [title, _row(shows, "%d")])
	for k: bool in sums:
		if sums[k][0][1] == 0:
			continue
		var light: Array = sums[k].map(func(s: Array) -> float: return s[0] / maxi(s[1], 1))
		var outs: Array = sums[k].map(func(s: Array) -> float: return s[2] / maxi(s[3], 1))
		print("[PH] fair check: %s, %s: light %s, people stand out %s (%d places)" % [title, "inside" if k else "outside",
				_row(light, "%.0f"), _row(outs, "%.1f"), sums[k][0][1]])
		if sums[k][0][1] >= 4: # (an average of two places says nothing)
			if light.max() > light.min() * ALL_LIGHT:
				_unfair("%s: the whole map is brighter on one setting: %s" % [title, _row(light, "%.0f")])
			if outs.max() > outs.min() * ALL_OUT:
				_unfair("%s: people stand out more on one setting all over the map: %s" % [title, _row(outs, "%.1f")])


func _row(v: Array, f: String) -> String:
	return " / ".join(v.map(func(x: Variant) -> String: return f % x))


# ---------------------------------------------------------------- where to look from

## One spot a room (two in big ones), each with a place for three people and the small prop in view.
func _spots(m: int) -> Array:
	var space := get_root().get_world_3d().direct_space_state
	var rects := {}
	for r: Array in MapBuilder.defs()[m].get("room_names", []):
		if not rects.has(str(r[1])):
			rects[str(r[1])] = []
		(rects[str(r[1])] as Array).append(r)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + m
	var out: Array = []
	for name_: String in rects:
		var floor_: Array[Vector3] = [] # where somebody can stand
		var area := 0.0
		for r: Array in rects[name_]:
			var rect: Rect2 = r[0]
			area += rect.get_area()
			for i in 320:
				var x := rng.randf_range(rect.position.x + 0.5, rect.end.x - 0.5)
				var z := rng.randf_range(rect.position.y + 0.5, rect.end.y - 0.5)
				var low := maxf(float(r[2]), -0.5)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, low + 1.2, z), Vector3(x, low - 1.0, z), PH.LAYER_WORLD))
				if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.9 and _free(space, hit["position"]):
					floor_.append(hit["position"])
		for n in 1 if area < 150.0 else (2 if area < 700.0 else 4):
			var best: Array = []
			var best_worth := 0.0
			for i in mini(40, floor_.size()):
				var at := floor_[rng.randi() % floor_.size()] + Vector3.UP * EYE
				var yaw := rng.randf() * TAU
				var xf := Transform3D(Basis.from_euler(Vector3(-0.1, yaw, 0)), at)
				var places: Array = _places(space, xf, floor_)
				var worth := 0.0
				for p in places:
					worth += 1.0 if p != null else 0.0
				if worth > best_worth:
					best_worth = worth
					best = [name_, xf, places, not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 12.0, PH.LAYER_WORLD)).is_empty()]
			if not best.is_empty():
				out.append(best)
	return out


func _free(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.7
	q.shape = body
	q.transform.origin = at + Vector3.UP * 0.95
	q.collision_mask = PH.LAYER_WORLD
	return space.intersect_shape(q, 1).is_empty()


func _places(space: PhysicsDirectSpaceState3D, eye: Transform3D, floor_: Array[Vector3]) -> Array:
	var out: Array = []
	var taken: Array[float] = []
	var ahead := -eye.basis.z
	for i in FAR.size():
		var best: Variant = null
		var best_off := 0.45 # (a place may be this much nearer or farther than it should)
		for p in floor_:
			var to := p - eye.origin
			var flat := Vector2(to.x, to.z)
			var off := absf(flat.length() / FAR[i] - 1.0)
			var ang := Vector2(ahead.x, ahead.z).angle_to(flat)
			if off >= best_off or absf(ang) > 0.62 or absf(to.y + EYE) > 2.5 or taken.any(func(t: float) -> bool: return absf(t - ang) < 0.16):
				continue
			var clear := true
			for h: float in [1.2, 0.5] if i < 3 else [0.15]:
				clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, p + Vector3.UP * h, PH.LAYER_WORLD)).is_empty()
			if clear:
				best = p
				best_off = off
		if best != null:
			taken.append(Vector2(ahead.x, ahead.z).angle_to(Vector2(best.x - eye.origin.x, best.z - eye.origin.z)))
		out.append(best)
	return out
