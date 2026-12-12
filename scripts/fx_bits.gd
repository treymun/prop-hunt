class_name FxBits
extends Node3D
## Loose pieces for show only (1.22.0): prop fragments, splinters, spent cases, dropped magazines. They
## fall, bounce off the map and shrink away. They never touch players or shots (no collision bodies at
## all, just one short ray each while moving), so nobody can be blocked by or mistake them for a prop.

const CAPS := [40, 90, 170] # most pieces at once on Low / Medium / High

# one row per piece: [node, velocity, spin axis, spin speed, life left, radius, bounce, resting]
var _bits: Array = []


static func of(game: Node) -> FxBits:
	var n := game.get_node_or_null("FxBits") as FxBits
	if n == null:
		n = FxBits.new()
		n.name = "FxBits"
		game.add_child(n)
	return n


func add(node: Node3D, at: Transform3D, vel: Vector3, life: float, radius := 0.03, bounce := 0.35, spin := 9.0) -> void:
	var cap: int = CAPS[Materials.quality()]
	while _bits.size() >= cap:
		var old: Array = _bits.pop_front()
		if is_instance_valid(old[0]):
			old[0].queue_free()
	var size := node.scale
	add_child(node)
	node.global_transform = at.scaled_local(size)
	var axis := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
	_bits.append([node, vel, axis if axis.length() > 0.5 else Vector3.UP, spin * randf_range(0.5, 1.3), life, radius, bounce, false])


func clear() -> void:
	for b in _bits:
		if is_instance_valid(b[0]):
			b[0].queue_free()
	_bits.clear()


func _physics_process(delta: float) -> void:
	if _bits.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = PH.LAYER_WORLD
	var keep: Array = []
	for b: Array in _bits:
		if not is_instance_valid(b[0]):
			continue
		var n: Node3D = b[0]
		b[4] -= delta
		if b[4] <= 0.0:
			n.queue_free()
			continue
		if b[4] < 0.35:
			n.scale = n.scale * maxf(1.0 - delta * 7.0, 0.05)
		if not b[7]:
			var v: Vector3 = b[1]
			v.y -= 9.8 * delta
			var from := n.global_position
			var to := from + v * delta
			q.from = from
			q.to = to + v.normalized() * float(b[5])
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var nrm: Vector3 = hit["normal"]
				to = hit["position"] + nrm * float(b[5])
				v = v.bounce(nrm) * float(b[6])
				v.x *= 0.8
				v.z *= 0.8
				b[3] *= 0.5
				if nrm.y > 0.6 and v.length() < 0.7:
					b[7] = true
			n.global_position = to
			n.global_basis = Basis(b[2], float(b[3]) * delta) * n.global_basis
			b[1] = v
		keep.append(b)
	_bits = keep
