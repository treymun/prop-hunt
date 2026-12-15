class_name KitBoard
extends VBoxContainer
## The row of tools under the hunters' waiting board: press a number, the picked one is yellow (HunterKit).

const WIDE := 318.0

var game: Node
var _cards: Array[PanelContainer] = []
var _keys: Array[Label] = []
var _names: Array[Label] = []
var _on: StyleBox
var _off: StyleBox
var _was := -2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -690
	offset_right = 690
	offset_top = 128
	offset_bottom = 290
	add_child(UiTheme.dymo_label("Pick one extra tool for this round", 19, UiTheme.DYMO, Control.SIZE_SHRINK_CENTER))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	_off = UiTheme.card("paper_tape", true, 16, 10)
	_on = UiTheme.card("sticker", true, 16, 10)
	for i in HunterKit.NAMES.size():
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.custom_minimum_size = Vector2(WIDE, 124)
		card.pivot_offset = Vector2(WIDE * 0.5, 62)
		row.add_child(card)
		_cards.append(card)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 10)
		col.add_child(head)
		var key := UiTheme.dymo_label("%d" % (i + 1), 17)
		head.add_child(key)
		_keys.append(key)
		var title := Label.new()
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.label_settings = UiTheme.marker_settings(23, UiTheme.INK)
		title.text = HunterKit.NAMES[i]
		head.add_child(title)
		_names.append(title)
		var body := Label.new()
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := LabelSettings.new()
		s.font = UiTheme.body()
		s.font_size = 19
		s.font_color = UiTheme.INK
		body.label_settings = s
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = WIDE - 36
		body.text = HunterKit.text(i, int(game.rule("grenades")) if game != null else 1)
		col.add_child(body)


func update(kit: int) -> void:
	for i in _keys.size():
		_keys[i].text = Net.key_text("weapon_%d" % (i + 1))
	if kit == _was:
		return
	var first := _was == -2
	_was = kit
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", _on if i == kit else _off)
		_cards[i].modulate = Color.WHITE if i == kit else Color(0.72, 0.7, 0.67)
		_cards[i].rotation_degrees = -1.2 if i == kit else 0.0
	if not first and kit >= 0:
		UiTheme.slap_in(_cards[kit])
