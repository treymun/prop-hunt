class_name BreakFallback
## Pieces for a prop that has none of its own yet (no assets/breaks/<name>.res: a new prop): three or four planes cut its skin on a worker
## thread, and every piece of skin gets a thickness and edges. Decent, not more: run tools/bake_breaks.py for the real thing.

# what it is made of (PropFeel.material) -> [row of PropBreak.STUFF, what the edges show, what the back shows (layers of insides.png)]
const LOOKS := {"wood": [0, 1, 1], "metal": [1, 2, 3], "plastic": [4, 7, 7], "ceramic": [6, 6, 6], "glass": [8, 15, 15], "paper": [9, 8, 8],
	"cloth": [11, 4, 4], "plant": [14, 11, 11]}

static var _tasks := {} # Kit's prop id -> WorkerThreadPool task
static var _cut := {} # prop id -> the finished pieces, written by the task


static func start(k: PropBreak.Kit, src: Array) -> void:
	if _tasks.has(k.id):
		return
	var id := k.id
	var size := PropLibrary.size(id)
	var look: Array = LOOKS.get(PropFeel.material(id), LOOKS["plastic"])
	var tint := PropFeel.bit_color(id) if int(look[1]) in [7, 11] else Color.WHITE
	var done: Array = []
	_cut[id] = done
	_tasks[id] = WorkerThreadPool.add_task(func() -> void: done.append(pieces(id, src, size, look, tint)), false, "prop pieces")


static func finish(k: PropBreak.Kit) -> BreakData:
	if not _tasks.has(k.id):
		return null
	WorkerThreadPool.wait_for_task_completion(_tasks[k.id])
	_tasks.erase(k.id)
	var rows: Array = _cut[k.id][0]
	_cut.erase(k.id)
	return build(rows, PropFeel.bit_color(k.id))


## Threads still cutting must finish before the game goes away.
static func shutdown() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[id])
	_tasks.clear()
	_cut.clear()


## `rows` from pieces() as a BreakData; tone = the colour of its crumbs.
static func build(rows: Array, tone: Color) -> BreakData:
	var d := BreakData.new()
	d.mesh = ArrayMesh.new()
	for row: Dictionary in rows:
		if row.has("centre"):
			d.centre.append(row["centre"])
			d.reach.append(row["reach"])
			d.mass.append(row["mass"])
			d.spread.append(float(row["reach"]) * 0.5)
			d.stuff.append(row["stuff"])
			d.tone.append(tone)
			d.points.append_array(row["points"])
			d.bow_turn.append(Vector4(0, 0, 0, 1))
			d.bow_shape.append(Vector4(1, 1, 0, 0))
		else:
			BreakData.add_surface(d.mesh, row["arrays"])
			d.mesh.surface_set_name(d.mesh.get_surface_count() - 1, str(row["surface"]))
	return d


## Worker thread: cuts `src` (Fx._collect) and gives back one row per piece, then one per surface.
static func pieces(id: int, src: Array, size: Vector3, look: Array, tint: Color) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + id
	var c := Vector3(0, size.y * 0.5, 0)
	var planes: Array[Plane] = []
	for n: Vector3 in [Vector3(1, 0.25, 0.3), Vector3(0.2, 0.2, 1), Vector3(0.15, 1, -0.2)]:
		var jit := Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.25, 0.25), rng.randf_range(-0.35, 0.35))
		var off := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
		planes.append(Plane((n + jit).normalized(), c + size * off))
	if maxf(size.y, maxf(size.x, size.z)) > 1.2: # big props get one more cut across their long side
		var along := Vector3(0.1, 1, 0.1)
		if size.y < maxf(size.x, size.z):
			along = Vector3(1, 0.1, 0.1) if size.x > size.z else Vector3(0.1, 0.1, 1)
		planes.append(Plane(along.normalized(), c + size * along * 0.27))
	var skins: Array = [] # per piece: [corners: [place, normal, uv] three by three, surface of each triangle]
	for i in 1 << planes.size():
		skins.append([[], PackedInt32Array()])
	for s in src.size():
		var a: Array = src[s][0]
		var xf: Transform3D = src[s][1]
		var v: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var nb := xf.basis.inverse().transposed()
		var nrm := PackedVector3Array()
		if a[Mesh.ARRAY_NORMAL] != null:
			nrm = a[Mesh.ARRAY_NORMAL]
		var uv := PackedVector2Array()
		if a[Mesh.ARRAY_TEX_UV] != null:
			uv = a[Mesh.ARRAY_TEX_UV]
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		for t in range(0, idx.size() - 2, 3):
			var face := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
			if face.length_squared() < 1e-14:
				continue
			var poly: Array = []
			for j in 3:
				var i := idx[t + j]
				poly.append([v[i], (nb * nrm[i]).normalized() if not nrm.is_empty() else face.normalized(), uv[i] if not uv.is_empty() else Vector2.ZERO])
			_share_out(poly, planes, 0, 0, s, skins)
	var wall := clampf(minf(size.x, minf(size.y, size.z)) * 0.02, 0.002, 0.012)
	var surf := {} # surface -> [places, normals, uvs, colours, piece, index]
	var out: Array = []
	for skin: Array in skins:
		if (skin[0] as Array).size() >= 3:
			out.append(_piece(skin[0], skin[1], wall, look, tint, out.size(), surf))
	for s: int in surf:
		var b: Array = surf[s]
		out.append({"surface": s, "arrays": BreakData.surface(b[0], b[1], b[2], b[3], b[4], b[5])})
	return out


## Cuts a flat face along the planes; every bit goes to the piece it lies in.
static func _share_out(poly: Array, planes: Array[Plane], from: int, key: int, surface: int, skins: Array) -> void:
	for pi in range(from, planes.size()):
		var plane := planes[pi]
		var over: Array = []
		var under: Array = []
		for i in poly.size():
			var a: Array = poly[i]
			var b: Array = poly[(i + 1) % poly.size()]
			var da := plane.distance_to(a[0])
			var db := plane.distance_to(b[0])
			(over if da > 0.0 else under).append(a)
			if (da > 0.0) != (db > 0.0):
				# always worked out from the same end, so both neighbours get the very same corner
				var turned: bool = (b[0] as Vector3) < (a[0] as Vector3)
				var t := db / (db - da) if turned else da / (da - db)
				var p: Array = b if turned else a
				var q: Array = a if turned else b
				var m := [(p[0] as Vector3).lerp(q[0], t), (p[1] as Vector3).lerp(q[1], t).normalized(), (p[2] as Vector2).lerp(q[2], t)]
				over.append(m)
				under.append(m)
		if over.size() >= 3 and under.size() >= 3:
			_share_out(over, planes, pi + 1, key | (1 << pi), surface, skins)
			poly = under
		elif over.size() >= 3:
			key |= 1 << pi
	for i in range(1, poly.size() - 1):
		(skins[key][0] as Array).append_array([poly[0], poly[i], poly[i + 1]])
		skins[key][1] = _with(skins[key][1], surface)


static func _with(a: PackedInt32Array, x: int) -> PackedInt32Array:
	a.append(x)
	return a


## One piece of skin becomes a plate: the skin, its back `wall` further in, and a rim along every open edge.
static func _piece(corners: Array, of: PackedInt32Array, wall: float, look: Array, tint: Color, number: int, surf: Dictionary) -> Dictionary:
	var at := {} # place -> number
	var places := PackedVector3Array()
	var inward := PackedVector3Array()
	var num := PackedInt32Array()
	for row: Array in corners:
		var key := ((row[0] as Vector3) * 20000.0).round()
		if not at.has(key):
			at[key] = places.size()
			places.append(row[0])
			inward.append(Vector3.ZERO)
		num.append(at[key])
	var edges := {} # Vector2i(from, to) -> triangle
	for t in range(0, num.size(), 3):
		var face := (places[num[t + 2]] - places[num[t]]).cross(places[num[t + 1]] - places[num[t]])
		for j in 3:
			inward[num[t + j]] -= face
			var e := Vector2i(num[t + j], num[t + (j + 1) % 3])
			edges[e] = int(edges.get(e, 0)) + 1
	var lo := places[0]
	var hi := places[0]
	for p in places:
		lo = lo.min(p)
		hi = hi.max(p)
	var mid := (lo + hi) * 0.5
	var back := PackedVector3Array()
	for i in places.size():
		back.append(places[i] + inward[i].normalized() * wall)
	var area := 0.0
	var edge_color := Color(tint, float(look[1]) / 255.0)
	var wall_color := Color(tint, float(look[2]) / 255.0)
	for t in range(0, num.size(), 3):
		var s := of[t / 3]
		if not surf.has(s):
			surf[s] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), PackedInt32Array()]
		var b: Array = surf[s]
		var face := (places[num[t + 2]] - places[num[t]]).cross(places[num[t + 1]] - places[num[t]])
		area += face.length() * 0.5
		var first: int = (b[0] as PackedVector3Array).size()
		for j in 3:
			var row: Array = corners[t + j]
			_corner(b, row[0] - mid, row[1], row[2], Color(1, 1, 1, 0), number)
		_index(b, [first, first + 1, first + 2])
		first += 3
		var n := -face.normalized()
		for j in 3:
			var p := back[num[t + j]]
			_corner(b, p - mid, n, _flat(p, n) / 3.2, wall_color, number)
		_index(b, [first, first + 2, first + 1])
	for e: Vector2i in edges:
		var lone: int = int(edges[e]) - int(edges.get(Vector2i(e.y, e.x), 0))
		for k in lone:
			var b: Array = surf[of[0]]
			var first: int = (b[0] as PackedVector3Array).size()
			var quad := [places[e.x], places[e.y], back[e.y], back[e.x]]
			var n := ((quad[1] as Vector3) - (quad[0] as Vector3)).cross((quad[2] as Vector3) - (quad[0] as Vector3)).normalized()
			for p: Vector3 in quad:
				_corner(b, p - mid, n, _flat(p, n) / 3.2, edge_color, number)
			_index(b, [first, first + 2, first + 1, first, first + 3, first + 2])
	var points := PackedVector3Array()
	var reach := 0.0
	for i in 8: # the corner furthest out each way
		var way := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var best := places[0]
		for p in places:
			if p.dot(way) > best.dot(way):
				best = p
		points.append(best - mid)
		reach = maxf(reach, (best - mid).length())
	return {"centre": mid, "reach": reach, "mass": maxf(area * wall * 800.0, 0.01), "stuff": int(look[0]), "points": points}


# (not `as Packed...Array`: that would add to a copy)
static func _corner(b: Array, p: Vector3, n: Vector3, uv: Vector2, c: Color, number: int) -> void:
	b[0].append(p)
	b[1].append(n)
	b[2].append(uv)
	b[3].append(c)
	b[4].append(number)


static func _index(b: Array, i: Array) -> void:
	for x: int in i:
		b[5].append(x)


static func _flat(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	return Vector2(p.z, p.y) if a.x > a.y and a.x > a.z else (Vector2(p.x, p.z) if a.y > a.z else Vector2(p.x, p.y))
