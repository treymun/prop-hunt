extends SceneTree
## Pictures of the zombies of the new maps as the game poses them (1.33.0): for each one a row of frames per shot (standing,
## walking, running, sprinting, its moves, dying), three-quarters from the front. Needs a window (not --headless):
##   godot --path . --resolution 300x420 -s tools/zombie_look.gd -- --out=C:/somewhere [--kinds=butler,hazmat] [--shots=walk,run]
## Writes OUT/KIND.jpg (one row of FRAMES pictures per shot).

const FRAMES := 6
const STEP := 1.0 / 30.0
## name: [m/s, what it does ("" = only walk; claw/howl/fall_front/fall_side/fall_back = the game's calls; else a clip), seconds filmed]
const SHOTS := {
	"stand": [0.0, "", 3.0],
	"walk": [1.3, "", 1.6],
	"run": [3.4, "", 1.0],
	"sprint": [5.4, "", 0.8],
	"claw": [0.0, "claw", 1.2],
	"walk_claw": [1.3, "claw", 1.2],
	"howl": [0.0, "howl", 2.0],
	"head_hit": [1.3, "head_hit", 1.5],
	"body_hit": [1.3, "body_hit", 1.5],
	"tear": [0.0, "tear_plank", 3.0],
	"window": [0.0, "preset_slash", 2.5],
	"climb": [0.0, "climb_in", 3.0],
	"die_front": [0.0, "fall_front", 2.4],
	"die_side": [0.0, "fall_side", 2.4],
	"die_back": [0.0, "fall_back", 2.4],
	"legless": [0.8, "legless", 2.0],
}

var _out := ""
var _cam: Camera3D
var _game: Node3D


func _initialize() -> void:
	var kinds: Array = []
	var shots: Array = SHOTS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--kinds="):
			kinds = Array(a.trim_prefix("--kinds=").split(","))
		elif a.begins_with("--shots="):
			shots = Array(a.trim_prefix("--shots=").split(","))
	if kinds.is_empty():
		for k in range(ZombieBody.FIRST_CLIP, ZombieBody.FILES.size()):
			kinds.append(ZombieBody.FILES[k])
	_stage()
	_film.call_deferred(kinds, shots)


func _stage() -> void:
	_game = Node3D.new()
	root.add_child(_game)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.11, 0.11, 0.12)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_game.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0.0)
	sun.light_energy = 1.6
	_game.add_child(sun)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = PH.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	shape.position = Vector3(0, -0.5, 0)
	floor_body.add_child(shape)
	var look := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	look.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.29, 0.27)
	look.material_override = m
	floor_body.add_child(look)
	_game.add_child(floor_body)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_game.add_child(_cam)


func _film(kinds: Array, shots: Array) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	for name: String in kinds:
		var kind := ZombieBody.FILES.find(name)
		if kind < ZombieBody.FIRST_CLIP:
			print("[PH] zombie look: no clip zombie called %s" % name)
			continue
		var tall: float = ZombieBody.TALL[kind]
		var w := root.size.x
		var h := root.size.y
		var sheet := Image.create(w * FRAMES, (h + 18) * shots.size(), false, Image.FORMAT_RGB8)
		sheet.fill(Color(0.05, 0.05, 0.05))
		var row := 0
		for shot: String in shots:
			var s: Array = SHOTS[shot]
			var b := ZombieBody.make_zombie(kind, 7)
			_game.add_child(b)
			var dist := tall * 2.0 + 1.2
			_cam.position = Vector3(0.62, 0.0, -0.78).normalized() * dist + Vector3.UP * tall * 0.55
			_cam.look_at(Vector3(0.0, tall * 0.48, 0.0))
			var vel := Vector3(0, 0, -float(s[0]))
			var what: String = s[1]
			if what == "legless":
				b.lost = ZombieBody.Lost.LEGS
			for i in 36: # (into its stride)
				b.walk(STEP, vel, 0.0)
			match what:
				"", "legless":
					pass
				"claw":
					b.claw(0)
				"howl":
					b.howl()
				"head_hit":
					b.flinch_head(Vector3(0, 0, 1))
				"body_hit":
					b.flinch(Vector3(0, 0, 1))
				"fall_front", "fall_side", "fall_back":
					var dir := {"fall_front": Vector3(0, 0, 1), "fall_side": Vector3(1, 0, 0), "fall_back": Vector3(0, 0, -1)}[what] as Vector3
					b.fall(_game, dir, 0.4, false)
					b.set_process(false) # (driven from here, a frame at a time)
				_:
					b.play(what)
			var each: float = float(s[2]) / FRAMES
			for f in FRAMES:
				var t := 0.0
				while t < each - 0.001:
					if b._dead >= 0.0:
						b._process(STEP)
					else:
						b.walk(STEP, vel, 0.0)
					t += STEP
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(f * w, row * (h + 18) + 18))
			print("[PH] zombie look: %s %s%s" % [name, shot, " (death clip %s)" % b._moves.names[b._death] if b._death >= 0 else ""])
			b.queue_free()
			await process_frame
			row += 1
		sheet.save_jpg(_out.path_join(name + ".jpg"), 0.85)
	print("[PH] zombie look: done")
	quit(0)
