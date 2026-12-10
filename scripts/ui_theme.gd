class_name UiTheme
## Shared look for every menu control (buttons, fields, sliders, toggles, tabs, drop-downs,
## scroll bars). main.gd sets it on the root window once, so the main menu, the Esc settings,
## the key rebinding panel and the chat box all match. Built in code, no .tres files.

const GOLD := Color(1.0, 0.82, 0.4)
const TEXT := Color(0.92, 0.94, 0.98)
const TEXT_DIM := Color(0.92, 0.94, 0.98, 0.6)
const BG := Color(0.13, 0.15, 0.2, 0.96)
const BG_HOVER := Color(0.19, 0.21, 0.28, 0.98)
const BG_PRESSED := Color(0.27, 0.22, 0.12, 0.98)
const FIELD := Color(0.05, 0.06, 0.09, 0.92)


static func build() -> Theme:
	var t := Theme.new()

	# Buttons and drop-downs: rounded dark slabs, gold edge on hover/focus.
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", kind, _box(BG, 8, Color(1, 1, 1, 0.08), 1, 14, 8))
		t.set_stylebox("hover", kind, _box(BG_HOVER, 8, Color(GOLD, 0.55), 1, 14, 8))
		t.set_stylebox("pressed", kind, _box(BG_PRESSED, 8, GOLD, 1, 14, 8))
		t.set_stylebox("hover_pressed", kind, _box(BG_PRESSED, 8, GOLD, 1, 14, 8))
		t.set_stylebox("disabled", kind, _box(Color(BG, 0.5), 8, Color(1, 1, 1, 0.04), 1, 14, 8))
		t.set_stylebox("focus", kind, _box(Color(0, 0, 0, 0), 8, Color(GOLD, 0.7), 2, 14, 8))
		t.set_color("font_color", kind, TEXT)
		t.set_color("font_hover_color", kind, GOLD)
		t.set_color("font_pressed_color", kind, GOLD)
		t.set_color("font_hover_pressed_color", kind, GOLD)
		t.set_color("font_focus_color", kind, TEXT)
		t.set_color("font_disabled_color", kind, TEXT_DIM)

	# Text fields.
	t.set_stylebox("normal", "LineEdit", _box(FIELD, 7, Color(1, 1, 1, 0.14), 1, 10, 6))
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), 7, Color(GOLD, 0.8), 2, 10, 6))
	t.set_stylebox("read_only", "LineEdit", _box(Color(FIELD, 0.5), 7, Color(1, 1, 1, 0.08), 1, 10, 6))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.4))
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(GOLD, 0.3))

	# Sliders: a visible dark track, a gold filled part and a round grabber.
	var track := _box(Color(1, 1, 1, 0.12), 3, Color(0, 0, 0, 0), 0, 0, 3)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", _box(Color(GOLD, 0.85), 3, Color(0, 0, 0, 0), 0, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD, 3, Color(0, 0, 0, 0), 0, 0, 3))
	t.set_icon("grabber", "HSlider", _dot(18, Color(0.98, 0.95, 0.88), Color(0, 0, 0, 0.5)))
	t.set_icon("grabber_highlight", "HSlider", _dot(20, Color(1, 1, 1), GOLD))

	# On/off switches that read clearly in both states.
	var on := _switch(true)
	var off := _switch(false)
	for icon in ["checked", "checked_mirrored"]:
		t.set_icon(icon, "CheckButton", on)
	for icon in ["unchecked", "unchecked_mirrored"]:
		t.set_icon(icon, "CheckButton", off)
	for icon in ["checked_disabled", "checked_disabled_mirrored", "unchecked_disabled", "unchecked_disabled_mirrored"]:
		t.set_icon(icon, "CheckButton", off)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var b := _box(Color(1, 1, 1, 0.035) if st == "hover" or st == "hover_pressed" else Color(0, 0, 0, 0),
			6, Color(GOLD, 0.5) if st == "focus" else Color(0, 0, 0, 0), 1 if st == "focus" else 0, 6, 4)
		t.set_stylebox(st, "CheckButton", b)
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", Color(1, 1, 1))
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", Color(1, 1, 1))
	t.set_color("font_focus_color", "CheckButton", TEXT)

	# Tabs: dim unselected tabs, a gold underline on the open one.
	var tab_sel := _box(Color(1, 1, 1, 0.07), 6, GOLD, 0, 14, 7)
	tab_sel.border_width_bottom = 3
	tab_sel.corner_radius_bottom_left = 0
	tab_sel.corner_radius_bottom_right = 0
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", _box(Color(0, 0, 0, 0), 6, Color(0, 0, 0, 0), 0, 14, 7))
	t.set_stylebox("tab_hovered", "TabContainer", _box(Color(1, 1, 1, 0.05), 6, Color(0, 0, 0, 0), 0, 14, 7))
	t.set_stylebox("tab_focus", "TabContainer", _box(Color(0, 0, 0, 0), 6, Color(GOLD, 0.5), 1, 14, 7))
	t.set_stylebox("panel", "TabContainer", _box(Color(0, 0, 0, 0.22), 8, Color(1, 1, 1, 0.06), 1, 0, 0))
	t.set_color("font_selected_color", "TabContainer", GOLD)
	t.set_color("font_unselected_color", "TabContainer", TEXT_DIM)
	t.set_color("font_hovered_color", "TabContainer", TEXT)
	t.set_font_size("font_size", "TabContainer", 17)

	# Drop-down lists.
	t.set_stylebox("panel", "PopupMenu", _box(Color(0.08, 0.09, 0.13, 0.98), 8, Color(GOLD, 0.35), 1, 6, 6))
	t.set_stylebox("hover", "PopupMenu", _box(Color(GOLD, 0.18), 5, Color(0, 0, 0, 0), 0, 8, 4))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", GOLD)

	# Slim scroll bars.
	for kind in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, _box(Color(1, 1, 1, 0.05), 4, Color(0, 0, 0, 0), 0, 4, 4))
		t.set_stylebox("grabber", kind, _box(Color(1, 1, 1, 0.22), 4, Color(0, 0, 0, 0), 0, 4, 4))
		t.set_stylebox("grabber_highlight", kind, _box(Color(GOLD, 0.6), 4, Color(0, 0, 0, 0), 0, 4, 4))
		t.set_stylebox("grabber_pressed", kind, _box(GOLD, 4, Color(0, 0, 0, 0), 0, 4, 4))

	t.set_color("font_color", "Label", TEXT)
	return t


## A rounded flat box. pad_x/pad_y are the content margins (for slider tracks pad_y is the thickness).
static func _box(bg: Color, radius: int, border: Color, border_w: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	s.anti_aliasing = true
	return s


## A filled circle with a thin rim (slider grabber).
static func _dot(d: int, fill: Color, rim: Color) -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d * 0.5
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a := clampf(r - dist, 0.0, 1.0)
			var c := fill if dist < r - 2.0 else rim
			img.set_pixel(x, y, Color(c, c.a * a))
	return ImageTexture.create_from_image(img)


## A pill-shaped switch: gold with the knob right when on, dark with the knob left when off.
static func _switch(on: bool) -> ImageTexture:
	var w := 46
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := GOLD if on else Color(0.3, 0.32, 0.38)
	var rim := Color(GOLD, 0.0) if on else Color(1, 1, 1, 0.28)
	var knob := Color(1, 1, 1) if on else Color(0.72, 0.74, 0.8)
	var r := h * 0.5
	var kx := w - r if on else r
	for y in h:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(px.x, r, w - r)
			var d_track := px.distance_to(Vector2(cx, r))
			var a_track := clampf(r - d_track, 0.0, 1.0)
			var c := track
			if d_track > r - 1.5:
				c = track.lerp(rim, rim.a) if not on else track
			var d_knob := px.distance_to(Vector2(kx, r))
			var a_knob := clampf(r - 3.0 - d_knob, 0.0, 1.0)
			c = c.lerp(knob, a_knob)
			img.set_pixel(x, y, Color(c, a_track))
	return ImageTexture.create_from_image(img)
