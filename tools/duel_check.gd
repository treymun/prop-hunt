extends SceneTree
## The rules of the Last Stand duel (1.29.0) without a game round it: the limits of its clock, the head start, when the
## hunters are told the room and when not, what they are told on every map, and the rifle's cone.
##   godot --headless --path . -s tools/duel_check.gd

# (loaded while it runs: before that there are no autoloads, and these two need them)
var LastStandScript: GDScript
var PlayerScript: GDScript


class Someone extends Node3D:
	var peer_id := 1
	var display_name := "Ada"
	var alive := true
	var armed := false
	var zoomed := false
	var crouching := false
	var ammo := PH.SNIPER_AMMO
	var team := PH.Team.HUNTER
	var stamina := 0.0


class Round extends Node3D: # what LastStand asks a game for
	var duel: Node
	var last_stand_id := 1
	var phase := PH.Phase.HUNTING
	var map_id := 0
	var round_num := 1
	var time_left := 60.0
	var found_join := false
	var _infected_round := false
	var _converted := {}
	var _turning := {}
	var _second_wind := 0
	var _lone_hunter := true
	var _snipes := 0
	var who: Array = []

	func all_players() -> Array:
		return who

	func get_player(id: int) -> Node:
		for p: Node in who:
			if p.peer_id == id:
				return p
		return null

	func local_player() -> Node:
		return null


var _bad := 0
var _game: Round
var _sniper: Someone


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	LastStandScript = load("res://scripts/last_stand.gd")
	PlayerScript = load("res://scripts/player.gd")
	_clock()
	_rifle()
	_rooms()
	_head_start()
	_calls()
	_words()
	print("[PH] duel check: %s" % ("OK" if _bad == 0 else "%d PROBLEM(S)" % _bad))
	quit(0 if _bad == 0 else 1)


## What the end of the duel says, to the sniper, to the hunter and to somebody who watched. S = the sniper hits, m = misses,
## H = the hunter gets the sniper.
func _words() -> void:
	var says := {
		"SmSp": ["You sniped Bo twice. Longest shot: 5 m.", "Ada sniped you twice. Longest shot: 5 m.", "Ada sniped Bo twice. Longest shot: 5 m."],
		"mSH": ["Bo got you from 5 m after 8 seconds. You sniped Bo first.", "You got Ada from 5 m after 8 seconds. Ada sniped you first.", ""],
		"mmH": ["Bo got you from 5 m after 8 seconds.", "You got Ada from 5 m after 8 seconds.", "Bo got Ada from 5 m after 8 seconds."],
		"mp": ["You held out for 8 seconds.", "Ada held out for 8 seconds.", "Ada held out for 8 seconds."],
		"Sp": ["", "", ""], "h": ["You held out for 8 seconds.", "", ""], "Sh": ["", "", ""], # (the hunters win without a shot: left, fell)
	}
	for how: String in says:
		var duel := _start(false)
		duel._tally["ms"] = int(duel._tally["ms"]) - 7500
		var bo: Someone = _game.who[1]
		bo.display_name = "Bo"
		bo.position = Vector3(3, 0, 4)
		var watcher := Someone.new()
		watcher.peer_id = 3
		_game.add_child(watcher)
		for c in how:
			if c == "S" or c == "m":
				duel.shot(_sniper, Vector3.ZERO, Vector3.FORWARD)
			if c == "S":
				duel.note_kill(_sniper, bo)
			if c == "H":
				duel.note_kill(bo, _sniper)
			if c == "p":
				bo.alive = how != "SmSp"
				duel.over(PH.Team.PROP, "props win")
			elif c == "H" or c == "h":
				duel.over(PH.Team.HUNTER, "hunters win")
		_want(not duel.result.is_empty(), "%s: no result" % how)
		for i in 3:
			var line: PackedStringArray = LastStandScript.headline(duel.result, [_sniper, bo, watcher][i])
			_want(line.size() == 2 and (says[how][i] == "" or line[1] == says[how][i]), "%s is told as: %s" % [how, " / ".join(line)])
			if how == "mp":
				_want(line[0] == ("You got away!" if i == 0 else "The sniper got away!"), "who got away: %s" % line[0])
	# a vest takes a round: that is a hit on the card, not a miss, and nobody was sniped
	var duel := _start(false)
	for i in 3:
		duel.shot(_sniper, Vector3.ZERO, Vector3.FORWARD)
		if i == 1:
			duel.note_hit()
		elif i == 2:
			duel.note_kill(_sniper, _game.who[1])
	duel.over(PH.Team.PROP, "props win")
	_want(duel.result.get("rounds", []) == [LastStandScript.MISS, LastStandScript.HIT, LastStandScript.DOWN], "miss, vest, down is told as %s" % str(duel.result.get("rounds", [])))


func _want(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("[PH] duel check: WRONG - %s" % what)


func _clock() -> void:
	for t: float in [0.5, 20.0, 60.0, 75.0, 90.0, 140.0, 400.0]:
		var c: float = LastStandScript.clock(t, false)
		_want(c >= 60.0 and c <= 90.0 and (t < 60.0 or t > 90.0 or c == t), "the clock of %.1f s became %.1f s" % [t, c])
	_want(LastStandScript.clock(20.0, true) == 45.0 and LastStandScript.clock(200.0, true) == 200.0, "a round that began with one prop")


func _rifle() -> void:
	var run: float = PlayerScript.SPRINT_SPEED
	var hip := 60.0 # (the narrowest field of view one can play with)
	_want(PlayerScript.rifle_spread(0.0, false, PH.SNIPER_ZOOM_FOV) == 0.0, "the scope does not shoot straight")
	_want(PlayerScript.rifle_spread(run, true, PH.SNIPER_ZOOM_FOV) == 0.0, "the scope does not shoot straight in the air")
	_want(is_equal_approx(PlayerScript.rifle_spread(0.0, false, hip), 3.0), "from the hip, standing")
	var most: float = PlayerScript.rifle_spread(run, true, hip)
	_want(most > 5.0 and most <= 5.5, "from the hip, running and jumping: %.1f" % most)


## The room's middle, or a place near the sniper: never further off than it says, never in another room.
func _rooms() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for id in MapBuilder.count():
		var n := [0, 0]
		var far := 0.0
		for r: Array in MapBuilder._def(id).get("room_names", []):
			var rect: Rect2 = r[0]
			for i in 12:
				var flat := rect.position + rect.size * Vector2(rng.randf_range(0.03, 0.97), rng.randf_range(0.03, 0.97))
				var at := Vector3(flat.x, clampf(0.1, float(r[2]), float(r[3])), flat.y)
				var told: Dictionary = LastStandScript.room_call(id, at, rng)
				var off := Vector2(told["at"].x - at.x, told["at"].z - at.z).length()
				var plan: Dictionary = MapBuilder.room_rect(id, at)
				var own: Rect2 = plan["rect"]
				n[1 if told["area"] else 0] += 1
				_want(own.grow(0.01).has_point(Vector2(told["at"].x, told["at"].z)), "map %d, %s: the mark is in another room" % [id, told["where"]])
				_want(str(told["where"]) == MapBuilder.room_at(id, at), "map %d: the wrong name" % id)
				if told["area"]:
					far = maxf(far, off)
				else:
					_want(own.get_area() <= PH.CALL_BIG_ROOM, "map %d, %s: only a room's middle for %.0f m2" % [id, told["where"], own.get_area()])
		_want(far <= PH.CALL_AREA, "map %d: a place %.1f m away from the sniper" % [id, far])
		print("[PH] map %d: %d calls name a room, %d a place (%.1f m off at most)" % [id, n[0], n[1], far])


func _start(hold: bool) -> Node:
	if _game != null:
		_game.queue_free()
	_game = Round.new()
	root.add_child(_game)
	_sniper = Someone.new()
	_sniper.armed = true
	_sniper.team = PH.Team.PROP
	var hunter := Someone.new()
	hunter.peer_id = 2
	_game.who = [_sniper, hunter]
	for p: Node in _game.who:
		_game.add_child(p)
	var duel: Node = LastStandScript.new()
	duel.game = _game
	_game.duel = duel
	_game.add_child(duel)
	duel.begin(_sniper, 1)
	if not hold:
		duel.hold = 0.0
	return duel


## Lets `secs` of the hunt go by: how many room calls there were.
func _wait(duel: Node, secs: float) -> int:
	var was: int = duel.calls
	for i in roundi(secs * 10.0):
		duel.tick(0.1)
	return duel.calls - was


func _head_start() -> void:
	var duel := _start(true)
	_wait(duel, PH.LAST_STAND_HEAD_START - 0.2)
	_want(duel.holding() and duel.runs(_sniper) and not duel.runs(_game.who[1]), "the head start is over too soon, or the wrong one runs")
	_wait(duel, 0.4)
	_want(not duel.holding() and not duel.runs(_sniper), "the head start does not end")
	_want(_wait(duel, PH.CALL_QUIET - 1.0) == 0 and _wait(duel, 1.2) == 1, "the first call does not come %.0f s after the head start" % PH.CALL_QUIET)
	for row: Array in [[0, 5.0], [1, 5.0], [2, 7.0], [3, 9.0], [4, 9.0], [7, 9.0]]:
		_want(is_equal_approx(LastStandScript.head_start(row[0]), row[1]), "%d hunters: a head start of %.1f s" % [row[0], LastStandScript.head_start(row[0])])


func _calls() -> void:
	var q := PH.CALL_QUIET
	var duel := _start(false)
	_want(_wait(duel, q * 3.0 + 1.0) == 3, "a quiet sniper is not called every %.0f s" % q)
	duel = _start(false)
	var n := _wait(duel, q - 2.0)
	duel.shot(_sniper, Vector3.ZERO, Vector3.FORWARD)
	_want(n == 0 and _wait(duel, q - 2.0) == 0 and _wait(duel, 3.0) == 1, "a shot does not start the wait again")
	duel = _start(false)
	_sniper.ammo = 0
	_want(_wait(duel, q * 3.0) == 0, "called with an empty rifle")
	duel = _start(false)
	_game._infected_round = true
	_want(_wait(duel, q * 3.0) == 0, "called in an infection")
	duel = _start(false)
	_game.found_join = true
	_want(_wait(duel, q * 3.0) == 0, "called although found props hunt too")
	duel = _start(false)
	_game.who[1].alive = false
	_want(_wait(duel, q * 2.0) == 0, "called with no hunter there to hear it")
	_game.who[1].alive = true
	_want(_wait(duel, q + 1.0) == 1, "no call for a hunter who came back")
