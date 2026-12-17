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
static var HELD_AT: Array = GunBook.part("BODY", "held_at")
static var HOLD: Array = GunBook.part("BODY", "hold") # the hands on each gun (HandPoses)
static var MAG_HOLD: Array = GunBook.part("BODY", "mag_hold") # and on its magazine
static var SHOT_KICK: Array = GunBook.part("BODY", "shot_kick")
const RAISE_TIME := 0.3 # a new gun comes up from the hip
const PUMP_TIME := 0.5
const BOLT_TIME := 1.05
const THROW_TIME := 0.62
const THROW_RELEASE := 0.36 # of THROW_TIME: the grenade leaves the hand (GrenadeLook shows it from here on)
# Steps (1.29.0). A foot on the floor stands still in the world; the other one flies to where it will be needed next.
const STEP_RATE := [0.95, 0.215] # strides of one foot a second: standing start, and more for each m/s
const STEP_REACH := [0.62, 0.84] # metres the body moves over one foot: walking slowly, running
const STEP_AHEAD := 0.42 # share of them before the hips are over it: one lands close and pushes off far behind
const SIDE_QUICK := 0.44 # sideways and backwards: this much quicker ...
const SIDE_SHORT := 0.46 # ... and shorter
const HIPS_LEFT := 0.96 # how far the hips turn away from the gun (radians); to the right they go with the shoulders
const HIPS_RIGHT := 1.08
const HIPS_SPEED := 13.0 # how fast they follow (a spring's rate)
const SWING_OUT := 0.6 # how fast a foot sets off and arrives, against its average on the way
const SWING_IN := 0.2
const FAR := 2.0 # metres in one frame: they were put somewhere else
const STOP_RATE := 2.6 # strides a second when stopping: the last steps come quickly
const CREEP_UP := 0.095 # metres the hips are higher when walking crouched than when crouching still
const CREEP_LEAN := 0.43 # ... and how far the back comes down for it: the head stays inside the crouched shape that shots are tested against
const CLIMBING := 1.6 # m/s up or down: faster than that somebody jumps, falls or is on the stairs
const NEAR_FLOOR := 0.35 # m: a floor so close under the feet means stairs, a ramp or a kerb
const GUN_DOWN := 8.0 # m/s: sprinting the gun comes down ...
const GUN_UP := 6.6 # ... and up again (apart, or it would twitch when the net makes a walk uneven)
const TOE := 0.155 # the foot rolls over this point, so far before the ankle, and lands on the heel, so far behind it
const HEEL := 0.07
## The models do not stand flat: for each foot where the shoe points, how far its toes must come up (radians) and how high
## the ankle is over the floor then (metres).
const SOLES := {"hunter_tie": [[0.51, 0.07, 0.077], [-0.21, 0.05, 0.079]], "hunter_tee": [[0.44, 0.115, 0.068], [-0.16, 0.045, 0.077]],
	"laststand": [[0.51, -0.015, 0.086], [-0.28, 0.005, 0.083]]}

## The person: their texture, a dyed shirt in the lobby, and a face that moves (1.27.0). The face is painted on the skin,
## so tools/bake_faces.py drew a shut-eyed, a grinning and a shocked one; UV2 says where on those pictures a point of
## the skin lies and the green vertex colour that it is face at all.
## Clothes (1.29.0): tools/bake_cloth.py made the folds and seams (a normal map) and what each part is like (roughness, how
## open it lies, how many short fibres it has - which also tells the shirt to dye - and its weave). The same on Low, Medium
## and High.
const PERSON_SHADER := "shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D faces : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_transparent;
uniform float dyed = 0.0; // 1 = the shirt gets its player's colour
uniform vec4 shirt : source_color = vec4(1.0);
uniform float level = 0.3; // the shirt's own usual brightness in the texture
uniform float red_shirt = 0.0; // 1 = this shirt is bright red: any such red is shirt, whatever the mask says
uniform float lid = 0.043; // how far an eyelid travels
uniform sampler2D folds : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stuff : filter_linear_mipmap_anisotropic, repeat_enable; // roughness, openness, what it is (tools/bake_cloth.py KIND), weave (0.5 shirt, 1 trousers)
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable; // slopes: red and green a shirt, blue and alpha trousers
instance uniform vec3 face = vec3(0.0); // eyes shut, grin, shock: 0..1
vec4 picture(vec2 at, vec2 cell) {
	return texture(faces, (clamp(at, 0.004, 0.996) + cell) * 0.5);
}
void vertex() {
	TANGENT = normalize(TANGENT - NORMAL * dot(NORMAL, TANGENT)); // some corners of the models lean
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec4 s = texture(stuff, UV);
	float fluff = min(s.b * 1.9, 1.0); // short fibres
	if (dyed > 0.5) {
		float l = dot(c, vec3(0.3, 0.59, 0.11)) / level;
		vec3 shirt_now = shirt.rgb * clamp(0.35 + 0.65 * l, 0.25, 1.6);
		float red = smoothstep(0.05, 0.14, c.r - 2.2 * max(c.g, c.b)) * red_shirt * (1.0 - COLOR.g);
		// from afar the texels of shirt, skin and trousers run into each other: never read the map coarser than that
		float coarse = log2(max(length(dFdx(UV)), length(dFdy(UV))) * 1024.0 + 0.0001);
		float shirt_here = smoothstep(0.64, 0.8, textureLod(stuff, UV, clamp(coarse, 0.0, 2.0)).b);
		c = mix(c, shirt_now, max(shirt_here, red));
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
	vec4 w = texture(weave, UV * 73.0) * 2.0 - 1.0;
	float twill = clamp(s.a * 2.0 - 1.0, 0.0, 1.0);
	vec2 slope = texture(folds, UV).xy * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * slope.x + BINORMAL * slope.y + NORMAL * sqrt(max(0.02, 1.0 - dot(slope, slope))));
	// the light indoors comes evenly from everywhere and shows no fold: a little more of it from above
	float relief = dot(n - NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	slope = (w.rg * (min(s.a * 2.0, 1.0) - twill) + w.ba * twill) * 0.16;
	n = normalize(n + TANGENT * slope.x + BINORMAL * slope.y);
	// short fibres catch the light where the cloth turns away
	float turn = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	turn *= turn * turn;
	float grey = dot(c, vec3(0.21, 0.72, 0.07));
	float dark = 1.0 / (1.0 + 60.0 * grey);
	c = mix(c, vec3(grey), dark * fluff * step(c.b, c.r)); // (the black shirt and trousers have a brown cast)
	c *= mix(1.0, s.g, 0.35) * (1.0 + 0.7 * relief * fluff);
	// black cloth is a hole in the picture without this: only its folds and edges get lighter, the rest stays black
	float fold = max(0.0, 1.0 + 12.0 * relief);
	c += fluff * (dark * (0.015 * s.g * s.g * fold / (1.0 + 0.11 * fold) + 0.04 * turn) + (c * 0.5 + 0.01) * turn);
	NORMAL = n;
	ALBEDO = c;
	AO = s.g;
	ROUGHNESS = s.r;
	SPECULAR = 0.32;
}"

static var _mats := {} # [the model's material, shirt colour or -1] -> ours
static var _poses := {} # HandPoses.FINGERS, packed

var sk: Skeleton3D
var mesh: MeshInstance3D
var gun: Node3D # what the hands hold (null = empty hands)
var hat := 0 # Progress.HATS
var gun_paint := 0 # Progress.PAINTS
var forged := false # the gun in the hands came out of the forge: it wears the forge's skin (1.31.0)
var gun_kind := -1 # 0 AK, 1 shotgun, 2 sniper rifle
var mount: Node3D # the gun hangs here
var _bone := PackedInt32Array()
var _rest: Array[Transform3D] = []
var _j: PackedVector3Array = [] # rest joint positions
var _d: Array[Transform3D] = [] # this frame's deltas
var _mount_rest := Transform3D.IDENTITY
var _sh := Vector3.ZERO # between the shoulders, at rest
var _level: Array[Basis] = [] # puts each sole flat on the floor (SOLES)
var _high: Array[float] = []
var _floats := 0.0 # metres the model hangs over the floor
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
var _hip_v := 0.0
var _hip_to := 0.0 # where they are turning to
var _backing := false # the hips face away from where the legs go
var _push := Vector3.ZERO # leaning into a start, against a stop
var _sunk := 0.0 # the hips come down for a foot that is far away
var _grade := Vector3.ZERO # how steep it goes up (stairs): metres up for each metre to the right and back
var _rise := 0.0 # smoothed speed up, for the legs in a jump
var floor_over := 0.0 # metres the floor one sees lies over the one people walk on (MapBuilder.floor_over): the drawn person comes up with it
var _over := 0.0
# the feet, left and right, in the body's own axes (they are carried along as the world goes by)
var _foot := [Vector3.ZERO, Vector3.ZERO] # on the floor: under the ankle
var _foot_yaw := [0.0, 0.0]
var _foot_pitch := [0.0, 0.0]
var _down := [true, true]
var _loose := [0.0, 0.0] # 1 = this leg is in the air and stays a little bent
var _from := [Vector3.ZERO, Vector3.ZERO] # where the step through the air began
var _from_v := [Vector3.INF, Vector3.INF] # ... and how fast, when it had to think again on the way (INF = it left the floor)
var _to := [Vector3.ZERO, Vector3.ZERO] # where it will end
var _foot_v := [Vector3.ZERO, Vector3.ZERO]
var _from_yaw := [0.0, 0.0]
var _from_pitch := [0.0, 0.0]
var _off := [0.6, 0.6] # ... and how far into the stride
var _swing := [0.0, 0.0] # 0..1 through it
var _rate := 1.0 # strides a second
var _duty := 0.6 # share of a stride the foot is on the floor
var _side := 0.0 # 1 = straight sideways
var _last_v := Vector3.ZERO
var _even := [Vector3.ZERO, Vector3.ZERO] # the velocity without its jerks, evened twice over
var _rough := 0.0 # how much it jerks, m/s from one moment to the next
var _pace := Vector3.ZERO # the velocity the steps go by
var _plan := Vector3.ZERO # ... and were planned for
var _going := false # walking; otherwise standing, with a small step now and then
var _pitch := 0.0
var _low := 0.0 # gun carried low while sprinting
var rest := false # ...and during the head start of a Last Stand
var _sprinting := false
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
var lie := false # (1.35.1) on the belly: a dive or prone (player.prone), the gun out in front; crawls when it moves
var _lie := 0.0
var climb := false # (1.35.2) climbing a ledge (player.climbing): leaning in, a knee up onto it, the gun down
var _climb := 0.0
var _crawl := 0.0 # crawl phase (a cycle a metre)
var _crawl_on := 0.0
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
	for s: Array in SOLES[who(mesh)]:
		_level.append(Basis(Basis(Vector3.UP, s[0]) * Vector3.RIGHT, s[1]))
		_floats += (_j[B.FR if _high.size() > 0 else B.FL].y - s[2]) * 0.5
		_high.append(s[2])
	_stand_still()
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


static func who(mi: MeshInstance3D) -> String:
	var from := (mi.mesh.resource_path + (mi.owner.scene_file_path if mi.owner else "")).to_lower()
	return "hunter_tee" if from.contains("tee") else ("laststand" if from.contains("laststand") else "hunter_tie")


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
		var body := who(mi)
		m.set_shader_parameter("level", 0.29 if body == "hunter_tee" else 0.1)
		m.set_shader_parameter("red_shirt", 1.0 if body == "hunter_tee" else 0.0)
		m.set_shader_parameter("faces", load("res://assets/hunters/face_%s.png" % body))
		if DisplayServer.get_name() != "headless": # (a server has no eyes)
			m.set_shader_parameter("folds", load("res://assets/hunters/cloth_%s_n.png" % body))
			m.set_shader_parameter("stuff", load("res://assets/hunters/cloth_%s.png" % body))
			m.set_shader_parameter("weave", load("res://assets/hunters/cloth_weave.png"))
		_mats[key] = m
	return _mats[key]


## What this player put on in the locker (Progress).
func dress_up(wear: int) -> void:
	gun_paint = Progress.paint_in(wear)
	Weapons.paint(gun, gun_paint, Weapons.skin if forged else -1)
	if Progress.hat_in(wear) != hat:
		hat = Progress.hat_in(wear)
		Hats.on_person(self, sk, mesh, hat)


func set_gun(kind: int, from_forge := false) -> void:
	if kind == gun_kind and from_forge == forged:
		return
	gun_kind = kind
	forged = from_forge
	if gun:
		gun.queue_free()
		gun = null
	if kind >= 0:
		gun = Weapons.make(kind, true)
		gun.position = HELD_AT[kind]
		Weapons.paint(gun, gun_paint, Weapons.skin if forged else -1)
		mount.add_child(gun)
		MapWeather.dry(gun)
	_raise = 0.0
	_pump = -1.0
	_reload = -1.0
	_shells = 0.0
	_loading = false
	if _loose_mag:
		_loose_mag.queue_free()
		_loose_mag = null


func muzzle() -> Vector3:
	var m := gun.get_node_or_null("Muzzle") as Node3D if gun else null
	return m.global_position if m else global_position + Vector3.UP * 1.4


# ------------------------------------------------------------------ things that happen

func fired() -> void:
	_since_fire = 0.0
	_kick_v += float(SHOT_KICK[maxi(gun_kind, 0)])
	if Arsenal.act(maxi(gun_kind, 0)) != "":
		_pump = 0.0


## `takes`: seconds for a magazine, or for one shell of the shotgun.
func reload(takes := PH.AK_RELOAD_TIME) -> void:
	_reload_time = takes
	_loading = gun_kind >= 0 and Arsenal.by_shell(gun_kind)
	_reload = -1.0 if _loading else 0.0
	_shell_t = 0.0


func stop_reload() -> void:
	_reload = -1.0
	_loading = false
	_carry_mag(false)


var _reload_time := PH.AK_RELOAD_TIME
var _loading := false # shells go into the shotgun one by one
var _shells := 0.0 # 0..1: the gun is turned over for that
var _shell_t := 0.0


## The hand on the magazine of gun `kind`, in the gun's own space.
static func mag_grip(kind: int) -> Transform3D:
	var t: Transform3D = HandPoses.GRIP[MAG_HOLD[kind]]
	return t if kind != 2 else Transform3D(Basis.IDENTITY, Vector3(0.0, 0.072, -0.195)) * t # (the rifle's short magazine sits up front)


## The hand on a gun's charging handle (Weapons.HANDLES), `back` 0..1 pulled: the grip on the rifle's bolt, for a left hand mirrored.
static func on_handle(kind: int, back: float) -> Transform3D:
	var h: Array = Weapons.HANDLES[kind]
	var g: Transform3D = HandPoses.GRIP["bolt_right"]
	var k := Weapons.bolt_at(0.0) * Weapons.BOLT_KNOB
	var at: Vector3 = (h[0] as Vector3) + Vector3(0, 0, float(h[1]) * back)
	if int(h[2]) == 1:
		return Transform3D(g.basis, at + g.origin - k)
	var flip := Basis.from_scale(Vector3(-1, 1, 1))
	return Transform3D(flip * g.basis * flip, at + flip * (g.origin - k))


## How the left hand loads the magnum, `s` seconds in, all in the gun's own space; `pouch` = where the next six rounds hang.
## Returns [the hand, its fingers, how much of it, are the loose rounds to be seen, where].
static func load_wheel(s: float, pouch: Transform3D) -> Array:
	var w := Weapons.wheel_at(Weapons.wheel_open(s))
	var on_wheel := w * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.014) * smoothstep(0.34, 0.40, s) * (1.0 - smoothstep(0.42, 0.50, s))) * (HandPoses.GRIP["wheel_left"] as Transform3D)
	var ring: Transform3D = HandPoses.GRIP["loader_left"]
	var seat := w * Transform3D(Basis.IDENTITY, Weapons.WHEEL_AXIS)
	var rounds := pouch.interpolate_with(seat * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.085)), smoothstep(0.60, 0.90, s)).interpolate_with(seat, smoothstep(0.90, 1.04, s))
	var hand := on_wheel
	if s > 0.46:
		hand = on_wheel.interpolate_with(pouch * ring, smoothstep(0.46, 0.62, s))
	if s > 0.60:
		hand = rounds * ring
	if s > 1.08: # off it, round the cylinder, and shut
		hand = (seat * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03) * smoothstep(1.08, 1.15, s)) * ring).interpolate_with(on_wheel, smoothstep(1.12, 1.25, s))
	var pose := fingers("wheel_left").duplicate()
	var by := smoothstep(0.48, 0.60, s) * (1.0 - smoothstep(1.08, 1.20, s))
	for i in 25:
		pose[i] = lerpf(pose[i], fingers("loader_left")[i], by)
	if s > 1.10: # the empty ring falls away
		var t := s - 1.10
		rounds = seat * Transform3D(Basis(Vector3(1, 0.3, 0).normalized(), t * 9.0), Vector3(-0.10 * t, -4.9 * t * t, 0.03 + 0.12 * t))
	return [hand, pose, smoothstep(0.0, 0.13, s) * (1.0 - smoothstep(1.42, 1.66, s)), s > 0.56 and s < 1.45, rounds]


## The left hand round the double barrel's two shells: the pump's shell grip turned half round the shells, so the hand feeds them
## from behind the open breech instead of reaching over it.
static func break_grip() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, BREAK_ROLL), Vector3.ZERO) * (HandPoses.GRIP["shell_left"] as Transform3D)


const BREAK_ROLL := PI * 1.25


## How the left hand loads the double barrel, `s` seconds in, all in the gun's own space; `pouch` = where the next two shells are.
## Returns [the hand, its fingers, how much of it, are the loose shells to be seen, where, are shells in the chambers].
static func load_break(s: float, pouch: Transform3D) -> Array:
	var bar := Weapons.break_at(Weapons.break_open(s))
	var fore := bar * (HandPoses.GRIP["double_left"] as Transform3D)
	var grip := break_grip()
	var nose_in := Basis(Vector3.RIGHT, -PI / 2.0) # the shell's +Y down the barrel
	var c0: Vector3 = Weapons.CHAMBERS[0]
	var seated := bar * Transform3D(nose_in, c0)
	var over := bar * Transform3D(nose_in, c0 + Vector3(0, 0.012, 0.075))
	var shells := pouch.interpolate_with(over, smoothstep(0.62, 0.86, s))
	shells = shells.interpolate_with(seated * Transform3D(Basis.IDENTITY, Vector3(0, -0.045, 0)), smoothstep(0.84, 0.94, s)) # (the shell's -Y is towards us)
	shells = shells.interpolate_with(seated, smoothstep(1.08, 1.19, s))
	var hand := fore
	if s > 0.34:
		hand = fore.interpolate_with(pouch * grip, smoothstep(0.34, 0.60, s))
	if s > 0.60:
		hand = shells * grip
	if s > 1.19: # off the brass, back under the barrels, and they swing up
		hand = (seated * Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0.0) * smoothstep(1.19, 1.25, s)) * grip).interpolate_with(fore, smoothstep(1.22, 1.40, s))
	var pose := fingers("double_left").duplicate()
	var by := smoothstep(0.40, 0.58, s) * (1.0 - smoothstep(1.20, 1.32, s))
	for i in 25:
		pose[i] = lerpf(pose[i], fingers("shell_left")[i], by)
	return [hand, pose, 1.0, s > 0.56 and s < 1.19, shells, s < 0.32 or s >= 1.19]


func throw() -> void:
	_throw = 0.0


var _bash := -1.0 # 0..1 through a blow with the gun
var _dt := 0.016


func bash() -> void:
	_bash = 0.0


func wave() -> void:
	if _wave < 0.0:
		_wave = 0.0


## A shot hit this person: `dir` = the way the bullet flew, in model axes.
func flinch(dir: Vector3) -> void:
	_fright = maxf(_fright, 0.55)
	_flinch = Vector3(dir.x, 0, dir.z).normalized()


# ------------------------------------------------------------------ the pose

## Is a person drawn from the outside (over the net, in a replay) in the air? Going up or down alone does not say so: people on
## stairs do that too, and their legs twitched between walking and jumping.
static func flying(w: World3D, at: Vector3, climb: float) -> bool:
	if absf(climb) < CLIMBING:
		return false
	return w.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * NEAR_FLOOR, PH.LAYER_WORLD)).is_empty()


## Once per physics frame. `vel` in the model's own axes; `pitch` = look up/down; `yaw` = world heading.
func step(delta: float, vel: Vector3, air: bool, pitch: float, yaw: float, crouch: bool) -> void:
	if _dead >= 0.0:
		return
	_t += delta
	_dt = delta
	var went := Vector3(vel.x, 0, vel.z) * delta
	var rate := angle_difference(_yaw_was, yaw) / maxf(delta, 0.001)
	_yaw_was = yaw
	if absf(rate) > 40.0 or went.length() > FAR: # put somewhere else: no turn and no run
		rate = 0.0
		went = Vector3.ZERO
		_even = [Vector3.ZERO, Vector3.ZERO]
		_stand_still()
	var flat := _evened(went / maxf(delta, 0.001), delta)
	_move = _move.lerp(flat, 1.0 - exp(-delta * 14.0))
	var speed := _move.length()
	var dirv := _move / speed if speed > 0.05 else Vector3.FORWARD
	_push = _push.lerp(((flat - _move) * 0.035).limit_length(0.17), 1.0 - exp(-delta * 11.0))
	_walk = move_toward(_walk, clampf((speed - 0.15) / 0.9, 0, 1), delta * 6.0)
	_run = lerpf(_run, smoothstep(4.0, 9.0, speed), 1.0 - exp(-delta * 8.0))
	_crouch = lerpf(_crouch, 1.0 if crouch else 0.0, 1.0 - exp(-delta * 13.0))
	_lie = move_toward(_lie, 1.0 if lie else 0.0, delta / (0.3 if lie else 0.42))
	_climb = move_toward(_climb, 1.0 if climb else 0.0, delta / (0.1 if climb else 0.25))
	_air = move_toward(_air, 1.0 if air else 0.0, delta * (7.0 if air else 12.0))
	_pitch = lerp_angle(_pitch, clampf(pitch, -1.4, 1.4), 1.0 - exp(-delta * 25.0))
	if air:
		_fall = minf(_fall, vel.y)
	elif _was_air:
		_dip_v -= clampf(-_fall * 0.32, 0.4, 2.6)
		_fall = 0.0
	_was_air = air
	var dip := _spring(_dip, _dip_v, 0.0, 190.0, 17.0, delta)
	_dip = clampf(dip.x, -0.28, 0.06)
	_dip_v = dip.y
	var kick := _spring(_kick, _kick_v, 0.0, 260.0, 24.0, delta)
	_kick = clampf(kick.x, -0.02, 0.13)
	_kick_v = kick.y
	_since_fire += delta
	_raise = minf(_raise + delta / RAISE_TIME, 1.0)
	_flinch = _flinch.lerp(Vector3.ZERO, 1.0 - exp(-delta * 9.0))
	_reload = _advance(_reload, delta / _reload_time)
	_shell_t += delta
	_shells = move_toward(_shells, 1.0 if _loading else 0.0, delta / 0.24)
	_pump = _advance(_pump, delta / (BOLT_TIME if gun_kind == 2 else PUMP_TIME))
	_throw = _advance(_throw, delta / THROW_TIME)
	_wave = _advance(_wave, delta / 2.2)
	_cheer = move_toward(_cheer, 1.0 if cheer else 0.0, delta * 4.0)
	_sprinting = speed > (GUN_UP if _sprinting else GUN_DOWN)
	var want_low := 1.0 if gun and (rest or climb or _sprinting and not air and _since_fire > 0.7) and _reload < 0.0 and _shells <= 0.0 and _throw < 0.0 else 0.0
	_low = lerpf(_low, want_low, 1.0 - exp(-delta * 9.0))
	_lag = lerpf(_lag, clampf(-rate * 0.06, -0.38, 0.38), 1.0 - exp(-delta * 9.0))
	_rise = lerpf(_rise, vel.y, 1.0 - exp(-delta * 20.0))
	var fast := flat.length()
	if fast > 1.0 or air: # (who stops on the stairs stays with one foot higher than the other)
		var uphill := flat / fast * clampf(vel.y / fast, -0.6, 0.6) if not air and absf(vel.y) < fast * 0.7 else Vector3.ZERO
		_grade = _grade.lerp(uphill, 1.0 - exp(-delta * 9.0))
	if _over != floor_over:
		_over = move_toward(_over, floor_over, delta * 0.3)
		position.y = _over
	if gun == null:
		_idle_look(delta, speed)
	_carry_feet(went, flat * delta, rate * delta)
	_stride(delta, flat)
	_pose(delta, dirv, speed)
	_apply()
	_make_face(delta)


## How fast they really go. Other players come over the net and are drawn in jerks, worst on a slow PC, where a steady run
## reads 5, 18, 14, 10 m/s: feet that believed that would start every step anew and never come down. What goes evenly
## (our own body, bots on this PC) is believed at once.
func _evened(now: Vector3, delta: float) -> Vector3:
	var jerk := (now - _last_v).length()
	_last_v = now
	if now == Vector3.ZERO or (jerk > 1.0 and _rough < 0.5):
		_even = [now, now]
	var k := 1.0 - exp(-delta * 35.0)
	_even[0] = (_even[0] as Vector3).lerp(now, k)
	_even[1] = (_even[1] as Vector3).lerp(_even[0], k)
	_rough = lerpf(_rough, jerk, 1.0 - exp(-delta * 4.0))
	return now if _rough < 0.5 else _even[1]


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


func _pose(delta: float, dirv: Vector3, speed: float) -> void:
	_turn_hips(delta, dirv, speed)
	var stand := (1.0 - _walk) * (1.0 - _air)
	var gait := _walk * (1.0 - _air)
	var left := cos((_phase - 0.04) * TAU) * gait # 1 = the left foot is in front, -1 = the right one
	var sink := cos((2.0 * _phase - _duty) * TAU) * gait # 1 = the weight is right over a foot (twice a stride)
	var over := cos((_phase - _duty * 0.5) * TAU) * gait # 1 = over the left foot, -1 = over the right one
	var running := smoothstep(0.56, 0.36, _duty)
	var breathe := sin(_t * 1.7)
	var drop := 0.012 + _crouch * CROUCH_DROP + _walk * (lerpf(0.045, 0.09, _run) + 0.03 * _side) * (1.0 - _crouch * 0.8) - _dip
	var creep := _crouch * _walk * (1.0 - _air) # crouched and moving: hips a little higher, back lower, or the knees would scrape the floor
	drop -= creep * maxf(-_grade.dot(_move.normalized()), 0.0) * 0.14 # (down the stairs the foot behind stands high: there must be room for it)
	drop += _over * _crouch - creep * CREEP_UP # (crouched only the feet come up onto a coloured floor, the head stays where shots are tested)
	drop += sink * lerpf(-0.008, 0.03, running) * (1.0 - _crouch * 0.5)
	drop += stand * (breathe * 0.003 + (0.01 if gun == null else 0.0))
	drop += _cheer * stand * (0.05 + sin(_t * 9.0) * 0.045) # bouncing at the knees
	var sway := stand * sin(_t * 0.55) * 0.012
	var hip_side := Basis(Vector3.UP, _hip_yaw) * Vector3.RIGHT
	var shift := hip_side * (-over * 0.016) # the weight goes over the foot it stands on
	var lean := clampf(-_move.z, -9.5, 9.5) / 9.5 * 0.2 * (1.0 - _crouch * 0.6) + _crouch * 0.5 + creep * CREEP_LEAN + _air * 0.1 - _push.z
	var side := clampf(_move.x, -7.0, 7.0) / 7.0 * 0.11 + _push.x
	lean += -_dip * 0.9
	var up := smoothstep(0.0, 1.0, _climb)
	lean += up * 0.55 # climbing: into the ledge
	var hips_at := _j[B.HIPS] + Vector3(sway, -drop - _floats - up * 0.08, _crouch * 0.1 - up * 0.06) + shift
	hips_at.y -= _reach_down(delta, hips_at)
	# The hips face where the legs go and roll a little with every step; the trunk leans as a whole, whichever way they face.
	var hips := Basis.from_euler(Vector3(-lean * 0.35 + _flinch.z * 0.12, 0, -side * 0.5 - sway * 0.8 - _flinch.x * 0.1)) \
		* Basis.from_euler(Vector3(0, _hip_yaw - left * lerpf(0.05, 0.1, _run), -over * 0.035))
	var flat := smoothstep(0.0, 1.0, _lie)
	var crawl := sin(_crawl * TAU) * _crawl_on
	if flat > 0.0: # on the belly (LagComp.ray_prone hits it there): hips low and back, the trunk up on the elbows
		_crawl_on = move_toward(_crawl_on, smoothstep(0.1, 0.5, speed) * float(_air < 0.5), _dt * 4.0)
		_crawl += speed * _dt * 0.9
		hips_at = hips_at.lerp(Vector3(crawl * 0.035, 0.14 + _dip * 0.3, 0.15), flat)
		hips = hips.slerp(Basis.from_euler(Vector3(-PI * 0.5 + 0.05, crawl * 0.08, crawl * 0.1)), flat)
	_d[B.HIPS] = Transform3D(hips, hips_at) * Transform3D(Basis.IDENTITY, -_j[B.HIPS])
	# --- trunk: the chest keeps to the aim and only goes a little with the hips
	var loose := 1.0 if gun == null else lerpf(0.4, 1.0, _low)
	var look := _pitch
	var chest_look := look * 0.4
	var twist := left * lerpf(0.05, 0.15, _run) * loose
	var jolt := sink * (1.0 - _crouch * 0.6) * lerpf(0.008, 0.04, _run)
	var tip := over * lerpf(0.012, 0.04, _run) * loose
	var chest := Basis.from_euler(Vector3(-lean + chest_look + breathe * 0.008 + _flinch.z * 0.34 - jolt, _hip_yaw * 0.16 * _walk + twist + _lag,
		-side * 0.8 + sway * 0.3 - _flinch.x * 0.3 + tip))
	if up > 0.0: # (1.35.2) climbing: the shoulders go out over the ledge, the head up to see over it
		chest = chest.slerp(Basis.from_euler(Vector3(-1.2, _lag * 0.5, 0.0)), up)
	if flat > 0.0:
		chest = chest.slerp(Basis.from_euler(Vector3(-PI * 0.5 + 0.38 + clampf(look, -0.3, 0.7) * 0.45 + breathe * 0.01, -crawl * 0.1 + _lag * 0.5, -crawl * 0.06)), flat)
		var fly := flat * _air * smoothstep(2.5, 5.0, speed) # (1.35.2) still in the air of a dive: stretched out flat, not up on the elbows
		if fly > 0.0:
			chest = chest.slerp(Basis.from_euler(Vector3(-PI * 0.5 + 0.1 + clampf(look, -0.3, 0.5) * 0.2, 0.0, 0.0)), fly)
	_face_to(B.SPINE, B.HIPS, _between(hips, chest, 0.5))
	_face_to(B.CHEST, B.SPINE, chest)
	var head := Basis.from_euler(Vector3(look - jolt * 0.3, _glance - _lag * 0.1, -side * 0.4 - tip * 0.1)) # level eyes, whatever the body does
	if flat > 0.0: # (the head stays up and looks where the gun goes)
		head = head.slerp(Basis.from_euler(Vector3(maxf(look, -0.45) + 0.05, _glance * 0.5, 0.0)), flat)
	_face_to(B.NECK, B.CHEST, _between(chest, head, 0.42))
	_face_to(B.HEAD, B.NECK, head)
	for i in 2: # shoulders ride up as the weight lands, most on the side that swings forward; breathing lifts both
		var fore := left * (-1.0 if i == 0 else 1.0)
		_shrug[i] = ((sink * 0.5 + 0.5) * gait + fore * 0.4) * lerpf(0.004, 0.02, _run) + breathe * 0.0025 + absf(_lag) * 0.02
	if gun:
		_shrug[1] += clampf(_kick, 0.0, 0.1) * 0.16 + (1.0 - _low) * 0.008 # into the stock
	_legs(delta)
	if gun:
		_gun_arms(breathe, left)
	else:
		_free_arms(breathe, -left)


## Point bone `b` the way `facing` says (body axes), hung on its parent `parent`.
func _face_to(b: int, parent: int, facing: Basis) -> void:
	_d[b] = Transform3D(facing, _d[parent] * _j[b]) * Transform3D(Basis.IDENTITY, -_j[b])


static func _between(a: Basis, b: Basis, t: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), t))


## The hips turn towards the way it goes, or the opposite way for backwards; the gun stays where it aims.
func _turn_hips(delta: float, dirv: Vector3, speed: float) -> void:
	var want: float = (_foot_yaw[0] + _foot_yaw[1]) * 0.3 # standing: half with the feet
	if speed > 0.6:
		var ang := atan2(-dirv.x, -dirv.z)
		if absf(ang) > (1.72 if _backing else 2.05): # (one sticks to what it does: no turning to and fro at the limit)
			_backing = true
			ang = wrapf(ang + PI, -PI, PI)
		else:
			_backing = false
		_hip_to = clampf(ang, -HIPS_RIGHT, HIPS_LEFT)
		want = lerpf(want, _hip_to, _walk)
	var hip := _spring(_hip_yaw, _hip_v, want, HIPS_SPEED * HIPS_SPEED, HIPS_SPEED * 1.9, delta)
	_hip_yaw = hip.x
	_hip_v = hip.y


## A spring for one frame: where it is and how fast it goes. A long frame is cut up: in one go it would swing wider every time,
## up to numbers that are none (zombies far away are drawn in steps of a tenth of a second).
static func _spring(at: float, v: float, to: float, stiff: float, damp: float, delta: float) -> Vector2:
	var n := clampi(ceili(delta / 0.034), 1, 12)
	var dt := minf(delta, 0.4) / n
	for i in n:
		v += ((to - at) * stiff - v * damp) * dt
		at += v * dt
	return Vector2(at, v)


## The world goes by under the body: what stands on the floor stays there, and a foot in the air does not jerk along with the body.
func _carry_feet(went: Vector3, evenly: Vector3, turned: float) -> void:
	var r := Basis(Vector3.UP, -turned)
	var jerk := went - evenly
	_grade = r * _grade
	for i in 2:
		_foot[i] = r * _foot[i] - (went if _down[i] else jerk)
		_from[i] = r * _from[i] - jerk
		_to[i] = r * _to[i] - jerk
		_foot_yaw[i] -= turned
		_from_yaw[i] -= turned


func _stand_still() -> void:
	_going = false
	_phase = 0.0
	_grade = Vector3.ZERO
	for i in 2:
		_foot[i] = _stand_at(i)
		_foot_yaw[i] = 0.0
		_foot_pitch[i] = 0.0
		_down[i] = true
		_swing[i] = 0.0


## Where a foot rests when nothing happens.
func _stand_at(i: int) -> Vector3:
	var a := _j[B.FL if i == 0 else B.FR]
	var sgn := -1.0 if i == 0 else 1.0
	return Vector3(a.x + sgn * 0.03 * _crouch, 0.0, a.z + (-0.17 if i == 0 else 0.16) * _crouch)


## ... and where it passes under the body when walking: on one of two lines, one for each foot.
func _pass_at(i: int) -> Vector3:
	var sgn := -1.0 if i == 0 else 1.0
	return Basis(Vector3.UP, _hip_to) * Vector3(sgn * (lerpf(0.09, 0.07, _run) + 0.03 * _side), 0, 0) + Vector3(0, 0, _j[B.HIPS].z + _crouch * 0.1)


## Moves the feet on. A foot on the floor stays where it is in the world; one in the air moves with the body to where it will
## be wanted. When the player changes their mind it starts anew from where it is and as fast as it is: nothing jumps.
func _stride(delta: float, now: Vector3) -> void:
	# A key pressed or let go counts at once; small wobbles (others come over the net) do not.
	_pace = now if (now - _pace).length() > 2.2 + _rough * 0.5 or now == Vector3.ZERO else _pace.lerp(now, 1.0 - exp(-delta * 9.0))
	var vel := _pace
	var speed := vel.length()
	var dirv := vel / maxf(speed, 0.01)
	var walking := speed > 0.35
	_side = smoothstep(0.7, 1.0, absf(dirv.x))
	var across := maxf(_side, 0.75 if _backing else 0.0) * lerpf(1.0, 0.65, _run)
	_rate = (STEP_RATE[0] + STEP_RATE[1] * speed) * (1.0 + SIDE_QUICK * across) * (1.0 + 0.5 * _crouch)
	var reach := lerpf(STEP_REACH[0], STEP_REACH[1], smoothstep(0.5, 6.0, speed)) * (1.0 - SIDE_SHORT * across) * (1.0 - 0.3 * _crouch)
	_duty = clampf(reach * _rate / maxf(speed, 0.01), 0.22, 0.66)
	if _air > 0.95: # in the air, and the jump has the legs: on landing the left foot is in front and the right one comes after
		_going = walking
		_plan = vel
		_phase = 0.0
		for i in 2:
			_foot[i] = _stand_at(i).lerp(_pass_at(i) + vel * (_duty / _rate) * (STEP_AHEAD if i == 0 else STEP_AHEAD - 1.0), _walk)
			_foot_yaw[i] = _hip_yaw * _walk
			_foot_pitch[i] = 0.0
			_lift(i, _duty)
			_down[i] = i == 0 or not walking
		return
	if walking and not _going:
		_going = true
		_set_off(dirv)
		_plan = vel
	elif _going and (vel - _plan).length() > 1.2 + _rough * 0.5:
		_think_again(dirv, reach, walking)
		_plan = vel
	if not walking: # the last steps come quickly
		_rate = STOP_RATE
	if _going:
		var was := _phase
		_phase += minf(_rate * delta, 0.2)
		_walk_feet(was, delta, vel, dirv, reach)
		_phase = fposmod(_phase, 1.0)
		if not walking and _down[0] and _down[1]:
			_going = false
			_phase = 0.0
	else:
		_stand_feet(delta)


## Off we go: the foot on that side first, or the one that was left behind, or is in the air already.
func _set_off(dirv: Vector3) -> void:
	var late := [0.0, 0.0]
	for i in 2:
		late[i] = ((_foot[i] as Vector3) - _stand_at(i)).dot(dirv) - (-0.3 if i == 0 else 0.3) * dirv.x + (10.0 if _down[i] else -10.0)
	var first := 0 if late[0] < late[1] else 1
	_phase = fposmod(0.5 + _duty * 0.5 - 0.5 * first, 1.0)
	_lift(first, 0.5 + _duty * 0.5)
	if not _down[1 - first]:
		_down[1 - first] = true
		_foot[1 - first].y = 0.0


## Another way all of a sudden: the foot on the floor is where it is, so the stride goes on from there; the one in the air turns.
func _think_again(dirv: Vector3, reach: float, walking: bool) -> void:
	var need := 0.13 * _rate if walking else 0.4 # of a stride a foot in the air must still have to get anywhere
	if _down[0] and _down[1]:
		if walking:
			_set_off(dirv)
		return
	if _down[0] or _down[1]:
		var i := 0 if _down[0] else 1
		var p := fposmod(_phase + 0.5 * i, 1.0)
		if walking:
			p = clampf(STEP_AHEAD - ((_foot[i] as Vector3) - _pass_at(i)).dot(dirv) / reach, 0.0, 1.0) * _duty
		_phase = minf(p, maxf(0.5 - need, 0.0)) + 0.5 * i
	else:
		var i := 0 if _phase > 0.5 else 1 # the one that comes down next
		_phase = minf(fposmod(_phase + 0.5 * i, 1.0), maxf(1.0 - need, 0.5 + _duty)) + 0.5 * i # (the other one has only just left the floor)
	_phase = fposmod(_phase, 1.0)
	for i in 2:
		if not _down[i]:
			var v: Vector3 = (_foot_v[i] as Vector3).limit_length(7.0)
			_lift(i, minf(fposmod(_phase + 0.5 * i, 1.0), 0.95))
			_from_v[i] = v


func _lift(i: int, p: float) -> void:
	_down[i] = false
	_swing[i] = 0.0
	_off[i] = p
	_from[i] = _foot[i]
	_from_v[i] = Vector3.INF
	_from_yaw[i] = _foot_yaw[i]
	_from_pitch[i] = _foot_pitch[i]


func _walk_feet(was: float, delta: float, vel: Vector3, dirv: Vector3, reach: float) -> void:
	var heading := atan2(-vel.x, -vel.z) if _going and vel.length() > 0.35 else _hip_yaw
	var running := smoothstep(0.56, 0.36, _duty)
	for i in 2:
		var sgn := -1.0 if i == 0 else 1.0
		var half := 0.5 * i
		var p := fposmod(_phase + half, 1.0)
		if floori(_phase + half) > floori(was + half) and not _down[i]: # down it comes
			_down[i] = true
			_foot[i] = (_to[i] as Vector3) - vel * (p / _rate)
			_foot[i].y = 0.0
		var by := angle_difference(_foot_yaw[i], heading) # which way it goes, seen from this foot
		var ahead := cos(by) if vel.length() > 0.35 else 0.0
		var fore := maxf(ahead, 0.0)
		var aft := maxf(-ahead, 0.0)
		var across := 1.0 - fore - aft if vel.length() > 0.35 else 0.0
		if _down[i]:
			var t := minf(p / _duty, 1.0)
			# heel first when it goes forward, toes first otherwise; then it rolls off over the toes
			var land := fore * lerpf(0.2, 0.08, _run) - aft * 0.3 - across * 0.12
			var roll := fore * lerpf(0.5, 0.75, _run) + aft * 0.22 + across * 0.38
			var pitch := lerpf(land, 0.0, smoothstep(0.0, 0.3, t)) - smoothstep(0.5, 1.0, t) * roll * (1.0 + 0.25 * _crouch)
			_foot_pitch[i] = move_toward(_foot_pitch[i], pitch, delta * 14.0)
			var behind := -((_foot[i] as Vector3) - _pass_at(i)).dot(dirv)
			if vel.length() > 0.35 and (p >= _duty or (behind > reach * (1.0 - STEP_AHEAD) + 0.08 and p < 0.8)):
				_lift(i, minf(p, 0.8))
		if not _down[i]:
			var u := clampf((p - float(_off[i])) / (1.0 - float(_off[i])), 0.0, 1.0)
			# where it will be wanted: a little ahead of the hips
			var settle := smoothstep(0.3, 2.2, vel.length())
			var ideal := _stand_at(i).lerp(_pass_at(i), settle) + vel * _duty * STEP_AHEAD / _rate
			_to[i] = (_to[i] as Vector3).lerp(ideal, 1.0 - exp(-delta * 19.0 * (1.0 - u * u))) if _swing[i] > 0.0 else ideal # (nearly down it stays with its choice)
			_swing[i] = maxf(u, 0.001)
			# it leaves the floor already moving along with the body and comes down almost still
			var time := (1.0 - float(_off[i])) / _rate
			var start: Vector3 = _from[i]
			var by_then := (_to[i] as Vector3) - start + vel * time
			var v0: Vector3 = _from_v[i]
			v0 = by_then * SWING_OUT - vel * time if v0 == Vector3.INF else v0 * time
			var v1 := by_then * SWING_IN - vel * time
			var at := start + v0 * (u * (1.0 - u) * (1.0 - u)) - v1 * (u * u * (1.0 - u)) + ((_to[i] as Vector3) - start) * (u * u * (3.0 - 2.0 * u))
			at += Basis(Vector3.UP, _hip_yaw) * Vector3(sgn * (0.035 + 0.025 * _side) * sin(u * PI), 0, 0) # round the other leg
			var up := sin(pow(u, 0.85) * PI)
			var kick := pow(sin(minf(u * 1.5, 1.0) * PI), 2.0) * (0.17 - 0.1 * _side) * running * fore # running: the heel comes up behind
			at.y = up * (lerpf(0.07, 0.1, running) + 0.02 * across) * (1.0 - 0.2 * _crouch) + kick * (1.0 - 0.6 * _crouch)
			at.y = at.y * (1.0 - clampf(start.y * 5.0, 0.0, 0.7)) + start.y * (1.0 - u) * (1.0 - u) * (1.0 + 2.0 * u)
			_foot_v[i] = (at - (_foot[i] as Vector3)) / delta
			_foot[i] = at
			# the toes turn part of the way from the hips towards where it goes
			var off := wrapf(heading - _hip_yaw + (PI if _backing else 0.0), -PI, PI)
			var yaw_to := _hip_yaw + clampf(off, -0.9, 0.9) * 0.4 * settle - sgn * 0.08
			_foot_yaw[i] = lerp_angle(_from_yaw[i], yaw_to, smoothstep(0.0, 0.9, u))
			var land := fore * lerpf(0.2, 0.08, _run) - aft * 0.3 - across * 0.12
			_foot_pitch[i] = lerpf(_from_pitch[i], land, smoothstep(0.1, 0.95, u)) - sin(u * PI) * 0.4 * running * fore


## Standing: planted on the spot. When the body turned away far enough, or stopped beside its feet, they take small steps.
func _stand_feet(delta: float) -> void:
	for i in 2:
		var home := _stand_at(i)
		var pitch := (-0.5 if i == 1 else 0.0) * _crouch
		if _down[i]:
			_foot_pitch[i] = lerpf(_foot_pitch[i], pitch, 1.0 - exp(-delta * 14.0))
			var away := ((_foot[i] as Vector3) - home).length()
			if _down[1 - i] and (absf(_foot_yaw[i]) > (0.5 if i == 0 else 0.62) or away > 0.11) \
					and away >= ((_foot[1 - i] as Vector3) - _stand_at(1 - i)).length() - 0.05:
				_lift(i, 0.0)
		else:
			_swing[i] = minf(_swing[i] + delta / 0.24, 1.0)
			var u: float = _swing[i]
			_foot[i] = (_from[i] as Vector3).lerp(home, smoothstep(0.0, 1.0, u))
			_foot[i].y = sin(u * PI) * 0.06
			_foot_yaw[i] = lerp_angle(_from_yaw[i], 0.0, smoothstep(0.0, 1.0, u))
			_foot_pitch[i] = lerpf(_from_pitch[i], pitch, u) - sin(u * PI) * 0.2
			if u >= 1.0:
				_down[i] = true


## Where the ankle is when the foot is tipped by `pitch`: it rolls over the toes or stands on the heel and stays on top of the floor (on stairs: the slope under that foot).
func _ankle(i: int) -> Vector3:
	var pitch: float = _foot_pitch[i]
	var a := _high[i]
	var pivot := Vector3(0, -a, -TOE if pitch < 0.0 else HEEL)
	var off := pivot - Basis(Vector3.RIGHT, pitch) * pivot
	var up := clampf(_grade.dot(_foot[i]), -0.22, lerpf(0.22, 0.13, _crouch)) # (on stairs one foot is higher than the other; crouched there is no room for much of it)
	return (_foot[i] as Vector3) + Vector3(0, a + up, 0) + Basis(Vector3.UP, _foot_yaw[i]) * off


## How much lower the hips must come so that the feet on the floor can stay there.
func _reach_down(delta: float, hips_at: Vector3) -> float:
	var need := 0.0
	for i in 2:
		if not _down[i] or _air > 0.3:
			continue
		var ul := B.ULL if i == 0 else B.ULR
		var hip := hips_at + Basis(Vector3.UP, _hip_yaw) * (_j[ul] - _j[B.HIPS])
		var to := _ankle(i) - hip
		var leg := (_j[ul].distance_to(_j[ul + 1]) + _j[ul + 1].distance_to(_j[ul + 2])) * 0.985
		var flat := Vector2(to.x, to.z).length()
		need = maxf(need, -to.y - sqrt(maxf(leg * leg - flat * flat, 0.04)))
	_sunk = lerpf(_sunk, minf(need, 0.16), 1.0 - exp(-delta * (45.0 if need > _sunk else 14.0)))
	return _sunk


func _legs(delta: float) -> void:
	for i in 2:
		var ul := B.ULL if i == 0 else B.ULR
		var sgn := -1.0 if i == 0 else 1.0
		var pos := _ankle(i)
		var fpitch: float = _foot_pitch[i]
		var fyaw: float = _foot_yaw[i]
		# In the air: one knee up, the other leg trails. Both draw up at the top and reach for the floor on the way down.
		var hip := _d[B.HIPS] * _j[ul]
		var top := 1.0 - clampf(absf(_rise) / 3.2, 0.0, 1.0)
		var reach := smoothstep(0.6, 4.0, -_rise)
		var wide := lerpf(0.55, 1.2, _run) # (from standing the legs stay together)
		var hang := Vector3(0, lerpf(-0.6, -0.72, reach), -0.2 * wide) if i == 0 else Vector3(0, lerpf(-0.74, -0.78, reach), lerpf(0.24, 0.08, reach) * wide)
		hang.y += 0.1 * top
		pos = pos.lerp(hip + Basis(Vector3.UP, _hip_yaw) * hang, _air)
		fpitch = lerpf(fpitch, lerpf(-0.6, -0.1, reach), _air)
		fyaw = lerp_angle(fyaw, _hip_yaw, _air)
		var pole := Basis(Vector3.UP, lerp_angle(_hip_yaw, fyaw, 0.6) - sgn * (0.08 + 0.3 * _crouch * (1.0 - _walk * 0.6))) * Vector3.FORWARD
		var flat := smoothstep(0.0, 1.0, _lie)
		if flat > 0.0: # on the belly: the legs out behind, toes on the floor; crawling, one knee comes up by turns
			var k := maxf(sin(_crawl * TAU + (0.0 if i == 0 else PI)), 0.0) * _crawl_on
			pos = pos.lerp(hip + Vector3(sgn * (0.1 + 0.3 * k), -0.05 + 0.03 * k, 0.92 - 0.4 * k), flat)
			fpitch = lerpf(fpitch, -1.95 + 0.6 * k, flat)
			fyaw = lerp_angle(fyaw, sgn * 0.5 * k, flat)
			pole = pole.lerp(Vector3(sgn * (0.15 + 1.2 * k), -1.0 + 0.85 * k, 0.0).normalized(), flat).normalized()
		var up := smoothstep(0.0, 1.0, _climb) * (1.0 - flat)
		if up > 0.0: # (1.35.2) climbing: the left knee comes up high onto the ledge, the right leg pushes off below
			var yb := Basis(Vector3.UP, _hip_yaw)
			var at := Vector3(sgn * 0.12, -0.3, -0.36) if i == 0 else Vector3(sgn * 0.1, -0.82, 0.16)
			pos = pos.lerp(hip + yb * at, up)
			fpitch = lerpf(fpitch, 0.15 if i == 0 else -0.55, up)
			fyaw = lerp_angle(fyaw, _hip_yaw, up)
			pole = pole.lerp(yb * Vector3.FORWARD, up).normalized()
		var fb := Basis.from_euler(Vector3(fpitch, fyaw, 0)) * _level[i]
		_loose[i] = move_toward(_loose[i], 0.0, delta * 15.0) if _down[i] else 1.0
		if _loose[i] > 0.0: # a knee in the air never locks straight, and only by and by after landing: it would snap
			var long := (_j[ul].distance_to(_j[ul + 1]) + _j[ul + 1].distance_to(_j[ul + 2])) * 0.985
			var far := pos - hip
			var d := far.length()
			if d > long * 0.93:
				pos = pos.lerp(hip + far / d * (long * (1.0 - 0.07 * exp(-(d / long - 0.93) / 0.07))), _loose[i])
		_limb(ul, pos, Vector3.FORWARD, pole)
		var end := _d[ul + 1] * _j[ul + 2]
		_d[ul + 2] = Transform3D(fb, end) * Transform3D(Basis.IDENTITY, -_j[ul + 2])


## `left`: 1 = the left foot is in front, -1 = the right one.
func _gun_arms(breathe: float, left: float) -> void:
	# The gun swings about the shoulders with the true aim, so it always points where the player looks.
	var at := _d[B.CHEST] * _sh
	var raise := 1.0 - ease(_raise, 0.4)
	var low := maxf(_low, raise)
	var rl := smoothstep(0.0, 0.12, _reload) * (1.0 - smoothstep(0.86, 1.0, _reload)) if _reload >= 0.0 else _shells
	var th := smoothstep(0.0, 0.2, _throw) * (1.0 - smoothstep(0.75, 1.0, _throw)) if _throw >= 0.0 else 0.0
	var pm := work_curve(_pump)
	var run := left
	# Sprinting it hangs across the body and swings with the shoulders. Aimed, it only rolls about its own
	# barrel when the body turns: the muzzle stays on the spot the hunter looks at.
	var swing := run * _low * lerpf(0.5, 1.0, _run)
	var thump := cos((2.0 * _phase - _duty) * TAU) * _walk * _low * _run
	var rot := Vector3(_pitch * (1.0 - low * 0.6) + _kick * 0.9 - low * 0.58 - th * 0.35 - rl * 0.12 + breathe * 0.006 + thump * 0.07,
		low * 0.72 + rl * 0.3 + th * 0.4 + run * 0.03 * (1.0 - _low) + swing * 0.2 + _lag * _low * 0.8,
		rl * 0.45 + low * 0.24 + pm * (0.12 if gun_kind == 2 else 0.05) + swing * 0.14 + _lag * 0.3)
	var off := Vector3(-low * 0.02 - _low * 0.03 + swing * 0.05, -low * 0.15 - raise * 0.06 - rl * 0.03 + absf(run) * 0.008 - thump * 0.025,
		_kick * 0.75 - low * 0.05 - _low * 0.03) # (clear of the upper arm)
	if _bash >= 0.0:
		_bash += _dt / 0.46
		var blow := sin(clampf(_bash, 0.0, 1.0) * PI)
		rot += Vector3(0.12, 1.15, 0.45) * blow
		off += Vector3(-0.10, 0.05, -0.26) * blow
		if _bash >= 1.0:
			_bash = -1.0
	var rb := Basis.from_euler(rot)
	var g := Transform3D(rb, at + rb * off) * Transform3D(Basis.IDENTITY, -_sh)
	mount.transform = g * _mount_rest
	var rs := _reload * PH.AK_RELOAD_TIME if _reload >= 0.0 else -1.0 # (every reload runs on the AK's clock)
	match gun_kind:
		1, 2:
			Weapons.work(gun, pm)
		3:
			Weapons.work(gun, ak_slide(-1.0, _since_fire))
		8:
			Weapons.wheel(gun, Weapons.wheel_open(rs), rs > 0.40 and rs < 1.04)
		14:
			Weapons.hinge(gun, Weapons.break_open(rs), rs < 0.32 or rs >= 1.19)
		15, 16:
			Weapons.work(gun, ak_slide(-1.0, _since_fire))
		_:
			Weapons.work(gun, ak_slide(rs, _since_fire) if Weapons.flies(gun_kind) else rack(rs))
	# Hands: each in its own grip on the gun, unless it is busy.
	var at_gun := mount.transform * gun.transform
	if rs >= 0.0:
		_reload_hands(at_gun, rs)
	else:
		gun_hands(at_gun, gun_kind, pm, _pump, 1.0 - smoothstep(0.05, 0.16, _since_fire))
		if _shells > 0.0:
			_load_shells(at_gun)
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
	var n: String = HOLD[kind]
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
	if own and gun_kind != 8: # (the magnum's stays: its cylinder)
		own.visible = not on
	if on and _loose_mag == null:
		_loose_mag = Weapons.make_shell() if _loading else Weapons.make_mag(maxi(gun_kind, 0))
		add_child(_loose_mag)
		MapWeather.dry(_loose_mag)
	if _loose_mag:
		_loose_mag.visible = on
		_loose_mag.transform = at


## The AK reload, timed like the first-person one: magazine out 0.22 s, in 1.10 s, charging handle 1.55 s.
func _reload_hands(g: Transform3D, s: float) -> void:
	var grip := mag_grip(gun_kind)
	var belt := _d[B.HIPS] * Transform3D(hand_basis(Vector3(0.1, -1.0, -0.1), Vector3(-1.0, 0, -0.2)), Vector3(-0.25, 0.99, -0.1))
	if gun_kind == 14:
		var b := load_break(s, g.affine_inverse() * belt * break_grip().affine_inverse())
		gun_hands(g, gun_kind, 0.0, -1.0, 0.0)
		_to_hand(0, g * (b[0] as Transform3D), b[1], smoothstep(0.0, 0.13, s) * (1.0 - smoothstep(1.42, 1.66, s)))
		_carry_mag(b[3], g * (b[4] as Transform3D))
		return
	if gun_kind == 8:
		var h := load_wheel(s, g.affine_inverse() * belt * grip.affine_inverse())
		gun_hands(g, gun_kind, 0.0, -1.0, 0.0)
		_to_hand(0, g * (h[0] as Transform3D), h[1], h[2])
		_carry_mag(h[3], g * (h[4] as Transform3D))
		return
	var down := g * Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), Vector3(-0.02, -0.22, 0.06)) * grip
	var t := g * grip
	t = t.interpolate_with(down, smoothstep(0.24, 0.42, s))
	t = t.interpolate_with(belt, smoothstep(0.38, 0.6, s))
	t = t.interpolate_with(down, smoothstep(0.64, 0.92, s))
	t = t.interpolate_with(g * grip, smoothstep(0.9, 1.1, s))
	reload_hands(g, s, t)
	var has_mag := s > 0.22 and s < 1.1 and not (s > 0.55 and s < 0.66)
	_carry_mag(has_mag, _hand_l * grip.affine_inverse())


## Third person: shells out of the pocket and into the gun, one after the other.
func _load_shells(g: Transform3D) -> void:
	var grip: Transform3D = HandPoses.GRIP["shell_left"]
	var u := fposmod(_shell_t, _reload_time) / _reload_time
	var belt := _d[B.HIPS] * Transform3D(hand_basis(Vector3(0.1, -1.0, -0.1), Vector3(-1.0, 0, -0.2)), Vector3(-0.25, 0.99, -0.1))
	var port := g * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.85), ViewGun.SHELL_PORT + Vector3(0, -0.028, 0.012)) * grip
	_to_hand(0, belt.interpolate_with(port, smoothstep(0.05, 0.5, u) * (1.0 - smoothstep(0.74, 1.0, u))), fingers("shell_left"), smoothstep(0.0, 0.8, _shells))
	_carry_mag(_loading and u > 0.08 and u < 0.66, _hand_l * grip.affine_inverse())


## How far back the AK's charging handle is pulled, `s` seconds into the reload.
static func rack(s: float) -> float:
	return smoothstep(1.44, 1.51, s) * (1.0 - smoothstep(1.52, 1.59, s))


## The AK's charging handle, 0..1: pulled in a reload (`s` seconds in, -1 = none), and thrown back by every shot.
static func ak_slide(s: float, since_shot: float) -> float:
	return maxf(rack(s), sin(clampf(since_shot / 0.08, 0.0, 1.0) * PI))


## Shared with the first-person arms: `t` = the left hand while it has the magazine. The right hand racks it.
func reload_hands(g: Transform3D, s: float, t: Transform3D) -> void:
	var kind := maxi(gun_kind, 0)
	gun_hands(g, kind, 0.0, -1.0, 0.0)
	_to_hand(0, t, fingers(MAG_HOLD[kind]), smoothstep(0.0, 0.17, s) * (1.0 - smoothstep(1.16, 1.4, s)))
	var pull := rack(s)
	if Weapons.HANDLES.has(kind):
		_to_hand(int(Weapons.HANDLES[kind][2]), g * on_handle(kind, pull), fingers("bolt_right"), smoothstep(1.18, 1.42, s) * (1.0 - smoothstep(1.58, 1.78, s)))


## Empty hands (the lobby): arms hang and swing; now and then one waves or rests on the hip.
## `swing`: 1 = the left arm swings forward, -1 = the right one.
func _free_arms(breathe: float, swing: float) -> void:
	_hold_ball(false)
	var sw := swing * lerpf(0.2, 0.34, _run)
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
		var g := Weapons.make(gun_kind, true)
		Weapons.paint(g, gun_paint, Weapons.skin if forged else -1)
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
