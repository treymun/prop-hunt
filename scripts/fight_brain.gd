class_name FightBrain
extends BotBrain
## A practice bot in the shooter modes (1.30.0). Outside them it is the old brain. It sees what is in front of it and not
## behind a wall, needs a moment to react, its aim wanders and settles, it shoots in bursts, steps from side to side, backs
## off and reloads when it is in trouble, looks where shots come from, and goes where the mode wants people to be.

const REACT := [0.95, 0.60, 0.32] # s before the hands follow the eyes, by skill
const WANDER := [7.0, 4.6, 2.2] # degrees the aim is off when somebody comes into view...
const SETTLE := [2.6, 1.7, 0.9] # ...and s until it is as good as it gets
const REST := [2.0, 1.2, 0.5] # degrees it is still off then
const TURN := [5.0, 7.5, 11.0]
const SEE := 70.0 # m
const HEADS := [0.1, 0.22, 0.45] # how often it goes for the head
const LIKES := [0.34, 0.14, 0.14, 0.0, 0.38] # which main gun (by Arsenal number)

var _foe: Node = null
var _foe_t := 0.0 # s it has been in view
var _foe_gone := 0.0 # s since it was
var _foe_at := Vector3.INF # where it was last
var _foe_head := false
var _look_t := 0.0
var _noise := Vector2.ZERO
var _noise_to := Vector2.ZERO
var _noise_t := 0.0
var _side := 1.0
var _side_t := 0.0
var _pull := 0.0 # s the trigger is held...
var _rest := 0.0 # ...and let go
var _hide_t := 0.0 # s it keeps its head down
var _heard := Vector3.INF
var _heard_ms := 0
var _bash_t := 0.0
var _hp := 100
var _was_alive := false
var _chosen_for := -1
var _stay := 0.0
var _toss := 6.0
var use := false # the use key
var lie := false # (1.35.2) the freeze key: down on the belly (Gunner.stance)
var _prone_t := 0.0 # s it means to stay on the belly
var _dove_for: Node = null # the foe it already chose whether to dive at
var job := -1 # Bomb, zombies: what it was told last
var hurt_ms := 0
var zed: HordeBot


func wants(action: String) -> bool:
	if action == "freeze":
		return lie
	return use if action == "use" else super.wants(action)


## Forget where it was going.
func halt() -> void:
	_goal = Vector3.INF
	_path = PackedVector3Array()
	_stay = 0.0


func look_down(at: Vector3, delta: float) -> void:
	_look_at(at + Vector3.UP * 0.2, delta, 0.2)


func think(delta: float, game: Node) -> void:
	if not game.gunning() or (game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING):
		super.think(delta, game)
		return
	shoot = false
	jump = false
	sprint = false
	aim = false
	zoom = false
	crouch = false
	lie = false
	p._bot_move = Vector2.ZERO
	_ensure_nav(game)
	if game.phase != _phase or p.team != _team:
		_phase = game.phase
		_team = p.team
		_goal = Vector3.INF
		_path = PackedVector3Array()
	_pick_gun(game)
	if not p.alive:
		_was_alive = false
		return
	if not _was_alive: # back again
		_was_alive = true
		_foe = null
		_foe_at = Vector3.INF
		_goal = Vector3.INF
		_path = PackedVector3Array()
		_hide_t = 0.0
		_hp = p.health
	if p.team != PH.Team.HUNTER or Time.get_ticks_msec() < _nav_ready_ms:
		return
	if game.phase == PH.Phase.HIDING:
		use = false
		_look_about(delta)
		return
	if game.fight.mode == PH.Mode.ZOMBIES:
		if zed == null:
			zed = HordeBot.new(game.fight.horde, self)
		zed.think(delta)
		return
	_toss = maxf(_toss - delta, 0.0)
	_bash_t = maxf(_bash_t - delta, 0.0)
	_perceive_foes(delta, game)
	if p.health < _hp:
		hurt_ms = Time.get_ticks_msec()
	if p.health < _hp - 4 and _foe == null: # shot from somewhere: turn to it
		var s := _last_shot_at_us(game)
		if s != Vector3.INF:
			_heard = s
			_heard_ms = Time.get_ticks_msec()
	_hp = p.health
	if game.fight.mode == PH.Mode.BOMB and game.fight.bomb.bot(self, delta):
		return
	if _foe != null:
		_fight(delta, game)
	else:
		_roam(delta, game)


func _pick_gun(game: Node) -> void:
	var life: int = p.deaths + game.round_num * 1000
	if _chosen_for == life or p.gunner == null or not game.fight.choosing(p):
		return
	var first: bool = _chosen_for < 0 or _chosen_for / 1000 != game.round_num
	_chosen_for = life
	if not first and _rng.randf() > 0.3:
		return
	if Loadouts.on(game): # a class, and one of its guns
		var role := posmod(hash(p.display_name) + _rng.randi_range(0, 2), Loadouts.NAMES.size()) # (the name too: bot programs started together roll alike)
		game.fight.ask_role(role, _rng.randi_range(0, (Loadouts.GUNS[role] as Array).size() - 1))
		return
	var r := _rng.randf()
	for i in LIKES.size():
		r -= LIKES[i]
		if r <= 0.0 and LIKES[i] > 0.0:
			p.gunner.pick = i
			game.fight.ask_gun(i)
			return


func _eye() -> Vector3:
	return p.camera.global_position


func _chest(q: Node) -> Vector3:
	var h := (1.48 if _foe_head else 1.1) if not q.crouching else (0.95 if _foe_head else 0.65)
	if q.prone: # (1.35.1) on the belly: the head is out in front
		return q.global_position + (Basis(Vector3.UP, q.collision.rotation.y) * Vector3.FORWARD * 0.5 if _foe_head else Vector3.ZERO) + Vector3.UP * (0.43 if _foe_head else 0.25)
	return q.global_position + Vector3.UP * h


## Who is in view? The one that matters most.
func _perceive_foes(delta: float, game: Node) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.1
		var fwd: Vector3 = -p.camera.global_basis.z
		var best: Node = null
		var best_worth := -INF
		for q in game.all_players():
			if not q.alive or not game.fight.foes(p, q):
				continue
			var to: Vector3 = q.global_position + Vector3.UP - _eye()
			var d := to.length()
			if d > SEE:
				continue
			var facing := fwd.dot(to / maxf(d, 0.01))
			if facing < (0.30 if q != _foe else -0.6) and d > (4.5 if not q.crouching else 2.0):
				continue
			if not _can_see(q.global_position + Vector3.UP * (1.5 if not q.crouching else 0.95), q) and not _can_see(q.global_position + Vector3.UP * 0.8, q):
				continue
			var worth: float = -d + facing * 12.0 + (14.0 if q == _foe else 0.0) + (100 - q.health) * 0.08
			if worth > best_worth:
				best_worth = worth
				best = q
		if best != null:
			if best != _foe:
				_foe = best
				_foe_t = 0.0
				_foe_head = _rng.randf() < HEADS[skill] or bool(game.rule("heads"))
				var a := _rng.randf() * TAU
				_noise = Vector2(cos(a), sin(a) * 0.6)
				_noise_to = _noise
				_pull = 0.0
				_rest = 0.0
			_foe_gone = 0.0
			_foe_at = best.global_position
		elif _foe != null:
			_foe_gone += 0.1
			if _foe_gone > 0.45 or not _foe.alive:
				if not _foe.alive:
					_foe_at = Vector3.INF
				_foe = null
	if _foe != null and (not is_instance_valid(_foe) or not _foe.alive):
		_foe = null
		_foe_at = Vector3.INF
	if _foe != null:
		_foe_t += delta
	for s: Array in _new_shots(game): # what the ears say
		var who: Node = game.get_player(int(s[0]))
		if who == null or not game.fight.foes(p, who):
			continue
		var at: Vector3 = s[1]
		if at.distance_to(p.global_position) < 42.0 and (_heard == Vector3.INF or _rng.randf() < 0.4):
			_heard = at + Vector3(_rng.randf_range(-2, 2), 0, _rng.randf_range(-2, 2))
			_heard_ms = Time.get_ticks_msec()


## With friends who can be hurt: is one of them in the line of fire?
func _mate_in_the_way(far: float) -> bool:
	var game: Node = p._game()
	if not game.fight.teams() or not bool(game.rule("friendly")):
		return false
	for q in game.all_players():
		if q != p and q.alive and not game.fight.foes(p, q) and q.global_position.distance_to(p.global_position) < far \
				and not LagComp.ray_body(_eye(), -p.camera.global_basis.z, q.global_position, q.crouching, q.prone, q.collision.rotation.y, 1.5).is_empty():
			return true
	return false


func _last_shot_at_us(game: Node) -> Vector3:
	for i in range(game.shot_log.size() - 1, -1, -1):
		var s: Array = game.shot_log[i]
		var who: Node = game.get_player(int(s[0]))
		if who != null and game.fight.foes(p, who) and (s[2] as Vector3).distance_to(p.global_position + Vector3.UP) < 2.5:
			return s[1]
	return Vector3.INF


func _spread_noise(delta: float, dist: float, moving: float) -> Vector2:
	_noise_t -= delta
	if _noise_t <= 0.0:
		_noise_t = _rng.randf_range(0.16, 0.4)
		var a := _rng.randf() * TAU
		_noise_to = Vector2(cos(a), sin(a) * 0.65) * _rng.randf_range(0.25, 1.0)
	_noise = _noise.lerp(_noise_to, 1.0 - exp(-delta * 6.0))
	var deg := lerpf(WANDER[skill], REST[skill], clampf(_foe_t / SETTLE[skill], 0.0, 1.0)) + moving * 0.10 * (3 - skill)
	if dist < 6.0: # (close up degrees are nothing)
		deg *= 1.6
	return _noise * deg_to_rad(deg)


func _fight(delta: float, game: Node) -> void:
	var gun: int = p.weapon
	var g := Arsenal.of(gun)
	var at := _chest(_foe)
	var d: float = _eye().distance_to(at)
	var vel := _remote_vel(_foe)
	_aim_off = _spread_noise(delta, d, vel.length() * clampf(8.0 / maxf(d, 2.0), 0.2, 1.0))
	_aim(at + vel * 0.03, delta, TURN[skill] * clampf(_foe_t / 0.3, 0.35, 1.0))
	var off := _aim_error(at)
	var ready: bool = _foe_t > REACT[skill] * (0.6 if d < 7.0 else 1.0)
	# the gun for the distance
	var left: int = p.rounds_left()
	var many := Arsenal.pellets(gun) > 1
	var scoped := Arsenal.scoped(gun)
	if left <= 0 and d < 13.0 and gun != Arsenal.PISTOL and p.mag_of(Arsenal.PISTOL) > 0:
		p.gunner.take(Arsenal.PISTOL)
	elif scoped and d < 6.5 and p.mag_of(Arsenal.PISTOL) > 0:
		p.gunner.take(Arsenal.PISTOL)
	elif gun == Arsenal.PISTOL and d > 12.0 and p.gun_a >= 0 and p.mag_of(p.gun_a) > 0 and Arsenal.pellets(p.gun_a) == 1:
		p.gunner.take(p.gun_a)
	aim = d > (7.0 if not scoped else 4.0) and not many and (d > 11.0 or _foe_t > 0.5)
	# the trigger
	if d < PH.BASH_RANGE * 0.85 and _bash_t <= 0.0 and ready and (left <= 0 or _rng.randf() < 0.02 + 0.02 * skill):
		_bash_t = 1.2
		p.gunner.bash()
	var reach := atan(0.34 / maxf(d, 0.5)) + deg_to_rad(p.spread_deg()) * 0.4
	if many:
		reach = atan(0.6 / maxf(d, 0.5)) + 0.03
	if _rest > 0.0:
		_rest -= delta
	elif ready and off < reach * 1.5 and _foe_gone < 0.2 and not (many and d > 13.0) and not (g.has("burst") and d < 3.4) \
			and not (scoped and d > 4.0 and p.gunner.ads < 0.97) and not _mate_in_the_way(d):
		shoot = true
		_pull += delta
		var burst := 0.55 if d > 22.0 else (0.9 if d > 12.0 else 2.5)
		if bool(g["auto"]) and _pull > burst * lerpf(0.8, 1.2, _trigger):
			_pull = 0.0
			_rest = _rng.randf_range(0.18, 0.4)
		elif not bool(g["auto"]):
			_rest = [0.22, 0.12, 0.04][skill] if float(g["cool"]) < 0.3 else 0.05
	else:
		_pull = 0.0
	# the legs
	_side_t -= delta
	if _side_t <= 0.0:
		_side_t = _rng.randf_range(0.45, 1.25)
		_side = -_side if _rng.randf() < 0.75 else _side
	var like: float = [15.0, 4.5, 28.0, 10.0, 7.5, 18.0, 25.0, 14.0, 10.0, 5.0, 11.0, 13.0, 22.0, 7.0, 4.0, 7.0, 10.0, 11.0, 9.0, 8.0][gun]
	var hurt: bool = p.health < 38 and _foe.health > p.health and skill > 0
	if hurt and _hide_t <= 0.0 and _goal == Vector3.INF:
		var cover := _cover_from_eye(_foe.global_position + Vector3.UP * 1.5)
		if cover != Vector3.INF:
			_set_goal(cover)
			_hide_t = 3.0
	if _hide_t > 0.0 and _goal != Vector3.INF:
		_hide_t -= delta
		_follow(delta, game, true)
		return
	var to: Vector3 = _foe.global_position - p.global_position
	to.y = 0.0
	var way := to.normalized()
	var side := Vector3(-way.z, 0, way.x) * _side
	var go := side * (1.0 if not scoped or not aim else 0.35)
	if d > like * 1.35:
		go += way * 0.9
	elif d < like * 0.55:
		go -= way * 0.7
	go = go.normalized()
	if not _free(p.global_position + go, 0.7) or not _floor_there(p.global_position + go * 0.9):
		_side = -_side
		_side_t = 0.6
		go = -go if _floor_there(p.global_position - go * 0.9) else Vector3.ZERO
	var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * go
	p._bot_move = Vector2(local.x, local.z)
	if p.gunner.old_moves() and _old_moves(delta, d, hurt):
		return
	if d < 12.0 and _rng.randf() < delta * 0.35 * (skill + 1):
		jump = true
	elif d > 14.0 and _foe_t > 0.8 and fmod(_foe_t, 3.0) > 1.9 and _nerve > 0.4:
		crouch = true


## (1.35.2) The moves of the old round-based shooters (not Bomb): from a run it dives at someone it meets close, and far off
## with a gun for it lies down to shoot for a while; crouch held keeps it down, let go it gets up (Gunner.stance). True:
## the legs are done for this tick.
func _old_moves(delta: float, d: float, hurt: bool) -> bool:
	if p.prone:
		_prone_t -= delta
		if _prone_t > 0.0 and not hurt and _foe_gone < 1.0:
			crouch = true
			p._bot_move = Vector2.ZERO
			return true
		return false
	if _dove_for != _foe and p.gunner.sprinting and d < 14.0:
		_dove_for = _foe
		if _rng.randf() < 0.2 + 0.15 * skill:
			sprint = true
			crouch = true # (a press while running: the dive)
			var on: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * (_foe.global_position - p.global_position).normalized()
			p._bot_move = Vector2(on.x, on.z).normalized()
			print("[PH] %s: bot dives at %s" % [p.display_name, _foe.display_name])
			return true
	if aim and d > 18.0 and _foe_t > 0.8 and not hurt and p.is_on_floor() and not p.reloading and _rng.randf() < delta * 0.2 * (skill + 1):
		_prone_t = _rng.randf_range(2.5, 5.0)
		lie = true
		crouch = true
		p._bot_move = Vector2.ZERO
		print("[PH] %s: bot lies down to shoot" % p.display_name)
		return true
	return false


func _floor_there(at: Vector3) -> bool:
	var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.9, PH.LAYER_WORLD))
	return not hit.is_empty()


func _roam(delta: float, game: Node) -> void:
	_aim_off = Vector2.ZERO
	var now := Time.get_ticks_msec()
	# between fights: a full magazine
	if not p.reloading and _foe_gone > 0.0 and p.mag_of(p.weapon) < p.mag_full(p.weapon) * 0.6 and p.spare_of(p.weapon) > 0 and p._since_shot > 1.2:
		p.gunner.reload()
	elif p.weapon == Arsenal.PISTOL and p.gun_a >= 0 and p.mag_of(p.gun_a) + p.spare_of(p.gun_a) > 0 and p._since_shot > 1.5 and not p.reloading:
		p.gunner.take(p.gun_a)
	if _hide_t > 0.0 and p.health < 70: # out of sight: wait until it is better
		_hide_t -= delta * 0.5
		if _follow(delta, game):
			crouch = true
			_look_about(delta)
		return
	if game.fight.mode == PH.Mode.BOMB and not game.fight.bomb.pause: # there is a job to do: no running after everybody
		var b: BombFight = game.fight.bomb
		var post: Vector3 = b.lies if b.state == BombFight.PLANTED or b.state == BombFight.DROPPED else (b.spot(b.plan()) if p.side == b.attack else Vector3.INF)
		if _foe_at != Vector3.INF and (p.peer_id == b.carrier or _foe_at.distance_to(p.global_position) > 13.0 or (post != Vector3.INF and _foe_at.distance_to(post) > 18.0)):
			_look_at(_foe_at + Vector3.UP, delta, 0.2)
			_foe_at = Vector3.INF
		if _heard != Vector3.INF and _heard.distance_to(p.global_position) > 11.0 or p.peer_id == b.carrier:
			_heard = Vector3.INF
	if _foe_at != Vector3.INF: # after them
		if _toss <= 0.0 and p.grenades_left > 0:
			var far := _foe_at.distance_to(p.global_position)
			if far > 7.0 and far < 20.0 and _rng.randf() < 0.35:
				_toss = 9.0
				_lob(_foe_at)
			else:
				_toss = 1.0
		_set_goal(_foe_at)
		_foe_at = Vector3.INF
		_stay = 0.0
	elif _heard != Vector3.INF and now - _heard_ms < 2500:
		if _heard.distance_to(p.global_position) < 14.0 and _clear(_eye(), _heard, [p.get_rid()]):
			_look_at(_heard, delta, 0.2)
		if _goal == Vector3.INF or _rng.randf() < 0.02:
			_set_goal(_heard)
		if now - _heard_ms > 1200:
			_heard = Vector3.INF
	if _stay > 0.0 and _goal == Vector3.INF:
		_stay -= delta
		_look_about(delta)
		return
	if _goal == Vector3.INF:
		_go_somewhere(game)
		return
	sprint = p.global_position.distance_to(_goal) > 7.0 and p._since_shot > 0.8 and not p.reloading
	if _follow(delta, game) and game.fight.mode != PH.Mode.TDM and game.fight.mode != PH.Mode.FFA:
		_stay = _rng.randf_range(1.5, 4.0) if game.fight.mode != PH.Mode.BOMB or p.side == game.fight.bomb.attack else _rng.randf_range(5.0, 12.0)


## Where is something going on? Not exactly, but people in these modes know roughly.
func _go_somewhere(game: Node) -> void:
	var f: Firefight = game.fight
	var want := Vector3.INF
	var wide := 11.0
	match f.mode:
		PH.Mode.ROOM:
			var now: int = f.room.spot if f.room.next < 0 or _nerve < 0.5 else f.room.next
			var in_it := []
			for at in NavBook.spots(game.map_id):
				if RoomFight.inside(game.map_id, now, at):
					in_it.append(at)
			if not in_it.is_empty() and _rng.randf() < 0.85:
				_set_goal(in_it[_rng.randi() % in_it.size()] - Vector3.UP)
				return
			want = f.room.middle(now)
		PH.Mode.BOMB:
			var to: Vector3 = f.bomb.bot_goal(p, _rng)
			if to != Vector3.INF:
				_set_goal(to)
				return
	if want == Vector3.INF:
		var foes: Array = game.all_players().filter(func(q: Node) -> bool: return q.alive and f.foes(p, q))
		if not foes.is_empty() and _rng.randf() < 0.75:
			foes.sort_custom(func(a: Node, b: Node) -> bool:
				return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
			want = foes[mini(_rng.randi() % 3, foes.size() - 1)].global_position
	var near := []
	for at in NavBook.spots(game.map_id):
		if want == Vector3.INF or (at.distance_to(want) < wide and at.distance_to(p.global_position) > 4.0):
			near.append(at)
	if near.is_empty():
		near = Array(NavBook.spots(game.map_id))
	if not near.is_empty():
		_set_goal(near[_rng.randi() % near.size()] - Vector3.UP)


## Standing: the eyes wander.
func _look_about(delta: float) -> void:
	_loiter_look -= delta
	if _loiter_look <= 0.0:
		_loiter_look = _rng.randf_range(0.7, 1.9)
		var best: float = p.head.rotation.y
		var far := 0.0
		for i in 5: # somewhere one can see far
			var yaw := _rng.randf() * TAU
			var to := _eye() + Vector3(-sin(yaw), 0, -cos(yaw)) * 25.0
			var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_eye(), to, PH.LAYER_WORLD))
			var l: float = 25.0 if hit.is_empty() else _eye().distance_to(hit["position"])
			if l > far:
				far = l
				best = yaw
		_gaze_yaw = best
	_turn_to(_gaze_yaw, 0.0, delta, 0.35)


var _gaze_yaw := 0.0


func _lob(at: Vector3) -> void:
	var d: Vector3 = at - _eye()
	var flat: float = Vector2(d.x, d.z).length()
	p.head.rotation.y = atan2(-d.x, -d.z)
	p.head.rotation.x = clampf(atan2(d.y, flat) + clampf(flat / 46.0, 0.03, 0.5), -0.3, 0.7)
	p._use_grenade()
