extends Node
## Autoload "Settings": player preferences saved to user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"

var mouse_sensitivity := 1.0 # multiplier on the base sensitivity
var fov := 80.0
var volume := 0.8 # 0..1 master volume
var music_volume := 0.5 # 0..1 phase music, separate from the master volume
var effects_volume := 1.0 # 0..1 game sounds (shots, steps, taunts, UI) - the "Effects" bus
var voice_volume := 1.0 # 0..1 announcer lines - the "Voice" bus
var voice_chat := true # talk to and hear players near you (1.24.0)
var chat_volume := 1.0 # 0..1 other players' voices - the "Chat" bus
var mic_device := "Default"
var mic_boost := 1.0 # extra microphone loudness (0.5 .. 4)
var voice_mode := 0 # (1.32.0) 0 hold the key to talk, 1 press it to turn talking on and off, 2 open mic (the voice itself)
var mic_gate := 0.02 # (1.32.0) open mic: how loud (RMS) the voice must be before anything is sent
const BUSES := ["Effects", "Voice", "Music", "Chat"] # made at start-up, all sending to Master
var invert_y := false
var fullscreen := false
var vsync := true
var render_scale := 1.0 # 3D render scale (0.5 .. 1.5)
var crosshair_color := "white" # preset name in PH.CROSSHAIR_COLORS
var crosshair_size := 1.0 # multiplier on PH.CROSSHAIR_BASE_SIZE (0.5 .. 2.0)
var freeze_toggle := true # true: the freeze key toggles; false: hold it (old behaviour)
var scope_sensitivity := 1.0 # extra multiplier on mouse speed while scoped (0.3 .. 1.5)
var max_fps := 0 # frame cap, one of PH.MAX_FPS_CHOICES (0 = unlimited)
var msaa := 0 # 3D anti-aliasing: 0 off, 1 = 2x, 2 = 4x
var graphics_quality := 1 # 0 low, 1 medium, 2 high (materials + lighting quality)
var show_fps := false # small FPS counter in the HUD corner
var brightness := 1.0 # 1.18.0: picture brightness (Esc > Video), for dark night maps and dim screens
var tips_enabled := true # first-time tips for each team (1.17.0); turning it back on shows them again
var tips_done: Array = [] # teams whose first-time tips have been shown: "prop", "hunter"
var mute_unfocused := false # silence the game while its window is in the background
var announcer := true # announcer voice lines (hide, hunt, last stand, winner, time left)
var key_hints := 1 # the keys under the clock while you play: 0 always, 1 the first seconds of each role, 2 off
var pick_dots := true # props: a dot on everything close by that you can turn into (1.26.0)
var map_voice := 2 # the voice of each map (MapSounds): 0 off, 1 voice, 2 voice and words on the screen
var bindings := {} # action -> physical keycode override (see Net.REBIND_ACTIONS)
var player_name := ""
var hunter_kit := 0 # the extra tool picked last time (HunterKit)
var last_ip := "127.0.0.1" # remembered so friends don't retype the host address
var last_port := PH.DEFAULT_PORT
# Host's match settings (used when this PC hosts)
var host_map := 0
var host_hide_time := PH.HIDE_TIME
var host_hunt_time := PH.HUNT_TIME
var host_hunt_auto := true # 1.18.0: hunt time from the map and number of props; a slider move turns it off
var host_players_per_hunter := PH.PLAYERS_PER_HUNTER
var host_match_rounds := PH.MATCH_ROUNDS
var host_last_stand := true
var host_found_join := false # found props come back as hunters (1.18.0, off by default)
var host_rules := {} # what was changed about the modes (MatchRules, 1.30.0): "tdm/health" -> value; read through MatchRules.cleaned
var host_mode := 0 # what is played (PH.Mode, 1.30.0): 0 = prop hunt
var best_wave := 0 # how far we got in the zombie mode
var best_waves := {} # (1.33.0) the same per map made for it: map id -> wave
var fight_gun := 0 # the main gun in the shooter modes (an Arsenal number)
var fight_role := 0 # the class (Loadouts, 1.31.0)...
var fight_role_gun := [0, 0, 0, 0, 0] # ...and which of each class's guns
var streak_picks: Array = [0, 3, 4] # (1.34.0) the three score streaks one takes into a fight (Streaks)
var custom_classes: Array = Loadouts.DEFAULTS.duplicate(true) # the three of one's own: [name, main gun, sidearm, knack] (1.31.0)
var host_infection := false # infection mode (1.24.0): found props turn into hunters
var host_night := false
var host_low_gravity := false
var host_sky_auto := false # (1.32.0) night now and then, sometimes rain or snow, drawn for each round
var host_weather := PH.WEATHER_OFF # 0 off, 1 rain, 2 snow
var host_motd := "" # message of the day shown in the lobby (host setting)
var bot_difficulty := 1 # practice bots: 0 Easy, 1 Normal, 2 Hard (host setting)
var practice_bots := PH.BOT_PRACTICE_DEFAULT # bots "Practice vs bots" starts (last count used)


func _ready() -> void:
	SaveMove.run() # (1.36.0: levels and settings from the Prop Hunt folder, before anything reads them)
	_ensure_buses()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
		fov = float(cfg.get_value("video", "fov", fov))
		volume = float(cfg.get_value("audio", "volume", volume))
		music_volume = float(cfg.get_value("audio", "music_volume", music_volume))
		effects_volume = clampf(float(cfg.get_value("audio", "effects_volume", effects_volume)), 0.0, 1.0)
		voice_volume = clampf(float(cfg.get_value("audio", "voice_volume", voice_volume)), 0.0, 1.0)
		voice_chat = bool(cfg.get_value("audio", "voice_chat", voice_chat))
		chat_volume = clampf(float(cfg.get_value("audio", "chat_volume", chat_volume)), 0.0, 1.0)
		mic_device = str(cfg.get_value("audio", "mic_device", mic_device))
		mic_boost = clampf(float(cfg.get_value("audio", "mic_boost", mic_boost)), 0.5, 4.0)
		voice_mode = clampi(int(cfg.get_value("audio", "voice_mode", voice_mode)), 0, 2)
		mic_gate = clampf(float(cfg.get_value("audio", "mic_gate", mic_gate)), 0.005, 0.1)
		invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
		bindings = cfg.get_value("controls", "bindings", bindings)
		fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
		vsync = bool(cfg.get_value("video", "vsync", vsync))
		render_scale = float(cfg.get_value("video", "render_scale", render_scale))
		crosshair_color = str(cfg.get_value("hud", "crosshair_color", crosshair_color))
		crosshair_size = float(cfg.get_value("hud", "crosshair_size", crosshair_size))
		if not PH.CROSSHAIR_COLORS.has(crosshair_color):
			crosshair_color = "white"
		crosshair_size = clampf(crosshair_size, PH.CROSSHAIR_SIZE_MIN, PH.CROSSHAIR_SIZE_MAX)
		freeze_toggle = bool(cfg.get_value("controls", "freeze_toggle", freeze_toggle))
		scope_sensitivity = clampf(float(cfg.get_value("controls", "scope_sensitivity", scope_sensitivity)), 0.3, 1.5)
		max_fps = int(cfg.get_value("video", "max_fps", max_fps))
		if not PH.MAX_FPS_CHOICES.has(max_fps):
			max_fps = 0
		msaa = clampi(int(cfg.get_value("video", "msaa", msaa)), 0, 2)
		graphics_quality = clampi(int(cfg.get_value("video", "graphics_quality", graphics_quality)), 0, 2)
		show_fps = bool(cfg.get_value("hud", "show_fps", show_fps))
		brightness = clampf(float(cfg.get_value("video", "brightness", brightness)), PH.BRIGHTNESS_MIN, PH.BRIGHTNESS_MAX)
		tips_enabled = bool(cfg.get_value("hud", "tips_enabled", tips_enabled))
		var done: Variant = cfg.get_value("hud", "tips_done", tips_done)
		tips_done = (done as Array).duplicate() if done is Array else []
		mute_unfocused = bool(cfg.get_value("audio", "mute_unfocused", mute_unfocused))
		announcer = bool(cfg.get_value("audio", "announcer", announcer))
		key_hints = clampi(int(cfg.get_value("hud", "key_hints", key_hints)), 0, 2)
		pick_dots = bool(cfg.get_value("hud", "pick_dots", pick_dots))
		map_voice = clampi(int(cfg.get_value("audio", "map_voice", map_voice)), 0, 2)
		player_name = str(cfg.get_value("player", "name", player_name))
		hunter_kit = clampi(int(cfg.get_value("player", "hunter_kit", hunter_kit)), 0, 3)
		last_ip = str(cfg.get_value("network", "last_ip", last_ip))
		last_port = int(cfg.get_value("network", "last_port", last_port))
		host_map = int(cfg.get_value("host", "map", host_map))
		host_hide_time = float(cfg.get_value("host", "hide_time", host_hide_time))
		host_hunt_time = float(cfg.get_value("host", "hunt_time", host_hunt_time))
		host_hunt_auto = bool(cfg.get_value("host", "hunt_auto", host_hunt_auto))
		host_players_per_hunter = int(cfg.get_value("host", "players_per_hunter", host_players_per_hunter))
		host_match_rounds = int(cfg.get_value("host", "match_rounds", host_match_rounds))
		host_last_stand = bool(cfg.get_value("host", "last_stand", host_last_stand))
		host_found_join = bool(cfg.get_value("host", "found_join", host_found_join))
		host_infection = bool(cfg.get_value("host", "infection", host_infection))
		host_mode = clampi(int(cfg.get_value("host", "mode", host_mode)), 0, PH.MODE_NAMES.size() - 1)
		best_wave = maxi(int(cfg.get_value("player", "best_wave", best_wave)), 0)
		var bw: Variant = cfg.get_value("player", "best_waves", {})
		if bw is Dictionary:
			for k: Variant in bw:
				best_waves[int(k)] = maxi(int(bw[k]), 0)
		fight_gun = clampi(int(cfg.get_value("player", "fight_gun", fight_gun)), 0, Arsenal.COUNT - 1)
		fight_role = clampi(int(cfg.get_value("player", "fight_role", fight_role)), 0, Loadouts.FIRST_CUSTOM + Loadouts.CUSTOM - 1)
		var cc: Variant = cfg.get_value("player", "custom_classes", custom_classes)
		if cc is Array and (cc as Array).size() == Loadouts.CUSTOM:
			for i in Loadouts.CUSTOM:
				var c: Variant = cc[i]
				if Loadouts.custom_ok(c):
					custom_classes[i] = [str(c[0]).left(16), int(c[1]), int(c[2]), int(c[3])]
		var sp: Variant = cfg.get_value("player", "streak_picks", streak_picks)
		if sp is Array and (sp as Array).size() == 3: # (three different ones of the 7 Streaks; not Streaks.valid: an autoload loads before it)
			var got: Array = (sp as Array).map(func(x: Variant) -> int: return clampi(int(x), 0, 6))
			if got[0] != got[1] and got[1] != got[2] and got[0] != got[2]:
				streak_picks = got
		var rg: Variant = cfg.get_value("player", "fight_role_gun", fight_role_gun)
		if rg is Array and (rg as Array).size() == Loadouts.NAMES.size():
			for i in fight_role_gun.size():
				fight_role_gun[i] = clampi(int(rg[i]), 0, 2)
		var own: Variant = cfg.get_value("host", "rules", host_rules)
		host_rules = (own as Dictionary).duplicate() if own is Dictionary else {}
		host_night = bool(cfg.get_value("host", "night", host_night))
		host_low_gravity = bool(cfg.get_value("host", "low_gravity", host_low_gravity))
		host_sky_auto = bool(cfg.get_value("host", "sky_auto", host_sky_auto))
		host_weather = clampi(int(cfg.get_value("host", "weather", host_weather)), 0, 2)
		host_motd = str(cfg.get_value("host", "motd", host_motd)).substr(0, PH.MOTD_MAX_LENGTH)
		bot_difficulty = clampi(int(cfg.get_value("host", "bot_difficulty", bot_difficulty)), 0, 2)
		practice_bots = clampi(int(cfg.get_value("host", "practice_bots", practice_bots)), 1, 7)
	_apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "bindings", bindings)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "render_scale", render_scale)
	cfg.set_value("hud", "crosshair_color", crosshair_color)
	cfg.set_value("hud", "crosshair_size", crosshair_size)
	cfg.set_value("hud", "show_fps", show_fps)
	cfg.set_value("controls", "freeze_toggle", freeze_toggle)
	cfg.set_value("controls", "scope_sensitivity", scope_sensitivity)
	cfg.set_value("video", "max_fps", max_fps)
	cfg.set_value("video", "brightness", brightness)
	cfg.set_value("video", "msaa", msaa)
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.set_value("audio", "mute_unfocused", mute_unfocused)
	cfg.set_value("hud", "tips_enabled", tips_enabled)
	cfg.set_value("hud", "tips_done", tips_done)
	cfg.set_value("audio", "announcer", announcer)
	cfg.set_value("hud", "key_hints", key_hints)
	cfg.set_value("hud", "pick_dots", pick_dots)
	cfg.set_value("audio", "map_voice", map_voice)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "effects_volume", effects_volume)
	cfg.set_value("audio", "voice_volume", voice_volume)
	cfg.set_value("audio", "voice_chat", voice_chat)
	cfg.set_value("audio", "chat_volume", chat_volume)
	cfg.set_value("audio", "mic_device", mic_device)
	cfg.set_value("audio", "mic_boost", mic_boost)
	cfg.set_value("audio", "voice_mode", voice_mode)
	cfg.set_value("audio", "mic_gate", mic_gate)
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "hunter_kit", hunter_kit)
	cfg.set_value("network", "last_ip", last_ip)
	cfg.set_value("network", "last_port", last_port)
	cfg.set_value("host", "map", host_map)
	cfg.set_value("host", "hide_time", host_hide_time)
	cfg.set_value("host", "hunt_time", host_hunt_time)
	cfg.set_value("host", "hunt_auto", host_hunt_auto)
	cfg.set_value("host", "players_per_hunter", host_players_per_hunter)
	cfg.set_value("host", "match_rounds", host_match_rounds)
	cfg.set_value("host", "last_stand", host_last_stand)
	cfg.set_value("host", "found_join", host_found_join)
	cfg.set_value("host", "infection", host_infection)
	cfg.set_value("host", "mode", host_mode)
	cfg.set_value("player", "best_wave", best_wave)
	cfg.set_value("player", "best_waves", best_waves)
	cfg.set_value("player", "fight_gun", fight_gun)
	cfg.set_value("player", "fight_role", fight_role)
	cfg.set_value("player", "fight_role_gun", fight_role_gun)
	cfg.set_value("player", "custom_classes", custom_classes)
	cfg.set_value("player", "streak_picks", streak_picks)
	cfg.set_value("host", "rules", host_rules)
	cfg.set_value("host", "night", host_night)
	cfg.set_value("host", "low_gravity", host_low_gravity)
	cfg.set_value("host", "sky_auto", host_sky_auto)
	cfg.set_value("host", "weather", host_weather)
	cfg.set_value("host", "motd", host_motd)
	cfg.set_value("host", "bot_difficulty", bot_difficulty)
	cfg.set_value("host", "practice_bots", practice_bots)
	cfg.save(PATH)
	_apply()


func _set_bus(bus_name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)


## Apply display/render settings immediately (also used by the Esc menu before a save).
func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	Engine.max_fps = max_fps
	apply_brightness()
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = clampf(render_scale, 0.5, 1.5)
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(msaa, 0, 2)]


## Brightness on every WorldEnvironment in the tree (the map's, the one behind the menu): the
## map's own adjustment times the player's setting. `--brightness=V` previews a value (never saved).
var _brightness_logged := 1.0


func apply_brightness() -> void:
	if not is_inside_tree():
		return
	var b := brightness
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--brightness="):
			b = clampf(float(a.split("=")[1]), PH.BRIGHTNESS_MIN, PH.BRIGHTNESS_MAX)
	var count := 0
	for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env := (n as WorldEnvironment).environment
		if env == null:
			continue
		if not env.has_meta("base_brightness"):
			env.set_meta("base_brightness", env.adjustment_brightness if env.adjustment_enabled else 1.0)
		env.adjustment_enabled = true
		env.adjustment_brightness = float(env.get_meta("base_brightness")) * (minf(b, PH.BRIGHTNESS_NIGHT_MAX) if env.get_meta("night", false) else b)
		count += 1
	if count > 0 and not is_equal_approx(b, _brightness_logged):
		_brightness_logged = b
		print("[PH] brightness %.2f on %d environment%s" % [b, count, "" if count == 1 else "s"])


## Effects, Voice and Music buses (1.15.0; before, everything but music shared the one Master
## volume, so the announcer could not be turned down without the gunfire).
func _ensure_buses() -> void:
	for bus_name: String in BUSES:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")
	# Test hooks (not saved): --effects-volume=0.3 --voice-volume=0 --music-volume=1
	var a := OS.get_cmdline_user_args()
	for arg in a:
		for key: String in ["effects", "voice", "music"]:
			if arg.begins_with("--%s-volume=" % key):
				set("%s_volume" % key, clampf(float(arg.split("=")[1]), 0.0, 1.0))
	print("[PH] audio buses: Master, %s" % ", ".join(BUSES))


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	_set_bus("Effects", effects_volume)
	_set_bus("Voice", voice_volume)
	_set_bus("Music", music_volume)
	_set_bus("Chat", chat_volume)
	apply_display()
	changed.emit()


## Mute the master bus while the window is in the background (when the player asked for it).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, mute_unfocused)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, false)


## The HUD crosshair colour preset the player picked (white if the name is unknown).
func crosshair_rgb() -> Color:
	var c = PH.CROSSHAIR_COLORS.get(crosshair_color)
	return c if c is Color else Color.WHITE
