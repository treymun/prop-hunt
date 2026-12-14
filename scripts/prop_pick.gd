class_name PropPick
extends Node
## What a prop player can turn into, and which of it (1.26.0). Only on the owner's own screen; the server still checks
## every change itself (player._server_refuses_form).
## - everything that looks like a prop counts: fake props, clones, and the stock and dressing that only looks like one
## - the pick is the thing nearest the crosshair, not only the one a thin line hits; small things get a head start,
##   or a tin could never be had next to a crate
## - the mouse wheel goes through the other kinds near the crosshair
## Which thing that is: PickRank. PickMarks (the HUD) draws the dots and the label; the outline on the pick is made here.

const DOT_CONE := 48.0 # degrees beside the crosshair that still get a dot
const DOTS := 36
const DOTS_TRIED := 90
const FAR := 16.0 # m from the camera: too far to become, but marked (fainter), so you know that you could
const FAR_CONE := 2.5
const LOOK_EVERY := 0.07
const DOTS_EVERY := 0.2
const DOT_TESTS := 10 # things a frame: all of them at once could be felt as a stutter
const NEAR_EVERY := 0.5
const ALL_EVERY := 4.0 # (clones appear)
const TWIN_R := 10.0 # m: "more like it" are counted this far round the thing
const TINT := Color(0.62, 1.0, 0.66)

var target: Node3D = null # the thing the key would turn us into
var target_id := -1
var far := false # it is out of reach: the key does nothing yet
var room := true # there is room here for its shape
var twins := 0 # how many more like it stand close to it
var others := 0 # more kinds the wheel can reach
var dots: Array = [] # [node, degrees off the crosshair, where on it (from its foot), within reach?]
var awake := 1.0 # 1 while the player is choosing; 0 once they sit still as something in the hunt

var _all: Array = [] # PickRank.list_all
var _wide: Array = [] # those within FAR
var _near: Array = [] # those within reach
var _t_all := 0.0
var _dot_queue: Array = []
var _dots_next: Array = []
var _t_look := 0.0
var _t_dots := 0.0
var _t_near := 0.0
var _t_room := 0.0
var _held: Node3D = null # picked with the wheel: stays until the view moves on
var _held_dir := Vector3.ZERO
var _held_at := Vector3.ZERO
var _ring: Array = [] # what the wheel goes through
var _ring_i := 0
var _mats: Array = []
var _lit: Node3D = null
var _pop := 1.0
var _still := 0.0
var _was_far := false
var _last_dir := Vector3.ZERO
@onready var _p: CharacterBody3D = get_parent()


## May this player choose a disguise right now?
func can_pick() -> bool:
	if not _p.alive or not _p.is_prop_now() or _p.careful: # (the wheel turns the prop then)
		return false
	var g: Node = _p._game()
	return g != null and (g.phase == PH.Phase.HIDING or g.phase == PH.Phase.HUNTING)


func _physics_process(delta: float) -> void:
	if not can_pick():
		if target != null or not dots.is_empty() or _lit != null:
			_clear()
		return
	var cam: Camera3D = _p.camera
	var dir := -cam.global_basis.z
	var moved: bool = dir.angle_to(_last_dir) > 0.0015 or _p.velocity.length() > 0.3
	_last_dir = dir
	_still = 0.0 if moved else _still + delta
	var rest: bool = _still > 4.0 and _p.current_form() > 0 and (_p.freezing or _p._game().phase == PH.Phase.HUNTING)
	awake = move_toward(awake, 0.0 if rest else 1.0, delta * (1.2 if rest else 6.0))
	_t_all -= delta
	_t_near -= delta
	_t_look -= delta
	_t_dots -= delta
	_t_room -= delta
	# one job a frame
	if _t_all <= 0.0:
		_t_all = ALL_EVERY
		_all = PickRank.list_all(_p.get_tree())
	elif _t_near <= 0.0:
		_t_near = NEAR_EVERY
		_find_near()
	elif _t_look <= 0.0:
		_t_look = LOOK_EVERY
		_look()
	elif target != null and _t_room <= 0.0:
		_find_room()
	else:
		_find_dots()
	_glow(delta)


## m from the camera, which hangs behind the prop.
func reach() -> float:
	return PH.DISGUISE_RANGE + _p.PROP_CAMERA_DISTANCE


func _eyes() -> Array[Vector3]:
	return [_p.camera.global_position, _p.head.global_position]


func _find_near() -> void:
	_wide = PickRank.near(_all, _p.camera.global_position, FAR)
	_near = PickRank.near(_wide, _p.camera.global_position, reach())


func _rank(cone: float, reach_m := reach()) -> Array:
	var depth: float = _p.camera.global_position.distance_to(_p.head.global_position)
	return PickRank.rank(_p.get_world_3d().direct_space_state, _p.camera.global_transform, _eyes(), _near if reach_m < FAR else _wide, cone,
		depth * 0.6, reach_m, [_p.get_rid()], target)


func _look() -> void:
	var list := _rank(PickRank.WHEEL_CONE)
	var pick: Node3D = null
	if _held != null:
		var turned := rad_to_deg((-_p.camera.global_basis.z).angle_to(_held_dir))
		var there := is_instance_valid(_held) and PickRank.seen(_p.get_world_3d().direct_space_state, _eyes(), _held,
			PropLibrary.size(PickRank.id_of(_held)) * 0.5, PH.LAYER_WORLD | PH.LAYER_SHOTS, [_p.get_rid()])
		if turned > 7.0 or _p.global_position.distance_to(_held_at) > 1.2 or not there:
			_held = null
		else:
			pick = _held
	if pick == null and not list.is_empty() and float(list[0][3]) <= PickRank.CONE:
		pick = list[0][0]
	far = false
	if pick == null:
		var away := _rank(FAR_CONE, FAR)
		if not away.is_empty():
			pick = away[0][0]
			far = true
	others = 0 if far else maxi(list.size() - 1, 0)
	if pick != target:
		target = pick
		target_id = PickRank.id_of(pick) if pick != null else -1
		_t_room = 0.0
		if pick != null:
			twins = _twins(pick, target_id)
	if far != _was_far:
		_was_far = far
		_t_room = 0.0


func _find_room() -> void:
	_t_room = 0.4
	if is_instance_valid(target):
		room = far or target_id == _p.current_form() or _p._find_free_spot(target_id, target.global_rotation.y) != null


## The wheel: the next kind of thing near the crosshair. One of each, the nearest first.
func step(by: int) -> void:
	if not can_pick():
		return
	if _held == null or _ring.is_empty():
		_ring = _rank(PickRank.WHEEL_CONE).map(func(e: Array) -> Node3D: return e[0])
		_ring_i = maxi(_ring.find(target), 0)
	_ring = _ring.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	if _ring.size() < 2:
		return
	_ring_i = posmod(_ring_i + by, _ring.size())
	_held = _ring[_ring_i]
	_held_dir = -_p.camera.global_basis.z
	_held_at = _p.global_position
	_still = 0.0
	_t_look = LOOK_EVERY
	_look()
	Sfx.play_ui(self, "ui_hover", -14.0)


## Make sure the pick is the one under the crosshair at this very moment (the key was pressed).
func refresh() -> void:
	if not can_pick():
		return
	_all = PickRank.list_all(_p.get_tree())
	_find_near()
	_look()
	if target != null:
		_find_room()


func _twins(n: Node3D, id: int) -> int:
	var c := 0
	for e: Array in _all:
		if e[1] == id and is_instance_valid(e[0]) and e[0] != n and (e[0] as Node3D).global_position.distance_to(n.global_position) < TWIN_R:
			c += 1
	return c


## Which things get a dot: a few are looked at each frame, and the whole set is shown once it is complete.
func _find_dots() -> void:
	if not Settings.pick_dots or _p.freezing:
		dots = []
		_dot_queue = []
		_dots_next = []
		return
	var eye: Vector3 = _p.camera.global_position
	if _dot_queue.is_empty():
		if _t_dots > 0.0:
			return
		_t_dots = DOTS_EVERY
		_dots_next = []
		_dot_queue = PickRank.around(_p.camera.global_transform, _wide, DOT_CONE, eye.distance_to(_p.head.global_position) * 0.6, FAR, DOTS_TRIED)
		return
	var eyes: Array[Vector3] = [eye] # (only what shows on the screen: no dot on a door frame, nor on our own back)
	var space := _p.get_world_3d().direct_space_state
	for i in DOT_TESTS:
		if _dot_queue.is_empty() or _dots_next.size() >= DOTS:
			break
		var q: Array = _dot_queue.pop_front()
		if not is_instance_valid(q[0][0]):
			continue
		var n: Node3D = q[0][0]
		var at := PickRank.seen_at(space, eyes, n, q[0][2], PH.LAYER_WORLD | PH.LAYER_SHOTS | PH.LAYER_PLAYERS, [])
		if at.is_finite():
			_dots_next.append([n, q[1], at - n.global_position, eye.distance_to(at) < reach()])
	if _dot_queue.is_empty() or _dots_next.size() >= DOTS:
		dots = _dots_next
		_dots_next = []
		_dot_queue = []


# ------------------------------------------------------------------ the outline

func _glow(delta: float) -> void:
	if target != _lit:
		_unlight()
		if target != null:
			if _mats.is_empty():
				_mats = Fx.outline_material()[1]
				_mats[0].set_shader_parameter("tint", TINT)
				_mats[1].set_shader_parameter("tint", TINT)
			_lit = target
			_pop = 0.0
			Fx.overlay(_lit, _mats[0])
	if _lit == null:
		return
	if not is_instance_valid(_lit):
		_lit = null
		return
	_pop = minf(_pop + delta * 6.0, 1.0)
	var high: float = get_viewport().get_visible_rect().size.y
	_mats[1].set_shader_parameter("pixels", (4.0 + 5.0 * (1.0 - _pop)) * high / 1080.0)
	_mats[0].set_shader_parameter("fade", (0.8 + 1.6 * (1.0 - _pop)) * awake)
	_mats[1].set_shader_parameter("fade", (0.95 if room and not far else 0.4) * awake)


func _unlight() -> void:
	if _lit != null and is_instance_valid(_lit):
		Fx.overlay(_lit, null)
	_lit = null


func _clear() -> void:
	_unlight()
	target = null
	target_id = -1
	_held = null
	_ring = []
	dots = []
	_dot_queue = []
	_t_all = 0.0
	others = 0
	far = false


func _exit_tree() -> void:
	_unlight()
