class_name ClutterShuffle
extends RefCounted
## Rooms change a little every round (1.32.0): about a third of the small and middle-sized things in each room trade places
## with another of about the same size in the same room. Walls, shelves and big furniture stay where everybody knows them, so
## knowing the map still counts, but a room has to be looked at again. One number from the server (Game.clutter_seed) says
## how, so every PC moves the same things the same way, on Low, Medium and High alike; nothing is built again for it.
##
## Safe by being picky: only things that stand on their own (nothing on them, not on another fake) and only with one whose
## footprint is nearly the same (each side at most SIDE_MORE longer), facing the same way. And only where it has the room: it may
## not reach further into a shelf above, a wall or a thing beside it than the one it replaces did (`_room_for`), so a cone never
## ends up through the shelf a bin stood under. tools/map_check.gd --shuffle=N checks a draw as a round would see it.

const SHARE := 0.33 # of the things that may move, this many do (in pairs)
const MOST_SIDE := 1.3 # m: a thing with a longer side is furniture and stays
const MOST_TALL := 1.5 # m
const SIDE_MORE := 0.12 # m a side may be longer than the one it replaces
const SIDE_SHARE := 0.25 # ...or this share of it, whichever is less
const ON_TOP := 0.08 # m: what stands this close above another's top stands on it
const GIVE := 0.02 # m it may reach further into something than the one it replaces did
const CELL := 3.0 # m: the grid that finds what is near a spot


## After the map is built (every peer): where each fake stands at home, and which of them may move.
static func note(map: Node3D, map_id: int) -> void:
	var rooms: Array = MapBuilder.defs()[clampi(map_id, 0, MapBuilder.count() - 1)].get("room_names", [])
	var all: Array = []
	for c in map.get_children():
		if c is StaticBody3D and c.is_in_group("decoy") and c.has_meta("prop_id") and c.name.begins_with("Decoy"):
			all.append(c)
	var homes: Array = [] # [node, home transform, room index, size, footprint (round things count 3/4 wide, as the map checker does)]
	for b: StaticBody3D in all:
		var id := int(b.get_meta("prop_id"))
		var s := PropLibrary.size(id)
		var f := s if PropLibrary.shape(id) is BoxShape3D else Vector3(s.x * 0.75, s.y, s.z * 0.75)
		homes.append([b, b.transform, _room_of(rooms, b.position + Vector3.UP * 0.2), s, f])
	var movable: Array = []
	for h: Array in homes:
		var s: Vector3 = h[3]
		if h[2] < 0 or maxf(s.x, s.z) > MOST_SIDE or s.y > MOST_TALL:
			continue
		if _stacked(h, homes):
			continue
		movable.append(h)
	var near := {} # cell -> homes reaching into it
	for h: Array in homes:
		_file(near, (h[1] as Transform3D).origin, h[3], h)
	var solids := {} # cell -> [box base transform, size] of every collision box that is not a fake
	_solids(map, Transform3D.IDENTITY, solids)
	map.set_meta("clutter_homes", homes)
	map.set_meta("clutter_movable", movable)
	map.set_meta("clutter_near", near)
	map.set_meta("clutter_solids", solids)


## Every peer, when a round begins: everything home, then this round's swaps. Returns how many things moved.
static func apply(map: Node3D, seed_: int) -> int:
	if map == null or not map.has_meta("clutter_homes"):
		return 0
	for h: Array in map.get_meta("clutter_homes"):
		if is_instance_valid(h[0]):
			(h[0] as Node3D).transform = h[1]
	if seed_ == 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var by_room := {}
	for h: Array in map.get_meta("clutter_movable"):
		if is_instance_valid(h[0]):
			(by_room.get_or_add(int(h[2]), []) as Array).append(h)
	var moved := 0
	var gone := {} # node -> home: what moved this round (no longer where the grid has it)
	var rooms := by_room.keys()
	rooms.sort()
	for r: int in rooms:
		var list: Array = by_room[r]
		_shuffle(list, rng)
		var want := roundi(list.size() * SHARE)
		var used := {}
		for i in list.size():
			if used.size() >= want:
				break
			var a: Array = list[i]
			if used.has(i):
				continue
			for j in range(i + 1, list.size()):
				var b: Array = list[j]
				if used.has(j) or int(a[0].get_meta("prop_id")) == int(b[0].get_meta("prop_id")):
					continue
				if not (_fits(a[3], b[3]) and _fits(b[3], a[3])):
					continue
				if not (_room_for(map, a, b, gone) and _room_for(map, b, a, gone)):
					continue
				var ta: Transform3D = a[1]
				var tb: Transform3D = b[1]
				(a[0] as Node3D).transform = Transform3D(tb.basis, tb.origin)
				(b[0] as Node3D).transform = Transform3D(ta.basis, ta.origin)
				used[i] = true
				used[j] = true
				gone[a[0]] = a
				gone[b[0]] = b
				moved += 2
				break
	return moved


## `new` fits where `old` stood (the same way round), and is not much taller (it would hide what the other did not).
static func _fits(new: Vector3, old: Vector3) -> bool:
	return new.x <= old.x + minf(SIDE_MORE, old.x * SIDE_SHARE) and new.z <= old.z + minf(SIDE_MORE, old.z * SIDE_SHARE) \
		and new.y <= old.y + minf(SIDE_MORE, old.y * SIDE_SHARE)


## `new` may stand where `old` stands now: it reaches no further into anything near (a shelf above, a wall, the things beside
## it where they stand now) than `old` does there.
static func _room_for(map: Node3D, new: Array, old: Array, gone: Dictionary) -> bool:
	var at: Transform3D = old[1]
	var ns: Vector3 = new[4]
	var os: Vector3 = old[4]
	var near: Dictionary = map.get_meta("clutter_near")
	var solids: Dictionary = map.get_meta("clutter_solids")
	var seen := {}
	var r := Vector3(ns.x + ns.z, 0, ns.x + ns.z) * 0.5
	var lo := _cell(at.origin - r)
	var hi := _cell(at.origin + r)
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var k := Vector2i(x, z)
			for o: Array in near.get(k, []):
				if o == new or o == old or seen.has(o[0]) or gone.has(o[0]) or not is_instance_valid(o[0]):
					continue
				seen[o[0]] = true
				if _depth(at, ns, o[1], o[4]) > _depth(at, os, o[1], o[4]) + GIVE:
					return false
			for b: Array in solids.get(k, []):
				if _depth(at, ns, b[0], b[1]) > _depth(at, os, b[0], b[1]) + GIVE:
					return false
	for o: Array in gone.values(): # (where they stand now)
		var ot: Transform3D = (o[0] as Node3D).transform
		if ot.origin.distance_to(at.origin) < 3.0 and _depth(at, ns, ot, o[4]) > _depth(at, os, ot, o[4]) + GIVE:
			return false
	return true


## How far two boxes standing on their base (`a` of size `sa`, turned about the up axis only) reach into each other: 0 apart.
static func _depth(a: Transform3D, sa: Vector3, b: Transform3D, sb: Vector3) -> float:
	var best := minf(a.origin.y + sa.y, b.origin.y + sb.y) - maxf(a.origin.y, b.origin.y)
	if best <= 0.0:
		return 0.0
	var ca := Vector2(a.origin.x, a.origin.z)
	var cb := Vector2(b.origin.x, b.origin.z)
	var ua := Vector2(a.basis.x.x, a.basis.x.z).normalized()
	var va := Vector2(a.basis.z.x, a.basis.z.z).normalized()
	var ub := Vector2(b.basis.x.x, b.basis.x.z).normalized()
	var vb := Vector2(b.basis.z.x, b.basis.z.z).normalized()
	for ax: Vector2 in [ua, va, ub, vb]:
		var ra := absf(ax.dot(ua)) * sa.x * 0.5 + absf(ax.dot(va)) * sa.z * 0.5
		var rb := absf(ax.dot(ub)) * sb.x * 0.5 + absf(ax.dot(vb)) * sb.z * 0.5
		var o := ra + rb - absf((cb - ca).dot(ax))
		if o <= 0.0:
			return 0.0
		best = minf(best, o)
	return best


## Every collision box of the map that is not a fake (walls, shelves, counters, the goods on the shelves), by grid cell, as
## [transform of the middle of its base, size]. Turned boxes keep their turn about the up axis; tilted ones count as their bounds.
static func _solids(n: Node, xf: Transform3D, out: Dictionary) -> void:
	for c in n.get_children():
		if c.is_in_group("decoy"):
			continue
		var cx := xf * (c as Node3D).transform if c is Node3D else xf
		if c is CollisionShape3D and n is StaticBody3D:
			var sh: Shape3D = (c as CollisionShape3D).shape
			var size := Vector3.ZERO
			if sh is BoxShape3D:
				size = (sh as BoxShape3D).size
			elif sh is CylinderShape3D:
				var cy := sh as CylinderShape3D
				size = Vector3(cy.radius * 2.0, cy.height, cy.radius * 2.0)
			else:
				continue
			var t := cx
			if absf(t.basis.y.normalized().y) < 0.999: # tilted: its bounds
				var bb := t * AABB(size * -0.5, size)
				t = Transform3D(Basis.IDENTITY, bb.get_center() - Vector3(0, bb.size.y * 0.5, 0))
				size = bb.size
			else:
				var sc := t.basis.get_scale()
				size *= sc
				t = Transform3D(t.basis.orthonormalized(), t.origin - t.basis.y.normalized() * size.y * 0.5)
			_file(out, t.origin, size, [t, size])
		elif c.get_child_count() > 0:
			_solids(c, cx, out)


## Files `what` under every grid cell a thing of `size` standing at `at` (turned any way) may reach.
static func _file(grid: Dictionary, at: Vector3, size: Vector3, what: Array) -> void:
	var r := Vector3(size.x + size.z, 0, size.x + size.z) * 0.5
	var lo := _cell(at - r)
	var hi := _cell(at + r)
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			(grid.get_or_add(Vector2i(x, z), []) as Array).append(what)


static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


## Something stands on it, or it stands on another fake: it stays.
static func _stacked(h: Array, homes: Array) -> bool:
	var at: Vector3 = (h[1] as Transform3D).origin
	var s: Vector3 = h[3]
	var reach := maxf(s.x, s.z) * 0.6
	for o: Array in homes:
		if o == h:
			continue
		var ot: Vector3 = (o[1] as Transform3D).origin
		var os: Vector3 = o[3]
		var flat := Vector2(ot.x - at.x, ot.z - at.z).length()
		if absf(ot.y - (at.y + s.y)) < ON_TOP and flat < reach + maxf(os.x, os.z) * 0.3: # o stands on h
			return true
		if absf(at.y - (ot.y + os.y)) < ON_TOP and flat < maxf(os.x, os.z) * 0.6 + reach * 0.3: # h stands on o
			return true
	return false


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


static func _room_of(rooms: Array, at: Vector3) -> int:
	for i in rooms.size():
		var r: Array = rooms[i]
		if at.y >= float(r[2]) and at.y <= float(r[3]) and (r[0] as Rect2).has_point(Vector2(at.x, at.z)):
			return i
	return -1
