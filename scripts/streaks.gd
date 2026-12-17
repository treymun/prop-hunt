class_name Streaks
extends Node
## Score streaks (1.34.0; five more in 1.35.0) in Team Deathmatch, Free for All and Hold the Room. Never in Bomb (it plays like Counter-Strike, with
## money and a buy menu), Prop Hunt or Zombies. The classic way: points earned in one life (kills, assists, the room) fill a bar;
## each of the three streaks one picked (Locker) is earned once a life at its price and kept until it is used, even through death.
## Keys 3, 4 and 5 call them in, 6 the one a supply drop gave. A child of the fight ("Fight/Streaks") on every peer: the server
## runs everything (the things in the world are "actors": a list sent 15 times a second), the RPCs show it. StreakLook builds
## what they look like, StreakMap is the map in the corner (where the sweeps and the jammer count).

enum { SWEEP, JAM, DROP, DRONE, SENTRY, ROCKET, MORTAR, SMOKE, SHIELD, GUNRUN, EMP, DOGS } # (append only: the Locker keeps these numbers)
const NAMES := ["Recon Sweep", "Jammer", "Supply Drop", "Seeker Drone", "Sentry Gun", "Sky Rocket", "Mortar Strike",
	"Smoke Screen", "Shield Drone", "Gun Run", "EMP", "Guard Dogs"]
const COST := [400, 500, 550, 600, 800, 900, 1000, 450, 700, 1100, 1300, 1000]
const LINES := ["Shows the enemy on your map for 30 s", "Scrambles the enemy's map for 25 s", "A crate falls where you aim: a random streak inside",
	"A drone hunts down the nearest enemy and blows up", "A turret that guards a spot for a minute", "Steer a rocket down from the sky",
	"Mark three spots for the shells", "A wall of smoke drops across where you aim", "A drone at your shoulder takes half of every hit",
	"Mark a line: a jet strafes it with its cannon", "Knocks out every enemy streak, map and HUD for 20 s", "Two robot dogs guard you and hunt the enemy near you"]
const COLORS := [Color(0.30, 0.72, 0.95), Color(0.75, 0.45, 0.95), Color(0.95, 0.75, 0.25), Color(0.95, 0.45, 0.25), Color(0.45, 0.80, 0.40),
	Color(0.95, 0.30, 0.25), Color(0.85, 0.60, 0.35), Color(0.78, 0.80, 0.82), Color(0.25, 0.95, 0.80), Color(1.0, 0.55, 0.15), Color(0.45, 0.62, 1.0),
	Color(0.85, 0.68, 0.40)]
const DEFAULT := [SWEEP, DRONE, SENTRY]
const COUNT := 12
const BONUS := 3 # the slot of the streak out of a supply drop
const BY := -10 # kill list: the "gun" of a streak's kill is BY - streak (Firefight.how_text)
const VOICE := ["vo_st_sweep", "vo_st_jam", "vo_st_drop", "vo_st_drone", "vo_st_sentry", "vo_st_rocket", "vo_st_mortar", "vo_st_smoke", "vo_st_shield", "vo_st_gunrun",
	"vo_st_emp", "vo_st_dogs"]
const ENEMY_VOICE := ["vo_st_sweep_foe", "vo_st_jam_foe", "vo_st_drop_foe", "vo_st_drone_foe", "vo_st_sentry_foe", "vo_st_rocket_foe", "vo_st_mortar_foe",
	"vo_st_smoke_foe", "vo_st_shield_foe", "vo_st_gunrun_foe", "vo_st_emp_foe", "vo_st_dogs_foe"]
const SEND_EVERY := 1.0 / 15.0

# the numbers of each streak
const SWEEP_TIME := 30.0
const SWEEP_PING := 2.5 # s between two sweeps of the radar
const JAM_TIME := 25.0
const DROP_FALL := 5.0
const DROP_LIFE := 60.0
const DROP_TAKE := [0.6, 1.2, 3.0] # s holding the use key: its caller, a friend, anybody else
const DROP_REACH := 2.2
const DROP_LUCK := [24, 18, 0, 18, 16, 12, 8, 16, 12, 7, 5, 8] # how often each streak comes out of a crate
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
const ROCKET_ACCEL := 75.0 # (1.35.0) m/s² as the boost kicks in
const MORTAR_MARKS := 3
const MORTAR_SHELLS := 3 # on each mark
const MORTAR_DELAY := 2.4 # s from the mark to the first shell
const MORTAR_REACH := 170.0
const MORTAR_TIME := 14.0 # s to mark them all
# blasts: [radius, damage near, damage at the edge]
const BLAST_DRONE := [4.5, 260.0, 60.0]
const BLAST_ROCKET := [7.5, 320.0, 70.0]
const BLAST_SHELL := [6.0, 260.0, 45.0]
const BLAST_GUNRUN := [2.6, 95.0, 25.0] # each cannon round
# 1.35.0
const SMOKE_CANS := 5
const SMOKE_GAP := 4.4 # m between two canisters (each cloud is SmokeCloud.RADIUS round)
const SMOKE_REACH := 48.0 # m: the farthest the wall goes
const SMOKE_FALL := 1.3 # s a canister falls
const SHIELD_LIFE := 45.0
const SHIELD_HP := 260
const SHIELD_SOAK := 0.5 # of each hit the drone takes instead of its owner
const GUNRUN_LENGTH := 60.0 # m of the line it strafes
const GUNRUN_IN := 3.0 # s from the mark to the first round
const GUNRUN_TIME := 1.6 # s of firing
const GUNRUN_SHOTS := 30
const GUNRUN_REACH := 170.0
const GUNRUN_LEAD := 42.0 # m the jet is behind the round it fires
const GUNRUN_HIGH := 24.0 # m above the highest floor
const EMP_CHARGE := 2.2
const EMP_TIME := 20.0
const DOGS_LIFE := 45.0
const DOG_HP := 140
const DOG_SPEED := 8.0
const DOG_SEE := 16.0 # m: the enemy the dogs go for
const DOG_BITE := 55
const DOG_EVERY := 0.85 # s between two bites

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
var _shells: Array = [] # [at (where it comes down), ms when it lands, owner peer, side, kind (MORTAR or GUNRUN)]
var _bounds := AABB()

# --- here ---
var mine_got := 0 # points this life (what the bar shows)
var mine: Array = [-1, -1, -1, -1] # what we can call in, by slot
var picks: Array = DEFAULT.duplicate()
var seen := {} # id -> [kind, owner, side, pos, yaw, pitch, extra, ms seen]
var shown := {} # id -> Node3D
var piloting := -1 # the rocket we steer
var marking := 0 # marks left to make
var mark_kind := MORTAR # what the marks are for (MORTAR or GUNRUN)
var _line: MeshInstance3D # the gun run's line while marking
var _steer := Vector3.DOWN
var _boost := false
var _steer_t := 0.0
var _cam: Camera3D
# (1.35.0) the pilot flies their own copy of the rocket (the same rules as the server's), so the camera is smooth and
# goes where it points; the server's copy follows the heading we send and is the one that hits
var _fly_ok := false
var _fly_pos := Vector3.ZERO
var _fly_dir := Vector3.DOWN
var _fly_speed := ROCKET_SPEED
var _fly_yaw := 0.0
var _steer_yaw := 0.0
var _steer_pitch := -1.2
var _roll := 0.0
var _kick := 0.0
var _impact := Vector3.INF
var _impact_n := Vector3.UP
var _view: CanvasLayer # the missile camera's picture, and its own HUD over it (the game's HUD is hidden meanwhile)
var _scope: Control
var _hot := {} # mesh id -> the mesh glowing white-hot on it
var _hot_mat: ShaderMaterial
var _hot_t := 0.0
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
var _emp_t := 9.0 # since an enemy EMP went off (the flash)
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
	SmokeCloud.clear()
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
			_marking.rpc_id(m, 0, MORTAR)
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
	var why := _start(p, s) if not _emp_on(p) else "Systems down: an enemy EMP"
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
			_marks[p.peer_id] = {"left": MORTAR_MARKS, "until": Time.get_ticks_msec() + int(MORTAR_TIME * 1000.0), "kind": MORTAR}
			_marking.rpc_id(p.peer_id, MORTAR_MARKS, MORTAR)
		SMOKE:
			_smoke_wall(p, space, eye, look)
		SHIELD:
			for a: Dictionary in _actors.values():
				if int(a["kind"]) == SHIELD and int(a["owner"]) == p.peer_id:
					return "Your shield drone is still up"
			_add(SHIELD, p, eye + Vector3.UP * 0.6, {"life": SHIELD_LIFE, "hp": SHIELD_HP, "yaw": p.head.global_rotation.y})
		GUNRUN:
			_marks[p.peer_id] = {"left": 1, "until": Time.get_ticks_msec() + int(MORTAR_TIME * 1000.0), "kind": GUNRUN}
			_marking.rpc_id(p.peer_id, 1, GUNRUN)
		EMP:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.5, p.global_position + Vector3.DOWN * 3.0, PH.LAYER_WORLD))
			var at: Vector3 = hit["position"] if not hit.is_empty() else p.global_position
			var yaw: float = p.head.global_rotation.y
			_add(EMP, p, at - Vector3(-sin(yaw), 0, -cos(yaw)) * -0.9, {"life": EMP_CHARGE + EMP_TIME, "yaw": yaw, "blown": false})
		DOGS:
			var nm: RID = game.get_world_3d().navigation_map
			var yaw: float = p.head.global_rotation.y
			for k in 2:
				var off := Vector3(1.1 if k == 0 else -1.1, 0, 1.2).rotated(Vector3.UP, yaw)
				var at := NavigationServer3D.map_get_closest_point(nm, p.global_position + off)
				_add(DOGS, p, at, {"life": DOGS_LIFE, "hp": DOG_HP, "yaw": yaw, "slot": k, "bite": 0.0, "look_t": randf() * 0.3, "spd": 0.0})
	return ""


## Server: the Smoke Screen: canisters come down in a line across where one aims (from just above it indoors), a cloud on each.
func _smoke_wall(p: Node, space: PhysicsDirectSpaceState3D, eye: Vector3, look: Vector3) -> void:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + look * SMOKE_REACH, PH.LAYER_WORLD, [p.get_rid()]))
	var at: Vector3 = hit["position"] - look * 0.6 if not hit.is_empty() else eye + look * SMOKE_REACH
	var flat := Vector3(look.x, 0, look.z).normalized() if Vector2(look.x, look.z).length() > 0.05 else Vector3.FORWARD
	if Vector2(at.x - eye.x, at.z - eye.z).length() < 6.0: # (never on top of oneself)
		at = Vector3(eye.x, at.y, eye.z) + flat * 6.0
	var across := flat.cross(Vector3.UP).normalized()
	for k in SMOKE_CANS:
		var x := at + across * (k - (SMOKE_CANS - 1) * 0.5) * SMOKE_GAP
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(x + Vector3.UP * 2.6, x + Vector3.DOWN * 12.0, PH.LAYER_WORLD))
		var land: Vector3 = down["position"] if not down.is_empty() else x
		_can.rpc(land, SMOKE_FALL + k * 0.14 + randf() * 0.08)


## Server: is an enemy EMP up for `p`?
func _emp_on(p: Node) -> bool:
	for a: Dictionary in _actors.values():
		if int(a["kind"]) == EMP and bool(a["blown"]) and _foe_of(a, p):
			return true
	return false


## Server: is this actor the enemy's of `p` (someone else's, of the other side)?
func _foe_of(a: Dictionary, p: Node) -> bool:
	return int(a["owner"]) != p.peer_id and (not fight.teams() or int(a["side"]) != p.side)


func _add(kind: int, p: Node, at: Vector3, more: Dictionary) -> int:
	var id := _next_id
	_next_id += 1
	var a := {"kind": kind, "owner": p.peer_id, "side": p.side if fight.teams() else 0, "pos": at, "yaw": 0.0, "pitch": 0.0, "t": 0.0, "hp": 1}
	a.merge(more, true)
	_actors[id] = a
	if kind == DRONE or kind == SENTRY or kind == DROP or kind == SHIELD or kind == DOGS:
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
	box.size = {DRONE: Vector3(0.8, 0.35, 0.8), SENTRY: Vector3(0.9, 1.2, 0.9), DROP: Vector3(1.2, 1.0, 1.2), SHIELD: Vector3(0.75, 0.32, 0.75),
		DOGS: Vector3(0.55, 0.8, 1.05)}[int(a["kind"])]
	shape.shape = box
	shape.position.y = 0.0 if int(a["kind"]) == DRONE or int(a["kind"]) == SHIELD else box.size.y * 0.5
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
		SHIELD:
			_shield(id, a, owner, delta)
		GUNRUN:
			var f := float(a["t"]) - GUNRUN_IN
			var dir: Vector3 = a["dir"]
			var dive := clampf(1.0 - absf(f - GUNRUN_TIME * 0.5) / 4.0, 0.0, 1.0) # (it dips into the run and climbs out)
			a["pos"] = (a["start"] as Vector3) + dir * (f * GUNRUN_LENGTH / GUNRUN_TIME - GUNRUN_LEAD) + Vector3.UP * (float(a["high"]) - dive * 7.0)
			a["pitch"] = -0.32 * dive if f < GUNRUN_TIME * 0.5 else 0.25 * clampf((f - GUNRUN_TIME) / 1.5, 0.0, 1.0)
		EMP:
			if not bool(a["blown"]) and float(a["t"]) >= EMP_CHARGE:
				_emp(id, a, owner)
		DOGS:
			_dog(id, a, owner, delta)
	if _actors.has(id) and float(a["t"]) >= float(a.get("life", 30.0)):
		if kind == DRONE or kind == ROCKET:
			_explode(id, a, owner)
		else:
			if kind == SENTRY or kind == SHIELD or kind == DOGS:
				_boom.rpc(kind + 100, a["pos"])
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


## Server: the Shield Drone keeps to its owner's shoulder; it goes down with them.
func _shield(id: int, a: Dictionary, owner: Node, delta: float) -> void:
	if not owner.alive:
		_boom.rpc(SHIELD + 100, a["pos"])
		_end_actor(id)
		return
	var yaw: float = owner.head.global_rotation.y
	var goal: Vector3 = owner.global_position + Vector3(0.62, 2.05 + sin(float(a["t"]) * 2.2) * 0.06, 0.35).rotated(Vector3.UP, yaw)
	var pos: Vector3 = a["pos"]
	pos = pos.lerp(goal, 1.0 - exp(-delta * 7.0))
	a["pos"] = pos
	a["yaw"] = lerp_angle(float(a["yaw"]), yaw, 1.0 - exp(-delta * 5.0))
	(a["body"] as Node3D).global_position = pos


## Server (Firefight.hurt): a Shield Drone takes its share of a hit on its owner; what is left reaches them.
func soak(v: Node, amount: int, how: Dictionary) -> int:
	for id: int in _actors:
		var a: Dictionary = _actors[id]
		if int(a["kind"]) != SHIELD or int(a["owner"]) != v.peer_id:
			continue
		var part := mini(roundi(amount * SHIELD_SOAK), int(a["hp"]))
		a["hp"] = int(a["hp"]) - part
		_shielded.rpc(id, how.get("at", v.global_position + Vector3.UP * 1.2))
		if int(a["hp"]) <= 0:
			print("[PH] streaks: %s's shield drone is down" % v.display_name)
			_boom.rpc(SHIELD + 100, a["pos"])
			_end_actor(id)
		return amount - part
	return amount


## Server: a guard dog keeps near its owner, runs at the enemy that comes close and bites.
func _dog(id: int, a: Dictionary, owner: Node, delta: float) -> void:
	var game: Node = fight.game
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var pos: Vector3 = a["pos"]
	var eye := pos + Vector3.UP * 0.6
	a["look_t"] = float(a["look_t"]) - delta
	var target: Node = game.get_player(int(a.get("target", 0)))
	if float(a["look_t"]) <= 0.0:
		a["look_t"] = 0.35
		if target != null and (not target.alive or target.global_position.distance_to(pos) > DOG_SEE * 1.7):
			target = null
		if target == null:
			var near := DOG_SEE
			for q in game.all_players():
				if not q.alive or q.shielded or not fight.foes(owner, q):
					continue
				var d: float = q.global_position.distance_to(pos)
				if d < near and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, q.global_position + Vector3.UP * 1.0, PH.LAYER_WORLD)).is_empty():
					near = d
					target = q
			if target != null:
				_beep.rpc(id) # (a bark)
		a["target"] = target.peer_id if target != null else 0
		var goal := pos
		if target != null:
			goal = target.global_position
		elif owner.alive:
			goal = owner.global_position + Vector3(1.1 if int(a["slot"]) == 0 else -1.1, 0, 1.3).rotated(Vector3.UP, owner.head.global_rotation.y)
		var nm: RID = game.get_world_3d().navigation_map
		var from := NavigationServer3D.map_get_closest_point(nm, pos)
		a["path"] = NavigationServer3D.map_get_path(nm, from, NavigationServer3D.map_get_closest_point(nm, goal), true)
		a["step"] = 1
		a["goal"] = goal
	a["bite"] = maxf(float(a["bite"]) - delta, 0.0)
	var lunge := float(a.get("lunge", 0.0)) - delta
	a["lunge"] = lunge
	if target != null:
		var chest: Vector3 = target.global_position + Vector3.UP * (0.6 if target.crouching else 0.95)
		if pos.distance_to(target.global_position) < 1.7 and float(a["bite"]) <= 0.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, chest, PH.LAYER_WORLD)).is_empty():
			a["bite"] = DOG_EVERY
			a["lunge"] = 0.4
			var to := (chest - eye)
			a["yaw"] = atan2(-to.x, -to.z)
			_bite.rpc(id, chest)
			_by_streak(owner, func() -> void: fight.hurt(target, owner, DOG_BITE, {"gun": BY - DOGS, "dir": to.normalized(), "power": 0.7, "how": "bite", "at": chest}))
	var path: PackedVector3Array = a.get("path", PackedVector3Array())
	var step := int(a.get("step", 1))
	while step < path.size() and Vector2(path[step].x - pos.x, path[step].z - pos.z).length() < 0.4:
		step += 1
	a["step"] = step
	var spd := 0.0
	var close := target == null and Vector2((a.get("goal", pos) as Vector3).x - pos.x, (a.get("goal", pos) as Vector3).z - pos.z).length() < 1.0
	if step < path.size() and lunge <= 0.15 and not close and not (target != null and pos.distance_to(target.global_position) < 1.2):
		var far := pos.distance_to(a.get("goal", pos))
		spd = DOG_SPEED if target != null or far > 5.0 else lerpf(2.2, DOG_SPEED, clampf((far - 1.0) / 4.0, 0.0, 1.0))
		var move := path[step] - pos
		var flat := Vector2(move.x, move.z)
		if flat.length() > 0.05:
			a["yaw"] = lerp_angle(float(a["yaw"]), atan2(-move.x, -move.z), 1.0 - exp(-delta * 10.0))
		pos = pos.move_toward(path[step], spd * delta)
	a["spd"] = lerpf(float(a["spd"]), spd, 1.0 - exp(-delta * 8.0))
	a["pos"] = pos
	a["pitch"] = float(a["spd"]) + (100.0 if lunge > 0.0 else 0.0) # (the client: how fast it trots, and the pounce)
	(a["body"] as Node3D).global_position = pos


## Server: the EMP goes off: every enemy streak in the world is knocked out, their marks and shells with it, and their
## streaks, map and HUD are down for EMP_TIME (_emp_on, emped).
func _emp(id: int, a: Dictionary, owner: Node) -> void:
	a["blown"] = true
	var n := 0
	for other: int in _actors.keys():
		if other == id or not _actors.has(other):
			continue
		var b: Dictionary = _actors[other]
		if not _foe_of(b, owner) or int(b["kind"]) == DROP:
			continue
		var kind := int(b["kind"])
		if kind == DRONE or kind == SENTRY or kind == SHIELD or kind == DOGS or kind == ROCKET or kind == EMP:
			_boom.rpc(kind + 100, b["pos"])
		_end_actor(other)
		n += 1
	for m: int in _marks.keys():
		var q: Node = fight.game.get_player(m)
		if q != null and q != owner and (not fight.teams() or q.side != owner.side):
			_marks.erase(m)
			_marking.rpc_id(m, 0, MORTAR)
	for i in range(_shells.size() - 1, -1, -1):
		var q: Node = fight.game.get_player(int(_shells[i][2]))
		if q != null and q != owner and (not fight.teams() or q.side != owner.side):
			_shells.remove_at(i)
	print("[PH] streaks: %s's EMP went off (%d knocked out)" % [owner.display_name, n])
	_emped.rpc(id, a["pos"])


## Server: the Gun Run: a line through the mark, the way its caller faces; the jet comes in and its rounds walk along it.
func _gun_run(p: Node, at: Vector3) -> void:
	var look: Vector3 = -p.head.global_basis.z
	var dir := Vector3(look.x, 0, look.z).normalized() if Vector2(look.x, look.z).length() > 0.05 else Vector3.FORWARD
	var start := at - dir * GUNRUN_LENGTH * 0.5
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var now := Time.get_ticks_msec()
	var side: int = p.side if fight.teams() else 0
	var top := _bounds.end.y + 6.0
	var pts := PackedVector3Array()
	var across := dir.cross(Vector3.UP)
	for k in GUNRUN_SHOTS:
		var f := float(k) / float(GUNRUN_SHOTS - 1)
		var x := start + dir * GUNRUN_LENGTH * f + across * randf_range(-1.0, 1.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x.x, top, x.z), Vector3(x.x, _bounds.position.y - 4.0, x.z), PH.LAYER_WORLD))
		var land: Vector3 = hit["position"] if not hit.is_empty() else x # (roofs stop it: indoors is safe)
		pts.append(land)
		_shells.append([land, now + int((GUNRUN_IN + GUNRUN_TIME * f) * 1000.0), p.peer_id, side, GUNRUN])
	var id := _add(GUNRUN, p, start - dir * (GUNRUN_LEAD + GUNRUN_LENGTH / GUNRUN_TIME * GUNRUN_IN) + Vector3.UP * (_bounds.end.y + GUNRUN_HIGH),
		{"life": GUNRUN_IN + GUNRUN_TIME + 4.5, "dir": dir, "start": start, "high": _bounds.end.y + GUNRUN_HIGH, "yaw": atan2(-dir.x, -dir.z)})
	_strafe.rpc(id, pts, GUNRUN_IN, GUNRUN_TIME)
	_marked.rpc(at, p.peer_id, side)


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
			back.append([q, q.global_position, q.crouching, q.prone, q.collision.rotation.y])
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
	var speed := move_toward(float(a.get("speed", ROCKET_SPEED)), ROCKET_BOOST if boosted else ROCKET_SPEED, ROCKET_ACCEL * delta)
	a["speed"] = speed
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
	if int(m.get("kind", MORTAR)) == GUNRUN:
		_marks.erase(peer)
		_marking.rpc_id(peer, 0, GUNRUN)
		_gun_run(p, at)
		return
	var now := Time.get_ticks_msec()
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var n := MORTAR_MARKS - int(m["left"]) - 1
	for k in MORTAR_SHELLS:
		var off := Vector3.ZERO if k == 0 else Vector3(cos(k * 2.2 + n), 0, sin(k * 2.2 + n)) * randf_range(1.8, 3.2)
		var top := at + off + Vector3.UP * 2.6 # (from just above the mark: indoors too)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, at + off + Vector3.DOWN * 8.0, PH.LAYER_WORLD))
		var land: Vector3 = hit["position"] if not hit.is_empty() else at + off
		var when := now + int((MORTAR_DELAY + k * 0.45 + randf() * 0.15) * 1000.0)
		_shells.append([land, when, peer, p.side if fight.teams() else 0, MORTAR])
		_incoming.rpc(land, (when - now) / 1000.0)
	_marked.rpc(at, peer, p.side if fight.teams() else 0)
	_marking.rpc_id(peer, int(m["left"]), MORTAR)
	if int(m["left"]) <= 0:
		_marks.erase(peer)


func _shell_lands(s: Array) -> void:
	var owner: Node = fight.game.get_player(int(s[2]))
	if s.size() > 4 and int(s[4]) == GUNRUN: # (each client draws the rounds itself: _strafe)
		if owner != null:
			_blast(s[0], owner, BLAST_GUNRUN, GUNRUN)
		return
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
		if kind != DRONE and kind != SENTRY and kind != SHIELD and kind != DOGS:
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
	if kind != DRONE and kind != SENTRY and kind != SHIELD and kind != DOGS:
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
		fight._medal.rpc_id(by.peer_id, "%s destroyed" % ("Guard Dog" if kind == DOGS else NAMES[kind]), 50)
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
			DRONE, SENTRY, SHIELD, DOGS:
				extra = float(a["hp"]) / float({DRONE: DRONE_HP, SENTRY: SENTRY_HP, SHIELD: SHIELD_HP, DOGS: DOG_HP}[kind])
			ROCKET:
				extra = 1.0 if bool(a["boost"]) else 0.0
			EMP:
				extra = 1.0 if bool(a["blown"]) else float(a["t"]) / EMP_CHARGE * 0.5
			GUNRUN:
				extra = 1.0 if float(a["t"]) > GUNRUN_IN - 0.2 and float(a["t"]) < GUNRUN_IN + GUNRUN_TIME else 0.0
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
		if me.hands != null and s != ROCKET and s != MORTAR and s != GUNRUN:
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
		if int(seen[id][0]) == DOGS:
			Sfx.play_at(self, "dog_bark", seen[id][3], 2.0, 10.0)
			StreakLook.bark(shown.get(id))
		else:
			Sfx.play_at(self, "drone_beep", seen[id][3], 2.0, 8.0)


@rpc("authority", "call_local", "reliable")
func _boosted(id: int) -> void:
	if seen.has(id):
		Sfx.play_at(self, "rocket_boost", seen[id][3], 4.0, 30.0)
	if id == piloting and _cam != null: # the view stretches as it kicks in
		var tw := _cam.create_tween()
		tw.tween_property(_cam, "fov", 74.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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
		Sfx.play_at(self, {SHIELD + 100: "shield_break", DOGS + 100: "dog_die"}.get(kind, "wreck_blast"), at, 2.0, 10.0)
		if kind == DOGS + 100:
			Sfx.play_at(self, "wreck_blast", at, -4.0, 8.0)
		if DisplayServer.get_name() != "headless":
			if kind == SHIELD + 100:
				StreakLook.shield_break(game, at)
			else: # (1.35.0) shot down or burnt out: a real little blast
				StreakLook.wreck(game, at, kind - 100)
		return
	Sfx.play_at(self, "blast_heavy", at, 6.0 if kind == ROCKET else (4.0 if kind == MORTAR else 2.0), 24.0)
	Sfx.play_at(self, "blast_far", at, -3.0 if kind == DRONE else 0.0, 70.0)
	StreakLook.blast(game, at, kind)
	MapRooms.blast(at)
	var me: Node = game.local_player()
	if me and me.alive:
		var k := 1.0 - smoothstep(3.0, 34.0 if kind == ROCKET else 24.0, me.global_position.distance_to(at))
		if k > 0.02:
			me.add_camera_shake(PH.GRENADE_SHAKE_DEG * k * (1.9 if kind == ROCKET else 1.5), 0.8)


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


## Everybody: a Smoke Screen canister comes down on `at` in `after` s. Its cloud is everybody's, the server's too (bots can't see through it).
@rpc("authority", "call_local", "reliable")
func _can(at: Vector3, after: float) -> void:
	var game: Node = fight.game
	if DisplayServer.get_name() != "headless":
		StreakLook.canister(game, at, after)
	get_tree().create_timer(after).timeout.connect(func() -> void:
		if not is_instance_valid(game) or not on_in(fight.mode):
			return
		Sfx.play_at(game, "smoke_shell", at, 3.0, 14.0)
		SmokeCloud.pop(game, at + Vector3.UP * 0.1))


## Everybody: a Shield Drone took a hit for its owner: its shield flares where the hit came from.
@rpc("authority", "call_local", "unreliable")
func _shielded(id: int, at: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or not seen.has(id):
		return
	Sfx.play_at(self, "shield_hit", seen[id][3], -2.0, 6.0)
	StreakLook.shield_hit(shown.get(id), at)


## Everybody: a guard dog bites.
@rpc("authority", "call_local", "reliable")
func _bite(id: int, at: Vector3) -> void:
	Sfx.play_at(self, "dog_attack", at, 2.0, 9.0)
	if DisplayServer.get_name() == "headless":
		return
	var from: Vector3 = seen[id][3] if seen.has(id) else at
	fight._flesh(at, (from - at).normalized(), false, false)
	StreakLook.pounce(shown.get(id))


## Everybody: an EMP went off: the shockwave, and the enemy of its caller loses their streaks, map and HUD for a while.
@rpc("authority", "call_local", "reliable")
func _emped(id: int, at: Vector3) -> void:
	var game: Node = fight.game
	Sfx.play_at(self, "emp_blast", at, 6.0, 40.0)
	if DisplayServer.get_name() == "headless":
		return
	StreakLook.emp_blast(game, at)
	var me: Node = game.local_player()
	if me == null or not seen.has(id):
		return
	var ours: bool = int(seen[id][1]) == me.peer_id or (int(seen[id][2]) > 0 and int(seen[id][2]) == me.side)
	if not ours:
		_emp_t = 0.0
		var pl := Sfx.play_ui(self, "emp_static_loop", -14.0)
		if pl != null: # (a loop: it stops when the EMP wears off)
			var hiss: WeakRef = weakref(pl)
			get_tree().create_timer(EMP_TIME).timeout.connect(func() -> void:
				var left := hiss.get_ref() as AudioStreamPlayer
				if left != null:
					left.queue_free())
		if me.alive:
			me.add_camera_shake(PH.GRENADE_SHAKE_DEG * 0.9, 0.7)
	elif game.hud:
		game.hud.fight.banner("EMP: enemy systems down", Color(0.6, 0.75, 1.0))


## Everybody: a Gun Run's rounds walk along `pts`, `after` s from now, over `time` s, from the jet (`id`). Only looks: the server hurts.
@rpc("authority", "call_local", "reliable")
func _strafe(id: int, pts: PackedVector3Array, after: float, time: float) -> void:
	if DisplayServer.get_name() == "headless" or pts.is_empty():
		return
	var game: Node = fight.game
	var mid := pts[pts.size() / 2]
	get_tree().create_timer(maxf(after - 0.25, 0.0)).timeout.connect(func() -> void:
		if is_instance_valid(game):
			Sfx.play_at(game, "gunrun_cannon", mid + Vector3.UP * 10.0, 8.0, 160.0))
	for k in pts.size():
		var at := pts[k]
		var f := float(k) / float(maxi(pts.size() - 1, 1))
		get_tree().create_timer(after + time * f).timeout.connect(func() -> void:
			if not is_instance_valid(game):
				return
			var jet: Node3D = shown.get(id)
			StreakLook.gun_round(game, at, jet.global_position if jet != null else at + Vector3.UP * 30.0, k % 3 == 0)
			var me: Node = game.local_player()
			if me != null and me.alive and k % 4 == 0:
				var d: float = me.global_position.distance_to(at)
				if d < 14.0:
					me.add_camera_shake(PH.GRENADE_SHAKE_DEG * 0.35 * (1.0 - d / 14.0), 0.25))


# ------------------------------------------------------------------ the owner: steering a rocket, marking for the mortars

@rpc("authority", "call_local", "reliable")
func _pilot(id: int, dir: Vector3) -> void:
	var me: Node = fight.game.local_player()
	if me == null:
		return
	piloting = id
	_steer = dir
	_boost = false
	_fly_ok = false
	_fly_dir = dir
	_fly_speed = ROCKET_SPEED
	_steer_yaw = atan2(-dir.x, -dir.z)
	_steer_pitch = asin(clampf(dir.y, -1.0, 1.0))
	_fly_yaw = _steer_yaw
	_roll = 0.0
	_kick = 0.0
	_impact = Vector3.INF
	_cam = Camera3D.new()
	_cam.fov = 56.0
	_cam.far = 700.0
	_cam.near = 0.1
	_cam.cull_mask = me.camera.cull_mask
	fight.game.add_child(_cam)
	_cam.make_current()
	me.piloting = true
	Sfx.play_ui(self, "rocket_launch", -2.0)
	if not me.is_bot or _net().args.has("film"): # (a filming bot sees what a person would)
		StreakLook._loop(_cam, "rocket_wind_loop", -3.0, 30.0, 60.0)
		_view = StreakLook.pilot_view(fight.game, int(fight.game.hud.layer) - 2 if fight.game.hud != null else -1)
		_scope = Control.new()
		_scope.set_anchors_preset(Control.PRESET_FULL_RECT)
		_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scope.draw.connect(func() -> void: _draw_scope(_scope))
		_view.add_child(_scope)
		if fight.game.hud != null:
			fight.game.hud.visible = false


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
	if _view != null:
		_view.queue_free()
		_view = null
		_scope = null
		if fight.game.hud != null:
			fight.game.hud.visible = true
	_cool_all()


## The pilot's people glow white-hot (refreshed: models change as people die and come back).
func _heat(me: Node) -> void:
	if _hot_mat == null:
		_hot_mat = StreakLook.hot_material()
	for q in fight.game.all_players():
		if q == me or not q.alive or q.model == null:
			continue
		var stack: Array = [q.model]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D and (n as MeshInstance3D).visible and (n as MeshInstance3D).material_overlay == null:
				(n as MeshInstance3D).material_overlay = _hot_mat
				_hot[n.get_instance_id()] = n
			stack.append_array(n.get_children())


func _cool_all() -> void:
	for m: Variant in _hot.values():
		if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == _hot_mat:
			(m as MeshInstance3D).material_overlay = null
	_hot.clear()


## The pilot's own rocket, one frame: turn toward where the mouse steers (no faster than the server lets it), speed up,
## move; pulled gently toward where the server has it; the camera rides its nose, banking into turns.
func _fly(delta: float) -> void:
	var s: Array = seen[piloting]
	var sdir := Vector3(-sin(float(s[4])) * cos(float(s[5])), sin(float(s[5])), -cos(float(s[4])) * cos(float(s[5])))
	var there: Vector3 = (s[3] as Vector3) + sdir * (ROCKET_BOOST if float(s[6]) > 0.5 else ROCKET_SPEED) * clampf((Time.get_ticks_msec() - int(s[7])) * 0.001, 0.0, 0.2)
	if not _fly_ok:
		_fly_ok = true
		_fly_pos = there
	var ang := _fly_dir.angle_to(_steer)
	if ang > 0.0001:
		var turn := minf(ROCKET_TURN * (0.45 if _boost else 1.0), ang * 9.0) * delta
		_fly_dir = _fly_dir.slerp(_steer, minf(turn / ang, 1.0)).normalized()
	if _fly_dir.y > -0.25:
		_fly_dir = Vector3(_fly_dir.x, -0.25, _fly_dir.z).normalized()
	_fly_speed = move_toward(_fly_speed, ROCKET_BOOST if _boost else ROCKET_SPEED, ROCKET_ACCEL * delta)
	var space: PhysicsDirectSpaceState3D = fight.game.get_world_3d().direct_space_state
	var next := _fly_pos + _fly_dir * _fly_speed * delta
	var hit: Dictionary = {}
	if next.y < _bounds.end.y + 2.6:
		hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(_fly_pos, next + _fly_dir * 1.2, PH.LAYER_WORLD))
	if hit.is_empty():
		_fly_pos = next # (else it waits just short of the wall for the server's blast)
	var err := there - _fly_pos
	_fly_pos = there if err.length() > 10.0 else _fly_pos + err * (1.0 - exp(-delta * 1.2))
	var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(_fly_pos, _fly_pos + _fly_dir * 420.0, PH.LAYER_WORLD))
	_impact = ray["position"] if not ray.is_empty() else Vector3.INF
	_impact_n = ray["normal"] if not ray.is_empty() else Vector3.UP
	var yaw := atan2(-_fly_dir.x, -_fly_dir.z)
	var pitch := asin(clampf(_fly_dir.y, -1.0, 1.0))
	var rate := wrapf(yaw - _fly_yaw, -PI, PI) / maxf(delta, 0.001)
	_fly_yaw = yaw
	_roll = lerpf(_roll, clampf(rate * 0.16, -0.32, 0.32) * clampf(cos(pitch) * 2.0, 0.0, 1.0), 1.0 - exp(-delta * 4.0))
	_kick = move_toward(_kick, 0.0, delta * 1.6)
	var shake := 0.0012 + _kick * 0.012 + (0.0025 if _boost else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	var jit := Vector3(sin(t * 61.0) + sin(t * 37.0) * 0.6, sin(t * 53.0) + sin(t * 29.0) * 0.6, 0.0) * shake
	_cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch + jit.x, yaw + jit.y, _roll)), _fly_pos + _fly_dir * 0.9)
	if _view != null:
		((_view.get_child(0) as ColorRect).material as ShaderMaterial).set_shader_parameter("kick", _kick)
		_scope.queue_redraw()


## The mouse while steering (Player._unhandled_input hands it over).
func steer_mouse(rel: Vector2) -> void:
	var sens: float = 0.0022 * float(_settings().mouse_sensitivity)
	_steer_yaw -= rel.x * sens
	_steer_pitch = clampf(_steer_pitch - rel.y * sens * (-1.0 if bool(_settings().invert_y) else 1.0), deg_to_rad(-88.0), deg_to_rad(-15.0))
	_steer = Vector3(-sin(_steer_yaw) * cos(_steer_pitch), sin(_steer_pitch), -cos(_steer_yaw) * cos(_steer_pitch)).normalized()
	var off := _steer.angle_to(_fly_dir)
	if _fly_ok and off > 0.55: # (1.35.0) the mouse can lead the rocket a little, not pile up turns it cannot make
		_steer = _fly_dir.slerp(_steer, 0.55 / off).normalized()
		if Vector2(_steer.x, _steer.z).length() > 0.03:
			_steer_yaw = atan2(-_steer.x, -_steer.z)
		_steer_pitch = asin(clampf(_steer.y, -1.0, 1.0))


@rpc("authority", "call_local", "reliable")
func _marking(left: int, kind: int) -> void:
	var me: Node = fight.game.local_player()
	var was := marking
	marking = left
	mark_kind = kind
	if me == null or me.is_bot:
		return
	if left > 0 and was == 0:
		Sfx.play_ui(self, "tablet_beep", -4.0)
	if left <= 0:
		if _ring != null:
			_ring.visible = false
		if _line != null:
			_line.visible = false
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
		_kick = 1.0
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
	_emp_t += delta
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
			if v != null: # (one's own rocket would fill the screen: the camera rides its nose, StreakLook.update hides it)
				v.set_meta("piloted", true)
			_fly(delta)
			_hot_t -= delta
			if _hot_t <= 0.0 and _view != null:
				_hot_t = 0.3
				_heat(me)
		_steer_t += delta
		if fmod(_steer_t, 0.05) < delta: # (a bot sends where it wants to go, as before; a person the heading they fly)
			_steer_to.rpc_id(1, piloting, _steer if me.is_bot or not _fly_ok else _fly_dir, _boost)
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
		if mark_kind == GUNRUN: # the line the jet will strafe, the way one faces
			if _line == null:
				_line = StreakLook.aim_line(GUNRUN_LENGTH)
				game.add_child(_line)
			_line.visible = at != Vector3.INF
			if at != Vector3.INF:
				_line.global_position = at + Vector3.UP * 0.08
				_line.rotation = Vector3(0, me.head.global_rotation.y, 0)
	else:
		if _ring != null and _ring.visible:
			_ring.visible = false
		if _line != null and _line.visible:
			_line.visible = false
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
	if _line != null:
		_line.queue_free()
		_line = null
	_foe_dots.clear()
	_flash.clear()
	mine = [-1, -1, -1, -1]
	mine_got = 0


# ------------------------------------------------------------------ what the map and the HUD ask

## Is a sweep of `me`'s side (or their own, in Free for All) up?
func sweeping(me: Node) -> bool:
	return _up(me, SWEEP, true)


## Is an enemy jammer up (or an enemy EMP)?
func jammed(me: Node) -> bool:
	return _up(me, JAM, false) or emped(me)


## Has an enemy EMP gone off and is it still on (1.35.0)?
func emped(me: Node) -> bool:
	for id: int in seen:
		var s: Array = seen[id]
		if int(s[0]) == EMP and float(s[6]) > 0.9 and not (int(s[1]) == me.peer_id or (int(s[2]) > 0 and int(s[2]) == me.side)):
			return true
	return false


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
		if kind == SWEEP or kind == JAM or kind == SHIELD or kind == GUNRUN:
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
	if marking > 0 and mark_kind == GUNRUN:
		return [_net().key_text("shoot"), "Mark the gun run: the jet flies the way you face"]
	if marking > 0:
		return [_net().key_text("shoot"), "Mark a spot for the mortars (%d left)" % marking]
	if piloting >= 0:
		return [] if _view != null else ["", "Steer with the mouse.  %s: boost" % _net().key_text("shoot") if not _boost else "Boosting"] # (the missile camera says it itself)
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
	var off := emped(me)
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
		if off:
			under = "OFFLINE  ·  EMP"
			hud.draw_rect(r, Color(0.05, 0.07, 0.12, 0.55))
			for n in 6:
				hud.draw_rect(Rect2(r.position + Vector2(randf() * (w - 30), randf() * h), Vector2(randf_range(8, 40), 2)), Color(0.7, 0.8, 1.0, 0.35))
		hud.call("_text", r.position + Vector2(92, 37), under, 14, Color(0.6, 0.72, 1.0) if off else (col.lightened(0.3) if ready else Color(1, 1, 1, 0.5)), 3)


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
	if emped(me):
		_draw_emp(hud, me)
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


## Under an enemy EMP: a white-blue flash as it goes off, then torn lines, a flicker and "SYSTEMS DOWN" until it wears off.
func _draw_emp(hud: Control, me: Node) -> void:
	var sz: Vector2 = hud.size
	if _emp_t < 0.9:
		var k := 1.0 - _emp_t / 0.9
		hud.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.8, 0.88, 1.0, 0.75 * k * k))
	var left := 0.0
	for id: int in seen:
		if int(seen[id][0]) == EMP and float(seen[id][6]) > 0.9:
			left = maxf(left, EMP_TIME - _emp_t)
	var cyc := fmod(_emp_t, 1.7)
	var burst := 1.0 if cyc < 0.18 else 0.25
	_static(hud, sz, roundi(40 * burst), 0.18 * burst)
	for i in roundi(3 * burst):
		hud.draw_rect(Rect2(randf_range(-30, 30), randf() * sz.y, sz.x, randf_range(4, 18)), Color(0.4, 0.55, 1.0, 0.08 * burst))
	var flick := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.025)
	var r := Rect2(sz.x * 0.5 - 170.0, 160.0, 340.0, 40.0)
	hud.draw_rect(r, Color(0.04, 0.06, 0.14, 0.75))
	hud.draw_rect(r, Color(0.5, 0.65, 1.0, flick), false, 2.0)
	var tex := StreakLook.icon_tex(EMP, true)
	if tex != null:
		hud.draw_texture_rect(tex, Rect2(r.position + Vector2(10, 6), Vector2(28, 28)), false, Color(0.7, 0.8, 1.0, flick))
	hud.call("_text", r.position + Vector2(48, 28), "EMP  ·  SYSTEMS DOWN  %d" % ceili(maxf(left, 0.0)), 21, Color(0.85, 0.9, 1.0, flick), 4)


## Icons over one's own side's sentries, drones and crates (with their health), and a red bracket on an enemy drone that is close and in sight.
func _draw_marks(hud: Control, me: Node) -> void:
	var cam := hud.get_viewport().get_camera_3d()
	if cam == null or piloting >= 0:
		return
	var space: PhysicsDirectSpaceState3D = cam.get_world_3d().direct_space_state
	for id: int in seen:
		var s: Array = seen[id]
		var kind := int(s[0])
		if kind != SENTRY and kind != DRONE and kind != DROP and kind != DOGS:
			continue
		var ours: bool = int(s[1]) == me.peer_id or (int(s[2]) > 0 and int(s[2]) == me.side)
		var v: Node3D = shown.get(id)
		var at3: Vector3 = (v.global_position if v != null else s[3]) + Vector3.UP * {SENTRY: 1.9, DROP: 1.6, DOGS: 1.35}.get(kind, 0.55)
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
		elif (kind == DRONE or kind == DOGS) and far < 22.0:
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


## HUD while steering a rocket (1.35.0, redone): thin sharp white lines over the black-and-white picture: the frame,
## the middle sight and its guide lines, height and speed tapes, the fuel line, where it will hit with how far the blast
## reaches there, boxes on the enemy (red) and marks over friends (blue).
func draw_pilot(hud: Control, _me: Node) -> void:
	var sz: Vector2 = hud.size
	var c := sz * 0.5
	var u := clampf(sz.y / 900.0, 0.8, 2.4)
	if _lost_t < 0.7: # the rocket hit: the feed breaks up, then back to one's own eyes
		var k := 1.0 - _lost_t / 0.7
		hud.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.05, 0.05, 0.94 * k))
		_static(hud, sz, 260, 0.5 * k)
		hud.call("_text", c + Vector2(0, -10 * u), "SIGNAL LOST", roundi(40 * u), Color(1, 1, 1, k), 5, false, 1)


## The live missile camera's HUD, on its own layer over the picture.
func _draw_scope(hud: Control) -> void:
	var me: Node = fight.game.local_player()
	if piloting < 0 or _cam == null or me == null:
		return
	var sz: Vector2 = hud.size
	var c := sz * 0.5
	var u := clampf(sz.y / 900.0, 0.8, 2.4)
	var w := Color(0.96, 0.98, 1.0, 0.92)
	var dim := Color(0.96, 0.98, 1.0, 0.32)
	if _steer_t < 0.5: # the feed coming on
		var k := 1.0 - _steer_t / 0.5
		hud.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.85 * k * k))
		_static(hud, sz, 180, 0.45 * k)
	var half := Vector2(minf(sz.y * 0.66, sz.x * 0.44), sz.y * 0.40)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := c + half * corner
		_hline(hud, at, at - Vector2(80 * u * corner.x, 0), w, 3.0 * u)
		_hline(hud, at, at - Vector2(0, 80 * u * corner.y), w, 3.0 * u)
	var r := 52.0 * u # the sight: a square of corners, ticks, guide lines out to the frame, a dot
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := c + Vector2(r, r) * corner
		_hline(hud, at, at - Vector2(18 * u * corner.x, 0), w, 2.5 * u)
		_hline(hud, at, at - Vector2(0, 18 * u * corner.y), w, 2.5 * u)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var lim := half.x if d.y == 0.0 else half.y
		_hline(hud, c + d * (r + 12 * u), c + d * (r + 40 * u), w, 2.5 * u)
		_hline(hud, c + d * (r + 54 * u), c + d * (lim - 28 * u), dim, 1.5 * u)
	hud.draw_rect(Rect2(c - Vector2(2.5, 2.5) * u, Vector2(5, 5) * u), w)
	var alt := _fly_pos.y - _bounds.position.y
	var tx := c.x + half.x - 46 * u # height tape (right): a tick every 5 m, a number every 25
	var step := 7.0 * u
	var base := floorf(alt / 5.0)
	for i in range(-14, 15):
		var m := (base + i) * 5.0
		var y := c.y - (m - alt) / 5.0 * step
		if absf(y - c.y) > half.y * 0.62:
			continue
		var long_ := fmod(m, 25.0) == 0.0
		_hline(hud, Vector2(tx, y), Vector2(tx + (14.0 if long_ else 7.0) * u, y), w if long_ else dim, 1.5 * u)
		if long_ and absf(y - c.y) > 14 * u:
			_stext(hud, Vector2(tx + 18 * u, y + 5 * u), "%d" % roundi(m), roundi(18 * u), dim, 0)
	hud.draw_rect(Rect2(Vector2(tx + 16 * u, c.y - 17 * u), Vector2(70 * u, 34 * u)), Color(0, 0, 0, 0.55))
	hud.draw_rect(Rect2(Vector2(tx + 16 * u, c.y - 17 * u), Vector2(70 * u, 34 * u)), w, false, 1.5 * u)
	_stext(hud, Vector2(tx + 51 * u, c.y + 9 * u), "%d" % roundi(alt), roundi(24 * u), w, 1)
	_stext(hud, Vector2(tx + 42 * u, c.y - half.y * 0.62 - 10 * u), "ALT M", roundi(18 * u), w, 1)
	var sx := c.x - half.x + 46 * u # speed (left)
	hud.draw_rect(Rect2(Vector2(sx - 86 * u, c.y - 17 * u), Vector2(70 * u, 34 * u)), Color(0, 0, 0, 0.55))
	hud.draw_rect(Rect2(Vector2(sx - 86 * u, c.y - 17 * u), Vector2(70 * u, 34 * u)), w, false, 1.5 * u)
	_stext(hud, Vector2(sx - 51 * u, c.y + 9 * u), "%d" % roundi(_fly_speed * 3.6), roundi(24 * u), w, 1)
	_stext(hud, Vector2(sx - 42 * u, c.y - half.y * 0.62 - 10 * u), "KM/H", roundi(18 * u), w, 1)
	var top := c.y - half.y + 34 * u # the name and the fuel left
	_stext(hud, Vector2(c.x, top), NAMES[ROCKET].to_upper() + "   TV", roundi(24 * u), w, 1)
	var left := clampf(1.0 - _steer_t / ROCKET_LIFE, 0.0, 1.0)
	var bw := 300.0 * u
	hud.draw_rect(Rect2(Vector2(c.x - bw * 0.5, top + 12 * u), Vector2(bw, 6 * u)), Color(0, 0, 0, 0.5))
	hud.draw_rect(Rect2(Vector2(c.x - bw * 0.5, top + 12 * u), Vector2(bw * left, 6 * u)), w if left > 0.25 else Color(1.0, 0.35, 0.3))
	var bot := c.y + half.y - 18 * u
	if _boost:
		_stext(hud, Vector2(c.x, bot), "BOOST", roundi(28 * u), w, 1)
	else:
		_stext(hud, Vector2(c.x, bot + 26 * u), "MOUSE  STEER", roundi(17 * u), dim, 1)
	if not _boost and fmod(Time.get_ticks_msec() * 0.001, 0.9) < 0.6:
		_stext(hud, Vector2(c.x, bot), "%s  BOOST" % _net().key_text("shoot").to_upper(), roundi(25 * u), w, 1)
	if _impact != Vector3.INF and not _cam.is_position_behind(_impact): # where it will hit, and the blast there
		var t1 := _impact_n.cross(Vector3.FORWARD if absf(_impact_n.z) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := _impact_n.cross(t1)
		var ring := PackedVector2Array()
		var whole := true
		for i in 33:
			var a := TAU * i / 32.0
			var p3 := _impact + _impact_n * 0.1 + (t1 * cos(a) + t2 * sin(a)) * float(BLAST_ROCKET[0])
			if _cam.is_position_behind(p3):
				whole = false
				break
			ring.append(_cam.unproject_position(p3))
		if whole:
			hud.draw_polyline(ring, Color(1.0, 0.4, 0.32, 0.8), 2.5 * u, true)
		var ip := _cam.unproject_position(_impact)
		var dd := 8.0 * u
		hud.draw_polyline(PackedVector2Array([ip + Vector2(0, -dd), ip + Vector2(dd, 0), ip + Vector2(0, dd), ip + Vector2(-dd, 0), ip + Vector2(0, -dd)]), w, 1.5 * u, true)
		var dist := _fly_pos.distance_to(_impact)
		_stext(hud, ip + Vector2(20 * u, -12 * u), "%d M  %.1f S" % [roundi(dist), dist / maxf(_fly_speed, 1.0)], roundi(18 * u), w, 0)
	var aim := _fly_pos + _steer * 60.0 # where the mouse is taking it
	if not _cam.is_position_behind(aim):
		var ap := _cam.unproject_position(aim)
		if ap.distance_to(c) > 8.0 * u:
			hud.draw_arc(ap, 7.0 * u, 0, TAU, 20, dim, 1.5 * u, true)
	var lock: Node = null
	var best := 170.0 * u
	for q in fight.game.all_players():
		if not q.alive or q == me:
			continue
		var at3: Vector3 = q.global_position + Vector3.UP * 0.9
		if _cam.is_position_behind(at3):
			continue
		var at := _cam.unproject_position(at3)
		if not fight.foes(me, q): # a friend: a small blue mark over the head
			var fp := _cam.unproject_position(q.global_position + Vector3.UP * 2.1)
			var fs := 6.0 * u
			hud.draw_colored_polygon(PackedVector2Array([fp + Vector2(0, -fs), fp + Vector2(fs, 0), fp + Vector2(0, fs), fp + Vector2(-fs, 0)]), Color(0.35, 0.7, 1.0, 0.9))
			continue
		var bs := clampf(1100.0 / maxf(_cam.global_position.distance_to(at3), 1.0), 9.0, 34.0) * u
		var red := Color(1.0, 0.28, 0.22, 0.95)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var k := at + Vector2(bs, bs) * corner
			hud.draw_line(k, k - Vector2(bs * 0.55 * corner.x, 0), red, 2.0 * u)
			hud.draw_line(k, k - Vector2(0, bs * 0.55 * corner.y), red, 2.0 * u)
		if at.distance_to(c) < best:
			best = at.distance_to(c)
			lock = q
	if lock != null:
		var la := _cam.unproject_position(lock.global_position + Vector3.UP * 0.9)
		_stext(hud, la + Vector2(0, 44 * u), "TARGET  %d M" % roundi(_cam.global_position.distance_to(lock.global_position)), roundi(18 * u), Color(1.0, 0.4, 0.32), 1)




## HUD text on the missile camera: the game's body font with a dark edge (align 0 left, 1 middle, 2 right).
func _stext(hud: Control, at: Vector2, t: String, px: int, col: Color, align := 0) -> void:
	var f: Font = UiTheme.body()
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == 1:
		at.x -= w * 0.5
	elif align == 2:
		at.x -= w
	at = at.round()
	hud.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(3, px / 6), Color(0, 0, 0, 0.6 * col.a))
	hud.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## A sharp HUD line with a thin dark edge, so it reads on bright and dark ground alike.
func _hline(hud: Control, a: Vector2, b: Vector2, col: Color, wd: float) -> void:
	hud.draw_line(a, b, Color(0, 0, 0, col.a * 0.45), wd + 2.0, true)
	hud.draw_line(a, b, col, wd, true)
