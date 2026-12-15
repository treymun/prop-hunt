class_name PackScreen
extends CanvasLayer
## Before the menu, when packs are missing (1.31.1, see data_packs.gd): fetches them one after the other with the update
## button's downloader, shows how far it is, and opens each one once it is proven. `run()` returns when all are here.

signal done

var packs: Node # the Packs autoload
var test_url := ""
var _up: Updater
var _total := 0
var _before := 0 # bytes of packs that are already finished
var _title: Label
var _text: Label
var _small: Label
var _bar: ProgressBar
var _again: Button
var _page: Button


func _init(packs_node: Node, test := "") -> void:
	packs = packs_node
	test_url = test
	layer = 120


func _ready() -> void:
	var back := TextureRect.new()
	back.texture = UiTheme.cardboard_tile()
	back.stretch_mode = TextureRect.STRETCH_TILE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card("paper", false, 30, 24))
	center.add_child(card)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 560
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(UiTheme.dymo_label("Prop Hunt %s" % packs.version, 16, UiTheme.DYMO))
	_title = Label.new()
	_title.label_settings = UiTheme.marker_settings(34)
	_title.text = "Getting the rest of the game"
	box.add_child(_title)
	_text = Label.new()
	_text.custom_minimum_size.x = 560
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 20)
	_text.add_theme_color_override("font_color", UiTheme.INK)
	box.add_child(_text)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = 24
	_bar.show_percentage = false
	for part: Array in [["background", Color(UiTheme.INK, 0.18)], ["fill", UiTheme.GREEN]]:
		var s := StyleBoxFlat.new()
		s.bg_color = part[1]
		s.set_corner_radius_all(5)
		_bar.add_theme_stylebox_override(part[0], s)
	_bar.max_value = 1.0
	_bar.step = 0.0
	box.add_child(_bar)
	_small = Label.new()
	_small.add_theme_font_size_override("font_size", 17)
	_small.add_theme_color_override("font_color", Color(UiTheme.INK, 0.7))
	box.add_child(_small)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_again = Button.new()
	_again.text = "Try again"
	_again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again.custom_minimum_size.y = 42
	_again.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.FLUORO))
	_again.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.ORANGE))
	_again.pressed.connect(_next)
	_again.hide()
	row.add_child(_again)
	_page = Button.new()
	_page.text = "Download page"
	_page.pressed.connect(func() -> void: OS.shell_open(Updater.PAGE))
	_page.hide()
	row.add_child(_page)
	var quit := Button.new()
	quit.text = "Quit"
	quit.pressed.connect(func() -> void: get_tree().quit())
	row.add_child(quit)
	_total = packs.bytes_missing()
	_text.text = "This version comes in more than one file: %s still have to come over (%d MB). Only this once; later updates bring only what changed." \
			% [packs.what_missing(), Updater.mb(_total)]
	_clear_parts()
	_next.call_deferred()


func _process(_delta: float) -> void:
	if _up == null or _up.state != Updater.LOADING:
		return
	var got := _before + _up.got()
	_bar.value = float(got) / maxi(_total, 1)
	var left := (_total - got) / _up.rate if _up.rate > 1000.0 else INF
	_small.text = "%d of %d MB%s%s" % [Updater.mb(got), Updater.mb(_total),
			"  ·  %.1f MB/s" % (_up.rate / 1048576.0) if _up.rate > 1000.0 else "", UpdateCard._time(left)]


## The next missing pack, until there are none.
func _next() -> void:
	_again.hide()
	_page.hide()
	_title.text = "Getting the rest of the game"
	while not packs.missing.is_empty():
		var p: Dictionary = packs.missing[0]
		var why := await _fetch(p)
		if why != "":
			_title.text = "That did not work"
			_small.text = why
			_again.show()
			_page.show()
			return
		packs.missing.remove_at(0)
		_before += int(p["size"])
	print("[PH] packs: all here")
	done.emit()
	queue_free()


## One pack: fetched, proven, put in its place and opened. "" when that worked, else what to tell the player.
func _fetch(p: Dictionary) -> String:
	var path: String = packs.path_of(p)
	if _up != null:
		_up.queue_free()
	_up = Updater.new(packs.version, OS.get_executable_path(), test_url)
	_up.part_file = "%s-%s.part" % [path.get_basename(), str(p["sha"]).substr(0, 8)]
	var base := _up.files_url if _up.files_url == Updater.FILES else _up.files_url + "download/"
	_up.found = {"version": packs.version, "url": base + "v%s/%s" % [packs.version, p["name"]], "size": int(p["size"]), "sha": str(p["sha"])}
	_up.state = Updater.NEWER
	add_child(_up)
	print("[PH] packs: fetching %s (%d MB)" % [p["name"], Updater.mb(int(p["size"]))])
	_up.start()
	while not _up.state in [Updater.READY, Updater.FAILED, Updater.NO_ROOM, Updater.NEWER]:
		if _up.state == Updater.PROVING:
			_small.text = "Checking that the %s came through whole..." % str(p.get("what", "file"))
		await _up.changed
	if _up.state != Updater.READY:
		return _up.problem if _up.problem != "" else "The download stopped."
	if (FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK) or DirAccess.rename_absolute(_up.part_file, path) != OK:
		return "Windows would not let the game put %s in its folder. Close other Prop Hunt windows and try again." % p["name"]
	var f := FileAccess.open(path + ".sha256", FileAccess.WRITE)
	if f == null:
		return "Windows does not let the game write into its own folder. Get the game from the download page instead."
	f.store_string(str(p["sha"]) + "\n")
	f.close()
	if not packs.open(p):
		return "%s came over but would not open. Please try again." % p["name"]
	return ""


## Parts of packs that this version no longer wants.
func _clear_parts() -> void:
	var d := DirAccess.open(packs.dir)
	if d == null:
		return
	var keep: PackedStringArray = []
	for p: Dictionary in packs.missing:
		keep.append("%s-%s.part" % [str(p["name"]).get_basename(), str(p["sha"]).substr(0, 8)])
	for f in d.get_files():
		if f.begins_with("PropHunt_") and f.ends_with(".part") and not f in keep:
			d.remove(f)
