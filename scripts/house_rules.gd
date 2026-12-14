class_name HouseRules
extends Node
## Looking after the table (1.27.0): a vote to kick, removing somebody as the host or an admin, and players who
## walked away from the keyboard. A child of the game on every peer; the server counts and decides.
##
## Away: a client says now and then that its player did something. Somebody who does nothing for PH.AWAY_AFTER gets
## a warning first, then sits out until they touch a key: a round never waits for a hunter who is not there. The
## clock runs slower for a hidden prop and for somebody watching, who have good reason to sit still.

var game: Node
var ballot := {} # this screen: the vote going on, {} = none ("who", "name", "by", "yes", "no", "need", "until", "mine")
var _vote := {} # server: {"who", "name", "by", "yes": {}, "no": {}, "until"}
var _next_ask := {} # server: peer -> msec when they may start another vote
var _spared := {} # server: name -> msec until which nobody can ask to kick them again
var _barred: Array = [] # server: [address or "", name, msec until]
var _idle := {} # server: peer -> seconds without a sign of life (slower for hidden props)
var _warned := {} # server: peers that were told
var _t := 0.0
var _active := false # this client: something was pressed or moved since the last word to the server
var _quiet := 100.0 # this client: s since the last word
var _touched_ms := 0 # this client: when that was
var _seen := {} # server: peer -> msec of the last sign of life
var _auto := false # bots and test clients are always there


func _ready() -> void:
	_auto = (Net.args.has("bot") or Net.args.has("practice-bot") or Net.args.has("name") or DisplayServer.get_name() == "headless") \
		and not Net.args.has("away-test")
	if multiplayer.is_server():
		Net.door = _at_the_door


func _input(event: InputEvent) -> void:
	if Net.args.has("away-test"):
		return
	if event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() < 2.0:
			return
	elif not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	_active = true
	_touched_ms = Time.get_ticks_msec()
	if event.is_action_pressed("vote_yes"):
		cast(true)
	elif event.is_action_pressed("vote_no"):
		cast(false)


func _process(delta: float) -> void:
	_quiet += delta
	var me: Node = game.local_player()
	if me != null and (_active or _auto) and (_quiet >= 5.0 or (me.away and _quiet >= 0.5)):
		_quiet = 0.0
		_active = false
		_here.rpc_id(1, 0.0 if _auto else (Time.get_ticks_msec() - _touched_ms) / 1000.0)
	if me != null and Net.args.has("votekick"): # test hook: --votekick=NAME, as soon as they are here
		for p in game.all_players():
			if p.display_name == str(Net.args["votekick"]) and _voters().size() >= 5:
				Net.args.erase("votekick")
				ask(p.peer_id)
				break
	if not ballot.is_empty() and Time.get_ticks_msec() > int(ballot["until"]) + 1500:
		ballot = {} # (the server's last word got lost)
	if not multiplayer.is_server():
		return
	_t += delta
	if _t < 0.5:
		return
	_watch(_t)
	_t = 0.0
	if not _vote.is_empty() and Time.get_ticks_msec() > int(_vote["until"]):
		_count(true)


# ------------------------------------------------------------------ who is there

## `ago`: the word goes out every 5 s at most, so it says how long ago it really was.
@rpc("any_peer", "call_local", "unreliable")
func _here(ago: float) -> void:
	if multiplayer.is_server():
		sign_of_life(multiplayer.get_remote_sender_id(), clampf(ago, 0.0, 60.0) if is_finite(ago) else 0.0)


## Server: this player did something just now (or `ago` s ago).
func sign_of_life(id: int, ago := 0.0) -> void:
	_idle[id] = 0.0
	_warned.erase(id)
	_seen[id] = maxi(Time.get_ticks_msec() - int(ago * 1000.0), int(_seen.get(id, 0)))
	var p: Node = game.get_player(id)
	if p == null or not p.away:
		return
	p.away = false
	print("[PH] %s is back" % p.display_name)
	game._feed_others(id, "%s is back" % p.display_name)
	game._notify.rpc_id(id, "back_lobby" if game.phase == PH.Phase.LOBBY else "back")


## Server: has this player touched anything since `ms`? (Not asked more strictly than 10 s ago: test clients only say
## so every 5 s.)
func touched_since(id: int, ms: int) -> bool:
	return int(_seen.get(id, Time.get_ticks_msec())) >= mini(ms, Time.get_ticks_msec() - 10000)


func _watch(dt: float) -> void:
	var after := float(Net.args.get("away-after", PH.AWAY_AFTER))
	for p in game.all_players():
		var id: int = p.peer_id
		if not _seen.has(id): # (just came in)
			_seen[id] = Time.get_ticks_msec()
		var pace := 1.0
		if not p.away and game.phase == PH.Phase.HUNTING and (not p.alive or p.team == PH.Team.PROP):
			pace = PH.AWAY_SLOW
		_idle[id] = float(_idle.get(id, 0.0)) + dt * pace
		var idle: float = _idle[id]
		if not p.away and idle >= after * 0.67 and not _warned.has(id):
			_warned[id] = true
			game._notify.rpc_id(id, "still_there")
		if not p.away and idle >= after:
			_goes_away(p)
		elif p.away and game.dedicated and idle >= after + PH.AWAY_LEAVE:
			print("[PH] %s was away too long" % p.display_name)
			_idle[id] = 0.0
			Net.remove(id, "You were away for a while, so the server made room for somebody else.")
	for id in _idle.keys():
		if game.get_player(id) == null:
			_idle.erase(id)
			_warned.erase(id)
			_seen.erase(id)


func _goes_away(p: Node) -> void:
	p.away = true
	print("[PH] %s is away (phase %s)" % [p.display_name, PH.phase_name(game.phase)])
	game._feed_others(p.peer_id, "%s is away and sits out" % p.display_name)
	game._notify.rpc_id(p.peer_id, "away")
	game.sit_out(p)
	game.lobby.went_away(p.peer_id)
	game.match_host.roster_changed()
	if not _vote.is_empty():
		_count(false)


func here(p: Node) -> bool:
	return not p.away


## People at a keyboard: no bots, nobody who is away.
func _voters() -> Array:
	return game.all_players().filter(func(p: Node) -> bool: return not p.away and not BotLauncher.is_bot_name(p.display_name))


# ------------------------------------------------------------------ the vote

## This screen: may we ask to kick this player? And may we remove them ourselves?
func can_ask(p: Node) -> bool:
	return p.peer_id != 1 and p != game.local_player() and not BotLauncher.is_bot_name(p.display_name) and _voters().size() >= PH.KICK_LEAST


func can_remove(p: Node) -> bool:
	return p.peer_id != 1 and p != game.local_player() and not BotLauncher.is_bot_name(p.display_name) and game.match_host.mine_all()


func ask(id: int) -> void:
	_ask.rpc_id(1, id)


func remove(id: int) -> void:
	_remove.rpc_id(1, id)


func cast(yes: bool) -> void:
	if ballot.is_empty() or int(ballot.get("mine", 0)) != 0 or int(ballot["who"]) == multiplayer.get_unique_id():
		return
	ballot["mine"] = 1 if yes else -1
	Sfx.play_ui(self, "vote", -6.0)
	_cast.rpc_id(1, yes)


@rpc("any_peer", "call_local", "reliable")
func _ask(id: int) -> void:
	if multiplayer.is_server():
		start_vote(multiplayer.get_remote_sender_id(), id)


## Server: `by` wants `id` gone. (The chat command /votekick comes here too.)
func start_vote(by: int, id: int) -> void:
	var p: Node = game.get_player(id)
	var asker: Node = game.get_player(by)
	if p == null or asker == null or id == by:
		return
	var now := Time.get_ticks_msec()
	var why := ""
	if id == 1 or game.is_admin(id):
		why = "The host and admins can't be voted out."
	elif BotLauncher.is_bot_name(p.display_name):
		why = "That's a practice bot. The host can take it away in Esc > Match."
	elif not _vote.is_empty():
		why = "There is a vote going on already."
	elif _voters().size() < PH.KICK_LEAST:
		why = "A vote needs at least %d players who are here." % PH.KICK_LEAST
	elif now < int(_next_ask.get(asker.display_name, 0)):
		why = "You can ask for another vote in %d s." % ceili((int(_next_ask[asker.display_name]) - now) / 1000.0)
	elif now < int(_spared.get(p.display_name, 0)):
		why = "The players just voted to keep %s." % p.display_name
	if not why.is_empty():
		game._chat_reply(by, why)
		print("[PH] vote refused for %s: %s" % [asker.display_name, why])
		return
	_next_ask[asker.display_name] = now + int(PH.KICK_AGAIN * 1000.0)
	_vote = {"who": id, "name": p.display_name, "by": asker.display_name, "yes": {by: true}, "no": {}, "until": now + int(PH.KICK_TIME * 1000.0)}
	print("[PH] vote: %s asks to kick %s" % [asker.display_name, p.display_name])
	_count(false)


@rpc("any_peer", "call_local", "reliable")
func _cast(yes: bool) -> void:
	if not multiplayer.is_server() or _vote.is_empty():
		return
	var id := multiplayer.get_remote_sender_id()
	if id == int(_vote["who"]) or game.get_player(id) == null or (_vote["yes"] as Dictionary).has(id) or (_vote["no"] as Dictionary).has(id):
		return
	_vote["yes" if yes else "no"][id] = true
	print("[PH] vote: %s says %s" % [Net.player_name(id), "yes" if yes else "no"])
	_count(false)


## Server: more than half of everyone else who is here has to want it.
func _count(over: bool) -> void:
	var who := int(_vote["who"])
	if game.get_player(who) == null:
		_close("%s left" % _vote["name"])
		return
	var can := 0
	var yes := 0
	var no := 0
	for p in _voters():
		if p.peer_id == who:
			continue
		can += 1
		yes += 1 if (_vote["yes"] as Dictionary).has(p.peer_id) else 0
		no += 1 if (_vote["no"] as Dictionary).has(p.peer_id) else 0
	var need := can / 2 + 1
	if yes >= need and can >= 2:
		var gone: String = _vote["name"]
		_close("%s was voted out (%d to %d)" % [gone, yes, no])
		throw_out(who, "The other players voted you out. You can come back in %d minutes." % roundi(PH.KICK_BAR / 60.0))
	elif over or can - no < need:
		_spared[_vote["name"]] = Time.get_ticks_msec() + int(PH.KICK_SPARED * 1000.0)
		_close("%s stays (%d to %d)" % [_vote["name"], yes, no])
	else:
		_show.rpc({"who": who, "name": _vote["name"], "by": _vote["by"], "yes": yes, "no": no, "need": need,
			"left": (int(_vote["until"]) - Time.get_ticks_msec()) / 1000.0})


func _close(text: String) -> void:
	print("[PH] vote: %s" % text)
	_vote = {}
	_show.rpc({})
	game._feed.rpc(text)


## Server: out, and not back for a while.
func throw_out(id: int, reason: String) -> void:
	var address: String = Net.address_of(id)
	for other: int in Net.players: # somebody else in the same house: then only the name is barred
		if other != id and not address.is_empty() and Net.address_of(other) == address:
			address = ""
	_barred.append([address, Net.player_name(id), Time.get_ticks_msec() + int(PH.KICK_BAR * 1000.0)])
	Net.remove(id, reason)


@rpc("any_peer", "call_local", "reliable")
func _remove(id: int) -> void:
	if multiplayer.is_server():
		remove_for(multiplayer.get_remote_sender_id(), id)


func remove_for(by: int, id: int) -> void:
	if not game.is_admin(by) or id == 1 or id == by or game.get_player(id) == null:
		return
	print("[PH] %s removes %s" % [Net.player_name(by) if by != 1 else "the host", Net.player_name(id)])
	game._feed_others(id, "%s was removed" % Net.player_name(id))
	throw_out(id, "The host removed you from the game.")


## Server: somebody wants in. Returns why not, or "".
func _at_the_door(id: int, player: String) -> String:
	var now := Time.get_ticks_msec()
	_barred = _barred.filter(func(b: Array) -> bool: return int(b[2]) > now)
	var address: String = Net.address_of(id)
	for b in _barred:
		if str(b[1]) == player or (not str(b[0]).is_empty() and str(b[0]) == address):
			return "You were kicked from this game. You can come back in %d min." % ceili((int(b[2]) - now) / 60000.0)
	return ""


## Server: the player with this name, or the only one whose name begins like this; 0 = nobody.
func find(text: String) -> int:
	var hits: Array = []
	for p in game.all_players():
		if p.display_name.to_lower() == text.to_lower():
			return p.peer_id
		if not text.is_empty() and p.display_name.to_lower().begins_with(text.to_lower()):
			hits.append(p.peer_id)
	return int(hits[0]) if hits.size() == 1 else 0


# ------------------------------------------------------------------ this screen

@rpc("authority", "call_local", "reliable")
func _show(b: Dictionary) -> void:
	var same := not b.is_empty() and not ballot.is_empty() and int(ballot["who"]) == int(b["who"])
	var mine := int(ballot.get("mine", 0)) if same else 0
	ballot = b
	if b.is_empty():
		return
	b["until"] = Time.get_ticks_msec() + int(float(b["left"]) * 1000.0)
	b["mine"] = mine if mine != 0 else (1 if str(b["by"]) == Net.player_name(multiplayer.get_unique_id()) else 0)
	if not same:
		Sfx.play_ui(self, "ui_card", -5.0)
		print("[PH] %s: vote on %s (asked by %s)" % [Net.local_name, b["name"], b["by"]])
	if Net.args.has("vote") and int(b["mine"]) == 0 and int(b["who"]) != multiplayer.get_unique_id(): # test hook: --vote=yes|no
		cast.call_deferred(str(Net.args["vote"]) == "yes")
