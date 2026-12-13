extends SceneTree
## How well a prop player can pick the thing they point at (PickRank, 1.26.0), on every map as the game builds it.
## From spots on the floor 1.5 to 4 m away it aims at things a little off, as a hand does, and counts how often the
## right kind comes out: the way it was up to 1.25.0 (one thin line, fake props only) and the way it is now.
##   godot --headless --path . -s tools/pick_check.gd -- [--maps=0,2] [--off=1.0]
## Prints one line per map and "[PH] pick check: OK" or FAIL (under 90 % for small things, or a kind out of reach).

const SMALL := 0.45 # m: the longest side of a small thing


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var off := float(args.get("off", 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	for s in str(args.get("maps", "0,1,2,3,4,5")).split(","):
		var holder := Node3D.new()
		get_root().add_child(holder)
		MapBuilder.build(holder, int(s))
		for i in 3:
			await physics_frame
		var space := get_root().get_world_3d().direct_space_state
		var fakes := get_nodes_in_group("decoy").size()
		var looks := get_nodes_in_group("lookalike").size()
		var kinds := {}
		for n: Node in get_nodes_in_group("decoy"):
			kinds[PickRank.id_of(n)] = true
		var only := {}
		for n: Node in get_nodes_in_group("lookalike"):
			if not kinds.has(PickRank.id_of(n)):
				only[PropLibrary.prop_name(PickRank.id_of(n))] = true
		var n_all := [0, 0] # small, big
		var n_fake := [0, 0] # (look-alikes could not be picked at all before)
		var old := [0, 0]
		var now := [0, 0]
		var by_wheel := [0, 0]
		var us := 0
		var us_near := 0
		var looked := 0
		var every := PickRank.list_all(self)
		for n: Node3D in PickRank.sources(self):
			if rng.randf() > 0.35:
				continue
			var id := PickRank.id_of(n)
			var size := PropLibrary.size(id)
			var mid := n.global_position + Vector3.UP * size.y * 0.5
			var small := maxf(size.x, maxf(size.y, size.z)) < SMALL
			for k in 8: # a few places to stand; the first one it can be seen from counts
				var a := rng.randf() * TAU
				var r := rng.randf_range(1.5, 4.0)
				var feet := _floor(space, mid + Vector3(cos(a) * r, 0.3, sin(a) * r))
				if not feet.is_finite():
					continue
				var head := feet + Vector3.UP * 1.0
				var look := (mid - head).normalized()
				var back := space.intersect_ray(PhysicsRayQueryParameters3D.create(head, head - look * 3.7, PH.LAYER_WORLD))
				var arm := 3.5 if back.is_empty() else maxf(head.distance_to(back["position"]) - 0.2, 0.1)
				var eye := head - look * arm
				var eyes: Array[Vector3] = [eye, head]
				if not PickRank.seen(space, eyes, n, size * 0.5, PH.LAYER_WORLD | PH.LAYER_SHOTS, []):
					continue
				# the hand is a little off
				var cam := Transform3D(Basis.looking_at(look), eye)
				cam.basis = cam.basis * Basis(Vector3(cos(a * 3.0), sin(a * 3.0), 0), deg_to_rad(off))
				var w := 0 if small else 1
				n_all[w] += 1
				n_fake[w] += 1 if n.has_meta("prop_id") else 0
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye - cam.basis.z * 9.5, PH.LAYER_WORLD))
				if n.has_meta("prop_id") and not hit.is_empty() and int((hit["collider"] as Node).get_meta("prop_id", -1)) == id:
					old[w] += 1
				var t := Time.get_ticks_usec()
				var near := PickRank.near(every, eye, 9.5)
				us_near += Time.get_ticks_usec() - t
				t = Time.get_ticks_usec()
				var list := PickRank.rank(space, cam, eyes, near, PickRank.WHEEL_CONE, arm * 0.6, 9.5, [])
				us += Time.get_ticks_usec() - t
				looked += 1
				if not list.is_empty() and int(list[0][1]) == id and float(list[0][3]) <= PickRank.CONE:
					now[w] += 1
				if list.any(func(e: Array) -> bool: return int(e[1]) == id):
					by_wheel[w] += 1
				break
		var pct := func(x: Array, w: int) -> int: return roundi(100.0 * x[w] / maxi(n_fake[w] if is_same(x, old) else n_all[w], 1))
		print("[PH] pick: %-10s %d fakes, %d look-alikes (%d kinds stay scenery: %s) | small (%d): before %d %%, now %d %%, with the wheel %d %% | others (%d): before %d %%, now %d %%, with the wheel %d %% | %.2f ms a look, %.2f ms to find what is near" % [
			MapBuilder._def(int(s))["name"], fakes, looks, only.size(), ", ".join(only.keys()), n_all[0], pct.call(old, 0), pct.call(now, 0), pct.call(by_wheel, 0),
			n_all[1], pct.call(old, 1), pct.call(now, 1), pct.call(by_wheel, 1), us / 1000.0 / maxi(looked, 1), us_near / 1000.0 / maxi(looked, 1)])
		if pct.call(now, 0) < 80 or pct.call(now, 1) < 80 or pct.call(by_wheel, 0) < 97 or pct.call(by_wheel, 1) < 97:
			bad += 1
		holder.free()
		await process_frame
	print("[PH] pick check: %s" % ("OK" if bad == 0 else "FAIL on %d maps" % bad))
	quit(1 if bad else 0)


func _floor(space: PhysicsDirectSpaceState3D, from: Vector3) -> Vector3:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, PH.LAYER_WORLD))
	return Vector3.INF if hit.is_empty() else hit["position"]
