class_name PropJobs
extends Node3D
## Something to do for a prop while it hides, and points for daring (1.27.0). A child of the game on every peer;
## the server decides and counts, the player it concerns sees it.
##
## Points: every PH.HIDDEN_EVERY seconds alive in the hunt; a close call (a hunter looked you over and left);
## a new hiding place while they are out looking; and side jobs, one at a time: take a price tag, become
## something else, stay near a hunter, taunt close to one, throw your voice.
##
## These points go into a jar, not onto the scoreboard, until the player is found or the round ends: a hunter who
## saw a score move right after walking away from a chair would know which chair.

const TAG := "tag"
const FORM := "form"
const WATCH := "watch"
const TAUNT := "taunt"
const VOICE := "voice"
const STEP := 0.25 # s between two looks of the server

var game: Node
var job := {} # this player: what to do now, {} = nothing ("kind", "text", "need", "at", "got")
var jar := 0 # this player: points waiting for the end
var last := "" # this player: what the last point was for, for the HUD
var last_ms := -100000
var _state := {} # server: peer -> what we know of it this round
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _tag: Node3D # this player: the price tag to take


func _ready() -> void:
	_rng.randomize()


## Everyone, at the start and the end of a round.
func reset() -> void:
	_state.clear()


func clear_here() -> void:
	job = {}
	jar = 0
	_drop_tag()


func _process(delta: float) -> void:
	if _tag != null:
		_tag.rotate_y(delta * 1.8)
		_tag.position.y = float(_tag.get_meta("y")) + 0.06 * sin(Time.get_ticks_msec() * 0.003)
	if job.is_empty() and jar == 0:
		return
	var me: Node = game.local_player()
	if game.phase != PH.Phase.HUNTING or me == null or me.team != PH.Team.PROP:
		clear_here()
	elif not job.is_empty() and (not me.alive or me.armed):
		job = {}
		_drop_tag()
	elif Net.args.has("job-test") and str(job.get("kind", "")) == TAG and Time.get_ticks_msec() - int(job["since"]) > 4000:
		me.position = job["at"] # test hook (smoke JB): go and take it
		me.reset_physics_interpolation()
		job["since"] = Time.get_ticks_msec()


# ------------------------------------------------------------------ server

func tick(delta: float) -> void:
	_t += delta
	if _t < STEP:
		return
	var dt := _t
	_t = 0.0
	for p in game.all_players():
		if p.team == PH.Team.PROP and p.alive and not p.armed:
			_look_at(p, dt)


func _of(p: Node) -> Dictionary:
	if not _state.has(p.peer_id):
		_state[p.peer_id] = {"jar": 0, "age": 0.0, "paid": 0, "home": p.global_position, "was": p.global_position, "still": 0.0,
			"moves": 0, "calls": 0, "near": 0.0, "call_ms": -100000, "job": {}, "got": 0.0, "done": 0, "wait": PH.JOB_FIRST, "had": []}
	return _state[p.peer_id]


func _look_at(p: Node, dt: float) -> void:
	var s := _of(p)
	# time
	s["age"] = float(s["age"]) + dt
	if int(float(s["age"]) / PH.HIDDEN_EVERY) > int(s["paid"]):
		s["paid"] = int(s["paid"]) + 1
		_bank(p, s, PH.SCORE_HIDDEN, "Still hidden")
	# a new place: somewhere else than the last one it settled in, and settled there
	var at: Vector3 = p.global_position
	s["still"] = float(s["still"]) + dt if at.distance_to(s["was"]) < 0.15 else 0.0
	s["was"] = at
	if float(s["still"]) >= PH.MOVE_SETTLE and at.distance_to(s["home"]) >= PH.MOVE_FAR:
		s["home"] = at
		if int(s["moves"]) < PH.MOVE_MOST:
			s["moves"] = int(s["moves"]) + 1
			_bank(p, s, PH.SCORE_MOVE, "New hiding place")
	# close calls: a hunter within arm's reach, with nothing between, who then goes away
	var best := INF
	for h in game.all_players():
		if h.team != PH.Team.HUNTER or not h.alive:
			continue
		var d: float = h.global_position.distance_to(at)
		if d < best and (d > PH.CALL_NEAR or _sees(h, p)):
			best = d
	var hits: int = int(game._round_hits.get(p.peer_id, 0))
	if hits != int(s.get("hits", 0)): # hit: that was no close call, that was a hunt
		s["hits"] = hits
		s["near"] = 0.0
	if best <= PH.CALL_NEAR:
		s["near"] = float(s["near"]) + dt
	elif best > PH.CALL_GONE:
		if float(s["near"]) >= PH.CALL_TIME and int(s["calls"]) < PH.CALL_MOST \
				and Time.get_ticks_msec() - int(s["call_ms"]) > int(PH.CALL_COOLDOWN * 1000.0):
			s["calls"] = int(s["calls"]) + 1
			s["call_ms"] = Time.get_ticks_msec()
			_bank(p, s, PH.SCORE_CALL, "Close call")
		s["near"] = 0.0
	# side jobs
	if (s["job"] as Dictionary).is_empty():
		s["wait"] = float(s["wait"]) - dt
		if float(s["wait"]) <= 0.0 and int(s["done"]) < PH.JOBS_MOST and game.time_left > 12.0:
			_give(p, s)
		return
	var j: Dictionary = s["job"]
	var on := false
	match str(j["kind"]):
		TAG:
			if at.distance_to(j["at"]) < 1.3 + PropLibrary.size(p.current_form()).x * 0.5:
				_finish(p, s)
			return
		FORM:
			on = p.current_form() == int(j["form"]) and float(s["still"]) > 0.0
		WATCH:
			on = best <= PH.JOB_WATCH_RANGE
	if str(j["kind"]) in [TAUNT, VOICE]:
		return # (told by taunted / threw)
	var before := int(s["got"])
	s["got"] = float(s["got"]) + dt if on else (float(s["got"]) if str(j["kind"]) == WATCH else 0.0)
	if int(s["got"]) != before:
		_progress.rpc_id(p.peer_id, float(s["got"]))
	if float(s["got"]) >= float(j["need"]):
		_finish(p, s)


func _sees(h: Node, p: Node) -> bool:
	var high: float = PropLibrary.size(p.current_form()).y
	return game._blast_reaches(h.head.global_position - Vector3.UP * 0.2, [p.global_position + Vector3.UP * high * 0.5,
		p.global_position + Vector3.UP * (high + 0.02)], null)


func _bank(p: Node, s: Dictionary, n: int, why: String) -> void:
	s["jar"] = int(s["jar"]) + n
	print("[PH] daring: %s +%d (%s), %d in the jar" % [p.display_name, n, why, s["jar"]])
	_earned.rpc_id(p.peer_id, n, why, int(s["jar"]))


## The jar is opened: the player was found, or the round is over.
func pay(p: Node) -> void:
	var s: Dictionary = _state.get(p.peer_id, {})
	var n := int(s.get("jar", 0))
	if n <= 0:
		return
	s["jar"] = 0
	p.score += n
	print("[PH] daring: %s gets its %s" % [p.display_name, PH.plural(n, "point")])


## Server: what there is to do on this map from where this prop stands; one it has not had this round.
func _give(p: Node, s: Dictionary) -> void:
	var kinds := [TAG, TAG, FORM, WATCH, TAUNT]
	if p.throws_left > 0:
		kinds.append(VOICE)
	if Net.args.has("job"): # test hook
		kinds = [str(Net.args["job"])]
	kinds.shuffle()
	for k: String in kinds:
		if k != TAG and (s["had"] as Array).has(k) and not Net.args.has("job"):
			continue
		var j := _make(k, p)
		if j.is_empty():
			continue
		s["job"] = j
		s["got"] = 0.0
		(s["had"] as Array).append(k)
		print("[PH] side job for %s: %s" % [p.display_name, j["text"]])
		_job.rpc_id(p.peer_id, j)
		return
	s["wait"] = 5.0


func _make(kind: String, p: Node) -> Dictionary:
	var at: Vector3 = p.global_position
	match kind:
		TAG:
			var fakes := get_tree().get_nodes_in_group("decoy").filter(func(d: Node3D) -> bool:
				var far := d.global_position.distance_to(at)
				return far > 9.0 and far < 34.0 and absf(d.global_position.y - at.y) < 6.0)
			fakes.shuffle()
			for d: Node3D in fakes.slice(0, 6):
				var spots := MapBuilder.spawn_spots(get_world_3d().direct_space_state, d.global_position, 1, true, false)
				if spots.is_empty() or (spots[0] as Vector3).distance_to(d.global_position) > 5.0:
					continue
				var room := MapBuilder.room_at(game.map_id, spots[0] + Vector3.UP * 0.2)
				return {"kind": TAG, "need": 0.0, "at": spots[0], "text": "Take the price tag: %s" % room}
		FORM:
			var near := get_tree().get_nodes_in_group("decoy").filter(func(d: Node3D) -> bool:
				var far := d.global_position.distance_to(at)
				return far > 5.0 and far < 26.0 and int(d.get_meta("prop_id")) != p.current_form())
			if not near.is_empty():
				var id := int((near.pick_random() as Node3D).get_meta("prop_id"))
				return {"kind": FORM, "need": 6.0, "form": id, "text": "Become a %s and hold still" % PropLibrary.prop_name(id)}
		WATCH:
			return {"kind": WATCH, "need": 6.0, "text": "Stay within %d m of a hunter" % roundi(PH.JOB_WATCH_RANGE)}
		TAUNT:
			return {"kind": TAUNT, "need": 0.0, "text": "Taunt with a hunter within %d m" % roundi(PH.JOB_TAUNT_RANGE)}
		VOICE:
			return {"kind": VOICE, "need": 0.0, "text": "Throw your voice"}
	return {}


func _finish(p: Node, s: Dictionary) -> void:
	s["job"] = {}
	s["done"] = int(s["done"]) + 1
	s["wait"] = PH.JOB_NEXT
	_job.rpc_id(p.peer_id, {})
	_bank(p, s, PH.SCORE_JOB, "Side job")


## Server: this prop taunted by hand, or threw its voice.
func taunted(p: Node) -> void:
	var s: Dictionary = _state.get(p.peer_id, {})
	if s.is_empty() or str((s["job"] as Dictionary).get("kind", "")) != TAUNT:
		return
	for h in game.all_players():
		if h.team == PH.Team.HUNTER and h.alive and h.global_position.distance_to(p.global_position) <= PH.JOB_TAUNT_RANGE:
			_finish(p, s)
			return


func threw(p: Node) -> void:
	var s: Dictionary = _state.get(p.peer_id, {})
	if not s.is_empty() and str((s["job"] as Dictionary).get("kind", "")) == VOICE:
		_finish(p, s)


# ------------------------------------------------------------------ the player it is for

@rpc("authority", "call_local", "reliable")
func _job(j: Dictionary) -> void:
	job = j
	if not job.is_empty():
		job["got"] = 0.0
		job["since"] = Time.get_ticks_msec()
	_drop_tag()
	if str(job.get("kind", "")) == TAG and DisplayServer.get_name() != "headless":
		_tag = _make_tag(job["at"])


@rpc("authority", "call_local", "unreliable_ordered")
func _progress(got: float) -> void:
	if not job.is_empty():
		job["got"] = got


@rpc("authority", "call_local", "reliable")
func _earned(n: int, why: String, total: int) -> void:
	jar = total
	last = "%s  +%d" % [why, n]
	last_ms = Time.get_ticks_msec()
	print("[PH] %s: %s (%d in the jar)" % [Net.local_name, last, jar])
	Sfx.play_ui(self, "lured", -11.0)


func _drop_tag() -> void:
	if _tag != null:
		_tag.queue_free()
		_tag = null


## A yellow price tag on a string, standing in the air; only whoever has to take it sees it.
func _make_tag(at: Vector3) -> Node3D:
	var root := Node3D.new()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = UiTheme.FLUORO
	paper.roughness = 0.75
	paper.emission_enabled = true
	paper.emission = UiTheme.FLUORO
	paper.emission_energy_multiplier = 0.35
	var card := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.22, 0.3, 0.012)
	card.mesh = b
	card.material_override = paper
	root.add_child(card)
	var top := MeshInstance3D.new()
	var roof := PrismMesh.new()
	roof.size = Vector3(0.22, 0.09, 0.012)
	top.mesh = roof
	top.material_override = paper
	top.position.y = 0.195
	root.add_child(top)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.014
	t.outer_radius = 0.024
	ring.mesh = t
	ring.rotation_degrees.x = 90.0
	ring.position = Vector3(0, 0.2, 0)
	ring.material_override = Weapons.material("steel")
	root.add_child(ring)
	for side: float in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = "SALE\n-50%"
		l.font = UiTheme.marker()
		l.font_size = 64
		l.pixel_size = 0.0011
		l.modulate = UiTheme.RED
		l.outline_size = 0
		l.position = Vector3(0, 0, 0.008 * side)
		l.rotation.y = 0.0 if side > 0.0 else PI
		root.add_child(l)
	add_child(root)
	root.global_position = at + Vector3.UP * 0.55
	root.set_meta("y", root.position.y)
	return root
