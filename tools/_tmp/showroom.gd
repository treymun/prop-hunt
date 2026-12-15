extends SceneTree
func _init() -> void:
	go.call_deferred()
func go() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var P = load("res://scripts/props.gd"); var H = load("res://scripts/hats.gd"); var W = load("res://scripts/weapons.gd"); var A = load("res://scripts/prop_anim.gd")
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.36,0.56,0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.8,0.86,1); env.environment.ambient_light_energy = 0.7
	w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40,-30,0); sun.light_energy = 1.3; w.add_child(sun)
	var cam := Camera3D.new(); cam.fov = 30; w.add_child(cam); cam.make_current()
	var row := Node3D.new(); w.add_child(row)
	for i in 10:
		var b = P.make_lobby_visual(i % 3) if i < 5 else P.make_hunter_visual(100 + i % 2, i % 2)
		row.add_child(b); b.position = Vector3((i % 5 - 2) * 0.62, -(i / 5) * 3.0, 0); b.rotation.y = PI + [0.5,-0.5,0.3,-0.3,0.0][i % 5]
		b.dress_up((i + 1) * 100)
		b.step(0.016, Vector3.ZERO, false, 0.0, 0.0, false)
		if i >= 5: b.position.z = 0.0
	cam.position = Vector3(0, -1.7, 4.2)
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(out + "_hats.png")
	row.free(); row = Node3D.new(); w.add_child(row)
	for k in 8:
		for g in 3:
			var gun: Node3D = W.make_ak47(true) if g == 0 else (W.make_shotgun(true) if g == 1 else W.make_sniper(true))
			row.add_child(gun); gun.rotation.y = -PI * 0.5
			gun.position = Vector3(-1.5 + g * 1.35, 1.0 - k * 0.27, 0)
			W.paint(gun, k)
	cam.position = Vector3(0, 0.05, 4.3)
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(out + "_guns.png")
	row.free(); row = Node3D.new(); w.add_child(row)
	var ids := []
	for n in ["Chair", "Trash Can", "Potted Plant", "Soda Can", "Vending Machine", "Crate", "Rubber Duck", "Floor Lamp", "Laptop", "Bicycle", "Book Stack", "Shopping Cart"]:
		for i in P.count():
			if P.prop_name(i) == n: ids.append(i)
	print("ids ", ids.size())
	for k in ids.size():
		var v = P.make_visual(ids[k]); row.add_child(v)
		var s: Vector3 = P.size(ids[k]); var m: float = 0.8 / maxf(s.y, maxf(s.x, s.z))
		var pos := Node3D.new(); row.add_child(pos); v.reparent(pos, false)
		pos.scale = Vector3.ONE * m; pos.position = Vector3((k % 6 - 2.5) * 1.15, -(k / 6) * 1.35, 0); pos.rotation.y = PI + 0.4
		var h = H.for_prop(v, ids[k], k % 10 + 1)
		if h: pos.add_child(h)
	cam.position = Vector3(0, 0.1, 6.4)
	for k in 8: await process_frame
	root.get_texture().get_image().save_png(out + "_props.png")
	quit()
