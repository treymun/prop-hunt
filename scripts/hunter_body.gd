class_name HunterBody
extends Node3D
## A person with joints (1.22.0): hunters, the Last Stand sniper and everyone in the lobby.
## The models (assets/hunters, made by tools/blender/rig_hunters.py) are one skinned mesh in an aiming
## pose; there are no animation clips. Every pose is worked out here, so the feet always match the speed,
## the chest and head follow the real aim (player.sync_look) and both hands stay on whatever gun is held.
## Looks only: the collision capsule (1.8 m, 1.1 m crouched) belongs to player.gd and never changes with
## the pose. The dedicated server and headless test peers never call step().
##
## How a pose is built: every bone has a "delta" - how its piece of the body moved from the rest pose, in
## model space (right = +X, up = +Y, forward = -Z). Bone pose = delta * rest pose.

enum B { HIPS, SPINE, CHEST, NECK, HEAD, UAL, LAL, HAL, ULL, LLL, FL, UAR, LAR, HAR, ULR, LLR, FR }
const NAMES := ["Hips", "Spine", "Chest", "Neck", "Head", "UpperArmL", "LowerArmL", "HandL", "UpperLegL",
	"LowerLegL", "FootL", "UpperArmR", "LowerArmR", "HandR", "UpperLegR", "LowerLegR", "FootR"]
const PARENTS := [-1, 0, 1, 2, 3, 2, 5, 6, 0, 8, 9, 2, 11, 12, 0, 14, 15]
const COUNT := 17
const CROUCH_DROP := 0.5
## The hands were made for the AK; the other guns sit this much differently in them.
const HELD_AT := [Vector3.ZERO, Vector3(0, -0.042, 0.0), Vector3(0, -0.03, 0.0)]
const RAISE_TIME := 0.3 # a new gun comes up from the hip
const PUMP_TIME := 0.5
const BOLT_TIME := 1.05
const THROW_TIME := 0.5

const TINT_SHADER := "shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 shirt : source_color = vec4(1.0);
uniform float level = 0.3; // the shirt's own usual brightness in the texture
uniform float red_shirt = 0.0; // 1 = this shirt is bright red: any such red is shirt, whatever the mask says
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11)) / level;
	vec3 dyed = shirt.rgb * clamp(0.35 + 0.65 * l, 0.25, 1.6);
	float red = smoothstep(0.05, 0.14, c.r - 2.2 * max(c.g, c.b)) * red_shirt;
	ALBEDO = mix(c, dyed, max(smoothstep(0.35, 0.65, COLOR.r), red));
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
}"

static var _mats := {} # texture -> plain material (the vertex colour is only a shirt mask)

var sk: Skeleton3D
var mesh: MeshInstance3D
var gun: Node3D # what the hands hold (null = empty hands)
var gun_kind := -1 # 0 AK, 1 shotgun, 2 sniper rifle
var mount: Node3D # the gun hangs here
var _bone := PackedInt32Array()
var _rest: Array[Transform3D] = []
var _j: PackedVector3Array = [] # rest joint positions
var _d: Array[Transform3D] = [] # this frame's deltas
var _mount_rest := Transform3D.IDENTITY
var _sh := Vector3.ZERO # between the shoulders, at rest

var _phase := 0.0
var _move := Vector3.ZERO # smoothed velocity in model axes
var _walk := 0.0 # 0 standing .. 1 walking
var _run := 0.0
var _crouch := 0.0
var _air := 0.0
var _dip := 0.0 # landing spring
var _dip_v := 0.0
var _fall := 0.0
var _was_air := false
var _t := randf() * 20.0
var _hip_yaw := 0.0
var _feet_yaw := [0.0, 0.0] # each planted foot's own heading (world)
var _step_t := [1.0, 1.0] # 0..1 through a turning step
var _step_from := [0.0, 0.0]
var _pitch := 0.0
var _low := 0.0 # gun carried low while sprinting
var _since_fire := 10.0
var _kick := 0.0
var _kick_v := 0.0
var _raise := 1.0
var _reload := -1.0
var _pump := -1.0
var _throw := -1.0
var _wave := -1.0
var _flinch := Vector3.ZERO
var _glance := 0.0
var _glance_to := 0.0
var _glance_wait := 2.0
var idle_style := 0
var cheer := false # both arms up and a little jump (the winner's photo)
var _cheer := 0.0
# falling over (a killed hunter or sniper)
var _dead := -1.0
var _dead_dir := Vector3.BACK
var _fade_at := 3.6
var _dead_bones: Array[Transform3D] = []


## `kind`: 0 AK, 1 shotgun, 2 sniper rifle, -1 empty hands.
static func make(scene: PackedScene, kind: int) -> HunterBody:
	var b := HunterBody.new()
	b.name = "Visual"
	var m := scene.instantiate()
	b.add_child(m)
	b._bind(m)
	b.set_gun(kind)
	return b


func _bind(m: Node) -> void:
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	mesh = sk.find_children("*", "MeshInstance3D", true, false)[0]
	mount = m.find_child("GunMount", true, false)
	_mount_rest = mount.transform
	for i in COUNT:
		var bi := sk.find_bone(NAMES[i])
		_bone.append(bi)
		var r := sk.get_bone_global_rest(bi)
		_rest.append(r)
		_j.append(r.origin)
		_d.append(Transform3D.IDENTITY)
	_sh = (_j[B.UAL] + _j[B.UAR]) * 0.5
	mesh.extra_cull_margin = 0.6
	MapWeather.dry(mesh)
	mesh.material_override = plain_material(mesh)


## The model's texture without its vertex colour (that one marks the shirt, it is not a tint).
static func plain_material(mi: MeshInstance3D) -> Material:
	var src := mi.mesh.surface_get_material(0)
	if not _mats.has(src):
		var m: BaseMaterial3D = src.duplicate()
		m.vertex_color_use_as_albedo = false
		_mats[src] = m
	return _mats[src]


## Lobby: dye the shirt.
func tint(c: Color) -> void:
	mesh.material_override = dyed_material(mesh, c)


static func dyed_material(mi: MeshInstance3D, c: Color) -> Material:
	var key := [mi.mesh.surface_get_material(0), c.to_rgba32()]
	if not _mats.has(key):
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = Fx.shader("shirt", TINT_SHADER)
		m.set_shader_parameter("tex", src.albedo_texture)
		m.set_shader_parameter("shirt", c)
		var file := mi.mesh.resource_path + (mi.owner.scene_file_path if mi.owner else "")
		m.set_shader_parameter("level", 0.29 if file.contains("tee") else 0.1)
		m.set_shader_parameter("red_shirt", 1.0 if file.contains("tee") else 0.0)
		_mats[key] = m
	return _mats[key]


func set_gun(kind: int) -> void:
	if kind == gun_kind:
		return
	gun_kind = kind
	if gun:
		gun.queue_free()
		gun = null
	if kind >= 0:
		gun = Weapons.make_sniper(true) if kind == 2 else (Weapons.make_shotgun(true) if kind == 1 else Weapons.make_ak47(true))
		gun.position = HELD_AT[kind]
		mount.add_child(gun)
		MapWeather.dry(gun)
	_raise = 0.0
	_pump = -1.0
	_reload = -1.0


func muzzle() -> Vector3:
	var m := gun.get_node_or_null("Muzzle") as Node3D if gun else null
	return m.global_position if m else global_position + Vector3.UP * 1.4


# ------------------------------------------------------------------ things that happen

func fired() -> void:
	_since_fire = 0.0
	_kick_v += 3.4 if gun_kind == 2 else (3.0 if gun_kind == 1 else 1.1)
	if gun_kind >= 1:
		_pump = 0.0


func reload() -> void:
	_reload = 0.0


func stop_reload() -> void:
	_reload = -1.0


func throw() -> void:
	_throw = 0.0


func wave() -> void:
	if _wave < 0.0:
		_wave = 0.0


## A shot hit this person: `dir` = the way the bullet flew, in model axes.
func flinch(dir: Vector3) -> void:
	_flinch = Vector3(dir.x, 0, dir.z).normalized()


# ------------------------------------------------------------------ the pose

## Once per physics frame. `vel` in the model's own axes; `pitch` = look up/down; `yaw` = world heading.
func step(delta: float, vel: Vector3, air: bool, pitch: float, yaw: float, crouch: bool) -> void:
	if _dead >= 0.0:
		return
	_t += delta
	var flat := Vector3(vel.x, 0, vel.z)
	if flat.length() > 25.0: # a respawn, not a run
		flat = Vector3.ZERO
	_move = _move.lerp(flat, 1.0 - exp(-delta * 14.0))
	var speed := _move.length()
	var dirv := _move / speed if speed > 0.05 else Vector3.FORWARD
	_walk = move_toward(_walk, clampf((speed - 0.15) / 0.9, 0, 1), delta * 6.0)
	_run = lerpf(_run, smoothstep(4.0, 9.0, speed), 1.0 - exp(-delta * 8.0))
	_crouch = lerpf(_crouch, 1.0 if crouch else 0.0, 1.0 - exp(-delta * 13.0))
	_air = move_toward(_air, 1.0 if air else 0.0, delta * (7.0 if air else 12.0))
	_pitch = lerp_angle(_pitch, clampf(pitch, -1.4, 1.4), 1.0 - exp(-delta * 25.0))
	if air:
		_fall = minf(_fall, vel.y)
	elif _was_air:
		_dip_v -= clampf(-_fall * 0.32, 0.4, 2.6)
		_fall = 0.0
	_was_air = air
	_dip_v += (-_dip * 190.0 - _dip_v * 17.0) * delta
	_dip = clampf(_dip + _dip_v * delta, -0.28, 0.06)
	_kick_v += (-_kick * 260.0 - _kick_v * 24.0) * delta
	_kick = clampf(_kick + _kick_v * delta, -0.02, 0.13)
	_since_fire += delta
	_raise = minf(_raise + delta / RAISE_TIME, 1.0)
	_flinch = _flinch.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
	_reload = _advance(_reload, delta / PH.AK_RELOAD_TIME)
	_pump = _advance(_pump, delta / (BOLT_TIME if gun_kind == 2 else PUMP_TIME))
	_throw = _advance(_throw, delta / THROW_TIME)
	_wave = _advance(_wave, delta / 2.2)
	_cheer = move_toward(_cheer, 1.0 if cheer else 0.0, delta * 4.0)
	var want_low := 1.0 if gun and speed > 7.2 and not air and _since_fire > 0.7 and _reload < 0.0 and _throw < 0.0 else 0.0
	_low = lerpf(_low, want_low, 1.0 - exp(-delta * 9.0))
	if gun == null:
		_idle_look(delta, speed)
	_pose(delta, dirv, speed, yaw)
	_apply()


func _advance(t: float, by: float) -> float:
	if t < 0.0:
		return -1.0
	t += by
	return t if t < 1.0 else -1.0


func _idle_look(delta: float, speed: float) -> void:
	_glance_wait -= delta
	if _glance_wait <= 0.0:
		_glance_wait = randf_range(2.0, 5.0)
		_glance_to = randf_range(-0.6, 0.6) if absf(_glance_to) < 0.05 else 0.0
	_glance = lerpf(_glance, _glance_to if speed < 0.5 else 0.0, 1.0 - exp(-delta * 4.0))


func _pose(delta: float, dirv: Vector3, speed: float, yaw: float) -> void:
	# --- where the legs go: the hips turn towards the way it walks (or the opposite way, for backwards)
	var ang := atan2(-dirv.x, -dirv.z)
	var back := absf(ang) > 1.9
	var turn := wrapf(ang + PI, -PI, PI) if back else ang
	_hip_yaw = lerp_angle(_hip_yaw, clampf(turn, -0.95, 0.95) * 0.75 * _walk, 1.0 - exp(-delta * 10.0))
	var stand := (1.0 - _walk) * (1.0 - _air)
	var duty := lerpf(0.62, 0.4, _run) # share of a stride the foot is on the floor
	var stride := speed * lerpf(0.62, 0.3, clampf(speed / 9.5, 0, 1)) # metres per full cycle of one foot
	stride = clampf(stride, 0.55, 2.35)
	if _crouch > 0.5:
		stride = minf(stride, 1.35)
	_phase = fposmod(_phase + speed * delta / stride, 1.0) if _walk > 0.02 else 0.0
	var half := stride * duty * 0.5
	var breathe := sin(_t * 1.7)
	var drop := 0.012 + _crouch * CROUCH_DROP + _walk * lerpf(0.03, 0.085, _run) * (1.0 - _crouch) - _dip
	drop += _walk * (1.0 - _crouch) * cos(_phase * TAU * 2.0 + lerpf(0.0, 1.4, _run)) * lerpf(0.016, 0.034, _run)
	drop += stand * (breathe * 0.003 + (0.01 if gun == null else 0.0))
	drop += _cheer * stand * (0.05 + sin(_t * 9.0) * 0.045) # bouncing at the knees
	var sway := sin(_phase * TAU) * 0.02 * _walk * (1.0 - _run * 0.5) + stand * sin(_t * 0.55) * 0.012
	var lean := clampf(-_move.z, -9.5, 9.5) / 9.5 * 0.2 * (1.0 - _crouch * 0.6) + _crouch * 0.5 + _air * 0.1
	var side := clampf(_move.x, -9.5, 9.5) / 9.5 * 0.1
	lean += -_dip * 0.9
	var hips_at := _j[B.HIPS] + Vector3(sway, -drop, _crouch * 0.1)
	var hb := Basis.from_euler(Vector3(-lean * 0.35 + _flinch.z * 0.12, _hip_yaw, -side * 0.5 - sway * 0.8 - _flinch.x * 0.1))
	_d[B.HIPS] = Transform3D(hb, hips_at) * Transform3D(Basis.IDENTITY, -_j[B.HIPS])
	# --- trunk: undo the hips' turn, lean, and share out the aim
	var look := _pitch
	var chest_look := look * 0.4
	var twist := sin(_phase * TAU) * _walk * lerpf(0.05, 0.12, _run) * (1.0 if gun == null else 0.35)
	_turn(B.SPINE, B.HIPS, Vector3(-lean * 0.4 + chest_look * 0.4, -_hip_yaw * 0.5, -side * 0.3 + sway * 0.6))
	_turn(B.CHEST, B.SPINE, Vector3(-lean * 0.25 + chest_look * 0.6 + breathe * 0.008 + _flinch.z * 0.22,
		-_hip_yaw * 0.5 + twist, sway * 0.5 - _flinch.x * 0.2))
	var head_pitch := look - chest_look + lean # level eyes, whatever the body does
	_turn(B.NECK, B.CHEST, Vector3(head_pitch * 0.4, -twist * 0.5 + _glance * 0.4, 0))
	_turn(B.HEAD, B.NECK, Vector3(head_pitch * 0.6, -twist * 0.5 + _glance * 0.6, side * 0.4))
	_legs(delta, dirv, half, duty, yaw, stand)
	if gun:
		_gun_arms(breathe)
	else:
		_free_arms(breathe)


## Rotate bone `b` about its own joint, on top of what its parent does.
func _turn(b: int, parent: int, euler: Vector3) -> void:
	_d[b] = _d[parent] * Transform3D(Basis.from_euler(euler), _j[b]) * Transform3D(Basis.IDENTITY, -_j[b])


func _legs(delta: float, dirv: Vector3, half: float, duty: float, yaw: float, stand: float) -> void:
	for i in 2:
		var ul := B.ULL if i == 0 else B.ULR
		var ankle := _j[ul + 2]
		var sgn := -1.0 if i == 0 else 1.0
		# Standing: planted on the spot. When the body turns away far enough the foot takes a small step.
		if _walk > 0.3 or _air > 0.3:
			_feet_yaw[i] = yaw
			_step_t[i] = 1.0
		elif _step_t[i] < 1.0:
			_step_t[i] = minf(_step_t[i] + delta / 0.24, 1.0)
			_feet_yaw[i] = lerp_angle(_step_from[i], yaw, smoothstep(0.0, 1.0, _step_t[i]))
		elif absf(angle_difference(_feet_yaw[i], yaw)) > (0.5 if i == 0 else 0.62) and _step_t[1 - i] >= 1.0:
			_step_t[i] = 0.0
			_step_from[i] = _feet_yaw[i]
		var off: float = angle_difference(yaw, _feet_yaw[i])
		var pos := Vector3(ankle.x, ankle.y, ankle.z)
		pos += Vector3(sgn * 0.03, 0, -0.17 if i == 0 else 0.16) * _crouch
		pos = Basis(Vector3.UP, off) * pos
		pos.y += sin(_step_t[i] * PI) * 0.06 if _step_t[i] < 1.0 else 0.0
		var fpitch := (-0.5 if i == 1 else 0.0) * _crouch
		var fyaw := off
		# Walking: on the floor the foot moves back exactly as fast as the body moves on.
		var p := fposmod(_phase + 0.5 * i, 1.0)
		var along := 0.0
		var lift := 0.0
		var wp := 0.0
		if p < duty:
			var t := p / duty
			along = lerpf(half, -half, t)
			wp = lerpf(0.22, 0.0, minf(t * 5.0, 1.0)) - smoothstep(0.55, 1.0, t) * lerpf(0.55, 0.8, _run)
		else:
			var t := (p - duty) / (1.0 - duty)
			along = lerpf(-half, half, smoothstep(0.0, 1.0, t) * 0.6 + t * 0.4)
			lift = sin(t * PI) * lerpf(0.07, 0.17, _run) + sin(minf(t * 1.7, 1.0) * PI) * 0.16 * _run
			wp = lerpf(-lerpf(0.55, 0.8, _run), 0.22, smoothstep(0.0, 0.85, t))
		var foot_dir := -dirv.z # toes only roll over the ground when walking forwards or backwards
		wp *= clampf(absf(foot_dir), 0.3, 1.0) * (1.0 if foot_dir > -0.3 else -0.45)
		var walk_pos := Vector3(ankle.x * lerpf(0.85, 0.5, _run) + sgn * 0.02 * _crouch, ankle.y + lift, _j[B.HIPS].z)
		walk_pos += dirv * along
		walk_pos.y += maxf(sin(-wp), 0.0) * 0.15 # heel up, toes stay down
		pos = pos.lerp(walk_pos, _walk)
		fpitch = lerpf(fpitch, wp, _walk)
		fyaw = lerpf(fyaw, _hip_yaw * 0.9, _walk)
		# In the air: one knee up, the other leg trailing.
		var hip := _d[B.HIPS] * _j[ul]
		var air_pos := hip + (Vector3(0, -0.56, -0.2) if i == 0 else Vector3(0, -0.7, 0.2))
		pos = pos.lerp(air_pos, _air)
		fpitch = lerpf(fpitch, -0.55, _air)
		pos.y += absf(minf(fpitch, 0.0)) * 0.1 * (1.0 - _walk) * (1.0 - _air)
		var fb := Basis.from_euler(Vector3(fpitch, fyaw, 0))
		var pole := Basis(Vector3.UP, lerpf(_hip_yaw, fyaw, 0.5) - sgn * (0.12 + 0.3 * _crouch)) * Vector3.FORWARD
		_limb(ul, pos, Vector3.FORWARD, pole)
		var end := _d[ul + 1] * _j[ul + 2]
		_d[ul + 2] = Transform3D(fb, end) * Transform3D(Basis.IDENTITY, -_j[ul + 2])


func _gun_arms(breathe: float) -> void:
	# The gun swings about the shoulders with the true aim, so it always points where the player looks.
	var at := _d[B.CHEST] * _sh
	var raise := 1.0 - ease(_raise, 0.4)
	var low := maxf(_low, raise)
	var rl := smoothstep(0.0, 0.12, _reload) * (1.0 - smoothstep(0.86, 1.0, _reload)) if _reload >= 0.0 else 0.0
	var th := smoothstep(0.0, 0.2, _throw) * (1.0 - smoothstep(0.75, 1.0, _throw)) if _throw >= 0.0 else 0.0
	var pm := sin(clampf((_pump - 0.2) / 0.8, 0, 1) * PI) if _pump >= 0.0 else 0.0
	var run := sin(_phase * TAU) * _walk
	var rot := Vector3(_pitch * (1.0 - low * 0.6) + _kick * 0.9 - low * 0.5 - th * 0.35 - rl * 0.12 + breathe * 0.006,
		low * 0.65 + rl * 0.3 + th * 0.4 + run * 0.03, rl * 0.45 + low * 0.2 + pm * (0.12 if gun_kind == 2 else 0.05))
	var off := Vector3(-low * 0.02, -low * 0.1 - raise * 0.1 - rl * 0.03 + absf(run) * 0.008, _kick * 0.75 + low * 0.03)
	var rb := Basis.from_euler(rot)
	var g := Transform3D(rb, at + rb * off) * Transform3D(Basis.IDENTITY, -_sh)
	mount.transform = g * _mount_rest
	Weapons.work(gun, pm)
	# Hands: rigid with the gun, unless they are busy.
	var right := g
	var left := g
	if _pump >= 0.0:
		if gun_kind == 2: # the bolt: up, back, forward, down
			var k := sin(clampf((_pump - 0.2) / 0.7, 0, 1) * PI)
			right = g * Transform3D(Basis.IDENTITY, Vector3(0.05, 0.075, 0.07) * k)
		else:
			left = g * Transform3D(Basis.IDENTITY, Vector3(0, 0, Weapons.PUMP_TRAVEL) * pm)
	if rl > 0.0:
		left = _reload_hand(g)
	if th > 0.0: # left hand throws: back past the ear, then forward
		var t := _throw
		var from := _j[B.HAL]
		var wind := Vector3(-0.34, 1.62, 0.16)
		var out := Vector3(-0.16, 1.55, -0.55)
		var p := wind.lerp(out, smoothstep(0.35, 0.6, t))
		var h := _d[B.CHEST] * Transform3D(Basis.from_euler(Vector3(0.9 - smoothstep(0.35, 0.6, t) * 1.4, 0, 0.3)), p) * Transform3D(Basis.IDENTITY, -from)
		left = left.interpolate_with(h, th)
	_arm(B.UAR, right)
	_arm(B.UAL, left)


## Left hand during the AK reload, timed like the first-person one: magazine out 0.22 s, in 1.10 s, bolt 1.55 s.
func _reload_hand(g: Transform3D) -> Transform3D:
	var s := _reload * PH.AK_RELOAD_TIME
	var mag := g * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.09, 0.14))
	var belt := _d[B.HIPS] * Transform3D(Basis.from_euler(Vector3(-1.1, 0, 0.2)), Vector3(-0.23, 0.98, -0.12)) * Transform3D(Basis.IDENTITY, -_j[B.HAL])
	var bolt := g * Transform3D(Basis.IDENTITY, Vector3(0.04, 0.04, 0.2 + 0.07 * sin(clampf((s - 1.45) / 0.2, 0, 1) * PI)))
	var x := g.interpolate_with(mag, smoothstep(0.02, 0.2, s))
	x = x.interpolate_with(belt, smoothstep(0.26, 0.55, s))
	x = x.interpolate_with(mag, smoothstep(0.7, 1.08, s))
	x = x.interpolate_with(bolt, smoothstep(1.18, 1.42, s))
	return x.interpolate_with(g, smoothstep(1.62, 1.8, s))


## Empty hands (the lobby): arms hang and swing; now and then one waves or rests on the hip.
func _free_arms(breathe: float) -> void:
	var sw := sin(_phase * TAU) * _walk * lerpf(0.2, 0.34, _run)
	var bent := _run * _walk
	for i in 2:
		var ua := B.UAL if i == 0 else B.UAR
		var sgn := -1.0 if i == 0 else 1.0
		var fwd := sw * (1.0 if i == 0 else -1.0)
		# the hand, relative to the chest at rest
		var hand := Vector3(_j[ua].x + sgn * (0.12 + breathe * 0.004), _j[ua].y - 0.49 + bent * 0.22, _j[ua].z * 0.35 - 0.05 - fwd - bent * 0.16)
		var pole := Vector3(sgn * 0.45, 0, 1.0)
		var roll := Basis.from_euler(Vector3(0, 0, 0))
		var rest := 1.0 - _walk
		if idle_style == 1 and i == 0: # hand on the hip
			hand = hand.lerp(Vector3(-0.25, 1.03, 0.0), rest)
			pole = pole.lerp(Vector3(-1.0, 0, 0.5), rest)
		elif idle_style == 2: # arms folded low in front
			hand = hand.lerp(Vector3(-sgn * 0.02, 1.13 + sgn * 0.03, -0.2 - sgn * 0.03), rest)
			pole = pole.lerp(Vector3(sgn, -0.5, 0.2), rest)
		if _cheer > 0.0:
			var up := smoothstep(0.0, 1.0, _cheer)
			var pump := sin(_t * 9.0 + i * 0.9)
			hand = hand.lerp(Vector3(sgn * (0.33 + pump * 0.03), 1.86 + pump * 0.07, -0.06), up)
			pole = pole.lerp(Vector3(sgn, -0.5, 0.35), up)
		if i == 1 and _wave >= 0.0:
			var w := smoothstep(0.0, 0.16, _wave) * (1.0 - smoothstep(0.82, 1.0, _wave))
			var wag := sin(_wave * TAU * 3.5)
			hand = hand.lerp(Vector3(0.36 + wag * 0.09, 1.72, -0.12), w)
			pole = pole.lerp(Vector3(1.0, -0.7, 0.1), w)
			roll = Basis.from_euler(Vector3(0, 0, -wag * 0.25 * w))
		_limb(ua, _d[B.CHEST] * hand, _elbow_rest(ua), _d[B.CHEST].basis * pole)
		var end := _d[ua + 1] * _j[ua + 2]
		# the wrist straightens from its grip: the hand carries on along the forearm
		var fore_rest := (_j[ua + 2] - _j[ua + 1]).normalized()
		var hand_rest := (sk.get_bone_global_rest(_bone[ua + 2]).basis.y).normalized()
		var straight := Basis(Quaternion(hand_rest, hand_rest.slerp(fore_rest, 0.6).normalized()))
		_d[ua + 2] = Transform3D(_d[ua + 1].basis * roll * straight, end) * Transform3D(Basis.IDENTITY, -_j[ua + 2])


func _elbow_rest(ua: int) -> Vector3:
	var ax := (_j[ua + 2] - _j[ua]).normalized()
	var e := _j[ua + 1] - _j[ua]
	return (e - ax * e.dot(ax)).normalized()


## Put the hand of arm `ua` where `h` (a delta for the hand) says and bend the elbow to suit.
func _arm(ua: int, h: Transform3D) -> void:
	var pole := _elbow_rest(ua)
	_limb(ua, h * _j[ua + 2], pole, _d[B.CHEST].basis * pole)
	var end := _d[ua + 1] * _j[ua + 2]
	_d[ua + 2] = Transform3D(h.basis, end) * Transform3D(Basis.IDENTITY, -_j[ua + 2])


## Two-bone reach: bones `b` and `b`+1 so that joint `b`+2 lands on `target`, bending towards `pole`.
func _limb(b: int, target: Vector3, pole_rest: Vector3, pole: Vector3) -> void:
	var parent: int = PARENTS[b]
	var a := _d[parent] * _j[b]
	var r := solve(_j[b], _j[b + 1], _j[b + 2], pole_rest, a, target, pole)
	_d[b] = r[0]
	_d[b + 1] = r[1]


## Deltas of the two bones of a limb with rest joints a0-m0-e0 so that it runs from `a` towards `target`.
static func solve(a0: Vector3, m0: Vector3, e0: Vector3, pole_rest: Vector3, a: Vector3, target: Vector3, pole: Vector3) -> Array:
	var l1 := a0.distance_to(m0)
	var l2 := m0.distance_to(e0)
	var v := target - a
	var dist := clampf(v.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	var dir := v.normalized() if v.length_squared() > 0.000001 else Vector3.DOWN
	var out := (pole - dir * pole.dot(dir)).normalized()
	if out.length_squared() < 0.5:
		out = dir.cross(Vector3.RIGHT).normalized()
	var c := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var m := a + dir * (c * l1) + out * (sqrt(1.0 - c * c) * l1)
	var e := a + dir * dist
	return place(a0, m0, e0, pole_rest, a, m, e, out)


## The same for joints already placed: a-m-e, bending towards `out`.
static func place(a0: Vector3, m0: Vector3, e0: Vector3, pole_rest: Vector3, a: Vector3, m: Vector3, e: Vector3, out: Vector3) -> Array:
	var d0 := (e0 - a0).normalized()
	var n0 := d0.cross(pole_rest - d0 * pole_rest.dot(d0)).normalized()
	var n := (e - a).normalized().cross(out).normalized()
	var upper := _frame(m - a, n) * _frame(m0 - a0, n0).transposed()
	var lower := _frame(e - m, n) * _frame(e0 - m0, n0).transposed()
	return [Transform3D(upper, a) * Transform3D(Basis.IDENTITY, -a0),
		Transform3D(lower, m) * Transform3D(Basis.IDENTITY, -m0)]


static func _frame(along: Vector3, normal: Vector3) -> Basis:
	var y := along.normalized()
	var x := (normal - y * normal.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _apply() -> void:
	apply_deltas(sk, _bone, _rest, _d)


static func apply_deltas(s: Skeleton3D, bones: PackedInt32Array, rest: Array[Transform3D], d: Array[Transform3D]) -> void:
	var g: Array[Transform3D] = []
	for i in COUNT:
		var t := d[i] * rest[i]
		g.append(t)
		var p: int = PARENTS[i]
		s.set_bone_pose(bones[i], (g[p].affine_inverse() * t if p >= 0 else t).orthonormalized())


# ------------------------------------------------------------------ going down

## A copy of this person that falls over where they stood, drops the gun and fades. Everyone sees it.
func fall_copy(game: Node3D, dir: Vector3, fade_at := 3.6) -> void:
	var b := HunterBody.make(load(get_child(0).scene_file_path), -1)
	b.name = "Fallen"
	b.mesh.material_override = mesh.material_override
	game.add_child(b)
	b.global_transform = Transform3D(global_basis.orthonormalized(), global_position)
	b._d = _d.duplicate()
	b._dead_bones = _d.duplicate()
	var l := b.global_basis.inverse() * Vector3(dir.x, 0, dir.z)
	b._dead_dir = l.normalized() if l.length() > 0.05 else Vector3.BACK
	b._dead = 0.0
	b._fade_at = fade_at
	b._apply()
	if gun:
		var g := Weapons.make_sniper(true) if gun_kind == 2 else (Weapons.make_shotgun(true) if gun_kind == 1 else Weapons.make_ak47(true))
		FxBits.of(game).add(g, gun.global_transform.orthonormalized(), dir.normalized() * 1.2 + Vector3(randf_range(-0.6, 0.6), 1.5, randf_range(-0.6, 0.6)),
			5.0, 0.05, 0.25, 4.0)


func _process(delta: float) -> void:
	if _dead < 0.0:
		return
	_dead += delta
	_fall_pose()
	if _dead > _fade_at:
		mesh.transparency = clampf((_dead - _fade_at) / 0.7, 0.0, 1.0)
	if _dead > _fade_at + 0.8:
		queue_free()


func _fall_pose() -> void:
	var d := _dead_dir
	var buckle := smoothstep(0.0, 0.35, _dead)
	var t := clampf((_dead - 0.08) / 0.72, 0.0, 1.0)
	t = t * t * (1.6 - 0.6 * t) # slow start, then gravity
	var settle := sin(clampf((_dead - 0.8) / 0.3, 0, 1) * PI) * 0.035
	var axis := Vector3.UP.cross(d).normalized()
	var h0 := _dead_bones[B.HIPS] * _j[B.HIPS]
	var h := h0 + d * (0.42 * t)
	h.y = lerpf(h0.y - buckle * 0.12 * (1.0 - t), 0.14, t) + settle
	var fall := Basis(axis, (PI * 0.5 - 0.04) * t)
	_d[B.HIPS] = Transform3D(fall * _dead_bones[B.HIPS].basis.slerp(Basis.IDENTITY, t), h) * Transform3D(Basis.IDENTITY, -_j[B.HIPS])
	var back := d.z > 0.0 # shot from the front: lands on the back
	var curl := (0.25 * sin(t * PI) + 0.06) * (-1.0 if back else 1.0)
	_turn(B.SPINE, B.HIPS, Vector3(curl * 0.5, 0, 0))
	_turn(B.CHEST, B.SPINE, Vector3(curl * 0.5, 0.12 * t, 0))
	_turn(B.NECK, B.CHEST, Vector3(curl, 0.2 * t, 0.0))
	_turn(B.HEAD, B.NECK, Vector3(-0.1 * t, 0.45 * t, 0.1 * t))
	for i in 2:
		var sgn := -1.0 if i == 0 else 1.0
		var ul := B.ULL if i == 0 else B.ULR
		var foot0 := _dead_bones[ul + 2] * _j[ul + 2]
		var sideways := axis * (sgn * (1.0 if d.z > 0.0 else -1.0))
		var lie := h - d * (0.74 if i == 0 else 0.56) + sideways * (0.16 if i == 0 else 0.26)
		lie.y = 0.1
		var foot := foot0.lerp(lie, smoothstep(0.25, 1.0, t))
		var pole := (Vector3.FORWARD).slerp((Vector3.UP * 0.6 + sideways).normalized(), clampf(t, 0.01, 0.99))
		_limb(ul, foot, Vector3.FORWARD, pole)
		_d[ul + 2] = Transform3D(_d[ul + 1].basis * Basis.from_euler(Vector3(-0.45 * t, 0, 0)), _d[ul + 1] * _j[ul + 2]) * Transform3D(Basis.IDENTITY, -_j[ul + 2])
		var ua := B.UAL if i == 0 else B.UAR
		var hand0 := _dead_bones[ua + 2] * _j[ua + 2]
		var flung := _d[B.CHEST] * Vector3(_j[ua].x + sgn * (0.42 if i == 0 else 0.3), 1.36 if i == 0 else 1.62, 0.05)
		flung.y = maxf(flung.y, 0.07)
		_limb(ua, hand0.lerp(flung, smoothstep(0.05, 0.8, t)), _elbow_rest(ua), _d[B.CHEST].basis * Vector3(sgn, -0.4, 0.5))
		_d[ua + 2] = Transform3D(_d[ua + 1].basis, _d[ua + 1] * _j[ua + 2]) * Transform3D(Basis.IDENTITY, -_j[ua + 2])
	_apply()
