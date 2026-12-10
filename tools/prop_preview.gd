extends SceneTree
## Renders a lineup of props: top row = primitive parts look, bottom row = model file look.
## godot --path . -s tools/prop_preview.gd -- --out=C:/tmp/props.png [--ids=0,2,3] [--yaw=30]
## Without --ids it shows every prop that has a model in assets/props/.

func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var ids: Array = []
	if args.has("ids"):
		for s in str(args["ids"]).split(","):
			ids.append(int(s))
	else:
		for i in PropLibrary.count():
			if ResourceLoader.exists(PropLibrary.model_path(i)):
				ids.append(i)
	var yaw := float(args.get("yaw", "30"))
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.68, 0.74, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.75)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor_mi.mesh = pm
	floor_mi.material_override = PropLibrary.color_material(Color(0.5, 0.52, 0.5))
	root.add_child(floor_mi)
	var x := 0.0
	var max_h := 0.0
	for id: int in ids:
		var s := PropLibrary.size(id)
		x += s.x * 0.5
		for row in 2:
			var v: Node3D = PropLibrary.make_parts_visual(id) if row == 0 else PropLibrary.make_visual(id)
			v.position = Vector3(x, 0, -row * 2.6)
			v.rotation_degrees.y = yaw
			root.add_child(v)
		x += s.x * 0.5 + 0.5
		max_h = maxf(max_h, s.y)
	var cam := Camera3D.new()
	var width := x
	cam.fov = 40
	root.add_child(cam)
	var dist := maxf(width * 0.95, 6.0)
	get_root().size = Vector2i(1920, 900)
	await process_frame
	cam.look_at_from_position(Vector3(width * 0.5, maxf(max_h, 1.5) + dist * 0.18, dist * 0.55 + 1.0),
		Vector3(width * 0.5, 0.6, -1.3))
	cam.current = true
	for i in 8:
		await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png(str(args.get("out", "user://props.png")))
	print("saved ", args.get("out", ""))
	quit()
