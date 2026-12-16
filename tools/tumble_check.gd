extends SceneTree
## Shot fakes that fall over (Tumble, 1.27.0): on every map a good number of them get a push from a random side.
## They must come to rest on something, inside the map, and not end up in a wall.
##   godot --headless --path . -s tools/tumble_check.gd

const TRIES := 70

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var helper := Tumble.new()
	get_root().add_child(helper)
	for id in MapBuilder.count():
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, id)
		for i in 3:
			await physics_frame
		var light: Array = []
		var all := get_nodes_in_group("decoy") + get_nodes_in_group("lookalike")
		for d in all:
			if d is StaticBody3D and PropFeel.kilos(HitShape.form_of(d)) <= Tumble.MOST_KG:
				light.append(d)
		var loose := light.filter(func(d: StaticBody3D) -> bool: return helper.free_to_fall(d, HitShape.form_of(d)))
		if loose.is_empty(): # (1.33.0) a map made for the other games has no fakes to knock over
			print("[PH] %-18s no fakes (not a Prop Hunt map)" % MapBuilder.map_name(id))
			holder.free()
			continue
		var picks: Array = []
		for i in mini(TRIES, loose.size()):
			picks.append(loose[i * loose.size() / mini(TRIES, loose.size())])
		var runs: Array = []
		for c: StaticBody3D in picks:
			var form := HitShape.form_of(c)
			var r := Tumble.body_for(form)
			holder.add_child(r)
			r.global_transform = c.global_transform
			c.collision_layer = 0
			var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			Tumble._push(r, c.global_position + Vector3.UP * PropLibrary.size(form).y * rng.randf_range(0.5, 0.95),
				(dir * Tumble.BULLET).limit_length(Tumble.FASTEST * r.mass))
			runs.append([r, form, c.global_position, 0])
		for t in int(Tumble.LIFE_MOST * 60):
			await physics_frame
			for e in runs:
				var r: RigidBody3D = e[0]
				if not r.sleeping and (r.linear_velocity.length() > 0.07 or r.angular_velocity.length() > 0.2):
					e[3] = t
		var space := get_root().get_world_3d().direct_space_state
		var lost := 0
		var stuck := 0
		var hang := 0
		var over := 0
		var times: Array = []
		var far: Array = []
		for e in runs:
			var r: RigidBody3D = e[0]
			var s := PropLibrary.size(e[1])
			var box := r.global_transform * AABB(Vector3(-s.x * 0.5, 0, -s.z * 0.5), s)
			times.append(float(e[3]) / 60.0)
			far.append(r.global_position.distance_to(e[2]))
			if r.global_position.y < (e[2] as Vector3).y - 14.0:
				lost += 1
				print("[PH]   lost: %s from %s" % [PropLibrary.prop_name(e[1]), e[2]])
				continue
			if r.global_basis.y.y < 0.8:
				over += 1
			var q := PhysicsShapeQueryParameters3D.new()
			var b := BoxShape3D.new()
			b.size = (s - Vector3.ONE * 0.12).max(s * 0.5)
			if PropFeel.move_style(e[1]) == "roll" or PropLibrary.shape(e[1]) is CylinderShape3D:
				b.size *= 0.7 # (it is round)
			q.shape = b
			q.transform = r.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0))
			q.collision_mask = PH.LAYER_WORLD
			if not space.intersect_shape(q, 1).is_empty():
				stuck += 1
				print("[PH]   in something: %s from %s, now %s" % [PropLibrary.prop_name(e[1]), e[2], r.global_position])
			q.transform.origin.y -= box.size.y * 0.5 * 0.2 + 0.14
			if space.intersect_shape(q, 1).is_empty():
				hang += 1
		times.sort()
		far.sort()
		var n := runs.size()
		print("[PH] %-18s %d of %d fakes are light, %d of them free to fall; %d pushed: %d lie down, moved %.1f m (furthest %.1f), still after %.1f s (slowest %.1f), %d in something, %d in the air, %d lost" % [
			MapBuilder.map_name(id), light.size(), all.size(), loose.size(), n, over, far[n / 2], far[-1], times[n / 2], times[-1], stuck, hang, lost])
		if lost > 1 or stuck > n / 25 or hang > n / 12 or over < n / 7: # (one out of the world goes back home)
			bad += 1
		holder.free()
	print("[PH] tumble check: %s" % ("OK" if bad == 0 else "FAIL"))
	quit(0 if bad == 0 else 1)
