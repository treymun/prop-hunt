extends SceneTree
## Films the first-person gun and arms (scripts/view_gun.gd) by themselves: one picture per shot, in one go.
##   godot --path . --resolution 1600x900 --position 4000,4000 -s tools/view_preview.gd -- --out=C:/dir --shots=LIST
## LIST = name:gun:look:what:seconds, comma separated. gun ak|shotgun|sniper or any gun's number or sound name, look tee|tie|laststand,
## what idle|aim|fire|reload|empty|work|draw|sprint|wall|inspect|watch|throw|drink|walk|crouch  (seconds = how far into it)
## --fov=80 the world's view, --light=day|dim|dark, --forged=N the forge's skin N on the guns

const GUNS := ["ak", "shotgun", "sniper"]
const STEP := 1.0 / 120.0

var _out := ""
var _shots: Array = []
var _fov := 80.0
var _light := "day"
var _forged := -1
var _at := -1
var _wait := 0
var _gun: Node3D
var _cam: Camera3D
var _warm := 20


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--shots="):
			for s in a.substr(8).split(","):
				_shots.append(s.split(":"))
		elif a.begins_with("--fov="):
			_fov = float(a.substr(6))
		elif a.begins_with("--light="):
			_light = a.substr(8)
		elif a.begins_with("--forged="): # the forge's skin of this number on every gun (1.31.0)
			_forged = int(a.substr(9))


func _build() -> void:
	var root := Node3D.new()
	root.name = "Stage"
	get_root().add_child(root)
	current_scene = root
	var dark := _light == "dark"
	var dim := _light == "dim"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.42, 0.52, 0.68)
	ps.sky_horizon_color = Color(0.75, 0.77, 0.80)
	ps.ground_horizon_color = Color(0.55, 0.52, 0.48)
	ps.ground_bottom_color = Color(0.30, 0.28, 0.26)
	sky.sky_material = ps
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.04 if dark else (0.35 if dim else 0.55)
	env.environment.background_energy_multiplier = 0.05 if dark else 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.ssao_enabled = true
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_energy = 0.06 if dark else (0.35 if dim else 1.1)
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.shadow_enabled = true
	root.add_child(sun)
	if dim:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(1.2, 2.6, -2.0)
		lamp.light_energy = 2.2
		lamp.omni_range = 9.0
		lamp.light_color = Color(1.0, 0.87, 0.7)
		root.add_child(lamp)
	for i in 14:
		var b := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(1, 0.4 + (i * 7 % 5) * 0.4, 1)
		b.mesh = m
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color.from_hsv(fmod(i * 0.21, 1.0), 0.25, 0.55)
		b.material_override = sm
		b.position = Vector3(-8 + (i % 7) * 2.6, m.size.y * 0.5 - 1.6, -6.0 - (i / 7) * 4.0)
		root.add_child(b)
	var floor_mesh := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(60, 0.1, 60)
	floor_mesh.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.52, 0.49, 0.44)
	floor_mesh.material_override = fmat
	floor_mesh.position = Vector3(0, -1.65, 0)
	root.add_child(floor_mesh)
	_cam = Camera3D.new()
	_cam.fov = _fov
	root.add_child(_cam)
	_cam.make_current()
	_gun = (load("res://scripts/view_gun.gd") as GDScript).new()
	_cam.add_child(_gun)
	_gun.cam = _cam


func _pose(s: PackedStringArray) -> void:
	var g := _gun
	var until := float(s[4])
	var k := GUNS.find(s[1]) # (or any gun by its number or its sound name: 5, carbine, raygun)
	g.kind = k if k >= 0 else (int(s[1]) if str(s[1]).is_valid_int() else Arsenal.called(str(s[1])))
	g.wear(s[2])
	if _forged >= 0:
		Weapons.skin = _forged
		g.forged = (1 << Arsenal.COUNT) - 1
	g.shown = true
	g.alert = true
	g.clock = 154.0
	g.on_floor = true
	g.speed = 0.0
	g.strafe = 0.0
	g.advance = 0.0
	g.sprint = false
	g.crouch = false
	g.aim = 0.0
	g.wall = 0.0
	g._t = 3.0
	g.fresh()
	var what := s[3]
	if what != "draw":
		for i in 120:
			g.frame(STEP)
	match what:
		"aim":
			g.aim = 1.0
		"fire":
			g.fired()
		"reload":
			g.reload(true, false)
		"empty":
			g.reload(true, true)
		"work":
			g.fired()
		"sprint":
			g.sprint = true
			g.speed = 8.5
			g.advance = 1.0
		"walk":
			g.speed = 5.5
			g.advance = 1.0
		"crouch":
			g.crouch = true
		"wall":
			g.wall = 1.0
		"inspect":
			g._inspects = 0
			g.inspect()
		"watch":
			g._inspects = 1
			g.inspect()
		"throw":
			g.throw()
		"drink": # (1.33.1) a bottle from the machine (Zombies)
			g.drink(Color(0.90, 0.18, 0.12))
	var t := 0.0
	while t < until:
		g.frame(minf(STEP, until - t + 0.00001))
		t += STEP


func _process(_delta: float) -> bool:
	if _cam == null:
		_build()
		return false
	if _warm > 0:
		_warm -= 1
		return false
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			get_root().get_texture().get_image().save_png("%s/%s.png" % [_out, _shots[_at][0]])
		return false
	_at += 1
	if _at >= _shots.size():
		print("[PH] view preview: %d pictures" % _shots.size())
		return true
	_pose(_shots[_at])
	_wait = 6
	return false
