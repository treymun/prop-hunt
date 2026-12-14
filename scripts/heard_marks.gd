class_name HeardMarks
extends Control
## Hunters: a "?" that floats up outside the picture gets an arrow at the edge that points to it, for as long as the
## "?" lives (1.29.0). Every "?" comes through Mischief.mark, whatever made it: a prop's own taunt, a forced one, the
## answer to a whistle, a thrown voice. So the arrow cannot tell them apart either. Farther off than PH.EAR_RANGE there is
## only the sound, as before.

const EDGE := Vector2(74.0, 96.0) # px from the sides, and from the top and bottom

var game: Node
var _marks: Array = [] # [where, msec it came, s it lives, big]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func heard(at: Vector3, time: float, big: bool) -> void:
	var me: Node = game.local_player()
	if me == null or not me.alive or me.team != PH.Team.HUNTER or me.camera.global_position.distance_to(at) > PH.EAR_RANGE:
		return
	_marks.append([at, Time.get_ticks_msec(), time, big])
	if _edge(me.camera, at) != Vector2.INF:
		print("[PH] %s: an arrow points to a taunt out of sight" % Net.local_name)


func _process(_delta: float) -> void:
	if _marks.is_empty():
		return
	var now := Time.get_ticks_msec()
	_marks = _marks.filter(func(m: Array) -> bool: return now - m[1] < m[2] * 1000.0)
	if game.phase != PH.Phase.HUNTING:
		_marks.clear()
	queue_redraw()


## The place at the edge of the picture that is nearest to it, or INF when it is in the picture.
func _edge(cam: Camera3D, at: Vector3) -> Vector2:
	var vp := get_viewport_rect().size
	var behind := cam.is_position_behind(at)
	var p := cam.unproject_position(at)
	if not behind and Rect2(Vector2.ZERO, vp).grow(-12.0).has_point(p):
		return Vector2.INF
	var local := cam.global_transform.affine_inverse() * at # which way to turn, also for what is right behind us
	var way := Vector2(local.x, -local.y)
	if behind:
		way = Vector2(signf(local.x) if local.x != 0.0 else 1.0, clampf(-local.y / maxf(Vector2(local.x, local.z).length(), 0.1), -0.5, 0.5))
	var mid := vp * 0.5
	var room := mid - EDGE
	way = way.normalized() if way.length() > 0.001 else Vector2.RIGHT
	return mid + way * minf(room.x / maxf(absf(way.x), 0.001), room.y / maxf(absf(way.y), 0.001))


func _draw() -> void:
	var me: Node = game.local_player()
	if me == null or not me.alive or me.team != PH.Team.HUNTER:
		return
	var font := UiTheme.marker()
	for m: Array in _marks:
		var p := _edge(me.camera, m[0])
		if p == Vector2.INF:
			continue
		var t: float = (Time.get_ticks_msec() - m[1]) / 1000.0
		var fade := clampf((m[2] - t) / (m[2] * 0.6), 0.0, 1.0)
		var pop := 1.0 + 0.5 * exp(-t * 11.0)
		var way := (p - size * 0.5).normalized()
		var side := way.orthogonal()
		var c := Color(1.0, 0.85, 0.2, fade)
		var ink := Color(0.08, 0.07, 0.06, fade * 0.9)
		var tip := p + way * (40.0 + 5.0 * absf(sin(t * 5.0)))
		var arrow := PackedVector2Array([tip, tip - way * 21.0 + side * 14.0 * pop, tip - way * 15.0, tip - way * 21.0 - side * 14.0 * pop])
		draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0], arrow[1]]), ink, 7.0, true)
		draw_colored_polygon(arrow, c)
		var text := "?!" if m[3] else "?"
		var px := int(40.0 * pop)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var at := p - Vector2(w.x * 0.5, -px * 0.36)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 9, ink)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
