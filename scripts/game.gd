extends Node3D
## The match: map, players, round flow. Lives at /root/Main/Game on every peer.
##
## Authority model (keep this when changing things!):
## - The server (peer 1, the host) owns round state: phase, timer, teams,
##   health, alive, scores, match settings. Clients only *request* things
##   (shooting, taunting, chat, starting a round on a dedicated server) via RPC.
## - Each player's own peer owns that player's movement, look and disguise
##   (see player.gd "InputSync").
## - Round state and match settings reach clients through the PhaseSync
##   synchronizer below; one-off events (shots, kill feed, chat) are RPCs.

const PlayerScript := preload("res://scripts/player.gd")
const HudScript := preload("res://scripts/hud.gd")

# --- Synced from the server (PhaseSync) ---
var phase: int = PH.Phase.LOBBY:
	set(v):
		var changed := v != phase
		phase = v
		if changed:
			print("[PH] %s: phase -> %s" % [Net.local_name, PH.phase_name(v)])
			if v == PH.Phase.HUNTING and hud:
				Sfx.play_ui(self, "horn", -8.0)
				if not gunning():
					Sfx.play_voice(self, "vo_hunt", 0.45)
			if v == PH.Phase.HIDING and tumble != null:
				tumble.restore()
				_shuffle_clutter() # (after it: what fell over last round is home again first)
			if v == PH.Phase.HIDING and hud and not gunning():
				Sfx.play_voice(self, "vo_hide", 0.3)
			if v == PH.Phase.ROUND_OVER or v == PH.Phase.MATCH_OVER or v == PH.Phase.LOBBY:
				_clear_clones() # decoy clones only live for their round
				if kit != null:
					kit.clear()
			if v == PH.Phase.ROUND_OVER or v == PH.Phase.MATCH_OVER:
				var me := local_player()
				if me:
					me.my_vote = -1
var time_left := 0.0
var bots: int: # host: practice bots running (the Esc menu slider reads it)
	get:
		return BotLauncher.count()
var _bots_wanted := 0
var _round_spots: Array = [] # server: [pos, disguise, player, survived] for the end-of-round reveal
var moments: RoundMoments = null # local (everyone with a HUD): the staged round end, Last Stand and their cameras
var _round_close := {} # server: peer id -> seconds a hunter stood right next to this hidden prop
var _close_t := 0.0
var _match_best := {} # server: display name -> [form, seconds] of the disguise that hid them longest
var taunt_log: Array = [] # local: [position, msec] of taunts heard (practice bots listen)
var scan_log: Array = [] # local: our scanner results, newest last (practice bots read them)
var shot_log: Array = [] # practice bots: the last shots heard, [shooter id, from, to, hit a prop]
var shots_heard := 0 # how many there were in all
var round_num := 0:
	set(v):
		round_num = v
		for p in all_players() if players_root else []: # (a new round, another label: it may get here after the disguise did)
			p.new_label()
var status_text := "" # round result + recap lines, shown at ROUND_OVER
var last_stand_id := 0 # peer id of the armed last prop this round (0 = none yet)
var _round_props_start := 0
var _snipes := 0
var _map_cycle_timer := 0.0
var _pos_history := {} # server: peer id -> [[msec, position, collision yaw], ...] for lag compensation
var _lag_comp := true
var _lag_comp_logged := {} # peer id -> true once its first rewound shot is logged
var map_id := 0:
	set(v):
		var changed := v != map_id
		map_id = v
		if changed and is_inside_tree() and _ready_to_build:
			_rebuild_soon()
var night := false: # host setting: dark map, lamps lit, hunter flashlights
	set(v):
		var changed := v != night
		night = v
		if changed and is_inside_tree() and _ready_to_build:
			_rebuild_soon()
var sky_auto := false # host setting (synced, 1.32.0): the sky changes by itself between rounds (`_roll_sky`)
var _night_rounds := 0 # server: night rounds in a row the sky drew
var clutter_seed := 0: # synced (1.32.0): this round's draw of which things trade places (ClutterShuffle), 0 = all at home
	set(v):
		var changed := v != clutter_seed
		clutter_seed = v
		if changed and _map != null and is_inside_tree():
			_shuffle_clutter()
var night_seed := 0: # synced: this round's draw of lit, dim and dark rooms at night (NightRooms; the start pair in its low 4 bits)
	set(v):
		var changed := v != night_seed
		night_seed = v
		if changed and night and _map != null and is_inside_tree():
			NightRooms.apply(_map, map_id, v)
var weather := 0: # host setting: 0 off, 1 rain, 2 snow (local particles follow each camera)
	set(v):
		var w := clampi(int(v), 0, PH.WEATHER_NAMES.size() - 1)
		var changed := w != weather
		weather = w
		if changed and is_inside_tree() and _ready_to_build:
			_apply_weather()
signal rules_changed # this screen: own_rules is another one
var own_rules := {}: # host setting (synced): what they changed about the modes, "tdm/health" -> value (MatchRules); always a new dictionary
	set(v):
		own_rules = v
		rules_changed.emit()
var now_rules := {} # synced: the rules of the round that runs, only what is not the standard (rule())
var mode := 0 # host setting (synced): what the next round plays (PH.Mode); what runs right now is fight.mode
var fight: Firefight # the shooter modes: sides, guns, points
var hide_time := PH.HIDE_TIME
var hunt_time := PH.HUNT_TIME
var hunt_auto := true # synced: hunt time follows the map and the number of props (MapBuilder.hunt_time)
var _round_hunt := PH.HUNT_TIME # server: this round's hunting time
var players_per_hunter := PH.PLAYERS_PER_HUNTER
var match_rounds := PH.MATCH_ROUNDS # host setting: rounds per match
var match_len := 0 # synced: how many rounds this match really has, so everyone hunts equally often (0 = not started)
var last_stand_on := true # host setting: allow the Last Stand sniper
var low_gravity := false # host setting: moon gravity for players and grenades
var vote_counts := {} # map id -> votes this ROUND_OVER (server-published); at the end of a match: index into vote_options
var party := -1 # synced (1.32.0): which game of the Party Mix this is (PH.PARTY), -1 = none
var party_points := {} # synced (1.32.0): name -> party points so far
var vote_options: Array = [] # synced (1.32.0): at the end of a match, the next game to vote for: [mode, map] each; [] = maps only
var dedicated := false # true when the server has no local player
var play: PlayOfRound # the film of the best moment
var voice: VoiceChat # players hear each other by distance
var mischief: Mischief # thrown voices and ghosts
var pings: Pings # team pings (1.32.0)
var switches: MapSwitches # light switches, the gym buzzer, glass doors (1.32.0)
var lights_off := 0 # synced (1.32.0): the rooms whose light switch somebody turned off (MapSwitches.spots, one bit each)
var jobs: PropJobs # points for daring, side jobs
var kit: HunterKit # each hunter's extra tool
var duel: LastStand # the last prop's rifle against the hunters: head start, room calls
var clock: TauntClock # when a quiet prop has to make itself heard
var tumble: Tumble # shot fakes that fall over
var rules: HouseRules # votes to kick, players who are away
var lobby: LobbyDesk # who is ready, when the next round starts and who hunts in it
var match_host: MatchHost # who may change the match settings on a dedicated server
var lobby_host := 0: # dedicated server (synced): the player who may change them, next to the admins
	set(v):
		if v == lobby_host:
			return
		lobby_host = v
		if match_host:
			match_host.on_changed()
var motd := "": # host setting: message of the day, synced and shown in the lobby
	set(v):
		var t := str(v)
		var changed := t != motd
		motd = t
		if changed:
			print("[PH] %s: MOTD: %s" % [Net.local_name, motd if not motd.is_empty() else "(none)"])

var players_root: Node3D
var spawner: MultiplayerSpawner
var clones_root: Node3D
var _clone_seq := 0
var grenades_root: Node3D
var grenade_spawner: MultiplayerSpawner
var hud: CanvasLayer
var _map: Node3D
var _last_stand_music: AudioStreamPlayer
var _music: AudioStreamPlayer # calm lobby / tense hunt phase loops
var _music_kind := ""
var _weather_fx: GPUParticles3D # rain/snow around the local camera (local peers only)
var _weather_audio: AudioStreamPlayer # quiet rain or snow-wind loop (local peers only)
var map_sounds: MapSounds # the map's own voice and hums
var _amb_in: AudioStreamPlayer # ambience beds, crossfaded by whether there is a roof over the camera
var _amb_out: AudioStreamPlayer
var _amb_mix := 0.5 # 1 = indoors
var _amb_target := 0.5
var _amb_check := 0.0
var _weather_count := 0
var _grenade_seq := 0

# --- Server-only bookkeeping ---
var _autostart := 0 # start automatically once this many players are in (0 = off)
var lobby_countdown := -1.0 # server: countdown length for every round, -1 = the normal ones (LobbyDesk._length)
var round_began_ms := 0 # server: when the last round began
var _over_t := 0.0 # server: s since the round (or the match) ended...
var _over_film := 0.0 # ...how long the play of the round runs in that time...
var _over_len := 0.0 # ...and the whole time, when not everybody is ready before
var _over_early := false
var _reload_seq := {} # server: peer id -> number of the AK reload in progress (a cancelled one is ignored)
var _last_spawn_pair := -1 # server: the spawn pair the last round used (the next one picks another)
var infection := false # host option (synced): found props turn into hunters, the last survivor gets the rifle
var found_join := false # host option (synced): a found prop comes back as a hunter (off by default)
var _join_queue := {} # server: peer id -> true once a found prop is due to join the hunters this round
var _infected_round := false # server: this round was started as an infection round
var _turning := {} # infection: found props on their way to the hunters (peer id -> true)
var _lone_hunter := false # server: this round started with one hunter, who may still come back once
var _second_wind := 0 # server: peer id of a lone hunter on the way back (0 = nobody)
var _converted := {} # server: peer id -> true for found props now hunting (no hunters-win bonus)
var _round_start_scores := {} # server: display name -> score when this round started (Round MVP)
var _round_had_hunters := false
var _round_had_props := false
var _times_hunter := {} # player name -> rounds played as hunter (fair rotation; survives rejoining)
var _saved_scores := {} # player name -> score, kept when someone leaves so a rejoin keeps it
var _round_finds := {} # peer id -> props found this round
var _round_hits := {} # peer id -> times a real prop was hit this round
var _round_taunts := {} # peer id -> player-triggered taunts this round
var _round_decoys := {} # display name -> fake props shot this round
var _round_survival := {} # peer id -> seconds alive as a prop this round (Best hider award)
var _round_clone_fooled := {} # peer id -> times a hunter shot this prop's decoy clone (Decoy master award)
var _next_shot_ms := {} # peer id -> earliest time (ms) of the next accepted shot
var _shots_refused := {} # peer id -> shots refused by the fire-rate check (logged every 10)
var _admins := {} # peer id -> true: logged in with /login on this server (the listen host always is)
var _login_fails := {} # peer id -> wrong /login attempts
var _admin_password := "" # --admin-password=X (dedicated servers); empty = nobody can log in
var _allow_bots_cmd := false # --allow-bots: /bots works on a dedicated server
var _last_boost_ms := {} # peer id -> time of the last speed burst
var _pending_map := -1 # map change requested mid-round, applied back in the lobby
var _dark_mode := false # it is night only because the zombies are played
var _pending_night := -1 # night change requested mid-round (-1 = none), applied back in the lobby
var _rebuild_pending := false # another map is wanted, see _rebuild_soon
var _rebuild_t := 0.0 # s since then...
var _rebuild_frames := 0 # ...and frames
var _first_word := false # a client that just came in: it does not know yet which map to build
var _built_tick := 0 # physics tick of the last build
var _ready_to_build := false # guard: don't rebuild the map twice while _ready is still applying settings
var _votes := {} # peer id -> map id, server-only, reset every ROUND_OVER
var _match_done := false
var _match_taunts := {} # display name -> player-triggered taunts
var _match_finds := {} # display name -> props found
var _match_survival := {} # display name -> seconds alive during hunts
var _match_decoys := {} # display name -> fake props shot
var _auto_taunt_interval := -1.0 # --auto-taunt=S shortens it for tests (smoke L); -1 = as the rules say (quiet_after)
var _allow_solo := false # --allow-solo: a 1-player round with no hunters (smoke T's calm hunt)
var _solo_warned := false
var _kill_player_name := "" # test hook: --kill-player=NAME kills that player shortly after the hunt starts
var _kill_done := false
var _kill_timer := 0.3 # long enough for clients to see Hunting, short enough to beat the hunter's shots
var _perf_log := false # --perf-log: sample frame times on the server (optional smoke D)
var _perf_acc := 0.0
var _perf_frames := 0
var _perf_max := 0.0
var _perf_timer := 0.0


func _ready() -> void:
	dedicated = Net.dedicated
	if multiplayer.is_server():
		_autostart = int(Net.args.get("autostart", 0))
		if Net.args.has("party"): # test hook (1.32.0): the Party Mix from the start
			get_tree().create_timer(1.0).timeout.connect(func() -> void:
				party = 0
				party_points = {}
				_party_game())
		# The official/dedicated lobby counts down so friends can join before the round. A listen host's own
		# autostart (practice bots) stays quick.
		lobby_countdown = float(Net.args.get("lobby-countdown", -1.0 if dedicated else PH.LOBBY_AUTOSTART_DELAY))
		map_id = clampi(int(Net.args.get("map", Settings.host_map)), 0, MapBuilder.count() - 1)
		hide_time = float(Net.args.get("hide-time", Settings.host_hide_time))
		hunt_time = float(Net.args.get("hunt-time", Settings.host_hunt_time))
		hunt_auto = Settings.host_hunt_auto and not Net.args.has("hunt-time")
		players_per_hunter = int(Net.args.get("ratio", Settings.host_players_per_hunter))
		match_rounds = clampi(int(Net.args.get("rounds", Settings.host_match_rounds)), 1, 20)
		_kill_player_name = str(Net.args.get("kill-player", ""))
		_kill_timer = float(Net.args.get("kill-after", _kill_timer)) # s into the hunt
		_perf_log = Net.args.has("perf-log")
		_lag_comp = not Net.args.has("no-lag-comp")
		_admin_password = str(Net.args.get("admin-password", "")).strip_edges()
		if _admin_password.is_empty(): # the hosted server keeps it in an env file, out of the process list
			_admin_password = OS.get_environment("PROPHUNT_ADMIN_PASSWORD").strip_edges()
		if Net.dedicated:
			print("[PH] admin login: %s" % ("on (/login)" if not _admin_password.is_empty() else "off (no password set)"))
		_allow_bots_cmd = Net.args.has("allow-bots")
		_auto_taunt_interval = float(Net.args.get("auto-taunt", -1.0))
		_allow_solo = Net.args.has("allow-solo")
		if Net.args.has("practice-bots"): # test hook / quick start: --practice-bots=N
			set_match_setting.call_deferred("bots", int(Net.args["practice-bots"]))
		if _perf_log and str(Net.args.get("vsync", "")) != "0":
			Engine.max_fps = 60 # measure a normal 60 fps server, not an uncapped headless loop
		if Net.args.has("last-stand"):
			var v: Variant = Net.args["last-stand"]
			last_stand_on = v is bool or str(v).to_lower() not in ["0", "false", "off", "no"]
		else:
			last_stand_on = Settings.host_last_stand
		if Net.args.has("found-join"):
			var vf: Variant = Net.args["found-join"]
			found_join = vf is bool or str(vf).to_lower() not in ["0", "false", "off", "no"]
		else:
			found_join = Settings.host_found_join
		mode = Settings.host_mode
		rules_chosen()
		if Net.args.has("mode"):
			mode = maxi(PH.mode_from_name(str(Net.args["mode"])), 0)
		if not Net.args.has("map") and not MapBuilder.fits(map_id, mode): # (1.33.0) a saved map the game is not made for
			map_id = MapBuilder.maps_for_mode(mode)[0]
		if Net.args.has("infection"):
			var vi: Variant = Net.args["infection"]
			infection = vi is bool or str(vi).to_lower() not in ["0", "false", "off", "no"]
		else:
			infection = Settings.host_infection
		if Net.args.has("night"):
			var vn: Variant = Net.args["night"]
			night = vn is bool or str(vn).to_lower() not in ["0", "false", "off", "no"]
		else:
			night = Settings.host_night or mode == PH.Mode.ZOMBIES
			_dark_mode = mode == PH.Mode.ZOMBIES and not Settings.host_night
		if Net.args.has("weather"):
			var ww := PH.weather_from_name(str(Net.args["weather"]))
			if ww >= 0:
				weather = ww
			else:
				print("[PH] unknown --weather value '%s', using off" % str(Net.args["weather"]))
		else:
			weather = Settings.host_weather
		if Net.args.has("low-gravity"):
			var vg: Variant = Net.args["low-gravity"]
			low_gravity = vg is bool or str(vg).to_lower() not in ["0", "false", "off", "no"]
		else:
			low_gravity = Settings.host_low_gravity
		# A sky fixed on the command line stays fixed (tests); --sky-auto switches it on for one.
		sky_auto = Net.args.has("sky-auto") or (Settings.host_sky_auto and not Net.args.has("night") and not Net.args.has("weather"))
		if Net.args.has("motd"): # `_` stands in for spaces on the command line
			motd = str(Net.args["motd"]).replace("_", " ").strip_edges().substr(0, PH.MOTD_MAX_LENGTH)
		else:
			motd = str(Settings.host_motd).strip_edges().substr(0, PH.MOTD_MAX_LENGTH)
	match_host = MatchHost.new()
	match_host.name = "MatchHost"
	match_host.game = self
	add_child(match_host)
	if multiplayer.is_server():
		match_host.learn_own()
	play = PlayOfRound.new()
	play.name = "Play"
	play.game = self
	add_child(play)
	voice = VoiceChat.new()
	voice.name = "VoiceChat"
	voice.game = self
	add_child(voice)
	pings = Pings.new()
	pings.name = "Pings"
	pings.game = self
	add_child(pings)
	switches = MapSwitches.new()
	switches.name = "Switches"
	switches.game = self
	add_child(switches)
	var fun := LobbyFun.new()
	fun.name = "LobbyFun"
	fun.game = self
	add_child(fun)
	mischief = Mischief.new()
	mischief.name = "Mischief"
	mischief.game = self
	add_child(mischief)
	jobs = PropJobs.new()
	jobs.name = "PropJobs"
	jobs.game = self
	add_child(jobs)
	kit = HunterKit.new()
	kit.name = "HunterKit"
	kit.game = self
	add_child(kit)
	duel = LastStand.new()
	duel.name = "Duel"
	duel.game = self
	add_child(duel)
	clock = TauntClock.new()
	clock.name = "TauntClock"
	clock.game = self
	add_child(clock)
	rules = HouseRules.new()
	rules.name = "HouseRules"
	rules.game = self
	add_child(rules)
	tumble = Tumble.new()
	tumble.name = "Tumble"
	tumble.game = self
	add_child(tumble)
	lobby = LobbyDesk.new()
	lobby.name = "Lobby"
	lobby.game = self
	add_child(lobby)
	fight = Firefight.new()
	fight.name = "Fight"
	fight.game = self
	add_child(fight)
	if DisplayServer.get_name() != "headless":
		var mirrors := Mirrors.new()
		mirrors.name = "Mirrors"
		mirrors.game = self
		add_child(mirrors)
	_ready_to_build = true
	if multiplayer.is_server():
		_build_map()
	else: # it is told which one in a moment; until then the "Joining" card is up (_rebuild_tick)
		_first_word = true

	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)

	clones_root = Node3D.new()
	clones_root.name = "Clones"
	add_child(clones_root)

	spawner = MultiplayerSpawner.new()
	spawner.name = "Spawner"
	spawner.spawn_path = NodePath("../Players")
	spawner.spawn_function = _spawn_player
	add_child(spawner)

	grenades_root = Node3D.new()
	grenades_root.name = "Grenades"
	add_child(grenades_root)

	grenade_spawner = MultiplayerSpawner.new()
	grenade_spawner.name = "GrenadeSpawner"
	grenade_spawner.spawn_path = NodePath("../Grenades")
	grenade_spawner.spawn_function = _spawn_grenade
	add_child(grenade_spawner)

	_add_phase_sync()

	if not (dedicated and multiplayer.is_server()):
		moments = RoundMoments.new()
		moments.name = "Moments"
		moments.game = self
		add_child(moments)
		hud = HudScript.new()
		hud.game = self
		add_child(hud)
		_last_stand_music = AudioStreamPlayer.new()
		_last_stand_music.stream = Sfx.stream("laststand_loop")
		_last_stand_music.volume_db = PH.MUSIC_BASE_DB + 2.0
		_last_stand_music.bus = Sfx.bus("Music")
		add_child(_last_stand_music)
		_music = AudioStreamPlayer.new()
		_music.name = "Music"
		_music.volume_db = PH.MUSIC_BASE_DB
		_music.bus = Sfx.bus("Music") # the Music bus carries Settings.music_volume
		add_child(_music)
		_setup_music_layers()
		Sfx.occlusion_log = Net.args.has("occlusion-log")
		_weather_audio = AudioStreamPlayer.new()
		_weather_audio.name = "WeatherAudio"
		_weather_audio.stream = Sfx.stream("rain_loop")
		_weather_audio.volume_db = PH.RAIN_VOLUME_DB
		_weather_audio.bus = Sfx.bus("Effects")
		add_child(_weather_audio)
		if DisplayServer.get_name() != "headless":
			_amb_in = AudioStreamPlayer.new()
			_amb_in.stream = Sfx.stream("amb_indoor_loop")
			_amb_out = AudioStreamPlayer.new()
			_amb_out.stream = Sfx.stream("amb_outdoor_loop")
			for a: AudioStreamPlayer in [_amb_in, _amb_out]:
				a.volume_db = -60.0
				a.bus = Sfx.bus("Effects")
				add_child(a)
				a.play()
			_set_outdoor_ambience()

	map_sounds = MapSounds.new()
	map_sounds.name = "MapSounds"
	map_sounds.game = self
	add_child(map_sounds)

	_apply_weather() # tint the sky and start the local rain/snow view (if the host had it on)
	MatchWatch.start(self) # (only with its test options)

	if multiplayer.is_server():
		lobby.open()
		Net.roster_changed.connect(_sync_players)
		_sync_players()
		Net.lan_info_provider = Callable(self, "_lan_beacon_info") # fields for the LAN game list
		print("[PH] map: %s, hide %ds, hunt %ds, 1 hunter per %d, %d round(s)/match, last stand %s, night %s, low gravity %s, weather %s%s" % [
			MapBuilder.map_name(map_id), hide_time, hunt_time, players_per_hunter, match_rounds,
			"on" if last_stand_on else "off", "on" if night else "off", "on" if low_gravity else "off",
			PH.weather_name(weather), " (dedicated)" if dedicated else ""])
		if mode != 0:
			print("[PH] mode: %s" % PH.MODE_NAMES[mode])


## Server: the live fields the LAN beacon advertises to menu clients.
func _lan_beacon_info() -> Dictionary:
	var host_name := Net.local_name
	if Net.players.has(1):
		host_name = Net.player_name(1)
	return {
		"name": host_name,
		"map": MapBuilder.map_name(map_id),
		"players": Net.players.size(),
		"max": PH.MAX_PLAYERS,
		"phase": PH.phase_name(phase) if not gunning() or phase == PH.Phase.LOBBY else ("Fighting" if phase <= PH.Phase.HUNTING else "Results"),
		"mode": PH.MODE_NAMES[fight.mode if gunning() else mode],
		"dedicated": dedicated,
	}


## --perf-log: every 5 s log the server's frame rate and CPU process time (optional smoke D).
var _net_stats_t := 0.0
var _net_stats_n := 0


## Server (--net-stats): ENet bytes sent/received per second, logged every 5 s during a hunt.
func _net_stats_tick(delta: float) -> void:
	var enet := multiplayer.multiplayer_peer as NetPeer
	if enet == null or enet.host == null:
		return
	_net_stats_t += delta
	if _net_stats_t < 5.0:
		return
	var sent := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	var recv := enet.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	if phase == PH.Phase.HUNTING:
		_net_stats_n += 1
		print("[PH] net: %.1f KB/s sent, %.1f KB/s received (%d players, hunting)" % [sent / _net_stats_t / 1024.0,
			recv / _net_stats_t / 1024.0, Net.players.size()])
	_net_stats_t = 0.0


func _perf_tick(delta: float) -> void:
	_perf_acc += delta
	_perf_frames += 1
	_perf_timer += delta
	_perf_max = maxf(_perf_max, delta)
	if _perf_timer < 5.0:
		return
	var avg := _perf_acc / maxf(float(_perf_frames), 1.0) * 1000.0
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	print("[PH] perf: frame=%.1fms max=%.1fms proc=%.2fms phys=%.2fms players=%d phase=%s fps=%d draws=%d" % [
		avg, _perf_max * 1000.0, proc, phys, Net.players.size(), PH.phase_name(phase),
		Engine.get_frames_per_second(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	_perf_acc = 0.0
	_perf_frames = 0
	_perf_max = 0.0
	_perf_timer = 0.0


func _exit_tree() -> void:
	Fx.shutdown() # worker threads splitting props must be done before the engine goes


## Another map, or day and night changed: every peer builds it once, with the final values, however many of them changed
## together. All do it at the same time (1.29.0): the server tells the clients first and starts when they have heard it
## (LobbyDesk.word_is_out); a client puts up its "Setting up..." card and starts two frames later, when that is on screen.
func _rebuild_soon() -> void:
	if _first_word: # (_rebuild_tick is on it)
		return
	Net.map_loading() # nobody can answer while it builds
	if hud and DisplayServer.get_name() != "headless":
		hud.show_loading(map_id, night)
	if multiplayer.is_server() or not _rebuild_pending:
		_rebuild_t = 0.0
		_rebuild_frames = 0
	_rebuild_pending = true
	lobby.building()
	lobby.heard.call_deferred() # (map and night come together: say what both are)


func _rebuild_tick(delta: float) -> void:
	_rebuild_t += delta
	_rebuild_frames += 1
	if _first_word:
		if _rebuild_t > 30.0 and Net.is_online(): # (should not happen)
			_on_first_word()
		return
	if _rebuild_frames == 1 and _map and hud: # (gone for good before the next one comes: two do not fit everywhere)
		remove_child(_map)
		_map.queue_free()
		_map = null
	if _rebuild_frames <= 2 or (multiplayer.is_server() and not lobby.word_is_out(_rebuild_t)):
		return
	_rebuild_pending = false
	_build_map()
	if hud and DisplayServer.get_name() != "headless":
		hud.hide_loading()


## A client that just came in has its first news from the server, so it knows which map is on. (Until 1.28.0 it built
## the first map of the list before it even connected, only to throw it away.)
func _on_first_word() -> void:
	if not _first_word:
		return
	_first_word = false
	_rebuild_soon()


## Is this a client that has not heard yet which map is on?
func waits_for_map() -> bool:
	return _first_word


## Is the map of `map_id` there (and not about to be built)?
func map_is_built() -> bool:
	return not _rebuild_pending and _map != null and _map.is_inside_tree()


## ...and has the physics world had a moment to take it in? (Server: before it looks for free spots on it.)
func map_settled() -> bool:
	return Engine.get_physics_frames() > _built_tick + 2


## The outdoor bed for this map (1.33.0): its own loop when its def names one in "amb_out", else the shared one.
func _set_outdoor_ambience() -> void:
	if _amb_out == null:
		return
	var bed := MapBuilder.outdoor_ambience(map_id) # (one of: amb_outdoor_loop, amb_dock_loop, amb_plaza_loop, amb_roof_loop, amb_mill_loop)
	var s := Sfx.stream(bed)
	if _amb_out.stream != s:
		_amb_out.stream = s
		_amb_out.play()


func _build_map() -> void:
	# Dedicated servers hold one map's prop models at a time (1.17.0): the old map is freed at once
	# (not at the end of the frame) and its models dropped before the new map loads. Holding every
	# map's models took the hosted server to ~1.3 GB and its 1.8 GB VPS killed it.
	# --keep-models-from=MB (1.31.1, server/prophunt.service): a server with at least that much memory keeps
	# them all (about 240 MB more; going back to a map then reads no model files).
	var lean := Net.dedicated and not Net.args.has("keep-all-models") and not _roomy_server()
	var freed := 0
	if _map:
		remove_child(_map)
		if lean:
			_map.free()
		else:
			_map.queue_free()
		_map = null
	if lean:
		freed = PropLibrary.begin_model_usage(map_id)
	elif not Fx.off():
		FxBits.of(self).clear() # splinters of the old map's last prop
		PropBreak.clear(self)
		PropBreak.forget()
	var t0 := Time.get_ticks_msec()
	Net.map_loading() # everybody builds it now, and nobody can answer meanwhile
	_map = MapBuilder.build(self, map_id, night)
	move_child(_map, 0)
	_set_outdoor_ambience()
	if night:
		NightRooms.apply(_map, map_id, night_seed)
	ClutterShuffle.note(_map, map_id)
	_shuffle_clutter()
	if Net.args.has("slow-build"): # test hook (smoke SB): a slow PC, which says nothing for this many seconds more
		print("[PH] %s: test - loading takes %s s longer" % [Net.local_name, Net.args["slow-build"]])
		OS.delay_msec(int(float(Net.args["slow-build"]) * 1000.0))
	if lean:
		freed += PropLibrary.end_model_usage(map_id)
		if freed > 0:
			print("[PH] %s: released %d prop models the new map does not use" % [Net.local_name, freed])
	print("[PH] %s: built map %s (%d decoys%s) in %d ms" % [Net.local_name, MapBuilder.map_name(map_id),
		get_tree().get_nodes_in_group("decoy").size(), ", night" if night else "", Time.get_ticks_msec() - t0])
	Net.map_loading()
	_built_tick = Engine.get_physics_frames()
	lobby.built()
	Fx.warm(self, night)
	WarmUp.run(self)
	_apply_weather() # a rebuilt map starts with the plain sky; tint it for the host's weather again
	Settings.apply_brightness()
	if Net.args.has("mem-report"):
		get_tree().create_timer(3.0).timeout.connect(_mem_report)


## --keep-models-from=MB: does this machine have at least MB of memory? (Asked once; the answer is logged.)
var _roomy := -1
func _roomy_server() -> bool:
	if _roomy < 0:
		_roomy = 0
		if Net.args.has("keep-models-from"):
			var have := int(OS.get_memory_info().get("physical", 0) / 1048576.0)
			var need := int(str(Net.args["keep-models-from"]))
			_roomy = 1 if have >= need else 0
			print("[PH] %s: %d MB of memory, %s" % [Net.local_name, have,
				"keeping every map's prop models" if _roomy == 1 else "one map's prop models at a time (under %d MB)" % need])
	return _roomy == 1


## --mem-report: memory and cache sizes after each map build (the hosted server's memory checks).
func _mem_report() -> void:
	print("[PH] mem: %s: static %d MB (peak %d MB), %d objects, %d resources, %d nodes; prop models cached %d, prop meshes %d, shapes %d, materials %d" % [
		MapBuilder.map_name(map_id), int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), PropLibrary.cached_model_count(),
		PropLibrary._meshes.size(), PropLibrary._shapes.size(), Materials._materials.size()])
	if DisplayServer.get_name() == "headless":
		return
	# a window: what the graphics card holds
	print("[PH] mem video: %s: %d MB, textures %d MB, meshes %d MB" % [MapBuilder.map_name(map_id),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0),
		int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0)])


## Two synchronizers (1.32.0): one may change at most 64 values (Godot marks them in a 64-bit mask; with more, every screen
## refused the updates as "too small" and saw nothing of the round). PhaseSync has the game's, FightSync the shooter modes'.
func _add_phase_sync() -> void:
	_add_sync("FightSync", Firefight.synced())
	var cfg := SceneReplicationConfig.new()
	for prop in ["mode", "own_rules", "now_rules", "last_stand_id", "phase", "time_left", "round_num", "status_text", "map_id", "hide_time", "hunt_time", "hunt_auto",
			"players_per_hunter", "match_rounds", "match_len", "last_stand_on", "found_join", "infection", "vote_counts", "vote_options", "party", "party_points", "lights_off", "dedicated", "lobby_host", "night", "low_gravity", "weather", "sky_auto",
			"motd", "night_seed", "clutter_seed", "Lobby:board", "Duel:hold", "Duel:spare", "Duel:coming", "Duel:rounds", "Duel:dry"]:
		var np := NodePath(prop if ":" in prop else ".:" + prop)
		cfg.add_property(np)
		cfg.property_set_replication_mode(np, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	assert(cfg.get_properties().size() <= 64)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "PhaseSync"
	sync.replication_config = cfg
	sync.delta_interval = 0.1
	add_child(sync)


func _add_sync(sync_name: String, props: Array) -> void:
	var cfg := SceneReplicationConfig.new()
	for prop: String in props:
		var np := NodePath(prop)
		cfg.add_property(np)
		cfg.property_set_replication_mode(np, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	assert(props.size() <= 64)
	var sync := MultiplayerSynchronizer.new()
	sync.name = sync_name
	sync.replication_config = cfg
	sync.delta_interval = 0.1
	add_child(sync)
	if not multiplayer.is_server():
		sync.delta_synchronized.connect(_on_first_word, CONNECT_ONE_SHOT)
		sync.synchronized.connect(_on_first_word, CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	if _rebuild_pending or _first_word:
		_rebuild_tick(delta)
	_update_music()
	_update_last_stand_music()
	_update_weather_fx()
	_update_ambience(delta)
	_layout_name_tags()
	if not multiplayer.is_server():
		# Smooth the clock between syncs; the server value overwrites this.
		if phase != PH.Phase.LOBBY and not duel.holding():
			time_left = maxf(time_left - delta, 0.0)
		return
	if _perf_log:
		_perf_tick(delta)
	if Net.args.has("net-stats"):
		_net_stats_tick(delta)
	if Net.args.has("map-cycle") and phase == PH.Phase.LOBBY: # test hook: next map every S s (memory checks)
		_map_cycle_timer += delta
		if _map_cycle_timer >= float(Net.args["map-cycle"]):
			_map_cycle_timer = 0.0
			_change_map((map_id + 1) % MapBuilder.count()) # (every map, whatever it is made for)
	match phase:
		PH.Phase.LOBBY:
			lobby.tick(delta)
		PH.Phase.HIDING when gunning():
			fight.count(delta)
		PH.Phase.HUNTING when gunning():
			fight.tick(delta)
		PH.Phase.HIDING:
			time_left -= delta
			if time_left <= 0.0:
				_set_phase(PH.Phase.HUNTING, _round_hunt)
				_feed.rpc("Ready or not, here they come!")
				if Net.args.has("tumble-test"): # test hook: some fakes near the first player are shot, then blown up
					var who: Node3D = all_players()[0]
					get_tree().create_timer(2.0).timeout.connect(func() -> void: tumble.test(who.global_position))
		PH.Phase.HUNTING:
			if not duel.holding(): # (the clock waits for the duel's head start)
				time_left -= delta
			for p in all_players():
				if p.alive and p.team == PH.Team.PROP:
					_match_survival[p.display_name] = float(_match_survival.get(p.display_name, 0.0)) + delta
					_round_survival[p.peer_id] = float(_round_survival.get(p.peer_id, 0.0)) + delta
					p.survived += delta
			_note_close_calls(delta)
			jobs.tick(delta)
			kit.tick(delta)
			duel.tick(delta)
			clock.tick()
			if _round_props_start == 1 and _round_had_hunters and last_stand_id == 0 \
					and time_left <= PH.LAST_STAND_SOLO_TIME:
				_start_last_stand(true) # 2-3 player games: the lone prop gets a fighting chance
			if Net.args.has("hurt-player"): # test hook (smoke FU): NAME,S - a bullet grazes that player S s into the hunt
				var v := str(Net.args["hurt-player"]).split(",")
				for p in all_players():
					if p.display_name == v[0] and p.alive and _round_hunt - time_left >= float(v[1]):
						Net.args.erase("hurt-player")
						_hit_knockback.rpc_id(p.peer_id, Vector3.FORWARD)
						p.server_damage(5)
						_maybe_boost(p)
			if _kill_player_name != "" and not _kill_done: # test hook for dead-chat checks
				_kill_timer -= delta
				if _kill_timer <= 0.0:
					_kill_done = true
					# NAME[,NAME...]; @hunter = a hunter other than --first-hunter, @prop = any prop
					for who in _kill_player_name.split(",", false):
						for p in all_players():
							var hit: bool = p.display_name == who
							if who == "@hunter":
								hit = p.team == PH.Team.HUNTER and p.display_name != str(Net.args.get("first-hunter", ""))
							elif who == "@prop":
								hit = p.team == PH.Team.PROP
							if p.alive and hit:
								if p.team == PH.Team.PROP:
									note_hide_spot(p, false)
								p.alive = false
								jobs.pay(p)
								p.deaths += 1
								print("[PH] test hook: killed %s (%s)" % [p.display_name, PH.team_name(p.team)])
								if Net.args.has("kill-show"): # (smoke MI: everybody sees it, as after a real shot)
									_death_fx.rpc(p.global_position, p.peer_id, Vector3.FORWARD, 0.5)
								_check_win()
								break
			if time_left <= 0.0:
				_end_round(PH.Team.PROP, "Time's up - the props survived%s!" % (" the infection" if _infected_round else ""))
		PH.Phase.ROUND_OVER, PH.Phase.MATCH_OVER:
			_over_t += delta
			time_left = _over_len - _over_t
			var early := false
			if lobby.everybody_ready() and _over_t >= _over_film + _head_time() - 0.3: # nobody wants to wait: a last look and on
				var least := maxf(_seen_enough() - _over_t, 0.0)
				if least < time_left - 0.1:
					early = true
					if not _over_early:
						print("[PH] everybody is ready: the %s screen ends early (in %.1f s, not %.1f s)" % [
							PH.phase_name(phase).to_lower().replace("round over", "round-over"), least, time_left])
					time_left = least
			_over_early = early
			if time_left <= 0.0:
				_return_to_lobby()


## Calm lobby loop, tense hunt loop; the Last Stand loop replaces the hunt music while it runs.
func _update_music() -> void:
	if _music == null:
		return
	var kind := "lobby_loop"
	if phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING:
		kind = "hunt_loop"
	if phase == PH.Phase.HIDING and _hide_file:
		kind = "hide_loop" # a recorded hiding cue, when one is in assets/sfx
	if last_stand_id != 0 and phase == PH.Phase.HUNTING and not duel.waits():
		kind = "" # the Last Stand loop takes the mix
	if gunning() and phase != PH.Phase.MATCH_OVER:
		kind = fight.horde.music() if fight.mode == PH.Mode.ZOMBIES else "action_loop" # (1.33.0: songs, bosses, special rounds)
	_update_music_layers(kind)
	if kind == _music_kind:
		return
	_music_kind = kind
	if kind == "":
		_music.stop()
		print("[PH] %s: music off (last stand)" % Net.local_name)
		return
	_music.stream = Sfx.stream(kind)
	_music.play()
	print("[PH] %s: music -> %s" % [Net.local_name, kind])


var _intensity: AudioStreamPlayer # the last 30 s of a hunt: clock ticks and a low rumble under the music
var _intensity_on := false
var _hide_muffle := false
var _hide_file := false # assets/sfx has its own hide_loop
var _muffle_fx: AudioEffectLowPassFilter # on the Music bus, only on while props hide
var _muffle_tween: Tween


## Music bus extras (1.18.0): while the props hide, the hunt track plays muffled (a separate
## hiding cue) and opens up when the hunters are released; the last 30 s of a hunt add the
## intensity layer. A recorded hide_loop file in assets/sfx replaces the muffled take.
func _setup_music_layers() -> void:
	_hide_file = not Sfx.override_files("hide_loop").is_empty()
	_intensity = AudioStreamPlayer.new()
	_intensity.name = "MusicIntensity"
	_intensity.stream = Sfx.stream("hunt_intensity_loop")
	_intensity.volume_db = -60.0
	_intensity.bus = Sfx.bus("Music")
	add_child(_intensity)
	var idx := AudioServer.get_bus_index("Music")
	if idx < 0:
		return
	for i in AudioServer.get_bus_effect_count(idx): # one per session: reuse it across games
		var fx := AudioServer.get_bus_effect(idx, i)
		if fx is AudioEffectLowPassFilter and fx.resource_name == "HideMuffle":
			_muffle_fx = fx
			AudioServer.set_bus_effect_enabled(idx, i, false)
	if _muffle_fx == null:
		_muffle_fx = AudioEffectLowPassFilter.new()
		_muffle_fx.resource_name = "HideMuffle"
		AudioServer.add_bus_effect(idx, _muffle_fx)
		AudioServer.set_bus_effect_enabled(idx, AudioServer.get_bus_effect_count(idx) - 1, false)


func _set_muffle_enabled(on: bool) -> void:
	var idx := AudioServer.get_bus_index("Music")
	if idx < 0 or _muffle_fx == null:
		return
	for i in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx, i) == _muffle_fx:
			AudioServer.set_bus_effect_enabled(idx, i, on)


func _update_music_layers(kind: String) -> void:
	var muffle := phase == PH.Phase.HIDING and kind == "hunt_loop"
	if muffle != _hide_muffle and _muffle_fx != null:
		_hide_muffle = muffle
		if _muffle_tween and _muffle_tween.is_valid():
			_muffle_tween.kill()
		if muffle:
			_muffle_fx.cutoff_hz = PH.HIDE_MUSIC_CUTOFF_HZ
			_set_muffle_enabled(true)
			print("[PH] %s: music: hiding cue (muffled)" % Net.local_name)
		else: # the hunt opens the music up over a second and a half
			_muffle_tween = create_tween()
			_muffle_tween.tween_property(_muffle_fx, "cutoff_hz", 18000.0, 1.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			_muffle_tween.tween_callback(_set_muffle_enabled.bind(false))
			print("[PH] %s: music: the hunt opens up" % Net.local_name)
	if _intensity == null:
		return
	var want := phase == PH.Phase.HUNTING and last_stand_id == 0 and not (gunning() and fight.mode > PH.Mode.ROOM) and time_left > 0.0 		and time_left <= PH.MUSIC_INTENSITY_TIME
	if want == _intensity_on:
		return
	_intensity_on = want
	var tw := create_tween()
	if want:
		_intensity.volume_db = -40.0
		_intensity.play(fposmod(PH.MUSIC_INTENSITY_TIME - time_left, 2.0)) # ticks land on the clock's seconds
		tw.tween_property(_intensity, "volume_db", PH.MUSIC_BASE_DB + PH.MUSIC_INTENSITY_DB, 2.0)
		print("[PH] %s: music: last 30 s intensity layer on" % Net.local_name)
	else:
		tw.tween_property(_intensity, "volume_db", -60.0, 0.8)
		tw.tween_callback(_intensity.stop)
		print("[PH] %s: music: intensity layer off" % Net.local_name)


## Everyone (including spectators) hears the tense loop only while the Last Stand is running.
## Driven by the synced last_stand_id + phase; the reliable laststand notification also starts it
## immediately, so a Last Stand that ends in the same instant still gets its sting.
func _update_last_stand_music() -> void:
	if phase != PH.Phase.HUNTING or not last_stand_on:
		_stop_last_stand_music()
	elif duel.dry: # the rifle is empty and gone: the duel is over, the hunt goes on
		_fade_last_stand_music()
	elif last_stand_id != 0 and not duel.waits():
		# last_stand_id == 0 while hunting can just mean the sync hasn't arrived yet; the
		# reliable laststand notification may already have started the loop - don't stop it.
		_play_last_stand_music()


func _play_last_stand_music() -> void:
	if _last_stand_music == null or _last_stand_music.playing:
		return
	_last_stand_music.play()
	print("[PH] %s: Last Stand music starts" % Net.local_name)


func _fade_last_stand_music() -> void:
	if _last_stand_music == null or not _last_stand_music.playing or _last_stand_music.has_meta("fading"):
		return
	_last_stand_music.set_meta("fading", true)
	var was := _last_stand_music.volume_db
	var tw := create_tween()
	tw.tween_property(_last_stand_music, "volume_db", was - 30.0, 2.0)
	tw.tween_callback(func() -> void:
		_last_stand_music.stop()
		_last_stand_music.volume_db = was
		_last_stand_music.remove_meta("fading"))
	print("[PH] %s: Last Stand music fades (the rifle is empty)" % Net.local_name)


func _stop_last_stand_music() -> void:
	if _last_stand_music == null or not _last_stand_music.playing:
		return
	_last_stand_music.stop()
	print("[PH] %s: Last Stand music stops" % Net.local_name)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("start_round") and not input_blocked():
		lobby.press()


## True while the local player is typing (chat), so game keys are ignored.
func input_blocked() -> bool:
	return hud != null and (hud.chat_open or (hud.buy != null and hud.buy.open))


# ---------------------------------------------------------------- players

func _spawn_player(data: Variant) -> Node:
	var p := PlayerScript.new()
	p.setup(int(data["id"]), str(data["name"]), data["pos"])
	return p


## Built on every peer by the grenade spawner; the server moves it (Grenade) and the other peers get
## its transform through the synchronizer.
func _spawn_grenade(data: Variant) -> Node:
	var g := Grenade.new()
	g.name = "G%d" % int(data["id"])
	g.fall = 9.8 * (0.45 if low_gravity else 1.0)
	g.position = data["pos"]
	var thrower := get_player(int(data["by"]))
	if thrower and thrower.body:
		thrower.body.throw()
	if DisplayServer.get_name() != "headless":
		g.add_child(GrenadeLook.make(thrower, Grenade.R))
	g.vel = data["vel"]
	if DisplayServer.get_name() != "headless" and int(data.get("kind", 0)) > 0:
		GrenadeLook.tint(g.get_node("Look"), int(data["kind"]))
	if thrower:
		g.skip = [thrower.get_rid()]
	var cfg := SceneReplicationConfig.new()
	for prop in [".:position", ".:rotation"]:
		var np := NodePath(prop)
		cfg.add_property(np)
		cfg.property_set_replication_mode(np, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	sync.replication_config = cfg
	sync.delta_interval = 0.05
	g.add_child(sync)
	g.set_multiplayer_authority(1)
	return g


## Server: make the spawned players match the roster.
func _sync_players() -> void:
	if not is_inside_tree(): # leaving for the main menu: the roster empties after the game is gone
		return
	var i := 0
	for id in Net.players:
		if not players_root.has_node(str(id)):
			var pname := Net.player_name(id)
			var p: Node = spawner.spawn({"id": id, "name": pname, "pos": MapBuilder.lobby_spawn(map_id, i)})
			p.team = PH.Team.NONE
			p.alive = phase == PH.Phase.LOBBY # late joiners spectate until the next round
			if not p.alive:
				print("[PH] late join: %s spectates until the next round" % pname)
				if id != 1:
					_send_clones_to(id, pname)
					duel.joined()
					tumble.tell(id)
			p.score = int(_saved_scores.get(pname, 0))
			if multiplayer.is_server() and id != 1:
				_feed_others(id, "%s joined" % pname)
			if id != 1 and not motd.is_empty(): # a joining player hears the MOTD once (the host set it)
				_chat.rpc_id(id, "server", "Welcome! %s" % motd)
				print("[PH] welcome chat sent to %s" % pname)
		i += 1
	for p in players_root.get_children():
		if not Net.players.has(p.peer_id) and not p.is_queued_for_deletion():
			_saved_scores[p.display_name] = p.score
			lobby.forget(p.peer_id)
			if multiplayer.is_server():
				_feed_others.call_deferred(p.peer_id, "%s left" % p.display_name) # (two may leave at once)
			p.queue_free()
	match_host.roster_changed()
	_check_win.call_deferred()


## Windowed peers: closest tags keep their spot; a tag that would overlap one already placed on screen
## is pushed up a row (up to PH.NAME_TAG_MAX_LIFT rows), so a crowd reads as a neat stack, not a smudge.
func _layout_name_tags() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var tags := []
	for p in all_players():
		if p.name_label == null or not p.name_label.visible:
			continue
		var wp: Vector3 = p.name_label.global_position
		if cam.is_position_behind(wp):
			continue
		tags.append([cam.global_position.distance_to(wp), p, cam.unproject_position(wp)])
	tags.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	# fixed_size tags: tag pixels -> screen pixels is the same at every distance
	var k := get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(cam.fov) * 0.5)) * PH.NAME_TAG_PIXEL
	var placed: Array[Rect2] = []
	for t: Array in tags:
		var p: Node = t[1]
		var size: Vector2 = p._tag_size * k
		var rect := Rect2(t[2] - size * 0.5, size)
		var lift := 0
		while lift < PH.NAME_TAG_MAX_LIFT and placed.any(func(o: Rect2) -> bool: return o.grow(-2.0).intersects(rect)):
			lift += 1
			rect.position.y -= size.y * 0.92
		placed.append(rect)
		p.set_name_tag_lift(lift * p._tag_size.y * 0.92)


func all_players() -> Array:
	var out := []
	for p in players_root.get_children():
		if not p.is_queued_for_deletion():
			out.append(p)
	return out


## Which label the tin has that this player is disguised as (0 for every other disguise).
func tin_label(peer: int, form: int) -> int:
	return PropLibrary.player_label(peer, round_num, form)


func get_player(id: int) -> Node:
	return players_root.get_node_or_null(str(id))


func local_player() -> Node:
	if players_root == null or not Net.is_online():
		return null
	return get_player(multiplayer.get_unique_id())


## One of the shooter modes is being played (its countdown and its results too).
func gunning() -> bool:
	return fight != null and fight.mode != 0


## May the next map be voted for right now?
func voting() -> bool:
	return phase == PH.Phase.ROUND_OVER or (phase == PH.Phase.MATCH_OVER and (gunning() or not vote_options.is_empty()))


## How many there are to vote for right now (keys 1-6).
func vote_choices() -> int:
	return vote_options.size() if not vote_options.is_empty() else mini(6, MapBuilder.maps_for_mode(mode).size())


## (1.33.0) The map choice `i` of a vote between rounds: the maps made for the game played.
func vote_map(i: int) -> int:
	var maps := MapBuilder.maps_for_mode(mode)
	return maps[clampi(i, 0, maps.size() - 1)]


## Anybody who runs the match (1.32.0): Party Mix on or off.
func ask_party(on: bool) -> void:
	_party_request.rpc_id(1, on)


@rpc("any_peer", "call_local", "reliable")
func _party_request(on: bool) -> void:
	if not multiplayer.is_server():
		return
	var who := multiplayer.get_remote_sender_id()
	if who != 1 and who != lobby_host and who != 0:
		return
	if not on:
		if party >= 0:
			party = -1
			party_points = {}
			_feed.rpc("The Party Mix is off")
		return
	if phase != PH.Phase.LOBBY:
		_feed.rpc("The Party Mix starts in the lobby, between games")
		return
	party = 0
	party_points = {}
	_feed.rpc("Party Mix: %s" % " > ".join(PH.PARTY.map(func(e: Array) -> String: return str(e[3]))))
	print("[PH] party mix on")
	_party_game()


## Server: the next game of the Party Mix, on a map drawn for it.
func _party_game() -> void:
	var e: Array = PH.PARTY[party]
	mode = int(e[0])
	_dark_mode = false
	var maps := MapBuilder.maps_for_mode(mode)
	if maps.size() > 1:
		maps.erase(map_id)
	var m: int = maps[randi() % maps.size()]
	if bool(e[1]) != night and mode != PH.Mode.ZOMBIES:
		_change_night(bool(e[1]))
	elif mode == PH.Mode.ZOMBIES:
		_night_for_mode()
	_change_map(m, true)
	_feed.rpc("Party Mix, game %d of %d: %s on %s" % [party + 1, PH.PARTY.size(), e[3], MapBuilder.map_name(m)])
	_party_said.rpc(party, false)
	print("[PH] party mix: game %d, %s on %s" % [party + 1, e[3], MapBuilder.map_name(m)])


## Server, as a game of the Party Mix ends: the best of it get their party points.
func _party_score() -> void:
	if party < 0:
		return
	var them := all_players().filter(func(p: Node) -> bool: return p.team != PH.Team.NONE or p.score > 0)
	them.sort_custom(func(a: Node, b: Node) -> bool: return a.score > b.score)
	var pts := party_points.duplicate()
	for i in mini(them.size(), PH.PARTY_POINTS.size()):
		var n: String = them[i].display_name
		pts[n] = int(pts.get(n, 0)) + int(PH.PARTY_POINTS[i])
	party_points = pts
	_feed.rpc("Party points: %s" % party_line())


## "Ada 8, Bo 5, Cy 2": best first.
func party_line() -> String:
	var names := party_points.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(party_points[a]) > int(party_points[b]))
	return ", ".join(names.map(func(n: String) -> String: return "%s %d" % [n, int(party_points[n])]))


func _party_done() -> void:
	var names := party_points.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(party_points[a]) > int(party_points[b]))
	var champ: String = names[0] if not names.is_empty() else ""
	if champ != "":
		_feed.rpc("The Party Mix champion: %s with %d party points!" % [champ, int(party_points[champ])])
		print("[PH] party mix over, champion %s" % champ)
		_party_champion.rpc(champ, party_line())
	party = -1
	party_points = {}


@rpc("authority", "call_local", "reliable")
func _party_said(n: int, _last: bool) -> void:
	Sfx.play_voice(self, "vo_party", 0.6)
	if hud:
		hud.notice("Party Mix, game %d of %d: %s" % [n + 1, PH.PARTY.size(), PH.PARTY[clampi(n, 0, PH.PARTY.size() - 1)][3]])


@rpc("authority", "call_local", "reliable")
func _party_champion(champ: String, line: String) -> void:
	Sfx.play_voice(self, "vo_champion", 0.6)
	Sfx.play_ui(self, "win", -4.0)
	if hud:
		hud.notice("Party Mix champion: %s!  (%s)" % [champ, line])


## Server, at the end of a match (1.32.0): what the players may vote for next. The same game on two other maps, and four other
## games, each on a map drawn for it; who is here decides (a mode that needs more players than there are is left out).
func _next_games() -> Array:
	var here := all_players().size()
	var now := fight.mode if gunning() else mode
	var maps := MapBuilder.maps_for_mode(now) # (1.33.0: each game on the maps made for it)
	if maps.size() > 1:
		maps.erase(map_id)
	maps.shuffle()
	var out: Array = []
	for m: int in maps.slice(0, 2):
		out.append([now, m])
	var others := range(PH.MODE_NAMES.size()).filter(func(k: int) -> bool: return k != now and here >= PH.MODE_LEAST[k])
	others.shuffle()
	for k: int in others.slice(0, 6 - out.size()):
		var theirs := MapBuilder.maps_for_mode(k)
		out.append([k, theirs[randi() % theirs.size()]])
	return out


## How many players the next round needs.
func least() -> int:
	return PH.MODE_LEAST[mode]


func is_frozen(p: Node) -> bool:
	return phase == PH.Phase.HIDING and p.team == PH.Team.HUNTER


func nearest_decoy(pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for d in get_tree().get_nodes_in_group("decoy"):
		var dist := pos.distance_squared_to(d.global_position)
		if dist < best_d:
			best_d = dist
			best = d
	return best


func nearest_living(pos: Vector3, team: int) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for p in all_players():
		if p.alive and p.team == team:
			var dist := pos.distance_squared_to(p.global_position)
			if dist < best_d:
				best_d = dist
				best = p
	return best


func living_players() -> Array:
	return all_players().filter(func(p: Node) -> bool: return p.alive and p.team != PH.Team.NONE)


# ---------------------------------------------------------------- match settings (server)

## Server: change match settings. Keys: map, hide_time, hunt_time, players_per_hunter.
## Host: "Practice vs bots" from the main menu - add the bots and start once they are all in.
func start_practice(n: int) -> void:
	if not multiplayer.is_server():
		return
	n = clampi(n, 1, BotLauncher.MAX_BOTS)
	_autostart = n + (0 if dedicated else 1)
	print("[PH] practice match: %d bot(s), %s" % [n, PH.BOT_DIFFICULTY_NAMES[Settings.bot_difficulty]])
	set_match_setting("bots", n)


## Host: start practice bots one at a time (several clients connecting in the same instant
## makes ENet log send errors), or stop the extra ones at once.
func _step_bots() -> void:
	if not is_inside_tree() or not multiplayer.is_server():
		return
	var have := BotLauncher.count()
	if have > _bots_wanted:
		BotLauncher.set_count(_bots_wanted, Net.host_port)
		_feed.rpc("Practice bots: %d" % _bots_wanted)
	elif have < _bots_wanted:
		if BotLauncher.set_count(have + 1, Net.host_port, Settings.bot_difficulty) <= have:
			_feed.rpc("Could not start a practice bot.")
			_bots_wanted = have
		elif have + 1 < _bots_wanted:
			get_tree().create_timer(0.8).timeout.connect(_step_bots)
		else:
			_feed.rpc("Practice bots: %d" % _bots_wanted)


## Server: change a match setting. `guest` = by a dedicated server's first player (MatchHost): it counts
## for now, and the server's own saved settings stay as they are.
## A rule of the round that runs, as whoever runs the match set it up (MatchRules): the same on every peer.
func rule(key: String) -> Variant:
	if now_rules.has(key):
		return now_rules[key]
	var r := MatchRules.find(fight.mode, key)
	if r.is_empty():
		push_error("no rule %s in %s" % [key, PH.MODE_KEYS[fight.mode]])
		return 0
	return r["std"]


## Prop hunt: the health of a prop with that shape.
func prop_health(form: int) -> int:
	return maxi(roundi(PH.prop_max_health(form) * float(rule("prop_health")) / 100.0), 1)


## Server: what a hunter pays for shooting at furniture.
func fake_cost(n: int) -> int:
	return roundi(n * float(rule("penalty")) / 100.0)


## Server: s until a prop nobody has heard gives itself away (0 = never).
func quiet_after() -> float:
	return _auto_taunt_interval if _auto_taunt_interval >= 0.0 else float(rule("quiet"))


## Server, at the start: the rules from the settings, and --rules=tdm/health=200,zombies/start=5 (test hook).
func rules_chosen() -> void:
	own_rules = MatchRules.cleaned(Settings.host_rules)
	for part in str(Net.args.get("rules", "")).split(",", false):
		var kv := part.split("=")
		own_rules = MatchRules.with(own_rules, kv[0], float(kv[1]) if kv.size() > 1 else 1.0)


## Server: a round of `what` begins: it keeps these rules until it is over.
func _take_rules(what: int) -> void:
	now_rules = MatchRules.only(own_rules, what)
	if party >= 0 and int(PH.PARTY[party][0]) == what: # (1.32.0) the Party Mix keeps every game short
		var brisk: Dictionary = PH.PARTY[party][2]
		for k: String in brisk:
			now_rules[k] = brisk[k]
	var told := MatchRules.told(what, now_rules)
	print("[PH] rules: %s" % ("the standard ones" if told.is_empty() else ", ".join(told)))
	if not told.is_empty() and what == 0: # (a fight shows them during its countdown)
		_feed.rpc("Own rules: %s%s" % [", ".join(told.slice(0, 4)), " and %d more (/rules in chat)" % (told.size() - 4) if told.size() > 4 else ""])


func set_match_setting(key: String, value: Variant, guest := false) -> void:
	if not multiplayer.is_server():
		return
	var saved := {}
	if guest:
		for k: String in MatchHost.KEYS:
			saved[k] = Settings.get(MatchHost.KEYS[k]["saved"])
	match key:
		"map":
			var id := clampi(int(value), 0, MapBuilder.count() - 1)
			if not MapBuilder.fits(id, mode): # (1.33.0) each game has the maps made for it
				_feed.rpc("%s is not a %s map" % [MapBuilder.map_name(id), PH.MODE_NAMES[mode]])
				return
			if phase == PH.Phase.LOBBY:
				_pending_map = -1
				_change_map(id)
			else:
				_pending_map = id
				_feed.rpc("Next map: %s" % MapBuilder.map_name(id))
			Settings.host_map = id
		"mode":
			mode = clampi(int(value), 0, PH.MODE_NAMES.size() - 1)
			Settings.host_mode = mode
			_feed.rpc("%s: %s" % ["Mode" if phase == PH.Phase.LOBBY else "Next round", PH.MODE_NAMES[mode]])
			print("[PH] mode -> %s" % PH.MODE_NAMES[mode])
			_night_for_mode()
			var on := map_id if _pending_map < 0 else _pending_map
			if not MapBuilder.fits(on, mode): # (1.33.0) to a map made for it
				var maps := MapBuilder.maps_for_mode(mode)
				var id: int = maps[0] if not maps.has(Settings.host_map) else Settings.host_map
				if phase == PH.Phase.LOBBY:
					_pending_map = -1
					_change_map(id)
				else:
					_pending_map = id
					_feed.rpc("Next map: %s" % MapBuilder.map_name(id))
				Settings.host_map = id
		"hide_time":
			hide_time = float(value)
			Settings.host_hide_time = hide_time
		"hunt_time": # a time picked by hand turns the automatic time off
			hunt_time = float(value)
			Settings.host_hunt_time = hunt_time
			hunt_auto = false
			Settings.host_hunt_auto = false
		"hunt_auto":
			hunt_auto = bool(value)
			Settings.host_hunt_auto = hunt_auto
			_feed.rpc("Hunting time: %s" % ("automatic (fits the map and the number of props)" if hunt_auto
				else "%d:%02d" % [floori(hunt_time / 60.0), roundi(hunt_time) % 60]))
		"players_per_hunter":
			players_per_hunter = int(value)
			Settings.host_players_per_hunter = players_per_hunter
		"match_rounds":
			match_rounds = clampi(int(value), 1, 20)
			Settings.host_match_rounds = match_rounds
		"bots":
			_bots_wanted = clampi(int(value), 0, BotLauncher.MAX_BOTS)
			if _bots_wanted > 0:
				Settings.practice_bots = _bots_wanted
			_step_bots()
		"bot_difficulty":
			Settings.bot_difficulty = clampi(int(value), 0, 2)
			_feed.rpc("Bot difficulty: %s (for bots added from now on)" % PH.BOT_DIFFICULTY_NAMES[Settings.bot_difficulty])
		"laststand":
			last_stand_on = bool(value)
			Settings.host_last_stand = last_stand_on
			_feed.rpc("Last Stand: %s" % ("on" if last_stand_on else "off"))
			if not last_stand_on and last_stand_id != 0: # turning it off also disarms a current sniper
				var armed_prop := get_player(last_stand_id)
				if armed_prop:
					armed_prop.armed = false
					armed_prop.ammo = 0
				last_stand_id = 0
				duel.reset()
		"found_join":
			found_join = bool(value)
			Settings.host_found_join = found_join
			_feed.rpc("Found props join the hunters: %s" % ("on" if found_join else "off"))
		"infection":
			infection = bool(value)
			Settings.host_infection = infection
			_feed.rpc("Infection mode: %s%s" % ["on" if infection else "off",
				"" if not infection or phase == PH.Phase.LOBBY else " (from the next round)"])
		"night":
			var want := bool(value)
			Settings.host_night = want
			_dark_mode = false
			if want == night:
				_pending_night = -1 # (switched on and off again during a round)
			elif phase == PH.Phase.LOBBY:
				_pending_night = -1
				_change_night(want)
				_feed.rpc("Night: %s" % ("on" if want else "off"))
			else: # rebuilding the map mid-round would wipe the decoys; wait for the lobby
				_pending_night = 1 if want else 0
				_feed.rpc("Night %s: next round" % ("on" if want else "off"))
		"weather": # sky tint and local particles only, so this applies live in any phase
			weather = clampi(int(value), 0, PH.WEATHER_NAMES.size() - 1)
			Settings.host_weather = weather
			_feed.rpc("Weather: %s" % PH.weather_name(weather))
		"sky_auto":
			sky_auto = bool(value)
			Settings.host_sky_auto = sky_auto
			_feed.rpc("The sky changes by itself: %s" % ("on, from the next round" if sky_auto else "off"))
		"low_gravity":
			low_gravity = bool(value)
			Settings.host_low_gravity = low_gravity
			_feed.rpc("Low gravity: %s" % ("on" if low_gravity else "off"))
		"motd":
			motd = str(value).strip_edges().substr(0, PH.MOTD_MAX_LENGTH)
			Settings.host_motd = motd
			var line := "MOTD: %s" % motd
			if motd.is_empty():
				line = "MOTD cleared"
			_feed.rpc(line)
		"rules":
			own_rules = MatchRules.cleaned(value)
			Settings.host_rules = own_rules
		"standard":
			own_rules = MatchRules.without(own_rules, int(value))
			Settings.host_rules = own_rules
			_feed.rpc("%s: the standard rules again" % PH.MODE_NAMES[int(value)])
		_:
			if not MatchRules.split(key).is_empty():
				own_rules = MatchRules.with(own_rules, key, value)
				Settings.host_rules = own_rules
	if guest:
		for k: String in saved:
			Settings.set(MatchHost.KEYS[k]["saved"], saved[k])
		return
	match_host.learn(key)
	if not Net.args.has("name"): # test runs don't touch the player's saved settings
		Settings.save()


## `said`: the players have just been told which one (the vote).
func _change_map(id: int, said := false) -> void:
	if id == map_id:
		return
	map_id = id
	if not said:
		_feed.rpc("Map: %s" % MapBuilder.map_name(id))
	var i := 0
	for p in all_players():
		p.reset_to.rpc_id(p.peer_id, MapBuilder.lobby_spawn(map_id, i), 0.0)
		i += 1


## The dead come out at night: choosing the zombies makes it dark, and choosing something else gives the host their own
## setting back. (Whoever wants them by day can still switch the night off.)
func _night_for_mode() -> void:
	var want := night if _pending_night < 0 else _pending_night == 1
	if mode == PH.Mode.ZOMBIES and not want:
		_dark_mode = true
		want = true
	elif mode != PH.Mode.ZOMBIES and _dark_mode:
		_dark_mode = false
		want = Settings.host_night
	else:
		return
	if phase == PH.Phase.LOBBY:
		_pending_night = -1
		_change_night(want)
	else:
		_pending_night = 1 if want else 0


## Server, between two rounds while the sky changes by itself (1.32.0): night in about a third of the rounds and never twice
## in a row, rain or snow in about one round of five. A map change and a sky change are one build (both are set here, before it).
func _roll_sky() -> void:
	var dark := _night_rounds == 0 and randf() < PH.SKY_NIGHT_CHANCE
	_night_rounds = _night_rounds + 1 if dark else 0
	var wet := PH.WEATHER_OFF
	if randf() < PH.SKY_WEATHER_CHANCE:
		wet = PH.WEATHER_SNOW if randf() < 0.35 else PH.WEATHER_RAIN
	print("[PH] the sky changes by itself: %s, %s" % ["night" if dark else "day", PH.weather_name(wet)])
	if dark != night or wet != weather:
		_feed.rpc("Next round: %s%s" % ["night" if dark else "day", "" if wet == PH.WEATHER_OFF else ", " + PH.weather_name(wet)])
	weather = wet
	_change_night(dark)


## Every peer: the round's things in their places (ClutterShuffle; prop hunt only, the shooters keep the map as built).
func _shuffle_clutter() -> void:
	var moved := ClutterShuffle.apply(_map, clutter_seed if not gunning() else 0)
	if moved > 0:
		print("[PH] %s: %d things trade places this round (draw %d)" % [Net.local_name, moved, clutter_seed])


func _change_night(on: bool) -> void:
	if on == night:
		return
	night = on # the setter rebuilds the map on every peer
	print("[PH] night: %s" % ("on" if night else "off"))


## Tint the sky for the host's weather and rebuild this peer's rain/snow view. Safe mid-round:
## it only touches the environment and local particles, never the map geometry or decoys.
func _apply_weather() -> void:
	if _map:
		MapBuilder.apply_weather(_map, map_id, weather, night)
	var mirrors := get_node_or_null("Mirrors") as Mirrors
	if mirrors:
		mirrors.refresh()
	_refresh_weather_fx()
	if weather != PH.WEATHER_OFF:
		var view := ""
		if _weather_fx:
			view = ", %d particles%s" % [_weather_count,
				(", rain sound" if weather == PH.WEATHER_RAIN else ", snow sound") if _weather_audio else ""]
		print("[PH] %s: weather: %s%s" % [Net.local_name, PH.weather_name(weather), view])


## Local peers only (dedicated servers have no camera): build the rain or snow particle drum.
func _refresh_weather_fx() -> void:
	if _weather_fx:
		remove_child(_weather_fx)
		_weather_fx.queue_free()
		_weather_fx = null
	_weather_count = 0
	if _weather_audio:
		_weather_audio.stop()
	if hud == null or weather == PH.WEATHER_OFF:
		return
	_weather_fx = _make_weather_fx(weather)
	if _weather_fx == null:
		return
	add_child(_weather_fx)
	_weather_count = _weather_fx.amount
	_update_weather_fx()
	if _weather_audio: # rain hiss, or a cold wind for snow (it was silent before)
		_weather_audio.stream = Sfx.stream("rain_loop" if weather == PH.WEATHER_RAIN else "snow_loop")
		_weather_audio.play()


## Keep the weather volume around whatever camera this peer is looking through (debug cam too).
func _update_weather_fx() -> void:
	if _weather_fx == null or not _weather_fx.is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_weather_fx.visible = false
		return
	_weather_fx.visible = true
	if _weather_audio and _weather_audio.playing: # (1.32.0) under a roof the rain is a muffled drumming, outside it is all around
		var inside := NightRooms.indoors(map_id, cam.global_position)
		var want := PH.RAIN_VOLUME_DB - (PH.RAIN_INDOORS_DB if inside else 0.0)
		_weather_audio.volume_db = move_toward(_weather_audio.volume_db, want, get_process_delta_time() * 18.0)
	var height := PH.WEATHER_RAIN_HEIGHT if weather == PH.WEATHER_RAIN else PH.WEATHER_SNOW_HEIGHT
	_weather_fx.global_position = cam.global_position + Vector3(0, height, 0)
	# The roof map moves in 1 m steps (it re-renders only when it moves).
	var roof := _weather_fx.get_node_or_null("RoofMap") as Node3D
	if roof:
		var c := cam.global_position
		roof.global_position = Vector3(roundf(c.x), roundf(c.y) + 4.0, roundf(c.z))


## Room tone indoors, breeze and birds outdoors: a roof ray from the camera picks the mix.
func _update_ambience(delta: float) -> void:
	if _amb_in == null:
		return
	_amb_check -= delta
	if _amb_check <= 0.0:
		_amb_check = 0.25
		var cam := get_viewport().get_camera_3d()
		if cam:
			var at := cam.global_position
			var roof := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 12.0, PH.LAYER_WORLD))
			_amb_target = 0.0 if roof.is_empty() else 1.0
	_amb_mix = move_toward(_amb_mix, _amb_target, delta / 1.5)
	var outdoor_db := PH.AMBIENCE_DB - (6.0 if weather == PH.WEATHER_RAIN else 0.0) # rain covers the birds
	_amb_in.volume_db = PH.AMBIENCE_DB + linear_to_db(maxf(_amb_mix, 0.001))
	_amb_out.volume_db = outdoor_db + linear_to_db(maxf(1.0 - _amb_mix, 0.001))


## A GPUParticles3D drum of rain streaks or snowflakes that follows the local camera.
func _make_weather_fx(kind: int) -> GPUParticles3D:
	var rain := kind == PH.WEATHER_RAIN
	var fx := GPUParticles3D.new()
	fx.name = "Weather"
	fx.add_to_group("drifts")
	fx.local_coords = true # the whole drum follows the camera, so density stays the same on the move
	fx.lifetime = PH.RAIN_LIFETIME if rain else PH.SNOW_LIFETIME
	fx.preprocess = 1.0 if rain else 4.0 # start with the air already full
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach := PH.WEATHER_RADIUS * 2.0
	fx.visibility_aabb = AABB(Vector3(-reach, -30.0, -reach), Vector3(reach * 2.0, 45.0, reach * 2.0))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(PH.WEATHER_RADIUS, 2.0, PH.WEATHER_RADIUS)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 3.0 if rain else 35.0
	pm.initial_velocity_min = PH.RAIN_SPEED_MIN if rain else PH.SNOW_SPEED_MIN
	pm.initial_velocity_max = PH.RAIN_SPEED_MAX if rain else PH.SNOW_SPEED_MAX
	pm.gravity = Vector3.ZERO if rain else Vector3(0, -0.35, 0)
	pm.scale_min = 1.0
	pm.scale_max = 1.0
	pm.color = Color(1, 1, 1, 1)
	# Roofs, floors and furniture stop the drops: a height map of whatever is overhead, rendered from
	# above around the camera, hides each particle where it meets a surface (so no rain indoors).
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	fx.process_material = pm
	# Diameter: a rain streak hides once its lower end (half its length plus one frame of fall) reaches
	# a roof, so no streak pokes down through a ceiling; flakes are tiny and slow.
	fx.collision_base_size = (PH.RAIN_STREAK.y + PH.RAIN_SPEED_MAX / 30.0) if rain else PH.SNOW_FLAKE * 4.0
	var roof := GPUParticlesCollisionHeightField3D.new()
	roof.name = "RoofMap"
	roof.top_level = true # placed by _update_weather_fx in 1 m steps, not dragged along with the drum
	roof.size = Vector3(PH.WEATHER_RADIUS * 2.0 + 4.0, 40.0, PH.WEATHER_RADIUS * 2.0 + 4.0)
	roof.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	roof.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	fx.add_child(roof)
	print("[PH] %s: weather roof map on (drops stop at roofs)" % Net.local_name)

	MapWeather.particles(fx, pm, rain)
	return fx


# ---------------------------------------------------------------- rounds (server)

## Server: remember where a prop hid (found = where it died, survived = where the round ended).
func note_hide_spot(p: Node, survived: bool) -> void:
	if not multiplayer.is_server() or (phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING):
		return
	var what: String = "Last Stand" if p.armed else PropLibrary.prop_name(p.current_form())
	var form: int = -1 if p.armed else p.current_form()
	var secs := float(_round_survival.get(p.peer_id, 0.0))
	_round_spots.append([p.global_position, what, str(p.display_name), survived, form, p.model.rotation.y, secs,
		int(_round_hits.get(p.peer_id, 0)), float(_round_close.get(p.peer_id, 0.0)), p.peer_id])
	if p.prop_id >= 0 and secs >= float(_match_best.get(p.display_name, [0, -1.0])[1]):
		_match_best[p.display_name] = [p.prop_id, secs]


## Server, during the hunt: how long hunters stand right next to a hidden prop without finding it
## (only for the "best hiding place" at the round end - no points).
func _note_close_calls(delta: float) -> void:
	_close_t += delta
	if _close_t < 0.25:
		return
	for p in all_players():
		if p.team != PH.Team.PROP or not p.alive or p.armed or p.prop_id < 0:
			continue
		for h in all_players():
			if h.team == PH.Team.HUNTER and h.alive and h.global_position.distance_squared_to(p.global_position) < 9.0:
				_round_close[p.peer_id] = float(_round_close.get(p.peer_id, 0.0)) + _close_t
				play.note_near(p, h)
				break
	_close_t = 0.0


## Everyone: the round end is staged around where everyone was hiding (see round_moments.gd).
@rpc("authority", "call_local", "reliable")
func _reveal_spots(spots: Array) -> void:
	if moments:
		moments.begin(spots)
	print("[PH] %s: hiding spots revealed (%d)" % [Net.local_name, spots.size()])


## Server: how many of `n` players hunt.
func hunters_for(n: int) -> int:
	if n <= 1:
		return 0
	if infection: # it starts with one (two in a big game) and spreads
		return clampi(ceili(n / float(PH.INFECTION_PLAYERS)), 1, n - 1)
	return clampi(roundi(float(n) / players_per_hunter), 1, n - 1)


## Server: display name -> rounds played as hunter. Someone new starts level with the fewest turns among the players
## here, not at 0, so a late joiner is not made hunter round after round to "catch up".
func hunter_turns(players: Array) -> Dictionary:
	var least := -1
	for p in players:
		if _times_hunter.has(p.display_name):
			var t := int(_times_hunter[p.display_name])
			least = t if least < 0 else mini(least, t)
	var out := {}
	for p in players:
		out[p.display_name] = int(_times_hunter.get(p.display_name, maxi(least, 0)))
	return out


## Server: s from the end of a round (or match) that everybody gets to see even when all are ready for the next one.
func _seen_enough() -> float:
	if phase == PH.Phase.MATCH_OVER:
		return _over_film + RoundMoments.BEST_UNTIL + PH.MATCH_RESULTS_LEAST
	return _over_film + (maxf(RoundMoments.VOTE_AT, _head_time()) if _over_film <= 0.0 else _head_time()) + PH.ROUND_VOTE_LEAST


func start_round() -> void:
	if not multiplayer.is_server() or phase != PH.Phase.LOBBY:
		return
	var players := all_players().filter(rules.here)
	if players.is_empty():
		return
	if players.size() < least() and not _allow_solo:
		if not _solo_warned: # autostart retries every lobby tick; say it once per lobby
			_solo_warned = true
			print("[PH] a round needs at least %d players (%d here)" % [least(), players.size()])
			_feed.rpc("A round needs at least %d players - add practice bots (Esc > Match) or wait for friends." % least())
		return
	_solo_warned = false
	if mode != 0:
		_start_fight(players)
		return
	# Fair rotation: whoever has been hunter the fewest times goes first. The choice was made and shown in the lobby.
	var chosen: Array = lobby.pick(players)
	_times_hunter.merge(hunter_turns(players))
	players.shuffle()
	players = players.filter(func(p: Node) -> bool: return p.peer_id in chosen) \
		+ players.filter(func(p: Node) -> bool: return not p.peer_id in chosen)
	var n := players.size()
	var hunters := chosen.size()
	_infected_round = infection
	_take_rules(0)
	_settle_match_length(players, hunters)
	round_num += 1
	round_began_ms = Time.get_ticks_msec()
	lobby.close()
	_round_start_scores.clear()
	for p in all_players():
		_round_start_scores[p.display_name] = p.score
	_join_queue.clear()
	_turning.clear()
	_converted.clear()
	_lone_hunter = hunters == 1 and n > 1 and not _infected_round and not Net.args.has("no-second-life")
	_second_wind = 0
	_round_finds.clear()
	_round_hits.clear()
	_round_taunts.clear()
	_round_decoys.clear()
	_round_survival.clear()
	_round_close.clear()
	_round_clone_fooled.clear()
	mischief.reset()
	jobs.reset()
	play.reset()
	_last_boost_ms.clear()
	clock.reset()
	var now := Time.get_ticks_msec()
	var look_offset := randi() % PropLibrary.HUNTER_MODELS.size() # random, but two hunters never match
	# Spawns: one of the map's pairs (not the last round's), with free spots found around each centre.
	var pairs := MapBuilder.spawn_pairs(map_id)
	var pick := randi() % pairs.size()
	if pairs.size() > 1 and pick == _last_spawn_pair:
		pick = (pick + 1 + randi() % (pairs.size() - 1)) % pairs.size()
	if Net.args.has("spawn-pair"): # test hook
		pick = clampi(int(Net.args["spawn-pair"]), 0, pairs.size() - 1)
	_last_spawn_pair = pick
	lights_off = 0 # (1.32.0) a new round: every switch on again
	night_seed = (randi() % 0x3ffffff) * 16 + mini(pick, 15) # a fresh draw of the night's rooms, where they start is lit
	clutter_seed = 0 if Net.args.has("no-shuffle") else randi() % 0x7ffffffe + 1 # (smoke runs that need the same room every time)
	var props_n := n - hunters
	_round_hunt = PH.auto_hunt_time(MapBuilder.hunt_time(map_id), props_n) if hunt_auto else hunt_time
	print("[PH] hunt time: %d s (%s)" % [roundi(_round_hunt), ("%s %d s + %d s for %s" % [MapBuilder.map_name(map_id),
		roundi(MapBuilder.hunt_time(map_id)), roundi(_round_hunt - MapBuilder.hunt_time(map_id)), PH.plural(props_n, "prop")])
		if hunt_auto else "set by the host"])
	var space := get_world_3d().direct_space_state
	var prop_c: Vector3 = pairs[pick][0]
	var hunter_c: Vector3 = pairs[pick][1]
	var hunter_spots := MapBuilder.spawn_spots(space, hunter_c, maxi(hunters, 1), true)
	var prop_spots := MapBuilder.spawn_spots(space, prop_c, maxi(n - hunters, 1), false)
	print("[PH] round spawns: pair %d of %d - props in %s, hunters in %s, %.1f m apart" % [pick + 1, pairs.size(),
		MapBuilder.room_at(map_id, prop_c + Vector3.UP * 0.2), MapBuilder.room_at(map_id, hunter_c + Vector3.UP * 0.2),
		Vector2(prop_c.x - hunter_c.x, prop_c.z - hunter_c.z).length()])
	for i in n:
		var p: Node = players[i]
		var is_hunter := i < hunters
		p.prop_id = -1 # the owner resets too (reset_to); set here first so the new round starts clean
		if is_hunter:
			p.look = (i + look_offset) % PropLibrary.HUNTER_MODELS.size()
			print("[PH] hunter look: %s -> %s" % [p.display_name,
				PropLibrary.HUNTER_MODELS[p.look].get_file().get_basename()])
		p.team = PH.Team.HUNTER if is_hunter else PH.Team.PROP
		p.max_health = int(rule("hunter_health")) if is_hunter else prop_health(0)
		p.health = p.max_health
		p.alive = true
		p.armed = false
		p.ammo = 0
		p.ak_ammo = PH.AK_MAG if is_hunter else 0
		p.reloading = false
		p.scanner_uses = int(rule("scanner")) if is_hunter else 0
		p.grenades_left = int(rule("grenades")) if is_hunter else 0
		p.kit = HunterKit.NONE # the hunter's own pick comes in while the props hide
		p.kit_uses = 0
		p.clones_left = 0 if is_hunter else int(rule("decoys"))
		p.throws_left = 0 if is_hunter else int(rule("throws"))
		p.last_taunt_ms = now
		if is_hunter:
			_times_hunter[p.display_name] = int(_times_hunter.get(p.display_name, 0)) + 1
		var spot: Vector3 = hunter_spots[i] if is_hunter else prop_spots[i - hunters]
		p.reset_to.rpc_id(p.peer_id, spot, MapBuilder.open_yaw(space, spot, 0.0 if is_hunter else p.PROP_CAMERA_DISTANCE))
	for p in all_players():
		if p.away:
			sit_out(p, true)
	_round_had_hunters = hunters > 0
	_round_had_props = n - hunters > 0
	_round_props_start = n - hunters
	last_stand_id = 0
	duel.reset()
	_snipes = 0
	status_text = ""
	_set_phase(PH.Phase.HIDING, hide_time)
	_feed.rpc(("Round %d on %s: INFECTION! %s vs %s. Whoever is found hunts too." if _infected_round
		else "Round %d on %s: %s vs %s. Props, hide!") % [
		round_num, MapBuilder.map_name(map_id), PH.plural(hunters, "hunter"), PH.plural(n - hunters, "prop")])
	if _infected_round:
		print("[PH] infection round: %s to start with" % PH.plural(hunters, "hunter"))
	if night:
		_feed.rpc("Night round: hunters carry flashlights.")
		print("[PH] night round: hunters carry flashlights")


## Server: the next round is one of the shooter modes (Firefight does the rest).
func _start_fight(players: Array) -> void:
	lights_off = 0
	_match_done = false
	_saved_scores.clear()
	_reset_match_stats()
	round_num += 1
	match_len = round_num
	round_began_ms = Time.get_ticks_msec()
	lobby.close()
	mischief.reset()
	jobs.reset()
	play.reset()
	clock.reset()
	duel.reset()
	_join_queue.clear()
	_infected_round = false
	last_stand_id = 0
	status_text = ""
	for p in all_players():
		if not p in players:
			sit_out(p, true)
	_take_rules(mode)
	fight.begin(players, mode)
	_feed.rpc("%s on %s. %s" % [PH.MODE_NAMES[mode], MapBuilder.map_name(map_id), PH.MODE_LINES[mode]])


## Server: the fight has been decided (Firefight.finish): the results, then the lobby.
func fight_over(text: String) -> void:
	if Net.args.has("quit-after-rounds") and round_num >= int(Net.args["quit-after-rounds"]): # test hook
		get_tree().create_timer(3.0).timeout.connect(_quit_after_rounds)
	status_text = text
	_match_done = true
	_votes.clear()
	vote_counts = {}
	_party_score()
	vote_options = _next_games() if party < 0 else []
	_over_t = 0.0
	_over_film = play.choose(0.0) if fight.mode != PH.Mode.ZOMBIES else 0.0 # (1.32.0) the play of the match
	if _over_film > 0.0 or (fight.mode == PH.Mode.ZOMBIES and not HordePlan.kit(map_id).get("fly", []).is_empty()): # (1.33.0: or the fly-over)
		_film_only.rpc()
	_set_phase(PH.Phase.MATCH_OVER, float(Net.args.get("over-time", PH.FIGHT_OVER_TIME)) + _over_film)


## Everyone (1.32.0): the end of a shooter game shows the play of the match first, no tour of hiding places.
@rpc("authority", "call_local", "reliable")
func _film_only() -> void:
	if moments:
		moments.begin([], true)


func _set_phase(p: int, duration: float) -> void:
	phase = p
	time_left = duration
	_over_len = duration
	_over_early = false


func _quit_after_rounds() -> void:
	print("[PH] quitting after %d round(s)" % round_num)
	Sfx.quit_clean(get_tree())


## Server: how long the headline of this round's end stands (longer after a duel).
func _head_time() -> float:
	return RoundMoments.HEADLINE if duel.result.is_empty() else RoundMoments.DUEL_HEADLINE


func _end_round(winner: int, text: String) -> void:
	if phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING:
		return
	if Net.args.has("quit-after-rounds") and round_num >= int(Net.args["quit-after-rounds"]): # test hook
		get_tree().create_timer(3.0).timeout.connect(_quit_after_rounds) # a method: dropped if Game is freed
	duel.over(winner, text)
	var survivors := PackedStringArray()
	for p in all_players():
		if winner != PH.Team.NONE: # (a void round is worth nothing)
			jobs.pay(p)
		if p.team == PH.Team.PROP and p.alive:
			note_hide_spot(p, true)
	var film := play.choose(time_left) if winner != PH.Team.NONE else 0.0
	if not _round_spots.is_empty():
		print("[PH] reveal: %d hiding spot(s)" % _round_spots.size())
		_reveal_spots.rpc(_round_spots)
	_round_spots = []
	var void_round := winner == PH.Team.NONE
	if void_round:
		print("[PH] round %d void: %s" % [round_num, text])
	for p in all_players():
		if void_round:
			if p.team == PH.Team.PROP and p.alive:
				survivors.append("%s (%s)" % [p.display_name, p.form_name()])
		elif winner == PH.Team.HUNTER and p.team == PH.Team.HUNTER and not _converted.has(p.peer_id):
			p.score += PH.SCORE_HUNTERS_WIN
		elif p.team == PH.Team.PROP and p.alive:
			p.score += PH.SCORE_SURVIVE
			survivors.append("%s (%s)" % [p.display_name, p.form_name()])
	if not void_round:
		for p in all_players(): # experience for the locker: everyone who was in it
			if p.team != PH.Team.NONE:
				var won: bool = p.team == winner and not (winner == PH.Team.HUNTER and _converted.has(p.peer_id))
				_earned.rpc_id(p.peer_id, Progress.XP_PLAYED + Progress.XP_POINT * maxi(round_points(p), 0) + (Progress.XP_WON if won else 0))
				_record.rpc_id(p.peer_id, {"won": won, "finds": int(_round_finds.get(p.peer_id, 0)),
					"snipe": duel.longest() if p.peer_id == last_stand_id else 0})
	# Recap lines under the headline.
	var lines := PackedStringArray([text])
	if _round_had_props:
		lines.append("Survivors: " + (", ".join(survivors) if not survivors.is_empty() else "none"))
	var best_id := 0
	var best_finds := 0
	for id in _round_finds:
		if int(_round_finds[id]) > best_finds:
			best_finds = int(_round_finds[id])
			best_id = int(id)
	if best_finds > 0 and get_player(best_id):
		lines.append("Best hunter: %s (%d found)" % [get_player(best_id).display_name, best_finds])
	if last_stand_id != 0: # always recap the Last Stand, even with 0 kills
		var sniper := get_player(last_stand_id)
		var sniper_name := "the last prop"
		if sniper:
			sniper_name = str(sniper.display_name)
		var line := "Last Stand: %s sniped %s" % [sniper_name, PH.plural(_snipes, "hunter")]
		if _snipes == 0 and duel.lasted > 0:
			line = "Last Stand: %s held out for %s" % [sniper_name, PH.plural(duel.lasted, "second")]
		lines.append(line)
		print("[PH] %s" % line)
	# Round MVP: the most points scored this round (not the match total, or the match leader would
	# win it every round).
	var leader: Node = null
	var lead_pts := 0
	for p in all_players():
		var pts := round_points(p)
		if pts > lead_pts:
			leader = p
			lead_pts = pts
	var badges := PackedStringArray()
	if leader:
		badges.append("Round MVP: %s with %s this round" % [leader.display_name, PH.plural(lead_pts, "point")])
	for p in all_players(): # a surviving prop that was never hit this round
		if p.team == PH.Team.PROP and p.alive and int(_round_hits.get(p.peer_id, 0)) == 0:
			badges.append("Ghost: %s (never hit)" % p.display_name)
			break
	var taunt_id := 0
	var taunt_n := 0
	for id in _round_taunts:
		if int(_round_taunts[id]) > taunt_n:
			taunt_n = int(_round_taunts[id])
			taunt_id = int(id)
	var taunter: Node = get_player(taunt_id)
	if taunt_n > 0 and taunter:
		badges.append("Taunt master: %s (%s)" % [taunter.display_name, PH.plural(taunt_n, "taunt")])
	var fake_name := ""
	var fake_n := 0
	for n in _round_decoys:
		if int(_round_decoys[n]) > fake_n:
			fake_n = int(_round_decoys[n])
			fake_name = str(n)
	if fake_n > 0:
		badges.append("Decoy magnet: %s (%s)" % [fake_name, PH.plural(fake_n, "fake")])
	for b in badges:
		lines.append(b)
		print("[PH] badge: %s" % b)
	# End-of-round award cards (the server decides; the HUD shows them during ROUND_OVER).
	var awards := _round_award_list()
	_round_awards.rpc(awards)
	if round_num >= match_len: # final round: show the match summary instead
		var summary := _match_summary_lines(text)
		status_text = "\n".join(summary)
		_match_results.rpc(_match_results_data(text)) # the HUD's results screen (status_text stays for logs/tests)
		_match_done = true
		_votes.clear()
		vote_counts = {}
		_party_score()
		vote_options = _next_games() if party < 0 else []
		_over_t = 0.0
		_over_film = film
		_set_phase(PH.Phase.MATCH_OVER, PH.MATCH_SUMMARY_TIME + film + _head_time() - RoundMoments.HEADLINE)
		for line in summary:
			print("[PH] %s" % line)
		_feed.rpc("Match over! %s" % (summary[1] if summary.size() > 1 else ""))
		_round_jingle.rpc(winner)
		print("[PH] round %d over (match complete), winner: %s" % [round_num, PH.team_name(winner)])
		return
	status_text = "\n".join(lines)
	_votes.clear()
	vote_counts = {}
	_over_t = 0.0
	_over_film = film
	_set_phase(PH.Phase.ROUND_OVER, film + _head_time() - RoundMoments.HEADLINE + (PH.ROUND_OVER_TIME if film <= 0.0 else PH.ROUND_OVER_AFTER_FILM))
	_feed.rpc(text)
	_round_jingle.rpc(winner)
	print("[PH] round %d over, winner: %s" % [round_num, PH.team_name(winner)])
	var scores := PackedStringArray()
	for p in all_players():
		scores.append("%s=%d" % [p.display_name, p.score])
	print("[PH] scores: " + ", ".join(scores))


## Server: this round's award cards. Only categories with a qualifying player are included.
func _round_award_list() -> Array:
	var awards: Array = []
	var hider: Node = null
	var hider_t := 0.0
	for id in _round_survival:
		var p: Node = get_player(int(id))
		if p == null or (p.team != PH.Team.PROP and not _converted.has(p.peer_id)):
			continue
		var t := float(_round_survival[id])
		if t > hider_t or (t == hider_t and hider != null and randf() < 0.5): # (ties: not always whoever came first, 1.32.0)
			hider_t = t
			hider = p
	if hider and hider_t >= 0.5:
		awards.append({"award": "best_hider", "title": "Best hider", "name": hider.display_name,
			"detail": "alive for %d s" % roundi(hider_t)})
	var shooter: Node = null
	var most_finds := 0
	for id in _round_finds:
		var p: Node = get_player(int(id))
		if p == null:
			continue
		var n := int(_round_finds[id])
		if n > most_finds or (n == most_finds and shooter != null and randf() < 0.5):
			most_finds = n
			shooter = p
	if shooter and most_finds > 0:
		awards.append({"award": "sharpshooter", "title": "Sharpshooter", "name": shooter.display_name,
			"detail": "%d prop%s found" % [most_finds, "" if most_finds == 1 else "s"]})
	var loud: Node = null
	var most_taunts := 0
	for id in _round_taunts:
		var p: Node = get_player(int(id))
		if p == null:
			continue
		var n := int(_round_taunts[id])
		if n > most_taunts or (n == most_taunts and loud != null and randf() < 0.5):
			most_taunts = n
			loud = p
	if loud and most_taunts > 0:
		awards.append({"award": "loudmouth", "title": "Loudmouth", "name": loud.display_name,
			"detail": "%d taunt%s" % [most_taunts, "" if most_taunts == 1 else "s"]})
	var decoy: Node = null
	var most_fooled := 0
	for id in _round_clone_fooled:
		var p: Node = get_player(int(id))
		if p == null:
			continue
		var n := int(_round_clone_fooled[id])
		if n > most_fooled or (n == most_fooled and decoy != null and randf() < 0.5):
			most_fooled = n
			decoy = p
	if decoy and most_fooled > 0:
		awards.append({"award": "decoy_master", "title": "Decoy master", "name": decoy.display_name,
			"detail": "fooled a hunter with a fake" if most_fooled == 1 else "fooled hunters %d times" % most_fooled})
	# (1.32.0) a prop that lived through a hunter standing right next to it, and the Last Stand's longest shot
	var close: Node = null
	var close_t := PH.CLOSE_CALL_LEAST
	for id in _round_close:
		var p: Node = get_player(int(id))
		var t := float(_round_close[id])
		if p != null and p.alive and p.team == PH.Team.PROP and (t > close_t or (is_equal_approx(t, close_t) and close != null and randf() < 0.5)):
			close_t = t
			close = p
	if close:
		awards.append({"award": "close_call", "title": "Closest call", "name": close.display_name,
			"detail": "a hunter right there for %d s" % roundi(close_t)})
	var sniper := duel.sniper()
	if sniper != null and duel.longest() >= PH.LONG_SNIPE_LEAST:
		awards.append({"award": "long_snipe", "title": "Longest snipe", "name": sniper.display_name,
			"detail": "%d m" % duel.longest()})
	return awards


func _match_summary_lines(text: String) -> PackedStringArray:
	var out := PackedStringArray([text])
	var mvp: Node = null
	for p in all_players():
		if mvp == null or p.score > mvp.score:
			mvp = p
	if mvp:
		out.append("MATCH MVP: %s with %d points" % [mvp.display_name, mvp.score])
	out.append("Most taunts: " + _top_stat(_match_taunts, "taunt"))
	out.append("Most finds: " + _top_stat(_match_finds, "find"))
	out.append("Longest survivor: " + _top_survival())
	out.append("Most fake props shot: " + _top_stat(_match_decoys, "fake"))
	out.append("")
	out.append("Final scores:")
	var players := all_players()
	players.sort_custom(func(a: Node, b: Node) -> bool: return a.score > b.score)
	# Everyone is listed (MAX_PLAYERS is 16): two to a line past 8 players, so it stays short.
	var per_line := 1 if players.size() <= 8 else 2
	for i in range(0, players.size(), per_line):
		var parts := PackedStringArray()
		for p in players.slice(i, i + per_line):
			parts.append("%s: %d" % [p.display_name, p.score])
		out.append("  " + "     ".join(parts))
	return out


## The results screen's data (the HUD lays it out): MVP card, best-of rows, final scores.
func _match_results_data(text: String) -> Dictionary:
	var players := all_players()
	players.sort_custom(func(a: Node, b: Node) -> bool: return a.score > b.score)
	var d := {"result": text, "mvp": {}, "stats": [], "scores": []}
	if not players.is_empty():
		var m: Node = players[0]
		d["mvp"] = {"name": m.display_name, "score": m.score, "finds": m.finds, "taunts": m.taunts,
			"survived": m.survived, "id": m.peer_id, "form": int(_match_best.get(m.display_name, [-1])[0])}
	var stats: Array = []
	for row in [["Most finds", _match_finds, "find", "finds"], ["Most taunts", _match_taunts, "taunt", "taunts"],
			["Most fakes shot", _match_decoys, "fake", "fakes"]]:
		var best := _top_pair(row[1])
		var n := int(best[1])
		stats.append([row[0], best[0], ("%d %s" % [n, row[2] if n == 1 else row[3]]) if n > 0 else "-"])
	var surv := _top_pair(_match_survival)
	var t := int(surv[1])
	stats.insert(1, ["Longest hidden", surv[0], ("%d:%02d" % [t / 60, t % 60]) if t > 0 else "-"])
	d["stats"] = stats
	var scores: Array = []
	for p in players: # all of them (up to MAX_PLAYERS); the HUD uses two columns past 8
		scores.append([p.display_name, p.score, p.peer_id])
	d["scores"] = scores
	return d


## [name, value] of the biggest value in a name -> number dictionary (["", 0] when empty).
func _top_pair(d: Dictionary) -> Array:
	var best := ["", 0.0]
	for k in d:
		if float(d[k]) > float(best[1]):
			best = [str(k), float(d[k])]
	return best


func _top_stat(d: Dictionary, unit: String) -> String:
	var best_name := ""
	var best_n := 0
	for k in d:
		var n := int(d[k])
		if n > best_n:
			best_n = n
			best_name = str(k)
	if best_n <= 0:
		return "nobody yet"
	return "%s (%s)" % [best_name, PH.plural(best_n, unit)]


func _top_survival() -> String:
	var best_name := ""
	var best_t := 0.0
	for k in _match_survival:
		var t := float(_match_survival[k])
		if t > best_t:
			best_t = t
			best_name = str(k)
	if best_t <= 0.0:
		return "nobody yet"
	return "%s (%.0f s)" % [best_name, best_t]


func _reset_match_stats() -> void:
	_match_taunts.clear()
	_match_finds.clear()
	_match_best.clear()
	_match_survival.clear()
	_match_decoys.clear()


func _return_to_lobby() -> void:
	var was_done := _match_done # (1.32.0: the Party Mix goes on after a whole game)
	if gunning():
		fight.stop()
	now_rules = {}
	if _match_done:
		for p in all_players():
			p.score = 0
			p.finds = 0
			p.taunts = 0
			p.deaths = 0
			p.survived = 0.0
		_saved_scores.clear()
		_reset_match_stats()
		_times_hunter.clear() # a new match starts the hunter rotation afresh
		round_num = 0
		match_len = 0
		_match_done = false
		print("[PH] match over: scores reset, hunter turns reset")
	var partying := party >= 0 and was_done
	if partying: # (1.32.0) the Party Mix goes on by itself
		party += 1
		if party >= PH.PARTY.size():
			_party_done()
		else:
			_party_game()
	elif _pending_map >= 0: # host force beats the vote
		var forced := _pending_map
		_pending_map = -1
		_change_map(forced)
	elif not vote_options.is_empty() and not _votes.is_empty(): # (1.32.0) the end of a match: the next game and its map
		var won := _pick_vote_winner()
		var pick: Array = vote_options[clampi(won, 0, vote_options.size() - 1)]
		_feed.rpc("Vote: %s on %s wins!" % [PH.MODE_NAMES[int(pick[0])], MapBuilder.map_name(int(pick[1]))])
		print("[PH] the vote picked %s on %s" % [PH.MODE_NAMES[int(pick[0])], MapBuilder.map_name(int(pick[1]))])
		if int(pick[0]) != mode: # (not saved as the host's own choice: that stays theirs)
			mode = int(pick[0])
			_feed.rpc("Next game: %s" % PH.MODE_NAMES[mode])
			_night_for_mode()
		if int(pick[1]) != map_id:
			_change_map(int(pick[1]), true)
	elif not _votes.is_empty():
		var winner := _pick_vote_winner()
		if winner >= 0:
			winner = vote_map(winner)
			_feed.rpc("Map vote: %s wins!" % MapBuilder.map_name(winner))
			if winner != map_id:
				_change_map(winner, true)
	elif MapBuilder.maps_for_mode(mode).size() > 1: # nobody voted: rotate to a different random map (of this game's)
		var maps := MapBuilder.maps_for_mode(mode)
		maps.erase(map_id)
		var next: int = maps[randi() % maps.size()]
		_feed.rpc("No map votes - next map: %s" % MapBuilder.map_name(next))
		_change_map(next, true)
	vote_options = []
	if sky_auto and mode != PH.Mode.ZOMBIES and _pending_night < 0:
		_roll_sky()
	if _pending_night >= 0: # night was toggled mid-round; rebuild now that the round is over
		var want_night := _pending_night == 1
		_pending_night = -1
		_change_night(want_night)
	_votes.clear()
	vote_counts = {}
	var i := 0
	for p in all_players():
		p.team = PH.Team.NONE
		p.armed = false
		p.ammo = 0
		p.ak_ammo = 0
		p.reloading = false
		p.scanner_uses = 0
		p.grenades_left = 0
		p.kit = HunterKit.NONE
		p.kit_uses = 0
		p.clones_left = 0
		p.throws_left = 0
		p.max_health = PH.PLAYER_HEALTH
		p.health = PH.PLAYER_HEALTH
		p.alive = true
		p.reset_to.rpc_id(p.peer_id, MapBuilder.lobby_spawn(map_id, i), 0.0)
		i += 1
	status_text = ""
	last_stand_id = 0
	duel.reset()
	_last_boost_ms.clear()
	_set_phase(PH.Phase.LOBBY, 0.0)
	lobby.open()
	lobby.tick(0.0) # (who hunts next is known before the map is built: the loading card can say so)


## Server: this player is not there. In a round they become a spectator, like somebody who joined late.
func sit_out(p: Node, starting := false) -> void:
	if not starting and (phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING or p.team == PH.Team.NONE):
		return
	if not starting and not gunning():
		jobs.pay(p)
	p.side = 0
	p.alive = false
	p.armed = false
	p.reloading = false
	p.kit = HunterKit.NONE
	p.kit_uses = 0
	p.team = PH.Team.NONE
	if not starting:
		_check_win.call_deferred()


## Server: most votes wins; ties are broken randomly.
func _pick_vote_winner() -> int:
	var counts := {}
	for id in _votes.values():
		counts[id] = int(counts.get(id, 0)) + 1
	var best := 0
	var tied: Array = []
	for id in counts:
		var n := int(counts[id])
		if n > best:
			best = n
			tied = [int(id)]
		elif n == best:
			tied.append(int(id))
	if tied.is_empty():
		return -1
	return int(tied.pick_random())


## Clients vote with 1/2/3 during ROUND_OVER; the server keeps one vote per player.
@rpc("any_peer", "call_local", "reliable")
func _vote_request(id: int) -> void:
	if not multiplayer.is_server() or not voting():
		return
	var sender := multiplayer.get_remote_sender_id()
	if not Net.players.has(sender):
		return
	if id < 0 or id >= vote_choices(): # keys 1-6
		return
	_votes[sender] = id
	_publish_votes()
	print("[PH] %s voted for %s" % [Net.player_name(sender), MapBuilder.map_name(id) if vote_options.is_empty()
		else "%s on %s" % [PH.MODE_NAMES[int(vote_options[id][0])], MapBuilder.map_name(int(vote_options[id][1]))]])


func _publish_votes() -> void:
	var counts := {}
	for id in _votes.values():
		counts[id] = int(counts.get(id, 0)) + 1
	vote_counts = counts # new dictionary so ON_CHANGE replication fires


## Server: points a player scored since this round started.
## Server -> one player: the round is over, this is what it was worth.
@rpc("authority", "call_local", "reliable")
func _earned(amount: int) -> void:
	if not Progress.active():
		return
	var from := Progress.xp
	Progress.xp += clampi(amount, 0, 1000)
	Progress.save()
	print("[PH] %s: +%d experience (level %d)" % [Net.local_name, amount, Progress.level()])
	if hud:
		hud.earned(from, Progress.xp)


## Everyone, for their own career (1.32.0): what this round or match adds to the records in the Locker.
@rpc("authority", "call_local", "reliable")
func _record(rec: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1 or not Progress.active():
		return
	Progress.note(rec)
	Progress.save()


func round_points(p: Node) -> int:
	return int(p.score) - int(_round_start_scores.get(p.display_name, p.score))


func _check_win() -> void:
	# a player can leave while the game is already being torn down (back to menu / quit)
	if not is_inside_tree() or not multiplayer.is_server():
		return
	if phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING:
		return
	if gunning():
		fight.check()
		return
	var hunters_alive := 0
	var props_alive := 0
	for p in all_players():
		if not p.alive:
			continue
		if p.team == PH.Team.HUNTER:
			hunters_alive += 1
		elif p.team == PH.Team.PROP:
			props_alive += 1
	var hunters_here := 0 # alive or not: a team that has left entirely voids the round
	var props_here := 0
	for p in all_players():
		if p.team == PH.Team.HUNTER:
			hunters_here += 1
		elif p.team == PH.Team.PROP:
			props_here += 1
	if _round_had_hunters and hunters_here == 0:
		_end_round(PH.Team.NONE, "Round void - every hunter left or is away. No survival points this round.")
	elif _round_had_props and props_here == 0 and _converted.is_empty(): # (turned into hunters is not "left")
		_end_round(PH.Team.NONE, "Round void - every prop left or is away. No win points this round.")
	elif _round_had_props and props_alive == 0:
		_end_round(PH.Team.HUNTER, "Everyone is infected - hunters win!" if _infected_round else "Every prop was found - hunters win!")
	elif _round_had_hunters and hunters_alive == 0 and _infected_round \
			and _turning.keys().any(func(id: int) -> bool: return get_player(id) != null):
		print("[PH] infection: no hunter standing, but a found prop is about to turn")
	elif _round_had_hunters and hunters_alive == 0 and _second_life():
		pass
	elif _round_had_hunters and hunters_alive == 0:
		_end_round(PH.Team.PROP, "The last survivor took them all out - the infection is over!" if _infected_round and last_stand_id != 0
				else "The sniper took them all out - props win!" if last_stand_id != 0
				else "The hunters are down - props win!")
	elif phase == PH.Phase.HUNTING and props_alive == 1 and _round_props_start >= 2 and last_stand_id == 0:
		_start_last_stand()
	if (found_join or _infected_round) and phase == PH.Phase.HUNTING: # found props come back as hunters
		for p in all_players():
			if p.team == PH.Team.PROP and not p.alive and not _join_queue.has(p.peer_id):
				_join_queue[p.peer_id] = true
				_notify.rpc_id(p.peer_id, "found_join")
				_turning[p.peer_id] = true
				get_tree().create_timer(PH.FOUND_JOIN_DELAY).timeout.connect(_join_hunters.bind(p.peer_id, round_num))


## Server: every hunter is down. In a round that started with one hunter, that hunter comes back once (1.27.0), far
## from the prop that is left. True = wait, the round goes on.
func _second_life() -> bool:
	if phase != PH.Phase.HUNTING:
		return false
	if _second_wind != 0: # on the way already
		return get_player(_second_wind) != null
	if not _lone_hunter:
		return false
	for p in all_players():
		if p.team == PH.Team.HUNTER and not _converted.has(p.peer_id):
			_lone_hunter = false
			_second_wind = p.peer_id
			time_left = maxf(time_left, PH.SECOND_LIFE_TIME + PH.SECOND_LIFE_DELAY)
			_notify.rpc_id(p.peer_id, "second_wait")
			_feed.rpc("%s is down, but a lone hunter comes back once!" % p.display_name)
			print("[PH] second life: %s is back in %.0f s" % [p.display_name, PH.SECOND_LIFE_DELAY])
			get_tree().create_timer(PH.SECOND_LIFE_DELAY).timeout.connect(_rise_again.bind(p.peer_id, round_num, last_stand_id != 0))
			return true
	return false


func _rise_again(peer_id: int, for_round: int, sniped: bool) -> void:
	if round_num != for_round or phase != PH.Phase.HUNTING or _second_wind != peer_id:
		return
	_second_wind = 0
	var p: Node = get_player(peer_id)
	if p == null or p.alive or p.team != PH.Team.HUNTER:
		_check_win()
		return
	var foe := Vector3.ZERO
	for q in all_players():
		if q.alive and q.team == PH.Team.PROP:
			foe = q.global_position
	p.health = p.max_health if sniped else PH.SECOND_LIFE_TIRED
	p.ak_ammo = PH.AK_MAG
	p.reloading = false
	p.alive = true
	var space := get_world_3d().direct_space_state
	var at := _far_from(space, foe)
	p.reset_to.rpc_id(peer_id, at, MapBuilder.open_yaw(space, at))
	if Net.args.has("kill-twice"): # test hook (smoke RU): and down it goes again
		_kill_done = false
		_kill_timer = 4.0
	print("[PH] second life: %s is back, %d hp, %.0f m from the last prop" % [p.display_name, p.health, at.distance_to(foe)])
	_notify.rpc_id(peer_id, "second_life")
	for q in all_players():
		if q.team == PH.Team.PROP:
			_notify.rpc_id(q.peer_id, "second_foe")


## Where a lone hunter comes back: as far from the last prop as it goes, but not where the rifle looks already.
func _far_from(space: PhysicsDirectSpaceState3D, foe: Vector3) -> Vector3:
	var out := Vector3.INF
	for c: Vector3 in RoundRules.far_spawns(MapBuilder.spawn_pairs(map_id), foe):
		var at: Vector3 = MapBuilder.spawn_spots(space, c, 1, true)[0]
		if out == Vector3.INF:
			out = at
		var seen := PhysicsRayQueryParameters3D.create(foe + Vector3.UP * 1.5, at + Vector3.UP * 1.3, PH.LAYER_WORLD)
		if at.distance_to(foe) > 12.0 and not space.intersect_ray(seen).is_empty():
			return at
	return out


## Server, before a round: how long this match is, so that everyone gets the same number of hunter turns
## (1.27.0). A number given on the command line (--rounds) is kept as it is.
func _settle_match_length(players: Array, hunters: int) -> void:
	var len_now := match_rounds if party < 0 else PH.PARTY_ROUNDS
	if party < 0 and not Net.args.has("rounds") and not _infected_round:
		var turns: Array = []
		for p in players:
			turns.append(int(_times_hunter.get(p.display_name, 0)))
		len_now = RoundRules.even_rounds(turns, hunters, round_num, match_rounds)
	if len_now != match_len:
		if len_now != match_rounds and (match_len == 0 or round_num > 0):
			_feed.rpc("This match has %s, so everyone hunts equally often." % PH.plural(len_now, "round"))
		print("[PH] match length: %s (set to %d, %d players, %d a round)" % [PH.plural(len_now, "round"), match_rounds, players.size(), hunters])
		match_len = len_now


## Server (found_join): a found prop respawns as a hunter at the hunters' spawn - AK only (no scanner
## or grenade), no hunter turn counted, and no hunters-win bonus at the end of the round.
func _join_hunters(peer_id: int, for_round: int) -> void:
	if round_num == for_round:
		_turning.erase(peer_id)
	var p: Node = get_player(peer_id)
	if p == null or round_num != for_round or phase != PH.Phase.HUNTING or p.alive or p.team != PH.Team.PROP:
		return
	_converted[peer_id] = true
	p.team = PH.Team.HUNTER
	p.look = randi() % PropLibrary.HUNTER_MODELS.size() + (PropLibrary.INFECTED_LOOK if _infected_round else 0)
	p.max_health = int(rule("hunter_health"))
	p.health = p.max_health
	p.armed = false
	p.ammo = 0
	p.ak_ammo = PH.AK_MAG
	p.reloading = false
	p.scanner_uses = 0
	p.grenades_left = 0
	p.kit = HunterKit.NONE
	p.kit_uses = 0
	p.clones_left = 0
	p.throws_left = 0
	p.alive = true
	var spots := MapBuilder.spawn_spots(get_world_3d().direct_space_state,
		MapBuilder.spawn_pairs(map_id)[maxi(_last_spawn_pair, 0)][1], 1, true)
	p.reset_to.rpc_id(p.peer_id, spots[0], MapBuilder.open_yaw(get_world_3d().direct_space_state, spots[0]))
	print("[PH] %s was found and joins the hunters" % p.display_name)
	_notify.rpc_id(p.peer_id, "infected" if _infected_round else "joined_hunters")
	_feed.rpc("%s is infected and hunts now!" % p.display_name if _infected_round
		else "%s was found and joins the hunters" % p.display_name)


## Server: the last prop standing gets a sniper rifle and full health.
## `solo` = the round started with only one prop (2-3 players); used for the log/smoke test.
func _start_last_stand(solo := false) -> void:
	if not last_stand_on and not _infected_round: # (the last survivor of an infection always gets it)
		return
	for p in all_players():
		if p.alive and p.team == PH.Team.PROP:
			last_stand_id = p.peer_id
			p.armed = true
			var up := all_players().filter(func(q: Node) -> bool: return q.alive and q.team == PH.Team.HUNTER)
			duel.rounds = LastStand.rifle_rounds(up, duel.spare)
			p.ammo = duel.rounds
			p.server_set_max_health(PH.PLAYER_HEALTH, true) # a full-size fighter, whatever it was hiding as
			time_left = LastStand.clock(time_left, solo)
			var tag := "SOLO LAST STAND" if solo else "LAST STAND"
			print("[PH] %s: %s is armed (rifle %d/%d), %d/%d hp" % [tag, p.display_name, duel.rounds,
				duel.rounds, p.health, p.max_health])
			duel.begin(p, all_players().filter(func(q: Node) -> bool: return q.alive and q.team == PH.Team.HUNTER).size())
			_feed.rpc("LAST STAND! %s is the last %s and got a sniper rifle!" % [p.display_name,
				"survivor" if _infected_round else "prop"])
			for q in all_players(): # own message per player (the armed flag may not have synced yet)
				_notify.rpc_id(q.peer_id, "laststand_you" if q == p else "laststand")
			return


## Server: the Last Stand sniper fired its last round. It drops the rifle and is a prop again (same
## disguise as before it was armed), its health scaled back from 100 to that prop's size.
## last_stand_id stays set: the Last Stand happened (recap, music) and does not re-arm.
func _disarm_empty_sniper(peer_id: int) -> void:
	var p := get_player(peer_id)
	if p == null or not p.alive or not p.armed or p.ammo > 0 or phase != PH.Phase.HUNTING:
		return
	p.armed = false
	duel.dry = true
	p.last_taunt_ms = Time.get_ticks_msec() # hiding again: the quiet clock starts now, not from before the rifle
	p.server_set_max_health(prop_health(p.current_form()))
	print("[PH] %s is out of rifle rounds - a prop again as a %s (%d/%d hp), and runs" % [p.display_name,
		PropLibrary.prop_name(p.current_form()), p.health, p.max_health])
	_notify.rpc_id(p.peer_id, "sniper_empty")
	_feed.rpc("[sniper] %s is out of rounds and went back into hiding!" % p.display_name)


## Server: record where every living player is, each physics tick (lag compensation).
func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or not Net.is_online() or not _lag_comp:
		return
	if phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING:
		if not _pos_history.is_empty():
			_pos_history.clear() # a new round starts clean (spawns and respawns are teleports)
		return
	var now := Time.get_ticks_msec()
	for p in all_players():
		if not p.alive:
			_pos_history.erase(p.peer_id)
			continue
		var h: Array = _pos_history.get(p.peer_id, [])
		h.append([now, p.global_position, p.collision.rotation.y])
		while h.size() > 2 and now - int(h[0][0]) > PH.LAG_COMP_HISTORY_MS:
			h.pop_front()
		_pos_history[p.peer_id] = h


## Server: where player `id` was at time `t` (ms), interpolated; [] if unknown.
func _history_at(id: int, t: int) -> Array:
	var h: Array = _pos_history.get(id, [])
	if h.is_empty() or t >= int(h[-1][0]):
		return []
	for i in range(h.size() - 1, 0, -1):
		var a: Array = h[i - 1]
		if int(a[0]) <= t:
			var b: Array = h[i]
			if (a[1] as Vector3).distance_to(b[1]) > PH.REMOTE_SNAP_DISTANCE: # a teleport between samples
				return b if int(b[0]) - t < t - int(a[0]) else a
			var f := clampf(float(t - int(a[0])) / maxf(float(int(b[0]) - int(a[0])), 1.0), 0.0, 1.0)
			return [t, (a[1] as Vector3).lerp(b[1], f), lerp_angle(float(a[2]), float(b[2]), f)]
	return h[0] # older than the history: the oldest sample (the cap keeps this rare)


## Server: where every other living player was when the shooter saw them (the shooter's
## server-measured round trip ago, capped at PH.LAG_COMP_MAX_MS): [[player, shape transform, shape, feet]].
## Nothing is moved: physics bodies only take a new position at the next physics step, so the shot
## is tested against these shapes directly (_cast_shot).
func _rewind_for(shooter: Node) -> Array:
	if not _lag_comp or shooter.peer_id == multiplayer.get_unique_id():
		return [] # the host's own player sees the server's world as it is
	var rtt := Net.peer_rtt_ms(shooter.peer_id) + int(Net.args.get("lag-comp-assume", 0))
	var ms := PH.lag_rewind_ms(rtt)
	var t := Time.get_ticks_msec() - ms
	var out: Array = []
	for p in all_players():
		if p == shooter or not p.alive or p.collision == null or p.collision.shape == null:
			continue
		var s := _history_at(p.peer_id, t)
		if s.is_empty():
			continue
		var feet := Transform3D(Basis(Vector3.UP, float(s[2])), s[1] as Vector3)
		out.append([p, feet * Transform3D(Basis.IDENTITY, p.collision.position), p.collision.shape, feet])
	if not _lag_comp_logged.has(shooter.peer_id) and not out.is_empty():
		_lag_comp_logged[shooter.peer_id] = true
		print("[PH] lag comp: %s's shots rewound %d ms (ping %d ms%s)" % [shooter.display_name, ms, rtt,
			", capped" if rtt + PH.LAG_COMP_EXTRA_MS > PH.LAG_COMP_MAX_MS else ""])
	shooter.set_meta("rewound_ms", ms if not out.is_empty() else 0)
	return out


## Server: one shot ray. With rewound players (_rewind_for) the world is cast without them and each
## is tested at its rewound place; the nearer of the two wins. Props are what they look like, not their
## block (HitShape, 1.27.0). Same result shape as intersect_ray.
func _cast_shot(shooter: Node, origin: Vector3, to: Vector3, rewound: Array) -> Dictionary:
	var exclude: Array[RID] = [shooter.get_rid()]
	for r: Array in rewound:
		exclude.append((r[0] as CollisionObject3D).get_rid())
	var hit := HitShape.cast(get_world_3d().direct_space_state, origin, to, PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS, exclude)
	var best := origin.distance_to(hit["position"]) if not hit.is_empty() else origin.distance_to(to)
	var dir := (to - origin).normalized()
	for r: Array in rewound:
		var d := LagComp.ray_shape(origin, dir, r[1], r[2])
		if d < 0.0 or d >= best:
			continue
		var form := HitShape.form_of(r[0])
		if form >= 0:
			var fine := HitShape.ray(form, r[3], origin, dir)
			if fine.is_empty() or float(fine[0]) >= best:
				continue
			d = fine[0]
		best = d
		hit = {"collider": r[0], "position": origin + dir * d, "normal": -dir}
	return hit


## Where a shot that hit `who` at `at` sits on them now: it was tested against where the shooter saw them, up to a metre behind a running prop,
## and the prop breaks where it is.
func _hit_now(who: Node3D, at: Vector3, rewound: Array) -> Vector3:
	for r: Array in rewound:
		if r[0] == who:
			return at + who.global_position - (r[3] as Transform3D).origin
	return at


## Server: a hunter asked to fire. Ray(s) cast in the server's world.
func handle_shot(shooter: Node, origin: Vector3, dir: Vector3, weapon := 0) -> void:
	if gunning():
		fight.shot(shooter, origin, dir, weapon)
		return
	if phase != PH.Phase.HUNTING or not shooter.alive:
		return
	if duel.holding():
		print("[PH] %s: shot refused (head start)" % shooter.display_name)
		return
	var sniper: bool = shooter.armed
	var shotgun: bool = not sniper and weapon == 1
	if shooter.team != PH.Team.HUNTER and not sniper:
		return
	if not sniper:
		jobs.shot_from(shooter)
	if sniper and shooter.ammo <= 0:
		print("[PH] %s: sniper is empty" % shooter.display_name)
		return
	if not sniper and shooter.reloading: # the AK reload ties up both hands, whichever gun is out
		print("[PH] %s: shot refused (reloading)" % shooter.display_name)
		return
	if not sniper and not shotgun and shooter.ak_ammo <= 0:
		return
	# Sanity checks: fire rate, and the shot must start near the shooter's eyes.
	# Fire rate: a shot may arrive up to SHOT_JITTER_SLACK early (network jitter), but each accepted
	# shot books the next slot one full cooldown on from the later of now and the last slot, so the
	# average rate can never beat the weapon's cooldown.
	var now := Time.get_ticks_msec()
	var cooldown := PH.SNIPER_COOLDOWN if sniper else (PH.SHOTGUN_COOLDOWN if shotgun else PH.FIRE_COOLDOWN)
	var slack := int(minf(PH.SHOT_JITTER_SLACK, cooldown * 0.5) * 1000.0)
	var next_ms := int(_next_shot_ms.get(shooter.peer_id, 0))
	if now < next_ms - slack:
		_shots_refused[shooter.peer_id] = int(_shots_refused.get(shooter.peer_id, 0)) + 1
		if int(_shots_refused[shooter.peer_id]) % 10 == 0:
			print("[PH] fire-rate check: %s sent shots too fast (%d refused)" % [shooter.display_name, _shots_refused[shooter.peer_id]])
		return
	_next_shot_ms[shooter.peer_id] = maxi(next_ms, now) + int(cooldown * 1000.0)
	duel.shot(shooter, origin, dir)
	if not sniper and not shotgun:
		shooter.ak_ammo -= 1
	if sniper:
		shooter.ammo -= 1
		print("[PH] %s: sniper shot %d/%d" % [shooter.display_name, duel.rounds - shooter.ammo, duel.rounds])
		if shooter.ammo <= 0: # an empty rifle is dead weight: drop it and hide again
			get_tree().create_timer(PH.SNIPER_EMPTY_DISARM).timeout.connect(_disarm_empty_sniper.bind(shooter.peer_id))
		_sniper_reveal.rpc(shooter.global_position) # firing reveals the sniper to the hunters
	var eye: Vector3 = shooter.head.global_position
	if origin.distance_to(eye) > PH.MAX_SHOT_ORIGIN_OFFSET:
		origin = eye
	if shotgun:
		_fire_shotgun(shooter, origin, dir)
		_check_win()
		return
	var to := origin + dir * PH.SHOT_RANGE
	var moved := _rewind_for(shooter)
	var hit := _cast_shot(shooter, origin, to, moved)
	if Net.args.has("lag-log"): # test hook (smoke Z): what each shot hit
		var c0: Variant = hit.get("collider")
		print("[PH] lag shot: %s -> %s (rewound %d ms)" % [shooter.display_name,
			"hit " + str(c0.display_name) if c0 is PlayerScript else "miss", int(shooter.get_meta("rewound_ms", 0)) if not moved.is_empty() else 0])
	var hit_prop := false
	if not hit.is_empty():
		to = hit["position"]
		var c: Object = hit["collider"]
		if sniper:
			if c is PlayerScript and c.alive and c.team == PH.Team.HUNTER:
				hit_prop = true
				_notify.rpc_id(shooter.peer_id, "hitmarker")
				_notify.rpc_id(c.peer_id, "hurt")
				_hit_knockback.rpc_id(c.peer_id, to - origin) # (hunters just get the direction marker)
				if c.server_damage(PH.SNIPER_DAMAGE):
					_sniped.rpc_id(c.peer_id, shooter.peer_id, origin, to, c.global_position) # (before the fall: the film shows it)
					shooter.score += PH.SCORE_SNIPE
					_snipes += 1
					_notify.rpc_id(shooter.peer_id, "kill")
					_death_fx.rpc(c.global_position, c.peer_id, to - origin, 1.0)
					_feed.rpc("[sniper] %s sniped %s!" % [shooter.display_name, c.display_name], "snipe")
					play.note_kill(shooter, c, "rifle")
				else:
					duel.note_hit() # (the vest took it: the sniper sees what is left, 1.32.0)
					_health_tag.rpc_id(shooter.peer_id, c.peer_id, c.health, c.max_health)
					_notify.rpc_id(shooter.peer_id, "vest_hit:%d" % c.health)
					print("[PH] %s's vest took the sniper's round, %d hp left" % [c.display_name, c.health])
		elif c is PlayerScript and c.alive and c.team == PH.Team.PROP:
			hit_prop = true
			_hit_puff.rpc(to, c.peer_id, to - origin)
			if not c.armed: # (1.32.0) the sniper fights back: hitting it is no free health
				shooter.server_heal(PH.HUNTER_HEAL_ON_HIT)
			_notify.rpc_id(shooter.peer_id, "hitmarker")
			_notify.rpc_id(c.peer_id, "hurt")
			_hit_knockback.rpc_id(c.peer_id, to - origin)
			_note_hit(c.peer_id)
			var killed: bool = c.server_damage(PH.HUNTER_DAMAGE)
			_health_tag.rpc_id(shooter.peer_id, c.peer_id, c.health, c.max_health)
			if killed:
				shooter.score += PH.SCORE_FIND
				_round_finds[shooter.peer_id] = int(_round_finds.get(shooter.peer_id, 0)) + 1
				_note_find(shooter.display_name)
				shooter.finds += 1
				_notify.rpc_id(shooter.peer_id, "kill")
				_death_fx.rpc(c.global_position, c.peer_id, to - origin, 0.3, _hit_now(c, to, moved))
				_feed.rpc("[AK] %s found %s (a %s)!" % [shooter.display_name, c.display_name, c.form_name()], "find")
				_send_kill_cam(c, shooter.peer_id, c.global_position, "AK-47")
				play.note_kill(shooter, c, "AK-47")
			else:
				play.note_hurt(c, shooter)
				_maybe_boost(c)
		elif c is Node and (c.is_in_group("decoy") or c.is_in_group("lookalike")):
			if fake_cost(PH.DECOY_PENALTY) > 0:
				_notify.rpc_id(shooter.peer_id, "penalty:%d" % fake_cost(PH.DECOY_PENALTY))
			_note_decoy(shooter.display_name)
			tumble.shot(c, hit["position"], (to - origin).normalized() * Tumble.BULLET)
			if c is Node:
				_note_clone_fooled(c)
				mischief.decoy_shot(c.global_position, shooter.peer_id)
			if not c.has_meta("sprayed"): # mark it for hunters so the team doesn't re-shoot it
				c.set_meta("sprayed", true)
				for hunter in all_players():
					if hunter.team == PH.Team.HUNTER:
						_spray_tag.rpc_id(hunter.peer_id, str(c.get_path()), hit["position"], hit["normal"])
				_notify.rpc_id(shooter.peer_id, "sprayed")
				print("[PH] decoy sprayed")
			if shooter.server_damage(fake_cost(PH.DECOY_PENALTY)):
				_death_fx.rpc(shooter.global_position, shooter.peer_id, dir)
				_feed.rpc("[fake] %s shot one fake prop too many." % shooter.display_name)
				play.note_oops(shooter)
	var impact := ""
	var normal := Vector3.UP
	if not hit.is_empty() and not hit_prop and not (hit["collider"] is PlayerScript):
		impact = _impact_group(hit["collider"], to)
		normal = hit["normal"]
	_shot_fx.rpc(shooter.peer_id, origin, to, hit_prop, impact, normal)
	_check_win()


## Server: which bullet-impact set (dust, sparks, splinters...) a world hit uses.
func _impact_group(c: Object, at: Vector3) -> String:
	if c is Node and ((c as Node).is_in_group("decoy") or (c as Node).is_in_group("lookalike")):
		return "prop:%d" % int(c.get_meta("prop_id", c.get_meta("look_id", -1))) # which prop, so the bits match
	return str(PH.IMPACT_SURFACE.get(MapBuilder.surface_kind(map_id, c, at), "concrete"))


## Server: 8 shotgun pellet rays. Damage is pooled per prop (one hurt flash, one kill feed).
func _fire_shotgun(shooter: Node, origin: Vector3, dir: Vector3) -> void:
	var basis := Basis.looking_at(dir, Vector3.UP)
	var max_offset := tan(deg_to_rad(PH.SHOTGUN_SPREAD_DEG))
	var ends: Array = []
	var prop_damage := {} # peer id -> pooled damage
	var prop_nodes := {}
	var puff_at := {} # peer id -> first hit position
	var prop_pellets := 0
	var decoy_hits := 0
	var clone_fooled := {} # clone owner id -> true, counted once per shotgun blast
	var fake_at := Vector3.INF # the first fake prop this blast hit
	var knocked := {} # fake -> [where the first pellet hit, all the pellets' push]
	var impacts: Array = [] # [pos, normal, group] for a few world pellet hits (effects only)
	var moved := _rewind_for(shooter)
	var hits: Array = []
	for i in PH.SHOTGUN_PELLETS:
		var ang := randf() * TAU
		var spread := sqrt(randf()) * max_offset
		var pellet_dir := (dir + basis.x * cos(ang) * spread + basis.y * sin(ang) * spread).normalized()
		var to := origin + pellet_dir * PH.SHOTGUN_RANGE
		hits.append([to, _cast_shot(shooter, origin, to, moved)])
	for pellet: Array in hits:
		var to: Vector3 = pellet[0]
		var hit: Dictionary = pellet[1]
		if hit.is_empty():
			ends.append(to)
			continue
		ends.append(hit["position"])
		var c: Object = hit["collider"]
		if not (c is PlayerScript) and impacts.size() < 5:
			impacts.append([hit["position"], hit["normal"], _impact_group(c, hit["position"])])
		if c is PlayerScript and c.alive and c.team == PH.Team.PROP:
			var id: int = c.peer_id
			prop_damage[id] = int(prop_damage.get(id, 0)) + PH.SHOTGUN_DAMAGE
			prop_nodes[id] = c
			if not puff_at.has(id):
				puff_at[id] = hit["position"]
			if not c.armed: # (the sniper heals nobody, 1.32.0)
				prop_pellets += 1
		elif c is Node and (c.is_in_group("decoy") or c.is_in_group("lookalike")):
			decoy_hits += 1
			if not knocked.has(c):
				knocked[c] = [hit["position"], Vector3.ZERO, hit["normal"]]
			knocked[c][1] += (hit["position"] - origin).normalized() * Tumble.PELLET
			if fake_at == Vector3.INF:
				fake_at = c.global_position
			if c.is_in_group("clone") and c.has_meta("owner_id"):
				clone_fooled[int(c.get_meta("owner_id"))] = true
				_pay_clone(c)
	for c in knocked:
		tumble.shot(c, knocked[c][0], knocked[c][1])
		if not c.has_meta("sprayed"): # (1.32.0) the shotgun marks a fake for the hunters too, as the AK does
			c.set_meta("sprayed", true)
			for hunter in all_players():
				if hunter.team == PH.Team.HUNTER:
					_spray_tag.rpc_id(hunter.peer_id, str(c.get_path()), knocked[c][0], knocked[c][2])
			print("[PH] decoy sprayed (shotgun)")
	var hit_any := false
	for owner_id in clone_fooled:
		_round_clone_fooled[owner_id] = int(_round_clone_fooled.get(owner_id, 0)) + 1
	for id in prop_damage:
		var p: Node = prop_nodes[id]
		hit_any = true
		_notify.rpc_id(p.peer_id, "hurt")
		var hit_pos: Vector3 = puff_at[id]
		_hit_knockback.rpc_id(p.peer_id, hit_pos - origin)
		_note_hit(p.peer_id)
		var killed: bool = p.server_damage(int(prop_damage[id]))
		_health_tag.rpc_id(shooter.peer_id, p.peer_id, p.health, p.max_health)
		if killed:
			shooter.score += PH.SCORE_FIND
			_round_finds[shooter.peer_id] = int(_round_finds.get(shooter.peer_id, 0)) + 1
			_note_find(shooter.display_name)
			shooter.finds += 1
			_notify.rpc_id(shooter.peer_id, "kill")
			_death_fx.rpc(p.global_position, p.peer_id, hit_pos - origin, 1.0 if hit_pos.distance_to(origin) < 6.0 else 0.5, _hit_now(p, hit_pos, moved), "shot")
			_feed.rpc("[shotgun] %s found %s (a %s)!" % [shooter.display_name, p.display_name,
					p.form_name()], "find")
			_send_kill_cam(p, shooter.peer_id, p.global_position, "shotgun")
			play.note_kill(shooter, p, "shotgun")
		else:
			play.note_hurt(p, shooter)
			_maybe_boost(p)
	for id in puff_at:
		_hit_puff.rpc(puff_at[id], int(id), puff_at[id] - origin)
	if hit_any:
		_notify.rpc_id(shooter.peer_id, "hitmarker")
		shooter.server_heal(prop_pellets * PH.SHOTGUN_HEAL)
	var penalty := 0
	if fake_at != Vector3.INF:
		mischief.decoy_shot(fake_at, shooter.peer_id)
	if decoy_hits > 0 and not hit_any: # pellets that also found a real prop are a hit, not a guess
		penalty = fake_cost(PH.SHOTGUN_DECOY_PENALTY * decoy_hits)
		_note_decoy(shooter.display_name, decoy_hits)
		if penalty > 0:
			_notify.rpc_id(shooter.peer_id, "penalty:%d" % penalty)
		if shooter.server_damage(penalty):
			_death_fx.rpc(shooter.global_position, shooter.peer_id, dir)
			_feed.rpc("[fake] %s shot one fake prop too many." % shooter.display_name)
			play.note_oops(shooter)
	_shotgun_fx.rpc(shooter.peer_id, origin, ends, hit_any, impacts)
	print("[PH] %s fired the shotgun (%d prop(s) hit, %d fake pellet(s), penalty %d)" % [shooter.display_name,
		prop_damage.size(), decoy_hits, penalty])


## Server: start an AK reload (takes PH.AK_RELOAD_TIME, then the mag is full).
func start_reload(p: Node) -> void:
	if gunning():
		fight.start_reload(p)
		return
	if not p.alive or p.team != PH.Team.HUNTER:
		return
	if phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING:
		return
	if p.weapon != 0 or p.reloading or p.ak_ammo >= PH.AK_MAG:
		return
	p.reloading = true
	var seq := int(_reload_seq.get(p.peer_id, 0)) + 1
	_reload_seq[p.peer_id] = seq
	print("[PH] %s is reloading the AK" % p.display_name)
	get_tree().create_timer(PH.AK_RELOAD_TIME).timeout.connect(_finish_reload.bind(p.peer_id, seq))


## Server: stop an AK reload part way (the player switched weapon); the magazine keeps what it had.
func cancel_reload(p: Node, why: String) -> void:
	if gunning():
		fight.cancel_reload(p)
		return
	if not p.reloading:
		return
	_reload_seq[p.peer_id] = int(_reload_seq.get(p.peer_id, 0)) + 1 # the pending timer no longer counts
	p.reloading = false
	print("[PH] %s cancelled the AK reload (%s, %d rounds kept)" % [p.display_name, why, p.ak_ammo])


func _finish_reload(peer_id: int, seq: int = -1) -> void:
	var p: Node = get_player(peer_id)
	if p == null or not is_instance_valid(p):
		return
	if seq >= 0 and seq != int(_reload_seq.get(peer_id, 0)):
		return # this reload was cancelled (or replaced)
	p.reloading = false
	if p.alive and p.team == PH.Team.HUNTER:
		p.ak_ammo = PH.AK_MAG
		print("[PH] %s reloaded the AK" % p.display_name)


## Server -> dead prop: show a short kill cam of it being found.
func _send_kill_cam(victim: Node, killer_id: int, pos: Vector3, weapon := "") -> void:
	_kill_cam.rpc_id(victim.peer_id, killer_id, pos, weapon)
	print("[PH] kill cam for %s (%s)" % [victim.display_name, weapon])


@rpc("authority", "call_local", "reliable")
func _kill_cam(killer_id: int, target: Vector3, weapon := "") -> void:
	var me := local_player()
	if me:
		me.start_kill_cam(killer_id, target, weapon)


## Server -> a hunter shot with the rifle: from where, what it hit, and where they stood.
@rpc("authority", "call_local", "reliable")
func _sniped(killer_id: int, from: Vector3, to: Vector3, feet: Vector3) -> void:
	var me := local_player()
	if me:
		me.start_sniped_film(killer_id, from, to, feet)


func note_taunt(pname: String) -> void:
	_match_taunts[pname] = int(_match_taunts.get(pname, 0)) + 1


func note_round_taunt(id: int) -> void:
	_round_taunts[id] = int(_round_taunts.get(id, 0)) + 1


## The disguise puff this screen shows for `p` (1.32.0): its own from the locker, but plain dust to a hunter
## who still hunts, like the hat (a puff must not say who that is).
func puff_seen(p: Node) -> int:
	var me := local_player()
	if p == null or (me != null and me.team == PH.Team.HUNTER and me.alive and p.team == PH.Team.PROP and not gunning()):
		return 0
	return Progress.puff_in(p.wear)


func round_taunts(id: int) -> int:
	return int(_round_taunts.get(id, 0))


func _note_hit(id: int) -> void:
	_round_hits[id] = int(_round_hits.get(id, 0)) + 1


func _note_find(pname: String) -> void:
	_match_finds[pname] = int(_match_finds.get(pname, 0)) + 1


func _note_decoy(pname: String, n := 1) -> void:
	_match_decoys[pname] = int(_match_decoys.get(pname, 0)) + n
	_round_decoys[pname] = int(_round_decoys.get(pname, 0)) + n


## Server: a hunter shot a prop's decoy clone. Counts once per shot for the Decoy master award.
func _note_clone_fooled(decoy: Node) -> void:
	if not decoy.is_in_group("clone") or not decoy.has_meta("owner_id"):
		return
	var owner_id := int(decoy.get_meta("owner_id"))
	_round_clone_fooled[owner_id] = int(_round_clone_fooled.get(owner_id, 0)) + 1
	_pay_clone(decoy)


## Server (1.32.0): the first time a hunter shoots a prop's decoy clone, its maker gets the point a thrown voice gets.
func _pay_clone(clone: Node) -> void:
	if clone.has_meta("paid"):
		return
	clone.set_meta("paid", true)
	var owner := get_player(int(clone.get_meta("owner_id")))
	if owner == null or not owner.alive or not owner.is_prop_now():
		return
	owner.score += PH.SCORE_LURE
	print("[PH] %s: a decoy clone fooled a hunter (+%d)" % [owner.display_name, PH.SCORE_LURE])
	_notify.rpc_id(owner.peer_id, "lured")


## Server: a hunter shot a fake prop because of this player's thrown voice or haunting.
func note_lure(p: Node, _kind: String) -> void:
	_round_clone_fooled[p.peer_id] = int(_round_clone_fooled.get(p.peer_id, 0)) + 1


## Server: a surviving prop gets a short escape burst, at most once per cooldown.
func _maybe_boost(p: Node) -> void:
	if not p.alive or p.team != PH.Team.PROP:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_boost_ms.get(p.peer_id, -100000)) < int(PH.SPEED_BURST_COOLDOWN * 1000.0):
		return
	_last_boost_ms[p.peer_id] = now
	_notify.rpc_id(p.peer_id, "boost")
	print("[PH] %s got a speed burst" % p.display_name)


## Server: a hunter used the scanner. Decrement its uses and tell only that hunter which
## real props are within range (they see a glow through walls for a moment).
func handle_scanner(hunter: Node) -> void:
	if phase != PH.Phase.HUNTING or not hunter.alive or hunter.team != PH.Team.HUNTER:
		return
	if hunter.scanner_uses <= 0 or duel.holding():
		return
	hunter.scanner_uses -= 1
	var ids: Array = []
	for p in all_players():
		if p.alive and p.team == PH.Team.PROP \
				and hunter.global_position.distance_to(p.global_position) <= PH.SCANNER_RANGE:
			ids.append(p.peer_id)
	_scanner_result.rpc_id(hunter.peer_id, ids)
	for id in ids: # the scanned props get a warning (not who or from where)
		_notify.rpc_id(id, "scanned")
	print("[PH] %s used the scanner: %d use(s) left, %d prop(s) within %d m" % [
		hunter.display_name, hunter.scanner_uses, ids.size(), roundi(PH.SCANNER_RANGE)])


## Server: a prop drops a frozen decoy copy of its current disguise. Every peer builds the same
## static body (RPC, no movement to sync); it joins the "decoy" group so shooting it is a penalty.
func use_clone(p: Node) -> void:
	if phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING:
		return
	if p.armed:
		print("[PH] clone refused for %s: the Last Stand sniper has no disguise to copy" % p.display_name)
		return
	if not p.alive or p.team != PH.Team.PROP or p.clones_left <= 0:
		return
	if p.prop_id < 0:
		return
	p.clones_left -= 1
	_clone_fx.rpc(p.peer_id, p.current_form(), p.global_position, p.model.rotation.y)
	print("[PH] %s dropped a decoy clone (%s)" % [p.display_name, PropLibrary.prop_name(p.current_form())])


## Server: a hunter throws a grenade. The server owns its flight and the fuse. `kind` (1.32.0): 0 a frag, 1 a smoke
## grenade, 2 a flashbang (Bomb's buy menu, kept in Player.gear: BuyMenu.SMOKE / FLASH_ONE).
func throw_grenade(hunter: Node, kind := 0) -> void:
	if phase != PH.Phase.HUNTING or not hunter.alive or hunter.team != PH.Team.HUNTER:
		return
	if duel.holding() or (kind == 0 and hunter.grenades_left <= 0) or (kind == 1 and not hunter.gear & BuyMenu.SMOKE) \
			or (kind == 2 and BuyMenu.flashes(hunter) <= 0) or kind < 0 or kind > 2:
		return
	var fighting := gunning()
	if fighting and (hunter.down or hunter.shielded and phase != PH.Phase.HUNTING):
		return
	match kind:
		0:
			hunter.grenades_left -= 1
		1:
			hunter.gear &= ~BuyMenu.SMOKE
		2:
			hunter.gear -= BuyMenu.FLASH_ONE
	var dir: Vector3 = -hunter.camera.global_transform.basis.z
	var pos: Vector3 = hunter.camera.global_position + dir * 0.6 - Vector3.UP * 0.15
	var vel: Vector3 = dir * (PH.FIGHT_GRENADE_SPEED if fighting else PH.GRENADE_THROW_SPEED) + Vector3.UP * PH.GRENADE_THROW_UP
	_grenade_seq += 1
	var g := grenade_spawner.spawn({"id": _grenade_seq, "pos": pos, "vel": vel, "by": hunter.peer_id, "kind": kind}) as Node3D
	get_tree().create_timer(PH.FIGHT_GRENADE_FUSE if fighting else PH.GRENADE_FUSE).timeout.connect(_explode_grenade.bind(g, hunter.peer_id, kind))
	print("[PH] %s threw a %s (%d left)" % [hunter.display_name, ["grenade", "smoke grenade", "flashbang"][kind], hunter.grenades_left])


## Server: the grenade went off. Damage props in the radius with falloff; if the blast only
## caught world decoys, the thrower takes a small penalty instead.
func _explode_grenade(g: Node3D, thrower_id: int, kind := 0) -> void:
	if not multiplayer.is_server() or not is_instance_valid(g):
		return
	var pos := g.global_position
	g.queue_free()
	if duel.holding(): # a Last Stand began while it was in the air
		_grenade_fizzle.rpc(pos)
		print("[PH] grenade fizzled (head start)")
		return
	if kind == 1:
		_smoke_fx.rpc(pos)
		return
	if kind == 2:
		_flash_fx.rpc(pos)
		return
	_grenade_fx.rpc(pos)
	if gunning():
		fight.blast(pos, get_player(thrower_id))
		return
	if phase == PH.Phase.HUNTING:
		tumble.blast(pos)
	var thrower := get_player(thrower_id)
	var who := "The grenade"
	if thrower:
		who = str(thrower.display_name)
	if phase != PH.Phase.HUNTING:
		print("[PH] grenade exploded after the round")
		return
	var hit_props := 0
	var blocked := 0
	for p in all_players():
		if not p.alive or p.team != PH.Team.PROP:
			continue
		var dist: float = pos.distance_to(p.global_position + Vector3.UP * 0.4)
		if dist > PH.GRENADE_RADIUS:
			continue
		var h := PropLibrary.size(p.current_form()).y if p.current_form() >= 0 else 1.6
		if not _blast_reaches(pos, [p.global_position + Vector3.UP * h * 0.5, p.global_position + Vector3.UP * h * 0.9], null):
			blocked += 1
			continue
		var dmg := PH.grenade_damage(dist)
		if dmg <= 0:
			continue
		hit_props += 1
		_notify.rpc_id(p.peer_id, "hurt")
		_hit_knockback.rpc_id(p.peer_id, p.global_position - g.global_position)
		_note_hit(p.peer_id)
		var killed: bool = p.server_damage(dmg)
		if thrower:
			_health_tag.rpc_id(thrower.peer_id, p.peer_id, p.health, p.max_health)
		if killed:
			if thrower:
				thrower.score += PH.SCORE_FIND
				_round_finds[thrower.peer_id] = int(_round_finds.get(thrower.peer_id, 0)) + 1
				_note_find(thrower.display_name)
				thrower.finds += 1
				_notify.rpc_id(thrower.peer_id, "kill")
			_death_fx.rpc(p.global_position, p.peer_id, p.global_position - pos, 1.0, Vector3.INF, "blast")
			_feed.rpc("[grenade] %s's grenade blew up %s (a %s)!" % [who, p.display_name,
					p.form_name()], "find")
			_send_kill_cam(p, thrower_id, p.global_position, "grenade")
			play.note_kill(thrower, p, "grenade")
		else: # not lethal: the thrower gets a hit marker + health tag, nobody gets a feed line naming it
			print("[PH] grenade hit %s for %d (not lethal)" % [p.display_name, dmg])
			if thrower:
				_notify.rpc_id(thrower.peer_id, "hitmarker")
			_maybe_boost(p)
	if blocked > 0:
		print("[PH] grenade blast blocked by cover for %d prop(s)" % blocked)
	if hit_props == 0:
		var decoy_hit := false
		var clone_fooled := {} # clone owner id -> true
		for d in get_tree().get_nodes_in_group("decoy") + get_tree().get_nodes_in_group("lookalike"):
			if d.global_position.distance_to(pos) <= PH.GRENADE_RADIUS \
					and _blast_reaches(pos, [d.global_position + Vector3.UP * 0.3], d):
				decoy_hit = true
				if d.is_in_group("clone") and d.has_meta("owner_id"):
					clone_fooled[int(d.get_meta("owner_id"))] = true
		for owner_id in clone_fooled:
			_round_clone_fooled[owner_id] = int(_round_clone_fooled.get(owner_id, 0)) + 1
		if decoy_hit and thrower and thrower.alive:
			_feed.rpc("[fake] %s's grenade only hit fake props!" % who)
			_note_decoy(thrower.display_name)
			mischief.decoy_shot(pos, thrower.peer_id)
			if fake_cost(PH.GRENADE_DECOY_PENALTY) > 0:
				_notify.rpc_id(thrower.peer_id, "penalty:%d" % fake_cost(PH.GRENADE_DECOY_PENALTY))
			if thrower.server_damage(fake_cost(PH.GRENADE_DECOY_PENALTY)):
				_death_fx.rpc(thrower.global_position, thrower.peer_id)
	print("[PH] grenade exploded: %d prop(s) hit" % hit_props)
	_check_win()


## Server: does a blast at `pos` reach any of `targets`? World geometry (walls, floors, furniture,
## other decoys) blocks it; `target` (a decoy being tested) does not block itself.
func _blast_reaches(pos: Vector3, targets: Array, target: Object) -> bool:
	var space := get_world_3d().direct_space_state
	var from := pos + Vector3.UP * 0.2 # off the floor the grenade rests on
	for t: Vector3 in targets:
		var hit := HitShape.cast(space, from, t, PH.LAYER_WORLD) # (a blast goes between chair legs too)
		if hit.is_empty() or (target != null and hit["collider"] == target):
			return true
	return false


# ---------------------------------------------------------------- chat

## Local: send a chat line (or a command like /start).
func send_chat(text: String) -> void:
	text = text.strip_edges()
	if not text.is_empty():
		_chat_request.rpc_id(1, text)


@rpc("any_peer", "call_local", "reliable")
func _chat_request(text: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	text = text.strip_edges().substr(0, PH.CHAT_MAX_LENGTH)
	if text.is_empty():
		return
	if text.begins_with("/"):
		_chat_command(sender, text)
		return
	var sender_p := get_player(sender)
	var dead: bool = sender_p != null and not sender_p.alive and sender_p.team != PH.Team.NONE
	if dead:
		# Only other spectators (and the sender) see dead chat; the living never do.
		print("[PH] DEAD chat from %s" % Net.player_name(sender))
		for q in all_players():
			if not q.alive:
				_chat.rpc_id(q.peer_id, "[DEAD] " + Net.player_name(sender), text)
	else:
		_chat.rpc(Net.player_name(sender), text)


## Server: may this peer run commands? The listen host always can; on a dedicated server only
## players who logged in with /login <password> (the server's --admin-password).
func is_admin(peer: int) -> bool:
	return (peer == 1 and not dedicated) or _admins.has(peer)


## Server: /login <password>. The line is never broadcast (it is a command).
func _admin_login(sender: int, arg: String) -> void:
	if is_admin(sender):
		_chat_reply(sender, "You are already an admin.")
		return
	if _admin_password.is_empty():
		_chat_reply(sender, "This server has no admin password.")
		print("[PH] admin login from %s refused: no password set" % Net.player_name(sender))
		return
	var fails := int(_login_fails.get(sender, 0))
	if fails >= PH.ADMIN_LOGIN_TRIES:
		_chat_reply(sender, "Too many wrong passwords.")
		return
	if arg != _admin_password:
		_login_fails[sender] = fails + 1
		_chat_reply(sender, "Wrong admin password.")
		print("[PH] wrong admin password from %s (%d/%d)" % [Net.player_name(sender), fails + 1, PH.ADMIN_LOGIN_TRIES])
		return
	_admins[sender] = true
	match_host._you_are_admin.rpc_id(sender)
	_chat_reply(sender, "You are now an admin on this server.")
	print("[PH] %s is now an admin" % Net.player_name(sender))


## Server: chat commands, for the listen host, a logged-in admin (see is_admin), or the first player on a
## dedicated server (see MatchHost).
##   /login <password>   /start   /map <number or name>   /hide <seconds>   /hunt <seconds>
##   /ratio <players per hunter>   /bots <n>   /motd <text>   ... (/help lists them)
func _chat_command(sender: int, text: String) -> void:
	var words := text.substr(1).split(" ", false)
	var cmd := words[0].to_lower() if words.size() > 0 else ""
	var arg := " ".join(words.slice(1)) if words.size() > 1 else ""
	if cmd == "votekick":
		var who := rules.find(arg)
		if who == 0:
			_chat_reply(sender, "Use /votekick <player>: the name, or how it begins.")
		else:
			rules.start_vote(sender, who)
		return
	if cmd == "login" or cmd == "admin":
		_admin_login(sender, arg)
		return
	if cmd == "rules": # everybody may know them
		var now := phase != PH.Phase.LOBBY
		var told := MatchRules.told(fight.mode if now else mode, now_rules if now else MatchRules.only(own_rules, mode))
		_chat_reply(sender, "%s: %s." % [PH.MODE_NAMES[fight.mode if now else mode], "the standard rules" if told.is_empty() else ", ".join(told)])
		if match_host.runs(sender):
			_chat_reply(sender, "Change one with /rule <name> <value>: " + ", ".join(MatchRules.of(mode).map(func(r: Dictionary) -> String: return r["key"])) + ". /rule standard puts all of them back.")
		return
	if not match_host.runs(sender):
		_chat_reply(sender, "Only %s or an admin can use commands%s." % ["the host" if lobby_host == 0 else Net.player_name(lobby_host),
			" (/login <password>)" if dedicated else ""])
		print("[PH] command refused for %s: /%s (not an admin)" % [Net.player_name(sender), cmd])
		return
	if not is_admin(sender) and cmd in ["bots", "motd"]: # the first player on a dedicated server
		_chat_reply(sender, "Only an admin can use /%s on this server." % cmd)
		print("[PH] command refused for %s: /%s (for admins only)" % [Net.player_name(sender), cmd])
		return
	match cmd:
		"kick":
			var who := rules.find(arg)
			if not is_admin(sender):
				_chat_reply(sender, "Only the host or an admin can do that. Ask the others with /votekick <player>.")
			elif who == 0:
				_chat_reply(sender, "Use /kick <player>: the name, or how it begins.")
			else:
				rules.remove_for(sender, who)
		"start":
			if phase == PH.Phase.LOBBY:
				lobby.start_now()
		"map":
			var id := -1
			if arg.is_valid_int():
				id = int(arg) - 1 # players count maps from 1
			else:
				for i in MapBuilder.count():
					if MapBuilder.map_name(i).to_lower().begins_with(arg.to_lower()) and not arg.is_empty():
						id = i
			if id < 0 or id >= MapBuilder.count():
				var names := PackedStringArray()
				for i in MapBuilder.count():
					names.append("%d = %s" % [i + 1, MapBuilder.map_name(i)])
				_chat_reply(sender, "Maps: " + ", ".join(names))
			else:
				match_host.change(sender, "map", id)
		"mode":
			var m := PH.mode_from_name(arg)
			if m < 0:
				_chat_reply(sender, "Use /mode " + ", ".join(PH.MODE_KEYS) + ".")
			else:
				match_host.change(sender, "mode", m)
		"rule":
			var at := arg.rfind(" ")
			var r := MatchRules.meant(mode, arg.substr(0, at) if at > 0 else arg)
			var v: Variant = MatchRules.wanted(r, arg.substr(at + 1)) if at > 0 and not r.is_empty() else null
			if arg == "standard":
				match_host.change(sender, "standard", mode)
			elif r.is_empty():
				_chat_reply(sender, "Use /rule <name> <value>. /rules lists the names for %s." % PH.MODE_NAMES[mode])
			elif v == null:
				var has: Variant = own_rules.get(MatchRules.path(mode, r["key"]), r["std"])
				_chat_reply(sender, "%s: %s. %s" % [r["text"], MatchRules.show(r, has), "It can be: " + ", ".join(r["names"]) + "." if r["kind"] == MatchRules.CHOICE
					else ("On or off." if r["kind"] == MatchRules.SWITCH else "From %s to %s." % [MatchRules.show(r, r["lo"]), MatchRules.show(r, r["hi"])])])
			else:
				match_host.change(sender, MatchRules.path(mode, r["key"]), v)
				_feed.rpc("%s: %s%s" % [r["text"], MatchRules.show(r, MatchRules.checked(r, v)), "" if phase == PH.Phase.LOBBY else " (from the next round)"])
		"hide", "hunt":
			if cmd == "hunt" and arg.to_lower() == "auto":
				match_host.change(sender, "hunt_auto", true)
			elif arg.is_valid_float():
				var lo := 5.0 if cmd == "hide" else 30.0
				match_host.change(sender, cmd + "_time", clampf(float(arg), lo, 900.0))
				_feed.rpc("%s time: %ds" % [cmd.capitalize(), roundi(hide_time if cmd == "hide" else hunt_time)])
		"ratio":
			if arg.is_valid_int():
				match_host.change(sender, "players_per_hunter", clampi(int(arg), 2, 10))
				_feed.rpc("1 hunter per %d players" % players_per_hunter)
		"rounds":
			if arg.is_valid_int():
				match_host.change(sender, "match_rounds", clampi(int(arg), 1, 20))
				_feed.rpc("%s per match" % PH.plural(match_rounds, "round"))
		"foundjoin":
			var a := arg.to_lower()
			if a in ["on", "1", "true", "yes"]:
				match_host.change(sender, "found_join", true)
			elif a in ["off", "0", "false", "no"]:
				match_host.change(sender, "found_join", false)
			else:
				_chat_reply(sender, "Use /foundjoin on or /foundjoin off.")
		"infection":
			var a := arg.to_lower()
			if a in ["on", "1", "true", "yes"]:
				match_host.change(sender, "infection", true)
			elif a in ["off", "0", "false", "no"]:
				match_host.change(sender, "infection", false)
			else:
				_chat_reply(sender, "Use /infection on or /infection off.")
		"laststand":
			var a := arg.to_lower()
			if a in ["on", "1", "true", "yes"]:
				match_host.change(sender, "laststand", true)
			elif a in ["off", "0", "false", "no"]:
				match_host.change(sender, "laststand", false)
			else:
				_chat_reply(sender, "Use /laststand on or /laststand off.")
		"night":
			var a := arg.to_lower()
			if a in ["on", "1", "true", "yes"]:
				match_host.change(sender, "night", true)
			elif a in ["off", "0", "false", "no"]:
				match_host.change(sender, "night", false)
			else:
				_chat_reply(sender, "Use /night on or /night off.")
		"gravity":
			var a := arg.to_lower()
			if a in ["on", "low", "moon", "1", "true", "yes"]:
				match_host.change(sender, "low_gravity", true)
			elif a in ["off", "normal", "0", "false", "no"]:
				match_host.change(sender, "low_gravity", false)
			else:
				_chat_reply(sender, "Use /gravity on or /gravity off.")
		"weather":
			var id := PH.weather_from_name(arg)
			if id < 0:
				_chat_reply(sender, "Use /weather off, /weather rain or /weather snow.")
			else:
				match_host.change(sender, "weather", id)
		"motd":
			match_host.change(sender, "motd", arg)
		"bots":
			if dedicated and not _allow_bots_cmd: # bots are processes on the server's machine
				_chat_reply(sender, "Practice bots are off on this dedicated server (start it with --allow-bots).")
				print("[PH] /bots refused on the dedicated server (no --allow-bots)")
			elif arg.is_valid_int():
				match_host.change(sender, "bots", int(arg))
			else:
				_chat_reply(sender, "Use /bots <0-%d> to add or remove practice bots." % BotLauncher.MAX_BOTS)
		_:
			_chat_reply(sender, "Commands: /login <password>, /start, /map <n>, /mode <name>, /hide <s>, /hunt <s>|auto, /ratio <n>, /rounds <n>, /laststand on|off, /infection on|off, /foundjoin on|off, /night on|off, /gravity on|off, /weather off|rain|snow, /rules, /rule <name> <value>, /bots <n>, /motd <text>, /kick <player>, /votekick <player>")


func _chat_reply(to: int, text: String) -> void:
	if to == 0 or (to == 1 and dedicated):
		return
	_chat.rpc_id(to, "server", text)


@rpc("authority", "call_local", "reliable")
func _chat(from: String, text: String) -> void:
	print("[PH] %s: chat <%s> %s" % [Net.local_name, from, text])
	if hud:
		hud.add_chat(from, text)


# ---------------------------------------------------------------- events (server -> everyone)

## Server: a feed line to everyone but one peer (the one joining or leaving).
func _feed_others(skip_id: int, text: String) -> void:
	if not is_inside_tree() or multiplayer.multiplayer_peer == null: # (called a frame late: the game may be over by now)
		return
	print("[PH] feed (others): %s" % text)
	var connected := multiplayer.get_peers()
	for id: int in Net.players.keys():
		if id != skip_id and (id == 1 or id in connected):
			if id == 1 and multiplayer.get_unique_id() == 1:
				_feed(text) # the listen host's own HUD
			elif id != 1:
				_feed.rpc_id(id, text)


@rpc("authority", "call_local", "reliable")
func _feed(text: String, kind := "info") -> void:
	print("[PH] %s: feed: %s" % [Net.local_name, text])
	if hud:
		hud.add_feed(text, kind)


## Server -> everyone: the voice of the map says line `line` (MapSounds.LINES).
@rpc("authority", "call_local", "reliable")
func _map_voice(line: int) -> void:
	if map_sounds:
		map_sounds.speak(line)


## Local only: a short message for this player (not networked).
func notice(text: String) -> void:
	if hud:
		hud.notice(text)


## Server -> the hit prop: a short push away from the shot plus a camera shake.
@rpc("authority", "call_local", "reliable")
func _hit_knockback(dir: Vector3) -> void:
	var me: Node = local_player()
	if hud:
		hud.damage_from(-dir)
	if me and me.has_method("apply_knockback"):
		me.apply_knockback(dir)


## Server -> the shooter: show the prop's remaining health above it for a moment.
@rpc("authority", "call_local", "reliable")
func _health_tag(peer_id: int, hp: int, max_hp: int) -> void:
	var p: Node = get_player(peer_id)
	if p and p.has_method("show_health_tag"):
		p.show_health_tag(hp, max_hp)


var won_side := PH.Team.NONE # who won the round that just ended: they grin until the next one (player.gd)


## Server -> everyone: a win or lose jingle depending on the round winner.
@rpc("authority", "call_local", "reliable")
func _round_jingle(winner: int) -> void:
	won_side = winner
	if winner == PH.Team.NONE: # a void round: no winner, no jingle
		print("[PH] %s: round void" % Net.local_name)
		return
	var me: Node = local_player()
	var won: bool = me != null and me.team == winner
	if hud:
		Sfx.play_ui(self, "win" if won else "lose", -7.0)
		Sfx.play_voice(self, "vo_hunters_win" if winner == PH.Team.HUNTER else "vo_props_win", 0.25)
	print("[PH] %s: round jingle (%s)" % [Net.local_name, "win" if won else "lose"])


## Server -> everyone: the end-of-match results screen data.
@rpc("authority", "call_local", "reliable")
func _match_results(data: Dictionary) -> void:
	print("[PH] %s: match results: MVP %s, %d score rows" % [Net.local_name,
		str((data.get("mvp", {}) as Dictionary).get("name", "-")), (data.get("scores", []) as Array).size()])
	if hud:
		hud.set_match_results(data)


## Server -> everyone: this round's award cards (an empty list means nobody qualified).
@rpc("authority", "call_local", "reliable")
func _round_awards(items: Array) -> void:
	var parts := PackedStringArray()
	for a in items:
		var d: Dictionary = a
		parts.append("%s: %s (%s)" % [str(d.get("title", "")), str(d.get("name", "")), str(d.get("detail", ""))])
	print("[PH] %s: round awards: %s" % [Net.local_name, ", ".join(parts) if not parts.is_empty() else "none"])
	if hud:
		hud.set_awards(items)


## Server -> one player: personal feedback ("hitmarker", "kill", "hurt").
@rpc("authority", "call_local", "reliable")
func _notify(kind: String) -> void:
	if kind.begins_with("laststand"):
		if kind != "laststand_late": # (that is the same one again, for whoever saw a film first)
			duel.announced()
		if duel.after_film(kind):
			return
	if hud:
		hud.flash(kind)
	match kind:
		"hitmarker":
			Sfx.play_ui(self, "hit", -4.0)
		"kill":
			Sfx.play_ui(self, "kill")
		"hurt":
			Sfx.play_ui(self, "hurt", -6.0)
			var me: Node = local_player()
			if me and me.has_method("add_camera_shake"):
				me.add_camera_shake(PH.HIT_SHAKE_DEG * 0.7, 0.14)
		_ when kind.begins_with("penalty:"): # shot a fake prop: softer than a real hit, no shake
			Sfx.play_ui(self, "penalty", -8.0)
		"boost":
			var me: Node = local_player()
			if me:
				me.start_speed_burst()
			if hud:
				hud.notice("Hit! Speed burst - run!" if me == null or not me.freezing else "Hit! Frozen - press %s to break out and run!" % Net.move_keys())
			Sfx.play_ui(self, "boost", -4.0)
		"sprayed":
			var me: Node = local_player()
			if me:
				me.sprayed_ack = true
			if hud:
				hud.notice("Marked that fake prop with an X for the team.")
		"scanned":
			print("[PH] %s: scanned by a hunter" % Net.local_name)
			if hud:
				hud.notice("A hunter's scanner just picked you up - they know you're close!")
			Sfx.play_ui(self, "hurt", -14.0)
		"lured":
			if hud:
				hud.notice("A hunter fell for it!  +%d" % PH.SCORE_LURE)
			Sfx.play_ui(self, "lured", -3.0)
		"still_there":
			if hud:
				hud.notice("Still there? Press something, or you'll sit out.")
			Sfx.play_ui(self, "timer", -4.0)
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_request_attention()
		"away":
			print("[PH] %s: away" % Net.local_name)
			if hud:
				hud.notice("You seem to be away, so you're sitting out. Press any key when you're back.")
		"back":
			if hud:
				hud.notice("Welcome back! You're in from the next round.")
		"back_lobby":
			if hud:
				hud.notice("Welcome back!")
		"no_answer":
			if hud:
				hud.notice("No answer: no prop within %d m." % roundi(PH.WHISTLE_RANGE))
		"no_grip":
			if hud:
				hud.notice("The sensor sticks to floors, walls and ceilings, not to things.")
		"second_wait":
			if local_player() != null: # (the tag at the bottom counts down)
				local_player().watcher().returns_in(PH.SECOND_LIFE_DELAY)
		"second_life":
			print("[PH] %s: second life" % Net.local_name)
			if hud:
				hud.notice("Your second and last life. Find that prop!")
			Sfx.play_ui(self, "boost", -4.0)
		"second_foe":
			if hud:
				hud.notice("The hunter is back for one more try!")
		"found_join":
			if local_player() != null: # (whether `alive` got here yet or not: it must not see where the sniper is)
				local_player().watcher().returns_in(PH.FOUND_JOIN_DELAY)
		"infected":
			print("[PH] %s: infected" % Net.local_name)
			if hud:
				hud.notice("You're infected! Help the hunters find the rest.")
			Sfx.play_ui(self, "infected", -3.0)
		"joined_hunters":
			if hud:
				hud.notice("You're a hunter now. Find the rest!")
		"sniper_empty":
			var me: Node = local_player()
			if me:
				me.empty_rifle_burst()
			if hud:
				hud.notice("Out of rounds - the rifle is gone. Run and hide!")
			Sfx.play_ui(self, "boost", -4.0)
		_ when kind.begins_with("vest_hit:"):
			Sfx.play_ui(self, "break_ceramic", -5.0) # (the plates crack)
			if hud:
				hud.notice("Vest shattered! (%s HP left)" % kind.get_slice(":", 1))
		"laststand_late": # whoever was found last saw the own film first: the short version
			Sfx.play_ui(self, "laststand", -8.0)
			_play_last_stand_music()
		"laststand", "laststand_you":
			Sfx.play_ui(self, "laststand", -2.0)
			Sfx.play_voice(self, "vo_laststand", 0.6)
			_play_last_stand_music()
			if moments and not Fx.off():
				moments.last_stand()
				if _last_stand_music: # the music winds up with it
					_last_stand_music.pitch_scale = 0.6
					var tw := create_tween()
					tw.tween_interval(0.5)
					tw.tween_property(_last_stand_music, "pitch_scale", 1.0, 0.9).set_trans(Tween.TRANS_SINE)


@rpc("authority", "call_local", "reliable")
func _clone_fx(owner_id: int, form: int, pos: Vector3, yaw: float) -> void:
	_add_clone(owner_id, form, pos, yaw, true)


func _add_clone(owner_id: int, form: int, pos: Vector3, yaw: float, split := false) -> void:
	if clones_root == null:
		return
	_clone_seq += 1
	var s := PropLibrary.size(form)
	var body := StaticBody3D.new()
	body.name = "Clone%d" % _clone_seq
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	body.set_meta("prop_id", form)
	body.set_meta("owner_id", owner_id)
	body.add_to_group("decoy")
	body.add_to_group("clone")
	var cs := CollisionShape3D.new()
	cs.shape = PropLibrary.shape(form)
	cs.position.y = s.y * 0.5
	body.add_child(cs)
	body.add_child(PropLibrary.make_visual(form, tin_label(owner_id, form)))
	clones_root.add_child(body)
	var owner_p := get_player(owner_id)
	if owner_p is PhysicsBody3D: # let the real prop walk out of its own clone
		body.add_collision_exception_with(owner_p)
	if split and not Fx.off(): # the copy peels off the prop: both bulge, then settle
		var vis := body.get_node_or_null("Visual") as Node3D
		if vis:
			vis.scale = Vector3(1.35, 0.7, 1.35)
			var tw := vis.create_tween()
			tw.tween_property(vis, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if owner_p and owner_p.prop_anim:
			owner_p.prop_anim.squash(4.5)
		Fx.morph_puff(self, pos, s, puff_seen(owner_p) if owner_p else 0)


## Server: a late joiner gets the decoy copies already standing (they were sent as one-off RPCs).
func _send_clones_to(peer: int, pname: String) -> void:
	if clones_root == null:
		return
	var n := 0
	for c in clones_root.get_children():
		if c.is_queued_for_deletion() or not c.has_meta("prop_id"):
			continue
		_late_clone.rpc_id(peer, int(c.get_meta("owner_id")), int(c.get_meta("prop_id")), c.position, c.rotation.y)
		n += 1
	if n > 0:
		print("[PH] late join: sent %d decoy cop%s to %s" % [n, "y" if n == 1 else "ies", pname])


## Server -> a late joiner: one decoy copy that was dropped before it arrived (no effects).
@rpc("authority", "call_remote", "reliable")
func _late_clone(owner_id: int, form: int, pos: Vector3, yaw: float) -> void:
	_add_clone(owner_id, form, pos, yaw)
	print("[PH] %s: got a decoy copy from before joining (%s)" % [Net.local_name, PropLibrary.prop_name(form)])


func _clear_clones() -> void:
	if clones_root == null:
		return
	for c in clones_root.get_children():
		c.queue_free()
		print("[PH] %s: a decoy clone was removed" % Net.local_name)


@rpc("authority", "call_local", "reliable")
func _sniper_reveal(pos: Vector3) -> void:
	if hud:
		hud.show_sniper_reveal(pos)


@rpc("authority", "call_local", "reliable")
func _scanner_result(ids: Array) -> void:
	print("[PH] %s: scanner result: %d prop(s) in range (%.0f s left)" % [Net.local_name, ids.size(), time_left])
	scan_log.append(ids)
	if hud:
		if ids.is_empty():
			hud.notice("Scanner: no props within %d m." % roundi(PH.SCANNER_RANGE))
		else:
			hud.notice("Scanner: %s within %d m!" % [PH.plural(ids.size(), "prop"), roundi(PH.SCANNER_RANGE)])
	var me := local_player()
	var from: Vector3 = me.global_position if me else Vector3.ZERO
	Fx.sonar(self, from + Vector3.UP, PH.SCANNER_RANGE, PH.SCANNER_SWEEP)
	for id in ids:
		var p := get_player(int(id))
		if p:
			p.show_scanner_glow(PH.SCANNER_TIME, from.distance_to(p.global_position) / PH.SCANNER_RANGE * PH.SCANNER_SWEEP)


## Everybody (1.32.0): a smoke grenade went off.
@rpc("authority", "call_local", "reliable")
func _smoke_fx(pos: Vector3) -> void:
	SmokeCloud.pop(self, pos)
	play.saw("smoke", [pos])


## Everybody (1.32.0): a flashbang went off. Who looks at it, near enough and with nothing between, goes white for a while
## (the longer, the closer and the more straight at it); a bot too (the server marks it blind).
@rpc("authority", "call_local", "reliable")
func _flash_fx(pos: Vector3) -> void:
	Sfx.play_at(self, "flashbang", pos, 3.0)
	if DisplayServer.get_name() != "headless":
		Fx.flash_light(self, pos)
	var me := local_player()
	if me and me.alive and hud:
		var k := flash_strength(me.camera.global_position, -me.camera.global_basis.z, pos)
		if k > 0.05:
			hud.flashed(k)
			Sfx.play_ui(self, "flash_ring", linear_to_db(clampf(k, 0.1, 1.0)) - 2.0)
	if multiplayer.is_server():
		for p in all_players():
			if p.alive and BotLauncher.is_bot_name(p.display_name):
				var k := flash_strength(p.camera.global_position, -p.camera.global_basis.z, pos)
				if k > 0.05:
					p.set_meta("blind_until", Time.get_ticks_msec() + int(k * PH.FLASH_TIME * 1000.0))
	print("[PH] flashbang at (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z])


## How much a flashbang at `pos` blinds eyes at `eye` looking along `fwd`: 0 (not at all) .. 1 (white for FLASH_TIME).
func flash_strength(eye: Vector3, fwd: Vector3, pos: Vector3) -> float:
	var d := eye.distance_to(pos)
	if d > PH.FLASH_REACH:
		return 0.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.15, eye, PH.LAYER_WORLD))
	if not hit.is_empty() or SmokeCloud.blocks(pos + Vector3.UP * 0.15, eye):
		return 0.0
	var look := remap(clampf(fwd.dot((pos - eye) / maxf(d, 0.01)), -0.3, 0.75), -0.3, 0.75, 0.2, 1.0)
	return look * (1.0 - smoothstep(4.0, PH.FLASH_REACH, d))


@rpc("authority", "call_local", "reliable")
func _grenade_fx(pos: Vector3) -> void:
	Sfx.play_at(self, "grenade", pos, 2.0)
	play.saw("blast", [pos])
	Fx.explosion(self, pos)
	MapRooms.blast(pos)
	_jolt_decoys(pos, PH.GRENADE_RADIUS * 1.3)
	var me := local_player()
	if me and me.alive: # everybody near it feels it, hunter or prop
		var d: float = me.global_position.distance_to(pos)
		var k := 1.0 - smoothstep(2.0, PH.GRENADE_SHAKE_RANGE, d)
		if k > 0.02:
			me.add_camera_shake(PH.GRENADE_SHAKE_DEG * k, 0.5)


## A grenade that was in the air when the Last Stand began: a pop, a hiss and some smoke.
@rpc("authority", "call_local", "reliable")
func _grenade_fizzle(pos: Vector3) -> void:
	Sfx.play_at(self, "grenade_pin", pos, -4.0)
	if DisplayServer.get_name() == "headless":
		return
	Fx.smoke(self, pos + Vector3.UP * 0.1, 7, 0.2, Color(0.85, 0.85, 0.82, 0.3), 1.6, 0.5, 0.8)
	Fx.emit(self, pos + Vector3.UP * 0.1, Fx.bit_mesh("spark"), {"amount": 8, "life": 0.35, "dir": Vector3.UP, "spread": 60.0,
		"vel": Vector2(1, 3), "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.1, 0.0)]})


## The blast rocks everything loose around it for a moment. Looks only, and every prop near it rocks the
## same way, real or fake, so it gives nobody away.
func _jolt_decoys(pos: Vector3, reach: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bodies: Array = get_tree().get_nodes_in_group("decoy") + get_tree().get_nodes_in_group("lookalike")
	for p in all_players():
		if p.alive and p.team == PH.Team.PROP and not p.armed:
			bodies.append(p)
	for c in bodies:
		var body := c as Node3D
		if body == null or body.global_position.distance_to(pos) > reach:
			continue
		var vis: Node3D = body.prop_visual() if body is PlayerScript else body.get_node_or_null("Visual")
		if vis != null:
			Fx.rock(vis, body.global_position - pos, 0.28 * (1.0 - body.global_position.distance_to(pos) / reach * 0.5))


@rpc("authority", "call_local", "reliable")
func _spray_tag(path: String, pos: Vector3, normal: Vector3) -> void:
	var me := local_player()
	if me == null or me.team != PH.Team.HUNTER:
		return
	var decoy := get_node_or_null(NodePath(path))
	if decoy == null or decoy.has_node("SprayTag"):
		return
	var tag := Label3D.new()
	tag.name = "SprayTag"
	tag.text = "X"
	var size := PropLibrary.size(int(decoy.get_meta("prop_id", 0)))
	var tall := clampf(maxf(size.x, maxf(size.y, size.z)) * 0.45, 0.12, 0.26) # m: a small thing gets a small mark
	tag.font_size = 180 # (drawn large, shown small: sharp from close up)
	tag.outline_size = 34
	tag.pixel_size = tall / 180.0
	tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if DisplayServer.get_name() != "headless":
		tag.font = UiTheme.marker()
	tag.visibility_range_begin = 0.35 # right at the eye it would hide the shelf
	tag.visibility_range_begin_margin = 0.45
	tag.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	tag.modulate = Color(0.2, 1.0, 1.0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = false
	var local_pos: Vector3 = decoy.to_local(pos)
	var local_normal: Vector3 = decoy.global_transform.basis.inverse() * normal
	tag.position = local_pos + local_normal * 0.05
	decoy.add_child(tag)
	print("[PH] %s: spray tag on a decoy" % Net.local_name)


@rpc("authority", "call_local", "unreliable")
func _hit_puff(pos: Vector3, victim_id := 0, dir := Vector3.ZERO) -> void:
	if multiplayer.is_server():
		print("[PH] hit puff")
	var victim := get_player(victim_id)
	if victim:
		victim.flinch(dir)
	play.saw("hit", [victim_id, pos, dir])
	if victim and victim.team == PH.Team.PROP and victim.current_form() >= 0 and not victim.armed:
		Fx.prop_bits(self, pos, dir, victim.current_form(), 14, 3.2)
		victim.show_damage()
	else:
		GunFx.impact(self, pos, -dir.normalized() if dir.length() > 0.01 else Vector3.UP, "carpet", false)


## A player went down at `pos`. Props fly apart into pieces of what they were; people fall over.
## `dir` = which way the shot was going (zero when unknown), `power` = how hard it hit (see HunterBody.fall_copy).
## `at` = where it hit (INF = nowhere special), `how` = "bullet", "shot" (pellets) or "blast": a prop's pieces fly accordingly (PropBreak).
@rpc("authority", "call_local", "reliable")
func _death_fx(pos: Vector3, victim_id := 0, dir := Vector3.ZERO, power := 0.0, at := Vector3.INF, how := "bullet") -> void:
	Sfx.play_at(self, "die", pos + Vector3.UP * 0.5)
	play.saw("death", [victim_id, pos, dir, power, at, how])
	var victim := get_player(victim_id)
	if victim:
		if victim.team == PH.Team.PROP and not victim.armed and victim.current_form() >= 0:
			Sfx.play_at(self, "break_" + PropFeel.material(victim.current_form()), pos + Vector3.UP * 0.5, -1.0)
		victim.death_show(pos, dir, power, at, how)


func _muzzle_flash(shooter: Node, at: Vector3, big: bool) -> void:
	var dir: Vector3 = -shooter.camera.global_basis.z if shooter.camera else Vector3.FORWARD
	Fx.muzzle_flash(self, at, dir, 0.42 if big else 0.3, big)


var _own_shots: Array = [] # our own shots the server has not reported back yet: [ms, what it hit is already shown]


## Our own shot, at once: flash, noise, case, streak and what it does to the map. Who was hit (and where a
## shotgun's pellets went) only the server knows: that follows with _shot_fx.
func own_shot(shooter: Node, origin: Vector3, dir: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var shotgun: bool = not shooter.armed and shooter.weapon == 1
	var muzzle: Vector3 = shooter.muzzle_position()
	_gun_sound("sniper" if shooter.armed else ("shotgun" if shotgun else "ak"), origin, 0.0 if shooter.armed else (-3.0 if shotgun else -6.0))
	var aimed: float = shooter.ads_amount()
	_flash_close(muzzle, dir, shooter.armed or shotgun, aimed)
	var shown := false
	if not shotgun:
		var hit := HitShape.cast(get_world_3d().direct_space_state, origin, origin + dir * PH.SHOT_RANGE,
			PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS, [shooter.get_rid()])
		var to: Vector3 = hit.get("position", origin + dir * PH.SHOT_RANGE)
		Fx.tracer(self, muzzle, to, Color(1.0, 0.35, 0.25) if shooter.armed else Color(1.0, 0.8, 0.35),
			0.02 if shooter.armed else 0.011, 0.5 if shooter.armed else 0.0)
		if not hit.is_empty() and not (hit["collider"] is PlayerScript):
			shown = true
			GunFx.impact(self, to, hit["normal"], _impact_group(hit["collider"], to))
	_own_shots.append([Time.get_ticks_msec(), shown])


## A gun going off right in front of the eye: light, sparks and smoke that do not fill the picture.
func _flash_close(muzzle: Vector3, dir: Vector3, big: bool, aimed := 0.0) -> void:
	Fx.light(self, muzzle, Color(1.0, 0.76, 0.42), (5.0 if big else 2.6) * lerpf(1.0, 0.6, aimed), 7.5 if big else 5.0, 0.06)
	if big:
		Fx.emit(self, muzzle, Fx.bit_mesh("spark"), {"amount": 9, "life": 0.16, "dir": dir, "spread": 16.0,
			"vel": Vector2(6, 15), "align": true, "ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.1, 0.0)]})
		Fx.smoke(self, muzzle + dir * 0.25, 5, 0.22, Color(0.8, 0.8, 0.78, 0.16), 1.1, 0.4, 0.7)
	else:
		Fx.smoke(self, muzzle + dir * 0.15, 1, 0.09, Color(0.8, 0.8, 0.78, 0.10), 0.5, 0.5, 0.5)


## The server reports a shot of ours: null if it was not shown yet, else whether its hit was.
func _shown_already(shooter: Node) -> Variant:
	if shooter == null or not shooter.is_multiplayer_authority():
		return null
	while not _own_shots.is_empty() and Time.get_ticks_msec() - int(_own_shots[0][0]) > 1500:
		_own_shots.pop_front() # its report was lost on the way
	return null if _own_shots.is_empty() else _own_shots.pop_front()[1]


## The case leaves our own gun: `at` is where the port is drawn, `big` how much the picture enlarges there.
func own_casing(shooter: Node, at: Vector3, big: float, shell: bool, up := false) -> void:
	var b: Basis = shooter.camera.global_basis
	GunFx.casing(self, at, (b.x * 1.15 + b.y * 0.75 + b.z * 0.25) if not up else (b.x * 0.25 + b.y * 1.35 + b.z * 0.85), Color(0.72, 0.16, 0.12) if shell else Color(0.85, 0.66, 0.3), shell, big * 0.62, shooter.velocity)
	var floor_at: Vector3 = shooter.global_position + b.x * 0.6
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func() -> void: Sfx.play_at(self, "casing", floor_at, -12.0))


@rpc("authority", "call_local", "unreliable")
func _shot_fx(shooter_id: int, from: Vector3, to: Vector3, hit_prop: bool, impact := "",
		normal := Vector3.UP) -> void:
	var shooter := get_player(shooter_id)
	_log_shot(shooter_id, from, to, hit_prop)
	play.saw("shot", [shooter_id, to, []])
	MapSounds.shot(self, from, to)
	var sniper: bool = shooter != null and shooter.armed
	var shown: Variant = _shown_already(shooter)
	if shown != null: # our own: only what we could not know
		shooter.gun_fired()
		if hit_prop:
			Sfx.play_at(self, "hit", to)
		if impact != "" and not shown:
			GunFx.impact(self, to, normal, impact)
		return
	_gun_sound("sniper" if sniper else "ak", from, 0.0 if sniper else -6.0)
	if sniper:
		duel.went_past(from, to)
	if hit_prop:
		Sfx.play_at(self, "hit", to)
	var me: Node = local_player()
	if shooter and me != null and me.eyes_of() == shooter: # we look through its eyes: its gun is in front of them
		shooter.gun_fired()
		if DisplayServer.get_name() != "headless":
			me.watch.fired()
			from = me.watch.muzzle()
			_flash_close(from, (to - from).normalized(), true)
		shooter.work_sound()
	elif shooter:
		from = shooter.muzzle_position() # draw from the gun, not the eye
		shooter.gun_fired()
		_muzzle_flash(shooter, from, sniper)
		shooter.work_sound()
		_gun_smoke(from, 6 if sniper else 2)
		_eject_casing(shooter, Color(0.85, 0.66, 0.3), 0.4)
	Fx.tracer(self, from, to, Color(1.0, 0.35, 0.25) if sniper else Color(1.0, 0.8, 0.35),
			0.02 if sniper else 0.011, 0.5 if sniper else 0.0)
	if impact != "":
		GunFx.impact(self, to, normal, impact)


## Practice bots hear shots like everybody else.
func _log_shot(shooter_id: int, from: Vector3, to: Vector3, hit_prop: bool) -> void:
	if not Net.args.has("practice-bot"):
		return
	shots_heard += 1
	shot_log.append([shooter_id, from, to, hit_prop])
	if shot_log.size() > 24:
		shot_log.pop_front()


@rpc("authority", "call_local", "unreliable")
func _shotgun_fx(shooter_id: int, from: Vector3, ends: Array, hit_prop: bool, impacts: Array = []) -> void:
	var shooter := get_player(shooter_id)
	var eye := from
	if not ends.is_empty():
		_log_shot(shooter_id, from, ends[0], hit_prop)
		play.saw("shot", [shooter_id, ends[0], ends])
	var ours: bool = _shown_already(shooter) != null
	if not ours:
		_gun_sound("shotgun", from, -3.0)
	if hit_prop:
		Sfx.play_at(self, "hit", from, -2.0)
	if shooter and ours:
		from = shooter.muzzle_position()
		shooter.gun_fired()
	elif shooter:
		from = shooter.muzzle_position()
		shooter.gun_fired()
		_muzzle_flash(shooter, from, true)
		shooter.work_sound()
		_gun_smoke(from, 6)
		_eject_casing(shooter, Color(0.72, 0.16, 0.12), 0.55, true)
	for i in impacts.size():
		var imp: Array = impacts[i]
		GunFx.impact(self, imp[0], imp[1], str(imp[2]), i == 0) # one impact sound per blast
	for e in ends:
		MapSounds.shot(self, eye, e)
		Fx.tracer(self, from, e, Color(1.0, 0.75, 0.32), 0.008, 0.0)


## Gunshot audio in layers: the close report fades into a distant crack with range, plus an
## indoor slap or an outdoor echo tail depending on whether there is a roof over the shooter.
func _gun_sound(kind: String, at: Vector3, vol: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(at) if cam else 0.0
	var far := clampf((d - PH.GUN_DISTANT_NEAR) / (PH.GUN_DISTANT_FAR - PH.GUN_DISTANT_NEAR), 0.0, 1.0)
	if far < 0.97:
		Sfx.play_at(self, kind, at, vol + linear_to_db(1.0 - far * 0.85))
	if far > 0.03:
		Sfx.play_at(self, kind + "_distant", at, vol + 2.0 + linear_to_db(far), 40.0)
	var roof := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 9.0, PH.LAYER_WORLD))
	Sfx.play_at(self, "gun_tail_indoor" if not roof.is_empty() else "gun_tail_outdoor", at,
		vol - (10.0 if kind == "ak" else 6.0), 14.0)


func _gun_smoke(at: Vector3, puffs: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	GunFx.smoke(self, at, puffs)


## A spent case (or shotgun shell) flips out of the shooter's gun and tinkles on the floor.
func _eject_casing(shooter: Node, color: Color, delay: float, shell := false) -> void:
	if DisplayServer.get_name() == "headless" or shooter.camera == null:
		return
	var b: Basis = shooter.camera.global_transform.basis
	var at: Vector3 = shooter.muzzle_position() + b.z * 0.42 + b.x * 0.03 + b.y * 0.04
	GunFx.casing(self, at, b.x * 1.0 + b.y * 0.9 + b.z * 0.3, color, shell)
	var floor_at: Vector3 = shooter.global_position + b.x * 0.6
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void: Sfx.play_at(self, "casing", floor_at, -12.0))
