extends MapBuilder
## Map 1: Office. The whole layout as data, moved out of scripts/map.gd in 1.31.2 (one file per map).
## MapBuilder.defs() reads `def()` (map ids follow MapBuilder.MAP_FILES), MapDressing adds to it, MapBuilder.build() builds
## it; what each key means is written at the top of scripts/map.gd. The helpers of map.gd are this file's own (it extends
## MapBuilder), so they are called without a prefix.

static func def() -> Dictionary:
	var desk := Color(0.76, 0.69, 0.56)
	var cream := Color(0.87, 0.85, 0.79)
	var wood := Color(0.52, 0.38, 0.25)
	var partition_a := Color(0.5, 0.56, 0.65)
	var partition_b := Color(0.58, 0.61, 0.66)
	var accent_navy := Color(0.18, 0.25, 0.35)
	var accent_green := Color(0.27, 0.38, 0.32)
	var accent_teal := Color(0.23, 0.44, 0.45)
	var charcoal := Color(0.17, 0.19, 0.22)
	var wall := Color(0.9, 0.89, 0.86)
	var trim := Color(0.36, 0.3, 0.24)
	var walls: Array = []
	var solids: Array = [
		[Vector3(0, 4.1, 0), Vector3(48, 0.2, 48), Color(0.93, 0.94, 0.95), "plaster"],
	]
	var blocks: Array = []
	var fixed: Array = []
	var platforms: Array = []
	var panels: Array = []
	var set_dress: Array = []
	var bench := PropLibrary.id_of("Bench")
	var arcade := PropLibrary.id_of("Arcade Cabinet")
	var coffee_table := PropLibrary.id_of("Coffee Table")
	var archive := PropLibrary.id_of("Archive Box")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var book_bag := PropLibrary.id_of("Book Bag")
	var armchair := PropLibrary.id_of("Armchair")
	var kitchen_sink := PropLibrary.id_of("Kitchen Sink")
	var flower_pot := PropLibrary.id_of("Potted Flower")
	var mop := PropLibrary.id_of("Mop Bucket")
	var ladder := PropLibrary.id_of("Step Ladder")
	var desk_fan := PropLibrary.id_of("Desk Fan")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var shredder := PropLibrary.id_of("Shredder")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var vacuum := PropLibrary.id_of("Vacuum")
	var scooter := PropLibrary.id_of("Scooter")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var tool_cart := PropLibrary.id_of("Tool Cart")
	var skateboard := PropLibrary.id_of("Skateboard")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var bicycle := PropLibrary.id_of("Bicycle")
	var umbrella := PropLibrary.id_of("Umbrella Stand")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var mug := PropLibrary.id_of("Mug")
	var book_pile := PropLibrary.id_of("Book Pile")
	var cushion := PropLibrary.id_of("Cushion")
	var shoes := PropLibrary.id_of("Shoe Pair")
	var towels := PropLibrary.id_of("Towel Stack")
	var kettle := PropLibrary.id_of("Kettle")
	var fruit_bowl := PropLibrary.id_of("Fruit Bowl")
	# --- floor plan (map prop rework, docs/MAP_PROP_REFERENCE.md): lobby and six offices on the
	# north side, a 2 m corridor, store/copy/training/mail/break rooms and toilets down the west
	# side, meeting/print/records rooms, phone booths, IT and the server room down the east side,
	# three double cubicle rows in the middle and lounge/games/library/locker/bike/wellness/first
	# aid rooms along the south. 0.2 m partitions to the ceiling, 1.4 m doors.
	_wall_openings(walls, solids, "x", -16.0, -24.0, 24.0, 0.2, 0.0, 4.0, [[-9.0, 1.4, 0.0, 2.3], [0.0, 4.0, 0.0, 2.8], [9.0, 1.4, 0.0, 2.3], [16.5, 1.4, 0.0, 2.3]], wall, "plaster") # S1
	_wall_openings(walls, solids, "x", -18.0, -24.0, -6.0, 0.2, 0.0, 4.0, [[-21.0, 1.4, 0.0, 2.3], [-15.0, 1.4, 0.0, 2.3], [-9.0, 1.4, 0.0, 2.3]], wall, "plaster") # S2
	_wall_openings(walls, solids, "x", -18.0, 6.0, 24.0, 0.2, 0.0, 4.0, [[9.0, 1.4, 0.0, 2.3], [15.0, 1.4, 0.0, 2.3], [21.0, 1.4, 0.0, 2.3]], wall, "plaster") # S3
	_wall_openings(walls, solids, "z", -18.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S4
	_wall_openings(walls, solids, "z", -12.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S5
	_wall_openings(walls, solids, "z", -6.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S6
	_wall_openings(walls, solids, "z", 6.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S7
	_wall_openings(walls, solids, "z", 12.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S8
	_wall_openings(walls, solids, "z", 18.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S9
	_wall_openings(walls, solids, "z", -14.0, -16.0, 24.0, 0.2, 0.0, 4.0, [[-13.0, 1.4, 0.0, 2.3], [-7.0, 1.4, 0.0, 2.3], [-2.5, 1.4, 0.0, 2.3], [0.5, 1.4, 0.0, 2.3], [5.0, 1.4, 0.0, 2.3], [12.0, 1.4, 0.0, 2.3], [18.0, 1.4, 0.0, 2.3], [22.0, 1.4, 0.0, 2.3]], wall, "plaster") # W1
	_wall_openings(walls, solids, "x", -10.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W2
	_wall_openings(walls, solids, "x", -4.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W3
	_wall_openings(walls, solids, "x", 2.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W4
	_wall_openings(walls, solids, "x", 8.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W5
	_wall_openings(walls, solids, "x", 16.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W6
	_wall_openings(walls, solids, "x", 20.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W7
	_wall_openings(walls, solids, "z", -19.0, -16.0, -4.0, 0.2, 0.0, 4.0, [[-13.0, 1.4, 0.0, 2.3], [-7.0, 1.4, 0.0, 2.3]], wall, "plaster") # W8
	_wall_openings(walls, solids, "z", -19.0, 2.0, 8.0, 0.2, 0.0, 4.0, [[5.0, 1.4, 0.0, 2.3]], wall, "plaster") # W9
	_wall_openings(walls, solids, "z", 14.0, -16.0, 24.0, 0.2, 0.0, 4.0, [[-13.6, 2.0, 2.65, 3.65], [-10.4, 2.0, 2.65, 3.65], [-12.0, 1.4, 0.0, 2.3], [-5.0, 1.4, 0.0, 2.3], [0.5, 1.4, 0.0, 2.3], [4.25, 1.4, 0.0, 2.3], [6.75, 1.4, 0.0, 2.3], [11.0, 1.4, 0.0, 2.3]], wall, "plaster") # E1
	_wall_openings(walls, solids, "x", -8.0, 14.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E2
	_wall_openings(walls, solids, "x", -2.0, 14.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E3
	_wall_openings(walls, solids, "x", 3.0, 14.0, 19.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E4
	_wall_openings(walls, solids, "x", 5.5, 14.0, 19.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E5
	_wall_openings(walls, solids, "x", 8.0, 14.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E6
	_wall_openings(walls, solids, "x", 14.0, 14.0, 24.0, 0.2, 0.0, 4.0, [[17.0, 1.4, 0.0, 2.3]], wall, "plaster") # E7
	_wall_openings(walls, solids, "z", 19.0, -2.0, 8.0, 0.2, 0.0, 4.0, [[0.5, 1.4, 0.0, 2.3]], wall, "plaster") # E8
	_wall_openings(walls, solids, "x", 10.0, -14.0, 14.0, 0.2, 0.0, 4.0, [[-11.0, 1.4, 0.0, 2.3], [-5.0, 1.4, 0.0, 2.3], [2.0, 1.4, 0.0, 2.3], [10.0, 1.4, 0.0, 2.3]], wall, "plaster") # N1
	_wall_openings(walls, solids, "z", -2.0, 10.0, 17.0, 0.2, 0.0, 4.0, [[13.5, 1.4, 0.0, 2.3]], wall, "plaster") # N2
	_wall_openings(walls, solids, "z", 6.0, 10.0, 17.0, 0.2, 0.0, 4.0, [[13.5, 1.4, 0.0, 2.3]], wall, "plaster") # N3
	_wall_openings(walls, solids, "x", 17.0, -14.0, 14.0, 0.2, 0.0, 4.0, [[-10.0, 1.4, 0.0, 2.3], [-4.0, 1.4, 0.0, 2.3], [5.0, 1.4, 0.0, 2.3], [11.0, 1.4, 0.0, 2.3]], wall, "plaster") # N4
	_wall_openings(walls, solids, "z", -6.0, 17.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # N5
	_wall_openings(walls, solids, "z", 2.0, 17.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # N6
	_wall_openings(walls, solids, "z", 8.0, 17.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # N7
	for sz: Array in [[-14.6, -12.7], [-11.3, -9.4]]: # the walls under the meeting room's inner windows
		for side: float in [-1.0, 1.0]:
			_wall_sill_trim(panels, "z", 14.0, sz[0], sz[1], 2.65, 0.2, side, Color(0.55, 0.6, 0.64), Color(0.23, 0.25, 0.265))
	for dt: Array in [
			["x", -16.0, -9.0, 0.0], ["x", -16.0, 9.0, 0.0], ["x", -16.0, 16.5, 0.0], ["x", -18.0, -21.0, 0.0],
			["x", -18.0, -15.0, 0.0], ["x", -18.0, -9.0, 0.0], ["x", -18.0, 9.0, 0.0], ["x", -18.0, 15.0, 0.0],
			["x", -18.0, 21.0, 0.0], ["z", -14.0, -13.0, 0.0], ["z", -14.0, -7.0, 0.0], ["z", -14.0, -2.5, 0.0],
			["z", -14.0, 0.5, 0.0], ["z", -14.0, 5.0, 0.0], ["z", -14.0, 12.0, 0.0], ["z", -14.0, 18.0, 0.0],
			["z", -14.0, 22.0, 0.0], ["z", -19.0, -13.0, 0.0], ["z", -19.0, -7.0, 0.0], ["z", -19.0, 5.0, 0.0],
			["z", 14.0, -12.0, 0.0], ["z", 14.0, -5.0, 0.0], ["z", 14.0, 0.5, 0.0], ["z", 14.0, 4.25, 0.0],
			["z", 14.0, 6.75, 0.0], ["z", 14.0, 11.0, 0.0], ["x", 14.0, 17.0, 0.0], ["z", 19.0, 0.5, 0.0],
			["x", 10.0, -11.0, 0.0], ["x", 10.0, -5.0, 0.0], ["x", 10.0, 2.0, 0.0], ["x", 10.0, 10.0, 0.0],
			["z", -2.0, 13.5, 0.0], ["z", 6.0, 13.5, 0.0], ["x", 17.0, -10.0, 0.0], ["x", 17.0, -4.0, 0.0],
			["x", 17.0, 5.0, 0.0], ["x", 17.0, 11.0, 0.0]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)

	# --- built-in furniture: cubicle partitions and desks, counters, shelving, stall walls
	blocks.append({"r": Vector4(-6.8, -11.4, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-10.77, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.77, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(6.8, -11.4, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.83, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(2.83, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-6.8, -4.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-10.77, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.77, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(6.8, -4.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.83, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(2.83, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-6.8, 1.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-10.77, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.77, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(6.8, 1.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.83, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(2.83, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(4.65, -20.6, 0.7, 3.2), "h": 1.05, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-4.4, -20.0, 0.7, 1.2), "h": 0.45, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-21.5, -22.0, 2.2, 0.8), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-15.0, -21.3, 2.0, 1.2), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-10.2, -23.4, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-7.8, -23.4, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(8.8, -21.85, 2.4, 0.9), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(14.7, -22.0, 2.2, 0.8), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(21.025, -23.4, 5.45, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-15.65, -4.925, 1.5, 1.55), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-21.4, -1.75, 0.7, 3.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-19.0, -1.75, 0.7, 3.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-16.7, -1.75, 0.7, 3.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.15, 7.6, 3.5, 0.6), "h": 0.9, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-16.6, 5.95, 1.4, 0.8), "h": 0.9, "color": wood, "mat": "wood", "table": true}) # mail room sorting table
	blocks.append({"r": Vector4(-23.45, 11.15, 0.6, 6.1), "h": 0.92, "color": cream, "mat": "wood"})
	blocks.append({"r": Vector4(-20.0, 10.6, 1.2, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.2, 13.6, 1.2, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.3, 19.15, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
	blocks.append({"r": Vector4(-20.9, 19.15, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
	blocks.append({"r": Vector4(-19.5, 19.15, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
	blocks.append({"r": Vector4(-22.3, 23.0, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
	blocks.append({"r": Vector4(-20.9, 23.0, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
	blocks.append({"r": Vector4(-19.5, 23.0, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "look:stall"})
	blocks.append({"r": Vector4(19.1, -12.0, 5.0, 1.4), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(19.5, -5.0, 3.0, 1.2), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(17.125, 3.37, 0.55, 0.5), "h": 0.55, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(17.125, 5.87, 0.55, 0.5), "h": 0.55, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(20.075, 8.45, 7.35, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.6, 13.6, 0.6, 1.1), "h": 0.45, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-6.0, 13.6, 0.6, 1.1), "h": 0.45, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(4.0, 10.35, 2.0, 0.5), "h": 0.5, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(8.425, 19.7, 0.75, 2.0), "h": 0.62, "color": wood, "mat": "wood", "table": true})

	# Open shelving in the stores (1.21.0: these were solid blocks). Things stand on the boards with
	# gaps between them; about half are real decoys, the rest look-alikes.
	var water_jug := PropLibrary.id_of("Paint Bucket")
	for su: Array in [
			[Vector4(-16.5, -15.625, 4.8, 0.55), 2, [archive, archive, water_pack, -1, archive, loo_roll, archive, -1]], # storage
			[Vector4(-18.625, -14.575, 0.55, 1.55), 2, [archive, -1, loo_roll, archive, archive]],
			[Vector4(-18.625, -11.15, 0.55, 2.1), 3, [archive, water_pack, -1, archive, archive, water_pack, loo_roll]],
			[Vector4(-21.425, -15.625, 4.65, 0.55), 2, [archive, archive, binders, archive, -1, archive, archive]], # archive
			[Vector4(-21.8, -13.025, 2.4, 0.55), 2, [archive, -1, archive, binders, archive]],
			[Vector4(-21.425, -9.625, 4.65, 0.55), 3, [binders, book_pile, archive, pencil_cup, -1, binders, towels, book_pile]], # stationery
			[Vector4(-23.475, -6.725, 0.55, 5.25), 2, [loo_roll, water_pack, archive, -1, binders, loo_roll, water_jug]],
			[Vector4(-21.875, 7.625, 3.75, 0.55), 2, [detergent, loo_roll, -1, towels, detergent, water_jug, loo_roll]], # cleaner
			[Vector4(23.475, 3.0, 0.55, 9.8), 2, [archive, archive, binders, archive, -1, archive, book_pile]], # records
			[Vector4(21.175, 3.0, 0.55, 7.0), 2, [archive, -1, archive, archive, binders, -1, archive]]]:
		_stock_shelf(fixed, set_dress, su[0], _shelf_unit(solids, su[0], 1.8, 4, MapBuilder.METAL_SHELF, "metal"), su[1], su[2])

	# --- hand-placed rooms: anchors against the walls, companions beside them, clutter on every
	# desk and shelf; door lanes kept 1.3 m clear, 1.2 m+ lanes everywhere.
	# Cubicle farm: three double rows of 2.4 m cubicles either side of a 4 m spine
	_put(fixed, [
		[14, -10.7, 0.0, -12.67, -10.4], [18, -10.8, 0.75, -11.68, 183.8], [binders, -11.35, 0.75, -11.75, 35.0], [flower_pot, -9.63, 0.0, -11.82, 5.4],
		[14, -10.72, 0.0, -10.03, 203.7], [18, -10.8, 0.75, -11.12, -0.1], [desk_fan, -11.35, 0.75, -11.05, 27.2], [archive, -9.63, 0.0, -10.98, 4.8],
		[14, -8.37, 0.0, -12.75, -28.9], [18, -8.4, 0.75, -11.68, 182.2], [160, -8.95, 0.75, -11.75, -28.0], [book_bag, -7.23, 0.0, -11.82, -5.2],
		[14, -8.27, 0.0, -10.02, 200.7], [18, -8.4, 0.75, -11.12, -4.3], [pencil_cup, -8.95, 0.75, -11.05, -23.1], [mug, -7.85, 0.75, -11.0, 24.3],
		[6, -7.23, 0.0, -10.98, 3.6], [14, -6.03, 0.0, -12.79, -24.7], [18, -6.0, 0.75, -11.68, 181.4], [book_pile, -6.55, 0.75, -11.75, 5.9],
		[mug, -5.45, 0.75, -11.8, -1.6], [14, -5.95, 0.0, -9.99, 170.0], [18, -6.0, 0.75, -11.12, -1.1], [desk_fan, -6.55, 0.75, -11.05, -30.5],
		[17, -4.83, 0.0, -10.98, 0.0], [14, -3.68, 0.0, -12.85, 19.0], [18, -3.6, 0.75, -11.68, 179.4], [53, -4.15, 0.75, -11.75, 30.1],
		[mug, -3.05, 0.75, -11.8, -11.0], [6, -2.43, 0.0, -11.82, -1.6], [14, -3.59, 0.0, -9.98, 196.3], [18, -3.6, 0.75, -11.12, 0.0],
		[desk_fan, -4.15, 0.75, -11.05, 20.4], [flower_pot, -2.43, 0.0, -10.98, -3.8], [14, 2.97, 0.0, -12.71, -9.2], [18, 2.8, 0.75, -11.68, 177.4],
		[pencil_cup, 2.25, 0.75, -11.75, 26.9], [145, 3.35, 0.75, -11.8, 11.8], [archive, 3.97, 0.0, -11.82, -3.0],
		[14, 2.85, 0.0, -10.03, 197.6], [18, 2.8, 0.75, -11.12, 5.9], [mug, 2.25, 0.75, -11.05, -39.3], [145, 3.35, 0.75, -11.0, -12.2],
		[47, 5.3, 0.0, -12.65, -5.2], [47, 5.3, 0.6, -12.65, 16.8], [47, 6.2, 0.0, -12.7, -3.6], [archive, 5.0, 0.75, -11.8, 167.2],
		[14, 5.27, 0.0, -10.0, 171.9], [18, 5.2, 0.75, -11.12, 1.9], [mug, 4.65, 0.75, -11.05, 1.8], [pencil_cup, 5.75, 0.75, -11.0, 35.3],
		[archive, 6.37, 0.0, -10.98, -7.2], [14, 7.72, 0.0, -12.75, -25.0], [18, 7.6, 0.75, -11.68, 180.6], [mug, 7.05, 0.75, -11.75, -25.7],
		[pencil_cup, 8.15, 0.75, -11.8, -27.3], [17, 8.77, 0.0, -11.82, 180.0], [14, 7.72, 0.0, -9.93, 200.4], [18, 7.6, 0.75, -11.12, 2.8],
		[pencil_cup, 7.05, 0.75, -11.05, -32.5], [binders, 8.15, 0.75, -11.0, -25.5], [6, 8.77, 0.0, -10.98, -4.8], [14, 10.02, 0.0, -12.88, 18.8],
		[18, 10.0, 0.75, -11.68, 184.2], [160, 9.45, 0.75, -11.75, 36.1], [14, 9.93, 0.0, -10.07, 201.2], [18, 10.0, 0.75, -11.12, -4.1],
		[74, 9.45, 0.75, -11.05, -27.3], [pencil_cup, 10.55, 0.75, -11.0, 36.6], [archive, 11.17, 0.0, -10.98, -0.3], [14, -10.72, 0.0, -6.16, 4.3],
		[18, -10.8, 0.75, -5.08, 174.6], [desk_fan, -11.35, 0.75, -5.15, 17.5], [binders, -10.25, 0.75, -5.2, -11.2], [book_bag, -9.63, 0.0, -5.22, -5.2],
		[14, -10.74, 0.0, -3.44, 183.3], [18, -10.8, 0.75, -4.52, 1.8], [pencil_cup, -11.35, 0.75, -4.45, 13.1], [6, -9.63, 0.0, -4.38, 1.6],
		[14, -8.39, 0.0, -6.17, 4.8], [18, -8.4, 0.75, -5.08, 185.6], [book_pile, -8.95, 0.75, -5.15, 16.1], [archive, -7.23, 0.0, -5.22, -1.3],
		[14, -7.8, 0.0, -2.25, 320.0], [18, -8.4, 0.75, -4.52, -2.4], [pencil_cup, -8.95, 0.75, -4.45, 30.9],
		[binders, -7.85, 0.75, -4.4, -2.8], [14, -5.9, 0.0, -6.24, 10.7], [18, -6.0, 0.75, -5.08, 179.9], [binders, -6.55, 0.75, -5.15, -38.4],
		[book_pile, -5.45, 0.75, -5.2, 37.2], [6, -4.83, 0.0, -5.22, 2.5], [14, -5.92, 0.0, -3.52, 163.8], [18, -6.0, 0.75, -4.52, -4.2],
		[binders, -6.55, 0.75, -4.45, 39.4], [160, -5.45, 0.75, -4.4, -38.7], [flower_pot, -4.83, 0.0, -4.38, -0.8], [14, -3.57, 0.0, -6.27, -4.6],
		[18, -3.6, 0.75, -5.08, 175.8], [29, -4.15, 0.75, -5.15, -21.7], [archive, -2.43, 0.0, -5.22, 0.7],
		[14, -3.49, 0.0, -3.41, 158.9], [18, -3.6, 0.75, -4.52, -5.7], [desk_fan, -4.15, 0.75, -4.45, -18.5], [book_bag, -2.43, 0.0, -4.38, -3.4],
		[14, 2.86, 0.0, -6.25, 0.7], [18, 2.8, 0.75, -5.08, 184.0], [pencil_cup, 2.25, 0.75, -5.15, 28.8], [binders, 3.35, 0.75, -5.2, 24.5],
		[14, 2.94, 0.0, -3.39, 175.8], [18, 2.8, 0.75, -4.52, 4.4], [160, 2.25, 0.75, -4.45, 29.7], [binders, 3.35, 0.75, -4.4, -24.7],
		[archive, 3.97, 0.0, -4.38, 3.9], [14, 5.35, 0.0, -6.21, 9.8], [18, 5.2, 0.75, -5.08, 184.3], [book_pile, 4.65, 0.75, -5.15, -20.1],
		[binders, 5.75, 0.75, -5.2, 19.1], [17, 6.37, 0.0, -5.22, 180.0], [14, 5.2, 0.0, -3.51, 200.9], [18, 5.2, 0.75, -4.52, -5.4],
		[desk_fan, 4.65, 0.75, -4.45, 0.4], [6, 6.37, 0.0, -4.38, -6.3], [14, 7.57, 0.0, -6.06, 6.2], [18, 7.28, 0.75, -5.08, 174.0],
		[pencil_cup, 7.62, 0.75, -5.4, -4.5], [18, 7.95, 0.75, -5.08, 188.0], [flower_pot, 8.77, 0.0, -5.22, 7.1], [14, 7.54, 0.0, -3.42, 210.0],
		[18, 7.6, 0.75, -4.52, 2.7], [desk_fan, 7.05, 0.75, -4.45, 32.2], [14, 10.12, 0.0, -6.25, 11.1], [18, 10.0, 0.75, -5.08, 184.2],
		[book_pile, 9.45, 0.75, -5.15, -2.6], [book_bag, 11.17, 0.0, -5.22, -4.7], [14, 10.01, 0.0, -3.44, 205.8], [18, 10.0, 0.75, -4.52, -3.3],
		[mug, 9.45, 0.75, -4.45, -19.6], [6, 11.17, 0.0, -4.38, -0.8], [14, -10.88, 0.0, 0.33, 3.9], [18, -10.8, 0.75, 1.52, 174.1],
		[binders, -11.35, 0.75, 1.45, -29.7], [146, -10.25, 0.75, 1.4, 21.1], [archive, -9.63, 0.0, 1.38, -0.1],
		[14, -10.83, 0.0, 3.23, 199.9], [18, -10.8, 0.75, 2.08, -4.5], [book_pile, -11.35, 0.75, 2.15, -17.5], [17, -9.63, 0.0, 2.22, 0.0],
		[14, -8.4, 0.0, 0.39, 0.5], [18, -8.4, 0.75, 1.52, 182.9], [mug, -8.95, 0.75, 1.45, -25.7], [desk_fan, -7.85, 0.75, 1.4, 15.5],
		[14, -8.44, 0.0, 3.17, 165.5], [18, -8.4, 0.75, 2.08, 0.2], [mug, -8.95, 0.75, 2.15, -16.5], [pencil_cup, -7.85, 0.75, 2.2, -22.0],
		[flower_pot, -7.23, 0.0, 2.22, 0.0], [14, -5.96, 0.0, 0.37, 4.9], [18, -6.0, 0.75, 1.52, 184.3], [book_pile, -6.55, 0.75, 1.45, -35.1],
		[pencil_cup, -5.45, 0.75, 1.4, 6.5], [archive, -4.83, 0.0, 1.38, 6.6], [14, -5.97, 0.0, 3.25, 175.1],
		[18, -6.0, 0.75, 2.08, 3.9], [book_pile, -6.55, 0.75, 2.15, -1.7], [bottle, -5.45, 0.75, 2.2, -19.4], [book_bag, -4.83, 0.0, 2.22, 0.5],
		[14, -3.43, 0.0, 0.45, -27.5], [18, -3.6, 0.75, 1.52, 178.8], [binders, -4.15, 0.75, 1.45, 20.0], [6, -2.43, 0.0, 1.38, 3.7],
		[14, -3.66, 0.0, 3.11, 207.6], [18, -3.6, 0.75, 2.08, -1.4], [book_pile, -4.15, 0.75, 2.15, -6.4], [145, -3.05, 0.75, 2.2, -22.2],
		[14, 2.9, 0.0, 0.43, -16.6], [18, 2.8, 0.75, 1.52, 178.8], [mug, 2.25, 0.75, 1.45, -21.6], [binders, 3.35, 0.75, 1.4, 1.3],
		[17, 3.97, 0.0, 1.38, 180.0], [14, 2.8, 0.0, 2.85, 180.0],
		[6, 3.97, 0.0, 2.22, -7.7], [14, 5.17, 0.0, 0.48, 6.6], [18, 5.2, 0.75, 1.52, 183.4],
		[145, 4.65, 0.75, 1.45, -18.7], [book_pile, 5.75, 0.75, 1.4, -22.4], [flower_pot, 6.37, 0.0, 1.38, -2.1], [14, 5.36, 0.0, 3.27, 184.5],
		[18, 5.2, 0.75, 2.08, -2.8], [binders, 4.65, 0.75, 2.15, 26.6], [mug, 5.75, 0.75, 2.2, -25.6], [archive, 6.37, 0.0, 2.22, 4.4],
		[14, 7.53, 0.0, 0.53, 0.2], [18, 7.6, 0.75, 1.52, 185.9], [bottle, 7.05, 0.75, 1.45, 19.3], [book_pile, 8.15, 0.75, 1.4, -38.5],
		[14, 7.73, 0.0, 3.28, 160.9], [18, 7.6, 0.75, 2.08, -0.4], [binders, 7.05, 0.75, 2.15, 12.1], [mug, 8.15, 0.75, 2.2, 20.4],
		[6, 8.77, 0.0, 2.22, 6.0], [14, 9.91, 0.0, 0.31, -27.7], [18, 10.0, 0.75, 1.52, 177.8], [desk_fan, 9.45, 0.75, 1.45, 23.2],
		[146, 10.55, 0.75, 1.4, -14.0], [archive, 11.17, 0.0, 1.38, 3.0], [14, 10.18, 0.0, 3.13, 155.0],
		[18, 10.0, 0.75, 2.08, 3.4], [book_pile, 9.45, 0.75, 2.15, 37.1], [mug, 10.55, 0.75, 2.2, 2.9], [17, 11.17, 0.0, 2.22, 0.0],
		[7, -1.73, 0.0, -11.4, 90.0], [16, -1.73, 0.9, -11.15, 90.0], [archive, -1.73, 0.9, -11.72, 89.2], [recycle, 1.65, 0.0, -11.73, -4.7],
		[recycle, 1.65, 0.0, -11.07, -0.1], [15, -11.92, 0.0, -11.4, 0.0], [15, 11.92, 0.0, -11.4, 0.0], [8, -1.75, 0.0, -5.1, 0.0],
		[15, -1.68, 0.0, -4.4, 0.0], [7, 1.73, 0.0, -4.8, 270.0], [16, 1.73, 0.9, -5.05, 270.0], [binders, 1.73, 0.9, -4.45, 270.0],
		[15, -11.92, 0.0, -4.8, 0.0], [15, 11.92, 0.0, -4.8, 0.0], [recycle, -1.65, 0.0, 1.47, -7.1], [recycle, -1.65, 0.0, 2.13, -9.5],
		[8, 1.75, 0.0, 1.5, 0.0], [15, 1.68, 0.0, 2.2, 0.0], [15, -11.92, 0.0, 1.8, 0.0], [15, 11.92, 0.0, 1.8, 0.0],
		[10, -8.0, 0.0, 9.42, 180.0], [6, -9.4, 0.0, 9.56, -1.9], [15, -6.7, 0.0, 9.57, 180.0], [10, 6.0, 0.0, 9.42, 180.0],
		[6, 4.6, 0.0, 9.54, -7.1], [15, 7.3, 0.0, 9.57, 180.0]
	])
	# South strip of the farm (1.21.0): a print island, a project table and planting
	blocks.append({"r": Vector4(-7.0, 6.3, 2.6, 0.7), "h": 0.9, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.0, 6.3, 2.6, 1.1), "h": 0.75, "color": desk, "mat": "wood", "table": true})
	_put(fixed, [
		[16, -7.85, 0.9, 6.3, 180.0], [16, -6.15, 0.9, 6.3, 180.0], [binders, -7.1, 0.9, 6.25, 10.0], [binders, -6.85, 0.9, 6.3, -6.0],
		[57, -9.0, 0.0, 6.3, 270.0], [recycle, -5.3, 0.0, 6.3, 4.0], [archive, -4.75, 0.0, 6.4, 92.0],
		[14, 6.4, 0.0, 5.3, 8.0], [14, 7.7, 0.0, 5.25, -14.0], [14, 6.3, 0.0, 7.3, 172.0], [14, 7.6, 0.0, 7.35, 190.0],
		[book_pile, 6.4, 0.75, 6.4, 20.0], [binders, 7.3, 0.75, 6.2, 60.0], [mug, 7.75, 0.75, 6.45, 10.0], [mug, 6.0, 0.75, 6.1, 70.0],
		[58, 9.3, 0.0, 6.3, 270.0],
		[62, -12.6, 0.0, 7.6, 90.0], [15, -12.6, 0.0, 6.5, 0.0], [62, 12.6, 0.0, 8.2, 90.0], [15, 12.6, 0.0, 9.35, 0.0]
	])
	# Reception: reception desk on the east side, waiting group opposite, coats by the windows
	_put(fixed, [
		[18, 4.65, 1.05, -20.9, 90.0], [18, 4.65, 1.05, -19.7, 90.0], [pencil_cup, 4.65, 1.05, -21.9, 0.0], [binders, 4.7, 1.05, -19.35, 90.0],
		[mug, 4.75, 1.05, -20.3, 120.0], [mug, 4.6, 1.05, -21.55, 40.0], [mug, 4.8, 1.05, -20.0, 200.0], [14, 5.5, 0.0, -20.6, 287.3],
		[17, 5.57, 0.0, -23.2, 270.0], [17, 5.57, 0.0, -22.6, 270.0], [recycle, 3.6, 0.0, -16.5, 1.9], [10, -5.42, 0.0, -20.0, 90.0],
		[book_pile, -4.4, 0.45, -20.35, 20.0], [book_pile, -4.4, 0.45, -19.7, 70.0], [book_pile, -4.4, 0.67, -19.7, 40.0], [armchair, -4.4, 0.0, -21.6, 22.9],
		[armchair, -4.4, 0.0, -18.45, 170.6], [11, -5.65, 0.0, -22.6, 0.0], [15, -5.55, 0.0, -23.4, 0.0], [coat_rack, -3.2, 0.0, -23.47, 0.0],
		[umbrella, -2.4, 0.0, -23.48, 0.0], [15, 1.45, 0.0, -23.42, 0.0], [10, 0.0, 0.0, -23.2, 0.0], [8, 2.6, 0.0, -23.48, 0.0], [archive, 3.5, 0.0, -23.5, 4.0], [archive, 3.5, 0.38, -23.5, -7.0], [15, -2.75, 0.0, -16.5, 0.0], [15, 2.75, 0.0, -16.5, 0.0]
	])
	# HR office: desk facing the door, filing run, archive stack
	_put(fixed, [
		[14, -21.5, 0.0, -22.95, -11.9], [18, -21.2, 0.75, -22.15, 0.0], [pencil_cup, -22.3, 0.75, -21.85, 0.0], [binders, -20.7, 0.75, -21.9, 30.0],
		[14, -22.0, 0.0, -20.6, 170.8], [14, -20.9, 0.0, -20.5, 201.8], [17, -23.42, 0.0, -23.3, 90.0], [17, -23.42, 0.0, -22.75, 90.0],
		[17, -23.42, 0.0, -22.2, 90.0], [28, -18.31, 0.0, -20.3, 270.0], [archive, -18.55, 0.0, -23.4, 3.4], [archive, -18.55, 0.38, -23.4, 16.1],
		[archive, -19.1, 0.0, -23.45, 12.8], [15, -23.4, 0.0, -18.5, 0.0], [6, -19.85, 0.0, -22.0, 4.0], [binders, -23.45, 1.3, -22.75, 90.0],
		[binders, -23.45, 1.3, -22.2, 80.0]
	])
	# Interview room: small table with four chairs, water and a flipchart
	_put(fixed, [
		[14, -15.5, 0.0, -22.45, -14.1], [14, -14.5, 0.0, -22.45, -11.9], [14, -15.5, 0.0, -20.25, 186.2], [14, -14.5, 0.0, -20.20, 173.1],
		[bottle, -15.4, 0.75, -21.45, 0.0], [bottle, -14.6, 0.75, -21.25, 0.0], [bottle, -15.0, 0.75, -21.10, 0.0], [binders, -14.4, 0.75, -21.60, 80.0],
		[58, -13.0, 0.0, -23.37, 0.0], [8, -17.67, 0.0, -23.3, 90.0], [15, -12.6, 0.0, -18.6, 0.0], [15, -17.5, 0.0, -18.6, 0.0],
		[6, -12.45, 0.0, -21.6, 7.7]
	])
	# Accounts office: two desks back to the wall, filing cabinets and a shredder
	_put(fixed, [
		[14, -10.12, 0.0, -22.5, 183.1], [18, -10.2, 0.75, -23.45, 0.0], [binders, -10.75, 0.75, -23.4, 6.2], [mug, -9.7, 0.75, -23.3, 17.5],
		[14, -7.87, 0.0, -22.5, 200.7], [18, -7.8, 0.75, -23.45, 0.0], [binders, -8.35, 0.75, -23.4, -9.7], [mug, -7.3, 0.75, -23.3, -28.5],
		[17, -11.57, 0.0, -21.2, 90.0], [17, -11.57, 0.0, -20.6, 90.0], [17, -11.57, 0.0, -20.0, 90.0], [17, -6.43, 0.0, -21.5, 270.0],
		[shredder, -6.38, 0.0, -20.8, 270.0], [recycle, -6.47, 0.0, -20.15, 275.1], [mug, -11.55, 1.3, -20.6, 70.0], [binders, -11.55, 1.3, -21.2, 90.0],
		[binders, -11.55, 1.3, -20.0, 90.0], [archive, -6.4, 0.0, -18.55, -7.6], [15, -11.5, 0.0, -18.55, 0.0]
	])
	# Director's office: big desk, two bookshelves, a sitting corner with a globe
	_put(fixed, [
		[14, 8.8, 0.0, -22.85, 9.3], [18, 9.2, 0.75, -21.95, 0.0], [29, 7.85, 0.75, -21.85, 0.0], [book_pile, 9.75, 0.75, -21.7, 20.0],
		[14, 8.3, 0.0, -20.55, 172.1], [14, 9.4, 0.0, -20.5, 160.0], [28, 6.7, 0.0, -23.54, 0.0], [28, 10.95, 0.0, -23.54, 0.0],
		[armchair, 6.65, 0.0, -19.4, 95.2], [44, 11.5, 0.0, -19.0, 0.0], [15, 11.45, 0.0, -21.0, 0.0], [15, 6.55, 0.0, -18.55, 0.0],
		[book_pile, 6.55, 0.0, -21.2, 30.0]
	])
	# Manager's office: desk, two visitor chairs, filing and a coat rack
	_put(fixed, [
		[14, 14.7, 0.0, -22.95, 10.8], [18, 15.0, 0.75, -22.15, 0.0], [desk_fan, 13.85, 0.75, -21.9, 20.0], [mug, 15.55, 0.75, -21.8, 0.0],
		[14, 14.2, 0.0, -20.55, 179.6], [14, 15.3, 0.0, -20.5, 185.1],
		[17, 17.57, 0.0, -23.2, 270.0], [17, 17.57, 0.0, -22.6, 270.0], [28, 12.3, 0.0, -21.0, 90.0], [coat_rack, 17.4, 0.0, -18.65, 0.0],
		[15, 12.55, 0.0, -18.55, 0.0], [archive, 17.4, 0.0, -19.6, -11.9]
	])
	# IT helpdesk: two benches of screens, spare kit in boxes
	_put(fixed, [
		[18, 19.2, 0.75, -23.45, 5.9], [18, 20.4, 0.75, -23.45, 7.5], [18, 21.9, 0.75, -23.45, 2.1], [18, 23.0, 0.75, -23.45, 4.5],
		[14, 19.8, 0.0, -22.45, 157.8], [14, 22.4, 0.0, -22.4, 156.2], [desk_fan, 21.15, 0.75, -23.4, 13.8], [mug, 18.6, 0.75, -23.35, 0.0],
		[mug, 20.9, 0.75, -23.3, 80.0], [mug, 23.5, 0.75, -23.3, 30.0], [22, 23.32, 0.0, -20.5, 270.0], [47, 18.55, 0.0, -19.9, 16.8],
		[47, 18.55, 0.6, -19.9, 10.7], [47, 19.3, 0.0, -18.6, 14.3], [135, 22.3, 0.0, -18.6, 0.0], [tool_cart, 18.6, 0.0, -21.2, 92.0]
	])
	# Storage room: shelving on two walls, box stacks in front, hand truck and ladder
	_put(fixed, [
		[47, -18.0, 0.0, -14.8, -0.4], [archive, -18.0, 0.6, -14.9, -11.2],
		[47, -16.4, 0.0, -14.8, -6.9], [archive, -16.4, 0.6, -14.9, -9.5], [47, -16.8, 0.0, -10.6, -8.0], [47, -16.8, 0.6, -10.6, 3.1],
		[47, -16.0, 0.0, -10.6, 0.7],
		[102, -14.55, 0.0, -11.0, 270.0],
		[ladder, -15.0, 0.0, -14.3, 0.0], [1, -18.6, 1.8, -11.2, 90.0], [1, -18.6, 1.8, -10.5, 90.0], [1, -18.6, 1.8, -14.6, 90.0],
		[archive, -16.0, 1.8, -15.62, 0.0], [archive, -17.4, 1.8, -15.62, 0.0]
	])
	# Archive room: two shelf rows with archive boxes, a ladder
	_put(fixed, [
		[archive, -22.6, 0.38, -10.45, 6.0], [archive, -19.4, 0.0, -14.9, 4.0], [archive, -19.4, 0.38, -14.9, -9.0],
		
		
		[ladder, -19.65, 0.0, -11.0, 90.0], [archive, -23.5, 0.0, -10.45, -10.3],
		[archive, -22.6, 0.0, -10.45, -12.6], [archive, -22.0, 0.0, -10.5, 8.4], [archive, -22.5, 1.8, -13.03, 0.0], [archive, -21.5, 1.8, -13.03, 0.0]
	])
	# Copy room: two copiers, shredder and recycling, paper stock on a cabinet
	_put(fixed, [
		[57, -17.6, 0.0, -9.51, 0.0], [57, -16.2, 0.0, -9.51, 0.0], [7, -17.0, 0.0, -4.38, 180.0], [archive, -17.4, 0.9, -4.45, 9.0],
		[binders, -16.6, 0.9, -4.5, 8.7], [shredder, -14.38, 0.0, -8.9, 270.0], [recycle, -14.46, 0.0, -8.25, 274.3], [recycle, -14.45, 0.0, -4.55, 271.5],
		[archive, -18.55, 0.0, -5.45, -9.1], [archive, -18.55, 0.38, -5.45, 18.1], [archive, -18.55, 0.0, -4.93, -5.6], [6, -14.55, 0.0, -9.53, 1.6],
		[47, -18.45, 0.0, -8.95, 3.5], [47, -18.45, 0.0, -8.25, 2.3], [47, -18.45, 0.6, -8.95, -0.2], [binders, -16.0, 0.9, -5.3, 7.5],
		[binders, -15.25, 0.9, -4.6, 19.1], [1, -16.0, 0.9, -4.6, 7.7]
	])
	# Stationery store: shelves of supplies, boxes and water stock
	_put(fixed, [
		[1, -20.4, 0.0, -8.95, -6.5], [47, -19.65, 0.0, -8.95, 6.5],
		
		
		[47, -19.65, 0.0, -4.6, -17.0], [47, -19.65, 0.6, -4.6, 7.1], [102, -20.4, 0.0, -4.55, 180.0], [1, -23.47, 1.8, -8.2, 90.0]
	])
	# Training room: three table columns facing the screen on the west wall
	_put(fixed, [
		[52, -20.71, 0.0, -3.10, 253.8], [52, -20.67, 0.0, -2.20, 273.3], [52, -20.69, 0.0, -1.30, 264.5], [52, -20.66, 0.0, -0.35, 264.0],
		[binders, -21.40, 0.75, -2.75, 79.4], [bottle, -21.50, 0.75, -0.25, 0.0], [pencil_cup, -21.35, 0.75, -1.55, 0.0], [52, -18.26, 0.0, -3.05, 271.8],
		[52, -18.20, 0.0, -2.20, 279.6], [52, -18.31, 0.0, -1.25, 282.0], [52, -18.26, 0.0, -0.35, 251.1], [binders, -19.00, 0.75, -2.15, 91.0],
		[bottle, -19.10, 0.75, -0.75, 0.0], [pencil_cup, -18.95, 0.75, -1.15, 0.0], [52, -15.93, 0.0, -3.00, 257.9], [52, -15.97, 0.0, -1.75, 286.4],
		[52, -16.02, 0.0, -0.60, 246.5], [binders, -16.70, 0.75, -1.55, 71.0], [bottle, -16.80, 0.75, -1.25, 0.0], [pencil_cup, -16.65, 0.75, -0.75, 0.0],
		[58, -23.2, 0.0, -3.3, 60.0], [124, -23.2, 0.0, 1.35, 0.0], [15, -14.6, 0.0, 1.55, 0.0], [7, -19.0, 0.0, 1.63, 180.0], [53, -19.3, 0.9, 1.63, 180.0], [mug, -18.9, 0.9, 1.6, 20.0], [mug, -18.65, 0.9, 1.65, 80.0], [6, -14.55, 0.0, -3.5, 6.0]
	])
	# Mail room: sorting bench, parcels on the floor, mail trolley
	_put(fixed, [
		[1, -18.4, 0.9, 7.57, 0.0], [1, -17.6, 0.9, 7.57, 3.0], [binders, -16.0, 0.9, 7.6, 9.6], [47, -18.45, 0.0, 2.5, -8.2],
		[47, -18.45, 0.6, 2.5, 13.5], [47, -17.6, 0.0, 2.55, -12.0], [1, -16.8, 0.0, 2.45, -6.0], [102, -16.0, 0.0, 2.55, 0.0],
		[archive, -18.55, 0.0, 3.45, -8.8], [archive, -17.0, 0.9, 5.95, 5.0], [archive, -16.4, 0.9, 6.0, -8.0], [1, -15.0, 0.0, 2.5, 4.0], [1, -15.0, 0.45, 2.5, -10.0], [shredder, -18.6, 0.0, 6.3, 90.0], [recycle, -14.6, 0.0, 7.5, 6.8]
	])
	# Cleaner's store: mops, buckets, wet floor signs and stock
	_put(fixed, [
		
		[mop, -23.3, 0.0, 2.55, 14.5], [mop, -22.6, 0.0, 2.55, 6.0], [94, -23.45, 0.0, 3.6, 86.2],
		[94, -23.45, 0.0, 4.15, 80.7], [94, -23.45, 0.0, 4.7, 94.0], [vacuum, -19.55, 0.0, 2.45, 0.0], [6, -21.8, 0.0, 3.0, 3.7],
		[loo_roll, -23.0, 1.8, 7.62, 0.0], [loo_roll, -21.6, 1.8, 7.62, 0.0]
	])
	# Break room: counter run with sink, fridge and appliances, two tables, vending pair, bin trio
	_put(fixed, [
		[kitchen_sink, -23.45, 0.92, 11.2, 90.0], [12, -23.45, 0.92, 9.0, 90.0], [53, -23.45, 0.92, 12.2, 90.0], [kettle, -23.45, 0.92, 12.75, 90.0],
		[kettle, -23.45, 0.92, 13.4, 90.0], [kettle, -23.45, 0.92, 10.6, 90.0], [fruit_bowl, -23.45, 0.92, 8.45, 0.0], [mug, -23.45, 0.92, 9.75, 0.0],
		[mug, -23.35, 0.92, 10.05, 50.0], [mug, -23.55, 0.92, 13.9, 100.0], [5, -23.32, 0.0, 14.75, 90.0], [water_pack, -20.3, 0.0, 8.35, 13.8],
		[water_pack, -20.3, 0.37, 8.35, -17.2], [96, -19.75, 0.0, 8.35, -10.8], [19, -19.93, 0.0, 9.79, -5.1], [19, -19.94, 0.0, 11.39, 204.0],
		[19, -20.9, 0.0, 10.58, 104.4], [19, -19.12, 0.0, 10.54, 277.1], [mug, -20.25, 0.75, 10.7, 18.5], [fruit_bowl, -19.8, 0.75, 10.5, 19.5],
		[19, -17.23, 0.0, 12.75, -8.1], [19, -17.16, 0.0, 14.37, 181.4], [19, -18.1, 0.0, 13.55, 88.1], [mug, -17.45, 0.75, 13.7, 40.2],
		[fruit_bowl, -17.0, 0.75, 13.4, -2.9], [55, -21.9, 0.0, 8.55, 0.0], [8, -20.95, 0.0, 8.33, 0.0], [6, -16.2, 0.0, 15.56, 2.4],
		[recycle, -15.55, 0.0, 15.54, -3.6], [recycle, -14.9, 0.0, 15.55, 1.4], [15, -14.55, 0.0, 8.55, 0.0]
	])
	# Men's toilets: three stalls on the far wall, two basins by the door
	_put(fixed, [
		[25, -23.0, 0.0, 19.52, 180.0], [loo_roll, -22.55, 0.0, 19.65, 2.6], [25, -21.6, 0.0, 19.52, 180.0], [loo_roll, -21.15, 0.0, 19.65, 1.8],
		[25, -20.2, 0.0, 19.52, 180.0], [loo_roll, -19.75, 0.0, 19.65, 0.4], [26, -16.6, 0.0, 16.38, 0.0], [26, -15.7, 0.0, 16.38, 0.0], [26, -14.8, 0.0, 16.38, 0.0], [loo_roll, -18.2, 0.0, 16.4, 5.0], [loo_roll, -18.2, 0.45, 16.4, -8.0],
		[6, -17.6, 0.0, 16.45, -8.9], [94, -18.4, 0.0, 18.0, -2.8], [mop, -19.35, 0.0, 16.4, -2.1]
	])
	# Women's toilets: three stalls on the far wall, two basins by the door
	_put(fixed, [
		[25, -23.0, 0.0, 23.37, 180.0], [loo_roll, -22.55, 0.0, 23.5, 3.7], [25, -21.6, 0.0, 23.37, 180.0], [loo_roll, -21.15, 0.0, 23.5, 6.9],
		[25, -20.2, 0.0, 23.37, 180.0], [loo_roll, -19.75, 0.0, 23.5, -2.8], [26, -16.6, 0.0, 20.38, 0.0], [26, -15.7, 0.0, 20.38, 0.0], [26, -14.8, 0.0, 20.38, 0.0], [loo_roll, -18.2, 0.0, 20.4, 5.0], [loo_roll, -18.2, 0.45, 20.4, -8.0],
		[6, -17.6, 0.0, 20.45, 8.0], [94, -18.4, 0.0, 22.0, 7.6], [mop, -19.35, 0.0, 20.4, 12.0]
	])
	# Meeting room: long table, ten chairs, TV on the end wall, coffee cabinet
	_put(fixed, [
		[14, 17.14, 0.0, -13.25, -7.2], [14, 17.13, 0.0, -10.75, 168.4], [14, 18.42, 0.0, -13.7, 15.6], [14, 18.34, 0.0, -10.75, 162.8],
		[14, 19.52, 0.0, -13.25, 17.5], [14, 19.69, 0.0, -10.25, 172.6], [14, 20.73, 0.0, -13.25, 12.2], [14, 20.83, 0.0, -10.75, 195.2],
		[14, 16.6, 0.0, -8.75, 180.0], [14, 22.2, 0.0, -12.0, 289.3], [bottle, 17.5, 0.75, -12.3, 32.6], [binders, 19.2, 0.75, -11.7, 9.7],
		[mug, 20.6, 0.75, -12.2, -22.7], [pencil_cup, 18.3, 0.75, -12.1, 0.0], [7, 23.47, 0.0, -12.0, 270.0], [27, 23.45, 0.9, -12.0, 270.0],
		[58, 22.8, 0.0, -15.52, 0.0], [7, 18.0, 0.0, -8.38, 180.0], [53, 17.6, 0.9, -8.37, 180.0], [mug, 18.25, 0.9, -8.35, 0.0],
		[mug, 18.5, 0.9, -8.4, 70.0], [15, 14.55, 0.0, -15.4, 0.0], [15, 23.4, 0.0, -8.55, 0.0], [6, 15.0, 0.0, -8.55, -1.8]
	])
	# Small meeting room: table for six, screen on the wall, whiteboard
	_put(fixed, [
		[14, 18.86, 0.0, -6.01, -24.7], [14, 20.24, 0.0, -6.02, -10.8], [14, 18.81, 0.0, -3.85, 180.0], [14, 20.18, 0.0, -3.87, 202.0],
		[14, 17.41, 0.0, -5.01, 89.2], [14, 21.47, 0.0, -5.06, 276.9], [bottle, 18.5, 0.75, -5.1, 0.0], [bottle, 19.5, 0.75, -4.85, 0.0],
		[bottle, 20.5, 0.75, -5.1, 0.0], [7, 23.47, 0.0, -5.0, 270.0], [27, 23.45, 0.9, -5.0, 270.0], [15, 23.4, 0.0, -2.55, 0.0],
		[15, 14.6, 0.0, -7.45, 0.0], [8, 16.4, 0.0, -7.65, 0.0], [7, 18.6, 0.0, -2.38, 180.0], [53, 18.3, 0.9, -2.38, 180.0], [mug, 18.7, 0.9, -2.35, 30.0], [mug, 18.95, 0.9, -2.4, 120.0], [binders, 19.2, 0.75, -5.2, 12.0], [124, 15.0, 0.0, -2.65, 90.0]
	])
	# Print room: copier, two printers on cabinets, paper and recycling
	_put(fixed, [
		[57, 16.2, 0.0, -1.51, 0.0], [57, 14.95, 0.0, -1.51, 0.0], [archive, 17.15, 0.0, -1.6, 3.0], [archive, 17.15, 0.38, -1.6, -8.0], [7, 17.3, 0.0, 2.62, 180.0], [16, 17.0, 0.9, 2.55, 180.0], [archive, 17.7, 0.9, 2.6, -2.9],
		[recycle, 18.45, 0.0, -1.45, 4.7], [recycle, 18.45, 0.0, -0.72, 4.5], [shredder, 14.6, 0.0, 2.5, 90.0], [archive, 15.3, 0.0, 2.55, 1.5],
		[archive, 15.3, 0.38, 2.55, 13.0]
	])
	# Records room: two open shelf rows of files, a few boxes being sorted
	_put(fixed, [
		[archive, 20.6, 0.0, -1.62, 0.9], [archive, 20.6, 0.38, -1.62, 8.0], [archive, 21.2, 0.0, -1.62, -4.0], [archive, 19.45, 0.0, 5.4, 92.0], [archive, 19.45, 0.38, 5.4, 84.0],
		
		
		
		
		[ladder, 19.45, 0.0, 4.2, 0.0],
		[102, 19.6, 0.0, 7.4, 180.0], [archive, 23.47, 1.8, 0.5, 90.0], [archive, 23.47, 1.8, 3.0, 90.0], [archive, 23.47, 1.8, 5.5, 90.0],
		[47, 19.6, 0.0, -1.45, -8.1]
	])
	# Phone booth A: armchair, side table and a lamp
	_put(fixed, [
		[armchair, 18.38, 0.0, 4.25, 270.0], [11, 18.65, 0.0, 3.4, 0.0], [flower_pot, 18.6, 0.0, 5.1, 0.0], [bottle, 16.6, 0.0, 5.15, 0.0],
		[book_pile, 17.12, 0.55, 3.37, -25.7], [book_pile, 17.12, 0.77, 3.37, -11.4]
	])
	# Phone booth B: armchair, side table and a lamp
	_put(fixed, [
		[armchair, 18.38, 0.0, 6.75, 270.0], [11, 18.65, 0.0, 5.85, 0.0], [flower_pot, 18.55, 0.0, 7.6, 0.0], [bottle, 16.6, 0.0, 7.65, 0.0],
		[book_pile, 17.12, 0.55, 5.87, 5.6], [book_pile, 17.12, 0.77, 5.87, -18.1]
	])
	# IT office: three desks with screens, spare kit and a cable drum
	_put(fixed, [
		[18, 17.0, 0.75, 8.35, 185.7], [18, 18.3, 0.75, 8.35, 183.8], [18, 20.0, 0.75, 8.35, 181.9], [18, 21.4, 0.75, 8.35, 180.1],
		[18, 23.0, 0.75, 8.35, 172.4], [14, 17.63, 0.0, 9.56, 170.6], [14, 20.51, 0.0, 9.6, 150.2], [14, 22.56, 0.0, 9.62, 191.4],
		[desk_fan, 19.2, 0.75, 8.4, 2.1], [mug, 22.3, 0.75, 8.5, 0.0], [mug, 17.6, 0.75, 8.45, 50.0], [mug, 20.7, 0.75, 8.5, 120.0],
		[tool_cart, 23.2, 0.0, 12.6, 270.0], [47, 19.0, 0.0, 13.4, 1.3], [47, 19.0, 0.6, 13.4, -3.5], [47, 19.8, 0.0, 13.45, -3.3],
		[135, 21.0, 0.0, 13.4, 0.0], [22, 23.35, 0.0, 10.6, 270.0]
	])
	# (1.32.0) the IT office's open carpet: a repair island with a screen and tools, a second rack, a trolley (the
	# map stays within its 850 fake props)
	var id_of := PropLibrary.id_of
	_put(fixed, [
		[id_of.call("Dining Table"), 19.0, 0.0, 11.4, 0.0], [18, 18.55, 0.8, 11.18, 180.0], [id_of.call("Toolbox"), 19.45, 0.8, 11.2, 4.0],
		[14, 18.55, 0.0, 10.45, 12.0], [22, 23.35, 0.0, 11.33, 270.0],
		[id_of.call("Projector Cart"), 15.2, 0.0, 12.9, 10.0] # (the north wall by the door stays clear: the Zombies bench stands there)
	])
	# Server room: two rows of racks either side of a 1.2 m cold aisle
	_put(fixed, [
		[22, 18.2, 0.0, 16.4, 90.0], [22, 18.2, 0.0, 17.2, 90.0], [22, 18.2, 0.0, 18.0, 90.0], [22, 18.2, 0.0, 18.8, 90.0],
		[22, 18.2, 0.0, 19.6, 90.0], [22, 18.2, 0.0, 20.4, 90.0], [22, 21.4, 0.0, 16.4, 270.0], [22, 21.4, 0.0, 17.2, 270.0], [22, 21.4, 0.0, 18.0, 270.0],
		[22, 21.4, 0.0, 18.8, 270.0], [22, 21.4, 0.0, 19.6, 270.0], [22, 21.4, 0.0, 20.4, 270.0], [tool_cart, 15.0, 0.0, 22.8, 90.0], [135, 22.9, 0.0, 23.46, 0.0],
		[135, 21.7, 0.0, 23.46, 0.0], [47, 15.0, 0.0, 14.55, 13.9], [47, 15.0, 0.6, 14.55, -24.3], [47, 15.8, 0.0, 14.6, 2.4],
		[ladder, 23.2, 0.0, 15.2, 270.0], [54, 14.45, 0.0, 18.6, 0.0]
	])
	# Lounge: two seating groups on rugs, bookshelf, plants and lamps
	_put(fixed, [
		[10, -12.05, 0.0, 13.6, 90.0], [book_pile, -10.6, 0.45, 13.4, 39.0], [mug, -10.55, 0.45, 13.95, 11.5],
		[mug, -10.7, 0.45, 13.7, -10.0], [armchair, -9.35, 0.0, 12.6, 264.9], [armchair, -9.35, 0.0, 14.65, 264.4],
		[10, -4.55, 0.0, 13.6, 270.0], [book_pile, -6.00, 0.45, 13.4, 22.7], [mug, -5.95, 0.45, 13.95, 79.8], [armchair, -7.25, 0.0, 12.6, 77.2],
		[armchair, -7.25, 0.0, 14.65, 84.8], [28, -8.0, 0.0, 16.69, 180.0], [11, -13.6, 0.0, 16.55, 0.0], [11, -2.4, 0.0, 10.5, 0.0],
		[15, -13.55, 0.0, 10.45, 0.0], [15, -2.45, 0.0, 16.5, 0.0], [book_pile, -9.0, 0.0, 16.5, 30.0]
	])
	# Games room: arcade row, bean bags facing a TV, a ball basket
	_put(fixed, [
		[arcade, -0.05, 0.0, 16.47, 180.0], [arcade, 0.9, 0.0, 16.47, 180.0], [arcade, 1.85, 0.0, 16.47, 180.0], [27, 4.0, 0.5, 10.35, 0.0],
		[bean_bag, 2.4, 0.0, 12.4, -2.1], [bean_bag, 3.45, 0.0, 12.8, -5.0], [bean_bag, 4.45, 0.0, 12.25, 5.5], [126, 5.45, 0.0, 11.35, 90.0],
		[136, 5.6, 0.0, 10.45, 270.0], [15, -1.5, 0.0, 10.5, 0.0], [20, -1.5, 0.0, 14.8, -29.5]
	])
	# Library: shelf wall, reading chairs, a globe
	_put(fixed, [
		[28, 13.7, 0.0, 12.4, 270.0], [28, 13.7, 0.0, 13.45, 270.0], [28, 13.7, 0.0, 14.5, 270.0], [28, 13.7, 0.0, 15.55, 270.0],
		[armchair, 8.0, 0.0, 11.4, 124.8], [armchair, 8.0, 0.0, 15.6, 62.2], [11, 6.5, 0.0, 10.5, 0.0], [coffee_table, 8.1, 0.0, 13.5, 90.0],
		[book_pile, 8.05, 0.5, 13.25, 20.0], [book_pile, 8.15, 0.5, 13.75, 70.0], [44, 12.6, 0.0, 16.4, 0.0], [armchair, 9.3, 0.0, 15.9, 163.4],
		[bean_bag, 11.6, 0.0, 11.9, 0.0], [book_pile, 13.3, 0.0, 16.55, 30.0]
	])
	# Locker room: lockers on two walls, bench, kit bags and coats
	_put(fixed, [
		[42, -6.38, 0.0, 17.45, 270.0], [42, -6.38, 0.0, 17.97, 270.0], [42, -6.38, 0.0, 18.49, 270.0], [42, -6.38, 0.0, 19.01, 270.0],
		[42, -6.38, 0.0, 19.53, 270.0], [42, -6.38, 0.0, 20.05, 270.0], [42, -6.38, 0.0, 20.57, 270.0], [42, -6.38, 0.0, 21.09, 270.0],
		[42, -6.38, 0.0, 21.61, 270.0], [42, -6.38, 0.0, 22.13, 270.0], [42, -6.38, 0.0, 22.65, 270.0], [42, -6.38, 0.0, 23.17, 270.0],
		[bench, -10.0, 0.0, 23.42, 180.0], [bench, -9.0, 0.0, 21.9, 0.0], [sports_bag, -11.6, 0.0, 23.4, -19.9], [sports_bag, -8.4, 0.0, 23.35, 0.7], [sports_bag, -7.3, 0.0, 17.5, 78.1],
		[coat_rack, -13.3, 0.0, 23.35, 0.0], [umbrella, -12.4, 0.0, 23.45, 0.0], [shoes, -12.3, 0.0, 17.31, -7.4], [shoes, -11.85, 0.0, 17.31, -6.7],
		[shoes, -11.4, 0.0, 17.34, -21.2], [6, -13.5, 0.0, 19.9, -0.2]
	])
	# Bike store: bikes in a rack, kit bags and a pump toolbox
	_put(fixed, [
		[bicycle, -5.3, 0.0, 22.85, 91.3], [bicycle, -4.25, 0.0, 22.85, 86.4], [bicycle, -3.2, 0.0, 22.85, 91.6], [bicycle, -2.15, 0.0, 22.85, 90.1],
		[scooter, -0.6, 0.0, 23.3, 80.0], [skateboard, 1.35, 0.0, 22.4, 20.0], [sports_bag, 1.3, 0.0, 18.0, 8.8], [50, -5.55, 0.0, 17.6, 90.0],
		[sports_bag, 0.4, 0.0, 17.6, 17.4], [sports_bag, 1.5, 0.0, 18.9, 88.7], [scooter, 0.5, 0.0, 23.3, 100.0], [bicycle, -5.0, 0.0, 19.3, -4.0],
		[bicycle, -5.02, 0.0, 20.35, 0.6], [bicycle, -5.0, 0.0, 21.4, 3.6], [47, 1.52, 0.0, 20.35, 270.7], [47, 1.52, 0.0, 21.15, 270.4],
		[47, 1.49, 0.6, 20.4, 274.9]
	])
	# (1.32.0) the Bike store's middle and east side: a repair bench with a bike on the stand and a toolbox, two tyres, a cone
	_put(fixed, [
		[id_of.call("Workbench"), -1.6, 0.0, 19.4, 0.0], [bicycle, -1.5, 0.0, 20.6, 8.0], [50, -0.45, 0.0, 19.25, 80.0],
		[id_of.call("Tire"), 0.65, 0.0, 20.0, 0.0], [id_of.call("Tire"), 0.62, 0.3, 20.03, 30.0], [3, -0.6, 0.0, 21.75, 0.0]
	])
	# Wellness room: mats, bean bags, plants and soft light
	_put(fixed, [
		[78, 4.5, 0.0, 22.6, -2.0], [78, 4.5, 0.0, 22.0, -6.2], [78, 4.5, 0.55, 22.0, 1.5], [bean_bag, 2.8, 0.0, 19.3, 17.4],
		[bean_bag, 7.1, 0.0, 18.3, 29.2], [15, 2.5, 0.0, 23.35, 0.0], [15, 7.45, 0.0, 23.35, 0.0], [15, 7.45, 0.0, 20.7, 0.0],
		[11, 2.45, 0.0, 21.4, 0.0], [bottle, 6.0, 0.0, 23.5, 0.0], [bottle, 6.35, 0.0, 23.5, 0.0], [bottle, 3.6, 0.0, 20.95, 0.0],
		[78, 4.0, 0.0, 20.3, 87.5], [78, 5.9, 0.0, 20.3, 90.4], [cushion, 3.4, 0.0, 21.35, 0.4], [cushion, 5.9, 0.0, 21.55, 18.0],
		[cushion, 6.95, 0.0, 21.9, -20.6]
	])
	# First aid room: cot, cabinet, basin and a chair
	_put(fixed, [
		[10, 11.0, 0.0, 23.27, 180.0], [7, 9.0, 0.0, 23.47, 180.0], [54, 8.4, 0.0, 22.9, 0.0], [26, 13.62, 0.0, 19.8, 270.0],
		[14, 10.6, 0.0, 20.2, 200.0], [6, 13.4, 0.0, 17.55, 4.1], [towels, 8.65, 0.9, 23.42, 1.4], [towels, 9.25, 0.9, 23.42, 10.0],
		[towels, 9.25, 1.2, 23.42, 0.0], [cushion, 8.42, 0.62, 20.3, 97.2], [towels, 8.42, 0.62, 19.2, 3.5], [52, 13.45, 0.0, 21.6, 265.8],
		[52, 13.45, 0.0, 22.3, 278.9], [15, 13.4, 0.0, 23.35, 0.0]
	])
	# Corridor: plants at the ends, a water cooler and recycling between the doors
	_put(fixed, [
		[15, -23.4, 0.0, -17.0, 0.0], [15, 23.4, 0.0, -17.0, 0.0], [15, -7.6, 0.0, -16.45, 0.0], [8, -12.0, 0.0, -16.33, 180.0],
		[recycle, -18.0, 0.0, -16.46, 184.6], [recycle, 12.2, 0.0, -16.48, 187.7], [recycle, 19.0, 0.0, -16.46, 183.9], [6, 12.95, 0.0, -16.46, 186.5]
	])

	# --- room features (visual only)
	# Lobby: navy feature wall with a brass reveal behind the coat corner.
	panels.append([Vector3(0, 1.75, -23.73), Vector3(11.6, 1.7, 0.02), accent_navy])
	panels.append([Vector3(0, 0.88, -23.71), Vector3(11.6, 0.04, 0.04), Color(0.8, 0.68, 0.38)])
	# Break room: tiled splashback, wall cupboards and a warm strip under them.
	panels.append([Vector3(-23.73, 1.25, 11.15), Vector3(0.02, 0.62, 6.1), accent_teal, "tile"])
	for bz: float in [8.75, 10.05, 11.35, 12.65, 13.6]:
		panels.append([Vector3(-23.5, 2.15, bz), Vector3(0.45, 0.72, 1.22 if bz < 13.0 else 0.6), cream, "wood"])
		panels.append([Vector3(-23.27, 2.0, bz + 0.3), Vector3(0.02, 0.16, 0.03), charcoal, "metal"])
	# Toilets: tiled dado on the stall wall.
	for tz: float in [19.88, 23.73]:
		panels.append([Vector3(-21.6, 0.95, tz), Vector3(4.2, 1.9, 0.02), Color(0.78, 0.86, 0.88), "tile"])
	for mz: float in [16.14, 20.14]: # mirrors over the basins
		for mx: float in [-16.6, -15.7, -14.8]:
			panels.append([Vector3(mx, 1.6, mz), Vector3(0.6, 0.8, 0.02), charcoal, "painted_metal"])
			panels.append([Vector3(mx, 1.6, mz + 0.012), Vector3(0.54, 0.74, 0.02), Color(0.7, 0.78, 0.82), "mirror", Vector3(0, 0, 1)])
	# Meeting rooms: whiteboards on the north walls.
	for wb: Array in [[Vector3(19.4, 1.65, -15.88), 3.0], [Vector3(19.5, 1.65, -7.88), 2.4]]:
		panels.append([wb[0], Vector3(float(wb[1]) + 0.08, 1.18, 0.03), Color(0.62, 0.64, 0.66), "metal"])
		panels.append([wb[0] + Vector3(0, 0, 0.012), Vector3(float(wb[1]), 1.1, 0.02), Color(0.95, 0.96, 0.95), "painted"])
		panels.append([wb[0] + Vector3(0, -0.6, 0.04), Vector3(float(wb[1]) * 0.6, 0.04, 0.07), Color(0.62, 0.64, 0.66), "metal"])
	# Training room: projector screen on the west wall.
	panels.append([Vector3(-23.72, 1.9, -1.0), Vector3(0.03, 1.7, 3.0), charcoal, "painted_metal"])
	panels.append([Vector3(-23.7, 1.9, -1.0), Vector3(0.02, 1.55, 2.85), Color(0.95, 0.95, 0.93), "painted"])
	# Server room: dark acoustic panels and a yellow hazard band at the door.
	panels.append([Vector3(23.73, 1.8, 19.0), Vector3(0.02, 2.6, 9.6), charcoal, "painted_metal"])
	# Director's office: timber panelling; lounge green and games-room violet feature walls.
	panels.append([Vector3(8.9, 1.45, -23.73), Vector3(5.6, 2.1, 0.02), Color(0.42, 0.3, 0.2), "wood"])
	# (split around the 1.4 m doors at x -10, -4 and 5, trims included)
	panels.append([Vector3(-12.30, 1.6, 16.88), Vector3(3.00, 2.2, 0.02), accent_green])
	panels.append([Vector3(-7.00, 1.6, 16.88), Vector3(4.40, 2.2, 0.02), accent_green])
	panels.append([Vector3(-2.70, 1.6, 16.88), Vector3(1.00, 2.2, 0.02), accent_green])
	panels.append([Vector3(1.20, 1.6, 16.88), Vector3(6.00, 2.2, 0.02), Color(0.3, 0.22, 0.42)])

	var windows: Array = [
		[Vector3(-21.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(-15.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(-9.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(9.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(15.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(21.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(-10.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(-2.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(5.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(11.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(-23.69, 3.15, -21.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(-23.69, 3.15, -13.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(-23.69, 3.15, 12.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(-23.69, 3.15, 22.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(23.69, 3.15, -21.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, -12.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, -5.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, 3.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, 11.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		# interior glazing from the meeting room onto the cubicle farm
		[Vector3(14.0, 3.15, -13.6), Vector3(2.0, 1.0, 0.06), 270.0],
		[Vector3(14.0, 3.15, -10.4), Vector3(2.0, 1.0, 0.06), 270.0],
	]
	# Real holes in the outer shell behind the high windows, so they look out at the sky.
	var boundary_openings: Array = [
		["north", -21.0, 3.0, 2.65, 3.65], ["north", -15.0, 3.0, 2.65, 3.65], ["north", -9.0, 3.0, 2.65, 3.65], ["north", 9.0, 3.0, 2.65, 3.65],
		["north", 15.0, 3.0, 2.65, 3.65], ["north", 21.0, 3.0, 2.65, 3.65], ["south", -10.0, 3.0, 2.65, 3.65], ["south", -2.0, 3.0, 2.65, 3.65],
		["south", 5.0, 3.0, 2.65, 3.65], ["south", 11.0, 3.0, 2.65, 3.65], ["west", -21.0, 2.6, 2.65, 3.65], ["west", -13.0, 2.6, 2.65, 3.65],
		["west", 12.0, 2.6, 2.65, 3.65], ["west", 22.0, 2.6, 2.65, 3.65], ["east", -21.0, 2.6, 2.65, 3.65], ["east", -12.0, 2.6, 2.65, 3.65],
		["east", -5.0, 2.6, 2.65, 3.65], ["east", 3.0, 2.6, 2.65, 3.65], ["east", 11.0, 2.6, 2.65, 3.65],
	]
	# --- outside the building: pavement, road, parked cars, trees and a distant skyline
	var lit: Array = []
	var trees: Array = []
	# ground aprons (visual only; the play area ends at the shell)
	panels.append([Vector3(0, -0.12, -48), Vector3(150, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	panels.append([Vector3(0, -0.12, 48), Vector3(150, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	panels.append([Vector3(-48, -0.12, 0), Vector3(48, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	panels.append([Vector3(48, -0.12, 0), Vector3(48, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	# a 3 m pavement ring hugging the building
	panels.append([Vector3(0, 0.005, -25.5), Vector3(56, 0.03, 3.0), Color(0.66, 0.65, 0.6), "concrete"])
	panels.append([Vector3(0, 0.005, 25.5), Vector3(56, 0.03, 3.0), Color(0.66, 0.65, 0.6), "concrete"])
	panels.append([Vector3(-25.5, 0.005, 0), Vector3(3.0, 0.03, 56), Color(0.66, 0.65, 0.6), "concrete"])
	panels.append([Vector3(25.5, 0.005, 0), Vector3(3.0, 0.03, 56), Color(0.66, 0.65, 0.6), "concrete"])
	# street to the north, with kerbs and lane dashes
	panels.append([Vector3(0, -0.005, -36.5), Vector3(112, 0.03, 7.0), Color(0.22, 0.22, 0.24), "asphalt"])
	panels.append([Vector3(0, 0.006, -32.6), Vector3(112, 0.04, 0.45), Color(0.72, 0.71, 0.66), "concrete"])
	panels.append([Vector3(0, 0.006, -40.4), Vector3(112, 0.04, 0.45), Color(0.72, 0.71, 0.66), "concrete"])
	for i in range(27):
		panels.append([Vector3(-52.0 + float(i) * 4.0, 0.015, -36.5), Vector3(1.9, 0.02, 0.16), Color(0.9, 0.89, 0.78), "painted"])
	# parking apron to the west of the building with painted bays
	panels.append([Vector3(-35.5, 0.002, 0), Vector3(16.0, 0.03, 26.0), Color(0.23, 0.23, 0.25), "asphalt"])
	for i in range(7):
		panels.append([Vector3(-43.0 + float(i) * 2.4, 0.02, 0), Vector3(0.1, 0.02, 5.0), Color(0.88, 0.87, 0.78), "painted"])
	# hedge and rail fence framing the north car park
	for i in range(27):
		panels.append([Vector3(-26.0 + float(i) * 2.0, 0.45, -29.8), Vector3(1.9, 0.9, 0.55), Color(0.25, 0.4, 0.24), "grass"])
	# a real metal fence along the car-park edge, visible from the storage/west windows
	for i in range(14):
		panels.append([Vector3(-43.4, 0.55, -13.0 + float(i) * 2.0), Vector3(0.07, 1.1, 0.07), Color(0.24, 0.26, 0.28), "metal"])
	panels.append([Vector3(-43.4, 0.45, 0.0), Vector3(0.05, 0.05, 26.0), Color(0.24, 0.26, 0.28), "metal"])
	panels.append([Vector3(-43.4, 1.0, 0.0), Vector3(0.05, 0.05, 26.0), Color(0.24, 0.26, 0.28), "metal"])
	# simple skyline: towers beyond the street with a band of lit windows facing the office
	var towers: Array = [
		[-58.0, -58.0, 14.0, 20.0, 10.0, Color(0.52, 0.55, 0.58)],
		[-40.0, -64.0, 10.0, 27.0, 10.0, Color(0.58, 0.6, 0.63)],
		[-22.0, -59.0, 12.0, 17.0, 9.0, Color(0.5, 0.54, 0.56)],
		[-2.0, -67.0, 16.0, 31.0, 13.0, Color(0.46, 0.5, 0.55)],
		[19.0, -60.0, 11.0, 23.0, 9.0, Color(0.57, 0.58, 0.6)],
		[37.0, -65.0, 13.0, 19.0, 10.0, Color(0.51, 0.56, 0.59)],
		[57.0, -58.0, 12.0, 25.0, 10.0, Color(0.54, 0.55, 0.58)],
		[56.0, -22.0, 12.0, 18.0, 12.0, Color(0.5, 0.54, 0.57)],
		[60.0, 6.0, 14.0, 23.0, 12.0, Color(0.56, 0.58, 0.6)],
		[53.0, 31.0, 12.0, 16.0, 12.0, Color(0.5, 0.53, 0.56)],
		[-57.0, -20.0, 12.0, 17.0, 12.0, Color(0.55, 0.57, 0.6)],
		[-61.0, 9.0, 14.0, 21.0, 12.0, Color(0.48, 0.52, 0.55)],
		[-55.0, 35.0, 10.0, 15.0, 10.0, Color(0.56, 0.58, 0.6)],
		[-28.0, 59.0, 14.0, 23.0, 12.0, Color(0.5, 0.54, 0.57)],
		[0.0, 62.0, 20.0, 18.0, 12.0, Color(0.55, 0.57, 0.6)],
		[30.0, 59.0, 16.0, 21.0, 12.0, Color(0.48, 0.52, 0.56)],
	]
	for t: Array in towers:
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		var tw: float = float(t[2])
		var th: float = float(t[3])
		var td: float = float(t[4])
		var tc: Color = t[5]
		tc = tc.darkened(0.16)
		panels.append([Vector3(tx, th * 0.5 - 0.02, tz), Vector3(tw, th, td), tc, "concrete"])
		panels.append([Vector3(tx, th + 0.35, tz), Vector3(tw + 0.5, 0.7, td + 0.5), tc.darkened(0.25), "concrete"])
		panels.append([Vector3(tx, th * 0.55, tz), Vector3(tw + 0.15, th * 0.86, td + 0.15), tc.lightened(0.06), "plaster"])
		# 3 lit window bands on the face that looks toward the office
		var face_z := tz + td * 0.5 + 0.08 if tz < 0.0 else tz - td * 0.5 - 0.08
		var face_x := tx - tw * 0.5 - 0.08 if tx > 0.0 else tx + tw * 0.5 + 0.08
		if absf(tz) > absf(tx): # north/south tower: window bands on the z face
			for trow in 4:
				lit.append([Vector3(tx, th * (0.2 + 0.19 * float(trow)), face_z),
					Vector3(tw * 0.78, 0.32, 0.06), Color(0.72, 0.82, 0.92), 0.22])
		else:
			for trow in 4:
				lit.append([Vector3(face_x, th * (0.2 + 0.19 * float(trow)), tz),
					Vector3(0.06, 0.32, td * 0.78), Color(0.72, 0.82, 0.92), 0.22])
	# a home tower accent on the closest block, so the skyline has some colour
	lit.append([Vector3(-2.0, 24.0, -60.4), Vector3(8.0, 0.4, 0.08), Color(1.0, 0.55, 0.25), 1.4])
	# trees, parked cars and street furniture outside
	trees = [
		[Vector3(-31.0, 0, -26.5), 7.5], [Vector3(29.0, 0, -26.0), 8.0],
		[Vector3(-46.0, 0, 10.0), 7.0], [Vector3(33.0, 0, 12.0), 7.5],
		[Vector3(-27.0, 0, 30.0), 8.5], [Vector3(22.0, 0, 33.0), 7.0],
		[Vector3(38.0, 0, -18.0), 6.5], [Vector3(-35.0, 0, -16.0), 7.0],
		[Vector3(44.0, 0, 25.0), 8.0], [Vector3(-48.0, 0, 27.0), 7.5],
	]
	for i in range(5):
		set_dress.append([93, Vector3(-41.0 + float(i) * 2.4, 0.0, -1.0), 0.0])
	set_dress.append([70, Vector3(-26.0, 0, -27.8), 0.0])
	set_dress.append([70, Vector3(0.0, 0, -27.8), 0.0])
	set_dress.append([70, Vector3(26.0, 0, -27.8), 0.0])
	set_dress.append([70, Vector3(28.0, 0, 6.0), 90.0])
	set_dress.append([70, Vector3(-28.0, 0, -8.0), 270.0])
	set_dress.append([37, Vector3(-20.0, 0, 27.5), 180.0])
	set_dress.append([37, Vector3(14.0, 0, 27.5), 180.0])
	set_dress.append([62, Vector3(24.0, 0, 27.0), 0.0])
	var marks: Array = []
	# carpet runner down the spine between the cubicle rows, lobby and corridor mats
	marks.append([Rect2(-1.0, -15.9, 2.0, 25.8), Color(0.28, 0.34, 0.44)])
	marks.append([Rect2(-1.8, -17.2, 3.6, 0.9), Color(0.45, 0.2, 0.2), 0.03, "fabric"])
	marks.append([Rect2(-1.4, -22.9, 2.8, 1.2), Color(0.3, 0.3, 0.32), 0.03, "fabric"])
	# rugs under the meeting table, the director's sitting corner and the wellness mats
	marks.append([Rect2(15.9, -13.5, 6.4, 3.0), Color(0.16, 0.26, 0.3), 0.03, "fabric"])
	marks.append([Rect2(6.4, -20.6, 2.4, 2.4), Color(0.45, 0.32, 0.22), 0.03, "fabric"])
	marks.append([Rect2(3.0, 20.4, 3.2, 3.2), Color(0.4, 0.5, 0.42), 0.03, "fabric"])
	# yellow safety lines in the stores and the server-room cold aisle
	marks.append([Rect2(-18.9, -14.9, 0.1, 4.7), Color(0.92, 0.72, 0.2)])
	marks.append([Rect2(16.3, 14.2, 1.4, 0.14), Color(0.92, 0.72, 0.2)]) # hazard band inside the server room door
	marks.append([Rect2(18.65, 15.6, 0.08, 5.4), Color(0.35, 0.6, 0.85)])
	marks.append([Rect2(20.95, 15.6, 0.08, 5.4), Color(0.35, 0.6, 0.85)])
	# --- lived-in dressing (visual only: no collision, no decoy count)
	set_dress.append([75, Vector3(19.0, 0.75, -11.75), 0.0])
	set_dress.append([74, Vector3(-16.95, 0.75, 13.85), 5.0])
	var hang: Array = [
		[Vector3(-20.0, 3.05, 10.6), Color(1.0, 0.9, 0.72), 5.0, 1.0], # break tables
		[Vector3(-17.2, 3.05, 13.6), Color(1.0, 0.9, 0.72), 5.0, 1.0],
		[Vector3(19.1, 3.05, -12.0), Color(1.0, 0.92, 0.78), 6.0, 1.1], # meeting table
		[Vector3(-10.6, 3.05, 13.6), Color(1.0, 0.88, 0.7), 5.0, 0.95], # lounge groups
		[Vector3(-6.0, 3.05, 13.6), Color(1.0, 0.88, 0.7), 5.0, 0.95],
		[Vector3(8.8, 3.05, -21.6), Color(1.0, 0.88, 0.7), 4.5, 0.9], # director
		[Vector3(-4.4, 3.05, -20.0), Color(1.0, 0.9, 0.74), 5.0, 0.95], # lobby seating
	]
	var signs: Array = [
		[Vector3(0, 2.75, -23.7), 0.0, "ORDINARY OBJECTS LTD", 4.4, Color(0.92, 0.88, 0.7)],
		[Vector3(5.88, 2.5, -20.5), 270.0, "RECEPTION", 1.8, Color(0.3, 0.22, 0.12)],
		[Vector3(0, 3.2, -15.88), 0.0, "OFFICE", 2.2, Color(0.12, 0.16, 0.22)],
		[Vector3(-21.0, 2.72, -17.88), 0.0, "HR", 0.9, Color(0.16, 0.2, 0.26)],
		[Vector3(-15.0, 2.72, -17.88), 0.0, "INTERVIEW", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(-9.0, 2.72, -17.88), 0.0, "ACCOUNTS", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(9.0, 2.72, -17.88), 0.0, "DIRECTOR", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(15.0, 2.72, -17.88), 0.0, "MANAGER", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(21.0, 2.72, -17.88), 0.0, "IT HELPDESK", 1.6, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, -13.0), 90.0, "STORAGE", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, -7.0), 90.0, "COPY ROOM", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, -1.0), 90.0, "TRAINING", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 5.0), 90.0, "MAIL ROOM", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 12.0), 90.0, "BREAK ROOM", 1.6, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 18.0), 90.0, "MEN", 0.9, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 22.0), 90.0, "WOMEN", 1.1, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, -12.0), 270.0, "MEETING", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, -5.0), 270.0, "MEETING 2", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, 0.5), 270.0, "PRINT", 1.0, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, 5.5), 270.0, "PHONE", 1.0, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, 11.0), 270.0, "IT", 0.7, Color(0.16, 0.2, 0.26)],
		[Vector3(-8.0, 2.72, 9.88), 180.0, "LOUNGE", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(2.0, 2.72, 9.88), 180.0, "GAMES", 1.2, Color(0.16, 0.2, 0.26)],
		[Vector3(10.0, 2.72, 9.88), 180.0, "LIBRARY", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(-10.0, 2.72, 16.88), 180.0, "LOCKERS", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(-4.0, 2.72, 16.88), 180.0, "BIKES", 1.0, Color(0.16, 0.2, 0.26)],
		[Vector3(5.0, 2.72, 16.88), 180.0, "WELLNESS", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(11.0, 2.72, 16.88), 180.0, "FIRST AID", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(17.0, 2.72, 13.88), 180.0, "SERVER ROOM", 1.8, Color(0.16, 0.2, 0.26)],
		[Vector3(-19.0, 2.75, 15.88), 180.0, "PLEASE RECYCLE", 1.8, Color(0.2, 0.32, 0.22)],
		[Vector3(23.64, 2.9, 19.0), 270.0, "AUTHORISED STAFF ONLY", 2.4, Color(0.75, 0.2, 0.15)],
	]
	var doorways: Array = [
		[Vector2(-9.0, -16.0), 1.4, "x", false],
		[Vector2(0.0, -16.0), 4.0, "x", false],
		[Vector2(9.0, -16.0), 1.4, "x", false],
		[Vector2(16.5, -16.0), 1.4, "x", false],
		[Vector2(-21.0, -18.0), 1.4, "x", false],
		[Vector2(-15.0, -18.0), 1.4, "x", false],
		[Vector2(-9.0, -18.0), 1.4, "x", false],
		[Vector2(9.0, -18.0), 1.4, "x", false],
		[Vector2(15.0, -18.0), 1.4, "x", false],
		[Vector2(21.0, -18.0), 1.4, "x", false],
		[Vector2(-14.0, -13.0), 1.4, "z", false],
		[Vector2(-14.0, -7.0), 1.4, "z", false],
		[Vector2(-14.0, -2.5), 1.4, "z", false],
		[Vector2(-14.0, 0.5), 1.4, "z", false],
		[Vector2(-14.0, 5.0), 1.4, "z", false],
		[Vector2(-14.0, 12.0), 1.4, "z", false],
		[Vector2(-14.0, 18.0), 1.4, "z", false],
		[Vector2(-14.0, 22.0), 1.4, "z", false],
		[Vector2(-19.0, -13.0), 1.4, "z", false],
		[Vector2(-19.0, -7.0), 1.4, "z", false],
		[Vector2(-19.0, 5.0), 1.4, "z", false],
		[Vector2(14.0, -12.0), 1.4, "z", false],
		[Vector2(14.0, -5.0), 1.4, "z", false],
		[Vector2(14.0, 0.5), 1.4, "z", false],
		[Vector2(14.0, 4.25), 1.4, "z", false],
		[Vector2(14.0, 6.75), 1.4, "z", false],
		[Vector2(14.0, 11.0), 1.4, "z", false],
		[Vector2(17.0, 14.0), 1.4, "x", false],
		[Vector2(19.0, 0.5), 1.4, "z", false],
		[Vector2(-11.0, 10.0), 1.4, "x", false],
		[Vector2(-5.0, 10.0), 1.4, "x", false],
		[Vector2(2.0, 10.0), 1.4, "x", false],
		[Vector2(10.0, 10.0), 1.4, "x", false],
		[Vector2(-2.0, 13.5), 1.4, "z", false],
		[Vector2(6.0, 13.5), 1.4, "z", false],
		[Vector2(-10.0, 17.0), 1.4, "x", false],
		[Vector2(-4.0, 17.0), 1.4, "x", false],
		[Vector2(5.0, 17.0), 1.4, "x", false],
		[Vector2(11.0, 17.0), 1.4, "x", false],
	]
	# --- proper ceiling: a plaster slab, a painted drop-grid and structural beams ----
	var beams: Array = []
	var grid_c := Color(0.76, 0.76, 0.74)
	for i in range(-10, 11):
		var gv := float(i) * 2.4
		beams.append([Vector3(gv, 3.955, 0), Vector3(0.035, 0.03, 47.7), grid_c, "painted_metal"])
		beams.append([Vector3(0, 3.955, gv), Vector3(47.7, 0.03, 0.035), grid_c, "painted_metal"])
	for bz: float in [-12.0, 6.0, 10.0]:
		beams.append([Vector3(0, 3.78, bz), Vector3(28.2, 0.4, 0.28), Color(0.83, 0.82, 0.78), "plaster"])
	beams.append([Vector3(0, 3.78, 4.0), Vector3(0.28, 0.4, 40.2), Color(0.83, 0.82, 0.78), "plaster"])
	# perimeter crown moulding, HVAC grilles and a red sprinkler main
	beams.append([Vector3(0, 3.9, -23.72), Vector3(47.4, 0.12, 0.08), Color(0.78, 0.77, 0.73), "plaster"])
	beams.append([Vector3(0, 3.9, 23.72), Vector3(47.4, 0.12, 0.08), Color(0.78, 0.77, 0.73), "plaster"])
	beams.append([Vector3(-23.72, 3.9, 0), Vector3(0.08, 0.12, 47.4), Color(0.78, 0.77, 0.73), "plaster"])
	beams.append([Vector3(23.72, 3.9, 0), Vector3(0.08, 0.12, 47.4), Color(0.78, 0.77, 0.73), "plaster"])
	for vent: Vector3 in [Vector3(-20.0, 3.97, -7.0), Vector3(7.0, 3.97, 9.5), Vector3(-19.0, 3.97, 17.0), Vector3(19.5, 3.97, 5.0)]:
		panels.append([vent, Vector3(1.5, 0.05, 0.7), Color(0.35, 0.37, 0.4), "painted_metal"])
		for slat in range(5):
			panels.append([vent + Vector3(-0.55 + float(slat) * 0.275, -0.035, 0), Vector3(0.08, 0.02, 0.55), Color(0.16, 0.17, 0.19), "metal"])
	beams.append([Vector3(0, 3.88, 8.0), Vector3(28.0, 0.07, 0.07), Color(0.65, 0.2, 0.18), "painted_metal"])
	beams.append([Vector3(19.0, 3.88, 16.0), Vector3(0.07, 0.07, 15.0), Color(0.65, 0.2, 0.18), "painted_metal"])
	for spr: float in [-9.0, -3.0, 3.0, 9.0]:
		beams.append([Vector3(spr, 3.86, 8.0), Vector3(0.06, 0.1, 0.06), Color(0.7, 0.35, 0.25), "metal"])
	# --- room lighting: every area gets a fixture, warm or cool as fits ------------
	var ceiling: Array = [
		[Vector3(-2.64, 3.98, -20.0), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Reception
		[Vector3(2.64, 3.98, -20.0), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Reception
		[Vector3(-21.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # HR office
		[Vector3(-15.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Interview room
		[Vector3(-9.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Accounts office
		[Vector3(9.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Director's office
		[Vector3(15.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Manager's office
		[Vector3(21.0, 3.98, -21.0), Color(0.86, 0.93, 1.0), 5.6, 1.02], # IT helpdesk
		[Vector3(-15.0, 3.98, -17.0), Color(1.0, 0.93, 0.82), 7.0, 0.9], # corridor
		[Vector3(15.0, 3.98, -17.0), Color(1.0, 0.93, 0.82), 7.0, 0.9], # corridor
		[Vector3(-16.5, 3.98, -13.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Storage room
		[Vector3(-21.5, 3.98, -13.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Archive room
		[Vector3(-16.5, 3.98, -7.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Copy room
		[Vector3(-21.5, 3.98, -7.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Stationery store
		[Vector3(-21.2, 3.98, -1.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Training room
		[Vector3(-16.8, 3.98, -1.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Training room
		[Vector3(-16.5, 3.98, 5.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Mail room
		[Vector3(-21.5, 3.98, 5.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Cleaner's store
		[Vector3(-21.2, 3.98, 12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Break room
		[Vector3(-16.8, 3.98, 12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Break room
		[Vector3(-19.0, 3.98, 18.0), Color(0.86, 0.93, 1.0), 8.0, 1.04], # Men's toilets
		[Vector3(-19.0, 3.98, 22.0), Color(0.86, 0.93, 1.0), 8.0, 1.04], # Women's toilets
		[Vector3(16.8, 3.98, -12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Meeting room
		[Vector3(21.2, 3.98, -12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Meeting room
		[Vector3(16.8, 3.98, -5.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Small meeting room
		[Vector3(21.2, 3.98, -5.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Small meeting room
		[Vector3(16.5, 3.98, 0.5), Color(0.86, 0.93, 1.0), 5.0, 0.95], # Print room
		[Vector3(21.5, 3.98, 3.0), Color(0.86, 0.93, 1.0), 8.0, 1.1], # Records room
		[Vector3(16.5, 3.98, 4.25), Color(1.0, 0.92, 0.8), 5.0, 0.88], # Phone booth A
		[Vector3(16.5, 3.98, 6.75), Color(1.0, 0.92, 0.8), 5.0, 0.88], # Phone booth B
		[Vector3(16.8, 3.98, 11.0), Color(0.86, 0.93, 1.0), 6.5, 1.16], # IT office
		[Vector3(21.2, 3.98, 11.0), Color(0.86, 0.93, 1.0), 6.5, 1.16], # IT office
		[Vector3(16.8, 3.98, 19.0), Color(0.6, 0.82, 1.0), 6.5, 1.2], # Server room
		[Vector3(21.2, 3.98, 19.0), Color(0.6, 0.82, 1.0), 6.5, 1.2], # Server room
		[Vector3(-7.0, 3.98, -12.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-7.0, 3.98, -6.0), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-7.0, 3.98, 0.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-7.0, 3.98, 7.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, -12.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, -6.0), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, 0.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, 7.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-10.64, 3.98, 13.5), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Lounge
		[Vector3(-5.36, 3.98, 13.5), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Lounge
		[Vector3(2.0, 3.98, 13.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Games room
		[Vector3(10.0, 3.98, 13.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Library
		[Vector3(-10.0, 3.98, 20.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Locker room
		[Vector3(-2.0, 3.98, 20.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Bike store
		[Vector3(5.0, 3.98, 20.5), Color(1.0, 0.92, 0.8), 6.2, 1.05], # Wellness room
		[Vector3(11.0, 3.98, 20.5), Color(0.86, 0.93, 1.0), 6.2, 1.05], # First aid room
	]
	# exit signs over the main openings, LED strips on the server racks, warm strip under the
	# break-room cupboards
	lit.append([Vector3(0, 3.1, -15.88), Vector3(0.42, 0.18, 0.06), Color(0.2, 1.0, 0.45), 1.6])
	lit.append([Vector3(-13.88, 3.1, 12.0), Vector3(0.06, 0.18, 0.42), Color(0.2, 1.0, 0.45), 1.6])
	lit.append([Vector3(13.88, 3.1, 11.0), Vector3(0.06, 0.18, 0.42), Color(0.2, 1.0, 0.45), 1.6])
	lit.append([Vector3(-10.0, 3.1, 16.88), Vector3(0.42, 0.18, 0.06), Color(0.2, 1.0, 0.45), 1.6])
	for uz: float in [8.75, 10.05, 11.35, 12.65]:
		lit.append([Vector3(-23.4, 1.78, uz), Vector3(0.18, 0.02, 1.1), Color(1.0, 0.9, 0.7), 0.8])
	# --- map pass (1.19.0): small clutter in the lounge, games room, library and server room,
	# reception companions, a second projector cart (see WORKLOG)
	set_dress.append([30, Vector3(-10.6, 0.0, 13.6), 90.0]) # lounge rugs: floor dressing now
	set_dress.append([30, Vector3(-6.0, 0.0, 13.6), 90.0])
	var toolbox := PropLibrary.id_of("Toolbox")
	_put(fixed, [
		# Lounge: cushions, mugs on the coffee tables, books by the armchairs
		[cushion, -13.4, 0.0, 15.05, 15.0], [cushion, -13.35, 0.0, 15.8, -20.0], [cushion, -7.0, 0.0, 16.4, 30.0], [cushion, -6.45, 0.0, 16.45, -10.0],
		[mug, -6.10, 0.45, 13.7, 40.0], [mug, -10.45, 0.45, 13.1, 160.0], [book_pile, -9.3, 0.0, 11.6, 25.0], [book_pile, -7.2, 0.0, 15.5, -15.0],
		# Games room: two more bean bags, water and kit bags
		[bean_bag, 2.9, 0.0, 13.9, 8.0], [bean_bag, 4.0, 0.0, 14.1, -6.0], [bottle, 3.2, 0.5, 10.35, 0.0], [bottle, 1.6, 0.0, 13.4, 0.0],
		[bottle, 5.1, 0.0, 14.6, 0.0], [sports_bag, -1.45, 0.0, 12.4, 80.0], [sports_bag, 2.9, 0.0, 15.6, -10.0],
		# Library: books by the shelf wall, mugs on the coffee table, floor cushions
		[book_pile, 13.25, 0.0, 12.0, 20.0], [book_pile, 13.25, 0.0, 14.0, -30.0], [book_pile, 10.1, 0.0, 12.2, 45.0],
		[mug, 7.95, 0.5, 13.5, 10.0], [mug, 8.25, 0.5, 13.5, 100.0], [cushion, 10.85, 0.0, 12.6, 20.0], [cushion, 12.0, 0.0, 13.1, -25.0],
		# Server room: boxes, archive boxes, toolboxes by the tool cart, a third cable spool
		[47, 15.0, 0.0, 15.35, 6.0], [47, 15.0, 0.6, 15.35, -8.0], [47, 15.8, 0.0, 15.4, 3.0], [47, 15.8, 0.6, 15.4, -5.0],
		[47, 19.6, 0.6, -1.45, 7.0], # records room: a stacked box, so its automatic twin no longer lands in the wall
		[archive, 14.5, 0.0, 20.0, 90.0], [archive, 14.5, 0.0, 20.5, 92.0], [archive, 14.5, 0.38, 20.0, 88.0],
		[toolbox, 16.0, 0.0, 23.3, 4.0], [toolbox, 16.7, 0.0, 23.3, -6.0], [135, 20.4, 0.0, 23.46, 0.0],
		# Reception: a second umbrella stand and floor lamp, a third armchair facing the couch
		[umbrella, -1.9, 0.0, -23.48, 0.0], [11, -5.65, 0.0, -18.5, 0.0], [armchair, -3.2, 0.0, -20.0, 270.0],
		# Small meeting room: the projector cart's companion (its automatic twin clipped the wall)
		[124, 16.1, 0.0, -2.65, 90.0]
	])

	return {
		"name": "Office",
		"desc": "A full office floor: lobby, private offices, cubicle rows, meeting rooms, stores, IT, a break room, lounge and lockers.",
		"outside_name": "Office floor",
		"half": 24.0, "seed": 777, "wall_h": 4.0,
		"floor_color": Color(0.42, 0.46, 0.53), "wall_color": Color(0.9, 0.89, 0.86),
		"floor_mat": "carpet", "wall_mat": "plaster",
		"wainscot_color": Color(0.55, 0.6, 0.64), "trim_color": Color(0.23, 0.25, 0.265),
		"sky_top": Color(0.2, 0.3, 0.55), "sky_horizon": Color(0.85, 0.65, 0.5),
		"sun_rot": Vector3(-35, 60, 0), "sun_color": Color(1.0, 0.82, 0.62),
		"prop_spawn": Vector3(0, 1, -20), "hunter_spawn": Vector3(-10, 1, 19.5),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (791 decoys, many small rooms); the game adds 10 s per prop above 4.
		"hunt_time": 185.0,
		"spawn_pairs": [
			[Vector3(0, 1, -20), Vector3(-10, 1, 19.5)],
			[Vector3(0.25, 1, -9.75), Vector3(19.8, 1, 14.9)], # 2 m+ off the racks (map pass 1.19.0)
			[Vector3(-19.5, 1, 14.5), Vector3(15.3, 1, -12.0)], # out of the meeting table's chair ring
			[Vector3(10.5, 1, 14.5), Vector3(-21.5, 1, 12.5)],
		],
		"tints": [
			[Rect2(-14, -16, 28, 26), Color(0.47, 0.51, 0.59), "carpet"], # cubicle farm
			[Rect2(-6.0, -24.0, 12.0, 8.0), Color(0.7, 0.66, 0.6), "tile"], # Reception
			[Rect2(-24.0, -18.0, 48.0, 2.0), Color(0.66, 0.63, 0.58), "tile"], # Corridor
			[Rect2(-24.0, -24.0, 6.0, 6.0), Color(0.5, 0.44, 0.4), "carpet"], # HR office
			[Rect2(-18.0, -24.0, 6.0, 6.0), Color(0.42, 0.46, 0.5), "carpet"], # Interview room
			[Rect2(-12.0, -24.0, 6.0, 6.0), Color(0.46, 0.5, 0.44), "carpet"], # Accounts office
			[Rect2(6.0, -24.0, 6.0, 6.0), Color(0.58, 0.44, 0.3), "wood_floor"], # Director's office
			[Rect2(12.0, -24.0, 6.0, 6.0), Color(0.44, 0.42, 0.5), "carpet"], # Manager's office
			[Rect2(18.0, -24.0, 6.0, 6.0), Color(0.48, 0.5, 0.52), "carpet"], # IT helpdesk
			[Rect2(-19.0, -16.0, 5.0, 6.0), Color(0.48, 0.49, 0.48), "concrete"], # Storage room
			[Rect2(-24.0, -16.0, 5.0, 6.0), Color(0.46, 0.47, 0.46), "concrete"], # Archive room
			[Rect2(-19.0, -10.0, 5.0, 6.0), Color(0.58, 0.6, 0.6), "tile"], # Copy room
			[Rect2(-24.0, -10.0, 5.0, 6.0), Color(0.5, 0.5, 0.48), "concrete"], # Stationery store
			[Rect2(-24.0, -4.0, 10.0, 6.0), Color(0.38, 0.44, 0.52), "carpet"], # Training room
			[Rect2(-19.0, 2.0, 5.0, 6.0), Color(0.58, 0.55, 0.48), "tile"], # Mail room
			[Rect2(-24.0, 2.0, 5.0, 6.0), Color(0.5, 0.52, 0.5), "concrete"], # Cleaner's store
			[Rect2(14.0, -16.0, 10.0, 8.0), Color(0.42, 0.32, 0.26), "carpet"], # Meeting room
			[Rect2(14.0, -8.0, 10.0, 6.0), Color(0.36, 0.4, 0.46), "carpet"], # Small meeting room
			[Rect2(14.0, -2.0, 5.0, 5.0), Color(0.56, 0.6, 0.6), "tile"], # Print room
			[Rect2(19.0, -2.0, 5.0, 10.0), Color(0.48, 0.49, 0.48), "concrete"], # Records room
			[Rect2(14.0, 3.0, 5.0, 2.5), Color(0.4, 0.32, 0.3), "carpet"], # Phone booth A
			[Rect2(14.0, 5.5, 5.0, 2.5), Color(0.3, 0.36, 0.4), "carpet"], # Phone booth B
			[Rect2(14.0, 8.0, 10.0, 6.0), Color(0.46, 0.48, 0.52), "carpet"], # IT office
			[Rect2(-14.0, 10.0, 12.0, 7.0), Color(0.6, 0.47, 0.34), "wood_floor"], # Lounge
			[Rect2(-2.0, 10.0, 8.0, 7.0), Color(0.3, 0.28, 0.46), "carpet"], # Games room
			[Rect2(6.0, 10.0, 8.0, 7.0), Color(0.56, 0.42, 0.3), "wood_floor"], # Library
			[Rect2(-14.0, 17.0, 8.0, 7.0), Color(0.6, 0.62, 0.62), "tile"], # Locker room
			[Rect2(-6.0, 17.0, 8.0, 7.0), Color(0.5, 0.5, 0.49), "concrete"], # Bike store
			[Rect2(2.0, 17.0, 6.0, 7.0), Color(0.64, 0.52, 0.38), "wood_floor"], # Wellness room
			[Rect2(8.0, 17.0, 6.0, 7.0), Color(0.78, 0.8, 0.8), "tile"], # First aid room
		],
		"checker": [
			[Rect2(-24, 8, 10, 8), 1.2, Color(0.85, 0.82, 0.74), Color(0.6, 0.56, 0.48)], # break room
			[Rect2(-24, 16, 10, 8), 0.6, Color(0.9, 0.92, 0.9), Color(0.62, 0.7, 0.74)], # toilets
			[Rect2(14, 14, 10, 10), 1.2, Color(0.34, 0.37, 0.42), Color(0.24, 0.27, 0.31)], # server room raised floor
		],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"solids": solids,
		"fixed_decoys": fixed,
		"floor_marks": marks,
		"wall_panels": panels,
		"lit_panels": lit,
		"set_dressing": set_dress,
		"windows": windows,
		"boundary_openings": boundary_openings,
		"beams": beams,
		"trees": trees,
		"ceiling_lights": ceiling,
		"hang_lights": hang,
		"signs": signs,
		"doorways": doorways,
		"night_lamps": [],
		"room_names": [
			[Rect2(-6.0, -24.0, 12.0, 8.0), "Reception", -1.0, 10.0],
			[Rect2(-24.0, -24.0, 6.0, 6.0), "HR office", -1.0, 10.0],
			[Rect2(-18.0, -24.0, 6.0, 6.0), "Interview room", -1.0, 10.0],
			[Rect2(-12.0, -24.0, 6.0, 6.0), "Accounts office", -1.0, 10.0],
			[Rect2(6.0, -24.0, 6.0, 6.0), "Director's office", -1.0, 10.0],
			[Rect2(12.0, -24.0, 6.0, 6.0), "Manager's office", -1.0, 10.0],
			[Rect2(18.0, -24.0, 6.0, 6.0), "IT helpdesk", -1.0, 10.0],
			[Rect2(-24, -18, 18, 2), "West corridor", -1.0, 10.0],
			[Rect2(6, -18, 18, 2), "East corridor", -1.0, 10.0],
			[Rect2(-19.0, -16.0, 5.0, 6.0), "Storage room", -1.0, 10.0],
			[Rect2(-24.0, -16.0, 5.0, 6.0), "Archive room", -1.0, 10.0],
			[Rect2(-19.0, -10.0, 5.0, 6.0), "Copy room", -1.0, 10.0],
			[Rect2(-24.0, -10.0, 5.0, 6.0), "Stationery store", -1.0, 10.0],
			[Rect2(-24.0, -4.0, 10.0, 6.0), "Training room", -1.0, 10.0],
			[Rect2(-19.0, 2.0, 5.0, 6.0), "Mail room", -1.0, 10.0],
			[Rect2(-24.0, 2.0, 5.0, 6.0), "Cleaner's store", -1.0, 10.0],
			[Rect2(-24.0, 8.0, 10.0, 8.0), "Break room", -1.0, 10.0],
			[Rect2(-24.0, 16.0, 10.0, 4.0), "Men's toilets", -1.0, 10.0],
			[Rect2(-24.0, 20.0, 10.0, 4.0), "Women's toilets", -1.0, 10.0],
			[Rect2(14.0, -16.0, 10.0, 8.0), "Meeting room", -1.0, 10.0],
			[Rect2(14.0, -8.0, 10.0, 6.0), "Small meeting room", -1.0, 10.0],
			[Rect2(14.0, -2.0, 5.0, 5.0), "Print room", -1.0, 10.0],
			[Rect2(19.0, -2.0, 5.0, 10.0), "Records room", -1.0, 10.0],
			[Rect2(14.0, 3.0, 5.0, 2.5), "Phone booth A", -1.0, 10.0],
			[Rect2(14.0, 5.5, 5.0, 2.5), "Phone booth B", -1.0, 10.0],
			[Rect2(14.0, 8.0, 10.0, 6.0), "IT office", -1.0, 10.0],
			[Rect2(14.0, 14.0, 10.0, 10.0), "Server room", -1.0, 10.0],
			[Rect2(-14.0, -16.0, 28.0, 26.0), "Cubicle farm", -1.0, 10.0],
			[Rect2(-14.0, 10.0, 12.0, 7.0), "Lounge", -1.0, 10.0],
			[Rect2(-2.0, 10.0, 8.0, 7.0), "Games room", -1.0, 10.0],
			[Rect2(6.0, 10.0, 8.0, 7.0), "Library", -1.0, 10.0],
			[Rect2(-14.0, 17.0, 8.0, 7.0), "Locker room", -1.0, 10.0],
			[Rect2(-6.0, 17.0, 8.0, 7.0), "Bike store", -1.0, 10.0],
			[Rect2(2.0, 17.0, 6.0, 7.0), "Wellness room", -1.0, 10.0],
			[Rect2(8.0, 17.0, 6.0, 7.0), "First aid room", -1.0, 10.0],
		],
		"lights": [
			[Vector3(19.8, 2.4, 18.0), Color(0.3, 0.75, 1.0), 5.5], # server rack LEDs
			[Vector3(18.4, 1.3, 23.0), Color(0.3, 1.0, 0.45), 3.5],
			[Vector3(0.0, 1.6, 16.2), Color(0.75, 0.4, 1.0), 4.0, 0.7], # arcade glow
			[Vector3(-13.6, 1.5, 16.55), Color(1.0, 0.82, 0.55), 3.5, 0.6], # lounge lamps
			[Vector3(-2.4, 1.5, 10.5), Color(1.0, 0.82, 0.55), 3.5, 0.6],
			[Vector3(6.5, 1.5, 10.5), Color(1.0, 0.82, 0.55), 3.5, 0.6], # library lamp
			[Vector3(-5.65, 1.5, -22.6), Color(1.0, 0.82, 0.55), 3.5, 0.6], # lobby lamp
			[Vector3(2.45, 1.5, 21.4), Color(1.0, 0.8, 0.55), 3.5, 0.55], # wellness lamp
		],
	}
