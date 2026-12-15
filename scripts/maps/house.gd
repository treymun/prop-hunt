extends MapBuilder
## Map 2: House. The whole layout as data, moved out of scripts/map.gd in 1.31.2 (one file per map).
## MapBuilder.defs() reads `def()` (map ids follow MapBuilder.MAP_FILES), MapDressing adds to it, MapBuilder.build() builds
## it; what each key means is written at the top of scripts/map.gd. The helpers of map.gd are this file's own (it extends
## MapBuilder), so they are called without a prefix.

static func def() -> Dictionary:
	var wall := Color(0.9, 0.86, 0.78)
	var wood := Color(0.6, 0.44, 0.28)
	var wood_dark := Color(0.4, 0.28, 0.18)
	var wood_floor := Color(0.62, 0.47, 0.34)
	var desk := Color(0.72, 0.62, 0.46)
	var fence := Color(0.45, 0.32, 0.2)
	var stone := Color(0.64, 0.62, 0.57)
	var roof_col := Color(0.58, 0.56, 0.52)
	var shed_col := Color(0.36, 0.28, 0.22)
	var trim := Color(0.41, 0.315, 0.225)
	var wain := Color(0.76, 0.7, 0.6)
	var dining := PropLibrary.id_of("Dining Table")
	var wardrobe := PropLibrary.id_of("Wardrobe")
	var nightstand := PropLibrary.id_of("Nightstand")
	var armchair := PropLibrary.id_of("Armchair")
	var stove := PropLibrary.id_of("Stove")
	var kitchen_sink := PropLibrary.id_of("Kitchen Sink")
	var flower_pot := PropLibrary.id_of("Potted Flower")
	var gnome := PropLibrary.id_of("Lawn Gnome")
	var barbecue := PropLibrary.id_of("Barbecue")
	var car := PropLibrary.id_of("Car")
	var bench := PropLibrary.id_of("Bench")
	var stump := PropLibrary.id_of("Tree Stump")
	var arcade := PropLibrary.id_of("Arcade Cabinet")
	var coffee_table := PropLibrary.id_of("Coffee Table")
	var archive := PropLibrary.id_of("Archive Box")
	var planter := PropLibrary.id_of("Planter Box")
	var bird_bath := PropLibrary.id_of("Bird Bath")
	var pot_plant := PropLibrary.id_of("Flower Pot")
	var pail := PropLibrary.id_of("Sand Pail")
	var cooler := PropLibrary.id_of("Cooler")
	var wheelbarrow := PropLibrary.id_of("Wheelbarrow")
	var duck := PropLibrary.id_of("Rubber Duck")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var book_bag := PropLibrary.id_of("Book Bag")
	var easel := PropLibrary.id_of("Art Easel")
	var piano := PropLibrary.id_of("Upright Piano")
	var bike_rack := PropLibrary.id_of("Bike Rack")
	var mop := PropLibrary.id_of("Mop Bucket")
	var ladder := PropLibrary.id_of("Step Ladder")
	var gas := PropLibrary.id_of("Gas Cylinder")
	var sacks := PropLibrary.id_of("Sack Pile")
	var desk_fan := PropLibrary.id_of("Desk Fan")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var shredder := PropLibrary.id_of("Shredder")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var basket := PropLibrary.id_of("Laundry Basket")
	var vacuum := PropLibrary.id_of("Vacuum")
	var teddy := PropLibrary.id_of("Teddy Bear")
	var toy_chest := PropLibrary.id_of("Toy Chest")
	var guitar := PropLibrary.id_of("Guitar Stand")
	var dog_bed := PropLibrary.id_of("Dog Bed")
	var tricycle := PropLibrary.id_of("Tricycle")
	var scooter := PropLibrary.id_of("Scooter")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var tool_cart := PropLibrary.id_of("Tool Cart")
	var juice := PropLibrary.id_of("Juice Bottles")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var chips := PropLibrary.id_of("Chip Bags")
	var pasta := PropLibrary.id_of("Pasta Boxes")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var mini_fridge := PropLibrary.id_of("Mini Fridge")
	var dresser := PropLibrary.id_of("Dresser")
	var mirror := PropLibrary.id_of("Floor Mirror")
	var ironing := PropLibrary.id_of("Ironing Board")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var bicycle := PropLibrary.id_of("Bicycle")
	var stroller := PropLibrary.id_of("Stroller")
	var umbrella := PropLibrary.id_of("Umbrella Stand")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var music_stand := PropLibrary.id_of("Music Stand")
	var snare := PropLibrary.id_of("Snare Drum")
	var mug := PropLibrary.id_of("Mug")
	var book_pile := PropLibrary.id_of("Book Pile")
	var cushion := PropLibrary.id_of("Cushion")
	var shoes := PropLibrary.id_of("Shoe Pair")
	var towels := PropLibrary.id_of("Towel Stack")
	var toaster := PropLibrary.id_of("Toaster")
	var kettle := PropLibrary.id_of("Kettle")
	var pot := PropLibrary.id_of("Cooking Pot")
	var fruit_bowl := PropLibrary.id_of("Fruit Bowl")
	var vase := PropLibrary.id_of("Vase")
	var walls: Array = [
		# Central hall walls: 2 m doors at z -4..-2, and on the east side at z 6..8 (both floors). The
		# west side had that second door too, into the side of the stairs: walled up in 1.21.0.
		Vector4(2, -7, 0.4, 6), Vector4(2, 2, 0.4, 8), Vector4(2, 9, 0.4, 2),
		Vector4(-2, -7, 0.4, 6), Vector4(-2, 4, 0.4, 12),
	]
	var blocks: Array = []
	var platforms: Array = []
	var ramps: Array = []
	var fixed: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var solids: Array = []
	var doorways: Array = []
	var lights: Array = []
	var ceiling: Array = []
	var trees: Array = []
	var signs: Array = []
	var dressing: Array = []

	# --- outer shell, split around the windows so every pane looks at the real outside
	var north_holes: Array = [[-9.5, 2.4, 4.2, 5.6], [-5.0, 2.4, 4.2, 5.6], [0.0, 2.0, 4.2, 5.6],
		[5.0, 2.4, 4.2, 5.6], [9.0, 2.4, 4.2, 5.6], [10.5, 1.8, 1.2, 2.6]]
	# Back door from the hall: the props' lobby is on the back lawn (no room is big enough for the
	# spawn ring since the rooms were right-sized).
	_wall_with_openings(walls, solids, panels, "x", -10.0, -12.0, 12.0, 0.4, 0.0, 6.6, north_holes + [[0.0, 1.6, 0.0, 2.3]],
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "x", -10.0, north_holes)
	var east_holes: Array = [[-6.4, 2.8, 1.2, 2.6], [-1.5, 2.2, 1.2, 2.6], [4.8, 2.0, 1.25, 2.55],
		[-7.0, 2.2, 4.2, 5.6], [-2.0, 2.2, 4.2, 5.6], [5.0, 2.2, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "z", 12.0, -10.0, 10.0, 0.4, 0.0, 6.6, east_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "z", 12.0, east_holes)
	var west_n_holes: Array = [[-6.6, 2.6, 1.2, 2.5], [-7.0, 2.2, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "z", -12.0, -10.0, -2.0, 0.4, 0.0, 6.6, west_n_holes,
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "z", -12.0, west_n_holes)
	var west_s_holes: Array = [[4.0, 1.4, 1.6, 2.4], [8.0, 1.6, 1.2, 2.4], [4.0, 1.6, 4.2, 5.6], [8.0, 1.8, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "z", -12.0, 2.0, 10.0, 0.4, 0.0, 6.6, west_s_holes,
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "z", -12.0, west_s_holes)
	# Garden double door: a 2 m x 2.3 m opening with real wall on both sides (was a 4 m gap).
	var west_door_win: Array = [[-1.0, 2.0, 4.2, 5.6]]
	var west_door_holes: Array = west_door_win + [[0.0, 2.0, 0.0, 2.3]]
	_wall_with_openings(walls, solids, panels, "z", -12.0, -2.0, 2.0, 0.4, 0.0, 6.6, west_door_holes,
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "z", -12.0, west_door_win)
	var south_w_holes: Array = [[-9.7, 1.4, 1.9, 2.9], [-9.25, 1.6, 4.2, 5.6], [-4.75, 1.6, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, -12.0, -2.0, 0.4, 0.0, 6.6, south_w_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "x", 10.0, south_w_holes)
	var south_a_holes: Array = [[3.0, 1.6, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, 2.0, 4.0, 0.4, 0.0, 6.6, south_a_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "x", 10.0, south_a_holes)
	var south_b_holes: Array = [[8.5, 1.6, 4.2, 5.6], [10.4, 1.6, 4.2, 5.6], [10.4, 1.6, 1.3, 2.5]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, 7.0, 12.0, 0.4, 0.0, 6.6, south_b_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "x", 10.0, south_b_holes)
	var south_door_holes: Array = [[0.0, 2.0, 3.6, 4.6]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, -2.0, 2.0, 0.4, 3.04, 6.6, south_door_holes,
		wall, "plaster", -1.0, wain, trim, false)
	_window_row(windows, "x", 10.0, south_door_holes)
	solids.append([Vector3(5.5, 4.82, 10.0), Vector3(3.0, 3.56, 0.44), wall, "plaster"])

	# --- garden fence with a west gate, gate leaves leaning open, raised beds and the shed
	blocks.append({"r": Vector4(-21, -6.75, 0.25, 10.5), "h": 1.3, "color": fence, "mat": "look:screen"})
	blocks.append({"r": Vector4(-21, 6.75, 0.25, 10.5), "h": 1.3, "color": fence, "mat": "look:screen"})
	blocks.append({"r": Vector4(-16.5, -12, 9, 0.25), "h": 1.3, "color": fence, "mat": "look:screen"})
	blocks.append({"r": Vector4(-16.5, 12, 9, 0.25), "h": 1.3, "color": fence, "mat": "look:screen"})
	blocks.append({"r": Vector4(-20.2, -1.55, 1.5, 0.12), "h": 1.15, "color": fence, "mat": "look:screen"})
	blocks.append({"r": Vector4(-20.2, 1.55, 1.5, 0.12), "h": 1.15, "color": fence, "mat": "look:screen"})
	# Shed walls (hunter-side landmark in the far garden corner), 1.2 m door in the south wall.
	blocks.append({"r": Vector4(-18.3, -11.4, 4.4, 0.16), "h": 2.4, "color": shed_col, "mat": "look:boards"})
	blocks.append({"r": Vector4(-20.5, -9.75, 0.16, 3.3), "h": 2.4, "color": shed_col, "mat": "look:boards"})
	var shed_window: Array = [[-9.4, 1.0, 1.0, 1.8]]
	_wall_with_openings(walls, solids, panels, "z", -16.1, -11.4, -8.1, 0.16, 0.0, 2.4, shed_window,
		shed_col, "look:boards", 1.0, wain, trim, false)
	_window_row(windows, "z", -16.1, shed_window)
	blocks.append({"r": Vector4(-19.8, -8.1, 1.4, 0.16), "h": 2.4, "color": shed_col, "mat": "look:boards"})
	blocks.append({"r": Vector4(-17.0, -8.1, 1.8, 0.16), "h": 2.4, "color": shed_col, "mat": "look:boards"})
	blocks.append({"r": Vector4(-19.9, -9.75, 0.5, 2.4), "h": 0.85, "color": wood_dark}) # shed bench
	# Raised vegetable beds and the south flower bed.
	blocks.append({"r": Vector4(-19.0, -5.2, 3.0, 1.4), "h": 0.3, "color": Color(0.33, 0.24, 0.16)})
	blocks.append({"r": Vector4(-19.0, -2.6, 3.0, 1.4), "h": 0.3, "color": Color(0.33, 0.24, 0.16)})
	blocks.append({"r": Vector4(-16.9, 11.35, 7.6, 0.8), "h": 0.35, "color": stone})
	# Two trees hide the boundary wall and give the garden some height (real trees since 1.21.0).
	trees.append([Vector3(-19.8, 0, 3.0), 6.5])
	trees.append([Vector3(-16.3, 0, 9.9), 6.0])

	var garage_side: Array = [[13.5, 2.0, 1.0, 1.8]]
	var garage_wall := Color(0.74, 0.72, 0.68)
	_wall_with_openings(walls, solids, panels, "z", -8.0, 10.0, 17.0, 0.3, 0.0, 3.3, [],
		garage_wall, "concrete", 1.0, wain, trim, false)
	_wall_with_openings(walls, solids, panels, "z", 8.0, 10.0, 17.0, 0.3, 0.0, 3.3, garage_side,
		garage_wall, "concrete", -1.0, wain, trim, false)
	_window_row(windows, "z", 8.0, garage_side)
	blocks.append({"r": Vector4(-5.5, 17, 5.0, 0.3), "h": 3.3, "color": wall})
	blocks.append({"r": Vector4(5.5, 17, 5.0, 0.3), "h": 3.3, "color": wall})
	blocks.append({"r": Vector4(-7.2, 13.5, 1.2, 5.0), "h": 0.95, "color": MapBuilder.METAL_SHELF})
	blocks.append({"r": Vector4(7.4, 14.6, 0.6, 3.0), "h": 1.1, "color": MapBuilder.METAL_SHELF})

	# --- upper floor: side rooms, back landing, east catwalk, front balcony and the roofs
	platforms.append({"r": Vector4(-6.9, 0, 10.2, 20), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(6.9, 0, 10.2, 20), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0, -4.5, 3.6, 11), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0.8, 5.0, 2.0, 8.0), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0, 9.5, 3.6, 1.0), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0, 0, 25.2, 21.2), "y": 6.73, "t": 0.28, "color": roof_col})
	platforms.append({"r": Vector4(0, 13.76, 16.6, 7.08), "y": 3.40, "t": 0.26, "color": Color(0.4, 0.4, 0.42)})
	platforms.append({"r": Vector4(-18.3, -9.75, 4.8, 3.6), "y": 2.48, "t": 0.18, "color": Color(0.32, 0.26, 0.22)})

	# --- shallow pitched roof over the flat slab (slopes, ridge and stepped gable ends)
	ramps.append({"pos": Vector3(0, 8.175, 5.45), "size": Vector3(25.8, 0.24, 11.2),
		"rot": Vector3(12.7, 0, 0), "color": Color(0.44, 0.42, 0.4), "mat": "asphalt"})
	ramps.append({"pos": Vector3(0, 8.175, -5.45), "size": Vector3(25.8, 0.24, 11.2),
		"rot": Vector3(-12.7, 0, 0), "color": Color(0.44, 0.42, 0.4), "mat": "asphalt"})
	panels.append([Vector3(0, 9.42, 0), Vector3(25.9, 0.16, 0.34), Color(0.24, 0.23, 0.22), "painted_metal"])
	panels.append([Vector3(0, 6.93, 10.97), Vector3(25.9, 0.14, 0.16), Color(0.24, 0.23, 0.22), "metal"])
	panels.append([Vector3(0, 6.93, -10.97), Vector3(25.9, 0.14, 0.16), Color(0.24, 0.23, 0.22), "metal"])
	for dp: Vector2 in [Vector2(12.26, 10.26), Vector2(-12.26, 10.26), Vector2(12.26, -10.26), Vector2(-12.26, -10.26)]:
		panels.append([Vector3(dp.x, 3.35, dp.y), Vector3(0.09, 6.5, 0.09), Color(0.26, 0.27, 0.27), "metal"])
	for gr in range(10):
		var gy := 6.9 + float(gr) * 0.25
		var gw := 21.2 * (9.4 - (gy + 0.125)) / 2.45
		panels.append([Vector3(12.23, gy + 0.125, 0), Vector3(0.1, 0.25, gw), wall, "plaster"])
		panels.append([Vector3(-12.23, gy + 0.125, 0), Vector3(0.1, 0.25, gw), wall, "plaster"])
	panels.append([Vector3(12.24, 7.7, 0), Vector3(0.06, 0.55, 0.7), Color(0.16, 0.18, 0.18), "painted_metal"])
	panels.append([Vector3(-12.24, 7.7, 0), Vector3(0.06, 0.55, 0.7), Color(0.16, 0.18, 0.18), "painted_metal"])

	# --- staircase: a wide straight flight against the west hall wall, open catwalk east of it
	ramps.append({"pos": Vector3(-1.0, 1.58, 4.95), "size": Vector3(1.6, 0.3, 8.6),
		"rot": Vector3(23, 0, 0), "color": wood_floor})
	ramps.append({"pos": Vector3(-0.27, 2.58, 4.95), "size": Vector3(0.09, 0.09, 8.6),
		"rot": Vector3(23, 0, 0), "color": wood_dark})
	ramps.append({"pos": Vector3(-1.78, 2.58, 4.95), "size": Vector3(0.09, 0.09, 8.6),
		"rot": Vector3(23, 0, 0), "color": wood_dark})
	for step in 9:
		var sz := 1.5 + step * 0.8
		var sy := 3.4 - (sz - 0.99) * 0.4245
		ramps.append({"pos": Vector3(-1.0, sy - 0.02, sz), "size": Vector3(1.6, 0.05, 0.5),
			"rot": Vector3(23, 0, 0), "color": wood_dark})
	for pz: float in [2.0, 3.5, 5.0, 6.5, 8.0]:
		var py := 3.4 - (pz - 0.99) * 0.4245
		panels.append([Vector3(-0.27, py + 0.43, pz), Vector3(0.07, 0.86, 0.07), trim])
	panels.append([Vector3(-0.27, 0.6, 9.02), Vector3(0.12, 1.2, 0.12), wood_dark])
	panels.append([Vector3(-0.27, 4.02, 0.95), Vector3(0.12, 1.24, 0.12), wood_dark])

	# --- interior layout (map prop rework): the four big rooms per floor are split into real-sized
	# rooms along shared wall lines; each partition carries its doors for both floors.
	_wall_openings(walls, solids, "x", -4.5, -12.0, -2.0, 0.2, 0.0, 6.6, [[-9.75, 1.4, 0.0, 2.3], [-3.25, 1.4, 0.0, 2.3], [-9.75, 1.4, 3.4, 5.7], [-3.25, 1.4, 3.4, 5.7]], wall, "plaster") # W1
	_wall_openings(walls, solids, "z", -6.5, -10.0, -4.5, 0.2, 0.0, 6.6, [[-7.25, 1.4, 0.0, 2.3], [-7.25, 1.4, 3.4, 5.7]], wall, "plaster") # W2
	_wall_openings(walls, solids, "z", -7.5, -4.5, 2.0, 0.2, 0.0, 6.6, [], wall, "plaster") # W3
	_wall_openings(walls, solids, "z", -4.5, -4.5, 2.0, 0.2, 0.0, 6.6, [[-3.0, 1.4, 0.0, 2.3], [0.25, 1.4, 0.0, 2.3], [-3.0, 1.4, 3.4, 5.7], [0.25, 1.4, 3.4, 5.7]], wall, "plaster") # W4
	_wall_openings(walls, solids, "x", -1.5, -7.5, -4.5, 0.2, 0.0, 6.6, [], wall, "plaster") # W5
	_wall_openings(walls, solids, "x", 2.0, -12.0, -2.0, 0.2, 0.0, 6.6, [[-10.0, 1.4, 0.0, 2.3], [-3.25, 1.4, 0.0, 2.3], [-10.0, 1.4, 3.4, 5.7], [-3.25, 1.4, 3.4, 5.7]], wall, "plaster") # W6
	_wall_openings(walls, solids, "z", -8.5, 2.1, 6.0, 0.2, 0.0, 6.6, [[2.9, 1.4, 0.0, 2.3]], wall, "plaster") # W7
	_wall_openings(walls, solids, "x", 6.0, -12.0, -2.0, 0.2, 0.0, 6.6, [[-3.25, 1.4, 0.0, 2.3], [-3.25, 1.4, 3.4, 5.7]], wall, "plaster") # W8
	_wall_openings(walls, solids, "z", -6.5, 6.0, 10.0, 0.2, 0.0, 6.6, [[8.0, 1.4, 0.0, 2.3], [8.0, 1.4, 3.4, 5.7]], wall, "plaster") # W9
	_wall_openings(walls, solids, "x", -4.5, 2.0, 12.0, 0.2, 0.0, 6.6, [[4.25, 1.4, 0.0, 2.3], [7.75, 1.4, 0.0, 2.3], [10.5, 1.4, 0.0, 2.3], [4.25, 1.4, 3.4, 5.7], [7.75, 1.4, 3.4, 5.7], [10.5, 1.4, 3.4, 5.7]], wall, "plaster") # E1
	_wall_openings(walls, solids, "z", 6.5, -10.0, -4.5, 0.2, 0.0, 6.6, [[-7.25, 1.4, 0.0, 2.3]], wall, "plaster") # E2
	_wall_openings(walls, solids, "z", 9.0, -4.5, 2.0, 0.2, 0.0, 6.6, [[-1.25, 1.4, 0.0, 2.3], [-1.25, 1.4, 3.4, 5.7]], wall, "plaster") # E3
	_wall_openings(walls, solids, "x", 2.0, 2.0, 12.0, 0.2, 0.0, 6.6, [[3.0, 1.4, 0.0, 2.3], [3.0, 1.4, 3.4, 5.7], [8.0, 1.4, 3.4, 5.7]], wall, "plaster") # E4
	_wall_openings(walls, solids, "z", 7.0, 2.0, 10.0, 0.2, 0.0, 6.6, [[8.25, 1.4, 0.0, 2.3], [8.25, 1.4, 3.4, 5.7]], wall, "plaster") # E5
	_wall_openings(walls, solids, "x", 5.5, 2.0, 7.0, 0.2, 0.0, 6.6, [[4.5, 1.4, 0.0, 2.3], [4.5, 1.4, 3.4, 5.7]], wall, "plaster") # E6
	_wall_openings(walls, solids, "x", 7.0, 7.1, 12.0, 0.2, 0.0, 6.6, [[8.3, 2.4, 0.0, 3.4]], wall, "plaster") # E7
	_wall_openings(walls, solids, "z", 9.5, 7.0, 10.0, 0.2, 0.0, 6.6, [[8.4, 1.4, 0.0, 2.3], [8.4, 1.4, 3.4, 5.7]], wall, "plaster") # E8
	# Upstairs there is a door at x 8; the wall under it is solid, so it carries the panels through.
	_wall_sill_trim(panels, "x", 2.0, 7.3, 8.7, 3.4, 0.2, 1.0, wain, trim)
	_wall_sill_trim(panels, "x", 2.0, 7.3, 8.7, 3.4, 0.2, -1.0, wain, trim)
	for dt: Array in [
			["x", -4.5, -9.75, 0.0], ["x", -4.5, -3.25, 0.0], ["x", -4.5, -9.75, 3.4], ["x", -4.5, -3.25, 3.4],
			["z", -6.5, -7.25, 0.0], ["z", -6.5, -7.25, 3.4], ["z", -4.5, -3.0, 0.0], ["z", -4.5, 0.25, 0.0],
			["z", -4.5, -3.0, 3.4], ["z", -4.5, 0.25, 3.4], ["x", 2.0, -10.0, 0.0], ["x", 2.0, -3.25, 0.0],
			["x", 2.0, -10.0, 3.4], ["x", 2.0, -3.25, 3.4], ["z", -8.5, 2.9, 0.0], ["x", 6.0, -3.25, 0.0],
			["x", 6.0, -3.25, 3.4], ["z", -6.5, 8.0, 0.0], ["z", -6.5, 8.0, 3.4], ["x", -4.5, 4.25, 0.0],
			["x", -4.5, 7.75, 0.0], ["x", -4.5, 10.5, 0.0], ["x", -4.5, 4.25, 3.4], ["x", -4.5, 7.75, 3.4],
			["x", -4.5, 10.5, 3.4], ["z", 6.5, -7.25, 0.0], ["z", 9.0, -1.25, 0.0], ["z", 9.0, -1.25, 3.4],
			["x", 2.0, 3.0, 0.0], ["x", 2.0, 3.0, 3.4], ["x", 2.0, 8.0, 3.4], ["z", 7.0, 8.25, 0.0],
			["z", 7.0, 8.25, 3.4], ["x", 5.5, 4.5, 0.0], ["x", 5.5, 4.5, 3.4], ["z", 9.5, 8.4, 0.0],
			["z", 9.5, 8.4, 3.4]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)

	# --- built-in furniture: counters, shelving, stands (fronts are added by MapDetail)
	blocks.append({"r": Vector4(-11.0, -9.5, 1.6, 0.6), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-11.5, -7.6, 0.6, 3.2), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.5, -9.5, 1.8, 0.6), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-9.2, -6.8, 1.6, 0.8), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-11.55, -2.45, 0.5, 2.0), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-6.35, -4.15, 2.1, 0.5), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-7.15, -3.0, 0.5, 1.8), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-6.35, -1.85, 2.1, 0.5), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-4.7, 6.35, 1.4, 0.5), "h": 0.5, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(8.5, -9.575, 2.2, 0.45), "h": 0.55, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(6.2, 1.65, 3.0, 0.5), "h": 1.05, "color": Color(0.62, 0.38, 0.3), "mat": "painted"})
	for sy: float in _shelf_unit(solids, Vector4(6.625, 3.75, 0.55, 3.2), 1.6, 4, MapBuilder.METAL_SHELF, "metal"):
		if sy > 1.5:
			continue
		for k in 4: # look-alike boxes on the boards, a gap left on each
			if (k + int(sy * 10.0)) % 4 != 0:
				dressing.append([archive if k % 2 == 0 else 13, Vector3(6.62, sy, 2.55 + float(k) * 0.8), 88.0])
	blocks.append({"r": Vector4(18.5, -3.0, 0.9, 0.9), "h": 0.3, "color": stone, "mat": "concrete"})
	blocks.append({"r": Vector4(14.85, 15.05, 3.9, 0.2), "h": 1.3, "color": fence, "mat": "look:screen"})
	blocks.append({"r": Vector4(16.6, -10.5, 6.0, 0.8), "h": 1.8, "color": Color(0.18, 0.34, 0.17), "mat": "grass"})
	blocks.append({"r": Vector4(0.0, -20.5, 0.8, 4.6), "h": 1.8, "color": Color(0.18, 0.34, 0.17), "mat": "grass"})
	solids.append([Vector3(-6.35, 3.85, -4.175), Vector3(2.1, 0.9, 0.45), Color(0.6, 0.48, 0.36), "wood"])
	solids.append([Vector3(-7.175, 3.85, -3.0), Vector3(0.45, 0.9, 1.9), Color(0.6, 0.48, 0.36), "wood"])
	solids.append([Vector3(-6.35, 3.85, -1.825), Vector3(2.1, 0.9, 0.45), Color(0.6, 0.48, 0.36), "wood"])
	solids.append([Vector3(-10.35, 3.65, 6.45), Vector3(1.2, 0.5, 0.6), Color(0.92, 0.9, 0.86), "fabric"])
	solids.append([Vector3(5.5, 3.65, 1.65), Vector3(1.8, 0.5, 0.5), wood, "wood"])

	# --- hand-placed rooms (map prop rework): anchors against the walls, companions beside them,
	# clutter on every surface; door lanes kept 1.3 m clear on both floors.
	# Kitchen: L counter with the stove and sink, fridge at the end, island with stools
	_put(fixed, [
		[stove, -9.8, 0.0, -9.41, 0.0], [5, -7.08, 0.0, -9.37, 0.0], [kitchen_sink, -8.5, 0.92, -9.5, 0.0], [53, -7.85, 0.92, -9.48, 0.0],
		[kettle, -9.2, 0.92, -9.45, -10.5], [toaster, -10.6, 0.92, -9.52, 8.6], [101, -11.2, 0.92, -9.6, 91.9], [101, -11.5, 0.92, -9.35, 10.0],
		[12, -11.53, 0.92, -8.6, 90.0], [fruit_bowl, -11.5, 0.92, -7.6, 0.0], [pot, -11.5, 0.92, -7.05, 10.4], [flower_pot, -11.5, 0.92, -6.45, 0.0],
		[pot, -10.0, 0.96, -9.6, -15.7], [pot, -9.6, 0.96, -9.25, -5.2], [mug, -9.75, 0.92, -6.95, 177.5], [mug, -9.45, 0.92, -6.62, 24.1],
		[mug, -8.65, 0.92, -6.9, -117.7], [juice, -9.1, 0.92, -6.9, 83.9], [101, -8.75, 0.92, -6.6, -12.8], [20, -9.67, 0.0, -7.58, 23.0],
		[20, -9.16, 0.0, -7.73, 20.8], [20, -8.58, 0.0, -7.56, -27.0], [6, -6.93, 0.0, -5.65, 262.4], [recycle, -6.94, 0.0, -4.95, 274.4],
		[mop, -11.45, 0.0, -4.98, 20.0]
	])
	# Dining room: six-seat table, sideboard and a tall plant
	_put(fixed, [
		[dining, -4.1, 0.0, -8.25, 0.0], [19, -4.6, 0.0, -9.1, 17.0], [19, -3.6, 0.0, -9.1, 7.1], [19, -4.6, 0.0, -7.4, 192.0],
		[19, -3.6, 0.0, -7.35, 167.5], [19, -5.45, 0.0, -8.25, 83.3], [19, -2.75, 0.0, -8.25, 271.2], [vase, -4.1, 0.8, -8.25, 0.0],
		[fruit_bowl, -3.6, 0.8, -8.4, 0.0], [mug, -4.75, 0.8, -8.0, -84.0], [mug, -3.35, 0.8, -8.05, 42.8], [vase, -4.65, 0.8, -8.5, 26.5],
		[7, -6.12, 0.0, -5.4, 90.0], [book_pile, -6.12, 0.9, -5.75, 90.0], [mug, -6.1, 0.9, -5.38, 108.1], [mug, -6.17, 0.9, -5.18, 112.1],
		[vase, -6.12, 0.9, -4.95, 0.0], [15, -2.55, 0.0, -9.47, 0.0], [11, -6.15, 0.0, -9.55, 0.0]
	])
	# Utility room: washers and dryer on the party wall, sink, ironing board, garden-door shoes
	_put(fixed, [
		[21, -7.96, 0.0, -3.95, 270.0], [21, -7.96, 0.0, -3.2, 270.0], [21, -7.96, 0.0, -2.45, 270.0], [detergent, -7.91, 0.9, -4.07, 12.6],
		[detergent, -7.88, 0.9, -3.05, -5.5], [towels, -7.96, 0.9, -2.45, 277.9], [basket, -7.89, 0.0, -1.6, 279.5], [basket, -7.89, 0.0, -1.0, 258.1],
		[26, -7.88, 0.0, -0.15, 270.0], [ironing, -7.83, 0.0, 1.2, 270.0], [mop, -11.45, 0.0, -4.0, 15.0], [vacuum, -10.85, 0.0, -4.15, 0.0],
		[detergent, -11.55, 0.9, -3.15, 104.6], [towels, -11.55, 0.9, -2.5, 90.8], [towels, -11.55, 1.2, -2.5, 86.2], [basket, -11.55, 0.9, -1.85, 2.1],
		[shoes, -11.55, 0.0, 1.3, 92.0], [shoes, -11.18, 0.0, 1.28, 74.9], [shoes, -11.55, 0.0, 1.72, 100.0], [umbrella, -10.95, 0.0, 1.7, 90.0]
	])
	# Pantry: U of counter-height shelving, stock on the shelves above
	_put(fixed, [
		[32, -7.15, 0.9, -4.18, -5.6], [32, -6.79, 0.9, -4.18, -5.0], [32, -6.43, 0.9, -4.18, -5.5], [pasta, -5.85, 0.9, -4.2, 5.8],
		[33, -7.15, 0.9, -3.5, 0.0], [33, -7.15, 0.9, -2.88, 0.0], [juice, -7.16, 0.9, -2.34, 90.0], [chips, -7.0, 0.9, -1.84, 1.2],
		[chips, -6.32, 0.9, -1.84, 3.8], [toaster, -5.62, 0.9, -1.85, -6.1], [water_pack, -4.85, 0.0, -4.15, 5.0], [water_pack, -4.85, 0.37, -4.15, 6.8],
		[sacks, -4.87, 0.0, -1.96, 90.0]
	])
	# WC
	_put(fixed, [
		[25, -7.02, 0.0, 0.4, 90.0], [26, -6.3, 0.0, -1.12, 0.0], [loo_roll, -7.2, 0.0, 1.55, -2.8], [loo_roll, -7.2, 0.45, 1.55, 13.3],
		[loo_roll, -6.82, 0.0, 1.62, -3.1], [6, -6.95, 0.0, -1.05, 0.7], [15, -5.0, 0.0, 1.55, 0.0]
	])
	# Back passage: coat rack and shoes, a console between the pantry and WC doors
	_put(fixed, [
		[7, -4.12, 0.0, -1.65, 90.0], [vase, -4.12, 0.9, -1.95, 0.0], [book_pile, -4.1, 0.9, -1.35, -18.0], [coat_rack, -2.48, 0.0, -0.4, 270.0],
		[shoes, -2.4, 0.0, -1.75, 281.5], [shoes, -2.42, 0.0, -1.33, 268.0], [shoes, -2.4, 0.0, 0.24, 290.4], [umbrella, -4.2, 0.0, 1.5, 0.0]
	])
	# Bathroom: bath under the window wall, toilet and basin, laundry basket
	_put(fixed, [
		[24, -10.92, 0.0, 5.47, 0.0], [25, -11.42, 0.0, 3.2, 90.0], [26, -8.88, 0.0, 4.92, 270.0], [loo_roll, -11.6, 0.0, 2.4, 3.0],
		[loo_roll, -11.6, 0.45, 2.4, 0.8], [loo_roll, -11.25, 0.0, 2.36, 8.3], [basket, -8.95, 0.0, 5.55, 13.0], [20, -11.5, 0.0, 4.15, 8.0], [towels, -11.5, PropLibrary.size(20).y, 4.15, 12.0],
		[towels, -8.95, 0.48, 5.55, 102.5], [6, -9.0, 0.0, 4.3, -0.2], [detergent, -8.95, 1.0, 4.92, 270.0], [towels, -8.95, 0.78, 5.55, 100.0]
	])
	# Playroom: toy chests, rug with toys, bean bags and a low bookshelf
	_put(fixed, [
		[28, -8.2, 0.0, 4.5, 90.0], [toy_chest, -7.45, 0.0, 5.53, 180.0], [toy_chest, -4.55, 0.0, 5.53, 180.0], [30, -5.9, 0.0, 4.75, 0.0],
		[bean_bag, -7.55, 0.0, 4.22, -4.1], [bean_bag, -4.55, 0.0, 4.3, -4.1], [teddy, -7.45, 0.62, 5.53, 186.4], [teddy, -4.45, 0.62, 5.53, 184.4],
		[teddy, -6.5, 0.06, 4.5, 30.0], [4, -5.4, 0.06, 4.45, 0.0], [45, -5.95, 0.06, 5.1, 0.0], [book_pile, -6.5, 0.06, 5.15, -27.9],
		[book_pile, -5.15, 0.06, 5.08, -1.4], [cushion, -4.55, 0.5, 4.3, -19.0], [book_pile, -5.95, 0.06, 4.1, 5.0], [bean_bag, -6.6, 0.0, 2.65, 15.0]
	])
	# Kids' bedroom: bed by the window wall, desk under the playroom wall, wardrobe
	_put(fixed, [
		[23, -10.97, 0.0, 7.15, 90.0], [nightstand, -11.53, 0.0, 8.62, 90.0], [29, -11.53, 0.62, 8.62, 0.0], [wardrobe, -7.65, 0.0, 9.45, 180.0],
		[43, -8.7, 0.0, 6.43, 0.0], [73, -8.73, 0.0, 7.1, 163.1], [pencil_cup, -8.4, 0.75, 6.43, 17.8], [pencil_cup, -8.8, 0.75, 6.48, 0.0],
		[29, -9.1, 0.75, 6.43, 0.0], [teddy, -11.2, 0.75, 6.7, 75.9], [30, -9.15, 0.0, 8.3, 0.0], [teddy, -9.4, 0.06, 8.6, 203.2],
		[book_bag, -9.6, 0.0, 9.55, 163.5], [basket, -11.45, 0.0, 9.45, -15.0], [shoes, -10.4, 0.0, 9.55, 181.6], [teddy, -10.6, 0.75, 7.6, 60.0],
		[book_pile, -9.6, 0.0, 6.35, 20.0], [mug, -9.6, 0.22, 6.35, 35.0], [shoes, -10.75, 0.0, 8.55, 100.0], [shoes, -10.85, 0.0, 9.55, 170.0]
	])
	# Snug: couch facing the TV stand, armchair, dog bed
	_put(fixed, [
		[27, -4.7, 0.5, 6.38, 0.0], [10, -4.3, 0.0, 9.32, 180.0], [armchair, -5.85, 0.0, 9.3, 180.0], [11, -2.75, 0.0, 9.45, 0.0],
		[dog_bed, -5.95, 0.0, 6.55, -1.6], [cushion, -2.75, 0.0, 8.95, 21.5], [cushion, -2.75, 0.16, 8.95, -10.3], [cushion, -2.8, 0.0, 8.35, 25.0]
	])
	# Home office: two desks under the north wall, filing run, printer cabinet, archive stack
	_put(fixed, [
		[43, 3.0, 0.0, -9.47, 0.0], [43, 4.25, 0.0, -9.47, 0.0], [14, 2.95, 0.0, -8.63, 202.3], [14, 4.3, 0.0, -8.58, 132.5],
		[18, 3.0, 0.75, -9.57, 0.0], [18, 4.25, 0.75, -9.57, 0.0], [desk_fan, 2.58, 0.75, -9.42, 16.0], [mug, 3.42, 0.75, -9.35, 173.5],
		[mug, 4.7, 0.75, -9.35, 63.4], [pencil_cup, 3.83, 0.75, -9.57, 0.0], [17, 2.53, 0.0, -7.6, 90.0], [binders, 2.53, 1.3, -7.6, 75.3],
		[17, 2.53, 0.0, -7.05, 90.0], [binders, 2.53, 1.3, -7.05, 77.3], [17, 2.53, 0.0, -6.5, 90.0], [binders, 2.53, 1.3, -6.5, 84.9],
		[28, 6.2, 0.0, -9.25, 270.0], [7, 5.65, 0.0, -4.88, 180.0], [16, 5.65, 0.9, -4.88, 180.0], [shredder, 6.12, 0.0, -5.65, 270.0],
		[archive, 2.5, 0.0, -4.97, 3.3], [archive, 2.5, 0.38, -4.97, -0.6], [archive, 2.5, 0.0, -5.45, -2.1]
	])
	# Den: TV on a low sideboard, couch, coffee table on a rug, two armchairs
	_put(fixed, [
		[27, 8.5, 0.55, -9.58, 0.0], [vase, 7.62, 0.55, -9.58, 0.0], [book_pile, 9.35, 0.55, -9.58, -14.2], [10, 9.5, 0.0, -7.4, 180.0],
		[30, 9.5, 0.0, -8.55, 0.0], [coffee_table, 9.5, 0.06, -8.6, 0.0], [mug, 9.15, 0.56, -8.7, 132.7], [mug, 9.8, 0.56, -8.45, 40.6],
		[book_pile, 9.5, 0.56, -8.7, 8.8], [armchair, 11.3, 0.0, -8.4, 270.4], [armchair, 7.6, 0.0, -8.55, 84.9], [11, 11.5, 0.0, -9.5, 0.0],
		[28, 6.8, 0.0, -9.27, 90.0], [dog_bed, 11.35, 0.0, -6.4, 5.6], [cushion, 10.95, 0.0, -7.2, -11.7], [mug, 9.9, 0.56, -8.8, 160.0],
		[book_pile, 9.35, 0.77, -9.58, 25.0], [cushion, 8.2, 0.0, -6.75, 20.0], [cushion, 10.95, 0.16, -7.2, 50.0]
	])
	# Living room: couch facing the fireplace, armchairs either side, TV on the mantel
	_put(fixed, [
		[27, 6.2, 1.05, 1.6, 180.0], [vase, 5.05, 1.05, 1.6, 0.0], [vase, 7.35, 1.05, 1.6, 0.0], [10, 6.2, 0.0, -1.6, 0.0],
		[30, 6.2, 0.0, -0.4, 0.0], [coffee_table, 6.2, 0.06, -0.45, 0.0], [bottle, 5.95, 0.56, -0.5, -5.2], [mug, 6.45, 0.56, -0.35, -129.1],
		[mug, 6.53, 0.56, -0.63, -95.0], [armchair, 4.4, 0.0, 0.55, 87.8], [armchair, 8.0, 0.0, 0.55, 275.8], [11, 3.95, 0.0, 1.6, 0.0],
		[28, 2.45, 0.0, 0.42, 90.0], [28, 8.7, 0.0, -3.4, 270.0], [7, 2.48, 0.0, -0.9, 90.0], [book_pile, 2.48, 0.9, -1.2, 5.7],
		[flower_pot, 2.48, 0.9, -0.6, 0.0], [7, 6.0, 0.0, -4.12, 0.0], [vase, 5.7, 0.9, -4.12, 0.0], [fruit_bowl, 6.25, 0.9, -4.12, 0.0],
		[15, 7.65, 0.0, -2.3, 0.0], [cushion, 4.85, 0.0, -1.6, -15.3], [cushion, 4.85, 0.16, -1.6, -6.2], [mug, 2.48, 1.12, -1.2, 115.0],
		[mug, 6.52, 0.9, -4.12, 200.0], [cushion, 4.85, 0.32, -1.6, 35.0]
	])
	# Music room: upright piano, guitar stands, music stands and snare drums
	_put(fixed, [
		[piano, 10.45, 0.0, 1.47, 180.0], [20, 10.45, 0.0, 0.6, 9.2], [guitar, 9.65, 0.0, 0.15, 29.9], [guitar, 11.5, 0.0, 0.3, 264.3],
		[guitar, 11.5, 0.0, -0.8, 264.6], [music_stand, 10.85, 0.0, -0.2, 200.0], [music_stand, 11.5, 0.0, -3.0, 261.7], [snare, 11.5, 0.0, -2.2, -14.9],
		[snare, 11.5, 0.0, -1.62, -16.6], [book_pile, 10.0, 1.25, 1.47, 1.9], [vase, 10.95, 1.25, 1.47, 0.0], [snare, 10.95, 0.0, -1.9, 20.0]
	])
	# Storage room: metal shelving with boxes, suitcases and the step ladder
	_put(fixed, [
		[47, 5.9, 0.0, 2.55, 2.2], [47, 5.9, 0.6, 2.55, 1.4], [47, 5.88, 0.0, 3.32, 4.6], [archive, 5.95, 0.0, 4.15, 4.2],
		[archive, 5.95, 0.38, 4.15, 10.9], [archive, 5.95, 0.0, 4.65, 0.9], [archive, 6.62, 1.6, 3.4, 83.1], [archive, 6.62, 1.6, 4.4, 87.9],
		[ladder, 4.3, 0.0, 2.4, 90.0], [sports_bag, 2.45, 0.0, 4.3, 82.9], [sports_bag, 2.45, 0.0, 4.95, 81.0], [vacuum, 2.42, 0.0, 3.65, 90.0]
	])
	# Mudroom: bench and shoes by the garage door, coat racks, shoe cabinet
	_put(fixed, [
		[bench, 3.1, 0.0, 9.47, 180.0], [shoes, 2.95, 0.0, 8.75, 177.6], [shoes, 3.35, 0.0, 8.8, 173.8], [shoes, 3.72, 0.0, 8.7, 194.8],
		[coat_rack, 2.48, 0.0, 8.55, 90.0], [coat_rack, 5.55, 0.0, 6.03, 90.0], [umbrella, 5.55, 0.0, 6.85, 0.0], [7, 6.62, 0.0, 6.35, 270.0],
		[shoes, 6.62, 0.9, 6.1, 268.9], [shoes, 6.62, 0.9, 6.55, 262.3]
	])
	# Guest bedroom: bed on the north wall, wardrobe, dresser under the window
	_put(fixed, [
		[23, 9.5, 0.0, 2.93, 0.0], [nightstand, 7.45, 0.0, 6.4, 90.0], [nightstand, 10.82, 0.0, 2.37, 0.0], [29, 7.45, 0.62, 6.4, 0.0],
		[29, 10.82, 0.62, 2.37, 0.0], [cushion, 9.0, 0.75, 2.65, 3.6], [cushion, 10.0, 0.75, 2.65, -12.9], [wardrobe, 7.46, 0.0, 5.0, 90.0],
		[dresser, 11.47, 0.0, 4.8, 270.0], [book_pile, 11.47, 0.92, 4.5, -7.1], [vase, 11.47, 0.92, 5.1, 0.0], [mirror, 11.59, 0.0, 6.15, 270.0],
		[armchair, 9.8, 0.0, 6.2, 200.0], [basket, 11.45, 0.0, 3.3, -17.3], [sports_bag, 9.1, 0.0, 3.97, -0.5], [sports_bag, 9.85, 0.0, 3.97, 5.6],
		[30, 9.5, 0.0, 4.85, 0.0], [15, 7.45, 0.0, 9.45, 0.0], [cushion, 9.5, 0.75, 3.25, 20.0], [sports_bag, 10.6, 0.0, 3.97, 8.0],
		[book_pile, 11.47, 1.14, 4.5, 80.0], [mug, 11.47, 1.36, 4.5, 100.0]
	])
	# Guest en-suite
	_put(fixed, [
		[25, 11.42, 0.0, 7.55, 270.0], [26, 11.1, 0.0, 9.52, 180.0], [loo_roll, 10.3, 0.0, 7.35, 0.9], [loo_roll, 10.3, 0.45, 7.35, 24.9],
		[loo_roll, 10.7, 0.0, 7.35, 0.9], [towels, 11.5, 0.0, 8.45, 82.2], [towels, 11.5, 0.3, 8.45, 93.1]
	])
	# Hallway: back door at the north end, console, coat rack and shoes by the mudroom door
	_put(fixed, [
		[7, -1.52, 0.0, -7.2, 90.0], [vase, -1.52, 0.9, -7.55, 0.0], [mug, -1.52, 0.9, -6.9, 9.1], [15, -1.4, 0.0, -8.9, 0.0],
		[15, 1.45, 0.0, -1.4, 0.0], [coat_rack, 1.52, 0.0, 4.6, 270.0], [shoes, 1.55, 0.0, 5.3, 257.0], [shoes, 1.5, 0.0, 5.78, 294.1],
		[shoes, 1.55, 0.0, 3.85, 263.4], [bench, 1.45, 0.0, 2.5, 270.0], [umbrella, 1.55, 0.0, 1.3, 270.0], [15, 1.4, 0.0, -9.35, 0.0]
	])
	# Garage: car, workbench and shelf stock, tyres, bikes, boxes, bins by the door
	_put(fixed, [
		[50, -7.2, 0.95, 11.6, 88.9], [13, -7.3, 0.95, 12.5, 0.0], [13, -7.3, 0.95, 12.95, 0.0],
		[13, -6.95, 0.95, 12.75, 0.0], [50, -7.2, 0.95, 15.4, 91.2], [2, -5.5, 0.0, 10.63, 0.0], [2, -4.62, 0.0, 10.63, 0.0],
		[gas, -3.95, 0.0, 10.38, 0.0], [ladder, -3.3, 0.0, 10.7, 0.0], [tool_cart, -6.45, 0.0, 10.6, 0.0], [54, -2.85, 0.0, 10.75, 0.0],
		[47, -7.4, 0.0, 16.47, -4.6], [47, -7.4, 0.6, 16.45, 6.0], [47, -6.65, 0.0, 16.47, -2.4], [47, -6.62, 0.6, 16.45, -6.0],
		[wheelbarrow, -5.5, 0.0, 16.5, 0.0], [9, -4.35, 0.0, 16.4, 2.0], [9, -4.35, 0.3, 16.4, -5.6], [9, -4.35, 0.6, 16.4, 0.8],
		[9, -3.5, 0.0, 16.4, 0.0], [cooler, 6.6, 0.0, 16.56, -3.3], [47, 7.45, 0.0, 16.45, -1.8], [6, 4.6, 0.0, 16.5, 7.3],
		[recycle, 5.3, 0.0, 16.5, 2.9], [bicycle, 6.72, 0.0, 12.1, 92.0], [bicycle, 7.4, 0.0, 12.1, 88.0], [13, 7.4, 1.1, 13.5, 0.0],
		[13, 7.4, 1.1, 13.9, 0.0], [50, 7.4, 1.1, 14.6, 90.0], [1, 7.4, 1.1, 15.5, 4.8]
	])
	# Library: bookshelf wall, reading pair under the window, globe
	_put(fixed, [
		[28, -2.41, 3.4, -9.29, 270.0], [28, -2.41, 3.4, -8.28, 270.0], [28, -2.41, 3.4, -7.27, 270.0], [28, -2.41, 3.4, -6.32, 270.0],
		[armchair, -5.55, 3.4, -9.2, 15.0], [armchair, -4.0, 3.4, -9.2, -15.0], [11, -4.78, 3.4, -9.55, 0.0], [coffee_table, -4.6, 3.4, -8.2, 0.0],
		[book_pile, -4.85, 3.9, -8.2, 2.8], [vase, -4.3, 3.9, -8.15, 22.4], [mug, -4.55, 3.9, -8.05, 129.1], [44, -6.05, 3.4, -5.1, 0.0],
		[book_pile, -2.95, 3.4, -9.5, -28.8], [bean_bag, -5.2, 3.4, -5.25, -9.8]
	])
	# Study: two desks under the window, filing run, printer cabinet
	_put(fixed, [
		[43, -11.05, 3.4, -9.47, 0.0], [43, -9.8, 3.4, -9.47, 0.0], [14, -11.0, 3.4, -8.61, 162.9], [14, -9.79, 3.4, -8.56, 178.3],
		[18, -10.95, 4.15, -9.57, 0.0], [18, -9.8, 4.15, -9.57, 0.0], [pencil_cup, -11.5, 4.15, -9.42, 0.0], [pencil_cup, -9.35, 4.15, -9.47, 0.0],
		[mug, -10.6, 4.15, -9.35, -170.7], [desk_fan, -10.22, 4.15, -9.42, 7.1], [17, -6.93, 3.4, -9.52, 270.0], [binders, -6.93, 4.7, -9.52, 259.8],
		[17, -6.93, 3.4, -9.0, 270.0], [binders, -6.93, 4.7, -9.0, 260.2], [17, -6.93, 3.4, -8.48, 270.0], [binders, -6.93, 4.7, -8.48, 289.9],
		[28, -11.2, 3.4, -4.8, 180.0], [7, -8.45, 3.4, -4.88, 180.0], [16, -8.45, 4.3, -4.88, 180.0], [archive, -7.0, 3.4, -4.83, -5.3],
		[archive, -7.0, 3.78, -4.83, 10.0], [archive, -7.55, 3.4, -4.83, -6.8]
	])
	# Teen bedroom: bed on the party wall, desk and wardrobe on the window wall
	_put(fixed, [
		[23, -8.43, 3.4, -1.5, 270.0], [nightstand, -7.87, 3.4, -2.85, 270.0], [29, -7.87, 4.02, -2.85, 0.0], [43, -11.47, 3.4, -3.6, 90.0],
		[14, -10.81, 3.4, -3.62, 288.2], [18, -11.47, 4.15, -3.6, 90.0], [book_pile, -11.47, 4.15, -3.18, -7.5], [mug, -11.42, 4.15, -4.05, -70.5],
		[wardrobe, -11.45, 3.4, 1.1, 90.0], [bean_bag, -11.3, 3.4, -1.0, 7.7], [guitar, -8.0, 3.4, 0.45, 185.0], [basket, -7.95, 3.4, 1.5, 1.5],
		[sports_bag, -8.9, 3.4, 1.55, -7.0], [shoes, -11.0, 3.4, 0.15, 26.5], [shoes, -10.55, 3.4, 0.1, -39.2], [45, -11.45, 3.4, -2.0, 0.0],
		[cushion, -8.4, 4.15, -1.0, 4.7], [book_bag, -11.45, 3.4, -2.7, 78.9], [cushion, -8.4, 4.15, -1.9, 40.0], [cushion, -11.3, 3.9, -1.0, 15.0],
		[shoes, -10.1, 3.4, 0.15, 200.0], [book_pile, -9.5, 3.4, -0.3, 30.0]
	])
	# Linen cupboard: slatted shelves of towels and toilet rolls
	_put(fixed, [
		[towels, -7.05, 4.3, -4.17, 3.3], [towels, -6.55, 4.3, -4.17, 2.6], [towels, -6.05, 4.3, -4.17, 1.1], [loo_roll, -7.17, 4.3, -3.5, -4.4],
		[loo_roll, -7.17, 4.3, -2.95, 3.9], [detergent, -7.17, 4.3, -2.4, 80.0], [towels, -7.05, 4.3, -1.83, -6.2], [towels, -6.5, 4.3, -1.83, 2.0],
		[loo_roll, -5.75, 4.3, -1.83, 5.2], [vacuum, -4.95, 3.4, -4.2, 0.0], [basket, -4.9, 3.4, -1.9, 7.5], [basket, -4.9, 3.88, -1.9, 9.3]
	])
	# Upstairs WC
	_put(fixed, [
		[25, -7.02, 3.4, 0.4, 90.0], [26, -6.3, 3.4, -1.12, 0.0], [loo_roll, -7.2, 3.4, 1.55, -5.5], [loo_roll, -7.2, 3.85, 1.55, -18.7],
		[loo_roll, -6.82, 3.4, 1.62, -1.6], [6, -6.95, 3.4, -1.05, 3.8], [15, -5.0, 3.4, 1.55, 0.0]
	])
	# Upstairs corridor
	_put(fixed, [
		[7, -4.12, 3.4, -1.65, 90.0], [vase, -4.12, 4.3, -1.95, 0.0], [book_pile, -4.1, 4.3, -1.35, -11.9], [28, -2.41, 3.4, -0.4, 270.0],
		[basket, -2.5, 3.4, 0.42, -5.0], [book_pile, -4.12, 4.52, -1.35, 110.0], [book_pile, -4.12, 4.74, -1.35, 70.0]
	])
	# Shower room: walk-in shower in the corner, toilet and basin
	_put(fixed, [
		[25, -11.42, 3.4, 3.2, 90.0], [26, -11.3, 3.4, 5.62, 180.0], [towels, -10.3, 3.4, 5.65, 0.2], [towels, -10.3, 3.7, 5.65, -5.6],
		[basket, -11.5, 3.4, 4.35, 12.0], [loo_roll, -11.6, 3.4, 2.4, -0.7], [loo_roll, -11.6, 3.85, 2.4, -23.2], [loo_roll, -11.25, 3.4, 2.36, -2.2]
	])
	# Home cinema: two rows facing the screen wall, bean bags at the front
	_put(fixed, [
		[10, -6.0, 3.4, 3.2, 270.0], [armchair, -6.0, 3.4, 4.85, 270.0], [10, -4.6, 3.4, 3.2, 270.0], [armchair, -4.6, 3.4, 4.85, 270.0],
		[bean_bag, -7.55, 3.4, 2.65, -24.1], [cushion, -7.55, 3.9, 2.65, 9.8], [bean_bag, -7.55, 3.4, 3.75, 12.8], [bean_bag, -7.55, 3.4, 4.85, -3.9],
		[cushion, -7.55, 3.9, 4.85, -24.3], [mini_fridge, -6.0, 3.4, 5.6, 180.0], [chips, -6.0, 4.26, 5.6, 90.0], [bottle, -5.3, 3.4, 2.4, 0.0],
		[bottle, -5.3, 3.4, 4.4, 0.0], [bottle, -5.25, 3.4, 5.6, 0.0]
	])
	# Box room: single bed, toy chest and boxes waiting to be unpacked
	_put(fixed, [
		[23, -4.15, 3.4, 8.97, 180.0], [nightstand, -2.75, 3.4, 9.53, 180.0], [29, -2.75, 4.02, 9.53, 0.0], [47, -6.0, 3.4, 6.5, 0.6],
		[47, -6.0, 4.0, 6.5, -7.4], [47, -5.25, 3.4, 6.52, -5.3], [toy_chest, -5.85, 3.4, 9.43, 180.0], [teddy, -5.85, 4.02, 9.43, 175.3],
		[teddy, -4.6, 4.15, 8.95, 173.7], [sports_bag, -4.4, 3.4, 6.4, -5.5], [cushion, -3.7, 4.15, 8.95, -6.3], [teddy, -3.6, 4.15, 9.5, 200.0]
	])
	# Nursery: cot on the north wall, changing dresser, rocking armchair, stroller
	_put(fixed, [
		[dresser, -8.0, 3.4, 6.43, 0.0], [towels, -8.3, 4.32, 6.43, -4.1], [book_pile, -7.7, 4.32, 6.43, -3.2], [armchair, -11.12, 3.4, 9.12, 30.0],
		[stroller, -7.2, 3.4, 9.3, 0.0], [toy_chest, -9.3, 3.4, 9.43, 180.0], [teddy, -9.3, 4.02, 9.43, 161.5], [teddy, -8.4, 3.4, 9.4, 160.0],
		[30, -9.2, 3.4, 7.9, 0.0], [duck, -9.6, 3.46, 8.0, 30.0], [cushion, -8.7, 3.46, 7.65, 27.6], [cushion, -8.65, 3.46, 8.3, -6.3],
		[basket, -11.45, 3.4, 7.6, 19.1], [teddy, -10.35, 3.9, 6.45, 170.0], [cushion, -9.75, 3.46, 8.75, 50.0], [mug, -7.7, 4.54, 6.43, 40.0],
		[book_pile, -10.25, 3.4, 9.55, 15.0]
	])
	# Craft room: big work table, easels by the window, supply shelves
	_put(fixed, [
		[dining, 4.3, 3.4, -7.9, 0.0], [19, 3.8, 3.4, -8.75, 15.9], [19, 4.8, 3.4, -8.75, 1.5], [19, 4.3, 3.4, -7.05, 165.2],
		[19, 2.75, 3.4, -7.9, 108.6], [pencil_cup, 3.6, 4.2, -7.75, 0.0], [pencil_cup, 4.9, 4.2, -8.1, 0.0], [pencil_cup, 4.2, 4.2, -8.15, 0.0],
		[pencil_cup, 3.9, 4.2, -8.0, -5.4], [mug, 5.0, 4.2, -7.65, 49.7], [easel, 5.85, 3.4, -9.35, 200.0], [easel, 5.85, 3.4, -6.3, 160.0],
		[28, 2.4, 3.4, -9.0, 90.0], [28, 2.4, 3.4, -6.0, 90.0], [47, 2.65, 3.4, -5.0, -3.0], [47, 2.65, 4.0, -5.0, 2.2],
		[13, 2.78, 3.4, -9.6, 0.0], [13, 3.17, 3.4, -9.6, 0.0], [13, 2.97, 3.8, -9.6, 0.0]
	])
	# Spare bedroom: bed under the window, wardrobe, dresser, boxes in storage
	_put(fixed, [
		[23, 9.0, 3.4, -8.97, 0.0], [nightstand, 7.68, 3.4, -9.53, 0.0], [nightstand, 10.32, 3.4, -9.53, 0.0], [29, 7.68, 4.02, -9.53, 0.0],
		[29, 10.32, 4.02, -9.53, 0.0], [cushion, 8.5, 4.15, -9.3, -3.7], [cushion, 9.5, 4.15, -9.3, -15.6], [wardrobe, 6.96, 3.4, -6.6, 90.0],
		[dresser, 11.47, 3.4, -7.0, 270.0], [vase, 11.47, 4.32, -6.7, 0.0], [basket, 11.5, 3.4, -5.35, -3.0], [47, 7.05, 3.4, -9.4, -2.6],
		[47, 7.05, 4.0, -9.4, -4.2], [47, 7.05, 3.4, -8.65, 4.0], [30, 9.0, 3.4, -7.2, 0.0], [sports_bag, 9.0, 3.46, -7.3, 20.0],
		[mirror, 11.59, 3.4, -8.6, 270.0], [cushion, 9.0, 4.15, -8.7, 25.0]
	])
	# Family room: couch facing the TV, bean bags, games on the coffee table
	_put(fixed, [
		[27, 5.5, 3.9, 1.62, 180.0], [10, 5.5, 3.4, -1.3, 0.0], [30, 5.5, 3.4, 0.15, 90.0], [coffee_table, 5.5, 3.46, -0.15, 0.0],
		[book_pile, 5.2, 3.96, -0.15, 8.9], [bottle, 5.6, 3.96, -0.1, 4.0], [mug, 5.9, 3.96, 0.0, 44.5], [mug, 5.92, 3.96, -0.3, 154.6],
		[bean_bag, 4.2, 3.4, 0.8, -8.1], [bean_bag, 7.25, 3.4, -0.4, -5.3], [cushion, 4.2, 3.9, 0.8, -20.5], [cushion, 7.25, 3.9, -0.4, 26.5],
		[armchair, 3.9, 3.4, -1.0, 85.5], [11, 2.5, 3.4, -1.4, 0.0], [28, 8.7, 3.4, -3.4, 270.0], [mug, 5.2, 4.18, -0.15, 140.0],
		[cushion, 5.0, 3.46, 0.95, 30.0], [book_pile, 3.9, 3.4, -2.2, 20.0]
	])
	# Games room: two arcade cabinets, a games table with stools, ball corner
	_put(fixed, [
		[arcade, 9.75, 3.4, 1.47, 180.0], [arcade, 10.85, 3.4, 1.47, 180.0], [coffee_table, 10.55, 3.4, -0.05, 0.0], [book_pile, 10.35, 3.9, -0.05, -9.2],
		[book_pile, 10.8, 3.9, 0.0, 22.4], [20, 10.55, 3.4, 0.6, 1.5], [20, 11.45, 3.4, -0.05, 19.6], [20, 9.65, 3.4, 0.1, -5.9],
		[45, 11.5, 3.4, -3.0, 0.0], [45, 11.5, 3.4, -2.45, 0.0], [bean_bag, 11.35, 3.4, -1.5, 1.0], [book_pile, 10.35, 4.12, -0.05, 15.0],
		[45, 11.5, 3.4, -3.55, 0.0]
	])
	# Laundry: washer and dryer run, ironing board, baskets
	_put(fixed, [
		[21, 6.54, 3.4, 2.55, 270.0], [21, 6.54, 3.4, 3.3, 270.0], [21, 6.54, 3.4, 4.05, 270.0], [detergent, 6.59, 4.3, 2.45, 7.0],
		[detergent, 6.59, 4.3, 3.42, 1.4], [detergent, 6.59, 4.3, 4.05, 7.5], [ironing, 4.5, 3.4, 2.33, 0.0], [towels, 4.2, 4.3, 2.33, -0.7],
		[towels, 4.8, 4.3, 2.33, 6.0], [basket, 5.6, 3.4, 4.95, -4.5], [basket, 2.6, 3.4, 4.9, 3.8], [basket, 2.6, 3.88, 4.9, -6.1],
		[26, 2.48, 3.4, 3.9, 90.0]
	])
	# Main bedroom: bed on the window wall, dresser and mirror, armchair
	_put(fixed, [
		[23, 4.7, 3.4, 8.97, 180.0], [nightstand, 3.4, 3.4, 9.53, 180.0], [nightstand, 6.0, 3.4, 9.53, 180.0], [29, 3.4, 4.02, 9.53, 0.0],
		[29, 6.0, 4.02, 9.53, 0.0], [cushion, 4.2, 4.15, 9.3, -11.4], [cushion, 5.2, 4.15, 9.3, -9.2], [dresser, 6.2, 3.4, 5.93, 0.0],
		[vase, 5.9, 4.32, 5.93, 0.0], [book_pile, 6.5, 4.32, 5.93, 19.0], [mirror, 6.65, 3.4, 7.0, 270.0], [armchair, 2.68, 3.4, 8.62, 91.0],
		[basket, 2.65, 3.4, 9.4, 0.0], [30, 4.7, 3.4, 7.5, 0.0], [cushion, 4.7, 4.15, 8.75, 15.0], [book_pile, 6.5, 4.54, 5.92, 70.0],
		[book_pile, 6.5, 4.76, 5.93, 40.0], [shoes, 3.5, 3.46, 7.85, 5.0], [shoes, 3.9, 3.46, 7.9, -10.0], [shoes, 4.3, 3.46, 7.85, 15.0]
	])
	# Kids' bedroom 2: bed by the window, desk, toy chest, scooter
	_put(fixed, [
		[23, 10.97, 3.4, 3.15, 270.0], [nightstand, 11.53, 3.4, 4.6, 270.0], [29, 11.53, 4.02, 4.6, 0.0], [43, 8.5, 3.4, 6.57, 180.0],
		[73, 8.51, 3.4, 5.76, 7.0], [book_pile, 8.8, 4.15, 6.57, -2.8], [pencil_cup, 8.2, 4.15, 6.57, 0.0], [toy_chest, 7.47, 3.4, 4.2, 90.0],
		[teddy, 7.47, 4.02, 4.2, 81.6], [teddy, 11.0, 4.15, 2.6, 288.3], [4, 9.4, 3.4, 2.55, 0.0], [scooter, 7.55, 3.4, 5.6, 94.2],
		[bean_bag, 10.9, 3.4, 6.2, 29.0], [book_bag, 9.75, 3.4, 6.6, 161.1], [shoes, 7.5, 3.4, 6.55, 179.7], [30, 9.15, 3.4, 4.6, 0.0],
		[teddy, 10.6, 4.15, 3.6, 240.0], [book_pile, 8.8, 4.37, 6.57, 50.0], [book_pile, 8.8, 4.59, 6.57, 20.0], [shoes, 9.85, 3.46, 4.4, 80.0],
		[shoes, 9.9, 3.46, 3.95, 100.0]
	])
	# Walk-in wardrobe
	_put(fixed, [
		[wardrobe, 7.8, 3.4, 9.45, 180.0], [shoes, 7.85, 3.4, 7.3, 11.0], [shoes, 8.3, 3.4, 7.3, 11.8], [shoes, 8.75, 3.4, 7.3, -12.5],
		[shoes, 9.2, 3.4, 7.3, -4.1], [basket, 9.05, 3.4, 9.5, 0.1]
	])
	# En-suite
	_put(fixed, [
		[24, 11.42, 3.4, 7.97, 270.0], [25, 11.42, 3.4, 9.45, 270.0], [26, 10.2, 3.4, 9.52, 180.0], [loo_roll, 10.3, 3.4, 7.35, -8.7],
		[loo_roll, 10.3, 3.85, 7.35, -20.7], [loo_roll, 10.7, 3.4, 7.35, -6.0], [towels, 9.88, 3.4, 7.32, 4.0], [towels, 9.88, 3.7, 7.32, -5.0]
	])
	# Upstairs landing: console, bench, bookshelf and runners
	_put(fixed, [
		[7, 0.0, 3.4, -9.52, 0.0], [29, 0.0, 4.3, -9.52, 0.0], [vase, -0.42, 4.3, -9.52, 0.0], [book_pile, 0.42, 4.3, -9.52, -8.4],
		[15, -1.4, 3.4, -8.9, 0.0], [bench, 1.3, 3.4, -8.2, 270.0], [30, 0.7, 3.4, -6.2, 90.0], [30, 0.7, 3.4, -2.5, 90.0],
		[28, -1.59, 3.4, -6.5, 90.0], [basket, -1.5, 3.4, -5.2, -17.1], [book_pile, 0.42, 4.52, -9.52, 40.0], [book_pile, 0.42, 4.74, -9.52, 10.0],
		[15, 1.45, 3.4, -1.0, 0.0]
	])
	# Garden: patio set with barbecue and cooler, veg beds, potting corner by the shed, bins by the gate
	_put(fixed, [
		[50, -19.9, 0.85, -10.4, 0.0], [13, -19.9, 0.85, -9.4, 0.0], [flower_pot, -19.8, 0.3, -5.2, 0.0], [flower_pot, -18.4, 0.3, -5.2, 0.0],
		[gnome, -19.8, 0.3, -2.6, 0.0], [dining, -16.6, 0.0, 7.0, 90.0], [19, -17.7, 0.0, 7.0, 102.7], [19, -15.5, 0.0, 7.0, 261.2],
		[19, -16.6, 0.0, 5.72, 12.8], [19, -16.6, 0.0, 8.28, 194.8], [barbecue, -19.6, 0.0, 6.8, 90.0], [cooler, -19.6, 0.0, 5.55, -4.2],
		[bench, -13.1, 0.0, 5.5, 270.0], [flower_pot, -19.6, 0.35, 11.35, 0.0], [flower_pot, -16.7, 0.35, 11.35, 0.0], [gnome, -15.3, 0.35, 11.35, 20.0],
		[flower_pot, -14.0, 0.0, 10.5, 0.0], [gnome, -13.2, 0.0, 4.2, 0.0], [15, -13.0, 0.0, -2.5, 0.0], [15, -20.4, 0.0, 4.85, 0.0],
		[stump, -15.5, 0.0, -5.5, 0.0], [bird_bath, -14.5, 0.0, -2.4, 0.0], [wheelbarrow, -14.0, 0.0, 2.6, 20.0], [planter, -14.8, 0.0, -11.54, 0.0],
		[planter, -13.2, 0.0, -11.54, 0.0], [pot_plant, -15.2, 0.0, -10.6, -17.5], [pot_plant, -14.55, 0.0, -10.55, 19.3], [pot_plant, -13.75, 0.0, -10.62, -11.4],
		[sacks, -12.72, 0.0, -10.4, 91.5], [6, -20.45, 0.0, 2.0, -4.0], [recycle, -20.5, 0.0, 3.95, 7.5]
	])
	# Back garden: washing line, vegetable plot, sandpit, compost corner, benches on the house wall
	_put(fixed, [
		[basket, -3.45, 0.0, -15.3, -21.4], [basket, 3.45, 0.0, -15.4, -8.9], [basket, -2.9, 0.0, -12.4, 15.1], [bench, -6.0, 0.0, -10.53, 180.0],
		[flower_pot, -7.2, 0.0, -10.48, 0.0], [flower_pot, -4.8, 0.0, -10.48, 0.0], [bench, 6.0, 0.0, -10.53, 180.0], [flower_pot, 4.8, 0.0, -10.48, 0.0],
		[recycle, 7.25, 0.0, -10.54, -4.9], [planter, -10.4, 0.0, -15.6, 0.0], [planter, -8.6, 0.0, -15.6, 0.0], [planter, -6.8, 0.0, -15.6, 0.0],
		[pot_plant, -10.95, 0.0, -14.6, 7.9], [pot_plant, -10.25, 0.0, -14.6, 14.7], [pot_plant, -8.0, 0.0, -14.6, -13.2], [pot_plant, -6.3, 0.0, -14.6, 14.1],
		[gnome, -9.4, 0.0, -14.6, -29.9], [gnome, -7.25, 0.0, -14.6, -37.7], [gnome, -5.6, 0.0, -14.6, 35.4], [wheelbarrow, -4.6, 0.0, -15.4, 20.0],
		[sacks, -11.6, 0.0, -15.6, 84.2], [sacks, -11.6, 0.0, -14.85, 91.6], [bird_bath, -8.6, 0.0, -13.4, 0.0], [pail, 11.3, 0.05, -17.6, -10.7],
		[pail, 12.4, 0.05, -16.3, 19.3], [pail, 12.8, 0.05, -17.8, 12.6], [4, 9.6, 0.0, -16.0, 0.0], [4, 14.4, 0.0, -17.3, 0.0],
		[toy_chest, 9.4, 0.0, -18.0, 90.0], [tricycle, 14.6, 0.0, -16.2, 200.0], [scooter, 14.5, 0.0, -18.6, 160.0], [bench, 12.0, 0.0, -20.0, 0.0],
		[recycle, -20.0, 0.0, -13.0, 5.3], [recycle, -19.3, 0.0, -13.0, -1.3], [stump, -15.0, 0.0, -14.0, 0.0], [stump, -14.1, 0.0, -14.6, 0.0],
		[sacks, -16.2, 0.0, -13.2, 14.1], [wheelbarrow, -16.4, 0.0, -14.6, 160.0]
	])
	# East lawn: fire pit with stumps, bike rack, bench and bird bath, bin store by the drive
	_put(fixed, [
		[stump, 17.2, 0.0, -2.2, -14.8], [stump, 19.8, 0.0, -2.2, 7.5], [stump, 18.5, 0.0, -4.4, 35.4], [bench, 18.5, 0.0, -0.9, 180.0],
		[bike_rack, 14.6, 0.0, 3.0, 0.0], [bicycle, 14.2, 0.0, 4.2, 93.8], [bicycle, 15.05, 0.0, 4.2, 93.3], [scooter, 16.1, 0.0, 3.4, 80.0],
		[bench, 16.0, 0.0, 8.0, 90.0], [bird_bath, 16.2, 0.0, 10.0, 0.0], [pot_plant, 16.1, 0.0, 6.6, 1.4], [pot_plant, 16.6, 0.0, 6.65, 15.4],
		[6, 13.4, 0.0, 14.55, 4.9], [6, 14.1, 0.0, 14.55, -5.6], [recycle, 14.85, 0.0, 14.55, 5.8], [recycle, 15.55, 0.0, 14.55, -2.7],
		[recycle, 16.25, 0.0, 14.55, -0.9]
	])
	# Front garden: flower beds by the drive, bench between pots
	_put(fixed, [
		[planter, -10.5, 0.0, 20.3, 0.0], [planter, -8.6, 0.0, 20.3, 0.0], [pot_plant, -12.0, 0.0, 19.6, 5.0], [pot_plant, -7.3, 0.0, 19.55, 12.7],
		[pot_plant, -11.8, 0.0, 21.3, -17.6], [gnome, -10.9, 0.0, 21.4, 10.0], [gnome, -8.0, 0.0, 21.5, -20.0], [bench, 9.0, 0.0, 21.6, 180.0],
		[pot_plant, 7.85, 0.0, 21.7, 2.9], [pot_plant, 10.15, 0.0, 21.7, -1.6], [planter, 12.6, 0.0, 20.3, 0.0]
	])
	# Polish pass 1.15.0: the lawns held 0.5-0.7 props per 10 m2 (a laundry basket alone on the
	# grass). Ten activity zones against the fence, each a group of look-alikes with its anchor:
	# allotment, wood store, kids' corner, flower bed and patio on the east lawn; potting row,
	# camping gear and log store along the back fence; bins and gnomes, bikes and toys out front.
	var picnic_table := PropLibrary.id_of("Picnic Table")
	var picnic_basket := PropLibrary.id_of("Picnic Basket")
	var folding := PropLibrary.id_of("Folding Chair")
	var skateboard := PropLibrary.id_of("Skateboard")
	_put(fixed, [
		# east lawn: allotment in the far corner
		[planter, 20.6, 0.0, -22.39, 0.0], [planter, 22.0, 0.0, -22.39, 0.0], [planter, 20.6, 0.0, -20.9, 0.0], [planter, 22.0, 0.0, -20.9, 0.0],
		[pot_plant, 19.6, 0.0, -22.0, 12.0], [pot_plant, 22.45, 0.0, -21.65, -8.0], [pot_plant, 22.41, 0.0, -19.9, 21.0], [gnome, 20.9, 0.0, -21.65, -20.0],
		[sacks, 19.7, 0.0, -19.3, 85.0], [wheelbarrow, 21.9, 0.0, -18.9, 20.0],
		# east lawn: wood store and compost bins
		[stump, 22.3, 0.0, -12.8, 12.0], [stump, 21.4, 0.0, -12.8, -30.0], [stump, 22.3, 0.0, -11.9, 44.0], [6, 22.4, 0.0, -10.6, 3.0],
		[6, 22.4, 0.0, -9.9, -6.0], [sacks, 21.6, 0.0, -10.2, 80.0],
		# east lawn: kids' corner by the fire pit
		[4, 21.8, 0.0, -4.5, 0.0], [4, 21.0, 0.0, -3.4, 0.0], [toy_chest, 22.36, 0.0, -2.4, 270.0], [scooter, 22.25, 0.0, -0.9, 200.0],
		[tricycle, 21.7, 0.0, -5.6, 130.0], [skateboard, 22.47, 0.0, -5.3, 75.0],
		# east lawn: flower bed with gnomes
		[planter, 22.39, 0.0, 4.9, 90.0], [planter, 22.39, 0.0, 6.5, 90.0], [pot_plant, 21.5, 0.0, 4.4, 9.0], [pot_plant, 21.5, 0.0, 7.4, -14.0],
		[pot_plant, 21.5, 0.0, 5.9, 30.0], [gnome, 20.8, 0.0, 6.6, -30.0], [gnome, 20.9, 0.0, 5.1, 40.0],
		# east lawn: patio with a picnic table, a second barbecue and coolers
		[picnic_table, 21.0, 0.0, 15.0, 0.0], [picnic_basket, 20.7, 0.79, 15.1, 14.0], [cooler, 22.44, 0.0, 14.3, 90.0], [cooler, 22.4, 0.0, 15.3, 84.0],
		[barbecue, 21.3, 0.0, 12.7, 0.0], [folding, 19.6, 0.0, 14.4, 250.0], [folding, 19.5, 0.0, 15.5, 290.0], [picnic_basket, 22.33, 0.0, 16.4, 25.0],
		# back garden: potting row along the back fence
		[planter, -3.0, 0.0, -22.39, 0.0], [planter, -1.4, 0.0, -22.39, 0.0], [planter, 1.4, 0.0, -22.39, 0.0], [pot_plant, -3.4, 0.0, -21.6, 14.0],
		[pot_plant, -1.0, 0.0, -21.6, -9.0], [pot_plant, 2.0, 0.0, -21.6, 27.0], [sacks, 2.6, 0.0, -22.34, 85.0], [sacks, 3.25, 0.0, -22.34, 95.0],
		[wheelbarrow, -4.8, 0.0, -21.9, 160.0],
		# back garden: camping chairs, cooler and bags
		[folding, 14.6, 0.0, -22.38, 20.0], [folding, 15.6, 0.0, -22.41, -10.0], [folding, 16.6, 0.0, -22.36, -30.0], [cooler, 17.6, 0.0, -22.41, 5.0],
		[sports_bag, 14.2, 0.0, -21.7, 40.0], [sports_bag, 18.2, 0.0, -21.9, -25.0],
		# back garden: log store and water butts
		[stump, -22.3, 0.0, -22.3, 0.0], [stump, -21.4, 0.0, -22.3, 25.0], [stump, -22.3, 0.0, -21.4, -40.0], [2, -19.5, 0.0, -22.25, 8.0],
		[2, -18.6, 0.0, -22.27, -5.0], [6, -17.6, 0.0, -22.38, 4.0],
		# front garden: bins by the west gate and a gnome bed
		[recycle, -22.39, 0.0, 19.4, 90.0], [recycle, -22.37, 0.0, 20.1, 86.0], [6, -22.39, 0.0, 20.85, 92.0], [gnome, -20.2, 0.0, 22.11, 10.0],
		[gnome, -19.4, 0.0, 22.06, -25.0], [gnome, -18.6, 0.0, 22.05, 30.0], [pot_plant, -21.0, 0.0, 22.11, 4.0], [pot_plant, -17.9, 0.0, 22.08, -12.0],
		# front garden: bikes along the fence, toys and a pushchair
		[bicycle, 19.5, 0.0, 22.05, 0.0], [bicycle, 21.4, 0.0, 22.01, 3.0], [scooter, 17.6, 0.0, 21.94, 30.0], [tricycle, 22.31, 0.0, 20.6, 250.0],
		[skateboard, 19.8, 0.0, 21.2, 80.0], [stroller, 17.6, 0.0, 20.9, 15.0], [planter, 22.39, 0.0, 19.2, 90.0]
	])

	# Kitchen: tiled splashback, wall cabinets, cooker hood and a mug shelf.
	panels.append([Vector3(-9.7, 1.21, -9.78), Vector3(4.2, 0.58, 0.03), Color(0.55, 0.7, 0.67), "tile"])
	panels.append([Vector3(-11.78, 1.06, -8.6), Vector3(0.03, 0.28, 1.2), Color(0.55, 0.7, 0.67), "tile"])
	for ux: float in [-11.35, -10.55, -8.95, -8.15]:
		panels.append([Vector3(ux, 2.15, -9.6), Vector3(0.76, 0.64, 0.36), Color(0.55, 0.42, 0.3), "wood"])
		panels.append([Vector3(ux + 0.25, 2.0, -9.41), Vector3(0.16, 0.03, 0.03), Color(0.2, 0.2, 0.2), "metal"])
	panels.append([Vector3(-9.8, 1.9, -9.55), Vector3(0.8, 0.36, 0.5), Color(0.72, 0.73, 0.74), "metal"])
	panels.append([Vector3(-9.8, 2.5, -9.65), Vector3(0.3, 0.84, 0.3), Color(0.72, 0.73, 0.74), "metal"])
	# Pantry and linen cupboard: open shelf boards above the counter-height units.
	for sb: Array in [[-4.22, 1.45], [-4.22, 1.95]]:
		panels.append([Vector3(-6.35, float(sb[1]), float(sb[0])), Vector3(2.1, 0.04, 0.36), wood, "wood"])
	for sb2: float in [1.45, 1.95]:
		panels.append([Vector3(-7.22, sb2, -3.0), Vector3(0.36, 0.04, 1.8), wood, "wood"])
		panels.append([Vector3(-6.35, sb2 + 3.4, -4.22), Vector3(2.1, 0.04, 0.36), wood, "wood"])
		panels.append([Vector3(-6.35, sb2 + 3.4, -1.78), Vector3(2.1, 0.04, 0.36), wood, "wood"])
	# Living room fireplace (centred on the new living room's south wall).
	panels.append([Vector3(6.2, 2.1, 1.78), Vector3(2.4, 2.1, 0.04), Color(0.55, 0.35, 0.28)])
	panels.append([Vector3(6.2, 0.6, 1.385), Vector3(1.2, 0.64, 0.04), Color(0.09, 0.08, 0.07), "painted_metal"])
	panels.append([Vector3(6.2, 0.3, 1.375), Vector3(0.86, 0.3, 0.02), Color(1.0, 0.5, 0.15), "painted"])
	panels.append([Vector3(6.2, 0.16, 1.34), Vector3(0.72, 0.13, 0.14), Color(0.28, 0.18, 0.1), "wood"])
	panels.append([Vector3(6.3, 0.3, 1.335), Vector3(0.5, 0.12, 0.12), Color(0.32, 0.2, 0.11), "wood"])
	panels.append([Vector3(6.1, 0.32, 1.32), Vector3(0.55, 0.11, 0.11), Color(0.24, 0.15, 0.09), "wood"])
	for fp: float in [-0.78, 0.78]:
		panels.append([Vector3(6.2 + fp, 0.55, 1.36), Vector3(0.26, 1.15, 0.07), stone, "concrete"])
	panels.append([Vector3(6.2, 1.17, 1.36), Vector3(1.82, 0.2, 0.08), stone, "concrete"])
	panels.append([Vector3(6.2, 0.04, 1.12), Vector3(2.1, 0.1, 0.62), stone, "concrete"])
	panels.append([Vector3(6.2, 2.5, 1.75), Vector3(2.5, 1.0, 0.05), trim])
	panels.append([Vector3(6.2, 2.5, 1.72), Vector3(2.2, 0.75, 0.02), Color(0.85, 0.6, 0.35)])
	# Den: feature wall behind the TV and a floating shelf.
	panels.append([Vector3(8.4, 2.0, -9.77), Vector3(2.6, 2.1, 0.03), Color(0.22, 0.36, 0.36)])
	panels.append([Vector3(8.4, 1.62, -9.72), Vector3(1.4, 0.04, 0.25), wood])
	# Home cinema screen, nursery cot rails, upstairs walk-in shower.
	panels.append([Vector3(-8.38, 5.0, 4.0), Vector3(0.04, 1.9, 3.2), Color(0.1, 0.1, 0.11), "painted_metal"])
	for cp: Vector2 in [Vector2(-10.95, 6.15), Vector2(-9.75, 6.15), Vector2(-10.95, 6.75), Vector2(-9.75, 6.75)]:
		panels.append([Vector3(cp.x, 3.9, cp.y), Vector3(0.06, 1.0, 0.06), Color(0.95, 0.93, 0.88), "wood"])
	for cr2: float in [6.15, 6.75]:
		panels.append([Vector3(-10.35, 4.36, cr2), Vector3(1.2, 0.05, 0.05), Color(0.95, 0.93, 0.88), "wood"])
		for sl in range(9):
			panels.append([Vector3(-10.83 + float(sl) * 0.12, 4.13, cr2), Vector3(0.025, 0.46, 0.025), Color(0.95, 0.93, 0.88), "wood"])
	panels.append([Vector3(-9.9, 4.5, 5.25), Vector3(0.03, 2.2, 1.3), Color(0.74, 0.83, 0.84), "glass"])
	panels.append([Vector3(-9.25, 4.5, 4.6), Vector3(1.3, 2.2, 0.03), Color(0.74, 0.83, 0.84), "glass"])
	panels.append([Vector3(-8.65, 5.6, 5.5), Vector3(0.06, 0.06, 0.4), MapBuilder.METAL_SHELF, "metal"])
	panels.append([Vector3(-8.75, 5.5, 5.5), Vector3(0.22, 0.04, 0.22), MapBuilder.METAL_SHELF, "metal"])
	# Bathroom mirrors over the basins.
	for mr: Array in [[Vector3(-8.62, 1.75, 4.92), true], [Vector3(-11.78, 5.15, 2.6), true],
			[Vector3(-6.3, 1.75, -1.38), false], [Vector3(-6.3, 5.15, -1.38), false]]:
		var mp: Vector3 = mr[0]
		var msz := Vector3(0.03, 0.8, 0.6) if bool(mr[1]) else Vector3(0.6, 0.8, 0.03)
		panels.append([mp, msz + Vector3(0.0, 0.1, 0.0) + (Vector3(0, 0, 0.1) if bool(mr[1]) else Vector3(0.1, 0, 0)), trim, "wood"])
		panels.append([mp + (Vector3(0.012 if mp.x < -10.0 else -0.012, 0, 0) if bool(mr[1]) else Vector3(0, 0, 0.012)), msz, Color(0.72, 0.86, 0.92), "mirror",
			Vector3(1.0 if mp.x < -10.0 else -1.0, 0, 0) if bool(mr[1]) else Vector3(0, 0, 1)])
	# Washing line between two posts behind the house, a few things pegged out.
	for wp: float in [-3.0, 3.0]:
		panels.append([Vector3(wp, 1.1, -14.5), Vector3(0.08, 2.2, 0.08), Color(0.6, 0.6, 0.62), "metal"])
	panels.append([Vector3(0, 2.1, -14.5), Vector3(6.0, 0.02, 0.02), Color(0.85, 0.85, 0.85), "painted"])
	for cl: Array in [[-2.1, Color(0.85, 0.85, 0.8), 0.55], [-1.3, Color(0.4, 0.55, 0.75), 0.7], [-0.4, Color(0.8, 0.4, 0.35), 0.5],
			[0.5, Color(0.9, 0.85, 0.55), 0.6], [1.4, Color(0.55, 0.7, 0.6), 0.75], [2.2, Color(0.85, 0.85, 0.8), 0.5]]:
		panels.append([Vector3(float(cl[0]), 2.08 - float(cl[2]) * 0.5, -14.5), Vector3(0.55, float(cl[2]), 0.02), cl[1], "washing"])
	# Fire pit stones and logs on the east lawn.
	for fs in range(8):
		var fa := float(fs) * TAU / 8.0
		panels.append([Vector3(18.5 + cos(fa) * 0.55, 0.36, -3.0 + sin(fa) * 0.55), Vector3(0.22, 0.14, 0.22), stone, "concrete"])
	panels.append([Vector3(18.5, 0.36, -3.0), Vector3(0.7, 0.1, 0.12), Color(0.3, 0.2, 0.12), "wood"])
	panels.append([Vector3(18.5, 0.38, -3.0), Vector3(0.12, 0.1, 0.7), Color(0.26, 0.17, 0.1), "wood"])

	# Bathroom tiling (to 1.2 m) in every bathroom, WC and en-suite, both floors.
	panels.append([Vector3(-11.325, 0.6, 2.118), Vector3(0.95, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.875, 0.6, 2.118), Vector3(0.55, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-10.2, 0.6, 5.882), Vector3(3.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-11.782, 0.6, 4.0), Vector3(0.03, 1.2, 3.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.618, 0.6, 4.825), Vector3(0.03, 1.2, 2.15), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 0.6, -1.382), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 0.6, 1.882), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-7.382, 0.6, 0.25), Vector3(0.03, 1.2, 3.3), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 0.6, -1.0), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 0.6, 1.5), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 0.6, 7.118), Vector3(2.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 0.6, 9.782), Vector3(2.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 0.6, 7.325), Vector3(0.03, 1.2, 0.45), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 0.6, 9.525), Vector3(0.03, 1.2, 0.55), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(11.782, 0.6, 8.45), Vector3(0.03, 1.2, 2.7), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-11.325, 4.0, 2.118), Vector3(0.95, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.875, 4.0, 2.118), Vector3(0.55, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-10.2, 4.0, 5.882), Vector3(3.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-11.782, 3.77, 4.0), Vector3(0.03, 0.74, 3.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.618, 4.0, 4.0), Vector3(0.03, 1.2, 3.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 4.0, -1.382), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 4.0, 1.882), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-7.382, 4.0, 0.25), Vector3(0.03, 1.2, 3.3), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 4.0, -1.0), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 4.0, 1.5), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 4.0, 7.118), Vector3(2.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 3.77, 9.782), Vector3(2.2, 0.74, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 4.0, 7.325), Vector3(0.03, 1.2, 0.45), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 4.0, 9.525), Vector3(0.03, 1.2, 0.55), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(11.782, 4.0, 8.45), Vector3(0.03, 1.2, 2.7), Color(0.8, 0.87, 0.87), "tile"])

	# Sandpit edging on the back lawn.
	blocks.append({"r": Vector4(12.0, -18.5, 3.0, 0.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	blocks.append({"r": Vector4(12.0, -15.5, 3.0, 0.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	blocks.append({"r": Vector4(10.5, -17.0, 0.2, 3.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	blocks.append({"r": Vector4(13.5, -17.0, 0.2, 3.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	marks.append([Rect2(10.6, -18.4, 2.8, 2.8), Color(0.86, 0.78, 0.56), 0.036, "concrete"]) # sand
	marks.append([Rect2(5.4, 0.75, 1.6, 0.65), Color(0.36, 0.34, 0.32), 0.036, "tile"]) # hearth
	marks.append([Rect2(-9.9, 4.6, 1.3, 1.3), stone, 3.434, "tile"]) # shower tray
	marks.append([Rect2(-9.3, -9.15, 1.6, 0.6), Color(0.55, 0.28, 0.24), 0.036, "carpet"]) # kitchen mat
	marks.append([Rect2(-1.1, -11.3, 2.2, 1.1), stone, 0.04, "concrete"]) # back step
	marks.append([Rect2(-0.6, -9.75, 1.2, 0.5), Color(0.45, 0.3, 0.22), 0.036, "carpet"]) # door mat

	# --- floor overlays: checker tiles, hall runners, garden stone, garage parking
	marks.append([Rect2(0.05, -9.2, 1.5, 18.4), Color(0.46, 0.16, 0.18), 0.034, "carpet"]) # ground runner
	marks.append([Rect2(-0.03, -9.2, 0.08, 18.4), Color(0.78, 0.64, 0.34), 0.034, "fabric"])
	marks.append([Rect2(1.55, -9.2, 0.08, 18.4), Color(0.78, 0.64, 0.34), 0.034, "fabric"])
	marks.append([Rect2(0.05, -9.2, 1.5, 10.0), Color(0.46, 0.16, 0.18), 3.434, "carpet"]) # landing
	marks.append([Rect2(0.05, 1.2, 1.5, 7.4), Color(0.46, 0.16, 0.18), 3.434, "carpet"]) # catwalk
	marks.append([Rect2(-0.03, -9.2, 0.08, 10.0), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(1.55, -9.2, 0.08, 10.0), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(-0.03, 1.2, 0.08, 7.4), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(1.55, 1.2, 0.08, 7.4), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(-1.0, 8.9, 2.0, 1.0), Color(0.3, 0.3, 0.32), 0.036, "fabric"]) # hall doormat
	marks.append([Rect2(-21, -0.8, 9.0, 1.6), stone, 0.036, "concrete"]) # gate-to-house path
	marks.append([Rect2(-17.2, 0.8, 1.6, 3.4), stone, 0.036, "concrete"]) # path to the patio
	marks.append([Rect2(-18.9, 4.2, 6.2, 5.4), stone, 0.036, "concrete"]) # patio
	marks.append([Rect2(-20.3, -8.0, 1.0, 6.4), stone, 0.036, "concrete"]) # path to the shed
	marks.append([Rect2(3.0, 10.9, 0.12, 5.6), Color(0.9, 0.75, 0.25), 0.034, "painted_metal"])
	marks.append([Rect2(6.0, 10.9, 0.12, 5.6), Color(0.9, 0.75, 0.25), 0.034, "painted_metal"])
	marks.append([Rect2(3.35, 11.3, 2.3, 4.8), Color(0.24, 0.24, 0.23), 0.034, "asphalt"]) # oil stain
	marks.append([Rect2(-20.42, -11.32, 4.24, 3.14), Color(0.4, 0.4, 0.42), 0.036, "wood"]) # shed floor

	# --- wall panels: hall art and coat hooks, garage pegboard and door, shed shelf, porch light
	panels.append([Vector3(1.78, 1.9, -7.0), Vector3(0.04, 0.8, 1.1), trim])
	panels.append([Vector3(1.76, 1.9, -7.0), Vector3(0.02, 0.6, 0.9), Color(0.55, 0.68, 0.78)])
	panels.append([Vector3(1.78, 1.9, 0.5), Vector3(0.04, 0.8, 1.1), trim])
	panels.append([Vector3(1.76, 1.9, 0.5), Vector3(0.02, 0.6, 0.9), Color(0.78, 0.6, 0.4)])
	panels.append([Vector3(1.76, 1.7, 8.75), Vector3(0.06, 0.06, 1.2), MapBuilder.METAL_SHELF])
	for cz: float in [8.3, 8.65, 9.0, 9.35]:
		panels.append([Vector3(1.72, 1.78, cz), Vector3(0.06, 0.08, 0.06), MapBuilder.METAL_SHELF])
	panels.append([Vector3(1.7, 1.35, 8.5), Vector3(0.16, 0.85, 0.35), Color(0.35, 0.42, 0.55)])
	panels.append([Vector3(1.7, 1.35, 8.95), Vector3(0.16, 0.85, 0.35), Color(0.6, 0.45, 0.28)])
	panels.append([Vector3(1.78, 4.9, -5.0), Vector3(0.04, 0.9, 1.2), trim])
	panels.append([Vector3(1.76, 4.9, -5.0), Vector3(0.02, 0.7, 0.95), Color(0.72, 0.86, 0.92)])
	panels.append([Vector3(-7.2, 0.93, 10.99), Vector3(1.2, 0.08, 0.04), wood_dark])
	panels.append([Vector3(7.4, 1.08, 13.1), Vector3(0.6, 0.08, 0.04), wood_dark])
	panels.append([Vector3(0, 2.9, 16.9), Vector3(6.0, 0.55, 0.04), Color(0.5, 0.52, 0.54)])
	for sy: float in [2.68, 2.82, 2.96, 3.1]:
		panels.append([Vector3(0, sy, 16.87), Vector3(6.0, 0.05, 0.03), Color(0.38, 0.4, 0.42)])
	panels.append([Vector3(-20.4, 1.6, -9.75), Vector3(0.03, 0.8, 2.2), wood_dark])
	panels.append([Vector3(-20.23, 1.43, -9.75), Vector3(0.36, 0.04, 2.2), wood_dark, "wood"])
	panels.append([Vector3(0.7, 3.02, 9.3), Vector3(0.36, 0.1, 0.36), Color(0.95, 0.85, 0.6)])

	# Roof fascia, chimney and garage/shed trim.
	panels.append([Vector3(0, 6.78, -10.6), Vector3(25.4, 0.24, 0.14), trim])
	panels.append([Vector3(0, 6.78, 10.6), Vector3(25.4, 0.24, 0.14), trim])
	panels.append([Vector3(-12.6, 6.78, 0), Vector3(0.14, 0.24, 21.2), trim])
	panels.append([Vector3(12.6, 6.78, 0), Vector3(0.14, 0.24, 21.2), trim])
	panels.append([Vector3(9.8, 7.5, -7.0), Vector3(1.2, 1.7, 1.2), Color(0.5, 0.3, 0.24)])
	panels.append([Vector3(9.8, 8.4, -7.0), Vector3(1.4, 0.12, 1.4), trim])
	for rz: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		panels.append([Vector3(0, 6.88, rz), Vector3(25.0, 0.04, 0.12), Color(0.48, 0.46, 0.43)])
	panels.append([Vector3(0, 3.55, 17.3), Vector3(16.7, 0.18, 0.12), trim])
	panels.append([Vector3(-8.3, 3.55, 13.78), Vector3(0.12, 0.18, 7.04), trim])
	panels.append([Vector3(8.3, 3.55, 13.78), Vector3(0.12, 0.18, 7.04), trim])
	panels.append([Vector3(-18.3, 2.62, -11.55), Vector3(4.9, 0.14, 0.1), trim])
	panels.append([Vector3(-18.3, 2.62, -7.95), Vector3(4.9, 0.14, 0.1), trim])
	panels.append([Vector3(-20.7, 2.62, -9.75), Vector3(0.1, 0.14, 3.7), trim])
	panels.append([Vector3(-15.9, 2.62, -9.75), Vector3(0.1, 0.14, 3.7), trim])

	# Open door leaves (visual only): back door and garden doors.
	for ls: float in [-1.0, 1.0]: # back door: two glazed leaves folded into the hall
		panels.append([Vector3(ls * 0.9, 1.12, -9.33), Vector3(0.05, 2.2, 0.76), Color(0.2, 0.34, 0.3), "wood"])
		panels.append([Vector3(ls * 0.9, 1.6, -9.33), Vector3(0.07, 0.85, 0.5), Color(0.74, 0.83, 0.84), "glass"])
		panels.append([Vector3(ls * 0.86, 1.05, -9.03), Vector3(0.05, 0.04, 0.12), MapBuilder.METAL_SHELF, "metal"])
	panels.append([Vector3(-11.32, 1.13, 0.96), Vector3(0.95, 2.25, 0.06), wood])
	panels.append([Vector3(-11.32, 1.13, -0.96), Vector3(0.95, 2.25, 0.06), wood])
	var bushes: Array = []
	# Garden-door lantern and a climbing plant on the long west wall.
	panels.append([Vector3(-12.26, 2.55, 2.65), Vector3(0.2, 0.42, 0.26), Color(0.12, 0.12, 0.13)])
	panels.append([Vector3(-12.36, 2.55, 2.65), Vector3(0.08, 0.28, 0.16), Color(1.0, 0.85, 0.55)])
	# (leafy clumps since 1.21.0: the old green squares also hung over the bathroom window)
	for iv: Array in [[0.72, 3.25, 0.26], [0.72, 3.65, 0.24], [1.05, 2.95, 0.24], [1.4, 2.8, 0.22], [1.75, 2.95, 0.22], [2.75, 2.95, 0.22], [3.0, 2.6, 0.24]]:
		bushes.append([Vector3(-12.25, float(iv[0]), float(iv[1])), float(iv[2])])
	panels.append([Vector3(-12.24, 0.55, 3.45), Vector3(0.3, 0.4, 0.8), wood_dark])

	# (The windows' curtains are cloth on rails now: MapDetail._curtains.)
	# Interior door trim: jamb posts, heads, the floor band and the upper infill.
	for zc: float in [-3.0, 7.0]:
		for xw: float in [-2.0, 2.0]:
			if xw < 0.0 and zc > 0.0:
				continue # solid wall beside the stairs
			for s: float in [-1.0, 1.0]:
				panels.append([Vector3(xw, 1.45, zc + s * 1.1), Vector3(0.46, 2.9, 0.16), trim, "wood"])
				panels.append([Vector3(xw, 4.5, zc + s * 1.1), Vector3(0.46, 2.2, 0.16), trim, "wood"])
			panels.append([Vector3(xw, 2.95, zc), Vector3(0.46, 0.16, 2.36), trim, "wood"])
			panels.append([Vector3(xw, 3.15, zc), Vector3(0.46, 0.42, 2.24), Color(0.85, 0.82, 0.75)])
			panels.append([Vector3(xw, 5.72, zc), Vector3(0.46, 0.16, 2.36), trim, "wood"])
			panels.append([Vector3(xw, 6.2, zc), Vector3(0.46, 0.8, 2.24), wall])

	# Garden gate in the front fence where the walk meets it (visual: the fence collision stays).
	for gx: float in [-1.08, 1.08]:
		panels.append([Vector3(gx, 1.02, 23.74), Vector3(0.13, 2.04, 0.12), Color(0.36, 0.25, 0.16), "wood"])
		panels.append([Vector3(gx, 2.07, 23.74), Vector3(0.18, 0.05, 0.16), Color(0.3, 0.21, 0.13), "wood"])
	for gy: float in [0.4, 1.0, 1.6]:
		panels.append([Vector3(0, gy, 23.76), Vector3(2.03, 0.1, 0.05), Color(0.42, 0.29, 0.18), "wood"])
	panels.append([Vector3(0.82, 1.05, 23.72), Vector3(0.12, 0.05, 0.04), Color(0.2, 0.2, 0.2), "metal"]) # latch
	panels.append([Vector3(0, 1.0, 23.775), Vector3(0.03, 1.8, 0.02), Color(0.12, 0.09, 0.06)]) # gap between the leaves


	# Stair safety rails: the catwalk edge and the balcony above the front door.
	var railings := [
		[Vector3(-0.2, 3.4, 1.0), Vector3(-0.2, 3.4, 9.0), wood],
		[Vector3(-1.8, 3.4, 9.0), Vector3(-0.3, 3.4, 9.0), wood],
	]


	# --- painted ceilings under the upper floor and the roof (the slabs alone read as
	# dark wood from below). Each room gets a soft colour match to its walls/furniture.
	for cr: Array in [
			[Rect2(-11.8, -9.8, 5.2, 5.2), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(-6.4, -9.8, 4.2, 5.2), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(-11.8, -4.4, 4.2, 6.3), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(-7.4, -4.4, 2.8, 2.8), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(-7.4, -1.4, 2.8, 3.3), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(-4.4, -4.4, 2.2, 6.3), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(-11.8, 2.1, 3.2, 3.8), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(-8.4, 2.1, 6.2, 3.8), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(-11.8, 6.1, 5.2, 3.7), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(-6.4, 6.1, 4.2, 3.7), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(2.2, -9.8, 4.2, 5.2), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(6.6, -9.8, 5.2, 5.2), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(2.2, -4.4, 6.7, 6.3), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(9.1, -4.4, 2.7, 6.3), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(2.2, 2.1, 4.7, 3.3), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(2.2, 5.6, 4.7, 4.2), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(7.1, 2.1, 4.7, 4.8), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(7.1, 7.1, 2.3, 2.7), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(9.6, 7.1, 2.2, 2.7), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(-11.8, -9.8, 5.2, 5.2), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(-6.4, -9.8, 4.2, 5.2), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(-11.8, -4.4, 4.2, 6.3), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(-7.4, -4.4, 2.8, 2.8), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(-7.4, -1.4, 2.8, 3.3), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(-4.4, -4.4, 2.2, 6.3), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(-11.8, 2.1, 3.2, 3.8), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(-8.4, 2.1, 6.2, 3.8), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(-11.8, 6.1, 5.2, 3.7), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(-6.4, 6.1, 4.2, 3.7), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(2.2, -9.8, 4.2, 5.2), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(6.6, -9.8, 5.2, 5.2), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(2.2, -4.4, 6.7, 6.3), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(9.1, -4.4, 2.7, 6.3), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(2.2, 2.1, 4.7, 3.3), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(2.2, 5.6, 4.7, 4.2), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(9.6, 7.1, 2.2, 2.7), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(7.1, 2.1, 4.7, 4.8), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(7.1, 7.1, 2.3, 2.7), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(-1.8, -9.6, 3.6, 10.3), 3.075, Color(0.95, 0.92, 0.85)], # hall north
			[Rect2(-0.15, 0.7, 1.95, 9.1), 3.075, Color(0.95, 0.92, 0.85)], # hall by the stair
			[Rect2(-7.8, 10.2, 15.6, 6.6), 3.245, Color(0.83, 0.85, 0.85)], # garage
			[Rect2(-1.8, -9.6, 3.6, 19.4), 6.565, Color(0.95, 0.92, 0.85)]]: # landing
		var r: Rect2 = cr[0]
		panels.append([Vector3(r.get_center().x, float(cr[1]), r.get_center().y),
			Vector3(r.size.x, 0.03, r.size.y), cr[2], "plaster"])
	# Crown moulding at the ceiling lines, and the upper-floor version.
	for cr: Array in [
			[Rect2(-11.8, -9.8, 5.2, 5.2), 3.02], [Rect2(-6.4, -9.8, 4.2, 5.2), 3.02], [Rect2(-11.8, -4.4, 4.2, 6.3), 3.02],
			[Rect2(-7.4, -4.4, 2.8, 2.8), 3.02], [Rect2(-7.4, -1.4, 2.8, 3.3), 3.02], [Rect2(-4.4, -4.4, 2.2, 6.3), 3.02],
			[Rect2(-11.8, 2.1, 3.2, 3.8), 3.02], [Rect2(-8.4, 2.1, 6.2, 3.8), 3.02], [Rect2(-11.8, 6.1, 5.2, 3.7), 3.02],
			[Rect2(-6.4, 6.1, 4.2, 3.7), 3.02], [Rect2(2.2, -9.8, 4.2, 5.2), 3.02], [Rect2(6.6, -9.8, 5.2, 5.2), 3.02],
			[Rect2(2.2, -4.4, 6.7, 6.3), 3.02], [Rect2(9.1, -4.4, 2.7, 6.3), 3.02], [Rect2(2.2, 2.1, 4.7, 3.3), 3.02],
			[Rect2(2.2, 5.6, 4.7, 4.2), 3.02], [Rect2(7.1, 2.1, 4.7, 4.8), 3.02], [Rect2(7.1, 7.1, 2.3, 2.7), 3.02],
			[Rect2(9.6, 7.1, 2.2, 2.7), 3.02], [Rect2(-11.8, -9.8, 5.2, 5.2), 6.5], [Rect2(-6.4, -9.8, 4.2, 5.2), 6.5],
			[Rect2(-11.8, -4.4, 4.2, 6.3), 6.5], [Rect2(-7.4, -4.4, 2.8, 2.8), 6.5], [Rect2(-7.4, -1.4, 2.8, 3.3), 6.5],
			[Rect2(-4.4, -4.4, 2.2, 6.3), 6.5], [Rect2(-11.8, 2.1, 3.2, 3.8), 6.5], [Rect2(-8.4, 2.1, 6.2, 3.8), 6.5],
			[Rect2(-11.8, 6.1, 5.2, 3.7), 6.5], [Rect2(-6.4, 6.1, 4.2, 3.7), 6.5], [Rect2(2.2, -9.8, 4.2, 5.2), 6.5],
			[Rect2(6.6, -9.8, 5.2, 5.2), 6.5], [Rect2(2.2, -4.4, 6.7, 6.3), 6.5], [Rect2(9.1, -4.4, 2.7, 6.3), 6.5],
			[Rect2(2.2, 2.1, 4.7, 3.3), 6.5], [Rect2(2.2, 5.6, 4.7, 4.2), 6.5], [Rect2(9.6, 7.1, 2.2, 2.7), 6.5],
			[Rect2(7.1, 2.1, 4.7, 4.8), 6.5], [Rect2(7.1, 7.1, 2.3, 2.7), 6.5], [Rect2(-1.8, -9.6, 3.6, 19.4), 3.02],
			[Rect2(-7.8, 10.2, 15.6, 6.6), 3.19], [Rect2(-1.8, -9.6, 3.6, 19.4), 6.5]]:
		var r: Rect2 = cr[0]
		var cy: float = float(cr[1])
		panels.append([Vector3(r.get_center().x, cy, r.position.y), Vector3(r.size.x, 0.11, 0.06), trim, "wood"])
		panels.append([Vector3(r.get_center().x, cy, r.end.y), Vector3(r.size.x, 0.11, 0.06), trim, "wood"])
		panels.append([Vector3(r.position.x, cy, r.get_center().y), Vector3(0.06, 0.11, r.size.y), trim, "wood"])
		panels.append([Vector3(r.end.x, cy, r.get_center().y), Vector3(0.06, 0.11, r.size.y), trim, "wood"])
	# Ceiling beams: a country-house touch in the living rooms, exposed joists in the garage.
	for bm: Array in [
			[Vector3(5.55, 2.97, -2.4), Vector3(6.6, 0.14, 0.2)], # living
			[Vector3(5.55, 2.97, -0.2), Vector3(6.6, 0.14, 0.2)],
			[Vector3(-9.2, 2.97, -7.2), Vector3(5.1, 0.14, 0.2)], # kitchen
			[Vector3(9.2, 2.97, -7.2), Vector3(5.1, 0.14, 0.2)], # den
			[Vector3(5.55, 6.46, -2.4), Vector3(6.6, 0.14, 0.2)], # family room
			[Vector3(5.55, 6.46, -0.2), Vector3(6.6, 0.14, 0.2)],
			[Vector3(-9.2, 6.46, -7.2), Vector3(5.1, 0.14, 0.2)], # study
			[Vector3(0, 3.17, 11.6), Vector3(15.5, 0.16, 0.2)], # garage joists
			[Vector3(0, 3.17, 13.5), Vector3(15.5, 0.16, 0.2)],
			[Vector3(0, 3.17, 15.4), Vector3(15.5, 0.16, 0.2)]]:
		panels.append([bm[0], bm[1], wood_dark, "wood"])

	# --- outdoors: ground beyond the boundary, front garden, side/back lawns, neighbours
	panels.append([Vector3(0, -0.08, 0), Vector3(170, 0.1, 170), Color(0.32, 0.48, 0.28), "grass"])
	# A soft far tree line keeps the horizon from ending in a hard green edge.
	for hz: Array in [[Vector3(0, 1.6, -62), Vector3(158, 3.2, 4.0)],
			[Vector3(0, 1.6, 62), Vector3(158, 3.2, 4.0)],
			[Vector3(-62, 1.6, 0), Vector3(4.0, 3.2, 120.0)],
			[Vector3(62, 1.6, 0), Vector3(4.0, 3.2, 120.0)]]:
		panels.append([hz[0], hz[1], Color(0.2, 0.35, 0.19), "grass"])
	panels.append([Vector3(0, 0.0, 27.6), Vector3(130, 0.06, 2.2), Color(0.62, 0.6, 0.56), "concrete"])
	panels.append([Vector3(0, 0.01, 31.3), Vector3(130, 0.06, 5.6), Color(0.32, 0.32, 0.32), "asphalt"])
	panels.append([Vector3(0, 0.0, 34.8), Vector3(130, 0.06, 2.0), Color(0.62, 0.6, 0.56), "concrete"])
	for i in range(-22, 23):
		panels.append([Vector3(float(i) * 3.0, 0.035, 31.3), Vector3(1.6, 0.02, 0.12),
			Color(0.86, 0.78, 0.34), "painted_metal"])
	# Boundary hedges hide the tall map wall and frame the property.
	for hb: Vector4 in [Vector4(-23.28, 0, 0.96, 47.5), Vector4(23.28, 0, 0.96, 47.5),
			Vector4(0, -23.28, 46.0, 0.96), Vector4(-14.1, 23.28, 18.2, 0.96),
			Vector4(14.1, 23.28, 18.2, 0.96)]:
		blocks.append({"r": hb, "h": 1.3, "color": Color(0.18, 0.34, 0.17), "mat": "grass"})
	# Front picket fence (two rails) with a driveway gate gap.
	for seg: Array in [[-23.2, -5.2], [5.2, 23.2]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var n := int(round((b - a) / 1.7))
		for i in range(n + 1):
			var px := a + (b - a) * float(i) / float(n)
			panels.append([Vector3(px, 0.55, 22.5), Vector3(0.12, 1.1, 0.12), Color(0.4, 0.3, 0.2), "wood"])
		panels.append([Vector3((a + b) * 0.5, 0.86, 22.5), Vector3(b - a, 0.08, 0.06), Color(0.46, 0.35, 0.23), "wood"])
		panels.append([Vector3((a + b) * 0.5, 0.44, 22.5), Vector3(b - a, 0.08, 0.06), Color(0.46, 0.35, 0.23), "wood"])
	panels.append([Vector3(-4.75, 0.66, 22.5), Vector3(0.18, 1.32, 0.18), Color(0.42, 0.32, 0.21), "wood"]) # gate post
	panels.append([Vector3(-4.75, 1.34, 22.5), Vector3(0.25, 0.05, 0.25), Color(0.36, 0.27, 0.18), "wood"]) # and its cap
	panels.append([Vector3(4.75, 0.66, 22.5), Vector3(0.18, 1.32, 0.18), Color(0.42, 0.32, 0.21), "wood"]) # gate post
	panels.append([Vector3(4.75, 1.34, 22.5), Vector3(0.25, 0.05, 0.25), Color(0.36, 0.27, 0.18), "wood"]) # and its cap
	# Mailbox and two garden lamp posts by the drive.
	panels.append([Vector3(5.35, 0.8, 22.1), Vector3(0.3, 1.6, 0.6), Color(0.22, 0.34, 0.46), "look:mailbox", 180.0])
	for lp: Array in [[Vector3(5.8, 0, 20.8), 2.65], [Vector3(-6.2, 0, 20.8), 2.65],
			[Vector3(-18.0, 0, 1.5), 2.4], [Vector3(-18.0, 0, -5.0), 2.4],
			[Vector3(-14.0, 0, 10.0), 2.4], [Vector3(20.0, 0, 12.0), 2.4],
			[Vector3(-8.0, 0, -18.0), 2.4]]:
		var lp_pos: Vector3 = lp[0]
		var lp_h: float = float(lp[1])
		panels.append([lp_pos + Vector3(0, lp_h * 0.5, 0), Vector3(0.1, lp_h, 0.1), Color(0.13, 0.15, 0.15), "look:lamp"])
	# Garden tap and hose by the garden door.
	panels.append([Vector3(-12.19, 0.85, 2.35), Vector3(0.12, 0.12, 0.12), MapBuilder.METAL_SHELF, "metal"])
	panels.append([Vector3(-12.12, 0.45, 2.35), Vector3(0.32, 0.32, 0.32), Color(0.2, 0.38, 0.28), "painted_metal"])
	# Trees: inside the property, then a soft tree line beyond the hedge.
	for tr: Array in [
			[Vector3(15.0, 0, 20.0), 7.0], [Vector3(-16.0, 0, 19.0), 6.5],
			[Vector3(20.0, 0, 10.0), 7.5], [Vector3(20.0, 0, 2.0), 6.5],
			[Vector3(20.0, 0, -7.0), 8.0], [Vector3(18.0, 0, -16.0), 7.0],
			[Vector3(-18.0, 0, -16.0), 8.0], [Vector3(-6.0, 0, -19.0), 7.0],
			[Vector3(8.0, 0, -19.0), 8.0], [Vector3(-22.6, 0, 0.0), 7.5],
			[Vector3(-22.4, 0, 8.0), 6.5], [Vector3(-22.7, 0, -8.0), 7.0],
			[Vector3(30.0, 0, 20.0), 8.0], [Vector3(-32.0, 0, 14.0), 9.0],
			[Vector3(34.0, 0, -8.0), 8.0], [Vector3(-34.0, 0, -18.0), 9.0],
			[Vector3(30.0, 0, -26.0), 8.0], [Vector3(-28.0, 0, -32.0), 9.0],
			[Vector3(0.0, 0, -36.0), 8.0], [Vector3(-27.0, 0, -34.0), 7.5],
			[Vector3(8.0, 0, 36.0), 7.5], [Vector3(-8.0, 0, 37.0), 8.0]]:
		trees.append([tr[0], float(tr[1])])
	# Neighbour houses beyond the boundary (visual only; the play area wall hides their base).
	var glass_col := Color(0.16, 0.2, 0.24)
	for nh: Array in [
			[Vector3(-21.0, 0, 41.0), Color(0.78, 0.7, 0.58), Color(0.32, 0.22, 0.2), "s", Color(0.7, 0.4, 0.3)],
			[Vector3(0.0, 0, 42.0), Color(0.72, 0.74, 0.7), Color(0.24, 0.24, 0.26), "s", Color(0.3, 0.42, 0.55)],
			[Vector3(19.0, 0, 41.0), Color(0.76, 0.66, 0.56), Color(0.28, 0.2, 0.18), "s", Color(0.5, 0.35, 0.25)],
			[Vector3(-12.0, 0, -38.0), Color(0.74, 0.72, 0.64), Color(0.3, 0.22, 0.2), "n", Color(0.4, 0.5, 0.4)],
			[Vector3(12.0, 0, -38.0), Color(0.7, 0.68, 0.6), Color(0.24, 0.24, 0.26), "n", Color(0.55, 0.4, 0.3)],
			[Vector3(38.0, 0, 6.0), Color(0.74, 0.7, 0.62), Color(0.3, 0.22, 0.2), "e", Color(0.55, 0.45, 0.3)],
			[Vector3(-38.0, 0, -6.0), Color(0.72, 0.72, 0.66), Color(0.24, 0.24, 0.26), "w", Color(0.35, 0.45, 0.55)]]:
		var nb: Vector3 = nh[0]
		var nb_wall: Color = nh[1]
		var nb_roof: Color = nh[2]
		var facing: String = nh[3]
		var nb_door: Color = nh[4]
		panels.append([nb + Vector3(0, 2.4, 0), Vector3(10.0, 4.8, 7.0), nb_wall, "plaster"])
		panels.append([nb + Vector3(0, 4.9, 0), Vector3(11.0, 0.3, 8.0), nb_roof, "painted_metal"])
		panels.append([nb + Vector3(0, 5.24, 0), Vector3(8.4, 0.3, 6.0), nb_roof, "painted_metal"])
		panels.append([nb + Vector3(0, 5.58, 0), Vector3(5.4, 0.3, 4.0), nb_roof, "painted_metal"])
		panels.append([nb + Vector3(2.9, 6.1, 0), Vector3(0.9, 1.5, 0.9), Color(0.5, 0.32, 0.26), "painted_metal"])
		var face: Vector3
		var lateral: Vector3
		var win_size: Vector3
		var door_size: Vector3
		match facing:
			"s":
				face = nb + Vector3(0, 0, -3.54)
				lateral = Vector3(1, 0, 0)
				win_size = Vector3(1.35, 1.25, 0.08)
				door_size = Vector3(1.05, 2.25, 0.1)
			"n":
				face = nb + Vector3(0, 0, 3.54)
				lateral = Vector3(1, 0, 0)
				win_size = Vector3(1.35, 1.25, 0.08)
				door_size = Vector3(1.05, 2.25, 0.1)
			"e":
				face = nb + Vector3(-5.04, 0, 0)
				lateral = Vector3(0, 0, 1)
				win_size = Vector3(0.08, 1.25, 1.35)
				door_size = Vector3(0.1, 2.25, 1.05)
			_:
				face = nb + Vector3(5.04, 0, 0)
				lateral = Vector3(0, 0, 1)
				win_size = Vector3(0.08, 1.25, 1.35)
				door_size = Vector3(0.1, 2.25, 1.05)
		for wx: float in [-2.8, 2.8]:
			panels.append([face + lateral * wx + Vector3(0, 2.55, 0), win_size, glass_col, "glass"])
		panels.append([face + Vector3(0, 1.15, 0), door_size, nb_door, "wood"])
		panels.append([face + Vector3(0, 2.35, 0), Vector3(absf(lateral.x) * 1.3 + 0.12, 0.12, absf(lateral.z) * 1.3 + 0.12),
			Color(0.9, 0.88, 0.8), "painted_metal"])
	# A neighbour car on a distant drive and a street lamp by the road.
	dressing.append([93, Vector3(-14.5, 0.02, 36.2), 90])
	panels.append([Vector3(10.0, 2.6, 29.3), Vector3(0.16, 5.2, 0.16), Color(0.2, 0.21, 0.22), "metal"])
	panels.append([Vector3(10.0, 5.2, 29.3), Vector3(0.5, 0.24, 0.5), Color(0.2, 0.21, 0.22), "metal"])
	# Potted plants on the patio and by the front door.
	dressing.append([90, Vector3(-13.3, 0.03, 9.0), 0])
	dressing.append([90, Vector3(-2.25, 0, 10.45), 0])
	dressing.append([90, Vector3(6.8, 0, 17.7), 0])
	# Continuous plinth around the outside (the split wall slices each carry baseboard,
	# which would otherwise show as patchy beige blocks on the render).
	var plinth := Color(0.72, 0.67, 0.57)
	for pb: Array in [
			[Vector3(-6.6, 0.5, -10.24), Vector3(11.2, 1.0, 0.06)], # open at the back door
			[Vector3(6.6, 0.5, -10.24), Vector3(11.2, 1.0, 0.06)],
			[Vector3(12.24, 0.5, 0), Vector3(0.06, 1.0, 20.4)],
			[Vector3(-12.24, 0.5, -5.7), Vector3(0.06, 1.0, 9.0)],
			[Vector3(-12.24, 0.5, 5.7), Vector3(0.06, 1.0, 9.0)],
			[Vector3(-10.0, 0.5, 10.24), Vector3(4.4, 1.0, 0.06)],
			[Vector3(10.0, 0.5, 10.24), Vector3(4.4, 1.0, 0.06)],
			[Vector3(-8.24, 0.5, 13.5), Vector3(0.06, 1.0, 6.9)],
			[Vector3(8.24, 0.5, 13.5), Vector3(0.06, 1.0, 6.9)],
			[Vector3(-5.5, 0.5, 17.24), Vector3(4.9, 1.0, 0.06)],
			[Vector3(5.5, 0.5, 17.24), Vector3(4.9, 1.0, 0.06)]]:
		var psize: Vector3 = pb[1]
		panels.append([pb[0], psize, plinth, "plaster"])
		panels.append([pb[0] + Vector3(0, 0.52, 0), Vector3(psize.x + 0.03, 0.06, psize.z + 0.03),
			Color(0.3, 0.24, 0.18), "wood"])
	# House number and a pair of wall lanterns above the garage.
	signs.append([Vector3(6.3, 2.28, 17.32), 0.0, "No. 12", 0.9, Color(0.18, 0.3, 0.22)])
	for wx: float in [-6.3, 6.3]:
		panels.append([Vector3(wx, 2.45, 17.25), Vector3(0.16, 0.38, 0.08), Color(0.16, 0.17, 0.18), "metal"])
		panels.append([Vector3(wx, 2.45, 17.3), Vector3(0.1, 0.24, 0.06), Color(1.0, 0.85, 0.55), "painted"])
	# Window boxes with flowers on the ground-floor outer windows.
	for wb: Array in [
			[Vector3(12.32, 1.08, -6.4), Vector3(0.35, 0.22, 1.5)],
			[Vector3(12.32, 1.08, -1.5), Vector3(0.35, 0.22, 1.2)],
			[Vector3(12.32, 1.08, 4.8), Vector3(0.35, 0.22, 1.1)],
			[Vector3(10.5, 1.08, -10.32), Vector3(1.5, 0.22, 0.35)],
			[Vector3(10.4, 1.08, 10.32), Vector3(1.4, 0.22, 0.35)],
			[Vector3(-12.32, 1.08, -6.6), Vector3(0.35, 0.22, 1.9)]]:
		var wpos: Vector3 = wb[0]
		var wsize: Vector3 = wb[1]
		panels.append([wpos, wsize, Color(0.34, 0.26, 0.17), "wood"])
		for fi in range(3):
			var fx := (float(fi) - 1.0) * wsize.x * 0.3
			var fz := (float(fi) - 1.0) * wsize.z * 0.3
			bushes.append([wpos + Vector3(fx, 0.02, fz), 0.2])
		for fi in range(7): # small flower heads among the leaves
			var along := (float(fi) / 6.0 - 0.5) * 0.86
			var fc: Color = [Color(0.85, 0.3, 0.35), Color(0.95, 0.8, 0.3), Color(0.9, 0.85, 0.8)][fi % 3]
			panels.append([wpos + Vector3(wsize.x * along if wsize.x > 1.0 else 0.06 * float(fi % 3 - 1), 0.3 + 0.03 * float(fi % 2),
				wsize.z * along if wsize.z > 1.0 else 0.06 * float(fi % 3 - 1)), Vector3(0.07, 0.06, 0.07), fc, "fabric"])

	# --- window shutters on the outside faces (flanking every pane)
	for win: Array in windows:
		var wc: Vector3 = win[0]
		var ws: Vector3 = win[1]
		var wy := float(win[2])
		var z_wall := absf(wy) < 0.5 or absf(wy - 180.0) < 0.5
		var out_sign := signf(wc.z) if z_wall else signf(wc.x)
		if absf(wc.x + 16.1) < 0.1:
			out_sign = 1.0 # the shed's window looks east, into the garden
		var outv := Vector3(0, 0, out_sign) if z_wall else Vector3(out_sign, 0, 0)
		for s: float in [-1.0, 1.0]:
			var off := Vector3(ws.x * 0.5 + 0.26, 0, 0) if z_wall else Vector3(0, 0, ws.x * 0.5 + 0.26)
			var sh_size := Vector3(0.32, ws.y + 0.12, 0.06) if z_wall else Vector3(0.06, ws.y + 0.12, 0.32)
			var reach := 0.11 if absf(wc.x + 16.1) < 0.1 else 0.23 # the shed wall is only 16 cm thick
			panels.append([wc + off * s + outv * reach, sh_size, Color(0.34, 0.38, 0.3), "wood"])

	# --- gallery walls and lived-in detail (all non-colliding dressing)
	for art: Array in [
			# living room, west wall
			[Vector3(2.23, 2.35, -6.1), Vector3(0.05, 0.9, 1.15), Color(0.33, 0.48, 0.54), Vector3(1, 0, 0)],
			[Vector3(4.6, 2.35, -9.77), Vector3(1.0, 0.8, 0.05), Color(0.42, 0.28, 0.34), Vector3(0, 0, 1)], # TV wall
			# hall, east wall and stair wall
			[Vector3(1.77, 2.25, -1.0), Vector3(0.05, 0.75, 0.95), Color(0.62, 0.52, 0.36), Vector3(-1, 0, 0)],
			[Vector3(-1.76, 4.35, 3.0), Vector3(0.04, 0.8, 1.0), Color(0.38, 0.52, 0.55), Vector3(1, 0, 0)],
			[Vector3(-1.76, 4.75, 5.1), Vector3(0.04, 0.65, 0.8), Color(0.68, 0.48, 0.3), Vector3(1, 0, 0)],
			[Vector3(-1.76, 4.25, 7.2), Vector3(0.04, 0.9, 1.1), Color(0.55, 0.4, 0.5), Vector3(1, 0, 0)],
			# bedroom, north wall
			[Vector3(5.4, 2.2, 2.125), Vector3(0.7, 0.55, 0.05), Color(0.55, 0.4, 0.35), Vector3(0, 0, 1)],
			[Vector3(9.5, 2.3, 2.125), Vector3(0.95, 0.7, 0.05), Color(0.42, 0.5, 0.58), Vector3(0, 0, 1)],
			# bathroom, north wall
			# study
			# upper bedroom
			[Vector3(2.23, 5.0, 4.0), Vector3(0.05, 0.8, 1.0), Color(0.58, 0.42, 0.44), Vector3(1, 0, 0)],
			# garage
			[Vector3(-7.84, 2.35, 15.7), Vector3(0.05, 0.5, 0.7), Color(0.6, 0.5, 0.32), Vector3(1, 0, 0)]]:
		var c: Vector3 = art[0]
		var s: Vector3 = art[1]
		var ac: Color = art[2]
		var inward: Vector3 = art[3]
		panels.append([c, s, trim, "wood"])
		var inner_off := inward * 0.035
		var shrink := Vector3(absf(inner_off.x) * 1.2, 0.14, absf(inner_off.z) * 1.2)
		panels.append([c + inner_off, s - shrink, ac, "painted"])

	# Wall clocks: hall and kitchen.
	for clk: Array in [[Vector3(1.76, 2.35, 5.0), -1.0], [Vector3(-2.23, 2.3, -7.0), -1.0]]:
		var cp: Vector3 = clk[0]
		var side: float = float(clk[1])
		panels.append([cp, Vector3(0.05, 0.52, 0.52), trim, "wood"])
		panels.append([cp + Vector3(side * 0.03, 0, 0), Vector3(0.02, 0.42, 0.42), Color(0.92, 0.9, 0.82)])
		panels.append([cp + Vector3(side * 0.045, 0.06, 0), Vector3(0.015, 0.18, 0.03), Color(0.15, 0.15, 0.16)])
		panels.append([cp + Vector3(side * 0.045, 0, 0.07), Vector3(0.015, 0.03, 0.14), Color(0.15, 0.15, 0.16)])

	# North hall gallery, study south wall and the upstairs bedroom feature wall.
	for art2: Array in [
			[Vector3(-1.76, 2.2, -8.2), Vector3(0.04, 0.75, 0.95), Color(0.55, 0.42, 0.32)],
			[Vector3(-1.76, 2.35, -6.2), Vector3(0.04, 0.95, 0.7), Color(0.35, 0.48, 0.5)],
			[Vector3(-3.0, 4.9, 9.77), Vector3(1.0, 0.65, 0.04), Color(0.43, 0.52, 0.4)],
			[Vector3(11.77, 4.85, 2.8), Vector3(0.04, 1.1, 0.85), Color(0.33, 0.44, 0.5)]]:
		var ac2: Vector3 = art2[0]
		var as2: Vector3 = art2[1]
		var col2: Color = art2[2]
		panels.append([ac2, as2, trim, "wood"])
		var in2 := Vector3(0, 0, -0.035) if ac2.z > 0 else (Vector3(0.035, 0, 0) if ac2.x < 0 else Vector3(-0.035, 0, 0))
		panels.append([ac2 + in2, as2 - Vector3(absf(in2.x) * 1.2, 0.14, absf(in2.z) * 1.2), col2, "painted"])
	# Garage pegboard, workbench shelf, wall cabinet and hose reel.
	panels.append([Vector3(-7.83, 2.05, 14.5), Vector3(0.05, 1.15, 4.4), Color(0.58, 0.46, 0.3), "wood"])
	for tool: Array in [[12.6, Color(0.55, 0.55, 0.58), 0.5], [13.2, Color(0.75, 0.15, 0.12), 0.35],
			[13.8, Color(0.25, 0.35, 0.55), 0.6], [14.5, Color(0.85, 0.7, 0.2), 0.4],
			[15.2, Color(0.35, 0.55, 0.35), 0.3], [16.0, Color(0.6, 0.6, 0.62), 0.45]]:
		panels.append([Vector3(-7.78, 2.25, float(tool[0])), Vector3(0.05, float(tool[2]), 0.1), tool[1], "metal"])
	panels.append([Vector3(-7.55, 2.58, 14.5), Vector3(0.55, 0.07, 4.4), wood, "wood"])
	panels.append([Vector3(-7.57, 2.25, 11.2), Vector3(0.55, 0.95, 1.3), Color(0.4, 0.32, 0.22), "wood"])
	panels.append([Vector3(7.84, 1.75, 12.0), Vector3(0.08, 0.55, 0.55), Color(0.18, 0.18, 0.2), "metal"])
	panels.append([Vector3(7.8, 1.75, 12.0), Vector3(0.05, 0.38, 0.38), Color(0.2, 0.45, 0.35), "painted_metal"])
	panels.append([Vector3(0, 3.2, 10.2), Vector3(3.0, 0.5, 0.08), Color(0.45, 0.47, 0.5), "painted_metal"]) # garage door head
	# Utility clutter under the workbench and by the garden door.
	panels.append([Vector3(-7.2, 0.35, 15.6), Vector3(1.0, 0.55, 0.8), Color(0.42, 0.4, 0.36), "painted_metal"])
	panels.append([Vector3(-11.6, 0.55, -1.2), Vector3(0.3, 1.1, 0.3), Color(0.24, 0.24, 0.26), "metal"]) # broom
	panels.append([Vector3(-11.45, 0.2, -1.2), Vector3(0.5, 0.1, 0.3), Color(0.55, 0.45, 0.3), "wood"])
	# A few cables so the rooms read as lived-in (all non-colliding).
	panels.append([Vector3(-4.6, 0.03, 12.8), Vector3(5.0, 0.02, 0.05), Color(0.75, 0.65, 0.2), "painted_metal"])
	# Smoke detectors on the hall ceilings.
	for sd: Vector3 in [Vector3(0, 3.0, -6.8), Vector3(0, 3.0, 6.2), Vector3(-0.6, 6.49, 0.0)]:
		panels.append([sd, Vector3(0.28, 0.06, 0.28), Color(0.9, 0.9, 0.88), "painted"])

	# --- non-interactive clutter (shelf_dressing): no collision, no decoy count
	for d: Array in [
			# pantry shelf boards: cereal, cans, pasta, crisps, juice
			[32, Vector3(-7.1, 1.47, -4.25), 0], [32, Vector3(-6.75, 1.47, -4.25), 0], [32, Vector3(-6.4, 1.47, -4.25), 0],
			[131, Vector3(-5.8, 1.47, -4.25), 0], [33, Vector3(-7.0, 1.97, -4.22), 0], [33, Vector3(-6.4, 1.97, -4.22), 0],
			[130, Vector3(-7.22, 1.47, -3.3), 90], [128, Vector3(-7.22, 1.97, -2.6), 90], [131, Vector3(-7.22, 1.97, -3.4), 90],
			# linen cupboard shelves
			[155, Vector3(-7.0, 4.87, -4.22), 0], [155, Vector3(-6.4, 4.87, -4.22), 0], [155, Vector3(-5.8, 5.37, -4.22), 0],
			[132, Vector3(-6.9, 4.87, -1.78), 0], [155, Vector3(-6.2, 5.37, -1.78), 0],
			# garage wall shelf
			[1, Vector3(-7.5, 2.62, 13.4), 0], [13, Vector3(-7.5, 2.62, 14.6), 0],
			# shed shelf
			[13, Vector3(-20.22, 1.45, -9.4), 0], [13, Vector3(-20.22, 1.45, -10.2), 0]]:
		dressing.append([int(d[0]), d[1], float(d[2])])

	# The window planes were generated together with the wall openings above, so the
	# glass, frame and hole can never drift apart.
	doorways = [
		[Vector2(0, 10), 4.0, "x", true, 0.0, 2.9],
		[Vector2(5.5, 10), 3.0, "x", true, 0.0, 2.9],
		[Vector2(-12, 0), 2.0, "z", true, 0.0, 2.3],
		[Vector2(0, -10), 1.6, "x", true, 0.0, 2.3], # back door from the hall to the back lawn
		[Vector2(-9.75, -4.5), 1.4, "x", false],
		[Vector2(-3.25, -4.5), 1.4, "x", false],
		[Vector2(-6.5, -7.25), 1.4, "z", false],
		[Vector2(-4.5, -3.0), 1.4, "z", false],
		[Vector2(-4.5, 0.25), 1.4, "z", false],
		[Vector2(-10.0, 2.0), 1.4, "x", false],
		[Vector2(-3.25, 2.0), 1.4, "x", false],
		[Vector2(-8.5, 2.9), 1.4, "z", false],
		[Vector2(-3.25, 6.0), 1.4, "x", false],
		[Vector2(-6.5, 8.0), 1.4, "z", false],
		[Vector2(4.25, -4.5), 1.4, "x", false],
		[Vector2(7.75, -4.5), 1.4, "x", false],
		[Vector2(10.5, -4.5), 1.4, "x", false],
		[Vector2(6.5, -7.25), 1.4, "z", false],
		[Vector2(9.0, -1.25), 1.4, "z", false],
		[Vector2(3.0, 2.0), 1.4, "x", false],
		[Vector2(8.0, 2.0), 1.4, "x", false, 3.4], # upstairs only: family room to kids' bedroom 2
		[Vector2(7.0, 8.25), 1.4, "z", false],
		[Vector2(4.5, 5.5), 1.4, "x", false],
		[Vector2(9.5, 8.4), 1.4, "z", false],
	]

	lights = [
		[Vector3(6.2, 0.8, 1.2), Color(1.0, 0.52, 0.22), 4.5, 0.55], # fireplace
		[Vector3(-9.6, 1.6, -9.3), Color(1.0, 0.82, 0.55), 3.5, 0.6], # under-cabinet
		[Vector3(-9.1, 1.9, 4.92), Color(0.72, 0.88, 1.0), 3.0, 0.5], # bathroom mirror light
		[Vector3(8.5, 1.3, -9.3), Color(0.45, 0.7, 1.0), 3.5, 0.55], # den TV glow
		[Vector3(8.18, 1.0, 2.4), Color(1.0, 0.72, 0.4), 2.6, 0.45], # guest bedside
		[Vector3(-10.4, 4.35, -9.0), Color(1.0, 0.82, 0.5), 3.0, 0.5], # study desks
		[Vector3(3.4, 4.4, 9.4), Color(1.0, 0.72, 0.4), 2.8, 0.45], # main bedside
		[Vector3(-7.0, 2.3, 13.5), Color(1.0, 0.88, 0.62), 5.5, 0.85], # garage work light
		[Vector3(-16.0, 2.2, 7.0), Color(1.0, 0.78, 0.45), 7.0, 0.8], # patio
		[Vector3(-21.0, 2.0, 0.0), Color(1.0, 0.8, 0.5), 4.5, 0.7], # gate
		[Vector3(-18.3, 2.0, -9.7), Color(1.0, 0.85, 0.55), 4.0, 0.7], # shed
		[Vector3(0, 2.6, 9.2), Color(1.0, 0.85, 0.6), 4.0, 0.7], # porch
		[Vector3(-12.5, 2.3, 2.65), Color(1.0, 0.8, 0.5), 3.2, 0.35], # garden-door lantern
		[Vector3(0, 2.8, 18.2), Color(1.0, 0.88, 0.65), 6.0, 0.7], # driveway lamp
		[Vector3(3.95, 1.55, 1.6), Color(1.0, 0.8, 0.5), 3.0, 0.45], # living floor lamp
		[Vector3(11.5, 1.55, -9.5), Color(1.0, 0.8, 0.5), 3.0, 0.45], # den floor lamp
		[Vector3(-1.6, 2.7, 5.0), Color(1.0, 0.84, 0.58), 3.5, 0.45], # stair sconce
		[Vector3(0, 3.0, 17.0), Color(0.9, 0.95, 1.0), 4.5, 0.6], # garage opening
		[Vector3(-8.0, 5.0, 4.0), Color(0.5, 0.62, 1.0), 4.0, 0.6], # cinema screen glow
		[Vector3(10.3, 4.6, 1.2), Color(0.8, 0.45, 1.0), 3.0, 0.5], # arcade glow
		[Vector3(-4.78, 4.95, -9.55), Color(1.0, 0.8, 0.5), 2.8, 0.4], # library lamp
		[Vector3(18.5, 0.6, -3.0), Color(1.0, 0.55, 0.25), 4.0, 0.7], # fire pit
		[Vector3(6.3, 2.5, 17.3), Color(1.0, 0.82, 0.55), 4.0, 0.55], # garage front lantern
		[Vector3(-6.3, 2.5, 17.3), Color(1.0, 0.82, 0.55), 4.0, 0.55],
		[Vector3(0, 2.6, -10.7), Color(1.0, 0.84, 0.58), 4.5, 0.6], # back door lantern
	]
	ceiling = [
		[Vector3(-9.2, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(-4.3, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(-9.7, 3.05, -1.25), Color(1.0, 0.92, 0.78), 5.8, 1.4],
		[Vector3(-6.0, 3.05, -3.0), Color(1.0, 0.92, 0.78), 3.7, 0.99],
		[Vector3(-6.0, 3.05, 0.25), Color(1.0, 0.92, 0.78), 4.0, 1.03],
		[Vector3(-3.3, 3.05, -1.25), Color(1.0, 0.92, 0.78), 5.8, 1.17],
		[Vector3(-10.2, 3.05, 4.0), Color(1.0, 0.92, 0.78), 4.3, 1.11],
		[Vector3(-5.3, 3.05, 4.0), Color(1.0, 0.92, 0.78), 5.7, 1.4],
		[Vector3(-9.2, 3.05, 7.95), Color(1.0, 0.92, 0.78), 5.1, 1.33],
		[Vector3(-4.3, 3.05, 7.95), Color(1.0, 0.92, 0.78), 4.5, 1.22],
		[Vector3(4.3, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(9.2, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(5.55, 3.05, -1.25), Color(1.0, 0.92, 0.78), 6.0, 1.4],
		[Vector3(10.45, 3.05, -1.25), Color(1.0, 0.92, 0.78), 5.8, 1.26],
		[Vector3(4.55, 3.05, 3.75), Color(1.0, 0.92, 0.78), 4.8, 1.22],
		[Vector3(4.55, 3.05, 7.7), Color(1.0, 0.92, 0.78), 4.8, 1.34],
		[Vector3(9.45, 3.05, 4.5), Color(1.0, 0.92, 0.78), 4.9, 1.4],
		[Vector3(8.25, 3.05, 8.45), Color(1.0, 0.92, 0.78), 3.6, 0.94],
		[Vector3(10.7, 3.05, 8.45), Color(1.0, 0.92, 0.78), 3.6, 0.93],
		[Vector3(-9.2, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(-4.3, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(-9.7, 6.45, -1.25), Color(1.0, 0.92, 0.8), 5.8, 1.4],
		[Vector3(-6.0, 6.45, -3.0), Color(1.0, 0.92, 0.8), 3.7, 0.99],
		[Vector3(-6.0, 6.45, 0.25), Color(1.0, 0.92, 0.8), 4.0, 1.03],
		[Vector3(-3.3, 6.45, -1.25), Color(1.0, 0.92, 0.8), 5.8, 1.17],
		[Vector3(-10.2, 6.45, 4.0), Color(1.0, 0.92, 0.8), 4.3, 1.11],
		[Vector3(-5.3, 6.45, 4.0), Color(1.0, 0.92, 0.8), 5.7, 1.4],
		[Vector3(-9.2, 6.45, 7.95), Color(1.0, 0.92, 0.8), 5.1, 1.33],
		[Vector3(-4.3, 6.45, 7.95), Color(1.0, 0.92, 0.8), 4.5, 1.22],
		[Vector3(4.3, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(9.2, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(5.55, 6.45, -1.25), Color(1.0, 0.92, 0.8), 6.0, 1.4],
		[Vector3(10.45, 6.45, -1.25), Color(1.0, 0.92, 0.8), 5.8, 1.26],
		[Vector3(4.55, 6.45, 3.75), Color(1.0, 0.92, 0.8), 4.8, 1.22],
		[Vector3(4.55, 6.45, 7.7), Color(1.0, 0.92, 0.8), 4.8, 1.34],
		[Vector3(10.7, 6.45, 8.45), Color(1.0, 0.92, 0.8), 3.6, 0.93],
		[Vector3(9.45, 6.45, 4.5), Color(1.0, 0.92, 0.8), 4.9, 1.4],
		[Vector3(8.25, 6.45, 8.45), Color(1.0, 0.92, 0.8), 3.6, 0.94],
		[Vector3(0.7, 3.05, -6.5), Color(1.0, 0.92, 0.78), 6.5, 1.1],
		[Vector3(0.7, 3.05, 4.5), Color(1.0, 0.92, 0.78), 7.0, 1.1],
		[Vector3(0.7, 3.05, 8.4), Color(1.0, 0.92, 0.78), 6.5, 1.05],
		[Vector3(0, 3.10, 13.5), Color(0.92, 0.96, 1.0), 7.5, 1.35],
		[Vector3(4.8, 3.10, 13.5), Color(0.92, 0.96, 1.0), 7.5, 1.35],
		[Vector3(-4.5, 3.10, 13.5), Color(0.92, 0.96, 1.0), 7.5, 1.35],
		[Vector3(0.7, 6.45, 5.0), Color(1.0, 0.92, 0.8), 6.5, 1.1],
		[Vector3(0, 6.45, -5.0), Color(1.0, 0.92, 0.8), 7.5, 1.15],
	]
	# --- map pass (1.19.0): back-garden play corner and table, side-yard bins and bikes, garage clutter
	# where the car was a decoy, kitchen companions, an upstairs coat corner (see WORKLOG)
	dressing.append([car, Vector3(4.5, 0.0, 13.6), 0.0]) # solid scenery now (barrier), not a disguise
	_put(fixed, [
		# Back garden: kids' play corner on the bare west lawn (5 m+ off pair 1's hunter point)
		[toy_chest, -15.0, 0.0, -20.2, 0.0], [tricycle, -13.6, 0.0, -19.6, 30.0], [4, -14.2, 0.0, -18.6, 0.0], [4, -12.9, 0.0, -20.4, 0.0],
		[scooter, -12.4, 0.0, -19.0, 110.0], [pail, -15.6, 0.0, -19.0, 15.0], [skateboard, -15.9, 0.0, -18.3, 60.0],
		# Back garden: a picnic table by the tree with a basket and a cooler
		[picnic_table, -9.5, 0.0, -20.3, 0.0], [picnic_basket, -9.8, 0.9, -20.3, 10.0], [cooler, -11.2, 0.0, -20.6, 90.0],
		[folding, -11.1, 0.0, -19.3, 250.0],
		# Side yard by the garage: bin store, bike rack, garden tools
		[6, -9.0, 0.0, 16.3, 0.0], [6, -9.7, 0.0, 16.3, 4.0], [recycle, -10.4, 0.0, 16.3, -3.0], [recycle, -11.1, 0.0, 16.3, 2.0],
		[bike_rack, -14.0, 0.0, 16.6, 0.0], [bicycle, -14.4, 0.0, 15.4, 93.0], [bicycle, -13.55, 0.0, 15.4, 90.0], [scooter, -12.6, 0.0, 15.6, 80.0],
		[wheelbarrow, -21.6, 0.0, 13.2, 90.0], [sacks, -21.9, 0.0, 14.5, 90.0], [2, -21.8, 0.0, 15.6, 0.0],
		# Front garden: pots and a planter along the garage front (the drive stays clear)
		[pot_plant, -7.4, 0.0, 17.45, 8.0], [planter, -6.2, 0.0, 17.45, 0.0], [pot_plant, -5.0, 0.0, 17.45, -12.0],
		# Garage: clutter on the open floor west of the walk lane
		[47, -5.0, 0.0, 13.0, 4.0], [47, -5.0, 0.6, 13.0, -6.0], [1, -4.25, 0.0, 13.0, 12.0], [13, -4.2, 0.0, 13.75, 0.0],
		[13, -3.8, 0.0, 13.6, 0.0], [sacks, -5.0, 0.0, 14.0, 90.0],
		# Kitchen: a second juice and fruit bowl
		[juice, -11.5, 0.92, -8.07, 90.0], [fruit_bowl, -9.78, 0.92, -6.6, 0.0],
		# 1.21.0: bare middles filled. Utility: an ironing corner; laundry: baskets to sort; study: a
		# reading corner; shed: bags and tins; gardens: groups out on the grass, not along the hedges
		[ironing, -9.75, 0.0, -2.0, 0.0], [basket, -9.0, 0.0, -1.35, 12.0], [basket, 5.15, 3.4, 3.55, 8.0], [basket, 5.15, 3.4, 2.95, -14.0],
		[armchair, -8.35, 3.4, -5.95, 180.0], [coffee_table, -8.45, 3.4, -7.1, 0.0], [book_pile, -8.7, 3.9, -7.1, 20.0], [mug, -8.15, 3.9, -7.0, 60.0],
		[11, -7.6, 3.4, -5.75, 0.0], [sacks, -16.75, 0.0, -10.6, 90.0], [sacks, -16.75, 0.0, -9.9, 84.0], [13, -17.6, 0.0, -11.0, 0.0], [13, -18.0, 0.0, -11.05, 0.0],
		[mop, -18.7, 0.0, -11.0, 10.0],
		[folding, 5.2, 0.0, -16.6, 30.0], [folding, 6.5, 0.0, -16.4, -25.0], [cooler, 5.9, 0.0, -17.6, 8.0], [picnic_basket, 5.1, 0.0, -17.7, -20.0],
		[4, 7.0, 0.0, -17.6, 0.0], [tricycle, -11.6, 0.0, 19.0, 40.0], [4, -13.2, 0.0, 18.8, 0.0], [bench, -18.4, 0.0, 19.6, 200.0],
		[pot_plant, -19.6, 0.0, 19.3, 8.0], [pot_plant, -17.2, 0.0, 20.1, -12.0], [gnome, -17.5, 0.0, 18.2, 30.0],
		# Upstairs landing: coat rack and shoes on the wall between the family room and main bedroom doors
		[coat_rack, 1.52, 3.4, 3.4, 270.0], [shoes, 1.55, 3.4, 4.0, 257.0], [shoes, 1.5, 3.4, 4.45, 290.0], [umbrella, 1.55, 3.4, 2.75, 270.0],
		# (1.32.0) the bare end of the landing: the washing on its way and a vacuum somebody left out
		[PropLibrary.id_of("Laundry Basket"), 1.44, 3.4, 5.0, 8.0], [PropLibrary.id_of("Vacuum"), 1.6, 3.4, 5.6, 262.0]
	])
	_off_seats(fixed)

	return {
		"name": "House",
		"desc": "A big family house: two floors of real-sized rooms, garage, fenced garden and lawns.",
		"outside_name": "Outside",
		"half": 24.0, "seed": 20261209, "wall_h": 6.6, "boundary_h": 2.6, "levels": [0.0, 3.4],
		# a timber privacy fence you can see the neighbours over (collision still 2.6 m)
		"boundary_style": {"type": "timber", "top": 1.9, "color": Color(0.56, 0.41, 0.27)},
		"floor_color": Color(0.34, 0.46, 0.3), "wall_color": wall,
		"floor_mat": "grass", "wall_mat": "plaster",
		"wainscot_color": wain, "trim_color": trim, "trim_mat": "wood",
		"sky_top": Color(0.3, 0.5, 0.82), "sky_horizon": Color(0.82, 0.78, 0.66),
		"sun_rot": Vector3(-42, 55, 0), "sun_color": Color(1.0, 0.88, 0.7),
		"prop_spawn": Vector3(0, 1, -13.5), "hunter_spawn": Vector3(0, 1, 14),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (800 decoys on two storeys + gardens); the game adds 10 s per prop above 4.
		"hunt_time": 200.0,
		"spawn_pairs": [
			[Vector3(-1.5, 1, -11.5), Vector3(-17.5, 1, 20.5)],
			[Vector3(6.5, 1, 22.5), Vector3(-21.5, 1, -17.5)],
			[Vector3(-11.5, 1, 0.5), Vector3(20.5, 1, 18.5)],
			[Vector3(-21.5, 1, -15.5), Vector3(8.5, 4.4, -1.5)],
		],
		"tints": [
			[Rect2(-6.5, -10, 4.5, 5.5), Color(0.78, 0.58, 0.38), 0.011, 0.02, "wood_floor"], # dining
			[Rect2(-12, -4.5, 4.5, 6.5), Color(0.74, 0.74, 0.7), 0.011, 0.02, "tile"], # utility
			[Rect2(-7.5, -4.5, 3.0, 3.0), Color(0.7, 0.68, 0.62), 0.011, 0.02, "tile"], # pantry
			[Rect2(-4.5, -4.5, 2.5, 6.5), Color(0.78, 0.56, 0.36), 0.011, 0.02, "wood_floor"], # back passage
			[Rect2(-8.5, 2, 6.5, 4), Color(0.45, 0.6, 0.7), 0.011, 0.02, "carpet"], # playroom
			[Rect2(-12, 6, 5.5, 4), Color(0.62, 0.52, 0.66), 0.011, 0.02, "carpet"], # kids' bedroom
			[Rect2(-6.5, 6, 4.5, 4), Color(0.56, 0.42, 0.36), 0.011, 0.02, "carpet"], # snug
			[Rect2(2, -10, 4.5, 5.5), Color(0.72, 0.54, 0.36), 0.011, 0.02, "wood_floor"], # home office
			[Rect2(6.5, -10, 5.5, 5.5), Color(0.82, 0.58, 0.36), 0.011, 0.02, "wood_floor"], # den
			[Rect2(2, -4.5, 10, 6.5), Color(0.82, 0.58, 0.36), 0.011, 0.02, "wood_floor"], # living + music
			[Rect2(2, 2, 5, 3.5), Color(0.6, 0.58, 0.54), 0.011, 0.02, "concrete"], # storage
			[Rect2(2, 5.5, 5, 4.5), Color(0.62, 0.48, 0.4), 0.011, 0.02, "tile"], # mudroom
			[Rect2(7, 2, 5, 5), Color(0.64, 0.56, 0.46), 0.011, 0.02, "carpet"], # guest bedroom
			[Rect2(7, 7, 2.5, 3), Color(0.64, 0.56, 0.46), 0.011, 0.02, "carpet"],
			[Rect2(9.5, 7, 2.5, 3), Color(0.8, 0.84, 0.84), 0.011, 0.02, "tile"], # guest en-suite
			[Rect2(-2, -10, 4, 20), Color(0.78, 0.56, 0.36), 0.011, 0.02, "wood_floor"], # hall
			[Rect2(-8, 10, 16, 7), Color(0.6, 0.57, 0.5), 0.011, 0.02, "concrete"], # garage
			[Rect2(-21, -12, 9, 24), Color(0.3, 0.46, 0.26), 0.011, 0.02, "grass"], # garden
			[Rect2(-4.5, 17, 9, 7), Color(0.4, 0.4, 0.39), 0.011, 0.02, "asphalt"], # driveway
			[Rect2(-1.0, 17.2, 2.0, 6.6), Color(0.62, 0.6, 0.55), 0.03, 0.02, "concrete"], # front walk
			[Rect2(-6.5, -10, 4.5, 5.5), Color(0.72, 0.54, 0.36), 3.415, 0.02, "wood_floor"], # library
			[Rect2(-12, -10, 5.5, 5.5), Color(0.56, 0.59, 0.48), 3.415, 0.02, "carpet"], # study
			[Rect2(-12, -4.5, 4.5, 6.5), Color(0.4, 0.46, 0.58), 3.415, 0.02, "carpet"], # teen bedroom
			[Rect2(-7.5, -4.5, 3.0, 3.0), Color(0.72, 0.54, 0.36), 3.415, 0.02, "wood_floor"], # linen
			[Rect2(-7.5, -1.5, 3.0, 3.5), Color(0.86, 0.88, 0.86), 3.415, 0.02, "tile"], # upstairs WC
			[Rect2(-4.5, -4.5, 2.5, 6.5), Color(0.78, 0.56, 0.36), 3.415, 0.02, "wood_floor"], # corridor
			[Rect2(-12, 2, 3.5, 4), Color(0.86, 0.9, 0.9), 3.415, 0.02, "tile"], # shower room
			[Rect2(-8.5, 2, 6.5, 4), Color(0.45, 0.16, 0.18), 3.415, 0.02, "carpet"], # home cinema
			[Rect2(-6.5, 6, 4.5, 4), Color(0.6, 0.62, 0.5), 3.415, 0.02, "carpet"], # box room
			[Rect2(-12, 6, 5.5, 4), Color(0.86, 0.8, 0.72), 3.415, 0.02, "carpet"], # nursery
			[Rect2(2, -10, 4.5, 5.5), Color(0.72, 0.54, 0.36), 3.415, 0.02, "wood_floor"], # craft room
			[Rect2(6.5, -10, 5.5, 5.5), Color(0.64, 0.56, 0.46), 3.415, 0.02, "carpet"], # spare bedroom
			[Rect2(2, -4.5, 7, 6.5), Color(0.5, 0.56, 0.5), 3.415, 0.02, "carpet"], # family room
			[Rect2(9, -4.5, 3, 6.5), Color(0.36, 0.4, 0.55), 3.415, 0.02, "carpet"], # games room
			[Rect2(2, 2, 5, 3.5), Color(0.8, 0.82, 0.8), 3.415, 0.02, "tile"], # laundry
			[Rect2(2, 5.5, 5, 4.5), Color(0.64, 0.56, 0.46), 3.415, 0.02, "carpet"], # main bedroom
			[Rect2(7, 2, 5, 5), Color(0.55, 0.62, 0.48), 3.415, 0.02, "carpet"], # kids' bedroom 2
			[Rect2(7, 7, 2.5, 3), Color(0.64, 0.56, 0.46), 3.415, 0.02, "carpet"], # walk-in wardrobe
			[Rect2(9.5, 7, 2.5, 3), Color(0.86, 0.9, 0.9), 3.415, 0.02, "tile"], # en-suite
			[Rect2(-1.6, -9.5, 3.2, 10.1), Color(0.78, 0.56, 0.36), 3.415, 0.02, "wood_floor"], # landing
			[Rect2(-0.1, 0.6, 1.7, 8.9), Color(0.78, 0.56, 0.36), 3.415, 0.02, "wood_floor"], # catwalk
		],
		"checker": [
			[Rect2(-12, -10, 5.5, 5.5), 0.8, Color(0.87, 0.82, 0.7), Color(0.52, 0.55, 0.44), "painted"], # kitchen
			[Rect2(-12, 2, 3.5, 4), 0.6, Color(0.9, 0.92, 0.9), Color(0.68, 0.76, 0.76), "painted"], # bathroom
			[Rect2(-7.5, -1.5, 3.0, 3.5), 0.6, Color(0.9, 0.92, 0.9), Color(0.62, 0.68, 0.74), "painted"], # WC
			[Rect2(9.5, 7, 2.5, 3), 0.6, Color(0.9, 0.92, 0.9), Color(0.68, 0.76, 0.76), "painted"], # guest en-suite
		],
		"walls": walls,
		"blocks": blocks,
		# The garden fences run 0.3-0.4 m behind the shed (x -21 and z -12): only a tiny prop could
		# squeeze in there, out of every hunter's sight. Fill both gaps.
		"barriers": [[Vector3(4.5, 0.775, 13.6), Vector3(1.9, 1.55, 4.2)], # the parked car (map pass 1.19.0)
			[Vector3(-20.7, 0.65, -9.75), Vector3(0.42, 1.3, 3.4)],
			[Vector3(-18.6, 0.65, -11.68), Vector3(5.0, 1.3, 0.42)],
			# caps over the 2.6 m boundary: the back-garden bed (1.3 m) and the 1.8 m divider made a
			# staircase onto the fence top, from where a hunter could walk the edge or drop outside
			[Vector3(0, 7.0, 24.0), Vector3(48.0, 8.8, 0.5)],
			[Vector3(0, 7.0, -24.0), Vector3(48.0, 8.8, 0.5)],
			[Vector3(-24.0, 7.0, 0), Vector3(0.5, 8.8, 48.0)],
			[Vector3(24.0, 7.0, 0), Vector3(0.5, 8.8, 48.0)]],
		"platforms": platforms,
		"ramps": ramps,
		"fixed_decoys": fixed,
		"solids": solids,
		"trees": trees,
		"bushes": bushes,
		"signs": signs,
		"shelf_dressing": dressing,
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"doorways": doorways,
		"gaps": [[Vector2(-21.0, 0.0), 2.9, "z", "garden gate"], [Vector2(8.3, 7.0), 2.4, "x", "guest alcove"],
			[Vector2(-18.5, -8.1), 1.2, "x", "shed door"]],
		"railings": railings,
		"room_names": [
			[Rect2(-11.9, -9.9, 5.4, 5.4), "Kitchen", -1.0, 3.2],
			[Rect2(-6.5, -9.9, 4.4, 5.4), "Dining room", -1.0, 3.2],
			[Rect2(-11.9, -4.5, 4.4, 6.5), "Utility room", -1.0, 3.2],
			[Rect2(-7.5, -4.5, 3.0, 3.0), "Pantry", -1.0, 3.2],
			[Rect2(-7.5, -1.5, 3.0, 3.5), "WC", -1.0, 3.2],
			[Rect2(-4.5, -4.5, 2.4, 6.5), "Back passage", -1.0, 3.2],
			[Rect2(-11.9, 2.0, 3.4, 4.0), "Bathroom", -1.0, 3.2],
			[Rect2(-8.5, 2.0, 6.4, 4.0), "Playroom", -1.0, 3.2],
			[Rect2(-11.9, 6.0, 5.4, 3.9), "Kids' bedroom", -1.0, 3.2],
			[Rect2(-6.5, 6.0, 4.4, 3.9), "Snug", -1.0, 3.2],
			[Rect2(2.1, -9.9, 4.4, 5.4), "Home office", -1.0, 3.2],
			[Rect2(6.5, -9.9, 5.4, 5.4), "Den", -1.0, 3.2],
			[Rect2(2.1, -4.5, 6.9, 6.5), "Living room", -1.0, 3.2],
			[Rect2(9.0, -4.5, 2.9, 6.5), "Music room", -1.0, 3.2],
			[Rect2(2.1, 2.0, 4.9, 3.5), "Storage room", -1.0, 3.2],
			[Rect2(2.1, 5.5, 4.9, 4.4), "Mudroom", -1.0, 3.2],
			[Rect2(7.0, 2.0, 4.9, 5.0), "Guest bedroom", -1.0, 3.2],
			[Rect2(7.0, 7.0, 2.5, 2.9), "Guest bedroom", -1.0, 3.2],
			[Rect2(9.5, 7.0, 2.4, 2.9), "Guest en-suite", -1.0, 3.2],
			[Rect2(-11.9, -9.9, 5.4, 5.4), "Study", 3.2, 8.0],
			[Rect2(-6.5, -9.9, 4.4, 5.4), "Library", 3.2, 8.0],
			[Rect2(-11.9, -4.5, 4.4, 6.5), "Teen bedroom", 3.2, 8.0],
			[Rect2(-7.5, -4.5, 3.0, 3.0), "Linen cupboard", 3.2, 8.0],
			[Rect2(-7.5, -1.5, 3.0, 3.5), "Upstairs WC", 3.2, 8.0],
			[Rect2(-4.5, -4.5, 2.4, 6.5), "Upstairs corridor", 3.2, 8.0],
			[Rect2(-11.9, 2.0, 3.4, 4.0), "Shower room", 3.2, 8.0],
			[Rect2(-8.5, 2.0, 6.4, 4.0), "Home cinema", 3.2, 8.0],
			[Rect2(-11.9, 6.0, 5.4, 3.9), "Nursery", 3.2, 8.0],
			[Rect2(-6.5, 6.0, 4.4, 3.9), "Box room", 3.2, 8.0],
			[Rect2(2.1, -9.9, 4.4, 5.4), "Craft room", 3.2, 8.0],
			[Rect2(6.5, -9.9, 5.4, 5.4), "Spare bedroom", 3.2, 8.0],
			[Rect2(2.1, -4.5, 6.9, 6.5), "Family room", 3.2, 8.0],
			[Rect2(9.0, -4.5, 2.9, 6.5), "Games room", 3.2, 8.0],
			[Rect2(2.1, 2.0, 4.9, 3.5), "Laundry", 3.2, 8.0],
			[Rect2(2.1, 5.5, 4.9, 4.4), "Main bedroom", 3.2, 8.0],
			[Rect2(9.5, 7.0, 2.4, 2.9), "En-suite", 3.2, 8.0],
			[Rect2(7.0, 2.0, 4.9, 5.0), "Kids' bedroom 2", 3.2, 8.0],
			[Rect2(7.0, 7.0, 2.5, 2.9), "Walk-in wardrobe", 3.2, 8.0],
			[Rect2(-1.8, -9.8, 3.6, 19.6), "Hallway", -1.0, 3.2],
			[Rect2(-8, 10, 16, 7), "Garage", -1.0, 3.2],
			[Rect2(-1.8, -9.8, 3.6, 19.6), "Upstairs landing", 3.2, 8.0],
			[Rect2(-20.9, -11.9, 8.9, 23.8), "Garden", -1.0, 3.2],
			[Rect2(12.2, -24.0, 11.8, 41.0), "East lawn", -1.0, 3.2],
			[Rect2(-24.0, -24.0, 48.0, 13.8), "Back garden", -1.0, 3.2],
			[Rect2(-24.0, 17.0, 48.0, 7.0), "Front garden", -1.0, 3.2],
		],
		"ceiling_lights": ceiling,
		"lights": lights,
		"hang_lights": [[Vector3(-9.2, 2.3, -6.8), Color(1.0, 0.9, 0.7), 4.5, 1.0, 3.08],
			[Vector3(-4.1, 2.3, -8.25), Color(1.0, 0.88, 0.66), 4.0, 0.9, 3.08]],
		"films": [[Vector3(-8.34, 5.0, 4.0), Vector2(3.0, 1.7), Vector3.RIGHT]],
		"lit_panels": [[Vector3(-8.35, 5.0, 4.0), Vector3(0.02, 1.7, 3.0), Color(0.55, 0.7, 1.0), 0.8],
			[Vector3(9.75, 4.75, 1.26), Vector3(0.6, 0.45, 0.02), Color(0.6, 0.4, 1.0), 1.0],
			[Vector3(10.85, 4.75, 1.26), Vector3(0.6, 0.45, 0.02), Color(1.0, 0.45, 0.6), 1.0]],
		# Replace the generic night lamp grid (its tall posts stood in the garden) with
		# real-looking path lamps and one street lamp beyond the front hedge.
		"night_lamps": [
			[Vector3(5.8, 2.79, 20.8), Color(1.0, 0.86, 0.6), 7.0, 1.7],
			[Vector3(-6.2, 2.79, 20.8), Color(1.0, 0.86, 0.6), 7.0, 1.7],
			[Vector3(-18.0, 2.54, 1.5), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(-18.0, 2.54, -5.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(-14.0, 2.54, 10.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(20.0, 2.54, 12.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(-8.0, 2.54, -18.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(10.0, 5.0, 29.3), Color(1.0, 0.92, 0.72), 11.0, 2.2],
		],
	}
