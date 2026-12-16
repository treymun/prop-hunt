extends SceneTree
## No safe spots in Zombies (1.30.0): walks, climbs and jumps all over every map like a player, and asks at each place whether a zombie
## gets there: on foot, by a blow from below, by a leap (Horde._out_of_reach, HordePlan.way_up) or through the floor (HordePlan.beside). Prints the places where it does not.
##   godot --headless --path . -s tools/perch_check.gd -- [--maps=0,5] [--list] [--ways] [--classic]
## --classic (1.35.1): the Classic rules of the maps made for Zombies: no leaps, only a climb (HordePlan.CLIMB_FAR, CLIMB_HIGH), never out of the floor.
## --ways: rooms only a person gets into, through a gap too narrow for the walking floor, and where a link would help (HordePlan.GAPS).

const CELL := 0.4
const UP := 1.05 # m a player jumps up (PH.JUMP_HEIGHT, a little less)
const SMALL := 6 # fewer places than this next to each other are no problem: nobody stays balanced there for long

var _slim := CapsuleShape3D.new()
var _classic := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_slim.radius = 0.36
	_slim.height = 1.15
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var bad := 0
	_classic = args.has("classic")
	for s in str(args.get("maps", "0,1,2,3,4,5")).split(","):
		bad += await _map(int(s), args.has("list"), args.has("ways"))
	print("[PH] perch check: %s" % ("OK" if bad == 0 else "FAIL, %d safe spots" % bad))
	quit(1 if bad > 0 else 0)


func _map(m: int, all: bool, ways: bool) -> int:
	var t0 := Time.get_ticks_msec()
	var holder := Node3D.new()
	get_root().add_child(holder)
	MapBuilder.build(holder, m)
	var region := NavigationRegion3D.new()
	var nm := HordePlan.floor_of(m)
	region.navigation_mesh = nm
	holder.add_child(region)
	var nav := get_root().get_world_3d().navigation_map
	NavigationServer3D.map_set_active(nav, true)
	for d: Array in HordePlan.doors(m): # every way is open
		var two := HordePlan.sides(d, 0.62)
		var l := NavigationLink3D.new()
		l.start_position = two[0]
		l.end_position = two[1]
		holder.add_child(l)
	for g: Array in HordePlan.gaps(m):
		var l := NavigationLink3D.new()
		l.start_position = g[0]
		l.end_position = g[1]
		holder.add_child(l)
	for i in 30:
		await physics_frame
		await process_frame
	var space := get_root().get_world_3d().direct_space_state
	var home: Vector3 = HordePlan.start(m)
	# everywhere a player gets to, from the start: cell -> feet
	var key := func(at: Vector3) -> Vector3i: return Vector3i(roundi(at.x / CELL), roundi(at.y / 0.25), roundi(at.z / CELL))
	var first := _ground(space, home + Vector3.UP * 0.6, 2.0)
	var seen := {key.call(first): first}
	var from := {} # -> the place one came from
	var todo: Array = [first]
	var columns := {}
	while not todo.is_empty():
		var at: Vector3 = todo.pop_back()
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				if dx == 0 and dz == 0 or maxi(absi(dx), absi(dz)) == 2 and dx * dz != 0:
					continue
				var c := Vector2i(roundi(at.x / CELL) + dx, roundi(at.z / CELL) + dz)
				if not columns.has(c):
					columns[c] = _floors(space, Vector2(c) * CELL)
				for to: Vector3 in columns[c]:
					var k: Vector3i = key.call(to)
					var far := maxi(absi(dx), absi(dz)) > 1
					if seen.has(k) or to.y > at.y + UP or to.y < at.y - 3.5 or far and to.y > at.y + 0.5:
						continue
					var high := maxf(at.y, to.y) + 0.75
					if not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, high, at.z), Vector3(to.x, high, to.z), PH.LAYER_WORLD)).is_empty():
						continue
					seen[k] = to
					from[k] = key.call(at)
					todo.append(to)
	if ways:
		_squeezes(m, nav, home, seen, from)
	# does a zombie get there?
	var safe: Array = []
	var jumps := 0
	var digs := 0
	for at: Vector3 in seen.values():
		var path := NavigationServer3D.map_get_path(nav, home, at, true)
		var end: Vector3 = path[-1] if not path.is_empty() else home
		var gap := at - end
		var flat := Vector2(gap.x, gap.z).length()
		if flat <= 1.05 and gap.y <= 1.7 and gap.y >= -1.5 and _clear(space, end, at):
			continue
		if flat <= (HordePlan.CLIMB_FAR if _classic else HordePlan.LEAP_FAR) and gap.y <= (HordePlan.CLIMB_HIGH if _classic else HordePlan.LEAP_HIGH) and _leaps(space, nav, end, at):
			jumps += 1
			continue
		if not _classic and not HordePlan.windowed(m) and HordePlan.beside(space, at) != Vector3.INF:
			digs += 1
			continue
		safe.append(at)
	# places next to each other are one
	var groups: Array = []
	while not safe.is_empty():
		var g: Array = [safe.pop_back()]
		var i := 0
		while i < g.size():
			for q: Vector3 in safe.duplicate():
				if (g[i] as Vector3).distance_to(q) < 0.95:
					g.append(q)
					safe.erase(q)
			i += 1
		groups.append(g)
	groups.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	var n := 0
	for g: Array in groups:
		if g.size() < SMALL and not all:
			continue
		n += int(g.size() >= SMALL)
		var path := NavigationServer3D.map_get_path(nav, home, g[0], true)
		print("[PH] perch: %s: %d places round %s (%s), the way ends at %s" % [MapBuilder.map_name(m), g.size(), (g[0] as Vector3).snapped(Vector3.ONE * 0.1), MapBuilder.room_at(m, (g[0] as Vector3) + Vector3.UP * 0.3),
			path[-1].snapped(Vector3.ONE * 0.1) if not path.is_empty() else "nowhere"])
	print("[PH] perch: %s: %d places a player gets to, %d of them by a leap, %d by digging, %d safe spots, %d ms" % [MapBuilder.map_name(m), seen.size(), jumps, digs, n, Time.get_ticks_msec() - t0])
	holder.free()
	await process_frame
	return n


## Rooms with a floor of their own that no way leads to: how does a person get there?
func _squeezes(m: int, nav: RID, home: Vector3, seen: Dictionary, from: Dictionary) -> void:
	var on := {} # key -> [the floor there, can it be walked to]
	for k: Vector3i in seen:
		var at: Vector3 = seen[k]
		var p := NavigationServer3D.map_get_closest_point(nav, at)
		if Vector2(p.x - at.x, p.z - at.z).length() > 0.12 or absf(p.y - at.y) > 0.45:
			continue
		var path := NavigationServer3D.map_get_path(nav, home, p, true)
		on[k] = [p, not path.is_empty() and path[-1].distance_to(p) < 0.4]
	var rooms: Array = [] # [one place, how many, the link]
	for k: Vector3i in on:
		if on[k][1]:
			continue
		var mine := -1
		for i in rooms.size():
			var path := NavigationServer3D.map_get_path(nav, rooms[i][0], on[k][0], true)
			if not path.is_empty() and path[-1].distance_to(on[k][0]) < 0.4:
				mine = i
				break
		if mine < 0:
			rooms.append([on[k][0], 0, []])
			mine = rooms.size() - 1
		rooms[mine][1] += 1
		var last := k # back the way the person came
		var b := k
		while from.has(b) and not (on.has(b) and on[b][1]):
			if on.has(b):
				last = b
			b = from[b]
		if on.has(b) and on[b][1]:
			var long: float = (on[b][0] as Vector3).distance_to(on[last][0])
			if rooms[mine][2].is_empty() or long < float(rooms[mine][2][2]):
				rooms[mine][2] = [on[b][0], on[last][0], long]
	for r: Array in rooms:
		if int(r[1]) >= 12:
			print("[PH] gap: %s: %d places in %s, %s" % [MapBuilder.map_name(m), r[1], MapBuilder.room_at(m, (r[0] as Vector3) + Vector3.UP * 0.5),
				"%.1f m from %s to %s" % [r[2][2], (r[2][0] as Vector3).snapped(Vector3.ONE * 0.01), (r[2][1] as Vector3).snapped(Vector3.ONE * 0.01)] if not r[2].is_empty() else "no way found"])


func _clear(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	for high: float in [1.0, 0.6]:
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.1, to + Vector3.UP * high, PH.LAYER_WORLD)).is_empty():
			return true
	return false


## From where its way ends, or a step beside that (they crowd there).
func _leaps(space: PhysicsDirectSpaceState3D, nav: RID, end: Vector3, at: Vector3) -> bool:
	if HordePlan.way_up(space, end, at):
		return true
	for k in 6:
		var by := NavigationServer3D.map_get_closest_point(nav, end + Vector3(0.7, 0, 0).rotated(Vector3.UP, TAU * k / 6.0))
		if by.distance_to(end) < 1.0 and HordePlan.way_up(space, by, at):
			return true
	return false


func _ground(space: PhysicsDirectSpaceState3D, from: Vector3, down: float) -> Vector3:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * down, PH.LAYER_WORLD))
	return hit["position"] if not hit.is_empty() else from


## Every height one can stand (or crouch) at in this column.
func _floors(space: PhysicsDirectSpaceState3D, at: Vector2) -> Array:
	var out: Array = []
	var y := 9.0
	for i in 12:
		var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, y, at.y), Vector3(at.x, -1.5, at.y), PH.LAYER_WORLD)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var p: Vector3 = hit["position"]
		if (hit["normal"] as Vector3).y > 0.7 and p.y < 6.5:
			var s := PhysicsShapeQueryParameters3D.new()
			s.shape = _slim
			s.collision_mask = PH.LAYER_WORLD
			s.transform = Transform3D(Basis(), p + Vector3.UP * (_slim.height * 0.5 + 0.06))
			if space.intersect_shape(s, 1).is_empty():
				out.append(p)
		y = p.y - 0.12
	return out
