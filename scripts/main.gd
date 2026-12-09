extends Node
## Root scene: the main menu, and creates/destroys the Game node.
## The Game node must live at /root/Main/Game on every peer so RPCs,
## the spawner and synchronizers line up.

const GameScript := preload("res://scripts/game.gd")

var game: Node = null
var _menu: Control
var _name_edit: LineEdit
var _addr_edit: LineEdit
var _port_edit: LineEdit
var _status: Label
var _pause: CanvasLayer
var _host_box: VBoxContainer
var _map_pick: OptionButton
var _map_desc: Label
var _last_stand_check: CheckButton
var _night_check: CheckButton
var _host_sliders := {} # setting key -> HSlider


func _ready() -> void:
	if not Net.args.has("name") and Settings.player_name != "":
		Net.local_name = Settings.player_name
	_build_menu()
	_build_pause_menu()
	Net.connection_failed.connect(_back_to_menu)
	Net.server_disconnected.connect(func() -> void: _back_to_menu("Lost connection to the host."))
	if Net.args.has("quit-after"):
		get_tree().create_timer(float(Net.args["quit-after"])).timeout.connect(_quit)
	if Net.args.has("screenshot"): # --screenshot-delay=5 or a list like 4,8,12 (files get _1, _2, ... added)
		var delays := str(Net.args.get("screenshot-delay", "5")).split(",")
		var path := str(Net.args["screenshot"])
		for i in delays.size():
			var out := path if delays.size() == 1 else path.get_basename() + "_%d.png" % (i + 1)
			get_tree().create_timer(float(delays[i])).timeout.connect(_screenshot.bind(out))
	if Net.args.has("dedicated"):
		_host_dedicated()
	elif Net.args.has("host"):
		_host()
		if Net.args.has("open-menu"): # debug: for screenshots of the Esc menu
			_set_pause(true)
	elif Net.args.has("join"):
		var a = Net.args["join"]
		_addr_edit.text = "127.0.0.1" if a is bool else str(a)
		_join()


func _unhandled_input(event: InputEvent) -> void:
	if game == null:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_pause(not _pause.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("leave"):
		_back_to_menu("You left the game.")
	elif event is InputEventMouseButton and event.pressed and not _pause.visible \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_set_captured(true)
		get_viewport().set_input_as_handled()


func _host() -> void:
	Net.local_name = Net.clean_name(_name_edit.text, 1)
	var err := Net.host(int(_port_edit.text))
	if err != OK:
		_status.text = "Could not host (error %d). Is the port already in use?" % err
		return
	_start_game()


## `--dedicated`: run a server with no local player (e.g. headless on a spare PC).
## Any player can start rounds with Enter or by typing /start in chat.
func _host_dedicated() -> void:
	var err := Net.host(int(_port_edit.text), true)
	if err != OK:
		print("[PH] could not start dedicated server (error %d)" % err)
		get_tree().quit(1)
		return
	game = GameScript.new()
	game.name = "Game"
	add_child(game)
	_menu.hide()


func _join() -> void:
	Net.local_name = Net.clean_name(_name_edit.text, 0)
	var err := Net.join(_addr_edit.text.strip_edges(), int(_port_edit.text))
	if err != OK:
		_status.text = "Could not start connecting (error %d)." % err
		return
	# Create the world right away so it exists before the host replicates anything.
	_start_game()


func _start_game() -> void:
	if not Net.args.has("name"): # test runs pass --name; don't overwrite the player's saved name
		Settings.player_name = Net.local_name
		Settings.save()
	game = GameScript.new()
	game.name = "Game"
	add_child(game)
	_menu.hide()
	_set_captured(true)
	if Net.args.has("camera"): # debug: fixed camera for screenshots, "x,y,z,yaw_deg,pitch_deg"
		var v := str(Net.args["camera"]).split(",")
		var cam := Camera3D.new()
		cam.fov = 75.0
		game.add_child(cam)
		cam.position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		cam.rotation_degrees = Vector3(float(v[4]) if v.size() > 4 else 0.0, float(v[3]) if v.size() > 3 else 0.0, 0)
		cam.make_current.call_deferred()
		cam.set_meta("debug", true)


func _back_to_menu(message: String) -> void:
	if game:
		remove_child(game)
		game.queue_free()
		game = null
	if Net.is_online():
		Net.leave()
	_pause.hide()
	_menu.show()
	_status.text = message
	_set_captured(false)


func _set_captured(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


## Debug: `--screenshot=C:/path/shot.png --screenshot-delay=5` saves the screen (not in --headless).
func _screenshot(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("[PH] screenshot -> %s (%s)" % [path, error_string(err)])


func _set_pause(on: bool) -> void:
	_pause.visible = on
	if on:
		_refresh_host_box()
	if game and game.hud:
		game.hud.visible = not on
	_set_captured(not on)


## Esc menu: the game keeps running (it's multiplayer), the mouse is just freed.
func _build_pause_menu() -> void:
	_pause = CanvasLayer.new()
	_pause.layer = 10
	_pause.visible = false
	add_child(_pause)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.15, 0.95)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(380, 0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title := Label.new()
	title.text = "MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)

	_slider(box, "Mouse sensitivity", 0.2, 3.0, 0.05, Settings.mouse_sensitivity,
		func(v: float) -> void: Settings.mouse_sensitivity = v)
	_slider(box, "Field of view", 60.0, 110.0, 1.0, Settings.fov,
		func(v: float) -> void: Settings.fov = v)
	_slider(box, "Volume", 0.0, 1.0, 0.05, Settings.volume,
		func(v: float) -> void: Settings.volume = v)

	# Host-only match settings.
	_host_box = VBoxContainer.new()
	_host_box.add_theme_constant_override("separation", 8)
	box.add_child(_host_box)
	var sep := HSeparator.new()
	_host_box.add_child(sep)
	var host_title := Label.new()
	host_title.text = "Match settings (host)"
	host_title.add_theme_font_size_override("font_size", 22)
	_host_box.add_child(host_title)
	var map_label := Label.new()
	map_label.text = "Map (changes now in the lobby, otherwise next round)"
	_host_box.add_child(map_label)
	_map_pick = OptionButton.new()
	for i in MapBuilder.count():
		_map_pick.add_item(MapBuilder.map_name(i), i)
	_map_pick.item_selected.connect(func(i: int) -> void:
		if game:
			game.set_match_setting("map", i)
		_map_desc.text = MapBuilder.desc(i))
	_host_box.add_child(_map_pick)
	_map_desc = Label.new()
	_map_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_desc.modulate = Color(1, 1, 1, 0.65)
	_map_desc.add_theme_font_size_override("font_size", 14)
	_map_desc.text = MapBuilder.desc(Settings.host_map)
	_host_box.add_child(_map_desc)
	_host_sliders["hide_time"] = _slider(_host_box, "Hiding time (s)", 10.0, 90.0, 5.0, Settings.host_hide_time,
		_host_setting.bind("hide_time"))
	_host_sliders["hunt_time"] = _slider(_host_box, "Hunting time (s)", 60.0, 600.0, 30.0, Settings.host_hunt_time,
		_host_setting.bind("hunt_time"))
	_host_sliders["players_per_hunter"] = _slider(_host_box, "Players per hunter", 2.0, 6.0, 1.0,
		Settings.host_players_per_hunter,
		_host_setting.bind("players_per_hunter"))
	_host_sliders["match_rounds"] = _slider(_host_box, "Rounds per match", 1.0, 20.0, 1.0,
		Settings.host_match_rounds,
		_host_setting.bind("match_rounds"))
	_last_stand_check = CheckButton.new()
	_last_stand_check.text = "Last Stand (sniper for the last prop)"
	_last_stand_check.button_pressed = Settings.host_last_stand
	_last_stand_check.toggled.connect(func(on: bool) -> void:
		if game:
			game.set_match_setting("laststand", on))
	_host_box.add_child(_last_stand_check)
	_night_check = CheckButton.new()
	_night_check.text = "Night (dark map, lamps lit, hunter flashlights)"
	_night_check.button_pressed = Settings.host_night
	_night_check.toggled.connect(func(on: bool) -> void:
		if game:
			game.set_match_setting("night", on))
	_host_box.add_child(_night_check)
	var sep2 := HSeparator.new()
	box.add_child(sep2)

	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size.y = 44
	resume.pressed.connect(_set_pause.bind(false))
	box.add_child(resume)
	var leave := Button.new()
	leave.text = "Leave game"
	leave.custom_minimum_size.y = 44
	leave.pressed.connect(func() -> void: _back_to_menu("You left the game."))
	box.add_child(leave)


func _host_setting(value: Variant, key: String) -> void:
	if game:
		game.set_match_setting(key, value)


func _refresh_host_box() -> void:
	_host_box.visible = game != null and multiplayer.is_server() and Net.is_online()
	if not _host_box.visible:
		return
	_map_pick.select(game.map_id)
	_map_desc.text = MapBuilder.desc(game.map_id)
	_last_stand_check.set_pressed_no_signal(game.last_stand_on)
	_night_check.set_pressed_no_signal(game.night)
	for key in _host_sliders:
		_host_sliders[key].set_value_no_signal(float(game.get(key)))
		_host_sliders[key].value_changed.emit(float(game.get(key))) # refresh its label


func _slider(parent: Control, text: String, lo: float, hi: float, step: float, value: float, apply: Callable) -> HSlider:
	var label := Label.new()
	parent.add_child(label)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size.y = 28
	parent.add_child(s)
	var refresh := func(v: float) -> void:
		label.text = "%s: %s" % [text, str(roundi(v)) if step >= 1.0 else str(snappedf(v, step))]
	refresh.call(value)
	s.value_changed.connect(func(v: float) -> void:
		refresh.call(v)
		apply.call(v)
		if not Net.args.has("name"):
			Settings.save())
	return s


func _quit() -> void:
	print("[PH] %s: quitting (quit-after)" % Net.local_name)
	get_tree().quit()


func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)

	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.1, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	var title := Label.new()
	title.text = "PROP HUNT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	box.add_child(title)

	var sub := Label.new()
	sub.text = "Hide as furniture. Find the furniture that moves."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.7)
	box.add_child(sub)

	_name_edit = _field(box, "Your name", Net.local_name)
	_addr_edit = _field(box, "Host address (to join)", "127.0.0.1")
	_port_edit = _field(box, "Port", str(Net.args.get("port", PH.DEFAULT_PORT)))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var host_btn := Button.new()
	host_btn.text = "Host game"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size.y = 44
	host_btn.pressed.connect(_host)
	row.add_child(host_btn)
	var join_btn := Button.new()
	join_btn.text = "Join game"
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.custom_minimum_size.y = 44
	join_btn.pressed.connect(_join)
	row.add_child(join_btn)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "Host shares their IP; friends join it. UDP port %d." % PH.DEFAULT_PORT
	_status.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_status)


func _field(parent: Control, label_text: String, value: String) -> LineEdit:
	var l := Label.new()
	l.text = label_text
	parent.add_child(l)
	var e := LineEdit.new()
	e.text = value
	e.custom_minimum_size.y = 36
	parent.add_child(e)
	return e
