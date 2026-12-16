extends Node
## Films the score streaks' things up close on a plain stage (1.34.0; windowed, not --headless):
##   godot --path . --resolution 1600x900 --position 4000,4000 -s tools/run_tool.gd -- --tool=res://tools/streak_preview.gd --out=C:/dir [--shots=a,b] [--light=dim]
## (A node run by tools/run_tool.gd: the game's autoloads are there by then, which -s on its own does not have.)
## Shots: drone sentry drop crate plane rocket blast blast_late shell tablet flyover. One PNG each.

const SHOTS := ["drone", "sentry", "drop", "crate", "plane", "rocket", "blast", "blast_late", "shell", "tablet", "flyover", "mortar",
	"shield", "shield_hit", "gunship", "emp", "emp_blast", "dogs", "canister", "gunrun", "line",
	"blast_mid", "blast_wide", "wreck", "rocket_boost"] # (from "shield": 1.35.0)

var _out := ""
var _jobs: Array = []
var _dim := false
var _i := -1
var _t := 0.0
var _len := 1.0
var _stage: Node3D
var _cam: Camera3D
var _game: Node3D
var _things: Array = [] # [node, kind, state, velocity]
var _fired := false


func get_root() -> Window:
	return get_tree().root


func quit() -> void:
	get_tree().quit()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--shots="):
			_jobs = Array(a.substr(8).split(","))
		elif a == "--light=dim":
			_dim = true
	if _jobs.is_empty():
		_jobs = SHOTS.duplicate()
	DirAccess.make_dir_recursive_absolute(_out)


## A stand-in for the game: the streak looks only ask it who is looking (nobody: the enemy's colours).
func _fake_game() -> Node3D:
	var gd := GDScript.new()
	gd.source_code = "extends Node3D\nfunc local_player():\n\treturn null\nfunc get_player(_p):\n\treturn null\n"
	gd.reload()
	var n := Node3D.new()
	n.set_script(gd)
	return n


func _build() -> void:
	if _stage != null:
		_stage.queue_free()
	_things.clear()
	_fired = false
	_stage = Node3D.new()
	get_root().add_child(_stage)
	get_tree().current_scene = _stage
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.36, 0.5, 0.72)
	ps.sky_horizon_color = Color(0.74, 0.78, 0.84)
	sky.sky_material = ps
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.2 if _dim else 0.6
	env.environment.background_energy_multiplier = 0.15 if _dim else 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.glow_enabled = true
	_stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 0.15 if _dim else 1.1
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var floor_ := StaticBody3D.new()
	floor_.collision_layer = PH.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200)
	cs.shape = bs
	cs.position.y = -0.5
	floor_.add_child(cs)
	var fm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	fm.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.4, 0.37)
	mat.roughness = 0.9
	fm.material_override = mat
	floor_.add_child(fm)
	_stage.add_child(floor_)
	for i in 10: # a few walls and boxes to stand things against
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.2, 0.8 + (i * 7 % 5) * 0.5, 1.2)
		b.mesh = bm
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Color(0.55, 0.45, 0.35).lerp(Color(0.35, 0.4, 0.45), float(i % 3) / 2.0)
		b.material_override = m2
		b.position = Vector3(-9 + i * 2.1, bm.size.y * 0.5, -9.0 - (i % 3) * 1.5)
		_stage.add_child(b)
	_game = _fake_game()
	_stage.add_child(_game)
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_stage.add_child(_cam)
	_cam.make_current()


func _thing(kind: int, at: Vector3, yaw: float, pitch := 0.0, extra := 0.0, vel := Vector3.ZERO) -> Node3D:
	var v := StreakLook.make(kind, 99, _game)
	_game.add_child(v)
	v.global_position = at
	StreakLook.after(v, kind, _game)
	_things.append([v, kind, [kind, 99, 0, at, yaw, pitch, extra, 0], vel])
	return v


## A grey stand-in person (for the Shield Drone to keep to).
func _dummy_man(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.3
	c.height = 1.8
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.52, 0.55)
	m.material_override = mat
	_stage.add_child(m)
	m.position = at + Vector3.UP * 0.9


func _look(from: Vector3, at: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)


func _setup(name: String) -> void:
	_build()
	_len = 1.2
	match name:
		"drone":
			_thing(Streaks.DRONE, Vector3(0, 1.7, 0), 0.5, -0.1)
			_look(Vector3(-1.4, 2.1, -1.6), Vector3(0, 1.6, 0))
		"sentry":
			_thing(Streaks.SENTRY, Vector3(0, 0, 0), 0.7)
			_look(Vector3(-2.6, 1.6, -1.2), Vector3(0, 0.8, 0))
			_len = 1.4
		"drop":
			var v := _thing(Streaks.DROP, Vector3(0, 9, 0), 0.3, 0.0, 0.0, Vector3(0, -3.0, 0))
			v.get_meta("friend", false)
			_look(Vector3(-6, 1.6, -7), Vector3(0, 5.5, 0))
			_len = 0.8
		"crate":
			var v := _thing(Streaks.DROP, Vector3(0, 0, 0), 0.3, 0.0, 1.0)
			StreakLook.landed(v)
			_look(Vector3(-2.4, 1.7, -2.6), Vector3(0, 0.7, 0))
			_len = 0.75
		"plane":
			_thing(Streaks.SWEEP, Vector3(-6, 7, 0), -PI * 0.5, 0.0, 0.0, Vector3(22, 0, 0))
			_look(Vector3(6, 3.5, 14), Vector3(8, 6.5, 0))
			_len = 1.3
		"rocket":
			_thing(Streaks.ROCKET, Vector3(0, 9, 0), 0.4, -0.9, 0.0, Vector3(-2.5, -6.5, -3.0) * 0.4)
			_look(Vector3(-5, 4.5, -6), Vector3(0, 7, 0))
			_len = 1.0
		"blast", "blast_late", "blast_mid":
			_look(Vector3(-7, 3.0, -9), Vector3(0, 1.4, 0))
			_len = {"blast": 0.16, "blast_mid": 0.5, "blast_late": 1.3}[name]
		"blast_wide":
			_look(Vector3(-16, 6.0, -20), Vector3(0, 3.0, 0))
			_len = 0.8
		"wreck":
			_look(Vector3(-3.5, 1.8, -4.5), Vector3(0, 0.8, 0))
			_len = 0.3
		"rocket_boost":
			_thing(Streaks.ROCKET, Vector3(0, 9, 0), 0.4, -0.9, 1.0, Vector3(-2.5, -6.5, -3.0) * 0.4)
			_look(Vector3(-5, 4.5, -6), Vector3(0, 7, 0))
			_len = 1.0
		"shell":
			StreakLook.shell(_game, Vector3(0, 0, 0), 1.25)
			_look(Vector3(-6, 3, -7), Vector3(0, 2.5, 0))
			_len = 0.95
		"shield", "shield_hit":
			_dummy_man(Vector3(0, 0, 0))
			_thing(Streaks.SHIELD, Vector3(0.62, 2.05, 0.35), 0.0, 0.0, 1.0)
			_look(Vector3(-2.2, 2.0, -3.2), Vector3(0.2, 1.4, 0))
			_len = 0.9 if name == "shield_hit" else 1.0
		"gunship":
			_thing(Streaks.GUNRUN, Vector3(-10, 8, 0), -PI * 0.5, -0.2, 1.0, Vector3(30, -2, 0))
			_look(Vector3(4, 3.0, 16), Vector3(4, 6.0, 0))
			_len = 0.75
		"emp":
			_thing(Streaks.EMP, Vector3(0, 0, 0), 0.6, 0.0, 0.45)
			_look(Vector3(-1.6, 1.2, -1.8), Vector3(0, 0.45, 0))
			_len = 1.2
		"emp_blast":
			_thing(Streaks.EMP, Vector3(0, 0, 0), 0.6, 0.0, 1.0)
			_look(Vector3(-9, 3.5, -12), Vector3(0, 1.5, 0))
			_len = 0.3
		"dogs":
			_thing(Streaks.DOGS, Vector3(-0.8, 0, 0), 0.3, 5.0, 1.0)
			_thing(Streaks.DOGS, Vector3(0.9, 0, 0.8), 0.5, 3.0, 0.6)
			_look(Vector3(-2.6, 1.3, -3.0), Vector3(0, 0.5, 0.3))
			_len = 1.1
		"canister":
			StreakLook.canister(_game, Vector3(0, 0, 0), 0.9)
			SmokeCloud.pop(_game, Vector3(0.6, 0, 0.4)) # (as the game does when it lands)
			_look(Vector3(-2.2, 1.0, -2.6), Vector3(0, 0.3, 0))
			_len = 1.4
		"gunrun":
			_look(Vector3(-10, 3.5, -8), Vector3(0, 0.5, 0))
			_len = 0.9
		"line":
			var ring := StreakLook.aim_ring()
			_stage.add_child(ring)
			var ln := StreakLook.aim_line(Streaks.GUNRUN_LENGTH)
			_stage.add_child(ln)
			ln.position = Vector3(0, 0.05, 0)
			ln.rotation.y = 0.5
			_look(Vector3(-3, 2.2, 9), Vector3(0, 0, -8))
		"tablet":
			var t := StreakLook.model("tablet", 0.27, 180.0, true)
			StreakLook.light_screen(t)
			_stage.add_child(t)
			t.position = Vector3(0, 1.4, 0)
			t.rotation_degrees.x = -30
			_look(Vector3(0, 1.62, 0.32), Vector3(0, 1.4, 0))
		"mortar":
			var ring := StreakLook.aim_ring()
			_stage.add_child(ring)
			ring.position = Vector3(0, 0.08, 0)
			for k in 3:
				StreakLook.shell(_game, Vector3(cos(k * 2.1) * 2.6, 0, sin(k * 2.1) * 2.6), 1.6 + k * 0.3)
			_look(Vector3(-7, 2.2, -9), Vector3(0, 2.2, 0))
			_len = 1.0
		"flyover":
			StreakLook.flyover(_game, Vector3(0, 20, 0), PI * 0.5, false)
			_look(Vector3(-4, 1.7, 22), Vector3(0, 22, 0))
			_cam.fov = 70.0
			_len = 3.3


func _process(delta: float) -> void:
	if _i < 0 or _t >= _len:
		if _i >= 0:
			var img := get_root().get_texture().get_image()
			img.save_png("%s/%s.png" % [_out, _jobs[_i]])
			print("[PH] streak preview: %s" % _jobs[_i])
		_i += 1
		if _i >= _jobs.size():
			quit()
			return
		_t = 0.0
		_setup(_jobs[_i])
		return
	_t += delta
	var name: String = _jobs[_i]
	if name == "shield_hit" and not _fired and _t > 0.55:
		_fired = true
		StreakLook.shield_hit(_things[0][0], Vector3(-1.5, 1.4, -2.5))
	if name == "emp_blast" and not _fired and _t > 0.05:
		_fired = true
		StreakLook.emp_blast(_game, Vector3.ZERO)
	if name == "gunrun" and fmod(_t, 0.06) < delta:
		var x := -12.0 + _t * 26.0
		StreakLook.gun_round(_game, Vector3(x * 0.3, 0, x), Vector3(x * 0.3, 18, x - 30), true)
	if name == "wreck" and not _fired and _t > 0.05:
		_fired = true
		StreakLook.wreck(_game, Vector3(0, 0.6, 0), Streaks.SENTRY)
	if name.begins_with("blast") and not _fired and _t > 0.05:
		_fired = true
		StreakLook.blast(_game, Vector3.ZERO, Streaks.ROCKET)
	if name == "sentry" and _t > 1.0 and fmod(_t, 0.13) < delta:
		var v: Node3D = _things[0][0]
		var dir := -v.global_basis.z
		var from := v.global_position + Vector3.UP * 0.95 + dir * 0.4
		Fx.muzzle_flash(_game, from + dir * 0.55, dir, 0.7, false)
		Fx.tracer(_game, from + dir * 0.6, from + dir * 30.0, Color(1.0, 0.85, 0.5), 0.03, 0.9)
		StreakLook.kick(v)
	for t: Array in _things:
		var st: Array = t[2]
		st[3] = (st[3] as Vector3) + (t[3] as Vector3) * delta
		StreakLook.update(t[0], t[1], st, delta, true)
	return
