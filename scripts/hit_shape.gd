class_name HitShape
extends RefCounted
## Bullets against what a prop looks like (1.27.0). To walking, every prop is still one plain block: the maps
## are built around that. Until 1.26.0 bullets used the same block, so a shot between the legs of a folding
## chair hit it. Now a shot that enters the block goes on through a fine grid of what is really there (cells
## of 1 to 4 cm), and flies on if it meets nothing. Fakes, look-alikes, copies and players all use the same
## grid, so a shot never tells them apart.
##
## assets/hit_grids.res is made by tools/hit_shape_build.gd: run it after adding or changing a prop, then
## tools/hit_shape_check.gd (smoke HB). A prop without a grid falls back to its block.

const FILE := "res://assets/hit_grids.res"
const MOST := 40 # blocks one shot may pass through

static var _by_id := {}
static var _grids: HitGrids


## The grid of prop `id`: [nx, ny, nz, bits, aim], or [] without one.
static func grid(id: int) -> Array:
	if _by_id.has(id):
		return _by_id[id]
	if _grids == null:
		_grids = load(FILE) as HitGrids if ResourceLoader.exists(FILE) else HitGrids.new()
	var g: Array = _grids.grids.get(PropLibrary.prop_name(id), []) if id >= 0 else []
	_by_id[id] = g
	return g


## Which prop a collider is to a bullet; -1 = not one (the map, a person).
static func form_of(c: Object) -> int:
	if c is CharacterBody3D:
		return c.current_form()
	if c is Node and ((c as Node).has_meta("prop_id") or (c as Node).has_meta("look_id")):
		return int(c.get_meta("prop_id", c.get_meta("look_id", -1)))
	return -1


## Where the prop's floor point is and how it is turned.
static func place_of(c: Node3D) -> Transform3D:
	if c is CharacterBody3D:
		return Transform3D(Basis(Vector3.UP, c.collision.rotation.y), c.global_position)
	return c.global_transform


## Somewhere solid near the middle of the prop, from its floor point (not turned): what to aim at.
static func aim(id: int) -> Vector3:
	var g := grid(id)
	return g[4] if not g.is_empty() else Vector3(0, PropLibrary.size(id).y * 0.5, 0)


## The same in the world, for a player, a fake or a look-alike.
static func aim_at(c: Node3D) -> Vector3:
	var id := form_of(c)
	return place_of(c) * aim(id) if id >= 0 else c.global_position + Vector3.UP * 1.1


## A ray (unit dir) against prop `id` standing at `xf`: [distance, normal], or [] = it passes.
static func ray(id: int, xf: Transform3D, from: Vector3, dir: Vector3) -> Array:
	var g := grid(id)
	if g.is_empty():
		var s := PropLibrary.size(id)
		var d := LagComp.ray_shape(from, dir, xf * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0)), PropLibrary.shape(id))
		return [d, -dir] if d >= 0.0 else []
	var n := Vector3i(g[0], g[1], g[2])
	var bits: PackedByteArray = g[3]
	var size := PropLibrary.size(id)
	var cell := size / Vector3(n)
	var inv := xf.affine_inverse()
	var o := (inv * from + Vector3(size.x * 0.5, 0, size.z * 0.5)) / cell
	var v := (inv.basis * dir) / cell # in cells per metre: t stays in metres
	var t0 := 0.0
	var t1 := INF
	var axis := -1
	for i in 3:
		if absf(v[i]) < 1e-7:
			if o[i] < 0.0 or o[i] > n[i]:
				return []
			continue
		var a := -o[i] / v[i]
		var b := (n[i] - o[i]) / v[i]
		if minf(a, b) > t0:
			t0 = minf(a, b)
			axis = i
		t1 = minf(t1, maxf(a, b))
	if t0 >= t1:
		return []
	var p := o + v * (t0 + 1e-5)
	var at := Vector3i(clampi(floori(p.x), 0, n.x - 1), clampi(floori(p.y), 0, n.y - 1), clampi(floori(p.z), 0, n.z - 1))
	var step := Vector3i(signi(int(signf(v.x))), signi(int(signf(v.y))), signi(int(signf(v.z))))
	var next := Vector3(INF, INF, INF)
	var each := Vector3(INF, INF, INF)
	for i in 3:
		if absf(v[i]) >= 1e-7:
			each[i] = 1.0 / absf(v[i])
			next[i] = ((at[i] + (1 if step[i] > 0 else 0)) - o[i]) / v[i]
	var t := t0
	while true:
		var k := at.x + n.x * (at.z + n.z * at.y)
		if bits[k >> 3] & (1 << (k & 7)):
			var out := -dir
			if axis >= 0:
				var local := Vector3.ZERO
				local[axis] = -signf(v[axis])
				out = (xf.basis * local).normalized()
			return [t, out]
		axis = 0 if next.x <= next.y and next.x <= next.z else (1 if next.y <= next.z else 2)
		t = next[axis]
		next[axis] += each[axis]
		at[axis] += step[axis]
		if at[axis] < 0 or at[axis] >= n[axis]:
			return []
	return []


## intersect_ray, but props are what they look like. Same result.
static func cast(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, mask: int, exclude: Array[RID] = []) -> Dictionary:
	var dir := (to - from).normalized()
	var ex := exclude.duplicate()
	var best := {}
	var best_d := from.distance_to(to)
	for i in MOST:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask, ex))
		if hit.is_empty():
			return best
		var d := from.distance_to(hit["position"])
		if d >= best_d: # (a block entered later can still hold the nearer thing: blocks overlap)
			return best
		var id := form_of(hit["collider"])
		if id < 0:
			return hit
		var r := ray(id, place_of(hit["collider"]), from, dir)
		if not r.is_empty() and float(r[0]) < best_d:
			best_d = r[0]
			hit["position"] = from + dir * best_d
			hit["normal"] = r[1]
			best = hit
		ex.append(hit["rid"])
	return best
