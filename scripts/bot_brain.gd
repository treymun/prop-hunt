class_name BotBrain
extends RefCounted
## Practice-bot brain (`--practice-bot`; rewritten for 1.20.0). A practice bot is a headless copy of
## the game that joins like a real player (see BotLauncher), so the server needs nothing special.
## The bot client knows where every player is, but the brain only acts on what a player could
## see or hear:
##
## Hunters
##  - search room by room (MapBuilder rooms, least recently searched first, not the room another
##    hunter is already in), from the spots that see the most of a room, and look at the things in
##    it one after the other, the odd ones longer (1.26.0; before that the view just swung about);
##  - walk up to something strange before they spend a bullet on it, come back to a room they did
##    not trust, and run to a team mate whose shots hit a prop;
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
##    width beside it, against the wall), then freeze; of a few such spots the one that looks least odd;
##  - stay still while a hunter walks past (moving gives you away), also when one comes in while they
##    are on their way; flee when shot, stared at or when shots hit things right next to them - to a
##    room the hunters already searched, zigzagging and hopping while in their sight, leaving a clone
##    once round the corner;
##  - taunt for points when it is safe (the bigger taunt the further the hunters are);
##  - in the Last Stand, run to a place with a long view during the head start, then fight from cover: peek,
##    scope, shoot, duck back; leave the place once the hunters were told the room.
## Hunters in a Last Stand keep their guns down and get out of the sniper's sight during the head start, go where
## a room call, a shot or a glint says, and do not stand still while the scope points at them.
## Everybody between rounds: stroll about the lobby, walk up to people, hop, duck hello (_loiter).
## Skill (--bot-skill 0 Easy, 1 Normal, 2 Hard) scales attention, aim and nerve (PH.BOT_*). On top of
## it every bot has its own character (_nerve, _chatty, _pace, _trigger), the same one in every game.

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

# character, 0..1 (from the name: Bot Ada is always the same Ada)
var _nerve := 0.5 # sits still under a hunter's eyes
var _chatty := 0.5 # taunts
var _pace := 0.5 # looks around fast
var _trigger := 0.5 # shoots at doubtful things

var _turn_vel := Vector2.ZERO # how fast the view turns (yaw, pitch; rad/s)
var _loiter_t := 0.0
var _loiter_who: Node3D = null
var _loiter_look := 0.0
var _hops := 0
var _hop_t := 0.0
var _shots_seen := 0 # game.shots_heard so far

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
var _fuse_at := -1.0 # s left on the own fuse at which it taunts by itself, 0 = it lets it burn down
var _panic_t := 0.0
var _watch_t := 0.0
var _hunter_rooms := {} # room name -> msec a hunter was last seen in it (props: "searched" rooms)
var _known_hunters := {} # hunter instance id -> [Vector3 pos, msec]: last seen or heard there
var _know_t := 0.0
var _hunter_tests := [] # [pos, msec]: where shots hit things near us
var _statue_t := 0.0 # standing still on the way because a hunter looks this way
var _jink_t := 0.0
var _jink := 1.0
var _clone_due := false # leave a clone as soon as no hunter sees us
var _fix_t := 0.0
var _slim_t := 0.0
var _ls_cover := Vector3.INF # Last Stand: where to duck back to
var _ls_peek_t := 0.0
var _ls_seen_t := 0.0 # Last Stand: how long the hunter has been in view (reaction time)
var _ls_h_last := Vector3.INF
var _ls_unseen_t := 0.0
var _ls_mark: Node3D = null # the hunter the sniper is dealing with
var _ls_known := Vector3.INF # where the sniper last saw or heard the hunter
var _ls_h_vel := Vector3.ZERO
const SNIPER_REACT := [1.1, 0.7, 0.45] # s a bot sniper needs to react to a hunter in view, by skill
var _ls_ready := false # the sniper: has picked its place in the head start
var _ls_calls := 0 # room calls this side has acted on
var _ls_face := Vector3.INF # the sniper looks down this lane from its place
var _ls_health := 0.0
var _ls_spots: Array[Vector3] = [] # the sniper's last places: it does not go straight back to one
var _ls_still := 0.0 # s in this place without a hunter in sight
var _ls_wait := 7.0 # ...and how long it stays there
var _ls_shot := false # it fired from here: they know the place
var _ls_lane := Vector3.INF # what it watches: see _lane_to
var _ls_lane_ms := 0
var _glint_t := 0.0 # hunter: how long the scope has pointed at us
var _glint_next := 0.0
var _dodge := Vector3.INF # hunter: cover from it
var _wary := 0.0 # hunter: s it stays where it is and listens before it goes after a rifle
var _mates := 0 # ...as it does again when one of its team goes down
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
var _views := {} # room name -> Array[Vector3]: the spots that together see its things
var _gaze: Node3D = null # the thing being looked at
var _gaze_t := 0.0
var _gazed := {} # instance id -> msec, looked at on this visit
var _inspect: Node3D = null # something strange to walk up to
var _inspect_t := 0.0
var _react_t := 0.0 # seconds before the hands follow the eyes
var _taunts_seen := 0
var _scans_seen := 0
var _investigate := Vector3.INF
var _investigate_why := ""
var _tests_here := 0 # test shots in the current room
var _burst := 0
var _burst_rest := 0.0
var _strafed := false
var _grenade_cd := 0.0
var _trace_t := 0.0
var _stats := {"tests": 0, "found_tests": 0, "rooms": 0, "heard": 0, "noticed": 0, "scans": 0, "grenades": 0}


func _init(player: Node) -> void:
	p = player
	_rng.randomize()
	skill = clampi(int(Net.args.get("bot-skill", 1)), 0, 2)
	_taunt_t = _rng.randf_range(20.0, 40.0)
	var who := RandomNumberGenerator.new()
	who.seed = hash(str(Net.args.get("name", "bot")))
	_nerve = who.randf()
	_chatty = who.randf()
	_pace = who.randf()
	_trigger = who.randf()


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
			p._vote_map(_rng.randi() % maxi(game.vote_choices(), 1))
	if game.phase == PH.Phase.HUNTING and p.team == PH.Team.PROP:
		_mischief(delta, game)
	if game.phase == PH.Phase.LOBBY or (game.phase == PH.Phase.ROUND_OVER and p.team == PH.Team.HUNTER):
		if p.alive:
			_loiter(delta, game)
		return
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
	_statue_t = 0.0
	_clone_due = false
	_gaze = null
	_gazed.clear()
	_inspect = null
	_loiter_who = null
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
	_ls_ready = false
	_ls_health = 0.0
	_ls_spots.clear()
	_ls_still = 0.0
	_ls_shot = false
	_ls_lane_ms = 0
	_ls_calls = 0
	_ls_face = Vector3.INF
	_glint_t = 0.0
	_dodge = Vector3.INF
	_wary = 0.0
	_mates = 0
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
	_views.clear()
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
	var odd := _oddness_at(pos, yaw, id, obj)
	_odd_cache[iid] = [pos, yaw, odd]
	return odd


## How odd an object of this kind looks at this place (`obj` = the one standing there, or null to try a spot).
func _oddness_at(pos: Vector3, yaw: float, id: int, obj: Node3D) -> float:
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
	qs.exclude = [(obj if obj else p).get_rid()]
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
		var spotted := _watch_t > float(PH.BOT_FLEE_WATCH[skill]) * lerpf(0.75, 1.6, _nerve)
		var tested := _tests_near(3.5) >= (1 if skill == 0 or _nerve < 0.25 else 2)
		if (hurt or spotted or tested) and _panic_t <= 0.0 and game.time_left > 6.0:
			_watch_t = 0.0
			_hunter_tests.clear()
			_panic_t = _rng.randf_range(3.5, 6.0)
			p.freezing = false
			_settled = false
			_statue_t = 0.0
			_clone_due = p.clones_left > 0 and _rng.randf() < 0.5 + 0.2 * skill
			print("[PH] %s: bot flees (%s)" % [Net.local_name, "hurt" if hurt else ("spotted" if spotted else "hunter testing nearby")])
			_pick_hide_spot(game, _nearest_known(12000))
		if _clone_due and _panic_t < 3.2 and not _in_sight(700):
			_clone_due = false # round the corner: let them find "us" standing here
			p._use_clone()
	if _settled and game.phase == PH.Phase.HUNTING:
		_fix_t -= delta
		if _fix_t <= 0.0: # a hurried spot that looks wrong: better it while nobody is around
			_fix_t = _rng.randf_range(6.0, 12.0)
			var alone := _nearest_known(9000)
			if skill >= 1 and (alone == Vector3.INF or alone.distance_to(p.global_position) > 20.0) and game.time_left > 25.0 \
					and _oddness_at(p.global_position, _hide_yaw, p.current_form(), p) >= 0.6:
				print("[PH] %s: bot looks out of place here, moves on" % Net.local_name)
				_settled = false
				_pick_hide_spot(game, Vector3.INF)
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
	elif p.current_form() != id and p._disguise_cd <= 0.0:
		_slim_t -= delta
		if _slim_t <= 0.0: # a crate is too wide for half the gaps: be something small on the way
			_slim_t = 0.5
			_slim_down()
	if game.phase == PH.Phase.HUNTING and _panic_t <= 0.0: # caught in the open: things do not walk
		if _watched() and _statue_t < 7.0 * (0.6 + 0.8 * _nerve):
			_statue_t += delta
			p.freezing = p.current_form() >= 0
			return
		_statue_t = maxf(_statue_t - delta * 0.5, 0.0)
	var arrived := _follow(delta, game)
	if _panic_t > 0.0 and not arrived and skill >= 1 and _in_sight(600): # run like someone shoots at you
		_jink_t -= delta
		if _jink_t <= 0.0:
			_jink_t = _rng.randf_range(0.28, 0.65)
			_jink = _rng.randf_range(0.35, 0.75) * (-1.0 if _jink > 0.0 else 1.0)
			jump = _rng.randf() < 0.3
		p._bot_move = (p._bot_move + Vector2(-p._bot_move.y, p._bot_move.x) * _jink).normalized()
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


func _slim_down() -> void:
	var own := PropLibrary.size(maxi(p.current_form(), 0))
	if maxf(own.x, own.z) < 0.7:
		return
	for o: Node3D in _near_decoys(p.global_position):
		var id := int(o.get_meta("prop_id"))
		var sz := PropLibrary.size(id)
		if maxf(sz.x, sz.z) < 0.65 and sz.y < 1.2 and o.global_position.distance_to(p.global_position) < PH.DISGUISE_RANGE - 0.3:
			p.become(id, p.head.rotation.y)
			return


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
	var found: Array = [] # [score, decoy, spot, yaw]: the better the player, the more places they weigh up
	for e: Array in scored.slice(0, 16):
		var d: Node3D = e[1]
		var spot := _spot_beside(d)
		if spot == Vector3.INF:
			continue
		var plen := _path_length(spot)
		if plen < 0.0 or (not hunting and plen > reach):
			continue
		var yaw := d.global_rotation.y + deg_to_rad(_rng.randf_range(-3.0, 3.0))
		found.append([float(e[0]) - 3.0 * _oddness_at(spot, yaw, int(d.get_meta("prop_id")), null), d, spot, yaw])
		if found.size() >= (1 if _panic_t > 0.0 else 1 + 2 * skill):
			break
	if not found.is_empty():
		var pick: Array = found[0]
		for f: Array in found:
			if float(f[0]) > float(pick[0]):
				pick = f
		_hide_decoy = pick[1]
		_hide_spot = pick[2]
		_hide_yaw = pick[3]
		_settled = false
		_set_goal(_hide_spot)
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
		var looks: bool = not p.armed or _in_view(q.global_position + Vector3.UP * 1.2) # (with the rifle it sees like a person)
		if heard or (d < 40.0 and looks and _clear(me, q.global_position + Vector3.UP * 1.2, [q.get_rid(), p.get_rid()])):
			_known_hunters[q.get_instance_id()] = [q.global_position, now]
			_hunter_rooms[_room_of(q.global_position)] = now
	for e: Array in _new_shots(game): # a shot is heard far off, and so is what it hits close by
		var s: Node = game.get_player(int(e[0]))
		if s == null or s.team != PH.Team.HUNTER or not s.alive:
			continue
		var from: Vector3 = e[1]
		var d := from.distance_to(me)
		if d < 45.0:
			var err := d * 0.12
			from += Vector3(_rng.randf_range(-err, err), 0, _rng.randf_range(-err, err))
			_known_hunters[s.get_instance_id()] = [from, now]
			_hunter_rooms[_room_of(from)] = now
		if (e[2] as Vector3).distance_to(me) < 6.0:
			_hunter_tests.append([e[2], now])


## Last known hunter positions no older than `max_age` ms.
func _hunters_known(max_age: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var now := Time.get_ticks_msec()
	for k: int in _known_hunters:
		if now - int(_known_hunters[k][1]) <= max_age:
			out.append(_known_hunters[k][0])
	return out


## Shots heard since the last look at the log.
func _new_shots(game: Node) -> Array:
	var n := mini(int(game.shots_heard) - _shots_seen, game.shot_log.size())
	_shots_seen = int(game.shots_heard)
	return game.shot_log.slice(game.shot_log.size() - n) if n > 0 else []


## The closest of the hunters we know about, INF if none.
func _nearest_known(max_age: int) -> Vector3:
	var best := Vector3.INF
	for h: Vector3 in _hunters_known(max_age):
		if best == Vector3.INF or h.distance_to(p.global_position) < best.distance_to(p.global_position):
			best = h
	return best


## A hunter we saw a moment ago can still see the place we are at.
func _in_sight(max_age: int) -> bool:
	var me: Vector3 = p.global_position + Vector3.UP * 0.4
	for h: Vector3 in _hunters_known(max_age):
		if _clear(h + Vector3.UP * 1.6, me, [p.get_rid()]):
			return true
	return false


var _watched_t := 0.0
var _watched_now := false


## A hunter in view is facing our way (checked a few times a second).
func _watched() -> bool:
	_watched_t -= p.get_physics_process_delta_time()
	if _watched_t > 0.0:
		return _watched_now
	_watched_t = 0.2
	_watched_now = false
	var me: Vector3 = p.global_position + Vector3.UP * 0.4
	for q in p._game().all_players():
		if q.team != PH.Team.HUNTER or not q.alive:
			continue
		var eye: Vector3 = q.camera.global_position
		if eye.distance_to(me) < 26.0 and (-q.camera.global_transform.basis.z).dot((me - eye).normalized()) > 0.45 \
				and _clear(eye, me, [q.get_rid(), p.get_rid()]):
			_watched_now = true
	return _watched_now


## Props keep an eye on the hunters: who is looking at us, and which shots hit things beside us.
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
	var near := Vector3.INF
	if p.alive:
		near = _nearest_known(6000)
		if near != Vector3.INF and near.distance_to(p.global_position) > 26.0:
			near = Vector3.INF
	else: # a ghost sees them all
		var h := _closest_hunter(game)
		if h and h.global_position.distance_to(p.global_position) < 26.0:
			near = h.global_position
	if near == Vector3.INF or _rng.randf() > 0.35 + 0.15 * skill:
		return
	var all := game.get_tree().get_nodes_in_group("decoy")
	for i in 24:
		if all.is_empty():
			return
		var d: Node3D = all[_rng.randi() % all.size()]
		var to_hunter := d.global_position.distance_to(near)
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
	var fuse: float = game.clock.fuse_left()
	if fuse < 0.0:
		_fuse_at = -1.0
	elif _fuse_at < 0.0: # the fuse burns: be heard for points, or let it go and hope they are far
		var pay := _rng.randf() < float(PH.BOT_TAUNT_CHANCE[skill]) * lerpf(0.5, 1.1, _chatty)
		_fuse_at = _rng.randf_range(0.8, 6.0) if pay else 0.0
	var due := fuse >= 0.0 and fuse <= _fuse_at
	if (_taunt_t > 0.0 and not due) or p.taunt_cooldown_left() > 0.0:
		return
	if not due:
		_taunt_t = _rng.randf_range(4.0, 8.0)
	var nearest := INF
	var seen := false
	for hp: Vector3 in _hunters_known(15000):
		nearest = minf(nearest, hp.distance_to(p.global_position))
	for q in game.all_players():
		if q.team == PH.Team.HUNTER and q.alive:
			if _clear(q.camera.global_position, p.global_position + Vector3.UP * 0.4, [q.get_rid(), p.get_rid()]):
				seen = true
	if seen or nearest < (5.0 if due else 11.0) or game.time_left < 10.0:
		return
	if not due and _rng.randf() > float(PH.BOT_TAUNT_CHANCE[skill]) * lerpf(0.35, 0.95, _chatty):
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
	_know_t -= delta
	if _know_t <= 0.0: # what it sees and hears of the hunters
		_know_t = 0.2
		_note_hunters(game)
	if game.duel.holding():
		_head_start(delta, game)
		return
	if game.duel.calls > _ls_calls: # they know the room now: time to leave it
		_ls_calls = game.duel.calls
		if _ls_unseen_t > 1.0:
			var away := _sniper_place(14.0, _hunters_known(8000), 7.0)
			if away != Vector3.INF:
				_set_goal(away)
				_ls_cover = Vector3.INF
				_ls_unseen_t = 0.0
				_ls_still = 0.0
				print("[PH] %s: bot sniper moves on (%.0f m)" % [Net.local_name, away.distance_to(p.global_position)])
	var h := _sniper_mark(game)
	if h == null:
		_elsewhere(delta, game)
		return
	if h != _ls_mark: # a different hunter: react to it anew
		_ls_mark = h
		_ls_seen_t = 0.0
	var hp_now: Vector3 = h.global_position
	_ls_h_vel = _remote_vel(h)
	var aim_at: Vector3 = _shows(h) + _ls_h_vel * (0.1 * skill) # better players lead a little
	var dist: float = hp_now.distance_to(p.global_position)
	# eyes look forward: a hunter off to the side or behind is only seen once the bot turns to it
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	var in_cone := fwd.dot((aim_at - p.camera.global_position).normalized()) > 0.57 or dist < 3.0
	var sees := in_cone and _can_see(aim_at, h)
	var heard := dist < 15.0 * (0.8 + 0.2 * skill) and _ls_h_vel.length() > 1.0 # footsteps
	if sees or heard:
		_ls_known = hp_now
	_ls_peek_t -= delta
	if float(p.health) < _ls_health and not sees and _ls_peek_t <= 0.0: # shot from where it does not look (the red arc says from where)
		_ls_known = hp_now
		_ls_peek_t = 1.2
		_ls_cover = _cover_from(h)
	_ls_health = float(p.health)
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
		zoom = dist > SNIPER_SCOPE # from the hip the bullet goes anywhere in a wide cone
		_aim(aim_at, delta, float(PH.BOT_AIM_SPEED[skill]) * (0.8 if zoom else 1.0))
		_aim_off = _aim_off.lerp(Vector2.ZERO, 1.0 - exp(-delta * 2.0))
		var err := _aim_error(aim_at)
		var tol := 0.012 + 0.008 * (2 - skill)
		sprint = zoom and skill >= 1 and err < tol * 3.0 # hold breath once nearly lined up
		shoot = _ls_seen_t > float(SNIPER_REACT[skill]) and err < tol and p.ammo > 0 and p._fire_cd <= 0.0 \
			and (not zoom or p.camera.fov < PH.SNIPER_ZOOM_FOV + 3.0) # (the scope is up)
		_ls_still = 0.0
		if shoot:
			_ls_shot = true
			_ls_peek_t = 1.2
			_ls_cover = _cover_from(h)
			var spread := float(PH.BOT_AIM_SPREAD[skill]) * 0.5
			_aim_off = Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread) * 0.6)
		elif not zoom and p._fire_cd > 0.3: # too close for a rifle: back off while the bolt cycles, stand still to aim
			var away: Vector3 = (p.global_position - hp_now)
			var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * Vector3(away.x, 0, away.z).normalized()
			p._bot_move = Vector2(local.x, local.z).normalized()
		return
	if heard: # footsteps: turn to them
		_look_toward(hp_now, delta)
	else: # the way somebody has to come from there, or the lane it picked this place for, slowly from side to side
		var lane: bool = _ls_known == Vector3.INF and _ls_face != Vector3.INF and _ls_face.distance_to(p.global_position) > 4.0
		var to := _ls_face if lane else _lane_to(_ls_known)
		var off: Vector3 = to - p.global_position
		_look_toward(p.global_position + off.rotated(Vector3.UP, sin(_ls_unseen_t * 0.9) * 0.3), delta)
	if _goal != Vector3.INF:
		_follow(delta, game, true)
		return
	_ls_still += delta
	if _ls_still > _ls_wait or (_ls_shot and _ls_unseen_t > 0.6):
		_move_on()


## Never long in one place, and never in the one the last shot came from.
func _move_on() -> void:
	_ls_still = 0.0
	_ls_wait = _rng.randf_range(6.0, 9.0)
	_ls_spots.append(p.global_position)
	if _ls_spots.size() > 3:
		_ls_spots.pop_front()
	var at := Vector3.INF
	if _ls_known != Vector3.INF and not _ls_shot:
		at = _overwatch(_ls_known)
		if at != Vector3.INF and _been_at(at):
			at = Vector3.INF
	if at == Vector3.INF:
		at = _sniper_place(15.0, _hunters_known(8000), 4.5)
	_ls_shot = false
	if at != Vector3.INF:
		_set_goal(at)
		print("[PH] %s: bot sniper changes its place (%.0f m)" % [Net.local_name, at.distance_to(p.global_position)])


func _been_at(at: Vector3) -> bool:
	return _ls_spots.any(func(s: Vector3) -> bool: return s.distance_to(at) < 3.5)


## Where to look when nobody is in sight and the last one was at `to`: with a wall in between that would be all there is
## to see. So it watches the corner or the door somebody from there has to come through, or else down the longest lane.
func _lane_to(to: Vector3) -> Vector3:
	if Time.get_ticks_msec() < _ls_lane_ms and _ls_lane != Vector3.INF:
		return _ls_lane
	_ls_lane_ms = Time.get_ticks_msec() + 400
	var eye: Vector3 = p.camera.global_position
	var me: Array = [p.get_rid()]
	if to != Vector3.INF:
		_ls_lane = to
		if _clear(eye, Vector3(to.x, to.y + 1.3, to.z), me):
			return _ls_lane
		var path := _plan(to)
		for i in range(path.size() - 1, 0, -1):
			if path[i].distance_to(p.global_position) > 2.5 and _clear(eye, path[i] + Vector3.UP * 1.3, me):
				_ls_lane = path[i]
				return _ls_lane
	var most := 0.0
	for i in 16:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + way * 26.0, PH.LAYER_WORLD, [p.get_rid()]))
		var far := 26.0 if hit.is_empty() else eye.distance_to(hit["position"])
		if to != Vector3.INF:
			far *= 1.0 + 0.5 * way.dot((to - eye).normalized())
		if far > most:
			most = far
			_ls_lane = p.global_position + way * far
	return _ls_lane


## In front of these eyes, not behind them or far off to the side.
func _in_view(at: Vector3) -> bool:
	var to: Vector3 = at - p.camera.global_position
	var fwd: Vector3 = -p.camera.global_basis.z
	return to.length() < 2.5 or Vector3(fwd.x, 0, fwd.z).normalized().dot(Vector3(to.x, 0, to.z).normalized()) > 0.5


## No hunter stands right now. One who comes back knows where the last shot came from: be somewhere else by then.
func _elsewhere(delta: float, game: Node) -> void:
	if _ls_mark != null:
		_ls_mark = null
		_ls_known = Vector3.INF
		_ls_cover = Vector3.INF
		_ls_seen_t = 0.0
		_ls_unseen_t = 0.0
		_goal = Vector3.INF
		var at := _sniper_place(26.0, [] as Array[Vector3], 8.0)
		if at != Vector3.INF:
			_set_goal(at)
			print("[PH] %s: bot sniper goes elsewhere (%.0f m)" % [Net.local_name, at.distance_to(p.global_position)])
	if _goal != Vector3.INF:
		sprint = true
		if not _follow(delta, game):
			return
	if _ls_face != Vector3.INF:
		_look_toward(_ls_face, delta)


const SNIPER_SCOPE := 4.5 # m: a bot sniper shoots from the hip only at a hunter this close


## Nobody can shoot yet: run to a place worth fighting from.
func _head_start(delta: float, game: Node) -> void:
	if not _ls_ready:
		_ls_ready = true
		_ls_calls = game.duel.calls
		_hide_spot = Vector3.INF
		var at := _sniper_place(float(p.SPRINT_SPEED) * game.duel.hold, _hunters_known(15000))
		if at != Vector3.INF:
			_goal = Vector3.INF
			_set_goal(at)
			print("[PH] %s: bot sniper runs to a place %.0f m away" % [Net.local_name, at.distance_to(p.global_position)])
	if _goal != Vector3.INF:
		sprint = true
		if not _follow(delta, game):
			return
	var foes := _hunters_known(15000)
	_look_toward(foes[0] if not foes.is_empty() else (_ls_face if _ls_face != Vector3.INF else p.global_position + Vector3.FORWARD), delta)


## A place a sniper wants: a long view, something close by to duck behind, out of the sight of the hunters it knows
## of and not near them. `reach` = m it can walk there, `least` = how far from here it is at least.
func _sniper_place(reach: float, foes: Array[Vector3], least := 0.0) -> Vector3:
	var spots: Array[Vector3] = []
	for rn: String in _rooms:
		for at: Vector3 in _rooms[rn]["pts"]:
			var d := at.distance_to(p.global_position)
			if d >= least and d < reach:
				spots.append(at)
	spots.shuffle()
	var best := Vector3.INF
	var most := -INF
	for at: Vector3 in spots.slice(0, 18):
		var eye := at + Vector3.UP * 1.5
		var lane := 0.0
		var lane_to := Vector3.INF
		var cover := 0
		for i in 12:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			var hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + way * 26.0, PH.LAYER_WORLD, [p.get_rid()]))
			var far := 26.0 if hit.is_empty() else eye.distance_to(hit["position"])
			if far > lane:
				lane = far
				lane_to = eye + way * far
			cover += 1 if far < 2.5 else 0
		var score := lane + minf(cover, 6) * 1.6
		if _been_at(at):
			score -= 20.0
		for f: Vector3 in foes:
			if f.distance_to(at) < 10.0:
				score -= 14.0
			if _clear(f + Vector3.UP * 1.5, eye, [p.get_rid()]):
				score -= 16.0 # (outdoors nearly every place has a long view; one they do not see is rare)
		if score > most:
			var l := _path_length(at)
			if l >= 0.0 and l < reach * 1.25:
				most = score
				best = at
				_ls_face = lane_to
	return best


## The hunter the sniper deals with: the nearest one in its view, else simply the nearest.
func _sniper_mark(game: Node) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var eye: Vector3 = p.camera.global_position
	var fwd: Vector3 = -p.camera.global_transform.basis.z
	for q in game.all_players():
		if q.team != PH.Team.HUNTER or not q.alive:
			continue
		var at: Vector3 = _shows(q)
		var d: float = eye.distance_to(at)
		if d < best_d and (d < 3.0 or fwd.dot((at - eye).normalized()) > 0.57) and _can_see(at, q):
			best_d = d
			best = q
	return best if best else _closest_hunter(game)


## Where to aim at a person: the chest, or the head if only that looks over something.
func _shows(q: Node3D) -> Vector3:
	var low: bool = q.crouching
	var chest: Vector3 = q.global_position + Vector3.UP * (0.8 if low else 1.22)
	var head: Vector3 = q.global_position + Vector3.UP * (1.08 if low else 1.6)
	return chest if _can_see(chest, q) or not _can_see(head, q) else head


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
	return _cover_from_eye(h.camera.global_position, [h.get_rid()])


func _cover_from_eye(eye: Vector3, but: Array = []) -> Vector3:
	for i in 10:
		var a := _rng.randf() * TAU
		var c: Vector3 = p.global_position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.5, 4.0)
		c = NavigationServer3D.map_get_closest_point(_nav_map(), c)
		if not _clear(eye, c + Vector3.UP * 1.0, but + [p.get_rid()]):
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
	if game.last_stand_id != 0 and _last_stand(delta, game):
		return
	if not p.reloading and p.ak_ammo <= 0 and p.weapon == 0:
		p._request_reload()
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = 0.15
		_perceive(game, 0.15)
		_listen(game)
	if _target != null and (not is_instance_valid(_target) or (_target.has_method("current_form") and not _target.alive)):
		_target = null
	if _target == null and _inspect == null:
		_pick_test_target(game)
	if _target != null:
		_inspect = null
		_engage(delta, game)
		return
	if p.weapon != 0:
		p._select_weapon(0)
	if not p.reloading and p.ak_ammo < PH.AK_MAG * 0.5:
		p._request_reload() # reload between rooms, not in a fight
	if _inspect != null and _walk_up(delta, game):
		return
	if _sweep_t > 0.0: # standing in a room, looking it over
		_sweep_t -= delta
		if not _look_over(delta, 13.0, false): # seen it all
			_sweep_t = minf(_sweep_t, 0.3)
		return
	var arrived := _follow(delta, game, true)
	if _goal != Vector3.INF and not arrived:
		var far: float = p.global_position.distance_to(_goal)
		var hurry := _investigate != Vector3.INF
		sprint = far > (5.0 if hurry else 8.0) and (hurry or skill == 2 or game.time_left < 45.0) # runs between rooms, walks in
		if sprint or hurry or not _look_over(delta, 9.0, true): # walking: the eyes go over what is on the way
			_look_ahead(delta)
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
			_gazed.clear()
			_start_sweep(3.5)
			if p.scanner_uses > 0 and _rng.randf() < 0.35 + 0.15 * skill:
				_use_scanner()
		return
	if not _swept and not _unreachable and _room != "":
		_swept = true
		_start_sweep(3.4)
		return
	_swept = false
	if _room != "" and not _room_points.is_empty():
		_set_goal(_room_points.pop_back())
		return
	if _room != "":
		_finish_room(game)
	_pick_room(game)


## The sniper is about. True while that decides what this hunter does: nobody can shoot yet, or it gets out of the scope.
func _last_stand(delta: float, game: Node) -> bool:
	var sn: Node3D = game.duel.sniper()
	if sn == null or not sn.alive or not sn.armed:
		_dodge = Vector3.INF
		return false
	if game.duel.holding():
		_target = null
		_inspect = null
		_sweep_t = 0.0
		_ls_calls = game.duel.calls
		_mates = game.duel.hunters_up()
		if _wary <= 0.0:
			_wary = _rng.randf_range(1.5, 5.5)
		if p.ak_ammo < PH.AK_MAG and not p.reloading and p.weapon == 0:
			p._request_reload()
		_think_t -= delta
		if _think_t <= 0.0:
			_think_t = 0.25
			var at := sn.global_position + Vector3.UP * 1.2
			if at.distance_to(p.global_position) < 40.0 and _in_view(at) and _can_see(at, sn): # out of its sight; we know which way it went
				_investigate = sn.global_position
				_investigate_why = "saw the sniper"
				if _dodge == Vector3.INF:
					_dodge = _cover_from(sn)
		if _dodge != Vector3.INF:
			_set_goal(_dodge)
			sprint = true
			if _follow(delta, game, true):
				_dodge = Vector3.INF
		elif _goal == Vector3.INF and _room == "":
			_pick_room(game)
		elif _investigate == Vector3.INF and not _follow(delta, game):
			return true
		if _investigate != Vector3.INF:
			_look_at(_investigate + Vector3.UP * 1.3, delta)
		return true
	if game.duel.calls > _ls_calls and not game.duel.call.is_empty(): # "The sniper is in the Library"
		_ls_calls = game.duel.calls
		if _target != sn:
			_investigate = game.duel.call["at"]
			_investigate.y = NavigationServer3D.map_get_closest_point(_nav_map(), _investigate).y
			_investigate_why = "room call"
			_sweep_t = 0.0
			_inspect = null
			_set_goal(NavigationServer3D.map_get_closest_point(_nav_map(), _investigate))
			print("[PH] %s: bot goes to the %s (room call, %.0f m)" % [Net.local_name, game.duel.call["where"], _investigate.distance_to(p.global_position)])
	# one hit is enough: nobody runs straight at a rifle that just took a friend
	var up: int = game.duel.hunters_up()
	if up < _mates and _target != sn:
		_wary = _rng.randf_range(2.5, 5.0)
		if _investigate != Vector3.INF: # (the shot showed where it came from)
			_dodge = _cover_from_eye(_investigate + Vector3.UP * 1.5)
	_mates = up
	# the glint and the heartbeat: the scope is on us
	_glint_next -= delta
	if _glint_next <= 0.0:
		_glint_next = 0.1
		_glint_t = _glint_t + 0.1 if _in_view(sn.global_position + Vector3.UP * 1.4) and ScopeGlint.points_at(sn, p) else 0.0
		if _glint_t > 0.55 - 0.15 * skill and _dodge == Vector3.INF and (_target != sn or p.reloading):
			_dodge = _cover_from(sn)
			if _dodge != Vector3.INF:
				_investigate = sn.global_position # (it saw where the flash was)
				_investigate_why = "glint"
	if _dodge == Vector3.INF:
		if _wary <= 0.0 or _target == sn:
			_wary = 0.0
			return false
		_wary -= delta
		_think_t -= delta
		if _think_t <= 0.0: # (it sees and hears meanwhile)
			_think_t = 0.15
			_perceive(game, 0.15)
			_listen(game)
		_inspect = null
		_sweep_t = 0.0
		if p.ak_ammo < PH.AK_MAG / 2 and not p.reloading and p.weapon == 0:
			p._request_reload()
		crouch = skill >= 1
		var to := _lane_to(_investigate)
		var off: Vector3 = to - p.global_position
		_look_at(p.global_position + off.rotated(Vector3.UP, sin(_wary * 1.4) * 0.5) + Vector3.UP * 1.3, delta)
		return true
	_set_goal(_dodge)
	sprint = true
	if _follow(delta, game):
		_dodge = Vector3.INF
		_goal = Vector3.INF
	return true


func _start_sweep(t: float) -> void:
	_sweep_t = t * lerpf(1.2, 0.8, _pace)
	_gaze_t = 0.0


# ---------------------------------------------------------------- eyes

## Turn the view smoothly (a spring without overshoot; `time` = about how long it takes).
func _turn_to(yaw: float, pitch: float, delta: float, time: float) -> void:
	var o := 2.0 / time
	var x := o * delta
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := Vector2(angle_difference(yaw, p.head.rotation.y), p.head.rotation.x - pitch)
	var t := (_turn_vel + off * o) * delta
	_turn_vel = (_turn_vel - t * o) * e
	var at := (off + t) * e
	p.head.rotation.y = wrapf(yaw + at.x, -PI, PI)
	p.head.rotation.x = clampf(pitch + at.y, -1.3, 1.3)


func _look_at(at: Vector3, delta: float, time := 0.0) -> void:
	var d: Vector3 = at - p.camera.global_position
	if time <= 0.0:
		time = [0.34, 0.25, 0.18][skill] * lerpf(1.25, 0.85, _pace)
	_turn_to(atan2(-d.x, -d.z), atan2(d.y, maxf(Vector2(d.x, d.z).length(), 0.1)), delta, time)


## Where the path is a few metres on, so corners are looked into before they are reached.
func _path_ahead(far: float) -> Vector3:
	var at: Vector3 = p.global_position
	for i in range(_path_i, _path.size()):
		var d := at.distance_to(_path[i])
		if d >= far:
			return at.lerp(_path[i], far / d)
		far -= d
		at = _path[i]
	return at


func _look_ahead(delta: float) -> void:
	var at := _path_ahead(3.0)
	var d: Vector3 = at - p.global_position
	if Vector2(d.x, d.z).length() < 0.5:
		return
	var t := Time.get_ticks_msec() * 0.001
	_turn_to(atan2(-d.x, -d.z) + sin(t * 1.1) * 0.09 + sin(t * 2.7) * 0.04, -0.1 + clampf(d.y * 0.2, -0.3, 0.3), delta, 0.3)


## Look at one thing after the other. False when there is nothing left to look at from here.
func _look_over(delta: float, r: float, walking: bool) -> bool:
	_gaze_t -= delta
	if not is_instance_valid(_gaze):
		_gaze = null
	if _gaze_t <= 0.0:
		if _gaze != null:
			_seen_group(_gaze)
		_gaze = _next_gaze(r, walking)
		_gaze_t = 0.35 # nothing: not asked again at once
		if _gaze != null:
			_gaze_t = _rng.randf_range(0.2, 0.46) * lerpf(1.35, 0.75, _pace) * [1.3, 1.0, 0.8][skill]
			if _score(_obs.get(_gaze.get_instance_id(), {"susp": 0.0})) > 0.2: # hm, strange
				_gaze_t += _rng.randf_range(0.3, 0.6)
	if _gaze == null:
		return false
	_look_at(_gaze.global_position + Vector3.UP * 0.3, delta)
	return true


## Looked at: this one and what stands right beside it.
func _seen_group(obj: Node3D) -> void:
	var now := Time.get_ticks_msec()
	_gazed[obj.get_instance_id()] = now
	for o: Node3D in _near_objects(obj.global_position, 1.3):
		if _score(_obs.get(o.get_instance_id(), {"susp": 0.0})) < 0.25:
			_gazed[o.get_instance_id()] = now


## The next thing the eyes go to: near where they are, the strange before the ordinary.
func _next_gaze(r: float, walking: bool) -> Node3D:
	var now := Time.get_ticks_msec()
	var ahead: Vector3 = _path_ahead(2.0) - p.global_position
	var way := atan2(-ahead.x, -ahead.z)
	var list := _near_objects(p.global_position, r)
	for cl: Node3D in p.get_tree().get_nodes_in_group("clone"):
		if cl.global_position.distance_to(p.global_position) < r:
			list.append(cl)
	var scored: Array = []
	for o: Node3D in list:
		var iid := o.get_instance_id()
		if _checked.has(iid) or now - int(_gazed.get(iid, -60000)) < 20000:
			continue
		var d: Vector3 = o.global_position - p.global_position
		var yaw := atan2(-d.x, -d.z)
		if d.length() < 0.8 or (walking and absf(angle_difference(way, yaw)) > 1.5):
			continue
		scored.append([absf(angle_difference(p.head.rotation.y, yaw)) + d.length() * 0.07
			- _score(_obs.get(iid, {"susp": 0.0})) * 0.9 + _rng.randf() * 0.35, o])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for e: Array in scored.slice(0, 7):
		var o: Node3D = e[1]
		if _can_see(o.global_position + Vector3.UP * 0.35, o):
			return o
		_gazed[o.get_instance_id()] = now - 17000 # hidden from here: not again for three seconds
	return null


## Up to four spots in a room that together see nearly all of its things (worked out once per room).
func _views_of(rn: String) -> Array:
	if _views.has(rn):
		return _views[rn]
	var pts: Array = _rooms[rn]["pts"]
	var things: Array = _rooms[rn]["decoys"]
	var spots: Array = []
	var left := {}
	for i in range(0, pts.size(), maxi(1, pts.size() / 16)):
		var sees: Array = []
		for k in range(0, things.size(), maxi(1, things.size() / 60)):
			var o: Node3D = things[k]
			if is_instance_valid(o) and o.global_position.distance_to(pts[i]) < 9.0 \
					and _clear((pts[i] as Vector3) + Vector3.UP * 1.6, o.global_position + Vector3.UP * 0.4, [p.get_rid(), (o as CollisionObject3D).get_rid()]):
				sees.append(k)
				left[k] = true
		spots.append([pts[i], sees])
	var out: Array = []
	var all := left.size()
	while out.size() < 4 and not left.is_empty():
		var best: Array = []
		var most := 0
		for s: Array in spots:
			var n := 0
			for k: int in s[1]:
				if left.has(k):
					n += 1
			if n > most:
				most = n
				best = s
		if best.is_empty() or (not out.is_empty() and most < maxf(2.0, all * 0.07)):
			break
		out.append(best[0])
		for k: int in best[1]:
			left.erase(k)
	if out.is_empty():
		out.append(_rooms[rn]["center"])
	_views[rn] = out
	return out


## Go and stand in front of something strange before judging it. False once that is over.
func _walk_up(delta: float, game: Node) -> bool:
	_inspect_t -= delta
	if not is_instance_valid(_inspect) or _checked.has(_inspect.get_instance_id()) \
			or (_inspect.has_method("current_form") and not _inspect.alive):
		_inspect = null
		return false
	var obj := _inspect
	var at := obj.global_position + Vector3.UP * 0.35
	if at.distance_to(p.camera.global_position) < 3.8 or _inspect_t <= 0.0:
		_inspect = null
		_goal = Vector3.INF
		if _score(_obs.get(obj.get_instance_id(), {"susp": 0.0})) >= _doubt(game):
			_test(obj)
		else: # from close by it is fine
			_checked[obj.get_instance_id()] = true
		return false
	_set_goal(obj.global_position)
	_look_at(at, delta)
	if _follow(delta, game, true):
		_inspect_t = 0.0
	return true


# ---------------------------------------------------------------- between rounds

## In the lobby, and hunters after a round: stroll, look about, walk up to somebody and hop or duck hello.
func _loiter(delta: float, game: Node) -> void:
	_loiter_t -= delta
	_hop_t -= delta
	if _loiter_t <= 0.0:
		_loiter_t = _rng.randf_range(2.0, 5.0)
		_loiter_who = null
		_goal = Vector3.INF
		var r := _rng.randf()
		if r < 0.45 and _nav_region != null and Time.get_ticks_msec() > _nav_ready_ms:
			var a := _rng.randf() * TAU
			var to := NavigationServer3D.map_get_closest_point(_nav_map(), p.global_position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3.0, 11.0))
			if absf(to.y - p.global_position.y) < 1.0 and _path_length(to) > 0.5:
				_set_goal(to)
				_loiter_t = _rng.randf_range(4.0, 8.0)
		elif r < 0.75:
			var near: Array = game.all_players().filter(func(q: Node3D) -> bool:
				return q != p and q.alive and q.global_position.distance_to(p.global_position) < 20.0)
			if not near.is_empty():
				_loiter_who = near[_rng.randi() % near.size()]
				_loiter_t = _rng.randf_range(4.0, 8.0)
				_hops = _rng.randi_range(0, 4)
	if is_instance_valid(_loiter_who):
		var d: Vector3 = _loiter_who.global_position - p.global_position
		if d.length() > 2.4:
			_set_goal(_loiter_who.global_position)
		else:
			_goal = Vector3.INF
			_look_at(_loiter_who.global_position + Vector3.UP * 1.5, delta, 0.3)
			if _hops > 0 and _hop_t <= 0.0:
				_hops -= 1
				_hop_t = _rng.randf_range(0.3, 0.6)
				jump = _hops % 2 == 0
			crouch = _hops % 2 == 1 and _hop_t > 0.12
			return
	if _goal != Vector3.INF:
		if not _follow(delta, game, true):
			_look_ahead(delta)
		return
	_loiter_look -= delta
	if _loiter_look <= 0.0:
		_loiter_look = _rng.randf_range(0.8, 2.4)
		_sway_to = p.head.rotation.y + _rng.randf_range(-1.3, 1.3)
	_turn_to(_sway_to, 0.0, delta, 0.45)


var _sway_to := 0.0


## The extra tool: a whistle when a busy room gave nothing, a sensor left behind on the way out.
func _use_tool(game: Node) -> void:
	if p.kit_uses <= 0 or _target != null:
		return
	if _rng.randf() < (0.3 if p.kit == HunterKit.WHISTLE else 0.4) + 0.1 * skill:
		game.kit.use(p)


func _finish_room(game: Node) -> void:
	_use_tool(game)
	_searched[_room] = Time.get_ticks_msec()
	_stats["rooms"] += 1
	# a busy room with nothing found yet: scanner (if spare) before leaving
	if _rooms.has(_room) and (_rooms[_room]["decoys"] as Array).size() > 12 and p.scanner_uses > 0 \
			and _rng.randf() < 0.25 + 0.15 * skill and game.time_left < 150.0:
		_use_scanner()
	_room = ""
	_tests_here = 0
	_gazed.clear()


## Next room: unsearched (or longest ago) and busy, near, not where another hunter is; one with something
## in it that was never cleared up pulls harder, above all near the end.
func _pick_room(game: Node) -> void:
	if _rooms.is_empty():
		return
	var now := Time.get_ticks_msec()
	var others: Array[String] = []
	for q in game.all_players():
		if q != p and q.alive and q.team == PH.Team.HUNTER:
			others.append(_room_of(q.global_position))
	var here := _room_of(p.global_position)
	var doubts := {} # room -> the strangest thing left in it
	for iid: int in _obs:
		if not _checked.has(iid):
			var dr := _room_of(_obs[iid]["pos"])
			doubts[dr] = maxf(float(doubts.get(dr, 0.0)), _score(_obs[iid]))
	var best := ""
	var best_s := -INF
	for rn: String in _rooms:
		var r: Dictionary = _rooms[rn]
		var n := (r["decoys"] as Array).size()
		if n == 0:
			continue
		var age := float(now - int(_searched.get(rn, now - 600000))) / 1000.0
		var doubt := minf(float(doubts.get(rn, 0.0)), 1.0)
		if age < 25.0 and (doubt < 0.45 or age < 10.0):
			continue
		var dist: float = (r["center"] as Vector3).distance_to(p.global_position)
		var s := minf(age, 120.0) * 0.05 + sqrt(float(n)) * 0.6 - dist * 0.06 + _rng.randf() * 0.8 \
			+ doubt * (1.2 if game.time_left > 60.0 else 2.6)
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
	var views := _views_of(best).duplicate()
	var order: Array = [] # the nearest first, then on from there
	var at: Vector3 = p.global_position
	while not views.is_empty():
		var k := 0
		for i in views.size():
			if (views[i] as Vector3).distance_to(at) < (views[k] as Vector3).distance_to(at):
				k = i
		at = views.pop_at(k)
		order.append(NavigationServer3D.map_get_closest_point(_nav_map(), at + Vector3(_rng.randf_range(-0.7, 0.7), 0, _rng.randf_range(-0.7, 0.7))))
	order.reverse()
	_room_points = order
	_set_goal(_room_points.pop_back())
	_tests_here = 0
	_gazed.clear()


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
				var off: float = sn.global_position.distance_to(p.global_position) * 0.07
				_investigate = sn.global_position + Vector3(_rng.randf_range(-off, off), 0, _rng.randf_range(-off, off))
				_investigate_why = "sniper shot"
				_set_goal(_investigate)
			_sniper_ammo = int(sn.ammo)
			var to_sn: Vector3 = _shows(sn) - eye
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
		var focus := 0.65 + 1.1 * smoothstep(0.93, 0.995, fwd.dot(to / d)) # what the eyes rest on, they see better
		o["look"] = minf(float(o["look"]) + dt * dist_f * mult * focus, 1.5)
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
	for e: Array in _new_shots(game): # a team mate's shots hit something that bleeds: go and help
		var s: Node = game.get_player(int(e[0]))
		if _target != null or not bool(e[3]) or s == null or s == p or s.team != PH.Team.HUNTER \
				or (e[1] as Vector3).distance_to(p.global_position) > 34.0:
			continue
		var to: Vector3 = e[2]
		if _investigate == Vector3.INF or _investigate_why != "mate" or _investigate.distance_to(to) > 3.0:
			print("[PH] %s: bot goes to help %s (%.0f m)" % [Net.local_name, s.display_name, to.distance_to(p.global_position)])
			_investigate = to + Vector3(_rng.randf_range(-1.5, 1.5), 0, _rng.randf_range(-1.5, 1.5))
			_investigate_why = "mate"
			_inspect = null
			_sweep_t = 0.0
			_set_goal(_investigate)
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
		if d < 11.0 / (1.0 + walls * 1.2) * (0.8 + 0.2 * skill) * clampf(Vector2(v.x, v.z).length() / 3.0, 0.4, 1.0): # (creeping hardly scrapes)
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
	var best_s := _doubt(game)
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
	if best and best.global_position.distance_to(p.global_position) > 5.5 and float(_obs[best.get_instance_id()]["look"]) < 1.0:
		_inspect = best # closer first
		_inspect_t = 4.5
	elif best:
		_test(best)


## How strange a thing must be to be worth a bullet.
func _doubt(game: Node) -> float:
	return 0.3 + lerpf(0.05, -0.05, _trigger) - (0.12 if game.time_left < 60.0 else 0.0)


func _test(obj: Node3D) -> void:
	_tests_here += 1
	_stats["tests"] += 1
	_start_target(obj, "test")


func _start_target(t: Node3D, why: String) -> void:
	_target = t
	_target_confirmed = false
	_target_hp = float(t.health) if t.has_method("current_form") else -1.0
	print("[PH] %s: bot targets %s at %.1f m (%s)" % [Net.local_name, ("prop " + str(t.display_name)) if t.has_method("current_form") else "a decoy",
		t.global_position.distance_to(p.global_position), why])
	_target_shots = 0
	_target_t = 0.0
	_react_t = (0.15 if why == "test" else [0.55, 0.34, 0.2][skill]) * _rng.randf_range(0.75, 1.35)
	_target_seen_ms = Time.get_ticks_msec()
	_target_last = t.global_position
	_target_vel = Vector3.ZERO
	_burst = 0
	var spread := float(PH.BOT_AIM_SPREAD[skill])
	_aim_off = Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread) * 0.67)


func _engage(delta: float, game: Node) -> void:
	var is_prop := _target.has_method("current_form")
	_target_t += delta
	_react_t -= delta
	if _react_t > 0.0: # seen, not yet shooting
		if _goal != Vector3.INF:
			_follow(delta, game, true)
		return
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
	var aim_at := _shows(_target) if sniper else HitShape.aim_at(_target) # (the middle of a chair is air)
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
			if strafing and not _strafed: # after the side steps the aim has to settle again, as a person's does
				var off := float(PH.BOT_AIM_SPREAD[skill]) * 0.4
				_aim_off = Vector2(_rng.randf_range(-off, off), _rng.randf_range(-off, off) * 0.6)
			_strafed = strafing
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
	if Time.get_ticks_msec() < int(p.get_meta("blind_until", 0)) or SmokeCloud.blocks(p.camera.global_position, at): # (1.32.0)
		return false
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
	_turn_vel = Vector2.ZERO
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
	_nav_region = NavBook.lay(map, game.map_id) # (made beforehand, 1.30.0)
	if _nav_region != null:
		_nav_ready_ms = Time.get_ticks_msec() + 300
		_path = PackedVector3Array()
		_map_for = null
		print("[PH] %s: bot navmesh %d polygons (from the book)" % [Net.local_name, _nav_region.navigation_mesh.get_polygon_count()])
		return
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


var _steer_t := 0.0
var _steer_off := 0.0 # degrees off the straight way
const STEER := [30.0, 55.0, 85.0, 115.0]


## The way round what stands right in front: the end of a banister, a door post, somebody else. Feels
## half a metre ahead with the bot's own body (a step higher, along the slope) and turns only as far as it must.
func _steer(dir: Vector3, wp: Vector3, delta: float) -> Vector3:
	_steer_t -= delta
	if _steer_t <= 0.0:
		_steer_t = 0.1
		var side := -1.0 if _steer_off < 0.0 else 1.0
		_steer_off = 0.0
		if not _free(wp, 0.5):
			var at := Transform3D(p.global_transform.basis, p.global_position + Vector3.UP * 0.32)
			if p.is_on_floor() and wp.y > p.global_position.y + 0.3 and not p.test_move(at.translated(Vector3.UP * 0.5), dir * 0.5):
				jump = true # the way leads over something low
				return dir
			for a: float in STEER:
				for sg: float in [side, -side]:
					if _steer_off == 0.0 and not p.test_move(at, dir.rotated(Vector3.UP, deg_to_rad(a * sg)) * 0.4):
						_steer_off = a * sg
	return dir if _steer_off == 0.0 else dir.rotated(Vector3.UP, deg_to_rad(_steer_off))


## Can the bot's own body go this way for `far` metres (a step higher, along the slope)?
func _free(to: Vector3, far: float) -> bool:
	var d: Vector3 = to - p.global_position
	var flat := Vector2(d.x, d.z).length()
	if flat < 0.05:
		return true
	d.y = clampf(d.y - 0.15, -flat, flat)
	return not p.test_move(Transform3D(p.global_transform.basis, p.global_position + Vector3.UP * 0.32), d * minf(far / flat, 1.0))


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
		var off := Vector2(wp.x - pos.x, wp.z - pos.z).length()
		if absf(wp.y - pos.y) < 1.6 and (off < 0.28 or (off < 0.6 and (_path_i + 1 >= _path.size() or _free(_path[_path_i + 1], 0.7)))):
			_path_i += 1 # (cutting a corner only where the body fits round it)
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
		_look_ahead(delta)
	var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * _steer(dir, wp, delta)
	p._bot_move = Vector2(local.x, local.z).normalized()
	if wp.y - pos.y > PH.MANTLE_LOW and wp.y - pos.y < PH.MANTLE_HIGH and Vector2(wp.x - pos.x, wp.z - pos.z).length() < 1.3 \
			and p.gunning() and p.gunner.old_moves(): # (1.35.2) the path goes up a ledge: climb it (Gunner.mantling)
		jump = true
	# stuck? hop, then re-plan, then use the unstuck key
	_stuck_t += delta
	if _stuck_t > 1.0:
		if pos.distance_to(_stuck_from) < 0.35:
			_jump_tries += 1
			_stuck_total += 1
			jump = true
			if Net.args.has("bot-trace"):
				print("[PH] %s: bot hops at %s next %s goal %s, %s, %s" % [Net.local_name, str(pos.snapped(Vector3.ONE * 0.1)), str(wp.snapped(Vector3.ONE * 0.1)),
					str(_goal.snapped(Vector3.ONE * 0.1)), "lobby" if _game.phase == PH.Phase.LOBBY else ("hunter" if p.team == PH.Team.HUNTER else PropLibrary.prop_name(maxi(p.current_form(), 0))), _room_of(pos)])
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
