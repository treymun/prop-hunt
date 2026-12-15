extends SceneTree
## Gameplay audit of every map (prop hunt balance), using the real built map and physics:
##  - per room: decoys, prop types, how many types have 3+ copies to blend in with, size mix,
##    walkable area, decoy density and how open the sightlines are at hunter eye height;
##  - reachability on a 0.5 m grid for a crouching hunter and for the smallest prop shape;
##  - "pockets": spots a small prop can reach that no hunter can stand near or see.
##   godot --headless --path . -s tools/hunt_audit.gd -- [--maps=0,1] [--out=C:/x/audit.txt]

const CELL := 0.5
const HUNTER_R := 0.4
const HUNTER_H := 1.1 # crouched: the most generous hunter reach
const JUMP := 1.3 # 1.54 m apex; keep a margin for clearing a ledge
const STEP := 0.35
const EYE := 1.5

var space: PhysicsDirectSpaceState3D
var hunter_shape := CapsuleShape3D.new()
var prop_shape := BoxShape3D.new()
var lines := PackedStringArray()
var climbs: Array = []
var ascii_rect := Rect2()


func _initialize() -> void:
	hunter_shape.radius = HUNTER_R
	hunter_shape.height = HUNTER_H
	prop_shape.size = Vector3(0.2, 0.25, 0.2)
	_run.call_deferred()


func _say(s: String) -> void:
	print(s)
	lines.append(s)


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.has("ascii"):
		var v := str(args["ascii"]).split(",")
		ascii_rect = Rect2(float(v[0]), float(v[1]), float(v[2]) - float(v[0]), float(v[3]) - float(v[1]))
	var maps: Array = []
	for s in str(args.get("maps", "0,1,2,3,4,5")).split(","):
		maps.append(int(s))
	for m: int in maps:
		var holder := Node3D.new()
		get_root().add_child(holder)
		var map := MapBuilder.build(holder, m)
		for i in 3:
			await physics_frame
		space = get_root().get_world_3d().direct_space_state
		_audit(m, map)
		holder.free()
		await process_frame
	if args.has("out"):
		var f := FileAccess.open(str(args["out"]), FileAccess.WRITE)
		f.store_string("\n".join(lines))
	quit()


# ------------------------------------------------------------------ grid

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


func _fits(shape: Shape3D, at: Vector3, h: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.5 + 0.06, 0))
	q.collision_mask = PH.LAYER_WORLD
	return space.intersect_shape(q, 1).is_empty()


func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, PH.LAYER_WORLD)
	return space.intersect_ray(q).is_empty()


## Nodes: key "ix,iz,k" -> Vector3 position on a walkable surface. Edges: 8 neighbours, walk up
## STEP, jump up JUMP, drop any height; the straight line between must be clear.
func _graph(d: Dictionary, shape: Shape3D, h: float) -> Dictionary:
	var half: float = d["half"]
	var top := float(d["wall_h"]) + 6.0
	var nodes := {}
	var by_cell := {}
	var n := int(half * 2.0 / CELL)
	for ix in n:
		for iz in n:
			var x := -half + (float(ix) + 0.5) * CELL
			var z := -half + (float(iz) + 0.5) * CELL
			var list: Array = []
			for y: float in _surfaces(x, z, top):
				var p := Vector3(x, y, z)
				if _fits(shape, p, h):
					list.append(p)
			if not list.is_empty():
				by_cell[Vector2i(ix, iz)] = list
	return by_cell


var parent := {}
func _reach(by_cell: Dictionary, start: Vector3, lift: float) -> Dictionary:
	parent.clear()
	# BFS from the node nearest the start point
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
	var dirs: Array = []
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx != 0 or dz != 0:
				dirs.append(Vector2i(dx, dz)) # 2-cell hops: jumping onto a deck over its edge
	var head := 0
	while head < queue.size():
		var cur: Array = queue[head]
		head += 1
		var c: Vector2i = cur[0]
		var p: Vector3 = (by_cell[c] as Array)[int(cur[1])]
		for dv: Vector2i in dirs:
			var nc: Vector2i = c + dv
			if not by_cell.has(nc):
				continue
			var list: Array = by_cell[nc]
			for k in list.size():
				var key := Vector3i(nc.x, nc.y, k)
				if seen.has(key):
					continue
				var q: Vector3 = list[k]
				var dy := q.y - p.y
				if dy > JUMP:
					continue
				var hy := maxf(p.y, q.y) + lift
				if not _clear(Vector3(p.x, hy, p.z), Vector3(q.x, hy, q.z)):
					continue
				# the climb (or drop) itself needs headroom: up at the start, down at the end
				if q.y > p.y + 0.05 and not _clear(Vector3(p.x, p.y + 0.05, p.z), Vector3(p.x, hy, p.z)):
					continue
				if q.y < p.y - 0.05 and not _clear(Vector3(q.x, hy, q.z), Vector3(q.x, q.y + 0.05, q.z)):
					continue
				seen[key] = true
				parent[key] = [c, int(cur[1]), p]
				queue.append([nc, k])
				if q.y > 3.8 and p.y < 3.8 and climbs.size() < 8:
					climbs.append("%s -> %s" % [str(p.snapped(Vector3(0.1, 0.1, 0.1))), str(q.snapped(Vector3(0.1, 0.1, 0.1)))])
	return seen


# ------------------------------------------------------------------ audit

func _audit(m: int, map: Node3D) -> void:
	var d: Dictionary = MapBuilder.defs()[m]
	var t0 := Time.get_ticks_msec()
	var hunter_cells := _graph(d, hunter_shape, HUNTER_H)
	var hs: Vector3 = d["hunter_spawn"]
	var ps: Vector3 = d["prop_spawn"]
	var hunter_seen := _reach(hunter_cells, hs, 0.5)
	_trace(d, hunter_cells, hunter_seen)
	_edge(d, hunter_cells, hunter_seen, "hunter")
	var ps2: Vector3 = d["prop_spawn"]
	var prop_cells := _graph(d, prop_shape, 0.25)
	climbs.clear()
	var prop_seen := _reach(prop_cells, ps, 0.12)
	for c in climbs:
		_say("  prop climbs above 3.8 m: " + str(c))
	if ascii_rect.size.x > 0.0:
		_ascii(d, hunter_cells, hunter_seen, prop_cells, prop_seen)
	# hunter-reachable positions
	var hunter_pts: Array = []
	for key: Vector3i in hunter_seen:
		hunter_pts.append((hunter_cells[Vector2i(key.x, key.y)] as Array)[key.z])
	var prop_pts: Array = []
	for key: Vector3i in prop_seen:
		prop_pts.append((prop_cells[Vector2i(key.x, key.y)] as Array)[key.z])
	# spatial hash of hunter points for nearby lookups
	var hgrid := {}
	for p: Vector3 in hunter_pts:
		var hk := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
		if not hgrid.has(hk):
			hgrid[hk] = []
		(hgrid[hk] as Array).append(p)
	# prop reaches a spot that no hunter can see from within 9 m
	var pockets: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for p: Vector3 in prop_pts:
		var near: Array = []
		var ck := Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				for hp: Vector3 in hgrid.get(ck + Vector2i(dx, dz), []):
					if hp.distance_to(p) < 9.0:
						near.append(hp)
		var seen_by := false
		if not near.is_empty():
			for i in mini(40, near.size()):
				var hp: Vector3 = near[rng.randi() % near.size()] if near.size() > 40 else near[i]
				if _clear(hp + Vector3(0, EYE, 0), p + Vector3(0, 0.15, 0)):
					seen_by = true
					break
		if not seen_by:
			pockets.append(p)
	# cluster pockets (cells within 1 m)
	var clusters: Array = [] # [centre sum, count, min y, max y]
	for p: Vector3 in pockets:
		var joined := false
		for c: Array in clusters:
			if ((c[0] as Vector3) / float(c[1])).distance_to(p) < 1.5:
				c[0] = (c[0] as Vector3) + p
				c[1] = int(c[1]) + 1
				joined = true
				break
		if not joined:
			clusters.append([p, 1])
	# ---- rooms
	var rooms := {}
	for n in map.get_children():
		if not n.is_in_group("decoy"):
			continue
		var id := int(n.get_meta("prop_id"))
		var pos: Vector3 = (n as Node3D).position
		var rn := MapBuilder.room_at(m, pos + Vector3(0, 0.3, 0))
		if not rooms.has(rn):
			rooms[rn] = {"ids": {}, "n": 0, "vol": [0, 0, 0, 0], "walk": 0, "pwalk": 0, "sight": 0.0, "sight_n": 0}
		var r: Dictionary = rooms[rn]
		r["n"] = int(r["n"]) + 1
		(r["ids"] as Dictionary)[id] = int((r["ids"] as Dictionary).get(id, 0)) + 1
		var s := PropLibrary.size(id)
		var v := s.x * s.y * s.z
		var cls := 0 if v < 0.03 else (1 if v < 0.15 else (2 if v < 0.6 else 3))
		(r["vol"] as Array)[cls] = int((r["vol"] as Array)[cls]) + 1
	var sample := 0
	for p: Vector3 in hunter_pts:
		var rn := MapBuilder.room_at(m, p + Vector3(0, 0.5, 0))
		if not rooms.has(rn):
			rooms[rn] = {"ids": {}, "n": 0, "vol": [0, 0, 0, 0], "walk": 0, "pwalk": 0, "sight": 0.0, "sight_n": 0}
		var r: Dictionary = rooms[rn]
		r["walk"] = int(r["walk"]) + 1
		sample += 1
		if sample % 7 == 0:
			var eye := p + Vector3(0, EYE, 0)
			var tot := 0.0
			for k in 12:
				var a := TAU * float(k) / 12.0
				var to := eye + Vector3(cos(a), -0.35, sin(a)).normalized() * 25.0
				var q := PhysicsRayQueryParameters3D.create(eye, to, PH.LAYER_WORLD)
				var hit := space.intersect_ray(q)
				tot += 25.0 if hit.is_empty() else eye.distance_to(hit["position"])
			r["sight"] = float(r["sight"]) + tot / 12.0
			r["sight_n"] = int(r["sight_n"]) + 1
	for p: Vector3 in prop_pts:
		var rn := MapBuilder.room_at(m, p + Vector3(0, 0.5, 0))
		if not rooms.has(rn):
			rooms[rn] = {"ids": {}, "n": 0, "vol": [0, 0, 0, 0], "walk": 0, "pwalk": 0, "sight": 0.0, "sight_n": 0}
		rooms[rn]["pwalk"] = int(rooms[rn]["pwalk"]) + 1
	# decoys a hunter cannot get within 2.5 m of (a prop copying them is out of reach)
	var far_decoys := 0
	for n in map.get_children():
		if n.is_in_group("decoy"):
			var dp: Vector3 = (n as Node3D).position
			var close := false
			var ck2 := Vector2i(floori(dp.x / 4.0), floori(dp.z / 4.0))
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					for hp: Vector3 in hgrid.get(ck2 + Vector2i(dx, dz), []):
						if hp.distance_to(dp) < 2.5:
							close = true
			if not close:
				far_decoys += 1
				_say("  out-of-reach decoy %s at %s (%s)" % [PropLibrary.prop_name(int(n.get_meta("prop_id"))), str(dp.snapped(Vector3(0.1, 0.1, 0.1))), MapBuilder.room_at(m, dp + Vector3(0, 0.3, 0))])
	var total := 0
	for rn in rooms:
		total += int(rooms[rn]["n"])
	_say("=== map %d %s: %d decoys, hunter walkable %.0f m2, prop-reachable %.0f m2, %d hidden pocket cells in %d clusters (%.1fs)" % [
		m, d["name"], total, hunter_pts.size() * CELL * CELL, prop_pts.size() * CELL * CELL, pockets.size(), clusters.size(),
		(Time.get_ticks_msec() - t0) / 1000.0])
	_say("  room                     decoys types 3+copies  tiny/small/med/large  walk m2  per10m2  sight m  prop m2")
	for rn in rooms:
		var r: Dictionary = rooms[rn]
		var ids: Dictionary = r["ids"]
		var common := 0
		for id in ids:
			if int(ids[id]) >= 3:
				common += 1
		var walk := float(r["walk"]) * CELL * CELL
		var vol: Array = r["vol"]
		_say("  %-24s %6d %5d %9d  %4d/%d/%d/%d %13.0f %8.2f %8.1f %8.0f" % [rn, int(r["n"]), ids.size(), common,
			vol[0], vol[1], vol[2], vol[3], walk, float(r["n"]) / maxf(walk, 1.0) * 10.0,
			float(r["sight"]) / maxf(float(r["sight_n"]), 1.0), float(r["pwalk"]) * CELL * CELL])
	clusters.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	for c in clusters.slice(0, 12):
		var cp: Vector3 = (c[0] as Vector3) / float(c[1])
		_say("  pocket %3d cells at %s (%s)" % [int(c[1]), str(cp.snapped(Vector3(0.1, 0.1, 0.1))), MapBuilder.room_at(m, cp + Vector3(0, 0.3, 0))])


## Top-down map of a rect (--ascii=x0,z0,x1,z1): H hunter can stand, p only a small prop can,
## . floor nobody reaches, # nothing walkable. Rows are z (top = x0..x1 left to right).
func _ascii(d: Dictionary, hc: Dictionary, hs: Dictionary, pc: Dictionary, pss: Dictionary) -> void:
	var half: float = d["half"]
	var ix0 := int((ascii_rect.position.x + half) / CELL)
	var ix1 := int((ascii_rect.end.x + half) / CELL)
	var iz0 := int((ascii_rect.position.y + half) / CELL)
	var iz1 := int((ascii_rect.end.y + half) / CELL)
	for iz in range(iz0, iz1 + 1):
		var row := "  z%6.2f " % (-half + (iz + 0.5) * CELL)
		for ix in range(ix0, ix1 + 1):
			var c := Vector2i(ix, iz)
			var ch := "#"
			if hc.has(c) or pc.has(c):
				ch = "."
			for k in 4:
				if pss.has(Vector3i(ix, iz, k)) and pc.has(c) and (pc[c] as Array)[k].y < 0.6:
					ch = "p"
			for k in 4:
				if hs.has(Vector3i(ix, iz, k)) and hc.has(c):
					ch = "R" if (hc[c] as Array)[k].y > 1.0 else "H"
				if false:
					ch = "H"
			row += ch
		_say(row)
	_say("  x from %.2f, %.1f m per char" % [-half + (ix0 + 0.5) * CELL, CELL])


func _trace(d: Dictionary, hc: Dictionary, seen: Dictionary) -> void:
	var half: float = d["half"]
	var ix := int((0.0 + half) / CELL)
	var iz := int((-25.0 + half) / CELL)
	var key := Vector3i(ix, iz, 0)
	if not seen.has(key):
		print("TRACE: not reached")
		return
	var steps := 0
	while parent.has(key) and steps < 400:
		var pr: Array = parent[key]
		var q: Vector3 = (hc[Vector2i(key.x, key.y)] as Array)[key.z]
		print("TRACE ", q.snapped(Vector3(0.01, 0.01, 0.01)))
		var c: Vector2i = pr[0]
		key = Vector3i(c.x, c.y, int(pr[1]))
		steps += 1


func _edge(d: Dictionary, hc: Dictionary, seen: Dictionary, who: String) -> void:
	var half: float = d["half"]
	var hits := 0
	var sample := ""
	for key: Vector3i in seen:
		var q: Vector3 = (hc[Vector2i(key.x, key.y)] as Array)[key.z]
		if q.y > 2.0 and (absf(q.x) > half - 0.6 or absf(q.z) > half - 0.6):
			hits += 1
			if sample == "":
				sample = str(q.snapped(Vector3(0.1, 0.1, 0.1)))
				var k2 := key
				var n2 := 0
				var prev_y := -99.0
				while parent.has(k2) and n2 < 600:
					var pr: Array = parent[k2]
					var pp: Vector3 = (hc[Vector2i(k2.x, k2.y)] as Array)[k2.z]
					if absf(pp.y - prev_y) > 0.2:
						print("  EDGEPATH ", pp.snapped(Vector3(0.01, 0.01, 0.01)))
					prev_y = pp.y
					var c2: Vector2i = pr[0]
					k2 = Vector3i(c2.x, c2.y, int(pr[1]))
					n2 += 1
	print("EDGE %s: %d raised cells on the map edge %s" % [who, hits, sample])
