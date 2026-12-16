extends SceneTree
## Spawn pairs (1.18.0): every map has a few prop/hunter spawn pairs and a round picks one.
## Default mode checks each pair on the real built map (decoys included):
##  - MapBuilder.spawn_spots finds 16 free prop spots and 9 hunter spots around the centres (floor at
##    that level, room to stand, no wall in between);
##  - both centres can be walked to from the map's main hunter spawn (same walk graph as hunt_audit);
##  - props and hunters start at least PH.SPAWN_MIN_APART m apart (or the map's "spawn_min_apart").
## Prints "[PH] spawn check: OK (N pairs on M maps)" or "[PH] spawn check: FAIL ..." lines.
## --find lists good candidate centres per map (to choose new pairs): --find [--maps=0,5]
##   godot --headless --path . -s tools/spawn_check.gd -- [--find] [--maps=0,1]

const CELL := 0.5
const JUMP := PH.JUMP_HEIGHT - 0.15
const HUMAN_R := 0.4
const HUMAN_H := 1.8

var space: PhysicsDirectSpaceState3D
var human := CapsuleShape3D.new()
var _fails := 0
var _pairs := 0


func _initialize() -> void:
	human.radius = HUMAN_R
	human.height = HUMAN_H
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var maps: Array = []
	for s in str(args.get("maps", ",".join(range(MapBuilder.count()).map(func(i: int) -> String: return str(i))))).split(","):
		maps.append(int(s))
	for m: int in maps:
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, m)
		for i in 3:
			await physics_frame
		space = get_root().get_world_3d().direct_space_state
		if args.has("find"):
			_find(m)
		else:
			_check(m)
		holder.free()
		await process_frame
	if not args.has("find"):
		if _fails == 0:
			print("[PH] spawn check: OK (%d pairs on %d maps)" % [_pairs, maps.size()])
		quit(1 if _fails > 0 else 0)
		return
	quit()


func _fail(what: String) -> void:
	_fails += 1
	print("[PH] spawn check: FAIL %s" % what)


func _check(m: int) -> void:
	var d: Dictionary = MapBuilder.defs()[m]
	var name := MapBuilder.map_name(m)
	if d.has("modes") and not (d["modes"] as Array).has(PH.Mode.PROP_HUNT) and d.has("zombies"): # (1.33.0) a map made for Zombies only:
		_check_start(m, d, name) # everybody starts in its first room, its doors shut
		return
	var pairs := MapBuilder.spawn_pairs(m)
	var min_apart := float(d.get("spawn_min_apart", PH.SPAWN_MIN_APART))
	if pairs.size() < 3:
		_fail("%s: only %d spawn pairs (want 3-4)" % [name, pairs.size()])
	var cells := _graph(d)
	var seen := _reach(cells, d["hunter_spawn"])
	var reach_pts := {}
	for key: Vector3i in seen:
		var p: Vector3 = (cells[Vector2i(key.x, key.y)] as Array)[key.z]
		var at := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
		if not reach_pts.has(at):
			reach_pts[at] = []
		(reach_pts[at] as Array).append(p.y) # (1.33.0) every floor reached there: a roof walked over a spawn no longer hides it
	for i in pairs.size():
		_pairs += 1
		var ps: Vector3 = pairs[i][0]
		var hs: Vector3 = pairs[i][1]
		var apart := Vector2(ps.x - hs.x, ps.z - hs.z).length()
		if apart < min_apart:
			_fail("%s pair %d: props and hunters only %.1f m apart (want %.0f)" % [name, i, apart, min_apart])
		var room_p := MapBuilder.spawn_room(space, ps, 16, false)
		var room_h := MapBuilder.spawn_room(space, hs, 9, true)
		if room_p < 16:
			_fail("%s pair %d: room for only %d of 16 props at %s" % [name, i, room_p, str(ps)])
		if room_h < 9:
			_fail("%s pair %d: room for only %d of 9 hunters at %s" % [name, i, room_h, str(hs)])
		for c: Vector3 in [ps, hs]:
			if not _reachable(reach_pts, c):
				_fail("%s pair %d: %s cannot be walked to from the main hunter spawn" % [name, i, str(c)])
		print("[PH] spawn check: %s pair %d: props %s (%s), hunters %s (%s), %.1f m apart" % [name, i,
			str(ps), MapBuilder.room_at(m, ps + Vector3.UP * 0.2), str(hs), MapBuilder.room_at(m, hs + Vector3.UP * 0.2), apart])


## (1.33.0) A Zombies map: the whole game (PH.MAX_PLAYERS) fits in its start room, on its floor, and the place is in that room.
func _check_start(m: int, d: Dictionary, name: String) -> void:
	_pairs += 1
	var at: Vector3 = (d["zombies"] as Dictionary)["start"]
	var spots := MapBuilder.spawn_spots(space, at + Vector3.UP, PH.MAX_PLAYERS, true)
	if spots.size() < PH.MAX_PLAYERS:
		_fail("%s: room for only %d of %d players at the start %s" % [name, spots.size(), PH.MAX_PLAYERS, str(at)])
	var room := MapBuilder.room_at(m, at + Vector3.UP * 0.2)
	for q: Vector3 in spots:
		var problem := _spot_problem(q)
		if problem != "":
			_fail("%s: a start spot %s: %s" % [name, str(q), problem])
		elif MapBuilder.room_at(m, q + Vector3.UP * 0.2) != room:
			_fail("%s: a start spot %s is in %s, not %s (behind a shut door)" % [name, str(q), MapBuilder.room_at(m, q + Vector3.UP * 0.2), room])
	print("[PH] spawn check: %s: Zombies start %s (%s), room for %d" % [name, str(at), room, spots.size()])


## "" when a player can spawn here: floor within reach below and room to stand.
func _spot_problem(p: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 1.6, PH.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return "%s has no floor under it" % str(p)
	var floor_y: float = (hit["position"] as Vector3).y
	if not _fits(Vector3(p.x, floor_y, p.z)):
		return "%s is blocked (no room to stand)" % str(p)
	return ""


func _reachable(reach_pts: Dictionary, c: Vector3) -> bool:
	var base := Vector2i(roundi(c.x / CELL), roundi(c.z / CELL))
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for y: float in reach_pts.get(base + Vector2i(dx, dz), []):
				if absf(y - (c.y - 1.0)) < 1.5:
					return true
	return false


## Candidate centres: reachable spots where the whole prop ring or hunter grid fits.
func _find(m: int) -> void:
	var d: Dictionary = MapBuilder.defs()[m]
	var cells := _graph(d)
	var seen := _reach(cells, d["hunter_spawn"])
	var good_p: Array = []
	var good_h: Array = []
	for key: Vector3i in seen:
		if key.x % 4 != 0 or key.y % 4 != 0:
			continue # a 2 m grid is plenty for centres
		var p: Vector3 = (cells[Vector2i(key.x, key.y)] as Array)[key.z]
		var c := p + Vector3.UP * 1.0 # spawn points are feet + 1 m, like the map defs
		var ok_p := MapBuilder.spawn_room(space, c, 16, false) >= 16
		var ok_h := MapBuilder.spawn_room(space, c, 9, true) >= 9
		var room := MapBuilder.room_at(m, p + Vector3.UP * 0.2)
		if ok_p:
			good_p.append([c, room])
		if ok_h:
			good_h.append([c, room])
	print("[PH] %s: %d prop centres, %d hunter centres" % [MapBuilder.map_name(m), good_p.size(), good_h.size()])
	# Suggest far-apart pairs in different rooms.
	var out: Array = []
	for a: Array in good_p:
		for b: Array in good_h:
			var dd := Vector2((a[0] as Vector3).x - (b[0] as Vector3).x, (a[0] as Vector3).z - (b[0] as Vector3).z).length()
			if dd >= PH.SPAWN_MIN_APART:
				out.append([dd, a, b])
	out.shuffle()
	var shown := 0
	var used_rooms := {}
	for o: Array in out:
		var key := "%s|%s" % [o[1][1], o[2][1]]
		if used_rooms.has(key):
			continue
		used_rooms[key] = true
		print("[PH]   %.1f m: props %s (%s)  hunters %s (%s)" % [o[0], str(o[1][0]),
			o[1][1], str(o[2][0]), o[2][1]])
		shown += 1
		if shown >= 40:
			break


# ------------------------------------------------------------------ walk graph (as hunt_audit)

func _surfaces(x: float, z: float, top: float) -> Array:
	var ys: Array = []
	var from_y := top
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, -1.0, z), PH.LAYER_WORLD)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var y: float = (hit["position"] as Vector3).y
		if (hit["normal"] as Vector3).y > 0.7:
			ys.append(y)
		from_y = y - 0.04
		if from_y < 0.0:
			break
	return ys


func _fits(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = human
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, HUMAN_H * 0.5 + 0.06, 0))
	q.collision_mask = PH.LAYER_WORLD
	return space.intersect_shape(q, 1).is_empty()


func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, PH.LAYER_WORLD)
	return space.intersect_ray(q).is_empty()


func _graph(d: Dictionary) -> Dictionary:
	var half: float = d["half"]
	var top := float(d["wall_h"]) + 6.0
	var by_cell := {}
	var n := int(half * 2.0 / CELL)
	for ix in n:
		for iz in n:
			var x := -half + (float(ix) + 0.5) * CELL
			var z := -half + (float(iz) + 0.5) * CELL
			var list: Array = []
			for y: float in _surfaces(x, z, top):
				var p := Vector3(x, y, z)
				if _fits(p):
					list.append(p)
			if not list.is_empty():
				by_cell[Vector2i(ix, iz)] = list
	return by_cell


func _reach(by_cell: Dictionary, start: Vector3) -> Dictionary:
	var best := Vector2i(-1, -1)
	var best_k := 0
	var best_d := INF
	for c: Vector2i in by_cell:
		var list: Array = by_cell[c]
		for k in list.size():
			var dd := (list[k] as Vector3).distance_to(start)
			if dd < best_d:
				best_d = dd
				best = c
				best_k = k
	var seen := {}
	if best.x < 0:
		return seen
	var queue: Array = [[best, best_k]]
	seen[Vector3i(best.x, best.y, best_k)] = true
	var head := 0
	while head < queue.size():
		var cur: Array = queue[head]
		head += 1
		var c: Vector2i = cur[0]
		var p: Vector3 = (by_cell[c] as Array)[int(cur[1])]
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var nc := c + Vector2i(dx, dz)
				if not by_cell.has(nc):
					continue
				var list: Array = by_cell[nc]
				for k in list.size():
					var key := Vector3i(nc.x, nc.y, k)
					if seen.has(key):
						continue
					var q: Vector3 = list[k]
					if q.y - p.y > JUMP:
						continue
					var hy := maxf(p.y, q.y) + 0.5
					if not _clear(Vector3(p.x, hy, p.z), Vector3(q.x, hy, q.z)):
						continue
					seen[key] = true
					queue.append([nc, k])
	return seen
