extends Node
## Autoload "Net": hosting/joining, the shared player roster, input actions
## and command-line options.
##
## Roster flow: a client connects -> sends _register(name) to the server ->
## the server stores it in `players` and broadcasts the whole roster.

signal roster_changed
signal connection_failed(reason: String)
signal server_disconnected

var players: Dictionary = {} # peer_id (int) -> {"name": String}
var local_name := "Player"
var dedicated := false # hosting without a local player (--dedicated)
## Parsed user args, e.g. `godot -- --host --name=Bob` -> {"host": true, "name": "Bob"}
var args: Dictionary = {}
var _default_events := {} # action -> default InputEvents, for resetting the key bindings

# LAN discovery (main menu list). The server broadcasts a beacon; menu clients listen on
# PH.DISCOVERY_PORT and keep fresh games in `lan_games`.
var lan_games: Dictionary = {} # beacon id -> {name, map, players, max, phase, port, version, ip, seen}
var lan_unavailable := false # true when the fixed discovery port is already taken on this PC
## Game sets this to a method returning its beacon fields (name, map, players, max, phase).
var lan_info_provider := Callable()
var _lan_id := "" # unique per host process, so two hosts on one PC stay apart
var _lan_game_port := 0
var host_port := 0 # the port we host on (practice bots join it)
var lost_hosting := false # server_disconnected: it was our own game that dropped (see _on_server_disconnected)
var _lan_beacon: PacketPeerUDP = null # broadcast copy (other PCs)
var _lan_beacon_loop: PacketPeerUDP = null # 127.0.0.1 copy (same PC, or no LAN interface)
var _lan_beacon_timer := 0.0
var _lan_listener: PacketPeerUDP = null
var _lan_expire_timer := 0.0
var _lan_warned := false
## Server: the game sets this to a method(id, name) that says why somebody may not come in ("" = welcome).
var door := Callable()
var join_target := "" # "address:port" while a join is in progress, for the connecting screen
var join_elapsed := -1.0 # s since the join started; -1 when not joining
var pings: Dictionary = {} # peer id -> round trip ms to the server (from the server's broadcasts)
var _ping_timer := 0.0

# Official server status (main menu). A server started with --status-port=N answers small UDP status
# queries there (name, map, players, phase, version); the menu asks the official server every few
# seconds, so its button can say "online" or "not answering" before anyone presses it.
var _status_server: PacketPeerUDP = null
var _status_seen: Dictionary = {} # ip -> msec of its last answered query (rate limit)
var _status_window_ms := 0
var _status_window_count := 0
## The menu's view of the official server: state "checking" | "online" | "offline" | "unknown",
## and when online the server's info (name, map, players, max, phase, version) plus "ms".
var official: Dictionary = {"state": "checking"}
var _official_probe: PacketPeerUDP = null
var _official_timer := 0.0
var _official_nonce := 0
var _official_sent_ms := 0
var _official_started_ms := 0
var _official_last_reply_ms := -1
var _official_logged := ""
var joining_official := false # the join in progress (or the game we are in) is the official server

# Actions the player can rebind in the Esc controls panel, with menu labels.
const REBIND_ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint",
	"shoot", "spectate_prev", "use", "lock_rotation", "scanner", "grenade", "smoke", "flashbang", "ping", "drop_bomb", "weapon_1", "weapon_2",
	"weapon_3", "weapon_4", "weapon_5", "weapon_6", "weapon_7", "weapon_8", "weapon_9", "weapon_10", "buy", "clone", "taunt", "throw_voice", "voice", "unstuck", "freeze", "crouch",
	"flashlight", "chat", "scoreboard", "free_cam", "toggle_hud", "start_round", "vote_yes", "vote_no", "leave"]
## Saved bindings are ints: a physical keycode (> 0), or minus a mouse button index (< 0), so
## shoot, aim and any other action can sit on a mouse button (Mouse 4/5, wheel...).
const ACTION_LABELS := {
	"move_forward": "Move forward", "move_back": "Move back", "move_left": "Move left",
	"move_right": "Move right", "jump": "Jump", "sprint": "Sprint",
	"shoot": "Shoot / next spectator", "spectate_prev": "Aim, zoom / careful mode (prop)",
	"weapon_1": "Weapon 1 / gun 1 / map 1", "weapon_2": "Weapon 2 / gun 2 / map 2",
	"weapon_3": "Tool 3 / gun 3 / map 3", "weapon_4": "Tool 4 / gun 4 / map 4", "weapon_5": "Gun 5 / map 5", "weapon_6": "Gun 6 / map 6",
	"weapon_7": "Gun 7", "weapon_8": "Gun 8", "weapon_9": "Gun 9", "weapon_10": "Gun 10", "buy": "Buy menu (Bomb)",
	"use": "Disguise / rattle (ghost)",
	"lock_rotation": "Lock rotation / reload", "scanner": "Hunter scanner", "grenade": "Grenade / flicker lamps (ghost)",
	"smoke": "Smoke grenade (Bomb)", "flashbang": "Flashbang (Bomb)", "ping": "Ping: mark a spot for your team", "drop_bomb": "Drop the bomb (Bomb)",
	"clone": "Decoy clone (prop) / tool (hunter)", "taunt": "Taunt", "throw_voice": "Throw your voice (prop)", "voice": "Talk (hold)", "unstuck": "Unstuck", "freeze": "Freeze in place (prop) / lie down (shooter modes)",
	"crouch": "Crouch (hunter)", "flashlight": "Flashlight (night)", "chat": "Chat",
	"scoreboard": "Scoreboard", "free_cam": "Change the camera (when out)", "toggle_hud": "Toggle HUD", "start_round": "Ready for the round", "vote_yes": "Vote to kick: yes", "vote_no": "Vote to kick: no",
	"leave": "Leave game",
}


func _ready() -> void:
	_parse_args()
	_register_inputs()
	_lan_id = "%d-%d" % [Time.get_ticks_usec(), randi()]
	if args.has("name"):
		local_name = clean_name(str(args["name"]), 0)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _process(delta: float) -> void:
	if join_elapsed >= 0.0:
		join_elapsed += delta
		if join_elapsed >= PH.JOIN_TIMEOUT:
			print("[PH] join timed out after %d s (%s)" % [int(PH.JOIN_TIMEOUT), join_target])
			if joining_official:
				_fail_join(official_down_text())
			else:
				_fail_join("No answer from %s after %d s.\nCheck the address and port, and that the host's firewall lets UDP port %s through." % [
				join_target, int(PH.JOIN_TIMEOUT), join_target.get_slice(":", 1)])
	if multiplayer.is_server() and is_online():
		_ping_timer -= delta
		if _ping_timer <= 0.0:
			_ping_timer = PH.PING_BROADCAST_INTERVAL
			_broadcast_pings()
	if _lan_beacon != null:
		_lan_beacon_timer -= delta
		if _lan_beacon_timer <= 0.0:
			_lan_beacon_timer = PH.LAN_BEACON_INTERVAL
			_send_lan_beacon()
	if _status_server != null:
		_poll_status_queries()
	if _official_probe != null:
		_poll_official(delta)
	if _lan_listener != null:
		_poll_lan_beacon()
		_lan_expire_timer -= delta
		if _lan_expire_timer <= 0.0:
			_lan_expire_timer = 0.5
			_expire_lan_games()


func host(port: int, as_dedicated := false) -> Error:
	var peer := NetPeer.new()
	var err := peer.serve(port, PH.MAX_PLAYERS)
	if err != OK:
		return err
	host_port = port
	lan_stop_discovery() # free the fixed discovery port; a host has no menu list to show
	multiplayer.multiplayer_peer = peer
	if args.has("drop-socket"): # test hook: the socket fails once, N s from now
		get_tree().create_timer(float(args["drop-socket"])).timeout.connect(peer.close)
		args.erase("drop-socket")
	if args.has("fail-socket"): # test hook: N s from now (before anybody joins) the system starts refusing some of our sends
		get_tree().create_timer(float(args["fail-socket"])).timeout.connect(func() -> void:
			if peer.host:
				print("[PH] network: test - sending to an impossible address")
				peer.host.connect_to_host("0.0.0.0", 1))
		args.erase("fail-socket")
	dedicated = as_dedicated
	players = {} if dedicated else {1: {"name": local_name}}
	if dedicated:
		if not args.has("name"): # was "Player" in the logs and the LAN list (the menu name default)
			local_name = "Dedicated server"
		print("[PH] dedicated server on port %d" % port)
	else:
		print("[PH] hosting on port %d as %s" % [port, local_name])
	if args.has("no-lan"): # an internet server (the IONOS box) has no LAN players to tell
		print("[PH] LAN beacon off (--no-lan)")
	else:
		lan_start_beacon(port)
	if args.has("status-port"):
		_start_status_server(int(args["status-port"]))
	roster_changed.emit()
	return OK


func join(address: String, port: int) -> Error:
	var peer := NetPeer.new()
	var err := peer.connect_to(address, port)
	if err != OK:
		return err
	lan_stop_discovery() # done looking; the game window does not need the list
	multiplayer.multiplayer_peer = peer
	join_target = "%s:%d" % [address, port]
	join_elapsed = 0.0
	print("[PH] joining %s:%d as %s" % [address, port, local_name])
	return OK


## A map is being built: see NetPeer.loading.
func map_loading() -> void:
	var peer := multiplayer.multiplayer_peer as NetPeer
	if peer != null:
		peer.loading()


func leave() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	lan_stop_beacon()
	lan_stop_discovery()
	if _status_server != null:
		_status_server.close()
		_status_server = null
	players = {}
	pings = {}
	host_port = 0
	dedicated = false
	join_elapsed = -1.0
	roster_changed.emit()


func is_online() -> bool:
	return not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


# --- LAN discovery -------------------------------------------------------------------------
# A host/dedicated server broadcasts a JSON beacon every ~1 s on PH.DISCOVERY_PORT. Menu
# clients listen on that port and show the fresh games in a list. The beacon carries the
# real game port, so random --port values (and two games on one PC) work.

func lan_start_beacon(port: int) -> void:
	lan_stop_beacon()
	var udp := PacketPeerUDP.new()
	udp.set_broadcast_enabled(true)
	udp.set_dest_address("255.255.255.255", PH.DISCOVERY_PORT)
	var loop := PacketPeerUDP.new()
	loop.set_dest_address("127.0.0.1", PH.DISCOVERY_PORT)
	_lan_game_port = port
	_lan_beacon = udp
	_lan_beacon_loop = loop
	_lan_beacon_timer = 0.0 # send right away, not one interval later
	print("[PH] LAN beacon: broadcasting on UDP %d (game port %d)" % [PH.DISCOVERY_PORT, port])


func lan_stop_beacon() -> void:
	if _lan_beacon == null and _lan_beacon_loop == null:
		return
	if _lan_beacon != null:
		_lan_beacon.close()
		_lan_beacon = null
	if _lan_beacon_loop != null:
		_lan_beacon_loop.close()
		_lan_beacon_loop = null
	_lan_game_port = 0
	print("[PH] LAN beacon stopped")


func lan_start_discovery() -> void:
	if _lan_listener != null:
		return
	var udp := PacketPeerUDP.new()
	var err := udp.bind(PH.DISCOVERY_PORT)
	if err != OK:
		lan_unavailable = true
		if not _lan_warned:
			_lan_warned = true # once, so a busy port does not spam the log
			print("[PH] LAN discovery unavailable (UDP %d is busy) - join by IP instead" % PH.DISCOVERY_PORT)
		return
	udp.set_broadcast_enabled(true)
	_lan_listener = udp
	lan_unavailable = false
	lan_games.clear()
	print("[PH] LAN discovery listening on UDP %d" % PH.DISCOVERY_PORT)


func lan_stop_discovery() -> void:
	if _lan_listener == null:
		return
	_lan_listener.close()
	_lan_listener = null
	lan_games.clear()


func lan_entry_list() -> Array:
	var list: Array = []
	for id in lan_games:
		var e: Dictionary = lan_games[id]
		list.append(e.duplicate())
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var an := str(a.get("name", "")).to_lower()
		var bn := str(b.get("name", "")).to_lower()
		if an == bn:
			return int(a.get("port", 0)) < int(b.get("port", 0))
		return an < bn)
	return list


func _send_lan_beacon() -> void:
	if _lan_beacon == null or _lan_beacon_loop == null:
		return
	var data := JSON.stringify(_game_info()).to_utf8_buffer()
	# The broadcast reaches other PCs; the loopback copy also works on this PC and when a
	# router/OS drops the local broadcast copy.
	_lan_beacon.put_packet(data)
	_lan_beacon_loop.put_packet(data)


## What this server tells the LAN list and status queries: name, map, players, phase, version...
func _game_info() -> Dictionary:
	var info: Dictionary = {
		"app": PH.LAN_APP,
		"protocol": PH.LAN_PROTOCOL,
		"id": _lan_id,
		"name": local_name,
		"map": "",
		"players": players.size(),
		"max": PH.MAX_PLAYERS,
		"phase": "Lobby",
		"port": _lan_game_port,
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
	}
	if lan_info_provider.is_valid():
		var extra: Variant = lan_info_provider.call()
		if extra is Dictionary:
			for key in extra:
				info[key] = extra[key]
	# These must always match this host, whatever the game reported.
	info["app"] = PH.LAN_APP
	info["protocol"] = PH.LAN_PROTOCOL
	info["id"] = _lan_id
	info["port"] = _lan_game_port if _lan_game_port > 0 else host_port
	return info


func _poll_lan_beacon() -> void:
	while _lan_listener != null and _lan_listener.get_available_packet_count() > 0:
		var pkt := _lan_listener.get_packet()
		var ip := _lan_listener.get_packet_ip()
		if pkt.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(pkt.get_string_from_utf8())
		if not (parsed is Dictionary):
			continue # not ours / malformed
		var d: Dictionary = parsed
		if str(d.get("app", "")) != PH.LAN_APP:
			continue
		var game_port := int(d.get("port", 0))
		if game_port <= 0 or game_port > 65535:
			continue
		var id := str(d.get("id", ""))
		if id.is_empty():
			id = "%s:%d" % [ip, game_port]
		var entry: Dictionary = {
			"id": id,
			"name": str(d.get("name", "Player")).strip_edges().substr(0, 24),
			"map": str(d.get("map", "Unknown")).substr(0, 40),
			"players": clampi(int(d.get("players", 0)), 0, 999),
			"max": clampi(int(d.get("max", PH.MAX_PLAYERS)), 1, 999),
			"phase": str(d.get("phase", "Lobby")).substr(0, 24),
			"mode": str(d.get("mode", PH.MODE_NAMES[0])).substr(0, 24),
			"port": game_port,
			"version": str(d.get("version", "")).substr(0, 24),
			"ip": ip,
			"seen": Time.get_ticks_msec(),
		}
		if entry["name"].is_empty():
			entry["name"] = "Player"
		lan_games[id] = entry


func _expire_lan_games() -> void:
	var now := Time.get_ticks_msec()
	for id in lan_games.keys():
		if now - int(lan_games[id].get("seen", 0)) > int(PH.LAN_GAME_EXPIRE * 1000.0):
			lan_games.erase(id)


# --- Official server status ----------------------------------------------------------------
# Query: {"app","q":"status","nonce"} padded to PH.STATUS_PACKET_MIN bytes. Reply: _game_info() plus
# the nonce, never longer than the query (so the server cannot be used to amplify traffic), at most
# a few per second per address.

## [address, game port, status port] of the official server: PH.OFFICIAL_* unless a test passes
## --official=ADDRESS:PORT[:STATUS_PORT] (status port defaults to PORT + 1).
func official_target() -> Array:
	if args.has("official") and not (args["official"] is bool):
		var parts := str(args["official"]).split(":")
		var port := int(parts[1]) if parts.size() > 1 else PH.OFFICIAL_SERVER_PORT
		var sport := int(parts[2]) if parts.size() > 2 else port + 1
		return [parts[0], port, sport]
	return [PH.OFFICIAL_SERVER_ADDRESS, PH.OFFICIAL_SERVER_PORT, PH.OFFICIAL_STATUS_PORT]


func _start_status_server(port: int) -> void:
	var udp := PacketPeerUDP.new()
	var err := udp.bind(port)
	if err != OK:
		print("[PH] status port %d unavailable (error %d) - no online check for menus" % [port, err])
		return
	_status_server = udp
	print("[PH] status queries answered on UDP %d" % port)


func _poll_status_queries() -> void:
	var now := Time.get_ticks_msec()
	if now - _status_window_ms >= 1000:
		_status_window_ms = now
		_status_window_count = 0
		if _status_seen.size() > 2048:
			_status_seen.clear()
	while _status_server != null and _status_server.get_available_packet_count() > 0:
		var pkt := _status_server.get_packet()
		var ip := _status_server.get_packet_ip()
		var from_port := _status_server.get_packet_port()
		if pkt.size() < PH.STATUS_PACKET_MIN or pkt.size() > 1024:
			continue
		if now - int(_status_seen.get(ip, -100000)) < 250 or _status_window_count >= 200:
			continue # one a quarter second per address, 200 a second in all
		var parsed: Variant = JSON.parse_string(pkt.get_string_from_utf8())
		if not (parsed is Dictionary) or str(parsed.get("app", "")) != PH.LAN_APP or str(parsed.get("q", "")) != "status":
			continue
		var info := _game_info()
		info.erase("id")
		info["nonce"] = int(parsed.get("nonce", 0))
		var data := JSON.stringify(info).to_utf8_buffer()
		if data.size() > pkt.size():
			continue
		_status_seen[ip] = now
		_status_window_count += 1
		_status_server.set_dest_address(ip, from_port)
		_status_server.put_packet(data)


## The main menu calls this while it is up (and official_probe_stop() when a game starts).
func official_probe_start() -> void:
	if _official_probe != null:
		return
	var udp := PacketPeerUDP.new()
	if udp.bind(0) != OK: # any free local port
		official = {"state": "unknown"}
		return
	var t := official_target()
	udp.set_dest_address(str(t[0]), int(t[2]))
	_official_probe = udp
	_official_timer = 0.0
	_official_started_ms = Time.get_ticks_msec()
	_official_last_reply_ms = -1
	official = {"state": "checking"}


func official_probe_stop() -> void:
	if _official_probe != null:
		_official_probe.close()
		_official_probe = null


func _poll_official(delta: float) -> void:
	var now := Time.get_ticks_msec()
	_official_timer -= delta
	if _official_timer <= 0.0:
		_official_timer = PH.STATUS_QUERY_INTERVAL
		_official_nonce = randi() % 1000000000 + 1
		_official_sent_ms = now
		var q := JSON.stringify({"app": PH.LAN_APP, "q": "status", "nonce": _official_nonce})
		q += " ".repeat(maxi(0, PH.STATUS_PACKET_MIN - q.length())) # JSON allows trailing spaces
		_official_probe.put_packet(q.to_utf8_buffer())
	while _official_probe != null and _official_probe.get_available_packet_count() > 0:
		var parsed: Variant = JSON.parse_string(_official_probe.get_packet().get_string_from_utf8())
		if not (parsed is Dictionary) or str(parsed.get("app", "")) != PH.LAN_APP:
			continue
		var d: Dictionary = parsed
		var info := {
			"state": "online",
			"name": str(d.get("name", "")).substr(0, 24),
			"map": str(d.get("map", "")).substr(0, 40),
			"players": clampi(int(d.get("players", 0)), 0, 999),
			"max": clampi(int(d.get("max", PH.MAX_PLAYERS)), 1, 999),
			"phase": str(d.get("phase", "")).substr(0, 24),
			"mode": str(d.get("mode", PH.MODE_NAMES[0])).substr(0, 24),
			"version": str(d.get("version", "")).substr(0, 24),
			"ms": (now - _official_sent_ms) if int(d.get("nonce", -1)) == _official_nonce \
				else int(official.get("ms", -1)),
		}
		official = info
		_official_last_reply_ms = now
	var since := now - (_official_last_reply_ms if _official_last_reply_ms >= 0 else _official_started_ms)
	if since > int(PH.STATUS_OFFLINE_AFTER * 1000.0) and str(official.get("state", "")) != "offline":
		official = {"state": "offline"}
	var st := str(official.get("state", ""))
	if st != _official_logged and st != "checking":
		_official_logged = st
		var t := official_target()
		if st == "online":
			print("[PH] official server %s:%d: online - %s - %s - %d/%d - %s - v%s - %d ms" % [t[0], t[1],
				official["name"], official["map"], official["players"], official["max"], official["phase"],
				official["version"], official["ms"]])
		else:
			print("[PH] official server %s:%d: not answering" % [t[0], t[1]])


## Shown when the official server cannot be reached: it restarts by itself now and then.
func official_down_text(lost := false) -> String:
	return ("Lost the official server. " if lost else "The official server is not answering right now. ") + \
		"It restarts by itself now and then (it takes about 15 s) - try again in a few seconds."


func player_name(id: int) -> String:
	if players.has(id):
		return str(players[id]["name"])
	return "Player%d" % id


static func clean_name(raw: String, id: int) -> String:
	var n := raw.strip_edges().substr(0, 16)
	if n.is_empty():
		n = "Player%d" % (id % 1000)
	return n


## This build's version (application/config/version); --fake-version=X pretends otherwise (smoke V).
func game_version() -> String:
	if args.has("fake-version"):
		return str(args["fake-version"])
	return str(ProjectSettings.get_setting("application/config/version", ""))


## Is version `a` ("1.26.0") newer than `b`?
func newer(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false


func _on_connected() -> void:
	join_elapsed = -1.0
	print("[PH] connected, my id is %d" % multiplayer.get_unique_id())
	_register.rpc_id(1, local_name, game_version())


func _on_connection_failed() -> void:
	if joining_official:
		_fail_join(official_down_text())
		return
	_fail_join("Could not connect to %s.\nCheck the address and port, and that the host is running." % join_target)


func _fail_join(text: String) -> void:
	leave()
	if args.has("practice-bot"): # a bot that can't reach its host has nothing to do
		print("[PH] could not reach the host - bot quitting")
		Sfx.quit_clean(get_tree())
		return
	if args.has("quit-on-disconnect"): # test hook
		print("[PH] %s - quitting" % text.replace("\n", " "))
		Sfx.quit_clean(get_tree())
		return
	connection_failed.emit(text)


## Server: a peer's round trip in ms as ENet measures it (0 for this process's own player). The server
## measures it itself, so a client cannot claim a bigger ping than it has.
func peer_rtt_ms(id: int) -> int:
	if id == multiplayer.get_unique_id():
		return 0
	var mp := multiplayer.multiplayer_peer as NetPeer
	return 0 if mp == null else mp.ping(id)


## Server: every client's round trip time, so clients see everyone's ping on the scoreboard
## (before 1.15.0 a client saw only its own link to the host; other rows showed "-").
func _broadcast_pings() -> void:
	var mp := multiplayer.multiplayer_peer as NetPeer
	if mp == null:
		return
	var table := {}
	for id: int in multiplayer.get_peers():
		if mp.link(id):
			table[id] = mp.ping(id)
	pings = table
	if not table.is_empty():
		_wire_pings.rpc(table)


## We lost the server - or we are the server and lost our own socket: NetPeer gives up once nothing has worked for
## ten seconds (until 1.25.0 a single failed send or receive was the end of the game).
func _on_server_disconnected() -> void:
	lost_hosting = host_port > 0
	if args.has("quit-on-disconnect"): # test hook: clients end when the server does
		print("[PH] server gone - quitting")
		leave() # drop the dead peer first, or nodes log errors asking it for ids this frame
		get_tree().paused = true # (offline, a client is its own server: the game would go on by itself)
		Sfx.quit_clean(get_tree())
		return
	leave()
	server_disconnected.emit()


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and players.has(id):
		print("[PH] %s left" % player_name(id))
		players.erase(id)
		# Deferred, and only to peers still connected: when several players quit at once,
		# sending to one that is mid-disconnect logs an ENet error.
		_send_roster_to_connected.call_deferred()
		roster_changed.emit()


func _send_roster_to_connected() -> void:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		return
	var connected := multiplayer.get_peers()
	for id: int in players.keys():
		if id in connected:
			_set_roster.rpc_id(id, players)


## Client -> server, the first thing a client sends. Keep this signature: older builds call it with
## just the name, so `version` defaults to "" and they get the mismatch message too.
@rpc("any_peer", "reliable")
func _register(requested_name: String, version: String = "") -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var mine := game_version()
	if version != mine: # different builds desync (map data, prop ids and RPCs must match exactly)
		print("[PH] refused %s: version %s, this server runs %s" % [clean_name(requested_name, id),
			version if not version.is_empty() else "(older than 1.14.0)", mine])
		_version_mismatch.rpc_id(id, mine)
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if multiplayer.multiplayer_peer != null and id in multiplayer.get_peers():
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	var n := clean_name(requested_name, id)
	# Practice bots always run on the server's own PC. Anybody else with a bot's name loses the "Bot": bots cannot
	# be voted out or muted, so it would be a place to hide.
	if BotLauncher.is_bot_name(n) and not address_of(id) in ["127.0.0.1", "::1", "0:0:0:0:0:0:0:1", ""]:
		n = n.substr(4)
	var no: String = str(door.call(id, n)) if door.is_valid() else ""
	if not no.is_empty():
		print("[PH] refused %s: kicked before" % n)
		remove(id, no)
		return
	var taken := players.values().map(func(p: Dictionary) -> String: return str(p["name"]))
	var base := n
	var k := 2
	while n in taken: # names must be unique (scores and hunter turns are kept by name)
		n = "%s%d" % [base.substr(0, 14), k]
		k += 1
	players[id] = {"name": n}
	print("[PH] %s joined (id %d)" % [players[id]["name"], id])
	_set_roster.rpc(players)
	roster_changed.emit()


@rpc("authority", "reliable")
func _set_roster(roster: Dictionary) -> void:
	players = roster
	roster_changed.emit()


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			continue
		var kv := a.substr(2).split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else true


func _register_inputs() -> void:
	_key("move_forward", [KEY_W, KEY_UP])
	_key("move_back", [KEY_S, KEY_DOWN])
	_key("move_left", [KEY_A, KEY_LEFT])
	_key("move_right", [KEY_D, KEY_RIGHT])
	_key("jump", [KEY_SPACE])
	_key("sprint", [KEY_SHIFT])
	_key("use", [KEY_E])
	_key("lock_rotation", [KEY_R])
	_key("scanner", [KEY_Q])
	_key("grenade", [KEY_G])
	_key("smoke", [KEY_H])
	_key("flashbang", [KEY_J])
	_key("drop_bomb", [KEY_K])
	_key("weapon_1", [KEY_1])
	_key("weapon_2", [KEY_2])
	_key("weapon_3", [KEY_3])
	_key("weapon_4", [KEY_4])
	_key("weapon_5", [KEY_5])
	_key("weapon_6", [KEY_6])
	_key("weapon_7", [KEY_7])
	_key("weapon_8", [KEY_8])
	_key("weapon_9", [KEY_9])
	_key("weapon_10", [KEY_0])
	_key("buy", [KEY_Z])
	_key("clone", [KEY_F])
	_key("taunt", [KEY_T])
	_key("throw_voice", [KEY_X])
	_key("voice", [KEY_B])
	_key("unstuck", [KEY_U])
	_key("freeze", [KEY_C])
	_key("crouch", [KEY_CTRL])
	_key("flashlight", [KEY_L])
	_key("free_cam", [KEY_V])
	_key("toggle_hud", [KEY_F1])
	_key("vote_yes", [KEY_F2])
	_key("vote_no", [KEY_F3])
	_key("start_round", [KEY_ENTER, KEY_KP_ENTER])
	_key("scoreboard", [KEY_TAB])
	_key("leave", [KEY_F10])
	_key("chat", [KEY_Y])
	if not InputMap.has_action("spectate_prev"):
		InputMap.add_action("spectate_prev")
		var rmb := InputEventMouseButton.new()
		rmb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("spectate_prev", rmb)
	if not InputMap.has_action("ping"): # (1.32.0) the middle mouse button
		InputMap.add_action("ping")
		var mmb := InputEventMouseButton.new()
		mmb.button_index = MOUSE_BUTTON_MIDDLE
		InputMap.action_add_event("ping", mmb)
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("shoot", mb)
	# Snapshot the defaults, then apply any key bindings saved in the settings.
	for action in REBIND_ACTIONS:
		_default_events[action] = InputMap.action_get_events(action).duplicate()
	if Settings.bindings is Dictionary:
		for action in Settings.bindings:
			if REBIND_ACTIONS.has(action) and int(Settings.bindings[action]) != 0:
				_bind_key(str(action), int(Settings.bindings[action]))
	# Test hook: --bind=action:code[,action:code] (code as saved: keycode, or -button).
	for pair in str(args.get("bind", "")).split(",", false):
		var kv := pair.split(":")
		if kv.size() == 2 and REBIND_ACTIONS.has(kv[0]) and int(kv[1]) != 0:
			_bind_key(kv[0], int(kv[1]))
			print("[PH] bind: %s -> %s" % [kv[0], key_text(kv[0])])


func set_binding(action: String, key: int) -> void:
	if not REBIND_ACTIONS.has(action) or key == 0:
		return
	Settings.bindings[action] = key
	_bind_key(action, key)


func reset_bindings() -> void:
	Settings.bindings.clear()
	for action in _default_events:
		InputMap.action_erase_events(action)
		for ev in _default_events[action]:
			InputMap.action_add_event(action, ev)


func key_text(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string((ev as InputEventKey).physical_keycode)
		if ev is InputEventMouseButton:
			return mouse_text((ev as InputEventMouseButton).button_index)
	return "-"


## The four keys one walks with, for a message.
func move_keys() -> String:
	return "/".join(["move_forward", "move_left", "move_back", "move_right"].map(key_text))


## Short names for mouse buttons, matching the wording used in the help ("Right click").
func mouse_text(button: int) -> String:
	match button:
		MOUSE_BUTTON_LEFT: return "Left click"
		MOUSE_BUTTON_RIGHT: return "Right click"
		MOUSE_BUTTON_MIDDLE: return "Middle click"
		MOUSE_BUTTON_WHEEL_UP: return "Wheel up"
		MOUSE_BUTTON_WHEEL_DOWN: return "Wheel down"
		MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
		MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
	return "Mouse %d" % button


func action_label(action: String) -> String:
	return str(ACTION_LABELS.get(action, action.capitalize()))


func _bind_key(action: String, key: int) -> void:
	InputMap.action_erase_events(action)
	if key < 0:
		var mb := InputEventMouseButton.new()
		mb.button_index = -key as MouseButton
		InputMap.action_add_event(action, mb)
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


func _key(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


## Server -> a client whose build differs: say which version the host runs, then leave.
## (Declared last so the RPCs above keep their ids for older builds.)
@rpc("authority", "reliable")
func _version_mismatch(server_version: String) -> void:
	var text := "Version mismatch: the host runs %s, this game is %s. Use the same build." % [server_version, game_version()]
	print("[PH] %s" % text)
	leave()
	if args.has("quit-on-disconnect") or args.has("practice-bot"):
		Sfx.quit_clean(get_tree())
		return
	connection_failed.emit(("The host has a newer version (%s, yours is %s). Get the new one to join." if newer(server_version, game_version())
			else "The host still has version %s, yours is %s. The host needs the new one first.") % [server_version, game_version()])


## Server: show somebody out, with the reason.
func remove(id: int, reason: String) -> void:
	if not multiplayer.is_server() or id == 1 or not (id in multiplayer.get_peers()):
		return
	_you_are_out.rpc_id(id, reason)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if multiplayer.multiplayer_peer != null and id in multiplayer.get_peers():
			multiplayer.multiplayer_peer.disconnect_peer(id))


func address_of(id: int) -> String:
	var peer := multiplayer.multiplayer_peer
	return (peer as NetPeer).address_of(id) if peer is NetPeer else ""


@rpc("authority", "reliable")
func _you_are_out(reason: String) -> void:
	print("[PH] out: %s" % reason)
	leave()
	if args.has("quit-on-disconnect") or args.has("practice-bot"):
		Sfx.quit_clean(get_tree())
		return
	connection_failed.emit(reason)


## Server -> clients: the ping table. Declared after _version_mismatch and named to sort after
## it, so the mismatch message keeps its RPC id for older builds whichever way ids are assigned.
@rpc("authority", "unreliable")
func _wire_pings(table: Dictionary) -> void:
	pings = table
