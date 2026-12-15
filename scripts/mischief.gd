class_name Mischief
extends Node3D
## Ways to fool the hunters (1.24.0). A child of the game on every peer; the server checks and counts,
## everybody sees and hears the result.
##   Thrown voice: a hiding prop makes a small taunt come from where it looks. Hunters hear and see just
##   what a real taunt gives them, and a fake prop standing there even does the little dance.
##   Ghosts: a prop that has been found haunts the rest of the round: it makes the lamps near the spot it
##   looks at flicker, or rattles what it looks at (a fake prop, a doorway, a wall). 1.32.0: a rattle rings a toy
##   it looks at (a bell, a phone, the singing fish) and tips a light fake prop over, and other ghosts drift about
##   as small wisps (only ghosts see them).
## If a hunter shoots a fake prop right where that happened, whoever did it gets a point.
## Only fake props and scenery are ever moved, never a player in disguise, and an out hunter cannot haunt.

const LAMP := "lamp"
const RATTLE := "rattle"
const VOICE := "voice"

var game: Node
var _throw_next := 0 # owner: when the next one is ready (ms)
var _haunt_next := {} # owner: kind -> when that is ready again (ms)
var _server_next := {} # server: "peer/kind" -> earliest time (ms) it accepts the next one
var _test_t := 0.0 # --mischief-test
var _test_step := 0
var _test_tries := 0
var _lures: Array = [] # server: [spot, peer, time (ms), kind] that a hunter may still fall for
var _wisp_t := 0.0 # ghosts: when the other ghosts' wisps puff next


static func cooldown(kind: String) -> float:
	return PH.HAUNT_LAMP_COOLDOWN if kind == LAMP else (PH.HAUNT_RATTLE_COOLDOWN if kind == RATTLE else PH.THROW_COOLDOWN)


func _ready() -> void:
	set_process(Net.args.has("mischief-test"))


## Test hook (smoke MI, screenshots): the local prop throws its voice at a fake prop; once found it flies to
## a lamp, makes it flicker, then flies to a fake prop and rattles it.
func _process(delta: float) -> void:
	var me: Node = game.local_player()
	if me == null or me.team != PH.Team.PROP or game.phase != PH.Phase.HUNTING:
		return
	_friends(me, delta)
	_test_t += delta
	if me.alive:
		if _test_step == 0 and _test_t > 2.5:
			for d in _test_spots(me, 5.0, 20.0):
				_look(me, d.global_position + Vector3.UP * PropLibrary.size(int(d.get_meta("prop_id", 0))).y * 0.5)
				var to := _aim(me, PH.THROW_RANGE)
				if not to.is_empty() and to[1] == str(d.get_path()):
					_test_step = 1
					throw_voice(me)
					throw_voice(me) # too early: nothing may happen
					_throw.rpc_id(1, to[0], to[1]) # ... not even for somebody who skips the check
					return
		return
	if not is_ghost(me):
		_test_t = 0.0
		return
	if _test_step < 2 and _test_t > 0.5:
		_test_step = 2
		_test_t = 0.0
		if not me.free_cam:
			me._toggle_free_cam()
		for d in _test_spots(me, 0.0, 200.0):
			if not MapRooms.has_lamp(d.global_position):
				continue
			_test_stand(me, d.global_position)
			var to := _aim(me, PH.HAUNT_RANGE) # (a wall in between may hide both the thing and its lamp)
			if not to.is_empty() and not to[2] and MapRooms.has_lamp(to[0]):
				break
	elif _test_step == 2 and _test_t > 1.0:
		_test_step = 3
		haunt(me, LAMP)
	elif _test_step == 3 and _test_t > 5.0:
		_test_step = 4
		for d in _test_spots(me, 0.0, 200.0).slice(_test_tries * 4):
			if not _somebody_near(d.global_position):
				_test_stand(me, d.global_position)
				var to := _aim(me, PH.HAUNT_RANGE)
				if not to.is_empty() and to[1] == str(d.get_path()):
					break
	elif _test_step == 4 and _test_t > 6.0:
		_test_step = 5
		haunt(me, RATTLE)
		if wait_left(RATTLE) <= 0.0 and _test_tries < 3: # nothing there to rattle after all: stand somewhere else
			_test_tries += 1
			_test_step = 3
			_test_t = 5.0


func _test_spots(me: Node, from: float, to: float) -> Array:
	var out := get_tree().get_nodes_in_group("decoy").filter(func(d: Node3D) -> bool:
		var far := d.global_position.distance_to(me.global_position)
		return far >= from and far <= to)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(me.global_position) < b.global_position.distance_squared_to(me.global_position))
	return out


func _test_stand(me: Node, at: Vector3) -> void:
	me.position = at + Vector3(1.6, 0.4, 1.6)
	me.reset_physics_interpolation()
	_look(me, at + Vector3.UP * 0.3)


func _look(me: Node, at: Vector3) -> void:
	for i in 3: # (the camera moves round the head while it turns)
		var dir: Vector3 = (at - me.camera.global_position).normalized()
		me.head.rotation = Vector3(asin(clampf(dir.y, -1.0, 1.0)), atan2(-dir.x, -dir.z), 0)
		me.spring.force_update_transform()


## Server: a new round.
## Ghosts see the other ghosts as a soft wisp where their camera floats (nobody alive ever does).
func _friends(me: Node, delta: float) -> void:
	_wisp_t -= delta
	if _wisp_t > 0.0 or not is_ghost(me) or DisplayServer.get_name() == "headless":
		return
	_wisp_t = PH.GHOST_WISP_EVERY
	for p in game.all_players():
		if p != me and not p.alive and p.team == PH.Team.PROP and p.sync_pos.is_finite() and p.sync_pos.distance_to(me.camera.global_position) < 40.0:
			Fx.wisp(game, p.sync_pos)


func reset() -> void:
	_server_next.clear()
	_lures.clear()


# ------------------------------------------------------------------ the local player

## Are we a ghost now? (Found props only, while the hunt is on and the kill camera is over.)
func is_ghost(me: Node) -> bool:
	return me != null and not me.alive and me.team == PH.Team.PROP and game.phase == PH.Phase.HUNTING \
		and not me.kill_cam_active()


## Seconds until this is ready again (0 = now).
func wait_left(kind: String) -> float:
	var at: int = _throw_next if kind == VOICE else int(_haunt_next.get(kind, 0))
	return maxf((at - Time.get_ticks_msec()) / 1000.0, 0.0)


func throw_voice(me: Node) -> void:
	if not me.alive or me.team != PH.Team.PROP or me.armed or me.throws_left <= 0:
		return
	if game.phase != PH.Phase.HUNTING:
		if game.phase == PH.Phase.HIDING:
			game.notice("Save it for the hunt - nobody is listening yet.")
		return
	if wait_left(VOICE) > 0.0:
		return
	var to := _aim(me, PH.THROW_RANGE)
	if to.is_empty():
		game.notice("Look at a spot nearer to you to throw your voice there.")
		return
	_throw_next = Time.get_ticks_msec() + int(PH.THROW_COOLDOWN * 1000.0)
	_throw.rpc_id(1, to[0], to[1])


func haunt(me: Node, kind: String) -> void:
	if not is_ghost(me) or wait_left(kind) > 0.0:
		return
	if me.eyes_of() != null: # (1.32.0) not from behind the sniper's own eyes: that would rattle things next to them
		game.notice("Fly your own camera to haunt (%s)" % Net.key_text("free_cam"))
		return
	var to := _aim(me, PH.HAUNT_RANGE)
	if to.is_empty():
		game.notice("Too far away - fly closer.")
		return
	if to[2] or (kind == RATTLE and _somebody_near(to[0])): # (telling the ghost is fine, it sees everybody anyway)
		game.notice("Somebody is hiding there - haunt something else.")
		return
	if kind == LAMP and not MapRooms.has_lamp(to[0]):
		game.notice("No lamp near there.")
		return
	_haunt_next[kind] = Time.get_ticks_msec() + int(cooldown(kind) * 1000.0)
	_haunt.rpc_id(1, kind, to[0], to[1])


## A ghost's noise must not give a living prop away.
func _somebody_near(at: Vector3, keep_off := PH.HAUNT_KEEP_OFF) -> bool:
	for p in game.all_players():
		if p.alive and p.team == PH.Team.PROP and not p.armed and p.global_position.distance_to(at) < keep_off:
			return true
	return false


## A practice bot (or a test) picks its spot itself instead of looking at it. Returns whether it was sent.
func bot_throw(me: Node, d: Node3D) -> bool:
	if me.throws_left <= 0 or wait_left(VOICE) > 0.0 or d.global_position.distance_to(me.global_position) > PH.THROW_RANGE - 2.0:
		return false
	_throw_next = Time.get_ticks_msec() + int(PH.THROW_COOLDOWN * 1000.0)
	_throw.rpc_id(1, d.global_position, str(d.get_path()))
	return true


func bot_haunt(me: Node, d: Node3D, kind: String) -> bool:
	if not is_ghost(me) or wait_left(kind) > 0.0 or _somebody_near(d.global_position) \
			or d.global_position.distance_to(me.global_position) > PH.HAUNT_RANGE or (kind == LAMP and not MapRooms.has_lamp(d.global_position)):
		return false
	_haunt_next[kind] = Time.get_ticks_msec() + int(cooldown(kind) * 1000.0)
	_haunt.rpc_id(1, kind, d.global_position, str(d.get_path()))
	return true


## What the camera looks at: [spot, path of the fake prop there ("" = none), is it a player in disguise?].
func _aim(me: Node, reach: float) -> Array:
	var cam: Camera3D = me.camera
	var from := cam.global_position
	var dir := -cam.global_basis.z
	var skip: Array[RID] = [me.get_rid()]
	for p in game.all_players():
		if p.team == PH.Team.HUNTER or p.armed:
			skip.append(p.get_rid())
	var hit := HitShape.cast(get_world_3d().direct_space_state, from, from + dir * reach,
		PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS, skip)
	if hit.is_empty():
		return []
	var c: Object = hit["collider"]
	var at: Vector3 = hit["position"]
	if c is CharacterBody3D:
		return [at, "", true]
	var what := _decoy_at(c, at)
	return [what.global_position if what != null else at, str(what.get_path()) if what != null else "", false]


## The fake prop that was hit, or one standing right by the spot.
func _decoy_at(c: Object, at: Vector3) -> Node3D:
	if c is Node3D and (c as Node3D).is_in_group("decoy"):
		return c
	var best: Node3D = null
	var best_d := 1.1
	for d: Node3D in get_tree().get_nodes_in_group("decoy"):
		var dist := d.global_position.distance_to(at)
		if dist < best_d:
			best_d = dist
			best = d
	return best


# ------------------------------------------------------------------ server

func _allowed(peer: int, kind: String) -> Node:
	var p: Node = game.get_player(peer)
	if p == null or game.phase != PH.Phase.HUNTING or p.team != PH.Team.PROP:
		return null
	var key := "%d/%s" % [peer, kind]
	var now := Time.get_ticks_msec()
	if now < int(_server_next.get(key, 0)):
		print("[PH] %s refused: %s again too soon" % [p.display_name, kind])
		return null
	_server_next[key] = now + int((cooldown(kind) - 0.5) * 1000.0) # (half a second of slack for the network)
	return p


@rpc("any_peer", "call_local", "reliable")
func _throw(at: Vector3, path: String) -> void:
	if not multiplayer.is_server():
		return
	var p := _allowed(multiplayer.get_remote_sender_id(), VOICE)
	if p == null or not p.alive or p.armed or p.throws_left <= 0 or not at.is_finite() \
			or at.distance_to(p.global_position) > PH.THROW_RANGE + 6.0:
		return
	p.throws_left -= 1
	p.last_taunt_ms = Time.get_ticks_msec() # it has made itself heard: no automatic taunt for a while
	_remember(at, p.peer_id, VOICE)
	game.jobs.threw(p)
	print("[PH] %s threw its voice %.1f m away (%d left)" % [p.display_name, at.distance_to(p.global_position), p.throws_left])
	_thrown.rpc(at, path, Progress.taunt_in(p.wear) if Progress.taunt_in(p.wear) >= 0 else randi() % PH.TAUNT_KINDS)


@rpc("any_peer", "call_local", "reliable")
func _haunt(kind: String, at: Vector3, path: String) -> void:
	if not multiplayer.is_server() or not (kind == LAMP or kind == RATTLE):
		return
	var p := _allowed(multiplayer.get_remote_sender_id(), kind)
	if p == null or p.alive or not at.is_finite() or at.distance_to(p.sync_pos) > PH.HAUNT_RANGE + 8.0:
		return
	var what := "fake prop" if not path.is_empty() else MapBuilder.room_at(game.map_id, at)
	if kind == RATTLE:
		if _somebody_near(at):
			return
		var toy := MapSounds.toy_near(at, PH.GHOST_TOY_REACH)
		if toy >= 0 and path.is_empty(): # (1.32.0) a bell, a phone, the fish: it rings as if shot
			what = "rings the %s" % MapSounds.toy_name(toy)
			_ring.rpc(toy)
		var d := get_node_or_null(NodePath(path)) as Node3D if not path.is_empty() else null
		if d != null and d is StaticBody3D and d.is_in_group("decoy") and not d.is_in_group("clone") \
				and not _somebody_near(at, PH.GHOST_TIP_KEEP_OFF) and PropLibrary.size(int(d.get_meta("prop_id", 0))).y <= PH.GHOST_TIP_TALLEST:
			var away := Vector3(at.x - p.sync_pos.x, 0.0, at.z - p.sync_pos.z).normalized()
			game.tumble.shot(d, at + Vector3.UP * PropLibrary.size(int(d.get_meta("prop_id", 0))).y * 0.8, away * Tumble.PELLET)
			what = "tips a fake prop"
	_remember(at, p.peer_id, kind) # (1.32.0: a flicker that makes a hunter shoot a fake there pays too)
	print("[PH] ghost %s: %s (%s)" % [p.display_name, "lamps" if kind == LAMP else "rattle", what])
	_haunted.rpc(kind, at, path)


@rpc("authority", "call_local", "reliable")
func _ring(toy: int) -> void:
	MapSounds.ring(game, toy)


func _remember(at: Vector3, peer: int, kind: String) -> void:
	_lures.append([at, peer, Time.get_ticks_msec(), kind])
	if _lures.size() > 24:
		_lures.pop_front()


## Server: a hunter shot a fake prop at `at`. Somebody who lured them there gets a point, once per lure.
func decoy_shot(at: Vector3, hunter := 0) -> void:
	var now := Time.get_ticks_msec()
	for i in range(_lures.size() - 1, -1, -1):
		var l: Array = _lures[i]
		if now - int(l[2]) > int(PH.LURE_TIME * 1000.0):
			_lures.remove_at(i)
			continue
		if (l[0] as Vector3).distance_to(at) > PH.LURE_RANGE:
			continue
		_lures.remove_at(i)
		var p: Node = game.get_player(int(l[1]))
		if p == null:
			continue
		p.score += PH.SCORE_LURE
		print("[PH] %s fooled a hunter (%s, +%d)" % [p.display_name, l[3], PH.SCORE_LURE])
		game._notify.rpc_id(p.peer_id, "lured")
		game.note_lure(p, str(l[3]))
		game.play.note_lure(p, hunter, at, str(l[3]))
		return


# ------------------------------------------------------------------ what everybody sees and hears

@rpc("authority", "call_local", "reliable")
func _thrown(at: Vector3, path: String, sound: int) -> void:
	var tier: Dictionary = PH.TAUNT_TIERS[0]
	var db := float(tier["db"])
	Sfx.play_at(game, "taunt%d" % clampi(sound, 0, PH.TAUNT_ALL - 1), at + Vector3.UP * 0.5, db, 6.0 + db * 0.5, true)
	game.play.saw("voice", [at, sound])
	_heard(at)
	var tall := 0.3
	var d := get_node_or_null(NodePath(path)) as Node3D if not path.is_empty() else null
	if d != null and d.is_in_group("decoy"):
		tall = PropLibrary.size(int(d.get_meta("prop_id", 0))).y
		if not Fx.off():
			PropAnim.dance_decoy(d, 0)
	var me: Node = game.local_player()
	if me and me.team == PH.Team.HUNTER and me.alive:
		mark(game, at + Vector3.UP * (tall + 0.6), float(tier["marker"]))
	print("[PH] %s: a voice came from %s" % [Net.local_name, MapBuilder.room_at(game.map_id, at + Vector3.UP * 0.2)])


@rpc("authority", "call_local", "reliable")
func _haunted(kind: String, at: Vector3, path: String) -> void:
	game.play.saw("haunt", [at, kind])
	if kind == LAMP:
		MapRooms.haunt(at, PH.HAUNT_LAMP_TIME)
		Sfx.play_at(game, "ghost_lamp", at, 2.0, 8.0, true)
	else:
		_heard(at)
		var d := get_node_or_null(NodePath(path)) as Node3D if not path.is_empty() else null
		if d != null and d.is_in_group("decoy"):
			Sfx.play_at(game, "ghost_rattle", at + Vector3.UP * 0.3, 3.0, 7.0, true)
			if not Fx.off():
				PropAnim.shake_decoy(d)
				Fx.floor_dust(game, at, maxf(PropLibrary.size(int(d.get_meta("prop_id", 0))).x * 0.5, 0.2))
		else:
			Sfx.play_at(game, "ghost_door" if _by_doorway(at) else "ghost_knock", at, 4.0, 8.0, true)
	if not Fx.off():
		Fx.wisp(game, at + Vector3.UP * 0.4)
	print("[PH] %s: haunted (%s)" % [Net.local_name, kind])


## Practice bots hunt by ear.
func _heard(at: Vector3) -> void:
	game.taunt_log.append([at, Time.get_ticks_msec()])
	if game.taunt_log.size() > 32:
		game.taunt_log = game.taunt_log.slice(-16)


func _by_doorway(at: Vector3) -> bool:
	for d: Array in MapBuilder._def(game.map_id).get("doorways", []):
		var floor_y := float(d[4]) if d.size() > 4 else 0.0
		if (d[0] as Vector2).distance_to(Vector2(at.x, at.z)) < float(d[1]) * 0.5 + 1.0 and at.y > floor_y - 0.3 and at.y < floor_y + 3.2:
			return true
	return false


## Hunters see a "?" float up where a taunt came from (through walls, briefly).
static func mark(parent: Node, at: Vector3, time: float, big := false) -> void:
	var l := Label3D.new()
	l.text = "?!" if big else "?"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 120 if big else 96
	l.outline_size = 16
	l.pixel_size = 0.008
	l.modulate = Color(1.0, 0.85, 0.2)
	parent.add_child(l)
	l.global_position = at
	if "hud" in parent and parent.hud:
		parent.hud.heard(at, time, big) # (outside the picture: an arrow points there)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.0, time)
	tw.tween_property(l, "modulate:a", 0.0, time)
	tw.chain().tween_callback(l.queue_free)
