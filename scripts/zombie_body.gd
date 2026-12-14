class_name ZombieBody
extends HunterBody
## The undead of the zombie mode (1.30.0): the people's steps and falls (HunterBody) in models of their own, but stooped, with a
## leg that drags, a crooked neck and arms that reach for whoever is in front. Horde tells it where to go; it climbs out
## of the floor, claws, screams and goes limp when it is put down.

enum K { MAN, WOMAN, PYJAMA, NURSE, RUNNER, BRUTE }
const FILES := ["man", "woman", "pyjama", "nurse", "runner", "brute"]
const TALL := [1.78, 1.68, 1.80, 1.66, 1.78, 2.35] # m
const FILE_TALL := 1.8
const JOINTS := 17 # (no twist bones, no fingers)
const STOOP := [[0.16, 0.34], [0.14, 0.30], [0.26, 0.42], [0.12, 0.24], [0.30, 0.38], [0.20, 0.26]] # how far the back bends (radians)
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
	return float(TALL[what]) / FILE_TALL * (rng.randf_range(0.95, 1.04) if what != K.BRUTE else 1.0)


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
	var e: Vector4 = EYES[kind]
	var to_bone := _rest[B.HEAD].affine_inverse()
	for s: float in [-1.0, 1.0]:
		var ball3 := MeshInstance3D.new()
		ball3.mesh = _eye_mesh
		ball3.material_override = _glow(_eye_color())
		ball3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball3.transform = to_bone * Transform3D(Basis.from_scale(Vector3(EYE * 1.2, EYE * 0.75, EYE)), _j[B.HEAD] + Vector3(s * e.z + e.w, e.x, -e.y))
		ball3.name = "Eye"
		hook.add_child(ball3)


func _eye_color() -> Color:
	return [Color(1.0, 0.72, 0.15), Color(1.0, 0.72, 0.15), Color(1.0, 0.72, 0.15), Color(0.45, 1.0, 0.35), Color(1.0, 0.30, 0.10), Color(1.0, 0.12, 0.06)][kind]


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


func howl() -> void:
	_howl = 0.0


func climb_out() -> void:
	_up = 0.0
	position.y = -TALL[kind]


func sink() -> void:
	_sinks = true


func rising() -> bool:
	return _up < 1.0


## One frame. `vel` in the body's own axes, in metres.
func walk(delta: float, vel: Vector3, yaw: float) -> void:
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
	if _dead > 0.0 and _dead < _fade_at and (_doll != null and _doll.still or _dead > 2.6 and _doll == null):
		_dead += delta * pace
		return
	super._process(delta)


func _exit_tree() -> void:
	if _doll != null:
		_doll = null
		_limp_now -= 1
