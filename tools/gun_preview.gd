extends SceneTree
## Renders the gun models side by side and saves a PNG (windowed run, not --headless):
##   godot --path . -s tools/gun_preview.gd -- --out=C:/path/guns.png [--yaw=deg] [--dist=m]
##   (the first-person view: tools/view_preview.gd)
##   ... -- --out=... --view=hunter      a hunter holding the AK (third person)
##   ... -- --out=... --view=hunters     every hunter character model + the Last Stand character
##   ... -- --out=... --view=holds [--guns=11,12]  a hunter holding each of those guns, side by side (1.31.0)
##   ... -- --out=... --view=paints [--gun=N]  the carbine (or gun N) in every locker paint, four in a row (1.31.0)
## Use it to check weapon model changes in scripts/weapons.gd.

var _frames := 0
var _out := "user://guns.png"


func _initialize() -> void:
	var yaw := 90.0
	var yaw_given := false
	var view := ""
	var dist := 1.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--yaw="):
			yaw = float(a.substr(6))
			yaw_given = true
		elif a.begins_with("--dist="):
			dist = float(a.substr(7))
		elif a.begins_with("--view="):
			view = a.substr(7)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -150, 0)
	fill.light_energy = 0.5
	root.add_child(fill)
	if view == "hunters": # every hunter character + the Last Stand sniper side by side, from the front
		var n := PropLibrary.HUNTER_MODELS.size() + 1
		for i in n:
			var hm: Node3D
			if i < n - 1:
				hm = PropLibrary.make_hunter_visual(i)
			else:
				hm = PropLibrary.make_laststand_visual()
			hm.position.x = (i - (n - 1) * 0.5) * 1.3
			hm.rotation_degrees.y = yaw if yaw_given else 0.0 # --yaw turns each character in place
			root.add_child(hm)
		var fcam := Camera3D.new()
		root.add_child(fcam)
		fcam.look_at_from_position(Vector3(-0.6, 1.5, -3.6), Vector3(0, 1.15, 0))
		fcam.make_current()
		return
	if view == "holds": # --view=holds [--guns=11,12]: a hunter holding each gun, side by side, seen from the front-left (1.31.0)
		var list := [11, 12, 13, 14, 15, 16]
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--guns="):
				list = Array(a.substr(7).split(",")).map(func(x: String) -> int: return int(x))
		for i in list.size():
			var hb := PropLibrary.make_hunter_visual(0, int(list[i]))
			hb.position = Vector3(((list.size() - 1) * 0.5 - i) * 0.78, 0, 0)
			hb.rotation_degrees.y = 60.0 # (the gun side towards the camera)
			root.add_child(hb)
			for k in 40:
				hb.step(0.05, Vector3.ZERO, false, 0.0, 0.0, false)
			var lb := Label3D.new()
			lb.text = str(list[i])
			lb.font_size = 48
			lb.pixel_size = 0.002
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.position = hb.position + Vector3(0, 1.85, 0)
			root.add_child(lb)
		var ocam := Camera3D.new()
		root.add_child(ocam)
		ocam.look_at_from_position(Vector3(0, 1.4, -1.9), Vector3(0, 1.25, 0))
		ocam.fov = 42
		ocam.make_current()
		return
	if view == "hunter": # third-person hunter holding the AK, seen from the front-left
		var h := PropLibrary.make_hunter_visual(0)
		root.add_child(h)
		var hcam := Camera3D.new()
		root.add_child(hcam)
		hcam.look_at_from_position(Vector3(-1.6, 1.5, -2.2), Vector3(0, 1.1, -0.3))
		hcam.make_current()
		return
	if view == "paints":
		var gun := Arsenal.CARBINE
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--gun="):
				gun = int(a.substr(6))
		env.environment.background_mode = Environment.BG_SKY # (metal needs something to shine with)
		env.environment.sky = Sky.new()
		env.environment.sky.sky_material = ProceduralSkyMaterial.new()
		env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		for i in Progress.PAINTS.size():
			var g := Weapons.make(gun, true)
			Weapons.paint(g, i)
			g.position = Vector3((i % 4 - 1.5) * 0.95, (1.5 - floorf(i / 4.0)) * 0.42, 0)
			g.rotation_degrees.y = 90.0
			root.add_child(g)
			var l := Label3D.new()
			l.text = Progress.PAINTS[i]
			l.font_size = 40
			l.pixel_size = 0.0012
			l.position = g.position + Vector3(0, -0.17, 0.1)
			root.add_child(l)
		var pcam := Camera3D.new()
		pcam.position = Vector3(0, 0, 2.2)
		pcam.fov = 50
		root.add_child(pcam)
		pcam.make_current()
		return
	var ak := Weapons.make_ak47(true)
	ak.position = Vector3(0, 0.55, 0)
	ak.rotation_degrees.y = yaw
	root.add_child(ak)
	var sg := Weapons.make_shotgun(true)
	sg.position = Vector3(0, 0.02, 0)
	sg.rotation_degrees.y = yaw
	root.add_child(sg)
	var sn := Weapons.make_sniper(true)
	sn.position = Vector3(0, -0.55, 0)
	sn.rotation_degrees.y = yaw
	root.add_child(sn)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.0, dist)
	cam.fov = 50
	root.add_child(cam)
	cam.make_current()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 90: # (some paints move: give them a moment)
		var img := get_root().get_texture().get_image()
		img.save_png(_out)
		print("[PH] gun preview -> ", _out)
		return true
	return false
