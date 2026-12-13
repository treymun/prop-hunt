class_name PickTest
extends Node
## Test hook `--pick-test[=N]` (smoke PK, and pictures with `--pick-shots=DIR`): the person at this screen is a prop
## that walks up to N things, looks a little beside each one, and uses the real mouse wheel and the real key.

var _p: CharacterBody3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_p = get_parent()
	_rng.seed = int(Net.args.get("pick-seed", 3))
	_run.call_deferred()


func _ready_to_go() -> bool:
	var g: Node = _p._game()
	return _p.alive and _p.is_prop_now() and g != null and (g.phase == PH.Phase.HIDING or g.phase == PH.Phase.HUNTING)


func _run() -> void:
	while not _ready_to_go():
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(3.0).timeout
	var v: Variant = Net.args["pick-test"]
	var n := 8 if v is bool else int(v)
	var good := 0
	var tried := 0
	var wheel_tried := 0
	var wheel_good := 0
	for k in n:
		if not _ready_to_go():
			break
		var t := _choose(k % 3)
		if t == null:
			continue
		var id := PickRank.id_of(t)
		for i in 6: # the view tips and rises on its own (PropView): aim again until it is on the thing
			_aim(t, 1.0)
			await get_tree().create_timer(0.15).timeout
		_p.pick.refresh()
		if _p.pick.far or (_p.pick.target != null and not _p.pick.room):
			print("[PH] %s: pick test %d: no room for a %s here" % [Net.local_name, k, _n(_p.pick.target_id)])
			continue
		var want := PropLibrary.prop_name(id)
		var took: int = _p.pick.target_id
		var was: int = _p.current_form()
		await _shot("%d_a_%s" % [k, want])
		if _p.pick.others > 0 and k % 2 == 1:
			wheel_tried += 1
			_wheel(MOUSE_BUTTON_WHEEL_DOWN)
			await get_tree().create_timer(0.3).timeout
			var other: int = _p.pick.target_id
			await _shot("%d_b_%s" % [k, want])
			_wheel(MOUSE_BUTTON_WHEEL_UP)
			await get_tree().create_timer(0.3).timeout
			if other != took and other >= 0 and _p.pick.target_id == took:
				wheel_good += 1
		var ev := InputEventAction.new()
		ev.action = "use"
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().create_timer(0.5).timeout
		tried += 1
		var now: int = _p.current_form()
		var ok: bool = took >= 0 and now == took
		good += 1 if ok else 0
		print("[PH] %s: pick test %d: wanted %s (%s), marked %s, became %s%s" % [Net.local_name, k, want,
			"fake" if t.has_meta("prop_id") else "look-alike", _n(took), _n(now), "" if ok else " - NO (was %s, room %s)" % [_n(was), _p.pick.room]])
		await _shot("%d_c_%s" % [k, want])
		await get_tree().create_timer(PH.DISGUISE_COOLDOWN + 0.2).timeout
	print("[PH] %s: pick test done: %d of %d became what was marked, wheel %d of %d" % [Net.local_name, good, tried, wheel_good, wheel_tried])


func _n(id: int) -> String:
	return PropLibrary.prop_name(id) if id >= 0 else "nothing"


## kind 0: a small fake, 1: a small look-alike (or a small fake), 2: anything. Puts the player 1.5 to 3 m from it.
func _choose(kind: int) -> Node3D:
	var all := PickRank.sources(get_tree())
	for i in all.size(): # (Array.shuffle has a seed of its own)
		var j := _rng.randi_range(0, all.size() - 1)
		var x := all[i]
		all[i] = all[j]
		all[j] = x
	for pass_no in 2:
		for n in all:
			var id := PickRank.id_of(n)
			var s := PropLibrary.size(id)
			var small := maxf(s.x, maxf(s.y, s.z)) < 0.45
			if id == _p.current_form() or (kind < 2 and not small) or (kind == 1 and pass_no == 0 and n.has_meta("prop_id")):
				continue
			var mid: Vector3 = (n as Node3D).global_position + Vector3.UP * s.y * 0.5
			var space := _p.get_world_3d().direct_space_state
			for i in 6:
				var a := _rng.randf() * TAU
				var r := _rng.randf_range(1.5, 3.0)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid + Vector3(cos(a) * r, 0.4, sin(a) * r),
					mid + Vector3(cos(a) * r, -3.0, sin(a) * r), PH.LAYER_WORLD, [_p.get_rid()]))
				if hit.is_empty() or (hit["normal"] as Vector3).y < 0.9:
					continue
				var at: Vector3 = hit["position"] + Vector3.UP * 0.02
				var eyes: Array[Vector3] = [at + Vector3.UP * (_p._form_height(_p.current_form()) + 0.4)]
				if _p._fits(_p.current_form(), at, 0.0) and PickRank.seen(space, eyes, n, s * 0.5, PH.LAYER_WORLD | PH.LAYER_SHOTS, [_p.get_rid()]):
					_p.global_position = at
					_p.velocity = Vector3.ZERO
					return n
	return null


## Turn the view until the crosshair is `off` degrees beside the middle of the thing.
func _aim(n: Node3D, off: float) -> void:
	var mid := n.global_position + Vector3.UP * PropLibrary.size(PickRank.id_of(n)).y * 0.5
	var d: Vector3 = mid - _p.camera.global_position
	var f: Vector3 = -_p.camera.global_basis.z
	var yaw := atan2(-d.x, -d.z) - atan2(-f.x, -f.z)
	var tip := atan2(d.y, Vector2(d.x, d.z).length()) - atan2(f.y, Vector2(f.x, f.z).length())
	_p.head.rotation.y += wrapf(yaw + deg_to_rad(off), -PI, PI)
	_p.head.rotation.x = clampf(_p.head.rotation.x + tip, -1.45, 1.45)


func _wheel(button: int) -> void:
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = down
		ev.position = get_viewport().get_visible_rect().size * 0.5
		Input.parse_input_event(ev)


func _shot(shot_name: String) -> void:
	if not Net.args.has("pick-shots"):
		return
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [Net.args["pick-shots"],
		Net.args.get("map", "0"), shot_name.replace(" ", "_")], 0.9)
