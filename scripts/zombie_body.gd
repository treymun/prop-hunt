class_name ZombieBody
extends HunterBody
## The undead of the zombie mode (1.30.0): the people's steps and falls (HunterBody) in models of their own, but stooped, with a
## leg that drags, a crooked neck and arms that reach for whoever is in front. Horde tells it where to go; it climbs out
## of the floor, claws, screams and goes limp when it is put down.

## The first six are posed from code (1.30.0). The ones of the new maps (1.33.0) play clips (ZombieMoves): three of them for each
## map, then that map's special-round creature and its boss.
enum K { MAN, WOMAN, PYJAMA, NURSE, RUNNER, BRUTE,
	BUTLER, DIGGER, MOURNER, CRAWLER, GRAVEKEEPER, COMMUTER, TRACKMAN, ENGINEER, SPARK, HAZMAT, CANNERY, FISHER, BARKER, WRETCH, DIVER }
const FILES := ["man", "woman", "pyjama", "nurse", "runner", "brute",
	"butler", "digger", "mourner", "crawler", "gravekeeper", "commuter", "trackman", "engineer", "spark", "hazmat", "cannery", "fisher",
	"barker", "wretch", "diver"]
const TALL := [1.78, 1.68, 1.80, 1.66, 1.78, 2.35, 1.80, 1.76, 1.70, 1.80, 2.45, 1.78, 1.82, 1.80, 1.82, 2.40, 1.76, 1.80, 1.78, 1.86, 2.45] # m
const FIRST_CLIP := K.BUTLER
enum Role { PLAIN, SPECIAL, BOSS }
const ROLE := [0, 0, 0, 0, 0, 2, 0, 0, 0, 1, 2, 0, 0, 0, 1, 2, 0, 0, 0, 1, 2]
const FILE_TALL := 1.8
const JOINTS := 17 # (no twist bones, no fingers)
const STOOP := [[0.16, 0.34], [0.14, 0.30], [0.26, 0.42], [0.12, 0.24], [0.30, 0.38], [0.20, 0.26]] # how far the back bends (radians; code poses only)
const CLAW := 0.8 # s
const SMASH := 1.25
const RISE := 1.7
const SINK := 1.0 # and back into the floor
const SCREAM := 1.5
const MOST_LIMP := 5 # bodies that go limp at once; any more just fall
const LIMP_FAR := 14.0 # m: and so do those nobody sees well
## The eyes: up from the head's joint, forward, half of what is between them, and how far the face sits beside the joint (in the
## model's own metres).
const EYES := [Vector4(0.030, 0.112, 0.0355, 0.0), Vector4(0.056, 0.095, 0.0355, 0.011), Vector4(0.048, 0.098, 0.0365, 0.0),
	Vector4(0.040, 0.102, 0.0345, 0.010), Vector4(0.048, 0.089, 0.0335, 0.0), Vector4(0.024, 0.113, 0.0345, 0.004)]
const EYE := 0.0095
## The ones that play clips: each eye on its own (their faces are not all straight), beside, up and forward of the head's joint
## (forward is -z), in the model's own metres. Set on close-ups of each model with the face's surface found by a ray.
const EYE_AT := [
	[Vector3(0.0375, 0.0515, -0.0613), Vector3(-0.0325, 0.0505, -0.0602)], # butler
	[Vector3(0.0475, 0.0675, -0.0929), Vector3(-0.0250, 0.0665, -0.0966)], # digger
	[Vector3(0.0235, 0.0480, -0.0918), Vector3(-0.0460, 0.0480, -0.0960)], # mourner
	[Vector3(0.0350, 0.0620, -0.1078), Vector3(-0.0450, 0.0610, -0.1049)], # crawler
	[Vector3(0.0375, 0.0130, -0.0931), Vector3(-0.0225, 0.0130, -0.1029)], # gravekeeper (in the mask's eye holes)
	[Vector3(0.0475, 0.0375, -0.1100), Vector3(-0.0250, 0.0375, -0.1144)], # commuter
	[Vector3(0.0250, 0.0500, -0.0913), Vector3(-0.0450, 0.0460, -0.0847)], # trackman
	[Vector3(0.0468, 0.0472, -0.0772), Vector3(-0.0153, 0.0553, -0.0764)], # engineer
	[Vector3(0.0250, 0.0515, -0.1009), Vector3(-0.0450, 0.0410, -0.0975)], # spark
	[Vector3(0.0505, -0.0330, -0.1890), Vector3(-0.0475, -0.0280, -0.1891)], # hazmat (on the mask's glasses)
	[Vector3(0.0350, 0.0435, -0.0999), Vector3(-0.0340, 0.0450, -0.0964)], # cannery
	[Vector3(0.0400, 0.0700, -0.1050), Vector3(-0.0325, 0.0700, -0.1037)], # fisher
	[Vector3(0.0598, 0.0660, -0.1041), Vector3(-0.0052, 0.0783, -0.1106)], # barker
	[Vector3(0.0325, 0.0435, -0.1100), Vector3(-0.0275, 0.0420, -0.1100)], # wretch (behind the hair)
	[Vector3(0.0320, 0.0800, -0.1508), Vector3(-0.0320, 0.0800, -0.1490)], # diver (on the helmet's window)
]
const ORANGE := Color(1.0, 0.72, 0.15)
const EYE_COLOR := [ORANGE, ORANGE, ORANGE, Color(0.45, 1.0, 0.35), Color(1.0, 0.30, 0.10), Color(1.0, 0.12, 0.06),
	ORANGE, ORANGE, ORANGE, Color(1.0, 0.16, 0.06), Color(1.0, 0.32, 0.08), ORANGE, ORANGE, ORANGE, Color(0.55, 0.85, 1.0),
	Color(0.78, 1.0, 0.22), ORANGE, ORANGE, ORANGE, Color(0.5, 1.0, 0.3), Color(1.0, 0.48, 0.1)]


## The big ones (the brute, and each new map's boss): their own health bar, charge, slam and room.
static func is_boss(k: int) -> bool:
	return ROLE[k] == Role.BOSS


static var _scenes := {}
static var _skins := {}
static var _limp_now := 0

var kind := K.MAN
var size := 1.0
var hungry := 0.0 # 0..1: somebody is close, the arms come up
var wild := 0.0 # 0..1: in a frenzy (the nurse screamed)
var eyes: MeshInstance3D
var _seed := 0.0
var _stoop := 0.25
var _tilt := 0.0
var _bad := 0 # the leg that drags
var _drag := 0.5
var _reach := [0.8, 0.3]
var _arm_len := 0.5
var _claw := -1.0
var _claw_arm := 0
var _both := false
var _up := 1.0 # 0 = still under the floor
var _sinks := false
var _howl := -1.0
var _jerk := Vector3.ZERO
var _jerk_to := Vector3.ZERO
var _jerk_t := 0.0
var _popped := false
var _is_limp := false


## How much bigger than its file one of them is: the server works it out the same way to know where the head is.
static func size_of(what: int, seed_of: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of * 7919 + 13
	return float(TALL[what]) / FILE_TALL * (rng.randf_range(0.95, 1.04) if what != K.BRUTE and ROLE[what] != Role.BOSS else 1.0)


static func make_zombie(what: int, seed_of: int) -> ZombieBody:
	var b := ZombieBody.new()
	b.name = "Visual"
	b.kind = what as K
	if not _scenes.has(what):
		_scenes[what] = load("res://assets/zombies/%s.glb" % FILES[what])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of * 7919 + 13
	b.size = size_of(what, seed_of)
	rng.randf() # (the size was the first roll)
	b._seed = rng.randf() * 40.0
	b._t = b._seed
	if what >= FIRST_CLIP:
		b._pick = rng.randi()
		var m0: Node = (_scenes[what] as PackedScene).instantiate()
		b.add_child(m0)
		b._bind(m0)
		b.scale = Vector3.ONE * b.size
		return b
	b._stoop = rng.randf_range(STOOP[what][0], STOOP[what][1])
	b._tilt = rng.randf_range(0.10, 0.34) * (1.0 if rng.randf() < 0.5 else -1.0) * (1.0 if what != K.BRUTE else 0.35)
	b._bad = rng.randi() % 2
	b._drag = rng.randf_range(0.35, 0.8) if what != K.RUNNER and what != K.BRUTE else 0.0
	var first := rng.randi() % 2
	b._reach = [0.0, 0.0]
	b._reach[first] = rng.randf_range(0.55, 0.95)
	b._reach[1 - first] = rng.randf_range(0.0, 0.75)
	if what == K.BRUTE:
		b._reach = [0.12, 0.12]
	var m: Node = (_scenes[what] as PackedScene).instantiate()
	b.add_child(m)
	b._bind(m)
	b.scale = Vector3.ONE * b.size
	return b


func _bind(m: Node) -> void:
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	mesh = sk.find_children("*", "MeshInstance3D", true, false)[0]
	mount = Node3D.new()
	add_child(mount)
	for i in COUNT:
		var bi := sk.find_bone(NAMES[i]) if i < JOINTS else -1
		_bone.append(bi)
		var r := sk.get_bone_global_rest(bi) if bi >= 0 else Transform3D.IDENTITY
		_rest.append(r)
		_j.append(r.origin)
		_d.append(Transform3D.IDENTITY)
	_f_now = [fingers("relax"), fingers("relax")]
	_sh = (_j[B.UAL] + _j[B.UAR]) * 0.5
	for i in 2:
		_level.append(Basis.IDENTITY)
		_high.append(_j[B.FL if i == 0 else B.FR].y)
	_arm_len = _j[B.UAL].distance_to(_j[B.LAL]) + _j[B.LAL].distance_to(_j[B.HAL])
	_stand_still()
	mesh.extra_cull_margin = 1.0
	MapWeather.dry(mesh)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # (see HordeGloom.patch)
	_dress(_skin(kind, mesh))
	_light_eyes()
	if kind >= FIRST_CLIP:
		_start_clips()


static func _skin(what: int, mi: MeshInstance3D) -> Material:
	if not _skins.has(what):
		var m: BaseMaterial3D = (mi.mesh.surface_get_material(0) as BaseMaterial3D).duplicate()
		m.metallic_specular = 0.35
		m.rim_enabled = true # (so that they stand out a little against a dark corner)
		m.rim = 0.35
		m.rim_tint = 0.6
		_skins[what] = m
	return _skins[what]


static var _eye_mesh: SphereMesh
static var _eye_glow := {}


func _light_eyes() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _eye_mesh == null:
		_eye_mesh = SphereMesh.new()
		_eye_mesh.radius = 1.0
		_eye_mesh.height = 2.0
		_eye_mesh.radial_segments = 8
		_eye_mesh.rings = 4
	var hook := BoneAttachment3D.new()
	hook.bone_name = NAMES[B.HEAD]
	sk.add_child(hook)
	var e: Vector4 = EYES[kind] if kind < FIRST_CLIP else Vector4.ZERO
	var to_bone := _rest[B.HEAD].affine_inverse()
	for s: float in [-1.0, 1.0]:
		var ball3 := MeshInstance3D.new()
		ball3.mesh = _eye_mesh
		ball3.material_override = _glow(_eye_color())
		ball3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at := Vector3(s * e.z + e.w, e.x, -e.y) if kind < FIRST_CLIP else (EYE_AT[kind - FIRST_CLIP][0 if s > 0.0 else 1] as Vector3)
		ball3.transform = to_bone * Transform3D(Basis.from_scale(Vector3(EYE * 1.2, EYE * 0.75, EYE)), _j[B.HEAD] + at)
		ball3.name = "Eye"
		hook.add_child(ball3)


func _eye_color() -> Color:
	return EYE_COLOR[kind]


static func _glow(c: Color) -> StandardMaterial3D:
	if not _eye_glow.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.2
		_eye_glow[c] = m
	return _eye_glow[c]


func _make_face(_delta: float) -> void:
	pass


func _set_face(_f: Vector3) -> void:
	pass


# ------------------------------------------------------------------ what it does

func claw(arm: int, both := false) -> void:
	_claw = 0.0
	_claw_arm = arm
	_both = both
	if kind >= FIRST_CLIP:
		if both and ROLE[kind] == Role.BOSS:
			play("boss_slam", arm == 0, false, SMASH * 1.6)
		else:
			play("preset_slash", arm == 0, false, CLAW * 1.5) # (motion capture: the blow lands two thirds in, at CLAW)


func howl() -> void:
	_howl = 0.0
	if kind >= FIRST_CLIP:
		play("boss_roar" if ROLE[kind] == Role.BOSS else "scream2", false, false, SCREAM * 1.3)


## A shot: the jolt the people have, and the clip zombies also flinch over their walk (not at every pellet; bosses shrug it off).
func flinch(dir: Vector3) -> void:
	super.flinch(dir)
	_hit_clip(dir, false)


## A shot in the head: it snaps back.
func flinch_head(dir: Vector3) -> void:
	super.flinch(dir)
	_hit_clip(dir, true)


func _hit_clip(dir: Vector3, head: bool) -> void:
	if kind < FIRST_CLIP or _moves == null or ROLE[kind] == Role.BOSS or _dead >= 0.0 or lost & Lost.LEGS or _hit_t < 0.7:
		return
	var now := playing()
	if now != "" and not now.begins_with("preset_hit"):
		return # (a blow or a scream goes on)
	_hit_t = 0.0
	if head:
		play("preset_hit_head", false, false, _moves.length(_moves.find("preset_hit_head")) / 1.25)
	elif absf(dir.x) > 0.7 * Vector2(dir.x, dir.z).length():
		play("preset_hit_side", dir.x < 0.0, false, _moves.length(_moves.find("preset_hit_side")) / 1.2)
	else:
		var c := "preset_hit_body" if (_pick + int(_t * 3.0)) % 2 == 0 else "preset_hit_stomach"
		play(c, (_pick / 2) % 2 == 1, false, _moves.length(_moves.find(c)) / 1.2)


func climb_out() -> void:
	_up = 0.0
	position.y = -TALL[kind]


func sink() -> void:
	_sinks = true


func rising() -> bool:
	return _up < 1.0


## One frame. `vel` in the body's own axes, in metres.
func walk(delta: float, vel: Vector3, yaw: float) -> void:
	if frost > 0.0: # (1.33.0) frozen by the Cryo-Blaster: it stands as it was, iced over
		frost -= delta
		if frost <= 0.0:
			for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
				m.material_overlay = null
		return
	_jerk_t -= delta
	if _jerk_t <= 0.0: # a twitch now and then
		_jerk_t = randf_range(0.3, 2.4)
		_jerk_to = Vector3(randf_range(-0.16, 0.12), randf_range(-0.34, 0.34), randf_range(-0.22, 0.22)) if randf() < 0.6 else Vector3.ZERO
	_jerk = _jerk.lerp(_jerk_to, 1.0 - exp(-delta * 9.0))
	if _claw >= 0.0:
		_claw += delta / (SMASH if _both else CLAW)
		if _claw >= 1.0:
			_claw = -1.0
	if _howl >= 0.0:
		_howl += delta / SCREAM
		if _howl >= 1.0:
			_howl = -1.0
	if _sinks or _up < 1.0:
		_up = minf(_up + delta / RISE, 1.0) if not _sinks else maxf(_up - delta / SINK, 0.0)
		position.y = -(1.0 - smoothstep(0.0, 0.86, _up)) * float(TALL[kind]) * 0.98
	elif position.y != 0.0:
		position.y = 0.0
	if kind >= FIRST_CLIP:
		_clip_walk(delta, vel / size)
		return
	step(delta, vel / size, false, 0.0, yaw, false)


func _pose(delta: float, dirv: Vector3, speed: float) -> void:
	_turn_hips(delta, dirv, speed)
	var heavy := kind == K.BRUTE
	var gait := _walk
	var stand := 1.0 - _walk
	var left := cos((_phase - 0.04) * TAU) * gait
	var sink := cos((2.0 * _phase - _duty) * TAU) * gait
	var over := cos((_phase - _duty * 0.5) * TAU) * gait # 1 = over the left foot, -1 = over the right one
	var running := smoothstep(0.56, 0.36, _duty)
	var breathe := sin(_t * 1.5)
	var bad := maxf(over * (1.0 if _bad == 0 else -1.0), 0.0) * _drag * (1.0 - _run * 0.7) # the weight is on the bad leg
	var out := sin(clampf(_up, 0.0, 1.0) * PI) # climbing out of the floor
	var drop := 0.035 + _walk * lerpf(0.04, 0.10, _run) - _dip + sink * lerpf(-0.006, 0.035, running) + bad * 0.05 + stand * breathe * 0.004
	var sway := stand * sin(_t * 0.8) * 0.03 + over * -0.02
	var lean := _stoop * lerpf(1.0, 0.8, _run) + _run * 0.26 - _push.z + out * 0.35 + wild * 0.06 - _dip * 0.8
	var side := clampf(_move.x, -5.0, 5.0) / 5.0 * 0.1 + _push.x
	# the blow: the body goes with it
	var wind := 0.0 # drawing back
	var hit := 0.0 # ...and striking
	if _claw >= 0.0:
		var at := 0.42 if not _both else 0.5
		wind = smoothstep(0.0, at * 0.8, _claw) * (1.0 - smoothstep(at * 0.85, at * 1.15, _claw))
		hit = smoothstep(at * 0.85, at * 1.2, _claw) * (1.0 - smoothstep(0.66, 1.0, _claw))
	lean += hit * (0.34 if not _both else 0.62) - wind * (0.16 if not _both else 0.34)
	drop += hit * (0.04 if not _both else 0.13)
	var cry := 0.0
	if _howl >= 0.0:
		cry = smoothstep(0.0, 0.18, _howl) * (1.0 - smoothstep(0.8, 1.0, _howl))
		lean -= cry * 0.45
	var twist := left * lerpf(0.10, 0.2, _run) + (hit - wind * 0.8) * 0.55 * (1.0 if _claw_arm == 1 else -1.0) * (0.0 if _both else 1.0)
	var hips_at := _j[B.HIPS] + Vector3(sway, -drop, 0.0) + Basis(Vector3.UP, _hip_yaw) * Vector3(-over * 0.026, 0, 0)
	hips_at.y -= _reach_down(delta, hips_at)
	var hips := Basis.from_euler(Vector3(-lean * 0.35 + _flinch.z * 0.2, 0, -side * 0.5 + sway * 0.8 - _flinch.x * 0.18 + bad * 0.10 * (1.0 if _bad == 0 else -1.0))) \
		* Basis.from_euler(Vector3(0, _hip_yaw - left * lerpf(0.07, 0.12, _run), -over * 0.06))
	_d[B.HIPS] = Transform3D(hips, hips_at) * Transform3D(Basis.IDENTITY, -_j[B.HIPS])
	var roll := -side * 0.8 - over * lerpf(0.07, 0.05, _run) * (0.6 if heavy else 1.0) + _tilt * 0.22 - _flinch.x * 0.55 + stand * sin(_t * 0.8 + 1.0) * 0.04
	var chest := Basis.from_euler(Vector3(-lean + breathe * 0.02 + _flinch.z * 0.65 - sink * 0.02, _hip_yaw * 0.16 * _walk + twist + _lag + _jerk.y * 0.2, roll))
	_face_to(B.SPINE, B.HIPS, _between(hips, chest, 0.55))
	_face_to(B.CHEST, B.SPINE, chest)
	# the head hangs to one side but the eyes stay on you
	var nod := -lean * 0.28 + _jerk.x + _flinch.z * 0.5 + cry * 0.85 + sink * 0.03 - hit * 0.15
	var head := Basis.from_euler(Vector3(nod, _jerk.y - _lag * 0.2 + twist * 0.25, _tilt + _jerk.z + over * 0.05 + (sin(_t * 31.0) * 0.06 * cry)))
	_face_to(B.NECK, B.CHEST, _between(chest, head, 0.45))
	_face_to(B.HEAD, B.NECK, head)
	for i in 2:
		_shrug[i] = 0.015 + breathe * 0.004 + (0.03 if i == _bad else 0.0)
	_legs(delta)
	_dead_arms(left, wind, hit, cry, out)


## Not quite down to the floor and up again: one foot drags.
func _ankle(i: int) -> Vector3:
	var a := super._ankle(i)
	if i == _bad and _drag > 0.0:
		a.y = lerpf(a.y, minf(a.y, _high[i] + 0.012), _drag * (1.0 - _run))
	return a


## Each arm hangs, reaches out, or is at work.
func _dead_arms(left: float, wind: float, hit: float, cry: float, out: float) -> void:
	var chest := _d[B.CHEST]
	var upright := chest.basis.transposed() # (the reach is level whatever the back does)
	var heavy := kind == K.BRUTE
	for i in 2:
		var ua := B.UAL if i == 0 else B.UAR
		var sgn := -1.0 if i == 0 else 1.0
		var sh := _j[ua]
		var fwd := left * (-1.0 if i == 0 else 1.0) # (the arm goes against the leg)
		var lift: float = clampf(lerpf(float(_reach[i]), 1.0, hungry * 0.9) * (1.0 if not heavy else 0.5), 0.0, 1.0)
		lift = lerpf(lift, lift * 0.75 + 0.1, _run)
		var wob := Vector3(sin(_t * 1.3 + i * 2.1), sin(_t * 1.9 + i * 1.3), sin(_t * 1.1 + i)) * 0.035
		var hang := Vector3(sgn * (0.07 if not heavy else 0.16), -_arm_len * 0.95, -0.03 - fwd * lerpf(0.13, 0.3, _run))
		hang.y += _run * 0.1
		var grab := Vector3(sgn * 0.02 + sgn * 0.03 * (1.0 - hungry), lerpf(-0.10, -0.02, hungry) + fwd * 0.05 + _run * -0.06, -_arm_len * lerpf(0.82, 0.93, hungry)) + wob
		var to := hang.lerp(upright * grab, lift)
		var pole := Vector3(sgn * 0.5, 0.0, 1.0).lerp(Vector3(sgn * 0.3, -1.0, 0.1), lift)
		var droop := lerpf(0.10, 0.5, lift) * (1.0 - hungry * 0.55)
		if _claw >= 0.0 and (_both or i == _claw_arm):
			var back := Vector3(sgn * 0.26, 0.34, 0.02) if not _both else Vector3(sgn * 0.10, _arm_len * 0.92, -0.10)
			var down := Vector3(-sgn * 0.26, -0.22, -_arm_len * 0.82) if not _both else Vector3(-sgn * 0.03, -0.30, -_arm_len * 0.86)
			to = to.lerp(upright * back, wind)
			to = to.lerp(upright * down, hit)
			pole = pole.lerp(Vector3(sgn, 0.1, 0.5), maxf(wind, hit))
			droop *= 1.0 - maxf(wind, hit) * 0.8
		if cry > 0.0: # arms flung wide and back
			to = to.lerp(Vector3(sgn * _arm_len * 0.72, -0.22, 0.16 + sin(_t * 28.0 + i) * 0.015), cry)
			pole = pole.lerp(Vector3(sgn * 0.3, -0.6, 1.0), cry)
		if out > 0.0 and _up < 0.75: # up through the floor, hands first
			var grip := 1.0 - smoothstep(0.45, 0.75, _up)
			to = to.lerp(upright * Vector3(sgn * 0.07, _arm_len * (0.9 - 0.12 * sin(_t * 9.0 + i * 2.0)), -0.16), grip)
			pole = pole.lerp(Vector3(sgn, -0.2, -0.4), grip)
		_limb(ua, chest * (sh + to), _elbow_rest(ua), chest.basis * pole)
		var elbow := _d[ua + 1] * _j[ua + 1]
		var end := _d[ua + 1] * _j[ua + 2]
		var fore := (end - elbow).normalized()
		var along := fore.slerp(Vector3.DOWN, droop) if fore.dot(Vector3.DOWN) > -0.95 else fore
		_d[ua + 2] = Transform3D(Basis(Quaternion(fore, along.normalized())) * _d[ua + 1].basis, end) * Transform3D(Basis.IDENTITY, -_j[ua + 2])


func _apply() -> void:
	var g: Array[Transform3D] = []
	for i in JOINTS:
		var t := _d[i] * _rest[i]
		g.append(t)
		var p: int = PARENTS[i]
		sk.set_bone_pose(_bone[i], (g[p].affine_inverse() * t if p >= 0 else t).orthonormalized())
	if _popped:
		sk.set_bone_pose_scale(_bone[B.HEAD], Vector3.ONE * 0.01)
	if lost != 0: # (what was shot off shrinks into the joint it hung from)
		for b: int in [B.LAL, B.LAR, B.LLL, B.LLR]:
			if lost & int(LOST_BIT[b]) != 0:
				sk.set_bone_pose_scale(_bone[b], Vector3.ONE * 0.01)


# ------------------------------------------------------------------ put down

## This very body falls (nobody needs it any more): out of its walker, into the world. `dir` = the way the shot flew.
func fall(game: Node3D, dir: Vector3, power: float, headless: bool) -> void:
	var at := global_position
	var yaw := global_basis.get_euler().y
	get_parent().remove_child(self)
	game.add_child(self)
	name = "Fallen"
	transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	_popped = headless
	_dead_bones = _d.duplicate()
	_plan_fall(Vector3(dir.x, 0, dir.z), power)
	_dead = 0.0
	_fade_at = 3.4 if kind != K.BRUTE else 6.0
	if kind >= FIRST_CLIP:
		_pick_death(dir, power)
	for e in sk.find_children("Eye*", "MeshInstance3D", true, false):
		e.visible = false
	_apply()


func _go_limp(s: float, delta: float) -> void:
	if _doll == null and not _is_limp:
		_is_limp = true
		var cam := get_viewport().get_camera_3d()
		if _limp_now < MOST_LIMP and cam != null and cam.global_position.distance_to(global_position) < LIMP_FAR and not cam.is_position_behind(global_position):
			var flat: Array[Transform3D] = []
			flat.resize(COUNT)
			flat.fill(Transform3D.IDENTITY)
			var at_rest := _doll_points(flat)
			for i in at_rest.size():
				at_rest[i] *= size
			_limp_now += 1
			_doll = Ragdoll.new(at_rest, global_transform * _doll_points(_d), get_world_3d().direct_space_state,
				_fall_way * (2.6 if _fall_kind == Fall.THROWN else 0.5) + Vector3.UP * (1.5 if _fall_kind == Fall.THROWN else 0.0))
	if _doll == null:
		return
	_doll.step(delta, global_transform * _doll_points(_d), clampf(1.0 - s / 0.8, 0.0, 1.0))
	_from_doll()


## Lying still: nothing to work out any more until it fades.
func _process(delta: float) -> void:
	if _dead > 0.0 and _dead < _fade_at and (_doll != null and _doll.still or _dead > 2.6 and _doll == null and _death < 0 or _death >= 0 and _dead > _death_len + 0.4):
		_dead += delta * pace
		return
	super._process(delta)


func _exit_tree() -> void:
	if _doll != null:
		_doll = null
		_limp_now -= 1


# ------------------------------------------------------------------ clips (the zombies of the new maps, 1.33.0)

const QUICK := 2.6 # m/s: from here on it runs ...
const QUICKEST := 4.6 # ... and from here on it sprints
const BOSS_QUICK := 3.4 # (the big ones only walk or charge)
const GAIT_HOLD := 0.6 # s a gait is kept at least: no flicking between two
const FADE := 0.3 # s from one gait into another
const ACT_IN := 0.12 # s a move of its own fades in ...
const ACT_OUT := 0.2 # ... and out
const TURN := 1.2 # radians the body turns towards where it goes (the walk clips go straight ahead)
## How much of a move of its own each bone takes while it walks: the arms and the back do it, the legs keep walking.
const UPPER := [0.0, 0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0]
## Each bone's partner on the other side (a mirrored move: the other hand does it).
const SWAP := [0, 1, 2, 3, 4, 11, 12, 13, 14, 15, 16, 5, 6, 7, 8, 9, 10]
const LOST_BIT := {B.LAL: 2, B.LAR: 4, B.LLL: 8, B.LLR: 8}
enum Lost { HEAD = 1, ARM_L = 2, ARM_R = 4, LEGS = 8 }

var lost := 0 # Lost: what was shot off
var frost := 0.0 # (1.33.0) s it stays frozen (the Cryo-Blaster)
static var _ice: ShaderMaterial


## (1.33.0) Frozen where it stands for `t` s: a coat of ice over it (the pose holds, see walk).
func freeze(t: float) -> void:
	var was := frost > 0.0
	frost = maxf(frost, t)
	if was:
		return
	if _ice == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(vec3(0.62, 0.82, 0.95), vec3(0.95, 0.99, 1.0), rim);
	ALPHA = 0.55 + rim * 0.4;
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	EMISSION = vec3(0.25, 0.5, 0.7) * rim;
}"""
		_ice = ShaderMaterial.new()
		_ice.shader = sh
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.visible and not m.name.begins_with("Eye"):
			m.material_overlay = _ice
var _pick := 0 # picks its own clips among the ones of its kind
var _moves: ZombieMoves
var _k: Array[Quaternion] = [] # the model's fixed turn for each bone (ZombieMoves.turns_of)
var _hh := 0.9 # model metres from the ankles up to the hips: the clips count in these
var _ank := 0.08
var _gait := -1 # 0 slow, 1 quick, 2 as fast as it goes
var _held := 0.0
var _g := -1 # the walk clip now ...
var _g_t := 0.0
var _gw := -1 # ... and the one it comes from
var _gw_t := 0.0
var _fade := 1.0
var _idle := -1
var _idle_t := 0.0
var _idle_rate := 1.0
var _aim := 0.0 # how far the body is turned towards where it goes
var _act := -1 # a move of its own
var _act_t := 0.0
var _act_rate := 1.0
var _act_flip := false
var _act_keep := false
var _act_whole := false
var _act_w := 0.0
var _hit_t := 9.0 # seconds since it last flinched with a clip
var _death := -1
var _death_flip := false
var _death_len := 0.0
var _live_q: Array[Quaternion] = [] # the last pose standing: a death clip starts from it
var _live_p := Vector3.ZERO
var _qa: Array[Quaternion] = []
var _qb: Array[Quaternion] = []
var _qc: Array[Quaternion] = []
var _qd: Array[Quaternion] = []


func _start_clips() -> void:
	_moves = ZombieMoves.all()
	_k = _moves.turns_of(FILES[kind])
	_ank = (_j[B.FL].y + _j[B.FR].y) * 0.5
	_hh = _j[B.HIPS].y - _ank
	for a: Array[Quaternion] in [_qa, _qb, _qc, _qd, _live_q]:
		a.resize(JOINTS)
		a.fill(Quaternion.IDENTITY)
	_idle = _moves.find("idle")
	_idle_rate = 1.0
	if kind == K.CRAWLER:
		_idle = _moves.find("crawler_pounce")
		_idle_rate = 0.0
	elif ROLE[kind] == Role.BOSS:
		_idle = _moves.find("boss_roar")
		_idle_rate = 0.0
	_idle_t = fposmod(_seed, 4.0) if _idle_rate > 0.0 else 0.0 # (a held first frame: later ones have gone somewhere)
	_clip_walk(0.0, Vector3.ZERO)


## The loops it walks with: slowly, quickly, as fast as it goes (its own pick among them).
func _gaits() -> Array:
	if lost & Lost.LEGS:
		return [["crawl_hand"], ["crawl_hand"], ["crawl_hand"]] # (made by hand: tools of the zombie art, make_crawl.py)
	match kind:
		K.CRAWLER:
			return [["crawler_gallop"], ["gallop2"], ["gallop2"]]
		K.SPARK:
			return [["shamble_c"], ["spark_run"], ["spark_run"]]
		K.WRETCH:
			return [["wretch2"], ["wretch2"], ["wretch2"]]
	if ROLE[kind] == Role.BOSS:
		return [["boss_walk"], ["boss_charge"], ["boss_charge"]]
	return [["shamble_a", "shamble_b", "shamble_c"], ["run"], ["sprint_a", "sprint_b"]]


## A move of its own over the walk. `flip`: the other side does it. `keep`: the body goes where the clip goes (otherwise the
## server moves it and the clip's own travel is taken out). `takes`: seconds (0 = the clip's own length).
func play(clip: String, flip := false, keep := false, takes := 0.0, whole := false) -> void:
	if _moves == null:
		return
	var c := _moves.find(clip)
	if c < 0:
		return
	_act = c
	_act_t = 0.0
	_act_rate = _moves.length(c) / takes if takes > 0.0 else 1.0
	_act_flip = flip
	_act_keep = keep
	_act_whole = whole


func playing() -> String:
	return _moves.names[_act] if _act >= 0 else ""


func _want_gait(fast: float) -> int:
	var up := [QUICK, QUICKEST] if ROLE[kind] != Role.BOSS else [BOSS_QUICK, 999.0]
	var g := 0
	for i in 2:
		if fast > float(up[i]) + (0.25 if _gait <= i else -0.25):
			g = i + 1
	return g


func _clip_walk(delta: float, vel: Vector3) -> void:
	_t += delta
	_hit_t += delta
	_held += delta
	_move = _move.lerp(Vector3(vel.x, 0, vel.z), 1.0 - exp(-delta * 9.0)) if delta > 0.0 else _move
	var speed := _move.length() # model metres a second
	_walk = move_toward(_walk, clampf((speed - 0.12) / 0.5, 0.0, 1.0), delta * 4.0)
	_flinch = _flinch.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
	var want := clampf(atan2(-_move.x, -_move.z), -TURN, TURN) if speed > 0.4 else 0.0
	_aim = lerp_angle(_aim, want, 1.0 - exp(-delta * 6.0))
	# which walk: a new one fades in from the one before, in step with it
	var g := _want_gait(speed * size)
	if g != _gait and (_held >= GAIT_HOLD or _gait < 0):
		_gait = g
		_held = 0.0
	var names: Array = _gaits()[_gait]
	var c := _moves.find(str(names[_pick % names.size()]))
	if c != _g:
		if _g >= 0:
			_gw = _g
			_gw_t = _g_t
			_fade = 0.0
			_g_t = _gw_t / _moves.length(_gw) * _moves.length(c)
		_g = c
	var ground := _moves.ground[_g] * _hh
	var rate := clampf(speed / ground, 0.55, 1.8) if ground > 0.1 else 1.0
	_g_t += delta * rate
	if _gw >= 0:
		_gw_t += delta * rate
		_fade = minf(_fade + delta / FADE, 1.0)
		if _fade >= 1.0:
			_gw = -1
	_idle_t += delta * _idle_rate
	if _act >= 0:
		_act_t += delta * _act_rate
		var left := _moves.length(_act) - _act_t
		_act_w = minf(minf(_act_t / ACT_IN, left / ACT_OUT), 1.0)
		if left <= 0.0:
			_act = -1
	_clip_pose()
	_apply()


## Clip `c` at `t` into `q` as the model's own bones (the fixed turns on), mirrored if `flip`; returns where the hips are.
func _sample(c: int, t: float, q: Array[Quaternion], flip: bool) -> Vector3:
	var p := _moves.sample(c, t, q)
	for i in JOINTS:
		q[i] = q[i] * _k[i]
	if flip:
		_qd.assign(q)
		for i in JOINTS:
			var o: Quaternion = _qd[SWAP[i]]
			q[i] = Quaternion(o.x, -o.y, -o.z, o.w)
		p.x = -p.x
	return p


func _clip_pose() -> void:
	# the walk, from standing still to full stride
	var p := _sample(_g, _g_t, _qa, false)
	if _gw >= 0:
		var pw := _sample(_gw, _gw_t, _qb, false)
		var f := smoothstep(0.0, 1.0, _fade)
		for i in JOINTS:
			_qa[i] = _qb[i].slerp(_qa[i], f)
		p = pw.lerp(p, f)
	var w := smoothstep(0.0, 1.0, _walk)
	if w < 0.999 and _idle >= 0:
		var pi := _sample(_idle, _idle_t, _qb, false)
		for i in JOINTS:
			_qa[i] = _qb[i].slerp(_qa[i], w)
		p = pi.lerp(p, w)
	# a move of its own: the whole body standing, the arms and back while it walks
	if _act >= 0 and _act_w > 0.0:
		var pa := _sample(_act, _act_t, _qc, _act_flip)
		if not _act_keep:
			var mv: Vector3 = _moves.travel[_act] * clampf(_act_t / _moves.length(_act), 0.0, 1.0)
			pa -= Vector3(mv.x if not _act_flip else -mv.x, 0.0, mv.z)
		var aw := smoothstep(0.0, 1.0, _act_w)
		var legs := aw * (1.0 if _act_whole else 1.0 - w)
		for i in JOINTS:
			_qa[i] = _qa[i].slerp(_qc[i], aw * lerpf(1.0, float(UPPER[i]), 0.0 if _act_whole else w))
		p = p.lerp(pa, legs)
	_live_q.assign(_qa)
	_live_p = p
	_build(_qa, p, _aim, true)


## The deltas from bone orientations `q` (model space) and the hips `p` (hip heights), turned `turn` about the up axis.
func _build(q: Array[Quaternion], p: Vector3, turn: float, jolt: bool) -> void:
	var r := Quaternion(Vector3.UP, turn)
	var hips := r * Vector3(_j[B.HIPS].x + p.x * _hh, 0.0, _j[B.HIPS].z + p.z * _hh)
	hips.y = _ank + p.y * _hh
	var shot := Quaternion.from_euler(Vector3(_flinch.z * 0.32, 0.0, -_flinch.x * 0.26)) if jolt and _flinch.length() > 0.01 else Quaternion.IDENTITY
	for i in JOINTS:
		var o := r * q[i]
		if i == B.CHEST or i == B.NECK or i == B.HEAD:
			o = shot * o
		var at := hips if i == 0 else _d[PARENTS[i]] * _j[i]
		_d[i] = Transform3D(Basis(o), at) * Transform3D(Basis.IDENTITY, -_j[i])


## How it dies: a clip where there is room for it, otherwise the fall the people have (and the limp body after it).
func _pick_death(dir: Vector3, power: float) -> void:
	_death = -1
	var l := global_basis.inverse() * Vector3(dir.x, 0.0, dir.z)
	l = Quaternion(Vector3.UP, -_aim) * (l.normalized() if l.length() > 0.001 else Vector3.ZERO)
	var pick := ""
	var flip := false
	if ROLE[kind] == Role.BOSS:
		pick = "boss_death"
		flip = l.x < 0.0
	elif power > 0.7 or lost & Lost.LEGS:
		return
	elif absf(l.x) > 0.6:
		pick = "death_side"
		flip = l.x < 0.0
	elif l.z > 0.2:
		pick = ["death_back", "death_front", "death_side", "preset_fall"][_pick % 4]
		flip = (_pick / 4) % 2 == 1
	if pick == "":
		return
	var c := _moves.find(pick)
	if c < 0:
		return
	var mv: Vector3 = _moves.travel[c]
	var way := global_basis.orthonormalized() * (Quaternion(Vector3.UP, _aim) * Vector3(mv.x if not flip else -mv.x, 0.0, mv.z))
	var need := Vector2(mv.x, mv.z).length() * _hh * size + 0.9 * size
	if _room(way.normalized()) < minf(need, LIES + 1.05) and ROLE[kind] != Role.BOSS:
		if flip == false and pick != "death_side" and _room((global_basis.orthonormalized() * Vector3(-mv.x, 0.0, mv.z)).normalized()) >= minf(need, LIES + 1.05):
			flip = true
		else:
			return
	_death = c
	_death_flip = flip
	_death_len = _moves.length(c)
	_fade_at = maxf(_fade_at, _death_len + 1.4)


func _fall_pose(delta: float) -> void:
	if _death < 0:
		super._fall_pose(delta)
		return
	var p := _sample(_death, _dead, _qa, _death_flip)
	var w := smoothstep(0.0, 0.25, _dead)
	for i in JOINTS:
		_qa[i] = _live_q[i].slerp(_qa[i], w)
	_build(_qa, _live_p.lerp(p, w), _aim, false)
	_apply()
