class_name LastStand
extends Node
## The duel at the end of a round (1.29.0): the last prop with its rifle against the hunters. A child of the game on
## every peer. The server runs it while the hunt is on (tick), everybody sees and hears the result (DuelHud).
##
##   Head start: 5 to 9 s (the more hunters, the longer) nobody can shoot or be hurt and the clock stands still. The sniper
##   runs to a good spot, the hunters may walk. A hunter who comes back for the second life gets no new one.
##   Room calls: after PH.CALL_QUIET without a shot the hunters are told which room the sniper is in, and again
##   every PH.CALL_QUIET while it stays quiet. In a big room or outdoors they are told a place near it. A shot
##   gives the place away by itself, so it starts the wait again. No calls with an empty rifle, in an infection or
##   once found props hunt too (they know where everybody hid).

## What is heard at its start and in it: read while the props hide, so that moment does not stutter.
const SOUNDS := ["ak", "gun_tail_indoor", "hit", "casing", "die", "laststand", "vo_laststand", "tick", "duel_go", "radio_call",
	"sniper", "rifle_bolt", "bullet_crack", "scope", "hurt", "impact_prop", "impact_concrete", "ak_distant", "shotgun", "pump",
	"break_wood", "break_cloth", "break_paper", "break_glass", "break_ceramic", "break_plant", "break_plastic", "break_metal"] # (and what starts it)

const MISS := 0
const HIT := 1
const DOWN := 2

var game: Node
var hold := 0.0 # synced: s left of the head start, 0 = the fight is on
var whole := PH.LAST_STAND_HEAD_START # this peer: how long that head start was when it began
var spare := 0 # synced: second lives the hunters still have
var coming := 0 # synced: hunters on their way into the round right now
var rounds := PH.SNIPER_AMMO # synced: rounds in this duel's rifle (1.32.0: more against many hunters or vests, see `rifle_rounds`)
var dry := false # synced: the rifle is empty and gone; the music and the duel's bars step down
var call_at := 0 # this peer: msec of the next room call, 0 = none is due (the sniper's bar)
var call := {} # this peer: the last call: "where", "at", "area" (a place near the sniper, not the room), "ms"
var calls := 0 # this peer: how many this round
var pressed_ms := -100000 # this peer: last tried to shoot during the head start
var fight_ms := -100000 # this peer: when the fight began
var lasted := 0 # server: s the last duel took
var result := {} # this peer: how the duel ended, for the headline of this round's end (see `over`)

var _quiet := 0.0 # server: s until the next call
var _told := false # server: the others know when it comes...
var _none := true # ...or that none is coming
var _rng := RandomNumberGenerator.new()
var _late := "" # this peer: the start of it waits until our own death film is over
var _tally := {} # server: what happened in this duel, for the log
var _rounds: Array = [] # server: the rifle's shots: MISS, HIT (the vest took it) or DOWN
var _last := {} # server: who got the sniper, from how far
var _longest := 0 # server: m of the rifle's longest hit
var _result_ms := 0
var _read := false # SOUNDS are on their way
var _cut_at := -1.0 # --duel: s into the hunt at which it begins
var _cut_round := 0


func _ready() -> void:
	_rng.randomize()
	var glint := ScopeGlint.new(game)
	add_child(glint)


func _process(delta: float) -> void:
	if not _read and game.phase == PH.Phase.HIDING and not Fx.off():
		_read = true
		Sfx.soon(SOUNDS)
	if _read:
		Sfx.soon_step()
	# The clients count along; that it is over is for the server to say, so no shot of theirs comes too early.
	if hold > 0.0 and not multiplayer.is_server():
		hold = maxf(hold - delta, 0.01)
	if _late != "" and not waits():
		_late = ""
		if game.phase == PH.Phase.HUNTING and game.last_stand_id != 0:
			print("[PH] %s: the Last Stand title waited for my film" % Net.local_name)
			game._notify("laststand_late")
	if not result.is_empty() and game.phase != PH.Phase.ROUND_OVER and game.phase != PH.Phase.MATCH_OVER \
			and Time.get_ticks_msec() - _result_ms > 2000: # (it can be here just before the phase is)
		result = {}


## Nobody can shoot or be hurt right now.
func holding() -> bool:
	return hold > 0.0 and game.phase == PH.Phase.HUNTING


func sniper() -> Node:
	return game.get_player(game.last_stand_id) if game.last_stand_id != 0 else null


## This player runs the head start: faster, and without getting tired.
func runs(p: Node) -> bool:
	return p.armed and holding()


static func head_start(hunters := 1) -> float:
	var s := minf(PH.LAST_STAND_HEAD_START + PH.LAST_STAND_HEAD_MORE * maxi(hunters - 1, 0), PH.LAST_STAND_HEAD_MOST)
	return maxf(float(Net.args.get("head-start", s)), 0.1)


## Rounds for the rifle (1.32.0): never fewer than PH.SNIPER_AMMO, and always enough to drop every hunter on their feet
## (a vest takes two) plus one to spare, so a big game or an infection is still a fair fight.
static func rifle_rounds(hunters: Array, spare_lives: int) -> int:
	var need := 0
	var vests := 0
	for h: Node in hunters:
		var vest: bool = int(h.max_health) > PH.PLAYER_HEALTH
		need += 2 if vest else 1
		vests += 1 if vest else 0
	need += spare_lives * (2 if vests > 0 else 1)
	return maxi(PH.SNIPER_AMMO, need + 1)


static func quiet_time() -> float:
	return maxf(float(Net.args.get("call-quiet", PH.CALL_QUIET)), 1.0)


## How much hunt time a duel gets. `solo` = the round began with one prop: its clock is nearly out on purpose.
static func clock(left: float, solo: bool) -> float:
	return maxf(left, PH.LAST_STAND_SOLO_MIN) if solo else clampf(left, PH.LAST_STAND_MIN_TIME, PH.LAST_STAND_MAX_TIME)


# ------------------------------------------------------------------ server

func reset() -> void:
	hold = 0.0
	spare = 0
	coming = 0
	rounds = PH.SNIPER_AMMO
	dry = false
	_quiet = 0.0
	_told = false
	_none = true
	_tally = {}


## The last prop was just armed.
func begin(p: Node, hunters: int) -> void:
	dry = false
	hold = head_start(hunters)
	whole = hold
	_quiet = quiet_time()
	_told = false
	_none = true
	_count()
	_rounds = []
	_last = {}
	_longest = 0
	_tally = {"ms": Time.get_ticks_msec(), "clock": game.time_left, "hunters": hunters, "rifle": 0, "at": 0, "all": 0, "lone": spare > 0, "calls": 0}
	print("[PH] last stand: %.0f s head start for %s, then %.0f s on the clock" % [hold, p.display_name, game.time_left])


## Every frame of the hunt.
func tick(delta: float) -> void:
	_test_cut(delta)
	var was := coming
	_count()
	if was > coming and Net.args.has("duel-face"):
		_test_face.call_deferred(float(Net.args["duel-face"]))
	if hold > 0.0:
		hold = maxf(hold - delta, 0.0)
		if hold <= 0.0:
			_tally["ms"] = Time.get_ticks_msec()
			print("[PH] last stand: the head start is over")
			_fight.rpc()
			if Net.args.has("duel-face"):
				_test_face(float(Net.args["duel-face"]))
		return
	if game.last_stand_id == 0:
		return
	var p := sniper()
	var quiet: bool = p != null and p.alive and p.armed and p.ammo > 0 and calls_on()
	var hunted := false
	for q in game.all_players():
		hunted = hunted or (q.alive and q.team == PH.Team.HUNTER)
	if not quiet or not hunted: # (a hunter on the way back: the wait goes on once there is somebody to tell)
		if not _none:
			_none = true
			_tell(-1.0)
		return
	_quiet -= delta
	if _quiet <= 0.0:
		_quiet = quiet_time()
		_call_room(p)
		_told = false
	if _none or not _told:
		_none = false
		_told = true
		_tell(_quiet)


func calls_on() -> bool:
	return not game.found_join and not game._infected_round and game._converted.is_empty() and game._turning.is_empty()


## A shot was let through: `dir` from `origin`.
func shot(shooter: Node, origin: Vector3, dir: Vector3) -> void:
	if game.last_stand_id == 0 or _tally.is_empty():
		return
	if shooter.armed:
		_quiet = quiet_time()
		_told = false
		_tally["rifle"] += 1
		_rounds.append(MISS)
		return
	_tally["all"] += 1
	var p := sniper()
	if p == null or not p.alive:
		return
	var to: Vector3 = p.global_position + Vector3.UP - origin
	if to.length() < 1.5 or dir.angle_to(to) < maxf(deg_to_rad(7.0), 1.2 / to.length()):
		_tally["at"] += 1


## The rifle hit a hunter who stays on their feet.
func note_hit() -> void:
	if not _rounds.is_empty() and _rounds[-1] == MISS:
		_rounds[-1] = HIT


## Somebody went down in the duel (called before it counts: PlayOfRound.note_kill).
func note_kill(by: Node, who: Node) -> void:
	if game.last_stand_id == 0:
		return
	var far := roundi(by.global_position.distance_to(who.global_position))
	if who.armed:
		_last.merge({"by": str(by.display_name), "by_id": by.peer_id, "m": far}, true) # (it may have hit somebody before)
	elif by.armed and not _rounds.is_empty():
		_rounds[-1] = DOWN
		_longest = maxi(_longest, far)
		_last["victim"] = str(who.display_name)
		_last["victim_id"] = who.peer_id


## The round is over. One line about the duel: tools/duel_report.py adds them up.
func over(winner: int, text: String) -> void:
	hold = 0.0
	lasted = 0
	if _tally.is_empty():
		return
	lasted = ceili((Time.get_ticks_msec() - int(_tally["ms"])) / 1000.0)
	print("[PH] duel: over after %.1f s (map %d, clock %.0f, %d hunters), sniper %d shots %d hits, hunters %d shots at the sniper of %d, second life %s, rifle %s, winner %s: %s" % [
		(Time.get_ticks_msec() - int(_tally["ms"])) / 1000.0, game.map_id, _tally["clock"], _tally["hunters"], _tally["rifle"], game._snipes,
		_tally["at"], _tally["all"], "used" if _tally["lone"] and not game._lone_hunter else "no",
		"empty" if int(_tally["rifle"]) >= rounds else "loaded", PH.team_name(winner), text])
	var p := sniper()
	if winner != PH.Team.NONE and p != null:
		_last.merge({"won": winner, "who": str(p.display_name), "id": p.peer_id, "rounds": _rounds, "of": rounds, "longest": _longest,
			"secs": lasted, "left": hunters_up() == 0, "twice": int(_tally["hunters"]) == 1}, true)
		_ended.rpc(_last)
	_tally = {}


## m of the rifle's longest hit this round (1.32.0: an award card).
func longest() -> int:
	return _longest


## Hunters who are still on their feet.
func hunters_up() -> int:
	return game.all_players().filter(func(q: Node) -> bool: return q.alive and q.team == PH.Team.HUNTER).size()


## Who may still come into the round: the lone hunter's second life, and found props on their way to the hunters.
func _count() -> void:
	var back := 0
	if game._second_wind != 0 and game.get_player(game._second_wind) != null:
		back += 1
	for id: int in game._turning:
		if game.get_player(id) != null:
			back += 1
	coming = back
	spare = 1 if game._lone_hunter else 0


func _call_room(p: Node) -> void:
	var spot := room_call(game.map_id, p.global_position, _rng)
	_tally["calls"] = int(_tally.get("calls", 0)) + 1
	print("[PH] last stand: %s was quiet for %.0f s - the hunters are told: %s%s (%.1f m off)" % [p.display_name, quiet_time(),
		spot["where"], ", near a spot" if spot["area"] else "", Vector2(spot["at"].x - p.global_position.x, spot["at"].z - p.global_position.z).length()])
	_called.rpc(str(spot["where"]), spot["at"], bool(spot["area"]))


## What the hunters are told about somebody at `pos`: the middle of the room, or in a big one and outdoors a
## place near by. {"where": name, "at": point at head height, "area": bool}
static func room_call(map_id: int, pos: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var room := MapBuilder.room_rect(map_id, pos)
	var rect: Rect2 = room.get("rect", Rect2())
	var area: bool = room.is_empty() or rect.get_area() > PH.CALL_BIG_ROOM or maxf(rect.size.x, rect.size.y) > PH.CALL_LONG_ROOM
	var at := Vector2(pos.x, pos.z)
	if area:
		at += Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(PH.CALL_AREA * 0.25, PH.CALL_AREA * 0.9)
		if not room.is_empty():
			at = at.clamp(rect.position, rect.end)
	else:
		at = rect.get_center()
	return {"where": MapBuilder.room_at(map_id, pos), "at": Vector3(at.x, pos.y + 1.3, at.y), "area": area}


## Everybody but the hunters hears when the next call is due (-1 = none is coming).
func _tell(left: float) -> void:
	for q in game.all_players():
		if q.team != PH.Team.HUNTER:
			_next_call.rpc_id(q.peer_id, left)


## --duel=A,B,C,D: between A and B s into the hunt all props but one are found at once, and the hunt has C to D s
## left then. For measuring many duels in a row.
func _test_cut(delta: float) -> void:
	if not Net.args.has("duel") or game.last_stand_id != 0:
		return
	var v := str(Net.args["duel"]).split_floats(",")
	if _cut_round != game.round_num:
		_cut_round = game.round_num
		_cut_at = randf_range(v[0], v[1])
	if _cut_at < 0.0:
		return
	_cut_at -= delta
	if _cut_at >= 0.0:
		return
	var props: Array = game.all_players().filter(func(p: Node) -> bool: return p.alive and p.team == PH.Team.PROP)
	props.shuffle()
	var keep := str(Net.args.get("duel-last", "")) # a name, or !NAME = anybody else
	props.sort_custom(func(a: Node, b: Node) -> bool:
		return _wanted(a, keep) and not _wanted(b, keep))
	var by: Node = null
	for q in game.all_players():
		if q.alive and q.team == PH.Team.HUNTER:
			by = q
	while props.size() > 1:
		var p: Node = props.pop_back()
		game.note_hide_spot(p, false)
		p.alive = false
		p.deaths += 1
		if by != null:
			game._death_fx.rpc(p.global_position, p.peer_id, p.global_position - by.global_position, 0.3)
			game._send_kill_cam(p, by.peer_id, p.global_position, "AK-47")
	game.time_left = randf_range(v[2], v[3])
	game._check_win()


## --duel-face=M: once the fight is on (and when a hunter comes back), the sniper and a hunter stand M metres apart, face to face.
func _test_face(far: float) -> void:
	var p := sniper()
	var h: Node = game.nearest_living(p.global_position, PH.Team.HUNTER) if p != null else null
	if h == null:
		return
	var space: PhysicsDirectSpaceState3D = h.get_world_3d().direct_space_state
	var eye: Vector3 = h.global_position + Vector3.UP * 1.5
	var feet := func(at: Vector3) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 1.8, PH.LAYER_WORLD))
	for step in 4: # nearer if there is no such place
		for i in 48:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 48.0)
			var at := eye + way * (far - step * far * 0.2)
			var clear := PhysicsRayQueryParameters3D.create(eye, at + way * 0.7, PH.LAYER_WORLD)
			var low := PhysicsRayQueryParameters3D.create(eye + Vector3.DOWN * 0.7, at + Vector3.DOWN * 0.7, PH.LAYER_WORLD)
			var floor_at: Dictionary = feet.call(at)
			if not space.intersect_ray(clear).is_empty() or not space.intersect_ray(low).is_empty() or floor_at.is_empty() or absf(floor_at["position"].y - h.global_position.y) > 0.3:
				continue
			print("[PH] test: %s stands %.0f m in front of %s" % [p.display_name, at.distance_to(eye), h.display_name])
			p.reset_to.rpc_id(p.peer_id, floor_at["position"] + Vector3.UP * 0.1, atan2(way.x, way.z))
			h.reset_to.rpc_id(h.peer_id, h.global_position, atan2(-way.x, -way.z))
			return


static func _wanted(p: Node, keep: String) -> bool:
	return keep != "" and (str(p.display_name) != keep.substr(1) if keep.begins_with("!") else str(p.display_name) == keep)


# ------------------------------------------------------------------ what everybody sees and hears

## A rifle bullet flew `from` there `to` there: whoever of the hunters it just missed hears it go past, on that side.
func went_past(from: Vector3, to: Vector3) -> void:
	var me: Node = game.local_player()
	if me == null or not me.alive or me.team != PH.Team.HUNTER:
		return
	var ear: Vector3 = me.global_position + Vector3.UP * (1.1 if me.crouching else 1.6)
	var at := Geometry3D.get_closest_point_to_segment(ear, from, to)
	var off := at.distance_to(ear)
	if off > PH.BULLET_CRACK or at.distance_to(from) < 4.0 or at.distance_to(to) < 0.3: # (still at the rifle; stopped before us)
		return
	print("[PH] %s: a bullet went past (%.1f m)" % [Net.local_name, off])
	Sfx.play_at(game, "bullet_crack", ear + (at - ear).normalized() * maxf(off, 0.6), lerpf(3.0, -7.0, off / PH.BULLET_CRACK), 9.0)
	me.add_camera_shake(0.5 * (1.0 - off / PH.BULLET_CRACK), 0.16)


## The message that a Last Stand begins: it gets here before the synced head start does.
func announced() -> void:
	calls = 0
	call = {}
	call_at = 0
	if not multiplayer.is_server():
		hold = maxf(hold, head_start(hunters_up()))
		whole = hold
	var me: Node = game.local_player()
	if me != null:
		me.stamina = PH.STAMINA_MAX # (the sniper runs now, the hunters will have to)


## True: this player was found a moment ago and still sees that. The title, the flash and the music come after it
## ("laststand_late"); everybody else gets them now.
func after_film(kind: String) -> bool:
	var me: Node = game.local_player()
	if kind == "laststand_late" or me == null or not me.kill_cam_active(): # (`alive` may come later than this)
		return false
	_late = kind
	return true


func waits() -> bool:
	if _late == "":
		return false
	var me: Node = game.local_player()
	return me != null and me.kill_cam_active()


@rpc("authority", "call_local", "reliable")
func _fight() -> void:
	hold = 0.0
	fight_ms = Time.get_ticks_msec()
	print("[PH] %s: the duel is on" % Net.local_name)
	Sfx.play_ui(self, "duel_go", -4.0)


@rpc("authority", "call_local", "reliable")
func _ended(r: Dictionary) -> void:
	result = r
	_result_ms = Time.get_ticks_msec()
	var says := headline(r, game.local_player())
	print("[PH] %s: the duel ends: %s %s" % [Net.local_name, says[0], says[1]])


## The duel in two lines for the round's headline, told to `me`.
static func headline(r: Dictionary, me: Node) -> PackedStringArray:
	var id: int = me.peer_id if me != null else 0
	var mine: bool = id == int(r["id"])
	var who := "You" if mine else str(r["who"])
	var n := (r["rounds"] as Array).count(DOWN)
	var took := ""
	if n > 0:
		var victim := "you" if id == int(r["victim_id"]) else str(r["victim"])
		took = "%s sniped %s" % [who, victim if n == 1 else (victim + " twice" if bool(r["twice"]) else PH.plural(n, "hunter"))]
	if int(r["won"]) == PH.Team.HUNTER:
		if not r.has("by"):
			return ["Sniper down!", "%s held out for %s." % [who, PH.plural(int(r["secs"]), "second")]]
		var by := "You" if id == int(r["by_id"]) else str(r["by"])
		var say := "%s got %s from %d m after %s." % [by, "you" if mine else r["who"], r["m"], PH.plural(int(r["secs"]), "second")]
		return ["Sniper down!", say + (" %s first." % took if took != "" else "")]
	if bool(r["left"]) and took != "":
		return ["Last one standing!", "%s. %s %d m." % [took, "Longest shot:" if n > 1 else "From", r["longest"]]]
	return ["You got away!" if mine else "The sniper got away!", "%s held out for %s%s." % [who, PH.plural(int(r["secs"]), "second"), " and sniped %s" % took.get_slice(" sniped ", 1) if n > 0 else ""]]


## Somebody came in the middle of it: they are told when the next call is due with the next word to everybody.
func joined() -> void:
	_told = false


@rpc("authority", "call_local", "reliable")
func _next_call(left: float) -> void:
	call_at = Time.get_ticks_msec() + int(left * 1000.0) if left >= 0.0 else 0


@rpc("authority", "call_local", "reliable")
func _called(where: String, at: Vector3, area: bool) -> void:
	calls += 1
	call = {"where": where, "at": at, "area": area, "ms": Time.get_ticks_msec()}
	var me: Node = game.local_player()
	if me == null:
		return
	if me.team == PH.Team.HUNTER:
		print("[PH] %s: told: the sniper is in the %s" % [Net.local_name, where])
		Sfx.play_ui(self, "radio_call", -5.0)
	elif me.armed:
		print("[PH] %s: the hunters were told my room (%s)" % [Net.local_name, where])
		Sfx.play_ui(self, "radio_call", -14.0)


## Whether the room call still stands on the screen.
func call_shown() -> bool:
	return not call.is_empty() and game.phase == PH.Phase.HUNTING and Time.get_ticks_msec() - int(call["ms"]) < int(PH.CALL_SHOWN * 1000.0)


## The trigger was pulled during the head start: the countdown says why nothing happens.
func pressed() -> void:
	if Time.get_ticks_msec() - pressed_ms > 250:
		print("[PH] %s: guns are down (%.1f s)" % [Net.local_name, hold])
	pressed_ms = Time.get_ticks_msec()
