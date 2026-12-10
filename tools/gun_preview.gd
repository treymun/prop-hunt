extends SceneTree
## Renders the gun models side by side and saves a PNG (windowed run, not --headless):
##   godot --path . -s tools/gun_preview.gd -- --out=C:/path/guns.png [--yaw=deg] [--dist=m]
##   ... -- --out=... --view=ak|sniper|shotgun   first-person view exactly as placed in player.gd
##   ... -- --out=... --view=hunter      a hunter holding the AK (third person)
##   ... -- --out=... --view=hunters     every hunter character model + the Last Stand character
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
				hm = PropLibrary.make_human_visual(Color(0.85, 0.25, 0.2), true, i)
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
	if view == "hunter": # third-person hunter holding the AK, seen from the front-left
		var h := PropLibrary.make_human_visual(Color(0.85, 0.25, 0.2), true)
		root.add_child(h)
		var hcam := Camera3D.new()
		root.add_child(hcam)
		hcam.look_at_from_position(Vector3(-1.6, 1.5, -2.2), Vector3(0, 1.1, -0.3))
		hcam.make_current()
		return
	if view != "":
		var floor_mesh := MeshInstance3D.new()
		floor_mesh.mesh = PropLibrary.part_mesh("box", Vector3(40, 0.1, 40))
		floor_mesh.material_override = PropLibrary.color_material(Color(0.55, 0.6, 0.58))
		floor_mesh.position = Vector3(0, -1.65, -10)
		root.add_child(floor_mesh)
		var vcam := Camera3D.new()
		vcam.fov = 80
		root.add_child(vcam)
		vcam.make_current()
		var player_script: GDScript = load("res://scripts/player.gd")
		var consts := player_script.get_script_constant_map()
		var gun: Node3D
		match view:
			"ak":
				gun = Weapons.make_ak47(false)
				gun.position = consts["AK_VIEW_POS"]
			"sniper":
				gun = Weapons.make_sniper(false)
				gun.position = consts["SNIPER_VIEW_POS"]
			_:
				gun = Weapons.make_shotgun(false)
				gun.position = consts["SHOTGUN_VIEW_POS"]
		gun.rotation_degrees = Vector3(0, consts["VIEW_GUN_YAW"], -2)
		vcam.add_child(gun)
		var cross := Label.new()
		cross.text = "+"
		get_root().add_child(cross)
		cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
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
	if _frames == 30:
		var img := get_root().get_texture().get_image()
		img.save_png(_out)
		print("[PH] gun preview -> ", _out)
		return true
	return false
