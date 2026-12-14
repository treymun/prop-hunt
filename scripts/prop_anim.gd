class_name PropAnim
extends Node3D
## How a disguised player moves (1.22.0). Sits between `player.model` (which keeps the facing the hitbox
## uses) and the prop's "Visual"; only looks, the collision shape never moves with it.
##
## Fair play, keep it this way: a prop that stands still or is frozen is drawn exactly like a decoy - every
## movement below scales with speed and ends on a snap to the resting pose. Only a taunt (which already
## shows hunters a "?" at the spot), a hit and the disguise change move a standing prop.

const MORPH_TIME := 0.25
const DANCE_TIME := [0.55, 0.95, 1.5] # small, medium and big taunt

var form := -1
var size := Vector3.ONE
var vis: Node3D
var host: Node # the Game: effects are added there
var _style := ""
var _phase := 0.0
var _amp := 0.0
var _roll := Quaternion.IDENTITY
var _lean := Vector2.ZERO
var _prev_vel := Vector3.ZERO
var _was_air := false
var _fall := 0.0
var _squash := 0.0 # landing squash, springs back
var _squash_v := 0.0
var _morph := 1.0 # 0..1 through the disguise change
var _dance := -1.0 # seconds into the taunt dance
var _dance_tier := 0
var _drag := 0.0
var _crack: ShaderMaterial
var _crack_left := 0.0
var _veil: Array[ShaderMaterial] = [] # the owner's own soft outline where something covers the prop (PropView)
var floats := false # a duck: bobs on the pond exactly like the look-alike ducks do (MapLife.bob)


var label := 0 # which label a tin has
var pieces: PropBreak.Kit # what it breaks into, kept loaded for as long as it stands here


var hat: Hats


func setup(id: int, game: Node, tin := 0) -> void:
	label = tin
	host = game
	name = "Anim"
	form = id
	size = PropLibrary.size(id)
	_style = PropFeel.move_style(id)
	floats = PropLibrary.prop_name(id) == "Rubber Duck"
	vis = PropLibrary.make_visual(id, label)
	add_child(vis)
	pieces = Fx.prepare_break(id)


## A hat from the locker on top (or none).
func wear_hat(id: int) -> void:
	if hat:
		hat.queue_free()
	hat = Hats.for_prop(vis, form, id)
	if hat:
		add_child(hat)


## The new shape springs up out of a squash and a quick spin.
func pop() -> void:
	_morph = 0.0
	transform = _pose_morph(0.0)


## The old shape collapses while the new one pops up, then is gone.
func vanish() -> void:
	set_physics_process(false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector3(1.25, 0.05, 1.25), 0.07).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:y", 1.6, 0.07)
	tw.chain().tween_callback(queue_free)


func dance(tier: int) -> void:
	_dance = 0.0
	_dance_tier = clampi(tier, 0, DANCE_TIME.size() - 1)


## A fake prop does what a taunting one does (a thrown voice): the same dance from the same resting pose.
static func dance_decoy(body: Node3D, tier: int) -> void:
	var v := _decoy_look(body)
	if v == null:
		return
	var a := PropAnim.new() # (only for its measurements and the pose; goes with the prop)
	a.set_physics_process(false)
	a.size = PropLibrary.size(int(body.get_meta("prop_id", 0)))
	a._dance_tier = clampi(tier, 0, DANCE_TIME.size() - 1)
	v.add_child(a)
	_decoy_moves(v, DANCE_TIME[a._dance_tier], a._pose_dance, func() -> void: a.queue_free())


## A ghost shakes a fake prop.
static func shake_decoy(body: Node3D) -> void:
	var v := _decoy_look(body)
	if v == null:
		return
	var tall := clampf(PropLibrary.size(int(body.get_meta("prop_id", 0))).y / 1.0, 0.35, 2.2)
	_decoy_moves(v, 0.9, func(t: float) -> Transform3D:
		var out := minf(t * 8.0, 1.0) * pow(1.0 - t, 1.4) / tall
		return Transform3D(Basis.from_euler(Vector3(sin(t * 41.0) * 0.1, sin(t * 33.0) * 0.14, sin(t * 47.0 + 1.0) * 0.12) * out),
			Vector3(0, absf(sin(t * 44.0)) * 0.035 * out, 0)), func() -> void: pass)


static func _decoy_look(body: Node3D) -> Node3D:
	var v := body.get_node_or_null("Visual") as Node3D
	return null if v == null or v.has_meta("moving") else v


static func _decoy_moves(v: Node3D, seconds: float, pose: Callable, done: Callable) -> void:
	var rest := Transform3D(Basis.from_scale(v.scale), v.position) # (a blast may be rocking it right now)
	v.set_meta("moving", true)
	var tw := v.create_tween()
	tw.tween_method(func(t: float) -> void: v.transform = (pose.call(t) as Transform3D) * rest, 0.0, 1.0, seconds)
	tw.tween_callback(func() -> void:
		v.transform = rest
		v.remove_meta("moving")
		done.call())


func squash(v: float) -> void:
	_squash_v -= v


## Cracks over the whole prop for a few seconds after a hit, longer ones the more it has lost. They fade
## so a hurt prop that got away can hide again (a mark that stayed would give it away for good).
func show_damage() -> void:
	if _crack == null:
		_crack = Fx.crack_material()
	_crack_left = PH.CRACK_TIME
	_dress()


func set_veil(m: Array[ShaderMaterial], on: bool) -> void:
	if on == _veil.is_empty():
		_veil = m.duplicate() if on else ([] as Array[ShaderMaterial])
		_dress()


## Cracks and the outline are both drawn over the prop: one overlay, the others as its next passes.
func _dress() -> void:
	var top: Material = _crack if _crack_left > 0.0 else null
	if not _veil.is_empty():
		_veil[1].next_pass = top
		_veil[0].next_pass = _veil[1]
		top = _veil[0]
	Fx.overlay(vis, top)


## Once per physics frame. `vel` = this frame's movement in the model's own axes (m/s).
func step(delta: float, vel: Vector3, air: bool, yaw_rate: float, hurt: float) -> void:
	if _crack_left > 0.0:
		_crack_left -= delta
		_crack.set_shader_parameter("amount", clampf(0.35 + hurt * 0.75, 0.0, 1.0))
		_crack.set_shader_parameter("fade", clampf(_crack_left / 1.2, 0.0, 1.0))
		if _crack_left <= 0.0:
			_dress()
	var flat := Vector3(vel.x, 0, vel.z)
	var speed := flat.length()
	if speed > 30.0: # a teleport, not a walk
		speed = 0.0
		flat = Vector3.ZERO
	_amp = move_toward(_amp, clampf(speed / 6.0, 0.0, 1.25) if not air else 0.15, delta * 7.0)
	if speed < 0.05 and _amp < 0.02:
		_amp = 0.0
		_phase = 0.0
	# Landing: squash by how hard it came down, with a puff.
	if air:
		_fall = minf(_fall, vel.y)
	elif _was_air:
		var hard := clampf(-_fall / 9.0, 0.0, 1.0)
		if hard > 0.25:
			_squash_v -= hard * 3.4
			if _drawn():
				Fx.floor_dust(host, global_position, maxf(size.x, size.z) * 0.5, hard)
		_fall = 0.0
	_was_air = air
	_squash_v += (-_squash * 420.0 - _squash_v * 26.0) * delta
	_squash = clampf(_squash + _squash_v * delta, -0.3, 0.2)
	if absf(_squash) < 0.002 and absf(_squash_v) < 0.05:
		_squash = 0.0
		_squash_v = 0.0
	var xf := _walk(delta, flat, speed, yaw_rate)
	if _dance >= 0.0:
		_dance += delta
		if _dance >= DANCE_TIME[_dance_tier]:
			_dance = -1.0
		else:
			xf = xf * _pose_dance(_dance / DANCE_TIME[_dance_tier])
	if _squash != 0.0:
		xf = xf * Transform3D(Basis.from_scale(Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5)), Vector3.ZERO)
	if _morph < 1.0:
		_morph = minf(_morph + delta / MORPH_TIME, 1.0)
		xf = xf * _pose_morph(_morph)
	if floats:
		xf = MapLife.bob(get_parent_node_3d().global_position) * xf # like every duck on the pond
	transform = xf
	# Heavy things that slide along the floor kick up a little dust now and then.
	if _style == "shuffle" and not air and speed > 4.5 and size.x * size.y * size.z > 0.25:
		_drag += speed * delta
		if _drag > 2.6 and _drawn():
			_drag = 0.0
			Fx.floor_dust(host, global_position, maxf(size.x, size.z) * 0.4, 0.5)


func _drawn() -> bool:
	return is_visible_in_tree() and not Fx.off()


func _walk(delta: float, flat: Vector3, speed: float, yaw_rate: float) -> Transform3D:
	var accel := (flat - _prev_vel) / maxf(delta, 0.001)
	_prev_vel = flat
	if _style == "roll":
		var r := maxf(size.y * 0.5, 0.05)
		if speed > 0.3:
			var axis := Vector3.UP.cross(flat / speed)
			_roll = (Quaternion(axis, speed * delta / r) * _roll).normalized()
		else: # come to rest the way every decoy ball lies
			_roll = _roll.slerp(Quaternion.IDENTITY, 1.0 - exp(-delta * 16.0))
			if _roll.angle_to(Quaternion.IDENTITY) < 0.03:
				_roll = Quaternion.IDENTITY
		var c := Vector3(0, r, 0)
		return Transform3D(Basis(_roll), c - _roll * c)
	if _amp <= 0.0 and _lean.length_squared() < 0.00001:
		_lean = Vector2.ZERO
		return Transform3D.IDENTITY
	var half := Vector2(size.x, size.z) * 0.5
	var big := clampf(maxf(size.x, size.z) / 1.6, 0.35, 1.6) # long things get smaller angles for the same travel
	var y := 0.0
	var pitch := 0.0
	var yaw := 0.0
	var roll := 0.0
	var stretch := 0.0
	match _style:
		"wheels":
			_phase += speed * delta * 9.0
			var want := Vector2(clampf(accel.z * 0.004, -0.05, 0.05), clampf(yaw_rate * 0.02, -0.07, 0.07)) * (1.0 / big)
			_lean = _lean.lerp(want, 1.0 - exp(-delta * 8.0))
			pitch = _lean.x
			roll = _lean.y + sin(_phase) * 0.012 * _amp
			y = absf(sin(_phase * 0.63)) * 0.006 * _amp
		"hop":
			_phase += delta * lerpf(9.0, 15.0, clampf(_amp, 0, 1)) * clampf(0.75 / maxf(size.y, 0.3), 0.8, 1.5)
			var h := absf(sin(_phase))
			y = h * clampf(size.y * 0.16, 0.035, 0.13) * _amp
			pitch = cos(_phase) * 0.1 * _amp * signf(sin(_phase)) * _fwd(flat, speed)
			roll = sin(_phase) * 0.05 * _amp
			stretch = (h - 0.5) * 0.1 * _amp
		"flop":
			_phase += delta * 11.0
			stretch = sin(_phase) * 0.085 * _amp
			pitch = cos(_phase) * 0.05 * _amp / big
			y = maxf(sin(_phase - 0.6), 0.0) * 0.04 * _amp
		"rattle":
			_phase += delta * 26.0
			roll = sin(_phase) * 0.06 * _amp
			pitch = sin(_phase * 1.37 + 1.0) * 0.045 * _amp
			yaw = sin(_phase * 0.71) * 0.07 * _amp
			y = absf(sin(_phase * 1.1)) * 0.014 * _amp
		"totter":
			_phase += delta * 7.5
			roll = sin(_phase) * clampf(0.13 / maxf(size.y, 1.0) * 1.4, 0.05, 0.14) * _amp
			yaw = cos(_phase) * 0.1 * _amp
			pitch = -0.035 * _amp * _fwd(flat, speed)
		_: # shuffle: walk it on its corners, like two people moving a wardrobe
			_phase += delta * 9.5
			yaw = cos(_phase) * 0.1 * _amp / big
			roll = sin(_phase) * 0.065 * _amp / big
			pitch = -0.02 * _amp * _fwd(flat, speed)
	# Tipping happens over the bottom edge: lift it so no corner goes through the floor.
	y += absf(sin(roll)) * half.x + absf(sin(pitch)) * half.y
	var b := Basis.from_euler(Vector3(pitch, yaw, roll))
	if stretch != 0.0:
		b = b.scaled_local(Vector3(1.0 - stretch * 0.5, 1.0 + stretch, 1.0 - stretch * 0.5))
	return Transform3D(b, Vector3(0, y, 0))


func _fwd(flat: Vector3, speed: float) -> float:
	return -flat.z / speed if speed > 0.1 else 0.0


func _pose_morph(t: float) -> Transform3D:
	if t >= 1.0:
		return Transform3D.IDENTITY
	var k := clampf((t - 0.22) / 0.78, 0.0, 1.0) # the old shape owns the first instant
	var grow := 1.0 + sin(k * PI) * 0.16 if k > 0.45 else lerpf(0.08, 1.0 + sin(0.45 * PI) * 0.16, ease(k / 0.45, 0.4))
	var wide := lerpf(0.5, 1.0, ease(minf(k * 1.6, 1.0), 0.4))
	var spin := (1.0 - ease(k, 0.35)) * -3.6
	return Transform3D(Basis(Vector3.UP, spin).scaled_local(Vector3(wide, grow, wide)), Vector3(0, sin(k * PI) * 0.1, 0))


func _pose_dance(t: float) -> Transform3D:
	var out := minf(t * 6.0, 1.0) * minf((1.0 - t) * 5.0, 1.0) # starts and ends at rest
	var tall := clampf(size.y / 1.4, 0.4, 1.4)
	var roll := 0.0
	var yaw := 0.0
	var y := 0.0
	var st := 0.0
	match _dance_tier:
		0: # a quick shake
			roll = sin(t * TAU * 3.0) * 0.11 / tall
			yaw = sin(t * TAU * 3.0 + 1.0) * 0.12
		1: # rocks from side to side with a hop on each beat
			var b := t * TAU * 2.0
			roll = sin(b) * 0.17 / tall
			y = absf(sin(b)) * 0.11
			st = cos(b * 2.0) * -0.07
		_: # the full number: hops, then a spin
			var b2 := t * TAU * 3.0
			y = absf(sin(b2)) * 0.2
			st = cos(b2 * 2.0) * -0.1
			roll = sin(b2) * 0.14 / tall
			yaw = smoothstep(0.35, 0.8, t) * TAU * 2.0
	var basis := Basis.from_euler(Vector3(0, yaw, roll * out)).scaled_local(
		Vector3(1.0 - st * 0.5 * out, 1.0 + st * out, 1.0 - st * 0.5 * out))
	return Transform3D(basis, Vector3(0, (y + absf(sin(roll)) * size.x * 0.5) * out, 0))
