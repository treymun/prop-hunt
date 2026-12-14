class_name SnipedFilm
extends Node3D
## What a hunter sees who was shot with the Last Stand rifle (1.29.0): the bullet's way to them, and down they go.
## On their own screen only, PH.KILL_CAM_TIME long like the props' film, and over before a second life begins.
## It shows no more than the mark of the shot does: it starts where the shot came from, only ever looks away from
## there, and the sniper's body is not in it.

const HIT_AT := 0.95 # s: the bullet arrives
const CLOSE := 2.1 # m in front of the one who is hit the camera stops

var metres := 0
var eye := Vector3.ZERO # where the camera is now, for who takes over from it
var look := Vector3.FORWARD

var _me: Node3D
var _by: Node3D
var _from: Vector3
var _way: Vector3
var _far: float
var _feet: Vector3
var _who: HunterBody # stands there until it arrives
var _yaw := 0.0
var _bullet: Node3D
var _tail: MeshInstance3D
var _t := 0.0
var _down := false
var _side := Vector3.ZERO


func _init(me: Node3D, by: Node3D, from: Vector3, to: Vector3, feet: Vector3) -> void:
	name = "SnipedFilm"
	_me = me
	_by = by
	_from = from
	_far = maxf(from.distance_to(to), 0.5)
	_way = (to - from) / _far if _far > 0.5 else Vector3.FORWARD
	_feet = feet
	metres = roundi((from + Vector3.DOWN * 1.6).distance_to(feet)) # (feet to feet, as the headline and the round's film count it)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_yaw = _me.model.rotation.y
	_who = PropLibrary.make_hunter_visual(_me.look, _me.weapon)
	_who.dress_up(_me.wear)
	add_child(_who)
	_who.global_transform = Transform3D(Basis(Vector3.UP, _yaw), _feet)
	_who.step(0.016, Vector3.ZERO, false, 0.0, _yaw, _me.crouching)
	_bullet = Node3D.new()
	add_child(_bullet)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.93, 0.62, 0.34)
	brass.metallic = 0.75
	brass.roughness = 0.28
	for part: Array in [[0.0115, 0.0115, 0.034, 0.0], [0.0, 0.0115, 0.034, -0.034]]: # the body, then the tip
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		c.radial_segments = 18
		c.rings = 1
		c.material = brass
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.rotation.x = -PI * 0.5
		mi.position.z = part[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bullet.add_child(mi)
	_tail = Fx._ribbon_node(self, Color(1.0, 0.62, 0.4, 0.8), 0.012)
	if _by != null and is_instance_valid(_by):
		_by.model.visible = false
	_place(0.0)


func _exit_tree() -> void:
	if _by != null and is_instance_valid(_by) and not (_me.watch != null and _me.watch.looks_through() == _by):
		_by.model.visible = _by.alive


func frame(delta: float) -> void:
	if _who == null and not _down: # (headless)
		return
	_t += delta
	if not _down:
		_who.step(delta, Vector3.ZERO, false, 0.0, _yaw, _me.crouching)
		if _t >= HIT_AT:
			_arrives()
	_place(_t)
	var cam: Camera3D = _me.camera
	var up := Vector3.UP if absf(look.y) < 0.98 else Vector3.RIGHT
	var shake := 0.0 if not _down else exp(-(_t - HIT_AT) * 9.0) * 0.03
	cam.global_transform = Transform3D(Basis.looking_at(look, up) * Basis.from_euler(Vector3(sin(_t * 61.0), cos(_t * 47.0), 0.0) * shake), eye)
	cam.fov = lerpf(40.0, 56.0, smoothstep(0.1, HIT_AT + 0.15, _t))


func _arrives() -> void:
	_down = true
	_bullet.visible = false
	_tail.visible = false
	_who.fall_copy(_me._game(), _way, 3.0, 1.0)
	_who.queue_free()
	var at := _from + _way * _far
	Fx.emit(_me._game(), at, Fx.bit_mesh("spark"), {"amount": 12, "life": 0.25, "dir": -_way, "spread": 50.0, "vel": Vector2(2, 7),
		"align": true, "ramp": [Color(1.0, 0.9, 0.7), Color(1.0, 0.5, 0.2, 0.0)]})
	Fx.smoke(_me._game(), at, 4, 0.16, Color(0.9, 0.88, 0.85, 0.2), 0.8, 0.3)
	Sfx.play_ui(_me, "hit", -1.0)
	Sfx.play_ui(_me, "impact_prop", -5.0)
	var space := _me.get_world_3d().direct_space_state
	var most := 0.25
	for s: float in [1.0, -1.0]: # then the camera drifts to where there is room
		var d := _way.cross(Vector3.UP).normalized() * s
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + d * 1.2, PH.LAYER_WORLD))
		var free := 1.2 if hit.is_empty() else eye.distance_to(hit["position"])
		if free > most + 0.1:
			most = free
			_side = d * (free - 0.25)


## The camera rides behind the bullet, slow at first; it stops short and looks at who was hit.
func _place(t: float) -> void:
	var u := clampf(t / HIT_AT, 0.0, 1.0)
	var go := pow(u, 2.3)
	var start := minf(0.9, _far * 0.15)
	var stop := maxf(_far - CLOSE, start)
	var along := lerpf(start, stop, go)
	var after := maxf(t - HIT_AT, 0.0)
	var drift := 1.0 - exp(-after * 1.3)
	var right := _way.cross(Vector3.UP).normalized() if absf(_way.y) < 0.98 else Vector3.RIGHT
	eye = _from + _way * along + Vector3.UP * 0.045 + right * 0.035 + _side * drift + Vector3.UP * 0.25 * drift
	var body := _feet + Vector3.UP * lerpf(1.2, 0.35, smoothstep(0.05, 0.9, after))
	var ahead := _from + _way * (_far + 3.0)
	look = (ahead.lerp(body, smoothstep(0.0, 0.35, after)) - eye).normalized()
	if _bullet == null or _down:
		return
	var at := _from + _way * lerpf(along + 0.42, _far, pow(u, 5.0))
	var up := Vector3.UP if absf(_way.y) < 0.98 else Vector3.RIGHT
	_bullet.global_transform = Transform3D(Basis.looking_at(_way, up) * Basis(Vector3.BACK, t * 34.0), at)
	var long := lerpf(0.12, 1.6, go)
	_tail.global_transform = Transform3D(Basis.looking_at(_way, up).scaled_local(Vector3(1, 1, long)), at - _way * (long * 0.5 + 0.02))
