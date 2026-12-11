class_name BotBrain
extends RefCounted
## Practice-bot brain (`--practice-bot`, quality pass 5). Unlike the `--bot` test bot (random
## walk, aims straight at the nearest prop through walls), a practice bot plays fair-ish:
##   props pick a decoy-dense spot, take the look of a decoy there, walk over, match its facing
##   and freeze; they taunt now and then, flee and re-disguise when a hunter gets too close or
##   hurts them, and fight back in Last Stand.
##   hunters patrol the map by navmesh, only notice props they can SEE (a moving prop stands
##   out fast, a still one slowly, an odd-one-out quicker), chase taunts they hear, trust their
##   scanner, sometimes shoot a decoy by mistake, and aim with human-ish lag and spread.
## It runs only in a bot client (a headless copy of the game the host starts, see BotLauncher);
## the network path is the same as for a real player, so the server needs nothing special.

var p: Node # the bot's own player node (authority side)
var shoot := false
var jump := false
var sprint := false

var _nav_region: NavigationRegion3D
var _baked_for: Node = null
var _nav_ready_ms := 0
var _path := PackedVector3Array()
var _path_i := 0
var _goal := Vector3.INF
var _repath_t := 0.0
var _stuck_t := 0.0
var _stuck_from := Vector3.ZERO
var _jump_tries := 0

var _phase := -1
var _team := -1
var _think_t := 0.0
var _rng := RandomNumberGenerator.new()
var skill := 1 # 0 Easy, 1 Normal, 2 Hard (--bot-skill)

# prop state
var _hide_decoy: Node3D = null
var _settled := false
var _last_health := -1.0
var _last_max := -1.0
var _taunt_t := 0.0
var _panic_t := 0.0
var _watch_t := 0.0

# hunter state
var _suspicion := {} # instance id -> float
var _checked := {} # decoy instance id -> true (shot at, it was furniture)
var _target: Node3D = null
var _target_shots := 0
var _target_seen_ms := 0
var _target_last := Vector3.ZERO
var _aim_off := Vector2.ZERO
var _last_pos := {} # player instance id -> Vector3 (movement detection)
var _visited := {} # Vector2i cell -> msec
var _taunts_seen := 0
var _scans_seen := 0
var _investigate := Vector3.INF
var _look_t := 0.0
var _look_yaw := 0.0


func _init(player: Node) -> void:
	p = player
	_rng.randomize()
	skill = clampi(int(Net.args.get("bot-skill", 1)), 0, 2)
	_taunt_t = _rng.randf_range(25.0, 50.0)


func _phase_time() -> float:
	var g: Node = p._game()
	return float(g.time_left) if g else 0.0


func wants(action: String) -> bool:
	match action:
		"shoot": return shoot
		"jump": return jump
		"sprint": return sprint
	return false


func think(delta: float, game: Node) -> void:
	shoot = false
	jump = false
	sprint = false
	p._bot_move = Vector2.ZERO
	_ensure_nav(game)
	if game.phase != _phase or p.team != _team:
		# keep the hiding spot from hiding into hunting; anything else is a fresh start
		var keep: bool = p.team == _team and _phase == PH.Phase.HIDING and game.phase == PH.Phase.HUNTING
		_phase = game.phase
		_team = p.team
		if not keep:
			_reset_round_state()
		if _phase == PH.Phase.ROUND_OVER and _rng.randf() < 0.5:
			p._vote_map(_rng.randi() % MapBuilder.count())
	if not p.alive or p.team == PH.Team.NONE:
		return
	if p.team == PH.Team.PROP:
		_think_prop(delta, game)
	elif p.team == PH.Team.HUNTER:
		_think_hunter(delta, game)


func _reset_round_state() -> void:
	_hide_decoy = null
	_settled = false
	_target = null
	_suspicion.clear()
	_checked.clear()
	_last_pos.clear()
	_visited.clear()
	_investigate = Vector3.INF
	_goal = Vector3.INF
	_path = PackedVector3Array()
	_last_health = -1.0
	p.freezing = false


# ---------------------------------------------------------------- props

func _think_prop(delta: float, game: Node) -> void:
	if game.phase == PH.Phase.LOBBY or game.phase == PH.Phase.ROUND_OVER:
		return
	if p.armed and game.phase == PH.Phase.HUNTING:
		p.freezing = false
		_fight_back(delta, game)
		return
	# hurt = health fell while the disguise (and so max health) stayed the same; a new disguise
	# rescales health, which is not a hit
	var hurt: bool = _last_health >= 0.0 and is_equal_approx(float(p.max_health), _last_max) 		and p.health < _last_health - 0.5
	_last_health = p.health
	_last_max = p.max_health
	if _hide_decoy == null or not is_instance_valid(_hide_decoy):
		_pick_hide_spot(game, Vector3.INF)
	if _hide_decoy == null:
		return
	if game.phase == PH.Phase.HUNTING:
		_taunt_t -= delta
		if _taunt_t <= 0.0:
			_taunt_t = _rng.randf_range(35.0, 70.0)
			if _rng.randf() < float(PH.BOT_TAUNT_CHANCE[skill]):
				# Mostly small taunts; bolder bots go bigger now and then (the taunt wheel).
				var roll := _rng.randf()
				p._try_taunt(2 if roll < 0.08 + 0.06 * skill else (1 if roll < 0.35 else 0))
		# a hunter staring at us from close by, or getting shot: run for it
		var threat := _closest_hunter(game)
		var close := false
		if threat:
			var d: float = threat.global_position.distance_to(p.global_position)
			var fwd: Vector3 = -threat.camera.global_transform.basis.z
			var to: Vector3 = (p.global_position + Vector3.UP * 0.4 - threat.camera.global_position).normalized()
			close = d < 2.6 or (d < 5.0 and fwd.dot(to) > 0.97)
		_watch_t = _watch_t + delta if close else maxf(_watch_t - delta * 2.0, 0.0)
		if (hurt or _watch_t > float(PH.BOT_FLEE_WATCH[skill])) and _panic_t <= 0.0:
			_watch_t = 0.0
			_panic_t = _rng.randf_range(4.0, 7.0)
			p.freezing = false
			_settled = false
			if p.clones_left > 0 and _rng.randf() < 0.6:
				p._use_clone()
			print("[PH] %s: bot flees (%s)" % [Net.local_name, "hurt" if hurt else "spotted"])
			_pick_hide_spot(game, threat.global_position if threat else Vector3.INF)
	if _settled:
		p.freezing = true
		if _hide_decoy and is_instance_valid(_hide_decoy) and p.current_form() != int(_hide_decoy.get_meta("prop_id")) 				and _hide_decoy.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE:
			p.become(int(_hide_decoy.get_meta("prop_id")), _hide_decoy.global_rotation.y) # after the cooldown
		return
	p.freezing = false
	_panic_t = maxf(_panic_t - delta, 0.0)
	sprint = _panic_t > 0.0 or game.time_left < 8.0
	var arrived := _follow(delta, game)
	var near_enough := _hide_decoy.global_position.distance_to(p.global_position) < 3.0
	if arrived or (near_enough and _jump_tries >= 2) or (game.phase == PH.Phase.HIDING and game.time_left < 1.5):
		_settle()


func _settle() -> void:
	var yaw: float = _hide_decoy.global_rotation.y
	if p.current_form() != int(_hide_decoy.get_meta("prop_id")) 			and _hide_decoy.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE:
		p.become(int(_hide_decoy.get_meta("prop_id")), yaw)
	p.model.rotation.y = yaw
	p.rotation_locked = true
	p.head.rotation.y = yaw + PI + _rng.randf_range(-0.8, 0.8) # "look" back into the room
	p.freezing = true
	_settled = true
	print("[PH] %s: bot hid as %s (%.1f m from its decoy, %.0f s left)" % [Net.local_name,
		PropLibrary.prop_name(p.current_form()), p.global_position.distance_to(_hide_decoy.global_position), _phase_time()])


## Choose a decoy to blend in with (several of the same kind nearby is best), take its look
## and head for a free spot beside it. `away` (a hunter's position) pushes the choice away.
func _pick_hide_spot(game: Node, away: Vector3) -> void:
	var decoys := game.get_tree().get_nodes_in_group("decoy")
	if decoys.is_empty():
		return
	var by_kind := {}
	for d: Node3D in decoys:
		var k := int(d.get_meta("prop_id"))
		if not by_kind.has(k):
			by_kind[k] = []
		by_kind[k].append(d)
	var best: Node3D = null
	var best_s := -INF
	var taken := {}
	var hunters: Array[Vector3] = []
	for q in game.all_players():
		if q.alive and q.team == PH.Team.HUNTER:
			hunters.append(q.global_position)
	for q in game.all_players(): # don't pile up on another prop's spot
		if q != p and q.alive and q.team == PH.Team.PROP:
			taken[Vector2i(roundi(q.global_position.x / 3.0), roundi(q.global_position.z / 3.0))] = true
	for i in 60:
		var d: Node3D = decoys[_rng.randi() % decoys.size()]
		var sz := PropLibrary.size(int(d.get_meta("prop_id")))
		if sz.y > 2.2 or maxf(sz.x, sz.z) > 2.4: # giant disguises are slow and obvious
			continue
		var same := 0
		for o: Node3D in by_kind[int(d.get_meta("prop_id"))]:
			if o != d and o.global_position.distance_to(d.global_position) < 7.0:
				same += 1
		var dist := d.global_position.distance_to(p.global_position)
		var s := minf(same, 4) * 1.5 + _rng.randf() * 3.0 - absf(dist - 16.0) * 0.08
		for h: Vector3 in hunters: # stay clear of where the hunters wait / are
			s += minf(d.global_position.distance_to(h), 18.0) * 0.25
		if away != Vector3.INF:
			s += minf(d.global_position.distance_to(away), 20.0) * 0.4
			if d.global_position.distance_to(away) < 8.0:
				continue
		if taken.has(Vector2i(roundi(d.global_position.x / 3.0), roundi(d.global_position.z / 3.0))):
			s -= 5.0
		if s > best_s:
			best_s = s
			best = d
	if best == null:
		return
	_hide_decoy = best
	_settled = false
	var id := int(best.get_meta("prop_id"))
	if p.current_form() != id and game.phase == PH.Phase.HIDING 			and best.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE: # else change on arrival
		p.become(id, best.global_rotation.y)
	var a := _rng.randf() * TAU
	var r := maxf(PropLibrary.size(id).x, PropLibrary.size(id).z) + 0.4
	_set_goal(best.global_position + Vector3(cos(a) * r, 0, sin(a) * r))


func _fight_back(delta: float, game: Node) -> void:
	var h := _closest_hunter(game)
	if h == null:
		return
	var aim_at: Vector3 = h.global_position + Vector3.UP * 1.2
	if _can_see(aim_at, h):
		_aim(aim_at, delta, 3.0)
		shoot = _aim_error(aim_at) < 0.05 and p.ammo > 0
	else:
		_set_goal(h.global_position)
		_follow(delta, game)


func _closest_hunter(game: Node) -> Node3D:
	return game.nearest_living(p.global_position, PH.Team.HUNTER)


# ---------------------------------------------------------------- hunters

func _think_hunter(delta: float, game: Node) -> void:
	if game.phase != PH.Phase.HUNTING:
		return
	if p.weapon != 0:
		p._select_weapon(0)
	if not p.reloading and p.ak_ammo <= 0:
		p._request_reload()
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = 0.2
		_perceive(game, 0.2)
	# heard a taunt? go and look
	if game.taunt_log.size() > _taunts_seen:
		var t: Array = game.taunt_log[game.taunt_log.size() - 1]
		_taunts_seen = game.taunt_log.size()
		var tp: Vector3 = t[0]
		if tp.distance_to(p.global_position) < 32.0 and _target == null:
			_investigate = tp + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5))
			_set_goal(_investigate)
	if _target != null and (not is_instance_valid(_target) or (_target.has_method("current_form") and not _target.alive)):
		_target = null
	if _target != null:
		_engage(delta, game)
		return
	if not p.reloading and p.ak_ammo < PH.AK_MAG * 0.4:
		p._request_reload()
	var arrived := _follow(delta, game)
	if arrived or _goal == Vector3.INF:
		if _investigate != Vector3.INF:
			_investigate = Vector3.INF
			if p.scanner_uses > 0 and _rng.randf() < 0.5:
				p._use_scanner()
		_look_t = _rng.randf_range(0.8, 2.0)
		_look_yaw = p.head.rotation.y + _rng.randf_range(-2.5, 2.5)
		_pick_patrol_goal(game)
	if _look_t > 0.0: # glance around on arrival
		_look_t -= delta
		p._bot_move = Vector2.ZERO
		p.head.rotation.y = lerp_angle(p.head.rotation.y, _look_yaw, 1.0 - exp(-delta * 4.0))
		p.head.rotation.x = lerpf(p.head.rotation.x, -0.15, 1.0 - exp(-delta * 4.0))


## Look at what is in view and build suspicion. Props are known to the bot (it is a client),
## but they only count when they are actually visible, so it can't track through walls.
func _perceive(game: Node, dt: float) -> void:
	var eye: Vector3 = p.camera.global_position
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	var near_taunt := Vector3.INF
	if not game.taunt_log.is_empty():
		var t: Array = game.taunt_log[game.taunt_log.size() - 1]
		if Time.get_ticks_msec() - int(t[1]) < 12000:
			near_taunt = t[0]
	if game.scan_log.size() > _scans_seen:
		for id in game.scan_log[game.scan_log.size() - 1]:
			var q: Node = game.get_player(int(id))
			if q:
				_suspicion[q.get_instance_id()] = float(_suspicion.get(q.get_instance_id(), 0.0)) + 0.5
		_scans_seen = game.scan_log.size()
	for q in game.all_players():
		if q.team != PH.Team.PROP or not q.alive:
			continue
		var pos: Vector3 = q.global_position + Vector3.UP * 0.35
		var iid: int = q.get_instance_id()
		var moved := 0.0
		if _last_pos.has(iid):
			moved = (pos - (_last_pos[iid] as Vector3)).length() / dt
		_last_pos[iid] = pos
		var d := eye.distance_to(pos)
		if d > 22.0 or fwd.dot((pos - eye).normalized()) < 0.6 or not _can_see(pos, q):
			if _suspicion.has(iid): # out of sight, slowly out of mind
				_suspicion[iid] = maxf(float(_suspicion[iid]) - 0.06 * dt, 0.0)
			continue
		var rate := 0.0
		if moved > 0.4:
			rate = 2.2 * clampf(1.4 - d / 20.0, 0.2, 1.0)
		else:
			rate = 0.11 * clampf(1.0 - d / 11.0, 0.0, 1.0)
			if not _blends_in(game, q):
				rate *= 2.0
		if near_taunt != Vector3.INF and pos.distance_to(near_taunt) < 6.0:
			rate += 0.6
		var s: float = float(_suspicion.get(iid, 0.0)) + rate * float(PH.BOT_SEE_MULT[skill]) * dt
		_suspicion[iid] = s
		if s >= 1.0 and _target == null:
			_start_target(q)
	# now and then a decoy looks just as odd (the penalty keeps this rare)
	if _target == null and p.health > 45.0 and _rng.randf() < float(PH.BOT_DECOY_MISTAKE[skill]): # Normal: ~once per 35 s
		var dd: Node3D = game.nearest_decoy(eye + fwd * 5.0)
		if dd and not _checked.has(dd.get_instance_id()) and eye.distance_to(dd.global_position) < 9.0 \
				and _can_see(dd.global_position + Vector3.UP * 0.3, dd):
			_start_target(dd)


func _blends_in(game: Node, q: Node) -> bool:
	var form: int = q.current_form()
	for d: Node3D in game.get_tree().get_nodes_in_group("decoy"):
		if int(d.get_meta("prop_id")) == form and d.global_position.distance_to(q.global_position) < 8.0:
			return true
	return false


func _start_target(t: Node3D) -> void:
	_target = t
	print("[PH] %s: bot targets %s at %.1f m" % [Net.local_name, ("prop " + str(t.display_name)) if t.has_method("current_form") else "a decoy",
		t.global_position.distance_to(p.global_position)])
	_target_shots = 0
	_target_seen_ms = Time.get_ticks_msec()
	_target_last = t.global_position
	var spread := float(PH.BOT_AIM_SPREAD[skill])
	_aim_off = Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread) * 0.67)
	if t.has_method("current_form") and p.grenades_left > 0 and _rng.randf() < 0.18 \
			and t.global_position.distance_to(p.global_position) > 6.0:
		p.head.rotation.x = 0.25
		p._use_grenade()


func _engage(delta: float, game: Node) -> void:
	var is_prop := _target.has_method("current_form")
	var aim_at := _target.global_position + Vector3.UP * (0.35 if is_prop else 0.3)
	if is_prop:
		var sz := PropLibrary.size(_target.current_form())
		aim_at = _target.global_position + Vector3.UP * clampf(sz.y * 0.5, 0.15, 1.0)
	var visible := _can_see(aim_at, _target)
	if visible:
		_target_seen_ms = Time.get_ticks_msec()
		_target_last = _target.global_position
		_aim_off = _aim_off.lerp(Vector2.ZERO, 1.0 - exp(-delta * 1.6)) # settles onto the target
		_aim(aim_at, delta, float(PH.BOT_AIM_SPEED[skill]))
		var err := _aim_error(aim_at)
		var dist: float = p.global_position.distance_to(_target.global_position)
		shoot = err < clampf(0.35 / maxf(dist, 1.0), 0.02, 0.12) and not p.reloading and p.ak_ammo > 0
		if shoot and p._fire_cd <= 0.0:
			_target_shots += 1
		if dist > 9.0: # close in while firing
			_set_goal(_target.global_position)
			_follow(delta, game, true)
		if not is_prop and _target_shots >= 2: # it was only furniture
			_checked[_target.get_instance_id()] = true
			_target = null
	else:
		if Time.get_ticks_msec() - _target_seen_ms > 4000:
			if is_prop:
				_suspicion[_target.get_instance_id()] = 0.5
			_target = null
			_goal = Vector3.INF
			return
		_set_goal(_target_last)
		sprint = true
		_follow(delta, game)


## Patrol: head for the decoy-dense area visited least recently, 6-30 m away.
func _pick_patrol_goal(game: Node) -> void:
	var decoys := game.get_tree().get_nodes_in_group("decoy")
	if decoys.is_empty():
		return
	_visited[_cell(p.global_position)] = Time.get_ticks_msec()
	var best := Vector3.INF
	var best_s := -INF
	for i in 24:
		var d: Node3D = decoys[_rng.randi() % decoys.size()]
		var dist := d.global_position.distance_to(p.global_position)
		if dist < 6.0 or dist > 34.0:
			continue
		var age := float(Time.get_ticks_msec() - int(_visited.get(_cell(d.global_position), -60000))) / 1000.0
		var s := minf(age, 60.0) + _rng.randf() * 15.0
		if s > best_s:
			best_s = s
			best = d.global_position
	if best != Vector3.INF:
		_set_goal(best)


func _cell(v: Vector3) -> Vector2i:
	return Vector2i(floori(v.x / 8.0), floori(v.z / 8.0))


# ---------------------------------------------------------------- aim / sight

func _can_see(at: Vector3, target: Node) -> bool:
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p.camera.global_position, at, PH.LAYER_WORLD)
	var ex: Array[RID] = [p.get_rid()]
	if target is CollisionObject3D:
		ex.append((target as CollisionObject3D).get_rid())
	q.exclude = ex
	return space.intersect_ray(q).is_empty()


func _aim(at: Vector3, delta: float, speed: float) -> void:
	var d: Vector3 = at - p.camera.global_position
	var yaw := atan2(-d.x, -d.z) + _aim_off.x
	var pitch := atan2(d.y, Vector2(d.x, d.z).length()) + _aim_off.y
	var k := 1.0 - exp(-delta * speed)
	p.head.rotation.y = lerp_angle(p.head.rotation.y, yaw, k)
	p.head.rotation.x = lerpf(p.head.rotation.x, pitch, k)


func _aim_error(at: Vector3) -> float:
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	return fwd.angle_to((at - p.camera.global_position).normalized())


# ---------------------------------------------------------------- navigation

## Bake a navmesh from the map's collision once it is built (and again for each new map).
func _ensure_nav(game: Node) -> void:
	var map: Node3D = game._map
	if map == null or map == _baked_for:
		return
	_baked_for = map
	if _nav_region and is_instance_valid(_nav_region):
		_nav_region.queue_free()
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = PH.LAYER_WORLD
	nm.cell_size = 0.25
	nm.cell_height = 0.1
	nm.agent_radius = 0.45
	nm.agent_height = 1.7
	nm.agent_max_climb = 0.45
	nm.agent_max_slope = 46.0
	nm.region_min_size = 4.0
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, map)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "BotNav"
	_nav_region.navigation_mesh = nm
	map.add_child(_nav_region)
	_nav_ready_ms = Time.get_ticks_msec() + 200
	_path = PackedVector3Array()
	print("[PH] %s: bot navmesh %d polygons" % [Net.local_name, nm.get_polygon_count()])


func _set_goal(to: Vector3) -> void:
	if _goal != Vector3.INF and _goal.distance_to(to) < 1.0 and not _path.is_empty():
		return
	_goal = to
	_path = PackedVector3Array()
	_repath_t = 0.0


func _nav_map() -> RID:
	return p.get_world_3d().navigation_map


## Walk along the path to _goal. Returns true on arrival. `strafe` keeps the current aim.
func _follow(delta: float, _game: Node, strafe := false) -> bool:
	if _goal == Vector3.INF:
		return true
	if Time.get_ticks_msec() < _nav_ready_ms or _nav_region == null:
		return false
	_repath_t -= delta
	if _path.is_empty() or _repath_t <= 0.0:
		_repath_t = 2.5
		var to := NavigationServer3D.map_get_closest_point(_nav_map(), _goal)
		_path = NavigationServer3D.map_get_path(_nav_map(), p.global_position, to, true)
		_path_i = 1 if _path.size() > 1 else 0
		if _path.is_empty():
			_goal = Vector3.INF
			return true
	var pos: Vector3 = p.global_position
	while _path_i < _path.size():
		var wp := _path[_path_i]
		if Vector2(wp.x - pos.x, wp.z - pos.z).length() < 0.55 and absf(wp.y - pos.y) < 1.6:
			_path_i += 1
		else:
			break
	if _path_i >= _path.size():
		_goal = Vector3.INF
		_path = PackedVector3Array()
		return true
	var wp := _path[_path_i]
	var dir := Vector3(wp.x - pos.x, 0, wp.z - pos.z).normalized()
	if not strafe:
		var yaw := atan2(-dir.x, -dir.z)
		p.head.rotation.y = lerp_angle(p.head.rotation.y, yaw, 1.0 - exp(-delta * 6.0))
		p.head.rotation.x = lerpf(p.head.rotation.x, -0.08, 1.0 - exp(-delta * 4.0))
	var local := Basis(Vector3.UP, -p.head.rotation.y) * dir
	p._bot_move = Vector2(local.x, local.z).normalized()
	# stuck? hop, then re-plan, then use the unstuck key
	_stuck_t += delta
	if _stuck_t > 1.0:
		if pos.distance_to(_stuck_from) < 0.35:
			_jump_tries += 1
			jump = true
			if _jump_tries == 3:
				_path = PackedVector3Array()
			elif _jump_tries >= 5:
				p._try_unstuck()
				_goal = Vector3.INF
				_jump_tries = 0
		else:
			_jump_tries = 0
		_stuck_t = 0.0
		_stuck_from = pos
	return false
