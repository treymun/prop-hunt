class_name HordeQuest
extends Node3D
## (1.33.0) What the maps made for Zombies have beyond the boards, guns and drinks, as in the games it follows (HordePlan.kit):
## the power switch deep in the map, the forge's quest (on the Manor three Soul Lanterns, filled with kills near them, open the
## Crypt Vault), a buildable in three parts (a shield worn on the back), two traps bought at a lever, radio logs, the hidden song,
## the main quest that gives every drink, and the boss's slam that smashes a machine until somebody pays to mend it. The server
## keeps `state` and `shields` (synced); every screen draws from them. A child of Horde.

const S_SOUL := 0 # 0, 1, 2: the souls in each lantern
const S_PARTS := 3 # bits: the parts picked up (1, 2, 4), 8 = built
const S_TRAP := 4 # each trap: tenths of a second it still runs, then s it rests (4, 5 and 6, 7)
const S_LOGS := 8 # bits: the radio logs heard
const S_SONGS := 9 # bits: the song objects found (8 = the song has played)
const S_BELLS := 10 # bits: the handbells picked up
const S_STAGE := 11 # the main quest: 0 = bells to find, 1 = the ritual runs, 2 = done
const S_HOLD := 12 # s of the ritual left
const S_LOCK := 13 # the machine the boss smashed: its thing + 1 (0 = none)
const S_CRATE := 14 # where the crate stands (kit "crates")
const S_SONG_T := 15 # s the song has still to play
const S_BREAK := 16 # (Metro) bits: the breakers thrown
const S_LOCKDOWN := 17 # s of the lockdown left (both breakers thrown: then the power comes on)
const S_LIFT := 18 # (Metro) the forge's lift: 0 = up, 1.. = s still coming down, 99 = down
const S_RIDE := 19 # (Metro) tenths of a second the shuttle still runs (0 = standing at a stop)
const S_STOP := 20 # the stop it stands at (or runs to)
const S_TURRET := 21 # (Metro) s the turret still fires (0 = not set down)
const S_TURRET_X := 22 # where it stands, in cm
const S_TURRET_Y := 23
const S_TURRET_Z := 24
const S_TURRET_BY := 25 # the peer carrying it (0 = nobody, -1 = used this wave)
const S_SWITCH := 26 # (Metro) bits: the track switches thrown
const S_STALL := 27 # (Harbor) s of the shooting gallery's round left
const S_STALL_HIT := 28 # bits: its targets knocked down this round
const COUNT := 29

const REACH := 1.7 # m to use something
const SHIELD_HP := 1500
const MEND := 500 # what a smashed machine costs to mend
const BUILD := 2.4 # s to build
const RITUAL_NEAR := 10.0 # m from the heart somebody has to be for the ritual to go on
const SOUL_FLIGHT := 0.55 # s a soul takes to its lantern
const LOCKDOWN := 25 # s (Metro) the plant locks down once both breakers are thrown
const LIFT_DOWN := 6 # s the forge's lift takes to come down
const LIFT_HIGH := 8.5 # m it starts above its floor
const TURRET_TIME := 45 # s a turret fires once set down
const TURRET_REACH := 17.0
const TURRET_EVERY := 0.11 # s between its shots
const PUDDLE_EVERY := 2.5 # s (the Hazmat boss) between the burning puddles it leaves
const PUDDLE_LASTS := 6.0
const PUDDLE_R := 1.6
const STALL_TIME := 20 # s (Harbor) a round of the shooting gallery
const STALL_PAY := 50 # points a target
const STALL_ALL := 500 # more for all of them
const STALL_REACH := 0.3 # m: a shot this close to a target knocks it down

enum {POWER, PART, BENCH, TRAP, LOG, SONG, BELL, HEART, SHUTTLE, LIFT, SWITCH, STALL}

var horde: Horde
var state := PackedInt32Array() # synced
var shields := PackedInt32Array() # synced: [peer, what is left of their shield]

# --- server
var _held := {} # peer -> [kind, i, s held]
var _trap_t := [0.0, 0.0] # s each trap still runs
var _trap_rest := [0.0, 0.0]
var _hit_t := {} # (traps) peer -> s until it hurts them again
var _broke := {} # peer -> the wave their shield broke in (a new one from the next)
var _bell_t := 0.0
var _song_t := 0.0

# --- every screen
var _built_for: Node = null
var _nodes := {} # "kind:i" -> Node3D
var _lights := {} # "kind:i" -> OmniLight3D
var _shown := PackedInt32Array()
var _t := 0.0
var _hold_t := 0.0
var _lever: Node3D # the power switch's handle
var _lamp_mat: StandardMaterial3D
var _chandelier: Node3D # (the Manor's trap) the model...
var _chandelier_light: OmniLight3D # ...and its light
var _chandelier_y := 0.0
var _bolts: MeshInstance3D # the shock gate's arcs (the last made: _bolt_of has them all)
var _bolt_of := {} # (1.33.0) trap index -> its arcs (shock, rail)
var _lock_t := 0.0 # (Metro, server) the lockdown's second
var _lock_by := ""
var _lift_t := 0.0
var _ride_left := 0.0 # (server) s of the shuttle's run left
var _ride_from := 0
var _turret_left := 0.0
var _turret_shot := 0.0
var _turret_owner := 0 # (server) who set it down (the kills are theirs)
var _turret_wave := -1
var _puddles: Array = [] # (server) [where, s left]
var _puddle_t := {} # beast id -> s until its next puddle
var _levers: Array = [] # [handle, lamp material] of each power switch
var _car: Node3D # (every screen) the shuttle
var _car_from := Vector3.ZERO
var _car_to := Vector3.ZERO
var _car_t := -1.0 # s into its run (-1 = standing)
var _car_sound: AudioStreamPlayer3D
var _riding := false # (owner) we ride it...
var _ride_off := Vector3.ZERO # ...standing here on it
var _turret: Node3D
var _turret_head: Node3D
var _strobes: Array = [] # (Metro) the lockdown's amber lights
var _klaxon_t := 0.0
var _lift_y := 1.0 # 1 = up, 0 = down
var _lift_node: Node3D
var _hums: Array = [] # machines that hum once the power is on
var _steam_t := 0.0
var _bolt_t := 0.0
var _backs := {} # peer -> the shield node on their back
var _souls: Array = [] # [node, from, to, s]
var _stall_t := 0.0 # (Harbor) s into the shooting gallery's round (server and every screen)
var _stall_sec := 0.0 # (server) the round's second
var _targets: Array = [] # (every screen) the gallery's targets
var _carousel: Node3D # (Harbor) the carousel trap's model...
var _spin := 0.0 # ...and how fast it turns
var _trap_snd := [0.0, 0.0] # s until a running trap's sound plays again
var _beam: Node3D # (Harbor) the lighthouse beam's turning head
var _beam_light: SpotLight3D
var _beam_glow: OmniLight3D
var _beam_k := 0.0
var _cable: MeshInstance3D


func kit() -> Dictionary:
	return HordePlan.kit(horde.fight.game.map_id)


func has(what: String) -> bool:
	return kit().has(what)


func get_at(i: int) -> int:
	return state[i] if i < state.size() else 0


# ------------------------------------------------------------------ server

func begin() -> void:
	state = PackedInt32Array()
	state.resize(COUNT)
	shields = PackedInt32Array()
	_held.clear()
	_trap_t = [0.0, 0.0]
	_trap_rest = [0.0, 0.0]
	_hit_t.clear()
	_broke.clear()
	_bell_t = 0.0
	_lock_t = 0.0
	_lift_t = 0.0
	_ride_left = 0.0
	_turret_left = 0.0
	_turret_owner = 0
	_turret_wave = -1
	_puddles.clear()
	_puddle_t.clear()


func stop() -> void:
	state = PackedInt32Array()
	shields = PackedInt32Array()


## The vault is open once every lantern is full (or the doors were all opened by a rule or a test).
func lanterns_full() -> bool:
	var q: Dictionary = kit().get("forge_quest", {})
	if q.is_empty():
		return true
	if str(q.get("kind", "lanterns")) in ["lift", "beam"]: # (Metro) the lift is down, (Harbor) the beam is lit (or a rule opened every door)
		return get_at(S_LIFT) >= 99 or horde.shop.is_open(int(q["door"]))
	for i in (q["at"] as Array).size():
		if get_at(S_SOUL + i) < int(q["kills"]):
			return false
	return true


## Server: one of them died at `at`: a soul for the lantern near it.
func killed(at: Vector3) -> void:
	var q: Dictionary = kit().get("forge_quest", {})
	if q.is_empty() or state.size() < COUNT or str(q.get("kind", "lanterns")) != "lanterns" or lanterns_full():
		return
	for i in (q["at"] as Array).size():
		var spot: Vector3 = q["at"][i]
		if get_at(S_SOUL + i) >= int(q["kills"]) or Vector2(spot.x - at.x, spot.z - at.z).length() > float(q["reach"]) or absf(spot.y - at.y) > 2.5:
			continue
		state[S_SOUL + i] += 1
		_soul.rpc(i, at)
		if state[S_SOUL + i] >= int(q["kills"]):
			_lantern_full.rpc(i)
			if lanterns_full():
				var door := int(q["door"])
				if door >= 0 and not horde.shop.is_open(door):
					horde.shop._free_way(door)
				_vault_open.rpc()
				print("[PH] horde: the lanterns are full: the vault opens")
		return


func tick(delta: float) -> void:
	if state.size() < COUNT:
		begin()
	_traps(delta)
	_holding(delta)
	_ritual(delta)
	_lockdown(delta)
	_lift(delta)
	_ride(delta)
	_turret_fire(delta)
	_hazmat(delta)
	_stall(delta)
	if Net.args.has("quest-test"):
		_test(delta)
	if get_at(S_SONG_T) > 0:
		_song_t += delta
		if _song_t >= 1.0:
			_song_t = 0.0
			state[S_SONG_T] -= 1


func _traps(delta: float) -> void:
	var traps: Array = kit().get("traps", [])
	for i in mini(traps.size(), 2):
		var t: Dictionary = traps[i]
		if _trap_t[i] > 0.0:
			var was: float = _trap_t[i]
			_trap_t[i] = maxf(float(_trap_t[i]) - delta, 0.0)
			var ran := float(t["lasts"]) - float(_trap_t[i])
			if str(t["kind"]) == "chandelier":
				if was > float(t["lasts"]) - 0.45 and float(_trap_t[i]) <= float(t["lasts"]) - 0.45: # (it lands)
					_trap_hits(t, 9999, 70)
			elif ran > 0.2:
				_trap_hits(t, 9999, 12)
			if _trap_t[i] <= 0.0:
				_trap_rest[i] = float(t["rest"])
		elif _trap_rest[i] > 0.0:
			_trap_rest[i] = maxf(float(_trap_rest[i]) - delta, 0.0)
		state[S_TRAP + i * 2] = ceili(float(_trap_t[i]) * 10.0)
		state[S_TRAP + i * 2 + 1] = ceili(float(_trap_rest[i]))
	for id: int in _hit_t.keys():
		_hit_t[id] = float(_hit_t[id]) - delta
		if float(_hit_t[id]) <= 0.0:
			_hit_t.erase(id)


func _in_zone(t: Dictionary, at: Vector3) -> bool:
	var r: Rect2 = t["zone"]
	return r.has_point(Vector2(at.x, at.z)) and absf(at.y - float(t["y"])) < 2.0


## What a trap does to all in it: the dead die (a boss loses a share), people are hurt now and then.
func _trap_hits(t: Dictionary, dmg: int, people_dmg: int) -> void:
	var shock := str(t["kind"]) != "chandelier"
	for z: Horde.Beast in horde.beasts.values():
		if not _in_zone(t, z.at) or z.state in Horde.AWAY:
			continue
		if ZombieBody.is_boss(z.kind):
			if not shock or randf() < 0.05:
				z.hp = maxi(z.hp - roundi(z.most * (0.25 if not shock else 0.04)), 1)
				horde.boss = ceili(100.0 * z.hp / z.most)
			continue
		horde.kill(z, null, false, Vector3.UP if not shock else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), 0.6, Firefight.BY_GRENADE if not shock else -1)
		if dmg <= 0:
			break
	for p in horde.standing():
		if _in_zone(t, p.global_position) and not _hit_t.has(p.peer_id):
			_hit_t[p.peer_id] = 0.5 if shock else 9.0
			horde.fight.hurt(p, null, people_dmg, {"dir": Vector3.DOWN, "how": "blast", "gun": -1})


## Server: what somebody holds the use key at (building, the ritual's start).
func _holding(delta: float) -> void:
	for p in horde.standing():
		var n := near(p)
		if n.is_empty() or not horde.fight.holds(p) or not _needs_hold(n):
			_held.erase(p.peer_id)
			continue
		var h: Array = _held.get(p.peer_id, [n[0], n[1], 0.0])
		if int(h[0]) != int(n[0]) or int(h[1]) != int(n[1]):
			h = [n[0], n[1], 0.0]
		h[2] = float(h[2]) + delta
		_held[p.peer_id] = h
		if float(h[2]) >= BUILD:
			_held.erase(p.peer_id)
			state[S_PARTS] |= 8
			_built.rpc(p.display_name)
			print("[PH] horde: %s builds the %s" % [p.display_name, str(kit()["build"]["name"])])


func _needs_hold(n: Array) -> bool:
	return int(n[0]) == BENCH and get_at(S_PARTS) & 7 == 7 and get_at(S_PARTS) & 8 == 0


func _ritual(delta: float) -> void:
	if get_at(S_STAGE) != 1:
		return
	var q: Dictionary = kit()["quest"]
	var heart: Vector3 = q["heart"]
	var near_any := horde.standing().any(func(p: Node) -> bool: return p.global_position.distance_to(heart) < RITUAL_NEAR)
	if not near_any:
		return
	_bell_t += delta
	if _bell_t < 1.0:
		return
	_bell_t = 0.0
	state[S_HOLD] -= 1
	if state[S_HOLD] % 10 == 0 and state[S_HOLD] > 0:
		_toll.rpc()
	if state[S_HOLD] > 0:
		return
	state[S_STAGE] = 2
	for p in horde._folks():
		if not p.alive:
			continue
		for k in Perks.COUNT:
			if horde.shop.empty(k):
				continue
			p.perks = Perks.with(p.perks, k)
		p.max_health = roundi(int(horde.fight.game.rule("health")) * PH.PERK_TOUGH)
		p.health = p.max_health
		horde.fight._medal.rpc_id(p.peer_id, str(q.get("medal", "The ritual is done")), horde._pay(p, 2500))
	_ritual_done.rpc()
	print("[PH] horde: the main quest is done")


## The ritual runs (on the Metro also the lockdown): the dead come faster.
func defending() -> bool:
	return get_at(S_STAGE) == 1 or get_at(S_LOCKDOWN) > 0


## (Metro) Both breakers thrown: the plant locks down for LOCKDOWN s, then the power is on (and the track gate opens).
func _lockdown(delta: float) -> void:
	if get_at(S_LOCKDOWN) <= 0:
		return
	_lock_t += delta
	if _lock_t < 1.0:
		return
	_lock_t = 0.0
	state[S_LOCKDOWN] -= 1
	if state[S_LOCKDOWN] > 0:
		return
	if horde.shop.power == 0:
		horde.shop.power = 1
		horde.shop._powered.rpc(_lock_by)
	var door := int(kit()["power"].get("opens", -1))
	if door >= 0 and not horde.shop.is_open(door):
		horde.shop._free_way(door)
	print("[PH] horde: the lockdown is over: the power is on")


## (Metro) The forge's lift on its way down; once it is down its gate opens.
func _lift(delta: float) -> void:
	var v := get_at(S_LIFT)
	if v <= 0 or v >= 99:
		return
	_lift_t += delta
	if _lift_t < 1.0:
		return
	_lift_t = 0.0
	state[S_LIFT] -= 1
	if state[S_LIFT] > 0:
		return
	state[S_LIFT] = 99
	var door := int(kit()["forge_quest"].get("door", -1))
	if door >= 0 and not horde.shop.is_open(door):
		horde.shop._free_way(door)
	_vault_open.rpc()
	print("[PH] horde: the forge's lift is down")


## (Metro) The shuttle on its run: whatever of the dead stands on the track before it is gone (a boss only loses a little).
func _ride(delta: float) -> void:
	if get_at(S_RIDE) <= 0:
		return
	var sh: Dictionary = kit()["shuttle"]
	var ride := float(sh.get("ride", 5.0))
	_ride_left = maxf(_ride_left - delta, 0.0)
	state[S_RIDE] = ceili(_ride_left * 10.0)
	var a: Vector3 = sh["stops"][_ride_from]
	var b: Vector3 = sh["stops"][1 - _ride_from]
	var at := a.lerp(b, _ease(1.0 - _ride_left / ride))
	var along := (b - a).normalized()
	for z: Horde.Beast in horde.beasts.values():
		if not bool(sh.get("mow", true)):
			break
		if z.state in Horde.AWAY or z.hp <= 0:
			continue
		var d := z.at - at
		if absf(d.y) > 2.0 or absf(d.dot(along)) > 5.2 or absf(d.cross(along).y) > 1.8:
			continue
		if ZombieBody.is_boss(z.kind):
			z.hp = maxi(z.hp - roundi(z.most * 0.01), 1)
			continue
		horde.kill(z, null, false, (along + Vector3.UP * 0.6).normalized(), 1.4, -1)
	if state[S_RIDE] <= 0:
		state[S_STOP] = 1 - _ride_from
		print("[PH] horde: the shuttle is at stop %d" % state[S_STOP])


## (Harbor) The shooting gallery's round: its seconds, then what it paid.
func _stall(delta: float) -> void:
	if get_at(S_STALL) <= 0:
		return
	_stall_t += delta
	_stall_sec += delta
	if _stall_sec < 1.0:
		return
	_stall_sec = 0.0
	state[S_STALL] -= 1
	if state[S_STALL] <= 0:
		var n := 0
		for i in (kit()["stall"]["targets"] as Array).size():
			n += int(get_at(S_STALL_HIT) & (1 << i) != 0)
		_stall_over.rpc(n)
		print("[PH] horde: the shooting gallery's round is over (%d down)" % n)


## Where target `i` of the gallery is `t` s into a round (every screen works it out the same way).
func target_at(i: int, t: float) -> Vector3:
	var st: Dictionary = kit()["stall"]
	var base: Vector3 = st["targets"][i]
	var along: Vector3 = st.get("along", Vector3.RIGHT)
	return base + along * sin(t * (1.1 + 0.3 * (i % 3)) + i * 1.7) * float(st.get("swing", 0.8))


## Server (Firefight.shot): a shot went from `from` to each of `ends`: does it knock a target of the gallery down?
func shot(p: Node, from: Vector3, ends: PackedVector3Array) -> void:
	if state.size() < COUNT or get_at(S_STALL) <= 0:
		return
	var targets: Array = kit()["stall"]["targets"]
	for to: Vector3 in ends:
		for i in targets.size():
			if get_at(S_STALL_HIT) & (1 << i) != 0:
				continue
			var at := target_at(i, _stall_t)
			if at.distance_to(Geometry3D.get_closest_point_to_segment(at, from, to)) > STALL_REACH:
				continue
			state[S_STALL_HIT] |= 1 << i
			var all := get_at(S_STALL_HIT) == (1 << targets.size()) - 1
			var got := horde._pay(p, STALL_PAY + (STALL_ALL if all else 0))
			_stall_hit.rpc(i, p.display_name, got, all)
			if all:
				state[S_STALL] = 0
				print("[PH] horde: %s knocks every target down" % p.display_name)
			break


## Test hook (--quest-test): goes through a map's power, forge lift, shuttle, turret and main quest by itself, a few seconds apart.
var _test_t := 0.0
var _test_step := 0
func _test(delta: float) -> void:
	_test_t += delta
	var k := kit()
	var p: Node = horde.standing()[0] if not horde.standing().is_empty() else null
	var at := [3.0, 34.0, 42.0, 50.0, 56.0, 64.0]
	if _test_step >= at.size() or _test_t < float(at[_test_step]):
		return
	_test_step += 1
	print("[PH] quest test: step %d" % _test_step)
	match _test_step:
		1:
			if not (k["power"].get("breakers", []) as Array).is_empty():
				state[S_BREAK] = 3
				state[S_LOCKDOWN] = LOCKDOWN
				_lock_by = "Test"
				_breaker_thrown.rpc(1, "Test", true)
			elif k.has("power") and horde.shop.power != 1: # (Harbor) one switch: the power is on
				horde.shop.power = 1
				horde.shop._powered.rpc("Test")
		2:
			if str(k.get("forge_quest", {}).get("kind", "")) in ["lift", "beam"] and horde.shop.power == 1:
				state[S_LIFT] = LIFT_DOWN
				_lift_call.rpc("Test")
		3:
			if k.has("shuttle") and horde.shop.power == 1:
				_ride_from = get_at(S_STOP)
				_ride_left = float(k["shuttle"].get("ride", 5.0))
				state[S_STOP] = 1 - _ride_from
				state[S_RIDE] = ceili(_ride_left * 10.0)
				_ride_go.rpc(_ride_from, false)
		4:
			state[S_PARTS] = 15
			if str(k.get("build", {}).get("kind", "")) == "turret" and p != null:
				var where: Vector3 = p.global_position
				state[S_TURRET_X] = roundi(where.x * 100.0)
				state[S_TURRET_Y] = roundi(where.y * 100.0)
				state[S_TURRET_Z] = roundi(where.z * 100.0)
				state[S_TURRET] = TURRET_TIME
				state[S_TURRET_BY] = -1
				_turret_left = TURRET_TIME
				_turret_owner = p.peer_id
				_turret_wave = horde.wave
				_turret_up.rpc(where, "Test")
			for i in mini((k.get("traps", []) as Array).size(), 2): # every trap once
				_trap_t[i] = float(k["traps"][i]["lasts"])
				_trap_on.rpc(i)
			if k.has("stall"): # a round of the shooting gallery
				state[S_STALL] = STALL_TIME
				state[S_STALL_HIT] = 0
				_stall_t = 0.0
				_stall_on.rpc("Test")
		5:
			state[S_BELLS] = 7
			state[S_SWITCH] = (1 << (k.get("quest", {}).get("switches", []) as Array).size()) - 1
			for i in (k.get("quest", {}).get("switches", []) as Array).size():
				_switch_thrown.rpc(i, "Test")
		6:
			if k.has("quest"):
				state[S_STAGE] = 1
				state[S_HOLD] = 12
				_ritual_on.rpc("Test")


static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## (Metro) The turret set down fires at the nearest it can see until it runs out; a new wave and it can be taken again.
func _turret_fire(delta: float) -> void:
	if get_at(S_TURRET_BY) == -1 and get_at(S_TURRET) <= 0 and horde.wave != _turret_wave:
		state[S_TURRET_BY] = 0
	if get_at(S_TURRET) <= 0:
		return
	_turret_left = maxf(_turret_left - delta, 0.0)
	state[S_TURRET] = ceili(_turret_left)
	if _turret_left <= 0.0:
		_turret_gone.rpc()
		return
	_turret_shot -= delta
	if _turret_shot > 0.0:
		return
	_turret_shot = TURRET_EVERY
	var at := _turret_at() + Vector3.UP * 0.95
	var space: PhysicsDirectSpaceState3D = horde.fight.game.get_world_3d().direct_space_state
	var best: Horde.Beast = null
	var far := TURRET_REACH
	for z: Horde.Beast in horde.beasts.values():
		if z.state in Horde.AWAY or z.hp <= 0:
			continue
		var d := at.distance_to(z.at + Vector3.UP)
		if d < far and space.intersect_ray(PhysicsRayQueryParameters3D.create(at, z.at + Vector3.UP * 1.1, PH.LAYER_WORLD)).is_empty():
			far = d
			best = z
	if best == null:
		return
	var by: Node = horde.fight.game.get_player(_turret_owner)
	var big := ZombieBody.is_boss(best.kind)
	var dmg := maxi(60, roundi(best.most * 0.004)) if big else maxi(90, roundi(best.most * 0.2))
	var dir := (best.at - at).normalized()
	var hit_at := best.at + Vector3.UP * 1.2
	if by != null:
		horde.hurt(best.id, by, dmg, false, best.at, dir, 0.5, -1)
	else:
		best.hp -= dmg
		if best.hp <= 0:
			horde.kill(best, null, false, dir, 0.5, -1)
	_turret_bang.rpc(hit_at)


func _turret_at() -> Vector3:
	return Vector3(get_at(S_TURRET_X), get_at(S_TURRET_Y), get_at(S_TURRET_Z)) * 0.01


## (Metro) The Hazmat boss leaves burning green puddles behind it; standing in one hurts.
func _hazmat(delta: float) -> void:
	for z: Horde.Beast in horde.beasts.values():
		if z.kind != ZombieBody.K.HAZMAT or z.state in Horde.AWAY or z.hp <= 0:
			continue
		var t := float(_puddle_t.get(z.id, PUDDLE_EVERY)) - delta
		if t <= 0.0:
			t = PUDDLE_EVERY
			_puddles.append([z.at, PUDDLE_LASTS])
			_puddle.rpc(z.at)
		_puddle_t[z.id] = t
	if _puddles.is_empty():
		return
	for pd: Array in _puddles.duplicate():
		pd[1] = float(pd[1]) - delta
		if float(pd[1]) <= 0.0:
			_puddles.erase(pd)
			continue
		var at: Vector3 = pd[0]
		for p in horde.standing():
			var d: Vector3 = p.global_position - at
			if Vector2(d.x, d.z).length() < PUDDLE_R and absf(d.y) < 1.2 and not _hit_t.has(p.peer_id):
				_hit_t[p.peer_id] = 0.5
				horde.fight.hurt(p, null, 9, {"dir": Vector3.UP, "how": "blast", "gun": -1})


## Server: the boss's slam at `at` smashes the machine nearest to it (one at a time).
func slam(at: Vector3) -> void:
	if state.size() < COUNT or get_at(S_LOCK) > 0:
		return
	var best := -1
	var far := 6.5
	for i in horde.shop._things.size():
		var t: Array = horde.shop._things[i]
		if int(t[0]) < HordePlan.CRATE:
			continue
		var d := (t[1] as Vector3).distance_to(at)
		if d < far:
			far = d
			best = i
	if best < 0:
		return
	state[S_LOCK] = best + 1
	_smashed.rpc(best)
	print("[PH] horde: the boss smashes thing %d" % best)


func locked(i: int) -> bool:
	return get_at(S_LOCK) == i + 1


func unlock(p: Node) -> void:
	var i := get_at(S_LOCK) - 1
	state[S_LOCK] = 0
	_mended.rpc(i, p.display_name)
	print("[PH] horde: %s mends thing %d" % [p.display_name, i])


## Server: a blow at `p` from `from`; what of `dmg` gets through (a shield on the back takes what comes from behind).
func shield_takes(p: Node, from: Vector3, dmg: int) -> int:
	var at := shields.find(p.peer_id)
	if at < 0 or at % 2 == 1:
		return dmg
	var look: Vector3 = -(p.head as Node3D).global_basis.z
	var to: Vector3 = (from - p.global_position).slide(Vector3.UP).normalized()
	if Vector2(look.x, look.z).normalized().dot(Vector2(to.x, to.z)) > -0.25: # (from the front or the side: it is on the back)
		return dmg
	shields[at + 1] -= dmg * 2
	_clang.rpc(p.peer_id)
	if shields[at + 1] <= 0:
		var left := shields.duplicate()
		left.remove_at(at + 1)
		left.remove_at(at)
		shields = left
		_broke[p.peer_id] = horde.wave
		_shield_broke.rpc(p.peer_id)
	return 0


func shield_of(p: Node) -> int:
	var at := shields.find(p.peer_id)
	return shields[at + 1] if at >= 0 and at % 2 == 0 else 0


## A player is gone or down for good: the shield stays theirs (it is on their back) unless they leave.
func left_game(id: int) -> void:
	if state.size() >= COUNT and get_at(S_TURRET_BY) == id:
		state[S_TURRET_BY] = 0
	var at := shields.find(id)
	if at >= 0 and at % 2 == 0:
		var left := shields.duplicate()
		left.remove_at(at + 1)
		left.remove_at(at)
		shields = left


# ------------------------------------------------------------------ what one can use

## [kind, i, where] of everything one can walk up to.
func _spots() -> Array:
	var k := kit()
	var out := []
	if k.has("power"):
		var brk: Array = k["power"].get("breakers", [])
		if brk.is_empty():
			out.append([POWER, 0, k["power"]["at"]])
		for i in brk.size(): # (Metro) a breaker in each of two rooms
			out.append([POWER, i, brk[i]["at"]])
	if k.has("build"):
		for i in (k["build"]["parts"] as Array).size():
			out.append([PART, i, k["build"]["parts"][i][0]])
		out.append([BENCH, 0, (k["build"]["at"] as Vector3) + Vector3.UP * 0.9])
	for i in (k.get("traps", []) as Array).size():
		out.append([TRAP, i, k["traps"][i]["lever"]])
	for i in (k.get("logs", []) as Array).size():
		out.append([LOG, i, k["logs"][i][0]])
	if k.has("songs"):
		for i in (k["songs"]["at"] as Array).size():
			out.append([SONG, i, k["songs"]["at"][i][0]])
	if k.has("quest"):
		for i in (k["quest"]["at"] as Array).size():
			out.append([BELL, i, k["quest"]["at"][i]])
		out.append([HEART, 0, (k["quest"]["heart"] as Vector3) + Vector3.UP * 1.0])
		for i in (k["quest"].get("switches", []) as Array).size():
			out.append([SWITCH, i, (k["quest"]["switches"][i][0] as Vector3) + Vector3.UP * 1.0])
	if k.has("shuttle"):
		for i in (k["shuttle"]["consoles"] as Array).size():
			out.append([SHUTTLE, i, (k["shuttle"]["consoles"][i][0] as Vector3) + Vector3.UP * 1.0])
	var fq: Dictionary = k.get("forge_quest", {})
	if fq.has("console"):
		out.append([LIFT, 0, (fq["console"][0] as Vector3) + Vector3.UP * 1.0])
	if k.has("stall"):
		out.append([STALL, 0, k["stall"]["at"]])
	return out


func _gone(kind: int, i: int) -> bool:
	match kind:
		PART:
			return get_at(S_PARTS) & (1 << i) != 0
		LOG:
			return false
		SONG:
			return get_at(S_SONGS) & (1 << i) != 0
		BELL:
			return get_at(S_BELLS) & (1 << i) != 0
		POWER:
			return get_at(S_BREAK) & (1 << i) != 0 and horde.shop.power == 1
	return false


## What `p` stands at: [kind, i] or [].
func near(p: Node) -> Array:
	if state.size() < COUNT:
		return []
	var at: Vector3 = p.global_position + Vector3.UP * 1.0
	var fwd: Vector3 = -(p.head as Node3D).global_basis.z
	var best := []
	var far := REACH
	for s: Array in _spots():
		if _gone(s[0], s[1]):
			continue
		var to: Vector3 = (s[2] as Vector3) - at
		var flat := Vector2(to.x, to.z).length()
		var reach := REACH + (0.8 if int(s[0]) == HEART else 0.0)
		if flat < minf(far, reach) and absf(to.y) < 1.6 and (flat < 0.6 or Vector2(to.x, to.z).normalized().dot(Vector2(fwd.x, fwd.z).normalized()) > 0.3):
			far = flat
			best = [s[0], s[1]]
	return best


## [price, words, can it be done now].
func _offer(p: Node, kind: int, i: int) -> Array:
	var k := kit()
	var power := horde.shop.power == 1
	match kind:
		POWER:
			var brk: Array = k["power"].get("breakers", [])
			if brk.is_empty():
				return [0, "Throw the switch: power for the whole house" if not power else "The power is on", not power]
			if power:
				return [0, "The power is on", false]
			if get_at(S_LOCKDOWN) > 0:
				return [0, "Lockdown: hold out %d s" % get_at(S_LOCKDOWN), false]
			if get_at(S_BREAK) & (1 << i) != 0:
				return [0, "This breaker is thrown: the other is in %s" % str(brk[1 - i].get("room", "another room")), false]
			var thrown := 0
			for b in brk.size():
				thrown += int(get_at(S_BREAK) & (1 << b) != 0)
			return [0, "Throw the breaker (%d of %d)" % [thrown + 1, brk.size()], true]
		PART:
			return [0, "Pick up %s" % str(k["build"]["parts"][i][1]), true]
		BENCH:
			var b: Dictionary = k["build"]
			var parts := get_at(S_PARTS)
			if parts & 8 == 0:
				var have := (parts & 1) + (parts >> 1 & 1) + (parts >> 2 & 1)
				return [0, "Build the %s" % b["name"] if have == 3 else "A workbench: %d of 3 parts for the %s" % [have, b["name"]], have == 3]
			if str(b.get("kind", "shield")) == "turret": # (Metro) one turret: carried, set down, then it recharges for the next wave
				if get_at(S_TURRET) > 0:
					return [0, "The %s is firing: %d s" % [b["name"], get_at(S_TURRET)], false]
				if get_at(S_TURRET_BY) == -1:
					return [0, "The %s is recharging: next round" % b["name"], false]
				if get_at(S_TURRET_BY) != 0:
					return [0, "Somebody carries the %s" % b["name"], false]
				return [0, "Take the %s" % b["name"], true]
			if shield_of(p) > 0:
				return [0, "You carry the %s" % b["name"], false]
			if int(_broke.get(p.peer_id, -1)) == horde.wave and multiplayer.is_server():
				return [0, "Your shield broke: another after this round", false]
			return [0, "Take the %s" % b["name"], true]
		TRAP:
			var t: Dictionary = k["traps"][i]
			if not power:
				return [0, "%s: no power yet" % t["name"], false]
			if get_at(S_TRAP + i * 2) > 0:
				return [0, "%s is on" % t["name"], false]
			if get_at(S_TRAP + i * 2 + 1) > 0:
				return [0, "%s: ready in %d s" % [t["name"], get_at(S_TRAP + i * 2 + 1)], false]
			return [int(t["price"]), str(t["name"]), true]
		LOG:
			return [0, "A radio: listen" if get_at(S_LOGS) & (1 << i) == 0 else "A radio: listen again", true]
		SONG:
			return [0, str(k["songs"].get("use", "A gramophone: wind it up")), true]
		BELL:
			return [0, "Pick up a %s" % str(k["quest"].get("item", "handbell")), true]
		SWITCH:
			var q: Dictionary = k["quest"]
			var sw := str(q.get("switch_name", "track switch"))
			if get_at(S_SWITCH) & (1 << i) != 0:
				return [0, str(q.get("switch_done", "The %s is thrown" % sw)), false]
			var fuses := get_at(S_BELLS)
			var got := (fuses & 1) + (fuses >> 1 & 1) + (fuses >> 2 & 1)
			if got < 3:
				return [0, "%s: it wants 3 %ss (%d found)" % [sw.capitalize(), q.get("item", "fuse"), got], false]
			if not power:
				return [0, "%s: no power yet" % sw.capitalize(), false]
			return [0, str(q.get("switch_use", "Throw the %s" % sw)), true]
		SHUTTLE:
			var sh: Dictionary = k["shuttle"]
			var noun := str(sh.get("noun", "shuttle"))
			if not power:
				return [0, "The %s: no power yet" % noun, false]
			if get_at(S_RIDE) > 0:
				return [0, "The %s is running" % noun, false]
			if get_at(S_STOP) != i:
				return [0, "Call the %s" % noun, true]
			return [int(sh.get("price", 500)), "Ride the %s to %s" % [noun, str(sh["names"][1 - i])], true]
		LIFT:
			var fq: Dictionary = k["forge_quest"]
			if lanterns_full():
				return [0, "", false]
			if not power:
				return [0, "%s: no power yet" % fq["console"][2], false]
			if get_at(S_LIFT) > 0:
				return [0, str(fq.get("busy", "The lift is coming down: %d s")) % get_at(S_LIFT), false]
			return [0, str(fq.get("use", "Bring the freight lift down")), true]
		STALL:
			var st: Dictionary = k["stall"]
			if not power:
				return [0, "%s: no power yet" % st.get("name", "The shooting gallery"), false]
			if get_at(S_STALL) > 0:
				var down := 0
				for b in (st["targets"] as Array).size():
					down += int(get_at(S_STALL_HIT) & (1 << b) != 0)
				return [0, "%s: %d s, %d of %d down" % [st.get("name", "The shooting gallery"), get_at(S_STALL), down, (st["targets"] as Array).size()], false]
			return [int(st.get("price", 250)), "%s: %d s, %d a target" % [st.get("name", "The shooting gallery"), STALL_TIME, STALL_PAY], true]
		HEART:
			var q: Dictionary = k["quest"]
			match get_at(S_STAGE):
				1:
					return [0, str(q.get("hold_hud", "Hold out at the belltower: %d s")) % get_at(S_HOLD), false]
				2:
					return [0, "", false]
			var bells := get_at(S_BELLS)
			var have := (bells & 1) + (bells >> 1 & 1) + (bells >> 2 & 1)
			if have < 3:
				return [0, "%s: %d of 3 %ss" % [q["name"], have, q.get("item", "handbell")], false]
			var sw: Array = q.get("switches", [])
			if not sw.is_empty() and get_at(S_SWITCH) != (1 << sw.size()) - 1:
				return [0, "%s: %s first" % [q["name"], str(q.get("switch_first", "throw the track switches"))], false]
			if not power:
				return [0, "%s: no power yet" % q["name"], false]
			if horde.rest > 0:
				return [0, "%s: wait for the next round" % q["name"], false]
			return [0, str(q.get("use", "Ring the handbells: begin %s" % str(q["name"]).to_lower())), true]
	return [0, "", false]


func prompt(me: Node) -> Array:
	var n := near(me)
	if n.is_empty():
		_hold_t = 0.0
		if state.size() >= COUNT and get_at(S_TURRET_BY) == me.peer_id and me.is_on_floor():
			return [Net.key_text("use"), "Set down the %s" % str(kit()["build"]["name"]), 0.0, true]
		return []
	var o := _offer(me, n[0], n[1])
	if str(o[1]) == "":
		return []
	if _needs_hold(n):
		if horde.fight.holds(me) or Input.is_action_pressed("use"):
			_hold_t = minf(_hold_t + get_process_delta_time() / BUILD, 1.0)
		else:
			_hold_t = 0.0
		return [Net.key_text("use"), "Hold to %s" % str(o[1]).to_lower(), _hold_t, true]
	_hold_t = 0.0
	if not o[2]:
		return ["", o[1], 0.0, true]
	var price := int(o[0])
	return [Net.key_text("use"), str(o[1]) + ("  ·  %d" % price if price > 0 else ""), 0.0, me.cash >= price]


## Owner: the use key. True when it was meant for one of these.
func use_pressed(p: Node) -> bool:
	var n := near(p)
	if n.is_empty():
		if state.size() >= COUNT and get_at(S_TURRET_BY) == p.peer_id and p.is_on_floor():
			_set_turret.rpc_id(1)
			return true
		return false
	if _needs_hold(n):
		return true
	var o := _offer(p, n[0], n[1])
	if not o[2] or int(o[0]) > p.cash:
		Sfx.play_ui(horde.fight.game, "denied", -6.0)
		return true
	_use.rpc_id(1, n[0], n[1])
	return true


@rpc("any_peer", "call_local", "reliable")
func _use(kind: int, i: int) -> void:
	if not multiplayer.is_server() or not horde._on() or not horde.fight.live():
		return
	var p: Node = horde.fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or p.down or p.team != PH.Team.HUNTER:
		return
	var spot := Vector3.INF
	for s: Array in _spots():
		if int(s[0]) == kind and int(s[1]) == i:
			spot = s[2]
	if spot == Vector3.INF or _gone(kind, i) or spot.distance_to(p.global_position + Vector3.UP) > REACH + 2.0:
		return
	var o := _offer(p, kind, i)
	if not o[2] or p.cash < int(o[0]):
		return
	p.cash -= int(o[0])
	var k := kit()
	match kind:
		POWER:
			var brk: Array = k["power"].get("breakers", [])
			if brk.is_empty():
				horde.shop.power = 1
				horde.shop._powered.rpc(p.display_name)
				print("[PH] horde: %s turns the power on" % p.display_name)
			else:
				state[S_BREAK] |= 1 << i
				var all := (1 << brk.size()) - 1
				_breaker_thrown.rpc(i, p.display_name, get_at(S_BREAK) == all)
				if get_at(S_BREAK) == all:
					state[S_LOCKDOWN] = LOCKDOWN
					_lock_t = 0.0
					_lock_by = p.display_name
				print("[PH] horde: %s throws breaker %d" % [p.display_name, i + 1])
		PART:
			state[S_PARTS] |= 1 << i
			_picked.rpc(PART, i, p.display_name)
		BENCH:
			if str(k["build"].get("kind", "shield")) == "turret":
				state[S_TURRET_BY] = p.peer_id
			else:
				shields.append_array([p.peer_id, SHIELD_HP])
			_took_shield.rpc(p.peer_id)
		TRAP:
			_trap_t[i] = float(k["traps"][i]["lasts"])
			state[S_TRAP + i * 2] = ceili(float(_trap_t[i]) * 10.0)
			_trap_on.rpc(i)
			print("[PH] horde: %s sets off %s" % [p.display_name, k["traps"][i]["name"]])
		LOG:
			state[S_LOGS] |= 1 << i
			_radio.rpc(i)
		SONG:
			state[S_SONGS] |= 1 << i
			var all := (k["songs"]["at"] as Array).size()
			var found := 0
			for b in all:
				found += int(get_at(S_SONGS) & (1 << b) != 0)
			if found >= all and get_at(S_SONGS) & 8 == 0:
				state[S_SONGS] |= 8
				state[S_SONG_T] = ceili(Sfx.CATALOG.get(str(k["songs"]["sound"]), ["", 110.0])[1])
				print("[PH] horde: the song plays")
			_wound.rpc(i, found, all)
		BELL:
			state[S_BELLS] |= 1 << i
			_picked.rpc(BELL, i, p.display_name)
		HEART:
			state[S_STAGE] = 1
			state[S_HOLD] = ceili(float(k["quest"]["hold"]))
			_bell_t = 0.0
			_ritual_on.rpc(p.display_name)
			print("[PH] horde: %s begins the ritual" % p.display_name)
		SWITCH:
			state[S_SWITCH] |= 1 << i
			_switch_thrown.rpc(i, p.display_name)
		SHUTTLE:
			var sh: Dictionary = k["shuttle"]
			var calling := get_at(S_STOP) != i # (it stands at the other stop: it comes here, empty)
			_ride_from = 1 - i if calling else i
			_ride_left = float(sh.get("ride", 5.0))
			state[S_STOP] = 1 - _ride_from
			state[S_RIDE] = ceili(_ride_left * 10.0)
			_ride_go.rpc(_ride_from, calling)
			print("[PH] horde: %s runs the shuttle from stop %d" % [p.display_name, _ride_from])
		LIFT:
			state[S_LIFT] = LIFT_DOWN
			_lift_t = 0.0
			_lift_call.rpc(p.display_name)
			print("[PH] horde: %s calls the forge's lift" % p.display_name)
		STALL:
			state[S_STALL] = STALL_TIME
			state[S_STALL_HIT] = 0
			_stall_t = 0.0
			_stall_sec = 0.0
			_stall_on.rpc(p.display_name)
			print("[PH] horde: %s plays the shooting gallery" % p.display_name)


## (Metro) Owner -> server: set the turret we carry down before us.
@rpc("any_peer", "call_local", "reliable")
func _set_turret() -> void:
	if not multiplayer.is_server() or not horde._on():
		return
	var p: Node = horde.fight.game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or p.down or get_at(S_TURRET_BY) != p.peer_id:
		return
	var fwd: Vector3 = -(p.head as Node3D).global_basis.z
	fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	var at: Vector3 = p.global_position + fwd * 0.9
	var space: PhysicsDirectSpaceState3D = horde.fight.game.get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.6, at + Vector3.UP * 0.6, PH.LAYER_WORLD)).is_empty():
		at = p.global_position # (a wall before us: at our feet)
	state[S_TURRET_X] = roundi(at.x * 100.0)
	state[S_TURRET_Y] = roundi(at.y * 100.0)
	state[S_TURRET_Z] = roundi(at.z * 100.0)
	state[S_TURRET] = TURRET_TIME
	state[S_TURRET_BY] = -1
	_turret_left = TURRET_TIME
	_turret_shot = 0.6
	_turret_owner = p.peer_id
	_turret_wave = horde.wave
	_turret_up.rpc(at, p.display_name)
	print("[PH] horde: %s sets the turret down" % p.display_name)


# ------------------------------------------------------------------ every screen: what happens

@rpc("authority", "call_local", "reliable")
func _soul(i: int, from: Vector3) -> void:
	if Fx.off() or not _nodes.has("lantern:%d" % i):
		return
	var to: Vector3 = (_nodes["lantern:%d" % i] as Node3D).global_position + Vector3.UP * 0.35
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	ball.mesh = sm
	ball.material_override = _glow_mat(Color(0.55, 1.0, 0.8, 0.85))
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	ball.global_position = from + Vector3.UP * 1.1
	_souls.append([ball, from + Vector3.UP * 1.1, to, 0.0])
	Sfx.play_at(horde.fight.game, "ghost_lamp", from + Vector3.UP, -8.0, 5.0)


@rpc("authority", "call_local", "reliable")
func _lantern_full(i: int) -> void:
	var game: Node = horde.fight.game
	var n := _nodes.get("lantern:%d" % i) as Node3D
	if n != null:
		Sfx.play_at(game, "toy_chime", n.global_position + Vector3.UP, 0.0, 12.0)
		Fx.emit(game, n.global_position + Vector3.UP * 0.4, Fx.bit_mesh("spark"), {"amount": 30, "life": 0.9, "dir": Vector3.UP, "spread": 180.0,
			"vel": Vector2(0.6, 2.4), "ramp": [Color(0.7, 1.0, 0.85), Color(0.3, 0.9, 0.6, 0.0)]})
	if game.hud:
		var q: Dictionary = kit().get("forge_quest", {})
		game.hud.fight.banner("A Soul Lantern burns: the %s" % (q["names"][i] if not q.is_empty() else ""), Color(0.55, 1.0, 0.75))


@rpc("authority", "call_local", "reliable")
func _vault_open() -> void:
	var q: Dictionary = kit().get("forge_quest", {})
	Sfx.play_voice(horde.fight.game, "vo_zz_forge", 0.8)
	var ghostly: bool = str(q.get("kind", "lanterns")) == "lanterns"
	Sfx.play_ui(horde.fight.game, "ghost_door" if ghostly else "shutter", -2.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner(str(q.get("open", "The three lanterns burn: the Crypt Vault is open, and the Gun Forge in it")), Color(0.62, 0.3, 1.0))


@rpc("authority", "call_local", "reliable")
func _breaker_thrown(i: int, who: String, last: bool) -> void:
	var game: Node = horde.fight.game
	var brk: Array = kit()["power"]["breakers"]
	var where: Vector3 = brk[i]["at"]
	Sfx.play_at(game, "breaker", where, 2.0, 14.0)
	if not game.hud:
		return
	if last:
		game.hud.fight.banner("%s threw the last breaker: LOCKDOWN! Hold out %d seconds" % [who, LOCKDOWN], Color(1.0, 0.62, 0.1))
		Sfx.play_ui(game, "klaxon", -2.0)
	else:
		game.hud.fight.banner("%s threw a breaker: the other is in %s" % [who, brk[1 - i].get("room", "another room")], Color(1.0, 0.8, 0.35))


@rpc("authority", "call_local", "reliable")
func _lift_call(who: String) -> void:
	var q: Dictionary = kit()["forge_quest"]
	var cage: Vector3 = q.get("cage", q.get("lamp", Vector3.ZERO))
	var noise := str(q.get("call_sound", "lift")) # (one of: lift, beam_on)
	Sfx.play_at(horde.fight.game, noise, cage, 4.0, 40.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner(str(q.get("call", "%s called the freight lift down")) % who, Color(0.62, 0.3, 1.0))


@rpc("authority", "call_local", "reliable")
func _ride_go(from: int, empty: bool) -> void:
	var sh: Dictionary = kit()["shuttle"]
	_car_from = sh["stops"][from]
	_car_to = sh["stops"][1 - from]
	_car_t = 0.0
	var game: Node = horde.fight.game
	if _car_sound != null:
		_car_sound.play()
	var me: Node = game.local_player()
	if me != null and not empty and me.alive and not me.down and _on_car(me.global_position, _car_from):
		_riding = true
		_ride_off = me.global_position - _car_from
	if game.hud and not empty:
		game.hud.fight.banner("The %s leaves for %s" % [str(sh.get("noun", "shuttle")), str(sh["names"][1 - from])], Color(1.0, 0.8, 0.2))


## Is `at` on the shuttle standing at `stop`?
func _on_car(at: Vector3, stop: Vector3) -> bool:
	var sh: Dictionary = kit()["shuttle"]
	var along := ((sh["stops"][1] as Vector3) - (sh["stops"][0] as Vector3)).normalized()
	var d := at - stop
	var flat := Vector3(along.x, 0, along.z).normalized()
	return absf(d.dot(flat)) < float(sh.get("half", 4.6)) and absf(d.cross(flat).y) < float(sh.get("wide", 1.9)) and absf(d.y) < 1.5


@rpc("authority", "call_local", "reliable")
func _stall_on(who: String) -> void:
	_stall_t = 0.0
	var st: Dictionary = kit()["stall"]
	var booth: Vector3 = st["at"]
	Sfx.play_at(horde.fight.game, "toy_bell", booth, 2.0, 20.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("%s steps up to the shooting gallery" % who, Color(1.0, 0.75, 0.3))


@rpc("authority", "call_local", "reliable")
func _stall_hit(i: int, who: String, got: int, all: bool) -> void:
	var at := target_at(i, _stall_t)
	Sfx.play_at(horde.fight.game, "stall_hit", at, 2.0, 25.0)
	var game: Node = horde.fight.game
	if game.hud and all:
		game.hud.fight.banner("%s knocks every target down: +%d" % [who, got], Color(1.0, 0.85, 0.3))
	elif game.hud and game.local_player() != null and game.local_player().display_name == who:
		game.hud.fight.medal("Target down", got)


@rpc("authority", "call_local", "reliable")
func _stall_over(n: int) -> void:
	var st: Dictionary = kit()["stall"]
	var booth: Vector3 = st["at"]
	Sfx.play_at(horde.fight.game, "toy_bell", booth, -2.0, 20.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("The shooting gallery: %d of %d down" % [n, (st["targets"] as Array).size()], Color(1.0, 0.75, 0.3))


@rpc("authority", "call_local", "reliable")
func _turret_up(at: Vector3, who: String) -> void:
	var game: Node = horde.fight.game
	Sfx.play_at(game, "build", at + Vector3.UP, 0.0, 10.0)
	if _turret != null:
		_turret.global_position = at
		_turret.visible = true
	if game.hud:
		game.hud.fight.banner("%s set down the %s" % [who, kit()["build"]["name"]], UiTheme.FLUORO)


@rpc("authority", "call_local", "unreliable")
func _turret_bang(hit: Vector3) -> void:
	if _turret == null or not _turret.visible:
		return
	var game: Node = horde.fight.game
	var muzzle := _turret.global_position + Vector3.UP * 0.95
	if _turret_head != null:
		var to := hit - _turret_head.global_position
		_turret_head.rotation.y = atan2(-to.x, -to.z) - _turret.rotation.y
		muzzle = _turret_head.global_position + Basis(Vector3.UP, _turret_head.global_rotation.y) * Vector3(0, 0.05, -0.8)
	Sfx.play_at(game, "lmg", muzzle, -6.0, 40.0)
	if not Fx.off():
		Fx.emit(game, muzzle, Fx.bit_mesh("spark"), {"amount": 4, "life": 0.08, "dir": (hit - muzzle).normalized(), "spread": 18.0, "vel": Vector2(3.0, 7.0),
			"ramp": [Color(1.0, 0.85, 0.4), Color(1.0, 0.4, 0.1, 0.0)]})
		Fx.light(game, muzzle, Color(1.0, 0.75, 0.35), 2.0, 4.0, 0.05)


@rpc("authority", "call_local", "reliable")
func _turret_gone() -> void:
	if _turret != null:
		Sfx.play_at(horde.fight.game, "break_metal", _turret.global_position + Vector3.UP * 0.6, -2.0, 10.0)
		_turret.visible = false


@rpc("authority", "call_local", "reliable")
func _switch_thrown(i: int, who: String) -> void:
	var q: Dictionary = kit()["quest"]
	var lever: Vector3 = q["switches"][i][0]
	Sfx.play_at(horde.fight.game, "breaker", lever, 2.0, 14.0)
	if horde.fight.game.hud:
		var n := 0
		for b in (q["switches"] as Array).size():
			n += int(get_at(S_SWITCH) & (1 << b) != 0 or b == i)
		horde.fight.game.hud.fight.banner("%s threw a track switch (%d of %d)" % [who, n, (q["switches"] as Array).size()], Color(0.95, 0.85, 0.5))


## (Metro) A burning green puddle where the Hazmat boss walked.
@rpc("authority", "call_local", "unreliable")
func _puddle(at: Vector3) -> void:
	var game: Node = horde.fight.game
	if Fx.off() or game._map == null:
		return
	var n := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = PUDDLE_R
	cm.bottom_radius = PUDDLE_R
	cm.height = 0.02
	cm.radial_segments = 20
	n.mesh = cm
	n.material_override = _glow_mat(Color(0.45, 1.0, 0.15, 0.55))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = at + Vector3.UP * 0.03
	var l := _small_lamp(Color(0.5, 1.0, 0.2), 0.8, 3.5)
	l.position = Vector3.UP * 0.4
	n.add_child(l)
	Sfx.play_at(game, "fuse_loop", at, -4.0, 8.0)
	var tw := n.create_tween()
	tw.tween_interval(PUDDLE_LASTS - 1.0)
	tw.tween_property(n, "scale", Vector3(0.2, 1.0, 0.2), 1.0)
	tw.tween_callback(n.queue_free)
	for k in 5:
		get_tree().create_timer(k * 1.1).timeout.connect(func() -> void:
			if is_instance_valid(n):
				Fx.emit(game, at + Vector3.UP * 0.1, Fx.bit_mesh("spark"), {"amount": 8, "life": 0.9, "dir": Vector3.UP, "spread": 50.0, "vel": Vector2(0.4, 1.6),
					"ramp": [Color(0.6, 1.0, 0.25), Color(0.2, 0.6, 0.1, 0.0)]}))


@rpc("authority", "call_local", "reliable")
func _built(who: String) -> void:
	var b: Dictionary = kit()["build"]
	var at: Vector3 = b["at"]
	Sfx.play_at(horde.fight.game, "build", at + Vector3.UP, 0.0, 10.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("%s built the %s" % [who, b["name"]], UiTheme.FLUORO)


@rpc("authority", "call_local", "reliable")
func _picked(kind: int, i: int, who: String) -> void:
	var game: Node = horde.fight.game
	var key := ("part:%d" if kind == PART else "bell:%d") % i
	var n := _nodes.get(key) as Node3D
	if n != null:
		var ping: String = str(kit().get("quest", {}).get("pick", "toy_bell")) # (one of: toy_bell, part_pick)
		Sfx.play_at(game, "part_pick" if kind == PART else ping, n.global_position, 0.0, 8.0)
		n.visible = false
	if game.hud:
		var q: Dictionary = kit().get("quest", {})
		if kind == PART:
			var have := 0
			for b in 3:
				have += int(get_at(S_PARTS) & (1 << b) != 0 or b == i)
			game.hud.fight.banner("%s found %s (%d of 3)" % [who, kit()["build"]["parts"][i][1], have], UiTheme.FLUORO)
		else:
			var have := 0
			for b in 3:
				have += int(get_at(S_BELLS) & (1 << b) != 0 or b == i)
			game.hud.fight.banner("%s found a %s (%d of 3)" % [who, q.get("item", "handbell"), have], Color(0.95, 0.85, 0.5))


@rpc("authority", "call_local", "reliable")
func _took_shield(id: int) -> void:
	var p: Node = horde.fight.game.get_player(id)
	if p != null:
		Sfx.play_at(horde.fight.game, "part_pick", p.global_position + Vector3.UP, 0.0, 8.0)


@rpc("authority", "call_local", "unreliable")
func _clang(id: int) -> void:
	var p: Node = horde.fight.game.get_player(id)
	if p != null:
		Sfx.play_at(horde.fight.game, "impact_metal", p.global_position + Vector3.UP * 1.2, 2.0, 8.0)
		if p == horde.fight.game.local_player():
			Sfx.play_ui(horde.fight.game, "impact_metal", -4.0)


@rpc("authority", "call_local", "reliable")
func _shield_broke(id: int) -> void:
	var p: Node = horde.fight.game.get_player(id)
	if p == null:
		return
	Sfx.play_at(horde.fight.game, "break_metal", p.global_position + Vector3.UP * 1.2, 2.0, 10.0)
	if p == horde.fight.game.local_player() and horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("Your shield broke", UiTheme.RED)


@rpc("authority", "call_local", "reliable")
func _trap_on(i: int) -> void:
	var t: Dictionary = kit()["traps"][i]
	var game: Node = horde.fight.game
	var lever: Vector3 = t["lever"]
	Sfx.play_at(game, "breaker", lever, 0.0, 8.0)
	var r: Rect2 = t["zone"]
	var mid := Vector3(r.get_center().x, float(t["y"]) + 1.0, r.get_center().y)
	if str(t["kind"]) == "chandelier":
		if _chandelier == null:
			return
		Sfx.play_at(game, "scrape", _chandelier.global_position, 2.0, 14.0)
		var tw := create_tween()
		var floor_y := float(t["y"]) + 0.05
		tw.tween_property(_chandelier, "position:y", floor_y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			Sfx.play_at(game, "break_glass", mid, 4.0, 22.0)
			Sfx.play_at(game, "z_stomp", mid, 4.0, 22.0)
			Fx.emit(game, Vector3(mid.x, floor_y + 0.3, mid.z), Fx.bit_mesh("shard"), {"amount": 40, "life": 1.1, "dir": Vector3.UP, "spread": 80.0, "vel": Vector2(2.0, 6.0),
				"ramp": [Color(1.0, 0.9, 0.6), Color(0.8, 0.7, 0.5, 0.0)]})
			Fx.emit(game, Vector3(mid.x, floor_y + 0.2, mid.z), Fx.bit_mesh("spark"), {"amount": 26, "life": 0.6, "dir": Vector3.UP, "spread": 90.0, "vel": Vector2(1.0, 4.0),
				"ramp": [Color(1.0, 0.7, 0.3), Color(1.0, 0.3, 0.1, 0.0)]})
			MapRooms.haunt(mid, 2.2))
		tw.tween_interval(float(t["lasts"]) + 2.0)
		tw.tween_property(_chandelier, "position:y", _chandelier_y, 7.0).set_trans(Tween.TRANS_SINE)
	elif str(t["kind"]) == "steam":
		Sfx.play_at(game, "steam", mid, 4.0, 22.0)
	elif str(t["kind"]) == "rail":
		Sfx.play_at(game, "rail_arc", mid, 4.0, 26.0)
	elif str(t["kind"]) == "carousel":
		Sfx.play_at(game, "carousel", mid, 4.0, 30.0)
		_trap_snd[i] = 4.4
	elif str(t["kind"]) == "foghorn":
		Sfx.play_at(game, "foghorn", t.get("horn", mid), 6.0, 60.0)
		_trap_snd[i] = 3.2
		_blast(t)
	else:
		Sfx.play_at(game, "flash_ring", mid, -2.0, 12.0)


@rpc("authority", "call_local", "reliable")
func _radio(i: int) -> void:
	var at: Vector3 = kit()["logs"][i][0]
	var sound := str(kit()["logs"][i][1])
	Sfx.play_at(horde.fight.game, "radio_on", at + Vector3.UP * 0.3, 0.0, 6.0)
	if Sfx.CATALOG.has(sound):
		get_tree().create_timer(0.9).timeout.connect(func() -> void: Sfx.play_at(horde.fight.game, sound, at + Vector3.UP * 0.3, 2.0, 14.0))


@rpc("authority", "call_local", "reliable")
func _wound(i: int, found: int, all: int) -> void:
	var game: Node = horde.fight.game
	var at: Vector3 = kit()["songs"]["at"][i][0]
	var s: Dictionary = kit()["songs"]
	Sfx.play_at(game, "radio_on", at + Vector3.UP * 0.4, -2.0, 6.0)
	Sfx.play_at(game, str(s.get("ping", "toy_chime")), at + Vector3.UP * 0.4, -6.0, 6.0)
	if found >= all and game.hud:
		game.hud.fight.banner(str(s.get("plays", "A song plays somewhere in the house...")), Color(0.95, 0.75, 0.4))


@rpc("authority", "call_local", "reliable")
func _ritual_on(who: String) -> void:
	var q: Dictionary = kit()["quest"]
	_toll()
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner(str(q.get("began", "%s rang the handbells: hold out at the belltower for %d seconds!")) % [who, roundi(float(q["hold"]))], Color(0.95, 0.85, 0.5))


@rpc("authority", "call_local", "reliable")
func _toll() -> void:
	var q: Dictionary = kit().get("quest", {})
	if q.is_empty():
		return
	var heart: Vector3 = q["heart"]
	var toll: String = str(q.get("toll", "toy_gong")) # (one of: toy_gong, klaxon)
	var up: float = float(q.get("toll_up", 12.0))
	Sfx.play_at(horde.fight.game, toll, heart + Vector3.UP * up, 6.0, 60.0)
	MapRooms.haunt((q["heart"] as Vector3) + Vector3.UP, 1.6)


@rpc("authority", "call_local", "reliable")
func _ritual_done() -> void:
	Sfx.play_voice(horde.fight.game, "vo_zz_quest", 0.6)
	Sfx.play_ui(horde.fight.game, "powerup", -2.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner(str(kit().get("quest", {}).get("done", "The ritual is done: every drink is yours")), Color(0.95, 0.85, 0.5))


@rpc("authority", "call_local", "reliable")
func _smashed(i: int) -> void:
	var game: Node = horde.fight.game
	if i < 0 or i >= horde.shop._things.size():
		return
	var at: Vector3 = horde.shop._things[i][1]
	Sfx.play_at(game, "machine_lock", at + Vector3.UP, 4.0, 16.0)
	Sfx.play_voice(game, "vo_zz_lock", 0.5)
	Fx.emit(game, at + Vector3.UP * 1.2, Fx.bit_mesh("spark"), {"amount": 40, "life": 0.8, "dir": Vector3.UP, "spread": 120.0, "vel": Vector2(1.5, 5.0),
		"ramp": [Color(1.0, 0.8, 0.4), Color(1.0, 0.3, 0.1, 0.0)]})
	if game.hud:
		game.hud.fight.banner("%s smashed the %s: %d to mend it" % [str(kit().get("boss_name", "The big one")).capitalize(), _thing_name(i), MEND], UiTheme.RED)


@rpc("authority", "call_local", "reliable")
func _mended(i: int, who: String) -> void:
	if i >= 0 and i < horde.shop._things.size():
		Sfx.play_at(horde.fight.game, "machine_unlock", (horde.shop._things[i][1] as Vector3) + Vector3.UP, 0.0, 10.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("%s mended the %s" % [who, _thing_name(i)], UiTheme.FLUORO)


func _thing_name(i: int) -> String:
	if i < 0 or i >= horde.shop._things.size():
		return "machine"
	var what := int(horde.shop._things[i][0])
	if what == HordePlan.CRATE:
		return "crate"
	if what == HordePlan.BENCH:
		return "Gun Forge"
	return "%s machine" % Perks.title(what - HordePlan.DRINK)


# ------------------------------------------------------------------ every screen: the things themselves

func _process(delta: float) -> void:
	if not horde._on() or kit().is_empty():
		if _built_for != null:
			_clear()
		return
	_build()
	if _built_for == null or state.size() < COUNT:
		return
	_t += delta
	if _shown.size() != COUNT:
		_shown.resize(COUNT)
		_shown.fill(-1)
	_look_parts()
	_look_lanterns(delta)
	_look_traps(delta)
	_look_backs()
	_look_power(delta)
	_look_metro(delta)
	_look_harbor(delta)
	for s: Array in _souls.duplicate():
		s[3] = float(s[3]) + delta
		var k := clampf(float(s[3]) / SOUL_FLIGHT, 0.0, 1.0)
		var n: Node3D = s[0]
		var arc := sin(k * PI) * 1.2
		n.global_position = (s[1] as Vector3).lerp(s[2], k * k * (3.0 - 2.0 * k)) + Vector3.UP * arc
		n.scale = Vector3.ONE * (1.0 + 0.3 * sin(_t * 30.0))
		if k >= 1.0:
			n.queue_free()
			_souls.erase(s)


func _look_parts() -> void:
	for i in 3:
		var n := _nodes.get("part:%d" % i) as Node3D
		if n != null:
			n.visible = get_at(S_PARTS) & (1 << i) == 0
			if n.visible:
				n.rotation.y = _t * 0.6 if i == 0 else n.rotation.y
		var b := _nodes.get("bell:%d" % i) as Node3D
		if b != null:
			b.visible = get_at(S_BELLS) & (1 << i) == 0
	var shield := _nodes.get("bench:shield") as Node3D
	if shield != null:
		shield.visible = get_at(S_PARTS) & 8 != 0
	var ghost := _nodes.get("bench:ghost") as Node3D
	if ghost != null:
		ghost.visible = get_at(S_PARTS) & 8 == 0
	for i in 3:
		var g := _nodes.get("song:%d" % i) as Node3D
		if g != null:
			var disc := g.get_node_or_null("Disc") as Node3D
			if disc != null and get_at(S_SONGS) & (1 << i) != 0:
				disc.rotation.y = _t * 3.5


func _look_lanterns(_delta: float) -> void:
	var q: Dictionary = kit().get("forge_quest", {})
	if q.is_empty():
		return
	for i in (q["at"] as Array).size():
		var l := _lights.get("lantern:%d" % i) as OmniLight3D
		if l == null:
			continue
		var k := clampf(float(get_at(S_SOUL + i)) / float(q["kills"]), 0.0, 1.0)
		var full := k >= 1.0
		l.light_energy = lerpf(0.05, 1.3, k) * (1.0 + (0.08 * sin(_t * 9.0 + i) if not full else 0.15 * sin(_t * 2.0 + i)))
		var core := _nodes.get("lantern_core:%d" % i) as MeshInstance3D
		if core != null:
			var m := core.material_override as StandardMaterial3D
			m.albedo_color = Color(0.5, 1.0, 0.8, 0.12 + 0.75 * k)
			core.scale = Vector3.ONE * (0.4 + 0.7 * k)


func _look_traps(delta: float) -> void:
	var traps: Array = kit().get("traps", [])
	for i in mini(traps.size(), 2):
		var t: Dictionary = traps[i]
		var lamp := _nodes.get("trap_lamp:%d" % i) as MeshInstance3D
		var on := get_at(S_TRAP + i * 2) > 0
		var ready := not on and get_at(S_TRAP + i * 2 + 1) == 0 and horde.shop.power == 1
		if lamp != null:
			var c := Color(0.3, 1.0, 0.35) if ready else (Color(1.0, 0.65, 0.1) if on else Color(1.0, 0.15, 0.08))
			(lamp.material_override as StandardMaterial3D).albedo_color = c
			(lamp.material_override as StandardMaterial3D).emission = c
		var handle := _nodes.get("trap_handle:%d" % i) as Node3D
		if handle != null:
			handle.rotation.x = lerpf(handle.rotation.x, -0.7 if not on else 0.7, 1.0 - exp(-delta * 10.0))
		var bolts := _bolt_of.get(i) as MeshInstance3D
		if bolts != null:
			bolts.visible = on
			var light := _lights.get("shock:%d" % i) as OmniLight3D
			if light != null:
				light.visible = on
				light.light_energy = 1.6 + 1.4 * randf()
			if on:
				_bolt_t -= delta
				if _bolt_t <= 0.0:
					_bolt_t = 0.05
					_zap(t, bolts)
					if randf() < 0.3:
						var r: Rect2 = t["zone"]
						Fx.emit(horde.fight.game, Vector3(randf_range(r.position.x, r.end.x), float(t["y"]) + randf_range(0.2, 2.0), randf_range(r.position.y, r.end.y)),
							Fx.bit_mesh("spark"), {"amount": 6, "life": 0.35, "dir": Vector3.UP, "spread": 180.0, "vel": Vector2(1.0, 3.0),
							"ramp": [Color(0.7, 0.95, 1.0), Color(0.3, 0.6, 1.0, 0.0)]})
	if _chandelier_light != null and _chandelier != null:
		_chandelier_light.position.y = _chandelier.position.y + 0.92 * 1.12
		_chandelier_light.visible = _chandelier.position.y > _chandelier_y - 0.5


## The shock gate's arcs: a few crooked lines across the doorway, new every few frames.
func _zap(t: Dictionary, bolts: MeshInstance3D) -> void:
	var im := bolts.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var r: Rect2 = t["zone"]
	var along_z := r.size.y > r.size.x
	var a := Vector3(r.get_center().x, 0, r.position.y + 0.25) if along_z else Vector3(r.position.x + 0.25, 0, r.get_center().y)
	var b := Vector3(r.get_center().x, 0, r.end.y - 0.25) if along_z else Vector3(r.end.x - 0.25, 0, r.get_center().y)
	var rail := str(t["kind"]) == "rail" # (the third rail: arcs that crawl along it, low)
	for k in (6 if rail else 4):
		var y := float(t["y"]) + (randf_range(0.08, 0.7) if rail else randf_range(0.25, 2.1))
		if rail:
			var from := randf_range(0.0, 0.8)
			if along_z:
				a = Vector3(r.get_center().x + randf_range(-0.4, 0.4) * r.size.x, 0, lerpf(r.position.y, r.end.y, from))
				b = a + Vector3(0, 0, r.size.y * 0.2)
			else:
				a = Vector3(lerpf(r.position.x, r.end.x, from), 0, r.get_center().y + randf_range(-0.4, 0.4) * r.size.y)
				b = a + Vector3(r.size.x * 0.2, 0, 0)
		var last := a + Vector3.UP * y
		for s in range(1, 9):
			var nxt := a.lerp(b, s / 8.0) + Vector3.UP * (y + randf_range(-0.25, 0.25)) + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
			if s == 8:
				nxt = b + Vector3.UP * y
			im.surface_add_vertex(last)
			im.surface_add_vertex(nxt)
			last = nxt
	im.surface_end()


## The shields on the backs of the others (ours is in the HUD).
func _look_backs() -> void:
	var game: Node = horde.fight.game
	var me: Node = game.local_player()
	var want := {}
	for k in range(0, shields.size(), 2):
		want[shields[k]] = true
	for id: int in _backs.keys():
		var p: Node = game.get_player(id)
		if not want.has(id) or p == null or not is_instance_valid(_backs[id]):
			if is_instance_valid(_backs[id]):
				(_backs[id] as Node).queue_free()
			_backs.erase(id)
	for id: int in want:
		var p: Node = game.get_player(id)
		if p == null or p == me or _backs.has(id) or p.get("model") == null:
			continue
		var s := _shield_look()
		(p.model as Node3D).add_child(s)
		s.position = Vector3(0, 1.12, 0.2)
		s.rotation = Vector3(0.12, 0.0, 0.0)
		s.scale = Vector3.ONE * 0.85
		_backs[id] = s
	for id: int in _backs:
		var p: Node = game.get_player(id)
		(_backs[id] as Node3D).visible = p != null and p.alive and not p.down


func _look_power(_delta: float) -> void:
	var power := horde.shop.power == 1
	for i in _levers.size():
		var lv: Array = _levers[i]
		var on := power or get_at(S_BREAK) & (1 << i) != 0
		var handle := lv[0] as Node3D
		if handle != null:
			handle.rotation.x = lerpf(handle.rotation.x, 0.9 if on else -0.9, 0.2)
		var c := Color(0.3, 1.0, 0.35) if power else (Color(1.0, 0.65, 0.1) if on else Color(1.0, 0.18, 0.1))
		var m := lv[1] as StandardMaterial3D
		if m != null:
			m.albedo_color = c
			m.emission = c


## (Metro) The lockdown's lights, the forge's lift, the shuttle, the turret, the track switches, the machines' hum, the steam.
func _look_metro(delta: float) -> void:
	var game: Node = horde.fight.game
	var k := kit()
	var lock := get_at(S_LOCKDOWN) > 0
	for i in _strobes.size():
		var l := _strobes[i] as OmniLight3D
		l.visible = lock
		if lock:
			l.light_energy = 3.2 * maxf(sin(_t * 9.0 + i * 1.7), 0.0)
	if lock:
		_klaxon_t -= delta
		if _klaxon_t <= 0.0:
			_klaxon_t = 3.0
			for i in mini(_strobes.size(), 3):
				Sfx.play_at(game, "klaxon", (_strobes[i] as Node3D).global_position, 0.0, 45.0)
	var fq: Dictionary = k.get("forge_quest", {})
	if str(fq.get("kind", "")) == "lift":
		var v := get_at(S_LIFT)
		var want := 0.0 if (v >= 99 or horde.shop.is_open(int(fq["door"]))) else (1.0 if v <= 0 else float(v - 1) / float(LIFT_DOWN))
		_lift_y = move_toward(_lift_y, want, delta / float(LIFT_DOWN) * 1.1)
		var up := LIFT_HIGH * _ease(_lift_y)
		if _lift_node != null:
			_lift_node.position.y = up
		for t in mini(horde.shop._things.size(), horde.shop._nodes.size()): # (the forge rides down on it)
			if int(horde.shop._things[t][0]) != HordePlan.BENCH:
				continue
			var raw: Variant = horde.shop._nodes[t]
			if raw is Node3D and is_instance_valid(raw):
				(raw as Node3D).global_position.y = (horde.shop._things[t][1] as Vector3).y + up
	if k.has("shuttle") and _car != null:
		var sh: Dictionary = k["shuttle"]
		var me: Node = game.local_player()
		if _car_t >= 0.0:
			_car_t += delta
			var kk := _ease(_car_t / float(sh.get("ride", 5.0)))
			_car.global_position = _car_from.lerp(_car_to, kk)
			if _riding and me != null and me.alive and not me.down:
				me.global_position = _car.global_position + _ride_off
				me.velocity = Vector3.ZERO
			if kk >= 1.0:
				_car_t = -1.0
				_riding = false
		else:
			_riding = false
			_car.global_position = sh["stops"][clampi(get_at(S_STOP), 0, 1)]
	if _turret != null:
		_turret.visible = get_at(S_TURRET) > 0
		if _turret.visible:
			_turret.global_position = _turret_at()
		var made := _nodes.get("bench:shield") as Node3D
		if made != null:
			made.visible = get_at(S_PARTS) & 8 != 0 and get_at(S_TURRET_BY) == 0 and get_at(S_TURRET) == 0
	var q: Dictionary = k.get("quest", {})
	for i in (q.get("switches", []) as Array).size():
		var thrown := get_at(S_SWITCH) & (1 << i) != 0
		var lamp := _nodes.get("switch_lamp:%d" % i) as MeshInstance3D
		if lamp != null:
			var c := Color(0.3, 1.0, 0.35) if thrown else Color(1.0, 0.18, 0.1)
			(lamp.material_override as StandardMaterial3D).albedo_color = c
			(lamp.material_override as StandardMaterial3D).emission = c
		var arm := _nodes.get("switch_arm:%d" % i) as Node3D
		if arm != null:
			arm.rotation.z = lerpf(arm.rotation.z, -0.7 if thrown else 0.7, 1.0 - exp(-delta * 8.0))
	for h: AudioStreamPlayer3D in _hums:
		var on := horde.shop.power == 1 or bool(h.get_meta("always", false))
		if h.playing != on:
			h.playing = on
	var traps: Array = k.get("traps", [])
	for i in mini(traps.size(), 2):
		if str(traps[i]["kind"]) == "steam" and get_at(S_TRAP + i * 2) > 0 and not Fx.off():
			_steam_t -= delta
			if _steam_t <= 0.0:
				_steam_t = 0.08
				var r: Rect2 = traps[i]["zone"]
				Fx.smoke(game, Vector3(randf_range(r.position.x, r.end.x), float(traps[i]["y"]) + randf_range(0.1, 1.6), randf_range(r.position.y, r.end.y)),
					3, 1.0, Color(0.93, 0.93, 0.93, 0.5), 1.0, 1.4, 1.8)


func _clear() -> void:
	for c in get_children():
		c.queue_free()
	for id: int in _backs:
		if is_instance_valid(_backs[id]):
			(_backs[id] as Node).queue_free()
	_backs.clear()
	_nodes.clear()
	_lights.clear()
	_souls.clear()
	_shown = PackedInt32Array()
	_lever = null
	_lamp_mat = null
	_bolts = null
	_bolt_of.clear()
	_levers.clear()
	_strobes.clear()
	_hums.clear()
	_car = null
	_car_sound = null
	_car_t = -1.0
	_riding = false
	_turret = null
	_turret_head = null
	_lift_node = null
	_lift_y = 1.0
	_targets.clear()
	_carousel = null
	_spin = 0.0
	_beam = null
	_beam_light = null
	_beam_glow = null
	_beam_k = 0.0
	_cable = null
	if _chandelier != null and is_instance_valid(_chandelier):
		_chandelier.position.y = _chandelier_y
	_chandelier = null
	_chandelier_light = null
	_built_for = null


func _build() -> void:
	var game: Node = horde.fight.game
	if game._map == null or _built_for == game._map:
		return
	_clear()
	_built_for = game._map
	if Fx.off():
		return
	var k := kit()
	var md := str(k.get("models", "res://assets/maps/manor/"))
	if k.has("power"):
		var brk: Array = k["power"].get("breakers", [])
		if brk.is_empty():
			_make_switch(k["power"])
		for i in brk.size():
			_make_switch(brk[i], "BREAKER %d" % (i + 1))
		for at: Vector3 in k["power"].get("strobes", []):
			var l := _small_lamp(Color(1.0, 0.55, 0.08), 0.0, 16.0)
			add_child(l)
			l.global_position = at
			l.visible = false
			_strobes.append(l)
	for h: Array in k.get("hums", []):
		var a := AudioStreamPlayer3D.new()
		a.stream = Sfx.stream(str(h[1]))
		a.bus = Sfx.bus("Effects")
		a.volume_db = float(h[2]) if h.size() > 2 else -8.0
		a.unit_size = 6.0
		a.max_distance = 40.0
		add_child(a)
		a.global_position = h[0]
		a.set_meta("always", h.size() > 3 and bool(h[3])) # (Harbor) the sea, with the power or without it
		_hums.append(a)
	var q: Dictionary = k.get("forge_quest", {})
	if not q.is_empty():
		for i in (q.get("at", []) as Array).size():
			_make_lantern(i, q["at"][i], md)
		if q.has("console"):
			_make_console(q["console"][0], float(q["console"][1]), str(q["console"][2]).to_upper(), Color(0.62, 0.3, 1.0))
			if q.has("cage"):
				_make_cage(q["cage"])
	if k.has("build"):
		var b: Dictionary = k["build"]
		var parts: Array = b["parts"]
		for i in parts.size():
			var n := Node3D.new()
			add_child(n)
			n.global_position = parts[i][0]
			var pk := str(parts[i][2]) if (parts[i] as Array).size() > 2 else str(["lantern", "plate", "strap"][i])
			match pk:
				"motor":
					var mm := _glb(md + "motor.glb")
					if mm != null:
						n.add_child(mm)
				"belt":
					_belt_part(n)
				"barrel":
					_barrel_part(n)
				"lantern":
					var m := _glb(md + "lantern.glb")
					if m != null:
						m.scale = Vector3.ONE * 0.9
						n.add_child(m)
				"plate":
					_plate_part(n)
				"strap":
					_strap_part(n)
				"ring":
					_ring_part(n)
			n.add_child(_pick_glow(Color(0.35, 0.95, 1.0)))
			_nodes["part:%d" % i] = n
		var bench := Node3D.new()
		add_child(bench)
		bench.global_transform = Transform3D(Basis(Vector3.UP, float(b.get("yaw", 0.0))), (b["at"] as Vector3) + Vector3.UP * 0.78)
		var turret := str(b.get("kind", "shield")) == "turret"
		var made := _shield_look() if not turret else _turret_look()
		made.rotation.x = -PI * 0.5 if not turret else 0.0
		made.position.y = 0.06 if not turret else 0.04
		made.scale = Vector3.ONE * (1.0 if not turret else 0.55)
		bench.add_child(made)
		_nodes["bench:shield"] = made
		var ghost := _shield_look(true) if not turret else _turret_look(true)
		ghost.rotation.x = -PI * 0.5 if not turret else 0.0
		ghost.position.y = 0.06 if not turret else 0.04
		ghost.scale = Vector3.ONE * (1.0 if not turret else 0.55)
		if turret: # (the one set down out there)
			_turret = _turret_look()
			add_child(_turret)
			_turret.visible = false
			_turret_head = _turret.get_meta("head") as Node3D
		bench.add_child(ghost)
		_nodes["bench:ghost"] = ghost
	for i in (k.get("traps", []) as Array).size():
		_make_lever(i, k["traps"][i])
	for i in (k.get("logs", []) as Array).size():
		var m := _glb(md + "radio.glb")
		if m == null:
			m = _glb("res://assets/maps/manor/radio.glb")
		if m == null:
			continue
		add_child(m)
		m.global_position = k["logs"][i][0]
		m.rotation.y = _face_out(k["logs"][i][0])
		var l := _small_lamp(Color(1.0, 0.7, 0.35), 0.35, 1.6)
		m.add_child(l)
		l.position = Vector3(0, 0.35, -0.2)
		_nodes["log:%d" % i] = m
	if k.has("songs"):
		var s: Dictionary = k["songs"]
		for i in (s["at"] as Array).size():
			var m := _glb(md + "%s.glb" % str(s["kind"]))
			if m == null:
				continue
			add_child(m)
			m.global_position = s["at"][i][0]
			m.rotation.y = float(s["at"][i][1])
			_nodes["song:%d" % i] = m
			if str(s["kind"]) != "gramophone":
				continue
			var disc := MeshInstance3D.new() # (the record turns once it is wound up)
			var cm := CylinderMesh.new()
			cm.top_radius = 0.14
			cm.bottom_radius = 0.14
			cm.height = 0.008
			disc.mesh = cm
			disc.material_override = Materials.surface("painted", Color(0.04, 0.04, 0.045), false)
			disc.name = "Disc"
			disc.position = Vector3(0.0, 0.215, 0.03)
			m.add_child(disc)
			_nodes["song:%d" % i] = m
	if k.has("quest"):
		var qq: Dictionary = k["quest"]
		for i in (qq["at"] as Array).size():
			var m := _glb(md + str(qq.get("model", "handbell")) + ".glb")
			if m == null:
				continue
			var n := Node3D.new()
			add_child(n)
			n.global_position = qq["at"][i]
			n.add_child(m)
			m.rotation.y = i * 1.3
			n.add_child(_pick_glow(Color(1.0, 0.85, 0.45)))
			_nodes["bell:%d" % i] = n
		for i in (qq.get("switches", []) as Array).size():
			_make_track_switch(i, qq["switches"][i], md)
	if k.has("shuttle"):
		var sh: Dictionary = k["shuttle"]
		if str(sh.get("kind", "car")) == "pulley":
			_make_pulley(sh)
		else:
			_make_car(sh)
		for i in (sh["consoles"] as Array).size():
			_make_console(sh["consoles"][i][0], float(sh["consoles"][i][1]), str(sh.get("noun", "shuttle")).to_upper(), Color(1.0, 0.8, 0.2))
	if k.has("stall"):
		for i in (k["stall"]["targets"] as Array).size():
			var tg := _make_target(i)
			add_child(tg)
			tg.global_position = target_at(i, 0.0)
			tg.rotation.y = float(k["stall"].get("yaw", 0.0))
			tg.visible = false
			_targets.append(tg)
	var models := game._map.get_node_or_null("Models") as Node3D
	if models != null:
		_carousel = models.get_node_or_null("TrapCarousel") as Node3D
		var lamp := models.get_node_or_null("BeamLamp") as Node3D
		if lamp != null:
			_make_beam(lamp)
		_chandelier = models.get_node_or_null("TrapChandelier") as Node3D
		if _chandelier != null:
			_chandelier_y = _chandelier.position.y
			var best := 2.0
			for c in game._map.get_children():
				if c is OmniLight3D and (c as OmniLight3D).position.distance_to(_chandelier.position + Vector3.UP * 0.92 * 1.12) < best:
					best = (c as OmniLight3D).position.distance_to(_chandelier.position + Vector3.UP * 0.92 * 1.12)
					_chandelier_light = c
	print("[PH] horde: the quest things are up (%d)" % _nodes.size())


func _glb(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	return (load(path) as PackedScene).instantiate() as Node3D


func _face_out(at: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	for k in 4:
		var yaw := k * PI * 0.5
		var back := Basis(Vector3.UP, yaw) * Vector3.BACK
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.UP * 0.3 + back * 0.9, PH.LAYER_WORLD)).is_empty():
			return yaw
	return 0.0


func _bit(size: Vector3, at: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _small_lamp(c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 24.0
	l.distance_fade_length = 6.0
	return l


## A faint glow under something that may be picked up.
func _pick_glow(c: Color) -> Node3D:
	var l := _small_lamp(c, 0.45, 1.4)
	l.position = Vector3(0, 0.25, 0)
	return l


## The power: a big iron switch box on the wall, its knife lever down until somebody throws it.
func _make_switch(pw: Dictionary, label := "MAIN POWER") -> void:
	var n := Node3D.new()
	n.name = "PowerSwitch"
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(pw["yaw"])), pw["at"])
	var grey := Materials.surface("painted_metal", Color(0.36, 0.38, 0.34), false)
	var dark := Materials.surface("dark_steel", Color(0.16, 0.16, 0.17), false)
	var brass := Materials.surface("metal", Color(0.62, 0.48, 0.22), false)
	_bit(Vector3(0.62, 0.9, 0.16), Vector3(0, 0, 0.08), grey, n) # the box (its back at the wall, +Z of it)
	_bit(Vector3(0.66, 0.05, 0.2), Vector3(0, 0.47, 0.09), dark, n)
	_bit(Vector3(0.5, 0.7, 0.02), Vector3(0, 0, -0.005), dark, n) # the slate it is mounted on
	for x: float in [-0.14, 0.0, 0.14]: # three copper jaws
		_bit(Vector3(0.035, 0.12, 0.06), Vector3(x, 0.2, -0.04), brass, n)
		_bit(Vector3(0.035, 0.12, 0.06), Vector3(x, -0.2, -0.04), brass, n)
	_lever = Node3D.new()
	_lever.position = Vector3(0, 0, -0.06)
	n.add_child(_lever)
	for x: float in [-0.14, 0.0, 0.14]:
		_bit(Vector3(0.02, 0.36, 0.02), Vector3(x, 0.18, 0), brass, _lever)
	var grip := _bit(Vector3(0.4, 0.045, 0.045), Vector3(0, 0.36, -0.01), Materials.surface("painted", Color(0.08, 0.07, 0.06), false), _lever)
	grip.name = "Grip"
	var sign := Label3D.new()
	sign.text = label
	sign.font_size = 40
	sign.pixel_size = 0.0028
	sign.modulate = Color(0.92, 0.82, 0.55)
	sign.outline_size = 0
	sign.position = Vector3(0, 0.36, -0.012)
	sign.rotation.y = PI
	n.add_child(sign)
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission_energy_multiplier = 2.4
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.03
	sm.height = 0.06
	lamp.mesh = sm
	lamp.material_override = _lamp_mat
	lamp.position = Vector3(0.22, -0.36, -0.02)
	n.add_child(lamp)
	var l := _small_lamp(Color(1.0, 0.3, 0.2), 0.4, 2.2)
	l.position = Vector3(0, 0, -0.5)
	n.add_child(l)
	_lights["power:%d" % _levers.size()] = l
	_levers.append([_lever, _lamp_mat])


func _make_lantern(i: int, at: Vector3, md: String) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at + Vector3.UP * 1.0 # (on its plinth)
	var m := _glb(md + "lantern.glb")
	if m != null:
		m.scale = Vector3.ONE * 1.7
		n.add_child(m)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	core.mesh = sm
	core.material_override = _glow_mat(Color(0.5, 1.0, 0.8, 0.1))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position = Vector3(0, 0.36, 0)
	n.add_child(core)
	var l := _small_lamp(Color(0.5, 1.0, 0.78), 0.05, 6.0)
	l.position = Vector3(0, 0.4, 0)
	n.add_child(l)
	_nodes["lantern:%d" % i] = n
	_nodes["lantern_core:%d" % i] = core
	_lights["lantern:%d" % i] = l


## A trap's lever on the wall: a small iron box, its handle, a lamp (green: ready) and the price on a card.
func _make_lever(i: int, t: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(t["lever_yaw"])), t["lever"])
	var iron := Materials.surface("dark_steel", Color(0.14, 0.14, 0.15), false)
	_bit(Vector3(0.3, 0.42, 0.12), Vector3(0, 0, 0.06), iron, n)
	var handle := Node3D.new()
	handle.position = Vector3(0, 0.0, -0.02)
	n.add_child(handle)
	_bit(Vector3(0.03, 0.03, 0.22), Vector3(0, 0, -0.11), iron, handle)
	_bit(Vector3(0.12, 0.04, 0.04), Vector3(0, 0, -0.22), Materials.surface("painted", Color(0.75, 0.1, 0.06), false), handle)
	_nodes["trap_handle:%d" % i] = handle
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.emission_enabled = true
	lamp_mat.emission_energy_multiplier = 2.4
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.025
	sm.height = 0.05
	lamp.mesh = sm
	lamp.material_override = lamp_mat
	lamp.position = Vector3(0.1, 0.16, -0.01)
	n.add_child(lamp)
	_nodes["trap_lamp:%d" % i] = lamp
	n.add_child(horde.shop._cardboard(Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.36, -0.01)), str(t["price"]), str(t["name"]).to_lower(), 0.3))
	if str(t["kind"]) in ["shock", "rail"]:
		var shock := str(t["kind"]) == "shock"
		_bolts = MeshInstance3D.new()
		_bolts.mesh = ImmediateMesh.new()
		_bolts.material_override = _glow_mat(Color(0.65, 0.9, 1.0, 1.0))
		_bolts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bolts.visible = false
		add_child(_bolts)
		_bolt_of[i] = _bolts
		var r: Rect2 = t["zone"]
		var l := _small_lamp(Color(0.55, 0.8, 1.0), 2.0, 7.0 if shock else 12.0)
		add_child(l)
		l.global_position = Vector3(r.get_center().x, float(t["y"]) + (1.3 if shock else 0.6), r.get_center().y)
		l.visible = false
		_lights["shock:%d" % i] = l


## The buildable: an iron plate with a lantern bolted on and a leather strap. `ghost`: as an outline on the bench, still to make.
func _shield_look(ghost := false) -> Node3D:
	var n := Node3D.new()
	var iron := Materials.surface("dark_steel", Color(0.2, 0.2, 0.21), false) if not ghost else _glow_mat(Color(0.3, 0.8, 1.0, 0.18))
	var rim := Materials.surface("metal", Color(0.5, 0.42, 0.25), false) if not ghost else iron
	var leather := Materials.surface("fabric", Color(0.3, 0.17, 0.08), false) if not ghost else iron
	_bit(Vector3(0.56, 0.82, 0.03), Vector3.ZERO, iron, n)
	_bit(Vector3(0.6, 0.04, 0.045), Vector3(0, 0.42, 0), rim, n)
	_bit(Vector3(0.6, 0.04, 0.045), Vector3(0, -0.42, 0), rim, n)
	_bit(Vector3(0.04, 0.86, 0.045), Vector3(0.3, 0, 0), rim, n)
	_bit(Vector3(0.04, 0.86, 0.045), Vector3(-0.3, 0, 0), rim, n)
	_bit(Vector3(0.18, 0.24, 0.02), Vector3(0, -0.12, -0.025), rim, n) # the viewing slot's frame
	_bit(Vector3(0.12, 0.03, 0.025), Vector3(0, 0.22, -0.02), Materials.surface("painted", Color(0.02, 0.02, 0.02), false) if not ghost else iron, n)
	_bit(Vector3(0.62, 0.06, 0.02), Vector3(0, 0.1, 0.03), leather, n) # the strap on its back
	if not ghost:
		for x: float in [-0.24, 0.24]:
			for y: float in [-0.36, 0.36]:
				_bit(Vector3(0.025, 0.025, 0.015), Vector3(x, y, -0.02), rim, n)
		var own := str(kit().get("build", {}).get("model", ""))
		if own != "": # (Harbor) a shield of its own: the model in place of the iron plate's front
			var sm := _glb(str(kit().get("models", "")) + own + ".glb")
			if sm != null:
				for c in n.get_children():
					c.queue_free()
				sm.position = Vector3(0, -0.43, 0)
				sm.scale = Vector3.ONE * 0.86
				n.add_child(sm)
				return n
		var lan := _glb(str(kit().get("models", "res://assets/maps/manor/")) + "lantern.glb")
		if lan != null:
			lan.position = Vector3(0, 0.08, -0.07)
			lan.scale = Vector3.ONE * 0.75
			n.add_child(lan)
	return n


## (Harbor) A life ring lying flat: red and white quarters, a grab rope round it.
func _ring_part(n: Node3D) -> void:
	var t := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.32
	tm.rings = 24
	tm.ring_segments = 10
	t.mesh = tm
	t.material_override = Materials.surface("painted", Color(0.85, 0.12, 0.08), false)
	t.position = Vector3(0, 0.06, 0)
	n.add_child(t)
	var white := Materials.surface("painted", Color(0.92, 0.92, 0.88), false)
	for k in 4: # its white quarters
		var band := _bit(Vector3(0.13, 0.125, 0.135), Vector3(cos(k * PI * 0.5 + 0.4) * 0.26, 0.06, sin(k * PI * 0.5 + 0.4) * 0.26), white, n)
		band.rotation.y = -(k * PI * 0.5 + 0.4)
	var rope := Materials.surface("fabric", Color(0.75, 0.68, 0.5), false)
	for k in 8:
		var a := k * PI * 0.25
		var r := _bit(Vector3(0.2, 0.025, 0.025), Vector3(cos(a) * 0.335, 0.07, sin(a) * 0.335), rope, n)
		r.rotation.y = -a + PI * 0.5


func _plate_part(n: Node3D) -> void:
	var iron := Materials.surface("dark_steel", Color(0.22, 0.21, 0.2), false)
	var p := _bit(Vector3(0.56, 0.025, 0.8), Vector3(0, 0.012, 0), iron, n)
	p.rotation.y = 0.3
	for x: float in [-0.22, 0.22]:
		for z: float in [-0.34, 0.34]:
			_bit(Vector3(0.025, 0.012, 0.025), Vector3(x, 0.006, z), Materials.surface("metal", Color(0.45, 0.4, 0.3), false), p)


func _strap_part(n: Node3D) -> void:
	var leather := Materials.surface("fabric", Color(0.3, 0.17, 0.08), false)
	for k in 5: # (a coiled strap)
		var s := _bit(Vector3(0.05, 0.012, 0.32), Vector3(0, 0.008 + k * 0.006, 0), leather, n)
		s.rotation.y = k * 0.65
	_bit(Vector3(0.05, 0.02, 0.06), Vector3(0.0, 0.04, 0.16), Materials.surface("metal", Color(0.6, 0.5, 0.25), false), n)


## (Metro) The buildable turret: a tripod, its box and a barrel. `ghost`: as an outline, still to make. Its head: meta "head".
func _turret_look(ghost := false) -> Node3D:
	var n := Node3D.new()
	var steel := Materials.surface("dark_steel", Color(0.2, 0.21, 0.2), false) if not ghost else _glow_mat(Color(0.3, 0.8, 1.0, 0.18))
	var olive := Materials.surface("painted_metal", Color(0.3, 0.34, 0.22), false) if not ghost else steel
	var yellow := Materials.surface("painted", Color(0.85, 0.65, 0.1), false) if not ghost else steel
	for a in 3: # the tripod
		var leg := _bit(Vector3(0.05, 0.75, 0.05), Basis(Vector3.UP, a * TAU / 3.0) * Vector3(0, 0.33, 0.17), steel, n)
		leg.rotation = Vector3(0.45, a * TAU / 3.0, 0)
	_bit(Vector3(0.12, 0.3, 0.12), Vector3(0, 0.7, 0), steel, n)
	var head := Node3D.new()
	head.position = Vector3(0, 0.88, 0)
	n.add_child(head)
	n.set_meta("head", head)
	_bit(Vector3(0.36, 0.26, 0.5), Vector3.ZERO, olive, head)
	_bit(Vector3(0.38, 0.05, 0.52), Vector3(0, 0.14, 0.0), yellow, head)
	_bit(Vector3(0.06, 0.06, 0.6), Vector3(0, 0.03, -0.5), steel, head) # the barrel
	_bit(Vector3(0.1, 0.1, 0.14), Vector3(0, 0.03, -0.3), steel, head)
	_bit(Vector3(0.2, 0.16, 0.18), Vector3(0.24, -0.04, 0.05), olive, head) # the ammo box
	if not ghost:
		var m := _glb(str(kit().get("models", "")) + "motor.glb")
		if m != null:
			m.position = Vector3(0, -0.05, 0.3)
			m.scale = Vector3.ONE * 0.8
			head.add_child(m)
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.025
		sm.height = 0.05
		lamp.mesh = sm
		lamp.material_override = _glow_mat(Color(0.3, 1.0, 0.4, 1.0))
		lamp.position = Vector3(-0.12, 0.17, 0.2)
		head.add_child(lamp)
	return n


func _belt_part(n: Node3D) -> void:
	var brass := Materials.surface("metal", Color(0.7, 0.55, 0.25), false)
	var cloth := Materials.surface("fabric", Color(0.25, 0.27, 0.18), false)
	for k in 9: # (a coil of rounds in their belt)
		var a := k * 0.7
		var at := Vector3(cos(a) * 0.12, 0.02 + k * 0.004, sin(a) * 0.12)
		_bit(Vector3(0.03, 0.018, 0.08), at, cloth, n).rotation.y = -a
		_bit(Vector3(0.012, 0.012, 0.07), at + Vector3(0, 0.014, 0), brass, n).rotation.y = -a


func _barrel_part(n: Node3D) -> void:
	_bit(Vector3(0.06, 0.06, 0.7), Vector3(0, 0.04, 0), Materials.surface("dark_steel", Color(0.16, 0.16, 0.17), false), n).rotation.y = 0.5
	_bit(Vector3(0.1, 0.1, 0.32), Vector3(0, 0.05, 0), Materials.surface("metal", Color(0.3, 0.3, 0.32), false), n).rotation.y = 0.5


## (Metro) A console on a pedestal: a lit screen, a big button and its name over it.
func _make_console(at: Vector3, yaw: float, label: String, c: Color) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	var grey := Materials.surface("painted_metal", Color(0.32, 0.34, 0.33), false)
	var dark := Materials.surface("dark_steel", Color(0.12, 0.12, 0.13), false)
	_bit(Vector3(0.5, 1.0, 0.4), Vector3(0, 0.5, 0), grey, n)
	_bit(Vector3(0.56, 0.06, 0.48), Vector3(0, 1.04, -0.02), dark, n).rotation.x = -0.35
	_bit(Vector3(0.34, 0.015, 0.2), Vector3(0, 1.08, 0.02), _glow_mat(Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, 1.0)), n).rotation.x = -0.35
	_bit(Vector3(0.09, 0.04, 0.09), Vector3(0.0, 1.1, -0.16), _glow_mat(Color(1.0, 0.2, 0.1, 1.0)), n).rotation.x = -0.35
	var sign := Label3D.new()
	sign.text = label
	sign.font_size = 44
	sign.pixel_size = 0.004
	sign.modulate = c
	sign.outline_size = 6
	sign.position = Vector3(0, 1.45, 0)
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	n.add_child(sign)
	var l := _small_lamp(c, 0.5, 2.5)
	l.position = Vector3(0, 1.3, -0.3)
	n.add_child(l)


## (Metro) The freight lift's platform, high in its shaft until it is called down (the forge rides on it).
func _make_cage(at: Vector3) -> void:
	var base := Node3D.new()
	add_child(base)
	base.global_position = at
	_lift_node = Node3D.new()
	base.add_child(_lift_node)
	var steel := Materials.surface("dark_steel", Color(0.2, 0.2, 0.21), false)
	var yellow := Materials.surface("painted_metal", Color(0.8, 0.6, 0.08), false)
	_bit(Vector3(3.2, 0.12, 2.6), Vector3(0, -0.06, 0), Materials.surface("metal", Color(0.35, 0.35, 0.36), false), _lift_node)
	for x: float in [-1.55, 1.55]:
		_bit(Vector3(0.08, 1.1, 2.6), Vector3(x, 0.55, 0), yellow, _lift_node)
		_bit(Vector3(0.06, 9.0, 0.06), Vector3(x, 5.0, 0), steel, _lift_node) # its cables
	_bit(Vector3(3.2, 1.1, 0.08), Vector3(0, 0.55, 1.26), yellow, _lift_node)
	var l := _small_lamp(Color(1.0, 0.75, 0.3), 1.2, 5.0)
	l.position = Vector3(0, 2.2, 0)
	_lift_node.add_child(l)
	_lift_node.position.y = LIFT_HIGH


## (Metro) A track switch: its stand (Tripo) with an arm that swings over, and a lamp red then green.
func _make_track_switch(i: int, sw: Array, md: String) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(sw[1])), sw[0])
	var m := _glb(md + "switch.glb")
	if m != null:
		n.add_child(m)
	var arm := Node3D.new()
	arm.position = Vector3(0, 0.5, 0)
	n.add_child(arm)
	_bit(Vector3(0.05, 0.9, 0.05), Vector3(0, 0.45, 0), Materials.surface("painted", Color(0.75, 0.1, 0.06), false), arm)
	_bit(Vector3(0.14, 0.08, 0.08), Vector3(0, 0.92, 0), Materials.surface("painted", Color(0.08, 0.08, 0.08), false), arm)
	_nodes["switch_arm:%d" % i] = arm
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	lamp.mesh = sm
	var lm := StandardMaterial3D.new()
	lm.emission_enabled = true
	lm.emission_energy_multiplier = 3.0
	lamp.material_override = lm
	lamp.position = Vector3(0, 1.45, 0)
	n.add_child(lamp)
	_nodes["switch_lamp:%d" % i] = lamp


## (Metro) The maintenance shuttle: a yellow flatbed with rails, a cab at one end, a roof on posts and a beacon. One rides on it.
func _make_car(sh: Dictionary) -> void:
	_car = Node3D.new()
	_car.name = "Shuttle"
	add_child(_car)
	var a: Vector3 = sh["stops"][0]
	var b: Vector3 = sh["stops"][1]
	_car.global_position = a
	var along := (b - a).normalized()
	var body := Node3D.new()
	_car.add_child(body)
	body.rotation.y = atan2(-along.z, along.x) # (its length along x, turned onto the track)
	var yellow := Materials.surface("painted_metal", Color(0.86, 0.66, 0.1), false)
	var dark := Materials.surface("dark_steel", Color(0.13, 0.13, 0.14), false)
	var grey := Materials.surface("metal", Color(0.42, 0.43, 0.44), false)
	_bit(Vector3(9.0, 0.06, 2.6), Vector3(0, 0.03, 0), Materials.surface("metal", Color(0.3, 0.3, 0.31), false), body) # its deck (one stands on the track under it)
	for z: float in [-1.36, 1.36]: # its yellow sides, low
		_bit(Vector3(9.2, 0.34, 0.08), Vector3(0, 0.17, z), yellow, body)
	for x: float in [-3.4, -1.2, 1.2, 3.4]: # wheels
		for z: float in [-1.42, 1.42]:
			_bit(Vector3(0.5, 0.5, 0.1), Vector3(x, 0.2, z), dark, body).rotation.z = 0.785
	for z: float in [-1.28, 1.28]: # the rails along its sides
		for x: float in [-2.6, 2.6]:
			_bit(Vector3(3.0, 0.05, 0.05), Vector3(x, 1.0, z), yellow, body)
			_bit(Vector3(0.05, 1.0, 0.05), Vector3(x - 1.45, 0.5, z), yellow, body)
			_bit(Vector3(0.05, 1.0, 0.05), Vector3(x + 1.45, 0.5, z), yellow, body)
	for x: float in [-4.45, 4.45]: # posts and the roof
		for z: float in [-1.25, 1.25]:
			_bit(Vector3(0.08, 2.5, 0.08), Vector3(x, 1.25, z), grey, body)
	_bit(Vector3(9.1, 0.08, 2.7), Vector3(0, 2.52, 0), grey, body)
	_bit(Vector3(1.0, 1.9, 2.5), Vector3(-4.0, 0.95, 0), yellow, body) # the cab
	_bit(Vector3(0.02, 0.7, 1.9), Vector3(-3.49, 1.4, 0), _glow_mat(Color(0.25, 0.35, 0.4, 0.8)), body)
	for x: float in [-4.62, 4.62]: # head lamps
		for z: float in [-0.8, 0.8]:
			_bit(Vector3(0.04, 0.16, 0.16), Vector3(x, 0.3, z), _glow_mat(Color(1.0, 0.95, 0.8, 1.0)), body)
	var beacon := _bit(Vector3(0.16, 0.16, 0.16), Vector3(-4.0, 2.0, 0), _glow_mat(Color(1.0, 0.6, 0.1, 1.0)), body)
	beacon.add_child(_small_lamp(Color(1.0, 0.6, 0.15), 1.2, 6.0))
	var l := _small_lamp(Color(1.0, 0.9, 0.7), 1.4, 7.0)
	l.position = Vector3(0, 2.3, 0)
	body.add_child(l)
	_car_sound = AudioStreamPlayer3D.new()
	_car_sound.stream = Sfx.stream("shuttle")
	_car_sound.bus = Sfx.bus("Effects")
	_car_sound.volume_db = 2.0
	_car_sound.unit_size = 8.0
	_car_sound.max_distance = 70.0
	_car_sound.position = Vector3(0, 1.0, 0)
	_car.add_child(_car_sound)


# ------------------------------------------------------------------ (Harbor) looks


func _look_harbor(delta: float) -> void:
	var k := kit()
	var game: Node = horde.fight.game
	# the shooting gallery's targets: up and swinging through a round, knocked flat when hit
	if k.has("stall"):
		var on := get_at(S_STALL) > 0
		if on:
			_stall_t += delta if not multiplayer.is_server() else 0.0
		for i in _targets.size():
			var tg: Node3D = _targets[i]
			var down := get_at(S_STALL_HIT) & (1 << i) != 0
			tg.visible = on or tg.rotation.x > -1.45 # (hidden once it has fallen flat after a round)
			tg.global_position = target_at(i, _stall_t)
			tg.rotation.x = lerpf(tg.rotation.x, -1.5 if (down or not on) else 0.0, 1.0 - exp(-delta * 12.0))
	# the traps: the carousel turns, the foghorn sounds again and again
	var traps: Array = k.get("traps", [])
	for i in mini(traps.size(), 2):
		var t: Dictionary = traps[i]
		var on := get_at(S_TRAP + i * 2) > 0
		if str(t["kind"]) == "carousel":
			_spin = move_toward(_spin, 3.2 if on else 0.0, delta * (1.4 if on else 0.6))
			if _carousel != null:
				_carousel.rotation.y += _spin * delta
		if not on or str(t["kind"]) not in ["carousel", "foghorn"]:
			continue
		_trap_snd[i] = float(_trap_snd[i]) - delta
		if float(_trap_snd[i]) <= 0.0:
			var r: Rect2 = t["zone"]
			var mid := Vector3(r.get_center().x, float(t["y"]) + 1.0, r.get_center().y)
			if str(t["kind"]) == "carousel":
				_trap_snd[i] = 4.4
				Sfx.play_at(game, "carousel", mid, 4.0, 30.0)
			else:
				_trap_snd[i] = 3.2
				Sfx.play_at(game, "foghorn", t.get("horn", mid), 6.0, 60.0)
				_blast(t)
	# the lighthouse: the lamp warms while it is lit, then the beam sweeps the bay
	var fq: Dictionary = k.get("forge_quest", {})
	if _beam != null and str(fq.get("kind", "")) == "beam":
		var v := get_at(S_LIFT)
		var lit := v >= 99 or horde.shop.is_open(int(fq["door"]))
		var want := 1.0 if lit else (0.0 if v <= 0 else 0.25 + 0.15 * sin(_t * 30.0))
		_beam_k = move_toward(_beam_k, want, delta * 0.8)
		_beam.rotation.y += delta * 0.9 * _beam_k
		_beam.visible = _beam_k > 0.02
		if _beam_light != null:
			_beam_light.light_energy = 14.0 * _beam_k
		if _beam_glow != null:
			_beam_glow.light_energy = 3.0 * _beam_k


## (Harbor) The foghorn's blast rolls over its zone: a ring of mist.
func _blast(t: Dictionary) -> void:
	if Fx.off():
		return
	var r: Rect2 = t["zone"]
	for n in 8:
		var at := Vector3(randf_range(r.position.x, r.end.x), float(t["y"]) + randf_range(0.3, 1.4), randf_range(r.position.y, r.end.y))
		Fx.smoke(horde.fight.game, at, 3, 1.4, Color(0.85, 0.9, 0.95, 0.4), 1.2, 0.6, 3.5)


## (Harbor) One of the shooting gallery's targets: a tin duck on a stick, painted, with a red and white bullseye on its side.
func _make_target(i: int) -> Node3D:
	var n := Node3D.new()
	var tin := Materials.surface("painted_metal", [Color(0.9, 0.72, 0.12), Color(0.85, 0.85, 0.82), Color(0.2, 0.5, 0.75)][i % 3], false)
	var red := Materials.surface("painted", Color(0.8, 0.1, 0.08), false)
	var white := Materials.surface("painted", Color(0.92, 0.92, 0.9), false)
	_bit(Vector3(0.03, 0.28, 0.03), Vector3(0, -0.14, 0), Materials.surface("dark_steel", Color(0.15, 0.15, 0.15), false), n)
	_bit(Vector3(0.36, 0.2, 0.03), Vector3(0, 0.1, 0), tin, n) # its body
	_bit(Vector3(0.14, 0.13, 0.03), Vector3(0.13, 0.26, 0), tin, n) # its head
	_bit(Vector3(0.08, 0.04, 0.03), Vector3(0.23, 0.25, 0), Materials.surface("painted", Color(0.95, 0.5, 0.1), false), n) # its bill
	_bit(Vector3(0.16, 0.16, 0.035), Vector3(-0.04, 0.1, 0), white, n)
	_bit(Vector3(0.1, 0.1, 0.04), Vector3(-0.04, 0.1, 0), red, n)
	_bit(Vector3(0.04, 0.04, 0.045), Vector3(-0.04, 0.1, 0), white, n)
	return n


## (Harbor) The pulley lift: a steel cage basket hung from a cable stretched between its two stops.
func _make_pulley(sh: Dictionary) -> void:
	_car = Node3D.new()
	_car.name = "Pulley"
	add_child(_car)
	var a: Vector3 = sh["stops"][0]
	var b: Vector3 = sh["stops"][1]
	_car.global_position = a
	var steel := Materials.surface("painted_metal", Color(0.55, 0.12, 0.08), false)
	var dark := Materials.surface("dark_steel", Color(0.13, 0.13, 0.14), false)
	var wood := Materials.surface("boards", Color(0.36, 0.27, 0.18), false)
	_bit(Vector3(1.9, 0.08, 1.9), Vector3(0, 0.04, 0), wood, _car) # its floor
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.92, 0.92]:
			_bit(Vector3(0.07, 2.3, 0.07), Vector3(x, 1.15, z), steel, _car)
	for y: float in [1.05, 2.3]:
		for side: float in [-0.92, 0.92]:
			_bit(Vector3(1.9, 0.06, 0.06), Vector3(0, y, side), steel, _car)
			_bit(Vector3(0.06, 0.06, 1.9), Vector3(side, y, 0), steel, _car)
	_bit(Vector3(0.1, 0.9, 0.1), Vector3(0, 2.75, 0), dark, _car) # the hanger
	_bit(Vector3(0.5, 0.22, 0.3), Vector3(0, 3.25, 0), dark, _car) # the pulley block on the cable
	var l := _small_lamp(Color(1.0, 0.8, 0.5), 1.2, 6.0)
	l.position = Vector3(0, 2.2, 0)
	_car.add_child(l)
	# the cable itself, from stop to stop, at the pulley block's height
	var from := a + Vector3.UP * 3.3
	var to := b + Vector3.UP * 3.3
	_cable = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, from.distance_to(to))
	_cable.mesh = bm
	_cable.material_override = Materials.surface("dark_steel", Color(0.18, 0.18, 0.19), false)
	add_child(_cable)
	_cable.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	_car_sound = AudioStreamPlayer3D.new()
	var run := str(sh.get("sound", "zipline")) # (one of: zipline)
	_car_sound.stream = Sfx.stream(run)
	_car_sound.bus = Sfx.bus("Effects")
	_car_sound.volume_db = 2.0
	_car_sound.unit_size = 8.0
	_car_sound.max_distance = 60.0
	_car_sound.position = Vector3(0, 2.0, 0)
	_car.add_child(_car_sound)


## (Harbor) The lighthouse lamp's beam: a turning head with a long spot light and a faint cone, a glow in the lens.
func _make_beam(lamp: Node3D) -> void:
	_beam = Node3D.new()
	add_child(_beam)
	_beam.global_position = lamp.global_position + Vector3.UP * 1.2
	_beam.visible = false
	for side: float in [0.0, PI]: # two beams back to back, as a Fresnel lens throws them
		var arm := Node3D.new()
		arm.rotation.y = side
		_beam.add_child(arm)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.4
		cm.bottom_radius = 4.5
		cm.height = 60.0
		cone.mesh = cm
		cone.material_override = _glow_mat(Color(1.0, 0.92, 0.7, 0.06))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.rotation.x = -PI * 0.5
		cone.position = Vector3(0, -1.5, -30.5)
		arm.add_child(cone)
		if side == 0.0:
			_beam_light = SpotLight3D.new()
			_beam_light.light_color = Color(1.0, 0.92, 0.75)
			_beam_light.spot_range = 70.0
			_beam_light.spot_angle = 9.0
			_beam_light.light_energy = 0.0
			_beam_light.rotation.x = -0.05
			arm.add_child(_beam_light)
	_beam_glow = _small_lamp(Color(1.0, 0.9, 0.7), 0.0, 14.0)
	add_child(_beam_glow)
	_beam_glow.global_position = lamp.global_position + Vector3.UP * 1.2
