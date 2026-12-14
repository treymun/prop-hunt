class_name Spectator
extends Node
## Watching after you are out (1.29.0). Lives on the own screen only: a child of the local player, made the first time
## it is out, called from player._spectate (tick) and player._process (frame).
##
##   Eyes:   the Last Stand through the sniper's own eyes: rifle, scope, zoom. Found props (and who waits to join)
##           get it by itself once. Never a hunter who is out, and never a found prop who hunts later in the round.
##   Behind: over the shoulder of who is watched. It starts behind their look and follows it lazily until the mouse
##           moves the view. It never goes through a wall and does not hide behind a post. Pushed right up against them it
##           does not look through their insides: they step out of the picture (_aside).
##   Free:   the camera flies (player.free_cam).

const LINGER := 1.3 # s the picture stays when the one we watch goes down
const LINGER_LAST := 2.8 # ... and when it was the sniper: the round is over, the film comes next
const TURN := 0.55 # s the view behind somebody takes to come round to where they look
const TURN_MOST := 2.4 # rad/s: somebody who flicks round does not swing the whole picture
const SHOULDER := 0.38
const ROUND := 0.17 # radius of the ball that has to fit between them and the camera
const TIPS := [0.0, 0.3, 0.6, 0.9] # how much steeper to look down when things stand close behind them
const ASIDE := 0.45 # m between the camera and somebody's skin: closer, and they are out of the picture...
const ASIDE_BACK := 0.7 # ...until there is this much again
const LATE := 0.075 # s the sniper's eyes are behind what arrived: two looks of 30 a second, so one is always known ahead
const LATE_MOST := 0.17

var eyes := false # the sniper's eyes; otherwise behind somebody, or free (me.free_cam)
var comes_back := false # out, but back in a moment: found props as hunters, a lone hunter once (they watch hunters only)
var back_ms := 0 # ...and when
var gun: ViewGun = null

var me: CharacterBody3D
var game: Node
var _t: Node3D = null # who the picture shows
var _shown: Node3D = null # the sniper whose body is away while we look out of its eyes
var _duel_seen := 0 # the duel (its sniper) that already had its turn
var _linger := 0.0
var _cut := true # the next picture starts afresh
var _auto := true # the mouse was not touched yet
# behind
var _yaw := 0.0
var _pitch := 0.0
var _turn := Vector2.ZERO # rad/s
var _pivot := Vector3.ZERO
var _high := 1.5
var _far := 3.0
var _dist := 3.0
var _tip := 0.0
var _tip_want := 0.0
var _tip_next := 0.0
var _wait := 0.0 # s before the camera may move out again
var _aside := [] # the parts of a body that is out of the picture: [the part, how it casts its shadow]
# eyes
var _looks: Array = [] # what came in: [the sender's clock, place, yaw (unwound), pitch, speed of those three or null]
var _now := 0.0
var _lag := 0.0 # our clock minus theirs
var _wobble := 0.0
var _delay := LATE
var _ahead := 0.0 # a shot shows at once: the view catches up with it
var _eye := 1.6
var _foot := 0.0
var _was := Vector2.ZERO # the look of the picture before
var _hp := 0
var _jolt := 0.0
var _test := 0.0 # --bot-view
var _log := [0, 0.0, 0.0, 0.0, 0.0, 0.0] # --smooth-log


func _init(player: CharacterBody3D, g: Node) -> void:
	name = "Spectator"
	me = player
	game = g


func _exit_tree() -> void:
	_give_back()


# ------------------------------------------------------------------ whom, and from where

## Who is worth watching first: the sniper of a Last Stand, else the prop a hunter is closest to; an out hunter gets
## the nearest hunter.
static func best(g: Node, p: Node, living: Array) -> Node:
	var sniper: Node = g.duel.sniper()
	if sniper != null and living.has(sniper):
		return sniper
	var hunters := living.filter(func(q: Node) -> bool: return q.team == PH.Team.HUNTER)
	var props := living.filter(func(q: Node) -> bool: return q.team == PH.Team.PROP)
	var near := func(list: Array, to: Vector3) -> float:
		return list.reduce(func(d: float, q: Node) -> float: return minf(d, q.global_position.distance_to(to)), INF)
	var out: Node = living[0]
	var least := INF
	for q: Node in (living if props.is_empty() else props):
		var d: float = near.call([p], q.global_position) if props.is_empty() or hunters.is_empty() else near.call(hunters, q.global_position)
		if d < least:
			least = d
			out = q
	return out


func eyes_allowed() -> bool:
	var s: Node = game.duel.sniper()
	if s == null or not s.alive or not s.armed or me.alive or me.team == PH.Team.HUNTER:
		return false
	if me.team == PH.Team.PROP and (comes_back or game.found_join or game.infection):
		return false # (a hunter in a moment: may not know where the sniper is)
	return game.phase == PH.Phase.HUNTING or (game.phase == PH.Phase.ROUND_OVER and not game.moments.filming())


## The sniper whose eyes we look through right now.
func looks_through() -> Node:
	return _t if eyes and _linger <= 0.0 and _t != null and is_instance_valid(_t) else null


## Who the camera stands behind.
func watched() -> Node:
	return _t if not me.free_cam and _t != null and is_instance_valid(_t) else null


## Whoever was watched just went down: the picture stays with them for a moment.
func lingers_on() -> Node:
	return _t if _linger > 0.0 and _t != null and is_instance_valid(_t) else null


## The key: the sniper's eyes, behind somebody, free.
func next_view() -> void:
	if eyes:
		_leave_eyes()
		_say("behind")
	elif not me.free_cam:
		var at: Transform3D = me.camera.global_transform
		var headless := DisplayServer.get_name() == "headless"
		me.free_cam = true
		_give_back()
		me.head.position.y = 1.6
		me.spring.spring_length = 0.0
		if not headless: # it takes off from where the picture is
			me.position = at.origin - Vector3.UP * 1.6
			var look := at.basis.get_euler()
			me.head.rotation = Vector3(clampf(look.x, -1.45, 1.45), look.y, 0.0)
		me.camera.transform = Transform3D.IDENTITY
		me.camera.fov = Settings.fov
		print("[PH] %s: free cam on" % Net.local_name)
	else:
		me.free_cam = false
		_cut = true
		print("[PH] %s: free cam off" % Net.local_name)
		if eyes_allowed():
			me.spectate_id = game.last_stand_id
			eyes = true
			_say("eyes")


## Out of the sniper's head: its body is there again, the rifle in front of our eyes is gone.
func _leave_eyes() -> void:
	eyes = false
	_cut = true
	_give_back()


## Somebody else was chosen: the sniper through its eyes, everybody else from behind.
func chosen() -> void:
	_linger = 0.0
	if eyes_allowed() and me.spectate_id == game.last_stand_id:
		eyes = true
	elif eyes:
		_leave_eyes()


## The server said: out, but back in `s` seconds. It may get here before `alive` does.
func returns_in(s: float) -> void:
	comes_back = true
	back_ms = Time.get_ticks_msec() + int(s * 1000.0)


## Back in the game (or a new round): whom we watched last time says nothing about the next time.
func back() -> void:
	comes_back = false
	_duel_seen = 0
	me.spectate_id = 0
	rest()


func moved() -> void:
	_auto = false


func _say(what: String) -> void:
	var s: Node = game.duel.sniper()
	print("[PH] %s: watching %s" % [Net.local_name, "through the sniper's eyes (%s)" % s.display_name if what == "eyes" and s != null else "from behind"])


# ------------------------------------------------------------------ once a tick

func tick(delta: float) -> void:
	if game.last_stand_id == 0:
		_duel_seen = 0
	elif _duel_seen != game.last_stand_id and eyes_allowed():
		_duel_seen = game.last_stand_id
		me.free_cam = false
		me.spectate_id = game.last_stand_id
		_linger = 0.0
		eyes = not Net.args.has("watch-behind") # (screenshot hook)
		_say("eyes" if eyes else "behind")
	if Net.args.has("bot-view") and _t != null and (eyes or _test > 1.5):
		_test_key(delta)
	if _linger > 0.0:
		_linger -= delta
		if _linger <= 0.0 or me.free_cam or not is_instance_valid(_t):
			_linger = 0.0
			_t = null
			_cut = true
		return
	var to: Node = me.spectate_target()
	if _t != null and to != _t and not me.free_cam and is_instance_valid(_t) and not _t.alive and _t.is_inside_tree():
		_linger = LINGER_LAST if _t.peer_id == game.last_stand_id or game.phase == PH.Phase.ROUND_OVER else LINGER
		if eyes: # out of the body that falls: a step behind where it stood, looking down at it
			_auto = false
			_pivot = Vector3(me.camera.global_position.x, _foot, me.camera.global_position.z)
			me.head.rotation = Vector3(-0.4, me.head.rotation.y, 0.0)
			_leave_eyes()
		return
	if eyes and (to == null or to.peer_id != game.last_stand_id or not eyes_allowed()):
		_leave_eyes()
	if to != _t:
		_watch(to)
	if to == null:
		return
	# The player itself rides along: the room, the map, the ears and the ghost's tricks go by it.
	me.position = to.global_position
	me.head.position.y = to.head.position.y
	me.spring.spring_length = 0.0


## --bot-view (smoke DU): 1.5 s into the sniper's eyes the camera key is pressed once; half a second later: what is there to see?
func _test_key(delta: float) -> void:
	var was := _test
	_test += delta
	if was <= 1.5 and _test > 1.5:
		print("[PH] %s: in the sniper's eyes: its body in the picture %s, its rifle in front of us %s" % [Net.local_name, _t.model.visible, gun != null and gun.shown])
		me._toggle_free_cam()
	elif _test > 2.0:
		Net.args.erase("bot-view")
		print("[PH] %s: after the camera key: its body in the picture %s, its rifle in front of us %s" % [Net.local_name, _t.model.visible, gun != null and gun.shown])


func _watch(to: Node) -> void:
	_give_back()
	if _t != null and is_instance_valid(_t):
		var old: Node = _t.get_node_or_null("InputSync")
		if old != null and old.synchronized.is_connected(_look_came):
			old.synchronized.disconnect(_look_came)
	_t = to
	_cut = true
	_auto = true
	_looks.clear()
	if to != null and not to.is_multiplayer_authority():
		var its := to.get_node("InputSync") as MultiplayerSynchronizer
		if not its.synchronized.is_connected(_look_came): # (in the shooter modes one is out more than once)
			its.synchronized.connect(_look_came)


## Everything of theirs back the way it was.
func _give_back() -> void:
	if _shown != null and is_instance_valid(_shown):
		_shown.model.visible = _shown.alive
	_shown = null
	if gun != null:
		gun.shown = false
		gun.frame(0.0)
	_step_aside(false)


## We are back in the game, or a film has the screen.
func rest() -> void:
	if _t != null or _shown != null:
		_watch(null)
	eyes = false
	_linger = 0.0
	me.camera.position = Vector3.ZERO


# ------------------------------------------------------------------ every picture

func frame(delta: float) -> void:
	_now += delta
	if DisplayServer.get_name() == "headless" or me.free_cam or _t == null or not is_instance_valid(_t):
		return
	if eyes:
		_frame_eyes(delta)
	else:
		_frame_behind(delta)


# ---- behind somebody

func _frame_behind(delta: float) -> void:
	var there: bool = _linger <= 0.0
	var form: int = _t.current_form()
	var size := PropLibrary.size(form) if form >= 0 else Vector3(0.7, 1.75, 0.7)
	var high: float = clampf(size.y * 0.75, 0.2, 2.2) if form >= 0 else (1.05 if _t.crouching else 1.5)
	var far := clampf(1.7 + maxf(size.y, Vector2(size.x, size.z).length() * 0.8) * 0.95, 2.1, 4.6) if form >= 0 else 2.9
	var at: Vector3 = _t.drawn_at() if there else _pivot
	if not there: # the one we watched went down: the picture stays where it was, a step further off
		high = 0.9
		far = maxf(_far, 3.4)
	if _cut:
		_high = high
		_far = far
		_tip_next = 0.0
		_turn = Vector2.ZERO
		if _auto:
			_yaw = _t.sync_look.y
			_pitch = _lean(_t.sync_look.x)
		me.camera.fov = Settings.fov
	_high = lerpf(_high, high, 1.0 - exp(-delta * (7.0 if there else 3.0)))
	_far = lerpf(_far, far, 1.0 - exp(-delta * 4.0))
	if there:
		_pivot = Vector3(at.x, at.y if _cut or absf(at.y - _pivot.y) > 1.2 else lerpf(_pivot.y, at.y, 1.0 - exp(-delta * 14.0)), at.z) # (a step up is not a jolt)
	if _auto:
		if there:
			_yaw = wrapf(_yaw, -PI, PI)
			var to := _yaw + angle_difference(_yaw, _t.sync_look.y)
			var a := _ease(_yaw, _turn.x, to, TURN, delta)
			_turn.x = clampf(a.y, -TURN_MOST, TURN_MOST)
			_yaw = _yaw + clampf(a.x - _yaw, -TURN_MOST * delta, TURN_MOST * delta)
			var b := _ease(_pitch, _turn.y, _lean(_t.sync_look.x), TURN * 1.6, delta)
			_turn.y = b.y
			_pitch = b.x
		me.head.rotation = Vector3(_pitch, _yaw, 0.0)
	else:
		_yaw = me.head.rotation.y
		_pitch = me.head.rotation.x
	var space := me.get_world_3d().direct_space_state
	var from := _pivot + Vector3.UP * _high
	_tip_next -= delta
	if _tip_next <= 0.0:
		_tip_next = 0.15
		_tip_want = _best_tip(space, from)
	_tip = _tip_want if _cut else lerpf(_tip, _tip_want, 1.0 - exp(-delta * 3.5))
	var look := Basis.from_euler(Vector3(clampf(_pitch - _tip, -1.45, 1.45), _yaw, 0.0))
	if form < 0 and there: # over the right shoulder, if there is room for it
		from += look.x * SHOULDER * _room(space, from, look.x, SHOULDER)
	var safe := _room(space, from, look.z, _far) * _far
	var want := safe
	var beside := 0 # sides where it is free as well: then it is only a post
	for a: float in [-0.5, -0.24, -0.1, 0.1, 0.24, 0.5]: # what is about to come between
		var d := _ray(space, from, look.z.rotated(look.y, a), _far)
		if absf(a) < 0.2:
			beside += 1 if d > safe + 0.4 else 0
		else:
			want = minf(want, lerpf(d, _far, absf(a) / 0.75))
	if _cut:
		_dist = want
		_wait = 0.0
	elif want < _dist:
		_dist = lerpf(_dist, want, 1.0 - exp(-delta * (16.0 if want >= safe else 9.0)))
		_wait = 0.35
	else:
		_wait -= delta
		if _wait <= 0.0:
			_dist = lerpf(_dist, want, 1.0 - exp(-delta * 2.2))
	if beside < 2: # a wall: never behind it, not for one picture
		_dist = minf(_dist, safe)
	var eye := from + look.z * maxf(_dist, 0.06)
	me.camera.global_transform = Transform3D(look, eye)
	me.camera.fov = lerpf(me.camera.fov, Settings.fov, 1.0 - exp(-delta * 12.0))
	var skin := Vector2(eye.x - _pivot.x, eye.z - _pivot.z).length() - (0.35 if form < 0 else maxf(size.x, size.z) * 0.5)
	if eye.y > _pivot.y + size.y: # (it looks down on them)
		skin = maxf(skin, eye.y - _pivot.y - size.y)
	_step_aside(there and skin < (ASIDE if _aside.is_empty() else ASIDE_BACK))
	_cut = false


## How steep the view behind somebody is who looks up or down by `pitch`: half of it, and a little from above.
func _lean(pitch: float) -> float:
	return clampf(pitch * 0.5 - 0.16, -0.8, 0.35)


## The flattest view from which there is room for the camera.
func _best_tip(space: PhysicsDirectSpaceState3D, from: Vector3) -> float:
	var best_tip := 0.0
	var most := -1.0
	for t: float in TIPS:
		if _pitch - t < -1.35:
			break
		var d := _room(space, from, Basis.from_euler(Vector3(_pitch - t, _yaw, 0.0)).z, _far)
		if absf(t - _tip_want) < 0.01:
			d += 0.12 # (stay with it if it is as good)
		if d > 0.72:
			return t
		if d > most + 0.1:
			most = d
			best_tip = t
	return best_tip


## How much of `reach` a ball can go that way (0..1).
func _room(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, reach: float) -> float:
	var ball := SphereShape3D.new()
	ball.radius = ROUND
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = way * reach
	q.collision_mask = PH.LAYER_WORLD
	var out := space.cast_motion(q)
	if out.is_empty() or out[0] > 0.0:
		return 1.0 if out.is_empty() else out[0]
	return maxf(_ray(space, from, way, reach) - ROUND, 0.0) / reach # it starts inside something (a prop in a shelf)


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, reach: float) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * reach, PH.LAYER_WORLD))
	return reach if hit.is_empty() else from.distance_to(hit["position"])


## The camera is pushed right up against them: their shadow stays, they do not fill the picture.
func _step_aside(on: bool) -> void:
	if on == not _aside.is_empty():
		return
	if not on:
		for part: Array in _aside:
			if is_instance_valid(part[0]):
				part[0].cast_shadow = part[1]
		_aside.clear()
		return
	for n: GeometryInstance3D in _t.model.find_children("*", "GeometryInstance3D", true, false):
		_aside.append([n, n.cast_shadow])
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## A soft spring towards `to`: [where it is now, how fast].
static func _ease(x: float, v: float, to: float, time: float, delta: float) -> Vector2:
	var w := 2.0 / time
	var e := exp(-w * delta)
	var d := x - to
	var k := (v + d * w) * delta
	return Vector2(to + (d + k) * e, (v - k * w) * e)


# ---- through the sniper's eyes

## A look of theirs arrived, with the time on their clock.
func _look_came() -> void:
	if _t == null or not is_instance_valid(_t):
		return
	var s: Vector3 = _t.sync_look
	var at: Vector3 = _t.sync_pos
	var yaw := s.y
	if not _looks.is_empty():
		var last: Array = _looks[-1]
		if s.z < float(last[0]) - 1.0 or s.z > float(last[0]) + 1.0 or at.distance_to(last[1]) > 3.0:
			_looks.clear() # put somewhere else
			_cut = true
		elif s.z <= float(last[0]):
			return
		else:
			yaw = float(last[2]) + angle_difference(float(last[2]), s.y)
	_looks.append([s.z, at, yaw, s.x, null])
	if _looks.size() > 14:
		_looks.pop_front()
	var late := _now - s.z
	if _looks.size() == 1 or absf(late - _lag) > 0.3:
		_lag = late
		_wobble = 0.0
	else:
		_wobble = lerpf(_wobble, absf(late - _lag), 0.06)
		_lag += (late - _lag) * 0.03


## Where they were and looked at `t` on their clock: a smooth line through what came in.
func _look_at(t: float) -> Array:
	var n := _looks.size()
	if n == 1 or t <= float(_looks[0][0]):
		return [_looks[0][1], _looks[0][2], _looks[0][3], Vector3.ZERO]
	if t >= float(_looks[-1][0]):
		return [_looks[-1][1], _looks[-1][2], _looks[-1][3], Vector3.ZERO]
	var i := n - 2
	while float(_looks[i][0]) > t:
		i -= 1
	var a: Array = _looks[i]
	var b: Array = _looks[i + 1]
	_speed_of(i)
	_speed_of(i + 1)
	var h := float(b[0]) - float(a[0])
	var u := (t - float(a[0])) / h
	var va: Array = a[4]
	var vb: Array = b[4]
	var f := [(1.0 + 2.0 * u) * (1.0 - u) * (1.0 - u), u * (1.0 - u) * (1.0 - u) * h, u * u * (3.0 - 2.0 * u), u * u * (u - 1.0) * h]
	var at: Vector3 = (a[1] as Vector3) * f[0] + (va[0] as Vector3) * f[1] + (b[1] as Vector3) * f[2] + (vb[0] as Vector3) * f[3]
	return [at, float(a[2]) * f[0] + float(va[1]) * f[1] + float(b[2]) * f[2] + float(vb[1]) * f[3],
		float(a[3]) * f[0] + float(va[2]) * f[1] + float(b[3]) * f[2] + float(vb[2]) * f[3], (va[0] as Vector3).lerp(vb[0], u)]


## How fast it goes there. Once it was used it stays: what comes in later bends only the way that lies ahead.
func _speed_of(i: int) -> void:
	if _looks[i][4] != null:
		return
	var a: Array = _looks[maxi(i - 1, 0)]
	var b: Array = _looks[mini(i + 1, _looks.size() - 1)]
	var h := maxf(float(b[0]) - float(a[0]), 0.001)
	_looks[i][4] = [((b[1] as Vector3) - (a[1] as Vector3)) / h, (float(b[2]) - float(a[2])) / h, (float(b[3]) - float(a[3])) / h]


func _frame_eyes(delta: float) -> void:
	var own: bool = _t.is_multiplayer_authority()
	var cam: Camera3D = me.camera
	if _shown != _t:
		_shown = _t
		_step_aside(false)
		_eye = 1.6
		_hp = _t.health
		_take_gun()
	_t.model.visible = false
	var at: Vector3 = _t.drawn_at()
	var yaw: float = _t.sync_look.y
	var pitch: float = _t.sync_look.x
	var flat := Vector3.ZERO
	if not own and not _looks.is_empty():
		_delay = move_toward(_delay, clampf(LATE + _wobble * 2.5, LATE, LATE_MOST), delta * 0.05)
		_ahead = maxf(_ahead - delta * 0.12, 0.0)
		var s := _look_at(_now - _lag - _delay + minf(_ahead, _delay - 0.01))
		at = s[0]
		yaw = s[1]
		pitch = s[2]
		flat = s[3]
	_foot = at.y if _cut or absf(at.y - _foot) > 1.0 else lerpf(_foot, at.y, 1.0 - exp(-delta * 22.0))
	_eye = lerpf(_eye, 1.1 if _t.crouching else 1.6, 1.0 - exp(-delta * 13.0))
	var zoomed: bool = _t.zoomed
	cam.fov = PH.SNIPER_ZOOM_FOV if _cut and zoomed else (Settings.fov if _cut else lerpf(cam.fov, PH.SNIPER_ZOOM_FOV if zoomed else Settings.fov, 1.0 - exp(-delta * 20.0)))
	_t.camera.fov = cam.fov # (how wide its shots go now)
	if _t.health < _hp:
		_jolt = 1.0
	_hp = _t.health
	_jolt = move_toward(_jolt, 0.0, delta * 4.0)
	var shake := Vector3(sin(_now * 70.0), cos(_now * 51.0), 0.0) * _jolt * _jolt * deg_to_rad(0.9)
	me.head.rotation = Vector3(pitch, yaw, 0.0)
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)) * Basis.from_euler(gun.punch * (PI / 180.0) + shake), Vector3(at.x, _foot + _eye, at.z))
	_frame_gun(delta, flat, pitch, yaw)
	if Net.args.has("smooth-log"):
		_measure(delta, yaw, pitch)
	_was = Vector2(pitch, yaw)
	_cut = false


## The rifle as the one who holds it sees it.
func _take_gun() -> void:
	if gun == null:
		gun = ViewGun.new()
		gun.cam = me.camera
		me.camera.add_child(gun)
	gun.fresh()
	gun.dress(Progress.paint_in(_t.wear))
	gun.wear(ViewArms.look_of(PropLibrary.character_scene(-1)))
	gun.kind = ViewGun.SNIPER


func _frame_gun(delta: float, vel: Vector3, pitch: float, yaw: float) -> void:
	var g := gun
	var flat := Vector3(vel.x, 0, vel.z)
	g.shown = me.camera.fov > PH.SNIPER_ZOOM_FOV + 12.0
	g.away = false
	g.speed = flat.length()
	var way := (Basis(Vector3.UP, -yaw) * flat) / maxf(g.speed, 0.5)
	g.strafe = way.x
	g.advance = -way.z
	g.fall = vel.y
	g.on_floor = absf(vel.y) < 1.2
	g.sprint = g.speed > 7.75
	g.crouch = _t.crouching
	g.aim = 0.0
	g.look = Vector2(pitch, yaw)
	var from: Vector3 = me.camera.global_position
	g.wall = clampf((1.05 - _ray(me.get_world_3d().direct_space_state, from, -me.camera.global_basis.z, 1.05)) / 0.6, 0.0, 1.0)
	g.rest = game.duel.holding()
	g.alert = game.phase == PH.Phase.HUNTING and not g.rest
	g.clock = game.time_left
	g.lamp = false
	g.day = not game.night
	g.frame(delta)
	while not g.cases.is_empty() and float(g.cases[0][0]) <= 0.0:
		g.cases.pop_front()
		game.own_casing(me, g.port(), g.lens_scale(), false)


## The rifle goes off in front of our eyes. True = we show it; the place it leaves from is muzzle().
func fired() -> void:
	gun.fired()
	_ahead = _delay


func muzzle() -> Vector3:
	return gun.muzzle() if gun.shown else me.camera.global_position - me.camera.global_basis.y * 0.08


## The cone a shot of theirs would fly in now.
func spread() -> float:
	var v := Vector3.ZERO
	if _looks.size() > 1 and _looks[-1][0] != _looks[-2][0]:
		v = ((_looks[-1][1] as Vector3) - (_looks[-2][1] as Vector3)) / (float(_looks[-1][0]) - float(_looks[-2][0]))
	return _t.rifle_spread(Vector2(v.x, v.z).length(), absf(v.y) > 1.2, me.camera.fov)


## --smooth-log: how much the picture trembles: the turn from picture to picture against the one before (degrees).
func _measure(delta: float, yaw: float, pitch: float) -> void:
	var turn := rad_to_deg(Vector2(angle_difference(_was.y, yaw), pitch - _was.x).length()) / maxf(delta, 0.0001)
	_log[0] += 1
	_log[1] += turn
	_log[2] += absf(turn - float(_log[5]))
	_log[3] = maxf(_log[3], absf(turn - float(_log[5])) * delta)
	_log[5] = turn
	_log[4] += delta
	if float(_log[4]) >= 1.0:
		print("[PH] %s: eyes: %d pictures, turn %.1f deg/s, change %.2f deg/s a picture, worst step %.3f deg, delay %d ms, wobble %.1f ms" % [Net.local_name,
			_log[0], float(_log[1]) / _log[0], float(_log[2]) / _log[0], _log[3], roundi(_delay * 1000.0), _wobble * 1000.0])
		_log = [0, 0.0, 0.0, 0.0, 0.0, turn]
