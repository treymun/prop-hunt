class_name BotBrain
extends RefCounted
## Practice-bot brain (`--practice-bot`; rewritten for 1.20.0). A practice bot is a headless copy of
## the game that joins like a real player (see BotLauncher), so the server needs nothing special.
## The bot client knows where every player is, but the brain only acts on what a player could
## see or hear:
##
## Hunters
##  - search room by room (MapBuilder rooms, least recently searched first, not the room another
##    hunter is already in), sweep their view on arrival and scan side to side while walking;
##  - judge every object in view, fake or real, with the same "odd one out" cues a person uses:
##    no other of its kind nearby, turned off the room's square, standing in the open, floating,
##    a kind that does not belong in the room - so they suspect odd decoys too;
##  - notice movement at once, and remember: an object standing where they saw bare floor a
##    moment ago, or one that is no longer where they saw it, must be a player;
##  - hear taunts and nearby footsteps (fainter through walls) and go and look;
##  - test-shoot the most suspicious objects in a room with single shots while their health
##    allows (shooting a decoy hurts), more boldly as the clock runs down; sprayed decoys are known;
##  - use the scanner in busy rooms, grenades on groups of suspects, the shotgun up close, the AK
##    with sights raised at range; stop to shoot, lead a moving target, chase where it went.
## Props
##  - pick a spot they can reach in time, in a room with others of their kind, away from the
##    hunters and the other props, and stand IN LINE with a matching decoy (same facing, a hand's
##    width beside it, against the wall), then freeze;
##  - stay still while a hunter walks past (moving gives you away); flee when shot, stared at or
##    when the hunter starts testing objects right next to them - to a room the hunters already
##    searched, out of their sight, dropping a clone as they go;
##  - taunt for points when it is safe (the bigger taunt the further the hunters are);
##  - in the Last Stand, fight from cover: peek, scope, shoot, duck back.
## Skill (--bot-skill 0 Easy, 1 Normal, 2 Hard) scales attention, aim and nerve (PH.BOT_*).

var p: Node # the bot's own player node (authority side)
var shoot := false
var jump := false
var sprint := false
var aim := false # hunter: AK sights up
var zoom := false # armed prop: scope in
var crouch := false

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
var _wiggle_t := 0.0
var _wiggle_dir := Vector3.ZERO
var _stuck_total := 0 # times the bot had to hop or use the unstuck key (logged per round)

var _phase := -1
var _team := -1
var _think_t := 0.0
var _rng := RandomNumberGenerator.new()
var skill := 1 # 0 Easy, 1 Normal, 2 Hard (--bot-skill)

# map knowledge (built once per map)
var _map_for: Node = null
var _rooms := {} # name -> {"pts": Array[Vector3], "center": Vector3, "decoys": Array, "kinds": {id: true}}
var _decoys: Array = [] # Node3D
var _decoy_room := {} # decoy instance id -> room name
var _grid := {} # Vector2i 6 m cell -> Array of decoys (neighbour lookups without scanning them all)
var _odd_cache := {} # instance id -> [pos, yaw, oddness] (decoys never move; players re-check on move)

# prop state
var _hide_decoy: Node3D = null
var _hide_spot := Vector3.INF
var _hide_yaw := 0.0
var _settled := false
var _arrive_fails := 0
var _pick_cd := 0.0
var _last_health := -1.0
var _last_max := -1.0
var _mischief_t := 8.0
var _taunt_t := 0.0
var _panic_t := 0.0
var _watch_t := 0.0
var _hunter_rooms := {} # room name -> msec a hunter was last seen in it (props: "searched" rooms)
var _known_hunters := {} # hunter instance id -> [Vector3 pos, msec]: last seen or heard there
var _know_t := 0.0
var _hunter_tests := [] # [pos, msec]: objects near us a hunter seems to be shooting at
var _hunter_last := {} # hunter instance id -> [Vector3 eye, Vector3 fwd]
var _ls_cover := Vector3.INF # Last Stand: where to duck back to
var _ls_peek_t := 0.0
var _ls_seen_t := 0.0 # Last Stand: how long the hunter has been in view (reaction time)
var _ls_h_last := Vector3.INF
var _ls_unseen_t := 0.0
var _ls_mark: Node3D = null # the hunter the sniper is dealing with
var _ls_known := Vector3.INF # where the sniper last saw or heard the hunter
var _ls_h_vel := Vector3.ZERO
const SNIPER_REACT := [1.1, 0.7, 0.45] # s a bot sniper needs to react to a hunter in view, by skill
var _sniper_ammo := -1 # hunter: the sniper's rounds last seen (a shot shows where it came from)

# hunter state
var _obs := {} # object instance id -> {"susp": float, "seen": msec, "pos": Vector3, "still_ms": msec}
var _checked := {} # decoy instance id -> true (tested or sprayed: furniture)
var _empty := {} # Vector3i cell -> msec the bot last saw that floor bare (hunt phase)
var _target: Node3D = null
var _target_confirmed := false
var _target_t := 0.0
var _strafe_sign := 1.0
var _target_shots := 0
var _target_hp := -1.0
var _target_seen_ms := 0
var _target_last := Vector3.ZERO
var _target_vel := Vector3.ZERO
var _aim_off := Vector2.ZERO
var _last_pos := {} # player instance id -> Vector3 (movement)
var _room := "" # room being searched
var _room_points: Array = [] # points still to visit in it
var _searched := {} # room name -> msec
var _sweep_t := 0.0 # seconds of look-around left at a stop
var _swept := false # looked around at the current stop already
var _unreachable := false # the last goal had no path (arrival there means nothing)
var _unreach_run := 0
var _sweep_yaw := 0.0
var _scan_phase := 0.0
var _taunts_seen := 0
var _scans_seen := 0
var _investigate := Vector3.INF
var _investigate_why := ""
var _tests_here := 0 # test shots in the current room
var _burst := 0
var _burst_rest := 0.0
var _grenade_cd := 0.0
var _trace_t := 0.0
var _stats := {"tests": 0, "found_tests": 0, "rooms": 0, "heard": 0, "noticed": 0, "scans": 0, "grenades": 0}


func _init(player: Node) -> void:
	p = player
	_rng.randomize()
	skill = clampi(int(Net.args.get("bot-skill", 1)), 0, 2)
	_taunt_t = _rng.randf_range(20.0, 40.0)


func _phase_time() -> float:
	var g: Node = p._game()
	return float(g.time_left) if g else 0.0


func wants(action: String) -> bool:
	match action:
		"shoot": return shoot
		"jump": return jump
		"sprint": return sprint
		"aim": return aim
		"zoom": return zoom
		"crouch": return crouch
	return false


func think(delta: float, game: Node) -> void:
	shoot = false
	jump = false
	sprint = false
	aim = false
	zoom = false
	crouch = false
	p._bot_move = Vector2.ZERO
	_ensure_nav(game)
	_ensure_map_knowledge(game)
	if game.phase != _phase or p.team != _team:
		# keep the hiding spot from hiding into hunting; anything else is a fresh start
		var keep: bool = p.team == _team and _phase == PH.Phase.HIDING and game.phase == PH.Phase.HUNTING
		if _phase == PH.Phase.HUNTING and p.team == PH.Team.HUNTER:
			print("[PH] %s: bot round stats: %s, stuck %d" % [Net.local_name, str(_stats), _stuck_total])
		_phase = game.phase
		_team = p.team
		if not keep:
			_reset_round_state()
		if _phase == PH.Phase.ROUND_OVER and _rng.randf() < 0.5:
			p._vote_map(_rng.randi() % MapBuilder.count())
	if game.phase == PH.Phase.HUNTING and p.team == PH.Team.PROP:
		_mischief(delta, game)
	if not p.alive or p.team == PH.Team.NONE:
		return
	if p.team == PH.Team.PROP:
		_think_prop(delta, game)
	elif p.team == PH.Team.HUNTER:
		_think_hunter(delta, game)
	if Net.args.has("bot-trace") and game.phase == PH.Phase.HUNTING:
		_trace_t -= delta
		if _trace_t <= 0.0:
			_trace_t = 5.0
			print("[PH] %s: bot trace %.0fs hp %d %s room=%s left=%d goal=%.1f target=%s sweep=%.1f inv=%s" % [Net.local_name,
				game.time_left, p.health, "H" if p.team == PH.Team.HUNTER else "P", _room if p.team == PH.Team.HUNTER else _room_of(p.global_position),
				_room_points.size(), p.global_position.distance_to(_goal) if _goal != Vector3.INF else -1.0,
				"none" if _target == null else ("prop" if _target.has_method("current_form") else "decoy"), _sweep_t,
				_investigate_why if _investigate != Vector3.INF else "-"])


func _reset_round_state() -> void:
	_hide_decoy = null
	_hide_spot = Vector3.INF
	_settled = false
	_target = null
	_obs.clear()
	_checked.clear()
	_empty.clear()
	_last_pos.clear()
	_searched.clear()
	_hunter_rooms.clear()
	_hunter_tests.clear()
	_hunter_last.clear()
	_known_hunters.clear()
	_know_t = 0.0
	_room = ""
	_room_points.clear()
	_investigate = Vector3.INF
	_goal = Vector3.INF
	_path = PackedVector3Array()
	_last_health = -1.0
	_ls_cover = Vector3.INF
	_ls_seen_t = 0.0
	_ls_known = Vector3.INF
	_ls_h_last = Vector3.INF
	_sniper_ammo = -1
	_stuck_total = 0
	for k in _stats:
		_stats[k] = 0
	p.freezing = false


# ---------------------------------------------------------------- map knowledge

## Rooms (MapBuilder.room_at over navmesh points on a 2 m grid, both floors) and decoys by room.
func _ensure_map_knowledge(game: Node) -> void:
	var map: Node3D = game._map
	if map == null or map == _map_for or Time.get_ticks_msec() < _nav_ready_ms or _nav_region == null:
		return
	_map_for = map
	_rooms.clear()
	_decoy_room.clear()
	_odd_cache.clear()
	_decoys = game.get_tree().get_nodes_in_group("decoy")
	var mid: int = game.map_id
	var d: Dictionary = MapBuilder._def(mid)
	var half := float(d["half"])
	var floors := [0.0]
	for ur: Array in d.get("upper_rooms", []): # upper floors, at the heights their decoys stand on
		var fy := snappedf(float(ur[3]), 0.1)
		if not floors.has(fy):
			floors.append(fy)
	var seen := {}
	var x := -half + 1.0
	while x < half:
		var z := -half + 1.0
		while z < half:
			for fy: float in floors:
				var q := NavigationServer3D.map_get_closest_point(_nav_map(), Vector3(x, fy + 0.3, z))
				if Vector2(q.x - x, q.z - z).length() > 1.2 or absf(q.y - fy) > 0.3:
					continue # not open floor (a desk or counter top is an island nobody walks to)
				var key := Vector3i(roundi(q.x / 2.0), roundi(q.y), roundi(q.z / 2.0))
				if seen.has(key):
					continue
				seen[key] = true
				var name := MapBuilder.room_at(mid, q + Vector3.UP * 0.3)
				if not _rooms.has(name):
					_rooms[name] = {"pts": [], "center": Vector3.ZERO, "decoys": [], "kinds": {}}
				_rooms[name]["pts"].append(q)
			z += 2.0
		x += 2.0
	_grid.clear()
	for dd: Node3D in _decoys:
		var gk := Vector2i(floori(dd.global_position.x / 6.0), floori(dd.global_position.z / 6.0))
		if not _grid.has(gk):
			_grid[gk] = []
		_grid[gk].append(dd)
	for dd: Node3D in _decoys:
		var rn := MapBuilder.room_at(mid, dd.global_position + Vector3.UP * 0.3)
		_decoy_room[dd.get_instance_id()] = rn
		if _rooms.has(rn):
			_rooms[rn]["decoys"].append(dd)
			_rooms[rn]["kinds"][int(dd.get_meta("prop_id"))] = true
	for rn: String in _rooms:
		var pts: Array = _rooms[rn]["pts"]
		var c := Vector3.ZERO
		for v: Vector3 in pts:
			c += v
		c /= maxf(pts.size(), 1)
		var best: Vector3 = pts[0]
		for v: Vector3 in pts:
			if v.distance_to(c) < best.distance_to(c):
				best = v
		_rooms[rn]["center"] = best
	print("[PH] %s: bot knows %d rooms, %d decoys" % [Net.local_name, _rooms.size(), _decoys.size()])


## Decoys within 6 m of `pos` (from the grid; all decoys before the map is read).
func _near_decoys(pos: Vector3) -> Array:
	if _grid.is_empty():
		return _decoys
	var out: Array = []
	var cx := floori(pos.x / 6.0)
	var cz := floori(pos.z / 6.0)
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			out.append_array(_grid.get(Vector2i(gx, gz), []))
	return out


func _room_of(pos: Vector3) -> String:
	var g: Node = p._game()
	return MapBuilder.room_at(int(g.map_id), pos + Vector3.UP * 0.3) if g else ""


## How much an object looks out of place, 0..~1.6, from what anyone can see: alone of its kind,
## turned off the square, standing in the open, floating, or a kind the room has none of.
## The same test for decoys and disguised players: the bot cannot tell them apart by it.
func _oddness(obj: Node3D, id: int) -> float:
	if id < 0:
		return 1.0 # the armed Last Stand sniper: a person, not a prop
	var iid := obj.get_instance_id()
	var pos: Vector3 = obj.global_position
	var yaw: float = obj.model.rotation.y if obj.has_method("current_form") else obj.global_rotation.y
	if _odd_cache.has(iid):
		var c: Array = _odd_cache[iid]
		if (c[0] as Vector3).distance_to(pos) < 0.3 and absf(angle_difference(float(c[1]), yaw)) < 0.1:
			return float(c[2])
	var odd := 0.0
	var same := 0
	for dd: Node3D in _near_decoys(pos):
		if dd != obj and int(dd.get_meta("prop_id")) == id and dd.global_position.distance_to(pos) < 6.0:
			same += 1
			if same >= 2:
				break
	odd += 0.35 if same == 0 else (0.1 if same == 1 else 0.0)
	var off := absf(fposmod(rad_to_deg(yaw) + 45.0, 90.0) - 45.0)
	if off > 12.0:
		odd += 0.2
	var sz := PropLibrary.size(id)
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	# in the open: nothing (wall, furniture, another object) within 0.45 m of its sides
	var box := BoxShape3D.new()
	box.size = Vector3(sz.x + 0.9, maxf(sz.y * 0.6, 0.2), sz.z + 0.9)
	var qs := PhysicsShapeQueryParameters3D.new()
	qs.shape = box
	qs.transform = Transform3D(Basis(Vector3.UP, yaw), pos + Vector3.UP * (sz.y * 0.5 + 0.08))
	qs.collision_mask = PH.LAYER_WORLD
	qs.exclude = [obj.get_rid()] if obj is CollisionObject3D else []
	if space.intersect_shape(qs, 1).is_empty():
		odd += 0.25
	# floating: nothing under its base
	var rq := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.1, pos + Vector3.DOWN * 0.25, PH.LAYER_WORLD)
	rq.exclude = qs.exclude
	if space.intersect_ray(rq).is_empty():
		odd += 0.5
	var rn := _room_of(pos)
	if _rooms.has(rn) and not (_rooms[rn]["kinds"] as Dictionary).has(id):
		odd += 0.4
	_odd_cache[iid] = [pos, yaw, odd]
	return odd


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
	var hurt: bool = _last_health >= 0.0 and is_equal_approx(float(p.max_health), _last_max) \
		and p.health < _last_health - 0.5
	_last_health = p.health
	_last_max = p.max_health
	_know_t -= delta
	if _know_t <= 0.0:
		_know_t = 0.25
		_note_hunters(game)
	_pick_cd -= delta
	if (_hide_decoy == null or not is_instance_valid(_hide_decoy)) and _pick_cd <= 0.0:
		_pick_cd = 1.0
		_pick_hide_spot(game, Vector3.INF)
	if _hide_decoy == null:
		return
	_panic_t = maxf(_panic_t - delta, 0.0)
	if game.phase == PH.Phase.HUNTING:
		_think_t -= delta
		if _think_t <= 0.0:
			_think_t = 0.25
			_watch_hunters(game, 0.25)
		_maybe_taunt(delta, game)
		var threat := _closest_hunter(game)
		var spotted := _watch_t > float(PH.BOT_FLEE_WATCH[skill])
		var tested := _tests_near(4.0) >= 2 - (1 if skill == 0 else 0)
		if (hurt or spotted or tested) and _panic_t <= 0.0 and game.time_left > 6.0:
			_watch_t = 0.0
			_hunter_tests.clear()
			_panic_t = _rng.randf_range(3.5, 6.0)
			p.freezing = false
			_settled = false
			if p.clones_left > 0 and _rng.randf() < 0.5 + 0.2 * skill:
				p._use_clone()
			print("[PH] %s: bot flees (%s)" % [Net.local_name, "hurt" if hurt else ("spotted" if spotted else "hunter testing nearby")])
			_pick_hide_spot(game, threat.global_position if threat else Vector3.INF)
	if _settled:
		p.freezing = true
		if _hide_decoy and is_instance_valid(_hide_decoy) and p.current_form() != int(_hide_decoy.get_meta("prop_id")) \
				and _hide_decoy.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE:
			p.become(int(_hide_decoy.get_meta("prop_id")), _hide_yaw) # after the cooldown
		return
	p.freezing = false
	sprint = _panic_t > 0.0 or game.time_left < 8.0 or (game.phase == PH.Phase.HIDING and _goal != Vector3.INF \
		and p.global_position.distance_to(_hide_spot) > 10.0)
	# take the look as soon as the decoy is in reach, so we walk the last metres already disguised
	var id := int(_hide_decoy.get_meta("prop_id"))
	if p.current_form() != id and _hide_decoy.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE - 0.5:
		p.become(id, _hide_yaw)
	var arrived := _follow(delta, game)
	var off: float = p.global_position.distance_to(_hide_spot)
	var blocked := false
	if arrived and off > 2.2: # the path gave out short of the spot (blocked, or unstuck used)
		blocked = true
	elif arrived and off > 0.18:
		var r := _step_to(_hide_spot, delta) # the last bit off the navmesh, up against the row
		arrived = r == 1 or (r == 2 and off < 0.7)
		blocked = r == 2 and off >= 0.7
	if blocked:
		_arrive_fails += 1
		arrived = false
		if _arrive_fails >= 3 and not (game.phase == PH.Phase.HIDING and game.time_left < 4.0):
			_arrive_fails = 0
			print("[PH] %s: bot cannot reach its spot (%.1f m off), picks another" % [Net.local_name, off])
			_pick_hide_spot(game, Vector3.INF)
		else:
			_set_goal(_hide_spot)
	if arrived or (game.phase == PH.Phase.HIDING and game.time_left < 1.2):
		_settle(game)


## Walk straight to a spot the navmesh does not reach (beside a wall).
## 0 still walking, 1 there, 2 pressed against something on the way.
func _step_to(spot: Vector3, _delta: float) -> int:
	var to: Vector3 = Vector3(spot.x - p.global_position.x, 0, spot.z - p.global_position.z)
	if to.length() < 0.15:
		return 1
	_stuck_t += _delta
	if _stuck_t > 0.8:
		var moved: float = p.global_position.distance_to(_stuck_from)
		_stuck_from = p.global_position
		_stuck_t = 0.0
		if moved < 0.05:
			return 2
	var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * to.normalized()
	p._bot_move = Vector2(local.x, local.z).normalized() * clampf(to.length() * 2.0, 0.3, 1.0)
	return 0


func _settle(game: Node) -> void:
	var id := int(_hide_decoy.get_meta("prop_id"))
	if p.current_form() != id:
		if _hide_decoy.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE:
			p.become(id, _hide_yaw)
		else: # out of time far from it: be the nearest decoy instead of the spawn crate
			var near: Node3D = game.nearest_decoy(p.global_position)
			if near and near.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE:
				_hide_decoy = near
				_hide_yaw = near.global_rotation.y
				p.become(int(near.get_meta("prop_id")), _hide_yaw)
	p.model.rotation.y = _hide_yaw
	p.rotation_locked = true
	p.head.rotation.y = _hide_yaw + PI + _rng.randf_range(-0.8, 0.8) # "look" back into the room
	p.freezing = true
	_settled = true
	_goal = Vector3.INF
	print("[PH] %s: bot hid as %s (%.1f m from its decoy, %.2f m off its spot, %.0f s left, %s)" % [Net.local_name,
		PropLibrary.prop_name(p.current_form()), p.global_position.distance_to(_hide_decoy.global_position),
		p.global_position.distance_to(_hide_spot) if _hide_spot != Vector3.INF else -1.0, _phase_time(),
		_room_of(p.global_position)])


## Choose a decoy to blend in with and a free spot in line with it. `away` (a hunter) pushes the
## choice away from it; during the hunt the bot prefers rooms the hunters already searched.
func _pick_hide_spot(game: Node, away: Vector3) -> void:
	if _nav_region == null or Time.get_ticks_msec() < _nav_ready_ms:
		return # paths cannot be checked yet
	_arrive_fails = 0
	if _decoys.is_empty():
		_decoys = game.get_tree().get_nodes_in_group("decoy")
		if _decoys.is_empty():
			return
	var hunting: bool = game.phase == PH.Phase.HUNTING
	var reach := 6.0 * maxf(float(game.time_left) - 2.0, 3.0) * 0.7 if not hunting else 30.0
	var hunters := _hunters_known(20000)
	var taken := {}
	for q in game.all_players(): # don't pile up on another prop's spot
		if q != p and q.alive and q.team == PH.Team.PROP:
			taken[Vector2i(roundi(q.global_position.x / 4.0), roundi(q.global_position.z / 4.0))] = true
	var now := Time.get_ticks_msec()
	var scored: Array = []
	for i in 140:
		var d: Node3D = _decoys[_rng.randi() % _decoys.size()]
		var id := int(d.get_meta("prop_id"))
		var sz := PropLibrary.size(id)
		if sz.y > 2.0 or maxf(sz.x, sz.z) > 2.2 or sz.y < 0.12: # giant ones are slow, flat ones show
			continue
		var dist: float = d.global_position.distance_to(p.global_position)
		if dist > reach:
			continue
		var same := 0
		var crowd := 0
		for o: Node3D in _near_decoys(d.global_position):
			var od := o.global_position.distance_to(d.global_position)
			if o != d and od < 6.0:
				crowd += 1
				if int(o.get_meta("prop_id")) == id:
					same += 1
		var s := minf(same, 4) * 1.3 + minf(crowd, 12) * 0.12 + _rng.randf() * 2.0
		s -= _oddness(d, id) * 2.0 # a spot by an odd-looking decoy gets tested
		for h: Vector3 in hunters:
			var hd := d.global_position.distance_to(h)
			s += minf(hd, 20.0) * (0.15 if hunting else 0.1)
			if hunting and hd < 8.0:
				s -= 6.0
		if away != Vector3.INF:
			if d.global_position.distance_to(away) < 9.0:
				continue
			s += minf(d.global_position.distance_to(away), 22.0) * 0.3
		if hunting: # a room the hunters searched a while ago is the safest place to be
			var rn: String = _decoy_room.get(d.get_instance_id(), "")
			if _hunter_rooms.has(rn) and now - int(_hunter_rooms[rn]) > 6000:
				s += 3.0
			s -= dist * 0.08
		if taken.has(Vector2i(roundi(d.global_position.x / 4.0), roundi(d.global_position.z / 4.0))):
			s -= 6.0
		scored.append([s, d])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for e: Array in scored.slice(0, 16):
		var d: Node3D = e[1]
		var spot := _spot_beside(d)
		if spot == Vector3.INF:
			continue
		var plen := _path_length(spot)
		if plen < 0.0 or (not hunting and plen > reach):
			continue
		_hide_decoy = d
		_hide_spot = spot
		_hide_yaw = d.global_rotation.y + deg_to_rad(_rng.randf_range(-3.0, 3.0))
		_settled = false
		_set_goal(spot)
		return
	# no clean spot that can be reached: hide right here as the nearest decoy in reach
	var near: Node3D = game.nearest_decoy(p.global_position)
	if near and near.global_position.distance_to(p.global_position) <= PH.DISGUISE_RANGE:
		print("[PH] %s: bot found no spot it can reach, hides where it is" % Net.local_name)
		_hide_decoy = near
		_hide_yaw = near.global_rotation.y
		_hide_spot = p.global_position
		_settled = false
		_goal = Vector3.INF


## A free spot in line with decoy `d`: beside it (same facing), or in a second row behind/in
## front, on the same floor, nothing in the way. Prefers spots backed by a wall. INF if none.
func _spot_beside(d: Node3D) -> Vector3:
	var id := int(d.get_meta("prop_id"))
	var sz := PropLibrary.size(id)
	var b := Basis(Vector3.UP, d.global_rotation.y)
	var side := b.x
	var back := b.z
	var cands: Array[Vector3] = []
	for gap: float in [0.1, 0.3]:
		for sgn: float in [1.0, -1.0]:
			cands.append(d.global_position + side * sgn * (sz.x + gap))
	for sgn: float in [1.0, -1.0]:
		cands.append(d.global_position + back * sgn * (sz.z + 0.15))
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(sz.x, maxf(sz.y - 0.1, 0.1), sz.z) * 0.96
	var qs := PhysicsShapeQueryParameters3D.new()
	qs.shape = box
	qs.collision_mask = PH.LAYER_WORLD
	var best := Vector3.INF
	var best_s := -INF
	for c: Vector3 in cands:
		qs.transform = Transform3D(b, c + Vector3.UP * (sz.y * 0.5 + 0.06))
		if not space.intersect_shape(qs, 1).is_empty():
			continue
		var rq := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.3, c + Vector3.DOWN * 0.3, PH.LAYER_WORLD)
		var hit := space.intersect_ray(rq)
		if hit.is_empty() or absf(float(hit["position"].y) - d.global_position.y) > 0.15:
			continue
		var near := NavigationServer3D.map_get_closest_point(_nav_map(), c)
		if Vector2(near.x - c.x, near.z - c.z).length() > 1.0 or absf(near.y - c.y) > 0.35:
			continue # off the walkable floor (on a shelf, a crate, a table)
		# the last step off the navmesh must be clear for a body this size
		var sq := PhysicsShapeQueryParameters3D.new()
		var sb := BoxShape3D.new()
		sb.size = Vector3(minf(sz.x, 0.5), 0.2, minf(sz.z, 0.5))
		sq.shape = sb
		sq.collision_mask = PH.LAYER_WORLD
		sq.transform = Transform3D(Basis.IDENTITY, Vector3(near.x, c.y + 0.35, near.z))
		sq.motion = Vector3(c.x - near.x, 0, c.z - near.z)
		var frac := space.cast_motion(sq)
		if frac.size() == 2 and frac[0] < 0.97:
			continue
		var s := _rng.randf() * 0.5
		# backed by something (a wall behind, like the decoys)
		var wq := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.3, c + Vector3.UP * 0.3 + back * (sz.z * 0.5 + 0.5), PH.LAYER_WORLD)
		if not space.intersect_ray(wq).is_empty():
			s += 1.0
		if s > best_s:
			best_s = s
			best = c
	return best


## A full navmesh path from the bot to `to`, or an empty one. The navmesh point closest to the bot
## can be on an island (the top of a crate or a desk it stands on or beside, off the mesh by a wall):
## then the path starts from a floor point next to it instead, which the bot walks to first.
func _plan(to: Vector3) -> PackedVector3Array:
	var nm := _nav_map()
	var end := NavigationServer3D.map_get_closest_point(nm, to)
	var pos: Vector3 = p.global_position
	var path := NavigationServer3D.map_get_path(nm, pos, end, true)
	if not path.is_empty() and path[path.size() - 1].distance_to(end) < 0.6:
		return path
	var best := PackedVector3Array()
	var best_d := INF
	for i in 12:
		var a := TAU * i / 12.0
		for r: float in [0.9, 1.8]:
			var probe := pos + Vector3(cos(a) * r, -0.4, sin(a) * r)
			var st := NavigationServer3D.map_get_closest_point(nm, probe)
			# a level line at our own height: from a counter top the floor is reached by stepping off
			var lvl := maxf(st.y, pos.y) + 0.4
			if st.distance_to(pos) > 2.6 or not _clear(pos + Vector3.UP * 0.4, Vector3(st.x, lvl, st.z), [p.get_rid()]):
				continue
			var alt := NavigationServer3D.map_get_path(nm, st, end, true)
			if alt.is_empty() or alt[alt.size() - 1].distance_to(end) > 0.6:
				continue
			var d := st.distance_to(pos) + absf(st.y - pos.y) * 2.0
			if d < best_d:
				best_d = d
				best = alt
	return best


## Navmesh path length to `to`, -1 when unreachable.
func _path_length(to: Vector3) -> float:
	if _nav_region == null or Time.get_ticks_msec() < _nav_ready_ms:
		return p.global_position.distance_to(to)
	var path := _plan(to)
	if path.is_empty():
		return -1.0 # no path, or only part of the way
	var l := 0.0
	for i in range(1, path.size()):
		l += path[i - 1].distance_to(path[i])
	return l


## Where the hunters are, as far as this prop can tell: in view (the prop camera looks all round)
## or footsteps nearby. Nothing else may use a hunter's position while hiding.
func _note_hunters(game: Node) -> void:
	var now := Time.get_ticks_msec()
	var me: Vector3 = p.global_position + Vector3.UP * 0.4
	for q in game.all_players():
		if q.team != PH.Team.HUNTER or not q.alive:
			_known_hunters.erase(q.get_instance_id())
			continue
		var d: float = q.global_position.distance_to(me)
		var heard: bool = d < 11.0 and _remote_vel(q).length() > 1.0
		if heard or (d < 40.0 and _clear(me, q.global_position + Vector3.UP * 1.2, [q.get_rid(), p.get_rid()])):
			_known_hunters[q.get_instance_id()] = [q.global_position, now]
			_hunter_rooms[_room_of(q.global_position)] = now


## Last known hunter positions no older than `max_age` ms.
func _hunters_known(max_age: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var now := Time.get_ticks_msec()
	for k: int in _known_hunters:
		if now - int(_known_hunters[k][1]) <= max_age:
			out.append(_known_hunters[k][0])
	return out


## Props keep an eye on the hunters: who is looking at us, which rooms they have searched and
## whether they are shooting objects right beside us.
func _watch_hunters(game: Node, dt: float) -> void:
	var now := Time.get_ticks_msec()
	var me: Vector3 = p.global_position + Vector3.UP * 0.4
	var staring := false
	for q in game.all_players():
		if q.team != PH.Team.HUNTER or not q.alive:
			continue
		var eye: Vector3 = q.camera.global_position
		var fwd: Vector3 = -q.camera.global_transform.basis.z
		var d: float = eye.distance_to(me)
		var to: Vector3 = (me - eye).normalized()
		var los := _clear(eye, me, [q.get_rid(), p.get_rid()])
		if los and ((d < 2.8) or (d < 9.0 and fwd.dot(to) > 0.975)):
			staring = true
		# a hunter aiming at things right beside us is testing this spot
		if los and d < 16.0 and fwd.dot(to) > 0.93:
			var iid: int = q.get_instance_id()
			if _hunter_last.has(iid):
				var lf: Vector3 = _hunter_last[iid][1]
				if lf.dot(fwd) < 0.995: # the aim moved onto something near us
					_hunter_tests.append([me, now])
			_hunter_last[iid] = [eye, fwd]
	_hunter_tests = _hunter_tests.filter(func(e: Array) -> bool: return now - int(e[1]) < 6000)
	_watch_t = _watch_t + dt if staring else maxf(_watch_t - dt * 2.0, 0.0)


func _tests_near(r: float) -> int:
	var n := 0
	for e: Array in _hunter_tests:
		if (e[0] as Vector3).distance_to(p.global_position) < r:
			n += 1
	return n


## Taunt for points when no hunter can see us and they are not close; bigger the further they are.
## Throw the voice to a fake prop away from us while a hunter is around; once found, rattle and flicker
## things near the hunters now and then.
func _mischief(delta: float, game: Node) -> void:
	_mischief_t -= delta
	if _mischief_t > 0.0 or p.armed:
		return
	_mischief_t = _rng.randf_range(5.0, 11.0)
	var near: Node3D = null
	var near_d := 26.0
	for q in game.all_players():
		if q.team == PH.Team.HUNTER and q.alive and q.global_position.distance_to(p.global_position) < near_d:
			near = q
			near_d = q.global_position.distance_to(p.global_position)
	if near == null or _rng.randf() > 0.35 + 0.15 * skill:
		return
	var all := game.get_tree().get_nodes_in_group("decoy")
	for i in 24:
		if all.is_empty():
			return
		var d: Node3D = all[_rng.randi() % all.size()]
		var to_hunter := d.global_position.distance_to(near.global_position)
		if to_hunter < 4.0 or to_hunter > 16.0:
			continue
		if not p.alive:
			if game.mischief.bot_haunt(p, d, Mischief.RATTLE if _rng.randf() < 0.65 else Mischief.LAMP):
				return
		elif d.global_position.distance_to(p.global_position) > 9.0:
			if game.mischief.bot_throw(p, d):
				return


func _maybe_taunt(delta: float, game: Node) -> void:
	_taunt_t -= delta
	if _taunt_t > 0.0 or p.taunt_cooldown_left() > 0.0:
		return
	_taunt_t = _rng.randf_range(4.0, 8.0)
	var nearest := INF
	var seen := false
	for hp: Vector3 in _hunters_known(15000):
		nearest = minf(nearest, hp.distance_to(p.global_position))
	for q in game.all_players():
		if q.team == PH.Team.HUNTER and q.alive:
			if _clear(q.camera.global_position, p.global_position + Vector3.UP * 0.4, [q.get_rid(), p.get_rid()]):
				seen = true
	if seen or nearest < 11.0 or game.time_left < 10.0:
		return
	if _rng.randf() > float(PH.BOT_TAUNT_CHANCE[skill]) * 0.6:
		return
	# no idea where they are: the middle one, not the loudest
	var tier := 1 if nearest == INF else (2 if nearest > 28.0 else (1 if nearest > 18.0 else 0))
	_taunt_t = _rng.randf_range(18.0, 32.0)
	p._try_taunt(tier)


## Last Stand: play it like a sniper. Hold a spot with a view, react, scope in, hold breath (Shift)
## when lined up, shoot, then step back into cover while the bolt cycles. Keep the hunter at
## range (back off when it gets close); if it stays out of view, move to a spot that looks over
## where it is heading (it can be heard).
func _fight_back(delta: float, game: Node) -> void:
	var h := _sniper_mark(game)
	if h == null:
		return
	if h != _ls_mark: # a different hunter: react to it anew
		_ls_mark = h
		_ls_seen_t = 0.0
	var hp_now: Vector3 = h.global_position
	_ls_h_vel = _remote_vel(h)
	var aim_at: Vector3 = hp_now + Vector3.UP * 1.25 + _ls_h_vel * (0.1 * skill) # better players lead a little
	var dist: float = hp_now.distance_to(p.global_position)
	# eyes look forward: a hunter off to the side or behind is only seen once the bot turns to it
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	var in_cone := fwd.dot((aim_at - p.camera.global_position).normalized()) > 0.57 or dist < 3.0
	var sees := in_cone and _can_see(aim_at, h)
	var heard := dist < 15.0 * (0.8 + 0.2 * skill)
	if sees or heard:
		_ls_known = hp_now
	_ls_peek_t -= delta
	_ls_seen_t = _ls_seen_t + delta if sees else 0.0
	_ls_unseen_t = 0.0 if sees else _ls_unseen_t + delta
	if _ls_peek_t > 0.0 and _ls_cover != Vector3.INF: # just fired: back into cover while the bolt cycles
		_set_goal(_ls_cover)
		if _follow(delta, game, true):
			_ls_cover = Vector3.INF
		if _ls_known != Vector3.INF:
			_look_toward(_ls_known, delta)
		return
	if sees:
		_goal = Vector3.INF
		zoom = dist > 9.0
		_aim(aim_at, delta, float(PH.BOT_AIM_SPEED[skill]) * (0.8 if zoom else 1.0))
		_aim_off = _aim_off.lerp(Vector2.ZERO, 1.0 - exp(-delta * 2.0))
		var err := _aim_error(aim_at)
		var tol := 0.012 + 0.008 * (2 - skill)
		sprint = zoom and skill >= 1 and err < tol * 3.0 # hold breath once nearly lined up
		shoot = _ls_seen_t > float(SNIPER_REACT[skill]) and err < tol and p.ammo > 0 and p._fire_cd <= 0.0
		if shoot:
			_ls_peek_t = 1.2
			_ls_cover = _cover_from(h)
			var spread := float(PH.BOT_AIM_SPREAD[skill]) * 0.5
			_aim_off = Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread) * 0.6)
		elif dist < 8.0: # too close for a rifle: back off while lining up
			var away: Vector3 = (p.global_position - hp_now)
			var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * Vector3(away.x, 0, away.z).normalized()
			p._bot_move = Vector2(local.x, local.z).normalized()
		return
	if heard: # footsteps: turn to them
		_look_toward(hp_now, delta)
	elif _ls_known != Vector3.INF: # watch where it was last seen or heard, with small glances
		_look_toward(_ls_known + Vector3(sin(_ls_unseen_t * 0.7) * 4.0, 0, cos(_ls_unseen_t * 0.5) * 4.0), delta)
	else:
		p.head.rotation.y += delta * 0.6
	if _ls_unseen_t > 4.0 and _goal == Vector3.INF and _ls_known != Vector3.INF:
		var spot := _overwatch(_ls_known)
		if spot != Vector3.INF:
			_set_goal(spot)
		_ls_unseen_t = 0.0
	if _goal != Vector3.INF:
		_follow(delta, game, true)


## The hunter the sniper deals with: the nearest one in its view, else simply the nearest.
func _sniper_mark(game: Node) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var eye: Vector3 = p.camera.global_position
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	for q in game.all_players():
		if q.team != PH.Team.HUNTER or not q.alive:
			continue
		var at: Vector3 = q.global_position + Vector3.UP * 1.25
		var d: float = eye.distance_to(at)
		if d < best_d and (d < 3.0 or fwd.dot((at - eye).normalized()) > 0.57) and _can_see(at, q):
			best_d = d
			best = q
	return best if best else _closest_hunter(game)


func _look_toward(at: Vector3, delta: float) -> void:
	var d: Vector3 = at - p.global_position
	p.head.rotation.y = lerp_angle(p.head.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 5.0))
	p.head.rotation.x = lerpf(p.head.rotation.x, 0.0, 1.0 - exp(-delta * 3.0))


## A reachable navmesh point 10-24 m from the hunter with a clear line to it (sniper position).
func _overwatch(hunter_pos: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_s := INF
	for i in 16:
		var a := _rng.randf() * TAU
		var c := hunter_pos + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(10.0, 24.0)
		c = NavigationServer3D.map_get_closest_point(_nav_map(), c)
		var hd := c.distance_to(hunter_pos)
		if hd < 9.0 or not _clear(c + Vector3.UP * 1.5, hunter_pos + Vector3.UP * 1.2, [p.get_rid()]):
			continue
		var s := c.distance_to(p.global_position) + absf(hd - 16.0) * 0.5
		if s < best_s and _path_length(c) >= 0.0:
			best_s = s
			best = c
	return best


## A nearby navmesh point the hunter cannot see.
func _cover_from(h: Node3D) -> Vector3:
	var eye: Vector3 = h.camera.global_position
	for i in 10:
		var a := _rng.randf() * TAU
		var c: Vector3 = p.global_position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.5, 4.0)
		c = NavigationServer3D.map_get_closest_point(_nav_map(), c)
		if not _clear(eye, c + Vector3.UP * 1.0, [h.get_rid(), p.get_rid()]):
			return c
	return Vector3.INF


func _closest_hunter(game: Node) -> Node3D:
	return game.nearest_living(p.global_position, PH.Team.HUNTER)


# ---------------------------------------------------------------- hunters

func _think_hunter(delta: float, game: Node) -> void:
	if game.phase != PH.Phase.HUNTING:
		return
	_grenade_cd = maxf(_grenade_cd - delta, 0.0)
	_burst_rest = maxf(_burst_rest - delta, 0.0)
	if not p.reloading and p.ak_ammo <= 0 and p.weapon == 0:
		p._request_reload()
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = 0.15
		_perceive(game, 0.15)
		_listen(game)
	if _target != null and (not is_instance_valid(_target) or (_target.has_method("current_form") and not _target.alive)):
		_target = null
	if _target == null:
		_pick_test_target(game)
	if _target != null:
		_engage(delta, game)
		return
	if p.weapon != 0:
		p._select_weapon(0)
	if not p.reloading and p.ak_ammo < PH.AK_MAG * 0.5:
		p._request_reload() # reload between rooms, not in a fight
	if _sweep_t > 0.0: # standing in a room, looking it over
		_sweep_t -= delta
		p.head.rotation.y = lerp_angle(p.head.rotation.y, _sweep_yaw, 1.0 - exp(-delta * (4.5 if skill == 2 else 3.0)))
		p.head.rotation.x = lerpf(p.head.rotation.x, -0.2, 1.0 - exp(-delta * 3.0))
		if absf(angle_difference(p.head.rotation.y, _sweep_yaw)) < 0.2:
			_sweep_yaw += deg_to_rad(_rng.randf_range(70.0, 110.0))
		return
	var arrived := _follow(delta, game)
	if _goal != Vector3.INF and not arrived: # walking: glance side to side so the eyes cover the room
		sprint = skill == 2 and p.global_position.distance_to(_goal) > 8.0 # runs between rooms, walks in
		_scan_phase += delta * 1.7
		p.head.rotation.y += sin(_scan_phase) * 0.9 * delta * 1.7
		return
	# arrived somewhere (or the goal could not be reached: then no look-around there)
	_unreach_run = _unreach_run + 1 if _unreachable else 0
	if _unreach_run >= 4: # nothing can be reached from here (up on furniture?): step off somewhere
		_unreach_run = 0
		var wa := _rng.randf() * TAU
		_wiggle_dir = Vector3(cos(wa), 0, sin(wa))
		_wiggle_t = 0.8
		_goal = p.global_position + _wiggle_dir * 3.0
		print("[PH] %s: bot cannot path from %s, steps off" % [Net.local_name, str(p.global_position.snapped(Vector3(0.1, 0.1, 0.1)))])
		return
	if _investigate != Vector3.INF:
		_investigate = Vector3.INF
		if not _unreachable:
			_start_sweep(2.5)
			if p.scanner_uses > 0 and _rng.randf() < 0.35 + 0.15 * skill:
				_use_scanner()
		return
	if not _swept and not _unreachable and _room != "":
		_swept = true
		_start_sweep(1.6 if skill == 0 else 2.2)
		return
	_swept = false
	if _room != "" and not _room_points.is_empty():
		_set_goal(_room_points.pop_back())
		return
	if _room != "":
		_finish_room(game)
	_pick_room(game)


func _start_sweep(t: float) -> void:
	_sweep_t = t
	_sweep_yaw = p.head.rotation.y + deg_to_rad(_rng.randf_range(60.0, 120.0) * (1.0 if _rng.randf() < 0.5 else -1.0))


func _finish_room(game: Node) -> void:
	_searched[_room] = Time.get_ticks_msec()
	_stats["rooms"] += 1
	# a busy room with nothing found yet: scanner (if spare) before leaving
	if _rooms.has(_room) and (_rooms[_room]["decoys"] as Array).size() > 12 and p.scanner_uses > 0 \
			and _rng.randf() < 0.25 + 0.15 * skill and game.time_left < 150.0:
		_use_scanner()
	_room = ""
	_tests_here = 0


## Next room: unsearched (or longest ago) and busy, near, not where another hunter is; recent sounds
## pull the choice their way.
func _pick_room(game: Node) -> void:
	if _rooms.is_empty():
		return
	var now := Time.get_ticks_msec()
	var others: Array[String] = []
	for q in game.all_players():
		if q != p and q.alive and q.team == PH.Team.HUNTER:
			others.append(_room_of(q.global_position))
	var here := _room_of(p.global_position)
	var best := ""
	var best_s := -INF
	for rn: String in _rooms:
		var r: Dictionary = _rooms[rn]
		var n := (r["decoys"] as Array).size()
		if n == 0:
			continue
		var age := float(now - int(_searched.get(rn, now - 600000))) / 1000.0
		if age < 25.0:
			continue
		var dist: float = (r["center"] as Vector3).distance_to(p.global_position)
		var s := minf(age, 120.0) * 0.05 + sqrt(float(n)) * 0.6 - dist * 0.06 + _rng.randf() * 0.8
		if rn in others:
			s -= 3.0
		if rn == here:
			s += 0.5
		if s > best_s:
			best_s = s
			best = rn
	if best == "":
		_searched.clear()
		return
	_room = best
	var pts: Array = (_rooms[best]["pts"] as Array).duplicate()
	pts.shuffle()
	var stops := clampi(pts.size() / 10, 1, 3)
	_room_points.clear()
	for i in stops:
		_room_points.append(pts[i])
	_set_goal(_rooms[best]["center"])
	_tests_here = 0


## Look at every object in view (decoys and disguised players alike) and build suspicion from
## what a person could notice. Also remember bare floor, for "that wasn't there before".
func _perceive(game: Node, dt: float) -> void:
	var eye: Vector3 = p.camera.global_position
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	var flat_fwd := Vector3(fwd.x, 0, fwd.z).normalized()
	var now := Time.get_ticks_msec()
	var mult := float(PH.BOT_SEE_MULT[skill])
	# Last Stand: the sniper is a person now, not a prop; a sniper shot shows where it came from
	if game.last_stand_id != 0:
		var sn: Node = game.get_player(int(game.last_stand_id))
		if sn and sn.alive and sn.armed:
			if _sniper_ammo >= 0 and int(sn.ammo) < _sniper_ammo and (_target != sn):
				_investigate = sn.global_position
				_investigate_why = "sniper shot"
				_set_goal(_investigate)
			_sniper_ammo = int(sn.ammo)
			var to_sn: Vector3 = sn.global_position + Vector3.UP * 1.2 - eye
			var in_view: bool = to_sn.length() < 3.0 or flat_fwd.dot(Vector3(to_sn.x, 0, to_sn.z).normalized()) > 0.5
			if _target != sn and in_view and to_sn.length() < 45.0 and _can_see(eye + to_sn, sn):
				_start_target(sn, "sniper")
				_target_confirmed = true
	# scanner: the glow shows where the props in range are
	if game.scan_log.size() > _scans_seen:
		for id in game.scan_log[game.scan_log.size() - 1]:
			var q: Node = game.get_player(int(id))
			if q and q.alive:
				_bump(q, 0.6)
				if _target == null:
					_investigate = q.global_position
					_investigate_why = "scanner"
					_set_goal(q.global_position)
		_scans_seen = game.scan_log.size()
	var cands: Array = []
	for q in game.all_players():
		if q.team == PH.Team.PROP and q.alive:
			cands.append(q)
	for dd: Node3D in _decoys:
		if is_instance_valid(dd) and not _checked.has(dd.get_instance_id()):
			cands.append(dd)
	for cl: Node in game.get_tree().get_nodes_in_group("clone"): # dropped during the round, so not in _decoys
		if not _checked.has(cl.get_instance_id()):
			cands.append(cl)
	cands.shuffle() # players get no priority: everything in view competes for the same glances
	var rays := 0
	var max_rays := 45 + 15 * skill
	for obj: Node3D in cands:
		var pos := obj.global_position
		var to := pos + Vector3.UP * 0.35 - eye
		var d := to.length()
		if d > 26.0:
			continue
		var flat := Vector3(to.x, 0, to.z).normalized()
		if flat_fwd.dot(flat) < 0.5 and d > 2.0:
			continue
		var is_player := obj.has_method("current_form")
		var iid := obj.get_instance_id()
		var moved := 0.0
		if is_player:
			if _last_pos.has(iid):
				moved = (pos - (_last_pos[iid] as Vector3)).length() / dt
			_last_pos[iid] = pos
		else:
			if obj.has_node("SprayTag"): # a teammate already shot it: furniture
				_checked[iid] = true
				continue
		if rays >= max_rays and moved < 0.4:
			continue
		rays += 1
		if not _can_see(pos + Vector3.UP * 0.35, obj):
			continue
		var o: Dictionary = _obs.get(iid, {})
		if o.is_empty():
			o = {"susp": 0.0, "look": 0.0, "odd": 0.0, "seen": 0, "pos": pos, "still_ms": now}
			_obs[iid] = o
		var id: int = obj.current_form() if is_player else int(obj.get_meta("prop_id"))
		var dist_f := clampf(1.25 - d / 14.0, 0.15, 1.0)
		# how odd it looks is a level, not a pile: staring longer only makes the read surer
		o["look"] = minf(float(o["look"]) + dt * dist_f * mult, 1.5)
		o["odd"] = _oddness(obj, id) * 0.45 * minf(float(o["look"]), 1.0)
		var rate := 0.0
		if moved > 0.4: # something moving: anyone notices that
			rate += 3.0 * clampf(1.4 - d / 22.0, 0.3, 1.0)
		elif int(o["seen"]) > 0 and (o["pos"] as Vector3).distance_to(pos) > 1.2:
			rate += 4.0 * (0.5 + 0.25 * skill) # memory: it is not where it stood when we last saw it
		elif int(o["seen"]) == 0 and _empty.get(_cell(pos), 0) > 0:
			rate += 4.0 * (0.4 + 0.3 * skill) # memory: it stands where we saw bare floor this hunt
		if rate > 0.0:
			_checked.erase(iid) # furniture does not move: whatever it was, look again
		o["susp"] = float(o["susp"]) + rate * mult * dt
		o["seen"] = now
		o["pos"] = pos
		if _score(o) >= 1.0 and _target == null:
			_stats["noticed"] += 1
			_start_target(obj, "noticed")
	_note_empty_floor(game, eye, fwd)


func _score(o: Dictionary) -> float:
	return float(o["susp"]) + float(o.get("odd", 0.0))


func _bump(obj: Node, amount: float) -> void:
	var iid := obj.get_instance_id()
	var o: Dictionary = _obs.get(iid, {"susp": 0.0, "look": 0.0, "odd": 0.0, "seen": 0, "pos": (obj as Node3D).global_position, "still_ms": 0})
	o["susp"] = float(o["susp"]) + amount
	_obs[iid] = o


## Sample a few floor points in view; the ones with nothing on them are remembered as bare.
func _note_empty_floor(game: Node, eye: Vector3, fwd: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var now := Time.get_ticks_msec()
	for i in 6 + 3 * skill:
		var dir := (fwd + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.35, 0.05), _rng.randf_range(-0.6, 0.6))).normalized()
		var rq := PhysicsRayQueryParameters3D.create(eye, eye + dir * 16.0, PH.LAYER_WORLD, [p.get_rid()])
		var hit := space.intersect_ray(rq)
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		var c: Object = hit["collider"]
		if n.y < 0.8 or (c is Node and ((c as Node).is_in_group("decoy") or (c as Node).has_method("current_form"))):
			continue
		var at: Vector3 = hit["position"]
		if _near_objects(at, 1.5).is_empty(): # (wider than a cell, so a neighbour never makes it look taken)
			_empty[_cell(at)] = now


func _cell(v: Vector3) -> Vector3i:
	return Vector3i(floori(v.x), roundi(v.y), floori(v.z))


## Taunts are heard from anywhere (louder ones point the way better); footsteps of a moving prop
## within ~11 m, less through walls.
func _listen(game: Node) -> void:
	if game.taunt_log.size() > _taunts_seen:
		var t: Array = game.taunt_log[game.taunt_log.size() - 1]
		_taunts_seen = game.taunt_log.size()
		var tp: Vector3 = t[0]
		var d: float = tp.distance_to(p.global_position)
		if d < 40.0 and _target == null:
			var err := d * (0.12 if _clear(p.camera.global_position, tp + Vector3.UP * 0.4, [p.get_rid()]) else 0.2) / (1.0 + skill * 0.5)
			_investigate = tp + Vector3(_rng.randf_range(-err, err), 0, _rng.randf_range(-err, err))
			_investigate_why = "taunt"
			_set_goal(_investigate)
			_stats["heard"] += 1
			for o: Node3D in _near_objects(tp, 3.0 + err): # whatever stands there is now suspect
				_bump(o, 0.3)
	if _target != null or _investigate != Vector3.INF:
		return
	for q in game.all_players():
		if q.team != PH.Team.PROP or not q.alive or q.freezing:
			continue
		var iid: int = q.get_instance_id()
		if not _last_pos.has(iid):
			continue
		var v := _remote_vel(q) # (a remote body's own velocity stays zero: it is moved by updates)
		if Vector2(v.x, v.z).length() < 1.0:
			continue
		var d: float = q.global_position.distance_to(p.global_position)
		var walls := 0 if _clear(p.camera.global_position, q.global_position + Vector3.UP * 0.4, [p.get_rid(), q.get_rid()]) else 1
		if d < 11.0 / (1.0 + walls * 1.2) * (0.8 + 0.2 * skill):
			var err := d * 0.25
			_investigate = q.global_position + Vector3(_rng.randf_range(-err, err), 0, _rng.randf_range(-err, err))
			_investigate_why = "footsteps"
			_set_goal(_investigate)
			_stats["heard"] += 1
			return


func _near_objects(at: Vector3, r: float) -> Array:
	var out: Array = []
	for dd: Node3D in (_near_decoys(at) if r <= 6.0 else _decoys):
		if is_instance_valid(dd) and dd.global_position.distance_to(at) < r:
			out.append(dd)
	for q in p._game().all_players():
		if q.team == PH.Team.PROP and q.alive and q.global_position.distance_to(at) < r:
			out.append(q)
	return out


## Nothing stands out: test-shoot the most suspicious thing in view, if health and time allow.
## Low health saves bullets; the last minute is for guesses.
func _pick_test_target(game: Node) -> void:
	var floor_hp := 55.0 - 10.0 * skill
	if game.time_left < 60.0:
		floor_hp -= 15.0
	if game.time_left < 25.0:
		floor_hp -= 15.0
	if p.health < floor_hp or _sweep_t <= 0.0 and _goal != Vector3.INF:
		return # test only while looking a room over (or standing)
	var limit := 3 + skill + (3 if game.time_left < 60.0 else 0)
	if _tests_here >= limit:
		return
	var best: Node3D = null
	var best_s := 0.3 - (0.12 if game.time_left < 60.0 else 0.0)
	var now := Time.get_ticks_msec()
	for iid: int in _obs:
		var o: Dictionary = _obs[iid]
		if now - int(o["seen"]) > 400 or _checked.has(iid):
			continue
		var obj := instance_from_id(iid) as Node3D
		if obj == null or not is_instance_valid(obj):
			continue
		var d: float = obj.global_position.distance_to(p.global_position)
		if d > 14.0:
			continue
		var s := _score(o) - d * 0.01
		if s > best_s:
			best_s = s
			best = obj
	if best:
		_tests_here += 1
		_stats["tests"] += 1
		_start_target(best, "test")


func _start_target(t: Node3D, why: String) -> void:
	_target = t
	_target_confirmed = false
	_target_hp = float(t.health) if t.has_method("current_form") else -1.0
	print("[PH] %s: bot targets %s at %.1f m (%s)" % [Net.local_name, ("prop " + str(t.display_name)) if t.has_method("current_form") else "a decoy",
		t.global_position.distance_to(p.global_position), why])
	_target_shots = 0
	_target_t = 0.0
	_target_seen_ms = Time.get_ticks_msec()
	_target_last = t.global_position
	_target_vel = Vector3.ZERO
	_burst = 0
	var spread := float(PH.BOT_AIM_SPREAD[skill])
	_aim_off = Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread) * 0.67)


func _engage(delta: float, game: Node) -> void:
	var is_prop := _target.has_method("current_form")
	_target_t += delta
	if _target_t > (8.0 if _target_confirmed else 3.0) and not (is_prop and _target.armed):
		_drop_target("timed out")
		return
	var id: int = _target.current_form() if is_prop else int(_target.get_meta("prop_id"))
	var sz := PropLibrary.size(maxi(id, 0))
	var base: Vector3 = _target.global_position
	if is_prop: # it shows it is a player: it bleeds (health drops) or it moves
		if float(_target.health) < _target_hp - 0.5 or _target_vel.length() > 0.8:
			if not _target_confirmed:
				_stats["found_tests"] += 1
			_target_confirmed = true
		_target_hp = float(_target.health)
	var sniper: bool = is_prop and _target.armed
	var aim_at := base + Vector3.UP * (1.2 if sniper else clampf(sz.y * 0.5, 0.12, 1.0))
	var visible := _can_see(aim_at, _target)
	var dist: float = p.global_position.distance_to(base)
	if visible:
		var now := Time.get_ticks_msec()
		_target_vel = _remote_vel(_target) if is_prop else Vector3.ZERO
		_target_seen_ms = now
		_target_last = base
		# weapon: shotgun up close on a known player, AK otherwise
		var want_w: int = p.weapon # shotgun up close on a known player, AK from range (with a gap, no flapping)
		if _target_confirmed and dist < 5.5:
			want_w = 1
		elif dist > 9.0 or not _target_confirmed:
			want_w = 0
		if p.weapon != want_w and not p.reloading:
			p._select_weapon(want_w)
		_aim_off = _aim_off.lerp(Vector2.ZERO, 1.0 - exp(-delta * (1.4 + 0.5 * skill)))
		# lead: where it will be after the shot flies, plus the lag of a smooth aim following it
		var lead: Vector3 = (_target_vel - p.velocity) * ((0.6 + 0.2 * skill) / float(PH.BOT_AIM_SPEED[skill]))
		_aim(aim_at + lead, delta, float(PH.BOT_AIM_SPEED[skill]))
		var err := _aim_error(aim_at + lead)
		var tol := clampf(maxf(sz.x, sz.y) * 0.45 / maxf(dist, 1.0), 0.015, 0.14)
		aim = p.weapon == 0 and dist > 8.0 and _target_vel.length() < 2.0
		var strafing := false
		if p.weapon == 1:
			tol = maxf(tol, 0.07) # the pellets spread 6 degrees: close enough is close enough
		if sniper: # strafe, stop, burst, strafe: never a still target for long, steady when firing
			tol = clampf(0.3 / maxf(dist, 1.0), 0.012, 0.12) if p.weapon == 0 else maxf(0.3 / maxf(dist, 1.0), 0.07)
			strafing = _target_t > 0.9 and fmod(_target_t - 0.9, 1.2) < 0.55 # the first burst at once
			aim = not strafing and dist > 5.0 and p.weapon == 0
		var ready: bool = not p.reloading and (p.ak_ammo > 0 if p.weapon == 0 else true) and _burst_rest <= 0.0 and not strafing
		shoot = err < tol and ready and (_target_confirmed or sniper or _target_shots < 2)
		if shoot and p._fire_cd <= 0.0:
			_target_shots += 1
			_burst += 1
			if _burst >= 5 + 2 * skill and dist > 8.0: # let the recoil settle on long sprays
				_burst = 0
				_burst_rest = 0.25
			if not _target_confirmed and not sniper: # a test round: wait for what it shows
				_burst_rest = 0.35
		elif not _target_confirmed and not sniper and _target_shots > 0:
			# a spray tag = furniture. No tag and no blood = a miss: one more round, then give up on it.
			# (The same for both: the bot must not know which one it is shooting at.)
			if _target.has_node("SprayTag") or (_target_shots >= 2 and _burst_rest <= 0.0):
				_drop_target("")
				return
		if sniper:
			_target_confirmed = true
			if strafing:
				p._bot_move = Vector2(_strafe_sign, -0.3 if dist > 14.0 else 0.0)
			elif _target_t > 0.9 and fmod(_target_t - 0.9, 1.2) > 1.1:
				_strafe_sign = 1.0 if _rng.randf() < 0.5 else -1.0 # the next strafe goes either way
			crouch = not strafing and skill >= 1 and p.weapon == 0
			return
		if _target_confirmed:
			if dist > 10.0 or (dist > 4.0 and _target_vel.length() > 1.5):
				_set_goal(base + _target_vel * 0.5) # close in while firing
				_follow(delta, game, true)
			if _grenade_cd <= 0.0 and p.grenades_left > 0 and dist > 7.0 and dist < 18.0 and p.health > 40.0 \
					and _target_vel.length() < 1.0:
				_throw_at(base) # a prop that holds still (a moving one would be gone before the fuse burns)
	else:
		if not _target_confirmed:
			if Time.get_ticks_msec() - _target_seen_ms > 700: # out of view before it was tested
				_target = null
			return
		if Time.get_ticks_msec() - _target_seen_ms > 5000:
			_investigate = _target_last + _target_vel * 1.5
			_investigate_why = "lost"
			_set_goal(_investigate)
			_target = null
			return
		var gone := Time.get_ticks_msec() - _target_seen_ms
		if is_prop and _target.armed and gone > 800 and gone < 4000 and _grenade_cd <= 0.0 and p.grenades_left > 0:
			var gd := _target_last.distance_to(p.global_position)
			if gd > 6.0 and gd < 15.0:
				_throw_at(_target_last) # flush the sniper out of its cover
		_set_goal(_target_last + _target_vel * 1.2) # chase where it went
		sprint = true
		_follow(delta, game)


## A player's velocity as this client sees it: the remote smoothing's estimate (positions come in
## network-rate steps, so frame-to-frame differences are mostly noise).
func _remote_vel(n: Node) -> Vector3:
	var v: Variant = n.get("_rs_vel")
	return (v as Vector3).limit_length(12.0) if v is Vector3 else Vector3.ZERO


## Done with the current target. Checked objects are not looked at again until they move
## (a prop that was missed can still give itself away by moving or by being somewhere new).
func _drop_target(why: String) -> void:
	var iid := _target.get_instance_id()
	_checked[iid] = true
	_obs.erase(iid)
	if why != "":
		print("[PH] %s: bot gives up on its target (%s)" % [Net.local_name, why])
	_target = null


## Lob a grenade at a spot (pitch from the distance), if the view allows.
func _throw_at(at: Vector3) -> void:
	var d: Vector3 = at - p.camera.global_position
	var flat: float = Vector2(d.x, d.z).length()
	p.head.rotation.y = atan2(-d.x, -d.z)
	p.head.rotation.x = clampf(atan2(d.y, flat) + clampf(flat / 40.0, 0.05, 0.45), -0.3, 0.7)
	p._use_grenade()
	_grenade_cd = 12.0
	_stats["grenades"] += 1
	print("[PH] %s: bot throws a grenade (%.1f m)" % [Net.local_name, flat])


func _use_scanner() -> void:
	p._use_scanner()
	_stats["scans"] += 1


# ---------------------------------------------------------------- aim / sight

func _can_see(at: Vector3, target: Node) -> bool:
	var ex: Array[RID] = [p.get_rid()]
	if target is CollisionObject3D:
		ex.append((target as CollisionObject3D).get_rid())
	return _clear(p.camera.global_position, at, ex)


func _clear(from: Vector3, to: Vector3, exclude: Array) -> bool:
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, PH.LAYER_WORLD)
	var ex: Array[RID] = []
	for r in exclude:
		ex.append(r)
	q.exclude = ex
	return space.intersect_ray(q).is_empty()


## Turn the view to `at` the way a person does: a quick flick that covers most of a big angle
## (at least FLICK rad/s, by skill), then a smooth settle (`speed`) onto the point.
const FLICK := [3.5, 6.0, 9.0]


func _aim(at: Vector3, delta: float, speed: float) -> void:
	var d: Vector3 = at - p.camera.global_position
	var yaw := atan2(-d.x, -d.z) + _aim_off.x
	var pitch := atan2(d.y, Vector2(d.x, d.z).length()) + _aim_off.y
	var k := 1.0 - exp(-delta * speed)
	var dy: float = angle_difference(p.head.rotation.y, yaw)
	var dp: float = pitch - p.head.rotation.x
	var flick := float(FLICK[skill]) * delta
	var step_y := signf(dy) * minf(absf(dy), maxf(absf(dy) * k, flick if absf(dy) > 0.12 else 0.0))
	var step_p := signf(dp) * minf(absf(dp), maxf(absf(dp) * k, flick if absf(dp) > 0.12 else 0.0))
	p.head.rotation.y += step_y
	p.head.rotation.x += step_p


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
	# the player's capsule: radius 0.4 (a fatter agent seals the 0.8-1.0 m gaps people walk through),
	# on whole cells so the bake does not round it
	nm.cell_size = 0.2
	nm.cell_height = 0.1
	nm.agent_radius = 0.4
	nm.agent_height = 1.7
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 46.0
	nm.region_min_size = 4.0
	var t0 := Time.get_ticks_msec()
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, map)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "BotNav"
	_nav_region.navigation_mesh = nm
	map.add_child(_nav_region)
	_nav_ready_ms = Time.get_ticks_msec() + 300
	_path = PackedVector3Array()
	_map_for = null # rooms are re-read for the new map
	print("[PH] %s: bot navmesh %d polygons (%d ms)" % [Net.local_name, nm.get_polygon_count(), Time.get_ticks_msec() - t0])


func _set_goal(to: Vector3) -> void:
	if _goal != Vector3.INF and _goal.distance_to(to) < 1.0 and not _path.is_empty():
		return
	_unreachable = false
	_goal = to
	_path = PackedVector3Array()
	_repath_t = 0.0
	_jump_tries = 0


func _nav_map() -> RID:
	return p.get_world_3d().navigation_map


## Walk along the path to _goal. Returns true on arrival. `strafe` keeps the current aim.
func _follow(delta: float, _game: Node, strafe := false) -> bool:
	if _wiggle_t > 0.0: # blocked: a few steps off to one side before trying the path again
		_wiggle_t -= delta
		var wl: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * _wiggle_dir
		p._bot_move = Vector2(wl.x, wl.z).normalized()
		return false
	if _goal == Vector3.INF:
		return true
	if Time.get_ticks_msec() < _nav_ready_ms or _nav_region == null:
		return false
	_repath_t -= delta
	if _path.is_empty() or _repath_t <= 0.0:
		_repath_t = 2.0
		_path = _plan(_goal)
		_unreachable = _path.is_empty()
		_path_i = 1 if _path.size() > 1 and Vector2(_path[0].x - p.global_position.x, _path[0].z - p.global_position.z).length() < 0.6 else 0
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
		_jump_tries = 0
		return true
	var wp := _path[_path_i]
	var dir := Vector3(wp.x - pos.x, 0, wp.z - pos.z).normalized()
	if not strafe:
		var yaw := atan2(-dir.x, -dir.z)
		p.head.rotation.y = lerp_angle(p.head.rotation.y, yaw, 1.0 - exp(-delta * 6.0))
		p.head.rotation.x = lerpf(p.head.rotation.x, -0.12, 1.0 - exp(-delta * 4.0))
	var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * dir
	p._bot_move = Vector2(local.x, local.z).normalized()
	# stuck? hop, then re-plan, then use the unstuck key
	_stuck_t += delta
	if _stuck_t > 1.0:
		if pos.distance_to(_stuck_from) < 0.35:
			_jump_tries += 1
			_stuck_total += 1
			jump = true
			if _jump_tries == 2 or _jump_tries == 4:
				var wa := _rng.randf() * TAU
				_wiggle_dir = Vector3(cos(wa), 0, sin(wa))
				_wiggle_t = 0.6
				_path = PackedVector3Array()
			elif _jump_tries >= 5:
				print("[PH] %s: bot stuck at %s (goal %s), unstuck key" % [Net.local_name, str(pos.snapped(Vector3(0.1, 0.1, 0.1))),
					str(_goal.snapped(Vector3(0.1, 0.1, 0.1)))])
				p._try_unstuck() # frees a body caught in something; the goal stays, the path is re-planned
				_path = PackedVector3Array()
				_jump_tries = 0
		else:
			_jump_tries = 0
		_stuck_t = 0.0
		_stuck_from = pos
	return false
