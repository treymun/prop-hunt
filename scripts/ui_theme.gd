class_name UiTheme
## The "garage sale" look (1.11.0): kraft-cardboard panels held on with masking tape, paper cards,
## price-tag buttons, label-maker headings, fluoro sale stickers and marker-pen titles.
## main.gd merges build() into the default theme once, so every menu control matches; the HUD and
## menus use the kit functions (card, tape_box, dymo_label, marker...) for their panels.
## All textures are generated in code (cached), no image files. Fonts: assets/fonts (OFL / Apache).

const KRAFT := Color(0.74, 0.58, 0.39)
const KRAFT_DARK := Color(0.4, 0.3, 0.2)
const PAPER := Color(0.97, 0.94, 0.86)
const INK := Color(0.13, 0.11, 0.1)
const INK_SOFT := Color(0.13, 0.11, 0.1, 0.66)
const RED := Color(0.8, 0.14, 0.1) # marker red
const GREEN := Color(0.11, 0.46, 0.2)
const BLUE := Color(0.12, 0.3, 0.6)
const FLUORO := Color(1.0, 0.87, 0.2) # yellow sale sticker
const ORANGE := Color(1.0, 0.58, 0.18)
const TAPE := Color(0.93, 0.87, 0.68) # masking tape: a shade yellower than the paper it sits on
const DYMO := Color(0.1, 0.1, 0.11)
const DIM := Color(0.09, 0.06, 0.03, 0.72) # behind overlays: warm, not blue-black

const BODY_FONT := "res://assets/fonts/BarlowCondensed-SemiBold.ttf"
const MARKER_FONT := "res://assets/fonts/PermanentMarker-Regular.ttf"

static var _cache := {}


## Headless peers (dedicated servers, practice bots, smoke tests) draw nothing: they get blank
## textures of the right size instead of spending ~0.6 s generating pixels at startup.
static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func _blank(key: String, w: int, h: int) -> ImageTexture:
	_cache[key] = ImageTexture.create_from_image(Image.create(w, h, false, Image.FORMAT_RGBA8))
	return _cache[key]


static func body() -> Font:
	return _font(BODY_FONT)


static func marker() -> Font:
	return _font(MARKER_FONT)


static func _font(path: String) -> Font:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _cache[path]


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 19

	# Buttons and drop-downs: paper price tags (hole punched at the pointed end); a fluoro sale
	# sticker colour on hover, orange when pressed.
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", kind, tag_box(PAPER))
		t.set_stylebox("hover", kind, tag_box(FLUORO))
		t.set_stylebox("pressed", kind, tag_box(ORANGE, 2))
		t.set_stylebox("hover_pressed", kind, tag_box(ORANGE, 2))
		t.set_stylebox("disabled", kind, tag_box(Color(PAPER, 0.55)))
		var focus := _flat(Color(0, 0, 0, 0), 3, Color(RED, 0.8), 2, 0, 0)
		focus.expand_margin_left = 2
		focus.expand_margin_right = 2
		t.set_stylebox("focus", kind, focus)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(c, kind, INK)
		t.set_color("font_disabled_color", kind, INK_SOFT)
		t.set_font_size("font_size", kind, 20)

	# Text fields: a strip of paper, red marker outline when typing.
	t.set_stylebox("normal", "LineEdit", _flat(PAPER, 2, Color(INK, 0.35), 1, 10, 6, Color(0, 0, 0, 0.25)))
	t.set_stylebox("focus", "LineEdit", _flat(Color(0, 0, 0, 0), 2, RED, 2, 10, 6))
	t.set_stylebox("read_only", "LineEdit", _flat(Color(PAPER, 0.6), 2, Color(INK, 0.2), 1, 10, 6))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.4))
	t.set_color("caret_color", "LineEdit", RED)
	t.set_color("selection_color", "LineEdit", Color(FLUORO, 0.6))
	t.set_color("font_selected_color", "LineEdit", INK)

	# Sliders: a paper ruler with tick marks, a red marker fill and a red sticker for the grabber.
	var ruler := StyleBoxTexture.new()
	ruler.texture = _ruler_tex()
	ruler.texture_margin_left = 3
	ruler.texture_margin_right = 3
	ruler.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	ruler.content_margin_top = 7
	ruler.content_margin_bottom = 7
	t.set_stylebox("slider", "HSlider", ruler)
	t.set_stylebox("grabber_area", "HSlider", _flat(Color(RED, 0.45), 1, Color(0, 0, 0, 0), 0, 0, 7))
	t.set_stylebox("grabber_area_highlight", "HSlider", _flat(Color(RED, 0.6), 1, Color(0, 0, 0, 0), 0, 0, 7))
	t.set_icon("grabber", "HSlider", sticker_dot(20, RED))
	t.set_icon("grabber_highlight", "HSlider", sticker_dot(22, Color(0.95, 0.2, 0.14)))

	# On/off switches: green track when on, cardboard when off, paper knob.
	var on := _switch(true)
	var off := _switch(false)
	for icon in ["checked", "checked_mirrored"]:
		t.set_icon(icon, "CheckButton", on)
	for icon in ["unchecked", "unchecked_mirrored"]:
		t.set_icon(icon, "CheckButton", off)
	for icon in ["checked_disabled", "checked_disabled_mirrored", "unchecked_disabled", "unchecked_disabled_mirrored"]:
		t.set_icon(icon, "CheckButton", off)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var b := _flat(Color(FLUORO, 0.35) if st == "hover" or st == "hover_pressed" else Color(0, 0, 0, 0),
			2, Color(RED, 0.7) if st == "focus" else Color(0, 0, 0, 0), 2 if st == "focus" else 0, 0, 4)
		t.set_stylebox(st, "CheckButton", b)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckButton", INK)

	# Tabs: the open tab is a label-maker strip, the others plain ink; content sits on paper.
	t.set_stylebox("tab_selected", "TabContainer", dymo_box(12, 5))
	t.set_stylebox("tab_unselected", "TabContainer", _flat(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 12, 5))
	t.set_stylebox("tab_hovered", "TabContainer", _flat(Color(FLUORO, 0.5), 2, Color(0, 0, 0, 0), 0, 12, 5))
	t.set_stylebox("tab_focus", "TabContainer", _flat(Color(0, 0, 0, 0), 2, Color(RED, 0.7), 2, 12, 5))
	t.set_stylebox("panel", "TabContainer", card("paper", true, 14, 12))
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_color("font_selected_color", "TabContainer", PAPER)
	t.set_color("font_unselected_color", "TabContainer", INK_SOFT)
	t.set_color("font_hovered_color", "TabContainer", INK)
	t.set_font_size("font_size", "TabContainer", 19)

	# Drop-down lists and tooltips: paper / a fluoro sticker.
	t.set_stylebox("panel", "PopupMenu", _flat(PAPER, 2, Color(INK, 0.4), 1, 6, 6, Color(0, 0, 0, 0.35)))
	t.set_stylebox("hover", "PopupMenu", _flat(FLUORO, 1, Color(0, 0, 0, 0), 0, 8, 4))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_stylebox("panel", "TooltipPanel", _flat(FLUORO, 1, Color(INK, 0.5), 1, 8, 5, Color(0, 0, 0, 0.3)))
	t.set_color("font_color", "TooltipLabel", INK)

	# Scroll bars: cardboard.
	for kind in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, _flat(Color(KRAFT_DARK, 0.18), 3, Color(0, 0, 0, 0), 0, 4, 4))
		t.set_stylebox("grabber", kind, _flat(Color(KRAFT_DARK, 0.75), 3, Color(0, 0, 0, 0), 0, 4, 4))
		t.set_stylebox("grabber_highlight", kind, _flat(RED, 3, Color(0, 0, 0, 0), 0, 4, 4))
		t.set_stylebox("grabber_pressed", kind, _flat(RED, 3, Color(0, 0, 0, 0), 0, 4, 4))

	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	return t


# ------------------------------------------------------------------ kit for menus and the HUD

## A card StyleBox. kind: "kraft" (cardboard, taped corners), "paper" (cream, no tape),
## "paper_tape" (cream, taped corners), "sticker" (fluoro sale sticker). small = HUD-sized texture
## for short panels. The tape and the drop shadow draw outside the control's rect.
## Panels "slap" onto the table: they start a little big, tilted and clear, then settle with a small
## overshoot. Only scale/rotation/alpha move (containers own the position; a re-sort just ends it early).
static func slap_in(c: Control, delay := 0.0) -> void:
	if c == null or not c.is_inside_tree() or _headless():
		return
	if c.has_meta("slap_tween"):
		var old: Variant = c.get_meta("slap_tween")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	c.modulate.a = 0.0
	var rest: float = c.get_meta("rest_rotation", 0.0) # pinned-at-a-tilt cards settle to their tilt
	var t := c.create_tween()
	c.set_meta("slap_tween", t)
	if delay > 0.0:
		t.tween_interval(delay)
	t.tween_callback(func() -> void:
		c.pivot_offset = c.size * 0.5
		c.scale = Vector2(1.12, 1.12)
		c.rotation = rest + deg_to_rad(randf_range(-2.5, 2.5)))
	t.tween_property(c, "modulate:a", 1.0, 0.08)
	t.parallel().tween_property(c, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(c, "rotation", rest, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func card(kind: String, small := false, pad_x := 18, pad_y := 14) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	var scale := 1 if small else 2
	s.texture = _card_tex(kind, scale)
	var m := _card_margin(kind) * scale
	var e := 8 * scale
	s.texture_margin_left = m
	s.texture_margin_right = m
	s.texture_margin_top = m
	s.texture_margin_bottom = m
	s.expand_margin_left = e
	s.expand_margin_right = e
	s.expand_margin_top = e
	s.expand_margin_bottom = e
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


## 9-patch corner size: taped cards keep the tape inside the corners, so nothing repeats along the edges;
## plain cards use small corners so short HUD panels still fit.
static func _card_margin(kind: String) -> int:
	return 40 if kind == "kraft" or kind == "paper_tape" else 20


## A strip of masking tape (torn ends) - the HUD's top bar and feed lines.
static func tape_box(pad_x := 22, pad_y := 6) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _tape_tex()
	s.texture_margin_left = 16
	s.texture_margin_right = 16
	s.texture_margin_top = 8
	s.texture_margin_bottom = 8
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


## A label-maker strip: glossy dark tape that white embossed capitals sit on.
static func dymo_box(pad_x := 10, pad_y := 3, color := DYMO) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _dymo_tex(color)
	s.texture_margin_left = 6
	s.texture_margin_right = 6
	s.texture_margin_top = 6
	s.texture_margin_bottom = 6
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


## A ready-made label-maker heading (uppercase, shrinks to its text).
static func dymo_label(text: String, size := 16, color := DYMO, align := Control.SIZE_SHRINK_BEGIN) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_stylebox_override("normal", dymo_box(10, 2, color))
	l.add_theme_color_override("font_color", PAPER)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.size_flags_horizontal = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## LabelSettings in the marker font.
static func marker_settings(size: int, color := INK, outline := 0, outline_color := INK) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = marker()
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = outline_color
	return ls


## A hand-drawn marker underline (wavy, tapered) for under a title.
static func scribble(width: int, color := RED, height := 14) -> TextureRect:
	var key := "scribble_%d_%d_%s" % [width, height, color.to_html()]
	if not _cache.has(key) and _headless():
		_blank(key, width, height)
	if not _cache.has(key):
		var img := Image.create(width, height, false, Image.FORMAT_RGBA8)
		var mid := height * 0.5
		for x in width:
			var u := float(x) / float(width - 1)
			var cy := mid + sin(u * 9.0) * 1.6 + sin(u * 23.0 + 1.0) * 0.7 - (u - 0.5) * 3.0
			var thick := 2.6 * clampf(minf(u, 1.0 - u) * 8.0, 0.25, 1.0)
			for y in height:
				var a := clampf(thick - absf(y + 0.5 - cy), 0.0, 1.0)
				if a > 0.0:
					img.set_pixel(x, y, Color(color, color.a * a))
		_cache[key] = ImageTexture.create_from_image(img)
	var r := TextureRect.new()
	r.texture = _cache[key]
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A round price sticker (also the slider grabber and the scoreboard team dots).
static func sticker_dot(d: int, fill: Color) -> ImageTexture:
	var key := "dot_%d_%s" % [d, fill.to_html()]
	if _cache.has(key):
		return _cache[key]
	if _headless():
		return _blank(key, d, d)
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d * 0.5
	for y in d:
		for x in d:
			var p := Vector2(x + 0.5 - r, y + 0.5 - r)
			var dist := p.length()
			var a := clampf(r - 0.5 - dist, 0.0, 1.0)
			var shine := clampf(0.35 - (p + Vector2(r, r) * 0.35).length() / r, 0.0, 0.35)
			var c := fill.lerp(Color(1, 1, 1), shine)
			if dist > r - 2.0:
				c = c.darkened(0.25)
			img.set_pixel(x, y, Color(c, a))
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## Price-tag button style: pointed left end with a punched hole, light shadow.
static func tag_box(color: Color, press := 0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _tag_tex(color)
	s.texture_margin_left = 28
	s.texture_margin_right = 8
	s.texture_margin_top = 19
	s.texture_margin_bottom = 19
	s.expand_margin_bottom = 3
	s.expand_margin_right = 2
	s.content_margin_left = 32
	s.content_margin_right = 14
	s.content_margin_top = 5 + press
	s.content_margin_bottom = 5 - press
	return s


## A tileable cardboard texture (the hunters' "box over the head" while they wait).
static func cardboard_tile() -> ImageTexture:
	if _cache.has("cardboard"):
		return _cache["cardboard"]
	var n := 256
	if _headless():
		return _blank("cardboard", n, n)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fib := _noise(11, 0.09)
	var blot := _noise(12, 0.012)
	for y in n:
		for x in n:
			var c := _kraft_at(KRAFT, x, y, fib, blot, float(n))
			c = c.darkened(0.05 * (0.5 + 0.5 * sin(x * TAU / 16.0))) # corrugation flutes
			img.set_pixel(x, y, c)
	_cache["cardboard"] = ImageTexture.create_from_image(img)
	return _cache["cardboard"]


# ------------------------------------------------------------------ texture generation

static func _noise(seed_value: int, freq: float) -> FastNoiseLite:
	var nz := FastNoiseLite.new()
	nz.seed = seed_value
	nz.frequency = freq
	return nz


## Noise that repeats every `period` px (shifted by `off`), so 9-patch tiles meet without seams.
static func _seam(nz: FastNoiseLite, x: float, y: float, period: float, off: float, sx := 1.0, sy := 1.0) -> float:
	var u := fposmod(x - off, period)
	var v := fposmod(y - off, period)
	var a := nz.get_noise_2d(u * sx, v * sy)
	var b := nz.get_noise_2d((u - period) * sx, v * sy)
	var c := nz.get_noise_2d(u * sx, (v - period) * sy)
	var d := nz.get_noise_2d((u - period) * sx, (v - period) * sy)
	var wx := u / period
	var wy := v / period
	return lerpf(lerpf(a, b, wx), lerpf(c, d, wx), wy) * 1.4 # the blend flattens contrast a bit


static func _kraft_at(base: Color, x: float, y: float, fib: FastNoiseLite, blot: FastNoiseLite,
		period: float, off := 0.0) -> Color:
	# fibres: noise stretched along x, plus soft blotches
	var f := _seam(fib, x, y, period, off, 0.35, 2.2)
	var b := _seam(blot, x, y, period, off)
	var c := base.lightened(maxf(f, 0.0) * 0.1).darkened(maxf(-f, 0.0) * 0.12)
	return c.darkened(0.06 * (b + 0.5))


static func _card_tex(kind: String, scale: int) -> ImageTexture:
	var key := "card_%s_%d" % [kind, scale]
	if _cache.has(key):
		return _cache[key]
	var sz := 128 * scale
	if _headless():
		return _blank(key, sz, sz)
	var e := 8.0 * scale # transparent border for the shadow and tape
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var base: Color = {"kraft": KRAFT, "paper": PAPER, "paper_tape": PAPER, "sticker": FLUORO}.get(kind, PAPER)
	var fibre_amt := 1.0 if kind == "kraft" else 0.35
	var fib := _noise(3, 0.09 / scale)
	var blot := _noise(4, 0.02 / scale)
	var edge := _noise(5, 0.25 / scale)
	var radius := 3.0 * scale if kind != "sticker" else 7.0 * scale
	var half := sz * 0.5 - e - radius
	var m := float(_card_margin(kind) * scale)
	var period := sz - 2.0 * m
	for y in sz:
		for x in sz:
			var px := Vector2(x + 0.5, y + 0.5)
			# signed distance to the rounded card rect, with a slightly ragged cardboard edge
			var q := Vector2(maxf(absf(px.x - sz * 0.5) - half, 0.0), maxf(absf(px.y - sz * 0.5) - half, 0.0))
			var inner := minf(maxf(absf(px.x - sz * 0.5) - half, absf(px.y - sz * 0.5) - half), 0.0)
			var dist := q.length() + inner - radius
			if kind == "kraft":
				dist += _seam(edge, x, y, period, m) * 0.9 * scale
			var inside := clampf(0.5 - dist, 0.0, 1.0)
			var sq := Vector2(maxf(absf(px.x - 1.5 * scale - sz * 0.5) - half, 0.0),
				maxf(absf(px.y - 3.0 * scale - sz * 0.5) - half, 0.0))
			var sd := sq.length() - radius
			var shadow := clampf(1.0 - sd / (5.0 * scale), 0.0, 1.0) * 0.38
			var out := Color(0, 0, 0, shadow)
			if inside > 0.0:
				var c := base.lerp(_kraft_at(base, x, y, fib, blot, period, m), fibre_amt)
				var rim := clampf(1.0 - (-dist) / (4.0 * scale), 0.0, 1.0)
				c = c.darkened(rim * (0.18 if kind == "kraft" else 0.06))
				out = Color(c, maxf(shadow, inside)) if inside >= 1.0 else Color(c.lerp(Color(0, 0, 0), 1.0 - inside), maxf(shadow, inside))
			img.set_pixel(x, y, out)
	if kind == "kraft" or kind == "paper_tape":
		_tape_piece(img, Vector2(22.0 * scale, 17.0 * scale), deg_to_rad(-38.0), 15.0 * scale, 6.0 * scale, 1)
		_tape_piece(img, Vector2(sz - 22.0 * scale, 17.0 * scale), deg_to_rad(36.0), 15.0 * scale, 6.0 * scale, 2)
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## Paint a translucent tape piece (half length / half width in px) onto img, torn at both ends.
static func _tape_piece(img: Image, c: Vector2, ang: float, hl: float, hw: float, seed_value: int) -> void:
	var tear := _noise(20 + seed_value, 0.6)
	var grain := _noise(30 + seed_value, 0.15)
	var ax := Vector2(cos(ang), sin(ang))
	var ay := Vector2(-ax.y, ax.x)
	var reach := int(hl + hw) + 2
	for y in range(int(c.y) - reach, int(c.y) + reach):
		for x in range(int(c.x) - reach, int(c.x) + reach):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := Vector2(x + 0.5, y + 0.5) - c
			var u := d.dot(ax)
			var v := d.dot(ay)
			var end := hl + tear.get_noise_1d(v * 3.0 + signf(u) * 50.0) * 2.2
			var a := clampf(hw - absf(v) + 0.5, 0.0, 1.0) * clampf(end - absf(u) + 0.5, 0.0, 1.0)
			if a <= 0.0:
				continue
			var tc := TAPE.darkened(0.05 * (grain.get_noise_2d(u * 0.5, v * 3.0) + 0.5))
			if absf(v) > hw - 1.2:
				tc = tc.darkened(0.12) # the tape's edge catches a little shadow
			var under := img.get_pixel(x, y)
			var ta := 0.84 * a
			var out_a := under.a + ta * (1.0 - under.a)
			var mixed := Color(under.r, under.g, under.b).lerp(tc, ta / maxf(out_a, 0.001))
			img.set_pixel(x, y, Color(mixed, out_a))


static func _tape_tex() -> ImageTexture:
	if _cache.has("tape"):
		return _cache["tape"]
	var w := 96
	var h := 40
	if _headless():
		return _blank("tape", w, h)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var tear := _noise(41, 0.5)
	var grain := _noise(42, 0.12)
	for y in h:
		for x in w:
			var ragged_l := 3.0 + tear.get_noise_1d(y * 1.0) * 3.0
			var ragged_r := w - 3.0 - tear.get_noise_1d(y * 1.0 + 70.0) * 3.0
			var a := clampf(x + 0.5 - ragged_l, 0.0, 1.0) * clampf(ragged_r - x - 0.5, 0.0, 1.0)
			a *= clampf(y + 0.5 - 2.0, 0.0, 1.0) * clampf(h - 2.0 - y - 0.5, 0.0, 1.0)
			var c := TAPE.darkened(0.06 * (grain.get_noise_2d(x * 0.4, y * 2.5) + 0.5))
			img.set_pixel(x, y, Color(c, a * 0.93))
	_cache["tape"] = ImageTexture.create_from_image(img)
	return _cache["tape"]


static func _dymo_tex(color: Color) -> ImageTexture:
	var key := "dymo_" + color.to_html()
	if _cache.has(key):
		return _cache[key]
	var w := 32
	var h := 24
	if _headless():
		return _blank(key, w, h)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := color
			if y <= 2:
				c = color.lightened(0.22) # glossy top edge
			elif y >= h - 3:
				c = color.darkened(0.3)
			var a := 1.0
			if (x == 0 or x == w - 1) and (y < 2 or y > h - 3):
				a = 0.0 # clipped corners
			img.set_pixel(x, y, Color(c, a))
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## A whole price tag at a given size (overhead name tags; Sprite3D can't 9-patch). Cached per size.
## Painting one takes 20 ms, and when you are found every tag gets a new name in the same frame: so one long tag
## is painted, and the others are its left part with its right edge (only the last columns know how wide it is).
static func name_tag_tex(w: int, h: int) -> ImageTexture:
	var long := 768
	if w >= long or _headless():
		return _tag_tex(PAPER, w, h, h * 0.36)
	var key := "name_tag_%dx%d" % [w, h]
	if not _cache.has(key):
		var whole := "name_tag_whole_%d" % h
		if not _cache.has(whole):
			_cache[whole] = _paint_tag(PAPER, long, h, h * 0.36)
		var from: Image = _cache[whole]
		var img := Image.create(w, h + 3, false, Image.FORMAT_RGBA8)
		img.blit_rect(from, Rect2i(0, 0, w - 4, h + 3), Vector2i.ZERO)
		img.blit_rect(from, Rect2i(long - 4, 0, 4, h + 3), Vector2i(w - 4, 0))
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func _tag_tex(color: Color, w := 72, h := 38, notch := 14.0) -> ImageTexture:
	var key := "tag_%s_%dx%d" % [color.to_html(), w, h] # h: plus 3 px of shadow below
	if _cache.has(key):
		return _cache[key]
	if _headless():
		return _blank(key, w, h + 3)
	_cache[key] = ImageTexture.create_from_image(_paint_tag(color, w, h, notch))
	return _cache[key]


static func _paint_tag(color: Color, w: int, h: int, notch: float) -> Image:
	var img := Image.create(w, h + 3, false, Image.FORMAT_RGBA8)
	var hole := Vector2(notch + 6.0, h * 0.5)
	var grain := _noise(51, 0.2)
	for y in h + 3:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var a := _tag_alpha(px, w, h, notch)
			var sa := _tag_alpha(px - Vector2(1.5, 2.5), w, h, notch) * 0.32
			var out := Color(0, 0, 0, sa)
			if a > 0.0:
				var c := color.darkened(0.03 * (grain.get_noise_2d(x * 0.3, y) + 0.5))
				var hd := px.distance_to(hole)
				if hd < 3.5:
					a *= clampf(hd - 2.5, 0.0, 1.0) # the punched hole
				elif hd < 5.5:
					c = c.lerp(Color(1, 1, 1), 0.55) # reinforcement ring
				out = Color(c, maxf(sa, a)) if a >= 1.0 else Color(c.lerp(Color(0, 0, 0), (1.0 - a) * 0.5), maxf(sa, a))
			img.set_pixel(x, y, out)
	return img


static func _tag_alpha(px: Vector2, w: int, h: int, notch: float) -> float:
	if px.y < 0.0 or px.y > h:
		return 0.0
	var left := notch * absf(px.y - h * 0.5) / (h * 0.5) # pointed left end
	var a := clampf(px.x - left, 0.0, 1.0)
	a *= clampf(w - 0.5 - px.x, 0.0, 1.0)
	a *= clampf(px.y, 0.0, 1.0) * clampf(h - px.y, 0.0, 1.0)
	return a


static func _ruler_tex() -> ImageTexture:
	if _cache.has("ruler"):
		return _cache["ruler"]
	var w := 60
	var h := 14
	if _headless():
		return _blank("ruler", w, h)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := PAPER.darkened(0.04)
			if y == 0 or y == h - 1:
				c = INK.lerp(PAPER, 0.55)
			var tick := 6 if x % 30 == 0 else (4 if x % 6 == 0 else 0)
			if tick > 0 and y >= 1 and y <= tick:
				c = INK.lerp(PAPER, 0.35)
			img.set_pixel(x, y, c)
	_cache["ruler"] = ImageTexture.create_from_image(img)
	return _cache["ruler"]


## A flat box (focus rings, fields, popups). pad_y doubles as a slider track's thickness.
static func _flat(bg: Color, radius: int, border: Color, border_w: int, pad_x: int, pad_y: int,
		shadow := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	if shadow.a > 0.0:
		s.shadow_color = shadow
		s.shadow_size = 2
		s.shadow_offset = Vector2(1, 2)
	s.anti_aliasing = true
	return s


## A pill switch: green with the knob right when on, cardboard with the knob left when off.
static func _switch(on: bool) -> ImageTexture:
	var key := "switch_%s" % on
	if _cache.has(key):
		return _cache[key]
	var w := 46
	var h := 24
	if _headless():
		return _blank(key, w, h)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := GREEN if on else KRAFT_DARK.lerp(KRAFT, 0.4)
	var r := h * 0.5
	var kx := w - r if on else r
	for y in h:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(px.x, r, w - r)
			var d_track := px.distance_to(Vector2(cx, r))
			var a_track := clampf(r - d_track, 0.0, 1.0)
			var c := track if d_track < r - 1.5 else track.darkened(0.35)
			var a_knob := clampf(r - 3.0 - px.distance_to(Vector2(kx, r)), 0.0, 1.0)
			c = c.lerp(PAPER, a_knob)
			img.set_pixel(x, y, Color(c, a_track))
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]
