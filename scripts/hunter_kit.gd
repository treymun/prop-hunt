class_name HunterKit
extends Node3D
## One extra tool for each hunter, picked with the number keys while the props hide (1.27.0). A child of the game
## on every peer: the owner asks, the server decides, everyone sees and hears what it does.

const NONE := -1
const GRENADE := 0
const VEST := 1
const WHISTLE := 2
const SENSOR := 3
const NAMES := ["Second grenade", "Vest", "Whistle", "Motion sensors"]
const STEP := 0.25 # s between two looks of the server at the sensors

var game: Node
var _asked_round := -1 # owner: the round our remembered pick was sent for
var _sensors: Array = [] # every peer: {"id", "node", "lamp", "by", "flash"}; server also "was", "beep_ms"
var _seq := 0
var _next_ms := {} # server: peer -> when the tool may be used again
var whistle_ms := -100000 # this player: when they last blew the whistle (the HUD counts down to the next)
var _where := {} # server: prop -> where it was at the last look
var _t := 0.0


## What a tool does, in a few words (the card on the waiting board, the help page).
static func text(kind: int, grenades := 1) -> String:
	match kind:
		GRENADE:
			return "%s grenades instead of %s." % [_count(grenades + 1), _count(grenades).to_lower()]
		VEST:
			return "%d more health: room for a few wrong shots. Cracks loudly when the sniper hits it." % PH.VEST_HEALTH
		WHISTLE:
			return "The nearest prop within %d m has to answer. %s, %d s apart." % [roundi(PH.WHISTLE_RANGE), _times(PH.WHISTLE_USES), roundi(PH.WHISTLE_COOLDOWN)]
		SENSOR:
			return "Stick %d of them anywhere. They beep when a prop moves within %d m, even slowly. Take one back to move it." % [PH.SENSOR_USES, roundi(PH.SENSOR_RANGE)]
	return ""


static func _count(n: int) -> String:
	return ["None", "One", "Two", "Three", "Four", "Five"][n] if n >= 0 and n <= 5 else str(n)


## Seconds until this player's whistle may blow again (0 = now).
func whistle_wait() -> float:
	return maxf(PH.WHISTLE_COOLDOWN - (Time.get_ticks_msec() - whistle_ms) / 1000.0, 0.0)


static func _times(n: int) -> String:
	return "Once" if n == 1 else ("Twice" if n == 2 else "%d times" % n)


static func uses(kind: int) -> int:
	return PH.WHISTLE_USES if kind == WHISTLE else (PH.SENSOR_USES if kind == SENSOR else 0)


func _process(delta: float) -> void:
	for s in _sensors:
		var flash := maxf(float(s["flash"]) - delta, 0.0)
		s["flash"] = flash
		var idle := 0.6 if posmod(Time.get_ticks_msec() + int(s["id"]) * 370, 1600) < 120 else 0.06
		(s["lamp"] as StandardMaterial3D).emission_energy_multiplier = 6.0 if flash > 0.0 and fmod(flash, 0.2) < 0.12 else idle
	var me: Node = game.local_player()
	if me != null and Net.args.has("kit-test") and game.phase == PH.Phase.HUNTING and fmod(game.time_left, 6.0) < delta: # test hook
		use(me)
	if me == null or me.team != PH.Team.HUNTER or game.phase != PH.Phase.HIDING or _asked_round == game.round_num or game.gunning():
		return
	_asked_round = game.round_num
	if Net.args.has("kit"): # test hook: --kit=N
		pick(int(Net.args["kit"]), false)
	elif Net.args.has("practice-bot"):
		pick(randi() % NAMES.size(), false)
	elif not Net.args.has("bot"): # (the test bot of the smoke scenarios keeps to the plain gear)
		pick(Settings.hunter_kit, false)


# ------------------------------------------------------------------ the hunter it belongs to

## Owner: choose this round's tool (number keys under the blindfold).
func pick(kind: int, by_hand := true) -> void:
	var me: Node = game.local_player()
	if me == null or me.team != PH.Team.HUNTER or game.phase != PH.Phase.HIDING or kind < 0 or kind >= NAMES.size() or game.gunning():
		return
	if by_hand:
		if kind == me.kit:
			return
		Sfx.play_ui(self, "weapon_switch", -6.0)
		if Settings.hunter_kit != kind:
			Settings.hunter_kit = kind
			if not Net.args.has("name"):
				Settings.save()
	_ask.rpc_id(1, kind)


## Owner: the tool key.
func use(p: Node) -> void:
	if not p.alive or p.team != PH.Team.HUNTER or game.phase != PH.Phase.HUNTING:
		return
	if p.kit_uses <= 0 and not (p.kit == SENSOR and _own_near(p) != null):
		return
	if p.kit == WHISTLE:
		if whistle_wait() > 0.0:
			return
		whistle_ms = Time.get_ticks_msec()
	_use.rpc_id(1)


## The sensor of this hunter within reach to take back, or null.
func _own_near(p: Node) -> Variant:
	for s in _sensors:
		if int(s["by"]) == p.peer_id and (s["node"] as Node3D).global_position.distance_to(p.global_position + Vector3.UP * 0.9) < PH.SENSOR_PICKUP:
			return s
	return null


# ------------------------------------------------------------------ server

@rpc("any_peer", "call_local", "reliable")
func _ask(kind: int) -> void:
	if not multiplayer.is_server():
		return
	var p: Node = game.get_player(multiplayer.get_remote_sender_id())
	if p == null or p.team != PH.Team.HUNTER or not p.alive or game.phase != PH.Phase.HIDING or kind < 0 or kind >= NAMES.size() or game.gunning():
		return
	give(p, kind)
	print("[PH] %s takes along: %s" % [p.display_name, NAMES[kind]])


## Server: the tool and all that goes with it; NONE takes it away again.
func give(p: Node, kind: int) -> void:
	p.kit = kind
	p.kit_uses = uses(kind)
	p.grenades_left = int(game.rule("grenades")) + (1 if kind == GRENADE else 0)
	p.max_health = int(game.rule("hunter_health")) + (PH.VEST_HEALTH if kind == VEST else 0)
	p.health = p.max_health


@rpc("any_peer", "call_local", "reliable")
func _use() -> void:
	if not multiplayer.is_server():
		return
	var p: Node = game.get_player(multiplayer.get_remote_sender_id())
	if p == null or p.team != PH.Team.HUNTER or not p.alive or game.phase != PH.Phase.HUNTING or game.duel.holding():
		return
	var now := Time.get_ticks_msec()
	if now < int(_next_ms.get(p.peer_id, 0)):
		return
	if p.kit == SENSOR: # (1.32.0) standing at one of their own: it comes back off the wall
		var s: Variant = _own_near(p)
		if s != null:
			_next_ms[p.peer_id] = now + 500
			p.kit_uses += 1
			_unstuck.rpc(int(s["id"]))
			print("[PH] %s takes a sensor back (%d left)" % [p.display_name, p.kit_uses])
			return
	if p.kit_uses <= 0:
		return
	if p.kit == WHISTLE:
		_next_ms[p.peer_id] = now + int(PH.WHISTLE_COOLDOWN * 1000.0)
		p.kit_uses -= 1
		_whistle(p)
	elif p.kit == SENSOR:
		_next_ms[p.peer_id] = now + 500
		_stick(p)


func _whistle(p: Node) -> void:
	_blown.rpc(p.peer_id)
	var best: Node = null
	var far := PH.WHISTLE_RANGE
	for q in game.all_players():
		if q.team == PH.Team.PROP and q.alive and not q.armed:
			var d: float = q.global_position.distance_to(p.global_position)
			if d <= far:
				far = d
				best = q
	print("[PH] %s blows the whistle: %s" % [p.display_name,
		"nobody near" if best == null else "%s answers from %.0f m" % [best.display_name, far]])
	if best == null:
		game._notify.rpc_id(p.peer_id, "no_answer")
		return
	get_tree().create_timer(0.9).timeout.connect(_answer.bind(best.peer_id, game.round_num))


func _answer(peer: int, for_round: int) -> void:
	var q: Node = game.get_player(peer)
	if q != null and game.round_num == for_round and q.alive and not q.armed:
		q.server_taunt(false, 0, "whistle")


## Server: the sensor goes where the hunter looks, or on the floor in front of them.
func _stick(p: Node) -> void:
	var space := get_world_3d().direct_space_state
	var from: Vector3 = p.camera.global_position
	var ahead: Vector3 = -p.camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + ahead * PH.SENSOR_REACH, PH.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		var flat := Vector3(ahead.x, 0, ahead.z).normalized() * 0.6
		q.to = from + flat
		if not space.intersect_ray(q).is_empty():
			flat = Vector3.ZERO
		q.from = from + flat
		q.to = q.from + Vector3.DOWN * 3.0
		hit = space.intersect_ray(q)
	# Never on a thing: it could be a player, or be shot to pieces.
	if hit.is_empty() or (hit["collider"] as Node).is_in_group("decoy"):
		game._notify.rpc_id(p.peer_id, "no_grip")
		return
	p.kit_uses -= 1
	_seq += 1
	_stuck.rpc(_seq, hit["position"], hit["normal"], p.peer_id)
	print("[PH] %s sticks a sensor in %s (%d left)" % [p.display_name, MapBuilder.room_at(game.map_id, hit["position"]), p.kit_uses])


## Server, every frame of the hunt: does anything alive move near a sensor?
func tick(delta: float) -> void:
	_t += delta
	if _t < STEP:
		return
	var dt := _t
	_t = 0.0
	if _sensors.is_empty():
		return
	var now := Time.get_ticks_msec()
	if Net.args.has("kit-near") and now > int(_next_ms.get(0, 0)): # test hook (smoke KT): the props hop about by a sensor with room around it
		_next_ms[0] = now + 3000
		var spots := []
		for s in _sensors:
			if spots.is_empty():
				spots.assign(MapBuilder.spawn_spots(get_world_3d().direct_space_state, (s["node"] as Node3D).global_position, 4, true, false))
		for q in game.all_players():
			if q.team == PH.Team.PROP and q.alive and not spots.is_empty():
				q.reset_to.rpc_id(q.peer_id, spots.pick_random(), 0.0)
	for p in game.all_players():
		if p.team != PH.Team.PROP or not p.alive:
			continue
		var at: Vector3 = p.global_position
		var moved: float = at.distance_to(_where.get(p.peer_id, at))
		_where[p.peer_id] = at
		if moved < PH.SENSOR_SPEED * dt:
			continue
		for s in _sensors:
			var eye: Vector3 = (s["node"] as Node3D).global_position
			if now < int(s.get("next_ms", 0)) or eye.distance_to(at) > PH.SENSOR_RANGE:
				continue
			var high: float = p._form_height(p.current_form())
			if not game._blast_reaches(eye - Vector3.UP * 0.2 + (s["node"] as Node3D).global_transform.basis.y * 0.06,
					[at + Vector3.UP * high * 0.5, at + Vector3.UP * high], null):
				continue
			s["next_ms"] = now + int(PH.SENSOR_PAUSE * 1000.0)
			_beep.rpc(int(s["id"]))
			print("[PH] sensor %d in %s: %s moved" % [s["id"], MapBuilder.room_at(game.map_id, eye), p.display_name])


# ------------------------------------------------------------------ what everybody sees and hears

@rpc("authority", "call_local", "reliable")
func _blown(peer: int) -> void:
	var p: Node = game.get_player(peer)
	if p != null:
		Sfx.play_at(game, "whistle", p.global_position + Vector3.UP * 1.6, 2.0, 12.0)


@rpc("authority", "call_local", "reliable")
func _stuck(id: int, at: Vector3, normal: Vector3, by: int) -> void:
	var node := _make()
	add_child(node)
	var side := normal.cross(Vector3.FORWARD if absf(normal.z) < 0.9 else Vector3.RIGHT).normalized()
	node.global_transform = Transform3D(Basis(side, normal, side.cross(normal)), at)
	_sensors.append({"id": id, "node": node, "lamp": node.get_meta("lamp"), "by": by, "flash": 0.6})
	Sfx.play_at(game, "sensor_place", at, -4.0, 5.0)


@rpc("authority", "call_local", "reliable")
func _beep(id: int) -> void:
	for s in _sensors:
		if int(s["id"]) != id:
			continue
		var at: Vector3 = (s["node"] as Node3D).global_position
		s["flash"] = 1.0
		Sfx.play_at(game, "sensor_beep", at, 0.0, 9.0)
		game.taunt_log.append([at, Time.get_ticks_msec()]) # practice-bot hunters hear it
		var me: Node = game.local_player()
		if me != null and me.team == PH.Team.HUNTER and me.alive:
			Mischief.mark(game, at + Vector3.UP * 0.5, 2.0)
			if int(s["by"]) == me.peer_id:
				game.notice("Motion sensor (%s): something moved!" % MapBuilder.room_at(game.map_id, at))


@rpc("authority", "call_local", "reliable")
func _unstuck(id: int) -> void:
	for i in range(_sensors.size() - 1, -1, -1):
		if int(_sensors[i]["id"]) == id:
			var at: Vector3 = (_sensors[i]["node"] as Node3D).global_position
			(_sensors[i]["node"] as Node).queue_free()
			_sensors.remove_at(i)
			Sfx.play_at(game, "sensor_place", at, -6.0, 4.0)


## Everyone, when a round is over: pick the sensors up again.
func clear() -> void:
	for s in _sensors:
		(s["node"] as Node).queue_free()
	_sensors.clear()
	_where.clear()
	_next_ms.clear()


## A sensor: a palm-sized puck with a rubber foot, a grille of slots and a red dome.
static func _make() -> Node3D:
	var root := Node3D.new()
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(0.75, 0.06, 0.05)
	lamp.roughness = 0.25
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.12, 0.08)
	root.set_meta("lamp", lamp)
	if DisplayServer.get_name() == "headless":
		return root
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(0.93, 0.72, 0.12)
	shell.roughness = 0.55
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.09, 0.09, 0.1)
	dark.roughness = 0.8
	_disc(root, 0.074, 0.078, 0.01, 0.005, dark)
	_disc(root, 0.056, 0.07, 0.026, 0.023, shell)
	_disc(root, 0.036, 0.038, 0.006, 0.039, dark)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.026
	ball.height = 0.026
	ball.is_hemisphere = true
	ball.radial_segments = 24
	ball.rings = 10
	dome.mesh = ball
	dome.material_override = lamp
	dome.position.y = 0.042
	root.add_child(dome)
	for i in 8: # slots around the slope
		var slot := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.016, 0.005, 0.004)
		slot.mesh = b
		slot.material_override = dark
		var a := TAU * i / 8.0
		slot.position = Vector3(cos(a) * 0.0645, 0.022, sin(a) * 0.0645)
		slot.rotation = Vector3(0, -a + PI * 0.5, 0)
		root.add_child(slot)
	return root


static func _disc(root: Node3D, top: float, bottom: float, high: float, y: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = high
	c.radial_segments = 32
	c.rings = 1
	m.mesh = c
	m.material_override = mat
	m.position.y = y
	root.add_child(m)
