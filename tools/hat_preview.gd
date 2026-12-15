extends SceneTree
## Pictures of the hats (1.31.0): each one on a person's head from the front, the side and the back, and on two props.
##   godot --path . --resolution 1200x800 --position 4000,4000 -s tools/hat_preview.gd -- --out=C:/dir [--hats=1,2,3] (all but "No hat")
## One picture a hat: out/hat_N.png.

var _opt := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	_run.call_deferred()


func _run() -> void:
	var out := str(_opt.get("out", "user://hats"))
	DirAccess.make_dir_recursive_absolute(out)
	var hats: Array = []
	if _opt.has("hats"):
		for s in str(_opt["hats"]).split(","):
			hats.append(int(s))
	else:
		hats = range(1, Progress.HATS.size())
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY # (a sky, so that metal has something to shine with)
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	world.add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(1.5, 2.2, -1.5)
	fill.light_energy = 0.8
	fill.omni_range = 6.0
	world.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	cam.make_current()
	var who := PropLibrary.make_lobby_visual(0)
	world.add_child(who)
	var props: Array = []
	for i in 2: # a chair and a barrel, side by side, out of the way
		var form: int = [PropLibrary.PROPS.find_custom(func(p: Dictionary) -> bool: return str(p.get("name", "")) == "Office Chair"),
			PropLibrary.PROPS.find_custom(func(p: Dictionary) -> bool: return str(p.get("name", "")) == "Barrel")][i]
		form = maxi(form, i)
		var v := PropLibrary.make_visual(form)
		world.add_child(v)
		v.position = Vector3(8.0 + i * 3.0, 0, 0)
		props.append([v, form])
	for k in 20:
		await process_frame
	var top := 0.0
	for id: int in hats:
		Hats.on_person(who, who.sk, who.mesh, id)
		var on_props: Array = []
		for pv: Array in props:
			var h := Hats.for_prop(pv[0], pv[1], id)
			if h != null:
				(pv[0] as Node3D).add_child(h)
				on_props.append(h)
		for k in 6:
			await process_frame
		var bone: Node3D = who.sk.get_node_or_null("HatBone")
		top = bone.global_position.y if bone != null else 1.6
		var shots: Array[Image] = []
		for view: Array in [[Vector3(0, 0.05, -1.25), Vector3.ZERO], [Vector3(1.25, 0.05, 0), Vector3.ZERO], [Vector3(-0.8, 0.35, 0.95), Vector3.ZERO],
				[Vector3(0, 0.9, -2.6), Vector3(8.0, -0.6, 0)], [Vector3(0, 0.9, -2.6), Vector3(11.0, -0.6, 0)]]:
			var at := Vector3(0, top + 0.1, 0) + (view[1] as Vector3)
			if (view[1] as Vector3) != Vector3.ZERO:
				at = (view[1] as Vector3) + Vector3(0, 1.2, 0)
			cam.look_at_from_position(at + (view[0] as Vector3), at)
			for k in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(400, 400 * img.get_height() / img.get_width())
			shots.append(img)
		var sheet := Image.create(400 * 5, shots[0].get_height(), false, shots[0].get_format())
		for i in shots.size():
			sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, shots[i].get_size()), Vector2i(400 * i, 0))
		sheet.save_png("%s/hat_%d.png" % [out, id])
		print("[PH] hat %d (%s) done" % [id, Progress.HATS[id]])
		for h: Node in on_props:
			h.queue_free()
	quit()
