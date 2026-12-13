class_name BallotCard
extends PanelContainer
## HUD: the vote to kick somebody (HouseRules.ballot), a slip at the left edge with two keys.

var game: Node
var _what: Label
var _by: Label
var _count: Label
var _keys: Label
var _bar: ColorRect
var _was := 0

const WIDE := 330.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override("panel", UiTheme.card("sticker", true, 18, 12))
	custom_minimum_size.x = WIDE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 22
	offset_top = 212
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	head.add_child(UiTheme.dymo_label("Vote", 15))
	_by = _line(head, 17, UiTheme.INK_SOFT)
	_what = _line(col, 25, UiTheme.INK)
	_what.label_settings = UiTheme.marker_settings(25, UiTheme.INK)
	_what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_what.custom_minimum_size.x = WIDE - 40
	_keys = _line(col, 20, UiTheme.INK)
	_count = _line(col, 17, UiTheme.INK_SOFT)
	var back := ColorRect.new()
	back.color = Color(UiTheme.INK, 0.2)
	back.custom_minimum_size = Vector2(WIDE - 40, 6)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(back)
	_bar = ColorRect.new()
	_bar.color = UiTheme.RED
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_bar)


func _line(parent: Control, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := LabelSettings.new()
	s.font = UiTheme.body()
	s.font_size = font_size
	s.font_color = color
	l.label_settings = s
	parent.add_child(l)
	return l


func _process(_delta: float) -> void:
	var b: Dictionary = game.rules.ballot
	visible = not b.is_empty()
	if not visible:
		_was = 0
		return
	var about_me := int(b["who"]) == multiplayer.get_unique_id()
	_by.text = "asked by %s" % b["by"]
	_what.text = "The others vote on kicking you" if about_me else "Kick %s?" % b["name"]
	var mine := int(b.get("mine", 0))
	_keys.visible = not about_me
	_keys.text = "%s yes      %s no" % [Net.key_text("vote_yes"), Net.key_text("vote_no")] if mine == 0 \
		else ("You said yes" if mine > 0 else "You said no")
	_count.text = "%d yes, %d no. Needs %d." % [b["yes"], b["no"], b["need"]]
	var left := (int(b["until"]) - Time.get_ticks_msec()) / 1000.0
	_bar.size = Vector2((WIDE - 40) * clampf(left / PH.KICK_TIME, 0.0, 1.0), 6)
	if _was != int(b["who"]):
		_was = int(b["who"])
		reset_size()
		UiTheme.slap_in(self)
