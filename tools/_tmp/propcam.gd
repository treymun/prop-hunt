extends SceneTree
# what a prop sees in the first second of a round: the arm's length and how much of the picture is something very close
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var maps := [2]
	var verbose := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="): maps = Array(a.substr(7).split(",")).map(func(s: String) -> int: return int(s))
		if a == "--verbose": verbose = true
	for m: int in maps:
		var holder := Node3D.new(); get_root().add_child(holder); MapBuilder.build(holder, m)
		for i in 3: await physics_frame
		var space := get_root().get_world_3d().direct_space_state
		var arm := SpringArm3D.new(); arm.collision_mask = PH.LAYER_WORLD; arm.margin = 0.2; arm.spring_length = 3.5
		var cam := Camera3D.new(); cam.fov = 80; cam.near = 0.05; arm.add_child(cam); holder.add_child(arm)
		var pairs := MapBuilder.spawn_pairs(m)
		for pi in pairs.size():
			var spots: Array = MapBuilder.spawn_spots(space, pairs[pi][0], 12, false)
			var bad := 0; var lens := 0.0; var n := 0
			for spot: Vector3 in spots:
				for k in 4:
					var yaw := MapBuilder.open_yaw(space, spot)
					var feet := spot - Vector3.UP * 0.0
					var q := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.5, spot + Vector3.DOWN * 3.0, PH.LAYER_WORLD)
					var hit := space.intersect_ray(q)
					if not hit.is_empty(): feet = hit["position"]
					arm.position = feet + Vector3.UP * (PropLibrary.size(0).y + 0.4); arm.rotation = Vector3(0, yaw, 0)
					await physics_frame
					await physics_frame
					var d := arm.get_hit_length(); lens += d; n += 1
					# how many of 7x4 rays across the picture end within 1 m
					var near := 0
					for ix in 7:
						for iy in 4:
							var sx := (ix - 3) / 3.0 * tan(deg_to_rad(40)) * 16.0 / 9.0; var sy := (iy - 1.5) / 1.5 * tan(deg_to_rad(40))
							var dir := cam.global_basis * Vector3(sx * 0.95, sy * 0.95, -1)
							var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + dir * 1.0, PH.LAYER_WORLD))
							if not h.is_empty(): near += 1
					if near >= 9 or d < 0.6:
						bad += 1
						if verbose: print("  spot %s yaw %.0f arm %.2f near %d/28 cam %s" % [spot, rad_to_deg(yaw), d, near, cam.global_position])
			print("map %d pair %d at %s: %d of %d bad, mean arm %.2f" % [m, pi, pairs[pi][0], bad, n, lens / maxf(n, 1)])
		holder.free()
		await process_frame
	quit()
