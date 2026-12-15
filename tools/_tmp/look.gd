extends SceneTree
# -- model kind prefix
var b; var n := 0; var cam: Camera3D; var k := 0; var t := 0
var kind := 0; var views := [[Vector3(0.9, 1.2, -1.1), Vector3(0.05, 1.36, -0.25)], [Vector3(0.9, 1.9, -0.2), Vector3(0.05, 1.36, -0.25)], [Vector3(0.15, 0.8, -1.2), Vector3(0.05, 1.36, -0.2)], [Vector3(-0.9, 1.5, -0.5), Vector3(0.05, 1.36, -0.2)]]
func _initialize():
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.55,.57,.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-50, 30, 0); l.shadow_enabled = true; root.add_child(l)
	cam = Camera3D.new(); cam.fov = 24; cam.near = 0.02; root.add_child(cam); cam.current = true
func _process(_d):
	n += 1
	if n < 3: return false
	if t == 0:
		if b: b.queue_free()
		b = load("res://scripts/hunter_body.gd").make(load("res://assets/hunters/%s.glb" % ["hunter_tee", "hunter_tie", "laststand"][kind]), kind); root.add_child(b)
	t += 1
	b.step(0.016, Vector3.ZERO, false, 0.0, 0.0, false)
	if t >= 40 and (t - 40) % 5 == 0:
		var v := (t - 40) / 5
		if v > 0: root.get_texture().get_image().save_png("res://tools/_tmp/look_%d_%d.png" % [kind, v - 1])
		if v < 4: cam.look_at_from_position(views[v][0], views[v][1])
		else:
			t = 0; kind += 1
			if kind > 2: quit()
	return false
