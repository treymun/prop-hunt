extends SceneTree
## Checks the lag compensation maths (smoke Z): the rewind cap and ray tests against every collision
## shape players use (box props, cylinder and sphere props, the hunters' capsule), turned and moved.
##   godot --headless --path . -s tools/lag_comp_check.gd
## Prints "[PH] lag comp check: OK (N cases)" or one "[PH] lag comp check: FAIL ..." line per problem.

var _cases := 0
var _fails := 0


func _initialize() -> void:
	# The rewind: the shooter's round trip plus one physics tick, never more than the cap.
	_expect_int("rewind at 13 ms ping", PH.lag_rewind_ms(13), 13 + PH.LAG_COMP_EXTRA_MS)
	_expect_int("rewind at 200 ms ping", PH.lag_rewind_ms(200), 200 + PH.LAG_COMP_EXTRA_MS)
	_expect_int("rewind at 900 ms ping (capped)", PH.lag_rewind_ms(900), PH.LAG_COMP_MAX_MS)
	_expect_int("rewind at a negative ping", PH.lag_rewind_ms(-50), 0)
	_expect(PH.LAG_COMP_MAX_MS < PH.LAG_COMP_HISTORY_MS, "the cap stays inside the kept history")

	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.0, 1.0)
	var at := Transform3D(Basis.IDENTITY, Vector3(0, 0.5, -5))
	_hit("box straight on", Vector3.ZERO + Vector3.UP * 0.5, Vector3.FORWARD, at, box, 4.5)
	_miss("box passed 0.6 m to the side", Vector3(0.6, 0.5, 0), Vector3.FORWARD, at, box)
	_hit("box clipped at its edge (0.45 m off)", Vector3(0.45, 0.5, 0), Vector3.FORWARD, at, box, 4.5)
	_miss("box behind the shooter", Vector3(0, 0.5, -10), Vector3.FORWARD, at, box)
	var long := BoxShape3D.new()
	long.size = Vector3(2.0, 0.6, 0.4) # a bench, turned 90 degrees: now long along z
	var turned := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.3, -5))
	_hit("turned box, ray along its new long side", Vector3(0, 0.3, 0), Vector3.FORWARD, turned, long, 4.0)
	_miss("turned box, 0.3 m off its now-thin side", Vector3(0.3, 0.3, 0), Vector3.FORWARD, turned, long)

	var cyl := CylinderShape3D.new()
	cyl.radius = 0.3
	cyl.height = 1.0
	var cat := Transform3D(Basis.IDENTITY, Vector3(0, 0.5, -4))
	_hit("cylinder side", Vector3(0, 0.5, 0), Vector3.FORWARD, cat, cyl, 3.7)
	_miss("cylinder passed 0.35 m off", Vector3(0.35, 0.5, 0), Vector3.FORWARD, cat, cyl)
	_hit("cylinder top, shot from above", Vector3(0, 3, -4), Vector3.DOWN, cat, cyl, 2.0)
	_miss("cylinder, over its top", Vector3(0, 1.1, 0), Vector3.FORWARD, cat, cyl)

	var ball := SphereShape3D.new()
	ball.radius = 0.25
	var bat := Transform3D(Basis.IDENTITY, Vector3(0, 0.25, -3))
	_hit("sphere", Vector3(0, 0.25, 0), Vector3.FORWARD, bat, ball, 2.75)
	_miss("sphere passed 0.3 m off", Vector3(0.3, 0.25, 0), Vector3.FORWARD, bat, ball)

	var cap := PropLibrary.human_shape() as CapsuleShape3D # the hunters' (and Last Stand sniper's) body
	var hat := Transform3D(Basis.IDENTITY, Vector3(0, cap.height * 0.5, -10))
	_hit("capsule chest", Vector3(0, 1.0, 0), Vector3.FORWARD, hat, cap, 10.0 - cap.radius)
	_hit("capsule head (round top)", Vector3(0, cap.height - 0.15, 0), Vector3.FORWARD, hat, cap, -1.0)
	_miss("capsule, over the head", Vector3(0, cap.height + 0.05, 0), Vector3.FORWARD, hat, cap)
	_miss("capsule, beside it", Vector3(cap.radius + 0.05, 1.0, 0), Vector3.FORWARD, hat, cap)
	_hit("ray starting inside a capsule", Vector3(0, 1.0, -10), Vector3.FORWARD, hat, cap, 0.0)

	# The shooter modes (1.30.0): a person is a head, a chest and legs, not the fat shape the world bumps into.
	var feet := Vector3(0, 0, -10)
	_person("the head", Vector3(0, 1.63, 0), feet, false, 1, 9.835)
	_person("the chest", Vector3(0, 1.2, 0), feet, false, 0, 9.725)
	_person("the legs", Vector3(0, 0.4, 0), feet, false, 0, 9.775)
	_person("the edge of the chest", Vector3(0.26, 1.2, 0), feet, false, 0, -1.0)
	_person("just beside the chest", Vector3(0.30, 1.2, 0), feet, false, -1, 0.0)
	_person("just beside the head", Vector3(0.19, 1.66, 0), feet, false, -1, 0.0)
	_person("just over the head", Vector3(0, 1.83, 0), feet, false, -1, 0.0)
	_person("over somebody who crouches", Vector3(0, 1.3, 0), feet, true, -1, 0.0)
	_person("the head of somebody who crouches", Vector3(0, 1.0, 0), feet, true, 1, -1.0)
	_person("a big one's head", Vector3(0, 1.63 * 1.5, 0), feet, false, 1, -1.0, 1.5)

	if _fails == 0:
		print("[PH] lag comp check: OK (%d cases)" % _cases)
	quit(1 if _fails > 0 else 0)


func _hit(what: String, origin: Vector3, dir: Vector3, xf: Transform3D, shape: Shape3D, want: float) -> void:
	var d := LagComp.ray_shape(origin, dir, xf, shape)
	_expect(d >= 0.0 and (want < 0.0 or absf(d - want) < 0.01), "%s: want a hit%s, got %.3f" % [what,
		(" at %.2f m" % want) if want >= 0.0 else "", d])


func _miss(what: String, origin: Vector3, dir: Vector3, xf: Transform3D, shape: Shape3D) -> void:
	var d := LagComp.ray_shape(origin, dir, xf, shape)
	_expect(d < 0.0, "%s: want a miss, got a hit at %.3f m" % [what, d])


## `want`: -1 a miss, 0 a hit, 1 a hit on the head; `at` < 0: no matter how far.
func _person(what: String, origin: Vector3, feet: Vector3, crouch: bool, want: int, at: float, size := 1.0) -> void:
	var r := LagComp.ray_person(origin, Vector3.FORWARD, feet, crouch, size)
	var got := -1 if r.is_empty() else int(r[1])
	_expect(got == want and (want < 0 or at < 0.0 or absf(float(r[0]) - at) < 0.02), "%s: want %d at %.2f m, got %d %s" % [what, want, at, got, r])


func _expect_int(what: String, got: int, want: int) -> void:
	_expect(got == want, "%s: want %d, got %d" % [what, want, got])


func _expect(ok: bool, what: String) -> void:
	_cases += 1
	if not ok:
		_fails += 1
		print("[PH] lag comp check: FAIL %s" % what)
