class_name Reticle
extends Control
## The crosshair, drawn (1.26.0: before that a "+" in the label font and an "X" for a hit). It shows what is
## true: the AK's four lines stand where its spread ends, the shotgun's ring is as wide as its pellets fly.
## A hit draws four strokes that spring outwards; a find draws them red with a ring; a fake prop orange.

const OUTLINE := Color(0, 0, 0, 0.62)
const HIT_TIME := 0.34
const KILL_TIME := 0.85

var on := false # the aim itself (hits are drawn either way: through the scope too)
var ghost := false # (1.32.0) a found prop flying its own camera: a soft dot shows what a haunt would hit
var color := Color.WHITE
var big := 1.0 # the player's size setting
var player: Node = null
var wide := -1.0 # degrees: how far the player's shots go now, if it is somebody we look through (-1 = ask the player)
var demo := -1 # the settings page: 0 shows the AK's, 1 the shotgun's, firing now and then

var _gap := 12.0 # pixels, eased
var _solid := 1.0 # the lines fade while the gun is not pointing there
var _hit := -1.0 # seconds since the last one
var _hit_kind := ""
var _hits := 0.0 # hits close together make the strokes jump further
var _reload := -1.0
var _takes := PH.AK_RELOAD_TIME
var _drawn := false
var _demo_t := 0.0
var _bloom := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func hit(kind: String) -> void:
	if kind != "kill" and _hit_kind == "kill" and _hit >= 0.0 and _hit < 0.4:
		return # the shot that found them says so already
	_hits = minf(_hits + 1.0, 4.0)
	_hit = 0.0
	_hit_kind = kind


func _process(delta: float) -> void:
	_hits = maxf(_hits - delta * 4.0, 0.0)
	if _hit >= 0.0:
		_hit += delta
		if _hit > (KILL_TIME if _hit_kind == "kill" else HIT_TIME):
			_hit = -1.0
	if demo >= 0:
		if is_visible_in_tree():
			_show_off(delta)
		return
	var p := player
	if on and p != null and is_instance_valid(p) and p.camera != null:
		var fight: bool = p.gunning()
		var want := 5.0 * big + _px(wide if wide >= 0.0 else p.spread_deg() if p.weapon == 0 or p.armed or fight else PH.SHOTGUN_SPREAD_DEG, p.camera.fov)
		_gap = lerpf(_gap, want, 1.0 - exp(-delta * 30.0))
		var fast: bool = Vector2(p.velocity.x, p.velocity.z).length() > 7.0 and p._since_shot > 0.45
		if fight and p.gunner != null:
			fast = p.gunner.sprinting
		_takes = PH.AK_RELOAD_TIME if not fight else p.reload_takes() * (1.0 if not Arsenal.by_shell(p.weapon) else float(maxi(p.mag_full(p.weapon) - p.mag_of(p.weapon), 1)))
		_solid = lerpf(_solid, 0.0 if p.reloading else (0.35 if fast else 1.0), 1.0 - exp(-delta * 12.0))
		_reload = minf(_reload + delta, _takes) if p.reloading and _reload >= 0.0 else (0.0 if p.reloading else -1.0)
	var busy := on or ghost or _hit >= 0.0
	if busy or _drawn: # (once more after the last: a clean screen)
		queue_redraw()
	_drawn = busy


## A short burst every few seconds, at the size it has in the game.
func _show_off(delta: float) -> void:
	var was := _demo_t
	_demo_t = fmod(_demo_t + delta, 3.2)
	var shots: Array = [1.0] if demo == 1 else [0.8, 0.92, 1.04, 1.16, 1.28, 1.4]
	for i in shots.size():
		if was < float(shots[i]) and _demo_t >= float(shots[i]):
			_bloom += 0.4
			if i == shots.size() - 1:
				hit("kill")
			elif i % 2 == 1:
				hit("hit")
	_bloom = lerpf(_bloom, 0.0, 1.0 - exp(-delta * 4.0))
	_gap = 5.0 * big + _px(PH.SHOTGUN_SPREAD_DEG if demo == 1 else 0.5 + _bloom, Settings.fov)
	queue_redraw()


func _px(deg: float, fov: float) -> float:
	var high := get_viewport_rect().size.y if demo >= 0 else size.y
	return tan(deg_to_rad(deg)) / tan(deg_to_rad(fov * 0.5)) * high * 0.5


func _bar(a: Vector2, b: Vector2, w: float, c: Color, alpha: float) -> void:
	var d := (b - a).normalized()
	draw_line(a - d, b + d, Color(OUTLINE, OUTLINE.a * alpha), w + 2.0)
	draw_line(a, b, Color(c, alpha), w)


func _draw() -> void:
	var c := (size * 0.5).round()
	var p := player
	var there: bool = on and p != null and is_instance_valid(p)
	if ghost and not there and demo < 0:
		draw_circle(c, 3.4 * maxf(big, 0.8), Color(OUTLINE, 0.35))
		draw_circle(c, 2.2 * maxf(big, 0.8), Color(0.8, 0.95, 1.0, 0.75))
	if there or demo >= 0:
		var armed: bool = there and p.armed
		var w := 2.0 if big < 1.4 else 3.0
		draw_circle(c, 2.2 * maxf(big, 0.8), OUTLINE)
		draw_circle(c, 1.4 * maxf(big, 0.8), color)
		if _solid > 0.02:
			if demo == 1 or (there and Arsenal.pellets(p.weapon) > 1 and not armed):
				for i in 4: # the ring the pellets stay in
					var t := i * PI * 0.5 + PI * 0.25
					draw_arc(c, _gap, t - 0.42, t + 0.42, 18, Color(OUTLINE, OUTLINE.a * _solid), w + 2.0, true)
					draw_arc(c, _gap, t - 0.40, t + 0.40, 18, Color(color, _solid), w, true)
			else:
				var l := (9.0 if not armed else 13.0) * big # (the rifle's cone is wide: short ticks got lost in the room)
				for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					_bar(c + d * _gap, c + d * (_gap + l), w + (1.0 if armed else 0.0), color, _solid)
		if _reload >= 0.0:
			var k := clampf(_reload / maxf(_takes, 0.1), 0.0, 1.0)
			draw_arc(c, 17.0 * big, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(0, 0, 0, 0.35), 5.0, true)
			draw_arc(c, 17.0 * big, -PI * 0.5, -PI * 0.5 + TAU * k, 40, color, 3.0, true)
	if _hit < 0.0:
		return
	var kill := _hit_kind == "kill"
	var time := KILL_TIME if kill else HIT_TIME
	var t := _hit / time
	var fade := 1.0 - smoothstep(0.45, 1.0, t)
	var pop := 1.0 - pow(1.0 - clampf(_hit / 0.09, 0.0, 1.0), 3.0)
	var ink := Color(1.0, 0.26, 0.2) if kill else (Color(1.0, 0.6, 0.15) if _hit_kind == "fake" else (Color(1.0, 0.86, 0.25) if _hit_kind == "head" else Color.WHITE))
	var from := (8.0 + 4.0 * pop + _hits * 1.2 * (1.0 - t)) * maxf(big, 0.8)
	var length := (15.0 if kill else 10.0) * maxf(big, 0.8)
	for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_bar(c + d.normalized() * from, c + d.normalized() * (from + length), 3.0 if kill else 2.0, ink, fade)
	if kill:
		draw_arc(c, 16.0 + 22.0 * (1.0 - pow(1.0 - t, 3.0)), 0, TAU, 48, Color(ink, fade * 0.55), 2.0, true)
