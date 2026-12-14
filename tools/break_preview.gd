extends SceneTree
## Every prop breaking, seen from the side: one strip per prop at 0.0, 0.1, 0.3 and 0.7 s (1.29.0). Look at them after tools/bake_breaks.py.
##   godot --path . --fixed-fps 60 --resolution 480x400 -s tools/break_preview.gd -- --out=C:/dir
##   [--ids=0,2,3 | --only=Locker,Mug] [--how=bullet|shot|blast] [--power=0.5] [--times=0,0.1,0.3,0.7] [--person] [--turn=degrees]
##   [--quality=0..2] [--fallback] (as if the prop had no pieces of its own) [--whole] (first picture: the prop itself)
## -> C:/dir/b000.png ...


var _args := {}
var _stage: Node3D
var _cam: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_run.call_deferred()


func _run() -> void:
	if _args.has("quality"):
		root.get_node("Settings").set("graphics_quality", int(_args["quality"]))
	_stage = Node3D.new()
	root.add_child(_stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.66, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.77, 0.8)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.ssao_enabled = true
	_stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var ground := StaticBody3D.new()
	ground.collision_layer = PH.LAYER_WORLD
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	plane.mesh = pm
	plane.material_override = PropLibrary.color_material(Color(0.42, 0.45, 0.44))
	ground.add_child(plane)
	_stage.add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 40
	_stage.add_child(_cam)
	_cam.current = true
	Fx.warm(_stage)
	for i in 30:
		await process_frame
	var ids: Array = range(PropLibrary.count())
	if _args.has("ids"):
		ids = Array(str(_args["ids"]).split(",")).map(func(s: String) -> int: return int(s))
	elif _args.has("only"):
		ids = range(PropLibrary.count()).filter(func(i: int) -> bool: return str(_args["only"]).split(",").has(PropLibrary.prop_name(i)))
	for id: int in ids:
		await _one(id)
	quit()


func _one(id: int) -> void:
	var s := PropLibrary.size(id)
	var span := maxf(maxf(s.x, s.z) * 1.15, s.y) + 0.1
	var look := Vector3(span * 0.22, s.y * 0.45, 0)
	_cam.look_at_from_position(look + Vector3(0.12, 0.3, 1.0).normalized() * span * 2.5, look)
	var kit: PropBreak.Kit = PropBreak.kit(id)
	if _args.has("fallback"):
		var src: Array = []
		var vis := PropLibrary.make_visual(id)
		Fx._collect(vis, Transform3D(), src)
		vis.free()
		kit.waiting = false
		BreakFallback.start(kit, src)
		kit.data = BreakFallback.finish(kit)
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(_args.get("turn", "25")))), Vector3.ZERO)
	var shots: Array[Image] = []
	if _args.has("whole"):
		var v := PropLibrary.make_visual(id)
		_stage.add_child(v)
		v.global_transform = xf
		for i in 3:
			await process_frame
		shots.append(root.get_texture().get_image())
		v.queue_free()
		await process_frame
	var how := str(_args.get("how", "bullet"))
	var at := Vector3(-s.x * 0.5, s.y * 0.55, 0)
	var dir := Vector3(1, 0, 0) if how != "blast" else Vector3(0.6, 0, -0.6)
	var pieces := Fx.break_prop(_stage, id, xf, dir, 0, at, how, float(_args.get("power", "0.5")))
	if _args.has("person"):
		var who := PropLibrary.make_lobby_visual(id % 16)
		_stage.add_child(who)
		who.global_transform = xf
		who.step(0.016, Vector3.ZERO, false, 0.0, 0.0, false)
		pieces.keep_off(who.fall_copy(_stage, dir, 2.3, float(_args.get("power", "0.5"))))
		who.queue_free()
		who.visible = false
	var t := 0.0
	for want: String in str(_args.get("times", "0,0.1,0.3,0.7")).split(","):
		while t < float(want) - 0.001:
			await physics_frame
			t += 1.0 / 60.0
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
	PropBreak.clear(_stage)
	FxBits.of(_stage).clear()
	for i in 190 if _args.has("person") else 2: # (until the one who fell out has faded)
		await process_frame
	var w := shots[0].get_width()
	var sheet := Image.create(w * shots.size(), shots[0].get_height(), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, shots[i].get_size()), Vector2i(w * i, 0))
	sheet.save_jpg("%s/b%03d.jpg" % [str(_args.get("out", ".")), id], 0.9)
