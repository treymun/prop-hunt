class_name HordeBot
extends RefCounted
## How a practice bot survives in the zombie mode (1.30.0): it shoots what comes closest, steps back instead of being cornered, gets
## friends up, picks up presents, and between two waves it buys guns, rounds, drinks and ways. Held by FightBrain, whose eyes, hands
## and legs it uses.

static var LIKES: Array = GunBook.listed("zombie_bots")
const FORGE_PATIENCE := 4.0 # s: waiting by the forge for the gun

var h: Horde
var b: FightBrain
var p: Node
var _at := 0 # id of the one it shoots at
var _at_t := 0.0
var _head := false
var _look_t := 0.0
var _clear := false
var _way := Vector3.ZERO
var _way_t := 0.0
var _errand := [] # what it wants to buy: [kind, number]
var _errand_t := 0.0
var _think_t := 0.0
var _press_t := 0.0
var _nade_t := 8.0
var _dry := false # hardly a round left in any gun
var _post := Vector3.INF
var _post_t := 0.0
var _dive_t := 0.0 # > 2.6: sliding, else s until the next one


func _init(horde: Horde, brain: FightBrain) -> void:
	h = horde
	b = brain
	p = brain.p


func think(delta: float) -> void:
	var game: Node = h.fight.game
	b.use = false
	_at_t += delta
	_look_t -= delta
	_press_t -= delta
	_errand_t -= delta
	_nade_t -= delta
	_post_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.12
		_choose()
	var foe: Horde.Seen = h.seen.get(_at)
	var near := 99.0
	var close := 0
	for s: Horde.Seen in h.seen.values():
		var d: float = s.at.distance_to(p.global_position)
		near = minf(near, d)
		if d < 5.0:
			close += 1
	if foe != null:
		_shoot(foe, delta)
	elif near < 12.0: # (they can be heard)
		_turn_to_sound(delta)
	if p.down:
		return
	_mind_the_gun(near)
	if Net.args.has("bot-stands"): # test hook: it stays where it is
		b.halt()
		return
	var fallen := _friend_to_help(near)
	if fallen != null:
		_help(fallen, delta, game)
		return
	var danger := 3.1 if b.skill > 0 else 2.2
	_dry = p.mag_of(p.gun_a) + p.spare_of(p.gun_a) + (p.mag_of(p.gun_b) + p.spare_of(p.gun_b) if p.gun_b >= 0 else 0) < 8
	if _dry and near > 2.0 and (not _errand.is_empty() or near > danger) and _shop(delta, game, 99.0):
		return
	if near < danger or close >= 3:
		_errand = []
		_run(delta)
		return
	_way_t = 0.0
	if _fetch(delta, game, near) or _shop(delta, game, near):
		return
	_stay_close(delta, game, foe)


## Who to shoot at: what is near, in view and fast.
func _choose() -> void:
	var best := 0
	var worth := -INF
	var eye: Vector3 = b._eye()
	for s: Horde.Seen in h.seen.values():
		var d: float = s.at.distance_to(p.global_position)
		if d > 42.0 or s.up < 0.35:
			continue
		var w := -d + (2.5 if s.id == _at else 0.0) + (3.0 if s.kind == ZombieBody.K.RUNNER or s.wild else 0.0) + (2.0 if s.kind == ZombieBody.K.NURSE else 0.0) - (6.0 if ZombieBody.is_boss(s.kind) and d > 6.0 else 0.0)
		if w <= worth:
			continue
		if not b._clear(eye, s.at + Vector3.UP * 1.35, [p.get_rid()]) and not b._clear(eye, s.at + Vector3.UP * 0.7, [p.get_rid()]):
			continue
		worth = w
		best = s.id
	if best != _at:
		_at = best
		_at_t = 0.0
		_head = b._rng.randf() < [0.2, 0.45, 0.75][b.skill] or bool(b.p._game().rule("heads"))


func _shoot(s: Horde.Seen, delta: float) -> void:
	var hv: Vector2 = Horde.HEAD[s.kind]
	var fwd := Basis(Vector3.UP, s.yaw) * Vector3.FORWARD
	var at: Vector3 = s.at + (fwd * hv.x + Vector3.UP * hv.y if _head and s.up > 0.9 else Vector3.UP * 1.1 * minf(s.up, 1.0))
	var d: float = b._eye().distance_to(at)
	b._foe_t = _at_t
	b._aim_off = b._spread_noise(delta, d, s.vel.length() * 0.25) * 0.8
	b._aim(at + s.vel * 0.04, delta, FightBrain.TURN[b.skill] * 1.1)
	var gun: int = p.weapon
	var many := Arsenal.pellets(gun) > 1
	b.aim = d > 9.0 and not many
	var reach := atan(0.30 / maxf(d, 0.5)) + deg_to_rad(p.spread_deg()) * 0.35
	if many:
		reach = atan(0.55 / maxf(d, 0.5)) + 0.03
	if d < PH.BASH_RANGE and b._bash_t <= 0.0 and (p.rounds_left() <= 0 or p.reloading):
		b._bash_t = 0.9
		p.gunner.bash()
		return
	b._bash_t = maxf(b._bash_t - delta, 0.0)
	b._rest = maxf(b._rest - delta, 0.0)
	if b._rest > 0.0 or _at_t < [0.5, 0.3, 0.16][b.skill] or b._aim_error(at) > reach * 1.6 or (many and d > 12.0) or (Arsenal.of(gun).has("burst") and d < 2.6 and not Perks.has(p.perks, Perks.BOOM)):
		return
	b.shoot = true
	b._pull += delta
	if bool(Arsenal.of(gun)["auto"]):
		if b._pull > (1.4 if d < 9.0 else 0.6):
			b._pull = 0.0
			b._rest = b._rng.randf_range(0.12, 0.3)
	else:
		b._rest = [0.24, 0.13, 0.06][b.skill] if float(Arsenal.of(gun)["cool"]) < 0.3 else 0.05


func _turn_to_sound(delta: float) -> void:
	var best := Vector3.INF
	var near := 12.0
	for s: Horde.Seen in h.seen.values():
		var d: float = s.at.distance_to(p.global_position)
		if d < near:
			near = d
			best = s.at
	if best != Vector3.INF:
		b._look_at(best + Vector3.UP * 1.2, delta, 0.25)


func _mind_the_gun(near: float) -> void:
	var gun: int = p.weapon
	var left: int = p.mag_of(gun) + p.spare_of(gun)
	if left <= 0 or gun == Arsenal.PISTOL:
		for g: int in [p.gun_a, p.gun_b]:
			if g >= 0 and g != gun and p.mag_of(g) + p.spare_of(g) > 0 and (g != Arsenal.PISTOL or left <= 0) and not p.reloading:
				p.gunner.take(g)
				return
	if not p.reloading and near > 7.0 and p.mag_of(p.weapon) < p.mag_full(p.weapon) * 0.5 and p.spare_of(p.weapon) > 0 and p._since_shot > 0.8:
		p.gunner.reload()
	if _nade_t > 0.0 or p.grenades_left <= 0:
		return
	_nade_t = 1.0
	for s: Horde.Seen in h.seen.values(): # a crowd, not too near
		var d: float = s.at.distance_to(p.global_position)
		if d < 7.0 or d > 17.0 or not b._clear(b._eye(), s.at + Vector3.UP, [p.get_rid()]):
			continue
		var many := 0
		for q: Horde.Seen in h.seen.values():
			if q.at.distance_to(s.at) < 3.2:
				many += 1
		if many >= 4 or ZombieBody.is_boss(s.kind):
			_nade_t = 9.0
			b._lob(s.at + s.vel * 0.8)
			return


## Whom it gets up: only who has nobody nearer, and not in the middle of a crowd.
func _friend_to_help(near: float) -> Node:
	var mates := h.standing()
	for i in range(0, h.laid.size(), 4):
		var q: Node = h.fight.game.get_player(h.laid[i])
		if q == null or q == p or (h.laid[i + 3] != 0 and h.laid[i + 3] != p.peer_id):
			continue
		var mine: float = q.global_position.distance_to(p.global_position)
		var nearest := true
		for m in mates:
			if m != p and BotLauncher.is_bot_name(m.display_name) and m.global_position.distance_to(q.global_position) < mine:
				nearest = false
		if not nearest:
			continue
		var crowd := 0
		for s: Horde.Seen in h.seen.values():
			if s.at.distance_to(q.global_position) < 3.2:
				crowd += 1
		if crowd <= (1 if h.laid[i + 1] > 12 else 3) and (near > 2.4 or h.laid[i + 2] > 50):
			return q
	return null


func _help(q: Node, delta: float, game: Node) -> void:
	if q.global_position.distance_to(p.global_position) < Horde.HELP_REACH - 0.35:
		b.halt()
		b.use = true
		return
	b._set_goal(q.global_position)
	b.sprint = _at == 0
	b._follow(delta, game, _at != 0)


## Away from them: the way that is free and leads furthest from all of them.
func _run(delta: float) -> void:
	b.halt()
	_way_t -= delta
	if _way_t <= 0.0:
		_way_t = 0.3
		var best := -INF
		var old := _way
		for i in 12:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			var far := 0.0
			for k: float in [1.0, 2.2, 3.6]:
				if not b._free(p.global_position + dir * k, k) or not b._floor_there(p.global_position + dir * k):
					break
				far = k
			var w := far * 1.1 + dir.dot(old) * 0.8
			for s: Horde.Seen in h.seen.values():
				var to: Vector3 = s.at - (p.global_position + dir * minf(far, 2.2))
				var d := to.slide(Vector3.UP).length()
				if d < 9.0 and absf(to.y) < 2.0:
					w -= 7.0 / maxf(d, 0.5)
			if w > best:
				best = w
				_way = dir
	var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * _way
	p._bot_move = Vector2(local.x, local.z)
	b.sprint = _at == 0 or p.reloading
	if Perks.has(p.perks, Perks.BOOM): # right through them, on its knees
		_dive(delta)


## With a Ginger Boom: a run at the nearest crowd, and a slide into it.
func _dive(delta: float) -> void:
	_dive_t -= delta
	if _dive_t > 0.0:
		b.crouch = _dive_t > 2.6
		if b.crouch:
			p._bot_move = Vector2(0, -1)
		return
	var best := Vector3.INF
	var near := 7.0
	for s: Horde.Seen in h.seen.values():
		var d: float = s.at.distance_to(p.global_position)
		if d > 2.2 and d < near and b._clear(b._eye(), s.at + Vector3.UP * 1.2, [p.get_rid()]):
			near = d
			best = s.at
	if best == Vector3.INF:
		return
	b._look_at(best + Vector3.UP * 1.1, delta, 1.0)
	p._bot_move = Vector2(0, -1)
	b.sprint = true
	b.shoot = false
	b.aim = false
	if near < 4.6 and p.gunner.sprinting: # (1.32.0: 4.2; a slide goes about 6 m; 1.35.1: a dive about 3.6 m)
		_dive_t = 3.4


func _fetch(delta: float, game: Node, near: float) -> bool:
	if near < 4.0:
		return false
	var best := Vector3.INF
	var far := 22.0
	for g: Array in h.shop._shown.values():
		var d: float = (g[2] as Vector3).distance_to(p.global_position)
		if d < far:
			far = d
			best = g[2]
	if best == Vector3.INF:
		return false
	b._set_goal(best)
	b.sprint = _at == 0
	b._follow(delta, game, _at != 0)
	return not b._unreachable


# ------------------------------------------------------------------ shopping

func _shop(delta: float, game: Node, near: float) -> bool:
	var s := h.shop
	var calm := h.rest > 0 or near > 11.0 or h.left <= 2
	if not s.box.is_empty() and s.box[0] == p.peer_id: # its gun comes out of the crate
		_errand = [HordeShop.BOX, _thing(HordePlan.CRATE)]
		_errand_t = maxf(_errand_t, 1.0)
	if _errand.is_empty():
		_think_t -= delta
		if not calm or _think_t > 0.0:
			return false
		_think_t = b._rng.randf_range(0.8, 2.0)
		_errand = _wish()
		_errand_t = 25.0
		if _errand.is_empty():
			return false
	if not calm and near < 6.0 or _errand_t <= 0.0:
		_errand = []
		return false
	var kind: int = _errand[0]
	var i: int = _errand[1]
	if i < 0 or (kind == HordeShop.DOOR and s.is_open(i)):
		_errand = []
		return false
	var at: Vector3 = s._plan()[i][0] if kind == HordeShop.DOOR else s._things[i][1]
	var feet: Vector3 = p.global_position
	if Vector2(at.x - feet.x, at.z - feet.z).length() > 1.45:
		b._set_goal(_before(kind, i, at))
		b.sprint = _at == 0
		if b._follow(delta, game, _at != 0) and Vector2(at.x - feet.x, at.z - feet.z).length() > 2.6 or b._unreachable:
			_errand = []
		if Vector2(at.x - feet.x, at.z - feet.z).length() > 1.85:
			return true
	if _at == 0:
		b._look_at(Vector3(at.x, b._eye().y - 0.2, at.z), delta, 0.15)
	if s.near(p) == _errand and _press_t <= 0.0:
		_press_t = 0.5
		var o := s._offer(p, kind, i)
		var bought := false
		if o[2] and p.cash >= int(o[0]):
			s.use_pressed(p)
			bought = true
		# (who gave the forge a gun waits by it till it comes out again)
		var mine: bool = kind == HordeShop.BENCH and (bought and s.forge.is_empty() or not s.forge.is_empty() and s.forge[0] == p.peer_id)
		if mine:
			_errand_t = maxf(_errand_t, FORGE_PATIENCE)
		elif bought:
			if kind != HordeShop.BOX or not s.box.is_empty():
				_errand = []
		elif kind != HordeShop.BOX or s.box.is_empty() or s.box[0] != p.peer_id:
			_errand = []
	return true


## Where to stand in front of it.
func _before(kind: int, i: int, at: Vector3) -> Vector3:
	if kind == HordeShop.DOOR:
		var two := HordePlan.sides(h.shop._plan()[i], 0.9)
		return two[0] if (two[0] as Vector3).distance_to(p.global_position) < (two[1] as Vector3).distance_to(p.global_position) else two[1]
	var t: Array = h.shop._things[i]
	var front := Basis(Vector3.UP, float(t[2])) * Vector3.FORWARD
	var out := at + front * 1.0
	out.y = at.y - (1.45 if kind == HordeShop.GUN else 0.0)
	return out


func _thing(what: int) -> int:
	var list := h.shop._things
	for i in list.size():
		if int(list[i][0]) == what:
			return i
	return -1


func _can_reach(i: int) -> bool:
	if i < 0:
		return false
	var to := _before(HordeShop._kind_of(h.shop._things[i][0]), i, h.shop._things[i][1])
	return b._path_length(to) >= 0.0


func _wish() -> Array:
	var cash: int = p.cash
	if not h.shop.forge.is_empty() and h.shop.forge[0] == p.peer_id and _can_reach(_thing(HordePlan.BENCH)): # (its gun is in the forge)
		return [HordeShop.BENCH, _thing(HordePlan.BENCH)]
	if h.shop.power == 0 and _can_reach(_thing(HordePlan.BENCH)): # (1.32.0) the power first, once the forge can be got to
		return [HordeShop.BENCH, _thing(HordePlan.BENCH)]
	var main: int = p.gun_a if p.gun_a != Arsenal.PISTOL and p.gun_a >= 0 else (p.gun_b if p.gun_b != Arsenal.PISTOL else -1)
	if main < 0: # a real gun first
		var best := -1
		for g: int in LIKES:
			var i := _thing(g)
			if i >= 0 and cash >= int(HordePlan.PRICES[g]) and _can_reach(i) and (best < 0 or b._rng.randf() < 0.5):
				best = i
		if best >= 0:
			return [HordeShop.GUN, best]
		if cash >= int(HordePlan.PRICES[HordePlan.CRATE]) and h.shop.box.is_empty() and _can_reach(_thing(HordePlan.CRATE)):
			return [HordeShop.BOX, _thing(HordePlan.CRATE)]
	else:
		var left: int = p.mag_of(main) + p.spare_of(main)
		if p.is_better(main) and left < Arsenal.spare(main, true) * 0.35 and p.weapon == main and h.shop.forge.is_empty(): # (1.32.0) a forged gun is kept: the forge sells its rounds
			var o := h.shop._offer(p, HordeShop.BENCH, _thing(HordePlan.BENCH))
			if bool(o[2]) and cash >= int(o[0]) and _can_reach(_thing(HordePlan.BENCH)):
				return [HordeShop.BENCH, _thing(HordePlan.BENCH)]
		if left < Arsenal.spare(main) * 0.35: # rounds for it, or another one
			var i := _thing(main)
			if i >= 0 and cash >= int(HordePlan.PRICES[main]) / 2 and _can_reach(i):
				return [HordeShop.GUN, i]
			if cash >= int(HordePlan.PRICES[HordePlan.CRATE]) and h.shop.box.is_empty() and _can_reach(_thing(HordePlan.CRATE)):
				return [HordeShop.BOX, _thing(HordePlan.CRATE)]
		for n: int in [Perks.TOUGH, Perks.QUICK, Perks.DOUBLE, Perks.FRIEND, Perks.LEGS, Perks.BOOM]:
			var i := _thing(HordePlan.DRINK + n)
			if i < 0:
				continue
			var o := h.shop._offer(p, HordeShop.DRINK, i)
			if bool(o[2]) and cash >= int(o[0]) and _can_reach(i):
				return [HordeShop.DRINK, i]
		if cash >= int(HordePlan.PRICES[HordePlan.BENCH]) and not p.is_better(main) and p.weapon == main and h.shop.forge.is_empty() and _can_reach(_thing(HordePlan.BENCH)):
			return [HordeShop.BENCH, _thing(HordePlan.BENCH)]
	# a way to somewhere new (the people decide where to when they are there to do it)
	var plan := h.shop._plan()
	var areas := h.shop.open_areas()
	var doors: Array = HordePlan.floor_of(h.fight.game.map_id).get_meta("doors")
	var best_door := -1
	var worth := INF
	for i in plan.size():
		var price := int(plan[i][3])
		if h.shop.is_open(i) or cash < price + (250 if main < 0 else 900) or areas.has(doors[i][0]) == areas.has(doors[i][1]):
			continue
		var w: float = price + (plan[i][0] as Vector3).distance_to(p.global_position) * 12.0 + b._rng.randf() * 300.0
		if w < worth:
			worth = w
			best_door = i
	return [HordeShop.DOOR, best_door] if best_door >= 0 else []


# ------------------------------------------------------------------ nothing to do

## With the others (a person first), each on a side of their own.
func _stay_close(delta: float, game: Node, foe: Horde.Seen) -> void:
	var lead: Node = null
	for q in h.standing():
		if q == p:
			continue
		if lead == null or (BotLauncher.is_bot_name(lead.display_name) and not BotLauncher.is_bot_name(q.display_name)) \
				or (BotLauncher.is_bot_name(lead.display_name) == BotLauncher.is_bot_name(q.display_name) and q.peer_id < lead.peer_id):
			lead = q
	if lead != null and BotLauncher.is_bot_name(lead.display_name) and p.peer_id < lead.peer_id:
		lead = null # (then it leads)
	if _post_t <= 0.0 or (lead != null and _post != Vector3.INF and _post.distance_to(lead.global_position) > 9.0):
		_post_t = b._rng.randf_range(6.0, 13.0)
		_post = _place(lead.global_position if lead != null else p.global_position, 4.5 if lead != null else 14.0)
		if _post != Vector3.INF:
			b._set_goal(_post)
	if b._goal != Vector3.INF and not b._follow(delta, game, foe != null):
		b.sprint = foe == null and p.global_position.distance_to(b._goal) > 8.0
		return
	if foe == null:
		b._look_about(delta)


func _place(mid: Vector3, wide: float) -> Vector3:
	var nm := HordePlan.floor_of(h.fight.game.map_id)
	var areas := h.shop.open_areas()
	var of: PackedInt32Array = nm.get_meta("areas")
	var feet: PackedVector3Array = nm.get_meta("spots")
	var list := []
	for i in feet.size():
		var d := feet[i].distance_to(mid)
		if areas.has(of[i]) and d < wide and d > 1.6:
			list.append(feet[i])
	return list[b._rng.randi() % list.size()] if not list.is_empty() else Vector3.INF
