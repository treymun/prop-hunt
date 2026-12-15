class_name MomentCards
extends Control
## The HUD side of the staged moments (1.22.0; timing and cameras are in round_moments.gd): the round
## headline, the strip naming the hiding place on screen, "found by", LAST STAND, the hunters' waiting
## board with photos of the map, the map vote with pictures, and the MVP's photo on the results board.
## Same look as the rest of the UI: cardboard, paper, tape and marker pen.

## Over the 3D picture, under every card: greys the world out and brings it back behind a ring.
const VEIL_SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grey = 0.0; // how much colour is gone
uniform float wave = -1.0; // inside this radius the colours are back
uniform float gold = 0.0; // brightness of the ring at its edge
uniform float edge = 0.0; // dark corners
uniform float dark = 0.0; // a cut
uniform float aspect = 1.78;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float d = length((SCREEN_UV - 0.5) * vec2(aspect, 1.0));
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 duo = mix(vec3(0.07, 0.045, 0.02), vec3(1.0, 0.91, 0.68), smoothstep(0.0, 0.95, l));
	c = mix(c, duo, grey * smoothstep(wave - 0.12, wave + 0.05, d));
	float rim = (d - wave) * 9.0;
	c += gold * vec3(1.0, 0.7, 0.2) * exp(-rim * rim);
	c *= 1.0 - edge * smoothstep(0.35, 1.05, d);
	COLOR = vec4(mix(c, vec3(0.07, 0.05, 0.03), dark), 1.0);
}
"""

const WAIT_PHOTO := 6.0 # s each photo of the map stays on the waiting board

var game: Node
var moments: RoundMoments

var _veil: ColorRect
var _veil_mat: ShaderMaterial
var _first := 4 # pictures: the veil is drawn once while it changes nothing, so the Last Stand does not wait for it
var _grey := 0.0
var _wave := -1.0
var _gold := 0.0
var _edge := 0.0
var _edge_want := 0.0
var _bars: Array[ColorRect] = []
var _bar := 0.0

var _head: PanelContainer
var _head_text: Label
var _head_sub: Label
var _head_line: TextureRect
var _head_rounds: Control
var _strip: PanelContainer
var _strip_tag: Label
var _strip_name: Label
var _strip_line: Label
var _strip_spot: Array = []
var _found: PanelContainer
var _found_name: Label
var _found_with: Label
var _stand: Control
var _stand_text: Label
var _stand_sub: Label
var _stand_tween: Tween
var _shown := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VEIL_SHADER
	_veil_mat.shader = sh
	_veil.material = _veil_mat
	_veil.visible = false
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color(0.05, 0.035, 0.02)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.visible = false
		add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		_bars.append(b)

	_head = _card("kraft", 64, 18)
	_place(_head, 0.5, 0.3)
	_head.set_meta("rest_rotation", deg_to_rad(-1.8))
	var hc := _column(_head, 0)
	_head_text = _marker(hc, 88, UiTheme.RED)
	_head_line = UiTheme.scribble(420, UiTheme.INK, 16)
	_head_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hc.add_child(_head_line)
	_head_sub = _body(hc, 26, UiTheme.INK)
	_head_rounds = Control.new() # after a Last Stand: the rifle's five rounds
	_head_rounds.custom_minimum_size = Vector2(PH.SNIPER_AMMO * 26.0 + 4.0, 46)
	_head_rounds.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_head_rounds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_rounds.draw.connect(_draw_rounds)
	hc.add_child(_head_rounds)

	_strip = _card("paper_tape", 44, 14)
	_place(_strip, 0.5, 1.0, -46.0)
	var sc := _column(_strip, 2)
	_strip_tag = UiTheme.dymo_label("Best hiding place", 19, UiTheme.GREEN, Control.SIZE_SHRINK_CENTER)
	sc.add_child(_strip_tag)
	_strip_name = _marker(sc, 40, UiTheme.INK)
	_strip_line = _body(sc, 22, UiTheme.INK_SOFT)

	_found = _card("paper_tape", 54, 14)
	_place(_found, 0.5, 1.0, -60.0)
	_found.set_meta("rest_rotation", deg_to_rad(-1.2))
	var fc := _column(_found, 2)
	_found_name = _marker(fc, 52, UiTheme.RED)
	_found_with = UiTheme.dymo_label("", 20, UiTheme.DYMO, Control.SIZE_SHRINK_CENTER)
	fc.add_child(_found_with)

	_stand = Control.new()
	_stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stand.visible = false
	add_child(_stand)
	_stand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stand_text = Label.new()
	_stand_text.text = "LAST STAND"
	_stand_text.label_settings = UiTheme.marker_settings(132, Color(1.0, 0.8, 0.2), 22, UiTheme.INK)
	_stand_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stand_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stand_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stand.add_child(_stand_text)
	_stand_text.anchor_left = 0.5
	_stand_text.anchor_right = 0.5
	_stand_text.anchor_top = 0.27
	_stand_text.anchor_bottom = 0.27
	_stand_text.offset_left = -620
	_stand_text.offset_right = 620
	_stand_text.offset_top = -95
	_stand_text.offset_bottom = 95
	_stand_text.pivot_offset = Vector2(620, 95)
	_stand_sub = UiTheme.dymo_label("", 27, UiTheme.RED, Control.SIZE_SHRINK_CENTER)
	_stand.add_child(_stand_sub)
	_place(_stand_sub, 0.5, 0.27, 112.0)


# ------------------------------------------------------------------ building blocks

func _card(kind: String, pad_x: int, pad_y: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiTheme.card(kind, false, pad_x, pad_y))
	p.visible = false
	add_child(p)
	return p


## Centred on a point of the screen (a bottom anchor grows upwards).
static func _place(c: Control, ax: float, ay: float, dy := 0.0) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = dy
	c.offset_bottom = dy
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay >= 1.0 else Control.GROW_DIRECTION_BOTH


static func _column(p: Control, gap: int) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_constant_override("separation", gap)
	p.add_child(c)
	return c


static func _marker(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.label_settings = UiTheme.marker_settings(size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func _body(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Paper bits raining from a box around `at` (its half size `half`).
static func confetti(root: Node3D, at: Vector3, half: Vector3) -> void:
	for i in 4:
		var bits := CPUParticles3D.new()
		bits.amount = 14
		bits.lifetime = 4.5
		bits.preprocess = 4.0
		var q := QuadMesh.new()
		q.size = Vector2(0.085, 0.05)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = [UiTheme.RED, UiTheme.FLUORO, UiTheme.PAPER, UiTheme.GREEN][i]
		q.material = m
		bits.mesh = q
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		bits.emission_box_extents = half
		bits.position = at
		bits.direction = Vector3.DOWN
		bits.spread = 25.0
		bits.initial_velocity_min = 0.3
		bits.initial_velocity_max = 0.7
		bits.gravity = Vector3(0, -0.25, 0)
		bits.particle_flag_rotate_y = true
		bits.angular_velocity_min = -220.0
		bits.angular_velocity_max = 220.0
		bits.angle_max = 360.0
		root.add_child(bits)


## Show or hide a card; it slaps onto the table when it appears.
func _up(c: Control, on: bool, sound := true) -> void:
	c.visible = on
	if on and not _shown.get(c, false):
		c.rotation = float(c.get_meta("rest_rotation", 0.0))
		UiTheme.slap_in(c)
		if sound:
			Sfx.play_ui(self, "ui_card", -3.0)
	_shown[c] = on


# ------------------------------------------------------------------ every frame

## `dying` = the kill camera is on. Returns true while the everyday panels should stay away.
func update(delta: float, dying: bool, board_up: bool, result: String) -> bool:
	var run := moments.running()
	_up(_head, run and moments.show_headline() and not board_up)
	if _head.visible and _head_sub.text == "" or (run and not _shown.get("headed", false)):
		_headline(result)
	_shown["headed"] = run
	_up(_strip, run and moments.show_caption() and not board_up, false)
	var film := moments.play_card()
	if not film.is_empty() and _stand.visible: # a Last Stand that was over at once
		if _stand_tween:
			_stand_tween.kill()
		_stand.visible = false
		_grey = 0.0
		_gold = 0.0
	var spot: Array = film if not film.is_empty() else (moments.caption_spot() if moments.winners().is_empty() else [moments.winners()])
	if _strip.visible and spot != _strip_spot:
		_strip_spot = spot
		if not film.is_empty():
			_strip_tag.text = "PLAY OF THE ROUND"
			_strip_tag.add_theme_stylebox_override("normal", UiTheme.dymo_box(10, 2, UiTheme.RED))
			_strip_name.text = str(film[0])
			_strip_line.text = str(film[1])
		elif moments.winners().is_empty():
			_name_place(spot, moments.caption_is_best())
		else:
			_name_winners(moments.winners(), result)
		UiTheme.slap_in(_strip)
	if not run:
		_strip_spot = []
	_up(_found, dying and not board_up)
	_bar = move_toward(_bar, moments.letterbox(), delta * 3.0)
	for i in 2:
		_bars[i].visible = _bar > 0.0
		var h := 58.0 * smoothstep(0.0, 1.0, _bar)
		if i == 0:
			_bars[i].offset_bottom = h
		else:
			_bars[i].offset_top = -h
	_edge_want = 0.55 if run or dying else 0.0
	_edge = move_toward(_edge, _edge_want, delta * 2.0)
	_set_veil()
	return run or dying


func _set_veil() -> void:
	var dark := moments.dark()
	_first -= 1
	_veil.visible = _first > 0 or _grey > 0.001 or _gold > 0.001 or _edge > 0.001 or dark > 0.001
	if not _veil.visible:
		return
	_veil_mat.set_shader_parameter("grey", _grey)
	_veil_mat.set_shader_parameter("wave", _wave)
	_veil_mat.set_shader_parameter("gold", _gold)
	_veil_mat.set_shader_parameter("edge", _edge)
	_veil_mat.set_shader_parameter("dark", dark)
	_veil_mat.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))


func _headline(result: String) -> void:
	var low := result.to_lower()
	_head_text.label_settings.font_color = UiTheme.INK
	_head_text.text = "Round over"
	if low.contains("hunters win"):
		_head_text.text = "Hunters win!"
		_head_text.label_settings.font_color = UiTheme.RED
	elif low.contains("props win") or low.contains("props survived"):
		_head_text.text = "Props win!"
		_head_text.label_settings.font_color = UiTheme.GREEN
	elif low.contains("void"):
		_head_text.text = "Round void"
	_head_sub.text = result.replace(" - hunters win!", ".").replace(" - props win!", ".").replace("Round void - ", "")
	var duel: Dictionary = game.duel.result
	_head_rounds.visible = not duel.is_empty()
	_place(_head, 0.5, 0.3 if duel.is_empty() else 0.19) # (the one who fell last is in the middle of the picture)
	if duel.is_empty():
		return
	var says := LastStand.headline(duel, game.local_player())
	_head_text.text = says[0]
	if game.local_player() != null and int(duel["id"]) == game.local_player().peer_id and int(duel["won"]) == PH.Team.PROP:
		_head_text.label_settings.font_color = UiTheme.GREEN
	_head_sub.text = says[1]
	_head_rounds.custom_minimum_size.x = int(duel.get("of", PH.SNIPER_AMMO)) * 26.0 + 4.0 # (more rounds against many hunters)
	_head_rounds.queue_redraw()
	var me: Node = game.local_player()
	var won: bool = me != null and me.team == int(duel["won"])
	_wave = -0.2 # gold runs over the winners' screens, the colour drains out of the others'
	_gold = 0.9 if won else 0.0
	_grey = 0.0 if won else 0.85
	if _stand_tween:
		_stand_tween.kill()
	_stand.visible = false
	_stand_tween = create_tween()
	if won:
		_stand_tween.tween_property(self, "_wave", 1.25, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_stand_tween.parallel().tween_property(self, "_gold", 0.0, 0.5).set_delay(0.5)
	else:
		_stand_tween.tween_interval(0.9)
		_stand_tween.tween_property(self, "_wave", 1.25, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_stand_tween.tween_property(self, "_grey", 0.0, 0.05)


## The five rounds of the rifle: brass = never fired, an empty case = missed, a red one = hit a hunter.
func _draw_rounds() -> void:
	var fired: Array = game.duel.result.get("rounds", [])
	var c := _head_rounds
	for i in int(game.duel.result.get("of", PH.SNIPER_AMMO)):
		var x := 15.0 + i * 26.0
		var hit: bool = i < fired.size() and int(fired[i]) != LastStand.MISS
		var spent: bool = i < fired.size() and not hit
		var ink := Color(UiTheme.INK, 0.45 if spent else 1.0)
		var shape := PackedVector2Array([Vector2(x - 6, 42), Vector2(x - 6, 20), Vector2(x - 4, 16)])
		if not spent: # (the bullet is gone from a case that was fired for nothing)
			shape.append_array([Vector2(x - 4, 11), Vector2(x, 3), Vector2(x + 4, 11)])
		shape.append_array([Vector2(x + 4, 16), Vector2(x + 6, 20), Vector2(x + 6, 42)])
		if not spent:
			c.draw_colored_polygon(shape, UiTheme.RED if hit else Color(0.86, 0.62, 0.2))
		shape.append(shape[0])
		c.draw_polyline(shape, ink, 2.0, true)
		c.draw_line(Vector2(x - 8, 42), Vector2(x + 8, 42), ink, 3.0, true)


func _name_place(s: Array, best: bool) -> void:
	if s.is_empty():
		return
	var survived := bool(s[3])
	_strip_tag.text = "BEST HIDING PLACE" if best else ("SURVIVED" if survived else "FOUND")
	_strip_tag.add_theme_stylebox_override("normal", UiTheme.dymo_box(10, 2, UiTheme.GREEN if best or survived else UiTheme.RED))
	_strip_name.text = "%s  -  %s" % [str(s[2]), str(s[1])]
	var t := int(s[6])
	var bits := PackedStringArray(["%s %d:%02d" % ["survived" if survived else "hidden for", t / 60, t % 60]])
	if int(s[4]) >= 0: # the armed Last Stand prop was not hiding any more
		if int(s[7]) == 0 and survived:
			bits.append("never hit")
		if float(s[8]) >= 2.0:
			bits.append("a hunter stood right there for %d s" % roundi(float(s[8])))
	_strip_line.text = "  ·  ".join(bits)


func _name_winners(who: PackedStringArray, result: String) -> void:
	_headline(result)
	_strip_tag.text = "THE WINNERS"
	_strip_tag.add_theme_stylebox_override("normal", UiTheme.dymo_box(10, 2, UiTheme.GREEN))
	_strip_name.text = _head_text.text
	_strip_line.text = who[0] if who.size() == 1 else "%s and %s" % [", ".join(who.slice(0, -1)), who[-1]]


## `metres` > 0: a hunter the Last Stand rifle hit from there.
func set_found(killer: String, weapon: String, metres := 0) -> void:
	_found_name.text = ("Sniped by %s" if metres > 0 else "Found by %s") % killer
	_found_with.text = ("from %d m" % metres if metres > 0 else "with the %s" % weapon).to_upper()


# ------------------------------------------------------------------ LAST STAND

## `short` = for whoever was found last and has just seen that: only the words.
func last_stand(sub: String, short := false) -> void:
	_stand_sub.text = sub.to_upper()
	_stand.visible = true
	_stand.modulate.a = 1.0
	_stand_text.scale = Vector2(2.1, 2.1)
	_stand_text.rotation = deg_to_rad(-5.0)
	_stand_text.modulate.a = 0.0
	_stand_sub.modulate.a = 0.0
	_grey = 0.0 if short else 1.0
	_wave = -0.2
	_gold = 0.0
	if _stand_tween:
		_stand_tween.kill()
	var t := create_tween()
	_stand_tween = t
	t.tween_property(_stand_text, "modulate:a", 1.0, 0.07)
	t.parallel().tween_property(_stand_text, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_stand_text, "rotation", deg_to_rad(-2.0), 0.2)
	t.tween_property(_stand_text, "scale", Vector2(1.06, 1.06), 0.05)
	t.tween_property(_stand_text, "scale", Vector2.ONE, 0.1)
	t.tween_callback(func() -> void: UiTheme.slap_in(_stand_sub))
	if short:
		t.tween_interval(1.0)
	else:
		t.tween_interval(0.45)
		t.tween_property(self, "_gold", 0.9, 0.08) # the colours flood back
		t.parallel().tween_property(self, "_wave", 1.25, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(self, "_gold", 0.0, 0.5).set_delay(0.4)
		t.tween_property(self, "_grey", 0.0, 0.05)
		t.tween_interval(0.75)
	t.tween_property(_stand, "modulate:a", 0.0, 0.4)
	t.tween_callback(func() -> void: _stand.visible = false)


func stand_up() -> bool:
	return _stand.visible


## Where the banner's words are.
func stand_rect() -> Rect2:
	var big := _stand_text.get_global_rect().grow_individual(-190, -30, -190, -30) # (its box is wider than the words)
	return big.merge(_stand_sub.get_global_rect())


# ------------------------------------------------------------------ the hunters' waiting board

## What hunters see with the box over their head: photos of the map, the countdown and tips. Fills
## `box` (the blindfold); `update_wait` every frame.
class WaitBoard extends Control:
	const PILE := 5
	var _photos: Array[PanelContainer] = []
	var _count: Label
	var _bar: ColorRect
	var _props: Label
	var _tip: Label
	var _map := -1
	var _round := -1
	var _night := false
	var _at := -1

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mid := Control.new()
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(mid)
		mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		mid.position.y -= 116.0 # room for the tools below (KitBoard), and for chat and messages under those
		for i in PILE: # a small pile: the one on top is the photo of the moment
			var p := MapPhotos.snapshot(Vector2(676, 380), [-1.8, 1.2, -0.7, 1.7, -1.3][i], 28)
			mid.add_child(p)
			p.position = Vector2(-680, -226) + Vector2([0, 9, -6, 5, -10][i], [0, -6, 5, 7, -3][i])
			p.pivot_offset = Vector2(350, 222)
			_photos.append(p)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 7)
		mid.add_child(col)
		col.position = Vector2(140, -240)
		col.size = Vector2(500, 460)
		var title := MomentCards._marker(col, 46, UiTheme.PAPER)
		title.text = "Hunters, get ready"
		_count = MomentCards._marker(col, 150, UiTheme.FLUORO)
		_count.label_settings.outline_size = 18
		_count.label_settings.outline_color = UiTheme.INK
		_count.custom_minimum_size.y = 176
		_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var back := ColorRect.new()
		back.color = Color(UiTheme.INK, 0.55)
		back.custom_minimum_size = Vector2(400, 10)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(back)
		_bar = ColorRect.new()
		_bar.color = UiTheme.FLUORO
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(_bar)
		_props = MomentCards._body(col, 22, UiTheme.PAPER)
		var gap := Control.new()
		gap.custom_minimum_size.y = 8
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(gap)
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", UiTheme.card("sticker", true, 22, 12))
		card.custom_minimum_size.x = 440
		col.add_child(card)
		var tc := MomentCards._column(card, 2)
		tc.add_child(UiTheme.dymo_label("Tip", 15, UiTheme.DYMO, Control.SIZE_SHRINK_BEGIN))
		_tip = MomentCards._body(tc, 23, UiTheme.INK)
		_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip.custom_minimum_size = Vector2(390, 60)

	## `round_num`: every round on the same map starts with another photo.
	func update(map_id: int, night: bool, round_num: int, left: float, total: float, props: int, tip: String) -> void:
		if map_id != _map or round_num != _round or night != _night:
			_map = map_id
			_round = round_num
			_night = night
			_at = -1
			for i in PILE:
				MapPhotos.fill(_photos[i], map_id, (i + maxi(round_num - 1, 0) * 2) % maxi(MapPhotos.count(map_id), 1))
				MapPhotos.at_night(_photos[i], night)
		var sec := ceili(left)
		_count.text = str(sec)
		_count.label_settings.font_color = Color(1.0, 0.42, 0.3) if sec <= 5 else UiTheme.FLUORO
		_bar.size = Vector2(400.0 * clampf(left / maxf(total, 1.0), 0.0, 1.0), 10)
		_props.text = "%s picking a hiding place right now" % ("1 prop is" if props == 1 else "%d props are" % props)
		_tip.text = tip
		var top := int(maxf(total - left, 0.0) / WAIT_PHOTO) % PILE
		if top != _at:
			_at = top
			_photos[top].move_to_front()
			UiTheme.slap_in(_photos[top])


# ------------------------------------------------------------------ loading a map

## "Setting up the House...": the map's photo, taped to a piece of cardboard, with the same photo big
## and dim behind it. Shown while a windowed peer builds a map (nothing else is drawn meanwhile).
class LoadingCard extends ColorRect:
	var _back: TextureRect
	var _photo: PanelContainer
	var _title: Label
	var _name: Label
	var _desc: Label
	var _hunt: HBoxContainer # who hunts on this map
	var _hunt_tag: Label
	var _hunt_names: Label

	func _init() -> void:
		color = Color(0.09, 0.06, 0.03)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_back = MapPhotos.picture(Vector2.ZERO)
		_back.modulate = Color(0.34, 0.28, 0.22)
		add_child(_back)
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(center)
		for c: Control in [self, _back, center]:
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.custom_minimum_size = Vector2(700, 0)
		card.add_theme_stylebox_override("panel", UiTheme.card("kraft", false, 40, 30))
		center.add_child(card)
		var col := MomentCards._column(card, 10)
		_title = MomentCards._marker(col, 42, UiTheme.INK)
		var holder := Control.new() # (a container would straighten the photo)
		holder.custom_minimum_size = Vector2(620, 386)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(holder)
		_photo = MapPhotos.snapshot(Vector2(576, 324), -1.6, 24)
		holder.add_child(_photo)
		_photo.position = Vector2(10, 2)
		_photo.pivot_offset = Vector2(300, 190)
		_name = UiTheme.dymo_label("", 24, UiTheme.DYMO, Control.SIZE_SHRINK_CENTER)
		col.add_child(_name)
		_desc = MomentCards._body(col, 20, UiTheme.INK_SOFT)
		_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hunt = HBoxContainer.new()
		_hunt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hunt.alignment = BoxContainer.ALIGNMENT_CENTER
		_hunt.add_theme_constant_override("separation", 12)
		_hunt.visible = false
		col.add_child(_hunt)
		_hunt_tag = UiTheme.dymo_label("Next hunters", 18, UiTheme.RED)
		_hunt_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_hunt.add_child(_hunt_tag)
		_hunt_names = MomentCards._marker(_hunt, 28, UiTheme.INK)

	## `hunt` = LobbyBoard.next_hunters().
	func show_hunters(hunt: Array) -> void:
		_hunt.visible = hunt[1] != ""
		_hunt_tag.visible = hunt[0] != ""
		_hunt_tag.text = str(hunt[0]).to_upper()
		var long := str(hunt[1]).length() > 44 # (six hunters: the names share two lines)
		_hunt_names.text = hunt[1]
		_hunt_names.label_settings.font_size = 22 if long else 28
		_hunt_names.label_settings.font_color = UiTheme.RED if hunt[0] == "" else UiTheme.INK
		_hunt_names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
		_hunt_names.custom_minimum_size.x = 460.0 if long else 0.0

	## While a client waits for the server's answer: any map's photo, where it is going and for how long already.
	func show_join(where: String, seconds: int, tip: String) -> void:
		_title.text = "Joining" + ".".repeat(1 + seconds % 3)
		_hunt.visible = false
		if not visible:
			var any := randi() % MapBuilder.count()
			MapPhotos.fill(_photo, any, 0)
			MapPhotos.at_night(_photo, false)
			_back.texture = MapPhotos.photo(any, 0)
		_name.text = where.to_upper()
		_desc.text = "%s\n%s" % [tip, "Still knocking (%d s).  Esc: back to the menu" % seconds if seconds >= 4 else "Esc: back to the menu"]

	func show_map(map_id: int, night: bool) -> void:
		_title.text = "Setting up..."
		_name.text = (MapBuilder.map_name(map_id) + ("  -  night" if night else "")).to_upper()
		_desc.text = MapBuilder.desc(map_id)
		MapPhotos.fill(_photo, map_id, 0)
		MapPhotos.at_night(_photo, night)
		_back.texture = MapPhotos.photo(map_id, 0)


# ------------------------------------------------------------------ the map vote

## Six little prints with the key to press, the votes as dots, and a red frame round your own pick.
class VoteBoard extends VBoxContainer:
	const CELL := Vector2(138, 78)
	var _cells: Array = [] # [panel style, votes label, "your vote" label, name label]
	var _sig := ""
	var _ready_key: Label # the line under the pictures: ready for the next round
	var _ready_text: Label
	var _ready_count: Label

	func build(keys: String, key_of: Callable) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", 8)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 12)
		add_child(head)
		var t := MomentCards._marker(head, 28, UiTheme.RED)
		t.text = "Next map"
		var k := MomentCards._body(head, 20, UiTheme.INK_SOFT)
		k.text = "press %s to vote" % keys
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var grid := GridContainer.new()
		grid.columns = 2
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		add_child(grid)
		for i in mini(6, MapBuilder.count()):
			var cell := PanelContainer.new()
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.985, 0.975, 0.95)
			st.set_content_margin_all(6)
			st.content_margin_bottom = 2
			st.set_border_width_all(3)
			st.border_color = st.bg_color
			st.shadow_color = Color(0, 0, 0, 0.3)
			st.shadow_size = 3
			st.shadow_offset = Vector2(2, 3)
			cell.add_theme_stylebox_override("panel", st)
			grid.add_child(cell)
			var col := MomentCards._column(cell, 0)
			var pic := MapPhotos.picture(CELL)
			pic.texture = MapPhotos.photo(i)
			col.add_child(pic)
			var key := UiTheme.dymo_label(str(key_of.call("weapon_%d" % (i + 1))), 19, UiTheme.RED)
			key.position = Vector2(5, 5)
			pic.add_child(key)
			var mine := UiTheme.dymo_label("your vote", 13, UiTheme.DYMO)
			mine.position = Vector2(CELL.x - 84, 5)
			mine.visible = false
			pic.add_child(mine)
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(row)
			var nm := MomentCards._body(row, 18, UiTheme.INK)
			nm.text = MapBuilder.map_name(i)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			nm.clip_text = true
			var votes := MomentCards._body(row, 17, UiTheme.GREEN)
			_cells.append([st, votes, mine, nm])
		add_child(UiTheme.scribble(286, Color(UiTheme.INK, 0.35), 8))
		var foot := HBoxContainer.new()
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_theme_constant_override("separation", 8)
		add_child(foot)
		_ready_key = UiTheme.dymo_label("Enter", 19, UiTheme.RED)
		_ready_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(_ready_key)
		_ready_text = MomentCards._body(foot, 22, UiTheme.INK)
		_ready_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_ready_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ready_count = MomentCards._body(foot, 19, UiTheme.INK_SOFT)

	## `n` = [players who are ready for the next round, all].
	func ready_line(key: String, ready: bool, n: Array) -> void:
		_ready_key.text = key.to_upper()
		_ready_text.text = "you're ready" if ready else "I'm ready"
		_ready_text.add_theme_color_override("font_color", UiTheme.GREEN if ready else UiTheme.INK)
		_ready_count.text = "%d of %d ready" % n

	func update(counts: Dictionary, my_vote: int) -> void:
		var sig := "%s/%d" % [str(counts), my_vote]
		if sig == _sig:
			return
		_sig = sig
		for i in _cells.size():
			var n := int(counts.get(i, 0))
			var c: Array = _cells[i]
			(c[1] as Label).text = "" if n == 0 else ("● ".repeat(n).strip_edges() if n <= 4 else "● %d" % n)
			(c[2] as Label).visible = i == my_vote
			(c[0] as StyleBoxFlat).border_color = UiTheme.RED if i == my_vote else (c[0] as StyleBoxFlat).bg_color


# ------------------------------------------------------------------ the MVP's photo

## The match's best player and the disguise that hid them longest, filmed live in a little paper
## studio: they cheer, the confetti falls. Costs nothing unless the results board is up.
class WinnerPhoto extends SubViewportContainer:
	var _body: HunterBody
	var _prop: Node3D
	var _t := 0.0

	func build(slot: int, form: int, px: Vector2, wear := 0, shirt := Color(0, 0, 0, 0)) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		stretch = true
		custom_minimum_size = px
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		vp.handle_input_locally = false
		add_child(vp)
		var root := Node3D.new()
		vp.add_child(root)
		var we := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.36, 0.56, 0.66)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.9, 0.94, 1.0)
		env.ambient_light_energy = 0.55
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		we.environment = env
		root.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42, 32, 0)
		sun.light_color = Color(1.0, 0.95, 0.86)
		sun.light_energy = 1.25
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 12.0
		root.add_child(sun)
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-18, -150, 0)
		rim.light_color = Color(0.75, 0.88, 1.0)
		rim.light_energy = 0.6
		root.add_child(rim)
		var paper := StandardMaterial3D.new()
		paper.albedo_color = Color(0.36, 0.56, 0.66)
		paper.roughness = 1.0
		var floor_mi := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(30, 30)
		floor_mi.mesh = plane
		floor_mi.material_override = paper
		root.add_child(floor_mi)
		var card := StandardMaterial3D.new()
		card.albedo_texture = UiTheme.cardboard_tile()
		card.uv1_scale = Vector3(2, 2, 2)
		card.roughness = 0.95
		var plinth := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.24, 0.9)
		plinth.mesh = box
		plinth.material_override = card
		plinth.position = Vector3(-0.42 if form >= 0 else 0.0, 0.12, 0)
		root.add_child(plinth)
		_body = PropLibrary.make_lobby_visual(slot)
		_body.dress_up(wear)
		if shirt.a > 0.0: # (the shooter modes: their side's)
			_body.tint(shirt)
		_body.grin = true
		_body.position = plinth.position + Vector3(0, 0.12, 0)
		_body.rotation.y = PI + 0.12
		root.add_child(_body)
		var left := plinth.position.x - 0.62 # what has to be in the picture
		var right := plinth.position.x + 0.62
		if form >= 0:
			var s := PropLibrary.size(form)
			_prop = PropLibrary.make_visual(form)
			var k := minf(1.0, 1.5 / maxf(s.y, maxf(s.x, s.z))) # a wardrobe is shown as a small wardrobe
			_prop.scale = Vector3.ONE * k
			_prop.position = Vector3(0.35 + maxf(s.x, s.z) * k * 0.5, 0, 0.1)
			_prop.rotation.y = PI - 0.45
			root.add_child(_prop)
			right = _prop.position.x + maxf(s.x, s.z) * k * 0.6
		var cam := Camera3D.new()
		cam.fov = 32.0
		root.add_child(cam)
		var mid := Vector3((left + right) * 0.5, 1.2, 0)
		var far := maxf(1.26, ((right - left) * 0.5 + 0.08) * px.y / px.x) / tan(deg_to_rad(16.0))
		cam.position = mid + Vector3(0, 0.2, far)
		cam.look_at_from_position(cam.position, mid, Vector3.UP)
		MomentCards.confetti(root, Vector3(mid.x, 3.2, 0), Vector3(1.8, 0.1, 0.9))

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or _body == null:
			return
		_t += delta
		_body.cheer = fposmod(_t, 5.2) < 3.6
		_body.step(minf(delta, 0.05), Vector3.ZERO, false, 0.0, _body.rotation.y, false)
		if _prop: # the disguise joins in
			var h := absf(sin(_t * 5.2)) * (1.0 if fposmod(_t, 5.2) < 3.6 else 0.0)
			_prop.position.y = move_toward(_prop.position.y, h * 0.09, delta)
