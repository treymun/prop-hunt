extends SceneTree
## Limp bodies (Ragdoll, 1.27.0) on every map: in the open, on stairs and over furniture. They must come to rest,
## keep their bones' lengths, lie on something and stay out of the map's shapes.
##   godot --headless --path . -s tools/ragdoll_check.gd

const EACH := 36

func _initialize() -> void:
	_run.call_deferred()


func _rest() -> PackedVector3Array:
	var b: HunterBody = PropLibrary.make_lobby_visual(0)
	get_root().add_child(b)
	var flat: Array[Transform3D] = []
	flat.resize(HunterBody.COUNT)
	flat.fill(Transform3D.IDENTITY)
	var out: PackedVector3Array = b._doll_points(flat)
	b.free()
	return out


func _run() -> void:
	var bad := 0
	var rest := _rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for id in MapBuilder.count():
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, id)
		for i in 3:
			await physics_frame
		var space := get_root().get_world_3d().direct_space_state
		var spots: Array = []
		for d: Node3D in get_nodes_in_group("decoy"): # next to things, falling over them
			var s := PropLibrary.size(HitShape.form_of(d))
			var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			spots.append([d.global_position + dir * (maxf(s.x, s.z) * 0.5 + 0.4), -dir])
		if spots.is_empty(): # (1.33.0) a map without fakes (made for the other games): round its spawns, where people fall there
			for pair: Array in MapBuilder.spawn_pairs(id):
				for c: Vector3 in pair.slice(0, 2):
					for k in EACH:
						var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
						var top := c + Vector3.UP * 1.2 + dir * rng.randf_range(0.5, 7.0)
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 4.0, PH.LAYER_WORLD))
						if not hit.is_empty():
							spots.append([hit["position"], dir.rotated(Vector3.UP, rng.randf_range(-1.0, 1.0))])
		var chosen: Array = []
		for i in range(0, spots.size()):
			var k := rng.randi_range(0, spots.size() - 1)
			if chosen.size() < EACH and _stands(space, spots[k][0]):
				chosen.append(spots[k])
		var took: Array = []
		var slow := 0
		var deep := 0
		var loose := 0
		var long := 0.0
		var cost := 0
		var steps := 0
		for c: Array in chosen:
			var turn := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), c[0])
			var doll := Ragdoll.new(rest, turn * rest, space, (c[1] as Vector3) * 1.6)
			for k in range(0, Ragdoll.COUNT): # the top goes first
				doll.was[k] -= (c[1] as Vector3) * rest[k].y * 1.2 * Ragdoll.STEP
			var late := PackedVector3Array() # where it was a second before the end
			while not doll.still:
				if late.is_empty() and doll.age > Ragdoll.LONGEST - 1.0:
					late = doll.at.duplicate()
				var t0 := Time.get_ticks_usec()
				doll.step(1.0 / 60.0)
				cost += Time.get_ticks_usec() - t0
				steps += 1
			took.append(doll.age)
			if doll.age >= Ragdoll.LONGEST and not late.is_empty(): # cut off: was it still on its way?
				for k in Ragdoll.COUNT:
					if doll.at[k].distance_to(late[k]) > 0.15:
						slow += 1
						break
			var inside := 0
			var touching := 0
			for k in Ragdoll.COUNT:
				if doll._press(doll.at[k], float(Ragdoll.R[k]) * 0.6) != Vector3.ZERO:
					inside += 1
				if doll._press(doll.at[k] + Vector3.DOWN * 0.03, Ragdoll.R[k]) != Vector3.ZERO:
					touching += 1
			if inside > 1:
				deep += 1
				print("[PH]   %d points in something at %s" % [inside, c[0]])
			if touching < 3:
				loose += 1
				print("[PH]   hangs in the air at %s" % c[0])
			var worst := 0.0
			for l: Array in doll._links:
				if float(l[4]) >= 1.0:
					worst = maxf(worst, absf(doll.at[l[0]].distance_to(doll.at[l[1]]) / float(l[3]) - 1.0))
			if worst > 0.2: # (1.32.0) say where, as for the other faults
				print("[PH]   bones off by %.0f %% at %s" % [worst * 100.0, c[0]])
			long = maxf(long, worst)
		took.sort()
		var n := took.size()
		print("[PH] %-18s %d bodies: still after %.1f s (slowest %.1f, %d cut short), %d in something, %d in the air, bones off by %.0f %% at most, %.2f ms a frame" % [
			MapBuilder.map_name(id), n, took[n / 2], took[-1], slow, deep, loose, long * 100.0, cost / 1000.0 / maxi(steps, 1)])
		if n < EACH / 2 or deep > 2 or loose > 1 or slow > 2 or float(took[n / 2]) > 3.2 or long > 0.2:
			bad += 1
		holder.free()
	print("[PH] ragdoll check: %s" % ("OK" if bad == 0 else "FAIL"))
	quit(0 if bad == 0 else 1)


## Room for a person here, on a floor?
func _stands(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.28
	c.height = 1.6
	q.shape = c
	q.collision_mask = PH.LAYER_WORLD
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.95)
	return space.intersect_shape(q, 1).is_empty() \
		and not space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.2, PH.LAYER_WORLD)).is_empty()
