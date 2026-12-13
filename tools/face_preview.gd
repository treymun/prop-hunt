extends SceneTree
## Pictures of the three people's faces, close up (1.27.0).
##   godot --path . --resolution 1500x1000 --position 4000,4000 -s tools/face_preview.gd -- --out=C:/dir [--faces=calm,blink,grin,shock]
## One picture per face: the three heads from the front (top row) and from the side (bottom row).

var _out := ""
var _faces := ["calm"]
var _bodies: Array = []
var _tick := 0
var _at := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--faces="):
			_faces = Array(a.substr(8).split(","))


func _build() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	current_scene = root
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.5, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_energy = 1.2
	root.add_child(sun)
	for row in 2:
		for i in 3:
			var b: Node3D = PropLibrary.make_laststand_visual() if i == 2 else PropLibrary.make_hunter_visual(i, -1)
			root.add_child(b)
			b.position = Vector3((1.0 - float(i)) * 0.36, -0.32 * float(row), 0)
			b.rotation_degrees.y = 0.0 if row == 0 else 38.0
			b.set_process(false)
			_bodies.append(b)
			if row == 0: # only its head shows; the one below would hide behind its chest
				b.position.z = 0.0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.66
	cam.position = Vector3(0, 1.53, -3.0)
	cam.rotation_degrees.y = 180
	cam.near = 0.1
	root.add_child(cam)
	cam.current = true


func _process(_d: float) -> bool:
	if _tick == 0:
		_build()
	_tick += 1
	if _tick % 20 == 5 and _at < _faces.size():
		for b in _bodies:
			if b.has_method("show_face"):
				b.show_face(_faces[_at])
	elif _tick % 20 == 0:
		get_root().get_texture().get_image().save_png("%s/face_%s.png" % [_out, _faces[_at]])
		_at += 1
		return _at >= _faces.size()
	return false
