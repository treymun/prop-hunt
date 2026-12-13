class_name UpdateCard
extends PanelContainer
## The card in the corner of the main menu that offers a new version (1.28.0). What it shows follows `Updater.state`.

signal restart_wanted

const WIDTH := 400.0

var up: Updater
var _tag: Label
var _title: Label
var _text: Label
var _small: Label # under the news: why it matters
var _bar: ProgressBar
var _go: Button
var _other: Button
var _later := false
var _shown := -1


func _init(updater: Updater) -> void:
	up = updater


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.card("paper", false, 24, 18))
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -16
	offset_bottom = -52
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = WIDTH
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_tag = UiTheme.dymo_label("New version", 15, UiTheme.GREEN)
	box.add_child(_tag)
	_title = Label.new()
	_title.label_settings = UiTheme.marker_settings(27)
	box.add_child(_title)
	_text = Label.new()
	_text.custom_minimum_size.x = WIDTH
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 18)
	_text.add_theme_color_override("font_color", UiTheme.INK)
	box.add_child(_text)
	_small = Label.new()
	_small.custom_minimum_size.x = WIDTH
	_small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_small.add_theme_font_size_override("font_size", 15)
	_small.add_theme_color_override("font_color", Color(UiTheme.INK, 0.7))
	_small.hide()
	box.add_child(_small)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 22
	_bar.show_percentage = false
	for part: Array in [["background", Color(UiTheme.INK, 0.18)], ["fill", UiTheme.GREEN]]:
		var s := StyleBoxFlat.new()
		s.bg_color = part[1]
		s.set_corner_radius_all(5)
		_bar.add_theme_stylebox_override(part[0], s)
	_bar.max_value = 1.0
	_bar.step = 0.0
	box.add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_go = Button.new()
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go.custom_minimum_size.y = 42
	_go.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.FLUORO)) # (as "Practice vs bots")
	_go.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.ORANGE))
	_go.pressed.connect(_on_go)
	row.add_child(_go)
	_other = Button.new()
	_other.pressed.connect(_on_other)
	row.add_child(_other)
	hide()
	up.changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	if visible and up.state == Updater.LOADING:
		_progress()


## The player was just told that they need a newer version: "Not now" is over.
func remind() -> void:
	_later = false
	if up.state != Updater.IDLE:
		_refresh()


## Just updated: say so once, until it is clicked away.
func show_done(version: String) -> void:
	_small.hide()
	_text.show()
	_tag.text = "Updated"
	_title.text = "You now have %s" % version
	_text.text = "Friends need the same version to play with you. They get this button too."
	_bar.hide()
	_go.hide()
	_other.text = "OK"
	_fit()


func _progress() -> void:
	var size := maxi(int(up.found["size"]), 1)
	_bar.value = float(up.got()) / size
	_text.text = "%d of %d MB%s" % [Updater.mb(up.got()), Updater.mb(size), _time(up.seconds_left())]


static func _time(s: float) -> String:
	if s > 36000.0:
		return ""
	if s < 60.0:
		return "  ·  less than a minute left"
	return "  ·  about %d min left" % ceili(s / 60.0)


func _refresh() -> void:
	var s := up.state
	if s == Updater.IDLE or (_later and s == Updater.NEWER):
		hide()
		return
	var v := str(up.found.get("version", ""))
	_tag.text = "New version"
	_bar.visible = s in [Updater.LOADING, Updater.PROVING]
	_text.visible = s != Updater.NEWER or not up.found.get("notes", []).is_empty()
	_small.visible = s == Updater.NEWER
	_go.visible = not _bar.visible
	_go.disabled = false
	_other.visible = s != Updater.PROVING
	match s:
		Updater.NEWER:
			_title.text = "Prop Hunt %s is out" % v
			var lines: PackedStringArray = []
			for n: String in up.found.get("notes", []):
				lines.append("•  " + n)
			_text.text = "\n".join(lines)
			_small.text = "You have %s. To play together, everybody needs the same version." % up.mine
			_go.text = "Update now  (%d MB)" % Updater.mb(up.found["size"])
			_other.text = "Not now"
		Updater.LOADING:
			_title.text = "Getting %s..." % v
			_other.text = "Stop"
			_progress()
		Updater.PROVING:
			_title.text = "Checking %s..." % v
			_text.text = "Making sure that everything came through."
			_bar.value = 1.0
		Updater.READY:
			_title.text = "%s is ready" % v
			_text.text = up.problem if up.problem != "" else "The game closes and comes back as the new version. Your name, settings and levels stay."
			_go.text = "Restart now"
			_other.text = "Later"
		Updater.FAILED, Updater.NO_ROOM:
			_title.text = "That did not work"
			_text.text = up.problem
			_go.text = "Try again"
			_other.text = "Download page"
	_fit()


## (wrapping labels ask for too much height until they have their width)
func _fit() -> void:
	var first := not visible
	show()
	modulate.a = 0.0 if first else 1.0
	await get_tree().process_frame
	reset_size()
	if first:
		modulate.a = 1.0
		UiTheme.slap_in(self)


func _on_go() -> void:
	if up.state == Updater.READY:
		_go.disabled = true
		restart_wanted.emit()
	else:
		up.start()


func _on_other() -> void:
	match up.state:
		Updater.LOADING:
			up.cancel()
		Updater.FAILED, Updater.NO_ROOM:
			OS.shell_open(Updater.PAGE)
		_:
			_later = up.state != Updater.IDLE
			hide()
