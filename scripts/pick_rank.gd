class_name PickRank
## Which of the things around a prop player they mean (1.26.0): the sums behind PropPick, without a player or a
## screen, so that tools/pick_check.gd can measure them. The server uses `seen` for its own check.

const CONE := 5.0 # degrees beside the crosshair a thing may be and still be picked
const WHEEL_CONE := 13.0 # and for the wheel
const DOT_CONE := 30.0 # and for a dot
const MOST_TESTS := 50 # things looked at for a clear line, at most, each time
const KIND_TESTS := 8 # and of one kind
const EASE := 2.6 # degrees of head start for a thing that looks tiny
const EASE_UNDER := 8.0 # degrees across: from here on smaller counts as tiny


static func id_of(n: Node) -> int:
	return int(n.get_meta("prop_id", n.get_meta("look_id", -1)))


## Everything that can be copied: the fake props and clones, and the stock and dressing that looks like one of them.
## A look-alike of a kind with no fake on this map stays scenery (the cars, the lamps of the park).
static func sources(tree: SceneTree) -> Array[Node]:
	var out := tree.get_nodes_in_group("decoy")
	var kinds := {}
	for n in out:
		kinds[id_of(n)] = true
	for n in tree.get_nodes_in_group("lookalike"):
		if kinds.has(id_of(n)):
			out.append(n)
	return out


## All of them, ready for the sums: [node, prop id, half its size, how long that half is].
static func list_all(tree: SceneTree) -> Array:
	var out := []
	for n in sources(tree):
		var id := id_of(n)
		if n is Node3D and id >= 0:
			var half := PropLibrary.size(id) * 0.5
			out.append([n, id, half, half.length()])
	return out


## Those within reach (and a little more: the player walks on).
static func near(all: Array, eye: Vector3, reach_m: float) -> Array:
	var out := []
	for e: Array in all:
		if is_instance_valid(e[0]) and (e[0] as Node3D).global_position.distance_to(eye) < reach_m + float(e[3]) + 1.0:
			out.append(e)
	return out


## The things that can be seen from here within `cone` degrees of the crosshair, the best of each kind, best first:
## [node, prop id, how good (less is better), degrees off the crosshair, half its size, the point of it that shows].
static func rank(space: PhysicsDirectSpaceState3D, cam: Transform3D, eyes: Array[Vector3], from: Array, cone: float,
		min_depth: float, reach_m: float, own: Array[RID], keep: Node3D = null) -> Array:
	var inv := cam.affine_inverse()
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.origin - cam.basis.z * min_depth,
		cam.origin - cam.basis.z * reach_m, PH.LAYER_WORLD | PH.LAYER_SHOTS, own))
	var direct: Object = null if hit.is_empty() else hit["collider"]
	var found := []
	for e: Array in from:
		if not is_instance_valid(e[0]):
			continue
		var n: Node3D = e[0]
		var half: Vector3 = e[2]
		var to_cam := inv * n.global_transform
		var mid := to_cam * Vector3(0, half.y, 0)
		if -mid.z < min_depth or mid.length() - minf(half.x, half.z) > reach_m:
			continue
		if rad_to_deg(atan2(Vector2(mid.x, mid.y).length(), -mid.z) - asin(minf(float(e[3]) / mid.length(), 1.0))) > cone:
			continue # (most of them: not worth the corners)
		# its outline on the screen, as a box round the corners
		var lo := Vector2(INF, INF)
		var hi := -lo
		for i in 8:
			var c := to_cam * Vector3(half.x if i & 1 else -half.x, half.y * 2.0 if i & 2 else 0.0, half.z if i & 4 else -half.z)
			var s := Vector2(c.x, c.y) / maxf(-c.z, 0.15)
			lo = lo.min(s)
			hi = hi.max(s)
		var gap := Vector2(maxf(maxf(lo.x, -hi.x), 0.0), maxf(maxf(lo.y, -hi.y), 0.0))
		var off := rad_to_deg(atan(gap.length()))
		if off > cone:
			continue
		var wide := rad_to_deg(atan((hi - lo).length() * 0.5)) * 2.0
		var mid_off := (Vector2(mid.x, mid.y) / -mid.z).length() / maxf((hi - lo).length() * 0.5, 0.01)
		var worth := off + 0.35 * minf(mid_off, 2.0) + 0.03 * mid.length()
		worth += 0.0 if n == direct else 0.6
		worth -= EASE * clampf(1.0 - wide / EASE_UNDER, 0.0, 1.0)
		worth -= 0.25 if n == keep else 0.0 # (no flicker between two that are as good)
		found.append([n, e[1], worth, off, half])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var out := []
	var have := {}
	var tries := {}
	var tested := 0
	for e: Array in found:
		if have.has(e[1]): # (one of each kind: on a shelf of tins nobody needs the other fifty)
			continue
		var t: int = tries.get(e[1], 0)
		if e[0] != direct and (t >= KIND_TESTS or tested >= MOST_TESTS): # (the ones behind a wall)
			continue
		tries[e[1]] = t + 1
		tested += 1
		var at := seen_at(space, eyes, e[0], e[4], PH.LAYER_WORLD | PH.LAYER_SHOTS, own)
		if e[0] == direct and not at.is_finite():
			at = hit["position"]
		if at.is_finite():
			e.append(at)
			out.append(e)
			have[e[1]] = true
	return out


## Everything within `cone` degrees of the middle of the screen, the nearest to it first: [entry, degrees]. Not
## checked for what can be seen.
static func around(cam: Transform3D, from: Array, cone: float, min_depth: float, reach_m: float, most: int) -> Array:
	var inv := cam.affine_inverse()
	var out := []
	for e: Array in from:
		if not is_instance_valid(e[0]):
			continue
		var mid: Vector3 = inv * ((e[0] as Node3D).global_position + Vector3(0, e[2].y, 0))
		if -mid.z < min_depth or mid.length() > reach_m:
			continue
		var off := rad_to_deg(atan2(Vector2(mid.x, mid.y).length(), -mid.z))
		if off < cone:
			out.append([e, off])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out.slice(0, most)


static func seen(space: PhysicsDirectSpaceState3D, eyes: Array[Vector3], n: Node3D, half: Vector3, mask: int, own: Array[RID]) -> bool:
	return seen_at(space, eyes, n, half, mask, own).is_finite()


## The first point of it with a clear line from one of these eyes: its middle, its top, or one of its sides (or INF).
static func seen_at(space: PhysicsDirectSpaceState3D, eyes: Array[Vector3], n: Node3D, half: Vector3, mask: int, own: Array[RID]) -> Vector3:
	var at := n.global_position
	for eye in eyes:
		var side := (at - eye).cross(Vector3.UP).normalized() * minf(half.x, half.z) * 0.7
		var up := Vector3.UP * half.y
		for aim: Vector3 in [at + up, at + up * 1.8, at + up + side, at + up - side]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, aim, mask, own))
			if hit.is_empty() or hit["collider"] == n:
				return aim
	return Vector3.INF
