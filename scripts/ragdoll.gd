class_name Ragdoll
extends RefCounted
## A limp body (1.27.0): 17 points held together by the lengths of the bones, pushed out of the map's shapes, so
## somebody who goes down drapes over stairs, sofas and desks instead of lying flat in the air or in the furniture.
## Only looks: every screen works it out for itself. HunterBody gives it the points of a person standing (rest) and
## where they are when the legs go, then for the first moment the planned fall to lean on (`guide`), and reads
## the points back every frame.

enum P { HIP_L, HIP_R, WAIST, NECK, SH_L, SH_R, HEAD, KNEE_L, KNEE_R, ANK_L, ANK_R, TOE_L, TOE_R, ELB_L, ELB_R, WR_L, WR_R }
const COUNT := 17
const R := [0.105, 0.105, 0.115, 0.075, 0.085, 0.085, 0.1, 0.062, 0.062, 0.05, 0.05, 0.035, 0.035, 0.046, 0.046, 0.042, 0.042]
## Extra feelers between two points: [a, b, where between them, radius].
const FEEL := [[P.HIP_L, P.KNEE_L, 0.5, 0.075], [P.HIP_R, P.KNEE_R, 0.5, 0.075], [P.KNEE_L, P.ANK_L, 0.5, 0.055],
	[P.KNEE_R, P.ANK_R, 0.5, 0.055], [P.SH_L, P.SH_R, 0.5, 0.115], [P.HIP_L, P.HIP_R, 0.5, 0.12],
	[P.ELB_L, P.WR_L, 1.45, 0.032], [P.ELB_R, P.WR_R, 1.45, 0.032], [P.SH_L, P.ELB_L, 0.55, 0.05], [P.SH_R, P.ELB_R, 0.55, 0.05]]
const STEP := 1.0 / 120.0
const GRAVITY := 11.5
const LONGEST := 4.5 # s
const SETTLE := 1.7

var at := PackedVector3Array()
var was := PackedVector3Array()
var still := false
var age := 0.0

var _space: PhysicsDirectSpaceState3D
var _links: Array = [] # [a, b, shortest, longest, how stiff]
var _left := 0.0
var _mark := PackedVector3Array() # where the points were a moment ago, and when
var _marked := 0.0
var _held := 0 # how many points touch something
var _ball := SphereShape3D.new()
var _q := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()


## `rest`: the points of the model as it stands, `now`: where they are (world), `push`: m/s for the whole body.
func _init(rest: PackedVector3Array, now: PackedVector3Array, space: PhysicsDirectSpaceState3D, push := Vector3.ZERO) -> void:
	_space = space
	_q.shape = _ball
	_q.collision_mask = PH.LAYER_WORLD
	_ray.collision_mask = PH.LAYER_WORLD
	at = now.duplicate()
	for pair: Array in [[P.WAIST, P.NECK], [P.NECK, P.HEAD], [P.WAIST, P.HIP_L], [P.WAIST, P.HIP_R], [P.NECK, P.SH_L], [P.NECK, P.SH_R],
			[P.HIP_L, P.KNEE_L], [P.HIP_R, P.KNEE_R], [P.KNEE_L, P.ANK_L], [P.KNEE_R, P.ANK_R], [P.ANK_L, P.TOE_L], [P.ANK_R, P.TOE_R],
			[P.SH_L, P.ELB_L], [P.SH_R, P.ELB_R], [P.ELB_L, P.WR_L], [P.ELB_R, P.WR_R]]: # nothing starts behind a wall
		at[pair[1]] = _reach(at[pair[0]], at[pair[1]], R[pair[1]])
	was = at.duplicate()
	for i in COUNT:
		was[i] -= push * STEP
	for a: Array in [[P.HIP_L, P.HIP_R], [P.HIP_L, P.WAIST], [P.HIP_R, P.WAIST], # the pelvis
			[P.SH_L, P.SH_R], [P.SH_L, P.WAIST], [P.SH_R, P.WAIST], [P.SH_L, P.NECK], [P.SH_R, P.NECK], [P.WAIST, P.NECK], # the chest
			[P.NECK, P.HEAD], [P.HIP_L, P.KNEE_L], [P.HIP_R, P.KNEE_R], [P.KNEE_L, P.ANK_L], [P.KNEE_R, P.ANK_R],
			[P.ANK_L, P.TOE_L], [P.ANK_R, P.TOE_R], [P.SH_L, P.ELB_L], [P.SH_R, P.ELB_R], [P.ELB_L, P.WR_L], [P.ELB_R, P.WR_R]]:
		_link(rest, a[0], a[1], 1.0, 1.0, 1.0)
	# How far the joints go.
	for a: Array in [[P.NECK, P.HIP_L, 0.74, 1.05], [P.NECK, P.HIP_R, 0.74, 1.05], [P.SH_L, P.HIP_R, 0.76, 1.07], [P.SH_R, P.HIP_L, 0.76, 1.07],
			[P.SH_L, P.HIP_L, 0.72, 1.08], [P.SH_R, P.HIP_R, 0.72, 1.08], [P.HEAD, P.SH_L, 0.68, 1.22], [P.HEAD, P.SH_R, 0.68, 1.22],
			[P.HEAD, P.WAIST, 0.87, 1.01], [P.KNEE_L, P.TOE_L, 0.86, 1.14], [P.KNEE_R, P.TOE_R, 0.86, 1.14]]:
		_link(rest, a[0], a[1], a[2], a[3], 0.5)
	for a: Array in [[P.HIP_L, P.KNEE_L, P.ANK_L, 0.45], [P.HIP_R, P.KNEE_R, P.ANK_R, 0.45], [P.SH_L, P.ELB_L, P.WR_L, 0.4], [P.SH_R, P.ELB_R, P.WR_R, 0.4]]:
		var whole := rest[a[0]].distance_to(rest[a[1]]) + rest[a[1]].distance_to(rest[a[2]])
		_links.append([a[0], a[2], whole * float(a[3]), whole, 0.5])
	# Not in each other.
	for a: Array in [[P.KNEE_L, P.KNEE_R, 0.15], [P.ANK_L, P.ANK_R, 0.13], [P.KNEE_L, P.ANK_R, 0.12], [P.KNEE_R, P.ANK_L, 0.12], [P.KNEE_L, P.WAIST, 0.34],
			[P.KNEE_R, P.WAIST, 0.34], [P.ELB_L, P.WAIST, 0.2], [P.ELB_R, P.WAIST, 0.2], [P.WR_L, P.WAIST, 0.18], [P.WR_R, P.WAIST, 0.18],
			[P.WR_L, P.NECK, 0.17], [P.WR_R, P.NECK, 0.17], [P.WR_L, P.HEAD, 0.17], [P.WR_R, P.HEAD, 0.17], [P.ELB_L, P.HEAD, 0.17], [P.ELB_R, P.HEAD, 0.17],
			[P.WR_L, P.HIP_L, 0.16], [P.WR_R, P.HIP_R, 0.16], [P.WR_L, P.WR_R, 0.09]]:
		_links.append([a[0], a[1], a[2], 99.0, 0.6])


func _link(rest: PackedVector3Array, a: int, b: int, short: float, long: float, stiff: float) -> void:
	var d := rest[a].distance_to(rest[b])
	_links.append([a, b, d * short, d * long, stiff])


## As far from `from` towards `to` as the map lets a ball of radius `r`.
func _reach(from: Vector3, to: Vector3, r: float) -> Vector3:
	if from.distance_squared_to(to) < 0.000001:
		return to
	_ray.from = from
	_ray.to = to
	var hit := _space.intersect_ray(_ray)
	if hit.is_empty():
		return to
	var n: Vector3 = hit["normal"]
	return (hit["position"] as Vector3) + n * minf(r, maxf((from - (hit["position"] as Vector3)).dot(n), 0.005))


## `guide`: where the planned fall has the points (world), `lean` 1..0 = how much it still counts.
func step(delta: float, guide := PackedVector3Array(), lean := 0.0) -> void:
	if still:
		return
	_left = minf(_left + delta, STEP * 6.0)
	while _left >= STEP:
		_left -= STEP
		_once(guide, lean)


func _once(guide: PackedVector3Array, lean: float) -> void:
	age += STEP
	var air := 0.9975 if age < 1.4 else lerpf(0.985, 0.8, clampf((age - 1.4) / 2.0, 0.0, 1.0))
	for i in COUNT:
		var p := at[i]
		var v := (p - was[i]).limit_length(0.12) * air
		was[i] = p
		p += v + Vector3.DOWN * GRAVITY * STEP * STEP
		if lean > 0.0:
			p += ((guide[i] - p) * 0.24 * lean).limit_length(0.035)
		at[i] = p
	for k in 5:
		for l: Array in _links:
			_pull(l)
		_hinge(P.HIP_L, P.KNEE_L, P.ANK_L)
		_hinge(P.HIP_R, P.KNEE_R, P.ANK_R)
		if k == 2 or k == 4:
			_out_of_the_map()
	for l: Array in _links: # (1.32.0) the push out of the map comes last and could crush a bone: the bones get their length back
		if float(l[4]) >= 1.0:
			_pull(l)
	if _held >= 4: # lying on something: it settles for good instead of creeping off it centimetre by centimetre
		var stick := smoothstep(SETTLE, SETTLE + 1.2, age)
		for i in COUNT:
			at[i] = at[i].lerp(was[i], stick)
	if age - _marked > 0.25: # still = nothing got anywhere in a quarter of a second
		var most := 1.0 if _mark.is_empty() or lean > 0.0 else 0.0
		for i in _mark.size():
			most = maxf(most, at[i].distance_to(_mark[i]))
		_mark = at.duplicate()
		_marked = age
		still = most < 0.012
	if age > LONGEST:
		still = true


func _pull(l: Array) -> void:
	var a: int = l[0]
	var b: int = l[1]
	var d := at[b] - at[a]
	var n := d.length()
	var want := clampf(n, l[2], l[3])
	if n < 0.0001 or is_equal_approx(want, n):
		return
	d *= (n - want) / n * 0.5 * float(l[4])
	at[a] += d
	at[b] -= d


## Which way the knee of this leg points when it bends (also for a straight one).
func knee_way(hip: int, ankle: int) -> Vector3:
	return (at[P.HIP_R] - at[P.HIP_L]).cross(at[ankle] - at[hip]).normalized()


## Knees only bend one way.
func _hinge(hip: int, knee: int, ankle: int) -> void:
	var front := knee_way(hip, ankle)
	var line := (at[ankle] - at[hip]).normalized()
	var off := at[knee] - at[hip]
	off -= line * off.dot(line)
	var wrong := 0.015 - off.dot(front)
	if wrong > 0.0:
		at[knee] += front * wrong * 0.4
		at[hip] -= front * wrong * 0.2
		at[ankle] -= front * wrong * 0.2


func _out_of_the_map() -> void:
	_held = 0
	for i in COUNT:
		at[i] = _reach(was[i], at[i], R[i]) # (no point ever goes through a wall)
		var fix := _press(at[i], R[i])
		if fix != Vector3.ZERO:
			_held += 1
			at[i] += fix
			_rub(i, fix.normalized(), 1.0)
	for f: Array in FEEL:
		var a: int = f[0]
		var b: int = f[1]
		var t: float = f[2]
		var fix := _press(at[a].lerp(at[b], t), f[3])
		if fix != Vector3.ZERO:
			_held += 1
			var wb := minf(t, 1.0)
			var wa := 1.0 - wb
			fix /= wa * wa + wb * wb
			at[a] += fix.limit_length(0.05) * wa
			at[b] += fix.limit_length(0.05) * wb
			_rub(a, fix.normalized(), wa)
			_rub(b, fix.normalized(), wb)


func _press(c: Vector3, r: float) -> Vector3:
	_ball.radius = r
	_q.transform = Transform3D(Basis.IDENTITY, c)
	var hit := _space.get_rest_info(_q)
	if hit.is_empty():
		return Vector3.ZERO
	var n: Vector3 = hit["normal"]
	return n * clampf(r - (c - (hit["point"] as Vector3)).dot(n), 0.0, 0.06)


## Touching something slows a point down along it, and stops it when it is slow already; being pushed out of it
## must not throw the point back up.
func _rub(i: int, n: Vector3, much: float) -> void:
	var v := at[i] - was[i]
	var out := v.dot(n)
	var along := v - n * out
	var keep := 0.0 if along.length() < 0.35 * STEP and age > 0.5 else 0.7
	was[i] += (along * (1.0 - keep) + n * maxf(out, 0.0)) * much
