class_name HordeWindows
extends Node3D
## (1.33.0) The windows of the maps made for Zombies, as in the games it follows: the dead come from outside, stand at a window,
## tear its planks off one by one, reach through at whoever is close once most of them are gone, and climb in over the sill (they
## never come out of the floor there). Whoever is inside holds the use key at a window to nail the planks back: 10 points a plank,
## MEND_MOST points a wave at most. The windows of the open rooms and the rooms beside them are the ones that are used, the
## nearest to the players first. A child of Horde; HordePlan.kit(map)["windows"] says where they are.

const PLANKS := 6
const MEND := 0.75 # s a plank takes to nail back...
const MEND_PAY := 10 # ...what it pays...
const MEND_MOST := 100 # ...and how much of that a wave, each
const REACH := 1.65 # m from the inside of the window to nail
const SWIPE_REACH := 1.35 # m in front of the window where they reach through
const SWIPE_PLANKS := 2 # reach through once this few are left
## The clips' own numbers (make_window.py): the feet start WALL m out from the wall, the wall is DEPTH m thick, the sill is
## SILL m up; climbing in takes them as far on as the clip goes (climb_len).
const WALL := 0.42
const DEPTH := 0.26
const SILL := 0.95
const TOP := 2.05 # m: the top of the opening
const OUT := 3.4 # m further out than that: where they come from
const WAIT := 1.3 # m behind the one at the window: where the next waits

var horde: Horde
var planks := PackedByteArray() # synced: the planks on each window

# --- server
var _at := {} # window -> the id of the one at it
var _paid := {} # peer -> plank points this wave
var _held := {} # peer -> [window, s held]

# --- every screen
var _built_for: Node = null
var _looks: Array = [] # each window: the plank nodes (PLANKS), the first one nailed lowest
var _shown := PackedByteArray()
var _flying: Array = [] # planks on their way: [node, velocity, spin, s, floor]
var _hold_t := 0.0


static func of(map_id: int) -> Array:
	return HordePlan.kit(map_id).get("windows", [])


func _list() -> Array:
	return of(horde.fight.game.map_id)


## [the middle of the opening on the floor, the way in (a unit vector), the width].
func frame(i: int) -> Array:
	var w: Array = _list()[i]
	var n := Vector3(0, 0, 1) if str(w[1]) == "x" else Vector3(1, 0, 0)
	return [w[0], n * float(w[3]), float(w[2])]


## Where the one who climbs in stands outside (feet), facing in.
func spot(i: int) -> Vector3:
	var f := frame(i)
	return (f[0] as Vector3) - (f[1] as Vector3) * (DEPTH * 0.5 + WALL)


## Just inside the window, on the floor.
func inside(i: int) -> Vector3:
	var f := frame(i)
	return (f[0] as Vector3) + (f[1] as Vector3) * (DEPTH * 0.5 + 0.55)


## Where one of them comes from (out of sight beyond the window).
func source(i: int) -> Vector3:
	var f := frame(i)
	var along := Vector3(-(f[1] as Vector3).z, 0, (f[1] as Vector3).x)
	return spot(i) - (f[1] as Vector3) * OUT + along * randf_range(-0.8, 0.8)


func begin() -> void:
	planks = PackedByteArray()
	planks.resize(_list().size())
	planks.fill(PLANKS)
	_at.clear()
	_paid.clear()
	_held.clear()


func stop() -> void:
	_at.clear()
	planks = PackedByteArray()


func wave_begins() -> void:
	_paid.clear()


## Server: the window for the next one, among those of `areas` (open): near the players, not where many already wait.
func pick(areas: Dictionary, people: Array) -> int:
	var best := -1
	var worth := -INF
	for i in _list().size():
		var a := horde.area_at(inside(i))
		if not areas.has(a):
			continue
		var near := 99.0
		for p in people:
			near = minf(near, inside(i).distance_to(p.global_position))
		var queue := 0
		for z: Horde.Beast in horde.beasts.values():
			if z.win == i:
				queue += 1
		var w := -near * 0.6 + randf() * 9.0 - queue * 4.0
		if w > worth:
			worth = w
			best = i
	return best


## Server: one of them at window `i`, from outside: walk up, wait its turn, tear, reach through, climb in. True while it is busy
## out there (Horde does the rest).
func live(z: Horde.Beast, dt: float, people: Array) -> bool:
	var i := z.win
	if i < 0 or i >= _list().size():
		return false
	var f := frame(i)
	var inward: Vector3 = f[1]
	var mine: bool = int(_at.get(i, 0)) == z.id
	if not mine and not _at.has(i):
		_at[i] = z.id
		mine = true
	match z.state:
		Horde.OUTSIDE:
			var to := spot(i) - (inward * WAIT * (1 + _queue_place(z, i)) if not mine else Vector3.ZERO)
			var d := to - z.at
			d.y = 0.0
			z.at.y = (f[0] as Vector3).y
			var pace := minf(z.pace, 2.6) if z.pace > 0.0 else 1.5
			if d.length() > 0.06:
				var step := minf(d.length(), pace * dt)
				z.go = d.normalized() * pace
				z.at += d.normalized() * step
				z.yaw = lerp_angle(z.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 8.0))
			else:
				z.go = Vector3.ZERO
				z.yaw = lerp_angle(z.yaw, atan2(-inward.x, -inward.z), 1.0 - exp(-dt * 8.0))
				if mine:
					horde._turn_to(z, Horde.TEAR)
					z.cool = 0.3
		Horde.TEAR:
			z.go = Vector3.ZERO
			z.yaw = lerp_angle(z.yaw, atan2(-inward.x, -inward.z), 1.0 - exp(-dt * 10.0))
			z.cool -= dt
			if z.cool > 0.0:
				return true
			if planks[i] == 0:
				_climb(z, i)
				return true
			var p := _within(i, people)
			if p != null and planks[i] <= SWIPE_PLANKS:
				z.cool = 1.25
				horde._act.rpc(z.id, Horde.CLAW, randi() % 2)
				get_tree().create_timer(0.45).timeout.connect(func() -> void:
					if is_instance_valid(p) and horde.beasts.has(z.id) and p.alive and not p.down and _within(i, [p]) == p:
						horde.fight.hurt(p, null, horde._claws(30), {"dir": inward, "how": "claw", "gun": -1}))
				return true
			var rate := tear_rate(z)
			z.cool = 1.5 / rate
			planks[i] -= 1
			_torn.rpc(i, planks[i], z.id, rate)
		Horde.CLIMB:
			var k := clampf(z.t / z.long, 0.0, 1.0)
			z.at = z.off.lerp(z.way, k)
			z.go = (z.way - z.off) / z.long
			if k >= 1.0:
				_at.erase(i)
				z.win = -1
				z.at = z.way
				z.mark = z.at
				z.go = Vector3.ZERO
				z.think = 0.0
				horde._turn_to(z, Horde.WALK)
				return false
	return true


## How quickly they tear (clip speed): quicker each wave, quickest for the special ones.
func tear_rate(z: Horde.Beast) -> float:
	var r := 1.15 + 0.035 * horde.wave
	if ZombieBody.ROLE[z.kind] == ZombieBody.Role.SPECIAL:
		r += 0.6
	return clampf(r, 1.1, 2.1)


func _queue_place(z: Horde.Beast, i: int) -> int:
	var k := 0
	for q: Horde.Beast in horde.beasts.values():
		if q.win == i and q.id < z.id and q.id != int(_at.get(i, 0)):
			k += 1
	return mini(k, 3)


func _climb(z: Horde.Beast, i: int) -> void:
	var inward: Vector3 = frame(i)[1]
	horde._turn_to(z, Horde.CLIMB)
	var rate := 1.1 + (0.5 if ZombieBody.ROLE[z.kind] == ZombieBody.Role.SPECIAL else 0.0) + 0.01 * horde.wave
	z.long = 2.1 / rate
	z.off = Vector3(spot(i).x, z.at.y, spot(i).z)
	z.at = z.off
	z.way = z.off + inward * climb_len(z)
	z.yaw = atan2(-inward.x, -inward.z)
	_climbs.rpc(z.id, i, rate)


## How far climbing in takes it: the clip's own travel (hip heights) times its hip height.
static func climb_len(z: Horde.Beast) -> float:
	var m := ZombieMoves.all()
	var c := m.find("climb_hand")
	var mv: Vector3 = m.travel[c] if c >= 0 else Vector3(0, 0, -1.5)
	return absf(mv.z) * 0.53 * ZombieBody.FILE_TALL * z.size


## Somebody standing inside window `i`, close enough to be reached through it.
func _within(i: int, people: Array) -> Node:
	var f := frame(i)
	var mid: Vector3 = f[0]
	var inward: Vector3 = f[1]
	for p in people:
		var to: Vector3 = p.global_position - mid
		var deep := to.dot(inward)
		var off := absf(to.dot(Vector3(-inward.z, 0, inward.x)))
		if deep > 0.0 and deep < SWIPE_REACH + DEPTH * 0.5 and off < float(f[2]) * 0.5 + 0.35 and absf(to.y) < 1.2:
			return p
	return null


## Server: one of them died or left: its window is free.
func gone(z: Horde.Beast) -> void:
	if z.win >= 0 and int(_at.get(z.win, 0)) == z.id:
		_at.erase(z.win)


## Server, every frame: who holds the use key at a window nails a plank back now and then.
func tick(delta: float) -> void:
	if planks.size() != _list().size():
		begin()
	for p in horde.standing():
		var i := near(p)
		if i < 0 or planks[i] >= PLANKS or not horde.fight.holds(p) or (_at.has(i) and _climbing(int(_at[i]))):
			_held.erase(p.peer_id)
			continue
		var h: Array = _held.get(p.peer_id, [i, 0.0])
		if int(h[0]) != i:
			h = [i, 0.0]
		h[1] = float(h[1]) + delta
		_held[p.peer_id] = h
		if float(h[1]) >= MEND:
			h[1] = 0.0
			planks[i] += 1
			var paid := int(_paid.get(p.peer_id, 0))
			var pay := 0
			if paid < MEND_MOST:
				pay = horde._pay(p, MEND_PAY)
				_paid[p.peer_id] = paid + MEND_PAY
			_mended.rpc(i, planks[i] - 1)
			if pay > 0:
				horde.fight._medal.rpc_id(p.peer_id, "", pay)


## (1.33.0) Boarded up (the present): every window full again.
func board_all() -> void:
	for i in planks.size():
		planks[i] = PLANKS
	_all_boarded.rpc()


@rpc("authority", "call_local", "reliable")
func _all_boarded() -> void:
	var me: Node = horde.fight.game.local_player()
	if me != null:
		Sfx.play_at(horde.fight.game, "plank_fix", me.global_position + Vector3.UP, 0.0, 6.0)


func _climbing(id: int) -> bool:
	var z: Horde.Beast = horde.beasts.get(id)
	return z != null and z.state == Horde.CLIMB


## The window somebody is at, inside it (-1 = none).
func near(p: Node) -> int:
	var at: Vector3 = p.global_position
	var best := -1
	var far := REACH
	for i in _list().size():
		var f := frame(i)
		var mid: Vector3 = f[0]
		var to := at - mid
		var deep := to.dot(f[1])
		var off := absf(to.dot(Vector3(-(f[1] as Vector3).z, 0, (f[1] as Vector3).x)))
		if deep <= 0.05 or absf(to.y) > 1.3 or off > float(f[2]) * 0.5 + 0.6:
			continue
		var d := Vector2(deep, maxf(off - float(f[2]) * 0.5, 0.0)).length()
		if d < far:
			far = d
			best = i
	return best


## The HUD line for a window in front of us (or []).
func prompt(me: Node) -> Array:
	var i := near(me)
	if i < 0 or i >= planks.size() or planks[i] >= PLANKS:
		_hold_t = 0.0
		return []
	if horde.fight.holds(me) or Input.is_action_pressed("use"):
		_hold_t = fmod(_hold_t + get_process_delta_time() / MEND, 1.0)
	else:
		_hold_t = 0.0
	return [Net.key_text("use"), "Hold to board up the window  ·  %d of %d" % [planks[i], PLANKS], _hold_t, true]


# ------------------------------------------------------------------ every screen

@rpc("authority", "call_local", "reliable")
func _torn(i: int, k: int, id: int, rate: float) -> void:
	var s: Horde.Seen = horde.seen.get(id)
	if s != null and s.body != null:
		s.body.play("tear_hand", randf() < 0.5, false, 1.5 / rate, true)
	get_tree().create_timer(0.62 / rate).timeout.connect(func() -> void:
		if not horde._on():
			return
		Sfx.play_at(horde.fight.game, "plank_tear", (frame(i)[0] as Vector3) + Vector3.UP * 1.4, 0.0, 9.0)
		_fling(i, k))


@rpc("authority", "call_local", "reliable")
func _climbs(id: int, i: int, rate: float) -> void:
	var s: Horde.Seen = horde.seen.get(id)
	Sfx.play_at(horde.fight.game, "z_groan", (frame(i)[0] as Vector3) + Vector3.UP * 1.3, -2.0, 7.0)
	if s != null and s.body != null:
		s.body.play("climb_hand", false, false, 2.1 / rate, true)


@rpc("authority", "call_local", "reliable")
func _mended(i: int, k: int) -> void:
	Sfx.play_at(horde.fight.game, "plank_fix", (frame(i)[0] as Vector3) + Vector3.UP * (SILL + 0.2 + k * 0.17), -2.0, 8.0)
	if i < _shown.size():
		_shown[i] = k + 1
	if i < _looks.size() and k < (_looks[i] as Array).size():
		var n: Node3D = _looks[i][k]
		n.visible = true
		n.scale = Vector3(1.0, 1.0, 1.0) * 1.15
		create_tween().tween_property(n, "scale", Vector3.ONE, 0.12)


func _process(delta: float) -> void:
	if not horde._on() or not HordePlan.windowed(horde.fight.game.map_id):
		if _built_for != null:
			_clear()
		return
	_build()
	if _built_for == null:
		return
	for i in mini(planks.size(), _looks.size()): # (a screen that joined late, or missed nothing: they agree)
		if _shown[i] != planks[i]:
			_shown[i] = planks[i]
			for k in PLANKS:
				(_looks[i][k] as Node3D).visible = k < planks[i]
	for f: Array in _flying.duplicate():
		var n: Node3D = f[0]
		f[3] = float(f[3]) + delta
		f[1] = (f[1] as Vector3) + Vector3.DOWN * 11.0 * delta
		n.global_position += (f[1] as Vector3) * delta
		var spin: Vector3 = f[2]
		if spin.length() > 0.01:
			n.quaternion = (Quaternion(spin.normalized(), spin.length() * delta) * n.quaternion).normalized()
		if n.global_position.y < float(f[4]) and (f[1] as Vector3).y < 0.0:
			n.global_position.y = float(f[4])
			f[1] = Vector3((f[1] as Vector3).x * 0.4, -(f[1] as Vector3).y * 0.2, (f[1] as Vector3).z * 0.4)
			f[2] = (f[2] as Vector3) * 0.3
		if float(f[3]) > 3.0:
			n.scale = Vector3.ONE * maxf(1.0 - (float(f[3]) - 3.0) / 0.5, 0.02)
		if float(f[3]) > 3.5:
			n.queue_free()
			_flying.erase(f)


func _clear() -> void:
	for l: Array in _looks:
		for n: Node in l:
			if is_instance_valid(n):
				n.queue_free()
	_looks.clear()
	for f: Array in _flying:
		if is_instance_valid(f[0]):
			(f[0] as Node).queue_free()
	_flying.clear()
	_built_for = null


## The planks of every window: rough boards nailed across the opening on the inside, a little crooked, the lowest first.
func _build() -> void:
	var game: Node = horde.fight.game
	if game._map == null or _built_for == game._map:
		return
	_clear()
	_built_for = game._map
	_shown = PackedByteArray()
	_shown.resize(_list().size())
	_shown.fill(PLANKS)
	var rng := RandomNumberGenerator.new()
	for i in _list().size():
		rng.seed = hash([game.map_id, i, "planks"])
		var f := frame(i)
		var inward: Vector3 = f[1]
		var w: float = f[2]
		var basis := Basis.looking_at(-inward, Vector3.UP) # (+Z of it looks inside)
		var nodes: Array = []
		for k in PLANKS:
			var y := SILL + 0.12 + (TOP - SILL - 0.24) * (k + 0.5) / PLANKS
			var tilt := rng.randf_range(-0.16, 0.16) * (1.0 if k % 2 == 0 else -1.0)
			var mi := MeshInstance3D.new()
			var m := BoxMesh.new()
			m.size = Vector3(w + rng.randf_range(0.18, 0.34), rng.randf_range(0.15, 0.2), rng.randf_range(0.026, 0.034))
			mi.mesh = m
			mi.material_override = Materials.surface("wood", HordeShop.WOODS[rng.randi() % 3])
			add_child(mi)
			mi.global_transform = Transform3D(basis * Basis(Vector3.BACK, tilt), (f[0] as Vector3) + Vector3.UP * y + inward * (DEPTH * 0.5 + 0.03) + basis.x * rng.randf_range(-0.05, 0.05))
			var nails := MeshInstance3D.new() # (a nail at each end)
			var nm := BoxMesh.new()
			nm.size = Vector3(0.018, 0.018, 0.01)
			nails.mesh = nm
			nails.material_override = Materials.surface("metal", Color(0.22, 0.21, 0.2))
			for e: float in [-1.0, 1.0]:
				var nail := nails.duplicate() as MeshInstance3D
				nail.position = Vector3(e * (m.size.x * 0.5 - 0.07), 0.0, m.size.z * 0.5 + 0.004)
				mi.add_child(nail)
			nails.free()
			mi.visible = k < (planks[i] if i < planks.size() else PLANKS)
			nodes.append(mi)
		_looks.append(nodes)


## Plank `k` of window `i` comes off and flies out (a loose one in its place).
func _fling(i: int, k: int) -> void:
	if i >= _looks.size() or k < 0 or k >= (_looks[i] as Array).size():
		return
	var n: MeshInstance3D = _looks[i][k]
	n.visible = false
	if i < _shown.size():
		_shown[i] = mini(_shown[i], k)
	if Fx.off():
		return
	var f := frame(i)
	var loose := MeshInstance3D.new()
	loose.mesh = n.mesh
	loose.material_override = n.material_override
	add_child(loose)
	loose.global_transform = n.global_transform
	var out: Vector3 = -(f[1] as Vector3)
	_flying.append([loose, out * randf_range(2.2, 3.6) + Vector3(randf_range(-1.2, 1.2), randf_range(1.0, 2.4), 0), Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6)), 0.0, (f[0] as Vector3).y + 0.02])
	Fx.emit(horde.fight.game, n.global_position, Fx.bit_mesh("chip"), {"amount": 12, "life": 0.7, "dir": out, "spread": 60.0, "vel": Vector2(1.5, 4.0), "ramp": [HordeShop.WOODS[2], Color(HordeShop.WOODS[2], 0.0)]})
