class_name DuelHud
extends Control
## What a Last Stand puts on the screen (1.29.0; LastStand has the rules): the countdown of the head start, the room
## the hunters are told with a mark on it, and for the sniper (and for who looks over their shoulder) how many hunters
## are left and when the next call comes.

const GOLD := Color(1.0, 0.78, 0.2)
const FIGHT_TIME := 1.1 # s the word stands there when the head start is over
const RING := 46.0

var game: Node

var _me: Node
var _count: Control # the ring with the seconds
var _count_text: Label
var _second := 0 # the number it shows
var _since := 1.0 # s since that changed
var _shake := 0.0 # somebody pulls the trigger already
var _slip: PanelContainer # hunters: "the sniper is in the LIBRARY"
var _slip_line: Label
var _slip_room: Label
var _pin: Control # hunters: the mark on that room
var _strip: PanelContainer # the sniper: hunters left, the next call
var _left: Label
var _note: Label
var _bar: Control
var _told_ms := -1 # the call this screen has shown already
var _left_was := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pin = _layer(_draw_pin)
	_count = _layer(_draw_count)
	_count_text = UiTheme.dymo_label("", 22, UiTheme.DYMO, Control.SIZE_SHRINK_CENTER)
	_count_text.visible = false
	add_child(_count_text)
	MomentCards._place(_count_text, 0.5, 0.7, 72.0)

	_slip = _panel()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	_slip.add_child(row)
	var chip := UiTheme.dymo_label("Radio", 18, UiTheme.RED)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	_slip_line = MomentCards._body(row, 22, UiTheme.INK)
	_slip_room = MomentCards._marker(row, 25, UiTheme.RED)

	_strip = _panel()
	var col := MomentCards._column(_strip, 1)
	_left = MomentCards._marker(col, 23, UiTheme.INK)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(190, 5)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	col.add_child(_bar)
	_note = MomentCards._body(col, 17, UiTheme.INK_SOFT)


func _layer(drawn: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(drawn)
	c.visible = false
	return c


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiTheme.tape_box(24, 5))
	p.visible = false
	add_child(p)
	MomentCards._place(p, 0.5, 0.0)
	p.grow_vertical = Control.GROW_DIRECTION_END
	return p


## Every frame, from the Hud. `under` = where the top bar ends, `busy` = something else has the screen.
func update(delta: float, me: Node, under: float, busy: bool) -> void:
	_me = me
	var duel: LastStand = game.duel
	var on: bool = game.phase == PH.Phase.HUNTING and game.last_stand_id != 0 and not busy
	var sniper := duel.sniper()
	_countdown(delta, duel, me, on)

	var told: bool = on and duel.call_shown()
	var hunting: bool = me.team == PH.Team.HUNTER
	_slip.visible = told and hunting
	_pin.visible = told and hunting
	if _slip.visible:
		_slip_line.text = "The sniper is near here:" if duel.call["area"] else "The sniper is in the"
		_slip_room.text = str(duel.call["where"]).to_upper()
		_slip.offset_top = under + 10.0
		_pin.queue_redraw()
		if _told_ms != int(duel.call["ms"]):
			_told_ms = int(duel.call["ms"])
			UiTheme.slap_in(_slip)

	# (through the sniper's eyes one sees what the sniper sees)
	_strip.visible = on and sniper != null and sniper.alive and not hunting and (sniper == me or not me.alive)
	if _strip.visible:
		_strip.offset_top = under + 10.0
		_hunters_left(duel)
		_next_call(duel, sniper == me, told)
	else:
		_left_was = -1


# ------------------------------------------------------------------ the head start

func _countdown(delta: float, duel: LastStand, me: Node, on: bool) -> void:
	var holding: bool = on and duel.holding()
	var word := (Time.get_ticks_msec() - duel.fight_ms) / 1000.0
	var fight: bool = on and not holding and word < FIGHT_TIME
	_count.visible = holding or fight
	_count_text.visible = holding
	if not _count.visible:
		_second = 0
		return
	_since += delta
	_shake = maxf(_shake - delta * 3.0, 0.0)
	if holding:
		var s := ceili(duel.hold)
		if s != _second:
			_second = s
			_since = 0.0
			if s <= 3:
				Sfx.play_ui(self, "tick", -4.0)
		if Time.get_ticks_msec() - duel.pressed_ms < 90 and _shake < 0.4:
			_shake = 1.0
		var say := "Head start"
		if me.alive and me.armed:
			say = "Get to a good spot!"
		elif me.alive and me.team == PH.Team.HUNTER:
			say = "Guns down - the sniper gets a head start"
		if _shake > 0.0 and me.alive:
			say = "Not yet! Find a good spot" if me.armed else "Not yet! Guns are down"
		_count_text.text = say.to_upper()
		_count_text.add_theme_stylebox_override("normal", _red_box() if _shake > 0.0 else _ink_box())
	_count.queue_redraw()


var _boxes: Array = []


func _ink_box() -> StyleBox:
	if _boxes.is_empty():
		_boxes = [UiTheme.dymo_box(10, 2), UiTheme.dymo_box(10, 2, UiTheme.RED)]
	return _boxes[0]


func _red_box() -> StyleBox:
	_ink_box()
	return _boxes[1]


func _draw_count() -> void:
	var duel: LastStand = game.duel
	var c := Vector2(_count.size.x * 0.5, _count.size.y * 0.7 + 10.0)
	var font := UiTheme.marker()
	if not duel.holding():
		var t := clampf((Time.get_ticks_msec() - duel.fight_ms) / 1000.0 / FIGHT_TIME, 0.0, 1.0)
		var pop := 1.0 + 0.9 * pow(1.0 - clampf(t / 0.14, 0.0, 1.0), 2.0)
		var fade := 1.0 - smoothstep(0.6, 1.0, t)
		_count.draw_set_transform(c, deg_to_rad(-3.0), Vector2.ONE * pop)
		_word(font, "FIGHT!", 84, Color(GOLD, fade), 18, Color(UiTheme.INK, fade))
		return
	var k := clampf(duel.hold / LastStand.head_start(), 0.0, 1.0)
	var pulse := 1.0 + 0.16 * pow(1.0 - clampf(_since / 0.22, 0.0, 1.0), 2.0)
	_count.draw_set_transform(c + Vector2(sin(_shake * 22.0) * 7.0 * _shake, 0.0), 0.0, Vector2.ONE * pulse)
	_count.draw_circle(Vector2(0, 3), RING + 5.0, Color(0, 0, 0, 0.28))
	_count.draw_circle(Vector2.ZERO, RING + 3.0, UiTheme.INK)
	_count.draw_circle(Vector2.ZERO, RING, UiTheme.PAPER)
	_count.draw_arc(Vector2.ZERO, RING - 7.0, 0.0, TAU, 64, Color(UiTheme.INK, 0.13), 8.0, true)
	_count.draw_arc(Vector2.ZERO, RING - 7.0, -PI * 0.5 - TAU * k, -PI * 0.5, 64, UiTheme.RED if _shake > 0.0 else GOLD.darkened(0.12), 8.0, true)
	_word(font, str(_second), 48, UiTheme.INK, 0, UiTheme.INK)


func _word(font: Font, text: String, px: int, color: Color, outline: int, around: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(-wide * 0.5, (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	if outline > 0:
		_count.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, around)
	_count.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


# ------------------------------------------------------------------ the room call

func _draw_pin() -> void:
	var cam := get_viewport().get_camera_3d()
	var duel: LastStand = game.duel
	if cam == null or duel.call.is_empty():
		return
	var age := (Time.get_ticks_msec() - int(duel.call["ms"])) / 1000.0
	var fade := clampf(age / 0.15, 0.0, 1.0) * clampf((PH.CALL_SHOWN - age) / 0.5, 0.0, 1.0)
	var at: Vector3 = duel.call["at"]
	var area: bool = duel.call["area"]
	var view := _pin.size
	var p := cam.unproject_position(at)
	var behind := cam.is_position_behind(at)
	if behind:
		p = view - p
	var room := Rect2(Vector2(90, 150), view - Vector2(180, 290))
	var out := behind or not room.has_point(p)
	var aim := p
	if out: # at the edge of the picture, with an arrow the way to turn
		var mid := view * 0.5
		var d := (p - mid) if (p - mid).length() > 1.0 else Vector2.DOWN
		if behind and absf(d.y) < absf(d.x):
			d.y = 0.0
		var k := minf((room.size.x * 0.5) / maxf(absf(d.x), 0.001), (room.size.y * 0.5) / maxf(absf(d.y), 0.001))
		p = room.get_center() + d * k
		p = p.clamp(room.position, room.end)
	var far := cam.global_position.distance_to(at)
	var text := "%s%d m" % ["about " if area else "", roundi(far)]
	# waves running outwards, like a radio's
	if not out:
		for i in 3:
			var t := fposmod(age * 0.7 + i / 3.0, 1.0)
			_pin.draw_arc(p, 10.0 + t * (54.0 if area else 34.0), 0.0, TAU, 48, Color(GOLD, (1.0 - t) * 0.75 * fade), 3.0, true)
		_pin.draw_circle(p, 8.0, Color(UiTheme.INK, fade))
		_pin.draw_circle(p, 5.5, Color(GOLD, fade))
	else:
		var way := (aim - p).normalized() if not behind else (p - view * 0.5).normalized()
		var side := way.orthogonal()
		var tip := p + way * 52.0
		_pin.draw_colored_polygon([tip + way * 5.0, tip - way * 19.0 + side * 17.0, tip - way * 19.0 - side * 17.0], Color(UiTheme.INK, fade))
		_pin.draw_colored_polygon([tip, tip - way * 15.0 + side * 12.0, tip - way * 15.0 - side * 12.0], Color(GOLD, fade))
	# the tag: name and distance
	var name_text := str(duel.call["where"]).to_upper()
	var font := UiTheme.marker()
	var body := UiTheme.body()
	var w := maxf(font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, body.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) + 22.0
	var box := Rect2(p + Vector2(-w * 0.5, -74.0 if not out else -26.0), Vector2(w, 52.0))
	box.position.x = clampf(box.position.x, 8.0, view.x - w - 8.0)
	_pin.draw_rect(box.grow(2.0), Color(UiTheme.INK, 0.9 * fade))
	_pin.draw_rect(box, Color(UiTheme.TAPE, 0.97 * fade))
	_centred(font, name_text, box, 22.0, 20, Color(UiTheme.RED, fade))
	_centred(body, text, box, 44.0, 20, Color(UiTheme.INK, fade))


func _centred(font: Font, text: String, box: Rect2, down: float, px: int, color: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_pin.draw_string(font, box.position + Vector2((box.size.x - wide) * 0.5, down), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


# ------------------------------------------------------------------ the sniper

## Second lives and hunters on their way back are said, not hidden: the sniper must know whether the fight is won.
func _hunters_left(duel: LastStand) -> void:
	var n := 0
	for p in game.all_players():
		if p.alive and p.team == PH.Team.HUNTER:
			n += 1
	var text := "Hunters left: %d" % n
	if duel.coming > 0:
		text += "  (%s coming back)" % ("1" if n > 0 or duel.coming > 1 else "one")
	elif duel.spare > 0:
		text += "  (comes back once)"
	_left.text = text
	if n + duel.coming != _left_was:
		if _left_was >= 0:
			_left.pivot_offset = _left.size * 0.5
			var tw := _left.create_tween()
			_left.scale = Vector2(1.25, 1.25)
			tw.tween_property(_left, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_left_was = n + duel.coming
		print("[PH] %s: HUD hunters left: %d%s" % [Net.local_name, n, " (+%d coming)" % duel.coming if duel.coming > 0 else (" (a second life left)" if duel.spare > 0 else "")])


func _next_call(duel: LastStand, mine: bool, told: bool) -> void:
	var due := duel.call_at > 0 and not duel.holding()
	_bar.visible = due or told
	_note.visible = due or told
	if told:
		_note.text = "They know %s: %s" % ["your room" if mine else "the room", duel.call["where"]] if not duel.call["area"] \
			else "They know about where %s" % ("you are" if mine else "the sniper is")
		_note.add_theme_color_override("font_color", UiTheme.RED)
	elif due:
		_note.text = "Quiet: they hear %s room in %d s" % ["your" if mine else "the", maxi(ceili(_call_in(duel)), 0)]
		_note.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	if _bar.visible:
		_bar.queue_redraw()


static func _call_in(duel: LastStand) -> float:
	return (duel.call_at - Time.get_ticks_msec()) / 1000.0


func _draw_bar() -> void:
	var duel: LastStand = game.duel
	var k := clampf(_call_in(duel) / PH.CALL_QUIET, 0.0, 1.0)
	_bar.draw_rect(Rect2(Vector2.ZERO, _bar.size), Color(UiTheme.INK, 0.15))
	_bar.draw_rect(Rect2(Vector2.ZERO, Vector2(_bar.size.x * k, _bar.size.y)), Color(UiTheme.INK, 0.6) if k > 0.25 else UiTheme.RED)
