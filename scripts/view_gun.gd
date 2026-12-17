class_name ViewGun
extends Node3D
## The local player's gun and hands on the screen (1.26.0). A child of the camera, only on the owner's own
## windowed game; everybody else sees HunterBody. Looks only: shots leave from the camera and the server
## decides, so nothing here may change an aim, a speed or a time that counts.
##
## - It has its own lens (`FOV`): the world may be shown at 80 or 100 degrees, the gun never stretches with it.
##   Because of that a point of the gun is not where the world would draw it; effects go through out_of_lens().
## - It moves once per drawn frame, not per physics tick: springs for sway, steps, landings and recoil,
##   and keyed moves (reload, pump, bolt, draw, inspect) on top.
## - player.gd fills in what the player is doing (the plain variables below) and calls frame().

const AK := 0
const SHOTGUN := 1
const SNIPER := 2
const PISTOL := 3 # (the shooter modes, 1.30.0)
const SMG := 4
const CARBINE := 5 # (1.31.0)
const MARKSMAN := 6
const LMG := 7
const MAGNUM := 8
const AUTOSHOT := 9
const RAYGUN := 10
const BULLPUP := 11 # (1.31.0, later)
const BATTLE := 12
const PDW := 13
const DOUBLE := 14
const MPISTOL := 15
const CANNON := 16
const COIL := 17 # (1.33.0: the wonder weapons, on the ray gun's frame)
const TIDE := 19
const FOV := 54.0 # degrees, upright
## Guns held by the wrist of the stock (no pistol grip): how far out and up the right elbow goes (ViewArms.reach).
static var WING: Dictionary = GunBook.keyed("VIEW", "wing")
## Guns whose left hand holds the handguard from its own side (1.37.0, fit_grips.py clamp): where the left elbow goes
## instead, out to the side, so the forearm comes in from the left and not up across the screen.
static var ELBOW_L: Dictionary = _view_key("elbow_l")
const LAYER := 1 << 11 # drawn on its own layer: the torch in our hand does not shine on the hand that holds it
const CLIP := 0.45 # the gun is drawn this much nearer in depth, so it does not sink into a wall
## Where each gun is held, and where it sits with the eye behind its sights.
static var HIP: Array = GunBook.part("VIEW", "hip")
static var HIP_ROT: Array = GunBook.part("VIEW", "hip_rot")
static var AIM: Array = GunBook.part("VIEW", "aim")
static var AIM_ROT: Array = GunBook.part("VIEW", "aim_rot") # (the shotguns are only brought up to the shoulder; the double barrel's eye sits above its hammers, looking down the rib)
static var LOW: Array = GunBook.part("VIEW", "low") # sprinting
const LOW_ROT := Vector3(-11.0, 31.0, 13.0)
static var PORT: Array = GunBook.part("VIEW", "port") # cases come out here
## The kick of one shot: metres back and up, degrees up / to the side / about the barrel (the last two to either side).
static var KICK: Array = GunBook.part("VIEW", "kick")
static var KICK_HZ: Array = GunBook.part("VIEW", "kick_hz") # how quickly the arms take it up again
static var KICK_DAMP: Array = GunBook.part("VIEW", "kick_damp")
static var PUNCH: Array = GunBook.part("VIEW", "punch") # what a shot does to the camera
const FINGER_TIME := 2.2 # s after a shot the finger goes back to lie along the gun

const SWAP_DOWN := 0.14
const SWAP_UP := 0.34
const INSPECT_TIME := 3.1
const WATCH_TIME := 2.7
const DRINK_TIME := 2.5 # (1.33.1) a drink from the machine: as long as its sound
const DRINK_ROLL := 0.45
const TABLET_AT := Vector3(-0.045, -0.105, -0.30) # (1.34.0) the tablet's middle, in front of the eyes...
const TABLET_TILT := 28.0 # ...its top leant away (degrees)...
const TABLET_TURN := Vector3(0, 180, 0) # ...how the model is turned so its screen faces +Z
const TABLET_HAND := Vector3(-0.125, -0.03, -0.035) # ...and the left hand on its left edge, in the tablet's own space
const TABLET_HAND_Y := Vector3(0.25, 1.0, 0.15)
const TABLET_HAND_Z := Vector3(-1.0, 0.0, -0.35)
const BOTTLE_IN_HAND := Vector3(0.0, 0.087, -0.054) # where a held ball sits in the hand (HandPoses.GRIP "ball_left")
const EASE_STEP := 1.0 / 240.0

## Keyed moves: [seconds, metres, degrees]. Between the keys it runs along a smooth curve.
const MAG_OUT := 0.22 # (the same moments as the sounds, see player.reloading)
const MAG_IN := 1.10
const RELOAD := [
	[0.0, Vector3.ZERO, Vector3.ZERO], [0.17, Vector3(-0.040, 0.040, 0.012), Vector3(9, 8, -24)],
	[0.24, Vector3(-0.042, 0.030, 0.014), Vector3(5, 9, -27)], [0.36, Vector3(-0.040, 0.044, 0.012), Vector3(11, 8, -25)],
	[0.70, Vector3(-0.038, 0.040, 0.010), Vector3(10, 7, -24)], [0.98, Vector3(-0.038, 0.034, 0.010), Vector3(7, 7, -25)],
	[MAG_IN, Vector3(-0.040, 0.058, 0.006), Vector3(14, 6, -22)], [1.20, Vector3(-0.034, 0.040, 0.008), Vector3(8, 5, -19)]]
const RELOAD_END := [[1.46, Vector3(-0.008, 0.006, 0.004), Vector3(2, 0, -4)], [1.62, Vector3(0.002, -0.005, 0.0), Vector3(-1, 0, 1.5)], [1.8, Vector3.ZERO, Vector3.ZERO]]
const RELOAD_RACK := [[1.38, Vector3(-0.024, 0.016, 0.006), Vector3(5, -7, 15)], [1.44, Vector3(-0.024, 0.016, 0.004), Vector3(5, -7, 16)],
	[1.52, Vector3(-0.024, 0.012, 0.034), Vector3(8, -8, 18)], [1.57, Vector3(-0.022, 0.014, -0.010), Vector3(1, -6, 14)],
	[1.64, Vector3(-0.018, 0.012, 0.002), Vector3(4, -5, 11)], [1.8, Vector3.ZERO, Vector3.ZERO]]
const PUMP := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.10, Vector3(0, 0.004, 0.004), Vector3(2, 1, -2)], [0.255, Vector3(-0.004, 0.006, 0.020), Vector3(6, 3, -7)],
	[0.40, Vector3(-0.002, -0.004, -0.012), Vector3(-2.5, 1, -2)], [0.52, Vector3(0, 0.001, 0.002), Vector3(0.6, 0, 0.5)], [0.66, Vector3.ZERO, Vector3.ZERO]]
const BOLT := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.20, Vector3(-0.012, -0.004, 0.004), Vector3(1, 3, -8)], [0.36, Vector3(-0.018, -0.008, 0.006), Vector3(0, 4, -15)],
	[0.54, Vector3(-0.018, -0.006, 0.034), Vector3(4, 4, -17)], [0.74, Vector3(-0.014, -0.008, -0.006), Vector3(-2, 3, -11)],
	[0.88, Vector3(-0.008, -0.003, 0.002), Vector3(1, 1, -4)], [1.05, Vector3.ZERO, Vector3.ZERO]]
const THROW := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.12, Vector3(0.018, -0.050, 0.02), Vector3(-9, 10, 9)], [0.26, Vector3(0.022, -0.056, 0.03), Vector3(-7, 13, 11)],
	[0.36, Vector3(0.012, -0.070, 0.0), Vector3(-15, 5, 5)], [0.62, Vector3.ZERO, Vector3.ZERO]]
const BASH := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.09, Vector3(0.05, -0.02, 0.07), Vector3(6, -24, -20)], [0.20, Vector3(-0.15, 0.03, -0.20), Vector3(4, 52, 26)],
	[0.30, Vector3(-0.16, 0.00, -0.17), Vector3(0, 58, 30)], [0.62, Vector3.ZERO, Vector3.ZERO]] # a blow with the gun
const INSPECT := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.34, Vector3(-0.060, 0.048, -0.02), Vector3(13, 33, -15)], [0.62, Vector3(-0.066, 0.052, -0.02), Vector3(16, 40, -20)],
	[1.12, Vector3(-0.064, 0.050, -0.02), Vector3(13, 42, -16)], [1.52, Vector3(-0.050, 0.046, -0.03), Vector3(16, -8, 26)], [1.80, Vector3(-0.046, 0.044, -0.03), Vector3(14, -22, 40)],
	[2.36, Vector3(-0.048, 0.042, -0.03), Vector3(16, -25, 44)], [2.78, Vector3(-0.006, -0.008, 0.002), Vector3(-2, 0, -2)], [INSPECT_TIME, Vector3.ZERO, Vector3.ZERO]]
const WATCH := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.38, Vector3(0.026, -0.045, 0.02), Vector3(-8, 6, 10)], [1.0, Vector3(0.028, -0.048, 0.02), Vector3(-9, 6, 11)],
	[1.9, Vector3(0.027, -0.046, 0.02), Vector3(-8, 6, 10)], [2.4, Vector3(0.002, 0.004, 0), Vector3(1, 0, -1)], [WATCH_TIME, Vector3.ZERO, Vector3.ZERO]]
## The shotgun is loaded a shell at a time: rolled over so the port faces the hand, a nudge for every shell.
const SHELLS := [Vector3(-0.060, 0.095, -0.015), Vector3(12.0, 18.0, -80.0)]
const SHELL_PORT := Vector3(0.0, -0.030, -0.035)
## The magazine turns out of the gun about its front lip, then drops away along `MAG_FALL`.
static var MAG_LIP: Array = GunBook.part("VIEW", "mag_lip")
static var MAG_TILT: Array = GunBook.part("VIEW", "mag_tilt") # radians
static var MAG_FALL: Array = GunBook.part("VIEW", "mag_fall")
## A little more than the AK's moves: the pistol comes up in front of the eye, the rifle stays low.
static var RELOAD_MORE: Array = GunBook.part("VIEW", "reload_more")
## The double barrel: canted and lifted so the barrels can fall, the empties fly, two shells go in, a flick of the wrists shuts it.
const RELOAD_BREAK := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.14, Vector3(-0.020, 0.024, 0.030), Vector3(6, 10, -18)],
	[0.27, Vector3(-0.030, 0.046, 0.046), Vector3(15, 14, -26)], [0.33, Vector3(-0.031, 0.052, 0.044), Vector3(19, 14, -27)],
	[0.44, Vector3(-0.034, 0.048, 0.050), Vector3(13, 15, -29)], [0.70, Vector3(-0.038, 0.046, 0.052), Vector3(11, 17, -31)],
	[0.92, Vector3(-0.037, 0.044, 0.050), Vector3(10, 16, -30)], [1.18, Vector3(-0.036, 0.044, 0.050), Vector3(10, 16, -30)],
	[1.38, Vector3(-0.030, 0.040, 0.040), Vector3(13, 12, -24)], [1.48, Vector3(-0.016, 0.022, 0.016), Vector3(-3, 6, -10)],
	[1.62, Vector3(-0.003, 0.002, 0.0), Vector3(0.5, 0, 0.5)], [1.8, Vector3.ZERO, Vector3.ZERO]]
## The magnum: the cylinder swings out, the barrel goes up and the brass falls, the barrel goes down and six new ones go in.
const RELOAD_WHEEL := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.14, Vector3(-0.026, 0.040, 0.030), Vector3(7, 12, -14)],
	[0.31, Vector3(-0.034, 0.070, 0.020), Vector3(40, 14, -8)], [0.40, Vector3(-0.034, 0.078, 0.016), Vector3(48, 14, -6)], [0.50, Vector3(-0.036, 0.072, 0.022), Vector3(38, 16, -10)],
	[0.70, Vector3(-0.044, 0.052, 0.040), Vector3(-10, 24, -26)], [0.96, Vector3(-0.044, 0.050, 0.040), Vector3(-16, 27, -28)],
	[1.05, Vector3(-0.043, 0.040, 0.034), Vector3(-19, 26, -27)], [1.16, Vector3(-0.040, 0.046, 0.036), Vector3(-12, 23, -24)],
	[1.33, Vector3(-0.036, 0.040, 0.030), Vector3(1, 13, -22)], [1.40, Vector3(-0.022, 0.034, 0.018), Vector3(5, 2, 7)],
	[1.58, Vector3(-0.003, 0.002, 0.0), Vector3(0.5, 0, 0.5)], [1.8, Vector3.ZERO, Vector3.ZERO]]

static var _lenses := {} # material -> the same seen through the gun's lens
static var _seen: Array = [] # all of those, to change their lens together
static var _lens_now := FOV


class Spring: ## A damped spring in three directions, exact enough at any frame rate.
	var x := Vector3.ZERO
	var v := Vector3.ZERO
	var k := 0.0
	var c := 0.0

	func _init(hz: float, damping: float) -> void:
		tune(hz, damping)

	func tune(hz: float, damping: float) -> void:
		var w := hz * TAU
		k = w * w
		c = 2.0 * damping * w

	func step(dt: float, to := Vector3.ZERO) -> Vector3:
		var left := minf(dt, 0.1)
		while left > 0.0:
			var h := minf(left, EASE_STEP)
			v += ((to - x) * k - v * c) * h
			x += v * h
			left -= h
		return x

	func rest() -> void:
		x = Vector3.ZERO
		v = Vector3.ZERO


# --- what the player is doing (set by player.gd before frame())
var cam: Camera3D
var kind := AK # the gun that should be out
var shown := false
var speed := 0.0 # over the floor, m/s
var strafe := 0.0 # -1 left .. 1 right
var advance := 0.0 # -1 backwards .. 1 forwards
var fall := 0.0 # m/s upwards
var on_floor := true
var sprint := false
var crouch := false
var aim := 0.0 # 0 hip .. 1 sights
var look := Vector2.ZERO # pitch and yaw, radians
var wall := 0.0 # 0 free .. 1 something right in front
var alert := false # the hunt is on: a finger may go to the trigger
var away := false # round over: lower it
var rest := false # the head start of a Last Stand: held low, nobody shoots
var clock := 0.0 # seconds left, for the watch
var paint := 0
var better := false # it came out of the forge
var forged := 0: # bits: the guns that came out of the forge wear its skin (player.gd sets it, 1.31.0)
	set(v):
		if v != forged:
			forged = v
			dress(paint)
var empty := false # nothing left in it: a pistol's slide stays back
var lamp := false # the torch is on: some of its light comes back from the room
var day := true # a soft light from the upper left gives the hands their shape: rooms are lit evenly from all round

var arms: ViewArms = null
var _bottle: Node3D = null # (1.33.1) the drink in the left hand
var _tablet: Node3D = null # (1.34.0) the score streaks' tablet in the left hand
var _tablet_len := 0.0
var guns: Array[Node3D] = []
var cases: Array = [] # [seconds until it comes out, kind]: player.gd draws them
var _out := -1 # the gun that is really in the hands now
var _swap := -1.0 # seconds into changing guns
var _swap_from := -1
var _mags: Array[Node3D] = [] # the magazine in the hand, one for each gun (the shotgun: a shell)
var _pace := 1.0 # how much quicker than the AK's this reload runs
var _shells := 0.0 # 0..1 the shotgun is turned over to be loaded
var _shell_t := 0.0
var _shell_time := 0.5 # s for one shell
var _pump_in := -1.0
var _closed := 0.0 # a full magazine is in, the count just has not come back yet
var _act := ""
var _act_t := 0.0
var _rack := false # this reload ends with the charging handle
var _brass := false # the magnum's six cases still have to fall
var _work := -1.0 # 0..1 through a pump or bolt stroke
var _throw := -1.0
var _bash := -1.0 # s into a blow with the gun
var _since := 10.0 # s since the last shot
var _heat := 0.0 # shots fired lately
var _ready := 0.0 # 1 = finger on the trigger
var _away := 0.0
var _inspects := 0
var _t := randf() * 50.0
var _phase := 0.0
var _move := 0.0
var _run := 0.0
var _low := 0.0
var _wall := 0.0
var _crouched := 0.0
var _look_was := Vector2.INF
var _falling := 0.0
var _was_air := false
var _sway := Spring.new(3.6, 0.52) # the gun comes after a turn of the view
var _lean := Spring.new(2.6, 0.62) # and leans into a step to the side
var _land := Spring.new(3.0, 0.48)
var _kick_p := Spring.new(6.4, 0.6)
var _kick_r := Spring.new(6.4, 0.6)
var _flash: Array[MeshInstance3D] = []
var _flash_left := 0.0
var _smoke_wait := 0.0
var _look_name := ""
var _glim: OmniLight3D
var punch := Vector3.ZERO # degrees: what the shots do to the camera for a moment (player.gd adds it)
var _punch := Spring.new(5.2, 0.55)


func _init() -> void:
	name = "ViewGun"
	guns.resize(Arsenal.COUNT)
	_mags.resize(Arsenal.COUNT)
	_make_flash()
	_own_layer(self)
	_glim = OmniLight3D.new()
	_glim.light_cull_mask = LAYER
	_glim.light_color = Color(1.0, 0.94, 0.82)
	_glim.light_energy = 0.0
	_glim.omni_range = 1.6
	_glim.light_specular = 0.6
	_glim.position = Vector3(-0.42, 0.40, -0.35)
	add_child(_glim)


## Every gun is made when it is first needed: most modes only ever show a few of them.
func have(i: int) -> void:
	if guns[i] != null:
		return
	guns[i] = Weapons.make(i, false)
	_mags[i] = Weapons.make_shell() if Arsenal.by_shell(i) else Weapons.make_mag(i)
	for n: Node3D in [guns[i], _mags[i]]:
		n.visible = false
		add_child(n)
		_own_layer(n)
		_dress(n)


## ...and goes again when it cannot turn up any more (the host chose another mode).
func _let_go() -> void:
	for i in guns.size():
		if guns[i] == null or Weapons.about(i):
			continue
		for n: Node3D in [guns[i], _mags[i]]:
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for k in mi.get_surface_override_material_count():
					var m := mi.get_surface_override_material(k)
					_seen.erase(m)
					for from: Material in _lenses.keys():
						if _lenses[from] == m:
							_lenses.erase(from)
			n.queue_free()
		guns[i] = null
		_mags[i] = null


## Something new on one of the guns in the hands: on the hands' layer and through their lens.
static func join(n: Node) -> void:
	_own_layer(n)
	through_lens(n)


## Off the layers of the map: no snow, no wet shine, no bullet marks, and other cameras do not see it.
static func _own_layer(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = LAYER
	for c in n.get_children():
		_own_layer(c)


## Who is holding it: "tee", "tie" or "laststand".
func wear(look_name: String) -> void:
	if look_name == _look_name:
		return
	_look_name = look_name
	if arms:
		arms.queue_free()
	arms = ViewArms.make_arms(look_name)
	add_child(arms)
	_own_layer(arms)


func dress(which: int) -> void:
	paint = which
	for g: Node3D in guns + _mags:
		if g != null:
			_dress(g)


func _dress(g: Node3D) -> void:
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = null if mi.mesh != null and mi.mesh.surface_get_material(0) != null else mi.material_override
	var i := guns.find(g) if guns.has(g) else _mags.find(g)
	Weapons.paint(g, paint, Weapons.skin if i >= 0 and forged & (1 << i) != 0 else -1)
	through_lens(g)


# ------------------------------------------------------------------ the lens

## The same material, drawn with the gun's own field of view and never inside a wall. Shared: one per source.
static func lens(m: Material) -> Material:
	if m == null or _seen.has(m):
		return m
	if _lenses.has(m):
		return _lenses[m]
	var d: Material = m.duplicate()
	if d is BaseMaterial3D:
		d.use_fov_override = true
		d.fov_override = _lens_now
		d.use_z_clip_scale = true
		d.z_clip_scale = CLIP
	elif d is ShaderMaterial:
		d.set_shader_parameter("fov_override", _lens_now)
		d.set_shader_parameter("z_clip_scale", CLIP)
	_lenses[m] = d
	_seen.append(d)
	return d


## Everything under `n` is seen through the gun's lens from now on.
static func through_lens(n: Node) -> void:
	for mi: MeshInstance3D in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 2.0
		if mi.material_override != null:
			mi.material_override = lens(mi.material_override)
			continue
		for i in mi.mesh.get_surface_count():
			var own := mi.get_surface_override_material(i)
			mi.set_surface_override_material(i, lens(own if own != null else mi.mesh.surface_get_material(i)))


static func _set_lens(f: float) -> void:
	if absf(f - _lens_now) < 0.01:
		return
	_lens_now = f
	for m: Material in _seen:
		if m is BaseMaterial3D:
			m.fov_override = f
		else:
			(m as ShaderMaterial).set_shader_parameter("fov_override", f)


## The place in the world that lies, on the screen, exactly where this point of the gun (camera space) is drawn.
func out_of_lens(p: Vector3) -> Vector3:
	var k := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(_lens_now) * 0.5)
	return cam.global_transform * Vector3(p.x * k, p.y * k, p.z)


## How much bigger than life a thing must be at that place to look as big as the gun beside it.
func lens_scale() -> float:
	return tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(_lens_now) * 0.5)


func muzzle() -> Vector3:
	var i := _out if _out >= 0 else kind
	have(i)
	return out_of_lens(transform * guns[i].transform * (guns[i].get_node("Muzzle") as Node3D).position)


func port() -> Vector3:
	var i := _out if _out >= 0 else kind
	have(i)
	return out_of_lens(transform * guns[i].transform * (PORT[i] as Vector3))


# ------------------------------------------------------------------ things that happen

func fired() -> void:
	var i := kind
	if _swap >= 0.0: # shooting straight after a change: the new gun is simply there
		_finish_swap()
	if _act != "":
		_stop_act()
	var a := 1.0 - aim * 0.55
	var k: Array = KICK[i]
	var wild := randf_range(-1.0, 1.0)
	_kick_p.tune(KICK_HZ[i], KICK_DAMP[i])
	_kick_r.tune(KICK_HZ[i], KICK_DAMP[i])
	var w := TAU * float(KICK_HZ[i]) * 1.65 # (an impulse of this size swings out by about one)
	_kick_p.v += Vector3(wild * 0.003 * a, float(k[1]) * a, float(k[0]) * lerpf(1.0, 0.85, aim)) * w
	_kick_r.v += Vector3(float(k[2]) * a * lerpf(1.0, 0.30, aim), wild * float(k[3]) * a, randf_range(-1.0, 1.0) * float(k[4]) * a) * w
	var hit: Array = PUNCH[i]
	_punch.v += Vector3(hit[0], randf_range(-1.0, 1.0) * float(hit[1]), randf_range(-1.0, 1.0) * float(hit[2])) * (1.0 - aim * 0.35) * 40.0
	_since = 0.0
	_closed = 0.0
	_heat += [1.0, 4.0, 5.0, 1.2, 0.8, 0.9, 2.6, 1.0, 4.0, 2.6, 0.0, 0.9, 2.4, 0.8, 4.5, 1.0, 3.6, 0.0, 0.0, 0.0][i]
	if Arsenal.act(i) != "":
		_work = 0.0
	if i != MAGNUM and not Arsenal.is_ray(i) and i != DOUBLE: # (they keep their brass until they are loaded, the ray guns have none)
		cases.append([[0.015, 0.22, 0.46, 0.012, 0.010, 0.012, 0.020, 0.012, 0.0, 0.020, 0.0, 0.012, 0.020, 0.010, 0.0, 0.012, 0.012][i], i])
	_light_flash(i)


## `takes`: seconds for a magazine, or for one shell of the shotgun.
func reload(on: bool, from_empty := false, takes := PH.AK_RELOAD_TIME) -> void:
	if on:
		_finish_swap()
		_act = "shells" if Arsenal.by_shell(kind) else "reload"
		_act_t = 0.0
		_rack = from_empty or kind == LMG
		_brass = kind == MAGNUM or kind == DOUBLE
		_pace = PH.AK_RELOAD_TIME / takes
		_shell_time = takes
		_shell_t = 0.0
	elif _act == "shells":
		_stop_act()
		if _rack:
			_pump_in = 0.12
	elif _act == "reload" and _act_t < 1.5:
		_stop_act()


func change(to: int) -> void:
	if to == kind and _out == to:
		return
	_stop_act()
	_shells = 0.0
	_pump_in = -1.0
	_closed = 0.0
	_work = -1.0
	_swap_from = _out
	kind = to
	_swap = 0.0 if _swap_from >= 0 and _swap_from != to else SWAP_DOWN


func throw() -> void:
	if _act == "inspect" or _act == "watch":
		_stop_act()
	_throw = 0.0


## (1.33.1) The bottle from a drinks machine: the gun goes down, the left hand brings it up and it goes down in one.
func drink(ink: Color) -> void:
	_stop_act()
	_shells = 0.0
	_act = "drink"
	_act_t = 0.0
	if arms == null:
		return
	if _bottle == null:
		_bottle = _make_bottle()
		arms.add_child(_bottle)
		through_lens(_bottle)
		_own_layer(_bottle)
	var glass := (_bottle.get_child(0) as MeshInstance3D).material_override as Material
	if glass is BaseMaterial3D:
		(glass as BaseMaterial3D).albedo_color = ink.darkened(0.35)
		(glass as BaseMaterial3D).emission = ink * 0.35
	elif glass is ShaderMaterial:
		(glass as ShaderMaterial).set_shader_parameter("albedo", ink.darkened(0.35))


## (1.34.0) The tablet a score streak is called in on: the gun goes down, the left hand holds it up for `seconds` (0 = put it
## away now; called every frame while marking for the mortars, so it stays up).
func tablet(seconds: float) -> void:
	if _act == "tablet":
		_tablet_len = _act_t + (seconds if seconds > 0.0 else 0.0) + (0.0 if seconds > 0.0 else 0.35)
		_tablet_len = maxf(_tablet_len, _act_t + 0.01)
		return
	if seconds <= 0.0:
		return
	_stop_act()
	_shells = 0.0
	_act = "tablet"
	_act_t = 0.0
	_tablet_len = maxf(seconds, 0.7)
	if arms == null:
		return
	if _tablet == null:
		_tablet = _make_tablet()
		arms.add_child(_tablet)
		through_lens(_tablet)
		_own_layer(_tablet)


## The tablet: the Tripo model if it is there, a dark slab with a green map on it if not. Its screen faces +Z, its middle at 0.
static func _make_tablet() -> Node3D:
	if ResourceLoader.exists("res://assets/streaks/tablet.glb"):
		var look: GDScript = load("res://scripts/streak_look.gd") # (loaded here: tools compile view_gun.gd without the fight)
		var t: Node3D = look.model("tablet", 0.27, 0.0, true)
		look.light_screen(t)
		var spin := Node3D.new()
		spin.add_child(t)
		t.rotation_degrees = TABLET_TURN
		return spin
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.27, 0.18, 0.022)
	body.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.08, 0.08)
	m.roughness = 0.8
	body.material_override = m
	n.add_child(body)
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.14)
	screen.mesh = q
	screen.position.z = 0.0115
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.1, 0.35, 0.15)
	sm.emission_enabled = true
	sm.emission = Color(0.2, 0.9, 0.35)
	sm.emission_energy_multiplier = 0.6
	screen.material_override = sm
	n.add_child(screen)
	return n


## A glass soda bottle (its axis +Y, its middle at the origin): the glass in the drink's colour, a paper label, a crown cap.
static func _make_bottle() -> Node3D:
	var b := Node3D.new()
	b.name = "Bottle"
	b.visible = false
	var glass := StandardMaterial3D.new()
	glass.roughness = 0.06
	glass.metallic_specular = 0.9
	glass.emission_enabled = true
	glass.rim_enabled = true
	glass.rim = 0.6
	var parts := [
		[CylinderMesh.new(), 0.03, 0.03, 0.11, Vector3(0, -0.01, 0), glass],
		[CylinderMesh.new(), 0.011, 0.03, 0.045, Vector3(0, 0.0675, 0), glass],
		[CylinderMesh.new(), 0.0105, 0.0105, 0.03, Vector3(0, 0.105, 0), glass],
	]
	var label := StandardMaterial3D.new()
	label.albedo_color = Color(0.93, 0.9, 0.8)
	label.roughness = 0.7
	var cap := StandardMaterial3D.new()
	cap.albedo_color = Color(0.75, 0.72, 0.66)
	cap.metallic = 0.9
	cap.roughness = 0.3
	parts.append([CylinderMesh.new(), 0.0308, 0.0308, 0.045, Vector3(0, -0.012, 0), label])
	parts.append([CylinderMesh.new(), 0.0125, 0.0125, 0.009, Vector3(0, 0.124, 0), cap])
	for pt: Array in parts:
		var m := pt[0] as CylinderMesh
		m.top_radius = float(pt[1])
		m.bottom_radius = float(pt[2])
		m.height = float(pt[3])
		m.radial_segments = 20
		m.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = pt[4]
		mi.material_override = pt[5]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	return b


## A blow with the gun (the shooter modes).
func bash() -> void:
	_stop_act()
	_shells = 0.0
	_bash = 0.0


## Nothing to do: turn the gun over and have a look at it, or look what time it is.
func inspect() -> void:
	if not busy():
		_act = "watch" if _look_name.begins_with("tee") and _inspects % 2 == 1 else "inspect"
		_act_t = 0.0
		_inspects += 1


func busy() -> bool:
	return _act != "" or _throw >= 0.0 or _work >= 0.0 or _swap >= 0.0


## The trigger was pulled and nothing happened.
func dry() -> void:
	_kick_r.v += Vector3(-7.0, 0, 4.0)
	_since = minf(_since, 0.5)


## A fresh round: everything back in its place, and the gun comes up.
func fresh() -> void:
	_stop_act()
	_work = -1.0
	_throw = -1.0
	_bash = -1.0
	_swap = -1.0
	_out = -1
	_heat = 0.0
	_away = 0.0
	_look_was = Vector2.INF
	cases.clear()
	_let_go()
	for s: Spring in [_sway, _lean, _land, _kick_p, _kick_r, _punch]:
		s.rest()


func _stop_act() -> void:
	if _act == "reload":
		_own_mag(true)
	for m in _mags:
		if m != null:
			m.visible = false
	_act = ""
	_act_t = 0.0
	if _bottle != null:
		_bottle.visible = false
	if _tablet != null:
		_tablet.visible = false


func _finish_swap() -> void:
	_swap = -1.0
	_out = kind


func _own_mag(on: bool) -> void:
	for i in guns.size():
		var m := guns[i].get_node_or_null("Mag") as Node3D if guns[i] != null else null
		if m:
			m.visible = on or i != _out


# ------------------------------------------------------------------ every drawn frame

static func _key(keys: Array, t: float) -> Array:
	var n := keys.size()
	if t <= float(keys[0][0]):
		return [keys[0][1], keys[0][2]]
	if t >= float(keys[n - 1][0]):
		return [keys[n - 1][1], keys[n - 1][2]]
	var i := 0
	while float(keys[i + 1][0]) < t:
		i += 1
	var t1 := float(keys[i][0])
	var t2 := float(keys[i + 1][0])
	var h := t2 - t1
	var u := (t - t1) / h
	var out := []
	for c in [1, 2]:
		var a: Vector3 = keys[i][c]
		var b: Vector3 = keys[i + 1][c]
		# the speed at each key, from its neighbours: no stop at every key, as a hand moves
		var ma := ((b - (keys[i - 1][c] as Vector3)) / (t2 - float(keys[i - 1][0]))) if i > 0 else Vector3.ZERO
		var mb := (((keys[i + 2][c] as Vector3) - a) / (float(keys[i + 2][0]) - t1)) if i + 2 < n else Vector3.ZERO
		var u2 := u * u
		var u3 := u2 * u
		out.append(a * (2 * u3 - 3 * u2 + 1) + ma * h * (u3 - 2 * u2 + u) + b * (3 * u2 - 2 * u3) + mb * h * (u3 - u2))
	return out


static func _b(deg: Vector3) -> Basis:
	return Basis.from_euler(deg * (PI / 180.0))


func frame(delta: float) -> void:
	delta = minf(delta, 0.1)
	_t += delta
	_since += delta
	_heat = maxf(_heat - delta * 2.6, 0.0)
	if not shown:
		for g in guns:
			if g != null:
				g.visible = false
		if arms:
			arms.visible = false
		_out = -1
		_stop_act()
		_flash_left = 0.0
		_show_flash(false)
		cases.clear()
		punch = _punch.step(delta)
		return
	if _out < 0: # it was not there a moment ago: it comes up
		_out = kind
		_swap = SWAP_DOWN
		_swap_from = -1
	elif _out != kind and _swap < 0.0:
		change(kind)
	# --- changing guns: the old one drops away, the new one comes up
	var drop := 0.0
	if _swap >= 0.0:
		_swap += delta
		if _swap < SWAP_DOWN:
			drop = smoothstep(0.0, 1.0, _swap / SWAP_DOWN)
		else:
			_out = kind
			var u := clampf((_swap - SWAP_DOWN) / SWAP_UP, 0.0, 1.0)
			drop = 1.0 - (1.0 - pow(1.0 - u, 3.0)) * (1.0 + 0.16 * sin(u * PI) * (1.0 - u)) # a touch too high, then settled
			if u >= 1.0:
				_swap = -1.0
				drop = 0.0
	have(_out)
	var g := guns[_out]
	for i in guns.size():
		if guns[i] != null:
			guns[i].visible = i == _out
	_steps(delta)
	_advance(delta)
	# --- add it all up, in camera space
	var free := 1.0 - aim
	var p := (HIP[_out] as Vector3).lerp(AIM[_out], aim)
	var r := (HIP_ROT[_out] as Vector3).lerp(AIM_ROT[_out], aim)
	p += (LOW[_out] as Vector3) * _low
	r += LOW_ROT * _low
	var loose := lerpf(1.0, 0.16, aim)
	# walking: the weight goes from foot to foot, so the gun swings to the side once while it dips twice
	var sw := sin(_phase)
	var dip := cos(_phase * 2.0)
	var walk := _move * loose * lerpf(1.0, 1.75, _low)
	p += Vector3(sw * 0.0062, dip * 0.0040, 0.0) * walk
	r += Vector3(dip * 0.50 - _low * dip * 1.3, sw * 0.75 + _low * sw * 2.6, sw * 0.9 + _low * sw * 2.2) * walk
	# standing: breath, and hands that are never quite still
	var still := loose * (1.0 - _move * 0.7)
	p += Vector3(sin(_t * 0.83) * 0.0012, sin(_t * 1.55) * 0.0019, 0) * still
	r += Vector3(sin(_t * 1.55 - 0.5) * 0.28, sin(_t * 0.71) * 0.22, sin(_t * 0.97 + 1.0) * 0.25) * still
	var s := _sway.x
	p += Vector3(s.y * 0.0030, -s.x * 0.0026, 0) * loose
	r += Vector3(-s.x * 1.05, -s.y * 1.15, -s.y * 0.75) * loose
	p += Vector3(_lean.x.x * 0.0065, 0, _lean.x.z * 0.006) * loose
	r += Vector3(0, _lean.x.x * 0.5, -_lean.x.x * 2.1) * loose
	p.y += _land.x.y * loose
	r.x += (_land.x.y * 130.0 + _land.x.x) * loose
	p += Vector3(-0.006, -0.006, 0.012) * _crouched * free
	r.z += -3.5 * _crouched * free
	# something right in front: pull it in and point it up and across
	p += Vector3(-0.012, -0.030, 0.105) * _wall * free
	r += Vector3(-21.0, 15.0, 5.0) * _wall * free
	var act := _action()
	p += act[0]
	r += act[1]
	p += Vector3(0.015, -0.27, 0.09) * drop
	r += Vector3(-34.0, 17.0, 12.0) * drop
	p.y -= _away * _away * 0.42
	r.x -= _away * 32.0
	g.position = p
	g.basis = _b(r)
	# recoil turns the gun about the shoulder, not about its trigger
	var kr := _kick_r.x
	var kb := _b(kr)
	var butt := Vector3(0.0, -0.06, 0.34)
	g.transform = g.transform * Transform3D(kb, butt - kb * butt)
	g.position += _kick_p.x
	if _away >= 1.0:
		g.visible = false
	_set_lens(lerpf(FOV, FOV * 0.86, aim) if not Arsenal.scoped(_out) else lerpf(FOV, FOV * 0.72, aim))
	_hands(g)
	_glim.light_energy = lerpf(_glim.light_energy, 0.30 if day else (0.22 if lamp else 0.0), 1.0 - exp(-delta * 10.0))
	_glim.visible = _glim.light_energy > 0.004
	_glow(delta)
	punch = _punch.step(delta)


func _steps(delta: float) -> void:
	_move = lerpf(_move, clampf(speed / 6.0, 0.0, 1.25) if on_floor else 0.12, 1.0 - exp(-delta * 9.0))
	var racing := (rest or sprint and on_floor and speed > 7.0 and _since > 0.45 and aim < 0.1) and _act != "reload" and _shells < 0.1 and _throw < 0.0
	_low = lerpf(_low, 1.0 if racing else 0.0, 1.0 - exp(-delta * (8.0 if racing else 13.0)))
	_phase = fposmod(_phase + delta * speed * lerpf(1.55, 1.42, _low), TAU) if speed > 0.2 else lerp_angle(_phase, 0.0, 1.0 - exp(-delta * 4.0))
	_crouched = lerpf(_crouched, 1.0 if crouch else 0.0, 1.0 - exp(-delta * 9.0))
	_wall = lerpf(_wall, wall if _act != "reload" else wall * 0.3, 1.0 - exp(-delta * 9.0))
	_away = move_toward(_away, 1.0 if away else 0.0, delta * 2.8)
	if _look_was == Vector2.INF:
		_look_was = look
	var turn := Vector2(angle_difference(_look_was.x, look.x), angle_difference(_look_was.y, look.y)) / maxf(delta, 0.001)
	_look_was = look
	turn = turn.limit_length(9.0) # rad/s
	_sway.step(delta, Vector3(turn.x, turn.y, 0) * 0.62)
	_lean.step(delta, Vector3(strafe, 0, advance * 0.6) * clampf(speed / 6.0, 0.0, 1.3))
	if not on_floor:
		_falling = minf(_falling, fall)
	elif _was_air:
		_land.v += Vector3(-_falling * 0.10, clampf(_falling * 0.085, -0.75, -0.12), 0)
		_falling = 0.0
	if on_floor and not _was_air and crouch != (_crouched > 0.5) and absf(_crouched - 0.5) > 0.45:
		_land.v.y -= 0.10
	_was_air = not on_floor
	_land.step(delta, Vector3(0, clampf(-fall * 0.0035, -0.016, 0.022), 0) if not on_floor else Vector3.ZERO)
	_kick_p.step(delta)
	_kick_r.step(delta)


func _advance(delta: float) -> void:
	if _act != "":
		_act_t += delta * (_pace if _act == "reload" else 1.0)
		var ends: float = {"reload": 1.8, "inspect": INSPECT_TIME, "watch": WATCH_TIME, "shells": 60.0, "drink": DRINK_TIME, "tablet": _tablet_len}[_act]
		if _act != "reload" and _act != "shells" and _act != "drink" and _act != "tablet" and (sprint and speed > 7.0 or aim > 0.2 or wall > 0.6):
			_act_t = maxf(_act_t, ends - 0.35) # something better to do
		if _act_t >= ends:
			if _act == "reload":
				_closed = 0.5
			_stop_act()
	_closed = maxf(_closed - delta, 0.0)
	_shells = move_toward(_shells, 1.0 if _act == "shells" else 0.0, delta / 0.24)
	if _shells > 0.0:
		_shell_t += delta
	if _pump_in >= 0.0:
		_pump_in -= delta
		if _pump_in < 0.0:
			_work = 0.0
	if _work >= 0.0:
		_work += delta / (HunterBody.BOLT_TIME if _out == SNIPER else HunterBody.PUMP_TIME)
		if _work >= 1.35:
			_work = -1.0
	if _bash >= 0.0:
		_bash += delta
		if _bash > 0.62:
			_bash = -1.0
	if _throw >= 0.0:
		_throw += delta / HunterBody.THROW_TIME
		if _throw >= 1.0:
			_throw = -1.0
	var on := alert and (_since < FINGER_TIME or aim > 0.3) and _low < 0.4 and _act == ""
	_ready = lerpf(_ready, 1.0 if on else 0.0, 1.0 - exp(-delta * (30.0 if on else 7.0)))
	for c: Array in cases:
		c[0] = float(c[0]) - delta


## What the keyed moves do to the gun now: [metres, degrees].
func _action() -> Array:
	var moves: Array = []
	match _act:
		"reload":
			moves.append(_key(RELOAD_WHEEL if _out == MAGNUM else (RELOAD_BREAK if _out == DOUBLE else RELOAD + (RELOAD_RACK if _rack and Weapons.HANDLES.has(_out) else RELOAD_END)), _act_t))
			var more := smoothstep(0.0, 0.3, _act_t) * (1.0 - smoothstep(1.2, 1.7, _act_t))
			moves.append([(RELOAD_MORE[_out][0] as Vector3) * more, (RELOAD_MORE[_out][1] as Vector3) * more])
			if _rack and (_out == PISTOL or _out == MPISTOL or _out == CANNON): # the slide snaps forward
				moves.append([Vector3(0, -0.004, -0.006) * _bump(_act_t, 1.50, 0.14), Vector3(-3.5, 0, 1.0) * _bump(_act_t, 1.50, 0.14)])
			elif _rack and _out == SNIPER:
				moves.append(_key(BOLT, (_act_t - 1.16) / 0.62 * HunterBody.BOLT_TIME))
			elif _rack and _out == CARBINE: # a slap on the catch and the bolt flies home
				moves.append([Vector3(0.007, -0.002, -0.004) * _bump(_act_t, 1.47, 0.16), Vector3(-1.6, -2.0, 4.0) * _bump(_act_t, 1.47, 0.16)])
			elif _out == DOUBLE: # the barrels drop with a jolt, the empties are thrown, it snaps shut
				moves.append([Vector3(0, -0.006, 0.004) * _bump(_act_t, 0.29, 0.10), Vector3(-5.0, 0, 1.5) * _bump(_act_t, 0.29, 0.10)])
				moves.append([Vector3(0, 0.010, 0.006) * _bump(_act_t, 0.34, 0.10), Vector3(7.0, 0, -2.0) * _bump(_act_t, 0.34, 0.10)])
				moves.append([Vector3(0, 0.006, -0.004) * _bump(_act_t, 1.48, 0.12), Vector3(-4.0, 0, 3.0) * _bump(_act_t, 1.48, 0.12)])
			elif _out == MAGNUM: # the brass goes out with a push, and it snaps shut
				moves.append([Vector3(0, -0.012, 0.004) * _bump(_act_t, 0.40, 0.12), Vector3(4.0, 0, 0) * _bump(_act_t, 0.40, 0.12)])
				moves.append([Vector3(0.004, 0.004, 0) * _bump(_act_t, 1.395, 0.14), Vector3(0, 0, 5.0) * _bump(_act_t, 1.395, 0.14)])
			elif Arsenal.is_ray(_out): # it wakes up again
				moves.append([Vector3(0, 0.0015, 0) * sin(_act_t * 150.0) * _bump(_act_t, 1.42, 0.40), Vector3(0.5, 0.2, 0.6) * sin(_act_t * 170.0) * _bump(_act_t, 1.42, 0.40)])
		"inspect":
			moves.append(_key(INSPECT, _act_t))
		"watch":
			moves.append(_key(WATCH, _act_t))
		"drink": # (the gun goes down and away while the other hand drinks)
			var d := smoothstep(0.0, 0.32, _act_t) * (1.0 - smoothstep(DRINK_TIME - 0.45, DRINK_TIME - 0.05, _act_t))
			moves.append([Vector3(0.06, -0.17, 0.07) * d, Vector3(-32.0, -18.0, 28.0) * d])
		"tablet": # (1.34.0, the same: the gun out of the way of the tablet)
			var d := smoothstep(0.0, 0.3, _act_t) * (1.0 - smoothstep(_tablet_len - 0.35, _tablet_len, _act_t))
			moves.append([Vector3(0.08, -0.19, 0.08) * d, Vector3(-36.0, -22.0, 30.0) * d])
	if _shells > 0.0:
		var sh := smoothstep(0.0, 1.0, _shells)
		var push := _bump(fposmod(_shell_t, _shell_time) / _shell_time, 0.66, 0.20) * float(_act == "shells")
		moves.append([(SHELLS[0] as Vector3) * sh + Vector3(0.004, 0.011, -0.004) * push, (SHELLS[1] as Vector3) * sh + Vector3(2.6, -1.0, 3.0) * push])
	if _work >= 0.0 and Arsenal.act(_out) != "":
		moves.append(_key(BOLT if _out == SNIPER else PUMP, _work * (HunterBody.BOLT_TIME if _out == SNIPER else HunterBody.PUMP_TIME)))
	if _throw >= 0.0:
		moves.append(_key(THROW, _throw * HunterBody.THROW_TIME))
	if _bash >= 0.0:
		moves.append(_key(BASH, _bash))
	var sum := [Vector3.ZERO, Vector3.ZERO]
	for m: Array in moves:
		sum[0] += m[0]
		sum[1] += m[1]
	return sum


## Up and down again around `at`, `wide` across.
static func _bump(t: float, at: float, wide: float) -> float:
	return smoothstep(at - wide * 0.4, at, t) * (1.0 - smoothstep(at, at + wide * 0.6, t))


func _hands(g: Node3D) -> void:
	if arms == null:
		return
	arms.visible = g.visible
	if not g.visible:
		return
	var wt := _work if _work >= 0.0 and _work < 1.0 else -1.0
	var s := _act_t if _act == "reload" else -1.0
	if _rack and _out == SNIPER and s > 1.16: # the first round goes in by hand
		wt = clampf((s - 1.16) / 0.62, 0.0, 0.999)
	var w := HunterBody.work_curve(wt) if _out == SHOTGUN or _out == SNIPER else 0.0
	var racked := HunterBody.rack(s) if _rack else 0.0
	match _out:
		SHOTGUN, SNIPER:
			Weapons.work(g, w)
		DOUBLE:
			Weapons.hinge(g, Weapons.break_open(s), s < 0.32 or s >= 1.19)
			if _brass and s > 0.32:
				_brass = false
				cases.append([0.0, DOUBLE])
				cases.append([0.035, DOUBLE])
		PISTOL, MPISTOL, CANNON:
			var back := empty and _closed <= 0.0 if s < 0.0 else _rack
			Weapons.work(g, 1.0 - smoothstep(1.49, 1.53, s) if back else HunterBody.ak_slide(-1.0, _since))
		MAGNUM:
			Weapons.wheel(g, Weapons.wheel_open(s), s > 0.40 and s < 1.04)
		_:
			Weapons.work(g, maxf(racked, HunterBody.ak_slide(-1.0, _since)) if Weapons.flies(_out) else racked)
	var at := g.transform
	arms.gun_hands(at, _out, w, wt, 1.0 - smoothstep(0.04, 0.15, _since) if _out != SHOTGUN and _out != SNIPER else 1.0 - smoothstep(0.08, 0.3, _since))
	arms.pose_fingers(1, _off_trigger(), 1.0 - _ready)
	var bend_l := 0.62
	if s >= 0.0:
		bend_l = _reload_hands(at, s)
	elif _shells > 0.0:
		bend_l = _shell_hand(at)
	elif _act == "watch":
		bend_l = _watch_hand()
	elif _act == "drink":
		bend_l = _drink_hand()
	elif _act == "tablet":
		bend_l = _tablet_hand()
	if _throw >= 0.0:
		bend_l = 1.0
	arms.grenade(_throw)
	arms.reach(bend_l, 0.62, WING.get(_out, Vector3.ZERO), ELBOW_L.get(_out, Vector3.ZERO))
	arms.set_watch(clock, _lens_now)


## The right hand's fingers with the first one straight along the gun, off the trigger.
func _off_trigger() -> PackedFloat32Array:
	var f := HunterBody.fingers(str(HunterBody.HOLD[_out]) + "_right").duplicate()
	f[5] = -7.0 if _out == SHOTGUN else -9.0
	f[6] = 2.0
	f[7] = [-7.0, -6.0, -4.0, -6.0, -7.0, -7.0, -5.0, -7.0, -6.0, -7.0, -6.0, -7.0, -5.0, -7.0, -6.0, -6.0, -6.0, -6.0, -6.0, -6.0][_out]
	f[8] = 9.0
	f[9] = 5.0
	return f


## The left hand takes the magazine out, carries it down out of sight and comes back with a full one; the
## right hand pulls the handle if the gun was shot empty. Returns how the left elbow hangs.
func _reload_hands(at: Transform3D, s: float) -> float:
	if _out == MAGNUM:
		return _wheel_hands(at, s)
	if _out == DOUBLE:
		return _break_hands(at, s)
	var grip := HunterBody.mag_grip(_out)
	var lip: Vector3 = MAG_LIP[_out]
	var tilted := Transform3D(Basis.IDENTITY, lip) * Transform3D(Basis(Vector3.RIGHT, float(MAG_TILT[_out])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -lip)
	var below := Transform3D(Basis.IDENTITY, MAG_FALL[_out]) * tilted
	var pouch := Transform3D(HunterBody.hand_basis(Vector3(0.45, 0.75, -0.5), Vector3(-0.7, 0.1, 0.7)), Vector3(-0.20, -0.50, -0.26)) * grip.affine_inverse()
	var seat := Transform3D.IDENTITY.interpolate_with(tilted, smoothstep(MAG_OUT - 0.04, MAG_OUT + 0.05, s))
	seat = seat.interpolate_with(below, smoothstep(MAG_OUT + 0.03, MAG_OUT + 0.15, s))
	var m := at * seat
	m = m.interpolate_with(pouch, smoothstep(0.30, 0.58, s))
	if s > 0.60:
		var up := at * below
		m = pouch.interpolate_with(up, smoothstep(0.62, 0.93, s))
		m = m.interpolate_with(at * tilted, smoothstep(0.88, 1.0, s))
		m = m.interpolate_with(at, smoothstep(MAG_IN - 0.08, MAG_IN, s))
	var held := s > MAG_OUT - 0.03 and s < MAG_IN
	_mags[_out].visible = held
	_mags[_out].transform = m
	_own_mag(not held)
	var back := 0.0
	if _rack and _out == CARBINE: # on its way home the palm hits the bolt catch
		back = 0.34
		m = m * Transform3D(Basis.IDENTITY, Vector3(-0.030, 0.062, 0.052) * smoothstep(1.16, 1.40, s) + Vector3(0.018, 0, 0) * _bump(s, 1.46, 0.12))
	arms.move_hand(0, m * grip, HunterBody.fingers(HunterBody.MAG_HOLD[_out]), smoothstep(0.0, 0.16, s) * (1.0 - smoothstep(1.15 + back, 1.40 + back, s)))
	if _rack and Weapons.HANDLES.has(_out):
		var side: int = Weapons.HANDLES[_out][2]
		arms.move_hand(side, at * HunterBody.on_handle(_out, HunterBody.rack(s)), HunterBody.fingers("bolt_right"), smoothstep(1.18, 1.42, s) * (1.0 - smoothstep(1.58, 1.78, s)))
	return lerpf(0.62, 0.8, smoothstep(0.3, 0.5, s) * (1.0 - smoothstep(0.7, 0.95, s)))


## The double barrel: see HunterBody.load_break.
func _break_hands(at: Transform3D, s: float) -> float:
	var grip := HunterBody.break_grip()
	var pouch := Transform3D(HunterBody.hand_basis(Vector3(0.45, 0.75, -0.5), Vector3(-0.7, 0.1, 0.7)), Vector3(-0.18, -0.46, -0.28)) * grip.affine_inverse()
	var h := HunterBody.load_break(s, at.affine_inverse() * pouch)
	arms.move_hand(0, at * (h[0] as Transform3D), h[1], 1.0 - smoothstep(1.60, 1.78, s))
	_mags[_out].visible = h[3]
	_mags[_out].transform = at * (h[4] as Transform3D)
	return lerpf(0.62, 0.8, smoothstep(0.38, 0.6, s) * (1.0 - smoothstep(1.2, 1.4, s)))


## The magnum: see HunterBody.load_wheel.
func _wheel_hands(at: Transform3D, s: float) -> float:
	var grip: Transform3D = HandPoses.GRIP["loader_left"]
	var pouch := Transform3D(HunterBody.hand_basis(Vector3(0.45, 0.75, -0.5), Vector3(-0.7, 0.1, 0.7)), Vector3(-0.18, -0.46, -0.28)) * grip.affine_inverse()
	var h := HunterBody.load_wheel(s, at.affine_inverse() * pouch)
	arms.move_hand(0, at * (h[0] as Transform3D), h[1], h[2])
	_mags[_out].visible = h[3]
	_mags[_out].transform = at * (h[4] as Transform3D)
	for i in _mags[_out].get_child_count():
		(_mags[_out].get_child(i) as Node3D).visible = i < 3 or s < 1.06 # (the rounds stay in the gun)
	if _brass and s > 0.40:
		_brass = false
		for i in 6:
			cases.append([0.012 * i, MAGNUM])
	return lerpf(0.62, 0.8, smoothstep(0.4, 0.6, s) * (1.0 - smoothstep(0.75, 0.95, s)))


## The left hand pushes shells into the shotgun, one after the other.
func _shell_hand(at: Transform3D) -> float:
	var grip: Transform3D = HandPoses.GRIP["shell_left"]
	var u := fposmod(_shell_t, _shell_time) / _shell_time
	var lies := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.85), SHELL_PORT + Vector3(0, -0.028, 0.012)) # nose first, the brass still below
	var under := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 1.0), SHELL_PORT + Vector3(-0.020, -0.125, -0.010))
	var pouch := Transform3D(HunterBody.hand_basis(Vector3(0.45, 0.75, -0.5), Vector3(-0.7, 0.1, 0.7)), Vector3(-0.17, -0.40, -0.27)) * grip.affine_inverse()
	var m := pouch.interpolate_with(at * under, smoothstep(0.04, 0.46, u))
	m = m.interpolate_with(at * lies, smoothstep(0.44, 0.58, u))
	m = m.interpolate_with(at * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.92), SHELL_PORT + Vector3(0, -0.012, 0.000)), smoothstep(0.56, 0.68, u))
	m = m.interpolate_with(pouch, smoothstep(0.72, 1.0, u))
	var on := smoothstep(0.0, 0.8, _shells)
	_mags[SHOTGUN].visible = _act == "shells" and u > 0.06 and u < 0.66
	_mags[SHOTGUN].transform = m
	arms.move_hand(0, m * grip, HunterBody.fingers("shell_left"), on)
	return lerpf(0.62, 0.75, on)


## (1.33.1) The left hand brings the bottle up from below and tips it back into the mouth, then drops it out of sight.
func _drink_hand() -> float:
	var t := _act_t
	var by := smoothstep(0.05, 0.45, t) * (1.0 - smoothstep(DRINK_TIME - 0.5, DRINK_TIME - 0.12, t))
	var tip := smoothstep(0.5, 0.95, t) * (1.0 - smoothstep(DRINK_TIME - 0.75, DRINK_TIME - 0.4, t))
	var grip := Transform3D(Basis(Vector3.BACK, -PI * 0.5), BOTTLE_IN_HAND) # the bottle in the hand's own space
	# the bottle first (where it is and which way its neck points), then the hand round it
	var held := HunterBody.hand_basis(Vector3(0.55, 0.15, -0.82), Vector3(-0.85, 0.25, -0.45)) * grip.basis # (upright, low)
	var neck := held.y.normalized().lerp(Vector3(0.08, -0.5, 0.86).normalized(), tip).normalized() # (tipped up into the mouth)
	var b := Basis(neck, PI * DRINK_ROLL * tip) * Basis(Quaternion(held.y.normalized(), neck)) * held # (the hand rolls under it)
	var c := Vector3(-0.09, -0.19, -0.36).lerp(Vector3(-0.01, -0.05, -0.2), smoothstep(0.0, 1.0, tip))
	c.y += sin(t * 9.0) * 0.0015 * tip # (a swallow or two)
	arms.move_hand(0, Transform3D(b, c) * grip.affine_inverse(), HunterBody.fingers("ball_left"), by)
	if _bottle != null:
		_bottle.visible = by > 0.04
		_bottle.transform = arms.left() * grip
	return lerpf(0.62, 0.2, by)


## (1.34.0) The left hand holds the tablet up in front, its screen towards the eyes.
func _tablet_hand() -> float:
	var t := _act_t
	var by := smoothstep(0.02, 0.3, t) * (1.0 - smoothstep(_tablet_len - 0.35, _tablet_len - 0.05, t))
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-TABLET_TILT))
	var low := Vector3(-0.04, -0.34, -0.22)
	var c := low.lerp(TABLET_AT, smoothstep(0.0, 1.0, by))
	c.y += sin(t * 1.7) * 0.002
	var slab := Transform3D(tilt, c)
	var hand := slab * Transform3D(HunterBody.hand_basis(TABLET_HAND_Y, TABLET_HAND_Z), TABLET_HAND)
	arms.move_hand(0, hand, HunterBody.fingers("ball_left"), by)
	if _tablet != null:
		_tablet.visible = by > 0.03
		_tablet.transform = slab
	return lerpf(0.62, 0.25, by)


## The left wrist comes up in front of the eyes.
func _watch_hand() -> float:
	var by := smoothstep(0.0, 0.46, _act_t) * (1.0 - smoothstep(WATCH_TIME - 0.75, WATCH_TIME - 0.12, _act_t))
	var b := HunterBody.hand_basis(Vector3(0.90, 0.40, -0.10), Vector3(0.20, -0.62, -0.75))
	var rock := Basis(b.y, sin(_act_t * 3.1) * 0.05)
	arms.move_hand(0, Transform3D(rock * b, Vector3(0.005, -0.050, -0.30)), HunterBody.fingers("fist"), by)
	arms.pose_fingers(0, HunterBody.fingers("relax"), by * 0.45)
	return lerpf(0.62, 0.12, by)


# ------------------------------------------------------------------ fire

func _make_flash() -> void:
	for i in 3: # two stars across the barrel, one tongue along it
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_color = Color(1.0, 0.86, 0.62)
		mi.material_override = lens(m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 2.0
		mi.visible = false
		add_child(mi)
		_flash.append(mi)


func _show_flash(on: bool) -> void:
	for f in _flash:
		f.visible = on


func _light_flash(i: int) -> void:
	if Fx.off():
		return
	_flash_left = [0.034, 0.050, 0.055, 0.036, 0.028, 0.030, 0.046, 0.032, 0.054, 0.044, 0.060, 0.030, 0.048, 0.028, 0.058, 0.034, 0.056, 0.070, 0.040, 0.080][i]
	for f in _flash:
		(f.material_override as StandardMaterial3D).albedo_texture = Fx.tex(("wstar%d" if Arsenal.wonder(i) else "star%d") % (randi() % 4)) # (a wonder weapon's flash is its own colour)
		(f.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.62) if not Arsenal.is_ray(i) else (Arsenal.ray_color(i, better))
	var big: float = [0.24, 0.46, 0.44, 0.22, 0.19, 0.22, 0.34, 0.27, 0.42, 0.40, 0.30, 0.22, 0.36, 0.19, 0.50, 0.24, 0.44, 0.36, 0.22, 0.48][i] * randf_range(0.8, 1.2) * lerpf(1.0, 0.55, aim)
	_flash[0].set_meta("size", Vector3(big, big, 1))
	_flash[1].set_meta("size", Vector3(big * 0.6, big * 0.6, 1))
	_flash[2].set_meta("size", Vector3(big * 1.5, big * 0.42, 1))
	for f in _flash:
		f.set_meta("roll", randf() * TAU)


## The flash sits on the muzzle for a frame or two; a hot barrel smokes when the shooting stops.
func _glow(delta: float) -> void:
	var g := guns[_out]
	var m := g.transform * (g.get_node("Muzzle") as Node3D).position
	var on := _flash_left > 0.0 and g.visible
	_show_flash(on)
	if on:
		var ahead := -g.basis.z.normalized()
		for i in 2:
			_flash[i].transform = Transform3D(Basis(Vector3.BACK, float(_flash[i].get_meta("roll"))).scaled_local(_flash[i].get_meta("size")), m + ahead * (0.02 + 0.05 * i))
		var side := ahead.cross(m.normalized()).normalized()
		_flash[2].transform = Transform3D(Basis(ahead, side, ahead.cross(side)).scaled_local(_flash[2].get_meta("size")), m + ahead * 0.09)
		_flash_left -= delta
	if _heat > 7.0 and _since > 0.16:
		_smoke_wait -= delta
		if _smoke_wait <= 0.0:
			_smoke_wait = 0.09
			Fx.smoke(get_tree().current_scene, muzzle(), 1, 0.045, Color(0.86, 0.86, 0.84, 0.13), 0.9, 0.42, 0.25)


## The grenade still in the hand (null once it has left it).
func held_grenade() -> Node3D:
	return arms.ball if arms and arms.visible and arms.ball and arms.ball.visible else null


func throwing_hand() -> Vector3:
	return out_of_lens(transform * (arms.ball.position if arms and arms.ball else Vector3(-0.1, 0.0, -0.5)))


## A VIEW entry that only some gun files have: gun number -> value.
static func _view_key(key: String) -> Dictionary:
	var out := {}
	for i in GunBook.FILES.size():
		var v: Dictionary = GunBook.FILES[i].get_script_constant_map()["VIEW"]
		if v.has(key):
			out[i] = v[key]
	return out
