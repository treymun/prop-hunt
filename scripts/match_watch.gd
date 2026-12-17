class_name MatchWatch
extends Node
## For watching whole matches (tools/watch_match.py starts them). Only with the options: --observe=FILE.jsonl (server: everybody, 4 times a second),
## --film=DIR[,seconds] (this window: a picture every S seconds, named by phase and clock), --spikes[=MS] (pictures that took longer than 45 ms, or MS).

var game: Node
var _f: FileAccess
var _t := 0.0
var _film_t := 0.0
var _film_every := 1.0
var _film_dir := ""
var _n := 0
var _last_phase := -1
var _phase_t := 0.0
var _shot_seen := {}
const KINDS := ["canvas", "mesh", "surface", "draw", "specialized"]
var _made := [0, 0, 0, 0, 0]
var _tick := 0 # usec: the real clock, because the engine never reports more than 133 ms for a picture


static func start(g: Node) -> void:
	var a: Dictionary = Net.args
	if not (a.has("observe") or a.has("film") or a.has("spikes")):
		return
	var w := MatchWatch.new()
	w.game = g
	g.add_child(w)


func _ready() -> void:
	if Net.args.has("observe"):
		_f = FileAccess.open(str(Net.args["observe"]), FileAccess.WRITE)
	if Net.args.has("film"):
		var v := str(Net.args["film"]).split(",")
		_film_dir = v[0]
		DirAccess.make_dir_recursive_absolute(_film_dir)
		if v.size() > 1:
			_film_every = float(v[1])


func _process(delta: float) -> void:
	_phase_t += delta
	if game.phase != _last_phase:
		_last_phase = game.phase
		_phase_t = 0.0
	var now := Time.get_ticks_usec()
	var took := float(now - _tick) / 1000.0 if _tick > 0 else 0.0
	_tick = now
	if Net.args.has("spikes") and took > (45.0 if str(Net.args["spikes"]).to_float() <= 1.0 else str(Net.args["spikes"]).to_float()):
		print("[PH] hitch %d ms, %s %.1f s in, round %d%s" % [roundi(took), PH.phase_name(game.phase), _phase_t, game.round_num, _compiled()])
	if _film_dir != "" and not Sfx._quitting:
		_film_t -= delta
		if _film_t <= 0.0:
			_film_t = _film_every
			_shoot()
	if _f:
		_t -= delta
		if _t <= 0.0:
			_t = 0.25
			_note()


## What the graphics card had to be taught since the last such line (a new pipeline takes 5 to 1500 ms the first time on a PC).
func _compiled() -> String:
	var out := ""
	for i in KINDS.size():
		var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS + i)
		if n > _made[i]:
			out += ", %d %s" % [n - _made[i], KINDS[i]]
		_made[i] = n
	return "" if out == "" else " - new pipelines: " + out.substr(2)


func _shoot() -> void:
	await RenderingServer.frame_post_draw
	if Sfx._quitting or not is_inside_tree():
		return
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var me: Node = game.local_player()
	var side := "x"
	if me:
		side = {PH.Team.HUNTER: "h", PH.Team.PROP: "p"}.get(me.team, "n")
		if not me.alive:
			side += "dead"
		elif me.armed:
			side += "armed"
	_n += 1
	var name_ := "%s/r%d_%04d_%s_%05.1f_%s.jpg" % [_film_dir, game.round_num, _n, PH.phase_name(game.phase).replace(" ", ""), _phase_t, side]
	# Written here, not on a worker thread: a window that quit while one was being written crashed (1.37.0). The time it takes
	# is not counted as a hitch.
	var t0 := Time.get_ticks_usec()
	img.save_jpg(name_, 0.82)
	_tick += Time.get_ticks_usec() - t0


func _note() -> void:
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var rows: Array = []
	var ps: Array = game.all_players()
	for p in ps:
		var row := {"id": p.peer_id, "n": str(p.display_name), "team": p.team, "alive": p.alive, "armed": p.armed, "hp": p.health, "max": p.max_health,
			"pos": [snappedf(p.global_position.x, 0.01), snappedf(p.global_position.y, 0.01), snappedf(p.global_position.z, 0.01)],
			"form": p.current_form(), "freeze": p.freezing, "score": p.score, "room": MapBuilder.room_at(game.map_id, p.global_position),
			"ak": p.ak_ammo, "scan": p.scanner_uses, "gren": p.grenades_left, "kit": p.kit, "kitn": p.kit_uses, "clones": p.clones_left, "throws": p.throws_left}
		if p.team == PH.Team.PROP and p.alive:
			var best := 999.0
			var seen := false
			for h in ps:
				if h.team == PH.Team.HUNTER and h.alive:
					var d: float = h.global_position.distance_to(p.global_position)
					best = minf(best, d)
					var eye: Vector3 = h.global_position + Vector3.UP * 1.6
					var to: Vector3 = p.global_position + Vector3.UP * 0.4
					var q := PhysicsRayQueryParameters3D.create(eye, to, PH.LAYER_WORLD)
					q.exclude = [p.get_rid(), h.get_rid()]
					var hit := space.intersect_ray(q)
					var clear: bool = hit.is_empty() or (hit["position"] as Vector3).distance_to(to) < 0.5
					var fwd := Basis.from_euler(Vector3(h.sync_look.x, h.sync_look.y, 0)) * Vector3.FORWARD
					if clear and fwd.angle_to(to - eye) < deg_to_rad(45.0):
						seen = true
			row["near"] = snappedf(best, 0.1)
			row["seen"] = seen
		rows.append(row)
	_f.store_line(JSON.stringify({"ms": Time.get_ticks_msec(), "phase": game.phase, "left": snappedf(game.time_left, 0.1), "round": game.round_num, "map": game.map_id,
		"ls": game.last_stand_id, "p": rows}))
	_f.flush()
