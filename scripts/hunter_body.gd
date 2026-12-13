class_name HunterBody
extends Node3D
## A person with joints (1.22.0): hunters, the Last Stand sniper and everyone in the lobby.
## The models (assets/hunters, made by tools/blender/rig_hunters.py) are one skinned mesh in an aiming
## pose; there are no animation clips. Every pose is worked out here, so the feet always match the speed,
## the chest and head follow the real aim (player.sync_look) and both hands stay on whatever gun is held.
## Hands (1.23.0): five-fingered, made by tools/blender/build_hand.py and add_hands.py. HandPoses says where each
## one sits on each gun and how far its fingers close; the forearm's twist bones follow the wrist.
## Looks only: the collision capsule (1.8 m, 1.1 m crouched) belongs to player.gd and never changes with
## the pose. The dedicated server and headless test peers never call step().
##
## How a pose is built: every bone has a "delta" - how its piece of the body moved from the rest pose, in
## model space (right = +X, up = +Y, forward = -Z). Bone pose = delta * rest pose.

enum B { HIPS, SPINE, CHEST, NECK, HEAD, UAL, LAL, HAL, ULL, LLL, FL, UAR, LAR, HAR, ULR, LLR, FR, TAL, TBL, TAR, TBR }
const NAMES := ["Hips", "Spine", "Chest", "Neck", "Head", "UpperArmL", "LowerArmL", "HandL", "UpperLegL",
	"LowerLegL", "FootL", "UpperArmR", "LowerArmR", "HandR", "UpperLegR", "LowerLegR", "FootR",
	"TwistAL", "TwistBL", "TwistAR", "TwistBR"]
const PARENTS := [-1, 0, 1, 2, 3, 2, 5, 6, 0, 8, 9, 2, 11, 12, 0, 14, 15, 6, 6, 12, 12]
const COUNT := 21
const FINGER_NAMES := ["Thumb", "Index", "Middle", "Ring", "Little"]
const CROUCH_DROP := 0.5
## Where each gun hangs on the GunMount (which was made for the AK).
const HELD_AT := [Vector3.ZERO, Vector3(0, -0.042, 0.0), Vector3(0, -0.03, 0.0)]
const RAISE_TIME := 0.3 # a new gun comes up from the hip
const PUMP_TIME := 0.5
const BOLT_TIME := 1.05
const THROW_TIME := 0.62
const THROW_RELEASE := 0.36 # of THROW_TIME: the grenade leaves the hand (GrenadeLook shows it from here on)

## The person: their texture, a dyed shirt in the lobby, and a face that moves (1.27.0). The face is painted on the skin,
## so tools/bake_faces.py drew a shut-eyed, a grinning and a shocked one; UV2 says where on those pictures a point of
## the skin lies and the green vertex colour that it is face at all (red marks the shirt).
const PERSON_SHADER := "shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D faces : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform float dyed = 0.0; // 1 = the shirt gets its player's colour
uniform vec4 shirt : source_color = vec4(1.0);
uniform float level = 0.3; // the shirt's own usual brightness in the texture
uniform float red_shirt = 0.0; // 1 = this shirt is bright red: any such red is shirt, whatever the mask says
uniform float lid = 0.043; // how far an eyelid travels
instance uniform vec3 face = vec3(0.0); // eyes shut, grin, shock: 0..1
vec4 picture(vec2 at, vec2 cell) {
	return texture(faces, (clamp(at, 0.004, 0.996) + cell) * 0.5);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	if (dyed > 0.5) {
		float l = dot(c, vec3(0.3, 0.59, 0.11)) / level;
		vec3 shirt_now = shirt.rgb * clamp(0.35 + 0.65 * l, 0.25, 1.6);
		float red = smoothstep(0.05, 0.14, c.r - 2.2 * max(c.g, c.b)) * red_shirt * (1.0 - COLOR.g);
		c = mix(c, shirt_now, max(smoothstep(0.35, 0.65, COLOR.r), red));
	}
	float wet = 0.0;
	if (COLOR.g > 0.01 && face.x + face.y + face.z > 0.01) {
		float there = smoothstep(0.0, 0.5, COLOR.g);
		vec4 grin = picture(UV2, vec2(1.0, 0.0));
		vec4 shock = picture(UV2, vec2(0.0, 1.0));
		c = mix(c, grin.rgb, grin.a * there * face.y);
		c = mix(c, shock.rgb, shock.a * there * face.z);
		// the lids come down like a shutter, lashes first
		vec4 shut = picture(UV2 + vec2(0.0, (1.0 - face.x) * lid), vec2(0.0, 0.0));
		float may = picture(UV2, vec2(1.0, 1.0)).a;
		c = mix(c, shut.rgb, shut.a * there * may * smoothstep(0.0, 0.2, face.x));
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.9, 0.85, dyed);
	SPECULAR = mix(0.5, 0.3, dyed);
}"

static var _mats := {} # texture -> plain material (the vertex colour is only a shirt mask)
static var _poses := {} # HandPoses.FINGERS, packed

var sk: Skeleton3D
var mesh: MeshInstance3D
var gun: Node3D # what the hands hold (null = empty hands)
var hat := 0 # Progress.HATS
var gun_paint := 0 # Progress.PAINTS
var gun_kind := -1 # 0 AK, 1 shotgun, 2 sniper rifle
var mount: Node3D # the gun hangs here
var _bone := PackedInt32Array()
var _rest: Array[Transform3D] = []
var _j: PackedVector3Array = [] # rest joint positions
var _d: Array[Transform3D] = [] # this frame's deltas
var _mount_rest := Transform3D.IDENTITY
var _sh := Vector3.ZERO # between the shoulders, at rest
var _f_bone := [PackedInt32Array(), PackedInt32Array()] # finger bones, left and right hand
var _f_base := [[], []] # each finger's first joint when straight, in the hand
var _f_now := [PackedFloat32Array(), PackedFloat32Array()] # the angles the fingers have now
var _f_set := [PackedFloat32Array(), PackedFloat32Array()] # and the ones the skeleton last got
var ball: Node3D # the grenade in the throwing hand
var _loose_mag: Node3D # the AK magazine in the hand during a reload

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
var _lag := 0.0 # the chest comes after a turn (radians); the head and an aimed gun do not
var _yaw_was := 0.0
var _shrug := [0.0, 0.0] # each shoulder, metres up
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
# the face (1.27.0)
var grin := false # this person is pleased (their side won)
var _face := Vector3.ZERO # eyes shut, grin, shock: 0..1
var _face_set := Vector3.ZERO # what the shader last got
var _fright := 0.0 # seconds of shock left
var _blink := randf_range(0.5, 4.0) # seconds to the next blink
var _lids := -1.0 # seconds into one
# falling over (a killed hunter or sniper)
var _dead := -1.0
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
	for s in 2:
		for f in 5:
			for k in 3:
				_f_bone[s].append(sk.find_bone(FINGER_NAMES[f] + str(k + 1) + ("L" if s == 0 else "R")))
			var r0 := sk.get_bone_rest(_f_bone[s][f * 3]).basis.get_rotation_quaternion()
			_f_base[s].append(r0 * Quaternion(Vector3.RIGHT, deg_to_rad(HandPoses.REST[f * 3])))
		_f_now[s] = fingers("relax")
	_sh = (_j[B.UAL] + _j[B.UAR]) * 0.5
	mesh.extra_cull_margin = 0.6
	MapWeather.dry(mesh)
	_dress(plain_material(mesh))


## Surface 0 is the person, surface 1 the hands (their own skin texture and the shared bump map).
func _dress(m: Material) -> void:
	mesh.set_surface_override_material(0, m)
	if mesh.mesh.get_surface_count() > 1:
		mesh.set_surface_override_material(1, hand_material(mesh))


static func hand_material(mi: MeshInstance3D) -> Material:
	var src := mi.mesh.surface_get_material(1)
	if not _mats.has(src):
		var m: BaseMaterial3D = src.duplicate()
		m.vertex_color_use_as_albedo = false
		m.roughness = 0.62
		m.metallic_specular = 0.4
		m.normal_enabled = true
		m.normal_texture = load("res://assets/hunters/hands_normal.png")
		_mats[src] = m
	return _mats[src]


## One of the finger poses of HandPoses.
static func fingers(pose: String) -> PackedFloat32Array:
	if not _poses.has(pose):
		_poses[pose] = PackedFloat32Array(HandPoses.FINGERS[pose])
	return _poses[pose]


## The model's own clothes.
static func plain_material(mi: MeshInstance3D) -> Material:
	return _person_material(mi, Color.WHITE, false)


## Lobby: dye the shirt.
func tint(c: Color) -> void:
	_dress(dyed_material(mesh, c))


static func dyed_material(mi: MeshInstance3D, c: Color) -> Material:
	return _person_material(mi, c, true)


static func _person_material(mi: MeshInstance3D, c: Color, dyed: bool) -> Material:
	var key := [mi.mesh.surface_get_material(0), c.to_rgba32() if dyed else -1]
	if not _mats.has(key):
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = Fx.shader("person", PERSON_SHADER)
		m.set_shader_parameter("tex", src.albedo_texture)
		m.set_shader_parameter("dyed", 1.0 if dyed else 0.0)
		m.set_shader_parameter("shirt", c)
		var who := (mi.mesh.resource_path + (mi.owner.scene_file_path if mi.owner else "")).to_lower()
		m.set_shader_parameter("level", 0.29 if who.contains("tee") else 0.1)
		m.set_shader_parameter("red_shirt", 1.0 if who.contains("tee") else 0.0)
		m.set_shader_parameter("faces", load("res://assets/hunters/face_%s.png" % ("hunter_tee" if who.contains("tee") else ("laststand" if who.contains("laststand") else "hunter_tie"))))
		_mats[key] = m
	return _mats[key]


## What this player put on in the locker (Progress).
func dress_up(wear: int) -> void:
	gun_paint = Progress.paint_in(wear)
	Weapons.paint(gun, gun_paint)
	if Progress.hat_in(wear) != hat:
		hat = Progress.hat_in(wear)
		Hats.on_person(self, sk, mesh, hat)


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
		Weapons.paint(gun, gun_paint)
		mount.add_child(gun)
		MapWeather.dry(gun)
	_raise = 0.0
	_pump = -1.0
	_reload = -1.0
	_carry_mag(false)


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
	_carry_mag(false)


func throw() -> void:
	_throw = 0.0


func wave() -> void:
	if _wave < 0.0:
		_wave = 0.0


## A shot hit this person: `dir` = the way the bullet flew, in model axes.
func flinch(dir: Vector3) -> void:
	_fright = maxf(_fright, 0.55)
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
	var rate := angle_difference(_yaw_was, yaw) / maxf(delta, 0.001)
	_yaw_was = yaw
	if absf(rate) > 40.0: # put somewhere else, not turning
		rate = 0.0
	_lag = lerpf(_lag, clampf(-rate * 0.06, -0.38, 0.38), 1.0 - exp(-delta * 9.0))
	if gun == null:
		_idle_look(delta, speed)
	_pose(delta, dirv, speed, yaw)
	_apply()
	_make_face(delta)


const BLINK := 0.17 # seconds, shut and open again


## Once a frame: blinks, a grin for winners, a shocked look when hit or found.
func _make_face(delta: float) -> void:
	_blink -= delta
	if _blink <= 0.0:
		_lids = 0.0
		_blink = randf_range(2.2, 5.5) if randf() > 0.16 else 0.3 # (now and then twice in a row)
	var shut := 0.0
	if _lids >= 0.0:
		_lids += delta
		shut = sin(clampf(_lids / BLINK, 0.0, 1.0) * PI)
		if _lids >= BLINK:
			_lids = -1.0
	_fright = maxf(_fright - delta, 0.0)
	var fright := 1.0 if _fright > 0.0 else 0.0
	_face.z = move_toward(_face.z, fright, delta * (16.0 if fright > _face.z else 4.0))
	var glad := (1.0 if grin or cheer else (0.8 if _wave >= 0.0 else 0.0)) * (1.0 - fright)
	_face.y = move_toward(_face.y, glad, delta * 5.0)
	_face.x = clampf(shut * 1.15, 0.0, 1.0) * (1.0 - _face.z)
	_set_face(_face)


func _set_face(f: Vector3) -> void:
	if f.distance_squared_to(_face_set) > 0.00002 or (f == Vector3.ZERO and _face_set != f):
		_face_set = f
		mesh.set_instance_shader_parameter("face", f)


## Tools and pictures: one face, held.
func show_face(what: String) -> void:
	_set_face({"calm": Vector3.ZERO, "blink": Vector3(1, 0, 0), "half": Vector3(0.5, 0, 0), "grin": Vector3(0, 1, 0), "shock": Vector3(0, 0, 1)}[what])


## How far back the pump or the bolt is, 0..1, at `t` = 0..1 through the move.
static func work_curve(t: float) -> float:
	return sin(clampf((t - 0.2) / 0.62, 0.0, 1.0) * PI) if t >= 0.0 else 0.0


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
	var twist := sin(_phase * TAU) * _walk * lerpf(0.05, 0.15, _run) * (1.0 if gun == null else lerpf(0.4, 1.0, _low))
	var beat := cos(_phase * TAU * 2.0 - 0.9) * _walk * (1.0 - _crouch * 0.6) # twice a stride: each foot lands
	var jolt := beat * lerpf(0.008, 0.045, _run)
	var tip := sin(_phase * TAU) * _walk * lerpf(0.012, 0.05, _run) * (1.0 if gun == null else lerpf(0.4, 1.0, _low))
	_turn(B.SPINE, B.HIPS, Vector3(-lean * 0.4 + chest_look * 0.4, -_hip_yaw * 0.5 + _lag * 0.5, -side * 0.3 + sway * 0.6))
	_turn(B.CHEST, B.SPINE, Vector3(-lean * 0.25 + chest_look * 0.6 + breathe * 0.008 + _flinch.z * 0.22 - jolt,
		-_hip_yaw * 0.5 + twist + _lag * 0.5, sway * 0.5 - _flinch.x * 0.2 - tip))
	var head_pitch := look - chest_look + lean + jolt * 0.7 # level eyes, whatever the body does
	_turn(B.NECK, B.CHEST, Vector3(head_pitch * 0.4, -twist * 0.5 + _glance * 0.4 - _lag * 0.5, tip * 0.5))
	_turn(B.HEAD, B.NECK, Vector3(head_pitch * 0.6, -twist * 0.5 + _glance * 0.6 - _lag * 0.6, side * 0.4 + tip * 0.4))
	for i in 2: # shoulders ride up as the weight lands, most on the side that swings forward; breathing lifts both
		var fore := sin(_phase * TAU) * (1.0 if i == 0 else -1.0)
		_shrug[i] = (beat * 0.5 + 0.5 + fore * 0.4) * _walk * lerpf(0.004, 0.02, _run) + breathe * 0.0025 + absf(_lag) * 0.02
	if gun:
		_shrug[1] += clampf(_kick, 0.0, 0.1) * 0.16 + (1.0 - _low) * 0.008 # into the stock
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
	var pm := work_curve(_pump)
	var run := sin(_phase * TAU) * _walk
	# Sprinting it hangs across the body and swings with the shoulders. Aimed, it only rolls about its own
	# barrel when the body turns: the muzzle stays on the spot the hunter looks at.
	var swing := run * _low * lerpf(0.5, 1.0, _run)
	var thump := cos(_phase * TAU * 2.0 - 0.5) * _walk * _low * _run
	var rot := Vector3(_pitch * (1.0 - low * 0.6) + _kick * 0.9 - low * 0.58 - th * 0.35 - rl * 0.12 + breathe * 0.006 + thump * 0.07,
		low * 0.72 + rl * 0.3 + th * 0.4 + run * 0.03 * (1.0 - _low) + swing * 0.2 + _lag * _low * 0.8,
		rl * 0.45 + low * 0.24 + pm * (0.12 if gun_kind == 2 else 0.05) + swing * 0.14 + _lag * 0.3)
	var off := Vector3(-low * 0.02 - _low * 0.03 + swing * 0.05, -low * 0.15 - raise * 0.06 - rl * 0.03 + absf(run) * 0.008 - thump * 0.025,
		_kick * 0.75 - low * 0.05 - _low * 0.03) # (clear of the upper arm)
	var rb := Basis.from_euler(rot)
	var g := Transform3D(rb, at + rb * off) * Transform3D(Basis.IDENTITY, -_sh)
	mount.transform = g * _mount_rest
	Weapons.work(gun, pm if gun_kind > 0 else ak_slide(_reload * PH.AK_RELOAD_TIME if _reload >= 0.0 else -1.0, _since_fire))
	# Hands: each in its own grip on the gun, unless it is busy.
	var at_gun := mount.transform * gun.transform
	if _reload >= 0.0:
		_reload_hands(at_gun, _reload * PH.AK_RELOAD_TIME)
	else:
		gun_hands(at_gun, gun_kind, pm, _pump, 1.0 - smoothstep(0.05, 0.16, _since_fire))
	if _throw >= 0.0: # the left hand throws: back past the ear, then forward
		var go := smoothstep(0.2, THROW_RELEASE + 0.08, _throw)
		var p := Vector3(-0.36, 1.66, 0.14).lerp(Vector3(-0.14, 1.6, -0.56), go)
		var away := hand_basis(Vector3(0, 0.8, 0.35).lerp(Vector3(0.1, 0.1, -1.0), go), Vector3(-0.2, -0.3, 1.0).lerp(Vector3(0, 1.0, 0.1), go))
		_throw_hand(_d[B.CHEST] * Transform3D(away, p), _throw)
	_hold_ball(_throw >= 0.0 and _throw < THROW_RELEASE)
	_arm(B.UAR, _hand_r)
	_arm(B.UAL, _hand_l)


var _hand_l := Transform3D.IDENTITY # where the hands go this frame (the hand bones, in model space)
var _hand_r := Transform3D.IDENTITY


## Both hands on gun `kind` at `g`. `work` = how far back the pump or bolt is, `p` = 0..1 through that move
## (-1 = not moving), `pull` = 0..1 the trigger finger's squeeze.
func gun_hands(g: Transform3D, kind: int, work: float, p: float, pull: float) -> void:
	var n: String = ["ak", "shotgun", "sniper"][kind]
	_hand_l = g * HandPoses.GRIP[n + "_left"]
	_hand_r = g * HandPoses.GRIP[n + "_right"]
	_f_now[0] = fingers(n + "_left").duplicate()
	_f_now[1] = fingers(n + "_right").duplicate()
	_f_now[1][8] += 11.0 * pull
	_f_now[1][9] += 7.0 * pull
	if kind == 1:
		_hand_l = g * Transform3D(Basis.IDENTITY, Vector3(0, 0, Weapons.PUMP_TRAVEL * work)) * HandPoses.GRIP[n + "_left"]
	elif kind == 2 and p >= 0.0: # the bolt: to the knob, up, back, forward, down, back to the grip
		var on := smoothstep(0.02, 0.17, p) * (1.0 - smoothstep(0.84, 0.99, p))
		var bolt := Weapons.bolt_at(work)
		var knob := bolt * Weapons.BOLT_KNOB - Weapons.bolt_at(0.0) * Weapons.BOLT_KNOB
		var h := Transform3D(Basis(Vector3.BACK, bolt.basis.get_euler().z * 0.45), Vector3.ZERO)
		var grip: Transform3D = HandPoses.GRIP["bolt_right"]
		var k0 := Weapons.bolt_at(0.0) * Weapons.BOLT_KNOB
		_to_hand(1, g * Transform3D(Basis.IDENTITY, k0 + knob) * h * Transform3D(Basis.IDENTITY, -k0) * grip, fingers("bolt_right"), on)


## Blend one hand (0 left, 1 right) from where it is now towards `t` with its fingers in `pose`.
func _to_hand(side: int, t: Transform3D, pose: PackedFloat32Array, by: float) -> void:
	if by <= 0.0:
		return
	if side == 0:
		_hand_l = _hand_l.interpolate_with(t, by)
	else:
		_hand_r = _hand_r.interpolate_with(t, by)
	for i in 25:
		_f_now[side][i] = lerpf(_f_now[side][i], pose[i], by)


## A hand pointing along `y` with its back towards `z`.
static func hand_basis(y: Vector3, z: Vector3) -> Basis:
	y = y.normalized()
	z = (z - y * z.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


## The throwing hand: off the gun with the grenade, then (after the release) open and back to the gun.
func _throw_hand(h: Transform3D, t: float) -> void:
	_to_hand(0, h, fingers("ball_left"), smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.6, 0.98, t)))
	var open := smoothstep(THROW_RELEASE - 0.04, THROW_RELEASE + 0.06, t) * (1.0 - smoothstep(0.62, 0.8, t))
	for i in 25:
		_f_now[0][i] = lerpf(_f_now[0][i], fingers("open")[i], open)


func _hold_ball(on: bool) -> void:
	if on and ball == null:
		ball = GrenadeLook.make_model()
		add_child(ball)
		MapWeather.dry(ball)
		ball.name = "HeldGrenade"
	if ball:
		ball.visible = on
		if on:
			ball.transform = _hand_l * (HandPoses.GRIP["ball_left"] as Transform3D).affine_inverse()


## Third person: the magazine in the left hand instead of in the gun.
func _carry_mag(on: bool, at := Transform3D.IDENTITY) -> void:
	var own := gun.get_node_or_null("Mag") as Node3D if gun else null
	if own:
		own.visible = not on
	if on and _loose_mag == null:
		_loose_mag = Weapons.make_ak_mag()
		add_child(_loose_mag)
		MapWeather.dry(_loose_mag)
	if _loose_mag:
		_loose_mag.visible = on
		_loose_mag.transform = at


## The AK reload, timed like the first-person one: magazine out 0.22 s, in 1.10 s, charging handle 1.55 s.
func _reload_hands(g: Transform3D, s: float) -> void:
	var grip: Transform3D = HandPoses.GRIP["mag_left"]
	var belt := _d[B.HIPS] * Transform3D(hand_basis(Vector3(0.1, -1.0, -0.1), Vector3(-1.0, 0, -0.2)), Vector3(-0.25, 0.99, -0.1))
	var down := g * Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(-0.02, -0.22, 0.06)) * grip
	var t := g * grip
	t = t.interpolate_with(down, smoothstep(0.24, 0.42, s))
	t = t.interpolate_with(belt, smoothstep(0.38, 0.6, s))
	t = t.interpolate_with(down, smoothstep(0.64, 0.92, s))
	t = t.interpolate_with(g * grip, smoothstep(0.9, 1.1, s))
	reload_hands(g, s, t)
	var has_mag := s > 0.22 and s < 1.1 and not (s > 0.55 and s < 0.66)
	_carry_mag(has_mag, _hand_l * grip.affine_inverse())


## How far back the AK's charging handle is pulled, `s` seconds into the reload.
static func rack(s: float) -> float:
	return smoothstep(1.44, 1.51, s) * (1.0 - smoothstep(1.52, 1.59, s))


## The AK's charging handle, 0..1: pulled in a reload (`s` seconds in, -1 = none), and thrown back by every shot.
static func ak_slide(s: float, since_shot: float) -> float:
	return maxf(rack(s), sin(clampf(since_shot / 0.08, 0.0, 1.0) * PI))


## Shared with the first-person arms: `t` = the left hand while it has the magazine. The right hand racks it.
func reload_hands(g: Transform3D, s: float, t: Transform3D) -> void:
	gun_hands(g, 0, 0.0, -1.0, 0.0)
	_to_hand(0, t, fingers("mag_left"), smoothstep(0.0, 0.17, s) * (1.0 - smoothstep(1.16, 1.4, s)))
	var pull := rack(s)
	var k0 := Weapons.bolt_at(0.0) * Weapons.BOLT_KNOB
	var rack := g * Transform3D(Basis.IDENTITY, Weapons.AK_HANDLE - k0 + Vector3(0, 0, Weapons.AK_RACK * pull)) * (HandPoses.GRIP["bolt_right"] as Transform3D)
	_to_hand(1, rack, fingers("bolt_right"), smoothstep(1.16, 1.4, s) * (1.0 - smoothstep(1.6, 1.78, s)))


## Empty hands (the lobby): arms hang and swing; now and then one waves or rests on the hip.
func _free_arms(breathe: float) -> void:
	_hold_ball(false)
	var sw := sin(_phase * TAU) * _walk * lerpf(0.2, 0.34, _run)
	var bent := _run * _walk
	for i in 2:
		var ua := B.UAL if i == 0 else B.UAR
		var sgn := -1.0 if i == 0 else 1.0
		var fwd := sw * (1.0 if i == 0 else -1.0)
		# the hand, relative to the chest at rest
		var hand := Vector3(_j[ua].x + sgn * (0.12 + breathe * 0.004), _j[ua].y - 0.49 + bent * 0.22, _j[ua].z * 0.35 - 0.05 - fwd - bent * 0.16)
		var pole := Vector3(sgn * 0.45, 0, 1.0)
		var rest := 1.0 - _walk
		var f := _mixed(fingers("relax"), fingers("fist"), bent * 0.75)
		# which way the hand points and which way its back faces; `bend` = how much it has its own mind
		# about that instead of carrying on along the forearm
		var point := Vector3(0, -1, -0.25)
		var back := Vector3(sgn, 0.1, -0.35)
		var bend := 0.25
		if idle_style == 1 and i == 0: # hand on the hip
			hand = hand.lerp(Vector3(-0.275, 1.05, 0.02), rest)
			pole = pole.lerp(Vector3(-1.0, 0, 0.5), rest)
			point = point.lerp(Vector3(0.3, -0.5, -0.85), rest)
			back = back.lerp(Vector3(-1.0, 0.1, -0.35), rest)
			bend = lerpf(bend, 0.9, rest)
			f = _mixed(f, fingers("hip"), rest)
		elif idle_style == 2: # hands together in front
			hand = hand.lerp(Vector3(sgn * 0.075, 1.075 + sgn * 0.012, -0.215 - sgn * 0.022), rest)
			pole = pole.lerp(Vector3(sgn, -0.5, 0.2), rest)
			point = point.lerp(Vector3(-sgn * 0.9, -0.55, -0.15), rest)
			back = back.lerp(Vector3(0, 0.35, -1.0), rest)
			bend = lerpf(bend, 0.7, rest)
		if _cheer > 0.0:
			var up := smoothstep(0.0, 1.0, _cheer)
			var pump := sin(_t * 9.0 + i * 0.9)
			hand = hand.lerp(Vector3(sgn * (0.33 + pump * 0.03), 1.86 + pump * 0.07, -0.06), up)
			pole = pole.lerp(Vector3(sgn, -0.5, 0.35), up)
			point = point.lerp(Vector3(-sgn * 0.1, 1, -0.1), up)
			back = back.lerp(Vector3(sgn * 0.6, 0, 1), up)
			f = _mixed(f, fingers("fist"), up)
		if i == 1 and _wave >= 0.0:
			var w := smoothstep(0.0, 0.16, _wave) * (1.0 - smoothstep(0.82, 1.0, _wave))
			var wag := sin(_wave * TAU * 3.5)
			hand = hand.lerp(Vector3(0.36 + wag * 0.07, 1.68, -0.14), w)
			pole = pole.lerp(Vector3(1.0, -0.7, 0.1), w)
			point = point.lerp(Vector3(wag * 0.4, 1, -0.12), w)
			back = back.lerp(Vector3(0.12, 0.1, 1.0), w)
			bend = lerpf(bend, 0.75, w)
			f = _mixed(f, fingers("open"), w)
		_f_now[i] = f
		var chest := _d[B.CHEST]
		_limb(ua, chest * hand, _elbow_rest(ua), chest.basis * pole)
		var elbow := _d[ua + 1] * _j[ua + 1]
		var end := _d[ua + 1] * _j[ua + 2]
		var fore := (end - elbow).normalized()
		var along := fore.slerp((chest.basis * point).normalized(), bend) if fore.dot((chest.basis * point).normalized()) > -0.9 else fore
		_set_hand(ua, Transform3D(hand_basis(along, chest.basis * back), end))


func _mixed(a: PackedFloat32Array, b: PackedFloat32Array, t: float) -> PackedFloat32Array:
	if t <= 0.001:
		return a
	var o := a.duplicate()
	for i in 25:
		o[i] = lerpf(a[i], b[i], t)
	return o


func _elbow_rest(ua: int) -> Vector3:
	var ax := (_j[ua + 2] - _j[ua]).normalized()
	var e := _j[ua + 1] - _j[ua]
	return (e - ax * e.dot(ax)).normalized()


## Put the hand bone of arm `ua` at `h` and bend the elbow to suit.
func _arm(ua: int, h: Transform3D) -> void:
	var pole := _elbow_rest(ua)
	_limb(ua, h.origin, pole, _d[B.CHEST].basis * pole)
	_set_hand(ua, Transform3D(h.basis, _d[ua + 1] * _j[ua + 2]))


func _set_hand(ua: int, h: Transform3D) -> void:
	_d[ua + 2] = h * _rest[ua + 2].affine_inverse()


## The forearm turns with the wrist: half of the turn from the elbow on, all of it near the hand.
func _twist() -> void:
	for i in 2:
		var la := B.LAL if i == 0 else B.LAR
		var ax := (_j[la + 1] - _j[la]).normalized()
		var q := (_d[la].basis.transposed() * _d[la + 1].basis).get_rotation_quaternion()
		var turn := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI, PI)
		for k in 2:
			_d[(B.TAL if i == 0 else B.TAR) + k] = _d[la] * Transform3D(Basis(ax, turn * (0.5 if k == 0 else 1.0)), _j[la]) \
				* Transform3D(Basis.IDENTITY, -_j[la])


func _bend_fingers() -> void:
	for s in 2:
		if _f_set[s] == _f_now[s]:
			continue
		_f_set[s] = _f_now[s].duplicate()
		var a: PackedFloat32Array = _f_now[s]
		var m := 1.0 if s == 1 else -1.0 # spread and roll are mirrored on the left hand
		for f in 5:
			var o := f * 5
			var first: Quaternion = _f_base[s][f] * Quaternion(Vector3.BACK, deg_to_rad(-a[o] * m)) \
				* Quaternion(Vector3.UP, deg_to_rad(a[o + 1] * m)) * Quaternion(Vector3.RIGHT, deg_to_rad(-a[o + 2]))
			sk.set_bone_pose_rotation(_f_bone[s][f * 3], first)
			for k in 2:
				sk.set_bone_pose_rotation(_f_bone[s][f * 3 + 1 + k], Quaternion(Vector3.RIGHT, deg_to_rad(-a[o + 3 + k])))


## Two-bone reach: bones `b` and `b`+1 so that joint `b`+2 lands on `target`, bending towards `pole`.
func _limb(b: int, target: Vector3, pole_rest: Vector3, pole: Vector3) -> void:
	var parent: int = PARENTS[b]
	var a := _d[parent] * _j[b]
	if b == B.UAL or b == B.UAR:
		a.y += _shrug[0 if b == B.UAL else 1]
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
	_twist()
	_bend_fingers()
	apply_deltas(sk, _bone, _rest, _d)


## Stands exactly like `other` (the scanner's glow over the Last Stand sniper).
func mirror(other: HunterBody) -> void:
	for i in sk.get_bone_count():
		sk.set_bone_pose(i, other.sk.get_bone_pose(i))
	mount.transform = other.mount.transform
	if gun and other.gun:
		gun.transform = other.gun.transform
	position = other.position


static func apply_deltas(s: Skeleton3D, bones: PackedInt32Array, rest: Array[Transform3D], d: Array[Transform3D]) -> void:
	var g: Array[Transform3D] = []
	for i in COUNT:
		var t := d[i] * rest[i]
		g.append(t)
		var p: int = PARENTS[i]
		s.set_bone_pose(bones[i], (g[p].affine_inverse() * t if p >= 0 else t).orthonormalized())


# ------------------------------------------------------------------ going down

## How somebody goes down (1.23.0; before that everybody fell the same way). Picked by where the shot came from
## and how hard it hit: from behind = to the knees and on the face, from the front = two steps back and on the
## back, from the side = spun round, a close or heavy hit = off the feet. A wall in the way picks another way.
enum Fall { KNEES, STUMBLE, SPIN, THROWN }
const BEFORE := [0.62, 0.72, 0.46, 0.0] # seconds until the body tips over
const TIPS := [0.6, 0.62, 0.6, 0.62] # and how long it then takes to lie
const GOES := [0.0, 0.62, 0.35, 1.05] # how far it travels on the way (m)
const LIES := 0.95 # the room a person needs to go down that way (m); against a wall they slump

static var pace := 1.0 # the last find of a round: falls and loose pieces run slower for a moment (RoundMoments)
static var last_fall := -100000 # when somebody last went down on this screen (Time.get_ticks_msec)

var _fall_kind := Fall.STUMBLE
var _fall_from := Vector3.ZERO
var _fall_yaw := 0.0
var _fall_way := Vector3.BACK # the way the body falls (world, flat)
var _fall_go := 0.0
var _fall_spin := 0.0
var _tipped := false
var _limp := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO] # where the hands (out, up) and the feet (down, out) end up
var _roll := 0.0 # the way the head rolls
var _doll: Ragdoll # from the moment the body tips over (1.27.0)
var _head_up := 0.17 # from the neck joint to the middle of the head


## A copy of this person that falls over where they stood, drops the gun and fades. Everyone sees it.
## `power`: how hard the shot hit, 0 (or unknown) .. 1 (sniper rifle, grenade, shotgun from close by).
func fall_copy(game: Node3D, dir: Vector3, fade_at := 3.6, power := 0.0) -> HunterBody:
	var b := HunterBody.make(load(get_child(0).scene_file_path), -1)
	b.name = "Fallen"
	b.mesh.set_surface_override_material(0, mesh.get_surface_override_material(0))
	if hat > 0:
		b.hat = hat
		Hats.on_person(b, b.sk, b.mesh, hat)
	game.add_child(b)
	b.global_transform = Transform3D(Basis(Vector3.UP, global_basis.get_euler().y), global_position)
	b._d = _d.duplicate()
	b._f_now = [_f_now[0].duplicate(), _f_now[1].duplicate()]
	b._dead_bones = _d.duplicate()
	b._plan_fall(Vector3(dir.x, 0, dir.z), power)
	b._dead = 0.0
	b._fade_at = fade_at
	b._apply()
	last_fall = Time.get_ticks_msec()
	if gun:
		var g := Weapons.make_sniper(true) if gun_kind == 2 else (Weapons.make_shotgun(true) if gun_kind == 1 else Weapons.make_ak47(true))
		Weapons.paint(g, gun_paint)
		FxBits.of(game).add(g, gun.global_transform.orthonormalized(), dir.normalized() * (0.5 + power) + dir.normalized().cross(Vector3.UP) * (1.1 if randf() < 0.5 else -1.1) + Vector3.UP * 0.5,
			5.0, 0.035, 0.22, 3.0, true)
	return b


func _plan_fall(way: Vector3, power: float) -> void:
	_fall_from = global_position
	_fall_yaw = rotation.y
	var rng := RandomNumberGenerator.new() # the same fall on every screen
	rng.seed = hash([roundi(_fall_from.x * 4.0), roundi(_fall_from.z * 4.0)])
	var l := (global_basis.inverse() * way).normalized()
	if way.length() < 0.05: # nobody shot: the legs just go
		_fall_kind = Fall.KNEES
		way = global_basis * Vector3(rng.randf_range(-1, 1), 0, -0.6)
	elif power > 0.7:
		_fall_kind = Fall.THROWN
	elif absf(l.x) > 0.7:
		_fall_kind = Fall.SPIN
	elif l.z > 0.0:
		_fall_kind = Fall.STUMBLE if rng.randf() < 0.75 else Fall.SPIN
	else:
		_fall_kind = Fall.KNEES if rng.randf() < 0.75 else Fall.SPIN
	way = way.normalized()
	var free := _room(way)
	if free < LIES: # a wall: down on the spot, towards the freest side
		var best := way
		for turn: float in [0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
			var w := way.rotated(Vector3.UP, turn)
			var r := _room(w)
			if r > free + 0.1:
				free = r
				best = w
			if free >= LIES:
				break
		way = best
		_fall_kind = Fall.KNEES
	_fall_way = way
	_fall_go = clampf(free - LIES, 0.0, GOES[_fall_kind])
	if _fall_kind == Fall.SPIN:
		var side := signf(l.x) if absf(l.x) > 0.2 else (1.0 if rng.randf() < 0.5 else -1.0)
		_fall_spin = -side * rng.randf_range(1.9, 2.7)
	elif _fall_kind == Fall.THROWN:
		_fall_spin = rng.randf_range(-0.5, 0.5)
	for i in 2:
		_limp[i] = Vector2(rng.randf_range(0.3, 0.46), rng.randf_range(1.0, 1.22) if rng.randf() < 0.5 else rng.randf_range(1.52, 1.76)) # (in the chest's own space: out, up)
		_limp[2 + i] = Vector2(rng.randf_range(0.54, 0.78), rng.randf_range(0.1, 0.3))
	_roll = rng.randf_range(0.45, 0.8) * (1.0 if rng.randf() < 0.5 else -1.0)


## How far it is free along `w`, with floor to lie on (m, LIES + 1.1 at most).
func _room(w: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var reach := LIES + 1.1
	for y: float in [1.15]: # (over a sofa or a low table: the body drapes itself over it)
		var from := _fall_from + Vector3.UP * y
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + w * reach, PH.LAYER_WORLD))
		if not hit.is_empty():
			reach = minf(reach, from.distance_to(hit["position"]))
	for at: float in [0.6, 1.2, 1.9]: # (stairs are fine, the edge of a roof is not)
		var from := _fall_from + w * at + Vector3.UP * 0.9
		if at < reach and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.2, PH.LAYER_WORLD)).is_empty():
			return at
	return reach


func _process(delta: float) -> void:
	if _dead < 0.0:
		return
	_dead += delta * pace
	_fall_pose(delta * pace)
	var lying := smoothstep(0.0, 0.5, _dead - float(BEFORE[_fall_kind]) - float(TIPS[_fall_kind]) - 0.5)
	_set_face(Vector3(lying, 0, (1.0 - lying) * minf(0.4 + _dead * 9.0, 1.0))) # shocked, then the eyes fall shut
	if _dead > _fade_at:
		mesh.transparency = clampf((_dead - _fade_at) / 0.7, 0.0, 1.0)
		if hat > 0 and sk.has_node("HatBone"): # (its parts are opaque: it shrinks away instead)
			sk.get_node("HatBone").get_child(0).scale = Vector3.ONE * maxf(1.0 - mesh.transparency, 0.02)
	if _dead > _fade_at + 0.8:
		queue_free()


## Like _turn, but `t` of the way from how the bone was held when this part of the fall began.
func _sag(b: int, parent: int, euler: Vector3, t: float) -> void:
	var was := (_dead_bones[parent].basis.inverse() * _dead_bones[b].basis).get_rotation_quaternion()
	_d[b] = _d[parent] * Transform3D(Basis(was.slerp(Quaternion.from_euler(euler), t)), _j[b]) * Transform3D(Basis.IDENTITY, -_j[b])


func _fall_pose(delta: float) -> void:
	var before: float = BEFORE[_fall_kind]
	var all: float = before + TIPS[_fall_kind]
	var on := clampf(_dead / all, 0.0, 1.0)
	var gone := _fall_go * (1.0 - pow(1.0 - on, 1.8 if _fall_kind == Fall.THROWN else 1.4))
	var hop := 0.0
	if _fall_kind == Fall.THROWN:
		hop = 0.3 * 4.0 * on * (1.0 - on)
	rotation.y = _fall_yaw + _fall_spin * (1.0 - pow(1.0 - on, 1.7))
	global_position = _fall_from + _fall_way * gone + Vector3.UP * hop
	var d := (global_basis.inverse() * _fall_way).normalized()
	if _dead < before:
		_fall_upright(clampf(_dead / before, 0.0, 1.0), d, gone)
	else:
		if not _tipped: # whatever the pose is now is where the body tips over from
			_tipped = true
			if before > 0.0:
				_fall_upright(1.0, d, gone)
				_dead_bones = _d.duplicate()
		var s := clampf((_dead - before) / TIPS[_fall_kind], 0.0, 1.0)
		_fall_over(s, maxf(_dead - all, 0.0), d)
		_go_limp(s, delta)
	for i in 2:
		_f_now[i] = _mixed(_f_now[i], fingers("relax"), 0.12) # the grip lets go
	_apply()


## Still on the feet (or the knees), going. `x` 0..1; `d` = the way it goes, in the body's own space.
func _fall_upright(x: float, d: Vector3, gone: float) -> void:
	var soft := smoothstep(0.0, 1.0, x)
	var h0 := _dead_bones[B.HIPS] * _j[B.HIPS]
	var thigh := _j[B.ULL].distance_to(_j[B.LLL])
	var shin := _j[B.LLL].distance_to(_j[B.FL])
	var jolt := sin(minf(x * 2.4, 1.0) * PI) # the shot itself
	var h := h0
	var lean := 0.0 # the trunk: + = along d
	var bow := 0.0 # chest, neck and head forward (-) or back (+)
	match _fall_kind:
		Fall.KNEES:
			var drop := minf(x / 0.72, 1.0)
			h.y = lerpf(h0.y, thigh + 0.07 + _j[B.HIPS].y - _j[B.ULL].y, drop * drop) + 0.03 * sin(clampf((x - 0.72) / 0.28, 0, 1) * PI)
			lean = 0.16 * smoothstep(0.5, 1.0, x)
			bow = -0.34 * soft + 0.2 * jolt
		Fall.STUMBLE:
			h.y -= 0.05 * soft + 0.05 * sin(x * PI * 2.0) * soft
			lean = 0.1 + 0.2 * soft
			bow = -0.3 * jolt + 0.22 * soft
		Fall.SPIN:
			h.y -= 0.16 * soft
			lean = 0.26 * soft
			bow = -0.2 * jolt
	var tip := Basis(Vector3.UP.cross(d).normalized(), lean)
	_d[B.HIPS] = Transform3D(tip * Basis(_dead_bones[B.HIPS].basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, soft)), h) \
		* Transform3D(Basis.IDENTITY, -_j[B.HIPS])
	var lead := clampf(_fall_spin, -1, 1) * 0.5 * jolt # the chest goes round first
	_sag(B.SPINE, B.HIPS, Vector3(bow * 0.5, lead * 0.5, 0), minf(x * 3.0, 1.0))
	_sag(B.CHEST, B.SPINE, Vector3(bow * 0.6, lead * 0.5, 0), minf(x * 3.0, 1.0))
	_sag(B.NECK, B.CHEST, Vector3(bow * 0.7, -lead * 0.6, 0), minf(x * 3.0, 1.0))
	_sag(B.HEAD, B.NECK, Vector3(bow * 0.8, 0, _roll * 0.3 * soft), minf(x * 3.0, 1.0))
	for i in 2:
		var sgn := -1.0 if i == 0 else 1.0
		var ul := B.ULL if i == 0 else B.ULR
		var foot0 := _dead_bones[ul + 2] * _j[ul + 2]
		var foot := foot0
		var point := 0.0
		var pole := Vector3.FORWARD
		match _fall_kind:
			Fall.KNEES:
				var down := smoothstep(0.15, 0.75, x)
				foot = foot0.lerp(Vector3(h.x + sgn * 0.13, 0.08, h.z + shin * 0.96), down)
				point = -1.15 * down
				pole = Vector3(sgn * 0.15, -0.3, -1)
			Fall.STUMBLE: # a step back with one foot, then the other; in between they stay where they are
				var at := clampf((x - (0.05 if i == 0 else 0.46)) / 0.46, 0.0, 1.0)
				foot = foot0 - d * gone + d * ((0.52 if i == 0 else 0.7) * smoothstep(0.0, 1.0, at) * _fall_go / GOES[Fall.STUMBLE])
				foot.y = foot0.y + 0.13 * sin(at * PI)
			Fall.SPIN: # dragged round
				foot = foot0 - d * gone * 0.6
				foot.y = foot0.y + 0.07 * absf(sin((x + 0.5 * i) * PI * 2.0)) * (1.0 - x)
		_limb(ul, foot, Vector3.FORWARD, pole)
		_d[ul + 2] = Transform3D(_d[ul + 1].basis * Basis.from_euler(Vector3(point, 0, 0)) if _fall_kind == Fall.KNEES
			else _dead_bones[ul + 2].basis, _d[ul + 1] * _j[ul + 2]) * Transform3D(Basis.IDENTITY, -_j[ul + 2])
		var ua := B.UAL if i == 0 else B.UAR
		var hand0 := _dead_bones[ua + 2] * _j[ua + 2]
		var sh := _d[B.CHEST] * _j[ua]
		var to := sh + Vector3(sgn * 0.1, -0.55, -0.06) # hanging
		if _fall_kind == Fall.STUMBLE: # arms out for balance
			to = sh + _d[B.CHEST].basis * Vector3(sgn * 0.44, 0.06 + 0.22 * sin(x * 7.0 + i * 1.8), -0.22)
		elif _fall_kind == Fall.SPIN: # flung out by the turn
			to = sh + _d[B.CHEST].basis * Vector3(sgn * 0.5, -0.12 + 0.1 * jolt, 0.12 * signf(_fall_spin) * sgn)
		_limb(ua, hand0.lerp(to, smoothstep(0.06, 0.62, x)), _elbow_rest(ua), _d[B.CHEST].basis * Vector3(sgn * 0.6, -0.5, 0.7))
		_d[ua + 2] = Transform3D(_d[ua + 1].basis, _d[ua + 1] * _j[ua + 2]) * Transform3D(Basis.IDENTITY, -_j[ua + 2])


## Tipping over until it lies. `s` 0..1, `after` = seconds since it landed.
func _fall_over(s: float, after: float, d: Vector3) -> void:
	var t := s * s * (1.6 - 0.6 * s) # slow start, then gravity
	if _fall_kind == Fall.THROWN:
		t = s * (1.3 - 0.3 * s)
	var bump := exp(-6.0 * after) * absf(sin(after * 10.0)) if after > 0.0 else 0.0 # one small bounce, then still
	var axis := Vector3.UP.cross(d).normalized()
	var h0 := _dead_bones[B.HIPS] * _j[B.HIPS]
	var h := h0 + d * (0.42 * t)
	h.y = lerpf(h0.y - smoothstep(0.0, 0.5, s) * 0.12 * (1.0 - t), 0.14, t) + bump * 0.05
	var stood := Basis(_dead_bones[B.HIPS].basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, t))
	_d[B.HIPS] = Transform3D(Basis(axis, (PI * 0.5 - 0.04) * t) * stood, h) * Transform3D(Basis.IDENTITY, -_j[B.HIPS])
	var back := d.z > 0.0 # lands on the back
	var curl := (0.3 * sin(t * PI) + 0.06 + bump * 0.12) * (-1.0 if back else 1.0)
	var ease := smoothstep(0.0, 0.7, s)
	_sag(B.SPINE, B.HIPS, Vector3(curl * 0.5, 0, 0), ease)
	_sag(B.CHEST, B.SPINE, Vector3(curl * 0.5, 0.12 * t, 0), ease)
	# The head comes down last and rolls to one side; somebody on their face has it turned right over.
	var rolled := (_roll if back else signf(_roll) * 1.15) * (smoothstep(0.5, 1.0, s) + (0.0 if after <= 0.0 else 0.22 * exp(-5.0 * after) * sin(after * 12.0)))
	_sag(B.NECK, B.CHEST, Vector3(curl * (1.0 - 0.6 * s) + bump * (-0.3 if back else 0.3), rolled * 0.45, 0), ease)
	_sag(B.HEAD, B.NECK, Vector3(-0.08 * t, rolled * 0.55, 0.1 * t), ease)
	for i in 2:
		var sgn := -1.0 if i == 0 else 1.0
		var ul := B.ULL if i == 0 else B.ULR
		var foot0 := _dead_bones[ul + 2] * _j[ul + 2]
		var sideways := axis * (sgn * (1.0 if back else -1.0))
		var lie: Vector3 = h - d * _limp[2 + i].x + sideways * _limp[2 + i].y
		lie.y = 0.1
		var foot := foot0.lerp(lie, smoothstep(0.25, 1.0, t))
		if _fall_kind == Fall.THROWN: # the legs trail through the air
			foot.y += 0.3 * sin(s * PI) * (1.0 if i == 0 else 0.7)
		var pole := (Vector3.FORWARD).slerp((Vector3.UP * 0.6 + sideways).normalized(), clampf(t, 0.01, 0.99))
		_limb(ul, foot, Vector3.FORWARD, pole)
		var turned := (_dead_bones[ul + 1].basis.inverse() * _dead_bones[ul + 2].basis).get_rotation_quaternion()
		_d[ul + 2] = Transform3D(_d[ul + 1].basis * Basis(turned.slerp(Quaternion.from_euler(Vector3(-0.45, 0, 0)), t)), _d[ul + 1] * _j[ul + 2]) \
			* Transform3D(Basis.IDENTITY, -_j[ul + 2])
		# The arms are thrown up by the fall, slap down just after the body and come to rest.
		var ua := B.UAL if i == 0 else B.UAR
		var hand0 := _dead_bones[ua + 2] * _j[ua + 2]
		var flung: Vector3 = _d[B.CHEST] * Vector3(_j[ua].x + sgn * _limp[i].x, _limp[i].y, 0.05)
		var late := clampf((s + after * 1.6) * 0.82, 0.0, 1.0)
		flung.y = maxf(flung.y, 0.07) + (0.42 if _fall_kind == Fall.THROWN else 0.2) * sin(late * PI) * smoothstep(0.1, 0.5, s) + (0.1 * exp(-7.0 * after) * absf(sin(after * 9.0 + i)) if late >= 1.0 else 0.0)
		_limb(ua, hand0.lerp(flung, smoothstep(0.0, 0.8, s)), _elbow_rest(ua), _d[B.CHEST].basis * Vector3(sgn, -0.4, 0.5).lerp(Vector3(sgn * 0.4, -1.0, -0.12 if back else 0.12), t)) # (in the end the elbows lie on the floor)
		_d[ua + 2] = Transform3D(_d[ua + 1].basis, _d[ua + 1] * _j[ua + 2]) * Transform3D(Basis.IDENTITY, -_j[ua + 2])


## The points of the limp body, from the deltas `d` of a pose (model space).
func _doll_points(d: Array[Transform3D]) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(Ragdoll.COUNT)
	o[Ragdoll.P.HIP_L] = d[B.HIPS] * _j[B.ULL]
	o[Ragdoll.P.HIP_R] = d[B.HIPS] * _j[B.ULR]
	o[Ragdoll.P.WAIST] = d[B.SPINE] * _waist()
	o[Ragdoll.P.NECK] = d[B.CHEST] * _j[B.NECK]
	o[Ragdoll.P.SH_L] = d[B.CHEST] * _j[B.UAL]
	o[Ragdoll.P.SH_R] = d[B.CHEST] * _j[B.UAR]
	o[Ragdoll.P.HEAD] = d[B.HEAD] * (_j[B.NECK] + Vector3(0, _head_up, 0))
	for i in 2:
		var ul := B.ULL if i == 0 else B.ULR
		var ua := B.UAL if i == 0 else B.UAR
		o[Ragdoll.P.KNEE_L + i] = d[ul] * _j[ul + 1]
		o[Ragdoll.P.ANK_L + i] = d[ul + 1] * _j[ul + 2]
		o[Ragdoll.P.TOE_L + i] = d[ul + 2] * _toe(ul + 2)
		o[Ragdoll.P.ELB_L + i] = d[ua] * _j[ua + 1]
		o[Ragdoll.P.WR_L + i] = d[ua + 1] * _j[ua + 2]
	return o


func _waist() -> Vector3:
	return (_j[B.SPINE] + _j[B.CHEST]) * 0.5


func _toe(foot: int) -> Vector3:
	return Vector3(_j[foot].x, 0.035, _j[foot].z - 0.15)


## The planned fall lets go of the body: from here on it is limp, and for a moment still leans on the plan.
func _go_limp(s: float, delta: float) -> void:
	var plan := global_transform * _doll_points(_d)
	if _doll == null:
		var flat: Array[Transform3D] = []
		flat.resize(COUNT)
		flat.fill(Transform3D.IDENTITY)
		_doll = Ragdoll.new(_doll_points(flat), plan, get_world_3d().direct_space_state,
			_fall_way * (2.6 if _fall_kind == Fall.THROWN else 0.5) + Vector3.UP * (1.5 if _fall_kind == Fall.THROWN else 0.0))
	_doll.step(delta, plan, clampf(1.0 - s / 0.8, 0.0, 1.0))
	_from_doll()


func _from_doll() -> void:
	var inv := global_transform.affine_inverse()
	var p: PackedVector3Array = inv * _doll.at
	var mid := (p[Ragdoll.P.HIP_L] + p[Ragdoll.P.HIP_R]) * 0.5
	var mid0 := (_j[B.ULL] + _j[B.ULR]) * 0.5
	var w0 := _waist()
	var hb := _frame(p[Ragdoll.P.WAIST] - mid, p[Ragdoll.P.HIP_R] - p[Ragdoll.P.HIP_L]) * _frame(w0 - mid0, _j[B.ULR] - _j[B.ULL]).transposed()
	_d[B.HIPS] = Transform3D(hb, mid) * Transform3D(Basis.IDENTITY, -mid0)
	var cb := _frame(p[Ragdoll.P.NECK] - p[Ragdoll.P.WAIST], p[Ragdoll.P.SH_R] - p[Ragdoll.P.SH_L]) \
		* _frame(_j[B.NECK] - w0, _j[B.UAR] - _j[B.UAL]).transposed()
	var sb := Basis(hb.get_rotation_quaternion().slerp(cb.get_rotation_quaternion(), 0.5))
	_d[B.SPINE] = Transform3D(sb, _d[B.HIPS] * _j[B.SPINE]) * Transform3D(Basis.IDENTITY, -_j[B.SPINE])
	_d[B.CHEST] = Transform3D(cb, _d[B.SPINE] * _j[B.CHEST]) * Transform3D(Basis.IDENTITY, -_j[B.CHEST])
	# The head follows its own point and rolls to one side; on the face it is turned right over.
	var neck := _d[B.CHEST] * _j[B.NECK]
	var up := (p[Ragdoll.P.HEAD] - p[Ragdoll.P.NECK]).normalized()
	var nb := Basis(Quaternion(cb.y.normalized(), up)) * cb
	var down := inv.basis.orthonormalized() * Vector3.DOWN
	var face_down := clampf((nb * Vector3.FORWARD).dot(down), 0.0, 1.0)
	var lying := 1.0 - absf(up.dot(down))
	nb = nb * Basis(Vector3.UP, _roll * lerpf(0.7, 1.0, face_down) * lying * clampf(_doll.age * 2.2, 0.0, 1.0) + signf(_roll) * 0.45 * face_down * lying)
	_d[B.NECK] = Transform3D(Basis(cb.get_rotation_quaternion().slerp(nb.get_rotation_quaternion(), 0.5)), neck) * Transform3D(Basis.IDENTITY, -_j[B.NECK])
	_d[B.HEAD] = Transform3D(nb, _d[B.NECK] * _j[B.HEAD]) * Transform3D(Basis.IDENTITY, -_j[B.HEAD])
	for i in 2:
		var ul := B.ULL if i == 0 else B.ULR
		var hip := _d[B.HIPS] * _j[ul]
		var knee := p[Ragdoll.P.KNEE_L + i]
		var ank := p[Ragdoll.P.ANK_L + i]
		_bones(ul, hip, knee, ank, Vector3.FORWARD, (p[Ragdoll.P.HIP_R] - p[Ragdoll.P.HIP_L]).cross(ank - hip).normalized())
		var foot := _d[ul + 1] * _j[ul + 2]
		var shin := (foot - _d[ul + 1] * _j[ul + 1]).normalized()
		var shin0 := (_j[ul + 2] - _j[ul + 1]).normalized()
		var fb := _frame(p[Ragdoll.P.TOE_L + i] - ank, -shin) * _frame(_toe(ul + 2) - _j[ul + 2], -shin0).transposed()
		_d[ul + 2] = Transform3D(fb, foot) * Transform3D(Basis.IDENTITY, -_j[ul + 2])
		var ua := B.UAL if i == 0 else B.UAR
		var rest := _elbow_rest(ua)
		_bones(ua, _d[B.CHEST] * _j[ua], p[Ragdoll.P.ELB_L + i], p[Ragdoll.P.WR_L + i], rest, cb * rest)
		_d[ua + 2] = Transform3D(_d[ua + 1].basis, _d[ua + 1] * _j[ua + 2]) * Transform3D(Basis.IDENTITY, -_j[ua + 2])


## A limb through three points, with the bones' own lengths. `usual` = where the middle joint points when straight.
func _bones(b: int, a: Vector3, m: Vector3, e: Vector3, pole_rest: Vector3, usual: Vector3) -> void:
	m = a + (m - a).normalized() * _j[b].distance_to(_j[b + 1])
	e = m + (e - m).normalized() * _j[b + 1].distance_to(_j[b + 2])
	var line := (e - a).normalized()
	var off := m - a
	off -= line * off.dot(line)
	var out := off * 12.0 + (usual - line * usual.dot(line)) * 0.3
	var r := place(_j[b], _j[b + 1], _j[b + 2], pole_rest, a, m, e, out.normalized())
	_d[b] = r[0]
	_d[b + 1] = r[1]
