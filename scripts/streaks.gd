class_name Streaks
extends Node
## Score streaks (1.34.0) in Team Deathmatch, Free for All and Hold the Room. Never in Bomb (it plays like Counter-Strike, with
## money and a buy menu), Prop Hunt or Zombies. The classic way: points earned in one life (kills, assists, the room) fill a bar;
## each of the three streaks one picked (Locker) is earned once a life at its price and kept until it is used, even through death.
## Keys 3, 4 and 5 call them in, 6 the one a supply drop gave. A child of the fight ("Fight/Streaks") on every peer: the server
## runs everything (the things in the world are "actors": a list sent 15 times a second), the RPCs show it. StreakLook builds
## what they look like, StreakMap is the map in the corner (where the sweeps and the jammer count).

enum { SWEEP, JAM, DROP, DRONE, SENTRY, ROCKET, MORTAR }
const NAMES := ["Recon Sweep", "Jammer", "Supply Drop", "Seeker Drone", "Sentry Gun", "Sky Rocket", "Mortar Strike"]
const COST := [400, 500, 550, 600, 800, 900, 1000]
const LINES := ["Shows the enemy on your map for 30 s", "Scrambles the enemy's map for 25 s", "A crate falls where you aim: a random streak inside",
	"A drone hunts down the nearest enemy and blows up", "A turret that guards a spot for a minute", "Steer a rocket down from the sky",
	"Mark three spots for the shells"]
const COLORS := [Color(0.30, 0.72, 0.95), Color(0.75, 0.45, 0.95), Color(0.95, 0.75, 0.25), Color(0.95, 0.45, 0.25), Color(0.45, 0.80, 0.40),
	Color(0.95, 0.30, 0.25), Color(0.85, 0.60, 0.35)]
const DEFAULT := [SWEEP, DRONE, SENTRY]
const COUNT := 7
const BONUS := 3 # the slot of the streak out of a supply drop
const BY := -10 # kill list: the "gun" of a streak's kill is BY - streak (Firefight.how_text)
const VOICE := ["vo_st_sweep", "vo_st_jam", "vo_st_drop", "vo_st_drone", "vo_st_sentry", "vo_st_rocket", "vo_st_mortar"]
const ENEMY_VOICE := ["vo_st_sweep_foe", "vo_st_jam_foe", "vo_st_drop_foe", "vo_st_drone_foe", "vo_st_sentry_foe", "vo_st_rocket_foe", "vo_st_mortar_foe"]
const SEND_EVERY := 1.0 / 15.0

# the numbers of each streak
const SWEEP_TIME := 30.0
const SWEEP_PING := 2.5 # s between two sweeps of the radar
const JAM_TIME := 25.0
const DROP_FALL := 5.0
const DROP_LIFE := 60.0
const DROP_TAKE := [0.6, 1.2, 3.0] # s holding the use key: its caller, a friend, anybody else
const DROP_REACH := 2.2
const DROP_LUCK := [24, 18, 0, 18, 16, 12, 8] # how often each streak comes out of a crate
const DRONE_LIFE := 25.0
const DRONE_SPEED := 8.5
const DRONE_HP := 60
const DRONE_FLY := 1.7 # m above the floor
const SENTRY_LIFE := 60.0
const SENTRY_HP := 400
const SENTRY_REACH := 34.0
const SENTRY_ARC := 100.0 # degrees to each side of where it was set facing
const SENTRY_TURN := 170.0 # degrees a second
const SENTRY_EVERY := 0.13 # s between two shots
const SENTRY_DAMAGE := 13
const SENTRY_SPREAD := 1.6 # degrees
const ROCKET_SPEED := 15.0
const ROCKET_BOOST := 44.0
const ROCKET_LIFE := 14.0
const ROCKET_TURN := 1.8 # radians a second it can turn (less once boosted)
const MORTAR_MARKS := 3
const MORTAR_SHELLS := 3 # on each mark
const MORTAR_DELAY := 2.4 # s from the mark to the first shell
const MORTAR_REACH := 170.0
const MORTAR_TIME := 14.0 # s to mark them all
# blasts: [radius, damage near, damage at the edge]
const BLAST_DRONE := [4.5, 260.0, 60.0]
const BLAST_ROCKET := [7.5, 320.0, 70.0]
const BLAST_SHELL := [6.0, 260.0, 45.0]

var fight: Node

# --- server ---
var _picks := {} # peer -> [three streaks] (this life's)
var _wanted := {} # peer -> the three they asked for, from their next life on
var _base := {} # peer -> the score this life began with
var _got := {} # peer -> bits: which of the picks were earned this life
var _have := {} # peer -> [slot 0..3 -> streak or -1]: earned, not used yet
var _sent := {} # peer -> what the owner was told last
var _actors := {} # id -> {kind, owner, side, pos, yaw, pitch, hp, t, life, ...}
var _next_id := 1
var _send_t := 0.0
var _taking := {} # [crate id, peer] -> s held
var _marks := {} # peer -> {left, until}
var _shells: Array = [] # [at (where it comes down), ms when it lands, owner peer, side]
var _bounds := AABB()

# --- here ---
var mine_got := 0 # points this life (what the bar shows)
var mine: Array = [-1, -1, -1, -1] # what we can call in, by slot
var picks: Array = DEFAULT.duplicate()
var seen := {} # id -> [kind, owner, side, pos, yaw, pitch, extra, ms seen]
var shown := {} # id -> Node3D
var piloting := -1 # the rocket we steer
var marking := 0 # marks left to make
var _steer := Vector3.DOWN
var _boost := false
var _steer_t := 0.0
var _cam: Camera3D
var _ring: MeshInstance3D
var _foe_dots := {} # peer -> [where, ms]: what the last sweep showed
var _ping_t := 0.0
var _flash := {} # peer -> ms: when they last fired (a red dot for a moment)
var _ready_t := 0.0 # the card that just came in flashes
var _ready_slot := -1
var _banner_s := -1 # the big "ready" banner in the middle: which streak, how long it has been up
var _banner_t := 9.0
var _banner_key := ""
var _lost_t := 9.0 # since one's rocket went off: the static of a lost signal
var _warn_s := -1 # an enemy streak just came in: the red warning under the score
var _warn_t := 9.0
var _jam_t := 0.0
var _hold_t := 0.0
var _told_round := -1
var _told_picks: Array = []


## The autoloads, looked up (tools compile this script without them).
func _net() -> Node:
	return get_node("/root/Net")


func _settings() -> Node:
	return get_node("/root/Settings")


## What a streak costs (the smoke test's --streak-cheap: a tenth).
func cost(s: int) -> int:
	return int(COST[s]) / (10 if _net().args.has("streak-cheap") else 1)


static func on_in(mode: int) -> bool:
	return mode == PH.Mode.TDM or mode == PH.Mode.FFA or mode == PH.Mode.ROOM


## The streaks count in the fight that runs (the match rule "streaks" can turn them off).
func on() -> bool:
	return fight != null and on_in(fight.mode) and bool(fight.game.rule("streaks"))


static func valid(list: Variant) -> bool:
	if not (list is Array or list is PackedInt32Array) or (list as Array).size() != 3:
		return false
	var a: Array = Array(list)
	for s: Variant in a:
		if int(s) < 0 or int(s) >= COUNT or a.count(s) > 1:
			return false
	return true


## The three picks in the order of their price.
static func sorted(list: Array) -> Array:
	var a := list.duplicate()
	a.sort_custom(func(x: int, y: int) -> bool: return COST[x] < COST[y])
	return a


# ------------------------------------------------------------------ server: a fight begins and ends, lives begin

func begin() -> void:
	_base.clear()
	_got.clear()
	_have.clear()
	_sent.clear()
	_taking.clear()
	_marks.clear()
	_shells.clear()
	for id: int in _actors.keys():
		_end_actor(id)
	_actors.clear()
	_bounds = StreakMap.bounds(fight.game.map_id)
	if on():
		NavBook.lay(fight.game._map, fight.game.map_id) # (the drones fly along it)
		print("[PH] streaks: on")


func stop() -> void:
	for id: int in _actors.keys():
		_end_actor(id)
	_actors.clear()
	_shells.clear()
	_marks.clear()
	_tidy()


## Server: a new life (Firefight.stand): the bar starts again; what was earned and not used is kept.
func life(p: Node) -> void:
	_base[p.peer_id] = p.score
	_got[p.peer_id] = 0
	if _wanted.has(p.peer_id):
		_picks[p.peer_id] = _wanted[p.peer_id]
	_marks.erase(p.peer_id)


## Owner: these three, please.
func ask(list: Array) -> void:
	_want.rpc_id(1, PackedInt32Array(list))


@rpc("any_peer", "call_local", "reliable")
func _want(list: PackedInt32Array) -> void:
	if not multiplayer.is_server() or not valid(list):
		return
	_wanted[multiplayer.get_remote_sender_id()] = sorted(Array(list)) # (from the next life on)


func _picks_of(p: Node) -> Array:
	return _picks.get(p.peer_id, sorted(DEFAULT))


func _slots(p: Node) -> Array:
	return _have.get_or_add(p.peer_id, [-1, -1, -1, -1])


# ------------------------------------------------------------------ server: every frame of the fight

func tick(delta: float) -> void:
	if not on():
		return
	var game: Node = fight.game
	var now := Time.get_ticks_msec()
	for p in game.all_players():
		if p.team != PH.Team.HUNTER:
			continue
		var earned := maxi(p.score - int(_base.get_or_add(p.peer_id, p.score)), 0)
		var list := _picks_of(p)
		var bits := int(_got.get(p.peer_id, 0))
		var slots := _slots(p)
		if p.alive:
			for i in 3:
				if bits & (1 << i) == 0 and earned >= cost(list[i]):
					bits |= 1 << i
					if int(slots[i]) != int(list[i]):
						slots[i] = list[i]
						_earned.rpc_id(p.peer_id, i, int(list[i]))
						print("[PH] streaks: %s earned %s" % [p.display_name, NAMES[list[i]]])
			_got[p.peer_id] = bits
		var told := [mini(earned, 9999), slots.duplicate(), list.duplicate()]
		if _sent.get(p.peer_id, []) != told:
			_sent[p.peer_id] = told
			_bar.rpc_id(p.peer_id, told[0], PackedInt32Array(slots), PackedInt32Array(list))
	for id: int in _actors.keys():
		if _actors.has(id):
			_act(id, _actors[id], delta, now)
	for m: int in _marks.keys():
		if now > int(_marks[m]["until"]) or int(_marks[m]["left"]) <= 0:
			_marks.erase(m)
			_marking.rpc_id(m, 0)
	for i in range(_shells.size() - 1, -1, -1):
		var s: Array = _shells[i]
		if now >= int(s[1]):
			_shells.remove_at(i)
			_shell_lands(s)
	_send_t -= delta
	if _send_t <= 0.0:
		_send_t = SEND_EVERY
		_world.rpc(_pack())


## Points a streak itself earned do not count towards the next one (the classic way).
func _by_streak(by: Node, f: Callable) -> void:
	var had: int = by.score if by != null else 0
	f.call()
	if by != null and is_instance_valid(by):
		_base[by.peer_id] = int(_base.get(by.peer_id, had)) + (by.score - had)


# ------------------------------------------------------------------ server: calling one in

## Owner: the key of slot `i` (keys 3 to 6).
func call_in(i: int) -> void:
	if i < 0 or i > BONUS or int(mine[i]) < 0:
		if i >= 0 and i <= BONUS:
			Sfx.play_ui(self, "dry", -8.0)
		return
	if piloting >= 0 or marking > 0:
		return
	_use.rpc_id(1, i)


@rpc("any_peer", "call_local", "reliable")
func _use(i: int) -> void:
	if not multiplayer.is_server() or not on() or not fight.live():
		return
	var p: Node = fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or p.down or i < 0 or i > BONUS:
		return
	var slots := _slots(p)
	var s := int(slots[i])
	if s < 0 or _marks.has(p.peer_id) or _steering(p.peer_id) >= 0:
		return
	var why := _start(p, s)
	if why != "":
		_said.rpc_id(p.peer_id, why)
		return
	slots[i] = -1
	print("[PH] streaks: %s called in %s" % [p.display_name, NAMES[s]])
	_called.rpc(p.peer_id, s, p.side if fight.teams() else 0)


## Server: starts streak `s` for `p`; "" = it is on its way, otherwise why not.
func _start(p: Node, s: int) -> String:
	var game: Node = fight.game
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var eye: Vector3 = p.head.global_position
	var look: Vector3 = -p.head.global_basis.z
	var side: int = p.side if fight.teams() else 0
	match s:
		SWEEP, JAM:
			_add(s, p, Vector3.ZERO, {"life": SWEEP_TIME if s == SWEEP else JAM_TIME, "turn": randf() * TAU})
		DROP:
			var at := _drop_spot(p, space, eye, look)
			var h := _fall_height(space, at)
			var fall := DROP_FALL * clampf(h / 46.0, 0.3, 1.0)
			_add(DROP, p, at + Vector3.UP * h, {"to": at, "h": h, "fall": fall, "life": fall + DROP_LIFE, "yaw": randf() * TAU})
		DRONE:
			_add(DRONE, p, eye + Vector3(look.x, 0.0, look.z).normalized() * 0.9, {"life": DRONE_LIFE, "hp": DRONE_HP, "yaw": p.head.global_rotation.y})
		SENTRY:
			var at := _sentry_spot(p, space, eye, look)
			if at == Vector3.INF:
				return "No room for the sentry here"
			var yaw: float = p.head.global_rotation.y
			_add(SENTRY, p, at, {"life": SENTRY_LIFE, "hp": SENTRY_HP, "yaw": yaw, "face": yaw, "pitch": 0.0, "fire": 0.0, "look_t": 0.0})
		ROCKET:
			var c := _bounds.get_center()
			var from: Vector3 = p.global_position.lerp(Vector3(c.x, p.global_position.y, c.z), 0.35)
			from.y = _bounds.end.y + 48.0
			var down: Vector3 = (p.global_position + Vector3(look.x, 0, look.z).normalized() * 12.0 - from).normalized()
			var id := _add(ROCKET, p, from, {"life": ROCKET_LIFE, "dir": down, "boost": false})
			_pilot.rpc_id(p.peer_id, id, down)
		MORTAR:
			_marks[p.peer_id] = {"left": MORTAR_MARKS, "until": Time.get_ticks_msec() + int(MORTAR_TIME * 1000.0)}
			_marking.rpc_id(p.peer_id, MORTAR_MARKS)
	return ""


func _add(kind: int, p: Node, at: Vector3, more: Dictionary) -> int:
	var id := _next_id
	_next_id += 1
	var a := {"kind": kind, "owner": p.peer_id, "side": p.side if fight.teams() else 0, "pos": at, "yaw": 0.0, "pitch": 0.0, "t": 0.0, "hp": 1}
	a.merge(more, true)
	_actors[id] = a
	if kind == DRONE or kind == SENTRY or kind == DROP:
		_body(id, a)
	return id


## Server: something bullets stop on (a drone, a sentry, a crate), so they can be shot.
func _body(id: int, a: Dictionary) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = PH.LAYER_SHOTS
	b.collision_mask = 0
	b.set_meta("streak", id)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = {DRONE: Vector3(0.8, 0.35, 0.8), SENTRY: Vector3(0.9, 1.2, 0.9), DROP: Vector3(1.2, 1.0, 1.2)}[int(a["kind"])]
	shape.shape = box
	shape.position.y = 0.0 if int(a["kind"]) == DRONE else box.size.y * 0.5
	b.add_child(shape)
	fight.game.add_child(b)
	b.global_position = a["pos"]
	a["body"] = b


## Where a crate comes down: where one aims if the sky is open there, else the open place nearest it; indoors (no sky near), where one aims.
func _drop_spot(p: Node, space: PhysicsDirectSpaceState3D, eye: Vector3, look: Vector3) -> Vector3:
	var to := eye + look * 30.0
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, PH.LAYER_WORLD, [p.get_rid()]))
	var aim: Vector3 = hit["position"] if not hit.is_empty() else to
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(aim + Vector3.UP * 0.3, aim + Vector3.DOWN * 30.0, PH.LAYER_WORLD))
	if not floor_hit.is_empty():
		aim = floor_hit["position"]
	if _open_sky(space, aim):
		return aim
	var best := Vector3.INF
	var near := 30.0
	for s: Vector3 in NavBook.spots(fight.game.map_id):
		var f := s - Vector3.UP
		var d := f.distance_to(aim) * 0.6 + f.distance_to(p.global_position) * 0.4
		if d < near and _open_sky(space, f):
			near = d
			best = f
	return best if best != Vector3.INF else aim


## How high above `at` a crate starts: from the sky, or (indoors) from just under the ceiling, without a chute.
func _fall_height(space: PhysicsDirectSpaceState3D, at: Vector3) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.UP * 46.0, PH.LAYER_WORLD))
	return 46.0 if hit.is_empty() else maxf((hit["position"] as Vector3).y - at.y - 1.5, 0.6)


func _open_sky(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.UP * 60.0, PH.LAYER_WORLD)).is_empty()


## Where a sentry stands: on the floor up to 2.5 m in front of its owner.
func _sentry_spot(p: Node, space: PhysicsDirectSpaceState3D, eye: Vector3, look: Vector3) -> Vector3:
	var flat := Vector3(look.x, 0, look.z).normalized()
	for d: float in [2.2, 1.6, 1.1]:
		var over := eye + flat * d
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, over, PH.LAYER_WORLD, [p.get_rid()])).is_empty():
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 3.0, PH.LAYER_WORLD, [p.get_rid()]))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.8:
			continue
		var at: Vector3 = hit["position"]
		if absf(at.y - p.global_position.y) > 1.2:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, at + Vector3.UP * 1.3, PH.LAYER_WORLD)).is_empty():
			continue
		return at
	return Vector3.INF


# ------------------------------------------------------------------ server: what each thing does

func _act(id: int, a: Dictionary, delta: float, now: int) -> void:
	a["t"] = float(a["t"]) + delta
	var owner: Node = fight.game.get_player(int(a["owner"]))
	if owner == null: # its caller left
		_end_actor(id)
		return
	var kind := int(a["kind"])
	match kind:
		SWEEP, JAM:
			var r := maxf(_bounds.size.x, _bounds.size.z) * 0.42 + 10.0
			var ang := float(a["turn"]) + float(a["t"]) * 0.11
			var c := _bounds.get_center()
			a["pos"] = Vector3(c.x + cos(ang) * r, _bounds.end.y + 34.0 + (6.0 if kind == JAM else 0.0), c.z + sin(ang) * r)
			a["yaw"] = -ang
		DROP:
			_drop(id, a, delta)
		DRONE:
			_drone(id, a, owner, delta)
		SENTRY:
			_sentry(id, a, owner, delta)
		ROCKET:
			_rocket(id, a, owner, delta)
	if _actors.has(id) and float(a["t"]) >= float(a.get("life", 30.0)):
		if kind == DRONE or kind == ROCKET:
			_explode(id, a, owner)
		else:
			if kind == SENTRY:
				_boom.rpc(SENTRY + 100, a["pos"])
			_end_actor(id)


func _drop(id: int, a: Dictionary, delta: float) -> void:
	var to: Vector3 = a["to"]
	var k := clampf(float(a["t"]) / float(a["fall"]), 0.0, 1.0)
	var was: bool = a.get("down", false)
	a["pos"] = to + Vector3.UP * float(a["h"]) * pow(1.0 - k, 1.6 if float(a["h"]) > 20.0 else 2.0)
	if k >= 1.0 and not was:
		a["down"] = true
		_landed.rpc(id, to)
	var body: Node3D = a.get("body")
	if body != null:
		body.global_position = a["pos"]
	if not bool(a.get("down", false)):
		return
	for p in fight.game.all_players():
		var key := [id, p.peer_id]
		if not p.alive or p.down or p.global_position.distance_to(to) > DROP_REACH or not fight.holds(p):
			_taking.erase(key)
			continue
		var need: float = DROP_TAKE[0 if p.peer_id == int(a["owner"]) else (1 if fight.teams() and p.side == int(a["side"]) and int(a["side"]) > 0 else 2)]
		var held := float(_taking.get(key, 0.0)) + delta
		_taking[key] = held
		if held >= need:
			_take(id, a, p)
			return


## Server: somebody took the crate: a random streak for their sixth key, and full ammo.
func _take(id: int, a: Dictionary, p: Node) -> void:
	var total := 0
	for w: int in DROP_LUCK:
		total += w
	var roll := randi() % total
	var s := 0
	for i in DROP_LUCK.size():
		roll -= int(DROP_LUCK[i])
		if roll < 0:
			s = i
			break
	_slots(p)[BONUS] = s
	p.spare_a = maxi(p.spare_a, Arsenal.spare(p.gun_a)) if p.gun_a >= 0 else p.spare_a
	p.spare_b = maxi(p.spare_b, Arsenal.spare(p.gun_b)) if p.gun_b >= 0 else p.spare_b
	var stole: bool = p.peer_id != int(a["owner"]) and (not fight.teams() or p.side != int(a["side"]))
	print("[PH] streaks: %s took a supply drop (%s)%s" % [p.display_name, NAMES[s], ", stolen" if stole else ""])
	_took.rpc(id, p.peer_id, s, stole)
	_end_actor(id)


func _drone(id: int, a: Dictionary, owner: Node, delta: float) -> void:
	var game: Node = fight.game
	var pos: Vector3 = a["pos"]
	a["look_t"] = float(a.get("look_t", 0.0)) - delta
	var target: Node = game.get_player(int(a.get("target", 0)))
	if float(a["look_t"]) <= 0.0 or target == null or not target.alive:
		a["look_t"] = 0.5
		target = null
		var near := 70.0
		for q in game.all_players():
			if q.alive and not q.shielded and fight.foes(owner, q):
				var d: float = q.global_position.distance_to(pos)
				if d < near:
					near = d
					target = q
		a["target"] = target.peer_id if target != null else 0
		if target != null:
			var nm: RID = game.get_world_3d().navigation_map
			var from := NavigationServer3D.map_get_closest_point(nm, pos + Vector3.DOWN * DRONE_FLY)
			var to := NavigationServer3D.map_get_closest_point(nm, target.global_position)
			a["path"] = NavigationServer3D.map_get_path(nm, from, to, true)
			a["step"] = 1
	if bool(a.get("diving", false)):
		a["dive"] = float(a.get("dive", 0.0)) - delta
		if target != null:
			pos = pos.move_toward(target.global_position + Vector3.UP * 1.0, DRONE_SPEED * 1.4 * delta)
		a["pos"] = pos
		if float(a["dive"]) <= 0.0:
			_explode(id, a, owner)
		return
	var goal := pos
	if target != null:
		var chest: Vector3 = target.global_position + Vector3.UP * 1.1
		var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
		if pos.distance_to(chest) < 3.6 and space.intersect_ray(PhysicsRayQueryParameters3D.create(pos, chest, PH.LAYER_WORLD)).is_empty():
			a["diving"] = true
			a["dive"] = 0.45
			_beep.rpc(id)
			return
		var path: PackedVector3Array = a.get("path", PackedVector3Array())
		var step := int(a.get("step", 1))
		while step < path.size() and Vector2(path[step].x - pos.x, path[step].z - pos.z).length() < 0.8:
			step += 1
		a["step"] = step
		goal = (path[step] if step < path.size() else target.global_position) + Vector3.UP * DRONE_FLY
		if step >= path.size() - 1 and pos.distance_to(chest) < 8.0:
			goal = chest
	var move := (goal - pos)
	if move.length() > 0.01:
		var want := atan2(-move.x, -move.z)
		a["yaw"] = lerp_angle(float(a["yaw"]), want, 1.0 - exp(-delta * 6.0))
		pos = pos.move_toward(goal, DRONE_SPEED * delta)
	pos.y += sin(float(a["t"]) * 3.0) * 0.004
	a["pos"] = pos
	a["pitch"] = -0.18 if move.length() > 0.5 else 0.0
	(a["body"] as Node3D).global_position = pos


func _sentry(id: int, a: Dictionary, owner: Node, delta: float) -> void:
	var game: Node = fight.game
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var muzzle: Vector3 = (a["pos"] as Vector3) + Vector3.UP * 0.95
	a["look_t"] = float(a["look_t"]) - delta
	if float(a["look_t"]) <= 0.0:
		a["look_t"] = 0.15
		var best: Node = null
		var near := SENTRY_REACH
		for q in game.all_players():
			if not q.alive or q.shielded or not fight.foes(owner, q):
				continue
			var chest: Vector3 = q.global_position + Vector3.UP * (0.75 if q.crouching else 1.15)
			var d := muzzle.distance_to(chest)
			if d > near:
				continue
			var yaw := atan2(-(chest - muzzle).x, -(chest - muzzle).z)
			if absf(rad_to_deg(angle_difference(float(a["face"]), yaw))) > SENTRY_ARC:
				continue
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(muzzle, chest, PH.LAYER_WORLD | PH.LAYER_SHOTS, [(a["body"] as StaticBody3D).get_rid()])).is_empty():
				continue
			near = d
			best = q
		a["target"] = best.peer_id if best != null else 0
	var target: Node = game.get_player(int(a.get("target", 0)))
	if target == null or not target.alive:
		a["yaw"] = rotate_toward(float(a["yaw"]), float(a["face"]) + sin(float(a["t"]) * 0.7) * deg_to_rad(SENTRY_ARC * 0.6), deg_to_rad(SENTRY_TURN * 0.35) * delta)
		a["pitch"] = move_toward(float(a["pitch"]), 0.0, delta)
		return
	var chest: Vector3 = target.global_position + Vector3.UP * (0.75 if target.crouching else 1.15)
	var to := chest - muzzle
	var want := atan2(-to.x, -to.z)
	a["yaw"] = rotate_toward(float(a["yaw"]), want, deg_to_rad(SENTRY_TURN) * delta)
	a["pitch"] = atan2(to.y, Vector2(to.x, to.z).length())
	a["fire"] = float(a["fire"]) - delta
	if absf(angle_difference(float(a["yaw"]), want)) > deg_to_rad(5.0) or float(a["fire"]) > 0.0:
		return
	a["fire"] = SENTRY_EVERY
	var dir := to.normalized()
	var b := Basis.looking_at(dir, Vector3.UP)
	var r := tan(deg_to_rad(SENTRY_SPREAD)) * randf()
	var turn := randf() * TAU
	dir = (dir + b.x * cos(turn) * r + b.y * sin(turn) * r).normalized()
	var back: Array = []
	for q in game.all_players():
		if q.alive and fight.foes(owner, q):
			back.append([q, q.global_position, q.crouching])
	var hit: Dictionary = fight.ray(owner, muzzle + dir * 0.6, dir, back, SENTRY_REACH + 6.0) # (from outside its own box)
	_shoot.rpc(id, muzzle, hit["at"], hit.has("who"))
	if hit.has("who"):
		var v: Node = hit["who"]
		var dmg := SENTRY_DAMAGE + (6 if bool(hit["head"]) else 0)
		_by_streak(owner, func() -> void: fight.hurt(v, owner, dmg, {"gun": BY - SENTRY, "head": hit["head"], "at": hit["at"], "dir": dir, "power": 0.35, "far": muzzle.distance_to(hit["at"])}))
	elif hit.has("thing") and (hit["thing"] as Object).has_meta("streak"):
		hurt_thing(int((hit["thing"] as Object).get_meta("streak")), owner, SENTRY_DAMAGE)


func _rocket(id: int, a: Dictionary, owner: Node, delta: float) -> void:
	var dir: Vector3 = a["dir"]
	var want: Vector3 = a.get("want", dir)
	var boosted := bool(a["boost"])
	var turn := ROCKET_TURN * (0.45 if boosted else 1.0) * delta
	var ang := dir.angle_to(want)
	if ang > 0.0001:
		dir = dir.slerp(want, minf(turn / ang, 1.0)).normalized()
	if dir.y > -0.25: # (it always goes down)
		dir = Vector3(dir.x, -0.25, dir.z).normalized()
	a["dir"] = dir
	var speed := ROCKET_BOOST if boosted else ROCKET_SPEED
	var pos: Vector3 = a["pos"]
	var next := pos + dir * speed * delta
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var hit: Dictionary = {}
	if next.y < _bounds.end.y + 2.6: # (above the highest floor it goes through roofs: a rocket is no use indoors otherwise)
		hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(pos, next + dir * 0.4, PH.LAYER_WORLD | PH.LAYER_SHOTS))
	a["yaw"] = atan2(-dir.x, -dir.z)
	a["pitch"] = asin(clampf(dir.y, -1.0, 1.0))
	if not hit.is_empty():
		a["pos"] = hit["position"]
		_explode(id, a, owner)
		return
	a["pos"] = next
	for q in fight.game.all_players():
		if q.alive and q != owner and fight.foes(owner, q) and (q.global_position + Vector3.UP * 0.9).distance_to(next) < 1.4:
			_explode(id, a, owner)
			return
	if next.y < _bounds.position.y - 10.0:
		_explode(id, a, owner)


func _steering(peer: int) -> int:
	for id: int in _actors:
		if int(_actors[id]["kind"]) == ROCKET and int(_actors[id]["owner"]) == peer:
			return id
	return -1


@rpc("any_peer", "call_local", "unreliable_ordered")
func _steer_to(id: int, dir: Vector3, boost: bool) -> void:
	if not multiplayer.is_server() or not _actors.has(id):
		return
	var a: Dictionary = _actors[id]
	if int(a["owner"]) != multiplayer.get_remote_sender_id() or dir.length() < 0.5:
		return
	a["want"] = dir.normalized()
	if boost and not bool(a["boost"]):
		a["boost"] = true
		_boosted.rpc(id)


@rpc("any_peer", "call_local", "reliable")
func _mark(at: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	var p: Node = fight.game.get_player(peer)
	if p == null or not _marks.has(peer) or not p.alive or p.global_position.distance_to(at) > MORTAR_REACH:
		return
	var m: Dictionary = _marks[peer]
	m["left"] = int(m["left"]) - 1
	var now := Time.get_ticks_msec()
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var n := MORTAR_MARKS - int(m["left"]) - 1
	for k in MORTAR_SHELLS:
		var off := Vector3.ZERO if k == 0 else Vector3(cos(k * 2.2 + n), 0, sin(k * 2.2 + n)) * randf_range(1.8, 3.2)
		var top := at + off + Vector3.UP * 2.6 # (from just above the mark: indoors too)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, at + off + Vector3.DOWN * 8.0, PH.LAYER_WORLD))
		var land: Vector3 = hit["position"] if not hit.is_empty() else at + off
		var when := now + int((MORTAR_DELAY + k * 0.45 + randf() * 0.15) * 1000.0)
		_shells.append([land, when, peer, p.side if fight.teams() else 0])
		_incoming.rpc(land, (when - now) / 1000.0)
	_marked.rpc(at, peer, p.side if fight.teams() else 0)
	_marking.rpc_id(peer, int(m["left"]))
	if int(m["left"]) <= 0:
		_marks.erase(peer)


func _shell_lands(s: Array) -> void:
	var owner: Node = fight.game.get_player(int(s[2]))
	_boom.rpc(MORTAR, s[0])
	if owner != null:
		_blast(s[0], owner, BLAST_SHELL, MORTAR)


## Server: a drone or a rocket goes off.
func _explode(id: int, a: Dictionary, owner: Node) -> void:
	var kind := int(a["kind"])
	var at: Vector3 = a["pos"]
	_end_actor(id)
	_boom.rpc(kind, at)
	if owner != null:
		_blast(at, owner, BLAST_DRONE if kind == DRONE else BLAST_ROCKET, kind)


## Server: everybody near `at` the blast reaches gets their share; drones, sentries and crates too.
func _blast(at: Vector3, by: Node, b: Array, streak: int) -> void:
	fight.game.tumble.blast(at)
	for q in fight.game.all_players():
		if not q.alive or (q != by and not fight.hurts(by, q)):
			continue
		var middle: Vector3 = q.global_position + Vector3.UP * (0.6 if q.crouching else 0.95)
		var d := maxf(at.distance_to(middle) - 0.3, 0.0)
		if d > float(b[0]) or not fight.game._blast_reaches(at, [middle, middle + Vector3.UP * 0.6, middle - Vector3.UP * 0.5], null):
			continue
		var dmg := lerpf(float(b[1]), float(b[2]), clampf((d - 1.2) / (float(b[0]) - 1.2), 0.0, 1.0)) * (0.5 if q == by else 1.0)
		_by_streak(by, func() -> void: fight.hurt(q, by, roundi(dmg), {"gun": BY - streak, "dir": (middle - at).normalized(), "power": 1.2, "how": "blast", "at": middle}))
	blast_things(at, by, float(b[0]), float(b[1]))


## Server: a blast (a grenade too, Firefight.blast) hurts the drones and sentries near it.
func blast_things(at: Vector3, by: Node, reach: float, most: float) -> void:
	for id: int in _actors.keys():
		if not _actors.has(id):
			continue
		var a: Dictionary = _actors[id]
		var kind := int(a["kind"])
		if kind != DRONE and kind != SENTRY:
			continue
		var d := at.distance_to(a["pos"])
		if d < reach:
			hurt_thing(id, by, roundi(most * (1.0 - d / reach * 0.7)))


## Server: a bullet hit something of the streaks' (Firefight.shot).
func shot_thing(id: int, by: Node, gun: int, dist: float) -> void:
	hurt_thing(id, by, Arsenal.damage(gun, dist, false, 1.0, 1.78, by.is_better(gun) if by != null else false))


func hurt_thing(id: int, by: Node, amount: int) -> void:
	if not _actors.has(id) or amount <= 0:
		return
	var a: Dictionary = _actors[id]
	var kind := int(a["kind"])
	if kind != DRONE and kind != SENTRY:
		return
	var owner: Node = fight.game.get_player(int(a["owner"]))
	if by != null and owner != null and by != owner and not fight.foes(by, owner):
		return # (one's own side's are safe)
	a["hp"] = int(a["hp"]) - amount
	if by != null:
		fight._mark.rpc_id(by.peer_id, 0)
	if int(a["hp"]) > 0:
		return
	if by != null and by != owner:
		by.score += 50
		fight._medal.rpc_id(by.peer_id, "%s destroyed" % NAMES[kind], 50)
		print("[PH] streaks: %s destroyed %s's %s" % [by.display_name, owner.display_name if owner != null else "?", NAMES[kind]])
	_boom.rpc(kind + 100, a["pos"]) # (a small pop, nobody is hurt)
	_end_actor(id)


func _end_actor(id: int) -> void:
	if not _actors.has(id):
		return
	var a: Dictionary = _actors[id]
	var body: Node = a.get("body")
	if body != null and is_instance_valid(body):
		body.queue_free()
	_actors.erase(id)
	for k: Array in _taking.keys():
		if int(k[0]) == id:
			_taking.erase(k)


## All the things in the world, 10 numbers each: [id, kind, owner, side, x, y, z, yaw, pitch, extra].
func _pack() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for id: int in _actors:
		var a: Dictionary = _actors[id]
		var kind := int(a["kind"])
		var p: Vector3 = a["pos"]
		var extra := 0.0
		match kind:
			SWEEP, JAM:
				extra = float(a["life"]) - float(a["t"])
			DROP: # 1 = down; while falling 0 with its chute (from the sky), 0.3 without (indoors)
				extra = 1.0 if bool(a.get("down", false)) else (0.0 if float(a["h"]) > 20.0 else 0.3)
			DRONE, SENTRY:
				extra = float(a["hp"]) / float(DRONE_HP if kind == DRONE else SENTRY_HP)
			ROCKET:
				extra = 1.0 if bool(a["boost"]) else 0.0
		out.append_array(PackedFloat32Array([id, kind, int(a["owner"]), int(a["side"]), p.x, p.y, p.z, float(a["yaw"]), float(a["pitch"]), extra]))
	return out


# ------------------------------------------------------------------ every peer: what the server says

@rpc("authority", "call_local", "reliable")
func _bar(got: int, slots: PackedInt32Array, list: PackedInt32Array) -> void:
	mine_got = got
	mine = Array(slots)
	picks = Array(list)


@rpc("authority", "call_local", "reliable")
func _earned(slot: int, s: int) -> void:
	_ready_slot = slot
	_ready_t = 0.0
	_banner_s = s
	_banner_t = 0.0
	_banner_key = _net().key_text("weapon_%d" % (slot + 3))
	Sfx.play_ui(self, "streak_ready", -2.0) # (the banner in the middle shows it: draw_banner)


@rpc("authority", "call_local", "reliable")
func _said(why: String) -> void:
	Sfx.play_ui(self, "dry", -6.0)
	var game: Node = fight.game
	if game.hud:
		game.hud.fight.banner(why, Color(1.0, 0.7, 0.55))


## Everybody: a streak was called in. Its own side hears its name, the others a warning (the jammer and the sweep say so too).
@rpc("authority", "call_local", "reliable")
func _called(peer: int, s: int, side: int) -> void:
	var game: Node = fight.game
	var me: Node = game.local_player()
	var p: Node = game.get_player(peer)
	if me == null:
		return
	var ours: bool = peer == me.peer_id or (side > 0 and me.side == side)
	if peer == me.peer_id:
		Sfx.play_ui(self, "tablet_beep", -4.0)
		if me.hands != null and s != ROCKET and s != MORTAR:
			me.hands.tablet(1.1)
			me.gunner.hold_fire(0.9)
	Sfx.play_voice(self, VOICE[s] if ours else ENEMY_VOICE[s], 0.25 if peer == me.peer_id else 0.0)
	if not ours: # a red warning under the score
		_warn_s = s
		_warn_t = 0.0
	if game.hud and p != null:
		var who: String = "You" if peer == me.peer_id else p.display_name
		game.hud.fight.feed_line("%s: %s" % [who, NAMES[s]], COLORS[s] if ours else Color(1.0, 0.45, 0.4))


@rpc("authority", "call_local", "unreliable")
func _world(data: PackedFloat32Array) -> void:
	if multiplayer.is_server() and DisplayServer.get_name() == "headless":
		return # (a dedicated server draws nothing)
	var now := Time.get_ticks_msec()
	var here := {}
	for i in range(0, data.size() - 9, 10):
		var id := int(data[i])
		here[id] = true
		seen[id] = [int(data[i + 1]), int(data[i + 2]), int(data[i + 3]), Vector3(data[i + 4], data[i + 5], data[i + 6]), data[i + 7], data[i + 8], data[i + 9], now]
	for id: int in seen.keys():
		if not here.has(id) and now - int(seen[id][7]) > 400:
			seen.erase(id)
			_drop_shown(id)


@rpc("authority", "call_local", "reliable")
func _landed(id: int, at: Vector3) -> void:
	Sfx.play_at(self, "crate_land", at, 2.0, 10.0)
	if DisplayServer.get_name() != "headless":
		Fx.floor_dust(fight.game, at, 2.2, 1.4)
	var v: Node3D = shown.get(id)
	if v != null:
		StreakLook.landed(v)


@rpc("authority", "call_local", "reliable")
func _took(id: int, peer: int, s: int, stole: bool) -> void:
	var game: Node = fight.game
	var me: Node = game.local_player()
	if seen.has(id):
		Sfx.play_at(self, "crate_open", seen[id][3], 0.0)
		StreakLook.opened(game, seen[id][3], s)
	seen.erase(id)
	_drop_shown(id)
	if me != null and peer == me.peer_id:
		Sfx.play_ui(self, "streak_ready", -2.0)
		_ready_slot = BONUS
		_ready_t = 0.0
		_banner_s = s
		_banner_t = 0.0
		_banner_key = _net().key_text("weapon_%d" % (BONUS + 3))
		if game.hud:
			game.hud.fight.medal("%s%s  [%s]" % ["Stolen: " if stole else "", NAMES[s], _net().key_text("weapon_%d" % (BONUS + 3))], 0)


@rpc("authority", "call_local", "reliable")
func _beep(id: int) -> void:
	if seen.has(id):
		Sfx.play_at(self, "drone_beep", seen[id][3], 2.0, 8.0)


@rpc("authority", "call_local", "reliable")
func _boosted(id: int) -> void:
	if seen.has(id):
		Sfx.play_at(self, "rocket_boost", seen[id][3], 4.0, 30.0)
	if id == piloting and _cam != null: # the view stretches as it kicks in
		var tw := _cam.create_tween()
		tw.tween_property(_cam, "fov", 82.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


@rpc("authority", "call_local", "unreliable")
func _shoot(id: int, from: Vector3, to: Vector3, flesh: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Sfx.play_at(self, "sentry_fire", from, 0.0, 9.0)
	var game: Node = fight.game
	var dir := (to - from).normalized()
	Fx.muzzle_flash(game, from + dir * 0.55, dir, 0.7, false)
	Fx.tracer(game, from + dir * 0.6, to, Color(1.0, 0.85, 0.5), 0.03, 0.9)
	var side := dir.cross(Vector3.UP).normalized() # a brass case flies out to the right
	Fx.emit(game, from + side * 0.12, Fx.bit_mesh("scrap"), {"amount": 1, "exact": true, "life": 0.9, "dir": (side + Vector3.UP * 0.8).normalized(),
		"spread": 15.0, "vel": Vector2(2.0, 3.2), "grav": Vector3(0, -9.8, 0), "scale": Vector2(1.6, 1.9), "spin": 900.0,
		"ramp": [Color(0.85, 0.65, 0.25), Color(0.75, 0.55, 0.2)]})
	if flesh:
		fight._flesh(to, -dir, false, false)
	var v: Node3D = shown.get(id)
	if v != null:
		StreakLook.kick(v)
	var me: Node = game.local_player()
	if me != null and seen.has(id):
		_flash[-id] = Time.get_ticks_msec() # (it shows on the enemy's map while it fires)


@rpc("authority", "call_local", "reliable")
func _boom(kind: int, at: Vector3) -> void:
	var game: Node = fight.game
	if kind >= 100: # destroyed
		Sfx.play_at(self, "streak_pop", at, 2.0, 10.0)
		if DisplayServer.get_name() != "headless":
			Fx.emit(game, at, Fx.bit_mesh("spark"), {"amount": 18, "life": 0.6, "dir": Vector3.UP, "spread": 80.0, "vel": Vector2(2, 6), "align": true,
				"ramp": [Color(1.0, 0.9, 0.6), Color(1.0, 0.45, 0.1, 0.0)], "exact": true})
			Fx.smoke(game, at, 8, 0.5, Color(0.2, 0.2, 0.2, 0.55), 2.2, 0.8, 1.2)
		return
	Sfx.play_at(self, "streak_blast", at, 6.0 if kind == ROCKET else 4.0, 22.0)
	StreakLook.blast(game, at, kind)
	MapRooms.blast(at)
	var me: Node = game.local_player()
	if me and me.alive:
		var k := 1.0 - smoothstep(3.0, 26.0 if kind == ROCKET else 20.0, me.global_position.distance_to(at))
		if k > 0.02:
			me.add_camera_shake(PH.GRENADE_SHAKE_DEG * k * 1.4, 0.6)


@rpc("authority", "call_local", "reliable")
func _incoming(at: Vector3, after: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var t := get_tree().create_timer(maxf(after - 1.25, 0.0))
	t.timeout.connect(func() -> void:
		Sfx.play_at(self, "mortar_whistle", at + Vector3.UP * 6.0, 4.0, 26.0)
		StreakLook.shell(fight.game, at, 1.25))


@rpc("authority", "call_local", "reliable")
func _marked(at: Vector3, peer: int, side: int) -> void:
	var me: Node = fight.game.local_player()
	if me == null or DisplayServer.get_name() == "headless":
		return
	if peer == me.peer_id or (side > 0 and me.side == side):
		Fx.ring(fight.game, at + Vector3.UP * 0.08, Color(1.0, 0.25, 0.15), 3.2, MORTAR_DELAY + 1.2, 0.18)
		StreakMap.mark(at, MORTAR_DELAY + 1.5)


# ------------------------------------------------------------------ the owner: steering a rocket, marking for the mortars

@rpc("authority", "call_local", "reliable")
func _pilot(id: int, dir: Vector3) -> void:
	var me: Node = fight.game.local_player()
	if me == null:
		return
	piloting = id
	_steer = dir
	_boost = false
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 700.0
	_cam.cull_mask = me.camera.cull_mask
	fight.game.add_child(_cam)
	_cam.make_current()
	me.piloting = true
	Sfx.play_ui(self, "rocket_launch", -2.0)


func _stop_pilot() -> void:
	if piloting < 0:
		return
	piloting = -1
	_lost_t = 0.0 # (the screen shows the signal going for a moment)
	var me: Node = fight.game.local_player()
	if me != null:
		me.piloting = false
		me.camera.make_current()
	if _cam != null:
		_cam.queue_free()
		_cam = null


## The mouse while steering (Player._unhandled_input hands it over).
func steer_mouse(rel: Vector2) -> void:
	var sens: float = 0.0022 * float(_settings().mouse_sensitivity)
	var flat := Vector3(_steer.x, 0, _steer.z)
	var yaw := atan2(-flat.x, -flat.z) if flat.length() > 0.05 else 0.0
	var pitch := asin(clampf(_steer.y, -1.0, 1.0))
	yaw -= rel.x * sens
	pitch = clampf(pitch - rel.y * sens * (-1.0 if bool(_settings().invert_y) else 1.0), deg_to_rad(-89.0), deg_to_rad(-15.0))
	_steer = Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)).normalized()


@rpc("authority", "call_local", "reliable")
func _marking(left: int) -> void:
	var me: Node = fight.game.local_player()
	var was := marking
	marking = left
	if me == null or me.is_bot:
		return
	if left > 0 and was == 0:
		Sfx.play_ui(self, "tablet_beep", -4.0)
	if left <= 0:
		if _ring != null:
			_ring.visible = false
		if me.hands != null:
			me.hands.tablet(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if marking > 0 and event.is_action_pressed("shoot") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var at := _aim_spot()
		if at != Vector3.INF:
			Sfx.play_ui(self, "tablet_beep", -6.0)
			_mark.rpc_id(1, at)
		get_viewport().set_input_as_handled()
	elif piloting >= 0 and event.is_action_pressed("shoot") and not _boost:
		_boost = true
		get_viewport().set_input_as_handled()


## Where the crosshair is on the ground (for the mortars).
func _aim_spot() -> Vector3:
	var me: Node = fight.game.local_player()
	if me == null:
		return Vector3.INF
	var from: Vector3 = me.camera.global_position
	var to: Vector3 = from - me.camera.global_basis.z * MORTAR_REACH
	var hit: Dictionary = me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, PH.LAYER_WORLD, [me.get_rid()]))
	return hit["position"] if not hit.is_empty() else Vector3.INF


## Owner: no shooting and no walking while steering or marking.
func busy() -> bool:
	return piloting >= 0 or marking > 0


# ------------------------------------------------------------------ every peer: every frame

func _process(delta: float) -> void:
	if fight == null:
		return
	var game: Node = fight.game
	_ready_t += delta
	_banner_t += delta
	_warn_t += delta
	_lost_t += delta
	_jam_t += delta
	if not on_in(fight.mode):
		if not shown.is_empty() or piloting >= 0 or marking > 0:
			_tidy()
		return
	var me: Node = game.local_player()
	if DisplayServer.get_name() != "headless":
		_show_all(delta)
	if me == null:
		return
	var want: Array = _settings().streak_picks
	if _net().args.has("streak-picks"): # (test bots: --streak-picks=2,5,6)
		want = Array(str(_net().args["streak-picks"]).split(",")).map(func(k: String) -> int: return int(k))
	if (not me.is_bot or _net().args.has("streak-picks")) and on() and (_told_round != game.round_num or _told_picks != want):
		_told_round = game.round_num
		_told_picks = want.duplicate()
		if valid(_told_picks):
			ask(_told_picks)
	if piloting >= 0:
		if not seen.has(piloting) and _cam != null and _steer_t > 1.0:
			_stop_pilot()
		elif seen.has(piloting) and _cam != null:
			var v: Node3D = shown.get(piloting)
			var at: Vector3 = v.global_position if v != null else seen[piloting][3]
			if v != null: # (one's own rocket would fill the screen: the camera rides its nose, StreakLook.update hides it)
				v.set_meta("piloted", true)
			_cam.global_position = at + _steer * 1.3
			_cam.look_at(at + _steer * 10.0, Vector3.UP if absf(_steer.y) < 0.98 else Vector3.FORWARD)
		_steer_t += delta
		if fmod(_steer_t, 0.05) < delta:
			_steer_to.rpc_id(1, piloting, _steer, _boost)
		if not me.alive and _steer_t > 0.5 and not seen.has(piloting):
			_stop_pilot()
	else:
		_steer_t = 0.0
	if marking > 0:
		me.gunner.hold_fire(0.25)
		if me.hands != null:
			me.hands.tablet(99.0)
		if not me.alive:
			marking = 0
		var at := _aim_spot()
		if _ring == null:
			_ring = StreakLook.aim_ring()
			game.add_child(_ring)
		_ring.visible = at != Vector3.INF
		if at != Vector3.INF:
			_ring.global_position = at + Vector3.UP * 0.06
	elif _ring != null and _ring.visible:
		_ring.visible = false
	# the radar: a sweep of our side shows the enemy every few seconds
	_ping_t -= delta
	if _ping_t <= 0.0:
		_ping_t = SWEEP_PING
		if sweeping(me) and not jammed(me):
			Sfx.play_ui(self, "sweep_ping", -12.0)
			var now := Time.get_ticks_msec()
			for q in game.all_players():
				if q.alive and q != me and fight.foes(me, q):
					_foe_dots[q.peer_id] = [q.global_position, now]
	if me.is_bot and (me.brain != null or _net().args.has("bot-streaks")):
		_bot(me, delta)


var _bot_t := 2.0


## Practice bots (and --bot-streaks test bots) call in what they have, steer their rockets at somebody and mark the mortars on people.
func _bot(me: Node, delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0 or not me.alive or not fight.live():
		return
	_bot_t = 0.8
	var foes: Array = fight.game.all_players().filter(func(q: Node) -> bool: return q.alive and fight.foes(me, q))
	if piloting >= 0:
		_bot_t = 0.1
		if not seen.has(piloting) or foes.is_empty():
			return
		var at: Vector3 = seen[piloting][3]
		foes.sort_custom(func(x: Node, y: Node) -> bool: return x.global_position.distance_to(at) < y.global_position.distance_to(at))
		var to: Vector3 = (foes[0] as Node).global_position + Vector3.UP * 0.5 - at
		_steer = to.normalized()
		_boost = _boost or (to.length() < 70.0 and _steer.y < -0.3)
		return
	if marking > 0:
		var where: Vector3 = me.global_position + (-me.head.global_basis.z * Vector3(1, 0, 1)).normalized() * 18.0
		if not foes.is_empty():
			where = (foes[(MORTAR_MARKS - marking) % foes.size()] as Node).global_position
		_mark.rpc_id(1, where)
		return
	for i in 4:
		if int(mine[i]) >= 0:
			call_in(i)
			_bot_t = 4.0
			return


## Somebody fired (Firefight._fx): their dot shows on their enemies' maps for a moment, the classic way.
func fired(peer: int) -> void:
	_flash[peer] = Time.get_ticks_msec()


func _show_all(delta: float) -> void:
	var game: Node = fight.game
	for id: int in seen:
		var s: Array = seen[id]
		var kind := int(s[0])
		if kind == JAM:
			continue
		var v: Node3D = shown.get(id)
		if v == null:
			v = StreakLook.make(kind, int(s[2]), game)
			game.add_child(v)
			v.global_position = s[3]
			shown[id] = v
			StreakLook.after(v, kind, game)
			if kind == DROP and float(s[6]) < 0.1: # outdoors: the plane that drops it goes over
				StreakLook.flyover(game, s[3], randf() * TAU, bool(v.get_meta("friend", false)))
		StreakLook.update(v, kind, s, delta, id == piloting)


func _drop_shown(id: int) -> void:
	var v: Node3D = shown.get(id)
	if v != null:
		v.queue_free()
	shown.erase(id)
	if id == piloting:
		_stop_pilot()


func _tidy() -> void:
	for id: int in shown.keys():
		_drop_shown(id)
	shown.clear()
	seen.clear()
	_stop_pilot()
	marking = 0
	if _ring != null:
		_ring.queue_free()
		_ring = null
	_foe_dots.clear()
	_flash.clear()
	mine = [-1, -1, -1, -1]
	mine_got = 0


# ------------------------------------------------------------------ what the map and the HUD ask

## Is a sweep of `me`'s side (or their own, in Free for All) up?
func sweeping(me: Node) -> bool:
	return _up(me, SWEEP, true)


## Is an enemy jammer up?
func jammed(me: Node) -> bool:
	return _up(me, JAM, false)


func _up(me: Node, kind: int, ours: bool) -> bool:
	for id: int in seen:
		var s: Array = seen[id]
		if int(s[0]) != kind:
			continue
		var mine_too: bool = int(s[1]) == me.peer_id or (int(s[2]) > 0 and int(s[2]) == me.side)
		if mine_too == ours:
			return true
	return false


## The enemy dots on `me`'s map: [where, how bright].
func foe_dots(me: Node) -> Array:
	var out: Array = []
	if jammed(me):
		return out
	var now := Time.get_ticks_msec()
	for peer: int in _foe_dots:
		var d: Array = _foe_dots[peer]
		var age := (now - int(d[1])) / 1000.0
		if age < SWEEP_PING + 0.4:
			out.append([d[0], 1.0 - age / (SWEEP_PING + 0.4)])
	for peer: int in _flash:
		var age := (now - int(_flash[peer])) / 1000.0
		if age > 1.6:
			continue
		if peer < 0: # a sentry firing
			var s: Array = seen.get(-peer, [])
			if not s.is_empty() and int(s[1]) != me.peer_id and not (int(s[2]) > 0 and int(s[2]) == me.side):
				out.append([s[3], 1.0 - age / 1.6])
			continue
		var q: Node = fight.game.get_player(peer)
		if q != null and q.alive and fight.foes(me, q):
			out.append([q.global_position, 1.0 - age / 1.6])
	return out


## The things of our own side for the map: [kind, where, yaw].
func our_things(me: Node) -> Array:
	var out: Array = []
	for id: int in seen:
		var s: Array = seen[id]
		var kind := int(s[0])
		if kind == SWEEP or kind == JAM:
			continue
		var ours: bool = int(s[1]) == me.peer_id or (int(s[2]) > 0 and int(s[2]) == me.side)
		if ours or kind == DROP:
			out.append([kind, s[3], float(s[4]), ours])
	return out


## HUD: the use key near a crate.
func prompt(me: Node) -> Array:
	if not me.alive:
		return []
	for id: int in seen:
		var s: Array = seen[id]
		if int(s[0]) == DROP and float(s[6]) > 0.9 and me.global_position.distance_to(s[3]) < DROP_REACH:
			var need: float = DROP_TAKE[0 if int(s[1]) == me.peer_id else (1 if int(s[2]) > 0 and int(s[2]) == me.side else 2)]
			_hold_t = _hold_t + get_process_delta_time() if me._wants("use") else 0.0
			var ours: bool = int(s[1]) == me.peer_id or (int(s[2]) > 0 and int(s[2]) == me.side)
			return [_net().key_text("use"), "Hold to open the supply drop" if ours else "Hold to steal the supply drop", clampf(_hold_t / need, 0.0, 1.0)]
	_hold_t = 0.0
	if marking > 0:
		return [_net().key_text("shoot"), "Mark a spot for the mortars (%d left)" % marking]
	if piloting >= 0:
		return ["", "Steer with the mouse.  %s: boost" % _net().key_text("shoot") if not _boost else "Boosting"]
	return []


## HUD: the three streaks (and a supply drop's) above the health, each with its key and how far the bar is.
func draw_cards(hud: Control, me: Node) -> void:
	if not on() or (not me.alive and me.team != PH.Team.HUNTER):
		return
	var x := FightHud.PAD
	var y: float = hud.size.y - FightHud.PAD - 56.0 - 14.0
	var w := 268.0
	var h := 44.0
	var list: Array = picks
	var slots: Array = [0, 1, 2] + ([BONUS] if int(mine[BONUS]) >= 0 else [])
	for k in range(slots.size() - 1, -1, -1):
		var i: int = slots[k]
		var s: int = int(mine[i]) if i == BONUS else int(list[i])
		var ready := int(mine[i]) >= 0
		y -= h + 6.0
		var r := Rect2(x, y, w, h)
		var flash := 1.0 - clampf(_ready_t / 1.2, 0.0, 1.0) if _ready_slot == i else 0.0
		hud.draw_rect(r, Color(0.07, 0.06, 0.05, 0.72))
		var col: Color = COLORS[s]
		if ready:
			hud.draw_rect(r, Color(col, 0.28 + 0.12 * sin(Time.get_ticks_msec() * 0.006) + flash * 0.5))
			hud.draw_rect(r, col.lightened(0.2), false, 2.0 + flash * 3.0)
		var price: int = cost(s)
		var k_got := 1.0 if ready or i == BONUS else clampf(float(mine_got) / price, 0.0, 1.0)
		if not ready:
			hud.draw_rect(Rect2(r.position + Vector2(0, h - 5), Vector2(w * k_got, 5)), Color(col, 0.9))
		StreakLook.icon(hud, s, Rect2(r.position + Vector2(44, 4), Vector2(40, h - 8)), Color(1, 1, 1, 1.0 if ready else 0.45))
		hud.call("_key", r.position + Vector2(6, 9), _net().key_text("weapon_%d" % (i + 3)), 15)
		hud.call("_text", r.position + Vector2(92, 20), NAMES[s], 18, Color(1, 1, 1, 1.0 if ready else 0.6), 4)
		var under := "READY" if ready else ("%d / %d" % [mini(mine_got, price), price])
		if i == BONUS:
			under = "From a supply drop"
		hud.call("_text", r.position + Vector2(92, 37), under, 14, col.lightened(0.3) if ready else Color(1, 1, 1, 0.5), 3)


## Specks and torn lines of noise over the screen.
func _static(hud: Control, sz: Vector2, n: int, alpha: float) -> void:
	for i in n:
		var p := Vector2(randf() * sz.x, randf() * sz.y)
		var g := randf()
		hud.draw_rect(Rect2(p, Vector2(randf_range(2, 14), randf_range(1, 3))), Color(g, g, g, alpha * randf_range(0.4, 1.0)))
	for i in n / 40 + 1:
		var y := randf() * sz.y
		hud.draw_rect(Rect2(0, y, sz.x, randf_range(1, 5)), Color(1, 1, 1, alpha * 0.5))


## The middle of the screen when a streak comes in: its icon pops up in a burst of its colour, with its name and its key.
## While an enemy Jammer is up, the screen tears now and then.
func draw_banner(hud: Control, me: Node) -> void:
	var sz: Vector2 = hud.size
	if jammed(me) and me.alive:
		var cyc := fmod(_jam_t, 2.6)
		if cyc < 0.32:
			var k := sin(cyc / 0.32 * PI)
			_static(hud, sz, 90, 0.35 * k)
			for i in 5:
				var y := randf() * sz.y
				hud.draw_rect(Rect2(randf_range(-40, 40), y, sz.x, randf_range(6, 26)), Color(0.6, 0.3, 0.9, 0.12 * k))
	_draw_marks(hud, me)
	_draw_warning(hud)
	if _banner_s < 0 or _banner_t > 2.8:
		return
	var t := _banner_t
	var a := clampf(t / 0.12, 0.0, 1.0) * (1.0 - clampf((t - 2.3) / 0.5, 0.0, 1.0))
	var col: Color = COLORS[_banner_s]
	var c := Vector2(sz.x * 0.5, sz.y * 0.27)
	var pop := 1.0 + 0.35 * exp(-t * 7.0) * cos(t * 22.0) if t > 0.08 else t / 0.08
	# rays turning behind it, a ring going out
	var spin := t * 0.6
	for i in 16:
		var ang := spin + TAU * i / 16.0
		var d := Vector2(cos(ang), sin(ang))
		var len_ := (90.0 + 30.0 * sin(t * 3.0 + i)) * pop
		hud.draw_colored_polygon(PackedVector2Array([c + d * 46.0, c + d.rotated(0.07) * len_, c + d.rotated(-0.07) * len_]), Color(col, 0.22 * a))
	var r := 30.0 + t * 260.0
	hud.draw_arc(c, r, 0, TAU, 64, Color(col.lightened(0.4), a * clampf(1.0 - t / 0.8, 0.0, 1.0)), 4.0)
	hud.draw_circle(c, 52.0 * pop, Color(0.05, 0.05, 0.05, 0.75 * a))
	hud.draw_arc(c, 52.0 * pop, 0, TAU, 64, Color(col.lightened(0.2), a), 3.0)
	var tex := StreakLook.icon_tex(_banner_s, false)
	if tex != null:
		var w := 78.0 * pop
		hud.draw_texture_rect(tex, Rect2(c - Vector2(w, w) * 0.5, Vector2(w, w)), false, Color(1, 1, 1, a))
	hud.call("_text", c + Vector2(0, 92), NAMES[_banner_s].to_upper(), 34, Color(1, 1, 1, a), 6, false, 1)
	hud.call("_text", c + Vector2(0, 120), "READY  ·  PRESS %s" % _banner_key, 18, Color(col.lightened(0.45), a), 4, false, 1)


## Icons over one's own side's sentries, drones and crates (with their health), and a red bracket on an enemy drone that is close and in sight.
func _draw_marks(hud: Control, me: Node) -> void:
	var cam := hud.get_viewport().get_camera_3d()
	if cam == null or piloting >= 0:
		return
	var space: PhysicsDirectSpaceState3D = cam.get_world_3d().direct_space_state
	for id: int in seen:
		var s: Array = seen[id]
		var kind := int(s[0])
		if kind != SENTRY and kind != DRONE and kind != DROP:
			continue
		var ours: bool = int(s[1]) == me.peer_id or (int(s[2]) > 0 and int(s[2]) == me.side)
		var v: Node3D = shown.get(id)
		var at3: Vector3 = (v.global_position if v != null else s[3]) + Vector3.UP * (1.9 if kind == SENTRY else (1.6 if kind == DROP else 0.55))
		if cam.is_position_behind(at3):
			continue
		var far := cam.global_position.distance_to(at3)
		var at := cam.unproject_position(at3)
		if ours:
			if kind == DROP and float(s[6]) < 0.9:
				continue
			var col: Color = PH.SIDE_COLORS[me.side].lightened(0.3) if me.side > 0 else Color(0.45, 0.85, 1.0)
			var r := clampf(260.0 / maxf(far, 1.0), 9.0, 15.0)
			hud.draw_circle(at, r + 2.0, Color(0, 0, 0, 0.55))
			hud.draw_arc(at, r + 2.0, 0, TAU, 24, Color(col, 0.9), 1.5)
			var tex := StreakLook.icon_tex(kind, true)
			if tex != null:
				hud.draw_texture_rect(tex, Rect2(at - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), false, col)
			if kind != DROP:
				var hp := clampf(float(s[6]), 0.0, 1.0)
				var bar := Rect2(at + Vector2(-16, r + 5), Vector2(32, 4))
				hud.draw_rect(bar.grow(1.0), Color(0, 0, 0, 0.6))
				hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp, bar.size.y)), Color(0.4, 1.0, 0.45).lerp(Color(1.0, 0.3, 0.2), 1.0 - hp))
			elif far > 6.0:
				hud.call("_text", at + Vector2(0, r + 16), "%d m" % roundi(far), 13, Color(col, 0.9), 3, false, 1)
		elif kind == DRONE and far < 22.0:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, at3, PH.LAYER_WORLD))
			if not hit.is_empty():
				continue
			var k := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02)
			var b := clampf(500.0 / maxf(far, 1.0), 14.0, 40.0)
			var c := Color(1.0, 0.25, 0.2, k)
			for cx: float in [-1.0, 1.0]:
				for cy: float in [-1.0, 1.0]:
					var o := at + Vector2(cx, cy) * b
					hud.draw_line(o, o - Vector2(cx * b * 0.45, 0), c, 2.5)
					hud.draw_line(o, o - Vector2(0, cy * b * 0.45), c, 2.5)


## An enemy streak came in: a red bar under the score with its icon and name, for a moment.
func _draw_warning(hud: Control) -> void:
	if _warn_s < 0 or _warn_t > 2.6:
		return
	var a := clampf(_warn_t / 0.15, 0.0, 1.0) * (1.0 - clampf((_warn_t - 2.1) / 0.5, 0.0, 1.0))
	var text: String = "ENEMY " + str(NAMES[_warn_s]).to_upper()
	var w: float = hud.call("_wide", text, 22) + 64.0
	var r := Rect2(hud.size.x * 0.5 - w * 0.5, 118.0 - (1.0 - a) * 12.0, w, 36.0)
	var blink := 0.75 + 0.25 * sin(_warn_t * 18.0) if _warn_t < 0.8 else 1.0
	hud.draw_rect(r, Color(0.45, 0.04, 0.03, 0.82 * a))
	hud.draw_rect(r, Color(1.0, 0.35, 0.25, a * blink), false, 2.0)
	var tex := StreakLook.icon_tex(_warn_s, true)
	if tex != null:
		hud.draw_texture_rect(tex, Rect2(r.position + Vector2(10, 5), Vector2(26, 26)), false, Color(1, 1, 1, a))
	hud.call("_text", r.position + Vector2(46, 26), text, 22, Color(1, 0.92, 0.88, a), 4)


## HUD while steering a rocket: the frame of its camera, and boxes round the enemy it can see.
func draw_pilot(hud: Control, me: Node) -> void:
	var sz: Vector2 = hud.size
	if _lost_t < 0.55: # the rocket hit: a burst of static, then back to one's own eyes
		var k := 1.0 - _lost_t / 0.55
		hud.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.75, 0.8, 0.75, 0.55 * k))
		_static(hud, sz, 160, 0.5 * k)
		hud.call("_text", sz * 0.5 + Vector2(0, -10), "SIGNAL LOST", 34, Color(1, 1, 1, k), 6, false, 1)
	if piloting < 0 or _cam == null:
		return
	# the missile camera: a green cast, a dark rim, lines and grain
	hud.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.1, 0.2, 0.1, 0.22))
	for i in 10:
		var e := float(i) / 10.0
		var w := sz.x * 0.06 * (1.0 - e)
		var a := 0.06 + 0.02 * (10 - i)
		hud.draw_rect(Rect2(0, 0, w, sz.y), Color(0, 0, 0, a * 0.5))
		hud.draw_rect(Rect2(sz.x - w, 0, w, sz.y), Color(0, 0, 0, a * 0.5))
		hud.draw_rect(Rect2(0, 0, sz.x, w * 0.6), Color(0, 0, 0, a * 0.5))
		hud.draw_rect(Rect2(0, sz.y - w * 0.6, sz.x, w * 0.6), Color(0, 0, 0, a * 0.5))
	var y0 := fmod(Time.get_ticks_msec() * 0.03, 4.0)
	var y := y0
	while y < sz.y:
		hud.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.07), 1.0)
		y += 4.0
	_static(hud, sz, 50, 0.12)
	var c := sz * 0.5
	var g := Color(0.75, 1.0, 0.75, 0.85)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := c + Vector2(sz.x * 0.36, sz.y * 0.36) * corner
		hud.draw_line(at, at - Vector2(40 * corner.x, 0), g, 3.0)
		hud.draw_line(at, at - Vector2(0, 40 * corner.y), g, 3.0)
	hud.draw_arc(c, 26.0, 0, TAU, 32, g, 2.0)
	hud.draw_line(c - Vector2(60, 0), c - Vector2(32, 0), g, 2.0)
	hud.draw_line(c + Vector2(32, 0), c + Vector2(60, 0), g, 2.0)
	hud.draw_line(c - Vector2(0, 60), c - Vector2(0, 32), g, 2.0)
	var alt := 0.0
	if seen.has(piloting):
		alt = (seen[piloting][3] as Vector3).y - _bounds.position.y
	hud.call("_text", c + Vector2(sz.x * 0.36 - 40, -sz.y * 0.36 + 30), "ALT %d m" % roundi(alt), 20, g, 4, false, 2)
	hud.call("_text", c + Vector2(-sz.x * 0.36 + 10, -sz.y * 0.36 + 30), NAMES[ROCKET].to_upper() + ("  BOOST" if _boost else ""), 20, g, 4)
	var lock: Node = null
	var best := 260.0
	for q in fight.game.all_players(): # the enemy nearest the middle is locked on
		if q.alive and q != me and fight.foes(me, q):
			var p3: Vector3 = q.global_position + Vector3.UP * 0.9
			if not _cam.is_position_behind(p3) and _cam.unproject_position(p3).distance_to(c) < best:
				best = _cam.unproject_position(p3).distance_to(c)
				lock = q
	if lock != null:
		var l3: Vector3 = lock.global_position + Vector3.UP * 0.9
		var la := _cam.unproject_position(l3)
		var spin := Time.get_ticks_msec() * 0.004
		for i in 4:
			var ang := spin + i * PI * 0.5
			hud.draw_arc(la, 30.0, ang, ang + 0.9, 8, Color(1.0, 0.3, 0.2, 0.95), 3.0)
		hud.draw_line(c, la, Color(1.0, 0.3, 0.2, 0.35), 1.5)
		hud.call("_text", la + Vector2(0, 50), "LOCK  %d m" % roundi(_cam.global_position.distance_to(l3)), 18, Color(1.0, 0.4, 0.3), 4, false, 1)
	for q in fight.game.all_players():
		if not q.alive or q == me or not fight.foes(me, q):
			continue
		var at3: Vector3 = q.global_position + Vector3.UP * 0.9
		if _cam.is_position_behind(at3):
			continue
		var at := _cam.unproject_position(at3)
		var s := clampf(900.0 / maxf(_cam.global_position.distance_to(at3), 1.0), 10.0, 40.0)
		hud.draw_rect(Rect2(at - Vector2(s, s), Vector2(s, s) * 2.0), Color(1.0, 0.25, 0.2, 0.9), false, 2.0)
