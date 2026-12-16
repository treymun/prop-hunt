extends SceneTree
## Where people can walk on every map, worked out once and kept in assets/nav/ (1.30.0): the bots and the zombies follow
## it, and the shooter modes let players start on the spots in it. Run it again after changing a map's walls or furniture
## (smoke GN says so):
##   godot --headless --path . -s tools/nav_bake.gd -- [--maps=0,5]
##   godot --headless --path . -s tools/nav_bake.gd -- --check     is what is kept still true?

const APART := 3.2 # m between two spots
const STEP := 0.8
const CLEAR := 1.8 # m at least between two shop things

var _human := CapsuleShape3D.new()


func _initialize() -> void:
	_human.radius = 0.52
	_human.height = 1.8
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var check := args.has("check")
	var fails := 0
	for s in str(args.get("maps", ",".join(range(MapBuilder.count()).map(func(i: int) -> String: return str(i))))).split(","):
		var m := int(s)
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, m)
		for i in 3:
			await physics_frame
		var t0 := Time.get_ticks_msec()
		var src := NavigationMeshSourceGeometryData3D.new()
		var nm := NavBook.settings()
		NavigationServer3D.parse_source_geometry_data(nm, src, holder)
		var print_of := NavBook.finger(src)
		var kept := NavBook.load_mesh(m)
		if check:
			if kept == null or int(kept.get_meta("finger", 0)) != print_of:
				print("[PH] nav check: FAIL %s has changed: run tools/nav_bake.gd" % MapBuilder.map_name(m))
				fails += 1
			elif (kept.get_meta("spots") as PackedVector3Array).size() < 24:
				print("[PH] nav check: FAIL %s: only %d spots" % [MapBuilder.map_name(m), (kept.get_meta("spots") as PackedVector3Array).size()])
				fails += 1
			var beasts := HordePlan.floor_of(m)
			if beasts == null or int(beasts.get_meta("finger", 0)) != print_of or int(beasts.get_meta("plan", 0)) != _plan_print(m):
				print("[PH] nav check: FAIL %s: the zombies' floor is old: run tools/nav_bake.gd" % MapBuilder.map_name(m))
				fails += 1
			holder.free()
			await process_frame
			continue
		NavigationServer3D.bake_from_source_geometry_data(nm, src)
		var region := NavigationRegion3D.new()
		region.navigation_mesh = nm
		holder.add_child(region)
		NavigationServer3D.map_set_active(get_root().get_world_3d().navigation_map, true)
		for i in 30: # (the server takes the new floor in at its own pace)
			await physics_frame
			await process_frame
		var spots := _spots(m)
		nm.set_meta("finger", print_of)
		nm.set_meta("spots", spots)
		var err := ResourceSaver.save(nm, NavBook.path(m), ResourceSaver.FLAG_COMPRESS)
		print("[PH] nav: %s: %d polygons, %d spots, %d ms%s" % [MapBuilder.map_name(m), nm.get_polygon_count(), spots.size(),
			Time.get_ticks_msec() - t0, "" if err == OK else " SAVE FAILED %d" % err])
		await _horde(m, src, region, spots, print_of)
		holder.free()
		await process_frame
	if check and fails == 0:
		print("[PH] nav check: OK")
	quit(1 if fails > 0 else 0)


## Places to start at (feet + 1 m): on the floor one can walk to, with room around them, spread over the whole map.
func _spots(m: int) -> PackedVector3Array:
	var d: Dictionary = MapBuilder.defs()[m]
	var world := get_root().get_world_3d()
	var space := world.direct_space_state
	var nav := world.navigation_map
	var home := NavigationServer3D.map_get_closest_point(nav, (d["hunter_spawn"] as Vector3) - Vector3.UP)
	var found: Array = []
	var half := float(d.get("spot_half", 31.0)) # (1.33.0) the bigger maps reach further
	var levels := [0.0, 4.4] if m == 2 else [0.0]
	for level: float in levels:
		var x := -half
		while x <= half:
			var z := -half
			while z <= half:
				var at := Vector3(x, level, z)
				z += STEP
				var on := NavigationServer3D.map_get_closest_point(nav, at)
				if Vector2(on.x - at.x, on.z - at.z).length() > 0.25 or absf(on.y - at.y) > 1.3:
					continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(on + Vector3.UP * 0.6, on + Vector3.DOWN * 0.6, PH.LAYER_WORLD))
				if hit.is_empty():
					continue
				var feet: Vector3 = hit["position"]
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = _human
				q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 1.0)
				q.collision_mask = PH.LAYER_WORLD
				if not space.intersect_shape(q, 1).is_empty():
					continue
				var path := NavigationServer3D.map_get_path(nav, home, on, true)
				if path.is_empty() or path[path.size() - 1].distance_to(on) > 0.5:
					continue
				var room := 0.0
				for i in 8:
					var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
					var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 1.1, feet + Vector3.UP * 1.1 + dir * 4.0, PH.LAYER_WORLD))
					room += 4.0 if wall.is_empty() else (feet + Vector3.UP * 1.1).distance_to(wall["position"])
				if room < 11.0: # a cupboard
					continue
				found.append([room, feet + Vector3.UP])
			x += STEP
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := PackedVector3Array()
	for f: Array in found:
		var at: Vector3 = f[1]
		var free := true
		for o in out:
			if o.distance_to(at) < APART:
				free = false
				break
		if free:
			out.append(at)
	return out


# ------------------------------------------------------------------ the zombie mode (HordePlan)

static func _plan_print(m: int) -> int:
	var what := [HordePlan.doors(m), HordePlan.things(m), HordePlan.start(m)]
	if not HordePlan.kit(m).is_empty(): # (1.33.0) the maps made for it: the crate's other spots too
		what.append(HordePlan.kit(m).get("crates", []))
	return hash(what)


## The same floor with the boards and the shop things in, which place belongs to which area, and where the things stand.
func _horde(m: int, src: NavigationMeshSourceGeometryData3D, region: NavigationRegion3D, spots: PackedVector3Array, print_of: int) -> void:
	var things := _things(m)
	for t: Array in things:
		var s := HordePlan.size_of(t[0])
		if int(t[0]) < HordePlan.CRATE:
			continue
		var b := Basis(Vector3.UP, t[2])
		var c: Vector3 = t[1]
		var v := PackedVector3Array()
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(c + b * Vector3(k.x * s.x * 0.5, 0, k.y * s.z * 0.5))
		src.add_projected_obstruction(v, c.y - 0.3, s.y, false)
	for cs: Array in HordePlan.kit(m).get("crates", []): # (1.33.0) every spot the crate may fly to
		var s := HordePlan.size_of(HordePlan.CRATE)
		var b := Basis(Vector3.UP, float(cs[1]))
		var c: Vector3 = cs[0]
		var v := PackedVector3Array()
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(c + b * Vector3(k.x * s.x * 0.5, 0, k.y * s.z * 0.5))
		src.add_projected_obstruction(v, c.y - 0.3, s.y, false)
	for d: Array in HordePlan.doors(m):
		var c: Vector3 = d[0]
		var along := Vector3(1, 0, 0) if str(d[2]) == "x" else Vector3(0, 0, 1)
		var through := Vector3(0, 0, 1) if str(d[2]) == "x" else Vector3(1, 0, 0)
		var w := float(d[1]) * 0.5 + 0.5
		src.add_projected_obstruction(PackedVector3Array([c - along * w - through * 0.3, c + along * w - through * 0.3, c + along * w + through * 0.3, c - along * w + through * 0.3]),
			c.y - 0.5, 2.2, true)
	var nm := NavBook.settings()
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	region.navigation_mesh = nm
	for i in 30:
		await physics_frame
		await process_frame
	var nav := get_root().get_world_3d().navigation_map
	var homes: Array = [] # one place of each area
	var areas := PackedInt32Array()
	var feet := PackedVector3Array()
	for at in [(HordePlan.start(m) as Vector3) + Vector3.UP] + Array(spots):
		var on := NavigationServer3D.map_get_closest_point(nav, (at as Vector3) - Vector3.UP)
		if Vector2(on.x - at.x, on.z - at.z).length() > 0.5 or absf(on.y - at.y + 1.0) > 0.8:
			if feet.is_empty():
				print("[PH] horde: %s: NOBODY CAN STAND AT THE START" % MapBuilder.map_name(m))
			else:
				continue
		feet.append(on)
		areas.append(_area(nav, on, homes))
	var doors := []
	for d: Array in HordePlan.doors(m):
		var two := []
		for at: Vector3 in HordePlan.sides(d):
			var on := NavigationServer3D.map_get_closest_point(nav, at + Vector3.UP * 0.1)
			two.append(_area(nav, on, homes) if on.distance_to(at) < 0.8 else -1)
		doors.append(two)
		if two[0] == two[1] or -1 in two:
			print("[PH] horde: %s: THE BOARDS TO %s PART NOTHING (areas %s)" % [MapBuilder.map_name(m), d[4], two])
	var count := {}
	for a in areas:
		count[a] = int(count.get(a, 0)) + 1
	nm.set_meta("finger", print_of)
	nm.set_meta("plan", _plan_print(m))
	nm.set_meta("spots", feet)
	nm.set_meta("areas", areas)
	nm.set_meta("doors", doors)
	nm.set_meta("things", things)
	var err := ResourceSaver.save(nm, HordePlan.path(m), ResourceSaver.FLAG_COMPRESS)
	print("[PH] horde: %s: %d polygons, spots in each area %s, doors %s, %d of %d things%s" % [MapBuilder.map_name(m), nm.get_polygon_count(), count, doors, things.size(), HordePlan.things(m).size(),
		"" if err == OK else " SAVE FAILED"])


## Which area is this place in? A new one when no other can be walked to.
func _area(nav: RID, at: Vector3, homes: Array) -> int:
	for i in homes.size():
		var path := NavigationServer3D.map_get_path(nav, homes[i], at, true)
		if not path.is_empty() and path[path.size() - 1].distance_to(at) < 0.5:
			return i
	homes.append(at)
	return homes.size() - 1


## A place at a wall for each thing: flat wall behind, room around it, floor in front one can walk to, no doorway near.
func _things(m: int) -> Array:
	var out := []
	var taken := []
	for want: Array in HordePlan.things(m):
		var best := []
		var worth := -INF
		if want.size() > 3: # (it stands free, just there)
			taken.append(want[2])
			out.append([int(want[0]), want[2], want[3]])
			continue
		for r: Array in MapBuilder._def(m)["room_names"]:
			if not str(r[1]) in str(want[1]).split("|"):
				continue
			var order := str(want[1]).split("|").find(str(r[1]))
			var low := float(r[2]) if r.size() > 2 else 0.0
			for c: Array in _wall_places(m, r[0], 3.2 if low > 2.0 else 0.0, int(want[0])):
				var at: Vector3 = c[0]
				var w := (-at.distance_to(want[2]) if want.size() > 2 else float(c[2])) - order * 40.0 - float(c[3])
				var squeezed := false
				for t: Vector3 in taken:
					w -= maxf(5.0 - t.distance_to(at), 0.0) * 4.0
					squeezed = squeezed or Vector2(t.x - at.x, t.z - at.z).length() < CLEAR
				if squeezed: # (two things in one spot: a machine stood in the workbench, 1.31.0)
					continue
				if w > worth:
					worth = w
					best = c
		if best.is_empty():
			print("[PH] horde: %s: NO PLACE FOR %d IN %s" % [MapBuilder.map_name(m), want[0], want[1]])
			continue
		taken.append(best[0])
		out.append([int(want[0]), best[0], best[1]])
	return out


## What speaks against a place that would do: no wall but a window or a truck behind the gun, something close in front or at the side.
func _bother(space: PhysicsDirectSpaceState3D, at: Vector3, y: float, b: Basis, s: Vector3, on_wall: bool) -> float:
	var front := b * Vector3.FORWARD
	var right := b * Vector3.RIGHT
	var out := 0.0
	var ray := func(from: Vector3, to: Vector3) -> Dictionary: return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF))
	if on_wall:
		for h: Array in [[0.7, 9.0], [2.3, 14.0]]:
			var p := Vector3(at.x, y + float(h[0]), at.z) + front * 0.3
			var hit: Dictionary = ray.call(p, p - front * 2.0)
			if hit.is_empty() or absf((hit["position"] as Vector3).distance_to(p) - (s.z * 0.5 + 0.3)) > 0.035:
				out += float(h[1])
	else:
		for e: float in [-1.0, 1.0]:
			for h: float in [0.3, 1.2]:
				var p := Vector3(at.x, y + h, at.z) + right * (e * s.x * 0.5)
				if not (ray.call(p, p + right * (e * 0.45)) as Dictionary).is_empty():
					out += 3.0
	for e: float in [-0.5, 0.0, 0.5]:
		for h: float in [0.4, 1.0, 1.5]:
			var p := Vector3(at.x, y + h, at.z) + front * (s.z * 0.5 + 0.1) + right * e
			if not (ray.call(p, p + front * 2.4 + right * e) as Dictionary).is_empty():
				out += 3.0
	return out


func _wall_places(m: int, rect: Rect2, level: float, what: int) -> Array:
	var world := get_root().get_world_3d()
	var space := world.direct_space_state
	var nav := world.navigation_map
	var s := HordePlan.size_of(what)
	var on_wall := what < HordePlan.CRATE
	var box := BoxShape3D.new()
	box.size = Vector3(s.x + (0.3 if on_wall else 0.12), s.y + (0.1 if on_wall else 0.0), s.z if not on_wall else 0.1)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = PH.LAYER_WORLD
	var out := []
	var openings: Array = HordePlan.doors(m).map(func(d: Array) -> Array: return [d[0], d[1]])
	for d: Array in MapBuilder._def(m).get("doorways", []):
		openings.append([Vector3(d[0].x, d[4] if d.size() > 4 else 0.0, d[0].y), d[1]])
	for side in 4:
		var yaw := side * PI * 0.5 # (its back is at the wall, its front looks along -Z turned by that)
		var b := Basis(Vector3.UP, yaw)
		var front := b * Vector3.FORWARD
		var right := b * Vector3.RIGHT
		var x := rect.position.x + 0.3
		while x < rect.end.x:
			var z := rect.position.y + 0.3
			while z < rect.end.y:
				var from := Vector3(x, level + 1.2, z)
				z += 0.3
				var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - front * 1.3, PH.LAYER_WORLD))
				if wall.is_empty() or absf((wall["normal"] as Vector3).dot(front)) < 0.99:
					continue
				var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.2, PH.LAYER_WORLD))
				if floor_hit.is_empty() or absf((floor_hit["position"] as Vector3).y - level) > 0.4:
					continue
				var y: float = floor_hit["position"].y
				var face: Vector3 = wall["position"]
				var at := Vector3(face.x, y + (1.45 if on_wall else 0.0), face.z) + front * (s.z * 0.5 + (0.0 if on_wall else 0.03))
				var flat := true
				for h: float in ([1.28, 1.45, 1.68] if on_wall else [0.15, s.y * 0.5, s.y - 0.05]):
					for e: float in [-0.5, 0.0, 0.5]:
						var p := Vector3(at.x, y + h, at.z) + right * (e * (s.x + (0.2 if on_wall else 0.0))) + front * 0.3
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - front * 2.0, PH.LAYER_WORLD))
						if hit.is_empty() or absf((hit["position"] as Vector3).distance_to(p) - (s.z * 0.5 + (0.0 if on_wall else 0.03) + 0.3)) > 0.05:
							flat = false
							break
					if not flat:
						break
				if not flat:
					continue
				q.transform = Transform3D(b, at + Vector3.UP * (0.0 if on_wall else s.y * 0.5 + 0.06) + front * (0.04 if on_wall else 0.0))
				if not space.intersect_shape(q, 1).is_empty():
					continue
				var clear := true
				for step: float in ([0.75, 1.2] if not on_wall else [1.3]):
					for e: float in [-0.3, 0.3]:
						var stand := Vector3(at.x, y, at.z) + front * (s.z * 0.5 + step) + right * e
						var on := NavigationServer3D.map_get_closest_point(nav, stand)
						if Vector2(on.x - stand.x, on.z - stand.z).length() > 0.12 or absf(on.y - stand.y) > 0.35:
							clear = false
				if not clear:
					continue
				for o: Array in openings:
					if absf((o[0] as Vector3).y - y) < 1.0 and Vector2(o[0].x - at.x, o[0].z - at.z).length() < float(o[1]) * 0.5 + s.x * 0.5 + 0.5:
						clear = false
						break
				if clear:
					out.append([at, yaw, 0.0, _bother(space, at, y, b, s, on_wall)])
			x += 0.3
	var mid := rect.get_center()
	for c: Array in out: # (well seen from the middle of the room, not in its corner)
		c[2] = -Vector2(c[0].x - mid.x, c[0].z - mid.y).length() * 0.6
	return out
