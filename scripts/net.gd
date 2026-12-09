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

# Actions the player can rebind in the Esc controls panel, with menu labels.
const REBIND_ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint",
	"use", "lock_rotation", "scanner", "grenade", "clone", "taunt", "unstuck", "freeze", "crouch",
	"flashlight", "chat", "scoreboard", "free_cam", "toggle_hud", "leave"]
const ACTION_LABELS := {
	"move_forward": "Move forward", "move_back": "Move back", "move_left": "Move left",
	"move_right": "Move right", "jump": "Jump", "sprint": "Sprint", "use": "Disguise / use",
	"lock_rotation": "Lock rotation / reload", "scanner": "Hunter scanner", "grenade": "Grenade",
	"clone": "Decoy clone", "taunt": "Taunt", "unstuck": "Unstuck", "freeze": "Freeze in place (prop)",
	"crouch": "Crouch (hunter)", "flashlight": "Flashlight (night)", "chat": "Chat",
	"scoreboard": "Scoreboard", "free_cam": "Free camera (spectator)", "toggle_hud": "Toggle HUD",
	"leave": "Leave game",
}


func _ready() -> void:
	_parse_args()
	_register_inputs()
	if args.has("name"):
		local_name = clean_name(str(args["name"]), 0)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host(port: int, as_dedicated := false) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, PH.MAX_PLAYERS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	dedicated = as_dedicated
	players = {} if dedicated else {1: {"name": local_name}}
	if dedicated:
		print("[PH] dedicated server on port %d" % port)
	else:
		print("[PH] hosting on port %d as %s" % [port, local_name])
	roster_changed.emit()
	return OK


func join(address: String, port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	print("[PH] joining %s:%d as %s" % [address, port, local_name])
	return OK


func leave() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players = {}
	dedicated = false
	roster_changed.emit()


func is_online() -> bool:
	return not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func player_name(id: int) -> String:
	if players.has(id):
		return str(players[id]["name"])
	return "Player%d" % id


static func clean_name(raw: String, id: int) -> String:
	var n := raw.strip_edges().substr(0, 16)
	if n.is_empty():
		n = "Player%d" % (id % 1000)
	return n


func _on_connected() -> void:
	print("[PH] connected, my id is %d" % multiplayer.get_unique_id())
	_register.rpc_id(1, local_name)


func _on_connection_failed() -> void:
	leave()
	connection_failed.emit("Could not connect to the host.")


func _on_server_disconnected() -> void:
	if args.has("quit-on-disconnect"): # test hook: clients end when the server does
		print("[PH] server gone - quitting")
		leave() # drop the dead peer first, or nodes log errors asking it for ids this frame
		get_tree().quit()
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


@rpc("any_peer", "reliable")
func _register(requested_name: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var n := clean_name(requested_name, id)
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
	_key("weapon_1", [KEY_1])
	_key("weapon_2", [KEY_2])
	_key("weapon_3", [KEY_3])
	_key("weapon_4", [KEY_4])
	_key("weapon_5", [KEY_5])
	_key("weapon_6", [KEY_6])
	_key("clone", [KEY_F])
	_key("taunt", [KEY_T])
	_key("unstuck", [KEY_U])
	_key("freeze", [KEY_C])
	_key("crouch", [KEY_CTRL])
	_key("flashlight", [KEY_L])
	_key("free_cam", [KEY_V])
	_key("toggle_hud", [KEY_F1])
	_key("start_round", [KEY_ENTER, KEY_KP_ENTER])
	_key("scoreboard", [KEY_TAB])
	_key("leave", [KEY_F10])
	_key("chat", [KEY_Y])
	if not InputMap.has_action("spectate_prev"):
		InputMap.add_action("spectate_prev")
		var rmb := InputEventMouseButton.new()
		rmb.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("spectate_prev", rmb)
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
			if REBIND_ACTIONS.has(action) and int(Settings.bindings[action]) > 0:
				_bind_key(str(action), int(Settings.bindings[action]))


func set_binding(action: String, key: int) -> void:
	if not REBIND_ACTIONS.has(action) or key <= 0:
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
	return "-"


func action_label(action: String) -> String:
	return str(ACTION_LABELS.get(action, action.capitalize()))


func _bind_key(action: String, key: int) -> void:
	InputMap.action_erase_events(action)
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
