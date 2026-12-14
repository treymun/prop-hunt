class_name FuseStrip
extends Control
## The burning fuse of a quiet prop (1.29.0; TauntClock has the rules): a cord that burns down towards a small
## firecracker, how long is left and what puts it out. Only ever on the screen of the prop it is about.

const WIDTH := 372.0
const TALL := 78.0
const CORD_FROM := Vector2(84, 17) # the cracker's end of it
const CORD_LONG := 262.0
const OVER_TIME := 0.9 # s the end of it can be seen

var game: Node

var _panel: PanelContainer
var _line: Label
var _keys: Label
var _art: Control
var _bits: Array = [] # sparks and smoke: [position, velocity, age, life, kind]
var _spit := 0.0
var _t := 0.0
var _fizz: AudioStreamPlayer
var _over := false # the end of it is shown
var _bang := false
var _second := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, TALL)
	pivot_offset = size * 0.5
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UiTheme.tape_box(20, 4))
	_panel.position = Vector2(0, 22)
	_panel.size = Vector2(WIDTH, TALL - 22.0)
	add_child(_panel)
	var col := MomentCards._column(_panel, -3)
	_line = MomentCards._marker(col, 23, UiTheme.INK)
	_keys = MomentCards._body(col, 17, UiTheme.INK)
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)
	visible = false


## Every frame, from the Hud. `hide` = something else has the screen.
func update(delta: float, me: Node, hide: bool) -> void:
	var clock: TauntClock = game.clock
	var left := clock.fuse_left()
	var mine: bool = me.alive and me.is_prop_now()
	var burns: bool = left >= 0.0 and mine
	_sound(burns, left)
	if not burns and not (mine and clock.fuse_over() < OVER_TIME and game.phase == PH.Phase.HUNTING):
		visible = false
		_bits.clear()
		_over = false
		return
	if not visible and not hide:
		UiTheme.slap_in(self)
	visible = not hide
	_t += delta
	var second := ceili(left)
	if burns:
		_over = false
		modulate.a = 1.0
		_line.text = "You'll be heard in %d" % maxi(second, 1)
		_line.label_settings.font_color = UiTheme.RED if left < 3.5 else UiTheme.INK
		_keys.text = "%s: choose your own (+%d to +%d)" % [Net.key_text("taunt"), PH.TAUNT_TIERS[0]["points"], PH.TAUNT_TIERS[-1]["points"]]
		if second != _second and left < 3.5:
			_art.scale = Vector2.ONE * 1.05
	elif not _over:
		_over = true
		_bang = clock.went_off()
		_line.text = "You were heard" if _bang else "Fuse out"
		_line.label_settings.font_color = UiTheme.RED if _bang else UiTheme.GREEN
		_keys.text = "Next time pick your own taunt: it pays" if _bang else "You're quiet again"
		for i in 16: # a small bang, or a puff
			var a := randf() * TAU
			var v := Vector2.from_angle(a) * randf_range(30.0, 150.0 if _bang else 34.0)
			_bits.append([_cracker_mid() if _bang else _tip, v, 0.0, randf_range(0.3, 0.8), 0 if _bang else 1])
	_second = second
	_art.scale = _art.scale.lerp(Vector2.ONE, 1.0 - exp(-delta * 10.0))
	if not burns:
		modulate.a = clampf((OVER_TIME - clock.fuse_over()) / 0.3, 0.0, 1.0)
	_step_bits(delta, burns)
	_art.queue_redraw()


func _sound(burns: bool, left: float) -> void:
	if burns and _fizz == null:
		_fizz = Sfx.play_ui(self, "fuse_loop", PH.FUSE_DB)
	elif not burns and _fizz != null:
		if is_instance_valid(_fizz):
			_fizz.queue_free()
		_fizz = null
		if game.clock.fuse_over() < 0.5 and not game.clock.went_off():
			Sfx.play_ui(self, "fuse_out", PH.FUSE_DB + 4.0)
	if _fizz != null and is_instance_valid(_fizz):
		_fizz.volume_db = PH.FUSE_DB + lerpf(4.0, 0.0, clampf(left / 5.0, 0.0, 1.0))


var _tip := Vector2.ZERO # where it burns


func _cracker_mid() -> Vector2:
	return CORD_FROM + Vector2(-26, 8)


func _cord(part: float) -> Vector2:
	return CORD_FROM + Vector2(CORD_LONG * part, sin(part * 9.5) * 5.0 * (1.0 - part * 0.3) + part * 3.0)


func _step_bits(delta: float, burns: bool) -> void:
	_tip = _cord(game.clock.fuse_part()) if burns else _tip
	if burns:
		_spit -= delta
		while _spit <= 0.0:
			_spit += 0.016
			_bits.append([_tip, Vector2.from_angle(randf_range(-2.6, 0.9)) * randf_range(30.0, 120.0), 0.0, randf_range(0.12, 0.34), 0])
			if randf() < 0.22:
				_bits.append([_tip + Vector2(0, -3), Vector2(randf_range(-5, 9), randf_range(-26, -14)), 0.0, randf_range(0.7, 1.2), 1])
	for b: Array in _bits:
		b[2] += delta
		b[0] += b[1] * delta
		if b[4] == 0:
			b[1] += Vector2(0, 190.0) * delta
		else:
			b[1] *= exp(-delta * 1.4)
	_bits = _bits.filter(func(b: Array) -> bool: return b[2] < b[3])


func _draw_art() -> void:
	var burns: bool = game.clock.fuse_left() >= 0.0
	var part: float = game.clock.fuse_part() if burns else 0.0
	# the burnt rest of the cord: a thin line of ash
	var ash := PackedVector2Array()
	for i in 25:
		ash.append(_cord(lerpf(part, 1.0, i / 24.0)))
	_art.draw_polyline(ash, Color(0.1, 0.09, 0.08, 0.35), 2.0, true)
	# the cord: twisted, two colours, a shadow under it
	var n := maxi(int(64.0 * part), 1)
	var cord := PackedVector2Array()
	for i in n + 1:
		cord.append(_cord(part * i / n))
	if burns:
		var under := PackedVector2Array()
		for q in cord:
			under.append(q + Vector2(1.5, 2.5))
		_art.draw_polyline(under, Color(0, 0, 0, 0.3), 5.5, true)
		_art.draw_polyline(cord, Color(0.24, 0.19, 0.14), 6.5, true)
		_art.draw_polyline(cord, Color(0.71, 0.58, 0.4), 4.5, true)
		for i in range(0, n, 2):
			var q := cord[i]
			_art.draw_line(q + Vector2(-1.2, 2.2), q + Vector2(1.6, -2.2), Color(0.42, 0.31, 0.2), 1.6, true)
	_draw_cracker()
	for b: Array in _bits: # smoke first, sparks over it
		if b[4] == 1:
			var k: float = b[2] / b[3]
			_art.draw_circle(b[0], 3.0 + k * 9.0, Color(0.62, 0.6, 0.57, 0.3 * (1.0 - k)), true, -1.0, true)
	if burns:
		var flick := 0.85 + 0.15 * sin(_t * 43.0) * sin(_t * 29.0)
		_art.draw_circle(_tip, 15.0 * flick, Color(1.0, 0.5, 0.1, 0.16), true, -1.0, true)
		_art.draw_circle(_tip, 8.5 * flick, Color(1.0, 0.65, 0.2, 0.45), true, -1.0, true)
		_art.draw_circle(_tip, 4.4 * flick, Color(1.0, 0.93, 0.72), true, -1.0, true)
	for b: Array in _bits:
		if b[4] == 0:
			var k: float = b[2] / b[3]
			var c := Color(1.0, 0.95, 0.7).lerp(Color(1.0, 0.36, 0.08), k)
			c.a = 1.0 - k * k
			_art.draw_line(b[0], b[0] - (b[1] as Vector2) * 0.045, c, 2.4, true)


## A red paper tube with a dark cap, a little askew, with the light on its upper side.
func _draw_cracker() -> void:
	if _over and _bang:
		return
	_art.draw_set_transform(_cracker_mid(), -0.2, _art.scale)
	var r := Rect2(-25, -9.5, 47, 19)
	_art.draw_rect(Rect2(r.position + Vector2(2, 4), r.size), Color(0, 0, 0, 0.28))
	var rows := 10
	for i in rows: # round: bright above the middle, dark below
		var v := (i + 0.5) / rows
		var shade := 0.55 + 0.6 * exp(-pow((v - 0.3) / 0.26, 2.0)) - 0.25 * v
		_art.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * i / rows, r.size.x, r.size.y / rows + 0.6), Color(0.82, 0.15, 0.11) * Color(shade, shade, shade))
	for x: float in [-22.0, 15.0]:
		_art.draw_rect(Rect2(x, r.position.y, 4.0, r.size.y), Color(0.96, 0.8, 0.36, 0.9))
	_art.draw_rect(Rect2(21.0, -7.5, 4.0, 15.0), Color(0.2, 0.16, 0.13))
	_art.draw_rect(r, Color(0.16, 0.05, 0.04), false, 1.6, true)
	_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
