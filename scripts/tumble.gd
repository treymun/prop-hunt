class_name Tumble
extends Node
## Fake props that fall over when they are shot or blown up (1.27.0). The server lets a rigid body do the falling
## and tells everybody where the thing is, so it ends up in the same place on every screen and can be walked into,
## shot and copied there. At the next round everything stands where it belongs again.
##
## Never gives a player away: only things a hunter has shot themselves fall. A blast throws those about, and only
## rocks everything else, real or fake (game._jolt_decoys). Heavy things, things with something standing on them
## and things wedged in between others rock and stay. Look-alike goods fall too, copies of players (clones) don't.

const MOST_KG := 26.0
const AT_ONCE := 10 # bodies falling at the same time
const LIFE := 5.0 # s before it has to lie still...
const LIFE_MOST := 9.0 # ...and for something still rolling
const SEND := 0.05 # s between two messages while something falls
const BULLET := 13.0 # kg m/s; far more than a real one, things should go over
const PELLET := 4.5
const SNIPED := 40.0
const BLAST := 70.0
const FASTEST := 4.2 # m/s

var game: Node
var _list := {} # every peer: id -> {"node", "home": Transform3D, "layer": int, "to": Transform3D, "moving": bool}
var _early := {} # id -> [path, map, where it lies or null]: told before our copy of the map was there
var _ids := {} # server: instance id of a thing -> its id here
var _bodies: Array = [] # server: {"id", "node", "rigid", "age", "still", "thud"}
var _shot := {} # server: instance ids of the fakes a hunter shot this round
var _seq := 0
var _t := 0.0


## Every peer, when the next round begins: all back in their places.
func restore() -> void:
	for b in _bodies:
		if is_instance_valid(b["rigid"]):
			b["rigid"].queue_free()
	_bodies.clear()
	for id in _list:
		var e: Dictionary = _list[id]
		if is_instance_valid(e["node"]) and (e["node"] as Node).is_inside_tree(): # (a new map has new ones)
			(e["node"] as Node3D).global_transform = e["home"]
			(e["node"] as CollisionObject3D).collision_layer = e["layer"]
	if not _list.is_empty():
		print("[PH] %d things stand up again" % _list.size())
	_list.clear()
	_early.clear()
	_ids.clear()
	_shot.clear()


# ------------------------------------------------------------------ server

## A hunter's shot hit this fake at `at`; `push` = which way and how hard (kg m/s).
func shot(c: Object, at: Vector3, push: Vector3) -> void:
	if not (c is StaticBody3D) or (c as Node).is_in_group("clone"):
		return
	_shot[c.get_instance_id()] = true
	_knock(c, at, push)


## A grenade went off: what hunters have shot before flies.
func blast(pos: Vector3) -> void:
	for key in _shot.keys():
		var c := instance_from_id(key) as StaticBody3D
		if c == null:
			continue
		var mid := c.global_transform * Vector3(0, PropLibrary.size(HitShape.form_of(c)).y * 0.5, 0)
		var away := mid - pos
		var reach := PH.GRENADE_RADIUS * 1.2
		if away.length() > reach or not game._blast_reaches(pos, [mid, mid + Vector3.UP * 0.2], c):
			continue
		_knock(c, mid - Vector3.UP * 0.1, (away.normalized() + Vector3.UP * 0.7).normalized() * BLAST * (1.0 - away.length() / reach * 0.7))


## Test hook (--tumble-test, server): a few light fakes near `pos` get a shot from the side.
func test(pos: Vector3) -> void:
	var near := get_tree().get_nodes_in_group("decoy").filter(func(d: Node3D) -> bool:
		return d is StaticBody3D and not d.is_in_group("clone") and PropFeel.kilos(HitShape.form_of(d)) < MOST_KG * 0.6 \
			and free_to_fall(d, HitShape.form_of(d)))
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos))
	for d: StaticBody3D in near.slice(0, 4):
		shot(d, d.global_position + Vector3.UP * PropLibrary.size(HitShape.form_of(d)).y * 0.9, Vector3(0.8, 0, 0.6) * BULLET)
	if not near.is_empty():
		var d: Node3D = near[0]
		get_tree().create_timer(6.0).timeout.connect(func() -> void:
			print("[PH] test hook: blast next to %s" % PropLibrary.prop_name(HitShape.form_of(d)))
			blast(d.global_position + Vector3(0.7, 0.3, 0.0)))


func _knock(c: StaticBody3D, at: Vector3, push: Vector3) -> void:
	var form := HitShape.form_of(c)
	if form < 0 or push.length() < 0.01:
		return
	var kg := PropFeel.kilos(form)
	push = push.limit_length(FASTEST * kg)
	for b in _bodies:
		if b["node"] == c:
			_push(b["rigid"], at, push * 0.6)
			return
	if kg > MOST_KG or push.length() / kg < 0.35 or _bodies.size() >= AT_ONCE or not free_to_fall(c, form):
		_rock.rpc(str(c.get_path()), push.normalized(), clampf(push.length() / kg * 0.06, 0.015, 0.12))
		return
	var id := int(_ids.get(c.get_instance_id(), 0))
	if id == 0:
		_seq += 1
		id = _seq
		_ids[c.get_instance_id()] = id
	_start.rpc(id, str(c.get_path()), game.map_id)
	var r := body_for(form)
	add_child(r)
	r.global_transform = c.global_transform
	_push(r, at, push)
	var b := {"id": id, "node": c, "rigid": r, "age": 0.0, "still": 0.0, "thud": 0}
	r.body_entered.connect(func(_other: Node) -> void: _landed(b))
	_bodies.append(b)
	print("[PH] %s falls (%.1f kg, %d falling)" % [PropLibrary.prop_name(form), kg, _bodies.size()])


static func _push(r: RigidBody3D, at: Vector3, push: Vector3) -> void:
	r.sleeping = false
	r.apply_impulse(push + Vector3.UP * push.length() * 0.12, at - r.global_position)


## Nothing on top of it, and not stuck in anything.
func free_to_fall(c: StaticBody3D, form: int) -> bool:
	var s := PropLibrary.size(form)
	var space := c.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	q.shape = box
	q.exclude = [c.get_rid()]
	var room := c.global_transform * AABB(Vector3(-s.x * 0.5, 0, -s.z * 0.5), s) # (it may be lying down by now)
	box.size = Vector3(room.size.x * 0.85, 0.04, room.size.z * 0.85)
	q.transform = Transform3D(Basis.IDENTITY, room.get_center() + Vector3.UP * (room.size.y * 0.5 + 0.03))
	q.collision_mask = PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS
	if not space.intersect_shape(q, 1).is_empty():
		return false
	box.size = Vector3(maxf(s.x - 0.06, s.x * 0.8), maxf(s.y - 0.06, s.y * 0.7), maxf(s.z - 0.06, s.z * 0.8))
	q.transform = c.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0))
	q.collision_mask = PH.LAYER_WORLD | PH.LAYER_PLAYERS
	return space.intersect_shape(q, 1).is_empty()


## The body that does the falling for prop `form`.
static func body_for(form: int) -> RigidBody3D:
	var s := PropLibrary.size(form)
	var r := RigidBody3D.new()
	r.mass = maxf(PropFeel.kilos(form), 0.2)
	r.collision_layer = 0
	r.collision_mask = PH.LAYER_WORLD | PH.LAYER_PLAYERS
	r.continuous_cd = true
	r.contact_monitor = true
	r.max_contacts_reported = 4
	var style := PropFeel.move_style(form)
	var m := PhysicsMaterial.new()
	m.friction = 0.45 if PropFeel.material(form) in ["metal", "plastic", "glass"] else 0.75
	m.bounce = 0.55 if style == "roll" and PropFeel.kilos(form) < 5.0 else (0.05 if PropFeel.material(form) == "cloth" else 0.16)
	r.physics_material_override = m
	r.linear_damp = 0.15
	r.angular_damp = 1.2 if style == "roll" else 0.7
	r.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	r.center_of_mass = Vector3(0, s.y * 0.46, 0)
	var cs := CollisionShape3D.new()
	cs.position.y = s.y * 0.5
	var shape := PropLibrary.shape(form)
	if style == "roll":
		var ball := SphereShape3D.new()
		ball.radius = minf(s.x, s.y) * 0.5
		shape = ball
	elif shape is CylinderShape3D: # (the physics engine is better with corners)
		var pts := PackedVector3Array()
		for i in 14:
			var a := TAU * i / 14.0
			for y: float in [-0.5, 0.5]:
				pts.append(Vector3(cos(a) * s.x * 0.5, y * s.y, sin(a) * s.x * 0.5))
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		shape = hull
	cs.shape = shape
	r.add_child(cs)
	return r


func _landed(b: Dictionary) -> void:
	var r: RigidBody3D = b["rigid"]
	var v := r.linear_velocity.length()
	var now := Time.get_ticks_msec()
	if v > 0.9 and now - int(b["thud"]) > 220 and float(b["age"]) > 0.08:
		b["thud"] = now
		_thud.rpc(int(b["id"]), clampf(v / 5.0, 0.15, 1.0))


func _physics_process(delta: float) -> void:
	if _bodies.is_empty():
		return
	_t += delta
	var news := PackedFloat32Array()
	for b: Dictionary in _bodies.duplicate():
		var c: Node3D = b["node"] if is_instance_valid(b["node"]) and (b["node"] as Node).is_inside_tree() else null
		var r: RigidBody3D = b["rigid"]
		if c == null:
			r.queue_free()
			_bodies.erase(b)
			continue
		b["age"] = float(b["age"]) + delta
		c.global_transform = r.global_transform
		var lazy := r.linear_velocity.length() < 0.07 and r.angular_velocity.length() < 0.2
		b["still"] = float(b["still"]) + delta if lazy else 0.0
		var e: Dictionary = _list[int(b["id"])]
		if r.global_position.y < (e["home"] as Transform3D).origin.y - 14.0: # out of the world: it was never here
			_stop.rpc(int(b["id"]), e["home"], true)
		elif (float(b["age"]) > 0.4 and (r.sleeping or float(b["still"]) > 0.25)) or float(b["age"]) > (LIFE if r.linear_velocity.length() < 0.8 else LIFE_MOST):
			_stop.rpc(int(b["id"]), r.global_transform, true)
		else:
			if _t >= SEND:
				var q := r.global_basis.get_rotation_quaternion()
				news.append_array([float(b["id"]), r.global_position.x, r.global_position.y, r.global_position.z, q.x, q.y, q.z, q.w])
			continue
		r.queue_free()
		_bodies.erase(b)
	if _t >= SEND:
		_t = 0.0
		if not news.is_empty():
			_go.rpc(news)


## Somebody joined in the middle of a round: what lies where.
func tell(peer: int) -> void:
	for id in _list:
		var e: Dictionary = _list[id]
		if is_instance_valid(e["node"]) and (e["node"] as Node).is_inside_tree():
			_start.rpc_id(peer, id, str((e["node"] as Node).get_path()), game.map_id)
			if not e["moving"]:
				_stop.rpc_id(peer, id, (e["node"] as Node3D).global_transform, false)


# ------------------------------------------------------------------ every peer

@rpc("authority", "call_local", "reliable")
func _start(id: int, path: String, map: int) -> void:
	if not _map_is_here(map):
		_early[id] = [path, map, null]
		return
	var c := get_node_or_null(NodePath(path)) as StaticBody3D
	if c == null:
		return
	if not _list.has(id):
		_list[id] = {"node": c, "home": c.global_transform, "layer": c.collision_layer, "to": c.global_transform, "moving": true}
	_list[id]["moving"] = true
	c.collision_layer = PH.LAYER_SHOTS # nobody is shoved about by it on the way


@rpc("authority", "call_remote", "unreliable_ordered")
func _go(news: PackedFloat32Array) -> void:
	for i in range(0, news.size() - 7, 8):
		var e: Dictionary = _list.get(int(news[i]), {})
		if not e.is_empty() and e["moving"]:
			e["to"] = Transform3D(Basis(Quaternion(news[i + 4], news[i + 5], news[i + 6], news[i + 7]).normalized()),
				Vector3(news[i + 1], news[i + 2], news[i + 3]))


@rpc("authority", "call_local", "reliable")
func _stop(id: int, at: Transform3D, _fresh: bool) -> void:
	if _early.has(id):
		_early[id][2] = at
		return
	var e: Dictionary = _list.get(id, {})
	if e.is_empty() or not is_instance_valid(e["node"]):
		return
	e["to"] = at
	e["moving"] = false
	e["rest"] = 0.0
	var c: StaticBody3D = e["node"]
	if multiplayer.is_server():
		c.global_transform = at


@rpc("authority", "call_local", "unreliable")
func _thud(id: int, how: float) -> void:
	var e: Dictionary = _list.get(id, {})
	if e.is_empty() or not is_instance_valid(e["node"]) or DisplayServer.get_name() == "headless":
		return
	var c: Node3D = e["node"]
	var form := HitShape.form_of(c)
	var soft := PropFeel.material(form) in ["cloth", "paper", "plant"]
	var big := clampf(PropFeel.heft(form) * 8.0, 0.0, 5.0)
	Sfx.play_at(game, "topple_soft" if soft else "topple", c.global_position, lerpf(-16.0, -4.0, how) + big, 5.0)
	var s := PropLibrary.size(form)
	if how > 0.3 and maxf(s.x, s.y) > 0.5:
		Fx.floor_dust(game, c.global_position, minf(maxf(s.x, s.z), 0.8), how * 0.7)


@rpc("authority", "call_local", "unreliable")
func _rock(path: String, way: Vector3, how: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var c := get_node_or_null(NodePath(path)) as Node3D
	var vis: Node3D = c.get_node_or_null("Visual") if c != null else null
	if vis != null:
		Fx.rock(vis, way, how)


## Somebody who joins in the middle of a round hears what lies where before their map is built.
func _map_is_here(map: int) -> bool:
	return game.map_id == map and game.map_is_built()


func _process(delta: float) -> void:
	for id in _early.keys():
		var w: Array = _early[id]
		if _map_is_here(w[1]):
			_early.erase(id)
			_start(id, w[0], w[1])
			if w[2] != null:
				_stop(id, w[2], false)
	for id in _list:
		var e: Dictionary = _list[id]
		if not is_instance_valid(e["node"]) or not (e["node"] as Node).is_inside_tree() or e.get("done", false) and not e["moving"]:
			continue
		var c: StaticBody3D = e["node"]
		e["done"] = false
		if not multiplayer.is_server():
			c.global_transform = c.global_transform.interpolate_with(e["to"], 1.0 - exp(-20.0 * delta))
		if e["moving"]:
			continue
		e["rest"] = float(e["rest"]) + delta
		if float(e["rest"]) > 0.35: # it lies: solid again, as soon as nobody stands in it
			c.global_transform = e["to"]
			if _anybody_in(c):
				continue
			c.collision_layer = e["layer"]
			e["done"] = true
			var p := c.global_position
			var up := c.global_basis.y
			print("[PH] fell: %s #%d lies at %.1f %.1f %.1f, leaning %d" % [PropLibrary.prop_name(HitShape.form_of(c)), id, p.x, p.y, p.z,
				roundi(rad_to_deg(up.angle_to(Vector3.UP)) / 10.0) * 10])


func _anybody_in(c: StaticBody3D) -> bool:
	var cs: CollisionShape3D = null
	for n in c.get_children():
		if n is CollisionShape3D:
			cs = n
	if cs == null:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cs.shape
	q.transform = cs.global_transform
	q.collision_mask = PH.LAYER_PLAYERS
	return not c.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
