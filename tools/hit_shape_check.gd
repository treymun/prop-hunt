extends SceneTree
## Do shots hit what they look like they hit (HitShape, 1.27.0)? For every prop: rays from all round through its
## block, against the model's own triangles (the truth), the plain block (until 1.26.0) and the fine grid.
##   godot --headless --path . -s tools/hit_shape_check.gd [-- --rays=400] [--all]
## "air" = of the shots that miss the model by more than NEAR, how many counted as hits; "lost" = of the shots
## that do hit the model, how many did not. Ends with "[PH] hit shape check: OK" or FAIL.

const Build := preload("res://tools/hit_shape_build.gd")
const NEAR := 0.03 # m: closer than this to the model is a hit to anybody's eye
const MOST_AIR := 7.0 # % (the Bicycle: 6.4, between its spokes)
const MOST_LOST := 3.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var rays := int(args.get("rays", 400))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var world := Node3D.new()
	get_root().add_child(world)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	body.add_child(cs)
	world.add_child(body)
	var rows: Array = []
	var bad := 0
	var sum := [0, 0, 0, 0, 0] # truth misses, block hits of those, grid hits of those, truth hits, grid misses of those
	for id in PropLibrary.count():
		var size := PropLibrary.size(id)
		var faces := Build.triangles(PropLibrary.make_visual(id))
		if HitShape.grid(id).is_empty():
			print("[PH] no grid: %s (run tools/hit_shape_build.gd)" % PropLibrary.prop_name(id))
			bad += 1
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		cs.shape = shape
		await physics_frame
		await physics_frame
		var space := get_root().get_world_3d().direct_space_state
		var n := [0, 0, 0, 0, 0]
		var mid := Vector3(0, size.y * 0.5, 0)
		for i in rays:
			var at := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, 1.0), rng.randf_range(-0.5, 0.5)) * size
			var dir := Vector3(0, 0, -1).rotated(Vector3.RIGHT, rng.randf_range(-0.9, 0.15)).rotated(Vector3.UP, rng.randf() * TAU)
			var from := at - dir * 6.0
			var block := LagComp.ray_shape(from, dir, Transform3D(Basis.IDENTITY, mid), PropLibrary.shape(id)) >= 0.0
			var fine := block and not HitShape.ray(id, Transform3D.IDENTITY, from, dir).is_empty()
			var hits := not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + dir * 6.0)).is_empty()
			if hits:
				n[3] += 1
				n[4] += 0 if fine else 1
				continue
			var side := dir.cross(Vector3.UP).normalized()
			var up := side.cross(dir)
			var near := false
			for k in 8: # a hair beside it: nobody would call that a miss
				var o := (side * cos(k * TAU / 8.0) + up * sin(k * TAU / 8.0)) * NEAR
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from + o, at + o + dir * 6.0)).is_empty():
					near = true
					break
			if near or not block:
				continue
			n[0] += 1
			n[1] += 1
			n[2] += 1 if fine else 0
		for k in 5:
			sum[k] += n[k]
		var of_block: float = 100.0 * n[1] / maxi(n[1] + n[3], 1)
		var air: float = 100.0 * n[2] / maxi(n[1] + n[3], 1)
		var lost: float = 100.0 * n[4] / maxi(n[3], 1)
		rows.append([of_block, air, lost, PropLibrary.prop_name(id)])
		if air > MOST_AIR or lost > MOST_LOST:
			bad += 1
			print("[PH] %s: air %.1f %%, lost %.1f %%" % [PropLibrary.prop_name(id), air, lost])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in (rows if args.has("all") else rows.slice(0, 8)):
		print("[PH] %-20s shots through the air that hit: %4.1f %% -> %4.1f %%, lost %.1f %%" % [r[3], r[0], r[1], r[2]])
	print("[PH] all props: through the air %.1f %% -> %.1f %% of hits; %.2f %% of visible hits lost" % [
		100.0 * sum[1] / (sum[1] + sum[3]), 100.0 * sum[2] / (sum[2] + sum[3]), 100.0 * sum[4] / sum[3]])
	print("[PH] hit shape check: %s" % ("OK" if bad == 0 else "FAIL (%d)" % bad))
	quit(0 if bad == 0 else 1)
