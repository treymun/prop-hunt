extends MapBuilder
## Map 0: Warehouse Block. The whole layout as data, moved out of scripts/map.gd in 1.31.2 (one file per map).
## MapBuilder.defs() reads `def()` (map ids follow MapBuilder.MAP_FILES), MapDressing adds to it, MapBuilder.build() builds
## it; what each key means is written at the top of scripts/map.gd. The helpers of map.gd are this file's own (it extends
## MapBuilder), so they are called without a prefix.

static func def() -> Dictionary:
	var concrete := Color(0.52, 0.52, 0.5)
	var steel := Color(0.52, 0.54, 0.56)
	var steel_dark := Color(0.29, 0.31, 0.33)
	var wood := Color(0.58, 0.42, 0.25)
	var cream := Color(0.84, 0.82, 0.75)
	var warm := Color(1.0, 0.92, 0.76)
	var cool := Color(0.82, 0.92, 1.0)
	var purple := Color(0.85, 0.5, 1.0)
	var amber := Color(1.0, 0.68, 0.34)
	var hud_yellow := Color(0.94, 0.74, 0.16)
	var ceiling := Color(0.7, 0.69, 0.65)
	var ceiling_trim := Color(0.34, 0.36, 0.38)
	var break_tile := Color(0.83, 0.81, 0.74)
	var break_tile_b := Color(0.57, 0.53, 0.45)
	var rec_floor := Color(0.52, 0.38, 0.26)
	var pipe_red := Color(0.56, 0.16, 0.13)
	var hazard := Color(0.93, 0.76, 0.18)
	var id_car := PropLibrary.id_of("Car")
	var id_dumpster := PropLibrary.id_of("Dumpster")
	var id_park_lamp := PropLibrary.id_of("Park Lamp")
	var id_rug := PropLibrary.id_of("Rug")
	var id_toolbox := PropLibrary.id_of("Toolbox")
	var id_archive := PropLibrary.id_of("Archive Box")
	var id_scale := PropLibrary.id_of("Produce Scale")
	var id_mop := PropLibrary.id_of("Mop Bucket")
	var id_can := PropLibrary.id_of("Can Stack")
	var id_cereal := PropLibrary.id_of("Cereal Box")
	var id_coffee := PropLibrary.id_of("Coffee Maker")
	var id_crate := PropLibrary.id_of("Metal Crate")
	var id_box := PropLibrary.id_of("Cardboard Box")
	var id_pallet := PropLibrary.id_of("Pallet Stack")
	var id_pencil := PropLibrary.id_of("Pencil Cup")
	var id_plant := PropLibrary.id_of("Potted Plant")
	# Map prop rework: the corner cells are split into rooms on 0.2 m partitions (1.4 m doors with trims);
	# the cell walls keep 2.2 m framed doors. All walls come from _wall_openings below.
	var walls: Array = []
	var solids: Array = []
	var wall_col := Color(0.84, 0.82, 0.75)
	var trim := Color(0.3, 0.32, 0.32)
	var stall_col := Color(0.42, 0.55, 0.58)
	var bench := PropLibrary.id_of("Bench")
	var arcade := PropLibrary.id_of("Arcade Cabinet")
	var archive := PropLibrary.id_of("Archive Box")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var armchair := PropLibrary.id_of("Armchair")
	var mop := PropLibrary.id_of("Mop Bucket")
	var ladder := PropLibrary.id_of("Step Ladder")
	var gas := PropLibrary.id_of("Gas Cylinder")
	var sacks := PropLibrary.id_of("Sack Pile")
	var desk_fan := PropLibrary.id_of("Desk Fan")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var guitar := PropLibrary.id_of("Guitar Stand")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var tool_cart := PropLibrary.id_of("Tool Cart")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var mug := PropLibrary.id_of("Mug")
	var book_pile := PropLibrary.id_of("Book Pile")
	var cushion := PropLibrary.id_of("Cushion")
	var shoes := PropLibrary.id_of("Shoe Pair")
	var towels := PropLibrary.id_of("Towel Stack")
	var fruit_bowl := PropLibrary.id_of("Fruit Bowl")
	var blocks: Array = []
	var platforms: Array = []
	var fixed: Array = []
	var doorways: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var beams: Array = []
	var hang: Array = []
	var signs: Array = []

	# --- a real roof: liner panels around ten skylights (four over the aisle, six over the rooms)
	for side_x: float in [-27.5, -12.5, 12.5, 27.5]:
		platforms.append({"r": Vector4(side_x, 0, 5, 60), "y": 4.08, "t": 0.18,
			"color": ceiling, "mat": "painted_metal"})
	for band_x: float in [-20.0, 20.0]:
		for band: Vector2 in [Vector2(-27, 6), Vector2(-10, 12), Vector2(10, 12), Vector2(27, 6)]:
			platforms.append({"r": Vector4(band_x, band.x, 10, band.y), "y": 4.08, "t": 0.18,
				"color": ceiling, "mat": "painted_metal"})
	for band: Vector2 in [Vector2(-26, 8), Vector2(-12, 4), Vector2(0, 4), Vector2(12, 4), Vector2(26, 8)]:
		platforms.append({"r": Vector4(0, band.x, 20, band.y), "y": 4.08, "t": 0.18,
			"color": ceiling, "mat": "painted_metal"})
	for sky: Vector2 in [Vector2(0, -18), Vector2(0, -6), Vector2(0, 6), Vector2(0, 18),
			Vector2(20, -20), Vector2(20, 0), Vector2(20, 20),
			Vector2(-20, -20), Vector2(-20, 0), Vector2(-20, 20)]:
		var sx := sky.x
		var sz := sky.y
		# Sky visible from the floor; the glass is clear and casts no shadow.
		panels.append([Vector3(sx, 4.045, sz), Vector3(9.7, 0.04, 7.7), Color(0.55, 0.72, 0.9, 0.6), "glass"])
		panels.append([Vector3(sx, 4.02, sz - 4.03), Vector3(10.4, 0.14, 0.18), steel_dark, "metal"])
		panels.append([Vector3(sx, 4.02, sz + 4.03), Vector3(10.4, 0.14, 0.18), steel_dark, "metal"])
		panels.append([Vector3(sx - 5.03, 4.02, sz), Vector3(0.18, 0.14, 8.2), steel_dark, "metal"])
		panels.append([Vector3(sx + 5.03, 4.02, sz), Vector3(0.18, 0.14, 8.2), steel_dark, "metal"])
		for mx: float in [-2.5, 2.5]:
			panels.append([Vector3(sx + mx, 4.015, sz), Vector3(0.07, 0.08, 7.7), ceiling_trim, "metal"])
	# Roof deck seams and a slightly drawn-in fascia make the liner read as panels, not one slab.
	for seam: float in [-27.0, -21.0, -15.0, -9.0, -3.0, 3.0, 9.0, 15.0, 21.0, 27.0]:
		panels.append([Vector3(0, 3.985, seam), Vector3(59.4, 0.035, 0.07), Color(0.47, 0.49, 0.51), "metal"])
	for seam_x: float in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]:
		panels.append([Vector3(seam_x, 3.985, 0), Vector3(0.07, 0.035, 59.4), Color(0.47, 0.49, 0.51), "metal"])

	# --- floor markings: rack lanes in the hall, painted floor-stock bays, dock staging lanes, staging pad
	for rx: float in [-5.0, 0.0, 5.0]:
		for side: float in [-1.0, 1.0]:
			marks.append([Rect2(rx + side * 0.72 - 0.06, -28.2, 0.12, 16.4), hud_yellow])
			marks.append([Rect2(rx + side * 0.72 - 0.06, 11.8, 0.12, 16.4), hud_yellow])
	for fb: Vector2 in [Vector2(-6.6, -7.2), Vector2(6.6, -7.2), Vector2(-6.6, 8.3), Vector2(6.6, 8.3),
			Vector2(-3.0, -6.0), Vector2(3.0, 6.0)]: # the last two: map pass 1.19.0
		marks.append([Rect2(fb.x - 1.4, fb.y - 0.7, 2.8, 0.1), hud_yellow])
		marks.append([Rect2(fb.x - 1.4, fb.y + 0.6, 2.8, 0.1), hud_yellow])
		marks.append([Rect2(fb.x - 1.4, fb.y - 0.7, 0.1, 1.4), hud_yellow])
		marks.append([Rect2(fb.x + 1.3, fb.y - 0.7, 0.1, 1.4), hud_yellow])
	for lz: float in [-7.3, -4.95, -2.6, 0.85, 2.15]: # 0.85 / 2.15: the third staging row (1.19.0)
		marks.append([Rect2(12.8, lz, 6.0, 0.12), hud_yellow])
	marks.append([Rect2(23.4, -5.2, 0.12, 10.4), amber])
	marks.append([Rect2(16.0, -24.1, 8.0, 0.14), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(16.0, -16.0, 8.0, 0.14), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(16.0, -24.1, 0.14, 8.1), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(23.9, -24.1, 0.14, 8.1), Color(0.95, 0.55, 0.2)])
	# Painted "H" inside the hunter spawn ring.
	marks.append([Rect2(17.6, -21.7, 0.35, 3.4), Color(0.95, 0.78, 0.3)])
	marks.append([Rect2(22.05, -21.7, 0.35, 3.4), Color(0.95, 0.78, 0.3)])
	marks.append([Rect2(17.6, -20.15, 4.8, 0.35), Color(0.95, 0.78, 0.3)])
	for rz: float in [-14.6, -19.4, -24.2]:
		marks.append([Rect2(-27.6, rz - 0.78, 13.2, 0.1), hud_yellow])
		marks.append([Rect2(-27.6, rz + 0.68, 13.2, 0.1), hud_yellow])
	marks.append([Rect2(29.1, -12.95, 0.5, 0.5), Color(0.85, 0.2, 0.15)]) # forklift charge point
	marks.append([Rect2(25.7, -14.3, 2.6, 3.4), Color(0.2, 0.45, 0.25)])

	# --- accent walls, pegboard and the roller door on the loading bay
	# (append, never `panels =`: until 1.21.0 that threw away the skylight glass, bars and roof seams)
	panels.append_array([
		[Vector3(-25.15, 1.2, 29.70), Vector3(9.0, 2.0, 0.02), Color(0.34, 0.17, 0.18), "fabric"], # rec accent wall
		[Vector3(20.0, 1.1, -29.70), Vector3(16.0, 1.7, 0.02), Color(0.22, 0.25, 0.28), "painted_metal"], # staging wall
		[Vector3(-29.70, 1.25, -20.0), Vector3(0.02, 0.35, 18.0), Color(0.95, 0.75, 0.2), "painted"], # storage stripe
		[Vector3(-26.5, 1.9, -10.26), Vector3(6.4, 1.0, 0.02), Color(0.52, 0.42, 0.3), "wood"], # pegboard
		[Vector3(29.745, 1.6, 0.0), Vector3(0.008, 3.1, 8.0), Color(0.52, 0.54, 0.55), "metal"], # roller door
	])
	for sy: float in [0.55, 0.95, 1.35, 1.75, 2.15, 2.55]:
		panels.append([Vector3(29.735, sy, 0.0), Vector3(0.008, 0.06, 8.0), Color(0.4, 0.42, 0.44), "metal"])
	panels.append([Vector3(29.70, 3.22, 0.0), Vector3(0.02, 0.28, 8.4), hud_yellow, "painted"])
	# --- room features (visual only) for the split cells
	# Kitchenette: tiled splashback, sink and tap in the counter, wall cupboards.
	panels.append([Vector3(20.25, 1.35, 29.68), Vector3(5.2, 0.8, 0.02), Color(0.6, 0.78, 0.74), "tile"])
	panels.append([Vector3(22.2, 0.935, 29.38), Vector3(0.62, 0.012, 0.44), Color(0.64, 0.67, 0.69), "metal"])
	panels.append([Vector3(22.2, 0.93, 29.38), Vector3(0.46, 0.008, 0.3), Color(0.16, 0.18, 0.2), "metal"])
	panels.append([Vector3(22.2, 1.08, 29.62), Vector3(0.04, 0.26, 0.04), Color(0.7, 0.72, 0.74), "metal"])
	panels.append([Vector3(19.6, 2.1, 29.5), Vector3(4.0, 0.7, 0.36), Color(0.7, 0.68, 0.61), "painted"])
	for seam_x: float in [18.6, 19.6, 20.6]:
		panels.append([Vector3(seam_x, 2.1, 29.31), Vector3(0.02, 0.66, 0.02), Color(0.55, 0.53, 0.47), "painted"])
	# Break room: noticeboard and clock; shift office: rota board; meeting room: whiteboard.
	panels.append([Vector3(13.75, 1.68, 29.66), Vector3(2.2, 0.95, 0.04), Color(0.66, 0.52, 0.3), "wood"])
	for note_x: float in [13.1, 13.5, 14.1, 14.45]:
		panels.append([Vector3(note_x, 1.75, 29.63), Vector3(0.24, 0.3, 0.015), Color(0.92, 0.9, 0.82), "painted"])
	panels.append([Vector3(10.24, 2.4, 25.8), Vector3(0.04, 0.54, 0.54), Color(0.94, 0.93, 0.88), "painted"])
	panels.append([Vector3(26.5, 1.58, 29.66), Vector3(2.6, 1.1, 0.04), Color(0.9, 0.9, 0.86), "painted"])
	panels.append([Vector3(26.5, 1.58, 29.69), Vector3(2.7, 1.2, 0.02), Color(0.3, 0.32, 0.34), "metal"])
	panels.append([Vector3(29.66, 1.6, 16.6), Vector3(0.04, 1.0, 2.4), Color(0.92, 0.92, 0.9), "painted"])
	# First aid box and green cross; security office monitor wall; tool crib pegboard.
	panels.append([Vector3(21.32, 1.7, 10.95), Vector3(0.06, 0.6, 0.5), Color(0.92, 0.92, 0.9), "painted"])
	panels.append([Vector3(21.28, 1.7, 10.95), Vector3(0.02, 0.3, 0.1), Color(0.2, 0.55, 0.3), "painted"])
	panels.append([Vector3(21.28, 1.7, 10.95), Vector3(0.02, 0.1, 0.3), Color(0.2, 0.55, 0.3), "painted"])
	for mx: float in [-19.2, -17.8, -16.4]:
		panels.append([Vector3(mx, 1.8, 29.66), Vector3(1.2, 0.7, 0.05), Color(0.1, 0.11, 0.13), "painted_metal"])
		panels.append([Vector3(mx, 1.8, 29.63), Vector3(1.05, 0.58, 0.01), Color(0.2, 0.32, 0.36), "painted"])
	panels.append([Vector3(-27.6, 1.9, 10.24), Vector3(3.4, 1.1, 0.03), Color(0.52, 0.42, 0.3), "wood"])
	# Toilets: tiled dado on the stall walls.
	panels.append([Vector3(15.12, 0.7, 14.4), Vector3(0.02, 1.4, 8.6), Color(0.78, 0.84, 0.86), "tile"])
	# Rec room: panelled accent wall, dartboard and string lights, inside the rec room only.
	for bx: float in [-28.8, -27.0, -25.2, -23.4, -21.6]:
		panels.append([Vector3(bx, 1.2, 29.64), Vector3(0.08, 1.86, 0.1), Color(0.27, 0.13, 0.14), "wood"])
	panels.append([Vector3(-25.15, 2.22, 29.66), Vector3(9.0, 0.12, 0.06), Color(0.52, 0.36, 0.22), "wood"])
	panels.append([Vector3(-24.6, 2.6, 29.6), Vector3(0.62, 0.62, 0.05), Color(0.78, 0.3, 0.2), "painted"])
	for lx2: float in [-28.5, -26.5, -24.5, -22.5]:
		panels.append([Vector3(lx2, 2.9, 29.5), Vector3(0.1, 0.1, 0.05), Color(1.0, 0.78, 0.4), "painted_metal"])
	# Fire-hose cabinet and safety posters in the storage room.
	panels.append([Vector3(-29.68, 2.55, -11.5), Vector3(0.04, 0.9, 2.0), Color(0.15, 0.16, 0.17), "metal"])
	panels.append([Vector3(-29.64, 2.55, -11.5), Vector3(0.03, 0.76, 1.86), Color(0.9, 0.88, 0.8), "painted"])
	panels.append([Vector3(-29.62, 2.6, -11.5), Vector3(0.02, 0.52, 0.52), Color(0.2, 0.42, 0.24), "painted"])
	panels.append([Vector3(-11.0, 2.2, -29.68), Vector3(1.8, 1.0, 0.04), Color(0.78, 0.44, 0.18), "painted"])
	panels.append([Vector3(-11.0, 2.2, -29.65), Vector3(0.5, 0.5, 0.02), Color(0.92, 0.88, 0.75), "painted"])
	# Staging: briefing board on the east wall, equipment shelf and a weapons rack.
	panels.append([Vector3(29.65, 2.1, -28.22), Vector3(0.05, 1.15, 2.5), Color(0.62, 0.48, 0.28), "wood"])
	for bz4: float in [-29.0, -28.5, -27.9, -27.3]:
		panels.append([Vector3(29.62, 2.3, bz4), Vector3(0.015, 0.5, 0.4), Color(0.92, 0.9, 0.82), "painted"])
	panels.append([Vector3(12.4, 1.6, -29.6), Vector3(1.8, 0.06, 0.48), Color(0.5, 0.4, 0.28), "wood"])
	panels.append([Vector3(12.4, 2.3, -29.6), Vector3(1.8, 0.06, 0.48), Color(0.5, 0.4, 0.28), "wood"])
	for rx2: float in [11.7, 13.1]:
		panels.append([Vector3(rx2, 1.95, -29.62), Vector3(0.06, 1.5, 0.06), steel, "metal"])
	# Loading bay: roller door tracks, bumpers, dock leveler and hazard chevrons.
	panels.append([Vector3(29.45, 1.6, -4.15), Vector3(0.32, 3.2, 0.16), steel_dark, "metal"])
	panels.append([Vector3(29.45, 1.6, 4.15), Vector3(0.32, 3.2, 0.16), steel_dark, "metal"])
	panels.append([Vector3(29.35, 3.35, 0.0), Vector3(0.55, 0.5, 8.6), Color(0.4, 0.42, 0.44), "metal"])
	for bz2: float in [-3.4, 3.4]:
		panels.append([Vector3(29.15, 0.5, bz2), Vector3(0.5, 0.8, 0.5), hazard, "painted_metal"])
		panels.append([Vector3(29.15, 0.5, bz2), Vector3(0.51, 0.2, 0.51), Color(0.16, 0.16, 0.17), "painted_metal"])
	panels.append([Vector3(27.9, 0.03, 0.0), Vector3(3.4, 0.06, 7.4), Color(0.4, 0.42, 0.44), "metal"])
	for hz3: float in [-3.0, 0.0, 3.0]:
		panels.append([Vector3(27.9, 0.065, hz3), Vector3(3.4, 0.01, 0.3), Color(0.3, 0.31, 0.33), "metal"])
	# Crown trim under the roof: outer shell and the corner-room partitions.
	for face: float in [30.0 - 0.31, -30.0 + 0.31]:
		panels.append([Vector3(0, 3.93, face), Vector3(59.2, 0.14, 0.1), Color(0.3, 0.32, 0.32), "painted"])
		panels.append([Vector3(face, 3.93, 0), Vector3(0.1, 0.14, 59.2), Color(0.3, 0.32, 0.32), "painted"])
	# Structural pilasters along the outer walls and base/cap details on the aisle columns.
	for side: Vector4 in [Vector4(-10, -29.72, 1, 0), Vector4(10, -29.72, 1, 0),
			Vector4(-10, 29.72, 1, 0), Vector4(10, 29.72, 1, 0)]:
		panels.append([Vector3(side.x, 1.95, side.y), Vector3(0.6, 3.8, 0.34), Color(0.66, 0.64, 0.58), "concrete"])
		panels.append([Vector3(side.x, 0.2, side.y), Vector3(0.8, 0.4, 0.5), Color(0.4, 0.4, 0.38), "concrete"])
		panels.append([Vector3(side.x, 3.82, side.y), Vector3(0.8, 0.16, 0.5), Color(0.4, 0.4, 0.38), "concrete"])
	for side: Vector4 in [Vector4(-29.72, -10, 0, 1), Vector4(29.72, -10, 0, 1),
			Vector4(-29.72, 10, 0, 1), Vector4(29.72, 10, 0, 1)]:
		panels.append([Vector3(side.x, 1.95, side.y), Vector3(0.34, 3.8, 0.6), Color(0.66, 0.64, 0.58), "concrete"])
		panels.append([Vector3(side.x, 0.2, side.y), Vector3(0.5, 0.4, 0.8), Color(0.4, 0.4, 0.38), "concrete"])
		panels.append([Vector3(side.x, 3.82, side.y), Vector3(0.5, 0.16, 0.8), Color(0.4, 0.4, 0.38), "concrete"])
	for cx in [-9.45, 9.45]:
		for cz in [-24.0, -12.0, 0.0, 12.0, 24.0]:
			panels.append([Vector3(cx, 0.2, cz), Vector3(0.56, 0.36, 0.56), steel_dark, "metal"])
			panels.append([Vector3(cx, 0.5, cz), Vector3(0.4, 0.12, 0.4), hud_yellow, "painted"])
			panels.append([Vector3(cx, 3.9, cz), Vector3(0.52, 0.12, 0.52), steel_dark, "metal"])
	# Surface conduit with junction boxes: the small industrial cabling that makes a shell feel used.
	panels.append([Vector3(29.68, 3.55, 0), Vector3(0.06, 0.08, 56.0), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(-29.68, 3.55, 0), Vector3(0.06, 0.08, 56.0), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(0, 3.55, 29.68), Vector3(56.0, 0.08, 0.06), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(0, 3.55, -29.68), Vector3(56.0, 0.08, 0.06), Color(0.22, 0.23, 0.24), "metal"])
	for jz: float in [-24.0, -8.0, 8.0, 24.0]:
		panels.append([Vector3(29.63, 3.55, jz), Vector3(0.34, 0.26, 0.14), Color(0.46, 0.48, 0.49), "look:junction", -90.0])
		panels.append([Vector3(-29.63, 3.55, jz), Vector3(0.34, 0.26, 0.14), Color(0.46, 0.48, 0.49), "look:junction", 90.0])
	panels.append([Vector3(29.6, 2.35, 27.4), Vector3(0.1, 2.6, 0.08), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(-29.6, 2.35, -28.6), Vector3(0.1, 2.6, 0.08), Color(0.22, 0.23, 0.24), "metal"])
	# Steel thresholds make the six cell doors read as real passages.
	for door: Array in [[Vector2(20, 10), 2.2, "x"], [Vector2(10, 20), 2.2, "z"],
			[Vector2(-20, 10), 2.2, "x"], [Vector2(-10, 20), 2.2, "z"],
			[Vector2(-20, -10), 2.2, "x"], [Vector2(-10, -20), 2.2, "z"]]:
		var dc: Vector2 = door[0]
		if str(door[2]) == "x":
			panels.append([Vector3(dc.x, 0.025, dc.y), Vector3(float(door[1]), 0.035, 0.7), Color(0.4, 0.42, 0.43), "metal"])
		else:
			panels.append([Vector3(dc.x, 0.025, dc.y), Vector3(0.7, 0.035, float(door[1])), Color(0.4, 0.42, 0.43), "metal"])

	# --- outside: the yard and backdrop seen through the new window holes (visual only)
	var yard := Color(0.3, 0.31, 0.3)
	var grass_out := Color(0.3, 0.42, 0.25)
	var brick := Color(0.5, 0.32, 0.25)
	var slate := Color(0.38, 0.4, 0.43)
	panels.append([Vector3(0, -0.55, 0), Vector3(600, 1.0, 600), grass_out, "grass"]) # distant ground
	# Four asphalt aprons hug the building so the wall never meets empty void.
	panels.append([Vector3(0, -0.5, -54), Vector3(150, 1.0, 48), yard, "asphalt"])
	panels.append([Vector3(0, -0.5, 54), Vector3(150, 1.0, 48), yard, "asphalt"])
	panels.append([Vector3(-54, -0.5, 0), Vector3(48, 1.0, 60), yard, "asphalt"])
	panels.append([Vector3(54, -0.5, 0), Vector3(48, 1.0, 60), yard, "asphalt"])
	# Distant simple warehouses and offices: enough silhouette to make the yard feel real.
	for b: Array in [
		[Vector3(-18.0, 5.5, 52.0), Vector3(16.0, 11.0, 12.0), brick],
		[Vector3(14.0, 4.0, 56.0), Vector3(20.0, 8.0, 14.0), slate],
		[Vector3(42.0, 6.5, 50.0), Vector3(14.0, 13.0, 12.0), Color(0.46, 0.46, 0.44)],
		[Vector3(-44.0, 4.5, 54.0), Vector3(18.0, 9.0, 12.0), Color(0.52, 0.44, 0.36)],
		[Vector3(-15.0, 4.0, -54.0), Vector3(18.0, 8.0, 14.0), slate],
		[Vector3(16.0, 6.0, -58.0), Vector3(16.0, 12.0, 12.0), Color(0.44, 0.34, 0.3)],
		[Vector3(46.0, 5.0, -52.0), Vector3(14.0, 10.0, 14.0), Color(0.48, 0.5, 0.52)],
		[Vector3(-50.0, 5.0, -50.0), Vector3(20.0, 10.0, 12.0), Color(0.4, 0.42, 0.44)],
		[Vector3(54.0, 4.0, -18.0), Vector3(12.0, 8.0, 16.0), brick],
		[Vector3(58.0, 6.5, 20.0), Vector3(14.0, 13.0, 12.0), slate],
		[Vector3(-56.0, 4.5, 18.0), Vector3(14.0, 9.0, 18.0), Color(0.44, 0.46, 0.42)],
		[Vector3(-58.0, 6.0, -16.0), Vector3(12.0, 12.0, 14.0), Color(0.52, 0.4, 0.32)],
	]:
		var bc: Vector3 = b[0]
		var bs: Vector3 = b[1]
		panels.append([bc, bs, b[2], "concrete"])
		panels.append([bc + Vector3(0, bs.y * 0.5 + 0.12, 0),
			Vector3(bs.x + 0.8, 0.24, bs.z + 0.8), Color(0.24, 0.26, 0.28), "metal"])
		# A band of windows and a rooftop unit make each mass read as a building.
		if absf(bc.z) > absf(bc.x):
			var face_z := signf(bc.z)
			panels.append([bc + Vector3(0, bs.y * 0.1, -face_z * (bs.z * 0.5 + 0.02)),
				Vector3(bs.x * 0.7, bs.y * 0.32, 0.05), Color(0.16, 0.2, 0.24), "glass"])
			panels.append([bc + Vector3(0, bs.y * 0.5 + 0.4, 0),
				Vector3(bs.x * 0.3, 0.7, bs.z * 0.3), Color(0.34, 0.36, 0.38), "metal"])
		else:
			var face_x := signf(bc.x)
			panels.append([bc + Vector3(-face_x * (bs.x * 0.5 + 0.02), bs.y * 0.1, 0),
				Vector3(0.05, bs.y * 0.32, bs.z * 0.7), Color(0.16, 0.2, 0.24), "glass"])
			panels.append([bc + Vector3(0, bs.y * 0.5 + 0.4, 0),
				Vector3(bs.x * 0.3, 0.7, bs.z * 0.3), Color(0.34, 0.36, 0.38), "metal"])
	# Low hedge and fence lines frame the yard; a yard light post outside the dock.
	for hedge_x: float in [-46.0, -28.0]:
		panels.append([Vector3(hedge_x, 0.55, 43.0), Vector3(16.0, 1.1, 1.0), Color(0.2, 0.36, 0.2), "grass"])
	panels.append([Vector3(38.0, 0.55, -42.0), Vector3(26.0, 1.1, 1.0), Color(0.2, 0.36, 0.2), "grass"])
	for fz2: float in [-40.0, -20.0, 0.0, 20.0, 40.0]:
		panels.append([Vector3(47.0, 0.9, fz2), Vector3(0.12, 1.8, 0.12), steel_dark, "metal"])
	panels.append([Vector3(47.0, 1.6, 0), Vector3(0.08, 0.08, 80.0), steel, "metal"])
	panels.append([Vector3(47.0, 0.9, 0), Vector3(0.08, 0.08, 80.0), steel, "metal"])
	# Painted parking bays on the east apron.
	for pz3: float in [-12.0, -4.0, 4.0, 12.0]:
		marks.append([Rect2(33.0, pz3, 12.0, 0.12), Color(0.88, 0.86, 0.74)])
	marks.append([Rect2(33.0, -13.0, 0.12, 26.0), Color(0.88, 0.86, 0.74)])

	# --- high strip windows on all outer walls (the loading bay keeps its roller door).
	# The trailing true makes the builder cut a real hole, so the glass shows the yard.
	windows = [
		[Vector3(0.0, 2.9, 29.69), Vector3(14.0, 1.0, 0.06), 180.0, true],
		[Vector3(-25.25, 2.9, 29.69), Vector3(8.5, 1.0, 0.06), 180.0, true],
		[Vector3(-17.75, 2.9, 29.69), Vector3(4.5, 1.0, 0.06), 180.0, true],
		[Vector3(-12.5, 2.9, 29.69), Vector3(4.0, 1.0, 0.06), 180.0, true],
		[Vector3(13.75, 2.9, 29.69), Vector3(6.5, 1.0, 0.06), 180.0, true],
		[Vector3(26.5, 2.9, 29.69), Vector3(6.0, 1.0, 0.06), 180.0, true],
		[Vector3(-20.0, 2.9, -29.69), Vector3(13.0, 1.0, 0.06), 0.0, true],
		[Vector3(20.0, 2.9, -29.69), Vector3(13.0, 1.0, 0.06), 0.0, true],
		[Vector3(0.0, 2.9, -29.69), Vector3(14.0, 1.0, 0.06), 0.0, true],
		[Vector3(29.69, 2.9, 25.0), Vector3(7.0, 1.0, 0.06), 270.0, true],
		[Vector3(29.69, 2.9, 16.6), Vector3(3.4, 1.0, 0.06), 270.0, true],
		[Vector3(29.69, 2.9, 12.2), Vector3(3.4, 1.0, 0.06), 270.0, true],
		[Vector3(29.69, 2.9, -20.0), Vector3(13.0, 1.0, 0.06), 270.0, true],
		[Vector3(-29.69, 2.9, 25.6), Vector3(8.0, 1.0, 0.06), 90.0, true],
		[Vector3(-29.69, 2.9, 14.4), Vector3(7.8, 1.0, 0.06), 90.0, true],
		[Vector3(-29.69, 2.9, 0.0), Vector3(14.0, 1.0, 0.06), 90.0, true],
		[Vector3(-29.69, 2.9, -20.0), Vector3(13.0, 1.0, 0.06), 90.0, true],
	]


	# --- roof trusses, purlins, sprinkler mains and hanging lamps
	for bz: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		beams.append([Vector3(0, 3.86, bz), Vector3(59.6, 0.18, 0.22), steel_dark])
	for bx: float in [-20.0, -6.0, 6.0, 20.0]:
		beams.append([Vector3(bx, 3.94, 0.0), Vector3(0.16, 0.14, 59.6), steel_dark])
	# Truss hangers and diagonal-ish braces give the roof some depth below the liner.
	for bz3: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		for bx3: float in [-20.0, -6.0, 6.0, 20.0]:
			beams.append([Vector3(bx3, 3.96, bz3), Vector3(0.12, 0.14, 0.12), ceiling_trim])
	for pipe_x: float in [-8.8, 8.8]:
		panels.append([Vector3(pipe_x, 3.9, 0), Vector3(0.07, 0.07, 56.0), pipe_red, "metal"])
		for hz4: float in [-24.0, -18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0, 24.0]:
			panels.append([Vector3(pipe_x, 3.82, hz4), Vector3(0.16, 0.18, 0.16), Color(0.5, 0.3, 0.24), "metal"])
			panels.append([Vector3(pipe_x, 3.74, hz4), Vector3(0.05, 0.08, 0.05), Color(0.3, 0.2, 0.18), "metal"])
	# Main ventilation duct along the aisle, with hangers and grilles.
	panels.append([Vector3(6.9, 3.58, 0), Vector3(1.0, 0.55, 48.0), Color(0.64, 0.66, 0.68), "metal"])
	for dz2: float in [-24.0, -18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0, 24.0]:
		panels.append([Vector3(6.9, 3.9, dz2), Vector3(0.06, 0.55, 0.06), steel_dark, "metal"])
		panels.append([Vector3(6.36, 3.5, dz2), Vector3(0.02, 0.26, 0.8), Color(0.34, 0.36, 0.38), "metal"])
	for duct_z: float in [-20.0, -8.0, 4.0, 16.0]:
		panels.append([Vector3(6.9, 3.84, duct_z), Vector3(1.1, 0.12, 1.4), Color(0.5, 0.52, 0.54), "metal"])
	hang = [
		[Vector3(2.5, 2.9, -20), warm, 11.0, 3.6, 4.0], # from a skylight bar, over the aisle
		[Vector3(2.5, 2.9, 20), warm, 11.0, 3.6, 4.0],
		[Vector3(-20, 2.9, -12), cool, 10.0, 3.6],
		[Vector3(-20, 2.9, -26), cool, 10.0, 3.4],
		[Vector3(-26, 2.7, -10.7), amber, 6.0, 3.2],
		[Vector3(20, 2.9, 3), cool, 11.0, 3.8, 3.9],
		[Vector3(-20, 2.9, 0), warm, 11.0, 3.8, 3.9],
		[Vector3(20, 2.9, -26), warm, 12.0, 4.0],
		[Vector3(27.5, 2.8, -26), amber, 8.0, 3.4],
		[Vector3(-25.2, 2.9, 25.6), purple, 6.0, 3.0],
		[Vector3(13.75, 2.9, 25.6), warm, 6.5, 3.0],
	]


	# --- room signs mounted above the door frames and on the long walls
	signs = [
		[Vector3(20.0, 2.62, 10.3), 180.0, "STAFF AREA", 2.0, Color(0.1, 0.3, 0.28)],
		[Vector3(10.3, 2.62, 20.0), 270.0, "STAFF AREA", 2.0, Color(0.1, 0.3, 0.28)],
		[Vector3(-20.0, 2.62, 10.3), 180.0, "WORKSHOP", 2.0, Color(0.36, 0.12, 0.14)],
		[Vector3(-10.3, 2.62, 20.0), 90.0, "WORKSHOP", 2.0, Color(0.36, 0.12, 0.14)],
		[Vector3(-20.0, 2.62, -10.3), 0.0, "STORAGE", 2.0, Color(0.2, 0.22, 0.2)],
		[Vector3(-10.3, 2.62, -20.0), 90.0, "STORAGE", 2.0, Color(0.2, 0.22, 0.2)],
		[Vector3(27.8, 2.62, 9.88), 180.0, "DRIVERS", 1.3, Color(0.2, 0.24, 0.24)],
		[Vector3(13.75, 2.62, 21.32), 0.0, "BREAK ROOM", 1.5, Color(0.1, 0.3, 0.28)],
		[Vector3(20.25, 2.62, 21.32), 0.0, "KITCHEN", 1.3, Color(0.1, 0.3, 0.28)],
		[Vector3(26.5, 2.62, 21.32), 0.0, "SHIFT OFFICE", 1.5, Color(0.16, 0.22, 0.34)],
		[Vector3(12.5, 2.62, 18.68), 180.0, "LOCKERS", 1.3, Color(0.2, 0.24, 0.24)],
		[Vector3(18.68, 2.62, 12.2), 270.0, "MEN", 0.9, Color(0.16, 0.28, 0.42)],
		[Vector3(18.68, 2.62, 16.6), 270.0, "WOMEN", 1.0, Color(0.42, 0.18, 0.3)],
		[Vector3(21.32, 2.62, 12.2), 90.0, "FIRST AID", 1.3, Color(0.16, 0.42, 0.24)],
		[Vector3(22.4, 2.62, 18.68), 180.0, "MEETING", 1.2, Color(0.16, 0.22, 0.34)],
		[Vector3(-25.25, 2.62, 21.32), 0.0, "REC ROOM", 1.4, Color(0.36, 0.12, 0.14)],
		[Vector3(-17.75, 2.62, 21.32), 0.0, "SECURITY", 1.3, Color(0.16, 0.22, 0.34)],
		[Vector3(-12.5, 2.62, 21.32), 0.0, "PARTS", 1.0, Color(0.2, 0.24, 0.24)],
		[Vector3(-21.32, 2.62, 14.4), 270.0, "TOOL CRIB", 1.3, Color(0.36, 0.26, 0.12)],
		[Vector3(-25.6, 2.62, 18.68), 180.0, "TOOL CRIB", 1.3, Color(0.36, 0.26, 0.12)],
		[Vector3(-18.68, 2.62, 12.2), 90.0, "CLEANER", 1.2, Color(0.2, 0.24, 0.24)],
		[Vector3(-14.4, 2.62, 18.68), 180.0, "PPE", 0.8, Color(0.52, 0.4, 0.1)],
		[Vector3(29.70, 2.95, -7.0), 270.0, "LOADING BAY 1", 3.0, Color(0.42, 0.25, 0.08)],
		[Vector3(28.1, 2.75, -29.70), 0.0, "HUNTER STAGING", 2.6, Color(0.3, 0.1, 0.1)],
		[Vector3(-29.70, 2.5, 8.5), 90.0, "DISPATCH", 2.4, Color(0.1, 0.16, 0.3)],
		[Vector3(-29.70, 2.75, -4.8), 90.0, "PARCELS OUT", 2.0, Color(0.2, 0.3, 0.22)],
		[Vector3(-29.70, 3.35, -11.5), 90.0, "FIRE HOSE", 1.6, Color(0.5, 0.12, 0.1)],
		[Vector3(12.4, 2.65, -29.63), 0.0, "EQUIPMENT", 1.6, Color(0.25, 0.3, 0.36)],
		[Vector3(29.62, 2.98, -28.0), 270.0, "BRIEFING", 1.5, Color(0.32, 0.18, 0.16)],
		[Vector3(29.70, 2.2, -5.5), 270.0, "DOCK LEVELER", 1.6, Color(0.36, 0.28, 0.12)],
		[Vector3(29.70, 2.45, 6.5), 270.0, "FORKLIFT ZONE", 2.2, Color(0.52, 0.4, 0.1)],
		[Vector3(29.70, 2.1, -12.7), 270.0, "NO SMOKING", 1.5, Color(0.55, 0.14, 0.12)],
		[Vector3(29.70, 2.6, -12.7), 270.0, "CHARGING", 1.4, Color(0.2, 0.42, 0.24)],
		[Vector3(-14.45, 2.75, -14.6), 90.0, "RACK A", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-14.45, 2.75, -19.4), 90.0, "RACK B", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-14.45, 2.75, -24.2), 90.0, "RACK C", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-5.0, 2.85, 11.95), 180.0, "AISLE 1N", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-5.0, 2.85, -11.95), 0.0, "AISLE 1S", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(0.0, 2.85, 11.95), 180.0, "AISLE 2N", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(0.0, 2.85, -11.95), 0.0, "AISLE 2S", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(5.0, 2.85, 11.95), 180.0, "AISLE 3N", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(5.0, 2.85, -11.95), 0.0, "AISLE 3S", 1.2, Color(0.22, 0.24, 0.24)],
	]


	# --- non-interactive dressing (visual only: no collision, no decoy count, no shadows)
	var dressing: Array = [
		# outside: parked cars, dumpster, lamps and yard clutter seen through the windows
		[id_car, Vector3(38.0, 0, -8.0), 90],
		[id_car, Vector3(38.0, 0, 1.0), 90],
		[id_car, Vector3(38.0, 0, 10.0), 90],
		[id_car, Vector3(-38.0, 0, -4.0), 270],
		[id_car, Vector3(-38.0, 0, 5.0), 270],
		[id_dumpster, Vector3(34.0, 0, 18.0), 270],
		[id_dumpster, Vector3(-34.0, 0, -18.0), 90],
		[id_park_lamp, Vector3(32.0, 0, -20.0), 0],
		[id_park_lamp, Vector3(32.0, 0, 22.0), 0],
		[id_park_lamp, Vector3(-32.0, 0, 20.0), 0],
		[id_park_lamp, Vector3(-32.0, 0, -20.0), 0],
		[id_pallet, Vector3(33.5, 0, 27.0), 0],
		[id_box, Vector3(33.5, 0.46, 27.0), 15],
	]
	# --- map prop rework: partitions, doors, racks, furniture blocks and hand-placed clusters
	_wall_openings(walls, solids, "z", 10.0, 10.0, 29.7, 0.4, 0.0, 4.0, [[20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C1
	_wall_openings(walls, solids, "x", 10.0, 10.0, 29.7, 0.4, 0.0, 4.0, [[20.0, 2.2, 0.0, 2.8], [27.8, 1.4, 0.0, 2.8]], wall_col, "plaster") # C2
	_wall_openings(walls, solids, "z", -10.0, 10.0, 29.7, 0.4, 0.0, 4.0, [[20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C3
	_wall_openings(walls, solids, "x", 10.0, -29.7, -10.0, 0.4, 0.0, 4.0, [[-20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C4
	_wall_openings(walls, solids, "z", -10.0, -29.7, -10.0, 0.4, 0.0, 4.0, [[-20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C5
	_wall_openings(walls, solids, "x", -10.0, -29.7, -10.0, 0.4, 0.0, 4.0, [[-20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C6
	_wall_openings(walls, solids, "z", 18.8, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.2, 1.4, 0.0, 2.3], [16.6, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE1
	_wall_openings(walls, solids, "z", 21.2, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.2, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE2
	_wall_openings(walls, solids, "x", 18.8, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.5, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE3
	_wall_openings(walls, solids, "x", 18.8, 21.2, 29.7, 0.2, 0.0, 4.0, [[22.4, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE4
	_wall_openings(walls, solids, "x", 21.2, 10.0, 29.7, 0.2, 0.0, 4.0, [[13.75, 1.4, 0.0, 2.3], [20.25, 1.4, 0.0, 2.3], [26.5, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE5
	_wall_openings(walls, solids, "z", 17.5, 21.2, 29.7, 0.2, 0.0, 4.0, [[26.0, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE6
	_wall_openings(walls, solids, "z", 23.0, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE7
	_wall_openings(walls, solids, "z", 15.0, 10.0, 18.8, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE8
	_wall_openings(walls, solids, "x", 14.4, 15.0, 18.8, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE9
	_wall_openings(walls, solids, "x", 14.4, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE10
	_wall_openings(walls, solids, "z", 25.6, 10.0, 14.4, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE11
	_wall_openings(walls, solids, "z", -18.8, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.2, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW1
	_wall_openings(walls, solids, "z", -21.2, 10.0, 18.8, 0.2, 0.0, 4.0, [[14.4, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW2
	_wall_openings(walls, solids, "x", 18.8, -29.7, -21.2, 0.2, 0.0, 4.0, [[-25.6, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW3
	_wall_openings(walls, solids, "x", 18.8, -18.8, -10.0, 0.2, 0.0, 4.0, [[-14.4, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW4
	_wall_openings(walls, solids, "x", 21.2, -29.7, -10.0, 0.2, 0.0, 4.0, [[-25.25, 1.4, 0.0, 2.3], [-17.75, 1.4, 0.0, 2.3], [-12.5, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW5
	_wall_openings(walls, solids, "z", -20.5, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NW6
	_wall_openings(walls, solids, "z", -15.0, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NW7
	_wall_openings(walls, solids, "x", 14.4, -18.8, -10.0, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NW8
	for dt: Array in [["z", 18.8, 12.2, 0.0], ["z", 18.8, 16.6, 0.0], ["z", 21.2, 12.2, 0.0], ["x", 18.8, 12.5, 0.0], ["x", 18.8, 22.4, 0.0], ["x", 21.2, 13.75, 0.0], ["x", 21.2, 20.25, 0.0], ["x", 21.2, 26.5, 0.0], ["z", 17.5, 26.0, 0.0], ["z", -18.8, 12.2, 0.0], ["z", -21.2, 14.4, 0.0], ["x", 18.8, -25.6, 0.0], ["x", 18.8, -14.4, 0.0], ["x", 21.2, -25.25, 0.0], ["x", 21.2, -17.75, 0.0], ["x", 21.2, -12.5, 0.0], ["x", 10.0, 27.8, 0.0]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)
	doorways = [
		[Vector2(10.0, 20.0), 2.2, "z"],
		[Vector2(20.0, 10.0), 2.2, "x"],
		[Vector2(27.8, 10.0), 1.4, "x", false],
		[Vector2(-10.0, 20.0), 2.2, "z"],
		[Vector2(-20.0, 10.0), 2.2, "x"],
		[Vector2(-10.0, -20.0), 2.2, "z"],
		[Vector2(-20.0, -10.0), 2.2, "x"],
		[Vector2(18.8, 12.2), 1.4, "z", false],
		[Vector2(18.8, 16.6), 1.4, "z", false],
		[Vector2(21.2, 12.2), 1.4, "z", false],
		[Vector2(12.5, 18.8), 1.4, "x", false],
		[Vector2(22.4, 18.8), 1.4, "x", false],
		[Vector2(13.75, 21.2), 1.4, "x", false],
		[Vector2(20.25, 21.2), 1.4, "x", false],
		[Vector2(26.5, 21.2), 1.4, "x", false],
		[Vector2(17.5, 26.0), 1.4, "z", false],
		[Vector2(-18.8, 12.2), 1.4, "z", false],
		[Vector2(-21.2, 14.4), 1.4, "z", false],
		[Vector2(-25.6, 18.8), 1.4, "x", false],
		[Vector2(-14.4, 18.8), 1.4, "x", false],
		[Vector2(-25.25, 21.2), 1.4, "x", false],
		[Vector2(-17.75, 21.2), 1.4, "x", false],
		[Vector2(-12.5, 21.2), 1.4, "x", false],
	]
	blocks.append({"r": Vector4(-9.45, -24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, -12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, 0.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, 12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, 24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, -24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, -12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, 0.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, 12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, 24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -14.6, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -14.6, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -14.6, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -19.4, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -19.4, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -19.4, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -24.2, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -24.2, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -24.2, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -29.05, 0.18, 0.9), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -29.05, 0.18, 0.9), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -29.05, 0.18, 0.9), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-26.4, -10.85, 6.4, 1.1), "h": 1.0, "color": steel, "mat": "wood"})
	blocks.append({"r": Vector4(28.9, 0.0, 1.6, 8.0), "h": 1.0, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(13.8, 8.1, 2.6, 1.0), "h": 0.95, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-22.0, -6.0, 2.8, 1.0), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.0, -2.6, 2.8, 1.0), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.0, 0.8, 2.8, 1.0), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-29.35, -4.8, 0.7, 7.6), "h": 0.4, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-28.9, 6.7, 1.4, 3.0), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(29.0, -20.0, 1.4, 8.0), "h": 2.0, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(13.9, -29.3, 3.4, 0.8), "h": 0.95, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(12.8, 24.2, 1.8, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(12.8, 27.4, 1.8, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(20.25, 29.39, 5.3, 0.62), "h": 0.92, "color": cream, "mat": "painted"})
	blocks.append({"r": Vector4(19.8, 25.0, 1.2, 1.2), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(24.7, 28.2, 1.6, 0.8), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(27.7, 28.2, 1.6, 0.8), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(22.35, 10.6, 2.0, 0.7), "h": 0.62, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(26.05, 13.3, 0.6, 2.0), "h": 0.92, "color": cream, "mat": "painted"})
	blocks.append({"r": Vector4(29.1, 12.4, 1.0, 1.0), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(25.6, 16.6, 1.2, 1.7), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-25.0, 25.425, 1.1, 0.65), "h": 0.45, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.1, 22.7, 1.0, 1.0), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.75, 29.3, 5.3, 0.8), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-14.6, 25.9, 0.6, 7.0), "h": 0.4, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-10.5, 25.9, 0.6, 7.0), "h": 0.4, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-24.6, 10.5, 2.4, 0.6), "h": 0.9, "color": steel_dark, "mat": "metal", "table": true})
	blocks.append({"r": Vector4(-12.1, 10.55, 3.8, 0.6), "h": 0.9, "color": steel_dark, "mat": "metal", "table": true})
	platforms.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-29.35, -4.8, 0.7, 7.6), "y": 1.05, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-29.35, -4.8, 0.7, 7.6), "y": 1.75, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-14.6, 25.9, 0.6, 7.0), "y": 1.05, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-14.6, 25.9, 0.6, 7.0), "y": 1.75, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-10.5, 25.9, 0.6, 7.0), "y": 1.05, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-10.5, 25.9, 0.6, 7.0), "y": 1.75, "t": 0.08, "color": steel, "mat": "metal"})
	panels.append([Vector3(16.25, 1.0, 11.45), Vector3(2.4, 2.0, 0.05), stall_col, "look:stall"])
	panels.append([Vector3(16.25, 1.0, 12.9), Vector3(2.4, 2.0, 0.05), stall_col, "look:stall"])
	panels.append([Vector3(16.25, 1.0, 15.85), Vector3(2.4, 2.0, 0.05), stall_col, "look:stall"])
	panels.append([Vector3(16.25, 1.0, 17.3), Vector3(2.4, 2.0, 0.05), stall_col, "look:stall"])
	# Visual stock on rack boards between and above the decoys (not collidable, not decoys).
	dressing.append([133, Vector3(-5.3, 0.15, 14.04), 267.9])
	dressing.append([133, Vector3(-5.3, 0.89, 14.04), 270.7])
	dressing.append([59, Vector3(-5.3, 1.59, 12.76), 267.1])
	dressing.append([47, Vector3(-5.3, 2.29, 12.76), 89.1])
	dressing.append([49, Vector3(-5.3, 2.29, 14.04), 90.0])
	dressing.append([1, Vector3(-4.7, 0.15, 14.04), 85.3])
	dressing.append([59, Vector3(-4.7, 0.89, 12.76), 85.3])
	dressing.append([132, Vector3(-4.7, 0.89, 14.04), 93.1])
	dressing.append([1, Vector3(-4.7, 1.59, 12.76), 92.6])
	dressing.append([47, Vector3(-4.7, 2.29, 12.76), 92.4])
	dressing.append([49, Vector3(-4.7, 2.29, 14.04), 95.4])
	dressing.append([133, Vector3(-5.3, 0.15, 15.56), 270.8])
	dressing.append([50, Vector3(-5.3, 1.59, 15.56), 269.4])
	dressing.append([49, Vector3(-5.3, 2.29, 15.56), 84.3])
	dressing.append([59, Vector3(-5.3, 2.29, 16.84), 84.5])
	dressing.append([49, Vector3(-4.7, 2.29, 15.56), 95.0])
	dressing.append([59, Vector3(-4.7, 2.29, 16.84), 92.4])
	dressing.append([1, Vector3(-5.3, 0.15, 23.16), 268.5])
	dressing.append([133, Vector3(-5.3, 0.15, 24.44), 268.1])
	dressing.append([133, Vector3(-5.3, 0.89, 24.44), 275.5])
	dressing.append([47, Vector3(-5.3, 2.29, 23.16), 85.9])
	dressing.append([49, Vector3(-5.3, 2.29, 24.44), 90.2])
	dressing.append([1, Vector3(-4.7, 1.59, 23.16), 84.3])
	dressing.append([47, Vector3(-4.7, 2.29, 23.16), 89.1])
	dressing.append([49, Vector3(-4.7, 2.29, 24.44), 95.1])
	dressing.append([1, Vector3(-5.3, 0.15, 27.24), 269.8])
	dressing.append([133, Vector3(-5.3, 0.89, 25.96), 271.2])
	dressing.append([129, Vector3(-5.3, 0.89, 27.24), 274.3])
	dressing.append([59, Vector3(-5.3, 1.59, 27.24), 264.2])
	dressing.append([49, Vector3(-5.3, 2.29, 25.96), 97.2])
	dressing.append([59, Vector3(-5.3, 2.29, 27.24), 89.4])
	dressing.append([132, Vector3(-4.7, 0.89, 25.96), 93.2])
	dressing.append([59, Vector3(-4.7, 0.89, 27.24), 88.6])
	dressing.append([1, Vector3(-4.7, 1.59, 25.96), 91.6])
	dressing.append([1, Vector3(-4.7, 1.59, 27.24), 84.9])
	dressing.append([49, Vector3(-4.7, 2.29, 25.96), 88.6])
	dressing.append([59, Vector3(-4.7, 2.29, 27.24), 84.9])
	dressing.append([133, Vector3(-5.3, 0.15, -25.96), 271.8])
	dressing.append([129, Vector3(-5.3, 0.89, -27.24), 265.0])
	dressing.append([133, Vector3(-5.3, 0.89, -25.96), 267.4])
	dressing.append([59, Vector3(-5.3, 1.59, -27.24), 270.0])
	dressing.append([47, Vector3(-5.3, 2.29, -27.24), 97.4])
	dressing.append([49, Vector3(-5.3, 2.29, -25.96), 89.6])
	dressing.append([59, Vector3(-4.7, 0.15, -27.24), 92.9])
	dressing.append([1, Vector3(-4.7, 0.15, -25.96), 92.4])
	dressing.append([132, Vector3(-4.7, 0.89, -25.96), 91.1])
	dressing.append([1, Vector3(-4.7, 1.59, -27.24), 94.3])
	dressing.append([47, Vector3(-4.7, 2.29, -27.24), 87.4])
	dressing.append([49, Vector3(-4.7, 2.29, -25.96), 87.1])
	dressing.append([133, Vector3(-5.3, 0.15, -24.44), 273.7])
	dressing.append([50, Vector3(-5.3, 1.59, -24.44), 269.2])
	dressing.append([59, Vector3(-5.3, 1.59, -23.16), 267.0])
	dressing.append([49, Vector3(-5.3, 2.29, -24.44), 82.8])
	dressing.append([59, Vector3(-5.3, 2.29, -23.16), 94.0])
	dressing.append([132, Vector3(-4.7, 0.89, -24.44), 85.2])
	dressing.append([1, Vector3(-4.7, 1.59, -24.44), 96.0])
	dressing.append([49, Vector3(-4.7, 2.29, -24.44), 84.5])
	dressing.append([59, Vector3(-4.7, 2.29, -23.16), 86.3])
	dressing.append([1, Vector3(-5.3, 0.15, -16.84), 275.9])
	dressing.append([133, Vector3(-5.3, 0.15, -15.56), 267.0])
	dressing.append([59, Vector3(-5.3, 1.59, -16.84), 267.5])
	dressing.append([47, Vector3(-5.3, 2.29, -16.84), 93.1])
	dressing.append([49, Vector3(-5.3, 2.29, -15.56), 84.4])
	dressing.append([132, Vector3(-4.7, 0.89, -15.56), 87.1])
	dressing.append([47, Vector3(-4.7, 2.29, -16.84), 95.9])
	dressing.append([49, Vector3(-4.7, 2.29, -15.56), 91.7])
	dressing.append([1, Vector3(-5.3, 0.15, -12.76), 275.6])
	dressing.append([59, Vector3(-5.3, 1.59, -12.76), 269.6])
	dressing.append([49, Vector3(-5.3, 2.29, -14.04), 89.6])
	dressing.append([59, Vector3(-5.3, 2.29, -12.76), 96.4])
	dressing.append([1, Vector3(-4.7, 0.15, -14.04), 92.9])
	dressing.append([132, Vector3(-4.7, 0.89, -14.04), 85.6])
	dressing.append([1, Vector3(-4.7, 1.59, -12.76), 84.6])
	dressing.append([49, Vector3(-4.7, 2.29, -14.04), 96.0])
	dressing.append([59, Vector3(-4.7, 2.29, -12.76), 87.6])
	dressing.append([1, Vector3(-0.3, 0.15, 12.76), 265.3])
	dressing.append([129, Vector3(-0.3, 0.89, 12.76), 267.3])
	dressing.append([133, Vector3(-0.3, 0.89, 14.04), 271.3])
	dressing.append([47, Vector3(-0.3, 2.29, 12.76), 89.6])
	dressing.append([49, Vector3(-0.3, 2.29, 14.04), 88.5])
	dressing.append([1, Vector3(0.3, 1.59, 12.76), 90.1])
	dressing.append([1, Vector3(0.3, 1.59, 14.04), 91.7])
	dressing.append([47, Vector3(0.3, 2.29, 12.76), 92.2])
	dressing.append([49, Vector3(0.3, 2.29, 14.04), 95.2])
	dressing.append([1, Vector3(-0.3, 0.15, 16.84), 268.1])
	dressing.append([129, Vector3(-0.3, 0.89, 16.84), 265.6])
	dressing.append([49, Vector3(-0.3, 2.29, 15.56), 86.5])
	dressing.append([59, Vector3(-0.3, 2.29, 16.84), 92.3])
	dressing.append([49, Vector3(0.3, 2.29, 15.56), 97.6])
	dressing.append([59, Vector3(0.3, 2.29, 16.84), 96.0])
	dressing.append([133, Vector3(-0.3, 0.15, 24.44), 275.3])
	dressing.append([129, Vector3(-0.3, 0.89, 23.16), 267.6])
	dressing.append([133, Vector3(-0.3, 0.89, 24.44), 274.9])
	dressing.append([59, Vector3(-0.3, 1.59, 23.16), 268.8])
	dressing.append([50, Vector3(-0.3, 1.59, 24.44), 269.6])
	dressing.append([47, Vector3(-0.3, 2.29, 23.16), 85.5])
	dressing.append([49, Vector3(-0.3, 2.29, 24.44), 91.4])
	dressing.append([59, Vector3(0.3, 0.15, 23.16), 84.3])
	dressing.append([59, Vector3(0.3, 0.89, 23.16), 90.3])
	dressing.append([1, Vector3(0.3, 1.59, 23.16), 84.1])
	dressing.append([1, Vector3(0.3, 1.59, 24.44), 92.0])
	dressing.append([47, Vector3(0.3, 2.29, 23.16), 88.3])
	dressing.append([49, Vector3(0.3, 2.29, 24.44), 94.0])
	dressing.append([1, Vector3(-0.3, 0.15, 27.24), 269.9])
	dressing.append([133, Vector3(-0.3, 0.89, 25.96), 264.7])
	dressing.append([129, Vector3(-0.3, 0.89, 27.24), 269.6])
	dressing.append([49, Vector3(-0.3, 2.29, 25.96), 84.3])
	dressing.append([59, Vector3(-0.3, 2.29, 27.24), 98.0])
	dressing.append([1, Vector3(0.3, 0.15, 25.96), 91.5])
	dressing.append([59, Vector3(0.3, 0.15, 27.24), 87.7])
	dressing.append([59, Vector3(0.3, 0.89, 27.24), 91.4])
	dressing.append([49, Vector3(0.3, 2.29, 25.96), 90.2])
	dressing.append([59, Vector3(0.3, 2.29, 27.24), 94.6])
	dressing.append([133, Vector3(-0.3, 0.15, -25.96), 274.8])
	dressing.append([50, Vector3(-0.3, 1.59, -25.96), 271.2])
	dressing.append([47, Vector3(-0.3, 2.29, -27.24), 84.8])
	dressing.append([49, Vector3(-0.3, 2.29, -25.96), 87.5])
	dressing.append([1, Vector3(0.3, 0.15, -25.96), 88.1])
	dressing.append([1, Vector3(0.3, 1.59, -25.96), 88.8])
	dressing.append([47, Vector3(0.3, 2.29, -27.24), 94.3])
	dressing.append([49, Vector3(0.3, 2.29, -25.96), 87.8])
	dressing.append([1, Vector3(-0.3, 0.15, -23.16), 275.9])
	dressing.append([133, Vector3(-0.3, 0.89, -24.44), 270.1])
	dressing.append([50, Vector3(-0.3, 1.59, -24.44), 270.6])
	dressing.append([59, Vector3(-0.3, 1.59, -23.16), 270.0])
	dressing.append([49, Vector3(-0.3, 2.29, -24.44), 84.1])
	dressing.append([59, Vector3(-0.3, 2.29, -23.16), 96.4])
	dressing.append([1, Vector3(0.3, 0.15, -24.44), 89.9])
	dressing.append([59, Vector3(0.3, 0.15, -23.16), 84.3])
	dressing.append([59, Vector3(0.3, 0.89, -23.16), 93.4])
	dressing.append([1, Vector3(0.3, 1.59, -24.44), 94.4])
	dressing.append([49, Vector3(0.3, 2.29, -24.44), 86.7])
	dressing.append([59, Vector3(0.3, 2.29, -23.16), 83.0])
	dressing.append([133, Vector3(-0.3, 0.89, -15.56), 264.3])
	dressing.append([47, Vector3(-0.3, 2.29, -16.84), 83.3])
	dressing.append([49, Vector3(-0.3, 2.29, -15.56), 87.1])
	dressing.append([59, Vector3(0.3, 0.15, -16.84), 84.1])
	dressing.append([59, Vector3(0.3, 0.89, -16.84), 84.2])
	dressing.append([132, Vector3(0.3, 0.89, -15.56), 93.5])
	dressing.append([47, Vector3(0.3, 2.29, -16.84), 97.1])
	dressing.append([49, Vector3(0.3, 2.29, -15.56), 97.4])
	dressing.append([1, Vector3(-0.3, 0.15, -12.76), 265.4])
	dressing.append([129, Vector3(-0.3, 0.89, -12.76), 266.3])
	dressing.append([50, Vector3(-0.3, 1.59, -14.04), 267.9])
	dressing.append([49, Vector3(-0.3, 2.29, -14.04), 82.9])
	dressing.append([59, Vector3(-0.3, 2.29, -12.76), 93.6])
	dressing.append([1, Vector3(0.3, 1.59, -14.04), 86.1])
	dressing.append([49, Vector3(0.3, 2.29, -14.04), 85.7])
	dressing.append([59, Vector3(0.3, 2.29, -12.76), 87.1])
	dressing.append([1, Vector3(4.7, 0.15, 12.76), 271.6])
	dressing.append([133, Vector3(4.7, 0.15, 14.04), 269.2])
	dressing.append([133, Vector3(4.7, 0.89, 14.04), 275.0])
	dressing.append([59, Vector3(4.7, 1.59, 12.76), 272.8])
	dressing.append([50, Vector3(4.7, 1.59, 14.04), 274.5])
	dressing.append([47, Vector3(4.7, 2.29, 12.76), 89.6])
	dressing.append([49, Vector3(4.7, 2.29, 14.04), 93.9])
	dressing.append([132, Vector3(5.3, 0.89, 14.04), 94.4])
	dressing.append([1, Vector3(5.3, 1.59, 14.04), 90.0])
	dressing.append([47, Vector3(5.3, 2.29, 12.76), 88.3])
	dressing.append([49, Vector3(5.3, 2.29, 14.04), 88.4])
	dressing.append([129, Vector3(4.7, 0.89, 16.84), 273.6])
	dressing.append([49, Vector3(4.7, 2.29, 15.56), 88.7])
	dressing.append([59, Vector3(4.7, 2.29, 16.84), 91.2])
	dressing.append([1, Vector3(5.3, 0.15, 15.56), 94.8])
	dressing.append([59, Vector3(5.3, 0.15, 16.84), 90.4])
	dressing.append([1, Vector3(5.3, 1.59, 16.84), 92.7])
	dressing.append([49, Vector3(5.3, 2.29, 15.56), 84.5])
	dressing.append([59, Vector3(5.3, 2.29, 16.84), 84.6])
	dressing.append([133, Vector3(4.7, 0.15, 24.44), 271.1])
	dressing.append([129, Vector3(4.7, 0.89, 23.16), 269.7])
	dressing.append([133, Vector3(4.7, 0.89, 24.44), 274.6])
	dressing.append([47, Vector3(4.7, 2.29, 23.16), 86.0])
	dressing.append([49, Vector3(4.7, 2.29, 24.44), 85.5])
	dressing.append([59, Vector3(5.3, 0.15, 23.16), 95.6])
	dressing.append([132, Vector3(5.3, 0.89, 24.44), 84.8])
	dressing.append([1, Vector3(5.3, 1.59, 23.16), 84.6])
	dressing.append([47, Vector3(5.3, 2.29, 23.16), 96.1])
	dressing.append([49, Vector3(5.3, 2.29, 24.44), 94.4])
	dressing.append([133, Vector3(4.7, 0.89, 25.96), 267.0])
	dressing.append([50, Vector3(4.7, 1.59, 25.96), 268.6])
	dressing.append([59, Vector3(4.7, 1.59, 27.24), 272.2])
	dressing.append([49, Vector3(4.7, 2.29, 25.96), 85.7])
	dressing.append([59, Vector3(4.7, 2.29, 27.24), 93.5])
	dressing.append([59, Vector3(5.3, 0.15, 27.24), 95.0])
	dressing.append([1, Vector3(5.3, 1.59, 25.96), 95.4])
	dressing.append([49, Vector3(5.3, 2.29, 25.96), 96.8])
	dressing.append([59, Vector3(5.3, 2.29, 27.24), 88.1])
	dressing.append([1, Vector3(4.7, 0.15, -27.24), 264.7])
	dressing.append([133, Vector3(4.7, 0.15, -25.96), 266.2])
	dressing.append([129, Vector3(4.7, 0.89, -27.24), 271.9])
	dressing.append([59, Vector3(4.7, 1.59, -27.24), 265.3])
	dressing.append([50, Vector3(4.7, 1.59, -25.96), 270.7])
	dressing.append([47, Vector3(4.7, 2.29, -27.24), 97.5])
	dressing.append([49, Vector3(4.7, 2.29, -25.96), 88.5])
	dressing.append([59, Vector3(5.3, 0.15, -27.24), 89.6])
	dressing.append([59, Vector3(5.3, 0.89, -27.24), 92.1])
	dressing.append([1, Vector3(5.3, 1.59, -27.24), 92.9])
	dressing.append([1, Vector3(5.3, 1.59, -25.96), 85.8])
	dressing.append([47, Vector3(5.3, 2.29, -27.24), 85.4])
	dressing.append([49, Vector3(5.3, 2.29, -25.96), 87.0])
	dressing.append([1, Vector3(4.7, 0.15, -23.16), 272.5])
	dressing.append([49, Vector3(4.7, 2.29, -24.44), 91.0])
	dressing.append([59, Vector3(4.7, 2.29, -23.16), 83.1])
	dressing.append([132, Vector3(5.3, 0.89, -24.44), 95.4])
	dressing.append([49, Vector3(5.3, 2.29, -24.44), 94.8])
	dressing.append([59, Vector3(5.3, 2.29, -23.16), 86.2])
	dressing.append([133, Vector3(4.7, 0.15, -15.56), 266.0])
	dressing.append([129, Vector3(4.7, 0.89, -16.84), 264.3])
	dressing.append([59, Vector3(4.7, 1.59, -16.84), 271.9])
	dressing.append([47, Vector3(4.7, 2.29, -16.84), 88.1])
	dressing.append([49, Vector3(4.7, 2.29, -15.56), 88.2])
	dressing.append([59, Vector3(5.3, 0.15, -16.84), 87.6])
	dressing.append([1, Vector3(5.3, 0.15, -15.56), 93.5])
	dressing.append([59, Vector3(5.3, 0.89, -16.84), 86.9])
	dressing.append([1, Vector3(5.3, 1.59, -15.56), 92.7])
	dressing.append([47, Vector3(5.3, 2.29, -16.84), 84.7])
	dressing.append([49, Vector3(5.3, 2.29, -15.56), 94.3])
	dressing.append([1, Vector3(4.7, 0.15, -12.76), 270.6])
	dressing.append([133, Vector3(4.7, 0.89, -14.04), 265.7])
	dressing.append([129, Vector3(4.7, 0.89, -12.76), 273.2])
	dressing.append([50, Vector3(4.7, 1.59, -14.04), 271.8])
	dressing.append([49, Vector3(4.7, 2.29, -14.04), 82.8])
	dressing.append([59, Vector3(4.7, 2.29, -12.76), 94.0])
	dressing.append([1, Vector3(5.3, 0.15, -14.04), 95.8])
	dressing.append([1, Vector3(5.3, 1.59, -14.04), 88.3])
	dressing.append([49, Vector3(5.3, 2.29, -14.04), 87.9])
	dressing.append([59, Vector3(5.3, 2.29, -12.76), 83.2])
	dressing.append([133, Vector3(-23.687, 0.15, -14.9), 175.4])
	dressing.append([1, Vector3(-22.66, 0.15, -14.9), 176.5])
	dressing.append([133, Vector3(-26.767, 0.89, -14.9), 176.2])
	dressing.append([133, Vector3(-24.713, 0.89, -14.9), 177.9])
	dressing.append([129, Vector3(-23.687, 0.89, -14.9), 175.6])
	dressing.append([133, Vector3(-22.66, 0.89, -14.9), 182.4])
	dressing.append([50, Vector3(-25.74, 1.59, -14.9), 175.2])
	dressing.append([59, Vector3(-22.66, 1.59, -14.9), 178.5])
	dressing.append([50, Vector3(-21.633, 1.59, -14.9), 184.0])
	dressing.append([47, Vector3(-26.767, 2.29, -14.9), 5.0])
	dressing.append([49, Vector3(-25.74, 2.29, -14.9), -2.6])
	dressing.append([59, Vector3(-24.713, 2.29, -14.9), -7.3])
	dressing.append([47, Vector3(-23.687, 2.29, -14.9), -6.6])
	dressing.append([49, Vector3(-22.66, 2.29, -14.9), 7.9])
	dressing.append([59, Vector3(-21.633, 2.29, -14.9), 6.5])
	dressing.append([59, Vector3(-23.687, 0.15, -14.3), -3.7])
	dressing.append([59, Vector3(-21.633, 0.15, -14.3), 2.5])
	dressing.append([59, Vector3(-26.767, 0.89, -14.3), 1.3])
	dressing.append([1, Vector3(-22.66, 1.59, -14.3), -3.5])
	dressing.append([1, Vector3(-21.633, 1.59, -14.3), 4.5])
	dressing.append([47, Vector3(-26.767, 2.29, -14.3), -6.4])
	dressing.append([49, Vector3(-25.74, 2.29, -14.3), -2.2])
	dressing.append([59, Vector3(-24.713, 2.29, -14.3), 6.6])
	dressing.append([47, Vector3(-23.687, 2.29, -14.3), 2.0])
	dressing.append([49, Vector3(-22.66, 2.29, -14.3), 7.7])
	dressing.append([59, Vector3(-21.633, 2.29, -14.3), -6.6])
	dressing.append([133, Vector3(-20.367, 0.15, -14.9), 184.4])
	dressing.append([1, Vector3(-19.34, 0.15, -14.9), 177.1])
	dressing.append([1, Vector3(-17.287, 0.15, -14.9), 183.0])
	dressing.append([133, Vector3(-16.26, 0.15, -14.9), 183.6])
	dressing.append([1, Vector3(-15.233, 0.15, -14.9), 175.2])
	dressing.append([129, Vector3(-18.313, 0.89, -14.9), 177.9])
	dressing.append([133, Vector3(-17.287, 0.89, -14.9), 180.7])
	dressing.append([129, Vector3(-16.26, 0.89, -14.9), 182.4])
	dressing.append([59, Vector3(-19.34, 1.59, -14.9), 180.1])
	dressing.append([59, Vector3(-17.287, 1.59, -14.9), 179.3])
	dressing.append([49, Vector3(-20.367, 2.29, -14.9), 6.9])
	dressing.append([59, Vector3(-19.34, 2.29, -14.9), -7.2])
	dressing.append([47, Vector3(-18.313, 2.29, -14.9), -1.8])
	dressing.append([49, Vector3(-17.287, 2.29, -14.9), -1.5])
	dressing.append([59, Vector3(-16.26, 2.29, -14.9), 7.6])
	dressing.append([47, Vector3(-15.233, 2.29, -14.9), -4.4])
	dressing.append([59, Vector3(-20.367, 0.15, -14.3), -1.3])
	dressing.append([1, Vector3(-19.34, 0.15, -14.3), 0.0])
	dressing.append([59, Vector3(-18.313, 0.15, -14.3), -0.9])
	dressing.append([1, Vector3(-17.287, 0.15, -14.3), 4.4])
	dressing.append([59, Vector3(-16.26, 0.15, -14.3), -2.8])
	dressing.append([132, Vector3(-20.367, 0.89, -14.3), 0.5])
	dressing.append([59, Vector3(-19.34, 0.89, -14.3), -0.2])
	dressing.append([132, Vector3(-18.313, 0.89, -14.3), -3.2])
	dressing.append([132, Vector3(-16.26, 0.89, -14.3), -4.4])
	dressing.append([59, Vector3(-15.233, 0.89, -14.3), -4.3])
	dressing.append([1, Vector3(-20.367, 1.59, -14.3), 3.5])
	dressing.append([1, Vector3(-18.313, 1.59, -14.3), -4.5])
	dressing.append([1, Vector3(-15.233, 1.59, -14.3), -1.5])
	dressing.append([49, Vector3(-20.367, 2.29, -14.3), -6.8])
	dressing.append([59, Vector3(-19.34, 2.29, -14.3), -0.6])
	dressing.append([47, Vector3(-18.313, 2.29, -14.3), -6.8])
	dressing.append([49, Vector3(-17.287, 2.29, -14.3), 7.8])
	dressing.append([59, Vector3(-16.26, 2.29, -14.3), -1.0])
	dressing.append([47, Vector3(-15.233, 2.29, -14.3), 0.6])
	dressing.append([1, Vector3(-26.767, 0.15, -19.7), 179.5])
	dressing.append([133, Vector3(-25.74, 0.15, -19.7), 177.3])
	dressing.append([133, Vector3(-23.687, 0.15, -19.7), 180.9])
	dressing.append([129, Vector3(-25.74, 0.89, -19.7), 176.8])
	dressing.append([133, Vector3(-22.66, 0.89, -19.7), 178.3])
	dressing.append([129, Vector3(-21.633, 0.89, -19.7), 178.9])
	dressing.append([59, Vector3(-26.767, 1.59, -19.7), 181.3])
	dressing.append([59, Vector3(-24.713, 1.59, -19.7), 183.4])
	dressing.append([50, Vector3(-21.633, 1.59, -19.7), 181.3])
	dressing.append([47, Vector3(-26.767, 2.29, -19.7), 5.6])
	dressing.append([49, Vector3(-25.74, 2.29, -19.7), -0.1])
	dressing.append([59, Vector3(-24.713, 2.29, -19.7), -3.5])
	dressing.append([47, Vector3(-23.687, 2.29, -19.7), -4.7])
	dressing.append([49, Vector3(-22.66, 2.29, -19.7), 4.9])
	dressing.append([59, Vector3(-21.633, 2.29, -19.7), -6.0])
	dressing.append([1, Vector3(-26.767, 0.15, -19.1), 3.4])
	dressing.append([1, Vector3(-24.713, 0.15, -19.1), -2.9])
	dressing.append([1, Vector3(-22.66, 0.15, -19.1), 4.2])
	dressing.append([59, Vector3(-21.633, 0.15, -19.1), -4.2])
	dressing.append([59, Vector3(-26.767, 0.89, -19.1), -5.9])
	dressing.append([59, Vector3(-24.713, 0.89, -19.1), 5.2])
	dressing.append([59, Vector3(-22.66, 0.89, -19.1), -0.2])
	dressing.append([132, Vector3(-21.633, 0.89, -19.1), -5.1])
	dressing.append([1, Vector3(-26.767, 1.59, -19.1), 4.3])
	dressing.append([1, Vector3(-25.74, 1.59, -19.1), 4.3])
	dressing.append([47, Vector3(-26.767, 2.29, -19.1), -1.9])
	dressing.append([49, Vector3(-25.74, 2.29, -19.1), 2.9])
	dressing.append([59, Vector3(-24.713, 2.29, -19.1), 6.3])
	dressing.append([47, Vector3(-23.687, 2.29, -19.1), -1.8])
	dressing.append([49, Vector3(-22.66, 2.29, -19.1), 1.4])
	dressing.append([59, Vector3(-21.633, 2.29, -19.1), -4.2])
	dressing.append([133, Vector3(-17.287, 0.89, -19.7), 185.9])
	dressing.append([133, Vector3(-15.233, 0.89, -19.7), 184.5])
	dressing.append([50, Vector3(-20.367, 1.59, -19.7), 183.7])
	dressing.append([59, Vector3(-19.34, 1.59, -19.7), 184.9])
	dressing.append([50, Vector3(-16.26, 1.59, -19.7), 178.2])
	dressing.append([59, Vector3(-15.233, 1.59, -19.7), 176.3])
	dressing.append([49, Vector3(-20.367, 2.29, -19.7), -7.8])
	dressing.append([59, Vector3(-19.34, 2.29, -19.7), -4.7])
	dressing.append([47, Vector3(-18.313, 2.29, -19.7), 0.7])
	dressing.append([49, Vector3(-17.287, 2.29, -19.7), 5.5])
	dressing.append([59, Vector3(-16.26, 2.29, -19.7), 6.7])
	dressing.append([47, Vector3(-15.233, 2.29, -19.7), 3.0])
	dressing.append([59, Vector3(-16.26, 0.15, -19.1), -4.8])
	dressing.append([1, Vector3(-15.233, 0.15, -19.1), 4.8])
	dressing.append([132, Vector3(-20.367, 0.89, -19.1), -0.5])
	dressing.append([59, Vector3(-19.34, 0.89, -19.1), 2.9])
	dressing.append([132, Vector3(-18.313, 0.89, -19.1), -3.6])
	dressing.append([132, Vector3(-16.26, 0.89, -19.1), -1.9])
	dressing.append([1, Vector3(-18.313, 1.59, -19.1), 4.3])
	dressing.append([1, Vector3(-15.233, 1.59, -19.1), 0.1])
	dressing.append([49, Vector3(-20.367, 2.29, -19.1), 5.6])
	dressing.append([59, Vector3(-19.34, 2.29, -19.1), 6.6])
	dressing.append([47, Vector3(-18.313, 2.29, -19.1), 3.4])
	dressing.append([49, Vector3(-17.287, 2.29, -19.1), -5.9])
	dressing.append([59, Vector3(-16.26, 2.29, -19.1), 6.6])
	dressing.append([47, Vector3(-15.233, 2.29, -19.1), -4.3])
	dressing.append([1, Vector3(-26.767, 0.15, -24.5), 177.6])
	dressing.append([133, Vector3(-25.74, 0.15, -24.5), 184.6])
	dressing.append([1, Vector3(-24.713, 0.15, -24.5), 181.6])
	dressing.append([133, Vector3(-23.687, 0.15, -24.5), 180.7])
	dressing.append([133, Vector3(-21.633, 0.15, -24.5), 179.1])
	dressing.append([133, Vector3(-26.767, 0.89, -24.5), 174.6])
	dressing.append([129, Vector3(-25.74, 0.89, -24.5), 174.3])
	dressing.append([129, Vector3(-23.687, 0.89, -24.5), 181.8])
	dressing.append([133, Vector3(-22.66, 0.89, -24.5), 179.2])
	dressing.append([129, Vector3(-21.633, 0.89, -24.5), 179.2])
	dressing.append([59, Vector3(-26.767, 1.59, -24.5), 183.8])
	dressing.append([50, Vector3(-25.74, 1.59, -24.5), 174.2])
	dressing.append([50, Vector3(-23.687, 1.59, -24.5), 185.4])
	dressing.append([50, Vector3(-21.633, 1.59, -24.5), 175.0])
	dressing.append([47, Vector3(-26.767, 2.29, -24.5), -7.9])
	dressing.append([49, Vector3(-25.74, 2.29, -24.5), -5.5])
	dressing.append([59, Vector3(-24.713, 2.29, -24.5), -4.3])
	dressing.append([47, Vector3(-23.687, 2.29, -24.5), 0.6])
	dressing.append([49, Vector3(-22.66, 2.29, -24.5), 1.7])
	dressing.append([59, Vector3(-21.633, 2.29, -24.5), 2.9])
	dressing.append([1, Vector3(-26.767, 0.15, -23.9), -0.3])
	dressing.append([59, Vector3(-25.74, 0.15, -23.9), -5.7])
	dressing.append([1, Vector3(-24.713, 0.15, -23.9), 0.5])
	dressing.append([59, Vector3(-24.713, 0.89, -23.9), -2.8])
	dressing.append([59, Vector3(-22.66, 0.89, -23.9), -5.9])
	dressing.append([1, Vector3(-26.767, 1.59, -23.9), 3.0])
	dressing.append([1, Vector3(-25.74, 1.59, -23.9), -4.1])
	dressing.append([1, Vector3(-24.713, 1.59, -23.9), -1.2])
	dressing.append([1, Vector3(-23.687, 1.59, -23.9), 3.0])
	dressing.append([1, Vector3(-22.66, 1.59, -23.9), 0.3])
	dressing.append([1, Vector3(-21.633, 1.59, -23.9), -5.1])
	dressing.append([47, Vector3(-26.767, 2.29, -23.9), 2.6])
	dressing.append([49, Vector3(-25.74, 2.29, -23.9), -6.8])
	dressing.append([59, Vector3(-24.713, 2.29, -23.9), 3.7])
	dressing.append([47, Vector3(-23.687, 2.29, -23.9), 7.5])
	dressing.append([49, Vector3(-22.66, 2.29, -23.9), 4.0])
	dressing.append([59, Vector3(-21.633, 2.29, -23.9), 6.0])
	dressing.append([133, Vector3(-16.26, 0.15, -24.5), 178.7])
	dressing.append([1, Vector3(-15.233, 0.15, -24.5), 183.6])
	dressing.append([133, Vector3(-19.34, 0.89, -24.5), 183.9])
	dressing.append([129, Vector3(-18.313, 0.89, -24.5), 177.4])
	dressing.append([133, Vector3(-15.233, 0.89, -24.5), 181.8])
	dressing.append([50, Vector3(-20.367, 1.59, -24.5), 176.0])
	dressing.append([59, Vector3(-19.34, 1.59, -24.5), 184.7])
	dressing.append([50, Vector3(-18.313, 1.59, -24.5), 178.9])
	dressing.append([50, Vector3(-16.26, 1.59, -24.5), 177.5])
	dressing.append([49, Vector3(-20.367, 2.29, -24.5), -0.3])
	dressing.append([59, Vector3(-19.34, 2.29, -24.5), -0.7])
	dressing.append([47, Vector3(-18.313, 2.29, -24.5), -0.7])
	dressing.append([49, Vector3(-17.287, 2.29, -24.5), -3.7])
	dressing.append([59, Vector3(-16.26, 2.29, -24.5), -2.0])
	dressing.append([47, Vector3(-15.233, 2.29, -24.5), -6.0])
	dressing.append([1, Vector3(-19.34, 0.15, -23.9), -4.6])
	dressing.append([1, Vector3(-15.233, 0.15, -23.9), -0.2])
	dressing.append([59, Vector3(-19.34, 0.89, -23.9), -1.0])
	dressing.append([132, Vector3(-18.313, 0.89, -23.9), 2.2])
	dressing.append([59, Vector3(-15.233, 0.89, -23.9), 1.3])
	dressing.append([1, Vector3(-20.367, 1.59, -23.9), 3.7])
	dressing.append([1, Vector3(-17.287, 1.59, -23.9), 4.0])
	dressing.append([1, Vector3(-16.26, 1.59, -23.9), 2.5])
	dressing.append([49, Vector3(-20.367, 2.29, -23.9), -2.0])
	dressing.append([59, Vector3(-19.34, 2.29, -23.9), 3.8])
	dressing.append([47, Vector3(-18.313, 2.29, -23.9), -4.5])
	dressing.append([49, Vector3(-17.287, 2.29, -23.9), -3.6])
	dressing.append([59, Vector3(-16.26, 2.29, -23.9), -2.1])
	dressing.append([47, Vector3(-15.233, 2.29, -23.9), 6.2])
	dressing.append([47, Vector3(-26.767, 0.15, -29.05), -1.7])
	dressing.append([47, Vector3(-22.66, 0.15, -29.05), -4.1])
	dressing.append([133, Vector3(-21.633, 0.15, -29.05), -4.9])
	dressing.append([133, Vector3(-24.713, 0.89, -29.05), -4.0])
	dressing.append([129, Vector3(-21.633, 0.89, -29.05), -0.1])
	dressing.append([50, Vector3(-25.74, 1.59, -29.05), -4.6])
	dressing.append([59, Vector3(-24.713, 1.59, -29.05), 6.0])
	dressing.append([59, Vector3(-22.66, 1.59, -29.05), -5.0])
	dressing.append([50, Vector3(-21.633, 1.59, -29.05), -4.1])
	dressing.append([47, Vector3(-26.767, 2.29, -29.05), -0.5])
	dressing.append([49, Vector3(-25.74, 2.29, -29.05), -6.6])
	dressing.append([59, Vector3(-24.713, 2.29, -29.05), 6.6])
	dressing.append([47, Vector3(-23.687, 2.29, -29.05), 3.2])
	dressing.append([49, Vector3(-22.66, 2.29, -29.05), 2.2])
	dressing.append([59, Vector3(-21.633, 2.29, -29.05), 1.5])
	dressing.append([59, Vector3(-19.34, 0.15, -29.05), 4.0])
	dressing.append([47, Vector3(-18.313, 0.15, -29.05), 4.4])
	dressing.append([47, Vector3(-16.26, 0.15, -29.05), 0.9])
	dressing.append([132, Vector3(-19.34, 0.89, -29.05), -0.4])
	dressing.append([59, Vector3(-18.313, 0.89, -29.05), -5.0])
	dressing.append([132, Vector3(-15.233, 0.89, -29.05), 3.4])
	dressing.append([1, Vector3(-19.34, 1.59, -29.05), -0.9])
	dressing.append([1, Vector3(-16.26, 1.59, -29.05), -4.3])
	dressing.append([1, Vector3(-15.233, 1.59, -29.05), -5.6])
	dressing.append([49, Vector3(-20.367, 2.29, -29.05), 2.8])
	dressing.append([59, Vector3(-19.34, 2.29, -29.05), -4.7])
	dressing.append([47, Vector3(-18.313, 2.29, -29.05), -1.7])
	dressing.append([49, Vector3(-17.287, 2.29, -29.05), 7.0])
	dressing.append([59, Vector3(-16.26, 2.29, -29.05), 2.1])
	dressing.append([47, Vector3(-15.233, 2.29, -29.05), -2.3])
	dressing.append([47, Vector3(-29.35, 1.79, -8.1), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -7.2), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -7.2), 90.0])
	dressing.append([47, Vector3(-29.35, 1.79, -6.3), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -5.4), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -5.4), 90.0])
	dressing.append([47, Vector3(-29.35, 1.79, -4.5), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -3.6), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -3.6), 90.0])
	dressing.append([47, Vector3(-29.35, 1.79, -2.7), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -1.6), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -1.6), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 22.85), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 22.85), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 23.7), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 24.55), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 24.55), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 25.4), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 26.25), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 26.25), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 27.1), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 27.95), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 27.95), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 28.8), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 22.85), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 22.85), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 23.7), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 24.55), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 24.55), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 25.4), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 26.25), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 26.25), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 27.1), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 27.95), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 27.95), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 28.8), 90.0])
	# Main hall: three double racks per half in 5.6 m bays; 3.7-3.8 m aisles; a cross aisle at the side doors
	_put(fixed, [
		[1, -5.3, 0.15, 12.76, 264.8], [detergent, -5.3, 0.89, 12.76, 268.1], [50, -5.3, 1.59, 14.04, 275.9], [archive, -4.7, 0.15, 12.76, 85.5],
		[1, -4.7, 1.59, 14.04, 85.5], [water_pack, -5.3, 0.89, 15.56, 266.1], [detergent, -5.3, 0.89, 16.84, 274.1], [archive, -5.3, 1.59, 16.84, 273.9],
		[1, -4.7, 0.15, 15.56, 95.8], [archive, -4.7, 0.15, 16.84, 93.5], [loo_roll, -4.7, 0.89, 15.56, 87.5], [archive, -4.7, 0.89, 16.84, 90.9],
		[1, -4.7, 1.59, 15.56, 86.9], [detergent, -5.3, 0.89, 23.16, 272.0], [50, -5.3, 1.59, 24.44, 269.5], [archive, -4.7, 0.15, 23.16, 86.3],
		[1, -4.7, 0.15, 24.44, 93.6], [archive, -4.7, 0.89, 23.16, 88.7], [loo_roll, -4.7, 0.89, 24.44, 85.5], [1, -4.7, 1.59, 24.44, 86.1],
		[50, -5.3, 1.59, 25.96, 274.5], [1, -4.7, 0.15, 25.96, 88.8], [archive, -4.7, 0.15, 27.24, 95.5], [50, -5.3, 1.59, -25.96, 264.9],
		[archive, -4.7, 0.89, -27.24, 95.1], [1, -4.7, 1.59, -25.96, 91.1], [detergent, -5.3, 0.89, -23.16, 266.6], [1, -4.7, 0.15, -24.44, 85.0],
		[archive, -4.7, 0.15, -23.16, 94.0], [archive, -4.7, 0.89, -23.16, 86.1], [1, -4.7, 1.59, -23.16, 95.1], [detergent, -5.3, 0.89, -16.84, 267.9],
		[water_pack, -5.3, 0.89, -15.56, 269.9], [50, -5.3, 1.59, -15.56, 274.2], [archive, -4.7, 0.15, -16.84, 88.6], [1, -4.7, 0.15, -15.56, 92.1],
		[archive, -4.7, 0.89, -16.84, 95.5], [1, -4.7, 1.59, -16.84, 93.5], [1, -4.7, 1.59, -15.56, 91.0], [water_pack, -5.3, 0.15, -14.04, 272.2],
		[water_pack, -5.3, 0.89, -14.04, 266.6], [detergent, -5.3, 0.89, -12.76, 271.2], [50, -5.3, 1.59, -14.04, 268.6], [archive, -4.7, 0.15, -12.76, 91.6],
		[archive, -4.7, 0.89, -12.76, 84.9], [1, -4.7, 1.59, -14.04, 93.1], [water_pack, -0.3, 0.15, 14.04, 271.7], [archive, -0.3, 1.59, 12.76, 273.9],
		[50, -0.3, 1.59, 14.04, 276.0], [archive, 0.3, 0.15, 12.76, 95.6], [1, 0.3, 0.15, 14.04, 86.3], [archive, 0.3, 0.89, 12.76, 94.5],
		[loo_roll, 0.3, 0.89, 14.04, 88.1], [water_pack, -0.3, 0.15, 15.56, 266.9], [water_pack, -0.3, 0.89, 15.56, 274.6], [archive, -0.3, 1.59, 16.84, 273.3],
		[1, 0.3, 0.15, 15.56, 93.3], [archive, 0.3, 0.15, 16.84, 93.4], [loo_roll, 0.3, 0.89, 15.56, 92.0], [archive, 0.3, 0.89, 16.84, 88.3],
		[1, 0.3, 1.59, 15.56, 86.5], [1, 0.3, 1.59, 16.84, 85.3], [water_pack, -0.3, 0.15, 25.96, 272.0], [50, -0.3, 1.59, 25.96, 271.6],
		[archive, -0.3, 1.59, 27.24, 269.0], [1, 0.3, 1.59, 27.24, 86.8], [1, -0.3, 0.15, -27.24, 268.1], [detergent, -0.3, 0.89, -27.24, 268.5],
		[water_pack, -0.3, 0.89, -25.96, 272.6], [archive, -0.3, 1.59, -27.24, 270.4], [archive, 0.3, 0.15, -27.24, 91.3], [archive, 0.3, 0.89, -27.24, 90.0],
		[loo_roll, 0.3, 0.89, -25.96, 90.7], [water_pack, -0.3, 0.15, -24.44, 271.8], [detergent, -0.3, 0.89, -23.16, 269.9], [loo_roll, 0.3, 0.89, -24.44, 91.7],
		[water_pack, -0.3, 0.15, -15.56, 272.1], [detergent, -0.3, 0.89, -16.84, 266.9], [50, -0.3, 1.59, -15.56, 273.0], [1, 0.3, 0.15, -15.56, 86.6],
		[1, 0.3, 1.59, -15.56, 94.2], [water_pack, -0.3, 0.15, -14.04, 264.5], [water_pack, -0.3, 0.89, -14.04, 270.3], [archive, 0.3, 0.15, -12.76, 94.7],
		[loo_roll, 0.3, 0.89, -14.04, 87.3], [archive, 0.3, 0.89, -12.76, 91.6], [1, 0.3, 1.59, -12.76, 91.4], [detergent, 4.7, 0.89, 12.76, 267.4],
		[archive, 5.3, 0.15, 12.76, 95.5], [1, 5.3, 1.59, 12.76, 91.8], [water_pack, 4.7, 0.15, 15.56, 266.4], [water_pack, 4.7, 0.89, 15.56, 271.8],
		[archive, 4.7, 1.59, 16.84, 270.8], [loo_roll, 5.3, 0.89, 15.56, 92.4], [archive, 5.3, 0.89, 16.84, 90.8], [1, 5.3, 1.59, 15.56, 93.8],
		[1, 4.7, 0.15, 23.16, 274.6], [archive, 4.7, 1.59, 23.16, 273.0], [50, 4.7, 1.59, 24.44, 275.2], [1, 5.3, 0.15, 24.44, 85.6],
		[archive, 5.3, 0.89, 23.16, 92.7], [1, 5.3, 1.59, 24.44, 87.3], [water_pack, 4.7, 0.15, 25.96, 264.4], [1, 4.7, 0.15, 27.24, 273.4],
		[detergent, 4.7, 0.89, 27.24, 264.3], [loo_roll, 5.3, 0.89, 25.96, 91.8], [archive, 5.3, 0.89, 27.24, 85.1], [1, 5.3, 1.59, 27.24, 87.5],
		[water_pack, 4.7, 0.89, -25.96, 275.8], [1, 5.3, 0.15, -25.96, 87.0], [loo_roll, 5.3, 0.89, -25.96, 86.1], [water_pack, 4.7, 0.15, -24.44, 270.3],
		[detergent, 4.7, 0.89, -23.16, 270.3], [1, 5.3, 0.15, -24.44, 93.4], [archive, 5.3, 0.15, -23.16, 85.1], [archive, 5.3, 0.89, -23.16, 91.7],
		[1, 5.3, 1.59, -24.44, 88.3], [1, 5.3, 1.59, -23.16, 88.5], [water_pack, 4.7, 0.89, -15.56, 266.3], [50, 4.7, 1.59, -15.56, 275.1],
		[loo_roll, 5.3, 0.89, -15.56, 88.6], [1, 5.3, 1.59, -16.84, 88.0], [water_pack, 4.7, 0.15, -14.04, 268.3], [archive, 4.7, 1.59, -12.76, 271.2],
		[archive, 5.3, 0.15, -12.76, 95.8], [loo_roll, 5.3, 0.89, -14.04, 91.1], [archive, 5.3, 0.89, -12.76, 85.7], [1, 5.3, 1.59, -12.76, 84.5],
		[48, -7.23, 0.0, -7.2, -0.9], [48, -5.97, 0.0, -7.2, 2.9], [47, -7.23, 0.45, -7.2, 2.9], [47, -7.23, 1.05, -7.2, -8.0],
		[1, -7.23, 1.65, -7.2, 5.8], [49, -5.97, 0.45, -7.2, 1.0], [48, 5.97, 0.0, -7.2, 3.0], [48, 7.23, 0.0, -7.2, -0.9],
		[water_pack, 5.77, 0.45, -7.42, -3.4], [water_pack, 6.17, 0.45, -7.42, 5.2], [water_pack, 5.77, 0.45, -6.98, -4.2], [water_pack, 6.17, 0.45, -6.98, 0.0],
		[2, 7.23, 0.45, -7.2, -15.0], [48, -7.23, 0.0, 8.3, 2.4], [48, -5.97, 0.0, 8.3, -2.8], [sacks, -7.23, 0.45, 8.1, 5.4],
		[sacks, -7.23, 0.45, 8.58, 0.0], [47, -5.97, 0.45, 8.3, 3.7], [1, -5.97, 1.05, 8.3, -9.7], [48, 5.97, 0.0, 8.3, 1.0],
		[48, 7.23, 0.0, 8.3, 2.0], [49, 5.97, 0.45, 8.3, 3.4], [49, 5.97, 1.25, 8.3, -1.7], [2, 7.23, 0.45, 8.3, 12.0],
		[134, -7.4, 0.0, 10.8, 86.7], [107, -2.5, 0.0, -14.6, 5.9], [102, 2.6, 0.0, 25.4, 175.1], [ladder, -3.9, 0.0, 15.0, 90.0],
		[ladder, 3.9, 0.0, -25.2, 270.0], [ladder, 1.1, 0.0, 13.2, 90.0], [94, 2.6, 0.0, -19.2, 26.7], [mop, 3.2, 0.0, -20.4, -3.7],
		[3, 1.9, 0.0, -21.0, 13.6], [3, 3.4, 0.0, -18.6, -5.3], [3, 1.8, 0.0, -18.2, -16.0], [54, -9.0, 0.0, -23.55, 90.0],
		[54, -9.0, 0.0, 12.45, 90.0], [54, -9.0, 0.0, 27.0, 90.0], [54, 9.0, 0.0, -12.45, 270.0], [6, -8.9, 0.0, -0.6, -3.1],
		[recycle, -8.9, 0.0, 0.6, 9.6], [recycle, 8.9, 0.0, 0.6, -1.1], [6, 8.9, 0.0, -0.6, 2.4], [recycle, 9.0, 0.0, 23.4, 7.5]
	])
	# Storage room: four racks (one on the back wall) with 3.6 m aisles, a sack corner and a packing bench
	_put(fixed, [
		[1, -26.77, 0.15, -14.9, 181.5], [water_pack, -25.74, 0.15, -14.9, 178.8], [water_pack, -21.63, 0.15, -14.9, 182.6], [detergent, -25.74, 0.89, -14.9, 183.8],
		[detergent, -21.63, 0.89, -14.9, 184.2], [archive, -26.77, 1.59, -14.9, 185.9], [archive, -24.71, 1.59, -14.9, 174.6], [50, -23.69, 1.59, -14.9, 175.0],
		[1, -26.77, 0.15, -14.3, 0.4], [archive, -25.74, 0.15, -14.3, -1.5], [1, -24.71, 0.15, -14.3, 3.8], [1, -22.66, 0.15, -14.3, 2.9],
		[loo_roll, -25.74, 0.89, -14.3, 3.6], [archive, -24.71, 0.89, -14.3, 0.9], [loo_roll, -23.69, 0.89, -14.3, -0.7], [1, -25.74, 1.59, -14.3, 0.0],
		[1, -24.71, 1.59, -14.3, -4.3], [water_pack, -18.31, 0.15, -14.9, 177.9], [detergent, -20.37, 0.89, -14.9, 179.0], [water_pack, -19.34, 0.89, -14.9, 178.2],
		[50, -20.37, 1.59, -14.9, 179.8], [50, -18.31, 1.59, -14.9, 174.4], [50, -16.26, 1.59, -14.9, 180.1], [archive, -15.23, 1.59, -14.9, 180.5],
		[1, -15.23, 0.15, -14.3, 3.8], [archive, -17.29, 0.89, -14.3, -0.2], [1, -19.34, 1.59, -14.3, 4.8], [1, -17.29, 1.59, -14.3, 1.3],
		[1, -16.26, 1.59, -14.3, 0.1], [1, -24.71, 0.15, -19.7, 182.0], [1, -22.66, 0.15, -19.7, 185.4], [water_pack, -21.63, 0.15, -19.7, 183.0],
		[water_pack, -26.77, 0.89, -19.7, 181.2], [water_pack, -24.71, 0.89, -19.7, 184.4], [50, -25.74, 1.59, -19.7, 181.7], [archive, -23.69, 0.15, -19.1, 4.8],
		[loo_roll, -25.74, 0.89, -19.1, 3.7], [loo_roll, -23.69, 0.89, -19.1, -4.8], [1, -24.71, 1.59, -19.1, 4.6], [1, -23.69, 1.59, -19.1, 2.2],
		[1, -19.34, 0.15, -19.7, 185.5], [water_pack, -18.31, 0.15, -19.7, 183.5], [1, -17.29, 0.15, -19.7, 181.9], [water_pack, -16.26, 0.15, -19.7, 178.2],
		[1, -15.23, 0.15, -19.7, 176.8], [detergent, -20.37, 0.89, -19.7, 182.5], [detergent, -18.31, 0.89, -19.7, 182.4], [50, -18.31, 1.59, -19.7, 181.2],
		[archive, -17.29, 1.59, -19.7, 176.4], [archive, -20.37, 0.15, -19.1, 4.2], [1, -19.34, 0.15, -19.1, 3.8], [archive, -18.31, 0.15, -19.1, -4.0],
		[1, -17.29, 0.15, -19.1, -2.1], [archive, -17.29, 0.89, -19.1, -5.4], [1, -20.37, 1.59, -19.1, 1.1], [1, -19.34, 1.59, -19.1, -5.4],
		[1, -16.26, 1.59, -19.1, 3.0], [water_pack, -24.71, 0.89, -24.5, 181.4], [archive, -24.71, 1.59, -24.5, 182.3], [archive, -23.69, 0.15, -23.9, -3.1],
		[archive, -21.63, 0.15, -23.9, 4.2], [archive, -26.77, 0.89, -23.9, 4.1], [loo_roll, -25.74, 0.89, -23.9, 0.0], [loo_roll, -23.69, 0.89, -23.9, -1.3],
		[loo_roll, -21.63, 0.89, -23.9, 5.1], [water_pack, -20.37, 0.15, -24.5, 174.0], [water_pack, -18.31, 0.15, -24.5, 183.6], [1, -17.29, 0.15, -24.5, 184.2],
		[detergent, -16.26, 0.89, -24.5, 178.4], [archive, -17.29, 1.59, -24.5, 174.7], [archive, -20.37, 0.15, -23.9, 2.6], [archive, -18.31, 0.15, -23.9, -4.3],
		[1, -17.29, 0.15, -23.9, -3.0], [archive, -16.26, 0.15, -23.9, -5.1], [loo_roll, -20.37, 0.89, -23.9, -0.9], [archive, -17.29, 0.89, -23.9, 0.4],
		[1, -19.34, 1.59, -23.9, -1.3], [1, -18.31, 1.59, -23.9, -1.1], [water_pack, -25.74, 0.15, -29.05, -4.7], [water_pack, -23.69, 0.15, -29.05, 1.1],
		[detergent, -25.74, 0.89, -29.05, 1.1], [detergent, -23.69, 0.89, -29.05, 2.2], [archive, -26.77, 1.59, -29.05, -4.5], [47, -20.37, 0.15, -29.05, -0.2],
		[archive, -15.23, 0.15, -29.05, 4.0], [archive, -20.37, 0.89, -29.05, -5.1], [loo_roll, -17.29, 0.89, -29.05, -4.1], [archive, -16.26, 0.89, -29.05, -2.3],
		[1, -20.37, 1.59, -29.05, -4.3], [50, -28.6, 1.0, -10.85, -14.2], [50, -27.9, 1.0, -10.85, 12.7], [1, -25.0, 1.0, -10.85, -3.3],
		[1, -24.2, 1.0, -10.85, 3.6], [sacks, -12.0, 0.0, -27.8, 2.5], [sacks, -12.0, 0.0, -28.6, 3.4], [sacks, -11.2, 0.0, -28.6, -3.3],
		[sacks, -12.0, 0.8, -28.6, 8.1], [2, -11.0, 0.0, -26.4, 2.1], [2, -11.0, 0.0, -25.4, 2.1], [2, -11.95, 0.0, -26.4, 1.3],
		[107, -12.3, 0.0, -16.8, 87.3], [102, -10.75, 0.0, -13.0, 277.8], [ladder, -13.8, 0.0, -21.8, 0.0]
	])
	# Loading dock: two staging rows of mixed pallets, a forklift, pallet jacks, hand trucks, barriers at the leveler
	_put(fixed, [
		[48, 13.4, 0.0, -6.6, 0.7], [47, 13.15, 0.45, -6.6, -4.6], [47, 13.15, 1.05, -6.6, -12.1], [48, 14.6, 0.0, -6.6, 2.8],
		[water_pack, 14.2, 0.45, -6.8, -5.7], [water_pack, 14.6, 0.45, -6.8, 1.5], [water_pack, 15.0, 0.45, -6.8, 0.9], [water_pack, 14.6, 0.45, -6.38, 1.9],
		[48, 17.0, 0.0, -6.6, -2.8], [49, 17.0, 0.45, -6.6, -2.5], [48, 18.2, 0.0, -6.6, 0.6], [2, 18.2, 0.45, -6.6, 19.4],
		[48, 13.4, 0.0, -3.4, 0.5], [47, 13.15, 0.45, -3.4, -7.1], [47, 13.15, 1.05, -3.4, -6.7], [48, 14.6, 0.0, -3.4, -0.6],
		[sacks, 14.6, 0.45, -3.6, 3.4], [sacks, 14.6, 0.45, -3.12, 4.1], [48, 17.0, 0.0, -3.4, 0.5], [48, 17.0, 0.45, -3.4, 4.8],
		[48, 18.2, 0.0, -3.4, 0.8], [water_pack, 17.8, 0.45, -3.6, -4.1], [water_pack, 18.2, 0.45, -3.6, -3.2], [water_pack, 18.6, 0.45, -3.6, -2.5],
		[water_pack, 18.2, 0.45, -3.18, -3.3], [134, 24.3, 0.0, 6.8, 92.6], [107, 21.0, 0.0, -6.6, 85.8], [107, 21.2, 0.0, -3.0, 69.2],
		[102, 29.29, 0.0, 5.4, 271.4], [102, 29.28, 0.0, 6.2, 272.6], [102, 29.28, 0.0, 7.0, 272.3], [125, 26.9, 0.0, 4.7, 1.5],
		[125, 25.4, 0.0, 4.7, -0.3], [125, 26.9, 0.0, -4.7, -1.5], [3, 27.9, 0.0, -6.4, 17.3], [3, 27.9, 0.0, 6.0, -1.8],
		[3, 24.4, 0.0, -4.7, 10.1], [18, 13.2, 0.95, 8.2, 180.0], [binders, 14.1, 0.95, 8.2, 8.0], [binders, 14.4, 0.95, 8.25, 5.1],
		[mug, 14.75, 0.95, 7.9, 11.7], [14, 13.6, 0.0, 7.0, 182.6], [8, 11.6, 0.0, 9.52, 0.0], [54, 29.4, 0.0, -8.6, 270.0]
	])
	# Packing bay: three packing tables with stock, parcel shelves on the wall, outgoing pallets, dispatch desk
	_put(fixed, [
		[47, -22.8, 0.9, -6.0, 6.8], [1, -21.9, 0.9, -6.15, 4.1], [1, -21.2, 0.9, -5.85, -15.1], [47, -24.05, 0.0, -6.0, -7.9],
		[47, -22.8, 0.9, -2.6, -9.3], [1, -21.9, 0.9, -2.75, 9.4], [1, -21.2, 0.9, -2.45, -10.0], [47, -24.05, 0.0, -2.6, 4.7],
		[47, -22.8, 0.9, 0.8, 9.4], [1, -21.9, 0.9, 0.65, -3.6], [1, -21.2, 0.9, 0.95, -11.9], [47, -24.05, 0.0, 0.8, 2.6],
		[1, -29.35, 0.4, -8.1, 83.3], [archive, -29.35, 1.09, -8.1, 93.4], [47, -29.35, 0.4, -7.2, 96.0], [archive, -29.35, 0.4, -6.3, 90.1],
		[1, -29.35, 1.09, -6.3, 85.7], [1, -29.35, 0.4, -5.4, 95.4], [1, -29.35, 0.4, -4.5, 95.1], [archive, -29.35, 1.09, -4.5, 97.4],
		[47, -29.35, 0.4, -3.6, 97.4], [archive, -29.35, 0.4, -2.7, 94.2], [1, -29.35, 1.09, -2.7, 91.9], [1, -29.35, 0.4, -1.6, 97.1],
		[48, -13.6, 0.0, -7.0, 92.0], [47, -13.6, 0.45, -7.1, -11.2], [48, -13.6, 0.0, -5.6, 90.6], [47, -13.6, 0.45, -5.7, -12.5],
		[48, -13.6, 0.0, -4.2, 89.0], [47, -13.6, 0.45, -4.3, -12.8], [47, -13.6, 1.05, -5.6, -7.2], [102, -15.2, 0.0, -8.3, 9.2],
		[107, -15.3, 0.0, 3.6, 94.3], [18, -28.6, 0.75, 6.2, 90.0], [18, -28.6, 0.75, 7.2, 90.0], [pencil_cup, -28.9, 0.75, 5.5, 0.0],
		[binders, -28.6, 0.75, 7.9, 90.0], [14, -27.6, 0.0, 6.7, 286.2], [17, -29.35, 0.0, 4.4, 90.0], [17, -29.35, 0.0, 3.8, 90.0],
		[17, -29.35, 0.0, 3.2, 90.0], [16, -26.2, 0.0, 8.8, -2.9], [6, -27.0, 0.0, 8.9, 0.2], [recycle, -17.2, 0.0, -9.1, 3.9],
		[recycle, -16.5, 0.0, -9.1, -2.3]
	])
	# Hunter staging: benches facing the briefing wall, lockers, kit table, forklift charging corner
	_put(fixed, [
		[50, 12.7, 0.95, -29.3, -9.8], [sports_bag, 13.5, 0.95, -29.3, -9.5], [50, 14.3, 0.95, -29.3, -1.3], [sports_bag, 15.1, 0.95, -29.3, -3.5],
		[bench, 24.6, 0.0, -21.6, 90.0], [bench, 24.6, 0.0, -18.6, 90.0], [42, 17.3, 0.0, -29.42, 0.0], [42, 17.8, 0.0, -29.42, 0.0],
		[42, 18.3, 0.0, -29.42, 0.0], [42, 18.8, 0.0, -29.42, 0.0], [42, 19.3, 0.0, -29.42, 0.0], [42, 19.8, 0.0, -29.42, 0.0],
		[sports_bag, 21.0, 0.0, -29.45, -4.3], [sports_bag, 21.75, 0.0, -29.43, -7.2], [sports_bag, 22.5, 0.0, -29.43, 7.7], [water_pack, 23.0, 0.0, -29.47, 0.0],
		[water_pack, 23.4, 0.0, -29.47, 0.8], [water_pack, 23.2, 0.37, -29.45, 7.0], [134, 27.0, 0.0, -12.7, 1.1], [gas, 28.7, 0.0, -10.55, 0.0],
		[gas, 29.05, 0.0, -10.55, 0.0], [gas, 29.4, 0.0, -10.55, 0.0], [9, 24.6, 0.0, -10.9, 17.7], [9, 24.6, 0.3, -10.9, 28.3],
		[9, 25.5, 0.0, -10.9, -2.7], [2, 16.0, 0.0, -11.0, -19.5], [2, 16.95, 0.0, -11.0, 8.4], [125, 22.0, 0.0, -12.4, 1.6],
		[3, 23.2, 0.0, -12.6, 17.9], [3, 20.8, 0.0, -12.6, -13.6], [3, 23.6, 0.0, -13.4, 8.8], [54, 10.45, 0.0, -16.0, 90.0],
		[6, 27.6, 0.0, -28.9, 6.2]
	])
	# Break room: two tables of four with lunch things, a couch, vending pair, cooler and bins
	_put(fixed, [
		[19, 12.37, 0.0, 23.34, -14.3], [19, 13.25, 0.0, 23.38, 1.0], [19, 12.33, 0.0, 25.0, 199.5], [19, 13.23, 0.0, 24.98, 169.4],
		[19, 12.39, 0.0, 26.54, -22.8], [19, 13.24, 0.0, 26.64, -14.3], [19, 12.38, 0.0, 28.23, 164.1], [19, 13.3, 0.0, 28.16, 191.4],
		[mug, 12.3, 0.75, 24.05, 45.1], [mug, 13.3, 0.75, 24.4, 54.9], [145, 12.8, 0.75, 24.25, -29.4], [145, 12.4, 0.75, 27.55, -18.4],
		[145, 13.2, 0.75, 27.25, -39.3], [mug, 12.9, 0.75, 27.6, 37.1], [55, 15.4, 0.0, 29.24, 180.0], [55, 16.94, 0.0, 28.4, 270.0],
		[8, 17.17, 0.0, 23.3, 270.0], [10, 10.68, 0.0, 28.4, 90.0], [6, 16.9, 0.0, 22.0, 7.3], [recycle, 16.25, 0.0, 22.0, -0.8],
		[15, 10.5, 0.0, 22.0, 0.0]
	])
	# Kitchenette: counter run with sink, microwave and coffee, two fridges, a small table with stools
	_put(fixed, [
		[12, 18.2, 0.92, 29.38, 180.0], [12, 21.0, 0.92, 29.38, 180.0], [53, 19.4, 0.92, 29.38, 180.0], [mug, 19.9, 0.92, 29.4, -73.6],
		[mug, 20.15, 0.92, 29.4, 2.4], [mug, 20.4, 0.92, 29.4, -86.6], [fruit_bowl, 22.3, 0.92, 29.38, 3.6], [fruit_bowl, 21.85, 0.92, 29.38, 10.2],
		[5, 22.47, 0.0, 27.9, 270.0], [5, 22.47, 0.0, 26.95, 270.0], [fruit_bowl, 19.8, 0.75, 25.0, 11.0], [20, 18.75, 0.0, 25.0, 22.5],
		[20, 20.85, 0.0, 25.0, 29.1], [20, 19.8, 0.0, 26.05, -14.5], [water_pack, 22.6, 0.0, 22.0, 1.2], [water_pack, 22.6, 0.0, 22.42, 0.0],
		[water_pack, 22.6, 0.37, 22.0, 0.0], [6, 18.0, 0.0, 21.8, -9.6]
	])
	# Shift office: two desks with screens, a filing run, archive boxes, printer and a rota board
	_put(fixed, [
		[18, 24.8, 0.75, 28.3, 180.0], [14, 24.61, 0.0, 27.15, 163.4], [binders, 24.15, 0.75, 28.3, -11.8], [18, 27.8, 0.75, 28.3, 180.0],
		[14, 27.8, 0.0, 27.15, 181.6], [binders, 27.15, 0.75, 28.3, 6.2], [pencil_cup, 25.3, 0.75, 28.35, 0.0], [desk_fan, 28.3, 0.75, 28.3, 200.0],
		[17, 29.37, 0.0, 22.0, 270.0], [17, 29.37, 0.0, 22.55, 270.0], [17, 29.37, 0.0, 23.1, 270.0], [17, 29.37, 0.0, 23.65, 270.0],
		[archive, 29.4, 0.0, 24.5, 95.4], [archive, 29.4, 0.38, 24.5, 91.5], [archive, 29.4, 0.0, 25.05, 88.4], [7, 23.38, 0.0, 25.2, 90.0],
		[16, 23.4, 0.9, 25.2, 90.0], [binders, 23.45, 0.9, 24.76, 90.0], [14, 25.9, 0.0, 24.2, 73.2], [6, 28.0, 0.0, 21.8, -8.2],
		[15, 29.2, 0.0, 29.2, 0.0]
	])
	# Locker room: two locker runs, a bench down the middle with kit, coat rack
	_put(fixed, [
		[42, 10.48, 0.0, 10.55, 90.0], [42, 10.48, 0.0, 11.07, 90.0], [42, 10.48, 0.0, 11.59, 90.0], [42, 10.48, 0.0, 12.11, 90.0],
		[42, 10.48, 0.0, 12.63, 90.0], [42, 10.48, 0.0, 13.15, 90.0], [42, 10.48, 0.0, 13.67, 90.0], [42, 10.48, 0.0, 14.19, 90.0],
		[42, 10.48, 0.0, 14.71, 90.0], [42, 14.62, 0.0, 10.55, 270.0], [42, 14.62, 0.0, 11.07, 270.0], [42, 14.62, 0.0, 11.59, 270.0],
		[42, 14.62, 0.0, 12.11, 270.0], [42, 14.62, 0.0, 12.63, 270.0], [42, 14.62, 0.0, 13.15, 270.0], [bench, 12.55, 0.0, 14.4, 90.0],
		[sports_bag, 12.55, 0.9, 13.9, 91.7], [towels, 12.55, 0.9, 14.7, -14.0], [towels, 12.55, 0.9, 15.05, -2.6], [towels, 12.6, 1.2, 14.88, 4.2],
		[sports_bag, 11.4, 0.0, 16.6, 5.8], [sports_bag, 13.7, 0.0, 11.0, -0.5], [sports_bag, 14.3, 0.0, 16.9, 63.4], [shoes, 14.55, 0.0, 15.2, 104.7],
		[shoes, 14.55, 0.0, 15.6, 71.0], [shoes, 14.55, 0.0, 16.0, 100.5], [coat_rack, 10.6, 0.0, 18.3, 90.0], [6, 14.5, 0.0, 18.3, -1.3]
	])
	# Men's toilets: two stalls, basins on the corridor wall, paper stock and a bin
	_put(fixed, [
		[25, 15.48, 0.0, 10.82, 90.0], [loo_roll, 15.35, 0.0, 10.4, 3.2], [25, 15.48, 0.0, 12.27, 90.0], [loo_roll, 15.35, 0.0, 11.85, -2.3],
		[26, 18.42, 0.0, 13.7, 270.0], [6, 18.38, 0.0, 10.55, -0.4], [loo_roll, 17.85, 0.0, 10.4, -14.0], [loo_roll, 17.85, 0.45, 10.4, -20.0]
	])
	# Women's toilets: two stalls, basins on the corridor wall, paper stock and a bin
	_put(fixed, [
		[25, 15.48, 0.0, 15.22, 90.0], [loo_roll, 15.35, 0.0, 14.8, 4.3], [25, 15.48, 0.0, 16.67, 90.0], [loo_roll, 15.35, 0.0, 16.25, 1.6],
		[26, 18.42, 0.0, 18.1, 270.0], [6, 18.4, 0.0, 14.85, -8.6], [loo_roll, 17.85, 0.0, 14.8, -8.4], [loo_roll, 17.85, 0.45, 14.8, -10.2]
	])
	# First aid room: treatment couch, cabinet with towels, basin, chair and water
	_put(fixed, [
		[cushion, 21.75, 0.62, 10.6, 9.0], [towels, 22.9, 0.62, 10.6, 2.8], [7, 24.6, 0.0, 14.03, 180.0], [towels, 24.25, 0.9, 14.03, -5.6],
		[towels, 24.85, 0.9, 14.03, -0.9], [26, 25.22, 0.0, 11.4, 270.0], [14, 23.4, 0.0, 12.5, 201.9], [54, 21.45, 0.0, 13.95, 90.0],
		[6, 25.0, 0.0, 10.55, 0.9]
	])
	# (1.32.0) the First aid room was mostly bare floor: a lamp by the couch, a medicine fridge with towels, a laundry basket,
	# a filing cabinet for the notes (the map stays within its 800 fake props)
	var id_of := PropLibrary.id_of
	_put(fixed, [
		[id_of.call("Floor Lamp"), 23.65, 0.0, 10.45, 20.0],
		[id_of.call("Mini Fridge"), 23.6, 0.0, 14.02, 180.0], [towels, 23.6, 0.86, 14.02, 6.0], [id_of.call("Laundry Basket"), 22.7, 0.0, 13.98, 12.0],
		[id_of.call("Filing Cabinet"), 25.17, 0.0, 12.6, 270.0]
	])
	# (1.32.0) the Kitchenette's open floor: a bin by the door, the deliveries along the wall, the floor being mopped, a cool
	# box and a carton by the water, a toaster and a kettle on the counter
	_put(fixed, [
		[id_of.call("Recycle Bin"), 18.75, 0.0, 21.76, 0.0],
		[id_of.call("Milk Crates"), 17.92, 0.0, 23.72, 90.0], [id_of.call("Soda Crate"), 17.86, 0.0, 24.36, 90.0],
		[id_of.call("Wet Floor Sign"), 19.4, 0.0, 23.3, -25.0],
		[id_of.call("Mop Bucket"), 21.0, 0.0, 23.6, 30.0], [id_of.call("Cooler"), 22.52, 0.0, 23.3, 270.0],
		[id_of.call("Cardboard Box"), 22.48, 0.0, 24.32, 4.0],
		[id_of.call("Toaster"), 18.85, 0.92, 29.42, 180.0], [id_of.call("Kettle"), 22.66, 0.92, 29.4, 200.0]
	])
	# Drivers' room: drinks machine, coffee counter, a table for four, coats
	_put(fixed, [
		[55, 27.0, 0.0, 13.85, 180.0], [53, 26.05, 0.92, 13.85, 90.0], [mug, 26.0, 0.92, 13.3, -70.6], [mug, 26.1, 0.92, 13.05, 27.9],
		[mug, 26.0, 0.92, 12.75, -50.9], [52, 29.1, 0.0, 11.32, 10.8], [52, 29.1, 0.0, 13.47, 199.2], [52, 28.09, 0.0, 12.38, 91.0],
		[coat_rack, 26.0, 0.0, 11.2, 90.0]
	])
	# Meeting room: table for six, a flipchart, water and a plant
	_put(fixed, [
		[14, 24.4, 0.0, 16.13, 73.8], [14, 26.8, 0.0, 16.19, 272.6], [14, 24.4, 0.0, 17.07, 101.4], [14, 26.8, 0.0, 17.06, 270.3],
		[14, 29.1, 0.0, 15.1, 314.7], [bottle, 25.68, 0.75, 15.95, 0.0], [bottle, 25.76, 0.75, 16.45, 0.0], [bottle, 25.54, 0.75, 16.85, 0.0],
		[bottle, 25.58, 0.75, 17.25, 0.0], [binders, 25.3, 0.75, 16.1, -7.3], [binders, 25.9, 0.75, 16.65, -9.8], [binders, 25.35, 0.75, 17.15, -18.3],
		[58, 29.32, 0.0, 16.6, 270.0], [15, 29.15, 0.0, 18.2, 0.0], [6, 21.65, 0.0, 14.9, 5.3]
	])
	# Staff corridor: extinguisher, cooler and a plant; 2.4 m clear
	_put(fixed, [
		[54, 29.4, 0.0, 20.0, 270.0]
	])
	# Rec room: sofa group round a rug, arcade pair, card table, bean bags, guitar corner
	_put(fixed, [
		[arcade, -28.7, 0.0, 29.27, 180.0], [arcade, -27.7, 0.0, 29.27, 180.0], [10, -25.0, 0.0, 23.9, 0.0], [10, -25.0, 0.0, 26.95, 180.0],
		[armchair, -26.9, 0.0, 25.4, 82.0], [armchair, -23.1, 0.0, 25.4, 273.6], [book_pile, -25.25, 0.45, 25.4, -18.2], [book_pile, -24.75, 0.45, 25.5, 10.8],
		[book_pile, -24.75, 0.67, 25.5, 9.8], [bean_bag, -29.0, 0.0, 22.3, 0.8], [bean_bag, -28.0, 0.0, 22.0, 39.1], [bean_bag, -21.4, 0.0, 28.9, 23.2],
		[52, -22.11, 0.0, 21.61, -15.7], [52, -22.07, 0.0, 23.73, 191.4], [52, -23.18, 0.0, 22.72, 102.3], [guitar, -23.0, 0.0, 29.39, 180.0],
		[11, -29.3, 0.0, 27.2, 0.0]
	])
	# Security office: CCTV desk with four screens, filing, lockers, a server cabinet
	_put(fixed, [
		[18, -19.6, 0.75, 29.35, 182.4], [18, -18.7, 0.75, 29.35, 183.0], [18, -17.0, 0.75, 29.35, 177.9], [18, -16.1, 0.75, 29.35, 185.9],
		[14, -18.9, 0.0, 28.2, 192.3], [14, -16.6, 0.0, 28.1, 180.8], [mug, -17.85, 0.75, 29.4, 75.4], [mug, -15.5, 0.75, 29.25, 64.1],
		[mug, -20.1, 0.75, 29.2, -54.3], [binders, -17.5, 0.75, 29.3, 6.5], [17, -15.43, 0.0, 24.6, 270.0], [17, -15.43, 0.0, 25.15, 270.0],
		[17, -15.43, 0.0, 25.7, 270.0], [22, -19.97, 0.0, 23.2, 90.0], [42, -20.12, 0.0, 25.9, 90.0], [42, -20.12, 0.0, 26.45, 90.0],
		[42, -20.12, 0.0, 27.0, 90.0], [coat_rack, -15.7, 0.0, 21.9, 0.0], [6, -19.9, 0.0, 21.8, 9.3]
	])
	# Parts store: shelving down both walls with small parts, crates and a tyre stack
	_put(fixed, [
		[50, -14.6, 0.4, 22.85, 88.2], [archive, -14.6, 0.4, 23.7, 85.2], [50, -14.6, 1.09, 23.7, 92.3], [1, -14.6, 0.4, 24.55, 86.8],
		[1, -14.6, 0.4, 25.4, 95.4], [1, -14.6, 1.09, 25.4, 97.9], [50, -14.6, 0.4, 26.25, 94.8], [archive, -14.6, 0.4, 27.1, 87.7],
		[50, -14.6, 1.09, 27.1, 86.7], [1, -14.6, 0.4, 27.95, 88.3], [1, -14.6, 0.4, 28.8, 89.4], [1, -14.6, 1.09, 28.8, 83.7],
		[1, -10.5, 0.4, 22.85, 262.7], [50, -10.5, 0.4, 23.7, 266.7], [50, -10.5, 1.09, 23.7, 275.1], [archive, -10.5, 0.4, 24.55, 264.7],
		[1, -10.5, 0.4, 25.4, 263.8], [1, -10.5, 1.09, 25.4, 272.2], [1, -10.5, 0.4, 26.25, 268.5], [50, -10.5, 0.4, 27.1, 272.2],
		[50, -10.5, 1.09, 27.1, 263.4], [archive, -10.5, 0.4, 27.95, 276.0], [1, -10.5, 0.4, 28.8, 275.7], [1, -10.5, 1.09, 28.8, 267.8],
		[49, -12.5, 0.0, 29.1, -2.1], [9, -13.7, 0.0, 28.85, -38.6], [9, -13.7, 0.3, 28.85, 5.2], [9, -13.7, 0.6, 28.85, -11.2]
	])
	# Tool crib: two workbenches with toolboxes, tool carts, gas cylinders, cable drums, a ladder
	_put(fixed, [
		[105, -28.6, 0.0, 10.6, 0.0], [105, -26.8, 0.0, 10.6, 0.0], [50, -25.4, 0.9, 10.5, 92.3], [50, -24.85, 0.9, 10.5, 87.1],
		[50, -24.3, 0.9, 10.5, 87.0], [50, -23.75, 0.9, 10.5, 91.9], [tool_cart, -24.0, 0.0, 12.2, 0.4], [tool_cart, -22.5, 0.0, 13.0, 263.1],
		[gas, -29.52, 0.0, 15.6, 90.0], [gas, -29.52, 0.0, 16.0, 90.0], [gas, -29.52, 0.0, 16.4, 90.0], [135, -29.41, 0.0, 13.2, 90.0],
		[135, -29.41, 0.0, 12.0, 90.0], [49, -29.2, 0.0, 18.2, 1.7], [49, -28.3, 0.0, 18.2, -0.6], [ladder, -22.2, 0.0, 17.6, 270.0],
		[102, -24.4, 0.0, 18.28, 3.3], [54, -21.55, 0.0, 10.45, 270.0]
	])
	# Cleaner's store: mop buckets and signs, a chemical shelf, paper stock and bins
	_put(fixed, [
		[detergent, -13.7, 0.9, 10.55, -11.2], [detergent, -13.4, 0.9, 10.55, 15.2], [detergent, -13.1, 0.9, 10.55, -13.0], [detergent, -12.4, 0.9, 10.55, 19.5],
		[detergent, -12.1, 0.9, 10.55, 14.4], [mop, -18.2, 0.0, 10.5, 14.3], [mop, -17.55, 0.0, 10.5, 3.9], [mop, -16.9, 0.0, 10.5, -2.7],
		[94, -16.2, 0.0, 10.45, 9.2], [94, -15.6, 0.0, 10.45, -2.5], [94, -15.0, 0.0, 10.45, 7.5], [loo_roll, -10.45, 0.0, 13.6, -2.1],
		[loo_roll, -10.45, 0.45, 13.6, -11.0], [loo_roll, -10.45, 0.0, 12.9, -7.1], [loo_roll, -10.85, 0.0, 13.6, -16.2], [recycle, -11.0, 0.0, 12.0, -2.5],
		[recycle, -11.0, 0.0, 11.35, 0.6], [6, -18.3, 0.0, 13.8, -2.8]
	])
	# PPE store: hi-vis on racks, boot boxes, hard-hat cartons, cones and barriers
	_put(fixed, [
		[coat_rack, -18.3, 0.0, 15.0, 0.0], [coat_rack, -17.4, 0.0, 15.0, 0.0], [42, -16.2, 0.0, 14.78, 0.0], [42, -15.68, 0.0, 14.78, 0.0],
		[42, -15.16, 0.0, 14.78, 0.0], [42, -14.64, 0.0, 14.78, 0.0], [47, -13.5, 0.0, 14.88, -0.6], [47, -12.75, 0.0, 14.89, 2.0],
		[47, -12.0, 0.0, 14.9, 3.9], [47, -13.4, 0.6, 14.89, 1.4], [1, -11.25, 0.0, 14.85, 4.0], [1, -10.6, 0.0, 14.84, -1.3],
		[1, -10.9, 0.45, 14.88, -10.6], [3, -10.55, 0.0, 16.4, -7.9], [3, -10.55, 0.0, 17.0, -9.5], [3, -10.55, 0.0, 17.6, -11.9],
		[125, -11.6, 0.0, 18.4, 0.3], [shoes, -16.7, 0.0, 18.4, 10.6], [shoes, -16.25, 0.0, 18.45, 15.2], [shoes, -16.45, 0.0, 18.05, -21.3]
	])
	# --- map pass (1.19.0): fill the open east/west floor and the bare corners (see WORKLOG)
	# Stock racks at x = +-10 (like the hall's) split the packing bay, hall and loading dock: a hunter
	# in the middle of the hall saw both outer walls. The z 0 cross aisle between the side doors stays open.
	var rack_mix := [47, 1, 47, 59, 47, 133, 1, 47, 132, 47, 1, 59, 47, 129]
	var rk := 0
	for rc: Vector2 in [Vector2(-10.0, -5.2), Vector2(-10.0, 5.2), Vector2(10.0, -5.2), Vector2(10.0, 5.2)]:
		blocks.append({"r": Vector4(rc.x, rc.y, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
		for uz: float in [-2.71, 0.0, 2.71]:
			blocks.append({"r": Vector4(rc.x, rc.y + uz, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
		# Mesh back panel down the middle: without it the gaps between boxes still showed the far wall.
		blocks.append({"r": Vector4(rc.x, rc.y, 0.04, 5.6), "h": 2.6, "color": steel_dark, "mat": "painted_metal"})
		for py: float in [0.85, 1.55, 2.25]:
			platforms.append({"r": Vector4(rc.x, rc.y, 1.2, 5.6), "y": py, "t": 0.08, "color": steel, "mat": "metal"})
		for fx: float in [-0.38, 0.38]: # boxes overhang the 1.2 m deck a little, clear of the back panel
			for lvl: float in [0.15, 0.89, 1.59, 2.29]:
				for sz: float in [-2.2, -1.36, -0.52, 0.52, 1.36, 2.2]:
					rk += 1
					if rk % 9 == 4:
						continue # a gap now and then: room for one more box
					var rid: int = rack_mix[rk % rack_mix.size()]
					var ryaw := (90.0 if fx > 0.0 else 270.0) + float((rk * 37) % 11 - 5)
					var rpos := Vector3(rc.x + fx, lvl, rc.y + sz)
					if lvl < 1.0 and rk % 8 == 0:
						fixed.append([rid, rpos, ryaw]) # a few real hiding spots in each rack
					else:
						dressing.append([rid, rpos, ryaw])
	_put(fixed, [
		# Hall middle: two more floor-stock bays and a restock group (pallet jack, hand truck, boxes)
		[48, -3.63, 0.0, -6.0, -0.9], [48, -2.37, 0.0, -6.0, 2.9], [47, -3.63, 0.45, -6.0, 2.9], [47, -3.63, 1.05, -6.0, -8.0],
		[49, -2.37, 0.45, -6.0, 1.0], [48, 2.37, 0.0, 6.0, 1.0], [48, 3.63, 0.0, 6.0, 2.0], [49, 2.37, 0.45, 6.0, 3.4],
		[sacks, 3.63, 0.45, 5.8, 5.4], [sacks, 3.63, 0.45, 6.28, -2.0], [102, -4.75, 0.0, 5.0, 20.0], [107, -3.2, 0.0, 5.4, 80.0],
		[47, -4.05, 0.0, 6.35, 6.0], [47, -3.2, 0.0, 6.42, -5.0], [47, -4.02, 0.6, 6.36, 24.0], [47, -2.1, 0.0, 6.0, -25.0],
		# Hunter staging: a returns cage, a tyre and barrier store, a second bench row (the pad stays clear)
		[49, 12.5, 0.0, -14.2, 2.0], [49, 13.35, 0.0, -14.25, -5.0], [49, 12.55, 0.8, -14.2, 8.0], [47, 14.3, 0.0, -14.3, 14.0],
		[47, 12.6, 0.0, -15.2, -9.0], [47, 13.45, 0.0, -15.25, 5.0], [47, 14.3, 0.0, -15.2, -4.0], [1, 13.45, 0.6, -15.25, 33.0],
		[1, 14.3, 0.6, -14.3, -17.0], [102, 15.3, 0.0, -15.0, 250.0],
		[9, 12.2, 0.0, -25.6, 10.0], [9, 12.2, 0.3, -25.6, -15.0], [9, 12.2, 0.6, -25.6, 30.0], [9, 13.1, 0.0, -25.7, 5.0],
		[125, 14.6, 0.0, -24.4, 88.0], [125, 14.6, 0.0, -26.0, 92.0], [3, 15.55, 0.0, -23.6, 12.0], [3, 15.4, 0.0, -26.9, -20.0],
		[bench, 18.05, 0.0, -14.6, 0.0], [bench, 19.95, 0.0, -14.6, 0.0], [sports_bag, 16.6, 0.0, -14.2, 20.0],
		[sports_bag, 21.2, 0.0, -14.25, -30.0], [sports_bag, 18.9, 0.0, -13.85, 8.0], [water_pack, 21.3, 0.0, -15.2, 0.0],
		[water_pack, 21.68, 0.0, -15.2, 5.0],
		# Loading dock: a third staging row at z 1.5 and a parcel group at (22, 2)
		[48, 13.4, 0.0, 1.5, 0.5], [47, 13.15, 0.45, 1.5, -7.1], [48, 14.6, 0.0, 1.5, -0.6], [sacks, 14.6, 0.45, 1.3, 3.4],
		[sacks, 14.6, 0.45, 1.78, 4.1], [48, 17.0, 0.0, 1.5, 0.5], [48, 18.2, 0.0, 1.5, 0.8], [water_pack, 17.8, 0.45, 1.3, -4.1],
		[water_pack, 18.2, 0.45, 1.3, -3.2], [47, 21.55, 0.0, 1.6, 6.0], [47, 22.4, 0.0, 1.62, -5.0], [47, 21.57, 0.6, 1.61, 22.0],
		[47, 22.45, 0.0, 2.5, 12.0], [1, 21.5, 0.0, 2.5, -14.0], [102, 23.2, 0.0, 2.0, 95.0],
		# Packing bay: a second outgoing-pallet lane (3 m clear of pair 3's prop point) and a parcel trolley
		[48, -13.6, 0.0, 2.2, 91.0], [47, -13.6, 0.45, 2.1, -10.0], [48, -13.6, 0.0, 3.6, 89.5], [47, -13.6, 0.45, 3.5, 8.0],
		[48, -13.6, 0.0, 5.0, 90.4], [102, -17.2, 0.0, 4.6, 200.0], [47, -18.05, 0.0, 3.9, 15.0], [47, -17.2, 0.0, 3.75, -12.0],
		[1, -17.55, 0.6, 3.85, 30.0],
		# Staff corridor (2.4 m): wall groups no deeper than 0.7 m, 3 m clear round pair 3's hunter point
		[water_pack, 15.4, 0.0, 20.86, 3.0], [water_pack, 15.8, 0.0, 20.86, -6.0], [94, 24.6, 0.0, 20.82, 8.0], [mop, 25.25, 0.0, 20.82, -12.0],
		[6, 14.3, 0.0, 19.22, 4.0], [recycle, 15.0, 0.0, 19.23, -3.0], [47, 25.6, 0.0, 19.29, 6.0], [47, 26.35, 0.0, 19.29, -9.0],
		# Rec corridor
		[water_pack, -28.4, 0.0, 20.86, -4.0], [water_pack, -28.0, 0.0, 20.86, 7.0], [6, -22.7, 0.0, 20.78, -5.0], [recycle, -22.0, 0.0, 20.77, 3.0],
		[94, -17.7, 0.0, 19.16, -8.0], [mop, -17.05, 0.0, 19.16, 10.0], [47, -13.15, 0.0, 19.29, -4.0], [47, -12.38, 0.0, 19.29, 5.0],
		# Copies for lone disguises (the twin pass put the ladder's and plant's copies in walls)
		[desk_fan, 24.15, 0.75, 27.97, 160.0], [cushion, 22.3, 0.62, 10.6, -12.0], [11, -22.1, 0.0, 26.5, 0.0],
		[guitar, -22.35, 0.0, 29.39, 175.0], [ladder, -27.3, 0.0, 18.25, 0.0], [15, 23.0, 0.0, 14.95, 0.0]
	])
	dressing.append_array([
		[1, Vector3(-3.63, 1.65, -6.0), 5.8], [49, Vector3(2.37, 1.25, 6.0), -1.7], [47, Vector3(13.15, 1.05, 1.5), -6.7],
		[133, Vector3(18.6, 0.45, 1.3), -2.5], [133, Vector3(18.2, 0.45, 1.72), -3.3], [47, Vector3(-13.6, 1.05, 3.6), -6.0],
		[1, Vector3(-13.55, 0.45, 5.0), 12.0]
	])
	# --- 1.21.0: the open floors get real obstacles. Strapped pallet loads and the packing line are
	# structure (solid, not fake props), so they cost none of the map's fake-prop limit.
	for pl: Array in [
			[Vector2(-6.45, -2.9), 1.25, 0], [Vector2(-5.1, -2.9), 0.95, 1], # hall, west of the middle
			[Vector2(6.45, 2.9), 1.25, 2], [Vector2(5.1, 2.9), 0.95, 0],
			[Vector2(-0.65, -9.3), 0.95, 1], [Vector2(0.7, -9.3), 1.25, 2],
			[Vector2(-0.65, 9.3), 1.25, 0], [Vector2(0.7, 9.3), 0.95, 1],
			[Vector2(22.7, -8.9), 1.25, 2], [Vector2(24.05, -8.9), 1.25, 0], [Vector2(22.7, -7.6), 0.95, 1], # dock
			[Vector2(16.4, 5.3), 1.25, 1], [Vector2(17.75, 5.3), 0.95, 2],
			[Vector2(13.6, -18.4), 1.25, 0], [Vector2(14.95, -18.4), 0.95, 2], # staging
			[Vector2(26.6, -26.2), 1.25, 1], [Vector2(26.6, -24.9), 0.95, 0],
			[Vector2(-25.9, -8.0), 0.95, 2], [Vector2(-17.0, 8.6), 1.25, 1]]: # packing bay
		_pallet_load(blocks, panels, pl[0], float(pl[1]), int(pl[2]))
	# Packing line: a roller conveyor between the packing tables and the outgoing pallets.
	blocks.append({"r": Vector4(-17.8, -3.2, 0.7, 7.6), "h": 0.62, "color": Color(0.24, 0.27, 0.3), "mat": "painted_metal", "plain": true})
	for ry in 37:
		panels.append([Vector3(-17.8, 0.635, -6.9 + 0.2056 * ry), Vector3(0.58, 0.03, 0.09), Color(0.62, 0.65, 0.68), "metal"])
	for rs: float in [-0.33, 0.33]:
		panels.append([Vector3(-17.8 + rs, 0.65, -3.2), Vector3(0.05, 0.08, 7.64), Color(0.85, 0.62, 0.12), "painted_metal"])
	_put(fixed, [
		[47, -17.8, 0.66, -6.3, 4.0], [1, -17.8, 0.66, -4.3, -7.0], [47, -17.8, 0.66, -1.4, 3.0], [archive, -17.8, 0.66, 0.1, 85.0],
		[1, -5.1, 1.1, -2.9, 14.0], [1, 5.1, 1.1, 2.9, -11.0], [50, -0.65, 1.1, -9.3, 20.0], [1, 0.7, 1.1, 9.3, 8.0],
		[1, 22.7, 1.1, -7.6, -16.0], [1, 17.75, 1.1, 5.3, 12.0], [1, 14.95, 1.1, -18.4, 9.0], [50, 26.6, 1.1, -24.9, 35.0],
		# Tool crib: a layout table in the middle of the floor, with a stool and the job on it
		[50, -26.2, 0.82, 15.5, 8.0], [13, -24.9, 0.82, 15.6, 0.0], [20, -25.5, 0.0, 16.55, 10.0], [135, -27.9, 0.0, 14.4, 20.0],
		# Security office: a small table for the shift log
		[14, -17.9, 0.0, 26.2, 10.0], [binders, -18.1, 0.75, 25.2, 80.0], [mug, -17.5, 0.75, 25.1, 30.0]
	])
	dressing.append_array([
		[1, Vector3(-17.8, 0.66, -5.3), 6.0], [47, Vector3(-17.8, 0.66, -2.5), -5.0], [1, Vector3(-17.8, 0.66, -0.5), 11.0]
	])
	blocks.append({"r": Vector4(-25.5, 15.5, 1.9, 0.9), "h": 0.82, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.9, 25.2, 1.3, 0.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	dressing = _vary_racks(dressing)
	# Staff corridor W: extinguisher and bin
	_put(fixed, [
		[54, -29.4, 0.0, 20.0, 90.0]
	])

	return {
		"name": "Warehouse Block",
		"desc": "Racked aisles, a packing bay, a loading dock, a staff block and a workshop under one roof.",
		"outside_name": "Warehouse floor",
		"half": 30.0, "seed": 20261208, "wall_h": 4.0,
		"floor_color": concrete, "wall_color": Color(0.84, 0.82, 0.75),
		"floor_mat": "concrete", "wall_mat": "concrete", "open_windows": true,
		"wainscot_color": Color(0.36, 0.45, 0.46), "trim_color": Color(0.23, 0.25, 0.265),
		"sky_top": Color(0.35, 0.55, 0.85), "sky_horizon": Color(0.75, 0.82, 0.9),
		"sun_rot": Vector3(-55, -35, 0), "sun_color": Color(1.0, 0.96, 0.88),
		"prop_spawn": Vector3(0, 1, 2), "hunter_spawn": Vector3(20, 1, -20),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (679 decoys, one big hall); the game adds 10 s per prop above 4.
		"hunt_time": 180.0,
		"spawn_pairs": [
			[Vector3(0, 1, 2), Vector3(21.5, 1, -21.5)],
			[Vector3(-21.5, 1, 14.5), Vector3(-21.5, 1, -25.5)],
			[Vector3(6.5, 1, -11.5), Vector3(-7.5, 1, 24.5)],
			[Vector3(-13.5, 1, -1.5), Vector3(20.5, 1, 18.5)],
		],
		"tints": [
			[Rect2(-30, 21.2, 9.5, 8.8), rec_floor, "wood_floor"], # rec room boards
			[Rect2(-30, -30, 20, 20), Color(0.48, 0.48, 0.47), "concrete"], # storage concrete
			[Rect2(10, -30, 20, 20), Color(0.5, 0.27, 0.24), 0.01, 0.02, "concrete"], # hunter staging
			[Rect2(-30, -10, 20, 20), Color(0.55, 0.54, 0.52), "concrete"], # packing bay
			[Rect2(10, -10, 20, 20), Color(0.6, 0.58, 0.54), "concrete"], # loading dock
			[Rect2(-10, -30, 20, 60), Color(0.62, 0.6, 0.56), "concrete"], # main hall
			[Rect2(10, 18.8, 20, 2.4), Color(0.56, 0.6, 0.62), "vinyl"], # staff corridor
			[Rect2(-30, 18.8, 20, 2.4), Color(0.56, 0.6, 0.62), "vinyl"], # staff corridor W
			[Rect2(18.8, 10, 2.4, 8.8), Color(0.56, 0.6, 0.62), "vinyl"],
			[Rect2(-21.2, 10, 2.4, 8.8), Color(0.56, 0.6, 0.62), "vinyl"],
			[Rect2(23, 21.2, 7, 8.8), Color(0.36, 0.38, 0.44), "carpet"], # shift office
			[Rect2(21.2, 14.4, 8.8, 4.4), Color(0.36, 0.38, 0.44), "carpet"], # meeting room
			[Rect2(-20.5, 21.2, 5.5, 8.8), Color(0.34, 0.36, 0.4), "carpet"], # security office
			[Rect2(10, 10, 5, 8.8), Color(0.6, 0.62, 0.6), "vinyl"], # locker room
			[Rect2(21.2, 10, 4.4, 4.4), Color(0.8, 0.82, 0.82), "vinyl"], # first aid
			[Rect2(25.6, 10, 4.4, 4.4), Color(0.55, 0.5, 0.42), "vinyl"], # drivers' room
			[Rect2(-30, 10, 8.8, 8.8), Color(0.5, 0.5, 0.48), "concrete"], # tool crib
			[Rect2(-15, 21.2, 5, 8.8), Color(0.5, 0.5, 0.48), "concrete"], # parts store
			[Rect2(-18.8, 10, 8.8, 8.8), Color(0.52, 0.54, 0.52), "vinyl"], # cleaner's and PPE stores
		],
		"checker": [[Rect2(10, 21.2, 13, 8.8), 1.0, break_tile, break_tile_b], [Rect2(15, 10, 3.8, 8.8), 0.6, Color(0.86, 0.88, 0.88), Color(0.62, 0.7, 0.74)]],
		"walls": walls,
		"solids": solids,
		"blocks": blocks,
		"platforms": platforms,
		"fixed_decoys": fixed,
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"beams": beams,
		"hang_lights": hang,
		"signs": signs,
		"doorways": doorways,
		"shelf_dressing": dressing,
		"night_lamps": [],
		"trees": [
			[Vector3(39.0, 0, -22.0), 8.0],
			[Vector3(43.0, 0, 25.0), 7.5],
			[Vector3(-42.0, 0, 24.0), 8.5],
			[Vector3(-37.0, 0, -23.0), 7.0],
			[Vector3(18.0, 0, 39.0), 9.0],
			[Vector3(-16.0, 0, -39.0), 8.0],
		],
		"room_names": [
			[Rect2(-30.0, -30.0, 20.0, 20.0), "Storage room", -1.0, 10.0],
			[Rect2(10.0, -10.0, 20.0, 20.0), "Loading dock", -1.0, 10.0],
			[Rect2(-30.0, -10.0, 20.0, 20.0), "Packing bay", -1.0, 10.0],
			[Rect2(10.0, -30.0, 20.0, 20.0), "Hunter staging", -1.0, 10.0],
			[Rect2(10.0, 21.2, 7.5, 8.8), "Break room", -1.0, 10.0],
			[Rect2(17.5, 21.2, 5.5, 8.8), "Kitchenette", -1.0, 10.0],
			[Rect2(23.0, 21.2, 7.0, 8.8), "Shift office", -1.0, 10.0],
			[Rect2(10.0, 10.0, 5.0, 8.8), "Locker room", -1.0, 10.0],
			[Rect2(15.0, 10.0, 3.8, 4.4), "Men's toilets", -1.0, 10.0],
			[Rect2(15.0, 14.4, 3.8, 4.4), "Women's toilets", -1.0, 10.0],
			[Rect2(21.2, 10.0, 4.4, 4.4), "First aid room", -1.0, 10.0],
			[Rect2(25.6, 10.0, 4.4, 4.4), "Drivers' room", -1.0, 10.0],
			[Rect2(21.2, 14.4, 8.8, 4.4), "Meeting room", -1.0, 10.0],
			[Rect2(10.0, 18.8, 20.0, 2.4), "Staff corridor", -1.0, 10.0],
			[Rect2(-30.0, 21.2, 9.5, 8.8), "Rec room", -1.0, 10.0],
			[Rect2(-20.5, 21.2, 5.5, 8.8), "Security office", -1.0, 10.0],
			[Rect2(-15.0, 21.2, 5.0, 8.8), "Parts store", -1.0, 10.0],
			[Rect2(-30.0, 10.0, 8.8, 8.8), "Tool crib", -1.0, 10.0],
			[Rect2(-18.8, 10.0, 8.8, 4.4), "Cleaner's store", -1.0, 10.0],
			[Rect2(-18.8, 14.4, 8.8, 4.4), "PPE store", -1.0, 10.0],
			[Rect2(-30.0, 18.8, 20.0, 2.4), "Rec corridor", -1.0, 10.0],
			[Rect2(18.8, 10, 2.4, 8.8), "Staff corridor", -1.0, 10.0],
			[Rect2(-21.2, 10, 2.4, 8.8), "Rec corridor", -1.0, 10.0],
			[Rect2(-10, -30, 20, 60), "Main hall", -1.0, 10.0],
		],
		"lights": [
			[Vector3(16.0, 2.1, 28.6), Color(1.0, 0.55, 0.3), 3.5], # vending glow
			[Vector3(-27.6, 2.3, 28.6), Color(0.7, 0.35, 1.0), 4.5], # arcade glow
			[Vector3(-11.3, 2.3, -18.5), Color(1.0, 0.7, 0.35), 5.0],
			[Vector3(28.5, 2.2, -6), Color(0.5, 0.75, 1.0), 5.0],
			[Vector3(11.5, 2.2, -28), Color(1.0, 0.4, 0.25), 4.5],
			[Vector3(-28.8, 2.2, 7), Color(1.0, 0.85, 0.65), 4.5],
			[Vector3(27.4, 3.0, 3.0), Color(1.0, 0.7, 0.35), 4.0], # dock light
			[Vector3(20.25, 2.5, 28.6), Color(1.0, 0.82, 0.58), 4.0], # kitchen warm corner
		],
		"ceiling_lights": [
			[Vector3(13.75, 3.98, 25.6), warm, 8.0, 2.8], # Break room
			[Vector3(20.25, 3.98, 25.6), warm, 8.0, 2.8], # Kitchenette
			[Vector3(26.5, 3.98, 25.6), warm, 8.0, 2.8], # Shift office
			[Vector3(12.5, 3.98, 14.4), warm, 8.0, 2.8], # Locker room
			[Vector3(16.9, 3.98, 12.2), cool, 5.0, 2.4], # Men's toilets
			[Vector3(16.9, 3.98, 15.4), cool, 5.0, 2.4], # Women's toilets
			[Vector3(23.4, 3.98, 12.2), cool, 5.0, 2.4], # First aid room
			[Vector3(27.8, 3.98, 12.2), warm, 5.0, 2.4], # Drivers' room
			[Vector3(25.6, 3.98, 16.6), warm, 8.0, 2.4], # Meeting room
			[Vector3(15.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(25.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(-25.25, 3.98, 25.6), warm, 8.0, 2.8], # Rec room
			[Vector3(-17.75, 3.98, 25.6), cool, 8.0, 2.8], # Security office
			[Vector3(-12.5, 3.98, 25.6), cool, 8.0, 2.8], # Parts store
			[Vector3(-25.6, 3.98, 14.4), cool, 8.0, 2.8], # Tool crib
			[Vector3(-14.4, 3.98, 12.2), cool, 8.0, 2.4], # Cleaner's store
			[Vector3(-14.4, 3.98, 16.6), cool, 8.0, 2.4], # PPE store
			[Vector3(-25.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(-15.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(-22.0, 3.98, -14.0), cool, 12.0, 3.0],
			[Vector3(22.0, 3.98, -14.0), Color(1.0, 0.74, 0.5), 12.0, 3.0],
			[Vector3(14.0, 3.98, 0.0), cool, 12.0, 3.0],
			[Vector3(-14.0, 3.98, 0.0), warm, 12.0, 3.0],
			[Vector3(0.0, 3.98, 0.0), warm, 14.0, 3.2],
			[Vector3(0.0, 3.98, 12.9), warm, 10.0, 3.0],
			[Vector3(0.0, 3.98, -12.9), warm, 10.0, 3.0],
		],
	}
