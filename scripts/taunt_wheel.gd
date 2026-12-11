extends Control
## The taunt wheel (1.17.0), drawn while a prop holds the taunt key: three price tags around the
## crosshair - small (left), medium (top), big (right) - with their points and how loud they are.
## The mouse (or 1/2/3) picks one; releasing the key taunts. While the last taunt cools down the
## centre shows how long is left. The choosing itself is in player.gd (_taunt_wheel_input).

const OFFSETS := [Vector2(-190, 8), Vector2(0, -118), Vector2(190, 8)]
const LOUDNESS := ["quiet", "louder", "loudest"]

var game: Node
var _tags: Array = [] # [PanelContainer, title Label, sub Label]
var _centre: Label
var _shown := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in PH.TAUNT_TIERS.size():
		var t: Dictionary = PH.TAUNT_TIERS[i]
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(card)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(box)
		var title := Label.new()
		title.text = "%d  %s  +%d" % [i + 1, str(t["name"]).to_upper(), int(t["points"])]
		title.add_theme_font_override("font", UiTheme.marker())
		title.add_theme_font_size_override("font_size", 26)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		var sub := Label.new()
		sub.text = "%s  -  %s" % [LOUDNESS[i], PH.plural(int(t["sounds"]), "sound")]
		sub.add_theme_font_size_override("font_size", 16)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sub)
		_tags.append([card, title, sub])
	_centre = Label.new()
	_centre.label_settings = UiTheme.marker_settings(22, UiTheme.PAPER, 6, UiTheme.INK)
	_centre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_centre)
	visible = false


func _process(_delta: float) -> void:
	var me: Node = game.local_player() if game else null
	var open: bool = me != null and me.taunt_wheel_open
	if open != _shown:
		_shown = open
		visible = open
		if open:
			print("[PH] %s: taunt wheel open" % Net.local_name)
	if not open:
		return
	var vp := get_viewport_rect().size
	var mid := vp * 0.5
	var cd: float = me.taunt_cooldown_left()
	for i in _tags.size():
		var card: PanelContainer = _tags[i][0]
		var picked: bool = i == me.taunt_pick
		card.add_theme_stylebox_override("panel", UiTheme.card("sticker" if picked else "paper", true, 16, 8))
		for l: Label in [_tags[i][1], _tags[i][2]]:
			l.add_theme_color_override("font_color", UiTheme.INK if cd <= 0.0 else UiTheme.INK_SOFT)
		card.scale = Vector2.ONE * (1.12 if picked else 1.0)
		var sz := card.get_combined_minimum_size()
		card.size = sz
		card.pivot_offset = sz * 0.5
		card.position = mid + (OFFSETS[i] as Vector2) - sz * 0.5
	_centre.text = ("Ready in %.1f s" % cd) if cd > 0.0 else "Release to taunt"
	_centre.size = Vector2(320, 40)
	_centre.position = mid + Vector2(-160, 46)
