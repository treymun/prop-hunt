class_name LobbyDesk
extends Node
## Between the rounds (1.29.0): who is ready, whose map is still being built, when the next round starts and who hunts
## in it. A child of the game on every peer. The server counts and decides; `board` (synced along with the phase) tells
## every screen, LobbyBoard draws it.
##
## A new map: the server tells everybody first, waits until they have heard it (`word_is_out`) and only then builds its
## own, so all PCs build at the same time. Each one says when its map is there (`built`); until then it is "loading".

enum Why { WAIT, COUNT, READY, HOLD, MAPS, FEW, BUILD } # what the countdown is doing, for the line at the bottom
enum Press { READY, BACK, START }

const READY_HOLD_AT := 1.5 # everybody is ready: the 3 s run on while maps load and wait here for the last one
const ECHO := 1.5

var game: Node
var board := {"why": Why.WAIT, "ready": [], "loading": [], "hunters": []}: # (a new one each time, or it is not sent)
	set(v):
		board = v
		if _echo >= 0 and is_inside_tree() and (multiplayer.get_unique_id() in (v["ready"] as Array)) == (_echo == 1):
			_echo = -1

# --- this screen
var _echo := -1 # our own press, until the server's word comes back: 1 = ready, 0 = not
var _echo_left := 0.0 # ...or until the server has had this long to answer
var _menu_said := false
var _test_t := 0.0 # --bot-ready
var _test_n := 0

# --- server
var _pressed := {} # peer -> true: ready
var _has_map := {} # peer -> [map, night] it has built
var _knows := {} # peer -> [map, night] it was told
var _loads_since := {} # peer -> msec
var _menus := {} # peer -> true: has the Match menu open
var _left := -1.0 # s of the countdown, -1 = it does not run
var _ready_left := -1.0 # s of the short one, while everybody is ready
var _counted := 0 # players in when the countdown last ticked
var _hold_left := 0.0
var _wait_left := 0.0 # s that this countdown may still stand still for PCs that load, however many join
var _held := false
var _fresh := false # our map has just been built
var _start_now := false
var _hunters: Array = [] # peers: who hunts in the next round
var _hunted: Array = [] # ...and who did in the last one
var _lots := {} # peer -> the lot drawn for this lobby
var _picked_for: Array = []


# ------------------------------------------------------------------ this screen

## The start key: ready, not ready after all, or (who runs the match, once ready) start at once.
func press() -> void:
	if not _asks():
		return
	var lobby: bool = game.phase == PH.Phase.LOBBY
	var what := Press.READY
	if is_ready(multiplayer.get_unique_id()):
		if not lobby and game.moments != null and not game.moments.show_vote():
			return # (during the play of the round the tick is not on the screen yet: nobody takes back what they cannot see)
		what = Press.START if lobby and game.match_host.mine() else Press.BACK
	if what != Press.START:
		_echo = 1 if what == Press.READY else 0
		_echo_left = ECHO
	Sfx.play_ui(self, "vote", -6.0)
	_press.rpc_id(1, what)


## Is "ready" a question right now? (Not while a round is played.)
func _asks() -> bool:
	return game.phase == PH.Phase.LOBBY or game.phase == PH.Phase.ROUND_OVER or game.phase == PH.Phase.MATCH_OVER


func is_ready(id: int) -> bool:
	if id == multiplayer.get_unique_id() and _echo >= 0:
		return _echo == 1
	return id in (board["ready"] as Array)


func is_loading(id: int) -> bool:
	if id == multiplayer.get_unique_id():
		return not game.map_is_built()
	if board["why"] == Why.BUILD: # the server says nothing while it builds: it is all we know not to be done
		return id == 1
	return id in (board["loading"] as Array)


## Players who are here and not ready, without ourselves.
func missing() -> Array:
	return game.all_players().filter(func(p: Node) -> bool:
		return not p.away and p.peer_id != multiplayer.get_unique_id() and not is_ready(p.peer_id))


func hunts_next(id: int) -> bool:
	return id in (board["hunters"] as Array)


## [ready, players who are here]: nobody who is away.
func count() -> Array:
	var yes := 0
	var all := 0
	for p in game.all_players():
		if p.away:
			continue
		all += 1
		yes += 1 if is_ready(p.peer_id) else 0
	return [yes, all]


## The Match page of the Esc menu is open on this screen (or not any more).
func menu_open(on: bool) -> void:
	if on == _menu_said or not Net.is_online():
		return
	_menu_said = on
	_menu.rpc_id(1, on)


func _process(delta: float) -> void:
	if _echo >= 0:
		if board["why"] != Why.BUILD: # (a server that builds its map cannot answer: our word stands until it can)
			_echo_left -= delta
		if _echo_left <= 0.0 or not _asks():
			_echo = -1
	if Net.args.has("bot-ready") and game.local_player() != null:
		_test_press(delta)


## Test hook: --bot-ready presses the key whenever we are not ready yet; --bot-ready=1,4 presses it 1 s and 4 s after
## our first map is there, whatever it does then, and goes on like --bot-ready once the first round is over;
## --bot-ready=map presses it once in every lobby, 1 s after our map is there.
func _test_press(delta: float) -> void:
	if str(Net.args["bot-ready"]) == "map":
		_test_t = _test_t + delta if game.phase == PH.Phase.LOBBY and game.map_is_built() else 0.0
		if _test_t >= 1.0 and _test_t - delta < 1.0:
			press()
		return
	var over: bool = game.phase == PH.Phase.ROUND_OVER or game.phase == PH.Phase.MATCH_OVER
	if not over and (game.phase != PH.Phase.LOBBY or not game.map_is_built()):
		return
	_test_t += delta
	if over or Net.args["bot-ready"] is bool:
		Net.args["bot-ready"] = true
		if _test_t >= 0.5 and not multiplayer.get_unique_id() in (board["ready"] as Array):
			_test_t = 0.0
			_press.rpc_id(1, Press.READY)
		return
	var times := str(Net.args["bot-ready"]).split(",", false)
	if _test_n < times.size() and _test_t >= float(times[_test_n]):
		_test_n += 1
		press()


# ------------------------------------------------------------------ the map

## Every peer, after a build: our map is there.
func built() -> void:
	if multiplayer.is_server():
		_note_map(1)
		_loads_since.clear() # (they get their time from now on)
		_fresh = true
	elif Net.is_online():
		_built.rpc_id(1, game.map_id, game.night)


## A client heard which map is next and starts to build it.
func heard() -> void:
	if not multiplayer.is_server() and Net.is_online():
		_heard.rpc_id(1, game.map_id, game.night)


## Server, in the lobby: another map. Told along with the map, or the screens would not know that we fall silent.
func building() -> void:
	if multiplayer.is_server() and game.phase == PH.Phase.LOBBY:
		_tell(Why.BUILD)


@rpc("any_peer", "reliable")
func _heard(map: int, night: bool) -> void:
	if multiplayer.is_server():
		_knows[multiplayer.get_remote_sender_id()] = [map, night]


@rpc("any_peer", "reliable")
func _built(map: int, night: bool) -> void:
	if multiplayer.is_server():
		_knows[multiplayer.get_remote_sender_id()] = [map, night]
		_has_map[multiplayer.get_remote_sender_id()] = [map, night]


func _note_map(id: int) -> void:
	_has_map[id] = [game.map_id, game.night]


## Server, `waited` s after it changed the map: may it build its own now? (It says nothing while it does.) A PC in the
## middle of the build before this one cannot answer and is not waited for.
func word_is_out(waited: float) -> bool:
	if waited < PH.LOBBY_WORD_WAIT:
		for id in multiplayer.get_peers():
			if _has_map.has(id) and _has_map[id] == _knows.get(id) and _knows[id] != [game.map_id, game.night]:
				return false
	var peer := multiplayer.multiplayer_peer as NetPeer
	if peer != null and peer.host != null:
		peer.host.flush()
	return true


# ------------------------------------------------------------------ server: the lobby

func _bot(p: Node) -> bool:
	return BotLauncher.is_bot_name(p.display_name)


func _is_set(p: Node) -> bool:
	return _pressed.has(p.peer_id) or _bot(p)


## Seconds this player's map has been building since ours was there, -1 = it is there.
func _loads(p: Node) -> float:
	if _has_map.get(p.peer_id) == [game.map_id, game.night]:
		_loads_since.erase(p.peer_id)
		return -1.0
	if not _loads_since.has(p.peer_id):
		_loads_since[p.peer_id] = Time.get_ticks_msec()
	return (Time.get_ticks_msec() - int(_loads_since[p.peer_id])) / 1000.0


## Server: back in the lobby (or here for the first time). Who pressed the key on the round-over screen stays ready.
func open() -> void:
	_left = -1.0
	_ready_left = -1.0
	_hold_left = PH.LOBBY_HOLD
	_wait_left = PH.LOBBY_LOAD_WAIT
	_start_now = false
	_lots.clear()
	_hunters = []
	_picked_for = []
	_tell(Why.BUILD if not game.map_is_built() else Why.WAIT)


## Server: a round begins.
func close() -> void:
	_pressed.clear()
	_left = -1.0
	_ready_left = -1.0
	_start_now = false
	_hunted = _hunters
	_hunters = []
	_tell(Why.WAIT)


func forget(id: int) -> void:
	for d: Dictionary in [_pressed, _has_map, _knows, _loads_since, _menus, _lots]:
		d.erase(id)


## Server: who went away is not ready any more.
func went_away(id: int) -> void:
	_pressed.erase(id)
	_menus.erase(id)


## Server: start the round as soon as the map is there.
func start_now() -> void:
	_start_now = true


## Server, every frame in the lobby. Two clocks run side by side and the first one to end starts the round: the
## countdown of a server that starts by itself (--autostart), and the short one while everybody is ready. Both wait
## while the Match menu is open and, not for ever, for PCs that are still building the map.
func tick(delta: float) -> void:
	game.time_left = 0.0
	var here: Array = game.all_players().filter(game.rules.here)
	var enough: bool = here.size() >= game.least() or game._allow_solo
	if enough:
		pick(here)
	else:
		_hunters = []
		_picked_for = []
	if not game.map_is_built() or not game.map_settled():
		_tell(Why.BUILD)
		return
	var load := -1.0 # the freshest one still loading
	var loading := 0
	for p in here:
		var t := _loads(p)
		if t >= 0.0:
			loading += 1
			load = t if load < 0.0 else minf(load, t)
	var held := _hold_left > 0.0 and _menus.keys().any(func(id: int) -> bool: return game.match_host.runs(id))
	if _fresh:
		_fresh = false
		print("[PH] our map is there, %d of %d players had theirs before us" % [here.size() - loading, here.size()])
	var waits := loading > 0 and load < PH.LOBBY_LOAD_WAIT and _wait_left > 0.0
	var counts := _tick_count(here.size(), held, waits, delta)
	var slow := loading > 0 and load < PH.LOBBY_READY_WAIT and _wait_left > 0.0
	var short := _tick_ready(here, enough, held, slow, delta)
	held = held and (counts or short) # (nothing counts down: nothing to hold, and the time for it is not used up)
	if held:
		_hold_left -= delta
	if held != _held:
		_held = held
		if held:
			print("[PH] the Match menu is open: the countdown holds")
		elif counts or short:
			print("[PH] the Match menu is closed (or open for too long): the countdown goes on")
	var left := INF # what the screens show
	if counts and _length() >= 3.0:
		left = _left
	if short:
		left = minf(left, _ready_left)
	if left != INF and enough:
		game.time_left = ceilf(left) # (whole seconds: no need to send more than one a second)
	var why := Why.WAIT
	if not enough:
		why = Why.FEW
	elif held:
		why = Why.HOLD
	elif short and (not counts or _ready_left <= _left):
		why = Why.MAPS if slow and _ready_left <= READY_HOLD_AT else Why.READY
	elif counts:
		why = Why.MAPS if waits and _left <= _waits_at() else Why.COUNT
	if why == Why.MAPS:
		_wait_left -= delta
	_tell(why)
	if _start_now or (not held and ((counts and _left <= 0.0) or (short and _ready_left <= 0.0))):
		_start_now = false
		game.time_left = 0.0
		game.start_round()
		if game.phase == PH.Phase.LOBBY: # refused (too few players): try again after a fresh count
			_left = -1.0
			_ready_left = -1.0


func _length() -> float:
	var own: float = game.lobby_countdown # --lobby-countdown, or a listen host's short wait for its bots
	if own >= 0.0:
		return own
	return PH.LOBBY_COUNTDOWN if game.round_num == 0 else PH.LOBBY_NEXT_COUNTDOWN


## Where the countdown waits for slow PCs: before the first round it runs on meanwhile, down to the last seconds.
func _waits_at() -> float:
	return minf(_length(), PH.LOBBY_READY_COUNTDOWN) if game.round_num == 0 else _length()


## The countdown of a server that starts by itself. Before the first round of a match it starts over whenever somebody
## joins, so a friend joining at the last second is not left out; between rounds a newcomer gives everybody a full
## count again, never more. It goes quickly once the server is full and stops when too few are left.
func _tick_count(n: int, held: bool, waits: bool, delta: float) -> bool:
	if game._autostart <= 0 or n < game._autostart:
		if _left >= 0.0:
			print("[PH] lobby countdown stopped (%d of %d players)" % [n, game._autostart])
		_left = -1.0
		_counted = n
		return false
	var length := _length()
	if _left < 0.0:
		_hold_left = PH.LOBBY_HOLD
		_wait_left = PH.LOBBY_LOAD_WAIT
	if _left < 0.0 or n > _counted:
		_left = length
		if length >= 3.0:
			print("[PH] lobby countdown: %d s (%d players)" % [roundi(length), n])
	_counted = n
	if n >= PH.MAX_PLAYERS and _left > PH.LOBBY_FULL_COUNTDOWN:
		_left = PH.LOBBY_FULL_COUNTDOWN
		print("[PH] lobby full: round starts in %d s" % roundi(_left))
	if not held and not (waits and _left <= _waits_at()):
		_left = maxf(_left - delta, 0.0)
	return true


## The short countdown: runs while everybody who is here is ready. Somebody away never stops it. Somebody whose map is
## still being built is given PH.LOBBY_READY_WAIT (`slow`) and then joins a round that has begun, if there are enough others.
func _tick_ready(here: Array, enough: bool, held: bool, slow: bool, delta: float) -> bool:
	var all := enough and here.any(func(p: Node) -> bool: return _pressed.has(p.peer_id))
	if all:
		all = here.all(func(p: Node) -> bool: return _is_set(p) or _loads(p) >= PH.LOBBY_READY_WAIT) \
			and here.filter(_is_set).size() >= mini(here.size(), game.least()) # (no round for one and somebody who still loads)
	if not all:
		if _ready_left >= 0.0:
			print("[PH] not everybody is ready any more: the short countdown stopped")
		_ready_left = -1.0
		return false
	if _ready_left < 0.0: # somebody alone with their bots waits for nobody
		_ready_left = 0.0 if here.filter(func(p: Node) -> bool: return not _bot(p)).size() == 1 else PH.LOBBY_READY_COUNTDOWN
		print("[PH] everybody is ready (%d players): round starts in %d s" % [here.size(), roundi(_ready_left)])
	if not held and not (slow and _ready_left <= READY_HOLD_AT):
		_ready_left = maxf(_ready_left - delta, 0.0)
	elif slow and _ready_left <= 0.0:
		_ready_left = 0.01
	return true


## Server, on the round-over and the match-over screen: has everybody pressed the key already?
func everybody_ready() -> bool:
	var here: Array = game.all_players().filter(game.rules.here)
	_tell(Why.WAIT)
	return here.any(func(p: Node) -> bool: return _pressed.has(p.peer_id)) and here.all(_is_set)


## Server: who hunts in the next round. Chosen once and shown, so the same people come out of it until somebody joins,
## leaves or goes away (or the number of hunters changes); start_round() uses exactly this.
func pick(here: Array) -> Array:
	var ids: Array = here.map(func(p: Node) -> int: return p.peer_id)
	ids.sort()
	var count: int = game.hunters_for(here.size()) if game.mode == 0 else 0 # (the shooter modes make their sides at the start)
	var key := [ids, count]
	if key == _picked_for:
		return _hunters
	var again := not _picked_for.is_empty()
	_picked_for = key
	var turns: Dictionary = game.hunter_turns(here)
	var who := []
	var first := str(Net.args.get("first-hunter", "")) if game.round_num == 0 else "" # test hook
	var last := str(Net.args.get("duel-last", "")) if game.round_num == 0 else "" # test hook: to be the last prop one must be a prop
	for p in here:
		if not _lots.has(p.peer_id):
			_lots[p.peer_id] = RoundRules.lot(p.peer_id in _hunted, again)
		who.append([p.peer_id, -1 if p.display_name == first else 99 if last != "" and p.display_name == last else int(turns[p.display_name]), _lots[p.peer_id],
			p.display_name == first or game.rules.touched_since(p.peer_id, game.round_began_ms)])
	var was := _hunters
	_hunters = RoundRules.pick_hunters(who, count)
	if again and was == _hunters:
		return _hunters
	print("[PH] next hunters: %s" % (", ".join(_hunters.map(func(id: int) -> String: return Net.player_name(id))) if count > 0 else "nobody"))
	return _hunters


func _tell(why: int) -> void:
	var now := {"why": why, "ready": [], "loading": [], "hunters": _hunters.duplicate()}
	if why == Why.HOLD:
		now["by"] = _menus.keys().filter(func(id: int) -> bool: return game.match_host.runs(id))[0]
	for p in game.all_players():
		if _has_map.get(p.peer_id) != [game.map_id, game.night]:
			(now["loading"] as Array).append(p.peer_id)
		if _is_set(p) and not p.away:
			(now["ready"] as Array).append(p.peer_id)
	if now != board:
		board = now


# ------------------------------------------------------------------ server: what the screens say

@rpc("any_peer", "call_local", "reliable")
func _press(what: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var p: Node = game.get_player(id)
	if p == null:
		return
	game.rules.sign_of_life(id)
	var lobby: bool = game.phase == PH.Phase.LOBBY
	if not _asks(): # (it was on its way when the round began)
		return
	if what == Press.START and lobby and game.match_host.runs(id):
		print("[PH] %s starts the round" % p.display_name)
		start_now()
	elif what == Press.BACK:
		if _pressed.erase(id):
			print("[PH] %s is not ready any more" % p.display_name)
	elif not _pressed.has(id):
		_pressed[id] = true
		print("[PH] %s is ready" % p.display_name)


@rpc("any_peer", "call_local", "reliable")
func _menu(on: bool) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if on and game.get_player(id) != null:
		_menus[id] = true
	else:
		_menus.erase(id)
