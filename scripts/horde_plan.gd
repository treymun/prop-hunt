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

const CRATE := 10
const BENCH := 11
const DRINK := 20 # + Perks

## [what (a gun's number: it hangs on the wall; CRATE, BENCH, DRINK + n), the room, near where (Vector3, optional)].
const THINGS := [
	[[4, "Rec corridor"], [1, "Tool crib"], [0, "Packing bay"], [2, "Loading dock"], [CRATE, "Main hall", Vector3(0, 0, 29)], [BENCH, "Storage room"],
		[DRINK, "Break room"], [DRINK + 1, "Meeting room"], [DRINK + 2, "Hunter staging"], [DRINK + 3, "Rec corridor"]],
	[[4, "West corridor"], [1, "East corridor"], [0, "Cubicle farm"], [2, "Lounge"], [CRATE, "Cubicle farm"], [BENCH, "IT office"],
		[DRINK, "Break room"], [DRINK + 1, "Games room"], [DRINK + 2, "Locker room"], [DRINK + 3, "Reception"]],
	[[4, "Hallway"], [1, "Garage|Mudroom|Storage room"], [0, "Living room|Home office|Den"], [2, "Upstairs landing"], [CRATE, "Back garden", Vector3(-4, 0, -10.6)], [BENCH, "Front garden", Vector3(5, 0, 17.6)],
		[DRINK, "Kitchen|Utility room|Dining room|Garden"], [DRINK + 1, "Family room|Main bedroom"], [DRINK + 2, "Back garden", Vector3(6, 0, -10.6)], [DRINK + 3, "Garage|Hallway"]],
	[[4, "Bakery & deli", Vector3(21.7, 1.45, -2.4)], [1, "Produce"], [0, "Storage room|Staff room|Manager's office"], [2, "Car park", Vector3(4.5, 0, 18.4)], [CRATE, "Dairy aisle"], [BENCH, "Service alley", Vector3(2, 0, -18.6)],
		[DRINK, "Staff room"], [DRINK + 1, "Manager's office"], [DRINK + 2, "Car park", Vector3(12, 0, 18.6)], [DRINK + 3, "Bakery & deli", Vector3(17, 0, -11.6)]],
	[[4, "North lawn"], [1, "Toilet block"], [0, "Maintenance yard"], [2, "Picnic lawn"], [CRATE, "Garden beds", Vector3(-19.5, 0, 21.8), 0.0], [BENCH, "Maintenance yard"],
		[DRINK, "Toilet block"], [DRINK + 1, "Sports court", Vector3(20.4, 0, 1.2), 0.0], [DRINK + 2, "Duck pond", Vector3(14.6, 0, 24.5), 0.0], [DRINK + 3, "North lawn"]],
	[[4, "Hallway"], [1, "Girls' toilets"], [0, "Cafeteria"], [2, "Classroom B"], [CRATE, "Gym"], [BENCH, "Library|Computer lab|Art room|Classroom A"],
		[DRINK, "Staff room"], [DRINK + 1, "Gym"], [DRINK + 2, "School yard", Vector3(0, 0, 20.6)], [DRINK + 3, "Entrance lobby|Hallway"]],
]

const SIZES := {CRATE: Vector3(1.36, 0.95, 0.78), BENCH: Vector3(1.8, 1.9, 0.8)}
const PRICES := {0: 1400, 1: 1000, 2: 1600, 3: 300, 4: 800, CRATE: 950, BENCH: 4000}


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
