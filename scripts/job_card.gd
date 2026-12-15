class_name JobCard
extends Control
## HUD of PropJobs: a paper slip with the side job at the left edge, a pointer to the price tag, and a line for
## each point that goes into the jar.

const WIDE := 330.0

var game: Node
var _slip: PanelContainer
var _text: Label
var _bar: ColorRect
var _back: ColorRect
var _jar: Label
var _won: Label
var _was := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip = PanelContainer.new()
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.add_theme_stylebox_override("panel", UiTheme.card("paper_tape", true, 18, 12))
	_slip.custom_minimum_size.x = WIDE
	add_child(_slip)
	_slip.anchor_top = 0.5
	_slip.anchor_bottom = 0.5
	_slip.offset_left = 22
	_slip.offset_right = 22 + WIDE
	_slip.offset_top = -70
	_slip.grow_vertical = Control.GROW_DIRECTION_BOTH
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 5)
	_slip.add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	head.add_child(UiTheme.dymo_label("Side job  +%d" % PH.SCORE_JOB, 15))
	_jar = _line(head, 17, UiTheme.INK_SOFT)
	_text = _line(col, 22, UiTheme.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDE - 40
	_back = ColorRect.new()
	_back.color = Color(UiTheme.INK, 0.18)
	_back.custom_minimum_size = Vector2(WIDE - 40, 8)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_back)
	_bar = ColorRect.new()
	_bar.color = UiTheme.GREEN
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_bar)
	_won = Label.new()
	_won.label_settings = UiTheme.marker_settings(27, UiTheme.FLUORO, 8, UiTheme.INK)
	_won.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_won.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_won)
	_won.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_won.offset_left = -300
	_won.offset_right = 300
	_won.offset_top = -250
	_won.offset_bottom = -210


func _line(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := LabelSettings.new()
	s.font = UiTheme.body()
	s.font_size = size
	s.font_color = color
	l.label_settings = s
	parent.add_child(l)
	return l


## (1.32.0) Where the slip ends on the screen, or -1 when it is not there: the list of who talks goes under it.
func bottom() -> float:
	return _slip.position.y + _slip.size.y if _slip.visible else -1.0


func _process(_delta: float) -> void:
	var jobs: PropJobs = game.jobs
	var j := jobs.job
	var covered: bool = game.hud.covered()
	_slip.visible = not j.is_empty() and not covered
	if _slip.visible:
		_text.text = str(j["text"])
		_jar.text = ("%s so far" % PH.plural(jobs.jar, "point") if jobs.jar > 0 else "") + ("" if jobs.skipped else
			("   " if jobs.jar > 0 else "") + "%s: skip" % Net.key_text("scanner"))
		var need := float(j["need"])
		_back.visible = need > 0.0
		_bar.size = Vector2((WIDE - 40) * clampf(float(j.get("got", 0.0)) / maxf(need, 0.1), 0.0, 1.0), 8)
		if _was != _text.text:
			UiTheme.slap_in(_slip)
	_was = _text.text if _slip.visible else ""
	var age := (Time.get_ticks_msec() - jobs.last_ms) / 1000.0
	_won.visible = age < 2.6 and not covered
	if _won.visible:
		_won.text = jobs.last
		_won.modulate.a = clampf((2.6 - age) / 0.6, 0.0, 1.0)
	queue_redraw()


## The way to the price tag: a small yellow tag on it, held at the edge of the screen when it is out of view.
func _draw() -> void:
	var j: Dictionary = game.jobs.job
	if not _slip.visible or str(j.get("kind", "")) != PropJobs.TAG:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var to: Vector3 = (j["at"] as Vector3) + Vector3.UP * 0.6
	var far := cam.global_position.distance_to(to)
	var mid := size * 0.5
	var at := cam.unproject_position(to)
	var behind := cam.is_position_behind(to)
	var box := Rect2(Vector2(90, 130), size - Vector2(180, 300))
	if behind or not box.has_point(at):
		var d := (at - mid) * (-1.0 if behind else 1.0)
		if d.length() < 1.0:
			d = Vector2.DOWN
		var k := minf((box.size.x * 0.5) / maxf(absf(d.x), 0.001), (box.size.y * 0.5) / maxf(absf(d.y), 0.001))
		at = box.get_center() + d * k
	var pts := PackedVector2Array([Vector2(0, -15), Vector2(9, -7), Vector2(9, 12), Vector2(-9, 12), Vector2(-9, -7)])
	for i in pts.size():
		pts[i] += at
	draw_colored_polygon(pts, UiTheme.FLUORO)
	pts.append(pts[0])
	draw_polyline(pts, UiTheme.INK, 2.0, true)
	draw_circle(at + Vector2(0, -7), 2.4, UiTheme.INK)
	var text := "%d m" % roundi(far)
	var font := UiTheme.body()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string_outline(font, at + Vector2(-w * 0.5, 31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, UiTheme.INK)
	draw_string(font, at + Vector2(-w * 0.5, 31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiTheme.PAPER)
