extends SceneTree
## Makes assets/hit_grids.res: for every prop, which small cells of its box really hold something (HitShape,
## 1.27.0). Run it after adding a prop or changing a model, then tools/hit_shape_check.gd:
##   godot --headless --path . -s tools/hit_shape_build.gd

const CELL_MIN := 0.012
const CELL_MAX := 0.04
const CELLS := 40.0 # along the longest side, between those two

var _jobs: Array = []
var _done: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	for id in PropLibrary.count():
		_jobs.append([id, PropLibrary.size(id), triangles(PropLibrary.make_visual(id))])
	_done.resize(_jobs.size())
	var task := WorkerThreadPool.add_group_task(_one, _jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := HitGrids.new()
	var bytes := 0
	for i in _jobs.size():
		var pname := PropLibrary.prop_name(_jobs[i][0])
		if (_done[i] as Array).is_empty():
			print("[PH] hit grids: %s has no picture, it keeps its block" % pname)
			continue
		out.grids[pname] = _done[i]
		bytes += (_done[i][3] as PackedByteArray).size()
	var err := ResourceSaver.save(out, HitShape.FILE, ResourceSaver.FLAG_COMPRESS)
	print("[PH] hit grids: %d props, %d KB before packing, %.1f s, save %s" % [out.grids.size(), bytes / 1024,
		(Time.get_ticks_msec() - t0) / 1000.0, error_string(err)])
	quit(0 if err == OK else 1)


## Every triangle of a picture, in its own space (three points each).
static func triangles(vis: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	_gather(vis, Transform3D.IDENTITY, out)
	vis.free()
	return out


static func _gather(n: Node, at: Transform3D, out: PackedVector3Array) -> void:
	var here := at * (n as Node3D).transform if n is Node3D else at
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append_array(here * (n as MeshInstance3D).mesh.get_faces())
	for c in n.get_children():
		_gather(c, here, out)


func _one(i: int) -> void:
	_done[i] = make(_jobs[i][1], _jobs[i][2])


static func make(size: Vector3, tris: PackedVector3Array) -> Array:
	if tris.is_empty():
		return []
	var cell := clampf(maxf(size.x, maxf(size.y, size.z)) / CELLS, CELL_MIN, CELL_MAX)
	var n := Vector3i(maxi(ceili(size.x / cell), 2), maxi(ceili(size.y / cell), 2), maxi(ceili(size.z / cell), 2))
	var per := Vector3(n) / size
	var move := Vector3(size.x * 0.5, 0, size.z * 0.5)
	var total := n.x * n.y * n.z
	var full := PackedByteArray()
	full.resize(total)
	for i in range(0, tris.size(), 3): # the skin: points all over each triangle, closer than a cell
		var a := (tris[i] + move) * per
		var ab := (tris[i + 1] + move) * per - a
		var ac := (tris[i + 2] + move) * per - a
		var steps := maxi(ceili(maxf(ab.length(), maxf(ac.length(), (ac - ab).length())) * 1.7), 1)
		for u in steps + 1:
			for v in steps + 1 - u:
				var p := a + ab * (float(u) / steps) + ac * (float(v) / steps)
				var x := clampi(floori(p.x), 0, n.x - 1)
				var y := clampi(floori(p.y), 0, n.y - 1)
				var z := clampi(floori(p.z), 0, n.z - 1)
				full[x + n.x * (z + n.z * y)] = 1
	# What no way leads to from outside is inside.
	var todo := PackedInt32Array()
	for x in n.x:
		for y in n.y:
			for z in n.z:
				if x == 0 or y == 0 or z == 0 or x == n.x - 1 or y == n.y - 1 or z == n.z - 1:
					var k := x + n.x * (z + n.z * y)
					if full[k] == 0:
						full[k] = 2
						todo.append(k)
	var layer := n.x * n.z
	while not todo.is_empty():
		var k := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		var x := k % n.x
		var z := (k / n.x) % n.z
		var y := k / layer
		if x > 0 and full[k - 1] == 0:
			full[k - 1] = 2
			todo.append(k - 1)
		if x < n.x - 1 and full[k + 1] == 0:
			full[k + 1] = 2
			todo.append(k + 1)
		if z > 0 and full[k - n.x] == 0:
			full[k - n.x] = 2
			todo.append(k - n.x)
		if z < n.z - 1 and full[k + n.x] == 0:
			full[k + n.x] = 2
			todo.append(k + n.x)
		if y > 0 and full[k - layer] == 0:
			full[k - layer] = 2
			todo.append(k - layer)
		if y < n.y - 1 and full[k + layer] == 0:
			full[k + layer] = 2
			todo.append(k + layer)
	var bits := PackedByteArray()
	bits.resize((total + 7) >> 3)
	for k in total:
		if full[k] != 2:
			bits[k >> 3] |= 1 << (k & 7)
	return [n.x, n.y, n.z, bits, _aim(n, size, full)]


## The spot with the most prop around it, seen from the side, and near the middle.
static func _aim(n: Vector3i, size: Vector3, full: PackedByteArray) -> Vector3:
	var best := -INF
	var at := Vector3(0, size.y * 0.5, 0)
	var cell := size / Vector3(n)
	var r := Vector3i(maxi(n.x / 10, 1), maxi(n.y / 10, 1), maxi(n.z / 10, 1))
	for y in range(0, n.y, maxi(n.y / 14, 1)):
		for z in range(0, n.z, maxi(n.z / 14, 1)):
			for x in range(0, n.x, maxi(n.x / 14, 1)):
				if full[x + n.x * (z + n.z * y)] == 2:
					continue
				var got := 0
				var of := 0
				for dy: int in [-r.y, 0, r.y]:
					for dz: int in [-r.z, 0, r.z]:
						for dx: int in [-r.x, 0, r.x]:
							of += 1
							var q := Vector3i(x + dx, y + dy, z + dz)
							if q.x >= 0 and q.y >= 0 and q.z >= 0 and q.x < n.x and q.y < n.y and q.z < n.z \
									and full[q.x + n.x * (q.z + n.z * q.y)] != 2:
								got += 1
				var p := (Vector3(x, y, z) + Vector3.ONE * 0.5) * cell - Vector3(size.x * 0.5, 0, size.z * 0.5)
				var off := (p - Vector3(0, size.y * 0.5, 0)) / size
				var score := float(got) / of - off.length() * 0.7
				if score > best:
					best = score
					at = p
	return at
