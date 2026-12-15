extends SceneTree
## Films falls: rows = cases, columns = moments.
const OUT := "C:/Users/treym/AppData/Local/Temp/claude/s/606413307840/scratchpad/shots/"
const TIMES := [0.25, 0.6, 0.85, 1.1, 1.5, 3.2]
var cases: Array = []
var only := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.substr(7)
	_go.call_deferred()
func _box(p: Node3D, at: Vector3, s: Vector3, c: Color) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = s; cs.shape = bs; b.add_child(cs)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s; m.mesh = bm
	var mat := StandardMaterial3D.new(); mat.albedo_color = c; m.material_override = mat; b.add_child(m)
	p.add_child(b); b.position = at
func _go() -> void:
	var w := Node3D.new(); get_root().add_child(w)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55,0.6,0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5; env.environment = e; w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-55, 35, 0); sun.shadow_enabled = true; w.add_child(sun)
	_box(w, Vector3(0,-0.1,0), Vector3(200,0.2,20), Color(0.45,0.42,0.38))
	# name, x, scenery, yaw of the person, shot dir, power
	cases = [["knees",0,"",180.0,Vector3(0,0,1),0.2],["stumble",8,"",0.0,Vector3(0,0,1),0.2],["spin",16,"",90.0,Vector3(0,0,1),0.2],["thrown",24,"",0.0,Vector3(0,0,1),1.0],
		["sofa",32,"sofa",0.0,Vector3(0,0,1),0.2],["stairs_down",40,"down",0.0,Vector3(0,0,1),0.2],["stairs_up",48,"up",180.0,Vector3(0,0,1),0.2],["wall",56,"wall",0.0,Vector3(0,0,1),0.2],["crate_thrown",64,"crate",0.0,Vector3(0,0,1),1.0]]
	for c in cases:
		var x: float = c[1]
		match c[2]:
			"sofa":
				_box(w, Vector3(x,0.21,1.0), Vector3(2.0,0.42,0.8), Color(0.7,0.3,0.2)); _box(w, Vector3(x,0.45,1.5), Vector3(2.0,0.9,0.25), Color(0.6,0.25,0.18))
			"down":
				_box(w, Vector3(x,0.9,-1.0), Vector3(2.5,1.8,3.0), Color(0.6,0.55,0.5))
				for i in 9: _box(w, Vector3(x,(1.8-0.2*(i+1))*0.5,0.5+0.28*i+0.14), Vector3(2.5,maxf(1.8-0.2*(i+1),0.01),0.28), Color(0.62,0.5,0.4))
			"up":
				for i in 9: _box(w, Vector3(x,0.1*(i+1),0.6+0.28*i+0.14), Vector3(2.5,0.2*(i+1),0.28), Color(0.62,0.5,0.4))
			"wall": _box(w, Vector3(x,1.5,0.75), Vector3(3,3,0.2), Color(0.7,0.7,0.65))
			"crate": _box(w, Vector3(x,0.4,1.1), Vector3(0.9,0.8,0.9), Color(0.65,0.48,0.3))
	var cam := Camera3D.new(); cam.fov = 40; w.add_child(cam); cam.make_current()
	for i in 4: await physics_frame
	for c in cases:
		if only != "" and not (c[0] in only.split(",")): continue
		var b: HunterBody = PropLibrary.make_lobby_visual(hash(c[0]) % 5)
		w.add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(c[3])), Vector3(c[1], 1.8 if c[2] == "down" else 0.0, 0))
		b.step(0.016, Vector3.ZERO, false, 0.0, deg_to_rad(c[3]), false)
		var f: HunterBody = b.fall_copy(w, c[4], 60.0, c[5])
		b.queue_free()
		f.set_process(false)
		print("[F] ", c[0], " kind ", f._fall_kind, " go ", f._fall_go)
		cam.global_position = Vector3(c[1] + 4.2, 2.1 if c[2] != "down" else 2.8, 0.2 - 1.2); cam.look_at(Vector3(c[1], 0.6, 0.9))
		var t := 0.0; var k := 0
		while k < TIMES.size():
			f._process(1.0/60.0); t += 1.0/60.0
			if t >= TIMES[k]:
				await process_frame
				await RenderingServer.frame_post_draw
				get_root().get_texture().get_image().save_png("%sfall_%s_%d.png" % [OUT, c[0], k]); k += 1
		f.queue_free()
	quit()
