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
const LEFT := "You left the game." # (the one reason for being back in the menu that needs no card)
var _status: Label
var _note: PanelContainer # the main menu's big message: why you are back here, or what went wrong
var _note_text: Label
var _pause: CanvasLayer
var _pause_card: PanelContainer # slapped in when the settings open
var _last_hover_ms := 0
var _resume_btn: Button # "Resume" in a game, "Back" when the settings were opened from the main menu
var _leave_btn: Button
var _quit_btn: Button
var _more_row: HBoxContainer
var _pause_title: Control
var _pause_game_title: Control
var _leave_ask: PanelContainer # host with other players: leaving ends their game too
var _leave_quits := false # the question is about quitting to the desktop, not the main menu
var _leave_ask_text: Label
var _host_box: VBoxContainer
var _bots_box: VBoxContainer # inside it: only on the host's own machine
var _motd_box: VBoxContainer # inside it: the host and admins
var _host_note: Label # "you were here first..."
var _mode_boxes: Array[Control] = [] # mode -> what one can change about it
var _rule_shows := {} # "tdm/health" -> shows a value on its line (MatchRules)
var _host_checks := {} # setting key -> CheckButton
var _host_refreshing := false # the menu is only showing the values the game has
var _map_pick: OptionButton
var _map_desc: Label
var _weather_pick: OptionButton
var _motd_edit: LineEdit
var _host_sliders := {} # setting key -> HSlider
var _tabs: TabContainer # Esc menu pages: Controls, Video, Audio, HUD, Match (host)
var _people_page: Control # the Players tab page, hidden in the main menu
var _host_tab: Control # the Match tab page, hidden for clients
var _menu_music: AudioStreamPlayer # the theme tune: only while the menu is up
var _menu_world: Node3D # the map and the little scene behind the main menu (menu_scene.gd)
var _starting := false # a menu button is already starting a game
var _help: HowToPlay # over the main menu and the Esc menu
var _controls_panel: PanelContainer
var _rebind_buttons := {} # action -> Button in the controls panel
var _rebind_action := "" # action waiting for the next key press
var _rebind_button: Button
var _lan_list: VBoxContainer # "Games on your network" rows
var _lan_hint: Label
var _lan_sig := "" # what the list currently shows, to avoid rebuilding it every frame
var _lan_timer := 0.0
var _official_btn: Button
var _official_dot: TextureRect
var _official_label: Label
var _official_sig := ""
var _updater: Updater # the update button (a window with a real program behind it only)
var _update_card: UpdateCard
var _discover_pending := false # --discover-join: wait for a beacon, then join it
var _discover_name := ""
var _discover_wait := 0.0
var _discover_timeout_logged := false
const MENU_MAP := 4 # the open-air Playground
func _exit_tree() -> void:
	# Stop every player and release the loaded sound files before the engine checks for leaks:
	# an .ogg still playing at quit leaves its playback object behind (smoke fails on that).
	for t in ["AudioStreamPlayer", "AudioStreamPlayer3D"]:
		for n in get_tree().root.find_children("*", t, true, false):
			n.stop()
			n.stream = null
	Sfx.clear_cache()
	StreakLook.clear_cache()
	BotLauncher.stop_all()


func _ready() -> void:
	ThemeDB.get_default_theme().merge_with(UiTheme.build()) # one shared look for every menu control
	# 1.31.1: the guns and the props are files of their own beside the program; any that are missing come first.
	if not Packs.missing.is_empty():
		var screen := PackScreen.new(Packs, str(Net.args.get("update-url", "")))
		add_child(screen)
		await screen.done
	if Net.args.has("pack-check"): # (tools/build.ps1) every file of every pack loads
		Packs.check_all()
		get_tree().quit()
		return
	# Prop models load on worker threads while the menu is up (tool scripts never get here, so
	# they do not quit with loads still running).
	PropLibrary.warm_models()
	# Debug hook: --crosshair=red,1.5 previews a preset for screenshots (never saves it).
	if Net.args.has("crosshair"):
		var cross := str(Net.args["crosshair"]).split(",")
		var color_name := cross[0].to_lower() if cross.size() > 0 else ""
		if PH.CROSSHAIR_COLORS.has(color_name):
			Settings.crosshair_color = color_name
		if cross.size() > 1:
			Settings.crosshair_size = clampf(float(cross[1]), PH.CROSSHAIR_SIZE_MIN, PH.CROSSHAIR_SIZE_MAX)
		print("[PH] crosshair preset: %s %.2fx (test arg)" % [Settings.crosshair_color, Settings.crosshair_size])
	# Debug hook: --graphics=low|medium|high previews a quality level for screenshots (never saves it).
	if Net.args.has("graphics"):
		var gname := str(Net.args["graphics"]).to_lower().capitalize()
		var gidx := PH.GRAPHICS_QUALITY_NAMES.find(gname)
		if gidx >= 0:
			Settings.graphics_quality = gidx
			MapBuilder.refresh_graphics()
			print("[PH] graphics quality: %s (test arg)" % PH.GRAPHICS_QUALITY_NAMES[gidx])
	# Debug hook: --vsync=0 turns VSync off for this run only (uncapped FPS checks; never saves it).
	if Net.args.has("vsync") and str(Net.args["vsync"]) == "0":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		print("[PH] vsync off (test arg)")
	if not Net.args.has("name") and Settings.player_name != "":
		Net.local_name = Settings.player_name
	if Net.args.has("practice-bot") and not Net.args.has("vsync"):
		Engine.max_fps = 30 # a headless loop would otherwise spin a whole core (physics stays 60 Hz)
	_help = HowToPlay.new()
	add_child(_help)
	_build_menu()
	_build_pause_menu()
	_set_up_updates()
	_build_menu_world.call_deferred()
	# A menu client listens for LAN game beacons. `--discover-join[=NAME]` waits for one and
	# joins through it (the beacon carries the real game port).
	if Net.args.has("discover-join"):
		Net.lan_start_discovery()
		_discover_pending = true
		var want: Variant = Net.args["discover-join"]
		_discover_name = "" if want is bool else str(want)
	elif not (Net.args.has("host") or Net.args.has("join") or Net.args.has("dedicated")):
		Net.lan_start_discovery()
	if not (Net.args.has("host") or Net.args.has("join") or Net.args.has("dedicated") or Net.args.has("practice")):
		Net.official_probe_start() # the Official server button's online check
	if Net.args.has("open-help"): # debug: screenshot the How to play panel
		_help.show_card.call_deferred(true, int(Net.args["open-help"]) if str(Net.args["open-help"]).is_valid_int() else -1)
	Net.connection_failed.connect(_back_to_menu)
	Net.server_disconnected.connect(func() -> void:
		if Net.lost_hosting and Net.args.has("dedicated"):
			_reopen_server()
		elif Net.lost_hosting:
			_back_to_menu("Your game lost its network connection. Host it again and your friends can rejoin.")
		else:
			_back_to_menu(Net.official_down_text(true) if Net.joining_official else "Lost connection to the host."))
	if Net.args.has("quit-after"):
		get_tree().create_timer(float(Net.args["quit-after"])).timeout.connect(_quit)
	if Net.args.has("quit-file"): # (tools/smoke_test.ps1, 1.31.1) the test has seen all it checks: quit as --quit-after would
		var watch := Timer.new()
		watch.wait_time = 0.5
		add_child(watch)
		watch.timeout.connect(func() -> void:
			if FileAccess.file_exists(str(Net.args["quit-file"])):
				watch.stop()
				_quit())
		watch.start()
	if Net.args.has("screenshot"): # --screenshot-delay=5 or a list like 4,8,12 (files get _1, _2, ... added)
		var delays := str(Net.args.get("screenshot-delay", "5")).split(",")
		var path := str(Net.args["screenshot"])
		for i in delays.size():
			var out := path if delays.size() == 1 else path.get_basename() + "_%d.png" % (i + 1)
			get_tree().create_timer(float(delays[i])).timeout.connect(_screenshot.bind(out))
	if Net.args.has("dedicated"):
		_host_dedicated()
	elif Net.args.has("practice"): # same as the menu's Practice vs bots button
		_practice()
	elif Net.args.has("host"):
		if Net.args.has("menu-wait"): # debug: sit in the main menu first, as a player would
			await get_tree().create_timer(float(Net.args["menu-wait"])).timeout
		_host()
		if Net.args.has("open-menu"): # debug: for screenshots of the Esc menu (--open-menu=N picks a tab)
			_debug_menu()
	elif Net.args.has("official-join"): # test hook: press Official server after N s (default 4)
		var wait = Net.args["official-join"]
		await get_tree().create_timer(4.0 if wait is bool else float(wait)).timeout
		_join_official()
	elif Net.args.has("join"):
		var a = Net.args["join"]
		_addr_edit.text = "127.0.0.1" if a is bool else str(a)
		_join()
		if Net.args.has("open-menu"):
			get_tree().create_timer(6.0).timeout.connect(_debug_menu)
			if Net.args.has("menu-closes"): # test hook (smoke LB): and close it after so many seconds
				get_tree().create_timer(6.0 + float(Net.args["menu-closes"])).timeout.connect(_set_pause.bind(false))
	elif Net.args.has("open-menu"): # debug: the main menu's Settings (no game running)
		_debug_menu.call_deferred()
	if Net.args.has("open-help"): # debug: ...a page of How to play
		_help.show_card.call_deferred(true, int(Net.args["open-help"]))
	if Net.args.has("ask-practice"): # debug: ...what "Practice vs bots" asks
		_ask_practice.call_deferred()
	if Net.args.has("open-controls"): # debug: screenshot the key rebinding panel
		_set_pause.call_deferred(true)
		_show_controls.call_deferred(true)


func _debug_menu() -> void:
	_set_pause(true)
	if str(Net.args["open-menu"]).is_valid_int():
		_tabs.current_tab = int(Net.args["open-menu"])
		if Net.args.has("menu-scroll"): # how far down the page, in pixels
			(_tabs.get_current_tab_control() as ScrollContainer).set_deferred("scroll_vertical", int(Net.args["menu-scroll"]))


## Rebinding listens here, before the GUI, so a mouse click on the panel can become the binding
## (mouse buttons were not bindable before 1.15.0; shoot and aim were not listed at all).
func _input(event: InputEvent) -> void:
	if _rebind_action == "":
		return
	var code := 0
	var cancel := false
	if event is InputEventKey and event.pressed and not event.echo:
		code = (event as InputEventKey).physical_keycode
		if code == 0:
			code = (event as InputEventKey).keycode
		cancel = code == KEY_ESCAPE
	elif event is InputEventMouseButton and event.pressed:
		code = -int((event as InputEventMouseButton).button_index)
	else:
		return
	if code != 0 and not cancel:
		Net.set_binding(_rebind_action, code)
		if not Net.args.has("name"):
			Settings.save()
		print("[PH] rebind: %s -> %s" % [_rebind_action, Net.key_text(_rebind_action)])
	if _rebind_button:
		_rebind_button.text = Net.key_text(_rebind_action)
	_rebind_action = ""
	_rebind_button = null
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _rebind_action != "": # waiting for a new key in the controls panel (see _input)
		return
	if _help.is_open():
		if event.is_action_pressed("ui_cancel"):
			_help.show_card(false)
			get_viewport().set_input_as_handled()
		return
	if _leave_ask != null and _leave_ask.visible and event.is_action_pressed("ui_cancel"):
		_leave_ask.hide()
		get_viewport().set_input_as_handled()
		return
	if _controls_panel != null and _controls_panel.visible and event.is_action_pressed("ui_cancel"):
		_show_controls(false)
		get_viewport().set_input_as_handled()
		return
	if game == null:
		if _practice_ask != null and _practice_ask.visible and event.is_action_pressed("ui_cancel"):
			_practice_ask.hide()
			get_viewport().set_input_as_handled()
			return
		if _pause.visible and event.is_action_pressed("ui_cancel"):
			_set_pause(false)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		_set_pause(not _pause.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("leave"): # (1.32.0) the host asks first, like the menu's button: friends are in this game too
		_ask_leave(false)
	elif event is InputEventMouseButton and event.pressed and not _pause.visible \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_set_captured(true)
		get_viewport().set_input_as_handled()


## The menu's own buttons: put the map's card up first, so the wait while the map is built shows
## where you are going instead of a frozen menu.
func _with_card(start: Callable) -> void:
	if _starting or DisplayServer.get_name() == "headless":
		return
	_starting = true
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var card := MomentCards.LoadingCard.new()
	layer.add_child(card)
	card.show_map(clampi(int(Net.args.get("map", Settings.host_map)), 0, MapBuilder.count() - 1), Settings.host_night)
	await get_tree().process_frame
	await get_tree().process_frame
	start.call()
	_starting = false
	await get_tree().process_frame
	var tw := layer.create_tween()
	tw.tween_interval(0.25 if game else 0.0) # (no game: the port was busy, the menu says so)
	tw.tween_property(card, "modulate:a", 0.0, 0.35)
	tw.tween_callback(layer.queue_free)


## Main menu "Practice vs bots": host as usual, then the game adds the bots and starts.
func _practice() -> void:
	_host()
	if game:
		game.start_practice.call_deferred(mini(Settings.practice_bots, PH.MODE_MOST[game.mode] - 1))


var _mode_then: Callable # what the mode card starts once a mode is picked: practice, or hosting (1.32.0)


## "Practice vs bots" and "Host game" ask what to play first; the pick stays for the next time.
func _build_practice_ask() -> void:
	_practice_ask = _card_overlay(_menu, Vector2(760, 0))
	var col: VBoxContainer = _practice_ask.get_meta("column")
	col.add_child(_marker_title("What do you want to play?", 40, -2.0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(grid)
	for i in PH.MODE_NAMES.size():
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		var b := Button.new()
		b.text = PH.MODE_NAMES[i]
		b.custom_minimum_size = Vector2(330, 48)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(func() -> void:
			Settings.host_mode = i
			Settings.save()
			_show_mode(i)
			_practice_ask.hide()
			_with_card(_mode_then if _mode_then.is_valid() else _practice))
		cell.add_child(b)
		_click(b)
		var line := Label.new()
		line.text = PH.MODE_LINES[i]
		line.custom_minimum_size.x = 330
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size", 15)
		line.add_theme_color_override("font_color", UiTheme.INK_SOFT)
		cell.add_child(line)
	var tip := Label.new()
	tip.text = "The map, the rules and the bots: Esc > Match."
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 15)
	tip.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	col.add_child(tip)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(160, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func() -> void: _practice_ask.hide())
	col.add_child(back)
	_click(back)


func _ask_practice() -> void:
	_ask_mode(_practice)


## Host game (1.32.0): the same card first, then the game opens on that mode.
func _ask_host() -> void:
	_ask_mode(_host)


func _ask_mode(then: Callable) -> void:
	_mode_then = then
	if _practice_ask == null:
		_build_practice_ask()
	_practice_ask.show()
	UiTheme.slap_in(_overlay_card(_practice_ask))


func _host() -> void:
	Net.joining_official = false
	Net.local_name = Net.clean_name(_name_edit.text, 1)
	var err := Net.host(int(_port_edit.text))
	if err != OK:
		_show_note("Could not host (error %d). Is the port already in use?" % err)
		return
	_start_game()


## `--dedicated`: run a server with no local player (e.g. headless on a spare PC).
## Everybody says "ready" with Enter; who runs the match starts a round with it, or by typing /start in chat.
func _host_dedicated() -> void:
	var err := Net.host(int(_port_edit.text), true)
	if err != OK:
		print("[PH] could not start dedicated server (error %d)" % err)
		Sfx.quit_clean(get_tree(), 1)
		return
	_destroy_menu_world()
	_stop_menu_music()
	game = GameScript.new()
	game.name = "Game"
	add_child(game)
	_menu.hide()


## A dedicated server whose socket failed starts over at once, on the same port. (It used to sit in the main
## menu, where nobody could join and the service that restarts it saw a program that was still running.)
func _reopen_server() -> void:
	print("[PH] %s: the network socket failed - opening the server again" % Net.local_name)
	BotLauncher.stop_all()
	if game:
		remove_child(game)
		game.queue_free()
		game = null
	_host_dedicated.call_deferred()


func _join() -> void:
	if not Net.args.has("name"): # remember where this player likes to join, but never during test runs
		Settings.last_ip = _addr_edit.text.strip_edges()
		Settings.last_port = int(_port_edit.text)
	_join_to(_addr_edit.text.strip_edges(), int(_port_edit.text), false)


## The Official server button: the hosted server at PH.OFFICIAL_SERVER_ADDRESS/PORT, with the name
## in the name field. The address fields (a friend's game) are left as they were.
func _join_official() -> void:
	var t := Net.official_target()
	print("[PH] official server: joining %s:%d" % [t[0], t[1]])
	_join_to(str(t[0]), int(t[1]), true)


func _join_to(address: String, port: int, official: bool) -> void:
	var raw := _name_edit.text.replace("_", " ") if Net.args.has("practice-bot") else _name_edit.text
	Net.local_name = Net.clean_name(raw, 0)
	Net.joining_official = official
	var err := Net.join(address, port)
	if err != OK:
		_show_note(("There is no computer called \"%s\". Check the address." % address) if err == ERR_CANT_RESOLVE
			else "Could not start connecting (error %d)." % err)
		return
	# Create the world right away so it exists before the host replicates anything.
	_start_game()


func _start_game() -> void:
	Net.official_probe_stop()
	if not Net.args.has("name"): # test runs pass --name; don't overwrite the player's saved name
		Settings.player_name = Net.local_name
		Settings.save()
	_destroy_menu_world()
	_stop_menu_music()
	game = GameScript.new()
	game.name = "Game"
	add_child(game)
	_menu.hide()
	game.rules_changed.connect(_show_rules)
	game.match_host.changed.connect(func() -> void:
		if _pause.visible:
			_refresh_host_box())
	_set_captured(true)
	if Net.args.has("tour"): # debug: photographs every room, then quits
		MapTour.start(game)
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
	BotLauncher.stop_all()
	if game:
		remove_child(game)
		game.queue_free()
		game = null
	if Net.is_online():
		Net.leave()
	print("[PH] %s: back to menu (%s)" % [Net.local_name, message])
	for k in ["host", "join"]: # started straight into a game: from here on this is a normal main menu
		Net.args.erase(k)
	_pause.hide()
	_help.show_card(false)
	_help.game = null
	_menu.show()
	_build_menu_world.call_deferred()
	Net.lan_start_discovery() # look for LAN games again (the game window had the port closed)
	Net.official_probe_start()
	if _updater != null:
		_updater.check(message.contains("newer version"))
		if message.contains("newer version"):
			_update_card.remind()
	if message == LEFT:
		_note.hide()
	else:
		_show_note(message)
	_set_captured(false)


## The update button (1.28.0): finished programs with a window ask GitHub, and tests ask their own little server.
func _set_up_updates() -> void:
	var test := str(Net.args.get("update-url", ""))
	if test == "" and (not OS.has_feature("template") or DisplayServer.get_name() == "headless" or Net.args.has("name")
			or Net.args.has("dedicated") or Net.args.has("practice-bot")):
		return
	_updater = Updater.new(Net.game_version(), str(Net.args.get("update-exe", OS.get_executable_path())) if test != "" else OS.get_executable_path(), test)
	add_child(_updater)
	_update_card = UpdateCard.new(_updater)
	_menu.add_child(_update_card)
	_update_card.restart_wanted.connect(_restart_updated)
	if Net.args.has("updated"):
		_update_card.show_done(Net.game_version())
	_updater.clear_old()
	if test != "":
		_updater.start_with = str(Net.args.get("update-then", "")).split("|", false)
		if Net.args.has("update-go"):
			_updater.changed.connect(func() -> void:
				if _updater.state == Updater.NEWER:
					_updater.start.call_deferred()
				elif _updater.state == Updater.READY and _updater.problem == "" and str(Net.args["update-go"]) != "get":
					_restart_updated.call_deferred())
	_updater.check()


## The new version is here and checked: it takes our place, and we close.
func _restart_updated() -> void:
	PropLibrary.finish_warm() # (a model that is being read keeps our file busy)
	if await _updater.swap():
		_quit()


## Something went wrong, or you were sent back here: a card beside the menu until you click it or play again.
func _show_note(text: String) -> void:
	_note_text.text = text
	_note.modulate.a = 0.0
	_note.show()
	# (a wrapping label asks for far too much height until it has its width: fit the card once it knows)
	await get_tree().process_frame
	_note.reset_size()
	_note.modulate.a = 1.0
	UiTheme.slap_in(_note)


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
	if not on and game and _pause.visible and game.match_host.mine_all() and _motd_edit != null \
			and _motd_edit.text != str(game.motd):
		_host_setting(_motd_edit.text, "motd") # apply what was typed but not submitted
	var was_open := _pause.visible
	_pause.visible = on
	if on and not was_open:
		Sfx.play_ui(self, "ui_open", -2.0)
		UiTheme.slap_in(_pause_card)
	elif was_open and not on:
		Sfx.play_ui(self, "ui_close", -4.0)
	if on:
		_refresh_host_box()
	_resume_btn.text = "Resume" if game else "Back"
	_leave_btn.visible = game != null
	_more_row.visible = game != null
	_pause_title.visible = game == null
	_pause_game_title.visible = game != null
	_leave_ask.hide()
	if game == null: # opened from the main menu: settings replace the menu card, the scene plays on
		_menu.visible = not on
		print("[PH] settings %s from the main menu" % ("opened" if on else "closed"))
		return
	if game.hud:
		game.hud.visible = not on
	_set_captured(not on)
	_tell_lobby()


## Whoever runs the match is looking at its settings: the countdown to the next round holds (LobbyDesk).
func _tell_lobby() -> void:
	if game != null and game.lobby != null:
		game.lobby.menu_open(_pause.visible and _host_box.visible and _tabs.get_current_tab_control() == _host_tab)


## Esc menu: the game keeps running (it's multiplayer), the mouse is just freed.
func _build_pause_menu() -> void:
	_pause = CanvasLayer.new()
	_pause.layer = 10
	_pause.visible = false
	add_child(_pause)
	var bg := ColorRect.new()
	bg.color = UiTheme.DIM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.card("kraft", false, 30, 24))
	center.add_child(panel)
	_pause_card = panel
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	_pause_title = _marker_title("Settings", 44, -2.0)
	box.add_child(_pause_title)
	_pause_game_title = _marker_title("Game menu", 44, -2.0)
	_pause_game_title.hide()
	box.add_child(_pause_game_title)

	# One tab per topic. To add a setting: a var + load/save line in settings.gd, then one
	# _slider/_check/_option call in the right tab below (they save automatically).
	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(600, 470)
	box.add_child(_tabs)
	_tabs.tab_clicked.connect(func(_i: int) -> void: Sfx.play_ui(self, "ui_tab", -4.0)) # clicks only, not code
	_tabs.tab_changed.connect(func(_i: int) -> void: _tell_lobby())

	var controls := _tab("Controls")
	_header(controls, "Mouse")
	_slider(controls, "Mouse sensitivity", 0.2, 3.0, 0.05, Settings.mouse_sensitivity,
		func(v: float) -> void: Settings.mouse_sensitivity = v)
	_slider(controls, "Scoped sensitivity (sniper)", 0.3, 1.5, 0.05, Settings.scope_sensitivity,
		func(v: float) -> void: Settings.scope_sensitivity = v, "x")
	_check(controls, "Invert mouse Y", Settings.invert_y,
		func(on: bool) -> void: Settings.invert_y = on)
	_header(controls, "Props")
	_check(controls, "Freeze key toggles (off = hold to freeze)", Settings.freeze_toggle,
		func(on: bool) -> void: Settings.freeze_toggle = on)
	_header(controls, "Keys")
	var keys_btn := Button.new()
	keys_btn.text = "Change key bindings..."
	keys_btn.custom_minimum_size.y = 38
	keys_btn.pressed.connect(_show_controls.bind(true))
	controls.add_child(keys_btn)
	_click(keys_btn)

	var video := _tab("Video")
	_header(video, "Display")
	_check(video, "Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply_display())
	_check(video, "V-Sync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
		Settings.apply_display())
	var fps_names: Array = []
	for f: int in PH.MAX_FPS_CHOICES:
		fps_names.append("Unlimited" if f == 0 else "%d FPS" % f)
	_option(video, "Frame rate limit", fps_names, PH.MAX_FPS_CHOICES.find(Settings.max_fps), func(i: int) -> void:
		Settings.max_fps = PH.MAX_FPS_CHOICES[i]
		Settings.apply_display())
	_slider(video, "Field of view", 60.0, 110.0, 1.0, Settings.fov,
		func(v: float) -> void: Settings.fov = v)
	_slider(video, "Brightness (raise it if night maps look too dark)", PH.BRIGHTNESS_MIN, PH.BRIGHTNESS_MAX, 0.05,
		Settings.brightness, func(v: float) -> void:
			Settings.brightness = v
			Settings.apply_brightness())
	_header(video, "Quality")
	_option(video, "Graphics quality", PH.GRAPHICS_QUALITY_NAMES, Settings.graphics_quality, func(i: int) -> void:
		Settings.graphics_quality = i
		MapBuilder.refresh_graphics()
		if game != null and game.phase == PH.Phase.LOBBY:
			game._build_map() # safe only before a round starts; otherwise it applies on the next map
		elif game == null and _menu_world != null: # main menu Settings: rebuild the map behind it
			_destroy_menu_world()
			_build_menu_world()
		print("[PH] graphics quality: %s" % PH.GRAPHICS_QUALITY_NAMES[i]))
	_option(video, "Anti-aliasing", ["Off", "2x MSAA", "4x MSAA"], Settings.msaa, func(i: int) -> void:
		Settings.msaa = i
		Settings.apply_display())
	_slider(video, "Render scale (lower = faster)", 0.5, 1.25, 0.05, Settings.render_scale, func(v: float) -> void:
		Settings.render_scale = v
		Settings.apply_display())

	var audio := _tab("Audio")
	_header(audio, "Volume")
	_slider(audio, "Master volume", 0.0, 1.0, 0.05, Settings.volume,
		func(v: float) -> void: Settings.volume = v)
	_slider(audio, "Effects volume", 0.0, 1.0, 0.05, Settings.effects_volume,
		func(v: float) -> void: Settings.effects_volume = v)
	_slider(audio, "Announcer volume", 0.0, 1.0, 0.05, Settings.voice_volume,
		func(v: float) -> void: Settings.voice_volume = v)
	_slider(audio, "Music volume", 0.0, 1.0, 0.05, Settings.music_volume,
		func(v: float) -> void: Settings.music_volume = v)
	_check(audio, "Announcer voice", Settings.announcer,
		func(on: bool) -> void: Settings.announcer = on)
	_option(audio, "Map announcements (the voice on the loudspeaker)", ["Off", "Voice", "Voice and words"], Settings.map_voice,
		func(i: int) -> void: Settings.map_voice = i)
	_build_voice_settings(audio)
	_header(audio, "Background")
	_check(audio, "Mute when the game is in the background", Settings.mute_unfocused,
		func(on: bool) -> void: Settings.mute_unfocused = on)

	var hud := _tab("HUD")
	_header(hud, "Crosshair (hunters and the Last Stand sniper)")
	var cross_names: Array = PH.CROSSHAIR_COLORS.keys()
	var cross_labels: Array = []
	for c in cross_names:
		cross_labels.append(str(c).capitalize())
	_option(hud, "Crosshair colour", cross_labels, cross_names.find(Settings.crosshair_color), func(i: int) -> void:
		Settings.crosshair_color = str(cross_names[i]))
	_slider(hud, "Crosshair size", PH.CROSSHAIR_SIZE_MIN, PH.CROSSHAIR_SIZE_MAX, 0.05, Settings.crosshair_size,
		func(v: float) -> void: Settings.crosshair_size = v, "x")
	_crosshair_preview(hud)
	_header(hud, "Info")
	_check(hud, "Show FPS counter", Settings.show_fps,
		func(on: bool) -> void: Settings.show_fps = on)
	_option(hud, "Keys under the clock while you play", ["Always", "First %d seconds" % int(PH.KEYS_SHOWN), "Off"], Settings.key_hints,
		func(i: int) -> void: Settings.key_hints = i)
	_check(hud, "Dots on the things a prop can turn into", Settings.pick_dots,
		func(on: bool) -> void: Settings.pick_dots = on)
	_check(hud, "First-time tips (turn on again to see them again)", Settings.tips_enabled,
		func(on: bool) -> void:
			Settings.tips_enabled = on
			if on:
				Settings.tips_done = [])

	_tab("Locker").add_child(Locker.new())
	var body := _tab("Match")
	_host_tab = body.get_parent().get_parent() # the tab page is the ScrollContainer
	# Match settings, for whoever runs the match: the host, an admin, or the first player on a dedicated
	# server (MatchHost). All of them go through _host_setting.
	_host_box = VBoxContainer.new()
	_host_box.add_theme_constant_override("separation", 8)
	body.add_child(_host_box)
	_host_note = Label.new()
	_host_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_note.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	_host_note.add_theme_font_size_override("font_size", 14)
	_host_box.add_child(_host_note)
	_presets(_host_box)
	_mode_picker(_host_box)
	var map_label := Label.new()
	map_label.text = "Map (changes now in the lobby, otherwise next round)"
	_host_box.add_child(map_label)
	_map_pick = OptionButton.new()
	_map_pick.custom_minimum_size.y = 40
	_map_pick.item_selected.connect(func(i: int) -> void:
		Sfx.play_ui(self, "ui_click", -3.0)
		var id := _map_pick.get_item_id(i)
		_host_setting(id, "map")
		_map_desc.text = MapBuilder.desc(id))
	_host_box.add_child(_map_pick)
	_map_desc = Label.new()
	_map_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_desc.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	_map_desc.add_theme_font_size_override("font_size", 14)
	_host_box.add_child(_map_desc)
	_fill_maps(Settings.host_mode, Settings.host_map)
	for m in PH.MODE_NAMES.size(): # what each mode lets them change; only the chosen one's is there
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 8)
		_host_box.add_child(b)
		_mode_boxes.append(b)
		_header(b, PH.MODE_NAMES[m] + ": rules")
		if m == 0:
			_host_check(b, "infection", "Infection (found props turn into hunters)", Settings.host_infection)
			_host_check(b, "laststand", "Last Stand (sniper for the last prop)", Settings.host_last_stand)
			_host_check(b, "found_join", "Found props join the hunters (for the rest of the round)", Settings.host_found_join)
			_host_sliders["hide_time"] = _slider(b, "Hiding time (s)", 10.0, 90.0, 5.0, Settings.host_hide_time,
				_host_setting.bind("hide_time"))
			_host_check(b, "hunt_auto", "Automatic hunting time (fits the map and number of props)", Settings.host_hunt_auto)
			_host_sliders["hunt_time"] = _slider(b, "Hunting time (s, turns automatic off)", 60.0, 600.0, 30.0,
				Settings.host_hunt_time, func(v: float) -> void:
					if not _host_refreshing:
						_host_setting(v, "hunt_time")
						_host_checks["hunt_auto"].set_pressed_no_signal(false))
			_host_sliders["players_per_hunter"] = _slider(b, "Players per hunter", 2.0, 6.0, 1.0,
				Settings.host_players_per_hunter,
				_host_setting.bind("players_per_hunter"))
			_host_sliders["match_rounds"] = _slider(b, "Rounds per match", 1.0, 20.0, 1.0,
				Settings.host_match_rounds,
				_host_setting.bind("match_rounds"), " (or the nearest number that is fair)")
		_rule_rows(b, m)
	_show_mode(Settings.host_mode)
	_header(_host_box, "The world")
	_host_check(_host_box, "night", "Night (dark map, lamps lit, hunter flashlights)", Settings.host_night)
	_host_check(_host_box, "sky_auto", "The sky changes by itself (night now and then, sometimes rain or snow)", Settings.host_sky_auto)
	_host_check(_host_box, "low_gravity", "Low gravity (moon jumps)", Settings.host_low_gravity)
	var weather_label := Label.new()
	weather_label.text = "Weather (rain/snow; changes apply live)"
	_host_box.add_child(weather_label)
	_weather_pick = OptionButton.new()
	_weather_pick.custom_minimum_size.y = 40
	for i in PH.WEATHER_NAMES.size():
		_weather_pick.add_item(str(PH.WEATHER_NAMES[i]).capitalize(), i)
	_weather_pick.selected = Settings.host_weather
	_weather_pick.item_selected.connect(func(i: int) -> void:
		Sfx.play_ui(self, "ui_click", -3.0)
		_host_setting(i, "weather"))
	_host_box.add_child(_weather_pick)
	# The host's own machine: computer players that hide and hunt (each is a background copy of the game).
	_bots_box = VBoxContainer.new()
	_bots_box.add_theme_constant_override("separation", 8)
	_host_box.add_child(_bots_box)
	_header(_bots_box, "Practice bots")
	_host_sliders["bots"] = _slider(_bots_box, "Practice bots", 0.0, float(BotLauncher.MAX_BOTS), 1.0, 0.0,
		func(v: float) -> void: _host_setting(roundi(v), "bots"))
	_option(_bots_box, "Bot difficulty", PH.BOT_DIFFICULTY_NAMES, Settings.bot_difficulty,
		func(i: int) -> void:
			Settings.bot_difficulty = i
			_host_setting(i, "bot_difficulty"))
	_motd_box = VBoxContainer.new()
	_motd_box.add_theme_constant_override("separation", 8)
	_host_box.add_child(_motd_box)
	_header(_motd_box, "Welcome message")
	var motd_label := Label.new()
	motd_label.text = "Message of the day (shown in the lobby, sent in chat on join)"
	_motd_box.add_child(motd_label)
	_motd_edit = LineEdit.new()
	_motd_edit.placeholder_text = "Welcome! Press Esc > How to play for the rules"
	_motd_edit.max_length = PH.MOTD_MAX_LENGTH
	_motd_edit.custom_minimum_size.y = 36
	_motd_edit.text_submitted.connect(func(text: String) -> void: _host_setting(text, "motd"))
	_motd_edit.focus_exited.connect(func() -> void: # apply when the host clicks away to Resume
		if game and _motd_edit.text != str(game.motd):
			_host_setting(_motd_edit.text, "motd"))
	_motd_box.add_child(_motd_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var resume := Button.new()
	_resume_btn = resume
	resume.text = "Resume"
	resume.custom_minimum_size.y = 44
	resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume.pressed.connect(_set_pause.bind(false))
	row.add_child(resume)
	_click(resume)
	var leave := Button.new()
	_leave_btn = leave
	leave.text = "Back to main menu"
	leave.tooltip_text = "Leave this game (also %s)" % Net.key_text("leave")
	leave.custom_minimum_size.y = 44
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.FLUORO))
	leave.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.ORANGE))
	leave.pressed.connect(_ask_leave.bind(false))
	row.add_child(leave)
	_click(leave)
	_more_row = HBoxContainer.new() # in a game only: the main menu has both buttons itself
	_more_row.add_theme_constant_override("separation", 12)
	box.add_child(_more_row)
	var rules := Button.new()
	rules.text = "How to play"
	rules.custom_minimum_size.y = 36
	rules.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules.pressed.connect(func() -> void:
		_help.game = game
		_help.show_card())
	_more_row.add_child(rules)
	_click(rules)
	_quit_btn = Button.new()
	_quit_btn.text = "Quit to desktop"
	_quit_btn.custom_minimum_size.y = 36
	_quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quit_btn.pressed.connect(_ask_leave.bind(true))
	_more_row.add_child(_quit_btn)
	_click(_quit_btn)
	_build_leave_ask()
	_build_controls_panel()
	_people_tab()


var _mode_pick: OptionButton
var _practice_ask: PanelContainer
var _mode_line: Label


## What is played: prop hunt or one of the shooter modes (1.30.0).
## Party presets (1.32.0): a whole evening's mood in one press (MatchRules.PRESETS).
func _presets(to: Control) -> void:
	var l := Label.new()
	l.text = "Party presets (one press sets the game, its rules and the world)"
	to.add_child(l)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	to.add_child(grid)
	for p: Dictionary in MatchRules.PRESETS:
		var b := Button.new()
		b.text = p["name"]
		b.tooltip_text = "%s (%s)" % [p["line"], PH.MODE_NAMES[int(p["mode"])]]
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.FLUORO))
		b.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.ORANGE))
		b.add_theme_color_override("font_color", UiTheme.INK)
		b.add_theme_color_override("font_hover_color", UiTheme.INK)
		b.pressed.connect(_use_preset.bind(p))
		grid.add_child(b)
		_click(b)
	var mix := Button.new() # (1.32.0) the whole evening in one press
	mix.text = "Party Mix: five games in a row"
	mix.tooltip_text = "%s. The best of each game get party points; the most of them wins the night." % " > ".join(PH.PARTY.map(func(e: Array) -> String: return str(e[3])))
	mix.custom_minimum_size = Vector2(0, 44)
	mix.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.ORANGE))
	mix.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.FLUORO))
	mix.add_theme_color_override("font_color", UiTheme.INK)
	mix.add_theme_color_override("font_hover_color", UiTheme.INK)
	mix.pressed.connect(func() -> void:
		if game != null:
			game.ask_party(game.party < 0)
			print("[PH] %s: party mix %s" % [Net.local_name, "asked for" if game.party < 0 else "stopped"]))
	to.add_child(mix)
	_click(mix)


func _use_preset(p: Dictionary) -> void:
	if game == null:
		return
	var m := int(p["mode"])
	_host_setting(m, "mode")
	_host_setting(m, "standard")
	for k: String in p["rules"]:
		_host_setting(p["rules"][k], MatchRules.path(m, k))
	for k: String in p["world"]:
		_host_setting(p["world"][k], k)
	_show_mode(m)
	print("[PH] %s: party preset %s" % [Net.local_name, p["name"]]) # (the feed says what changed)


func _mode_picker(to: Control) -> void:
	var l := Label.new()
	l.text = "What you play (from the next round)"
	to.add_child(l)
	_mode_pick = OptionButton.new()
	_mode_pick.custom_minimum_size.y = 40
	for i in PH.MODE_NAMES.size():
		_mode_pick.add_item(PH.MODE_NAMES[i], i)
	_mode_pick.item_selected.connect(func(i: int) -> void:
		Sfx.play_ui(self, "ui_click", -3.0)
		_host_setting(i, "mode")
		_show_mode(i))
	to.add_child(_mode_pick)
	_mode_line = Label.new()
	_mode_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_line.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	_mode_line.add_theme_font_size_override("font_size", 14)
	to.add_child(_mode_line)
	_show_mode(Settings.host_mode)


func _show_mode(i: int) -> void:
	if _mode_pick != null:
		_mode_pick.select(i)
		_mode_line.text = PH.MODE_LINES[i]
	for m in _mode_boxes.size():
		_mode_boxes[m].visible = m == i
	if _map_pick != null and _map_pick.selected >= 0:
		_fill_maps(i, _map_pick.get_selected_id())


## (1.33.0) The maps made for game `m` in the map list, `id` chosen (the first of them when it is not one of them).
func _fill_maps(m: int, id: int) -> void:
	if _map_pick == null:
		return
	_map_pick.clear()
	for i in MapBuilder.maps_for_mode(m):
		_map_pick.add_item(MapBuilder.map_name(i), i)
	var at := maxi(_map_pick.get_item_index(id), 0)
	_map_pick.select(at)
	if _map_desc != null:
		_map_desc.text = MapBuilder.desc(_map_pick.get_item_id(at))


## "Leave and end the game for everyone?" - only a host with other players in the game is asked.
func _build_leave_ask() -> void:
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause.add_child(holder)
	_leave_ask = _card_overlay(holder, Vector2(560, 0))
	var col: VBoxContainer = _leave_ask.get_meta("column")
	col.add_child(_marker_title("End the game?", 40, -2.0))
	_leave_ask_text = Label.new()
	_leave_ask_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_leave_ask_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_leave_ask_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	for b: Array in [["Keep playing", func() -> void: _leave_ask.hide()], ["End it", func() -> void: _leave_now(_leave_quits)]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size.y = 44
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(b[1])
		row.add_child(btn)
		_click(btn)


## The Esc menu's "Back to main menu" and "Quit to desktop".
func _ask_leave(quit: bool) -> void:
	var others := 0
	if game != null and multiplayer.is_server():
		others = Net.players.size() - 1 - BotLauncher.count() # the practice bots do not mind
	if others <= 0:
		_leave_now(quit)
		return
	_leave_quits = quit
	_leave_ask_text.text = "You are hosting. If you leave, the game ends for %s too." % PH.plural(others, "other player")
	_leave_ask.show()
	UiTheme.slap_in(_overlay_card(_leave_ask))


func _leave_now(quit: bool) -> void:
	_leave_ask.hide()
	if quit:
		_quit()
	else:
		_back_to_menu(LEFT)


## The voice chat whose microphone the settings page tries: the game's, or (1.32.0) in the main menu one of its own.
func _test_voice() -> VoiceChat:
	if game != null:
		return game.voice
	if _menu_voice == null:
		_menu_voice = VoiceChat.new()
		_menu_voice.name = "MenuMicTest"
		add_child(_menu_voice)
	return _menu_voice


var _menu_voice: VoiceChat


## Voice chat: on/off, loudness, which microphone, a level to try it with, and who to mute.
func _build_voice_settings(audio: Control) -> void:
	_header(audio, "Voice chat (%s to talk)" % Net.key_text("voice"))
	_check(audio, "Voice chat - talk to and hear players near you", Settings.voice_chat, func(on: bool) -> void:
		Settings.voice_chat = on
		if game != null:
			game.voice.set_ears())
	_slider(audio, "Voice chat volume", 0.0, 1.0, 0.05, Settings.chat_volume,
		func(v: float) -> void: Settings.chat_volume = v)
	var mics: Array = Array(AudioServer.get_input_device_list())
	_option(audio, "Microphone", mics, mics.find(Settings.mic_device), func(i: int) -> void:
		Settings.mic_device = str(mics[i])
		AudioServer.input_device = Settings.mic_device
		if game != null:
			game.voice.reset_mic())
	_slider(audio, "Microphone boost", 0.5, 4.0, 0.1, Settings.mic_boost,
		func(v: float) -> void: Settings.mic_boost = v, "x")
	_option(audio, "Talk with", ["Hold the key", "Press the key: on / off", "Open mic: my voice"], Settings.voice_mode, func(i: int) -> void:
		Settings.voice_mode = i)
	_slider(audio, "Open mic: how loud before it sends", 0.005, 0.08, 0.005, Settings.mic_gate,
		func(v: float) -> void: Settings.mic_gate = v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	audio.add_child(row)
	var try := CheckButton.new()
	try.text = "Try the microphone"
	row.add_child(try)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.01
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 18
	row.add_child(bar)
	var tick := Timer.new()
	tick.wait_time = 0.05
	bar.add_child(tick)
	tick.timeout.connect(func() -> void:
		var v := _test_voice()
		bar.value = v.level
		if v.mic_trouble != "":
			try.text = v.mic_trouble)
	try.toggled.connect(func(on: bool) -> void:
		_test_voice().test_mic(on)
		bar.value = 0.0
		if on:
			tick.start()
		else:
			tick.stop())
	var people := VBoxContainer.new()
	audio.add_child(people)
	audio.visibility_changed.connect(func() -> void: # (rebuilt whenever the page comes up)
		if not audio.is_visible_in_tree():
			try.button_pressed = false # leaving the page closes the microphone
			return
		for c in people.get_children():
			c.queue_free()
		row.visible = game != null # (in the main menu there is nobody to talk to yet)
		if game == null:
			return
		for p in game.all_players():
			if p == game.local_player() or BotLauncher.is_bot_name(p.display_name):
				continue
			var who: String = p.display_name
			var m := CheckButton.new()
			m.text = "Mute %s" % who
			m.button_pressed = game.voice.muted.has(who)
			m.toggled.connect(func(on: bool) -> void:
				if on:
					game.voice.muted[who] = true
				else:
					game.voice.muted.erase(who))
			people.add_child(m))


## Esc > Players: who is here, muting, and a vote to kick (the host and admins can remove somebody at once).
func _people_tab() -> void:
	var page := _tab("Players")
	_people_page = page.get_parent().get_parent()
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	page.add_child(list)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	note.add_theme_font_size_override("font_size", 14)
	page.add_child(note)
	var was := [""]
	var fill := func() -> void:
		if game == null or not page.is_visible_in_tree():
			return
		var now := ""
		for p in game.all_players():
			now += "%d%s%s%s%s " % [p.peer_id, p.away, game.rules.can_ask(p), game.rules.can_remove(p), game.rules.ballot.is_empty()]
		if now == was[0]:
			return
		was[0] = now
		for c in list.get_children():
			c.queue_free()
		for p in game.all_players():
			_people_row(list, p)
		note.text = "A vote needs more than half of the others who are here, and at least %d players. Whoever is voted out can come back in %d minutes." % [
			PH.KICK_LEAST, roundi(PH.KICK_BAR / 60.0)]
	page.visibility_changed.connect(func() -> void:
		was[0] = ""
		fill.call())
	var tick := Timer.new()
	tick.wait_time = 0.5
	tick.autostart = true
	tick.timeout.connect(fill)
	page.add_child(tick)


func _people_row(list: Control, p: Node) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	list.add_child(row)
	var who := Label.new()
	var about := PackedStringArray()
	if p == game.local_player():
		about.append("you")
	if p.peer_id == 1:
		about.append("host")
	if BotLauncher.is_bot_name(p.display_name):
		about.append("bot")
	if p.away:
		about.append("away")
	who.text = p.display_name + ("  (%s)" % ", ".join(about) if not about.is_empty() else "")
	who.custom_minimum_size.y = 40
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.clip_text = true
	row.add_child(who)
	if p == game.local_player() or BotLauncher.is_bot_name(p.display_name):
		return
	var called: String = p.display_name
	var id: int = p.peer_id
	var mute := Button.new()
	mute.text = "Unmute" if game.voice.muted.has(called) else "Mute"
	mute.custom_minimum_size = Vector2(100, 40)
	mute.pressed.connect(func() -> void:
		if game.voice.muted.has(called):
			game.voice.muted.erase(called)
		else:
			game.voice.muted[called] = true
		mute.text = "Unmute" if game.voice.muted.has(called) else "Mute")
	row.add_child(mute)
	if not game.rules.can_remove(p) and id == 1:
		return
	var out := Button.new()
	out.custom_minimum_size = Vector2(130, 40)
	if game.rules.can_remove(p): # the host or an admin: at once, but asked twice
		out.text = "Remove"
		out.pressed.connect(func() -> void:
			if out.text == "Remove":
				out.text = "Sure?"
				return
			game.rules.remove(id))
	else:
		out.text = "Vote to kick"
		out.disabled = not game.rules.can_ask(p) or not game.rules.ballot.is_empty()
		out.pressed.connect(func() -> void: game.rules.ask(id))
	row.add_child(out)


## A labelled on/off setting; saved outside --name test runs.
func _check(parent: Control, text: String, value: bool, apply: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = value
	c.toggled.connect(func(on: bool) -> void:
		Sfx.play_ui(self, "ui_click", -3.0)
		apply.call(on)
		if not Net.args.has("name"):
			Settings.save())
	parent.add_child(c)
	return c


## A scrollable settings page in the Esc menu's tab bar; returns the column to fill.
func _tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)
	return col


## Two small pictures with the crosshairs on them, firing now and then, at the size they have in the game.
func _crosshair_preview(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for i in 2:
		var pic := TextureRect.new()
		pic.texture = MapPhotos.photo([1, 5][i], [1, 1][i])
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size.y = 136
		pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pic.clip_contents = true
		pic.self_modulate = Color(0.5, 0.52, 0.55) # the crosshair is the subject
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var r := Reticle.new()
		r.demo = i
		pic.add_child(r)
		r.draw.connect(func() -> void: # follows the two settings above
			r.color = Settings.crosshair_rgb()
			r.big = Settings.crosshair_size)


## Section heading inside a settings tab: a label-maker strip.
func _header(parent: Control, text: String) -> void:
	if parent.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 4
		parent.add_child(gap)
	parent.add_child(UiTheme.dymo_label(text, 15))


## A labelled drop-down setting; saved outside --name test runs.
func _option(parent: Control, text: String, items: Array, selected: int, apply: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(200, 40)
	for i in items.size():
		o.add_item(str(items[i]), i)
	o.select(maxi(selected, 0))
	o.item_selected.connect(func(i: int) -> void:
		Sfx.play_ui(self, "ui_click", -3.0)
		apply.call(i)
		if not Net.args.has("name"):
			Settings.save())
	row.add_child(o)
	return o


## Full-screen key rebinding panel, opened from the Esc menu.
func _build_controls_panel() -> void:
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause.add_child(holder)
	_controls_panel = _card_overlay(holder, Vector2(720, 680))
	var col: VBoxContainer = _controls_panel.get_meta("column")

	col.add_child(_marker_title("Controls", 44, -2.0))

	var hint := Label.new()
	hint.text = "Click a binding, then press a key or mouse button. Esc cancels."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	col.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for action in Net.REBIND_ACTIONS:
		var l := Label.new()
		l.text = Net.action_label(action)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
		var b := Button.new()
		b.text = Net.key_text(action)
		b.custom_minimum_size = Vector2(200, 38)
		b.pressed.connect(_start_rebind.bind(action, b))
		grid.add_child(b)
		_rebind_buttons[action] = b

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var reset := Button.new()
	reset.text = "Reset keys"
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.custom_minimum_size.y = 40
	reset.pressed.connect(_reset_bindings)
	row.add_child(reset)
	_click(reset)
	var back := Button.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.custom_minimum_size.y = 40
	back.pressed.connect(_show_controls.bind(false))
	row.add_child(back)
	_click(back)


func _show_controls(on: bool) -> void:
	if not on and _rebind_action != "":
		if _rebind_button:
			_rebind_button.text = Net.key_text(_rebind_action)
		_rebind_action = ""
		_rebind_button = null
	if on != _controls_panel.visible:
		Sfx.play_ui(self, "ui_open" if on else "ui_close", -2.0 if on else -4.0)
	_controls_panel.visible = on
	if on:
		UiTheme.slap_in(_overlay_card(_controls_panel))
		for action in _rebind_buttons:
			_rebind_buttons[action].text = Net.key_text(action)


func _start_rebind(action: String, button: Button) -> void:
	_rebind_action = action
	_rebind_button = button
	button.text = "Press a key or click... (Esc)"
	button.release_focus()


func _reset_bindings() -> void:
	Net.reset_bindings()
	if not Net.args.has("name"):
		Settings.save()
	for action in _rebind_buttons:
		_rebind_buttons[action].text = Net.key_text(action)
	print("[PH] key bindings reset to defaults")


## Quiet UI click on a menu button.
func _click(button: BaseButton) -> void:
	button.pressed.connect(func() -> void: Sfx.play_ui(self, "ui_click", -3.0))
	button.mouse_entered.connect(func() -> void: # a soft paper brush; rate-limited for fast sweeps
		var t := Time.get_ticks_msec()
		if t - _last_hover_ms > 70 and not button.disabled:
			_last_hover_ms = t
			Sfx.play_ui(self, "ui_hover", -12.0))


## A match setting was changed in the menu: our own game does it, a dedicated server is asked.
func _host_setting(value: Variant, key: String) -> void:
	if game and not _host_refreshing:
		game.match_host.ask(key, value)


func _host_check(to: Control, key: String, text: String, value: bool) -> void:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = value
	c.toggled.connect(func(on: bool) -> void:
		Sfx.play_ui(self, "ui_click", -3.0)
		_host_setting(on, key))
	to.add_child(c)
	_host_checks[key] = c


## One line for everything MatchRules lets them change about this mode, and a button that puts it all back.
func _rule_rows(to: Control, mode: int) -> void:
	for r: Dictionary in MatchRules.of(mode):
		var where := MatchRules.path(mode, r["key"])
		match int(r["kind"]):
			MatchRules.SWITCH:
				var c := CheckButton.new()
				c.text = r["text"]
				c.toggled.connect(func(on: bool) -> void:
					if not _host_refreshing:
						Sfx.play_ui(self, "ui_click", -3.0)
						_host_setting(on, where))
				to.add_child(c)
				_rule_shows[where] = func(v: Variant) -> void: c.set_pressed_no_signal(bool(v))
			MatchRules.CHOICE:
				var o := _option(to, r["text"], r["names"], int(r["std"]), func(i: int) -> void: _host_setting(i, where))
				o.custom_minimum_size.x = 290
				_rule_shows[where] = func(v: Variant) -> void: o.select(int(v))
			_:
				var head := HBoxContainer.new()
				var name_l := Label.new()
				name_l.text = r["text"]
				name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var value_l := Label.new()
				head.add_child(name_l)
				head.add_child(value_l)
				to.add_child(head)
				var s := HSlider.new()
				s.min_value = r["lo"]
				s.max_value = r["hi"]
				s.step = r["step"]
				s.custom_minimum_size.y = 24
				to.add_child(s)
				var say := func(v: float) -> void:
					value_l.text = MatchRules.show(r, v)
					value_l.add_theme_color_override("font_color", UiTheme.INK if MatchRules.standard(r, v) else UiTheme.RED) # (not the standard)
				s.value_changed.connect(func(v: float) -> void:
					say.call(v)
					_host_setting(v, where))
				var held := [false] # (while somebody drags it, it shows what they do, not what the server said a moment ago)
				s.drag_started.connect(func() -> void: held[0] = true)
				s.drag_ended.connect(func(_c: bool) -> void: held[0] = false)
				_rule_shows[where] = func(v: Variant) -> void:
					if not held[0]:
						s.set_value_no_signal(float(v))
						say.call(float(v))
		_rule_shows[where].call(r["std"])
	var back := Button.new()
	back.text = "Back to the standard rules"
	back.custom_minimum_size.y = 40
	back.pressed.connect(func() -> void: _host_setting(mode, "standard"))
	to.add_child(back)
	_click(back)


## The rules as they are now (they come back from the server a moment after somebody changed one).
func _show_rules() -> void:
	if game == null or not _host_box.visible:
		return
	for where: String in _rule_shows:
		var at := MatchRules.split(where)
		_rule_shows[where].call(game.own_rules.get(where, MatchRules.find(at[0], at[1])["std"]))


func _refresh_host_box() -> void:
	_host_box.visible = game != null and game.match_host.mine()
	var host_idx := _tabs.get_tab_idx_from_control(_host_tab)
	var people_idx := _tabs.get_tab_idx_from_control(_people_page)
	if (not _host_box.visible and _tabs.current_tab == host_idx) or (game == null and _tabs.current_tab == people_idx):
		_tabs.current_tab = 0
	_tabs.set_tab_hidden(people_idx, game == null)
	_tabs.set_tab_hidden(host_idx, not _host_box.visible)
	if not _host_box.visible:
		return
	_bots_box.visible = multiplayer.is_server()
	_motd_box.visible = game.match_host.mine_all()
	_host_note.visible = not game.match_host.mine_all()
	_host_note.text = "You were here first, so you run this match. When you leave, the next player takes over."
	_show_mode(game.mode)
	_fill_maps(game.mode, game.map_id)
	_show_rules()
	for key: String in _host_checks:
		_host_checks[key].set_pressed_no_signal(bool(game.get(MatchHost.KEYS[key]["var"])))
	_weather_pick.select(game.weather)
	_motd_edit.text = str(game.motd)
	_host_refreshing = true # (before 1.24.0 opening this menu turned the automatic hunting time off)
	for key in _host_sliders:
		_host_sliders[key].set_value_no_signal(float(game.get(key)))
		_host_sliders[key].value_changed.emit(float(game.get(key))) # refresh its label
	_host_refreshing = false


func _slider(parent: Control, text: String, lo: float, hi: float, step: float, value: float, apply: Callable,
		suffix := "") -> HSlider:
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
		label.text = "%s: %s%s" % [text, str(roundi(v)) if step >= 1.0 else str(snappedf(v, step)), suffix]
	refresh.call(value)
	s.value_changed.connect(func(v: float) -> void:
		refresh.call(v)
		apply.call(v)
		if not Net.args.has("name"):
			Settings.save())
	return s


func _quit() -> void:
	print("[PH] %s: quitting%s" % [Net.local_name, " (quit-after)" if Net.args.has("quit-after") else ""])
	BotLauncher.stop_all() # before leaving, so their disconnects land while we are still online
	if game:
		# Offline, Godot reports this peer as its own server: a client's game loop would then run the
		# round state machine for the last 0.3 s (a stray "No map votes" rotation in its log).
		game.process_mode = Node.PROCESS_MODE_DISABLED
	if Net.is_online():
		Net.leave() # close the peer and switch to offline, so clients see a clean disconnect
		get_tree().create_timer(0.3).timeout.connect(func() -> void: Sfx.quit_clean(get_tree()))
	else:
		Sfx.quit_clean(get_tree())


func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.05, 0.02, 0.1) # a light warm wash; the scene behind stays bright
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(bg)

	var center := CenterContainer.new() # the card on the left, the scene to the right of it
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.anchor_right = 0.42
	_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.card("kraft", false, 32, 24))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(430, 0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	box.add_child(_marker_title("Prop Hunt", 76, -3.0))
	box.add_child(UiTheme.dymo_label("Hide as furniture. Find the furniture that moves.", 15,
		UiTheme.DYMO, Control.SIZE_SHRINK_CENTER))

	_name_edit = _field(box, "Your name", Net.local_name)
	_build_official_block(box)
	var friends_gap := Control.new()
	friends_gap.custom_minimum_size.y = 2
	box.add_child(friends_gap)
	box.add_child(UiTheme.dymo_label("Or play with friends", 14))
	_addr_edit = _field(box, "Host address (to join)", Settings.last_ip)
	_port_edit = _field(box, "Port", str(Net.args.get("port", Settings.last_port)))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var host_btn := Button.new()
	host_btn.text = "Host game"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size.y = 44
	host_btn.pressed.connect(_ask_host)
	row.add_child(host_btn)
	_click(host_btn)
	var join_btn := Button.new()
	join_btn.text = "Join game"
	join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_btn.custom_minimum_size.y = 44
	join_btn.pressed.connect(_join)
	row.add_child(join_btn)
	_click(join_btn)

	var practice_btn := Button.new()
	practice_btn.text = "Practice vs bots"
	practice_btn.tooltip_text = "Play any mode on your own with computer players"
	practice_btn.custom_minimum_size.y = 40
	practice_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	practice_btn.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.FLUORO)) # a sale sticker
	practice_btn.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.ORANGE))
	practice_btn.pressed.connect(_ask_practice)
	var fun_row := HBoxContainer.new()
	fun_row.add_theme_constant_override("separation", 10)
	box.add_child(fun_row)
	fun_row.add_child(practice_btn)
	_click(practice_btn)
	Progress.ready()
	var locker_btn := Button.new()
	locker_btn.text = "Locker  (level %d)" % Progress.level()
	locker_btn.tooltip_text = "Your level, and the hats, gun paint and taunts it unlocked"
	locker_btn.custom_minimum_size.y = 40
	locker_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locker_btn.pressed.connect(func() -> void:
		_set_pause(true)
		_tabs.current_tab = _tabs.get_tab_idx_from_control(_tabs.get_node("Locker")))
	_menu.visibility_changed.connect(func() -> void: locker_btn.text = "Locker  (level %d)" % Progress.level())
	fun_row.add_child(locker_btn)
	_click(locker_btn)

	var help_row := HBoxContainer.new()
	help_row.add_theme_constant_override("separation", 10)
	box.add_child(help_row)
	var help_btn := Button.new()
	help_btn.text = "How to play"
	help_btn.custom_minimum_size.y = 40
	help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_btn.pressed.connect(_help.show_card)
	help_row.add_child(help_btn)
	_click(help_btn)
	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.tooltip_text = "Mouse, keys, video, audio and HUD (also Esc in a game)"
	settings_btn.custom_minimum_size.y = 40
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.pressed.connect(_set_pause.bind(true))
	help_row.add_child(settings_btn)
	_click(settings_btn)
	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.tooltip_text = "Close the game"
	quit_btn.custom_minimum_size.y = 40
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.size_flags_stretch_ratio = 0.6
	quit_btn.pressed.connect(_quit)
	help_row.add_child(quit_btn)
	_click(quit_btn)

	var lan_gap := Control.new()
	lan_gap.custom_minimum_size.y = 4
	box.add_child(lan_gap)
	box.add_child(UiTheme.dymo_label("Games on your network", 14))
	_lan_list = VBoxContainer.new()
	_lan_list.add_theme_constant_override("separation", 6)
	box.add_child(_lan_list)
	_lan_hint = Label.new()
	_lan_hint.text = "Searching your network..."
	_lan_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_hint.add_theme_font_size_override("font_size", 16)
	_lan_hint.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	box.add_child(_lan_hint)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "LAN games appear above. To join a friend over the internet, type their IP (UDP port %d)." % PH.DEFAULT_PORT
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	box.add_child(_status)

	_note = PanelContainer.new()
	_note.add_theme_stylebox_override("panel", UiTheme.card("paper", false, 30, 22))
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_note.anchor_left = 0.69 # the middle of the scene beside the menu card
	_note.anchor_right = 0.69
	_note.offset_top = 70
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var note := VBoxContainer.new()
	note.custom_minimum_size.x = 460
	note.add_theme_constant_override("separation", 12)
	_note.add_child(note)
	note.add_child(UiTheme.dymo_label("Back in the menu", 16, UiTheme.RED, Control.SIZE_SHRINK_CENTER))
	_note_text = Label.new()
	_note_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_text.add_theme_font_size_override("font_size", 22)
	_note_text.add_theme_color_override("font_color", UiTheme.INK)
	note.add_child(_note_text)
	var okay := Button.new()
	okay.text = "OK"
	okay.custom_minimum_size.x = 150
	okay.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	okay.pressed.connect(_note.hide)
	note.add_child(okay)
	_note.hide()
	_menu.add_child(_note)

	var version := Label.new()
	version.text = "Prop Hunt  v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	version.add_theme_font_size_override("font_size", 15)
	version.add_theme_stylebox_override("normal", UiTheme.tape_box(14, 2))
	version.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_right = -16
	version.offset_bottom = -10
	_menu.add_child(version)


## The card inside a _card_overlay (for the slap-in).
func _overlay_card(overlay: Control) -> Control:
	return (overlay.get_meta("column") as Control).get_parent() as Control


## A dimmed full-screen overlay with a centred rounded card (How to play, key bindings).
## Returns the overlay; the card's VBox column is stored in its "column" meta.
func _card_overlay(parent: Control, card_size: Vector2) -> PanelContainer:
	var overlay := PanelContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	var dim := StyleBoxFlat.new()
	dim.bg_color = UiTheme.DIM
	overlay.add_theme_stylebox_override("panel", dim)
	parent.add_child(overlay)
	var center := CenterContainer.new()
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = card_size
	card.add_theme_stylebox_override("panel", UiTheme.card("paper_tape", false, 36, 30))
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	overlay.set_meta("column", col)
	return overlay


## A real map behind the main menu, with a hunter and a prop on its path (windowed, menu only).
func _build_menu_world() -> void:
	if _menu_world != null or game != null or DisplayServer.get_name() == "headless":
		return
	if Net.args.has("host") or Net.args.has("join") or Net.args.has("dedicated"):
		return
	_menu_world = Node3D.new()
	_menu_world.name = "MenuWorld"
	add_child(_menu_world)
	MapBuilder.build(_menu_world, MENU_MAP)
	Settings.apply_brightness.call_deferred()
	var scene := MenuScene.new()
	scene.name = "MenuScene"
	_menu_world.add_child(scene)
	_start_menu_music()
	print("[PH] menu: scene on the %s map" % MapBuilder.map_name(MENU_MAP))


## The main menu's own tune: the props sing, then the band plays a round. The file opens on the band's last
## hit, so there is no fade-in. It plays on while Settings rebuild the scene behind the menu, and fades out
## under the lobby music when a game starts.
func _start_menu_music() -> void:
	if _menu_music != null:
		return
	var b := AudioServer.get_bus_index("Music")
	for i in (AudioServer.get_bus_effect_count(b) if b >= 0 else 0):
		AudioServer.set_bus_effect_enabled(b, i, false) # the game's muffle stays on when you leave while props hide
	_menu_music = AudioStreamPlayer.new()
	_menu_music.name = "MenuMusic"
	_menu_music.stream = Sfx.stream("menu_loop")
	_menu_music.bus = Sfx.bus("Music")
	_menu_music.volume_db = PH.MUSIC_BASE_DB
	add_child(_menu_music)
	_menu_music.play()
	print("[PH] menu: music on")


func _stop_menu_music() -> void:
	if _menu_music == null:
		return
	var p := _menu_music
	_menu_music = null
	print("[PH] menu: music off")
	await get_tree().process_frame # building the map holds one long frame: fade after it, not inside it
	await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -50.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


func _destroy_menu_world() -> void:
	if _menu_world == null:
		return
	remove_child(_menu_world)
	_menu_world.queue_free()
	_menu_world = null


func _process(delta: float) -> void:
	if _discover_pending:
		_discover_wait += delta
		var found := _pick_lan_game(_discover_name)
		if not found.is_empty():
			_discover_pending = false
			_join_lan(found)
		elif _discover_wait >= PH.LAN_DISCOVERY_TIMEOUT and not _discover_timeout_logged:
			_discover_timeout_logged = true
			print("[PH] LAN discovery: no game found after %d s" % int(PH.LAN_DISCOVERY_TIMEOUT))
	if game == null:
		Materials.warm_step() # surface textures, one kind a frame, before the first map build
	if _menu != null and _menu.visible and game == null:
		_lan_timer -= delta
		if _lan_timer <= 0.0:
			_lan_timer = 0.4
			_refresh_lan_list()
			_refresh_official()


## Pick the freshest matching beacon (only present games are in Net.lan_games; expired ones drop out).
func _pick_lan_game(name_filter: String) -> Dictionary:
	var entries := Net.lan_entry_list()
	if not name_filter.is_empty():
		for e: Dictionary in entries:
			if str(e["name"]).to_lower() == name_filter.to_lower():
				return e
		return {}
	return entries[0] if not entries.is_empty() else {}


## Fill the address/port from a beacon entry and use the normal join path.
func _join_lan(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var ip := str(entry.get("ip", "127.0.0.1"))
	var lan_port := int(entry.get("port", PH.DEFAULT_PORT))
	_addr_edit.text = ip
	_port_edit.text = str(lan_port)
	print("[PH] LAN found game: %s - %s - %d/%d - %s at %s:%d (v%s)" % [
		str(entry.get("name", "?")), str(entry.get("map", "?")), int(entry.get("players", 0)),
		int(entry.get("max", PH.MAX_PLAYERS)), str(entry.get("phase", "?")), ip, lan_port,
		str(entry.get("version", ""))])
	print("[PH] LAN join: %s at %s:%d" % [str(entry.get("name", "?")), ip, lan_port])
	_status.text = "Joining %s..." % str(entry.get("name", "host"))
	_join()


## Keep the LAN list live: rebuild the rows only when what they show changes.
func _refresh_lan_list() -> void:
	if _lan_list == null:
		return
	var entries := Net.lan_entry_list()
	var sig := ""
	for e: Dictionary in entries:
		sig += "%s|%s|%s|%d|%d|%s|%s|%d|%s\n" % [e["id"], e["name"], e["map"], e["players"],
			e["max"], e["phase"], e["ip"], e["port"], e["mode"]]
	if sig == _lan_sig:
		return
	_lan_sig = sig
	for child in _lan_list.get_children():
		_lan_list.remove_child(child)
		child.queue_free()
	if entries.is_empty():
		_lan_hint.visible = true
		_lan_hint.text = "Searching your network..." if not Net.lan_unavailable \
			else "LAN discovery is unavailable on this PC - join by IP instead."
		return
	_lan_hint.visible = false
	for e: Dictionary in entries:
		_lan_list.add_child(_lan_row(e))


func _lan_row(entry: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiTheme.card("paper", true, 12, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(h)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	h.add_child(col)
	var name_label := Label.new()
	name_label.text = str(entry.get("name", "Player"))
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", UiTheme.INK)
	col.add_child(name_label)
	var info := Label.new()
	info.text = "%s  -  %s  -  %d/%d  -  %s" % [str(entry.get("mode", PH.MODE_NAMES[0])), str(entry.get("map", "Unknown")),
		int(entry.get("players", 0)), int(entry.get("max", PH.MAX_PLAYERS)),
		str(entry.get("phase", "Lobby"))]
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	col.add_child(info)
	var join := Button.new()
	join.text = "Join"
	join.custom_minimum_size = Vector2(84, 38)
	join.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	join.pressed.connect(_join_lan.bind(entry))
	h.add_child(join)
	_click(join)
	return row


## The Official server button (green, the biggest on the menu) and its live status line.
func _build_official_block(box: Control) -> void:
	_official_btn = Button.new()
	_official_btn.text = "Play online: official server"
	_official_btn.tooltip_text = "Join the always-on Prop Hunt server with one click (uses the name above)"
	_official_btn.custom_minimum_size.y = 58
	_official_btn.add_theme_font_override("font", UiTheme.marker())
	_official_btn.add_theme_font_size_override("font_size", 27)
	_official_btn.add_theme_stylebox_override("normal", UiTheme.tag_box(UiTheme.GREEN))
	_official_btn.add_theme_stylebox_override("hover", UiTheme.tag_box(UiTheme.GREEN.lightened(0.18)))
	_official_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_official_btn.add_theme_stylebox_override("pressed", UiTheme.tag_box(UiTheme.ORANGE, 2))
	_official_btn.add_theme_stylebox_override("hover_pressed", UiTheme.tag_box(UiTheme.ORANGE, 2))
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		_official_btn.add_theme_color_override(c, UiTheme.PAPER)
	_official_btn.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	_official_btn.add_theme_constant_override("outline_size", 4)
	_official_btn.pressed.connect(_join_official)
	box.add_child(_official_btn)
	_click(_official_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_official_dot = TextureRect.new()
	_official_dot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_official_dot.custom_minimum_size = Vector2(16, 16)
	_official_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_official_dot)
	_official_label = Label.new()
	_official_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_official_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_official_label.add_theme_font_size_override("font_size", 16)
	_official_label.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	row.add_child(_official_label)
	_refresh_official()


## The status line under the button, from Net.official (the menu's UDP status queries).
func _refresh_official() -> void:
	if _official_label == null:
		return
	var o: Dictionary = Net.official
	var st := str(o.get("state", "checking"))
	var mine := Net.game_version()
	var text := ""
	var color := UiTheme.FLUORO
	match st:
		"online":
			if str(o.get("version", "")) != mine:
				if _updater != null and Net.newer(str(o.get("version", "")), mine):
					_updater.check() # (it came out while this menu was open)
				text = ("There is a new version: %s (you have %s). Get it to play online." if Net.newer(str(o.get("version", "")), mine)
						else "Still on version %s, you have %s. Until it is updated: host a game or practice.") % [o.get("version", "?"), mine]
				color = UiTheme.ORANGE
			else:
				var ms := int(o.get("ms", -1))
				text = "Online  -  %s  -  %s  -  %d/%d players  -  %s%s" % [o.get("mode", PH.MODE_NAMES[0]), o.get("map", "?"), o.get("players", 0),
					o.get("max", PH.MAX_PLAYERS), o.get("phase", ""), ("  -  %d ms" % ms) if ms >= 0 else ""]
				color = Color(0.2, 0.75, 0.3)
		"offline":
			text = "Not answering - it may be restarting. Try again in a few seconds."
			color = UiTheme.RED
		"unknown":
			text = "Could not check the server from this PC - the button still tries to join."
			color = UiTheme.KRAFT
		_:
			text = "Checking the official server..."
	var sig := text + color.to_html()
	if sig == _official_sig:
		return
	_official_sig = sig
	_official_label.text = text
	_official_dot.texture = UiTheme.sticker_dot(14, color)


func _field(parent: Control, label_text: String, value: String) -> LineEdit:
	var l := Label.new()
	l.text = label_text.to_upper()
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UiTheme.INK_SOFT)
	parent.add_child(l)
	var e := LineEdit.new()
	e.text = value
	e.custom_minimum_size.y = 36
	parent.add_child(e)
	return e


## A marker-pen title, tilted a little like a hand-written sign, with a red scribble under it.
## Containers reset a child's rotation, so the tilted label sits in a plain Control holder.
func _marker_title(text: String, size: int, tilt_deg: float) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -int(size * 0.18))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(0, size * 1.25)
	col.add_child(holder)
	var l := Label.new()
	l.text = text
	l.label_settings = UiTheme.marker_settings(size, UiTheme.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.resized.connect(func() -> void: l.pivot_offset = l.size * 0.5)
	l.rotation = deg_to_rad(tilt_deg)
	holder.add_child(l)
	var line := UiTheme.scribble(int(clampf(text.length() * size * 0.42, 120.0, 420.0)), UiTheme.RED, 16)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(line)
	return col
