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
var _back: ColorRect
var _placed := Vector2(-1, 0)

const WIDE := 330.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override("panel", UiTheme.card("sticker", true, 18, 12))
	custom_minimum_size.x = WIDE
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
	_back = ColorRect.new()
	_back.color = Color(UiTheme.INK, 0.2)
	_back.custom_minimum_size = Vector2(WIDE - 40, 6)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_back)
	_bar = ColorRect.new()
	_bar.color = UiTheme.RED
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_bar)
	place(false, 22.0)


## At the left edge, or (`low`: the hunters' waiting board is up) in the corner under the tools, wider and flatter.
func place(low: bool, left: float) -> void:
	if _placed == Vector2(left, 1.0 if low else 0.0):
		return
	_placed = Vector2(left, 1.0 if low else 0.0)
	var wide := 464.0 if low else WIDE
	custom_minimum_size.x = wide
	_what.custom_minimum_size.x = wide - 40.0
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if low else Control.PRESET_TOP_LEFT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_END
	offset_left = -20.0 if low else left
	offset_right = offset_left
	offset_top = -8.0 if low else 212.0
	offset_bottom = offset_top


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
	if Net.args.has("hold-ballot"): # screenshots
		b = {"who": 2, "name": "Player With A Name", "by": "Scary Moose", "yes": 2, "no": 1, "need": 4, "until": Time.get_ticks_msec() + 9000}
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
	_bar.size = Vector2(_back.size.x * clampf(left / PH.KICK_TIME, 0.0, 1.0), 6)
	if _was != int(b["who"]):
		_was = int(b["who"])
		reset_size()
		UiTheme.slap_in(self)
