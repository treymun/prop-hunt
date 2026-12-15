class_name MapSwitches
extends Node
## Things on the maps a player can work (1.32.0). A light switch by the door of a few rooms on every map turns that room's
## lamps off and on, their bulbs too (it has a small amber light in it, so it can be found in the dark); the School gym has a
## buzzer on the wall; the Supermarket's front doors are glass that slides open for whoever walks up to them (never for a
## prop that stands still). The server keeps which rooms are dark (Game.lights_off, one bit each) and every screen draws
## it from there, so everybody sees the same, on Low, Medium and High alike. A new round turns every light on again.
## Nothing here collides: no bot, zombie or bullet is ever stopped by it.

const REACH := 1.6 # m from the eyes
const MOST := 4 # rooms with a working switch on one map
const AGAIN := 450 # ms between two presses of one player
const DOOR_NEAR := 3.4 # m: somebody walking this near opens the glass doors...
const DOOR_HOLD := 2.5 # ...which stay open this long after the last of them
const DOOR_SPEED := 2.4 # of the way a second
const LIGHT := 0
const BUZZER := 1

var game: Node
var spots: Array = [] # [position, out of the wall, room index, LIGHT or BUZZER, its rocker]
var _map: Node3D
var _shown := 0
var _press_ms := 0
var _doors: Array = [] # the two glass panels: [node, closed x, open x]
var _door_open := 0.0
var _door_want := 0.0
var _door_seen := 0.0
var _rooms: Array = []
var _zombies := false # (the Zombies board the Supermarket's entrance up: no glass doors then)
var _was := {} # player -> where they were a frame ago (a screen does not know the others' speed)


func _process(delta: float) -> void:
	if game == null:
		return
	var map: Node3D = game._map
	var zombies: bool = game.gunning() and game.fight.mode == PH.Mode.ZOMBIES
	if map != _map or zombies != _zombies:
		_zombies = zombies
		_build(map)
	if _map == null:
		return
	if game.lights_off != _shown:
		_show(int(game.lights_off))
	_run_doors(delta)


func _build(map: Node3D) -> void:
	for c in get_children():
		c.queue_free()
	spots.clear()
	_doors.clear()
	_was.clear()
	_map = map
	_shown = 0
	_door_open = 0.0
	if map == null:
		return
	var id: int = game.map_id
	var d: Dictionary = MapBuilder.defs()[clampi(id, 0, MapBuilder.count() - 1)]
	_rooms = d.get("room_names", [])
	var lit := {} # rooms that have lamps
	for c in map.get_children():
		if c is OmniLight3D and c.has_meta("room_lamp"):
			var r := NightRooms._room_of(_rooms, (c as OmniLight3D).position + Vector3.DOWN * 0.5)
			if r >= 0:
				lit[r] = true
	var by_room := {}
	for s: Array in map.get_meta("switch_spots", []):
		var at: Vector3 = s[0]
		var out: Vector3 = s[1]
		var r := NightRooms._room_of(_rooms, at + out * 0.6 + Vector3.DOWN * 0.6)
		if r < 0 or NightRooms._any(str(_rooms[r][1]), NightRooms.OUTDOORS) or by_room.has(r):
			continue
		var gym := id == 5 and str(_rooms[r][1]).contains("Gym")
		if not lit.has(r) and not gym:
			continue
		by_room[r] = [at, out, r, BUZZER if gym else LIGHT]
	var keys := by_room.keys()
	keys.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["switches", id])
	var gyms := keys.filter(func(r: int) -> bool: return int(by_room[r][3]) == BUZZER)
	var rest := keys.filter(func(r: int) -> bool: return int(by_room[r][3]) == LIGHT)
	for i in rest.size(): # (the same draw on every screen)
		var j := rng.randi_range(i, rest.size() - 1)
		var t: int = rest[i]
		rest[i] = rest[j]
		rest[j] = t
	for r: int in gyms + rest.slice(0, MOST):
		var s: Array = by_room[r]
		s.append(_dress(s))
		spots.append(s)
	if id == 3 and not _zombies:
		_make_doors()
	print("[PH] %s: map switches: %s%s" % [Net.local_name, ", ".join(spots.map(func(s: Array) -> String:
		return ("buzzer in " if int(s[3]) == BUZZER else "") + str(_rooms[int(s[2])][1]))), ", glass doors" if not _doors.is_empty() else ""])


## A working switch on the plate the map put there: a rocker that tips, and a small amber light in it. The buzzer is a red
## push button on a yellow box.
func _dress(s: Array) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var at: Vector3 = s[0]
	var out: Vector3 = s[1]
	n.position = at + out * 0.004
	n.basis = Basis.looking_at(out, Vector3.UP) # (its -z looks out of the wall, into the room)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	if int(s[3]) == BUZZER:
		n.position += Vector3.UP * 0.22
		n.add_child(_box(Vector3(0.16, 0.16, 0.05), Vector3(0, 0, -0.025), Materials.surface("painted_metal", Color(0.9, 0.72, 0.1), false)))
		var b := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.045
		cyl.bottom_radius = 0.05
		cyl.height = 0.04
		b.mesh = cyl
		b.rotation.x = PI * 0.5
		b.position = Vector3(0, 0, -0.07)
		glow.albedo_color = Color(0.85, 0.1, 0.08)
		glow.emission = Color(0.9, 0.1, 0.05)
		glow.emission_energy_multiplier = 0.6
		b.material_override = glow
		b.name = "Rocker"
		n.add_child(b)
		return b
	var rocker := _box(Vector3(0.018, 0.034, 0.012), Vector3(0, 0, -0.012), Materials.surface("painted", Color(0.96, 0.95, 0.92), false))
	rocker.name = "Rocker"
	n.add_child(rocker)
	glow.albedo_color = Color(1.0, 0.6, 0.2)
	glow.emission = Color(1.0, 0.55, 0.15)
	glow.emission_energy_multiplier = 1.6
	var dot := _box(Vector3(0.006, 0.006, 0.004), Vector3(0, -0.03, -0.004), glow)
	n.add_child(dot)
	return rocker


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Owner, the use key: a switch right in front of the eyes is worked. True = there was one.
func press(p: Node) -> bool:
	if spots.is_empty() or not p.alive:
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var eye := cam.global_position
	var look := -cam.global_basis.z
	var best := -1
	var best_d := REACH
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var to := at - eye
		var dist := to.length()
		if dist < best_d and to.normalized().dot(look) > 0.85 and (spots[i][1] as Vector3).dot(-to) > 0.0:
			best = i
			best_d = dist
	if best < 0:
		return false
	var now := Time.get_ticks_msec()
	if now < _press_ms:
		return true
	_press_ms = now + AGAIN
	_flip.rpc_id(1, best)
	return true


@rpc("any_peer", "call_local", "reliable")
func _flip(i: int) -> void:
	if not multiplayer.is_server() or i < 0 or i >= spots.size():
		return
	var p: Node = game.get_player(multiplayer.get_remote_sender_id())
	if p == null or not p.alive or (p.global_position + Vector3.UP * 1.5).distance_to(spots[i][0]) > REACH + 1.2:
		return
	if int(spots[i][3]) == BUZZER:
		_buzz.rpc(i)
		print("[PH] %s sounds the buzzer in the %s" % [p.display_name, _rooms[int(spots[i][2])][1]])
		return
	game.lights_off = int(game.lights_off) ^ (1 << i)
	print("[PH] %s turns the lights %s in the %s" % [p.display_name, "off" if int(game.lights_off) & (1 << i) else "on",
		_rooms[int(spots[i][2])][1]])


@rpc("authority", "call_local", "reliable")
func _buzz(i: int) -> void:
	if i < 0 or i >= spots.size():
		return
	Sfx.play_at(game, "gym_buzzer", spots[i][0], 2.0, 30.0)
	var b := spots[i][4] as Node3D
	if b != null and is_instance_valid(b):
		var t := create_tween()
		t.tween_property(b, "position:z", -0.05, 0.08)
		t.tween_property(b, "position:z", -0.07, 0.25)


## Every screen: the rooms whose bit is set are dark (their lamps out, their bulbs grey), the others as the night left them.
func _show(bits: int) -> void:
	var changed := bits ^ _shown
	var one := changed != 0 and changed & (changed - 1) == 0 # (one at a time is somebody at a switch; all at once is a new round)
	_shown = bits
	for i in spots.size():
		if not changed & (1 << i) or int(spots[i][3]) != LIGHT:
			continue
		var off := bits & (1 << i) != 0
		var r: int = spots[i][2]
		for c in _map.get_children():
			if not (c is OmniLight3D and c.has_meta("room_lamp")):
				continue
			var l := c as OmniLight3D
			if NightRooms._room_of(_rooms, l.position + Vector3.DOWN * 0.5) != r:
				continue
			l.visible = not off and l.light_energy > 0.0
			var bulb := l.get_meta("bulb") as MeshInstance3D if l.has_meta("bulb") else null
			if bulb != null and is_instance_valid(bulb):
				if not bulb.has_meta("lit_mat"):
					bulb.set_meta("lit_mat", bulb.material_override)
				bulb.material_override = NightRooms._off() if off or l.light_energy <= 0.0 else bulb.get_meta("lit_mat")
		var rocker := spots[i][4] as Node3D
		if rocker != null and is_instance_valid(rocker):
			rocker.rotation.x = 0.35 if off else -0.35
		if one:
			Sfx.play_at(game, "light_switch", spots[i][0], -4.0, 6.0)


# ------------------------------------------------------------------ the Supermarket's glass doors

## Two glass panels in the 2.2 m entrance, sliding behind the fixed ones beside it (the map's own, at x = +-2.05).
func _make_doors() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.62, 0.78, 0.86, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	var frame := Materials.surface("metal", Color(0.24, 0.25, 0.27), false)
	for side: float in [-1.0, 1.0]:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(side * 0.56, 0.0, 17.86)
		n.add_child(_box(Vector3(1.1, 2.7, 0.025), Vector3(0, 1.4, 0), glass))
		n.add_child(_box(Vector3(1.12, 0.06, 0.05), Vector3(0, 2.74, 0), frame))
		n.add_child(_box(Vector3(1.12, 0.08, 0.05), Vector3(0, 0.06, 0), frame))
		n.add_child(_box(Vector3(0.05, 2.7, 0.05), Vector3(side * 0.55, 1.4, 0), frame))
		n.add_child(_box(Vector3(0.05, 2.7, 0.05), Vector3(-side * 0.55, 1.4, 0), frame))
		n.add_child(_box(Vector3(0.6, 0.05, 0.03), Vector3(0, 1.1, -0.03), Materials.surface("painted", Color(0.9, 0.2, 0.15), false))) # the red strip at eye height
		_doors.append([n, side * 0.56, side * 1.68])


func _run_doors(delta: float) -> void:
	if _doors.is_empty():
		return
	var mid := Vector3(0, 0, 17.86)
	var someone := false
	for p in game.all_players():
		var at: Vector3 = p.global_position
		var was: Vector3 = _was.get(p, at)
		_was[p] = at
		if not p.alive or delta <= 0.0:
			continue
		var v := (at - was) / delta
		if Vector2(at.x - mid.x, at.z - mid.z).length() < DOOR_NEAR and at.y < 2.0 and Vector2(v.x, v.z).length() > 0.3:
			someone = true
	_door_seen = DOOR_HOLD if someone else maxf(_door_seen - delta, 0.0)
	var want := 1.0 if _door_seen > 0.0 else 0.0
	if want > _door_want and _door_open < 0.2:
		Sfx.play_at(game, "glass_door", mid + Vector3.UP * 1.4, -6.0, 9.0)
	_door_want = want
	_door_open = move_toward(_door_open, want, delta * DOOR_SPEED)
	var k := smoothstep(0.0, 1.0, _door_open)
	for d: Array in _doors:
		(d[0] as Node3D).position.x = lerpf(float(d[1]), float(d[2]), k)
