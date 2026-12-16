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
const COUNT := 16

const REACH := 1.7 # m to use something
const SHIELD_HP := 1500
const MEND := 500 # what a smashed machine costs to mend
const BUILD := 2.4 # s to build
const RITUAL_NEAR := 10.0 # m from the heart somebody has to be for the ritual to go on
const SOUL_FLIGHT := 0.55 # s a soul takes to its lantern

enum {POWER, PART, BENCH, TRAP, LOG, SONG, BELL, HEART}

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
var _bolts: MeshInstance3D # the shock gate's arcs
var _bolt_t := 0.0
var _backs := {} # peer -> the shield node on their back
var _souls: Array = [] # [node, from, to, s]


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


func stop() -> void:
	state = PackedInt32Array()
	shields = PackedInt32Array()


## The vault is open once every lantern is full (or the doors were all opened by a rule or a test).
func lanterns_full() -> bool:
	var q: Dictionary = kit().get("forge_quest", {})
	if q.is_empty():
		return true
	for i in (q["at"] as Array).size():
		if get_at(S_SOUL + i) < int(q["kills"]):
			return false
	return true


## Server: one of them died at `at`: a soul for the lantern near it.
func killed(at: Vector3) -> void:
	var q: Dictionary = kit().get("forge_quest", {})
	if q.is_empty() or state.size() < COUNT or lanterns_full():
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
		horde.fight._medal.rpc_id(p.peer_id, "The ritual is done", horde._pay(p, 2500))
	_ritual_done.rpc()
	print("[PH] horde: the main quest is done")


## The ritual runs: the dead come faster.
func defending() -> bool:
	return get_at(S_STAGE) == 1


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
		out.append([POWER, 0, k["power"]["at"]])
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
			return [0, "Throw the switch: power for the whole house" if not power else "The power is on", not power]
		PART:
			return [0, "Pick up %s" % str(k["build"]["parts"][i][1]), true]
		BENCH:
			var b: Dictionary = k["build"]
			var parts := get_at(S_PARTS)
			if parts & 8 == 0:
				var have := (parts & 1) + (parts >> 1 & 1) + (parts >> 2 & 1)
				return [0, "Build the %s" % b["name"] if have == 3 else "A workbench: %d of 3 parts for the %s" % [have, b["name"]], have == 3]
			if shield_of(p) > 0:
				return [0, "You carry the %s" % b["name"], false]
			if int(_broke.get(p.peer_id, -1)) == horde.wave and multiplayer.is_server():
				return [0, "Your shield broke: another after this wave", false]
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
			return [0, "A gramophone: wind it up", true]
		BELL:
			return [0, "Pick up a handbell", true]
		HEART:
			var q: Dictionary = k["quest"]
			match get_at(S_STAGE):
				1:
					return [0, "Hold out at the belltower: %d s" % get_at(S_HOLD), false]
				2:
					return [0, "", false]
			var bells := get_at(S_BELLS)
			var have := (bells & 1) + (bells >> 1 & 1) + (bells >> 2 & 1)
			if have < 3:
				return [0, "%s: %d of 3 handbells" % [q["name"], have], false]
			if not power:
				return [0, "%s: no power yet" % q["name"], false]
			if horde.rest > 0:
				return [0, "%s: wait for the next wave" % q["name"], false]
			return [0, "Ring the handbells: begin %s" % str(q["name"]).to_lower(), true]
	return [0, "", false]


func prompt(me: Node) -> Array:
	var n := near(me)
	if n.is_empty():
		_hold_t = 0.0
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
			horde.shop.power = 1
			horde.shop._powered.rpc(p.display_name)
			print("[PH] horde: %s turns the power on" % p.display_name)
		PART:
			state[S_PARTS] |= 1 << i
			_picked.rpc(PART, i, p.display_name)
		BENCH:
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
	Sfx.play_voice(horde.fight.game, "vo_zz_forge", 0.8)
	Sfx.play_ui(horde.fight.game, "ghost_door", -2.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("The three lanterns burn: the Crypt Vault is open, and the Gun Forge in it", Color(0.62, 0.3, 1.0))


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
		Sfx.play_at(game, "part_pick" if kind == PART else "toy_bell", n.global_position, 0.0, 8.0)
		n.visible = false
	if game.hud:
		if kind == PART:
			var have := 0
			for b in 3:
				have += int(get_at(S_PARTS) & (1 << b) != 0 or b == i)
			game.hud.fight.banner("%s found %s (%d of 3)" % [who, kit()["build"]["parts"][i][1], have], UiTheme.FLUORO)
		else:
			var have := 0
			for b in 3:
				have += int(get_at(S_BELLS) & (1 << b) != 0 or b == i)
			game.hud.fight.banner("%s found a handbell (%d of 3)" % [who, have], Color(0.95, 0.85, 0.5))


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
	Sfx.play_at(game, "radio_on", at + Vector3.UP * 0.4, -2.0, 6.0)
	Sfx.play_at(game, "toy_chime", at + Vector3.UP * 0.4, -6.0, 6.0)
	if found >= all and game.hud:
		game.hud.fight.banner("A song plays somewhere in the house...", Color(0.95, 0.75, 0.4))


@rpc("authority", "call_local", "reliable")
func _ritual_on(who: String) -> void:
	var q: Dictionary = kit()["quest"]
	_toll()
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("%s rang the handbells: hold out at the belltower for %d seconds!" % [who, roundi(float(q["hold"]))], Color(0.95, 0.85, 0.5))


@rpc("authority", "call_local", "reliable")
func _toll() -> void:
	var q: Dictionary = kit().get("quest", {})
	if q.is_empty():
		return
	var heart: Vector3 = q["heart"]
	Sfx.play_at(horde.fight.game, "toy_gong", heart + Vector3.UP * 12.0, 6.0, 60.0)
	MapRooms.haunt((q["heart"] as Vector3) + Vector3.UP, 1.6)


@rpc("authority", "call_local", "reliable")
func _ritual_done() -> void:
	Sfx.play_voice(horde.fight.game, "vo_zz_quest", 0.6)
	Sfx.play_ui(horde.fight.game, "powerup", -2.0)
	if horde.fight.game.hud:
		horde.fight.game.hud.fight.banner("The ritual is done: every drink is yours", Color(0.95, 0.85, 0.5))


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
		if str(t["kind"]) == "shock" and _bolts != null:
			_bolts.visible = on
			var light := _lights.get("shock") as OmniLight3D
			if light != null:
				light.visible = on
				light.light_energy = 1.6 + 1.4 * randf()
			if on:
				_bolt_t -= delta
				if _bolt_t <= 0.0:
					_bolt_t = 0.05
					_zap(t)
					if randf() < 0.3:
						var r: Rect2 = t["zone"]
						Fx.emit(horde.fight.game, Vector3(randf_range(r.position.x, r.end.x), float(t["y"]) + randf_range(0.2, 2.0), randf_range(r.position.y, r.end.y)),
							Fx.bit_mesh("spark"), {"amount": 6, "life": 0.35, "dir": Vector3.UP, "spread": 180.0, "vel": Vector2(1.0, 3.0),
							"ramp": [Color(0.7, 0.95, 1.0), Color(0.3, 0.6, 1.0, 0.0)]})
	if _chandelier_light != null and _chandelier != null:
		_chandelier_light.position.y = _chandelier.position.y + 0.92 * 1.12
		_chandelier_light.visible = _chandelier.position.y > _chandelier_y - 0.5


## The shock gate's arcs: a few crooked lines across the doorway, new every few frames.
func _zap(t: Dictionary) -> void:
	var im := _bolts.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var r: Rect2 = t["zone"]
	var along_z := r.size.y > r.size.x
	var a := Vector3(r.get_center().x, 0, r.position.y + 0.25) if along_z else Vector3(r.position.x + 0.25, 0, r.get_center().y)
	var b := Vector3(r.get_center().x, 0, r.end.y - 0.25) if along_z else Vector3(r.end.x - 0.25, 0, r.get_center().y)
	for k in 4:
		var y := float(t["y"]) + randf_range(0.25, 2.1)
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
	if _lever == null:
		return
	var on := horde.shop.power == 1
	_lever.rotation.x = lerpf(_lever.rotation.x, 0.9 if on else -0.9, 0.2)
	var c := Color(0.3, 1.0, 0.35) if on else Color(1.0, 0.18, 0.1)
	if _lamp_mat != null:
		_lamp_mat.albedo_color = c
		_lamp_mat.emission = c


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
		_make_switch(k["power"])
	var q: Dictionary = k.get("forge_quest", {})
	if not q.is_empty():
		for i in (q["at"] as Array).size():
			_make_lantern(i, q["at"][i], md)
	if k.has("build"):
		var b: Dictionary = k["build"]
		var parts: Array = b["parts"]
		for i in parts.size():
			var n := Node3D.new()
			add_child(n)
			n.global_position = parts[i][0]
			match i:
				0:
					var m := _glb(md + "lantern.glb")
					if m != null:
						m.scale = Vector3.ONE * 0.9
						n.add_child(m)
				1:
					_plate_part(n)
				2:
					_strap_part(n)
			n.add_child(_pick_glow(Color(0.35, 0.95, 1.0)))
			_nodes["part:%d" % i] = n
		var bench := Node3D.new()
		add_child(bench)
		bench.global_transform = Transform3D(Basis(Vector3.UP, float(b.get("yaw", 0.0))), (b["at"] as Vector3) + Vector3.UP * 0.78)
		var made := _shield_look()
		made.rotation.x = -PI * 0.5
		made.position.y = 0.06
		bench.add_child(made)
		_nodes["bench:shield"] = made
		var ghost := _shield_look(true)
		ghost.rotation.x = -PI * 0.5
		ghost.position.y = 0.06
		bench.add_child(ghost)
		_nodes["bench:ghost"] = ghost
	for i in (k.get("traps", []) as Array).size():
		_make_lever(i, k["traps"][i])
	for i in (k.get("logs", []) as Array).size():
		var m := _glb(md.replace("/manor/", "/manor/") + "radio.glb")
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
			var m := _glb(md + "handbell.glb")
			if m == null:
				continue
			var n := Node3D.new()
			add_child(n)
			n.global_position = qq["at"][i]
			n.add_child(m)
			m.rotation.y = i * 1.3
			n.add_child(_pick_glow(Color(1.0, 0.85, 0.45)))
			_nodes["bell:%d" % i] = n
	var models := game._map.get_node_or_null("Models") as Node3D
	if models != null:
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
func _make_switch(pw: Dictionary) -> void:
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
	sign.text = "MAIN POWER"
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
	_lights["power"] = l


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
	if str(t["kind"]) == "shock":
		_bolts = MeshInstance3D.new()
		_bolts.mesh = ImmediateMesh.new()
		_bolts.material_override = _glow_mat(Color(0.65, 0.9, 1.0, 1.0))
		_bolts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bolts.visible = false
		add_child(_bolts)
		var r: Rect2 = t["zone"]
		var l := _small_lamp(Color(0.55, 0.8, 1.0), 2.0, 7.0)
		add_child(l)
		l.global_position = Vector3(r.get_center().x, float(t["y"]) + 1.3, r.get_center().y)
		l.visible = false
		_lights["shock"] = l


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
		var lan := _glb(str(kit().get("models", "res://assets/maps/manor/")) + "lantern.glb")
		if lan != null:
			lan.position = Vector3(0, 0.08, -0.07)
			lan.scale = Vector3.ONE * 0.75
			n.add_child(lan)
	return n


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
