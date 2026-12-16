extends SceneTree
## Map checker (1.21.0): builds every map exactly as the game does and fails on mistakes a player
## would notice. Runs in the smoke suite (scenario MC) and before every export (tools/build.ps1,
## server/deploy.sh), so a broken doorway or a floating prop never reaches a build.
##   godot --headless --path . -s tools/map_check.gd -- [--maps=0,2] [--list] [--only=door,reach] [--self-test] [--shuffle=3]
## Prints "[PH] map check: OK (...)" or one "[PH] map check: FAIL <map> <kind>: ..." line per mistake.
##
## Openings are found from the walls themselves (a gap between two wall ends), plus the map's
## `doorways` and `gaps` lists (gaps = openings in hedges and fences); --list prints them all.
## Kinds:
##   door     a hunter (0.4 m radius, 1.8 m tall, steps up 0.32 m) cannot walk through an opening,
##            or cannot walk straight in from either side
##   blocked  a prop or a piece of decoration stands or hangs in an opening
##   reach    floor a hunter would fit on, in a named room or zone, that no walk reaches
##   hidden   a spot a small prop can get to that no hunter can see or get near
##   wall     a prop pushed into a wall, floor, counter or roof
##   overlap  two props pushed into each other
##   float    a prop with nothing under it (or with most of its base over an edge)
##   window   a window covered by wall, boards or a picture
##   sign     a sign that is hidden, crossed by something, or whose text is wider than its board
##   through  a decoration box that runs out of the far side of a wall or floor
##   loose    a decoration box that touches nothing at all
## A deliberate exception goes in ALLOW with its reason.

const CELL := 0.1
const R := 0.4
const TALL := 1.8
const STEP := 0.32
const LEVEL_TOL := 0.45

## Deliberate exceptions, each with its reason.
## [map, kind, text in the message, reason]
const ALLOW := [
	[4, "reach", "Park lawn around (-4.08, 0.00, -25.54)", "the closed meadow: scenery behind a 3 m hedge and a locked gate, nobody can get in"],
]

var space: PhysicsDirectSpaceState3D
var M := 0
var map: Node3D
var d: Dictionary
var only := {}
var shuffle := 0 # --shuffle=N: check the map as ClutterShuffle's draw N leaves it
var list_openings := false
var fails := 0
var caught := {} # self-test: kind -> first message
var testing := false
var allowed := 0
var counts := {"openings": 0, "props": 0, "signs": 0, "windows": 0}

var solids: Array = [] # [AABB, node, upright box?, drawn?]  every collision body that is not a prop
var visuals: Array = [] # [AABB, opaque?, tag, centre]  every drawn box that is not a prop
var vgrid := {} # Vector2i (2 m) -> [index into visuals]
var props: Array = [] # [node, id, decoy?, Transform3D, size]
var by_body := {} # instance id -> index into props
var levels: Array = [0.0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	list_openings = args.has("list")
	shuffle = int(args.get("shuffle", "0"))
	for k in str(args.get("only", "")).split(",", false):
		only[k] = true
	var maps: Array = []
	for s in str(args.get("maps", ",".join(range(MapBuilder.count()).map(func(i: int) -> String: return str(i))))).split(","):
		maps.append(int(s))
	if args.has("self-test"):
		await _self_test()
		return
	var t0 := Time.get_ticks_msec()
	for m: int in maps:
		await _load_map(m)
		_check_map()
		map.get_parent().free()
		await process_frame
	var tail := "%d maps, %d openings, %d windows, %d signs, %d props, %.0f s" % [maps.size(), counts["openings"],
		counts["windows"], counts["signs"], counts["props"], (Time.get_ticks_msec() - t0) / 1000.0]
	if fails == 0:
		print("[PH] map check: OK (%s)" % tail)
	else:
		print("[PH] map check: %d mistakes (%s)" % [fails, tail])
	quit(1 if fails > 0 else 0)


func _load_map(m: int) -> void:
	M = m
	var holder := Node3D.new()
	get_root().add_child(holder)
	map = MapBuilder.build(holder, m)
	d = MapBuilder._def(m)
	if shuffle != 0: # (1.32.0) as a round would move the clutter about (ClutterShuffle)
		ClutterShuffle.note(map, m)
		print("[PH] map check: %s with the clutter of draw %d (%d things moved)" % [d["name"], shuffle, ClutterShuffle.apply(map, shuffle * 7919 + m)])
	for i in 3:
		await physics_frame
	space = get_root().get_world_3d().direct_space_state
	_collect()


func _check_map() -> void:
	var op := _openings()
	if list_openings:
		print("  %s: %d fake props" % [d["name"], props.filter(func(e: Array) -> bool: return e[2]).size()])
	counts["openings"] += op.size()
	counts["props"] += props.size()
	for o: Dictionary in op:
		if list_openings:
			print("  opening %-28s %s at (%.2f, %.2f, %.2f) width %.2f, wall along %s" % [o["name"], d["name"],
				o["at"].x, o["at"].y, o["at"].z, o["w"], "x" if o["ax"] else "z"])
		if _on("door"):
			_check_walk(o)
		if _on("blocked"):
			_check_clear(o)
	if _on("reach") or _on("hidden"):
		_check_reach()
	if _on("wall") or _on("overlap"):
		_check_overlaps()
	if _on("float"):
		_check_float()
	if _on("window"):
		_check_windows()
	if _on("sign"):
		_check_signs()
	if _on("through") or _on("loose"):
		_check_boxes()


func _on(kind: String) -> bool:
	return only.is_empty() or only.has(kind)


func _fail(kind: String, what: String) -> void:
	if not _on(kind):
		return
	for a: Array in ALLOW:
		if int(a[0]) == M and str(a[1]) == kind and what.contains(str(a[2])):
			allowed += 1
			return
	fails += 1
	if testing:
		if not caught.has(kind):
			caught[kind] = what
		return
	print("[PH] map check: FAIL %s %s: %s" % [d["name"], kind, what])


static func _v(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]


# ------------------------------------------------------------------ the built map

func _collect() -> void:
	solids.clear()
	visuals.clear()
	vgrid.clear()
	props.clear()
	by_body.clear()
	levels = [0.0]
	for r in d.get("room_names", []): # upper rooms start a little below their floor
		if float(r[2]) > 1.0:
			var up := _floors((r[0] as Rect2).get_center().x, (r[0] as Rect2).get_center().y, float(r[2]) + 1.4)
			for y: float in up:
				if y > float(r[2]) and y < float(r[2]) + 0.5 and not levels.any(func(l: float) -> bool: return absf(l - y) < 0.1):
					levels.append(y)
	var sd: Array = d.get("shelf_dressing", [])
	var dr: Array = d.get("set_dressing", [])
	_walk_nodes(map, sd, dr)
	for i in visuals.size():
		var b: AABB = visuals[i][0]
		for cx in range(floori(b.position.x / 2.0), floori(b.end.x / 2.0) + 1):
			for cz in range(floori(b.position.z / 2.0), floori(b.end.z / 2.0) + 1):
				var k := Vector2i(cx, cz)
				if not vgrid.has(k):
					vgrid[k] = []
				(vgrid[k] as Array).append(i)


func _walk_nodes(n: Node, sd: Array, dr: Array) -> void:
	for c in n.get_children():
		if c.is_in_group("decoy"):
			_add_prop(c as Node3D, int(c.get_meta("prop_id")), true)
			continue
		if c.is_in_group("lookalike"):
			var s := str(c.name)
			_add_prop(c as Node3D, int((sd if s.begins_with("Stock") else dr)[int(s.substr(5))][0]), false)
			continue
		if c is CollisionShape3D and c.get_parent() is StaticBody3D:
			var sh: Shape3D = (c as CollisionShape3D).shape
			var bb := AABB()
			var upright := true
			if sh is BoxShape3D:
				bb = AABB((sh as BoxShape3D).size * -0.5, (sh as BoxShape3D).size)
			elif sh is CylinderShape3D:
				var cy := sh as CylinderShape3D
				bb = AABB(Vector3(-cy.radius, -cy.height * 0.5, -cy.radius), Vector3(cy.radius * 2, cy.height, cy.radius * 2))
			else:
				upright = false
			var xf := (c as Node3D).global_transform
			if absf(xf.basis.y.y) < 0.999:
				upright = false
			var drawn := c.get_parent().get_children().any(func(x: Node) -> bool: return x is MeshInstance3D)
			solids.append([xf * bb, c.get_parent(), upright, drawn])
		elif c is MeshInstance3D and (c as MeshInstance3D).visible:
			_add_visual(c as MeshInstance3D)
		_walk_nodes(c, sd, dr)


func _add_prop(n: Node3D, id: int, decoy: bool) -> void:
	by_body[n.get_instance_id()] = props.size()
	props.append([n, id, decoy, n.global_transform, PropLibrary.size(id)])


func _add_visual(mi: MeshInstance3D) -> void:
	var xf := mi.global_transform
	var solid_part := mi.get_parent() is StaticBody3D
	if mi.mesh is ArrayMesh:
		var top := mi
		if String(top.get_parent().name) not in ["FurnitureDetail", "WallDetail"]:
			return # foliage
		for si in mi.mesh.get_surface_count(): # MapDetail.Batch: 36 vertices per box
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			var i := 0
			while i + 36 <= v.size():
				var bb := AABB(v[i], Vector3.ZERO)
				for k in range(1, 36):
					bb = bb.expand(v[i + k])
				visuals.append([bb, true, String(top.get_parent().name), bb.get_center()])
				i += 36
		return
	if not (mi.mesh is BoxMesh or mi.mesh is CylinderMesh):
		return
	var m := mi.material_override as BaseMaterial3D
	var opaque := m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	var bb: AABB = xf * mi.mesh.get_aabb()
	var tag := "solid" if solid_part else ("cord" if mi.mesh is CylinderMesh else "box")
	visuals.append([bb, opaque, tag, bb.get_center()])


## Indices of the drawn boxes that touch `b`.
func _vis_near(b: AABB) -> Array:
	var seen := {}
	for cx in range(floori(b.position.x / 2.0), floori(b.end.x / 2.0) + 1):
		for cz in range(floori(b.position.z / 2.0), floori(b.end.z / 2.0) + 1):
			for i: int in vgrid.get(Vector2i(cx, cz), []):
				if not seen.has(i) and (visuals[i][0] as AABB).intersects(b):
					seen[i] = true
	return seen.keys()


func _room(p: Vector3) -> String:
	return MapBuilder.room_at(M, p + Vector3.UP * 0.3)


# ------------------------------------------------------------------ openings

## Every gap between two wall ends (or a wall end and a crossing wall), 0.8 to 4.6 m wide, on
## every floor, plus the listed ones.
func _openings() -> Array:
	var out: Array = []
	for dw in d.get("doorways", []):
		_add_opening(out, (dw[0] as Vector2).x, (dw[0] as Vector2).y, float(dw[1]), str(dw[2]) == "x",
			float(dw[4]) if dw.size() > 4 else 0.0, "")
	for e: Array in d.get("gaps", []):
		_add_opening(out, (e[0] as Vector2).x, (e[0] as Vector2).y, float(e[1]), str(e[2]) == "x",
			float(e[4]) if e.size() > 4 else 0.0, str(e[3]))
	var auto: Array = [] # [x, z, width, along x?, floor y], narrowest first: a wide gap over a door is no second door
	for lv: float in levels:
		var y := lv + 1.2
		var walls: Array = []
		for s: Array in solids:
			var b: AABB = s[0]
			if b.position.y > lv + 0.4 or b.end.y < lv + 2.1 or not bool(s[2]):
				continue
			if minf(b.size.x, b.size.z) > 0.65 or maxf(b.size.x, b.size.z) < 0.15:
				continue
			walls.append(b)
		for b: AABB in walls:
			var along_x := b.size.x >= b.size.z
			for s: float in [1.0, -1.0]:
				var ax := 0 if along_x else 2
				var endp := b.get_center()
				endp.y = y
				endp[ax] = (b.end[ax] if s > 0 else b.position[ax])
				# nearest wall straight ahead of this end
				var best := INF
				var far := AABB()
				for o: AABB in walls:
					if o == b:
						continue
					var cr := 2 - ax
					if endp[cr] < o.position[cr] - 0.02 or endp[cr] > o.end[cr] + 0.02:
						continue
					var gap := (o.position[ax] - endp[ax]) if s > 0 else (endp[ax] - o.end[ax])
					if gap > -0.05 and gap < best:
						best = gap
						far = o
				if best < 0.8 or best > 4.6:
					continue
				if absf(far.get_center()[2 - ax] - b.get_center()[2 - ax]) > 0.15 and best > 2.4:
					continue # runs into a crossing wall far off: the width of a room, not an opening
				var mid := endp
				mid[ax] += s * best * 0.5
				# a window or low wall in the gap is no opening
				var q := PhysicsRayQueryParameters3D.create(
					Vector3(mid.x, lv + 0.7, mid.z) + (Vector3(0, 0, 0.45) if along_x else Vector3(0.45, 0, 0)),
					Vector3(mid.x, lv + 0.7, mid.z) - (Vector3(0, 0, 0.45) if along_x else Vector3(0.45, 0, 0)), PH.LAYER_WORLD)
				var hit := space.intersect_ray(q)
				if not hit.is_empty() and not by_body.has((hit["collider"] as Node).get_instance_id()):
					continue
				var nn := Vector3(0, 0, 0.9) if along_x else Vector3(0.9, 0, 0)
				var lp := Vector3(mid.x, lv, mid.z)
				if _room(lp + nn) == _room(lp - nn):
					continue # the width of a corridor or a nook, not a way between rooms
				auto.append([mid.x, mid.z, best, along_x, lv])
	auto.sort_custom(func(p: Array, q: Array) -> bool: return float(p[2]) < float(q[2]))
	for e: Array in auto:
		_add_opening(out, e[0], e[1], e[2], e[3], e[4], "")
	return out


func _add_opening(out: Array, x: float, z: float, w: float, along_x: bool, y: float, nm: String) -> void:
	var at := Vector3(x, y, z)
	for o: Dictionary in out:
		var r: Vector3 = (o["at"] as Vector3) - at
		if bool(o["ax"]) != along_x or absf(r.y) > 1.0:
			continue
		if absf(r.z if along_x else r.x) < 0.7 and absf(r.x if along_x else r.z) < (float(o["w"]) + w) * 0.5 - 0.1:
			return
	var n := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	if nm == "":
		nm = "%s / %s" % [_room(at + n * 0.9), _room(at - n * 0.9)]
	out.append({"at": at, "w": w, "ax": along_x, "n": n, "side": Vector3(n.z, 0, n.x), "name": nm})


func _fits(p: Vector3, r := R) -> bool:
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = TALL - STEP # feet on `p`; anything lower than a step is walked over
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = PH.LAYER_WORLD
	q.transform.origin = p + Vector3.UP * (STEP + 0.02 + c.height * 0.5)
	return space.intersect_shape(q, 1).is_empty()


## Local walk test: from 1.1 m in front of the opening to 1.1 m behind it, using only the floor
## right around the opening. A sofa or shelf close behind a door fails here even if another way
## round exists.
func _check_walk(o: Dictionary) -> void:
	var at: Vector3 = o["at"]
	var n: Vector3 = o["n"]
	var side: Vector3 = o["side"]
	var w: float = o["w"]
	var half := int((w * 0.5 + 0.5) / CELL)
	var ok := {}
	for a in range(-11, 12):
		for b in range(-half, half + 1):
			var p := at + n * (a * CELL) + side * (b * CELL)
			if _fits(p):
				ok[Vector2i(a, b)] = true
	var todo: Array = []
	var seen := {}
	for k: Vector2i in ok:
		if k.x == -11:
			todo.append(k)
			seen[k] = true
	var far := -11 if not todo.is_empty() else -12
	while not todo.is_empty():
		var k: Vector2i = todo.pop_back()
		far = maxi(far, k.x)
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nk := k + dv
			if ok.has(nk) and not seen.has(nk):
				seen[nk] = true
				todo.append(nk)
	if far >= 11:
		return
	# what is in the way: bodies in the walk zone
	var bx := BoxShape3D.new()
	bx.size = (n.abs() * 2.6 + side.abs() * (w + 0.2)) + Vector3.UP * 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bx
	q.collision_mask = PH.LAYER_WORLD
	q.transform.origin = at + Vector3.UP * 1.05
	var what := PackedStringArray()
	for h in space.intersect_shape(q, 12):
		var c := h["collider"] as Node3D
		if by_body.has(c.get_instance_id()):
			var pr: Array = props[by_body[c.get_instance_id()]]
			what.append("%s %s" % [PropLibrary.prop_name(pr[1]), _v(c.global_position)])
		else:
			what.append("solid %s" % _v(c.global_position))
	_fail("door", "a hunter cannot walk through %s at %s; near it: %s" % [o["name"], _v(at), ", ".join(what)])


## The opening itself (between the posts, wall thickness plus a hand each side) holds no prop and
## no decoration between ankle and head height.
func _check_clear(o: Dictionary) -> void:
	var at: Vector3 = o["at"]
	var n: Vector3 = o["n"]
	var side: Vector3 = o["side"]
	var w: float = maxf(float(o["w"]) - 0.16, 0.5)
	var sz: Vector3 = n.abs() * 0.6 + side.abs() * w + Vector3.UP * 2.0
	var zone := AABB(at + Vector3.UP * 1.14 - sz * 0.5, sz)
	for i: int in _vis_near(zone):
		var b: AABB = visuals[i][0]
		var x := b.intersection(zone)
		if x.size.x < 0.02 and x.size.z < 0.02:
			continue
		var into: float = x.size.dot(side.abs())
		if into < 0.06 or x.size.y < 0.02:
			continue
		if x.size.y < 0.06 and b.position.y < at.y + 0.2:
			continue # a threshold or mat
		if into < 0.14 and absf((x.get_center() - at).dot(side.abs())) + into * 0.5 > w * 0.5 - 0.1:
			continue # a skirting or rail on the wall the opening meets
		if into < 0.4 and x.size.y > 1.5:
			continue # a post or jamb at the side
		_fail("blocked", "decoration %s size %s is in the opening %s at %s" % [_v(b.get_center()), _v(b.size), o["name"], _v(at)])
	var bx := BoxShape3D.new()
	bx.size = sz
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bx
	q.collision_mask = PH.LAYER_WORLD | PH.LAYER_SHOTS
	q.transform.origin = zone.get_center()
	for h in space.intersect_shape(q, 12):
		var c := h["collider"] as Node3D
		if by_body.has(c.get_instance_id()):
			_fail("blocked", "%s %s stands in the opening %s at %s" % [
				PropLibrary.prop_name(props[by_body[c.get_instance_id()]][1]), _v(c.global_position), o["name"], _v(at)])


# ------------------------------------------------------------------ reach

## Floor heights under (x, z), top down.
func _floors(x: float, z: float, top: float) -> Array:
	var ys: Array = []
	var from_y := top
	for i in 7:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, -0.5, z), PH.LAYER_WORLD)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var y: float = (hit["position"] as Vector3).y
		if (hit["normal"] as Vector3).y > 0.6:
			ys.append(y)
		from_y = y - 0.03
		if from_y < 0.0:
			break
	return ys


func _check_reach() -> void:
	var half: float = d["half"]
	var n := int(half * 2.0 / CELL)
	var top := float(d["wall_h"]) + 1.0
	# cell -> standing heights
	var stand := {}
	for ix in n:
		for iz in n:
			var x := -half + (ix + 0.5) * CELL
			var z := -half + (iz + 0.5) * CELL
			var l := PackedFloat32Array()
			for y: float in _floors(x, z, top):
				if _fits(Vector3(x, y, z)):
					l.append(y)
			if not l.is_empty():
				stand[ix * n + iz] = l
	# walk from the hunter spawn: up a step, down any drop, no jumping
	var hs: Vector3 = d["hunter_spawn"]
	hs.y = 0.0 # spawns hang 1 m up; players drop to the floor
	var start := -1
	var best := INF
	for k: int in stand:
		var p := Vector3(-half + (k / n + 0.5) * CELL, (stand[k] as PackedFloat32Array)[0], -half + (k % n + 0.5) * CELL)
		for y: float in stand[k]:
			p.y = y
			var dd := p.distance_squared_to(hs)
			if dd < best:
				best = dd
				start = k
	var seen := {} # key * 8 + level -> true
	var todo := PackedInt64Array()
	var l0: PackedFloat32Array = stand[start]
	for i in l0.size():
		if absf(l0[i] - hs.y) < 0.6:
			seen[start * 8 + i] = true
			todo.append(start * 8 + i)
	var nb := [n, -n, 1, -1]
	# hops of two cells bridge the seam between a ramp and its landing; the body is 0.8 m wide, so
	# a hop can never cross a wall
	var hops := [n, -n, 1, -1, n * 2, -n * 2, 2, -2]
	while not todo.is_empty():
		var c := todo[todo.size() - 1]
		todo.remove_at(todo.size() - 1)
		var k := c / 8
		var y: float = (stand[k] as PackedFloat32Array)[c % 8]
		for dk: int in hops:
			var nk := k + dk
			if (absi(dk) <= 2 and nk / n != k / n) or not stand.has(nk):
				continue
			var l: PackedFloat32Array = stand[nk]
			for i in l.size():
				if l[i] > y + STEP + 0.03 or seen.has(nk * 8 + i):
					continue
				if l[i] < y - 0.4 and not _fits(Vector3(-half + (nk / n + 0.5) * CELL, y, -half + (nk % n + 0.5) * CELL)):
					continue # not a drop: something is in between
				seen[nk * 8 + i] = true
				todo.append(nk * 8 + i)
	if list_openings:
		print("  walk: %d standing cells, %d reached from %s" % [stand.size(), seen.size(), _v(hs)])
	# floor-level cells nobody reaches, grouped
	var lost := {}
	for k: int in stand:
		var l: PackedFloat32Array = stand[k]
		for i in l.size():
			if seen.has(k * 8 + i):
				continue
			for lv: float in levels:
				if absf(l[i] - lv) < 0.12:
					lost[k * 8 + i] = true
	if _on("reach"):
		while not lost.is_empty():
			var first: int = lost.keys()[0]
			lost.erase(first)
			var grp := [first]
			var sum := Vector3.ZERO
			var head := 0
			while head < grp.size():
				var c: int = grp[head]
				head += 1
				var k := c / 8
				sum += Vector3(-half + (k / n + 0.5) * CELL, (stand[k] as PackedFloat32Array)[c % 8], -half + (k % n + 0.5) * CELL)
				for dk: int in nb:
					for i in 8:
						if lost.has((k + dk) * 8 + i):
							lost.erase((k + dk) * 8 + i)
							grp.append((k + dk) * 8 + i)
			var area := grp.size() * CELL * CELL
			if area < 1.0: # a gap between furniture: a hunter sees into it and can jump in
				continue
			var mid := sum / grp.size()
			var k0: int = int(grp[0]) / 8
			var some := Vector3(-half + (k0 / n + 0.5) * CELL, mid.y, -half + (k0 % n + 0.5) * CELL)
			if absf(some.x) > half - 0.3 or absf(some.z) > half - 0.3:
				continue
			if some.y > 1.0 and _room(some) == str(d.get("outside_name", "Outside")):
				continue # a roof
			if bool(d.get("closed_outside", false)) and _room(some) == str(d.get("outside_name", "Outside")):
				continue # (1.33.0) the lawns round a house made for Zombies: only the dead walk there, over to the windows
			_fail("reach", "%.1f m2 of floor in %s around %s cannot be walked to" % [area, _room(some), _v(mid)])
	if _on("hidden"):
		_check_hidden(stand, seen, n, half)


## Spots a small prop fits on (0.25 m grid, standing on something, with a way in) that no hunter
## standing within 10 m can see and no hunter can get within 1.6 m of.
func _check_hidden(stand: Dictionary, seen: Dictionary, n: int, half: float) -> void:
	var hgrid := {}
	for c: int in seen:
		var k := c / 8
		if (k / n) % 4 != 0 or (k % n) % 4 != 0:
			continue
		var p := Vector3(-half + (k / n + 0.5) * CELL, (stand[k] as PackedFloat32Array)[c % 8], -half + (k % n + 0.5) * CELL)
		var g := Vector2i(floori(p.x / 2.5), floori(p.z / 2.5))
		if not hgrid.has(g):
			hgrid[g] = []
		(hgrid[g] as Array).append(p)
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.22, 0.25, 0.22)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bx
	q.collision_mask = PH.LAYER_WORLD
	var step := 0.25
	var cells := {}
	var m := int(half * 2.0 / step)
	for ix in m:
		for iz in m:
			var x := -half + (ix + 0.5) * step
			var z := -half + (iz + 0.5) * step
			var i := 0
			for y: float in _floors(x, z, float(d["wall_h"]) + 1.0):
				q.transform.origin = Vector3(x, y + 0.16, z)
				if space.intersect_shape(q, 1).is_empty():
					cells[Vector3i(ix, i, iz)] = Vector3(x, y, z)
				i += 1
	# the prop's own walk and jump from its spawn
	var ps: Vector3 = d["prop_spawn"]
	ps.y = 0.0
	var by := {}
	var first := Vector3i.ZERO
	var best := INF
	for c: Vector3i in cells:
		var key := Vector2i(c.x, c.z)
		if not by.has(key):
			by[key] = []
		(by[key] as Array).append(c)
		var dd := (cells[c] as Vector3).distance_squared_to(ps)
		if dd < best:
			best = dd
			first = c
	var got := {first: true}
	var todo: Array = [first]
	while not todo.is_empty():
		var c: Vector3i = todo.pop_back()
		var p: Vector3 = cells[c]
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			for nc: Vector3i in by.get(Vector2i(c.x, c.z) + dv, []):
				if got.has(nc):
					continue
				var t: Vector3 = cells[nc]
				if t.y > p.y + PH.JUMP_HEIGHT:
					continue
				var hy := maxf(p.y, t.y) + 0.14
				if not _los(Vector3(p.x, hy, p.z), Vector3(t.x, hy, t.z)) or not _los(Vector3(p.x, p.y + 0.14, p.z), Vector3(p.x, hy, p.z)) \
						or not _los(Vector3(t.x, t.y + 0.14, t.z), Vector3(t.x, hy, t.z)):
					continue
				got[nc] = true
				todo.append(nc)
	var bad: Array = []
	for c: Vector3i in got:
		var p: Vector3 = cells[c]
		var g := Vector2i(floori(p.x / 2.5), floori(p.z / 2.5))
		var ok := false
		for ring in 5:
			for gx in range(-ring, ring + 1):
				for gz in range(-ring, ring + 1):
					if maxi(absi(gx), absi(gz)) != ring or ok:
						continue
					for hp: Vector3 in hgrid.get(g + Vector2i(gx, gz), []):
						if _sees(hp, p):
							ok = true
							break
			if ok:
				break
		if not ok:
			bad.append(p)
	while not bad.is_empty():
		var grp: Array = [bad.pop_back()]
		var head := 0
		while head < grp.size():
			var p: Vector3 = grp[head]
			head += 1
			for i in range(bad.size() - 1, -1, -1):
				if (bad[i] as Vector3).distance_to(p) < 0.4:
					grp.append(bad[i])
					bad.remove_at(i)
		if (PH.Mode.ZOMBIES in d.get("modes", []) and (d.get("modes", []) as Array).size() == 1 and bool(d.get("closed_outside", false))
				and _room(grp[0]) == str(d.get("outside_name", "Outside"))):
			continue # (1.33.0) round a Zombies-only map: no props play there, and only the dead walk the outside (as "reach" above)
		if grp.size() >= 3: # 0.2 m2
			_fail("hidden", "a small prop can sit at %s (%s, %d cells) where no hunter can see it" % [_v(grp[0]), _room(grp[0]), grp.size()])


## A hunter standing at `hp` sees some part of a small prop (0.22 x 0.25 m) at `p`: from eye height,
## crouched, or at the top of a jump.
func _sees(hp: Vector3, p: Vector3) -> bool:
	for eye: float in [1.6, 2.5, 1.0]:
		for o: Vector3 in [Vector3(0, 0.22, 0), Vector3(0.09, 0.15, 0), Vector3(-0.09, 0.15, 0), Vector3(0, 0.15, 0.09), Vector3(0, 0.15, -0.09)]:
			if _los(hp + Vector3.UP * eye, p + o):
				return true
	return false


func _los(a: Vector3, b: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, PH.LAYER_WORLD)).is_empty()


# ------------------------------------------------------------------ props

## How deep box `s` at `xf` (base centred on the origin) sinks into an upright AABB, using the
## separating axes of both footprints. <= 0 means they do not touch.
static func _depth(xf: Transform3D, s: Vector3, b: AABB) -> float:
	return _depth2(xf, s, Transform3D(Basis(), Vector3(b.get_center().x, b.position.y, b.get_center().z)), b.size)


static func _depth2(xa: Transform3D, sa: Vector3, xb: Transform3D, sb: Vector3) -> float:
	var best := minf(xa.origin.y + sa.y, xb.origin.y + sb.y) - maxf(xa.origin.y, xb.origin.y)
	if best <= 0.0:
		return best
	var dlt := xb.origin - xa.origin
	for ax: Vector3 in [xa.basis.x, xa.basis.z, xb.basis.x, xb.basis.z]:
		var u := Vector3(ax.x, 0, ax.z).normalized()
		var ra := absf(u.dot(xa.basis.x)) * sa.x * 0.5 + absf(u.dot(xa.basis.z)) * sa.z * 0.5
		var rb := absf(u.dot(xb.basis.x)) * sb.x * 0.5 + absf(u.dot(xb.basis.z)) * sb.z * 0.5
		best = minf(best, ra + rb - absf(u.dot(dlt)))
		if best <= 0.0:
			return best
	return best


## Round props: their collision is a cylinder, so shrink the footprint to the inscribed square.
static func _foot(id: int) -> Vector3:
	var s := PropLibrary.size(id)
	if not (PropLibrary.shape(id) is BoxShape3D):
		s.x *= 0.75
		s.z *= 0.75
	return s


## Furniture other things belong under, on or in: a chair pushed under a table is not a mistake.
const HOLDS := ["School Desk", "Dining Table", "Picnic Table", "Coffee Table", "Workbench", "Bench", "Park Bench",
	"Shopping Cart", "Shopping Basket", "Rug", "Pallet Stack", "Bike Rack", "Couch", "Bed", "Bathtub", "Toy Chest",
	"Armchair", "Bookshelf", "Wheelbarrow", "Desk", "Kitchen Sink", "Sink"]
const WALL_SINK := 0.07 # m a prop may sink into a wall or block before it counts
const PROP_SINK := 0.12 # m two props may share


func _check_overlaps() -> void:
	var grid := {}
	for i in props.size():
		var p: Vector3 = (props[i][3] as Transform3D).origin
		var k := Vector2i(floori(p.x / 3.0), floori(p.z / 3.0))
		if not grid.has(k):
			grid[k] = []
		(grid[k] as Array).append(i)
	for i in props.size():
		var e: Array = props[i]
		var xf: Transform3D = e[3]
		var s := _foot(e[1])
		var nm := PropLibrary.prop_name(e[1])
		if _on("wall"):
			for so: Array in solids:
				if not bool(so[2]) or not bool(so[3]):
					continue # a bare collision box (the one round the parked car) is no wall
				var b: AABB = so[0]
				if not b.grow(2.5).has_point(xf.origin + Vector3.UP * minf(0.3, s.y * 0.5)):
					continue
				var dp := _depth(xf, s, b)
				if dp > WALL_SINK:
					_fail("wall", "%s %s (%s) is %.2f m inside the solid at %s size %s" % [
						nm, _v(xf.origin), _room(xf.origin), dp, _v(b.get_center()), _v(b.size)])
		if not _on("overlap"):
			continue
		var k := Vector2i(floori(xf.origin.x / 3.0), floori(xf.origin.z / 3.0))
		for gx in range(-1, 2):
			for gz in range(-1, 2):
				for j: int in grid.get(k + Vector2i(gx, gz), []):
					if j <= i:
						continue
					var o: Array = props[j]
					var on := PropLibrary.prop_name(o[1])
					if HOLDS.has(nm) or HOLDS.has(on):
						continue
					if nm == on and nm in ["Shopping Cart", "Shopping Basket", "Folding Chair"]:
						continue # nested
					var s2 := _foot(o[1])
					var dp := _depth2(xf, s, o[3], s2)
					if dp > minf(PROP_SINK, 0.45 * minf(minf(s.x, s.z), minf(s2.x, s2.z))):
						_fail("overlap", "%s %s and %s %s (%s) share %.2f m" % [nm, _v(xf.origin), on,
							_v((o[3] as Transform3D).origin), _room(xf.origin), dp])


## Something (a floor, furniture, another prop, a drawn shelf) must be right under the base.
func _check_float() -> void:
	for i in props.size():
		var e: Array = props[i]
		var n: Node3D = e[0]
		var xf: Transform3D = e[3]
		var s: Vector3 = e[4]
		var vis: Array = _vis_near(AABB(xf.origin - Vector3(s.x, 0.1, s.z), Vector3(s.x * 2.0, 0.2, s.z * 2.0)))
		var gaps: Array = []
		for o: Vector2 in [Vector2(0, 0), Vector2(0.35, 0.35), Vector2(-0.35, 0.35), Vector2(0.35, -0.35), Vector2(-0.35, -0.35)]:
			var p := xf * Vector3(o.x * s.x, 0.06, o.y * s.z)
			var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 5.0, PH.LAYER_WORLD | PH.LAYER_SHOTS, [(n as CollisionObject3D).get_rid()])
			q.hit_from_inside = true
			var h := space.intersect_ray(q)
			var g := 9.0 if h.is_empty() else p.y - (h["position"] as Vector3).y - 0.06
			for vi: int in vis:
				var b: AABB = visuals[vi][0]
				if p.x >= b.position.x and p.x <= b.end.x and p.z >= b.position.z and p.z <= b.end.z and b.position.y <= p.y:
					g = minf(g, maxf(p.y - 0.06 - b.end.y, 0.0))
			gaps.append(g)
		var low: float = gaps.min()
		var air := 0
		for g: float in gaps:
			if g > 0.08:
				air += 1
		if low > 0.05:
			_fail("float", "%s %s (%s) hangs %.2f m in the air" % [PropLibrary.prop_name(e[1]), _v(xf.origin), _room(xf.origin), low])
		elif air >= 3:
			_fail("float", "%s %s (%s) hangs over an edge (%d of 5 points)" % [PropLibrary.prop_name(e[1]), _v(xf.origin), _room(xf.origin), air])


# ------------------------------------------------------------------ windows, signs, loose pieces

## Glass must not have wall, boards or pictures over it.
func _check_windows() -> void:
	for w in d.get("windows", []):
		counts["windows"] += 1
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		var turned := absf(sin(deg_to_rad(float(w[2])))) > 0.5
		var k := 0 if turned else 2 # normal axis
		var u := 2 - k
		var sz := Vector3(s.x, s.y, 0.0)
		if turned:
			sz = Vector3(0.0, s.y, s.x)
		# Sample the pane from each side: how much of it has something opaque within 0.45 m.
		# One-sided glass (no hole behind it) only counts from its front, local +z.
		var front := Basis.from_euler(Vector3(0, deg_to_rad(float(w[2])), 0)).z[k]
		var two: bool = w.size() > 3 and ((w[3] is bool and bool(w[3])) or (w[3] is int and int(w[3]) >= 2)) \
			or bool(d.get("open_windows", false))
		for sd: float in [1.0, -1.0]:
			if not two and sd != signf(front):
				continue
			var zone := AABB(c - sz * 0.5, sz)
			zone.position[k] = c[k] + (0.02 if sd > 0 else -0.45)
			zone.size[k] = 0.43
			var near := _vis_near(zone)
			var hid := 0
			var worst := {}
			for a in 9:
				for b in 5:
					var p := c
					p[u] += (a / 8.0 - 0.5) * s.x * 0.86
					p.y += (b / 4.0 - 0.5) * s.y * 0.86
					for vi: int in near:
						if not bool(visuals[vi][1]):
							continue
						var bb: AABB = visuals[vi][0]
						if minf(bb.size[u], bb.size.y) < 0.16: # bars, frames, curtain rails
							continue
						if bb.size.y > bb.size[u] and bb.size[u] < 0.6:
							continue # curtains and shutters
						if p[u] > bb.position[u] and p[u] < bb.end[u] and p.y > bb.position.y and p.y < bb.end.y:
							hid += 1
							worst[vi] = int(worst.get(vi, 0)) + 1
							break
			if hid < 11: # a quarter of the pane
				continue
			var top := -1
			for vi: int in worst:
				if top < 0 or int(worst[vi]) > int(worst[top]):
					top = vi
			_fail("window", "%d%% of the window at %s is covered, mostly by the box at %s size %s" % [
				hid * 100 / 45, _v(c), _v(visuals[top][0].get_center()), _v(visuals[top][0].size)])
			break


func _check_signs() -> void:
	var font := ThemeDB.fallback_font
	var sg: Array = d.get("signs", [])
	for i in sg.size():
		counts["signs"] += 1
		var pos: Vector3 = sg[i][0]
		var text := str(sg[i][2])
		var width := float(sg[i][3])
		var face := Basis.from_euler(Vector3(0, deg_to_rad(float(sg[i][1])), 0)).z
		# the label really drawn (MapBuilder._sign shrinks long text)
		var lab: Label3D = null
		for c in map.get_children():
			if c.get_child_count() > 2 and (c as Node3D).position.distance_to(pos) < 0.01:
				for g in c.get_children():
					if g is Label3D and (g as Label3D).text == text and (g as Label3D).position.z > 0.0:
						lab = g
		if lab == null:
			continue
		var used: Font = lab.font if lab.font else font # the letters that are really on it
		var tw := used.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.font_size).x * lab.pixel_size
		if tw > width + 0.02:
			_fail("sign", "\"%s\" at %s: the text is %.2f m wide on a %.2f m board" % [text, _v(pos), tw, width])
		# anything opaque within 25 cm in front of the board, or crossing it
		var k := 0 if absf(face.x) > 0.5 else 2
		var u := 2 - k
		var half := Vector3.ZERO
		half[u] = minf(tw, width) * 0.5
		half.y = 0.14
		var zone := AABB(pos - half, half * 2.0)
		var f0: float = pos[k] + face[k] * (lab.position.z + 0.002)
		var f1: float = pos[k] + face[k] * 0.3
		zone.position[k] = minf(f0, f1)
		zone.size[k] = absf(f1 - f0)
		var cover := 0.0
		var by := ""
		for vi: int in _vis_near(zone):
			var bb: AABB = visuals[vi][0]
			if not bool(visuals[vi][1]) or str(visuals[vi][2]) == "cord":
				continue
			var x := bb.intersection(zone)
			var part: float = x.size[u] * x.size.y / maxf(zone.size[u] * zone.size.y, 0.001)
			if part > cover:
				cover = part
				by = "the box at %s size %s" % [_v(bb.get_center()), _v(bb.size)]
		if cover > 0.12:
			_fail("sign", "\"%s\" at %s is %d%% covered by %s" % [text, _v(pos), int(cover * 100), by])


## True for a floor finish laid wall to wall: one may serve two rooms and run under the partition between
## them. A rug or a mat has at least one edge out on the floor.
func _room_finish(b: AABB, slabs: Array) -> bool:
	for k: int in [0, 2]:
		for edge: float in [b.position[k], b.end[k]]:
			var hits := 0
			for i in 5:
				var p := b.get_center()
				p[k] = edge
				p[2 - k] = b.position[2 - k] + b.size[2 - k] * (0.1 + 0.2 * i)
				p.y = 0.8
				var at_edge := false
				for sl: Array in slabs:
					if int(sl[1]) == k and (sl[0] as AABB).grow(0.2).has_point(p):
						at_edge = true
						break
				hits += 1 if at_edge else 0
			if hits < 3:
				return false
	return true


## Decoration that pokes out of the far side of a wall or a floor slab, or touches nothing.
func _check_boxes() -> void:
	var slabs: Array = []
	for s: Array in solids:
		var b: AABB = s[0]
		if not bool(s[2]):
			continue
		for k in 3:
			if b.size[k] <= 0.65 and b.size[(k + 1) % 3] >= 1.0 and b.size[(k + 2) % 3] >= 1.0:
				slabs.append([b, k])
				break
	for i in visuals.size():
		var tag := str(visuals[i][2])
		if tag == "solid":
			continue
		var b: AABB = visuals[i][0]
		if _on("through"):
			var flat := b.size.y < 0.09 and b.end.y < 0.15 and b.size.x * b.size.z < 60.0 and minf(b.size.x, b.size.z) > 0.2
			for sl: Array in slabs:
				var w: AABB = sl[0]
				var k: int = sl[1]
				if not w.intersects(b):
					continue
				if tag == "cord":
					if k != 1 or b.end.y < w.end.y + 0.05 or b.position.y > w.position.y:
						continue
				elif flat and k != 1 and tag == "box":
					var out := 0.35 # m it shows on each side of the wall
					if b.position[k] > w.position[k] - out or b.end[k] < w.end[k] + out:
						continue
					if w.intersection(b).size[2 - k] < 0.3 or w.size.y < 1.5 or _room_finish(b, slabs):
						continue
				else:
					continue
				_fail("through", "the %s at %s size %s (%s) runs through the wall or floor at %s size %s" % [
					"lamp cord" if tag == "cord" else "floor piece", _v(b.get_center()), _v(b.size),
					_room(Vector3(b.get_center().x, b.position.y, b.get_center().z)), _v(w.get_center()), _v(w.size)])
				break
		if _on("loose") and tag == "cord" and b.size.x < 0.04:
			var up := b.grow(0.02) # a lamp cord ends at a ceiling, a beam or a roof
			up.position.y = b.end.y - 0.05
			up.size.y = 0.3
			var hung := false
			for vi: int in _vis_near(up):
				hung = hung or vi != i
			if not hung:
				_fail("loose", "the lamp cord at %s ends in the air at y %.2f (%s)" % [_v(b.get_center()), b.end.y, _room(b.get_center())])
			continue
		if _on("loose"):
			var half: float = d["half"]
			var c := b.get_center()
			if absf(c.x) > half or absf(c.z) > half or b.position.y > float(d["wall_h"]) or b.position.y < 0.06:
				continue
			if maxf(b.size.x, maxf(b.size.y, b.size.z)) < 0.2:
				continue # flower heads and lamp bulbs: they sit in foliage, which is not measured here
			var g := b.grow(0.16 if b.end.y > float(d["wall_h"]) - 0.4 else 0.06) # flush ceiling lamps
			var held := false
			for vi: int in _vis_near(g):
				if vi != i:
					held = true
					break
			if not held:
				for s: Array in solids:
					if (s[0] as AABB).intersects(g):
						held = true
						break
			if not held: # a screen or light standing proud of a prop
				for e: Array in props:
					var t: Transform3D = e[3]
					if t.origin.distance_squared_to(c) < 9.0 and _depth(t, e[4], g) > 0.0:
						held = true
						break
			if not held:
				_fail("loose", "the box at %s size %s (%s) touches nothing" % [_v(c), _v(b.size), _room(c)])


# ------------------------------------------------------------------ self-test

## Breaks a good map on purpose, one way per kind, and checks that each one is caught: a checker
## that silently stops checking is worse than none.
func _self_test() -> void:
	await _load_map(1)
	_check_map()
	var clean := fails
	testing = true
	var wood := Color(0.5, 0.4, 0.3)
	var put := func(nm: String, at: Vector3) -> void: MapBuilder._decoy(map, PropLibrary.id_of(nm), at, 0.0, 90000)
	put.call("Potted Plant", Vector3(-14.0, 0, -7.0)) # door + blocked: the copy room door
	MapBuilder._solid(map, Vector3(-21.0, 1.15, -18.0), Vector3(1.4, 2.3, 0.2), wood) # reach: HR office shut off
	for w: Array in [[Vector3(0, 1.1, 5.0), Vector3(3.0, 2.2, 0.1)], [Vector3(-1.5, 1.1, 6.5), Vector3(0.1, 2.2, 3.0)],
			[Vector3(1.5, 1.1, 6.5), Vector3(0.1, 2.2, 3.0)], [Vector3(-0.25, 1.1, 8.0), Vector3(2.5, 2.2, 0.1)],
			[Vector3(0.95, 1.1, 6.8), Vector3(0.1, 2.2, 2.4)]]: # hidden: a den behind a 0.5 m passage with a bend
		MapBuilder._solid(map, w[0], w[1], wood)
	put.call("Small Box", Vector3(-13.85, 0, -9.0)) # wall
	put.call("Crate", Vector3(0.0, 0, -14.5)) # overlap
	put.call("Crate", Vector3(0.3, 0, -14.5))
	put.call("Crate", Vector3(10.8, 1.2, 8.0)) # float
	MapBuilder._visual_box(map, Vector3(-10.0, 3.15, 23.55), Vector3(2.6, 0.85, 0.05), wood) # window
	MapBuilder._visual_box(map, Vector3(-8.0, 2.72, 9.7), Vector3(0.6, 0.6, 0.05), wood) # sign: LOUNGE
	MapBuilder._visual_box(map, Vector3(-14.0, 1.5, 8.8), Vector3(1.0, 0.1, 0.1), wood) # through
	MapBuilder._visual_box(map, Vector3(3.0, 1.8, 8.2), Vector3(0.3, 0.3, 0.3), wood) # loose
	for i in 3:
		await physics_frame
	_collect()
	_check_map()
	var missed: Array = []
	for k in ["door", "blocked", "reach", "hidden", "wall", "overlap", "float", "window", "sign", "through", "loose"]:
		if caught.has(k):
			print("  %s: %s" % [k, caught[k]])
		else:
			missed.append(k)
	if clean == 0 and missed.is_empty():
		print("[PH] map check self-test: OK (%d kinds of mistake put in, all caught)" % caught.size())
	else:
		print("[PH] map check self-test: FAIL (%d mistakes before the test, missed: %s)" % [clean, ", ".join(missed)])
	quit(0 if clean == 0 and missed.is_empty() else 1)
