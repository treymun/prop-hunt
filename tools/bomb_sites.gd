extends SceneTree
## How far each side walks to each Bomb site (1.32.0), on the walking map of tools/nav_bake.gd. The defenders should get
## to both places first, or the attackers plant before anybody can stop them.
##   godot --headless --path . -s tools/bomb_sites.gd -- [--maps=3] [--try=2:Study:-9.2,3.2,-7.2;3:Bakery:17,0,-6]
## Prints one line per map and site; "[PH] bomb sites: OK" when the defenders are ahead on every one.

const AHEAD := 4.0 # m the defenders should be closer, at least


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var places := _places()
	var tries := {}
	for t in str(args.get("try", "")).split(";", false):
		var bits := t.split(":")
		var v := bits[2].split(",")
		(tries.get_or_add(int(bits[0]), []) as Array).append([bits[1], Vector3(float(v[0]), float(v[1]), float(v[2]))])
	var bad := 0
	for s in str(args.get("maps", ",".join(range(places.size()).map(func(i: int) -> String: return str(i))))).split(","):
		var m := int(s)
		var modes: Array = MapBuilder.defs()[m].get("modes", [])
		if not args.has("maps") and not modes.is_empty() and not PH.Mode.BOMB in modes:
			continue # (1.33.0) a map made for other games only (Zombies)
		var nm := NavBook.load_mesh(m)
		if nm == null:
			print("[PH] bomb sites: no walking map for map %d" % m)
			bad += 1
			continue
		var holder := Node3D.new()
		get_root().add_child(holder)
		var r := NavigationRegion3D.new()
		r.navigation_mesh = nm
		holder.add_child(r)
		await physics_frame
		var map := r.get_navigation_map()
		var p: Array = places[m]
		# the server takes some frames to sync the map and then the region's floor: before that every query answers zero
		var n := 0
		while (NavigationServer3D.map_get_iteration_id(map) == 0 or NavigationServer3D.map_get_closest_point(map, p[1]) == Vector3.ZERO) and n < 600:
			await physics_frame
			n += 1
		var att: Vector3 = p[0]
		var dfn: Vector3 = p[1]
		print("[PH] map %d %s: the two starts are %.1f m apart on foot" % [m, MapBuilder.map_name(m), _walk(map, att, dfn)])
		var list: Array = [p[2], p[3]]
		list.append_array(tries.get(m, []))
		for i in list.size():
			var site: Array = list[i]
			var a := _walk(map, att, site[1])
			var d := _walk(map, dfn, site[1])
			var ok := is_finite(a) and is_finite(d) and d + AHEAD <= a # (a place nobody can walk to is no ok, 1.32.0)
			if i < 2 and not ok:
				bad += 1
			print("[PH]   %s %-20s attackers %5.1f m, defenders %5.1f m  %s" % ["AB"[i] if i < 2 else "?", site[0], a, d,
				"ok" if ok else ("CANNOT WALK THERE" if not (is_finite(a) and is_finite(d)) else "DEFENDERS LATE")])
		holder.queue_free()
		await process_frame
	print("[PH] bomb sites: OK" if bad == 0 else "[PH] bomb sites: %d problems" % bad)
	quit(1 if bad > 0 else 0)


func _walk(map: RID, from: Vector3, to: Vector3) -> float:
	var a := NavigationServer3D.map_get_closest_point(map, from)
	var b := NavigationServer3D.map_get_closest_point(map, to)
	var path := NavigationServer3D.map_get_path(map, a, b, true)
	if path.is_empty() or path[-1].distance_to(b) > 1.0:
		return INF
	var len := 0.0
	for i in range(1, path.size()):
		len += path[i - 1].distance_to(path[i])
	return len


## BombFight.PLACES, read from its file (the script itself needs the game's autoloads to load).
func _places() -> Array:
	var text := FileAccess.get_file_as_string("res://scripts/bomb_fight.gd")
	var from := text.find("const PLACES := [")
	var body := text.substr(from, text.find("\n]\n", from) - from)
	var vec := RegEx.create_from_string("Vector3\\(([-\\d.]+), ([-\\d.]+), ([-\\d.]+)\\)")
	var name := RegEx.create_from_string("\"([^\"]+)\"")
	var out: Array = []
	for line in body.split("\n").slice(1):
		var v: Array = vec.search_all(line).map(func(m: RegExMatch) -> Vector3:
			return Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3))))
		var n: Array = name.search_all(line).map(func(m: RegExMatch) -> String: return m.get_string(1))
		if v.size() == 4 and n.size() == 2:
			out.append([v[0], v[1], [n[0], v[2]], [n[1], v[3]]])
	return out
