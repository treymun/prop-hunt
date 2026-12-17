class_name LagComp
extends RefCounted
## Lag compensation maths (1.17.0). The server keeps ~1 s of every player's position (game.gd) and
## tests each shot against where its targets were when the shooter saw them. Physics bodies only take
## a new position at the next physics step, so the shot is tested against the targets' collision
## shapes directly, here. Checked by tools/lag_comp_check.gd (smoke Z).


## Distance along a ray (unit dir) to a box, cylinder, sphere or capsule placed at `xf`; -1 = missed.
static func ray_shape(origin: Vector3, dir: Vector3, xf: Transform3D, shape: Shape3D) -> float:
	var inv := xf.affine_inverse()
	var o := inv * origin
	var d := inv.basis * dir
	if shape is BoxShape3D:
		var h: Vector3 = (shape as BoxShape3D).size * 0.5
		var tmin := -INF
		var tmax := INF
		for i in 3:
			if absf(d[i]) < 1e-8:
				if o[i] < -h[i] or o[i] > h[i]:
					return -1.0
			else:
				var t1 := (-h[i] - o[i]) / d[i]
				var t2 := (h[i] - o[i]) / d[i]
				tmin = maxf(tmin, minf(t1, t2))
				tmax = minf(tmax, maxf(t1, t2))
		if tmax < maxf(tmin, 0.0):
			return -1.0
		return maxf(tmin, 0.0)
	if shape is SphereShape3D:
		return ray_sphere(o, d, Vector3.ZERO, (shape as SphereShape3D).radius)
	if shape is CylinderShape3D:
		var c := shape as CylinderShape3D
		return ray_upright(o, d, c.radius, c.height * 0.5, false)
	if shape is CapsuleShape3D:
		var cap := shape as CapsuleShape3D
		return ray_upright(o, d, cap.radius, cap.height * 0.5, true)
	return -1.0


static func ray_sphere(o: Vector3, d: Vector3, c: Vector3, r: float) -> float:
	var m := o - c
	var b := m.dot(d)
	var k := m.dot(m) - r * r
	if k > 0.0 and b > 0.0:
		return -1.0
	var disc := b * b - k
	if disc < 0.0:
		return -1.0
	return maxf(-b - sqrt(disc), 0.0)


## An upright cylinder (radius r, from -half to +half on y); `capsule` rounds the ends (the capsule's
## total height is 2 * half, its straight part ends r short of each end).
static func ray_upright(o: Vector3, d: Vector3, r: float, half: float, capsule: bool) -> float:
	var body := half - r if capsule else half
	var best := INF
	var a := d.x * d.x + d.z * d.z
	if a > 1e-10: # the side wall
		var b := o.x * d.x + o.z * d.z
		var k := o.x * o.x + o.z * o.z - r * r
		var disc := b * b - a * k
		if disc >= 0.0:
			for t: float in [(-b - sqrt(disc)) / a, (-b + sqrt(disc)) / a]:
				if t >= 0.0 and absf(o.y + d.y * t) <= body:
					best = minf(best, t)
	elif o.x * o.x + o.z * o.z <= r * r and absf(o.y) <= body:
		best = 0.0
	if capsule:
		for cy: float in [body, -body]:
			var t := ray_sphere(o, d, Vector3(0, cy, 0), r)
			if t >= 0.0:
				best = minf(best, t)
	elif absf(d.y) > 1e-8: # the flat caps
		for cy: float in [half, -half]:
			var t := (cy - o.y) / d.y
			if t >= 0.0:
				var px := o.x + d.x * t
				var pz := o.z + d.z * t
				if px * px + pz * pz <= r * r:
					best = minf(best, t)
	return best if best < INF else -1.0


## A shot (from `o` along the unit `d`) at a person whose feet are at `feet`, closer than their collision shape: a head, a chest and
## legs (1.30.0, the shooter modes). `size` = how big they are drawn (1 = 1.8 m). Returns [distance, is it the head, height above the feet],
## or [] for a miss.
static func ray_person(o: Vector3, d: Vector3, feet: Vector3, crouch: bool, size := 1.0) -> Array:
	var tall := (1.14 if crouch else 1.78) * size
	var near := ray_upright(o - feet - Vector3.UP * tall * 0.5, d, 0.62 * size, tall * 0.5 + 0.1, false)
	if near < 0.0: # (nowhere near)
		return []
	var head := ray_sphere(o, d, feet + Vector3.UP * (tall - 0.15 * size), 0.165 * size)
	var low := (0.30 if crouch else 0.80) * size
	var top := tall - 0.31 * size
	var chest := ray_upright(o - feet - Vector3.UP * (low + top) * 0.5, d, 0.275 * size, (top - low) * 0.5 + 0.06 * size, true)
	var legs := ray_upright(o - feet - Vector3.UP * (low + 0.1 * size) * 0.5, d, 0.225 * size, (low + 0.1 * size) * 0.5, true)
	var best := INF
	for t: float in [head, chest, legs]:
		if t >= 0.0:
			best = minf(best, t)
	if best == INF:
		return []
	return [best, head >= 0.0 and head <= best + 0.12 * size, o.y + d.y * best - feet.y]


## (1.35.1) Any person: standing, crouched or on the belly (facing `yaw`, their collision's turn).
static func ray_body(o: Vector3, d: Vector3, feet: Vector3, crouch: bool, prone: bool, yaw: float, size := 1.0) -> Array:
	return ray_prone(o, d, feet, yaw, size) if prone else ray_person(o, d, feet, crouch, size)


## Somebody on the belly: the head out in front, the trunk and the legs along the floor (as HunterBody lays them).
## The height it returns is where that spot would be on somebody standing, so each part does its own damage.
static func ray_prone(o: Vector3, d: Vector3, feet: Vector3, yaw: float, size := 1.0) -> Array:
	if ray_sphere(o, d, feet + Vector3.UP * 0.3 * size, 1.3 * size) < 0.0: # (nowhere near)
		return []
	var fwd := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var up := Vector3.UP * size
	var head := ray_sphere(o, d, feet + fwd * 0.5 * size + up * 0.43, 0.165 * size) # (1.35.2: 0.6 out; the drawn head is nearer)
	var chest := ray_capsule(o, d, feet + fwd * 0.32 * size + up * 0.3, feet - fwd * 0.12 * size + up * 0.19, 0.2 * size)
	var legs := ray_capsule(o, d, feet - fwd * 0.12 * size + up * 0.14, feet - fwd * 1.02 * size + up * 0.1, 0.13 * size)
	var best := INF
	var high := 0.0
	for part: Array in [[head, 1.63], [chest, 1.25], [legs, 0.5]]:
		if float(part[0]) >= 0.0 and float(part[0]) < best:
			best = part[0]
			high = part[1]
	if best == INF:
		return []
	return [best, head >= 0.0 and head <= best + 0.12 * size, high * size]


## A capsule round the segment a..b with radius r.
static func ray_capsule(o: Vector3, d: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var axis := b - a
	var length := axis.length()
	var y := axis / maxf(length, 0.0001)
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var inv := Basis(x, y, x.cross(y)).transposed()
	return ray_upright(inv * (o - (a + b) * 0.5), inv * d, r, length * 0.5 + r, true)

