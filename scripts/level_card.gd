class_name LevelCard
extends PanelContainer
## After a round: the experience it gave, the bar filling up, and what a new level unlocked (HUD, top right).

const SHOW := 7.0

var _title: Label
var _gain: Label
var _bar: ProgressBar
var _new: Label
var _from := 0
var _to := 0
var _t := -1.0
var _level := 0
var _badge: LevelBadge
var on_level := Callable() # (XpBar.level_up: a new level gets the middle of the screen too, 1.31.0)


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.card("paper", true, 18, 12))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = 290
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -24
	offset_top = 34
	z_index = 5 # over the edge of the results board
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 5)
	add_child(col)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	_badge = LevelBadge.new(1, 44.0)
	row.add_child(_badge)
	_title = Label.new()
	_title.label_settings = UiTheme.marker_settings(28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	_gain = Label.new()
	_gain.label_settings = UiTheme.marker_settings(24, UiTheme.GREEN)
	row.add_child(_gain)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 16)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("fill", UiTheme.dymo_box(0, 0, UiTheme.GREEN))
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_bar)
	_new = Label.new()
	_new.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_new.add_theme_font_size_override("font_size", 18)
	_new.add_theme_color_override("font_color", UiTheme.INK)
	col.add_child(_new)
	hide()


func earned(from: int, to: int) -> void:
	_from = from
	_to = to
	_t = 0.0
	_level = Progress.at(from)[0]
	_gain.text = "+%d XP" % (to - from)
	_new.hide()


## `may`: nothing else fills the screen right now (RoundMoments: the film of the play has ended).
func update(delta: float, may: bool) -> void:
	if _t < 0.0 or (_t == 0.0 and not may):
		return
	if _t == 0.0:
		show()
		UiTheme.slap_in(self)
	_t += delta
	var total := int(lerpf(_from, _to, smoothstep(0.6, 2.2, _t)))
	var at := Progress.at(total)
	_title.text = " Level %d" % at[0]
	_badge.level = at[0]
	_bar.max_value = Progress.cost(at[0])
	_bar.value = at[1]
	if at[0] > _level:
		var got := Progress.unlocked(_level, at[0])
		_level = at[0]
		Sfx.play_ui(self, "level_up", -3.0)
		if on_level.is_valid():
			on_level.call(at[0], got)
		if not got.is_empty():
			_new.text = "New in your locker (Esc):\n" + "\n".join(PackedStringArray(got.map(func(u: Array) -> String: return Progress.title(u))))
			_new.show()
	if _t > SHOW:
		modulate.a = move_toward(modulate.a, 0.0, delta * 2.0)
		if modulate.a <= 0.0:
			_t = -1.0
			hide()
			modulate.a = 1.0
			reset_size()
