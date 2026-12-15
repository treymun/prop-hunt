extends MapBuilder
## Map 3: Supermarket. The whole layout as data, moved out of scripts/map.gd in 1.31.2 (one file per map).
## MapBuilder.defs() reads `def()` (map ids follow MapBuilder.MAP_FILES), MapDressing adds to it, MapBuilder.build() builds
## it; what each key means is written at the top of scripts/map.gd. The helpers of map.gd are this file's own (it extends
## MapBuilder), so they are called without a prefix.

static func def() -> Dictionary:
	var steel := Color(0.55, 0.57, 0.6)
	var shelf := Color(0.62, 0.64, 0.66)
	var counter := Color(0.78, 0.72, 0.58)
	var wood := Color(0.56, 0.42, 0.26)
	var cold := Color(0.58, 0.76, 0.85)
	var warm := Color(1.0, 0.94, 0.82)
	var cool := Color(0.82, 0.93, 1.0)
	var teal := Color(0.15, 0.33, 0.34)
	var dark := Color(0.16, 0.18, 0.19)
	var cream := Color(0.91, 0.89, 0.83)
	var asphalt := Color(0.32, 0.33, 0.33)
	var hedge := Color(0.2, 0.42, 0.22)
	# New props are looked up by name, so parallel branches may append props in any order.
	var wet_sign := PropLibrary.id_of("Wet Floor Sign")
	var produce_crate := PropLibrary.id_of("Produce Crate")
	var soda_crate := PropLibrary.id_of("Soda Crate")
	var basket := PropLibrary.id_of("Shopping Basket")
	var bakery_rack := PropLibrary.id_of("Bakery Rack")
	var mop := PropLibrary.id_of("Mop Bucket")
	var scale := PropLibrary.id_of("Produce Scale")
	var loaf := PropLibrary.id_of("Bread Loaf")
	var car := PropLibrary.id_of("Car")
	var park_lamp := PropLibrary.id_of("Park Lamp")
	var planter := PropLibrary.id_of("Planter Box")
	var cooler := PropLibrary.id_of("Cooler")
	var bench := PropLibrary.id_of("Bench")
	var bike_rack := PropLibrary.id_of("Bike Rack")
	var plant := PropLibrary.id_of("Potted Plant")
	var flower := PropLibrary.id_of("Potted Flower")
	var cart := PropLibrary.id_of("Shopping Cart")
	var dumpster := PropLibrary.id_of("Dumpster")
	var pallet := PropLibrary.id_of("Pallet Stack")
	var cardboard := PropLibrary.id_of("Cardboard Box")
	var metal_crate := PropLibrary.id_of("Metal Crate")

	var walls := [
		# storage room (the wall to the freezer aisle is cut below for a goods door)
		Vector4(-20, -9, 4, 0.4), Vector4(-14, -9, 4, 0.4), # door x -18..-16
	]
	var blocks: Array = []
	var platforms: Array = []
	var solids: Array = []
	var fixed: Array = []
	var dressing: Array = []
	var doorways: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var beams: Array = []
	var trees: Array = []
	var hang: Array = []
	var signs: Array = []
	var lit: Array = []
	var lights: Array = []
	var trim := Color(0.36, 0.3, 0.24)
	var desk_col := Color(0.76, 0.69, 0.56)
	var archive := PropLibrary.id_of("Archive Box")
	var ladder := PropLibrary.id_of("Step Ladder")
	var sacks := PropLibrary.id_of("Sack Pile")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var stroller := PropLibrary.id_of("Stroller")
	var umbrella := PropLibrary.id_of("Umbrella Stand")
	var binders := PropLibrary.id_of("Binders")
	var mug := PropLibrary.id_of("Mug")
	# Map prop rework: a 2 m goods door from the stock room to the freezer aisle, and the old open
	# stock corner split into a staff room and the manager's office (0.2 m partitions, 1.4 m doors).
	_wall_openings(walls, solids, "z", -12.0, -18.0, -9.0, 0.4, 0.0, 4.8, [[-15.5, 2.0, 0.0, 2.4]], cream, "plaster")
	_wall_openings(walls, solids, "x", -12.0, 12.0, 22.0, 0.2, 0.0, 4.8, [[14.5, 1.4, 0.0, 2.3], [19.6, 1.4, 0.0, 2.3]], cream, "plaster") # B1
	_wall_openings(walls, solids, "z", 12.0, -18.0, -12.0, 0.2, 0.0, 4.8, [], cream, "plaster") # B2
	_wall_openings(walls, solids, "z", 17.2, -18.0, -12.0, 0.2, 0.0, 4.8, [], cream, "plaster") # B3
	for dt: Array in [["x", -12.0, 14.5, 0.0], ["x", -12.0, 19.6, 0.0]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)

	# ---- shell: real window openings, storefront bulkheads and a framed entrance
	# The storefront is cut into the wall so the glass shows the apron and street instead
	# of a lit panel. Piers stay in `walls` (they keep the wainscot), sills and headers
	# become plain solids, and the window planes are double-sided.
	var front_l_holes: Array = [
		[-17.2, 6.4, 0.95, 3.15],
		[-7.4, 6.6, 0.95, 3.15],
	]
	var front_r_holes: Array = [
		[7.3, 6.4, 0.95, 3.15],
		[16.6, 6.8, 0.95, 3.15],
	]
	_wall_openings(walls, solids, "x", 18.0, -22.0, -3.0, 0.4, 0.0, 4.8, front_l_holes, cream, "plaster")
	_wall_openings(walls, solids, "x", 18.0, 3.0, 22.0, 0.4, 0.0, 4.8, front_r_holes, cream, "plaster")
	_glass_row(windows, "x", 18.0, front_l_holes)
	_glass_row(windows, "x", 18.0, front_r_holes)
	var east_holes: Array = [
		[-15.0, 4.0, 2.75, 3.8],
		[-8.0, 5.0, 1.2, 3.15],
		[1.2, 5.4, 2.2, 3.4],
		[11.4, 4.4, 2.2, 3.4],
	]
	_wall_openings(walls, solids, "z", 22.0, -18.0, 18.0, 0.4, 0.0, 4.8, east_holes, cream, "plaster")
	_glass_row(windows, "z", 22.0, east_holes)
	var west_holes: Array = [
		[-13.5, 4.4, 2.3, 3.4],
		[-1.0, 6.0, 2.7, 3.6],
		[7.0, 3.0, 2.0, 3.2],
		[12.5, 5.6, 2.0, 3.3],
	]
	_wall_openings(walls, solids, "z", -22.0, -18.0, 18.0, 0.4, 0.0, 4.8, west_holes, cream, "plaster")
	_glass_row(windows, "z", -22.0, west_holes)
	var back_holes: Array = [
		[-17.0, 4.4, 2.3, 3.4],
		[-6.5, 4.4, 2.6, 3.5], # under the ceiling bulkhead (it cut off the top 40%)
		[5.1, 4.4, 2.6, 3.5],
		[14.6, 3.6, 2.3, 3.4],
	]
	_wall_openings(walls, solids, "x", -18.0, -22.0, 22.0, 0.4, 0.0, 4.8, back_holes, cream, "plaster")
	_glass_row(windows, "x", -18.0, back_holes)

	# Storefront bulkhead under the front glass, inside and out, plus a stone sill.
	for bay: Array in [front_l_holes, front_r_holes]:
		for h: Array in bay:
			var hx: float = float(h[0])
			var hw: float = float(h[1])
			var hb: float = float(h[2])
			panels.append([Vector3(hx, hb * 0.5, 18.225), Vector3(hw, hb, 0.04), teal, "tile"])
			panels.append([Vector3(hx, hb * 0.5, 17.775), Vector3(hw, hb, 0.04), teal, "tile"])
			panels.append([Vector3(hx, hb + 0.03, 18.27), Vector3(hw + 0.12, 0.07, 0.14), steel, "metal"])
			panels.append([Vector3(hx, hb + 0.03, 17.73), Vector3(hw + 0.12, 0.07, 0.14), steel, "metal"])

	# Recessed sliding doors either side of the 2.4 m entrance opening.
	for side: float in [-1.0, 1.0]:
		var dx := side * 2.05
		solids.append([Vector3(dx, 1.43, 18.0), Vector3(1.85, 2.76, 0.07), Color(0.55, 0.72, 0.8, 0.3), "glass"])
		panels.append([Vector3(dx, 1.43, 18.04), Vector3(1.95, 0.07, 0.08), dark, "metal"])
		panels.append([Vector3(dx, 1.45, 17.96), Vector3(1.95, 0.07, 0.08), dark, "metal"])
		panels.append([Vector3(dx - 0.93, 1.43, 18.0), Vector3(0.07, 2.8, 0.1), dark, "metal"])
		panels.append([Vector3(dx + 0.93, 1.43, 18.0), Vector3(0.07, 2.8, 0.1), dark, "metal"])
		panels.append([Vector3(dx + side * 0.67, 1.15, 17.94), Vector3(0.05, 0.5, 0.06), steel, "metal"])
	panels.append([Vector3(0, 2.86, 18.0), Vector3(6.1, 0.08, 0.12), dark, "metal"])
	panels.append([Vector3(0, 3.2, 18.0), Vector3(5.7, 0.6, 0.06), Color(0.55, 0.72, 0.8, 0.3), "glass"])
	panels.append([Vector3(0, 2.88, 17.96), Vector3(5.7, 0.06, 0.08), dark, "metal"])
	panels.append([Vector3(0, 3.5, 17.96), Vector3(5.7, 0.06, 0.08), dark, "metal"])

	# A shallow lower bulkhead around the sales floor, so the ceiling has a real edge.
	for bh in [
		[Vector4(0, 17.45, 44, 1.1), 3.72],
		[Vector4(0, -17.45, 44, 1.1), 3.72],
		[Vector4(-21.45, 0, 1.1, 36), 3.72],
		[Vector4(21.45, 0, 1.1, 36), 3.72],
	]:
		platforms.append({"r": bh[0], "y": bh[1], "t": 0.22, "color": Color(0.82, 0.81, 0.77), "mat": "painted"})
	for bx: float in [-19.0, -15.0, -11.0, -7.0, -3.0, 1.0, 5.0, 9.0, 13.0, 17.0]:
		for bz: float in [17.42, -17.42]:
			panels.append([Vector3(bx, 3.58, bz), Vector3(0.18, 0.04, 0.18), warm, "painted"])
	for bz: float in [-14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0]:
		for bx: float in [-21.42, 21.42]:
			panels.append([Vector3(bx, 3.58, bz), Vector3(0.18, 0.04, 0.18), cool, "painted"])

	platforms.append({"r": Vector4(0, 0, 44, 36), "y": 4.28, "t": 0.36, "color": Color(0.86, 0.85, 0.81), "mat": "painted"})
	for gx: float in [-18.0, -14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0, 18.0]:
		panels.append([Vector3(gx, 4.075, 0), Vector3(0.05, 0.03, 36.0), Color(0.7, 0.71, 0.72)])
	for gz: float in [-14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0]:
		panels.append([Vector3(0, 4.08, gz), Vector3(44.0, 0.03, 0.05), Color(0.7, 0.71, 0.72)])
	for vent: Array in [[-12.0, -6.0], [0.0, -6.0], [12.0, -6.0], [-12.0, 4.0], [0.0, 4.0], [12.0, 4.0]]:
		panels.append([Vector3(float(vent[0]), 4.07, float(vent[1])), Vector3(1.4, 0.04, 0.9), Color(0.42, 0.44, 0.46)])
	# HVAC duct, sprinkler main and ceiling sensors: the store reads as a working building.
	beams.append([Vector3(0, 3.97, -1.6), Vector3(41.0, 0.42, 0.8), Color(0.62, 0.64, 0.65), "metal"])
	beams.append([Vector3(0, 4.03, 5.4), Vector3(41.0, 0.07, 0.07), Color(0.55, 0.16, 0.13), "painted_metal"])
	for bx: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		panels.append([Vector3(bx, 3.73, -1.6), Vector3(1.0, 0.08, 0.5), Color(0.3, 0.32, 0.33)])
		panels.append([Vector3(bx, 4.07, -1.6), Vector3(0.05, 0.16, 0.05), steel])
		panels.append([Vector3(bx, 4.03, 2.0), Vector3(0.05, 0.08, 6.8), Color(0.55, 0.16, 0.13)])
	for cam: Array in [[-2.0, 17.2], [2.0, 17.2], [-19.0, 0.0], [19.0, 0.0]]:
		panels.append([Vector3(float(cam[0]), 3.86, float(cam[1])), Vector3(0.24, 0.16, 0.4), dark, "painted_metal"])
		panels.append([Vector3(float(cam[0]), 3.98, float(cam[1])), Vector3(0.05, 0.12, 0.05), steel])

	doorways = [
		[Vector2(0, 18), 2.2, "x", false], # entrance, between the sliding panels
		[Vector2(-17, -9), 2.0, "x"], # storage room
		[Vector2(-12, -15.5), 2.0, "z"], # goods door to the freezer aisle
		[Vector2(14.5, -12.0), 1.4, "x", false],
		[Vector2(19.6, -12.0), 1.4, "x", false],
	]

	# ---- exterior shell and service alley
	# The boundary is a 1.1 m wall with steel railings to 2.4 m ("boundary_style"); its collision
	# still runs to boundary_h, so nobody can jump out, but you see the street through it.

	# ground beyond the play boundary: a road and a row of simple neighbourhood buildings
	platforms.append({"r": Vector4(0, 58.0, 140, 64), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})
	platforms.append({"r": Vector4(-58.0, 0, 64, 52), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})
	platforms.append({"r": Vector4(58.0, 0, 64, 52), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})
	platforms.append({"r": Vector4(0, -58.0, 140, 64), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})

	# ---- front apron: pavement, kerb, parking bays, bollards, trolley bay and planting
	# (the floor colours live in `tints`; the paint and street furniture live here)
	for px: float in [-20.0, -17.6, -15.2, -12.8, -10.4, -8.0, -5.6, 6.0, 8.4, 10.8, 13.2, 15.6, 18.0, 20.4]:
		marks.append([Rect2(px, 20.2, 0.09, 4.7), Color(0.78, 0.78, 0.72)])
	for px: float in [-19.0, -16.4, -14.0, -11.6, -9.2, -6.8, 7.2, 9.6, 12.0, 14.4, 16.8, 19.2]:
		panels.append([Vector3(px, 0.1, 20.55), Vector3(1.2, 0.2, 0.22), Color(0.62, 0.62, 0.58), "concrete"])
	marks.append([Rect2(-2.6, 20.0, 5.2, 0.09), Color(0.5, 0.68, 0.5)])
	marks.append([Rect2(-2.6, 24.71, 5.2, 0.09), Color(0.5, 0.68, 0.5)])
	marks.append([Rect2(-2.6, 20.0, 0.09, 4.8), Color(0.5, 0.68, 0.5)])
	marks.append([Rect2(2.51, 20.0, 0.09, 4.8), Color(0.5, 0.68, 0.5)])
	signs.append([Vector3(-6.0, 3.45, 18.28), 0.0, "PICK UP / DROP OFF", 2.6, Color(0.14, 0.3, 0.26)])
	panels.append([Vector3(0, 0.07, 19.7), Vector3(52.0, 0.14, 0.18), Color(0.64, 0.64, 0.6), "concrete"])
	for px: float in [-20.0, -16.0, -12.0, -8.0, 8.0, 12.0, 16.0, 20.0]:
		panels.append([Vector3(px, 0.45, 19.45), Vector3(0.14, 0.9, 0.14), dark, "metal"])
		panels.append([Vector3(px, 0.74, 19.45), Vector3(0.16, 0.08, 0.16), Color(0.9, 0.86, 0.62), "painted"])
	# Trolley bay and a promotion table outside the entrance.
	marks.append([Rect2(-11.4, 19.9, 3.6, 1.7), Color(0.5, 0.53, 0.56)])
	marks.append([Rect2(-11.4, 19.9, 3.6, 0.08), Color(0.9, 0.8, 0.35)])
	for i in 4:
		dressing.append([cart, Vector3(-10.9 + i * 0.55, 0, 20.9), 90.0])
	blocks.append({"r": Vector4(-17.0, 22.6, 1.8, 0.55), "h": 0.52, "color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
	blocks.append({"r": Vector4(17.0, 22.6, 1.8, 0.55), "h": 0.52, "color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
	for px: float in [-17.0, 17.0]:
		for hx: float in [-0.55, 0.0, 0.55]:
			panels.append([Vector3(px + hx, 0.82, 22.6), Vector3(0.48, 0.55, 0.45), hedge, "grass"])
	# Benches facing the storefront.
	for bx: float in [-13.0, 13.0]:
		blocks.append({"r": Vector4(bx, 23.9, 1.9, 0.55), "h": 0.44, "color": Color(0.42, 0.3, 0.2), "mat": "wood"})
		panels.append([Vector3(bx, 0.72, 24.12), Vector3(1.9, 0.55, 0.08), Color(0.42, 0.3, 0.2), "wood"])
		for lx: float in [-0.75, 0.75]:
			panels.append([Vector3(bx + lx, 0.22, 23.9), Vector3(0.1, 0.44, 0.45), dark, "metal"])
	# A delivery van parked by the loading corner (solid, detailed body).
	# (its collision: the whole length up to the bonnet, and the body behind the windscreen)
	blocks.append({"r": Vector4(21.2, 23.4, 4.4, 2.0), "h": 1.1, "color": Color(0.88, 0.88, 0.84), "mat": "look:hidden"})
	solids.append([Vector3(21.7, 1.675, 23.4), Vector3(3.4, 1.15, 1.92), Color(0.88, 0.88, 0.84), "look:hidden"])
	panels.append([Vector3(21.2, 1.1, 23.4), Vector3(4.4, 2.2, 2.0), Color(0.9, 0.9, 0.87), "look:van"])
	# Street trees in the apron corners.
	trees.append([Vector3(-23.4, 0, 23.6), 5.6])

	# ---- facade: stone plinth, fascia, parapet, downpipes, sconces, vents and service doors
	for sx: float in [-22.27, 22.27]:
		panels.append([Vector3(sx, 0.49, 0.0), Vector3(0.08, 0.98, 36.6), Color(0.42, 0.42, 0.4), "concrete"])
	panels.append([Vector3(0, 0.49, -18.27), Vector3(44.6, 0.98, 0.08), Color(0.42, 0.42, 0.4), "concrete"])
	panels.append([Vector3(0, 4.42, 18.31), Vector3(44.0, 0.34, 0.12), teal, "painted_metal"])
	panels.append([Vector3(0, 4.42, -18.31), Vector3(44.0, 0.34, 0.12), teal, "painted_metal"])
	panels.append([Vector3(-22.31, 4.42, 0), Vector3(0.12, 0.34, 36.0), teal, "painted_metal"])
	panels.append([Vector3(22.31, 4.42, 0), Vector3(0.12, 0.34, 36.0), teal, "painted_metal"])
	panels.append([Vector3(0, 4.79, 18.2), Vector3(44.3, 0.14, 0.55), dark, "metal"])
	panels.append([Vector3(0, 4.79, -18.2), Vector3(44.3, 0.14, 0.55), dark, "metal"])
	panels.append([Vector3(-22.2, 4.79, 0), Vector3(0.55, 0.14, 36.3), dark, "metal"])
	panels.append([Vector3(22.2, 4.79, 0), Vector3(0.55, 0.14, 36.3), dark, "metal"])
	for dp: Array in [[-22.32, 17.7], [-22.32, -17.7], [22.32, 17.7], [22.32, -17.7]]:
		panels.append([Vector3(float(dp[0]), 2.35, float(dp[1])), Vector3(0.09, 4.4, 0.09), dark, "metal"])
		panels.append([Vector3(float(dp[0]), 0.16, float(dp[1])), Vector3(0.18, 0.12, 0.18), dark, "metal"])
	for vent_x: float in [-14.0, 13.0]:
		panels.append([Vector3(vent_x, 4.02, 18.36), Vector3(1.3, 0.55, 0.1), Color(0.38, 0.4, 0.41), "metal"])
		for vy: float in [-0.18, -0.06, 0.06, 0.18]:
			panels.append([Vector3(vent_x, 4.02 + vy, 18.42), Vector3(1.15, 0.035, 0.03), Color(0.24, 0.26, 0.27)])
	for vent_z: float in [-6.0, 7.0]:
		panels.append([Vector3(22.36, 4.02, vent_z), Vector3(0.1, 0.55, 1.3), Color(0.38, 0.4, 0.41), "metal"])
		for vy: float in [-0.18, -0.06, 0.06, 0.18]:
			panels.append([Vector3(22.42, 4.02 + vy, vent_z), Vector3(0.03, 0.035, 1.15), Color(0.24, 0.26, 0.27)])
	for vent_z: float in [-8.0]:
		panels.append([Vector3(-22.36, 4.02, vent_z), Vector3(0.1, 0.55, 1.3), Color(0.38, 0.4, 0.41), "metal"])
		for vy: float in [-0.18, -0.06, 0.06, 0.18]:
			panels.append([Vector3(-22.42, 4.02 + vy, vent_z), Vector3(0.03, 0.035, 1.15), Color(0.24, 0.26, 0.27)])
	# Warm sconces wash the storefront at night; they read as small metal lanterns by day.
	for sx: float in [-16.0, -8.0, 8.0, 16.0]:
		panels.append([Vector3(sx, 3.12, 18.38), Vector3(0.2, 0.4, 0.2), dark, "metal"])
		panels.append([Vector3(sx, 3.12, 18.49), Vector3(0.12, 0.26, 0.04), warm, "glass"])
		lights.append([Vector3(sx, 3.08, 18.62), warm, 5.5, 0.7])
	# Two big exterior department posters fill the piers between the shop windows.
	for ep: Array in [[-12.35, 2.9, 2.55, Color(0.24, 0.42, 0.22), "FRESH PRODUCE", Color(0.16, 0.34, 0.18)],
			[11.85, 2.7, 2.35, Color(0.46, 0.32, 0.18), "WEEKLY DEALS", Color(0.52, 0.16, 0.12)]]:
		var epx: float = float(ep[0])
		var epw: float = float(ep[2])
		panels.append([Vector3(epx, 2.15, 18.34), Vector3(epw, 1.1, 0.06), ep[3], "painted_metal"])
		signs.append([Vector3(epx, 2.15, 18.39), 0.0, str(ep[4]), epw - 0.2, ep[5]])
	# Goods-in roller door, canopy and dock markings on the rear elevation.
	panels.append([Vector3(0, 1.6, -18.38), Vector3(5.0, 3.2, 0.1), Color(0.36, 0.38, 0.39), "painted_metal"])
	for sy: float in [0.4, 0.8, 1.2, 1.6, 2.0, 2.4, 2.8]:
		panels.append([Vector3(0, sy, -18.44), Vector3(4.85, 0.06, 0.05), Color(0.24, 0.26, 0.27)])
	panels.append([Vector3(0, 3.34, -18.42), Vector3(5.4, 0.16, 0.16), Color(0.9, 0.78, 0.2), "painted_metal"])
	panels.append([Vector3(0, 3.55, -18.95), Vector3(5.6, 0.1, 1.3), Color(0.2, 0.22, 0.23), "metal"])
	for dx: float in [-2.9, 2.9]:
		panels.append([Vector3(dx, 1.7, -18.44), Vector3(0.12, 3.4, 0.18), dark, "metal"])
	signs.append([Vector3(0, 3.9, -18.44), 180.0, "GOODS IN  ·  DELIVERIES", 3.6, Color(0.2, 0.22, 0.24)])
	panels.append([Vector3(0, 0.12, -18.82), Vector3(5.4, 0.24, 0.9), Color(0.55, 0.55, 0.51), "concrete"])
	marks.append([Rect2(-2.4, -20.5, 4.8, 0.12), Color(0.9, 0.78, 0.2)])
	panels.append([Vector3(11.75, 2.2, -18.35), Vector3(2.4, 1.05, 0.06), Color(0.3, 0.42, 0.34), "painted_metal"])
	signs.append([Vector3(11.75, 2.2, -18.4), 180.0, "STAFF PARKING", 2.2, Color(0.18, 0.34, 0.2)])
	panels.append([Vector3(-11.75, 2.0, -18.36), Vector3(1.8, 0.8, 0.05), Color(0.54, 0.5, 0.4), "painted_metal"])
	signs.append([Vector3(-11.75, 2.0, -18.41), 180.0, "RECEIVING", 1.6, Color(0.4, 0.28, 0.12)])
	panels.append([Vector3(3.6, 1.9, -18.26), Vector3(0.7, 0.45, 0.12), Color(0.32, 0.34, 0.35), "metal"])
	panels.append([Vector3(-3.0, 1.45, -18.36), Vector3(0.45, 0.9, 0.14), Color(0.5, 0.22, 0.14), "painted_metal"])
	lights.append([Vector3(0.0, 3.1, -18.7), warm, 8.0, 0.8])
	# Staff doors on the back and side elevations (visual service doors).
	panels.append([Vector3(8.0, 1.1, -18.31), Vector3(1.25, 2.2, 0.1), Color(0.3, 0.34, 0.35), "painted_metal"])
	panels.append([Vector3(8.0, 2.24, -18.33), Vector3(1.45, 0.12, 0.16), dark, "metal"])
	panels.append([Vector3(8.0, 1.1, -18.37), Vector3(0.06, 0.36, 0.06), steel, "metal"])
	panels.append([Vector3(8.25, 2.65, -18.34), Vector3(1.8, 0.5, 0.2), Color(0.36, 0.12, 0.12), "painted"])
	panels.append([Vector3(22.31, 1.1, -11.7), Vector3(0.1, 2.2, 1.2), Color(0.3, 0.34, 0.35), "painted_metal"])
	panels.append([Vector3(22.33, 2.24, -11.7), Vector3(0.16, 0.12, 1.4), dark, "metal"])
	panels.append([Vector3(22.37, 1.1, -11.7), Vector3(0.06, 0.36, 0.06), steel, "metal"])
	panels.append([Vector3(-22.31, 1.1, -16.7), Vector3(0.1, 2.2, 1.2), Color(0.3, 0.34, 0.35), "painted_metal"])
	panels.append([Vector3(-22.33, 2.24, -16.7), Vector3(0.16, 0.12, 1.4), dark, "metal"])
	panels.append([Vector3(-22.37, 1.1, -16.7), Vector3(0.06, 0.36, 0.06), steel, "metal"])

	# ---- service alley: dumpsters, pallets, condensers, pipes and a low hedge screen
	for dz: float in [-8.0, 8.0]:
		blocks.append({"r": Vector4(dz, -24.2, 2.0, 1.1), "h": 1.35, "color": Color(0.17, 0.36, 0.26), "mat": "look:skip"})
	for pz: float in [-19.1, -20.1]:
		dressing.append([pallet, Vector3(-14.5, 0, pz), 90.0])
		dressing.append([cardboard, Vector3(-14.5, 0.45, pz), 20.0])
	dressing.append([metal_crate, Vector3(14.2, 0, -19.0), 0.0])
	dressing.append([metal_crate, Vector3(14.2, 0.8, -19.0), 15.0])
	dressing.append([pallet, Vector3(15.6, 0, -19.0), 0.0])
	# Wall-mounted condensers and pipework on the east alley.
	for az: float in [-2.5, 5.5]:
		panels.append([Vector3(22.5, 3.3, az), Vector3(1.3, 0.9, 0.42), Color(0.72, 0.73, 0.72), "look:fan", 90.0])
	panels.append([Vector3(22.38, 1.9, -8.8), Vector3(0.1, 3.2, 0.1), Color(0.36, 0.37, 0.36), "metal"])
	panels.append([Vector3(22.38, 1.9, -3.0), Vector3(0.1, 3.2, 0.1), Color(0.36, 0.37, 0.36), "metal"])
	panels.append([Vector3(22.46, 0.9, 8.8), Vector3(0.62, 1.8, 0.36), Color(0.5, 0.53, 0.53), "look:switch", 90.0])
	signs.append([Vector3(22.27, 2.6, 15.7), 90.0, "DELIVERIES", 2.2, Color(0.22, 0.24, 0.26)])
	panels.append([Vector3(22.36, 2.2, 6.4), Vector3(0.06, 1.0, 2.2), Color(0.56, 0.4, 0.24), "painted_metal"])
	signs.append([Vector3(22.41, 2.2, 6.4), 90.0, "FRESHLY BAKED", 2.0, Color(0.42, 0.26, 0.1)])
	panels.append([Vector3(22.31, 2.85, 14.3), Vector3(0.22, 0.5, 0.22), dark, "metal"])
	lights.append([Vector3(22.56, 2.75, 14.3), cool, 6.0, 0.7])
	panels.append([Vector3(-22.31, 2.85, 5.0), Vector3(0.22, 0.5, 0.22), dark, "metal"])
	lights.append([Vector3(-22.56, 2.75, 5.0), cool, 6.0, 0.7])
	panels.append([Vector3(25.65, 2.85, 8.0), Vector3(0.22, 0.5, 0.22), dark, "metal"])
	panels.append([Vector3(25.7, 1.85, 8.0), Vector3(0.08, 1.5, 0.08), dark, "metal"]) # lamp pole on the low wall
	lights.append([Vector3(25.47, 2.75, 8.0), cool, 6.0, 0.7])
	dressing.append([6, Vector3(24.7, 0, -9.0), 0.0])
	dressing.append([48, Vector3(24.7, 0, 1.1), 90.0])
	dressing.append([cardboard, Vector3(24.7, 0.45, 1.1), 20.0])
	dressing.append([metal_crate, Vector3(24.9, 0, -2.2), 90.0])
	panels.append([Vector3(25.7, 0.03, 0.0), Vector3(0.3, 0.05, 5.0), Color(0.16, 0.17, 0.18), "metal"])
	panels.append([Vector3(25.72, 0.62, 6.0), Vector3(0.04, 0.75, 1.05), Color(0.56, 0.48, 0.3), "painted_metal"])
	signs.append([Vector3(25.66, 0.62, 6.0), 270.0, "NO PARKING", 0.95, Color(0.44, 0.14, 0.1)])
	signs.append([Vector3(8.25, 2.65, -18.46), 180.0, "STAFF ENTRANCE", 1.8, Color(0.3, 0.12, 0.12)])
	signs.append([Vector3(22.36, 3.12, -11.7), 90.0, "STAFF ONLY", 1.8, Color(0.3, 0.12, 0.12)])
	# A couple of hedge planter runs soften the long service walls.
	for hz: float in [-21.5, -16.0, -10.5, 4.0, 10.0, 15.5]:
		for side: float in [-1.0, 1.0]:
			blocks.append({"r": Vector4(side * 25.3, hz, 0.8, 3.4), "h": 0.48,
				"color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
			for bi in 3:
				var bz := hz - 1.15 + float(bi) * 1.15
				var bh := 0.55 + 0.15 * float(bi % 2)
				panels.append([Vector3(side * 25.3, 0.48 + bh * 0.5, bz), Vector3(0.7, bh, 1.0), hedge, "grass"])
	for hx: float in [-20.5, -12.0, 12.0, 20.5]:
		blocks.append({"r": Vector4(hx, -25.3, 3.4, 0.8), "h": 0.48,
			"color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
		for bi in 3:
			var bx := hx - 1.15 + float(bi) * 1.15
			var bh := 0.55 + 0.15 * float(bi % 2)
			panels.append([Vector3(bx, 0.48 + bh * 0.5, -25.3), Vector3(1.0, bh, 0.7), hedge, "grass"])
	# Front boundary planting, seen through the entrance and the shop windows.
	for hx: float in [-18.0, -9.0, 9.0, 18.0]: # the middle bed gave way to the props' lobby
		blocks.append({"r": Vector4(hx, 25.05, 4.2, 0.85), "h": 0.4,
			"color": Color(0.46, 0.45, 0.42), "mat": "concrete"})
		for bi in 4:
			var bx := hx - 1.55 + float(bi) * 1.03
			var bh := 0.8 + 0.2 * float((bi + absi(int(hx))) % 2)
			panels.append([Vector3(bx, 0.4 + bh * 0.5, 25.05), Vector3(0.95, bh, 0.7), hedge, "grass"])
	# Wall-mounted alley lights.
	for al: Array in [[-9.4, -18.31, 0.0], [22.31, -5.1, 90.0]]:
		panels.append([Vector3(float(al[0]), 3.15, float(al[1])), Vector3(0.22, 0.3, 0.22), dark, "metal"])
	lights.append([Vector3(-9.4, 3.0, -18.66), cool, 7.0, 0.8])
	lights.append([Vector3(22.66, 3.0, -5.0), cool, 7.0, 0.8])

	# ---- across the boundary: road, markings, tall lamps, parked cars, trees and a skyline
	marks.append([Rect2(-70.0, 32.95, 140.0, 0.1), Color(0.85, 0.78, 0.5)])
	marks.append([Rect2(-70.0, 33.25, 140.0, 0.1), Color(0.85, 0.78, 0.5)])
	for zx: float in [-1.8, -1.2, -0.6, 0.0, 0.6, 1.2, 1.8]:
		marks.append([Rect2(zx, 29.2, 0.34, 7.6), Color(0.86, 0.86, 0.82)])
	for sx: float in [-24.0, 0.0, 24.0]:
		panels.append([Vector3(sx, 2.7, 27.1), Vector3(0.14, 5.4, 0.14), Color(0.28, 0.29, 0.3), "metal"])
		panels.append([Vector3(sx, 5.34, 27.6), Vector3(0.14, 0.12, 1.1), Color(0.28, 0.29, 0.3), "metal"])
		panels.append([Vector3(sx, 5.24, 28.05), Vector3(0.55, 0.2, 0.45), Color(0.86, 0.84, 0.72), "painted_metal"])
		lights.append([Vector3(sx, 5.08, 28.05), warm, 15.0, 0.9])
	for cx: float in [-13.0, 3.0, 19.0]:
		dressing.append([car, Vector3(cx, 0, 30.6), 90.0])
	for tx: float in [-34.0, -20.0, 10.0, 30.0, 48.0]:
		trees.append([Vector3(tx, 0, 38.6), 7.0 + absf(tx) * 0.025])
	var blocks_front: Array = [
		[-44.0, 11.0, 16.0, Color(0.62, 0.52, 0.42), Color(0.18, 0.3, 0.34), "MARKET"],
		[-25.0, 8.0, 15.0, Color(0.78, 0.73, 0.62), Color(0.44, 0.25, 0.14), "CAFE"],
		[-6.0, 14.0, 18.0, Color(0.7, 0.63, 0.53), Color(0.2, 0.34, 0.3), "HIGH STREET"],
		[15.0, 9.0, 16.0, Color(0.72, 0.65, 0.55), Color(0.16, 0.36, 0.26), "PHARMACY"],
		[36.0, 12.0, 17.0, Color(0.55, 0.5, 0.45), Color(0.36, 0.14, 0.14), "CINEMA"],
	]
	for b: Array in blocks_front:
		var bx: float = float(b[0])
		var bh: float = float(b[1])
		var bw: float = float(b[2])
		var body: Color = b[3]
		var accent: Color = b[4]
		var label: String = str(b[5])
		panels.append([Vector3(bx, bh * 0.5, 47.0), Vector3(bw, bh, 10.0), body, "concrete"])
		panels.append([Vector3(bx, bh + 0.16, 47.0), Vector3(bw + 0.5, 0.32, 10.5), dark, "metal"])
		panels.append([Vector3(bx, 1.6, 41.94), Vector3(bw - 2.0, 2.4, 0.08), Color(0.3, 0.42, 0.5), "glass"])
		panels.append([Vector3(bx, 3.0, 42.3), Vector3(bw - 1.2, 0.16, 0.9), accent, "painted_metal"])
		for fy: float in [6.0, 8.6, 11.2, 13.8]:
			if fy < bh - 1.2:
				panels.append([Vector3(bx, fy, 41.93), Vector3(bw - 2.0, 1.0, 0.06), Color(0.34, 0.45, 0.53), "glass"])
				panels.append([Vector3(bx, fy + 0.66, 41.92), Vector3(bw - 2.0, 0.2, 0.05), dark, "painted_metal"])
		for mx: float in [-0.33, 0.0, 0.33]:
			panels.append([Vector3(bx + bw * mx * 0.5, 1.6, 41.99), Vector3(0.1, 2.4, 0.05), dark, "metal"])
		signs.append([Vector3(bx, 3.75, 42.02), 180.0, label, minf(bw - 2.0, 4.2), accent])
		panels.append([Vector3(bx - bw * 0.24, bh + 1.0, 47.0), Vector3(2.2, 1.4, 2.2), Color(0.45, 0.46, 0.47), "metal"])
		panels.append([Vector3(bx + bw * 0.22, bh + 0.7, 46.0), Vector3(1.4, 0.8, 1.4), Color(0.55, 0.56, 0.55), "metal"])
	# A far tree line and simple side-street buildings close every window view.
	for tx: float in [-62.0, -50.0, 56.0, 68.0]:
		trees.append([Vector3(tx, 0, 44.0), 9.0])
	for sx: float in [-40.0, 40.0]:
		panels.append([Vector3(sx, 5.0, 10.0), Vector3(14.0, 10.0, 30.0), Color(0.6, 0.57, 0.5), "concrete"])
		panels.append([Vector3(sx, 10.2, 10.0), Vector3(14.5, 0.4, 30.5), dark, "metal"])
		for fy: float in [3.0, 6.0, 9.0]:
			panels.append([Vector3(sx + (7.05 if sx < 0.0 else -7.05), fy, 10.0), Vector3(0.06, 1.1, 26.0),
				Color(0.36, 0.46, 0.53), "glass"])
	# Rear service road backdrop: low industrial units and trees behind the back wall.
	for b in [[-29.0, 7.0, 15.0, Color(0.55, 0.5, 0.45), "STORAGE"],
			[0.0, 9.0, 18.0, Color(0.48, 0.55, 0.6), "WORKS"],
			[29.0, 6.0, 15.0, Color(0.6, 0.55, 0.48), "DEPOT"]]:
		var bx: float = float(b[0])
		var bh: float = float(b[1])
		var bw: float = float(b[2])
		var body: Color = b[3]
		panels.append([Vector3(bx, bh * 0.5, -38.0), Vector3(bw, bh, 8.0), body, "concrete"])
		panels.append([Vector3(bx, bh + 0.18, -38.0), Vector3(bw + 0.4, 0.36, 8.4), dark, "metal"])
		panels.append([Vector3(bx, 2.0, -33.94), Vector3(bw - 2.0, 1.8, 0.06), Color(0.32, 0.42, 0.48), "glass"])
		panels.append([Vector3(bx, 4.2, -33.92), Vector3(bw - 1.4, 0.16, 0.7), Color(0.28, 0.3, 0.31), "painted_metal"])
		signs.append([Vector3(bx, 3.3, -33.9), 0.0, str(b[4]), minf(bw - 4.0, 3.4), Color(0.2, 0.22, 0.24)])
	for tx: float in [-42.0, -16.0, 16.0, 42.0]:
		trees.append([Vector3(tx, 0, -31.0), 7.5])


	# ---- ceiling lamps: bright enough that no corner of the store goes dark
	for lz: float in [-8.0, 0.0, 7.0]:
		for lx: float in [-9.0, 0.0, 9.0]:
			hang.append([Vector3(lx, 3.25, lz), warm, 12.0, 1.5])
	for lz: float in [-2.0, 8.0, 15.0]:
		hang.append([Vector3(-17.0, 3.15, lz), warm, 11.0, 1.4])
		hang.append([Vector3(17.0, 3.15, lz), Color(1.0, 0.89, 0.72) if lz < 0.0 else warm, 11.0, 1.4])
	for lx: float in [-17.0, 0.0]:
		hang.append([Vector3(lx, 3.2, -15.0), Color(0.8, 0.87, 0.93), 11.0, 1.4])
	hang.append([Vector3(14.6, 3.2, -15.0), warm, 6.0, 1.0]) # staff room
	hang.append([Vector3(19.6, 3.2, -15.0), warm, 6.0, 1.0]) # manager's office
	hang.append([Vector3(-17.0, 3.2, -11.0), warm, 9.0, 1.1])
	hang.append([Vector3(-17.0, 3.2, -16.3), Color(0.8, 0.87, 0.93), 9.0, 1.1])
	hang.append([Vector3(16.0, 3.2, -11.0), Color(0.8, 0.87, 0.93), 9.0, 1.1])
	hang.append([Vector3(0.0, 3.15, 11.0), warm, 12.0, 1.5])
	hang.append([Vector3(0.0, 3.15, 16.0), warm, 11.0, 1.4])

	# ---- checkout lanes with belts, impulse shelves, baskets and queue markings
	var lane_x: Array[float] = [-9.0, 0.0, 9.0]
	for li in lane_x.size():
		var cx: float = lane_x[li]
		blocks.append({"r": Vector4(cx, 13, 5, 1.4), "h": 1.0, "color": counter})
		panels.append([Vector3(cx, 1.012, 13.15), Vector3(3.4, 0.024, 0.9), Color(0.16, 0.17, 0.19)])
		panels.append([Vector3(cx, 1.03, 12.7), Vector3(0.08, 0.06, 0.2), Color(0.55, 0.57, 0.6)])
		panels.append([Vector3(cx, 0.54, 13.71), Vector3(4.7, 0.72, 0.02), Color(0.62, 0.55, 0.42)])
		panels.append([Vector3(cx, 0.1, 13.72), Vector3(4.7, 0.2, 0.03), Color(0.22, 0.24, 0.26)])
		panels.append([Vector3(cx, 1.01, 13.73), Vector3(4.8, 0.04, 0.05), Color(0.4, 0.42, 0.44)])
		signs.append([Vector3(cx, 0.56, 13.735), 0.0, "TODAY'S DEALS", 2.0,
			Color(0.62, 0.12, 0.1) if li % 2 == 0 else Color(0.14, 0.32, 0.24)])
		fixed.append([36, Vector3(cx, 1.0, 12.9), 0.0]) # register
		fixed.append([32, Vector3(cx - 1.85, 1.0, 13.0), 90.0]) # cereal impulse
		if li < 2:
			fixed.append([33, Vector3(cx + 1.85, 1.0, 13.0), 270.0]) # cans impulse
		fixed.append([basket, Vector3(cx + 2.0, 0, 14.35), 0.0])
		marks.append([Rect2(cx - 2.25, 14.25, 0.1, 2.9), Color(0.9, 0.86, 0.62)])
		marks.append([Rect2(cx + 2.25, 14.25, 0.1, 2.9), Color(0.9, 0.86, 0.62)])
		signs.append([Vector3(cx, 3.34, 12.35), 0.0, "LANE %d" % (li + 1), 1.4, Color(0.14, 0.28, 0.4)])
		for rx: float in [-0.55, 0.55]:
			panels.append([Vector3(cx + rx, 3.88, 12.35), Vector3(0.03, 0.45, 0.03), Color(0.18, 0.2, 0.22)])
		# Counter joinery: end caps, top rim, card reader, printer and bag stack.
		for ex: float in [-2.53, 2.53]:
			panels.append([Vector3(cx + ex, 0.52, 13.0), Vector3(0.06, 0.92, 1.38), Color(0.44, 0.34, 0.22), "wood"])
			panels.append([Vector3(cx + ex, 1.02, 13.0), Vector3(0.1, 0.05, 1.5), dark, "metal"])
		panels.append([Vector3(cx, 1.02, 12.28), Vector3(5.06, 0.05, 0.1), dark, "metal"])
		panels.append([Vector3(cx, 1.02, 13.72), Vector3(5.06, 0.05, 0.1), dark, "metal"])
		panels.append([Vector3(cx - 1.35, 1.09, 13.52), Vector3(0.26, 0.14, 0.18), dark, "painted_metal"])
		panels.append([Vector3(cx - 1.35, 1.16, 13.47), Vector3(0.18, 0.07, 0.02), Color(0.55, 0.85, 0.62), "glass"])
		panels.append([Vector3(cx + 1.3, 1.09, 12.75), Vector3(0.28, 0.18, 0.3), Color(0.72, 0.74, 0.75), "painted_metal"])
		for bag: float in [0.0, 0.36, 0.72]:
			panels.append([Vector3(cx + 2.25, 1.08 + bag, 12.7), Vector3(0.3, 0.3, 0.22), Color(0.92, 0.88, 0.76), "fabric"])
		# A row of magazines at the lane head makes the counter feel stocked.
		for mi in 5:
			panels.append([Vector3(cx - 2.1 + float(mi) * 0.23, 1.14, 13.62), Vector3(0.2, 0.26, 0.03),
				[Color(0.7, 0.2, 0.18), Color(0.2, 0.4, 0.62), Color(0.85, 0.7, 0.2), Color(0.28, 0.55, 0.32), Color(0.6, 0.3, 0.6)][mi]])
		panels.append([Vector3(cx - 2.1, 0.98, 13.6), Vector3(1.15, 0.04, 0.18), dark, "metal"])

	# ---- grocery gondolas (map prop rework): five gondolas, each in two 7 m runs either side of a
	# cross aisle, 3 m clear aisles and an end cap at both ends of every run. Each run is a section.
	var shelf_x: Array[float] = [-8.4, -4.2, 0.0, 4.2, 8.4]
	var runs: Array = [[-8.0, 7.0], [2.5, 7.0]] # [centre z, length]
	var chips := PropLibrary.id_of("Chip Bags")
	var pasta := PropLibrary.id_of("Pasta Boxes")
	var juice := PropLibrary.id_of("Juice Bottles")
	var water := PropLibrary.id_of("Water Pack")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var tissue := PropLibrary.id_of("Toilet Paper")
	# [run A (back), run B (front)] per gondola: decoy section, then the static fill
	var shelf_sections: Array = [
		[33, pasta, 33, pasta], [32, chips, loaf, pasta],
		[pasta, 33, 32, 33], [chips, 32, chips, loaf],
		[juice, water, soda_crate, juice], [soda_crate, juice, water, 1],
		[tissue, detergent, tissue, 1], [detergent, tissue, detergent, juice],
		[detergent, tissue, detergent, tissue], [32, 33, pasta, chips],
	]
	var shelf_fill: Array = [
		[33, pasta, 33, chips], [32, chips, pasta, loaf],
		[pasta, 33, 32, 33], [chips, 32, chips, loaf],
		[juice, water, soda_crate, juice], [soda_crate, juice, water, juice],
		[tissue, detergent, tissue, detergent], [detergent, tissue, detergent, tissue],
		[detergent, tissue, detergent, tissue], [32, 33, pasta, chips],
	]
	var headers: Array = [
		["CANS", "PASTA"], ["SNACKS", "BREAD"], ["DRY GOODS", "CANS"], ["SNACKS", "CEREAL"], ["JUICE", "WATER"],
		["DRINKS", "SODA"], ["PAPER", "HOUSEHOLD"], ["HOUSEHOLD", "LAUNDRY"], ["CLEANING", "CLEANING"], ["BREAKFAST", "SNACKS"],
	]
	var slot_off: Array[float] = [-2.55, -0.85, 0.85, 2.55]
	var goods_levels: Array[float] = [0.4, 1.08, 1.80]
	var gi := 0
	for si in shelf_x.size():
		var sx: float = shelf_x[si]
		for ri in runs.size():
			var rz: float = float(runs[ri][0])
			var rl: float = float(runs[ri][1])
			var sec := si * 2 + ri
			blocks.append({"r": Vector4(sx, rz, 1.2, rl), "h": 0.4, "color": shelf})
			blocks.append({"r": Vector4(sx, rz - rl * 0.5 + 0.15, 1.2, 0.3), "h": 2.7, "color": steel})
			blocks.append({"r": Vector4(sx, rz + rl * 0.5 - 0.15, 1.2, 0.3), "h": 2.7, "color": steel})
			# solid back panel down the middle, so each aisle is its own corridor
			blocks.append({"r": Vector4(sx, rz, 0.1, rl), "h": 2.48, "color": shelf})
			for level_y: float in [1.04, 1.76, 2.48]:
				platforms.append({"r": Vector4(sx, rz, 1.2, rl), "y": level_y, "t": 0.08, "color": steel})
			for side: float in [-1.0, 1.0]:
				for price_y: float in [1.06, 1.78]:
					panels.append([Vector3(sx + side * 0.617, price_y, rz), Vector3(0.012, 0.05, rl - 0.4), Color(0.92, 0.86, 0.62)])
				panels.append([Vector3(sx + side * 0.615, 2.46, rz), Vector3(0.02, 0.12, rl - 0.2), Color(0.34, 0.36, 0.38)])
				signs.append([Vector3(sx + side * 0.66, 2.72, rz + rl * 0.5 - 0.75), 90.0 if side < 0.0 else 270.0,
					str(headers[sec][0 if side < 0.0 else 1]), 1.0, Color(0.18, 0.3, 0.36)])
			var rows := {} # "side:level" -> [[z, half width], ...]
			for off: float in slot_off:
				for li in 3:
					var section: Array = shelf_sections[sec]
					var id: int = int(section[gi % section.size()])
					var side_index: int = gi % 2
					var side: float = -0.33 if side_index == 0 else 0.33
					fixed.append([id, Vector3(sx + side, goods_levels[li], rz + off), 270.0 if side_index == 0 else 90.0])
					var key := "%d:%d" % [side_index, li]
					var row: Array = rows.get(key, [])
					row.append([rz + off, PropLibrary.size(id).x * 0.5])
					rows[key] = row
					gi += 1
			# dense static stock: same prop visuals, but not decoys and not collidable
			for side_index in 2:
				for li in 3:
					_shelf_row(dressing, shelf_fill[sec], sx + (-0.33 if side_index == 0 else 0.33), goods_levels[li],
						270.0 if side_index == 0 else 90.0, rz - rl * 0.5 + 0.35, rz + rl * 0.5 - 0.35, rows.get("%d:%d" % [side_index, li], []))
			# end caps (their promotions are hand-placed decoys)
			for e: float in [-1.0, 1.0]:
				var ez := rz + e * (rl * 0.5 + 0.3)
				blocks.append({"r": Vector4(sx, ez, 1.2, 0.6), "h": 0.9, "color": counter})
				panels.append([Vector3(sx, 0.92, ez), Vector3(1.24, 0.03, 0.64), Color(0.66, 0.68, 0.7)])
	# Structural columns down the long span, with painted bases and caps.
	for col: Array in [[-12.0, -8.0], [-12.0, 6.0], [12.0, -8.0], [12.0, 6.0]]:
		var colx: float = float(col[0])
		var colz: float = float(col[1])
		blocks.append({"r": Vector4(colx, colz, 0.5, 0.5), "h": 4.08, "color": teal, "mat": "painted_metal"})
		panels.append([Vector3(colx, 0.18, colz), Vector3(0.68, 0.36, 0.68), dark, "painted_metal"])
		panels.append([Vector3(colx, 3.9, colz), Vector3(0.66, 0.2, 0.66), dark, "painted_metal"])
		panels.append([Vector3(colx, 0.95, colz), Vector3(0.54, 0.08, 0.54), Color(0.9, 0.82, 0.55), "painted"])

	# ---- stock room (map prop rework): racks on the back and west walls (base, two boards, uprights),
	# pallets with loads, a box block, milk crates by the doors; the hunters' spawn stays clear.
	for rk: Array in [[Vector4(-17.1, -17.3, 9.0, 1.0), true], [Vector4(-21.3, -14.4, 1.0, 4.4), false]]:
		var rr: Vector4 = rk[0]
		blocks.append({"r": rr, "h": 0.4, "color": shelf})
		for level_y: float in [1.04, 1.76]:
			platforms.append({"r": rr, "y": level_y, "t": 0.08, "color": steel})
		var along_x: bool = rk[1]
		var n_up := int(roundf((rr.z if along_x else rr.w) / 1.5))
		for u in n_up + 1:
			var t := -0.5 + float(u) / float(n_up)
			for edge: float in [-0.47, 0.47]:
				var up := Vector3(rr.x + t * rr.z, 1.05, rr.y + edge * rr.w) if along_x else Vector3(rr.x + edge * rr.z, 1.05, rr.y + t * rr.w)
				panels.append([up, Vector3(0.06, 2.1, 0.06), Color(0.25, 0.4, 0.62), "painted_metal"])
	# Back-room detail: first-aid box, strip curtain, safety board.
	panels.append([Vector3(-12.21, 1.75, -12.3), Vector3(0.05, 0.7, 0.45), cream, "painted"])
	panels.append([Vector3(-12.18, 1.75, -12.3), Vector3(0.02, 0.32, 0.1), Color(0.72, 0.12, 0.1), "painted"])
	panels.append([Vector3(-12.18, 1.75, -12.3), Vector3(0.02, 0.1, 0.32), Color(0.72, 0.12, 0.1), "painted"])
	for strip in 5:
		panels.append([Vector3(-17.9 + float(strip) * 0.36, 1.65, -9.0), Vector3(0.3, 2.1, 0.03),
			Color(0.62, 0.76, 0.8, 0.16), "glass"])
	panels.append([Vector3(-17.0, 2.8, -9.0), Vector3(2.0, 0.1, 0.12), steel, "metal"])
	signs.append([Vector3(-17.0, 3.42, -9.23), 180.0, "STOCK ROOM", 2.0, Color(0.2, 0.24, 0.24)])
	panels.append([Vector3(-21.4, 1.9, -9.25), Vector3(0.9, 0.55, 0.04), Color(0.9, 0.78, 0.2), "painted"])
	panels.append([Vector3(-21.4, 1.9, -9.22), Vector3(0.72, 0.12, 0.02), dark, "painted"])

	# ---- west wall: a long dairy chiller, promotion island and break bench
	blocks.append({"r": Vector4(-21.4, -1.0, 1.2, 14.0), "h": 0.4, "color": shelf})
	blocks.append({"r": Vector4(-21.89, -1.0, 0.2, 14.0), "h": 2.48, "color": shelf})
	for level_y: float in [1.04, 1.76, 2.48]:
		platforms.append({"r": Vector4(-21.4, -1.0, 1.2, 14.0), "y": level_y, "t": 0.08, "color": steel})
		panels.append([Vector3(-20.79, level_y + 0.02, -1.0), Vector3(0.012, 0.05, 14.0), Color(0.92, 0.86, 0.62)])
	var dairy_slots: Array[float] = [-5.6, -1.6, 2.4]
	# Milk, juice and chilled packs (it held soup, cereal and watermelon). The middle shelf carries
	# cartons, yoghurt and cheese built from small boxes: the prop list has no dairy of its own.
	var dairy_ids := [juice, water, cooler, water, juice, soda_crate, juice, water, juice]
	var dairy_avoid: Array = [[], [], []]
	var di := 0
	for slot: float in dairy_slots:
		for li in 3:
			var id: int = int(dairy_ids[di % dairy_ids.size()])
			fixed.append([id, Vector3(-21.05, goods_levels[li], slot), 90.0])
			(dairy_avoid[li] as Array).append([slot, PropLibrary.size(id).x * 0.5])
			di += 1
	_shelf_row(dressing, [water, juice], -21.05, goods_levels[0], 90.0, -7.3, 5.3, dairy_avoid[0])
	_shelf_row(dressing, [juice, juice, water], -21.05, goods_levels[2], 90.0, -7.3, 5.3, dairy_avoid[2])
	var pack_n := 0
	var pack_z := -7.2
	while pack_z < 5.1:
		var clear := true
		for av: Array in dairy_avoid[1]:
			if absf(pack_z - float(av[0])) < 0.24 + float(av[1]):
				clear = false
		if clear:
			_dairy_pack(panels, Vector3(-21.0, goods_levels[1], pack_z), (pack_n / 4) % 3)
		pack_n += 1
		pack_z += 0.43
	# Framed glass doors on the dairy chiller, with handles and a proper header.
	for dz: float in [-6.0, -3.8, -1.6, 0.6, 2.8, 5.0]:
		panels.append([Vector3(-20.71, 1.5, dz), Vector3(0.03, 1.85, 2.06), Color(0.58, 0.76, 0.84, 0.35), "glass"])
		for edge: float in [-1.06, 1.06]:
			panels.append([Vector3(-20.68, 1.5, dz + edge), Vector3(0.05, 1.95, 0.07), dark, "metal"])
		panels.append([Vector3(-20.68, 0.56, dz), Vector3(0.05, 0.07, 2.18), dark, "metal"])
		panels.append([Vector3(-20.68, 2.44, dz), Vector3(0.05, 0.07, 2.18), dark, "metal"])
		panels.append([Vector3(-20.64, 1.32, dz + 0.86), Vector3(0.06, 0.55, 0.05), steel, "metal"])
	panels.append([Vector3(-20.68, 2.6, -1.0), Vector3(0.04, 0.28, 13.8), Color(0.14, 0.3, 0.36), "painted_metal"])
	signs.append([Vector3(-20.64, 2.6, -1.0), 90.0, "DAIRY", 1.6, Color(0.1, 0.28, 0.34)])
	# Milk crates and a promotion card at the end of the run.
	for i in 3:
		dressing.append([soda_crate, Vector3(-20.6, 0, 6.1 - i * 0.45), 90.0])
		dressing.append([soda_crate, Vector3(-20.6, 0.4, 6.1 - i * 0.45), 90.0])
	blocks.append({"r": Vector4(-16.2, 2.6, 3.0, 1.6), "h": 1.0, "color": counter})
	fixed.append([32, Vector3(-17.1, 1.0, 2.3), 90.0])
	fixed.append([33, Vector3(-16.2, 1.0, 2.9), 0.0])
	fixed.append([soda_crate, Vector3(-15.3, 1.0, 2.4), 0.0])
	# (map pass 1.19.0: the break bench and vending machine moved to Customer service; a restock
	# group stands where they were)
	fixed.append([6, Vector3(-12.7, 0, 7.4), 0.0]) # bin
	fixed.append([54, Vector3(-21.58, 0, -8.6), 90.0]) # extinguisher

	# ---- produce corner: display tables, a low bin, a scale and a spill
	blocks.append({"r": Vector4(-17.6, 9.5, 5.6, 1.4), "h": 0.85, "color": counter})
	blocks.append({"r": Vector4(-21.0, 14.2, 1.4, 5.6), "h": 0.85, "color": counter})
	blocks.append({"r": Vector4(-12.9, 16.6, 2.4, 1.2), "h": 0.55, "color": wood}) # 2 m+ off pair 2's hunter point
	fixed.append([34, Vector3(-19.4, 0.85, 9.5), 20.0])
	fixed.append([produce_crate, Vector3(-18.4, 0.85, 9.4), 90.0])
	fixed.append([produce_crate, Vector3(-17.3, 0.85, 9.5), 270.0])
	fixed.append([scale, Vector3(-16.2, 0.85, 9.4), 90.0])
	fixed.append([produce_crate, Vector3(-21.0, 0.85, 12.6), 90.0])
	fixed.append([34, Vector3(-21.0, 0.85, 13.6), 0.0])
	fixed.append([34, Vector3(-13.45, 0.55, 16.6), 0.0])
	fixed.append([produce_crate, Vector3(-12.25, 0.55, 16.5), 0.0])
	fixed.append([wet_sign, Vector3(-15.2, 0, 12.0), 20.0])
	panels.append([Vector3(-17.6, 0.42, 10.21), Vector3(5.4, 0.7, 0.02), Color(0.42, 0.58, 0.36)])
	panels.append([Vector3(-17.6, 0.84, 9.5), Vector3(5.7, 0.02, 1.5), Color(0.36, 0.5, 0.3)])
	panels.append([Vector3(-20.29, 0.42, 14.2), Vector3(0.02, 0.7, 5.4), Color(0.42, 0.58, 0.36)])
	panels.append([Vector3(-21.0, 0.84, 14.2), Vector3(1.5, 0.02, 5.7), Color(0.36, 0.5, 0.3)])
	panels.append([Vector3(-12.9, 0.28, 17.21), Vector3(2.3, 0.4, 0.02), Color(0.45, 0.32, 0.18)])
	marks.append([Rect2(-21.7, 7.9, 9.5, 0.12), Color(0.85, 0.9, 0.75)])
	# Table joinery: stone tops, slatted skirts, corner posts and price cards.
	for side: float in [-1.0, 1.0]:
		for slat in 3:
			panels.append([Vector3(-17.6, 0.28 + float(slat) * 0.18, 9.5 + side * 0.705),
				Vector3(5.5, 0.1, 0.04), Color(0.32, 0.44, 0.25), "painted_metal"])
			panels.append([Vector3(-21.0 + side * 0.705, 0.28 + float(slat) * 0.18, 14.2),
				Vector3(0.04, 0.1, 5.5), Color(0.32, 0.44, 0.25), "painted_metal"])
	panels.append([Vector3(-17.6, 0.825, 9.5), Vector3(5.8, 0.06, 1.55), Color(0.82, 0.8, 0.72), "painted_metal"])
	panels.append([Vector3(-21.0, 0.825, 14.2), Vector3(1.55, 0.06, 5.8), Color(0.82, 0.8, 0.72), "painted_metal"])
	for post: Array in [[-20.3, 8.8], [-20.3, 10.2], [-14.9, 8.8], [-14.9, 10.2], [-20.3, 11.5], [-20.3, 16.9]]:
		panels.append([Vector3(float(post[0]), 0.45, float(post[1])), Vector3(0.08, 0.9, 0.08), wood, "wood"])
	signs.append([Vector3(-17.6, 1.18, 10.24), 0.0, "PICK OF THE DAY", 2.2, Color(0.18, 0.4, 0.2)])
	signs.append([Vector3(-20.32, 1.18, 14.2), 90.0, "LOCAL GREENS", 2.0, Color(0.18, 0.4, 0.2)])
	panels.append([Vector3(-17.6, 0.86, 9.5), Vector3(1.0, 0.02, 0.7), Color(0.24, 0.24, 0.22), "painted_metal"])
	# Fine misting line over the produce tables.
	panels.append([Vector3(-17.6, 2.5, 8.75), Vector3(5.8, 0.06, 0.06), Color(0.82, 0.84, 0.85), "metal"])
	for mz: float in [-19.9, -18.1, -16.3, -14.5]:
		panels.append([Vector3(mz, 2.42, 8.75), Vector3(0.05, 0.18, 0.05), Color(0.82, 0.84, 0.85), "metal"])
		panels.append([Vector3(mz, 2.33, 8.75), Vector3(0.14, 0.05, 0.14), cold, "glass"])
	for extra: Array in [[-20.1, 0.855, 9.5, 0.0], [-21.0, 0.855, 15.2, 0.0], [-21.0, 0.855, 16.4, 90.0]]:
		dressing.append([produce_crate, Vector3(float(extra[0]), float(extra[1]), float(extra[2])), float(extra[3])])

	# ---- bakery and deli: service counter, bread island, racks and stools
	blocks.append({"r": Vector4(21.3, 3.0, 1.8, 8.0), "h": 1.05, "color": counter})
	blocks.append({"r": Vector4(16.6, -2.8, 3.2, 1.4), "h": 0.9, "color": wood})
	panels.append([Vector3(20.39, 1.55, 3.0), Vector3(0.02, 0.75, 7.8), Color(0.6, 0.78, 0.85, 0.35), "glass"])
	for gz: float in [-0.2, 1.4, 3.0, 4.6, 6.0]:
		panels.append([Vector3(20.38, 1.55, gz), Vector3(0.03, 0.75, 0.05), Color(0.2, 0.24, 0.26)])
	panels.append([Vector3(20.38, 1.95, 3.0), Vector3(0.04, 0.06, 8.0), Color(0.2, 0.24, 0.26)])
	panels.append([Vector3(21.78, 2.7, 5.15), Vector3(0.02, 0.8, 2.2), Color(0.18, 0.2, 0.2)])
	for k in 4: # price lines on the menu board behind the counter
		panels.append([Vector3(21.76, 2.95 - 0.17 * float(k), 4.75), Vector3(0.012, 0.04, 0.9 - 0.12 * float(k % 2)), cream, "painted"])
		panels.append([Vector3(21.76, 2.95 - 0.17 * float(k), 5.85), Vector3(0.012, 0.04, 0.3), Color(0.95, 0.78, 0.4), "painted"])
	fixed.append([loaf, Vector3(21.2, 1.05, 0.0), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 0.9), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 1.8), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 3.2), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 4.4), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 5.6), 90.0])
	fixed.append([loaf, Vector3(16.0, 0.9, -2.8), 10.0])
	fixed.append([loaf, Vector3(16.7, 0.9, -3.0), 190.0])
	fixed.append([bakery_rack, Vector3(21.0, 0, -4.6), 270.0])
	fixed.append([bakery_rack, Vector3(21.0, 0, -7.2), 270.0])
	fixed.append([20, Vector3(19.9, 0, 1.4), 0.0])
	fixed.append([54, Vector3(21.58, 0, -9.4), 270.0])
	panels.append([Vector3(14.99, 0.45, -2.8), Vector3(0.02, 0.8, 1.4), Color(0.45, 0.32, 0.18)])
	panels.append([Vector3(16.6, 0.91, -2.8), Vector3(3.3, 0.02, 1.5), Color(0.62, 0.46, 0.28)])
	# Case joinery, display tiers and deli kit.
	panels.append([Vector3(21.3, 1.03, 3.0), Vector3(1.9, 0.05, 8.1), Color(0.86, 0.85, 0.79), "painted_metal"])
	panels.append([Vector3(20.48, 0.45, 3.0), Vector3(0.05, 0.9, 7.8), Color(0.44, 0.34, 0.22), "wood"])
	panels.append([Vector3(20.48, 0.08, 3.0), Vector3(0.05, 0.16, 7.8), dark, "metal"])
	# Two glass shelves with steel edges and a wooden tray each: the loaves seemed to float (1.21.0)
	for shelf_y: float in [1.33, 1.64]:
		panels.append([Vector3(21.12, shelf_y, 3.0), Vector3(1.32, 0.02, 7.6), Color(0.6, 0.8, 0.86, 0.4), "glass"])
		panels.append([Vector3(20.46, shelf_y, 3.0), Vector3(0.03, 0.05, 7.6), steel, "metal"])
		panels.append([Vector3(21.2, shelf_y + 0.02, 3.0), Vector3(0.46, 0.02, 7.4), Color(0.5, 0.34, 0.2), "wood"])
		for zi in 9:
			dressing.append([loaf, Vector3(21.2, shelf_y + 0.03, -0.35 + float(zi) * 0.84 + (0.1 if shelf_y > 1.5 else 0.0)), 90.0])
	for gz: float in [-0.2, 1.4, 3.0, 4.6, 6.0]:
		panels.append([Vector3(20.42, 1.55, gz), Vector3(0.03, 0.8, 0.05), dark, "metal"])
	# Bread island: top cap, legs, lower shelf and a talking sign.
	panels.append([Vector3(16.6, 0.93, -2.8), Vector3(3.35, 0.05, 1.55), Color(0.72, 0.54, 0.34), "wood"])
	for lx: float in [15.2, 18.0]:
		for lz: float in [-3.35, -2.25]:
			panels.append([Vector3(lx, 0.46, lz), Vector3(0.09, 0.9, 0.09), Color(0.34, 0.24, 0.15), "wood"])
	panels.append([Vector3(16.6, 0.3, -2.8), Vector3(2.9, 0.05, 1.2), Color(0.58, 0.43, 0.28), "wood"])
	signs.append([Vector3(16.6, 1.22, -2.8), 0.0, "FRESH BREAD", 1.8, Color(0.5, 0.3, 0.12)])
	# Warm bakery pendants and a pair of cake display cards.
	hang.append([Vector3(19.4, 2.55, 1.2), Color(1.0, 0.85, 0.6), 5.0, 0.9])
	hang.append([Vector3(19.4, 2.55, 5.0), Color(1.0, 0.85, 0.6), 5.0, 0.9])
	hang.append([Vector3(16.6, 2.5, -2.8), Color(1.0, 0.88, 0.66), 4.5, 0.8])
	for cake: Array in [[0.4, Color(0.86, 0.68, 0.42)], [2.2, Color(0.78, 0.42, 0.36)], [4.6, Color(0.9, 0.82, 0.6)]]:
		panels.append([Vector3(20.55, 1.1, float(cake[0])), Vector3(0.3, 0.1, 0.3), cake[1], "painted"])
		panels.append([Vector3(20.55, 1.2, float(cake[0])), Vector3(0.22, 0.1, 0.22), Color(0.9, 0.78, 0.62), "painted"])

	# ---- staff room and manager's office (map prop rework; the old open stock corner)
	panels.append([Vector3(14.6, 1.7, -17.79), Vector3(1.6, 1.0, 0.03), Color(0.62, 0.48, 0.32), "fabric"]) # rota board
	for note: Array in [[14.1, 1.85, Color(0.97, 0.95, 0.85)], [14.6, 1.6, Color(0.9, 0.8, 0.45)], [15.1, 1.8, Color(0.8, 0.9, 0.95)]]:
		panels.append([Vector3(float(note[0]), float(note[1]), -17.76), Vector3(0.3, 0.38, 0.01), note[2], "painted"])
	panels.append([Vector3(13.75, 1.25, -17.79), Vector3(3.3, 0.55, 0.02), Color(0.55, 0.7, 0.67), "tile"]) # splashback
	panels.append([Vector3(19.6, 1.9, -17.79), Vector3(1.3, 0.9, 0.03), Color(0.24, 0.3, 0.4), "painted"]) # office: sales chart
	panels.append([Vector3(19.6, 1.9, -17.77), Vector3(1.1, 0.7, 0.01), Color(0.9, 0.9, 0.86), "painted"])
	for k in 5:
		panels.append([Vector3(19.2 + 0.2 * float(k), 1.63 + 0.5 * [0.2, 0.3, 0.26, 0.4, 0.5][k], -17.76),
			Vector3(0.13, [0.2, 0.3, 0.26, 0.4, 0.5][k], 0.012), Color(0.2, 0.46, 0.62), "painted"])
	signs.append([Vector3(14.5, 2.65, -11.88), 0.0, "STAFF ONLY", 1.5, Color(0.2, 0.24, 0.24)])
	signs.append([Vector3(19.6, 2.65, -11.88), 0.0, "MANAGER", 1.3, Color(0.2, 0.24, 0.24)])

	# ---- entrance: trolley bay, baskets, promotion table, plants and a mat
	for i in 3:
		fixed.append([31, Vector3(-8.8 + i * 0.62, 0, 16.8), 90.0])
	marks.append([Rect2(-9.4, 15.9, 5.3, 1.9), Color(0.52, 0.55, 0.58)])
	marks.append([Rect2(-9.4, 15.86, 5.3, 0.1), Color(0.92, 0.8, 0.35)])
	fixed.append([basket, Vector3(4.0, 0, 16.6), 0.0])
	fixed.append([basket, Vector3(4.7, 0, 16.6), 0.0])
	blocks.append({"r": Vector4(8.8, 16.3, 3.2, 1.4), "h": 1.0, "color": counter})
	fixed.append([32, Vector3(7.9, 1.0, 16.2), 90.0])
	fixed.append([33, Vector3(8.8, 1.0, 16.4), 0.0])
	fixed.append([soda_crate, Vector3(9.6, 1.0, 16.2), 0.0])
	fixed.append([15, Vector3(10.8, 0, 17.0), 0.0])
	fixed.append([15, Vector3(-11.2, 0, 17.0), 0.0])
	marks.append([Rect2(-2.6, 17.25, 5.2, 0.6), Color(0.3, 0.32, 0.34)])

	# ---- customer service and flower table in the east entrance corner
	blocks.append({"r": Vector4(20.8, 11.4, 2.4, 4.2), "h": 1.05, "color": counter})
	fixed.append([18, Vector3(21.0, 1.05, 10.4), 270.0])
	fixed.append([16, Vector3(21.0, 1.05, 11.3), 270.0])
	fixed.append([37, Vector3(16.2, 0, 16.7), 180.0])
	fixed.append([15, Vector3(12.7, 0, 17.0), 0.0])
	blocks.append({"r": Vector4(16.4, 13.6, 2.4, 1.2), "h": 0.95, "color": wood})
	fixed.append([15, Vector3(15.55, 0.95, 13.4), 0.0])
	fixed.append([15, Vector3(17.25, 0.95, 13.4), 0.0])
	fixed.append([55, Vector3(21.3, 0, 16.6), 270.0])
	# Customer service desk joinery, counter cards, clock and a parcel shelf.
	panels.append([Vector3(19.57, 0.52, 11.4), Vector3(0.05, 0.9, 4.1), Color(0.46, 0.35, 0.22), "wood"])
	panels.append([Vector3(19.57, 0.08, 11.4), Vector3(0.06, 0.16, 4.1), dark, "metal"])
	panels.append([Vector3(20.8, 1.07, 11.4), Vector3(2.5, 0.05, 4.3), Color(0.85, 0.83, 0.76), "painted_metal"])
	panels.append([Vector3(20.8, 0.97, 9.27), Vector3(2.4, 0.05, 0.08), dark, "metal"])
	panels.append([Vector3(20.8, 0.97, 13.53), Vector3(2.4, 0.05, 0.08), dark, "metal"])
	signs.append([Vector3(19.54, 0.68, 11.4), 270.0, "RETURNS & PARCELS", 2.6, Color(0.14, 0.24, 0.36)])
	signs.append([Vector3(21.7, 3.1, 15.4), 270.0, "10:24", 0.9, Color(0.16, 0.18, 0.2)])
	for py: float in [0.95, 1.5]: # parcel shelves with real depth (the boxes hung in the air)
		panels.append([Vector3(21.55, py, 8.45), Vector3(0.46, 0.05, 1.3), steel, "metal"])
		for bz: float in [7.9, 9.0]:
			panels.append([Vector3(21.62, py - 0.12, bz), Vector3(0.3, 0.2, 0.04), steel, "metal"])
	signs.append([Vector3(21.72, 2.3, 8.45), 270.0, "COLLECT", 1.2, Color(0.18, 0.34, 0.28)])
	for pc: Array in [[archive, 0.975, 8.1, 88.0], [archive, 0.975, 8.75, 94.0], [archive, 1.525, 8.2, 91.0], [water, 1.525, 8.8, 90.0]]:
		dressing.append([int(pc[0]), Vector3(21.55, float(pc[1]), float(pc[2])), float(pc[3])])
	# Noticeboard, posters and a plant by the entrance.
	panels.append([Vector3(11.85, 2.14, 17.76), Vector3(1.9, 1.05, 0.05), Color(0.42, 0.3, 0.2), "wood"])
	signs.append([Vector3(11.85, 3.02, 17.74), 180.0, "COMMUNITY NOTICEBOARD", 2.4, Color(0.24, 0.3, 0.32)])
	dressing.append([basket, Vector3(5.4, 0, 16.6), 0.0])
	dressing.append([basket, Vector3(5.4, 0.3, 16.6), 0.0])
	# Entrance mats and a sanitising stand.
	marks.append([Rect2(-2.4, 18.85, 4.8, 0.85), Color(0.18, 0.2, 0.21)])
	panels.append([Vector3(-4.4, 0.55, 16.85), Vector3(0.12, 1.1, 0.12), dark, "metal"])
	panels.append([Vector3(-4.4, 1.15, 16.85), Vector3(0.28, 0.2, 0.22), cream, "painted_metal"])
	panels.append([Vector3(-4.4, 1.28, 16.85), Vector3(0.2, 0.06, 0.12), cold, "glass"])
	# Flower display table: stone top, slatted skirt and a price card.
	panels.append([Vector3(16.4, 0.93, 13.6), Vector3(2.5, 0.05, 1.3), Color(0.8, 0.77, 0.69), "painted"])
	for sy: float in [0.25, 0.5, 0.75]:
		panels.append([Vector3(15.18, sy, 13.6), Vector3(0.04, 0.16, 1.15), Color(0.42, 0.3, 0.2), "wood"])
		panels.append([Vector3(16.4, sy, 14.22), Vector3(2.3, 0.16, 0.04), Color(0.42, 0.3, 0.2), "wood"])
	signs.append([Vector3(16.4, 1.16, 14.22), 0.0, "FLOWERS", 0.8, Color(0.32, 0.2, 0.34)])
	for fp: Array in [[16.1, 0.955, 13.93, 0.0], [16.7, 0.955, 13.93, 20.0], [16.4, 0.955, 13.3, 90.0]]:
		dressing.append([flower, Vector3(float(fp[0]), float(fp[1]), float(fp[2])), float(fp[3])])
	for leg: Array in [[15.25, 13.0], [17.55, 13.0], [15.25, 14.2], [17.55, 14.2]]:
		panels.append([Vector3(float(leg[0]), 0.45, float(leg[1])), Vector3(0.1, 0.9, 0.1), Color(0.32, 0.22, 0.14), "wood"])

	# ---- freezer row along the back wall plus a central chest freezer
	for fx: float in [-10.4, -6.8, -3.2, 3.2, 6.8, 10.4]:
		fixed.append([35, Vector3(fx, 0, -17.36), 0.0])
	blocks.append({"r": Vector4(0, -15.0, 2.4, 1.2), "h": 1.0, "color": Color(0.9, 0.9, 0.88)})
	panels.append([Vector3(0, 1.02, -14.45), Vector3(2.0, 0.04, 0.05), Color(0.4, 0.6, 0.7)])
	panels.append([Vector3(0, 0.7, -14.39), Vector3(2.1, 0.36, 0.02), Color(0.55, 0.76, 0.86, 0.35), "glass"])
	panels.append([Vector3(0, 0.5, -14.39), Vector3(2.2, 0.04, 0.03), Color(0.3, 0.32, 0.34)])
	panels.append([Vector3(0, 0.94, -14.39), Vector3(2.2, 0.05, 0.03), Color(0.3, 0.32, 0.34)])
	panels.append([Vector3(0, 0.14, -14.38), Vector3(2.3, 0.26, 0.03), Color(0.72, 0.72, 0.7)])
	fixed.append([1, Vector3(-0.8, 1.0, -15.0), 4.0])
	marks.append([Rect2(-11.8, -12.1, 23.6, 0.12), Color(0.65, 0.82, 0.9)])
	# Frosty floor aprons, an ICE stand and extra stock in the chest freezer.
	panels.append([Vector3(-7.6, 0.035, -16.0), Vector3(4.0, 0.02, 1.0), Color(0.82, 0.9, 0.94), "painted"])
	panels.append([Vector3(7.6, 0.035, -16.0), Vector3(4.0, 0.02, 1.0), Color(0.82, 0.9, 0.94), "painted"])
	panels.append([Vector3(-11.77, 1.9, -13.3), Vector3(0.06, 0.8, 1.3), Color(0.64, 0.8, 0.9), "painted_metal"])
	signs.append([Vector3(-11.7, 1.9, -13.3), 90.0, "ICE", 1.0, Color(0.12, 0.34, 0.48)])
	dressing.append([soda_crate, Vector3(-0.12, 1.0, -15.0), 0.0])
	dressing.append([cooler, Vector3(0.7, 1.0, -15.0), 0.0])
	# two more chest freezers, so the aisle is not one bare floor
	for cf: Array in [[-4.3, 0], [3.8, 1]]:
		var fx2: float = float(cf[0])
		blocks.append({"r": Vector4(fx2, -14.7, 2.2, 1.0), "h": 0.92, "color": Color(0.9, 0.9, 0.88), "plain": true})
		for gz: float in [-14.185, -15.215]:
			panels.append([Vector3(fx2, 0.66, gz), Vector3(2.0, 0.32, 0.02), Color(0.5, 0.72, 0.84), "painted_metal"])
			lit.append([Vector3(fx2, 0.85, gz + signf(gz + 14.7) * 0.008), Vector3(2.04, 0.035, 0.02), Color(0.66, 0.9, 1.0), 1.5]) # cold light round the rim
			panels.append([Vector3(fx2, 0.12, gz), Vector3(2.18, 0.24, 0.02), Color(0.34, 0.36, 0.38), "painted_metal"])
		for k in 4:
			dressing.append([chips if (k + int(cf[1])) % 2 == 0 else cooler, Vector3(fx2 - 0.78 + float(k) * 0.52, 0.92, -14.7), 90.0])
	signs.append([Vector3(0.0, 3.16, -12.7), 0.0, "FROZEN GOODS  ·  ICE CREAM", 3.6, Color(0.12, 0.3, 0.42)])
	for rod: float in [-1.45, 1.45]:
		panels.append([Vector3(rod, 3.75, -12.7), Vector3(0.04, 0.72, 0.04), dark, "metal"])

	# ---- wall signs, posters, pilasters and crown trim
	signs.append([Vector3(0.0, 3.26, 17.72), 180.0, "WELCOME", 3.0, Color(0.16, 0.32, 0.38)])
	signs.append([Vector3(4.4, 3.26, 17.72), 180.0, "OPEN 7 DAYS", 2.4, Color(0.2, 0.24, 0.28)])
	signs.append([Vector3(0.0, 3.95, 18.22), 0.0, "SHELF LIFE", 4.6, Color(0.12, 0.22, 0.34)])
	panels.append([Vector3(0.0, 3.02, 18.55), Vector3(8.0, 0.14, 1.0), Color(0.55, 0.12, 0.1)])
	panels.append([Vector3(0.0, 2.9, 19.05), Vector3(8.0, 0.3, 0.05), Color(0.45, 0.1, 0.09)])
	signs.append([Vector3(-8.4, 0.48, 6.64), 0.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(8.4, 0.48, 6.64), 0.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(-8.4, 0.48, -12.14), 180.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(8.4, 0.48, -12.14), 180.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(-8.0, 3.26, 17.72), 180.0, "TROLLEYS", 2.2, Color(0.2, 0.24, 0.28)])
	signs.append([Vector3(-17.0, 3.26, 17.72), 180.0, "FRESH PRODUCE", 3.4, Color(0.16, 0.34, 0.16)])
	signs.append([Vector3(20.3, 2.82, 3.0), 270.0, "BAKERY & DELI", 3.4, Color(0.42, 0.26, 0.1)])
	signs.append([Vector3(20.32, 2.16, 3.0), 270.0, "BREAD CAKES COFFEE", 4.2, Color(0.1, 0.12, 0.12)])
	signs.append([Vector3(20.32, 2.5, 11.4), 270.0, "CUSTOMER SERVICE", 3.2, Color(0.14, 0.24, 0.36)])
	signs.append([Vector3(0.0, 3.2, -17.72), 0.0, "FROZEN", 2.4, Color(0.12, 0.3, 0.42)])
	signs.append([Vector3(-17.0, 3.42, -8.77), 0.0, "STAFF ONLY", 1.8, Color(0.36, 0.12, 0.12)])
	signs.append([Vector3(16.8, 3.2, 17.72), 180.0, "OPEN 8AM - 10PM", 3.0, Color(0.24, 0.3, 0.32)])
	var aisle_names := ["AISLE 1  SNACKS", "AISLE 2  DRINKS", "AISLE 3  HOUSEHOLD"]
	var aisle_centers: Array[float] = [-6.0, 0.0, 6.0]
	for ai in aisle_centers.size():
		signs.append([Vector3(aisle_centers[ai], 3.3, 8.5), 0.0, aisle_names[ai], 2.6, Color(0.12, 0.26, 0.36)])
		for rx: float in [-0.9, 0.9]:
			panels.append([Vector3(aisle_centers[ai] + rx, 3.86, 8.5), Vector3(0.03, 0.5, 0.03), Color(0.18, 0.2, 0.22)])
	# Department posters: a coloured board with a hanging sign in front of it.
	for poster: Array in [
		[-12.35, 17.74, 2.2, 2.7, 180.0, Color(0.28, 0.44, 0.24), "FARM FRESH", Color(0.16, 0.34, 0.18)],
		[21.78, -3.5, 2.1, 2.5, 270.0, Color(0.56, 0.4, 0.24), "FRESHLY BAKED", Color(0.42, 0.26, 0.1)],
		[21.78, 15.8, 2.1, 2.5, 270.0, Color(0.3, 0.42, 0.5), "WE'RE HIRING", Color(0.14, 0.24, 0.36)],
		[-21.78, -7.65, 2.2, 3.0, 90.0, Color(0.28, 0.44, 0.24), "ORGANIC & LOCAL", Color(0.16, 0.34, 0.18)],
		[-21.78, 3.75, 2.1, 2.0, 90.0, Color(0.3, 0.42, 0.5), "CHILLED", Color(0.14, 0.24, 0.36)],
	]:
		var px: float = float(poster[0])
		var pz: float = float(poster[1])
		var py: float = float(poster[2])
		var pw: float = float(poster[3])
		var pyaw: float = float(poster[4])
		if absf(pyaw) < 1.0 or absf(pyaw) > 179.0:
			panels.append([Vector3(px, py, pz), Vector3(pw, 1.05, 0.05), poster[5], "painted_metal"])
			signs.append([Vector3(px, py, pz + (0.04 if pyaw < 1.0 else -0.04)), pyaw, str(poster[6]), minf(pw - 0.2, 2.4), poster[7]])
		else:
			panels.append([Vector3(px, py, pz), Vector3(0.05, 1.05, pw), poster[5], "painted_metal"])
			signs.append([Vector3(px + (-0.04 if pyaw > 179.0 else 0.04), py, pz), pyaw, str(poster[6]), minf(pw - 0.2, 2.4), poster[7]])
	# Structural pilasters around the shop walls (kept clear of the big posters).
	for px: float in [-21.0, -3.55, 3.55, 21.0]:
		panels.append([Vector3(px, 1.95, 17.78), Vector3(0.36, 3.9, 0.05), teal, "painted_metal"])
		panels.append([Vector3(px, 3.87, 17.75), Vector3(0.56, 0.16, 0.12), dark, "painted_metal"])
		panels.append([Vector3(px, 0.18, 17.75), Vector3(0.56, 0.36, 0.12), dark, "painted_metal"])
	for pz: float in [-11.75, 0.0, 11.75]:
		panels.append([Vector3(0.0 if pz == 0.0 else pz, 1.95, -17.78), Vector3(0.36, 3.9, 0.05), teal, "painted_metal"])
		panels.append([Vector3(0.0 if pz == 0.0 else pz, 3.87, -17.75), Vector3(0.56, 0.16, 0.12), dark, "painted_metal"])
	for pz: float in [-17.5, -11.75, 6.55]:
		panels.append([Vector3(21.78, 1.95, pz), Vector3(0.05, 3.9, 0.36), teal, "painted_metal"])
		panels.append([Vector3(21.75, 3.87, pz), Vector3(0.12, 0.16, 0.56), dark, "painted_metal"])
		panels.append([Vector3(21.75, 0.18, pz), Vector3(0.12, 0.36, 0.56), dark, "painted_metal"])
	for pz: float in [-16.85, 9.1, 16.65]:
		panels.append([Vector3(-21.78, 1.95, pz), Vector3(0.05, 3.9, 0.36), teal, "painted_metal"])
		panels.append([Vector3(-21.75, 3.87, pz), Vector3(0.12, 0.16, 0.56), dark, "painted_metal"])
		panels.append([Vector3(-21.75, 0.18, pz), Vector3(0.12, 0.36, 0.56), dark, "painted_metal"])
	# Crown line at the ceiling bulkhead edge and cap rail over the wainscot.
	panels.append([Vector3(0, 3.61, 16.9), Vector3(43.9, 0.14, 0.05), dark, "painted_metal"])
	panels.append([Vector3(0, 3.61, -16.9), Vector3(43.9, 0.14, 0.05), dark, "painted_metal"])
	panels.append([Vector3(-20.9, 3.61, 0), Vector3(0.05, 0.14, 33.8), dark, "painted_metal"])
	panels.append([Vector3(20.9, 3.61, 0), Vector3(0.05, 0.14, 33.8), dark, "painted_metal"])
	panels.append([Vector3(21.79, 1.0, 0), Vector3(0.04, 0.06, 35.8), dark, "wood"])
	panels.append([Vector3(-21.79, 1.0, 0), Vector3(0.04, 0.06, 35.8), dark, "wood"])
	panels.append([Vector3(0, 1.0, -17.79), Vector3(43.8, 0.06, 0.04), dark, "wood"])
	# Department bands on the solid parts of the walls.
	panels.append([Vector3(-12.35, 1.25, 17.79), Vector3(3.1, 0.5, 0.03), Color(0.42, 0.58, 0.38), "painted_metal"])
	panels.append([Vector3(21.79, 1.08, -1.75), Vector3(0.04, 0.16, 18.2), Color(0.52, 0.38, 0.22), "wood"])
	panels.append([Vector3(0.0, 2.2, -17.79), Vector3(22.0, 0.5, 0.03), Color(0.28, 0.45, 0.55), "painted_metal"])
	# Small fire points and speakers finish the walls without adding objects.
	for fp: Array in [[-21.75, 1.3, -9.2, 90.0], [21.75, 1.3, 7.5, 270.0], [-12.25, 1.3, -17.6, 0.0]]:
		panels.append([Vector3(float(fp[0]), float(fp[1]), float(fp[2])), Vector3(0.08, 0.42, 0.28), Color(0.72, 0.1, 0.1), "painted_metal"])
	for sp: Array in [[-21.7, 3.55, 6.0], [21.7, 3.55, -6.0], [2.2, 3.4, -17.7]]:
		panels.append([Vector3(float(sp[0]), float(sp[1]), float(sp[2])), Vector3(0.26, 0.34, 0.16), cream, "painted_metal"])

	# --- hand-placed clusters (map prop rework): end-cap promotions, aisle carts and restocks, the stock
	# room, staff room and office, produce bins, checkout extras, car park and service alley.
	blocks.append({"r": Vector4(13.75, -17.5, 3.3, 0.6), "h": 0.92, "color": counter, "mat": "wood"})
	blocks.append({"r": Vector4(14.5, -14.7, 1.6, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(19.6, -16.05, 2.0, 0.7), "h": 0.75, "color": desk_col, "mat": "wood"})
	# Aisles: abandoned carts, dropped baskets, two restocking groups, a spill
	_put(fixed, [
		[pasta, -8.65, 0.9, -11.8, 5.8], [pasta, -8.1, 0.9, -11.8, -6.4], [96, -8.7, 0.9, -4.2, 5.5], [water_pack, -8.1, 0.9, -4.2, -1.8],
		[water_pack, -8.7, 0.9, -1.3, 1.3], [water_pack, -8.1, 0.9, -1.3, -4.7], [water_pack, -8.7, 1.27, -1.3, 9.7], [32, -8.7, 0.9, 6.3, 3.0],
		[96, -8.1, 0.9, 6.3, 7.0], [96, -4.5, 0.9, -11.8, 2.4], [96, -3.9, 0.9, -11.8, -7.7], [chips, -4.55, 0.9, -4.2, 4.1],
		[chips, -3.88, 0.9, -4.2, -2.7], [96, -4.5, 0.9, -1.3, -2.2], [water_pack, -3.9, 0.9, -1.3, 2.6], [water_pack, -4.5, 0.9, 6.3, -4.9],
		[water_pack, -3.9, 0.9, 6.3, 5.7], [water_pack, -4.5, 1.27, 6.3, -8.7], [juice, -0.3, 0.9, -11.8, -3.7], [96, 0.3, 0.9, -11.8, 6.7],
		[96, -0.3, 0.9, -4.2, 6.3], [96, 0.3, 0.9, -4.2, 6.8], [juice, -0.3, 0.9, -1.3, -5.2], [juice, 0.3, 0.9, -1.3, 4.1],
		[96, -0.3, 0.9, 6.3, 6.9], [water_pack, 0.3, 0.9, 6.3, -1.0], [96, -0.3, 1.3, 6.3, 8.4], [water_pack, 3.9, 0.9, -11.8, -3.1],
		[water_pack, 4.5, 0.9, -11.8, -1.4], [water_pack, 3.9, 1.27, -11.8, -7.2], [loo_roll, 3.9, 0.9, -4.2, 7.6], [96, 4.5, 0.9, -4.2, 7.5],
		[96, 3.9, 0.9, -1.3, 5.9], [96, 4.5, 0.9, -1.3, -5.7], [96, 3.9, 1.3, -1.3, -4.6], [loo_roll, 3.9, 0.9, 6.3, -1.3],
		[loo_roll, 4.5, 0.9, 6.3, 1.3], [96, 8.1, 0.9, -11.8, -6.5], [water_pack, 8.7, 0.9, -11.8, -4.2], [water_pack, 8.1, 0.9, -4.2, -0.5],
		[water_pack, 8.7, 0.9, -4.2, 4.1], [water_pack, 8.1, 1.27, -4.2, -8.3], [detergent, 8.1, 0.9, -1.3, -4.7], [96, 8.7, 0.9, -1.3, 6.7],
		[96, 8.1, 0.9, 6.3, -3.5], [96, 8.7, 0.9, 6.3, 5.9], [31, -6.15, 0.0, -8.6, 13.8], [31, 2.25, 0.0, 3.4, 163.7],
		[31, -10.6, 0.0, 1.2, 102.6], [97, -2.2, 0.0, 4.4, 19.6], [97, 6.45, 0.0, -6.2, 35.9], [97, -6.0, 0.0, 0.4, -21.7],
		[97, 10.4, 0.0, -9.6, -39.5], [47, -3.22, 0.0, -10.2, 1.3], [47, -3.22, 0.0, -9.45, -1.0], [47, -3.22, 0.0, -8.7, -1.3],
		[47, -3.22, 0.0, -7.95, -1.5], [47, -3.22, 0.6, -9.45, -6.2], [102, -2.55, 0.0, -7.0, 186.0], [122, -3.3, 0.0, -6.95, 3.2],
		[47, 5.18, 0.0, 0.0, -0.5], [47, 5.18, 0.0, 0.75, -2.0], [47, 5.18, 0.0, 1.5, 0.7], [47, 5.18, 0.0, 2.25, 1.2],
		[47, 5.18, 0.6, 0.75, 1.2], [102, 5.8, 0.0, 3.3, -0.3], [122, 5.1, 0.0, 3.25, -4.9], [122, 5.1, 0.0, 3.85, -4.1],
		[94, 2.0, 0.0, -7.6, 18.8], [mop, 1.25, 0.0, -6.7, 10.7], [96, -6.6, 0.0, 8.0, -7.6], [96, -6.0, 0.0, 8.0, -2.8],
		[96, -6.3, 0.4, 8.0, -1.5], [96, 6.0, 0.0, 8.0, 2.6], [96, 6.6, 0.0, 8.0, 6.6], [96, 6.3, 0.4, 8.0, -1.3],
		[water_pack, -2.1, 0.0, 8.1, -8.4], [water_pack, -1.7, 0.0, 8.1, -2.8], [water_pack, -1.9, 0.37, 8.1, -1.9], [water_pack, 1.9, 0.0, 8.1, -8.9],
		[water_pack, 2.3, 0.0, 8.1, 7.3]
	])
	# Freezer aisle: ice melt by the freezers, a restock of water, baskets
	_put(fixed, [
		[94, -5.0, 0.0, -16.3, 12.0], [mop, -5.6, 0.0, -16.5, 2.6], [water_pack, 1.6, 0.0, -15.9, 5.9], [water_pack, 2.0, 0.0, -15.9, 7.5],
		[water_pack, 1.8, 0.37, -15.9, 0.7], [97, -8.6, 0.0, -14.0, 4.6], [97, 9.0, 0.0, -13.6, -17.5], [122, 11.5, 0.0, -16.6, 6.8],
		[122, 11.5, 0.0, -16.0, 6.8], [122, 11.5, 0.0, -15.4, -0.8]
	])
	# Storage room: racks on two walls, pallets with loads, box blocks, milk crates, trucks
	_put(fixed, [
		[47, -20.2, 0.4, -17.3, -4.2], [1, -19.3, 0.4, -17.3, 1.3], [water_pack, -17.5, 0.4, -17.3, -0.8], [loo_roll, -16.6, 0.4, -17.3, 0.2],
		[47, -14.8, 0.4, -17.3, -3.2], [47, -13.9, 0.4, -17.3, 4.9], [1, -21.3, 0.4, -15.9, 95.3], [water_pack, -21.3, 0.4, -14.1, 90.5],
		[47, -21.3, 0.4, -13.2, 93.4], [47, -20.2, 1.08, -17.3, -0.2], [1, -19.3, 1.08, -17.3, 4.4], [water_pack, -17.5, 1.08, -17.3, 1.7],
		[loo_roll, -16.6, 1.08, -17.3, -0.5], [47, -14.8, 1.08, -17.3, 0.1], [47, -13.9, 1.08, -17.3, 6.0], [1, -21.3, 1.08, -15.9, 90.2],
		[water_pack, -21.3, 1.08, -14.1, 94.8], [47, -21.3, 1.08, -13.2, 88.1], [47, -21.1, 1.8, -17.3, 5.3], [1, -19.3, 1.8, -17.3, 3.7],
		[water_pack, -18.4, 1.8, -17.3, 4.0], [loo_roll, -16.6, 1.8, -17.3, 2.8], [47, -15.7, 1.8, -17.3, -2.3], [sacks, -13.9, 1.8, -17.3, 1.2],
		[1, -13.0, 1.8, -17.3, 1.8], [water_pack, -21.3, 1.8, -15.9, 95.8], [47, -21.3, 1.8, -15.0, 86.2], [47, -21.3, 1.8, -13.2, 87.9],
		[48, -13.3, 0.0, -12.9, 92.3], [47, -13.3, 0.45, -12.9, 92.2], [47, -13.3, 1.05, -12.9, 98.8], [1, -13.3, 1.65, -12.9, 12.5],
		[48, -13.3, 0.0, -11.6, 87.2], [water_pack, -13.55, 0.45, -11.9, 1.3], [water_pack, -13.05, 0.45, -11.9, -7.9], [water_pack, -13.55, 0.45, -11.4, -5.7],
		[water_pack, -13.05, 0.45, -11.4, 2.2], [water_pack, -13.3, 0.82, -11.65, -5.0], [48, -13.3, 0.0, -10.3, 88.2], [122, -13.58, 0.45, -10.57, 0.3],
		[122, -13.02, 0.45, -10.57, 2.1], [122, -13.58, 0.45, -10.03, 2.5], [47, -19.6, 0.0, -16.25, 5.0], [47, -19.6, 0.0, -15.5, -2.0],
		[47, -18.85, 0.0, -16.25, 4.8], [47, -18.85, 0.0, -15.5, 2.4], [47, -18.1, 0.0, -16.25, -2.0], [47, -18.1, 0.0, -15.5, 1.8],
		[47, -19.6, 0.6, -16.25, -2.6], [47, -18.85, 0.6, -16.25, -8.4], [47, -18.85, 0.6, -15.5, 5.2], [122, -21.4, 0.0, -9.6, -3.3],
		[122, -20.85, 0.0, -9.6, 2.4], [122, -20.3, 0.0, -9.6, 2.6], [122, -19.75, 0.0, -9.6, 0.7], [122, -19.2, 0.0, -9.6, -1.3],
		[122, -15.45, 0.0, -9.6, -3.8], [122, -14.9, 0.0, -9.6, -3.6], [122, -14.35, 0.0, -9.6, -1.5], [107, -16.2, 0.0, -16.0, 85.8],
		[102, -21.25, 0.0, -11.6, 85.3], [ladder, -14.9, 0.0, -14.9, 90.0], [sacks, -21.35, 0.0, -10.6, 97.1], [sacks, -21.35, 0.8, -10.6, 93.1],
		[54, -12.5, 0.0, -13.3, 270.0]
	])
	# Staff room: kitchenette counter, table for four, fridge, lockers, coats
	_put(fixed, [
		[12, 12.55, 0.92, -17.5, 0.0], [53, 13.3, 0.92, -17.55, 0.0], [mug, 13.8, 0.92, -17.4, 85.5], [mug, 14.05, 0.92, -17.4, 35.4],
		[mug, 14.3, 0.92, -17.4, -74.3], [5, 15.95, 0.0, -17.35, 0.0], [19, 14.15, 0.0, -15.45, 4.6], [19, 14.94, 0.0, -15.48, -5.6],
		[19, 14.04, 0.0, -13.85, 180.5], [19, 14.84, 0.0, -13.86, 193.9], [mug, 14.2, 0.75, -14.7, 72.1], [mug, 14.8, 0.75, -14.55, 5.8],
		[mug, 14.5, 0.75, -14.4, -12.2], [42, 16.8, 0.0, -16.9, 270.0], [42, 16.8, 0.0, -16.35, 270.0], [42, 16.8, 0.0, -15.8, 270.0],
		[42, 16.8, 0.0, -15.25, 270.0], [coat_rack, 16.65, 0.0, -12.75, 0.0], [6, 12.45, 0.0, -12.6, -4.5], [recycle, 12.45, 0.0, -13.3, 6.1],
		[sports_bag, 15.9, 0.0, -12.65, -6.1]
	])
	# Manager's office: desk with a screen, filing run, cash safe, archive boxes
	_put(fixed, [
		[14, 19.6, 0.0, -16.95, -7.7], [18, 19.8, 0.75, -16.15, 0.0], [binders, 18.85, 0.75, -15.95, 18.9], [binders, 20.3, 0.75, -15.95, 12.8],
		[binders, 21.45, 1.3, -16.7, 90.0], [14, 19.4, 0.0, -14.9, 160.1], [17, 21.47, 0.0, -17.3, 270.0], [17, 21.47, 0.0, -16.7, 270.0],
		[17, 21.47, 0.0, -16.1, 270.0], [archive, 21.5, 0.0, -14.4, 91.9], [archive, 21.5, 0.0, -13.45, 96.9], [archive, 21.5, 0.0, -12.95, 86.7],
		[archive, 21.5, 0.38, -13.45, 89.9], [15, 17.7, 0.0, -17.4, 0.0], [coat_rack, 17.75, 0.0, -12.75, 0.0]
	])
	# Produce: fruit bin block, crates stacked beside it, watermelons, a basket
	_put(fixed, [
		[123, -18.3, 0.0, 12.3, -0.8], [123, -18.3, 0.0, 13.25, -0.1], [123, -17.35, 0.0, 12.3, -1.9], [123, -17.35, 0.0, 13.25, -2.8],
		[123, -16.4, 0.0, 12.3, -0.1], [123, -16.4, 0.0, 13.25, -1.6], [95, -15.55, 0.0, 13.3, -6.3], [95, -15.55, 0.4, 13.3, 3.4],
		[95, -15.55, 0.0, 13.9, 7.6], [34, -13.1, 0.0, 15.25, 29.2], [34, -12.4, 0.0, 15.35, 6.4], [34, -12.6, 0.0, 14.45, 12.9],
		[97, -18.6, 0.0, 15.6, -18.0], [95, -15.3, 0.85, 9.5, -9.2]
	])
	# Checkout: chip bags by each register, nested basket stacks at the lane heads
	_put(fixed, [
		[chips, -9.8, 1.0, 13.5, -0.1], [chips, -8.2, 1.0, 13.5, -4.9], [97, -7.0, 0.3, 14.35, -4.2], [97, -7.0, 0.6, 14.35, -5.8],
		[chips, -0.8, 1.0, 13.5, -3.8], [chips, 0.8, 1.0, 13.5, 4.0], [97, 2.0, 0.3, 14.35, -2.4], [97, 2.0, 0.6, 14.35, 4.2],
		[chips, 8.2, 1.0, 13.5, 0.5], [chips, 9.8, 1.0, 13.5, 3.2], [97, 11.0, 0.3, 14.35, -3.5], [97, 11.0, 0.6, 14.35, -6.0],
		[6, -11.6, 0.0, 11.5, 5.0], [recycle, -11.6, 0.0, 10.8, -5.9]
	])
	# Entrance: cart corral of eight by the doors, basket stacks, a wet-weather sign
	_put(fixed, [
		[31, -6.94, 0.0, 16.8, 90.0], [31, -6.32, 0.0, 16.8, 90.0], [31, -5.7, 0.0, 16.8, 90.0], [31, -5.08, 0.0, 16.8, 90.0],
		[31, -4.46, 0.0, 16.8, 90.0], [97, 4.0, 0.3, 16.6, 0.0], [97, 4.7, 0.3, 16.6, 0.0], [94, 1.9, 0.0, 16.4, 209.5],
		[umbrella, -2.2, 0.0, 17.4, 0.0]
	])
	# Bakery & deli: flour sacks by the racks, milk crates at the counter end, bread
	_put(fixed, [
		[sacks, 21.45, 0.0, -10.5, 93.7], [sacks, 21.45, 0.0, -11.25, 92.0], [sacks, 21.45, 0.8, -10.5, 84.3], [122, 21.3, 0.0, 7.5, 0.7],
		[122, 20.75, 0.0, 7.5, -1.0], [122, 20.2, 0.0, 7.5, 7.9], [101, 17.4, 0.9, -2.85, 25.0], [98, 13.0, 0.0, -11.2, 0.0]
	])
	# Customer service: parcels behind the desk, a pushchair and a plant
	_put(fixed, [
		[47, 21.35, 0.0, 14.2, -2.7], [47, 21.35, 0.6, 14.2, 4.3], [1, 21.4, 0.0, 15.0, 11.8], [stroller, 11.9, 0.0, 15.4, 0.0], [stroller, 12.75, 0.0, 15.6, 14.0],
		[recycle, 18.4, 0.0, 17.4, 4.7]
	])
	# Dairy aisle: milk crates restock and a basket
	_put(fixed, [
		[122, -20.35, 0.0, -7.4, -4.2], [122, -20.35, 0.0, -6.85, 2.1], [122, -20.35, 0.0, -6.3, 1.8], [97, -16.2, 0.0, -3.0, -3.0],
		[96, -17.1, 1.0, 3.0, 3.5]
	])
	# Car park: stray carts, a coned-off bay, bins by the doors, plants
	_put(fixed, [
		[31, -4.4, 0.0, 24.2, 70.8], [31, 5.0, 0.0, 21.0, 199.4],
		[car, -6.8, 0.0, 22.35, 0.0], [car, 6.95, 0.0, 22.35, 180.0], [31, 12.6, 0.0, 21.4, 125.8], [3, -20.0, 0.0, 20.6, -2.2],
		[3, -19.2, 0.0, 20.7, -13.6], [3, -18.4, 0.0, 20.6, 15.9], [3, -21.0, 0.0, 21.4, 0.2], [125, -19.0, 0.0, 21.8, 3.0],
		[125, -20.5, 0.0, 23.6, 90.6], [6, -4.0, 0.0, 18.55, 6.0], [recycle, -3.3, 0.0, 18.55, 5.8], [recycle, 3.3, 0.0, 18.55, -1.0],
		[6, 4.0, 0.0, 18.55, 6.7], [15, -14.5, 0.0, 18.6, 0.0], [15, 14.5, 0.0, 18.6, 0.0], [15, -5.0, 0.0, 18.6, 0.0]
	])
	# Service alley: pallets and crates at goods-in, bin stores, barriers, sacks
	_put(fixed, [
		[48, -4.2, 0.0, -19.4, 0.1], [47, -4.2, 0.45, -19.4, -9.7], [48, -2.9, 0.0, -19.4, -3.4], [water_pack, -3.1, 0.45, -19.4, 2.4],
		[water_pack, -2.7, 0.45, -19.4, 3.5], [122, 3.2, 0.0, -19.0, 3.2], [122, 3.75, 0.0, -19.0, 2.4], [122, 4.3, 0.0, -19.0, -2.0],
		[122, 3.2, 0.0, -19.6, -6.3], [107, 5.6, 0.0, -19.8, 86.9], [102, -5.6, 0.0, -19.0, 9.1], [125, -1.0, 0.0, -23.0, -0.1],
		[125, 1.0, 0.0, -23.0, -3.8], [recycle, -10.0, 0.0, -24.0, 4.0], [recycle, -10.7, 0.0, -24.0, -5.7], [6, -11.4, 0.0, -24.0, 2.5],
		[recycle, 10.0, 0.0, -24.0, -6.9], [6, 10.7, 0.0, -24.0, -0.5], [6, 11.4, 0.0, -24.0, -6.8], [sacks, -23.0, 0.0, -4.0, 82.3],
		[sacks, -23.0, 0.0, -4.75, 82.3], [sacks, -23.0, 0.0, -5.5, 92.6], [48, -24.0, 0.0, 8.0, 86.8], [47, -24.0, 0.45, 8.0, -11.8],
		[122, -23.0, 0.0, 12.5, -2.0], [122, -23.0, 0.0, 13.05, 0.1], [122, -23.0, 0.0, 13.6, 1.7], [125, 23.4, 0.0, 12.0, 90.6],
		[3, 23.0, 0.0, 10.5, 17.1], [3, 23.1, 0.0, 13.5, 16.7], [3, 23.5, 0.0, 14.2, 17.6], [122, 23.0, 0.0, -12.5, -3.8],
		[122, 23.0, 0.0, -13.05, -6.7], [122, 23.0, 0.0, -13.6, 5.0]
	])
	# --- map pass (1.19.0): fill the bare bakery, dairy and customer-service floors, cart bays and
	# alley pallets (see WORKLOG)
	blocks.append({"r": Vector4(14.5, 2.5, 2.4, 1.2), "h": 0.9, "color": counter}) # bakery display island
	blocks.append({"r": Vector4(-16.0, -5.5, 1.2, 2.4), "h": 0.9, "color": counter}) # dairy promo island
	for bx: float in [-14.6, 9.55]: # car park cart bays: a back rail and two side rails
		blocks.append({"r": Vector4(bx, 22.7, 3.0, 0.06), "h": 0.9, "color": Color(0.2, 0.42, 0.24), "mat": "metal"})
		for sx: float in [-1.5, 1.5]:
			blocks.append({"r": Vector4(bx + sx, 21.95, 0.06, 1.5), "h": 0.9, "color": Color(0.2, 0.42, 0.24), "mat": "metal"})
	_put(fixed, [
		# Bakery: bread and juice on the island, two bread racks, a restock group, a cart in the queue
		[101, 13.65, 0.9, 2.25, 4.0], [101, 13.65, 0.9, 2.75, -8.0], [101, 14.15, 0.9, 2.25, 12.0], [101, 14.15, 0.9, 2.75, 0.0],
		[128, 15.0, 0.9, 2.5, 0.0], [128, 15.5, 0.9, 2.5, 6.0], [98, 14.2, 0.0, -6.8, 0.0], [98, 15.3, 0.0, -6.8, 0.0],
		[122, 13.4, 0.0, -9.6, 2.0], [122, 13.95, 0.0, -9.6, -3.0], [122, 14.5, 0.0, -9.6, 4.0], [sacks, 15.4, 0.0, -9.7, 2.0],
		[sacks, 15.4, 0.8, -9.7, -4.0], [47, 13.6, 0.0, -10.4, 5.0], [31, 17.4, 0.0, -0.6, 10.0], [97, 17.2, 0.0, 0.9, -12.0],
		[97, 16.6, 0.0, 1.3, 20.0],
		# Dairy: a promo island with crates at its end, a restock where the bench was
		[128, -16.25, 0.9, -6.2, 0.0], [128, -15.75, 0.9, -6.2, 5.0], [128, -16.25, 0.9, -5.6, -4.0], [32, -15.75, 0.9, -5.6, 0.0],
		[32, -16.0, 0.9, -4.9, 6.0], [122, -16.35, 0.0, -7.1, 1.0], [122, -15.75, 0.0, -7.1, -2.0], [122, -15.15, 0.0, -7.1, 3.0],
		[102, -18.6, 0.0, 6.8, 0.0], [47, -17.7, 0.0, 6.8, 3.0], [47, -17.7, 0.6, 6.8, -5.0], [47, -16.95, 0.0, 6.8, -2.0],
		[47, -16.2, 0.0, 6.8, 6.0], [122, -15.3, 0.0, 6.8, 2.0], [122, -15.3, 0.0, 6.25, -3.0],
		# Customer service: the moved bench (waiting, facing the desk) and a returns pile
		[37, 12.8, 0.0, 10.6, 90.0], [55, 12.6, 0.0, -14.9, 90.0], # vending machine in the Staff room
		[47, 17.7, 0.0, 9.0, 4.0], [47, 17.7, 0.6, 9.0, -6.0], [47, 16.9, 0.0, 9.0, 8.0], [47, 17.7, 0.0, 9.8, -3.0],
		[1, 16.9, 0.6, 9.0, 15.0], [1, 16.15, 0.0, 9.0, -10.0], [1, 16.9, 0.0, 9.75, 22.0], [97, 15.4, 0.0, 9.1, -5.0],
		[97, 15.4, 0.35, 9.1, 8.0],
		# Freezer aisle: a cart and baskets, a water and milk restock
		[31, 7.2, 0.0, -15.0, 75.0], [97, 7.4, 0.0, -16.6, 10.0], [97, -8.0, 0.0, -15.2, -20.0], [water_pack, -8.5, 0.0, -16.7, 3.0],
		[water_pack, -8.1, 0.0, -16.7, -4.0], [water_pack, -8.3, 0.37, -16.7, 6.0], [122, -7.5, 0.0, -16.7, 2.0], [122, -6.95, 0.0, -16.7, -3.0],
		# Car park: two cart bays (8 m+ off pair 0's prop point), bin pairs at the far corners
		[31, -15.55, 0.0, 21.9, 0.0], [31, -14.6, 0.0, 21.9, 1.0], [31, -13.65, 0.0, 21.9, -1.0],
		[31, 8.6, 0.0, 21.9, 0.0], [31, 9.55, 0.0, 21.9, -1.0], [31, 10.5, 0.0, 21.9, 1.0],
		[6, -23.6, 0.0, 19.4, 0.0], [recycle, -23.0, 0.0, 19.4, 4.0], [6, 22.4, 0.0, 19.4, -3.0], [recycle, 23.0, 0.0, 19.4, 0.0],
		# Service alley: pallet clusters at both ends
		[48, -21.6, 0.0, -22.2, 90.0], [47, -21.6, 0.45, -22.2, 5.0], [48, -20.3, 0.0, -22.2, 92.0], [water_pack, -20.5, 0.45, -22.4, 0.0],
		[water_pack, -20.1, 0.45, -22.4, 4.0], [122, -19.2, 0.0, -22.4, 2.0],
		[48, 17.0, 0.0, -22.2, 88.0], [47, 17.0, 0.45, -22.2, -4.0], [48, 18.3, 0.0, -22.2, 91.0], [sacks, 18.3, 0.45, -22.2, 90.0],
		[122, 19.4, 0.0, -22.4, 15.0], [122, 19.95, 0.0, -22.4, 0.0], [48, -24.0, 0.0, 9.3, 88.0]
	])

	# --- 1.21.0: structure for the bare floors. Solid stands and strapped pallet loads cost no fake props.
	for pl: Array in [[-18.9, -12.4, 1.05, 0], [-18.9, -11.1, 0.7, 1], # storage: a middle row
			[-23.0, -10.0, 1.1, 0], [-23.0, 2.2, 0.75, 2], [23.0, -16.6, 1.1, 1], [23.0, 4.6, 0.8, 0], # side alleys
			[-8.3, -19.2, 0.9, 2], [11.6, -19.3, 1.1, 0], [12.9, -19.3, 0.6, 1]]: # behind the store
		_pallet_load(blocks, panels, Vector2(float(pl[0]), float(pl[1])), float(pl[2]), int(pl[3]))
	# (1.32.0) the Dairy aisle's open floor in front of the coolers: three promo pallets (structure), goods on two of them
	for pl: Array in [[-13.6, -2.5, 0.9, 1], [-13.6, 3.6, 0.6, 2], [-18.9, -2.4, 0.75, 0]]:
		_pallet_load(blocks, panels, Vector2(float(pl[0]), float(pl[1])), float(pl[2]), int(pl[3]))
	_put(fixed, [[PropLibrary.id_of("Juice Bottles"), -13.6, 1.05, -2.5, 10.0], [water_pack, -13.55, 0.75, 3.6, -6.0],
		[96, -18.9, 0.9, -2.4, 84.0], [PropLibrary.id_of("Wet Floor Sign"), -20.35, 0.0, 4.4, 70.0]])
	# promotion bins: checkout front, bakery and dairy, each with its own goods heaped on top
	for pb: Array in [[0.0, 10.3, 1.3, 0.8, chips, Color(0.62, 0.16, 0.12)], [-7.6, 10.4, 1.3, 0.8, pasta, Color(0.16, 0.36, 0.5)],
			[7.6, 10.4, 1.3, 0.8, juice, Color(0.2, 0.42, 0.24)], [14.9, 5.5, 2.0, 0.9, loaf, Color(0.5, 0.34, 0.2)],
			[17.6, -8.2, 1.8, 0.9, loaf, Color(0.5, 0.34, 0.2)], [-16.6, -0.9, 2.0, 0.9, juice, Color(0.86, 0.88, 0.88)]]:
		var bw: float = float(pb[2])
		var bd: float = float(pb[3])
		blocks.append({"r": Vector4(float(pb[0]), float(pb[1]), bw, bd), "h": 0.78, "color": pb[5], "plain": true})
		panels.append([Vector3(float(pb[0]), 0.765, float(pb[1])), Vector3(bw + 0.06, 0.05, bd + 0.06), steel, "metal"])
		panels.append([Vector3(float(pb[0]), 0.06, float(pb[1])), Vector3(bw + 0.02, 0.12, bd + 0.02), dark, "metal"])
		var gw := PropLibrary.size(int(pb[4])).x + 0.07
		var gn := int((bw - 0.06) / gw)
		for k in gn * 2:
			dressing.append([int(pb[4]), Vector3(float(pb[0]) + (float(k % gn) - float(gn - 1) * 0.5) * gw, 0.79,
				float(pb[1]) + (0.2 if k >= gn else -0.2)), 5.0 * float((k * 7) % 5 - 2)])
	# till-queue stands between the lanes
	for qx: float in [-4.5, 4.5]:
		blocks.append({"r": Vector4(qx, 12.9, 0.5, 1.5), "h": 1.25, "color": shelf, "plain": true})
		panels.append([Vector3(qx, 1.27, 12.9), Vector3(0.56, 0.05, 1.56), teal, "painted_metal"])
		for k in 2:
			dressing.append([chips, Vector3(qx, 1.295, 12.55 + float(k) * 0.7), 88.0 + 5.0 * float(k)])
		for k in 3:
			for side: float in [-1.0, 1.0]:
				for hy: float in [0.4, 0.75, 1.08]:
					panels.append([Vector3(qx + side * 0.265, hy, 12.42 + float(k) * 0.48), Vector3(0.03, 0.2, 0.36),
						[Color(0.78, 0.24, 0.2), Color(0.9, 0.72, 0.26), Color(0.26, 0.48, 0.7)][(k + int(hy * 10.0)) % 3], "painted"])

	return {
		"name": "Supermarket",
		"desc": "Short stocked aisles, a bakery counter, freezers, produce, a busy checkout and a back-of-house.",
		"outside_name": "Car park",
		"half": 26.0, "seed": 20261210, "wall_h": 4.8, "boundary_h": 2.6,
		"boundary_style": {"type": "railing", "solid": 1.1, "top": 2.4, "color": Color(0.16, 0.19, 0.19)},
		"floor_color": Color(0.56, 0.57, 0.55), "wall_color": cream,
		"floor_mat": "concrete", "wall_mat": "plaster",
		"wainscot_color": Color(0.4, 0.51, 0.48), "trim_color": Color(0.23, 0.25, 0.265),
		"sky_top": Color(0.3, 0.48, 0.8), "sky_horizon": Color(0.8, 0.82, 0.85),
		"sun_rot": Vector3(-70, 20, 0), "sun_color": Color(1.0, 0.95, 0.85),
		"prop_spawn": Vector3(0, 1, 21.8), "hunter_spawn": Vector3(-17, 1, -14),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (511 decoys, long aisles); the game adds 10 s per prop above 4.
		"hunt_time": 165.0,
		"spawn_pairs": [
			[Vector3(0, 1, 21.8), Vector3(-17, 1, -14)],
			[Vector3(-5.5, 1, 6.5), Vector3(20.5, 1, -19.5)],
			[Vector3(18.5, 1, 4.5), Vector3(-15.5, 1, 16.5)],
			[Vector3(-15.5, 1, -13.5), Vector3(14.5, 1, 14.5)],
		],
		"tints": [
			[Rect2(-22, -18, 44, 36), Color(0.58, 0.59, 0.57), 0.006, 0.012, "concrete"], # sales floor
			[Rect2(-22, -18, 10, 9), Color(0.45, 0.46, 0.46), 0.018, 0.012, "concrete"], # storage
			[Rect2(-12, -18, 24, 6), Color(0.54, 0.55, 0.54), 0.02, 0.012, "concrete"], # freezer aisle
			[Rect2(-22, -9, 10, 17), Color(0.5, 0.53, 0.53), 0.02, 0.012, "concrete"], # dairy aisle
			[Rect2(-22, 8, 10, 10), Color(0.4, 0.5, 0.34), 0.022, 0.012, "vinyl"], # produce
			[Rect2(-12, 8, 24, 7), Color(0.62, 0.63, 0.6), 0.018, 0.012, "concrete"], # checkout
			[Rect2(12, -18, 5.2, 6), Color(0.62, 0.52, 0.4), 0.018, 0.012, "vinyl"], # staff room
			[Rect2(17.2, -18, 4.8, 6), Color(0.42, 0.44, 0.5), 0.018, 0.012, "carpet"], # manager's office
			[Rect2(12, -12, 10, 20), Color(0.61, 0.53, 0.4), 0.02, 0.012, "vinyl"], # bakery & deli
			[Rect2(12, 8, 10, 10), Color(0.58, 0.52, 0.42), 0.02, 0.012, "vinyl"], # customer service
			[Rect2(-26, 18, 52, 1.7), Color(0.62, 0.62, 0.58), 0.024, 0.012, "concrete"], # front pavement
			[Rect2(-26, 19.7, 52, 6.3), Color(0.26, 0.27, 0.27), 0.02, 0.012, "asphalt"], # car park
			[Rect2(-26, -25.5, 4, 43.5), Color(0.4, 0.41, 0.4), 0.02, 0.012, "concrete"], # west alley to the rear
			[Rect2(22, -25.5, 4, 43.5), Color(0.4, 0.41, 0.4), 0.02, 0.012, "concrete"], # east alley to the rear
			[Rect2(-22, -25.5, 44, 7.5), Color(0.4, 0.41, 0.4), 0.02, 0.012, "concrete"], # full rear apron
			[Rect2(-70, 26, 140, 2.8), Color(0.6, 0.6, 0.57), 0.014, 0.012, "concrete"], # near street pavement
			[Rect2(-70, 28.8, 140, 8.7), Color(0.24, 0.25, 0.25), 0.012, 0.012, "asphalt"], # road
			[Rect2(-70, 37.5, 140, 4.5), Color(0.6, 0.6, 0.57), 0.014, 0.012, "concrete"], # far pavement
			[Rect2(-70, 42, 140, 6), Color(0.46, 0.46, 0.43), 0.012, 0.012, "concrete"], # shop forecourts
		],
		"checker": [[Rect2(-12, 15, 24, 3), 1.0, Color(0.7, 0.72, 0.73), Color(0.45, 0.47, 0.49), "vinyl"]],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"solids": solids,
		"barriers": [
			[Vector3(0, 7.0, 26.0), Vector3(52.0, 8.8, 0.5)],
			[Vector3(0, 7.0, -26.0), Vector3(52.0, 8.8, 0.5)],
			[Vector3(-26.0, 7.0, 0), Vector3(0.5, 8.8, 52.0)],
			[Vector3(26.0, 7.0, 0), Vector3(0.5, 8.8, 52.0)],
		],
		"beams": beams,
		"trees": trees,
		"windows": windows,
		"room_names": [
			[Rect2(-12, -12, 24, 20), "Aisles", -1.0, 10.0],
			[Rect2(-12, -18, 24, 6), "Freezer aisle", -1.0, 10.0],
			[Rect2(-22, -18, 10, 9), "Storage room", -1.0, 10.0],
			[Rect2(-22, -9, 10, 17), "Dairy aisle", -1.0, 10.0],
			[Rect2(-22, 8, 10, 10), "Produce", -1.0, 10.0],
			[Rect2(-12, 8, 24, 7), "Checkout", -1.0, 10.0],
			[Rect2(-12, 15, 24, 3), "Entrance", -1.0, 10.0],
			[Rect2(12, -12, 10, 20), "Bakery & deli", -1.0, 10.0],
			[Rect2(12, 8, 10, 10), "Customer service", -1.0, 10.0],
			[Rect2(12, -18, 5.2, 6), "Staff room", -1.0, 10.0],
			[Rect2(17.2, -18, 4.8, 6), "Manager's office", -1.0, 10.0],
			[Rect2(-26, 18, 52, 8), "Car park", -1.0, 10.0],
			[Rect2(-26, -22, 4, 40), "Service alley", -1.0, 10.0],
			[Rect2(22, -22, 4, 40), "Service alley", -1.0, 10.0],
			[Rect2(-22, -22, 44, 4), "Service alley", -1.0, 10.0],
		],
		"fixed_decoys": fixed,
		"shelf_dressing": dressing,
		"floor_marks": marks,
		"wall_panels": panels,
		"hang_lights": hang,
		"night_lamps": [],
		"signs": signs,
		"lit_panels": lit,
		"doorways": doorways,
		"lights": lights + [
			[Vector3(-17.5, 2.2, 12.0), Color(0.62, 1.0, 0.55), 5.0],
			[Vector3(16.5, 2.2, 2.0), Color(1.0, 0.72, 0.4), 5.0],
			[Vector3(0, 2.2, -15.5), Color(0.8, 0.88, 0.96), 5.0],
			[Vector3(-9, 2.4, 13.0), Color(1.0, 0.86, 0.55), 5.0],
			[Vector3(9, 2.4, 13.0), Color(1.0, 0.86, 0.55), 5.0],
			[Vector3(-21.0, 2.0, -1.0), Color(0.86, 0.93, 1.0), 5.0],
		],
	}


## One facing of chilled goods, 0.4 m wide: milk cartons, yoghurt pots or cheese (1.21.0).
static func _dairy_pack(panels: Array, at: Vector3, look: int) -> void:
	for k in 4:
		var z := at.z - 0.15 + float(k) * 0.1
		if look == 0:
			panels.append([Vector3(at.x, at.y + 0.12, z), Vector3(0.3, 0.24, 0.085), Color(0.95, 0.96, 0.97), "painted"])
			panels.append([Vector3(at.x, at.y + 0.1, z), Vector3(0.305, 0.07, 0.09), Color(0.2, 0.42, 0.72) if k % 2 == 0 else Color(0.25, 0.58, 0.35), "painted"])
			panels.append([Vector3(at.x + 0.1, at.y + 0.255, z), Vector3(0.04, 0.03, 0.04), Color(0.2, 0.42, 0.72), "painted"])
		elif look == 1:
			for lv in 2:
				panels.append([Vector3(at.x, at.y + 0.05 + float(lv) * 0.105, z), Vector3(0.3, 0.095, 0.085),
					[Color(0.96, 0.94, 0.9), Color(0.92, 0.62, 0.68), Color(0.95, 0.85, 0.55), Color(0.7, 0.62, 0.84)][(k + lv) % 4], "painted"])
		elif k % 2 == 0:
			panels.append([Vector3(at.x, at.y + 0.07, z + 0.05), Vector3(0.28, 0.14, 0.18), Color(0.95, 0.76, 0.3), "painted"])
			panels.append([Vector3(at.x, at.y + 0.07, z + 0.05), Vector3(0.285, 0.14, 0.05), Color(0.74, 0.2, 0.16), "painted"])
			panels.append([Vector3(at.x, at.y + 0.18, z + 0.05), Vector3(0.22, 0.08, 0.16), Color(0.97, 0.88, 0.62), "painted"])
