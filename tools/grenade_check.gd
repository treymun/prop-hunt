extends SceneTree
## How a thrown grenade flies (Grenade, 1.27.0): on every map, from standing height at the hunters' spawn and round
## about, with the game's own throw. It must stop near the floor inside the map, bounce, and not roll for ever.
##   godot --headless --path . -s tools/grenade_check.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for id in MapBuilder.count():
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, id)
		for i in 3:
			await physics_frame
		var space := get_root().get_world_3d().direct_space_state
		var ends: Array = []
		var speeds: Array = []
		var hops: Array = []
		var lost := 0 # through a floor
		var out := 0
		var pairs := MapBuilder.spawn_pairs(id)
		var turns := 12 * maxi(1, ceili(3.0 / pairs.size())) # (1.33.0) at least 72 throws a map: a Zombies map has one start, and 24 made the median a coin toss
		for pair: Array in pairs:
			for c: Vector3 in pair.slice(0, 2):
				for k in turns:
					var dir := Vector3(0, 0, -1).rotated(Vector3.RIGHT, rng.randf_range(-0.25, 0.4)).rotated(Vector3.UP, TAU * k / float(turns))
					var g := Grenade.new()
					holder.add_child(g)
					g.set_physics_process(false)
					var from := c + Vector3.UP * 1.6
					g.global_position = from
					g.vel = dir * PH.GRENADE_THROW_SPEED + Vector3.UP * PH.GRENADE_THROW_UP
					for t in int(PH.GRENADE_FUSE * Engine.physics_ticks_per_second):
						g.step(1.0 / Engine.physics_ticks_per_second)
					var at := g.global_position
					ends.append(Vector2(at.x - from.x, at.z - from.z).length())
					speeds.append(g.vel.length())
					hops.append(g.bounces)
					var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.05, at + Vector3.DOWN * 40.0, PH.LAYER_WORLD))
					var over := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 30.0, at.z), Vector3(at.x, -10.0, at.z), PH.LAYER_WORLD))
					if under.is_empty() and over.is_empty():
						out += 1 # over the fence: there is no ground out there
					elif under.is_empty():
						lost += 1
						print("[PH] lost a grenade at %s, thrown from %s towards %s" % [at, from, dir])
					g.free()
		ends.sort()
		speeds.sort()
		hops.sort()
		var n := ends.size()
		print("[PH] %-18s %d throws: %.1f m away (furthest %.1f), %d bounces, still %.1f m/s (fastest %.1f), %d over the fence, %d lost" % [
			MapBuilder.map_name(id), n, ends[n / 2], ends[-1], hops[n / 2], speeds[n / 2], speeds[-1], out, lost])
		if lost > 0 or float(speeds[n / 2]) > 2.0 or int(hops[n / 2]) < 1:
			bad += 1
		holder.free()
	print("[PH] grenade check: %s" % ("OK" if bad == 0 else "FAIL"))
	quit(0 if bad == 0 else 1)
