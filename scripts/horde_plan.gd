class_name HordePlan
extends RefCounted
## Where the zombie mode (1.30.0) puts things on each map: where people start, which openings are boarded up and what they cost,
## and which room gets which gun, drink and machine. tools/nav_bake.gd finds the exact places at the walls, bakes the
## walking floor with the boards in and keeps it all in assets/nav/horde*.res: run it after a change here.

## Where everybody starts (feet).
const START := [Vector3(-20, 0, 20), Vector3(0, 0, -20), Vector3(0, 0, 13), Vector3(0, 0, 9.4), Vector3(0, 0, 1), Vector3(3, 0, 2.2)]

## Boarded up: [middle of the opening on the floor, width, "x"|"z" = the way the wall runs, price, what is behind it].
const DOORS := [
	[[Vector3(-10, 0, 20), 2.2, "z", 750, "the main hall"], [Vector3(-20, 0, 10), 2.2, "x", 750, "the packing bay"],
		[Vector3(10, 0, 20), 2.2, "z", 1000, "the staff rooms"], [Vector3(20, 0, 10), 2.2, "x", 1000, "the staff rooms"], [Vector3(27.8, 0, 10), 1.4, "x", 500, "the drivers' room"],
		[Vector3(-10, 0, -20), 2.2, "z", 1250, "the storage room"], [Vector3(-20, 0, -10), 2.2, "x", 1250, "the storage room"]],
	[[Vector3(-9, 0, -16), 1.4, "x", 750, "the desks"], [Vector3(0, 0, -16), 4.0, "x", 750, "the desks"], [Vector3(9, 0, -16), 1.4, "x", 750, "the desks"],
		[Vector3(16.5, 0, -16), 1.4, "x", 750, "the meeting room"], [Vector3(-11, 0, 10), 1.4, "x", 1000, "the lounge"], [Vector3(-5, 0, 10), 1.4, "x", 1000, "the lounge"],
		[Vector3(2, 0, 10), 1.4, "x", 1000, "the games room"], [Vector3(10, 0, 10), 1.4, "x", 1000, "the library"], [Vector3(14, 0, 11), 1.4, "z", 1250, "the IT office"]],
	[[Vector3(0, 0, 17), 6.0, "x", 1000, "the front garden"], [Vector3(0, 0, -10), 1.6, "x", 1000, "the back garden"], [Vector3(-12, 0, 0), 2.0, "z", 750, "the kitchen"],
		[Vector3(-2, 0, -3), 2.0, "z", 750, "the dining room"], [Vector3(2, 0, -3), 2.0, "z", 750, "the living room"], [Vector3(2, 0, 7), 2.0, "z", 750, "the mudroom"],
		[Vector3(5.5, 0, 10), 3.0, "x", 750, "the mudroom"], [Vector3(-2, 3.2, -3), 2.0, "z", 1250, "the upstairs study"],
		[Vector3(2, 3.2, -3), 2.0, "z", 1250, "the family room"], [Vector3(2, 3.2, 7), 2.0, "z", 1250, "the main bedroom"]],
	[[Vector3(14.5, 0, -12), 1.4, "x", 500, "the staff room"], [Vector3(19.6, 0, -12), 1.4, "x", 750, "the manager's office"], [Vector3(-17, 0, -9), 2.0, "x", 750, "the storage room"],
		[Vector3(-12, 0, -15.5), 2.0, "z", 750, "the storage room"], [Vector3(0, 0, 18), 2.2, "x", 1250, "the car park"]],
	[[Vector3(18.05, 0, -16), 2.0, "x", 750, "the toilet block"], [Vector3(25, 0, -14.5), 2.2, "x", 1000, "the maintenance yard"]],
	[[Vector3(-15, 0, 0.4), 2.0, "x", 750, "Classroom A"], [Vector3(-1, 0, 0.4), 2.0, "x", 750, "Classroom B"], [Vector3(13, 0, 0.4), 2.0, "x", 1000, "the staff rooms"],
		[Vector3(19, 0, -1.8), 1.3, "z", 1000, "the school office"], [Vector3(-13, 0, 4), 2.0, "x", 1000, "the cafeteria"], [Vector3(3, 0, 4), 2.0, "x", 1000, "the gym"],
		[Vector3(-13, 0, 20), 2.0, "x", 1000, "the school yard"], [Vector3(24, 0, 0), 4.0, "z", 1000, "the school yard"]],
]

const CRATE := 90 # (below it: the guns, Arsenal)
const BENCH := 91
const DRINK := 100 # + Perks

## [what (a gun's number: it hangs on the wall; CRATE, BENCH, DRINK + n), the room, near where (Vector3, optional)].
const THINGS := [
	[[4, "Rec corridor"], [1, "Tool crib"], [0, "Packing bay"], [2, "Loading dock"], [CRATE, "Main hall", Vector3(0, 0, 29)], [BENCH, "Storage room"],
		[DRINK, "Break room"], [DRINK + 1, "Meeting room"], [DRINK + 2, "Hunter staging"], [DRINK + 3, "Rec corridor"],
		[DRINK + 4, "PPE store|Cleaner's store|Packing bay"], [DRINK + 5, "Drivers' room|Shift office|First aid room"]],
	[[4, "West corridor"], [1, "East corridor"], [0, "Cubicle farm"], [2, "Lounge"], [CRATE, "Cubicle farm"], [BENCH, "IT office"],
		[DRINK, "Break room"], [DRINK + 1, "Games room"], [DRINK + 2, "Locker room"], [DRINK + 3, "Reception"],
		[DRINK + 4, "Library|Records room"], [DRINK + 5, "Server room|Records room"]],
	[[4, "Hallway"], [1, "Garage|Mudroom|Storage room"], [0, "Living room|Home office|Den"], [2, "Upstairs landing"], [CRATE, "Back garden", Vector3(-4, 0, -10.6)], [BENCH, "Front garden", Vector3(5, 0, 17.6)],
		[DRINK, "Kitchen|Utility room|Dining room|Garden"], [DRINK + 1, "Family room|Main bedroom|Games room|Spare bedroom"], [DRINK + 2, "Back garden", Vector3(6, 0, -10.6)], [DRINK + 3, "Garage|Hallway"],
		[DRINK + 4, "Den|Home office|Snug|Playroom"], [DRINK + 5, "Home cinema|Teen bedroom|Study"]],
	[[4, "Bakery & deli", Vector3(21.7, 1.45, -2.4)], [1, "Produce"], [0, "Storage room|Staff room|Manager's office"], [2, "Car park", Vector3(4.5, 0, 18.4)], [CRATE, "Dairy aisle"], [BENCH, "Service alley", Vector3(2, 0, -18.6)],
		[DRINK, "Staff room"], [DRINK + 1, "Manager's office"], [DRINK + 2, "Car park", Vector3(12, 0, 18.6)], [DRINK + 3, "Bakery & deli", Vector3(17, 0, -11.6)],
		[DRINK + 4, "Customer service|Dairy aisle"], [DRINK + 5, "Storage room|Freezer aisle"]],
	[[4, "North lawn"], [1, "Toilet block"], [0, "Maintenance yard"], [2, "Picnic lawn"], [CRATE, "Garden beds", Vector3(-19.5, 0, 21.8), 0.0], [BENCH, "Maintenance yard"],
		[DRINK, "Toilet block"], [DRINK + 1, "Sports court", Vector3(20.4, 0, 1.2), 0.0], [DRINK + 2, "Duck pond", Vector3(14.6, 0, 24.5), 0.0], [DRINK + 3, "North lawn"],
		[DRINK + 4, "Picnic lawn|Family picnic"], [DRINK + 5, "Maintenance yard|Rose garden"]],
	[[4, "Hallway"], [1, "Girls' toilets"], [0, "Cafeteria"], [2, "Classroom B"], [CRATE, "Gym"], [BENCH, "Library|Computer lab|Art room|Classroom A"],
		[DRINK, "Staff room"], [DRINK + 1, "Gym"], [DRINK + 2, "School yard", Vector3(0, 0, 20.6)], [DRINK + 3, "Entrance lobby|Hallway"],
		[DRINK + 4, "Computer lab|Music room|Classroom A"], [DRINK + 5, "Cafeteria|Kitchen|Science prep"]],
]

## Gaps between furniture a person squeezes through but the walking floor is too coarse for: [one side, the other], found with
## tools/perch_check.gd --ways. The dead squeeze through as well.
const GAPS := [
	[[Vector3(24.8, 0.2, 20.0), Vector3(26.0, 0.2, 20.1)], [Vector3(-23.6, 0.2, 13.2), Vector3(-22.8, 0.2, 12.0)]],
	[[Vector3(20.41, 0.2, 6.78), Vector3(20.8, 0.2, 7.2)], [Vector3(-17.6, 0.2, 21.6), Vector3(-19.2, 0.2, 21.6)],
		[Vector3(-18.8, 0.2, 18.8), Vector3(-19.2, 0.2, 17.6)], [Vector3(8.0, 0.2, -19.6), Vector3(7.5, 0.2, -20.8)]],
	[[Vector3(-16.8, 0.2, 4.8), Vector3(-18.0, 0.2, 5.2)], [Vector3(-20.4, 0.2, 12.8), Vector3(-21.7, 0.2, 12.0)],
		[Vector3(-2.85, 0.24, -1.62), Vector3(-3.3, 0.2, -0.4)], [Vector3(6.01, 3.6, 7.59), Vector3(6.4, 3.6, 8.0)], [Vector3(3.2, 3.6, 1.2), Vector3(5.64, 3.7, 0.69)],
		[Vector3(-8.0, 3.6, -8.0), Vector3(-8.8, 3.6, -8.0)], [Vector3(-8.0, 3.6, -8.0), Vector3(-7.7, 3.6, -9.2)]],
	[],
	[[Vector3(-2.8, 0.2, -20.3), Vector3(-5.6, 0.2, -20.0)]],
	[[Vector3(25.58, 0.2, 5.65), Vector3(24.8, 0.2, 5.6)], [Vector3(18.8, 0.2, -17.2), Vector3(20.0, 0.2, -18.0)],
		[Vector3(-23.6, 0.2, -20.8), Vector3(-24.8, 0.2, -19.9)], [Vector3(-14.4, 0.2, -11.6), Vector3(-12.78, 0.2, -12.01)]],
]
const LEAP_FAR := 6.5 # m the dead jump onto whatever somebody is hiding on...
const LEAP_HIGH := 4.2 # ...and how high
const CLIMB_FAR := 2.8 # (1.35.1) Classic: no leaps, they only climb up onto what somebody stands on, from this near...
const CLIMB_HIGH := 1.9 # ...this high
const SIZES := {CRATE: Vector3(1.36, 0.95, 0.78), BENCH: Vector3(1.8, 1.66, 0.86)} # (BENCH: the forge, 1.31.0)
const PRICES := {0: 1400, 1: 1000, 2: 1600, 3: 300, 4: 800, 6: 1500, 9: 1500, 11: 1400, 12: 1600, 13: 900, 14: 1100, CRATE: 950, BENCH: 4000,
	5: 1200, 15: 500, # (1.33.0: the carbine and the machine pistol hang on the new maps' walls)
	7: 2000} # (1.35.1: the machine gun hangs on Metro's and Harbor's walls and had no price)
## (1.32.0) every map's wall has a gun of its own: map -> {the gun of THINGS: the one that hangs there instead}. (The baked
## floor keeps where things hang; only what hangs there changes, so nothing has to be baked again.)
const WALL := {0: {1: Arsenal.AUTOSHOT}, 1: {0: Arsenal.BULLPUP}, 2: {1: Arsenal.DOUBLE}, 3: {4: Arsenal.PDW}, 4: {2: Arsenal.MARKSMAN}, 5: {0: Arsenal.BATTLE}}
const FORGED_ROUNDS := 2500 # (1.32.0) a forged gun's rounds, bought at the forge...
const FORGED_ROUNDS_CRATE := 3000 # ...or a forged gun only the crate has
const FORGE_CLASSIC := 5000 # (1.35.1) the Classic rules: what forging costs...
const FORGED_ROUNDS_CLASSIC := 4500 # ...and a forged gun's rounds


## (1.33.0) The maps made for Zombies keep all of it in their own file, under "zombies" (a Dictionary with "start", "doors",
## "things", "gaps" as above, and the new maps' windows, power, crate spots and the rest: see scripts/maps/manor.gd). The six
## first maps keep the tables above.
static func kit(map_id: int) -> Dictionary:
	if map_id < START.size():
		return {}
	return MapBuilder.defs()[clampi(map_id, 0, MapBuilder.count() - 1)].get("zombies", {})


static func start(map_id: int) -> Vector3:
	return START[map_id] if map_id < START.size() else kit(map_id).get("start", Vector3.ZERO)


static func doors(map_id: int) -> Array:
	return DOORS[map_id] if map_id < DOORS.size() else kit(map_id).get("doors", [])


static func things(map_id: int) -> Array:
	return THINGS[map_id] if map_id < THINGS.size() else kit(map_id).get("things", [])


static func gaps(map_id: int) -> Array:
	return GAPS[map_id] if map_id < GAPS.size() else kit(map_id).get("gaps", [])


## Made for it (1.33.0): the dead come in through the windows, never out of the floor.
static func windowed(map_id: int) -> bool:
	return not (kit(map_id).get("windows", []) as Array).is_empty()


static func wall_gun(map_id: int, what: int) -> int:
	return int((WALL.get(map_id, {}) as Dictionary).get(what, what)) if what < CRATE else what


static func size_of(what: int) -> Vector3:
	if what < CRATE:
		return Vector3(1.1, 0.5, 0.16)
	return SIZES.get(what, Vector3(0.92, 1.92, 0.98))


static func path(map_id: int) -> String:
	return "res://assets/nav/horde%d.res" % map_id


static var _kept := {}


## The baked floor. Its meta: "doors" [[side a, side b] = areas], "spots" (feet) with "areas", "things" [[what, position, yaw]],
## "start" (the area people start in).
static func floor_of(map_id: int) -> NavigationMesh:
	if not _kept.has(map_id):
		_kept[map_id] = load(path(map_id)) as NavigationMesh if ResourceLoader.exists(path(map_id)) else null
	return _kept[map_id]


## The two sides of a boarded opening, on the floor.
static func sides(door: Array, far := 0.75) -> Array:
	var n := Vector3(0, 0, 1) if str(door[2]) == "x" else Vector3(1, 0, 0)
	return [(door[0] as Vector3) - n * far, (door[0] as Vector3) + n * far]


## Is there room to jump from `at` to `feet`: up, and over the edge (under a low ceiling a little flatter)?
static func way_up(space: PhysicsDirectSpaceState3D, at: Vector3, feet: Vector3) -> bool:
	for over: float in [1.5, 1.0, 0.55]:
		var top := maxf(feet.y, at.y) + over
		var up := Vector3(at.x, maxf(top, at.y + 1.05), at.z)
		var free := true
		for leg: Array in [[at + Vector3.UP, up], [up, Vector3(feet.x, top, feet.z)]]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(leg[0], leg[1], PH.LAYER_WORLD)).is_empty():
				free = false
				break
		if free:
			return true
	return false


## In one of the gaps? The nearest point on its line (INF = no).
static func in_gap(map_id: int, at: Vector3) -> Vector3:
	for g: Array in gaps(map_id):
		var on := Geometry3D.get_closest_point_to_segment(at, g[0], g[1])
		if absf(on.y - at.y) < 0.8 and Vector2(on.x - at.x, on.z - at.z).length() < 0.5:
			return on
	return Vector3.INF


static var _slim: CapsuleShape3D


## A place right beside somebody where one of the dead has room to climb out (INF = none): behind their back if there is one.
static func beside(space: PhysicsDirectSpaceState3D, feet: Vector3, yaw := 0.0) -> Vector3:
	if _slim == null:
		_slim = CapsuleShape3D.new()
		_slim.radius = 0.2
		_slim.height = 1.3
	var hand := 1.0 if randf() < 0.5 else -1.0
	for k in 12: # from the back round to the front
		for far: float in [1.1, 0.8, 1.45]:
			var at := feet + Vector3(0, 0, far).rotated(Vector3.UP, yaw + hand * TAU / 12.0 * (ceili(k * 0.5) * (1 if k % 2 == 0 else -1)))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 1.2, PH.LAYER_WORLD))
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
				continue
			at = hit["position"]
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = _slim
			q.collision_mask = PH.LAYER_WORLD
			q.transform = Transform3D(Basis(), at + Vector3.UP * (_slim.height * 0.5 + 0.08))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.1, feet + Vector3.UP * 0.6, PH.LAYER_WORLD)).is_empty():
				return at
	return Vector3.INF
