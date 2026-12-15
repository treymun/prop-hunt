class_name MatchHost
extends Node
## Who may change the match settings on a dedicated server (1.24.0): the first person who joined, and
## when they leave whoever has been there longest, next to anybody logged in with /login. A child of the
## game on every peer; the server decides, `game.lobby_host` (synced) says who it is.
##
## What the first player changes lasts while people are on: it is never written to the server's own
## settings file, and when the last one leaves everything goes back to how the server was set up.

signal changed # on this screen: who runs the match, or what we may change, is different now

## What the first player may change: key (as in game.set_match_setting) -> the game's variable, the saved
## setting behind it, the kind of value and its range. The welcome message and bots stay with the admin.
const KEYS := {
	"map": {"var": "map_id", "saved": "host_map", "type": TYPE_INT, "lo": 0, "hi": 1000}, # (clamped to the maps there are)
	"mode": {"var": "mode", "saved": "host_mode", "type": TYPE_INT, "lo": 0, "hi": 5},
	"rules": {"var": "own_rules", "saved": "host_rules", "type": TYPE_DICTIONARY}, # (never as a whole from a client: one at a time, see change)
	"hide_time": {"var": "hide_time", "saved": "host_hide_time", "type": TYPE_FLOAT, "lo": 5.0, "hi": 900.0},
	"hunt_time": {"var": "hunt_time", "saved": "host_hunt_time", "type": TYPE_FLOAT, "lo": 30.0, "hi": 900.0},
	"hunt_auto": {"var": "hunt_auto", "saved": "host_hunt_auto", "type": TYPE_BOOL},
	"players_per_hunter": {"var": "players_per_hunter", "saved": "host_players_per_hunter", "type": TYPE_INT, "lo": 2, "hi": 10},
	"match_rounds": {"var": "match_rounds", "saved": "host_match_rounds", "type": TYPE_INT, "lo": 1, "hi": 20},
	"laststand": {"var": "last_stand_on", "saved": "host_last_stand", "type": TYPE_BOOL},
	"found_join": {"var": "found_join", "saved": "host_found_join", "type": TYPE_BOOL},
	"infection": {"var": "infection", "saved": "host_infection", "type": TYPE_BOOL},
	"night": {"var": "night", "saved": "host_night", "type": TYPE_BOOL},
	"low_gravity": {"var": "low_gravity", "saved": "host_low_gravity", "type": TYPE_BOOL},
	"weather": {"var": "weather", "saved": "host_weather", "type": TYPE_INT, "lo": 0, "hi": 2},
	"sky_auto": {"var": "sky_auto", "saved": "host_sky_auto", "type": TYPE_BOOL}, # (1.32.0)
}
const COMMANDS := ["start", "map", "mode", "hide", "hunt", "ratio", "rounds", "foundjoin", "infection", "laststand", "night",
	"gravity", "weather", "rule", "rules", "help"] # chat commands the first player may use
const REBUILD_WAIT_MS := 2000 # a map or night change rebuilds the map for everybody: at most one in this time

var game: Node
var admin_here := false # this client logged in with /login
var _own := {} # server: key -> the value the server itself was set up with
var _last_rebuild_ms := -100000


## Server, at the start: how this server is set up.
func learn_own() -> void:
	for key: String in KEYS:
		_own[key] = game.get(KEYS[key]["var"])


## Server: the owner or an admin changed this one, so it is what the server goes back to.
func learn(key: String) -> void:
	if key == "standard" or not MatchRules.split(key).is_empty():
		key = "rules"
	if not _own.is_empty() and KEYS.has(key):
		_own[key] = game.get(KEYS[key]["var"])
		if key == "hunt_time": # (picking a time turns the automatic one off)
			_own["hunt_auto"] = game.hunt_auto


## Server: may this player change match settings and start rounds?
func runs(peer: int) -> bool:
	return game.is_admin(peer) or (game.dedicated and peer != 0 and peer == game.lobby_host)


## This screen: may we change the match settings?
func mine() -> bool:
	if game == null or not Net.is_online():
		return false
	return multiplayer.is_server() or admin_here or game.lobby_host == multiplayer.get_unique_id()


## This screen: may we use what only the host or an admin has (bots, the welcome message)?
func mine_all() -> bool:
	return mine() and (multiplayer.is_server() or admin_here)


## Server: somebody came or went.
func roster_changed() -> void:
	if not multiplayer.is_server() or not game.dedicated or Net.args.has("no-lobby-host"):
		return
	var old: Node = game.get_player(game.lobby_host)
	if Net.players.has(game.lobby_host) and (old == null or not old.away):
		return
	var next := 0
	for id: int in Net.players: # (in the order they joined)
		var p: Node = game.get_player(id)
		if id != 1 and not BotLauncher.is_bot_name(Net.player_name(id)) and (p == null or not p.away):
			next = id
			break
	if next == 0 and Net.players.has(game.lobby_host): # everyone is away
		return
	var was: int = game.lobby_host
	game.lobby_host = next
	if next != 0:
		print("[PH] %s runs the match now (%s)" % [Net.player_name(next), "first in" if was == 0 else "next in line"])
		game._feed_others(next, "%s can change the match settings" % Net.player_name(next))
	elif was != 0:
		_back_to_own()


## Server: nobody is left, so the next group finds the server the way its owner set it up.
func _back_to_own() -> void:
	var n := 0
	for key: String in KEYS:
		if key == "map": # (the maps rotate anyway)
			continue
		if game.get(KEYS[key]["var"]) != _own.get(key) or key == "night":
			n += 0 if key == "night" and game.night == _own[key] else 1
			game.set_match_setting(key, _own[key], true)
	print("[PH] everyone left: match settings back to the server's own (%d changed)" % n)


## Server: `peer` wants to change a setting. Everything from a client is checked here.
func change(peer: int, key: String, value: Variant) -> void:
	if not multiplayer.is_server() or not runs(peer):
		return
	var guest: bool = not game.is_admin(peer)
	var rule := MatchRules.split(key)
	if key == "rules":
		return
	elif not rule.is_empty():
		value = MatchRules.checked(MatchRules.find(rule[0], rule[1]), value)
		if value == null:
			return
	elif key == "standard": # a mode back to the rules it comes with
		if not value is int:
			return
		value = clampi(value, 0, PH.MODE_NAMES.size() - 1)
	elif KEYS.has(key):
		value = _checked(key, value)
		if value == null:
			return
	elif guest:
		return
	if guest and (key == "map" or key == "night"):
		var now := Time.get_ticks_msec()
		if now - _last_rebuild_ms < REBUILD_WAIT_MS:
			game._chat_reply(peer, "The map is still being built - try again in a moment.")
			return
		_last_rebuild_ms = now
	print("[PH] %s set %s to %s" % [Net.player_name(peer), key, str(value)])
	game.set_match_setting(key, value, guest)


## A value as the game may use it, or null when it is no such thing.
static func _checked(key: String, value: Variant) -> Variant:
	if not (value is bool or value is int or value is float) or (value is float and not is_finite(value)):
		return null
	var k: Dictionary = KEYS[key]
	match int(k["type"]):
		TYPE_BOOL:
			return bool(value)
		TYPE_INT:
			return clampi(int(value), int(k["lo"]), int(k["hi"]))
	return clampf(float(value), float(k["lo"]), float(k["hi"]))


## The menu on any screen: change a setting (the server has the last word).
func ask(key: String, value: Variant) -> void:
	if multiplayer.is_server():
		game.set_match_setting(key, value)
	elif mine():
		_ask.rpc_id(1, key, value)


@rpc("any_peer", "reliable")
func _ask(key: String, value: Variant) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if not runs(peer):
		print("[PH] setting refused for %s: %s (does not run the match)" % [Net.player_name(peer), key.substr(0, 24)])
		return
	if key == "motd" and game.is_admin(peer) and value is String:
		game.set_match_setting("motd", value)
		return
	change(peer, key, value)


## Server -> somebody who just logged in with /login: the Match tab is theirs too.
@rpc("authority", "reliable")
func _you_are_admin() -> void:
	admin_here = true
	changed.emit()


## Every peer: game.lobby_host is somebody else now.
func on_changed() -> void:
	changed.emit()
	if not multiplayer.is_server() and game.lobby_host == multiplayer.get_unique_id():
		print("[PH] %s: we run the match now" % Net.local_name)
		if not game.gunning(): # (it would lie across the countdown of a fight; the chat line below says the same)
			game.notice("You run this match: Esc > Match changes the map, times and modes." + (
				" %s when you are ready, once more to start at once." % Net.key_text("start_round") if game.phase == PH.Phase.LOBBY else ""))
		if game.hud:
			game.hud.add_chat("server", "You can change the match settings: Esc > Match, or /help in chat.")
