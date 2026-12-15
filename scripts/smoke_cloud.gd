class_name SmokeCloud
extends Node3D
## A smoke grenade's cloud (1.32.0, Bomb's buy menu): a thick ball of smoke for LIFE seconds. It is built from the same big
## puffs on every graphics setting (no particles a lower setting could thin out), every screen places them the same way, and
## bots can't see through it either (blocks()). Game._smoke_fx makes one on every computer.

const LIFE := 16.0 # s
const RADIUS := 3.4 # m, when it is full
const GROW := 1.8 # s to full size
const FADE := 3.0 # s of fading at the end
const PUFFS := 36
static var _live: Array = [] # [middle, born ms] of the clouds now, on this computer

var _t := 0.0
var _mat: StandardMaterial3D
var _puffs: Array[Node3D] = []
var _homes: Array[Vector3] = []


## Everybody: a cloud at `at` (where the grenade lies).
static func pop(parent: Node, at: Vector3) -> SmokeCloud:
	var c := SmokeCloud.new()
	c.name = "Smoke"
	c.top_level = true
	parent.add_child(c)
	c.global_position = at
	_live.append([at + Vector3.UP * 1.2, Time.get_ticks_msec()])
	Sfx.play_at(parent, "smoke_pop", at, 0.0)
	print("[PH] smoke at (%.1f, %.1f, %.1f)" % [at.x, at.y, at.z])
	return c


## Is the line from `a` to `b` hidden by smoke (the thick middle of any cloud now)?
static func blocks(a: Vector3, b: Vector3) -> bool:
	var now := Time.get_ticks_msec()
	for i in range(_live.size() - 1, -1, -1):
		var age := float(now - int(_live[i][1])) / 1000.0
		if age > LIFE:
			_live.remove_at(i)
			continue
		var r := RADIUS * 0.8 * clampf(age / GROW, 0.3, 1.0) * clampf((LIFE - age) / FADE, 0.0, 1.0)
		var c: Vector3 = _live[i][0]
		if r > 0.5 and c.distance_to(Geometry3D.get_closest_point_to_segment(c, a, b)) < r:
			return true
	return false


static func clear() -> void:
	_live.clear()


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat.billboard_keep_scale = true
	_mat.albedo_texture = Fx.tex("puff")
	_mat.disable_receive_shadows = true
	var a := Fx.ambient
	_mat.albedo_color = Color(0.74 * a, 0.74 * a, 0.76 * a, 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var rng := RandomNumberGenerator.new() # (the same cloud on every screen: seeded by where it is)
	rng.seed = hash(Vector3i(roundi(global_position.x * 10.0), roundi(global_position.y * 10.0), roundi(global_position.z * 10.0)))
	for i in PUFFS:
		var m := MeshInstance3D.new()
		m.mesh = quad
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()
		var home := dir * RADIUS * pow(rng.randf(), 0.6) * Vector3(1.0, 0.55, 1.0) + Vector3.UP * (0.9 + rng.randf() * 0.6)
		m.position = home * 0.2
		m.scale = Vector3.ONE * 0.4
		m.set_meta("size", rng.randf_range(2.4, 3.6))
		add_child(m)
		_puffs.append(m)
		_homes.append(home)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	if _mat == null:
		return
	var grow := 1.0 - pow(1.0 - clampf(_t / GROW, 0.0, 1.0), 3.0)
	var alpha := 0.86 * clampf(_t / 0.25, 0.0, 1.0) * clampf((LIFE - _t) / FADE, 0.0, 1.0)
	_mat.albedo_color.a = alpha
	for i in _puffs.size():
		var m := _puffs[i]
		m.position = _homes[i] * lerpf(0.2, 1.0, grow) + Vector3.UP * _t * 0.04
		m.scale = Vector3.ONE * float(m.get_meta("size")) * lerpf(0.4, 1.0, grow) * (1.0 + _t * 0.012)
