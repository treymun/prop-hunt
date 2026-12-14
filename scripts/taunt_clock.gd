class_name TauntClock
extends Node
## When a prop that stays quiet has to make itself heard (1.29.0). A child of the game on every peer; the server runs
## it while the hunt is on (tick).
##
##   One after the other: every quiet prop has its own moment. The first ones are drawn at random when the hunt
##   begins, later ones come PH.AUTO_TAUNT_INTERVAL after the prop was last heard, a little earlier or later so that
##   two do not go off together. The order has nothing to do with the player list: hunters must not learn it.
##   The fuse: PH.FUSE_TIME before its moment that prop, and nobody else, is told (FuseStrip shows it). A taunt of
##   its own, a thrown voice, an answered whistle or talking near a hunter puts it out.
##   Last call: for the last PH.LAST_CALL_TIME of a hunt the interval is shorter. Everybody is told once.

var game: Node
var last_call := false # this peer: the last minute is on

var _due := {} # server: peer id -> msec of its forced taunt
var _heard := {} # server: peer id -> the last_taunt_ms that moment was reckoned from
var _lit := {} # server: who has been told
var _on := false # server: the first moments of this hunt are drawn
var _rng := RandomNumberGenerator.new()
var _end_ms := 0 # owner: when our own fuse has burnt down, 0 = none burns
var _whole := 1.0 # owner: how long it was, s
var _out_ms := -100000 # owner: when it last ended...
var _went_off := false # ...and whether with a forced taunt


func _ready() -> void:
	_rng.randomize()


## Server, as a round begins.
func reset() -> void:
	_on = false
	_due.clear()
	_heard.clear()
	_lit.clear()


## Server, every frame of the hunt.
func tick() -> void:
	if game.quiet_after() <= 0.0: # (nobody has to make themselves heard)
		return
	var now := Time.get_ticks_msec()
	if not _on:
		_on = true
		_begin.rpc()
		_draw_moments(now, minf(PH.FIRST_TAUNT, _interval() / 3.0))
	if not last_call and game.last_stand_id == 0 and game._round_hunt >= PH.LAST_CALL_LEAST and game.time_left <= PH.LAST_CALL_TIME:
		last_call = true
		_last_call.rpc()
		_draw_moments(now, _fuse_time() + 0.5)
	for p: Node in game.all_players():
		var id: int = p.peer_id
		if not p.alive or not p.is_prop_now(): # found, or armed: the sniper is nobody to be called out
			_forget(id)
			continue
		if not _due.has(id) or int(_heard.get(id, 0)) != p.last_taunt_ms:
			_put_out(id, false)
			_due[id] = _free_moment(id, now, p.last_taunt_ms)
			_heard[id] = p.last_taunt_ms
		var left: int = _due[id] - now
		if left <= 0:
			_put_out(id, true)
			_due.erase(id)
			p.server_taunt(false) # frozen props too: freezing must not let a prop sit silent forever
		elif left <= int(_fuse_time() * 1000.0) and not _lit.has(id) and _there(id):
			_lit[id] = true
			_burns.rpc_id(id, left)
	for id: int in _due.keys():
		if game.get_player(id) == null: # left the game
			_due.erase(id)
			_lit.erase(id)


func _interval() -> float:
	return game.quiet_after() * (PH.LAST_CALL_INTERVAL / PH.AUTO_TAUNT_INTERVAL if last_call else 1.0)


func _gap() -> float:
	return (PH.LAST_CALL_GAP if last_call else PH.TAUNT_GAP) * game.quiet_after() / PH.AUTO_TAUNT_INTERVAL


func _fuse_time() -> float:
	return minf(PH.FUSE_TIME, _interval() * 0.5)


func _forget(id: int) -> void:
	if _due.has(id):
		_put_out(id, false)
		_due.erase(id)


func _put_out(id: int, went_off: bool) -> void:
	if _lit.erase(id) and _there(id):
		_out.rpc_id(id, went_off)


func _there(id: int) -> bool:
	return id == multiplayer.get_unique_id() or id in multiplayer.get_peers()


## Server: a fresh moment for every quiet prop whose fuse does not burn yet, spread evenly with some play, in a
## random order, the first not before `first` s from now.
func _draw_moments(now: int, first: float) -> void:
	var who: Array = game.all_players().filter(func(p: Node) -> bool: return p.alive and p.is_prop_now() and not _lit.has(p.peer_id))
	if who.is_empty():
		return
	for i in range(who.size() - 1, 0, -1): # (Array.shuffle would follow the global seed of a test)
		var j := _rng.randi_range(0, i)
		var t: Node = who[i]
		who[i] = who[j]
		who[j] = t
	var gap := _gap()
	var window := clampf(gap * who.size(), (_interval() - first) * 0.8, maxf(_interval(), first))
	var slot := window / who.size()
	var said := PackedStringArray()
	for i in who.size():
		var at := first + slot * i + _rng.randf() * maxf(slot - gap, slot * 0.2)
		_due[who[i].peer_id] = now + int(at * 1000.0)
		_heard[who[i].peer_id] = who[i].last_taunt_ms
		said.append("%s %.0f" % [who[i].display_name, at])
	print("[PH] quiet props must taunt in (s): %s" % ", ".join(said))


## Server: the next moment of a prop that was just heard: an interval later, or as near to that as keeps clear of the others.
func _free_moment(id: int, now: int, heard_ms: int) -> int:
	var whole := _interval() * 1000.0
	var want := maxf(heard_ms, now - whole * 0.5) + whole * _rng.randf_range(0.92, 1.08)
	var least := now + _fuse_time() * 1000.0 + 500.0
	var gap := _gap() * 1000.0
	var best := maxf(want, least)
	var best_room := -1.0
	for k in 25: # 0, +1, -1, +2 ... steps away from it
		var at := want + (ceilf(k * 0.5) * (1.0 if k % 2 == 1 else -1.0)) * whole * 0.03
		if at < least:
			continue
		var room := INF
		for other: int in _due:
			if other != id:
				room = minf(room, absf(_due[other] - at))
		if room >= gap:
			return int(at)
		if room > best_room:
			best_room = room
			best = at
	return int(best)


# ------------------------------------------------------------------ what the players are told

@rpc("authority", "call_local", "reliable")
func _begin() -> void:
	last_call = false
	_end_ms = 0


@rpc("authority", "call_local", "reliable")
func _last_call() -> void:
	last_call = true
	print("[PH] %s: last call - quiet props taunt every %.0f s" % [Net.local_name, PH.LAST_CALL_INTERVAL])
	if game.hud:
		game.hud.last_call()


## Only to the prop it is about. Nobody else is told, so nobody else can show or hear it.
@rpc("authority", "call_local", "reliable")
func _burns(ms: int) -> void:
	_whole = maxf(ms / 1000.0, 0.1)
	_end_ms = Time.get_ticks_msec() + ms
	print("[PH] %s: my fuse burns, %.0f s" % [Net.local_name, _whole])


@rpc("authority", "call_local", "reliable")
func _out(went_off: bool) -> void:
	if _end_ms == 0:
		return
	_end_ms = 0
	_out_ms = Time.get_ticks_msec()
	_went_off = went_off
	print("[PH] %s: my fuse %s" % [Net.local_name, "went off" if went_off else "is out"])


## Our own fuse: s until we are heard, -1 = none burns.
func fuse_left() -> float:
	if _end_ms == 0 or game.phase != PH.Phase.HUNTING:
		return -1.0
	return maxf((_end_ms - Time.get_ticks_msec()) / 1000.0, 0.0)


## ...how much of the cord is left, 1..0
func fuse_part() -> float:
	return clampf(fuse_left() / _whole, 0.0, 1.0)


## ...s since it ended, and whether with a forced taunt
func fuse_over() -> float:
	return (Time.get_ticks_msec() - _out_ms) / 1000.0


func went_off() -> bool:
	return _went_off
