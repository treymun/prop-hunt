class_name FxBits
extends Node3D
## Loose pieces for show only (1.22.0): prop fragments, splinters, spent cases, dropped magazines. They
## fall, bounce off the map and shrink away. They never touch players or shots (no collision bodies at
## all, just one short ray each while moving), so nobody can be blocked by or mistake them for a prop.

const CAPS := [40, 90, 170] # most pieces at once on Low / Medium / High

# one row per piece: [node, velocity, spin axis, spin speed, life left, radius, bounce, resting, lies flat (a
# gun: 0 = not that kind, 1 = in the air, 2 = on its way down onto its side)]
var _bits: Array = []


static func of(game: Node) -> FxBits:
	var n := game.get_node_or_null("FxBits") as FxBits
	if n == null:
		n = FxBits.new()
		n.name = "FxBits"
		game.add_child(n)
	return n


func add(node: Node3D, at: Transform3D, vel: Vector3, life: float, radius := 0.03, bounce := 0.35, spin := 9.0, flat := false) -> void:
	var cap: int = CAPS[Materials.quality()]
	while _bits.size() >= cap:
		var old: Array = _bits.pop_front()
		if is_instance_valid(old[0]):
			old[0].queue_free()
	var size := node.scale
	if radius < 0.045 and not flat: # (nobody sees the shadow of an empty shell, but every lamp near it was drawn anew for it)
		for g: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false) + ([node] if node is GeometryInstance3D else []):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_transform = at.scaled_local(size)
	var axis := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
	_bits.append([node, vel, axis if axis.length() > 0.5 else Vector3.UP, spin * randf_range(0.5, 1.3), life, radius, bounce, false, 1 if flat else 0])


func clear() -> void:
	for b in _bits:
		if is_instance_valid(b[0]):
			b[0].queue_free()
	_bits.clear()


func _physics_process(delta: float) -> void:
	if _bits.is_empty():
		return
	delta *= HunterBody.pace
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
				if nrm.y > 0.6 and v.length() < 0.7 and int(b[8]) == 0:
					b[7] = true
				if nrm.y > 0.6 and int(b[8]) > 0:
					b[8] = 2
			n.global_position = to
			if int(b[8]) == 2: # a gun ends up on its side, never standing on its nose
				if _lie_flat(n, delta) and v.length() < 0.7:
					b[7] = true
			else:
				n.global_basis = Basis(b[2], float(b[3]) * delta) * n.global_basis
			b[1] = v
		keep.append(b)
	_bits = keep


## Turns `n` towards lying on its nearer side (its own X axis straight up or down). True = it does.
static func _lie_flat(n: Node3D, delta: float) -> bool:
	var b := n.global_basis.orthonormalized()
	var up := Vector3.UP * (1.0 if b.x.y >= 0.0 else -1.0)
	var ahead := (b.z - up * b.z.dot(up))
	if ahead.length() < 0.05: # on its nose: any way down will do
		ahead = Vector3.RIGHT
	ahead = ahead.normalized()
	var to := Basis(up, ahead.cross(up), ahead)
	n.global_basis = Basis(b.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), minf(delta * 11.0, 1.0))).scaled(n.scale)
	return absf(b.x.y) > 0.995
