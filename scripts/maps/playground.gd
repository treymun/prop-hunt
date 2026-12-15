extends MapBuilder
## Map 4: Playground park. The whole layout as data, moved out of scripts/map.gd in 1.31.2 (one file per map).
## MapBuilder.defs() reads `def()` (map ids follow MapBuilder.MAP_FILES), MapDressing adds to it, MapBuilder.build() builds
## it; what each key means is written at the top of scripts/map.gd. The helpers of map.gd are this file's own (it extends
## MapBuilder), so they are called without a prefix.

static func def() -> Dictionary:
	var grass := Color(0.32, 0.52, 0.28)
	var wood := Color(0.55, 0.4, 0.24)
	var metal := Color(0.55, 0.57, 0.6)
	var restroom := Color(0.85, 0.85, 0.78)
	var hedge := Color(0.2, 0.43, 0.2)
	var soil := Color(0.42, 0.3, 0.2)
	var stone := Color(0.58, 0.59, 0.55)
	var asphalt := Color(0.36, 0.38, 0.4)
	var path_grey := Color(0.62, 0.6, 0.55)
	var warm := Color(1.0, 0.88, 0.66)
	var white_light := Color(0.86, 0.93, 1.0)
	var amber := Color(1.0, 0.68, 0.32)
	# Props added for this pass are looked up by name: other maps append props too.
	var spring := PropLibrary.id_of("Spring Rider")
	var pail := PropLibrary.id_of("Sand Pail")
	var basket := PropLibrary.id_of("Picnic Basket")
	var cooler := PropLibrary.id_of("Cooler")
	var grill := PropLibrary.id_of("Park Grill")
	var planter := PropLibrary.id_of("Planter Box")
	var flowerpot := PropLibrary.id_of("Flower Pot")
	var birdbath := PropLibrary.id_of("Bird Bath")
	var gnome := PropLibrary.id_of("Garden Gnome")
	var duck := PropLibrary.id_of("Rubber Duck")
	var dumpster := PropLibrary.id_of("Dumpster")
	var wheelbarrow := PropLibrary.id_of("Wheelbarrow")
	var parklamp := PropLibrary.id_of("Park Lamp")
	var blocks := [
		# toilet block shell (door on the south side)
		{"r": Vector4(14, -19, 0.4, 6), "h": 2.6, "color": restroom},
		{"r": Vector4(22, -19, 0.4, 6), "h": 2.6, "color": restroom},
		{"r": Vector4(18, -22, 8.4, 0.4), "h": 2.6, "color": restroom},
		# two stall partitions in the back of the toilet block
		{"r": Vector4(16.9, -20.8, 0.14, 2.4), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		{"r": Vector4(19.1, -20.8, 0.14, 2.4), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		# stall fronts with a 1.1 m opening each, so all three read as stalls (1.21.0)
		{"r": Vector4(14.6, -19.65, 0.8, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		{"r": Vector4(16.535, -19.65, 0.87, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		{"r": Vector4(17.21, -19.65, 0.48, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		{"r": Vector4(18.79, -19.65, 0.48, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		{"r": Vector4(19.535, -19.65, 0.73, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		{"r": Vector4(21.4, -19.65, 0.8, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66), "mat": "look:stall"},
		# sandbox border: a gap on the east side lets players walk in
		{"r": Vector4(5, 3.8, 4.2, 0.2), "h": 0.3, "color": wood},
		{"r": Vector4(5, 7.8, 4.2, 0.2), "h": 0.3, "color": wood},
		{"r": Vector4(3, 5.8, 0.2, 4.2), "h": 0.3, "color": wood},
		{"r": Vector4(7, 4.4, 0.2, 1.2), "h": 0.3, "color": wood},
		{"r": Vector4(7, 7.2, 0.2, 1.2), "h": 0.3, "color": wood},
		# slide tower (south of the cross path)
		{"r": Vector4(12, 6, 2.2, 2.2), "h": 2.2, "color": Color(0.7, 0.35, 0.2)},
		# swing frame posts
		{"r": Vector4(4.8, 12, 0.18, 0.18), "h": 3.0, "color": metal},
		{"r": Vector4(9.2, 12, 0.18, 0.18), "h": 3.0, "color": metal},
		# seesaw pivot
		{"r": Vector4(15.2, 13.2, 0.3, 0.3), "h": 0.55, "color": Color(0.32, 0.34, 0.36)},
		# climbing frame posts
		{"r": Vector4(14.5, 6.5, 0.16, 0.16), "h": 2.2, "color": Color(0.35, 0.5, 0.6)},
		{"r": Vector4(16.5, 6.5, 0.16, 0.16), "h": 2.2, "color": Color(0.35, 0.5, 0.6)},
		{"r": Vector4(14.5, 8.5, 0.16, 0.16), "h": 2.2, "color": Color(0.35, 0.5, 0.6)},
		{"r": Vector4(16.5, 8.5, 0.16, 0.16), "h": 2.2, "color": Color(0.35, 0.5, 0.6)},
		# kiosk shell (open counter faces the main path)
		{"r": Vector4(-8.2, -17, 0.3, 4.0), "h": 2.4, "color": Color(0.56, 0.42, 0.28)},
		{"r": Vector4(-6.9, -19, 2.9, 0.3), "h": 2.4, "color": Color(0.56, 0.42, 0.28)},
		# north wall with a staff door, so hunters can walk in instead of vaulting the counter
		{"r": Vector4(-8.025, -15, 0.65, 0.3), "h": 2.4, "color": Color(0.56, 0.42, 0.28)},
		{"r": Vector4(-5.975, -15, 1.05, 0.3), "h": 2.4, "color": Color(0.56, 0.42, 0.28)},
		{"r": Vector4(-5.9, -17, 0.5, 4.0), "h": 1.05, "color": Color(0.68, 0.52, 0.34)},
		# gazebo posts
		{"r": Vector4(-22.7, -19.7, 0.24, 0.24), "h": 2.8, "color": Color(0.42, 0.3, 0.18)},
		{"r": Vector4(-17.3, -19.7, 0.24, 0.24), "h": 2.8, "color": Color(0.42, 0.3, 0.18)},
		{"r": Vector4(-22.7, -14.3, 0.24, 0.24), "h": 2.8, "color": Color(0.42, 0.3, 0.18)},
		{"r": Vector4(-17.3, -14.3, 0.24, 0.24), "h": 2.8, "color": Color(0.42, 0.3, 0.18)},
		# maintenance yard hedge with a 2 m gate on the park side
		{"r": Vector4(26.2, -29.1, 7.2, 1.55), "h": 1.2, "color": hedge},
		{"r": Vector4(29.56, -21.35, 0.67, 13.85), "h": 1.2, "color": hedge},
		{"r": Vector4(22.6, -26.1, 0.35, 7.8), "h": 3.0, "color": hedge}, # backs onto the closed meadow
		{"r": Vector4(22.6, -15.3, 0.35, 1.4), "h": 1.2, "color": hedge},
		{"r": Vector4(23.3, -14.6, 1.4, 0.35), "h": 1.2, "color": hedge},
		{"r": Vector4(27.7, -14.6, 3.4, 0.35), "h": 1.2, "color": hedge},
		{"r": Vector4(24.0, -14.6, 0.18, 0.3), "h": 2.8, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(26.0, -14.6, 0.18, 0.3), "h": 2.8, "color": Color(0.36, 0.26, 0.16)},
		# tool shed in the yard (open south front)
		{"r": Vector4(27.7, -28.1, 2.6, 0.25), "h": 2.2, "color": Color(0.5, 0.38, 0.24)},
		{"r": Vector4(26.4, -26.25, 0.25, 3.7), "h": 2.2, "color": Color(0.5, 0.38, 0.24)},
		{"r": Vector4(29.0, -26.25, 0.25, 3.7), "h": 2.2, "color": Color(0.5, 0.38, 0.24)},
		{"r": Vector4(27.7, -27.57, 2.2, 0.8), "h": 0.95, "color": Color(0.45, 0.45, 0.43)}, # against the back wall (no gap behind)
		# garden entrance arch posts
		{"r": Vector4(-23.0, 7.8, 0.2, 0.2), "h": 2.3, "color": Color(0.38, 0.27, 0.16)},
		{"r": Vector4(-21.0, 7.8, 0.2, 0.2), "h": 2.3, "color": Color(0.38, 0.27, 0.16)},
		# garden hedges, with a 2 m entrance and a 4 m opening to the east lawn
		{"r": Vector4(-25.5, 7.8, 5.0, 0.35), "h": 1.0, "color": hedge},
		{"r": Vector4(-18.5, 7.8, 5.0, 0.35), "h": 1.0, "color": hedge},
		{"r": Vector4(-16.2, 11.0, 0.35, 6.0), "h": 1.0, "color": hedge},
		{"r": Vector4(-16.2, 23.0, 0.35, 10.0), "h": 1.0, "color": hedge},
		# picnic lawn south hedge, with a 4 m gap onto the park
		{"r": Vector4(-19.5, -6.2, 9.0, 0.35), "h": 0.9, "color": hedge},
		{"r": Vector4(-7.6, -6.2, 6.8, 0.35), "h": 0.9, "color": hedge},
		{"r": Vector4(-24.3, -16.0, 0.35, 6.0), "h": 0.9, "color": hedge},
		# raised vegetable beds (two columns, 1.5 m aisles)
		{"r": Vector4(-25.5, 11, 3.0, 1.0), "h": 0.5, "color": soil},
		{"r": Vector4(-25.5, 14, 3.0, 1.0), "h": 0.5, "color": soil},
		{"r": Vector4(-25.5, 17, 3.0, 1.0), "h": 0.5, "color": soil},
		{"r": Vector4(-21.0, 11, 3.0, 1.0), "h": 0.5, "color": soil},
		{"r": Vector4(-21.0, 14, 3.0, 1.0), "h": 0.5, "color": soil},
		{"r": Vector4(-21.0, 17, 3.0, 1.0), "h": 0.5, "color": soil},
		# entrance flower beds either side of the main path
		{"r": Vector4(-5.8, 24.2, 2.0, 0.9), "h": 0.5, "color": soil},
		{"r": Vector4(5.8, 24.2, 2.0, 0.9), "h": 0.5, "color": soil},
		# park gate pillars and free-standing sign posts
		{"r": Vector4(-3.2, 27.5, 0.8, 0.8), "h": 2.8, "color": Color(0.52, 0.34, 0.24)},
		{"r": Vector4(3.2, 27.5, 0.8, 0.8), "h": 2.8, "color": Color(0.52, 0.34, 0.24)},
		{"r": Vector4(6.3, 2.42, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(8.7, 2.42, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(-9.1, -6.85, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(-6.9, -6.85, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(-19.3, 7.55, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(-17.7, 7.55, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(16.9, 2.35, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(18.7, 2.35, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(14.99, 21.0, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},
		{"r": Vector4(14.99, 22.8, 0.12, 0.12), "h": 2.2, "color": Color(0.36, 0.26, 0.16)},

		# basketball hoop post
		{"r": Vector4(24.2, 18.9, 0.18, 0.18), "h": 3.4, "color": Color(0.28, 0.3, 0.32)},
		# pond boulders (kept just outside the water so they never look like they float)
		{"r": Vector4(15.4, 23.0, 0.6, 0.6), "h": 0.45, "color": stone},
		{"r": Vector4(26.6, 24.2, 0.6, 0.6), "h": 0.4, "color": stone},
		{"r": Vector4(19.4, 21.7, 0.5, 0.5), "h": 0.35, "color": Color(0.52, 0.53, 0.5)},
		{"r": Vector4(23.4, 28.3, 0.5, 0.5), "h": 0.5, "color": stone},
		# roadside lamp posts
		{"r": Vector4(-4.0, 22.6, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(12.8, 15.2, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(-14.8, -10.8, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(-18.0, 9.2, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(19.2, 2.7, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(15.2, 26.8, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(-8.0, -22.5, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(26.8, -16.5, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(16.6, 3.4, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
		{"r": Vector4(-22.0, 26.0, 0.12, 0.12), "h": 2.6, "color": Color(0.2, 0.26, 0.22), "mat": "look:lamp"},
	]
	var platforms := [
		{"r": Vector4(18, -19, 8.4, 6.4), "y": 2.65, "t": 0.2, "color": Color(0.5, 0.52, 0.55)}, # toilet roof
		{"r": Vector4(12, 6, 2.6, 2.6), "y": 2.35, "t": 0.15, "color": Color(0.25, 0.45, 0.65)}, # slide roof
		{"r": Vector4(7, 12, 4.8, 0.22), "y": 3.0, "t": 0.15, "color": metal}, # swing bar
		{"r": Vector4(-6.95, -17, 3.4, 4.5), "y": 2.4, "t": 0.15, "color": Color(0.4, 0.24, 0.2)}, # kiosk roof
		{"r": Vector4(-20, -17, 5.4, 5.4), "y": 2.8, "t": 0.16, "color": Color(0.45, 0.22, 0.18)}, # gazebo roofs
		{"r": Vector4(-20, -17, 3.9, 3.9), "y": 3.02, "t": 0.14, "color": Color(0.5, 0.26, 0.2)},
		{"r": Vector4(-20, -17, 2.4, 2.4), "y": 3.22, "t": 0.12, "color": Color(0.56, 0.3, 0.22)},
		{"r": Vector4(27.7, -26.25, 3.0, 3.9), "y": 2.25, "t": 0.15, "color": Color(0.4, 0.4, 0.38)}, # shed roof
	]
	var trees := [
		Vector2(-22, -12), Vector2(-15, 6), Vector2(-6, 16), Vector2(-25, 20),
		Vector2(20, -4), Vector2(11.5, 19.0), Vector2(5, -22), Vector2(-7.5, 20.5),
		Vector2(-11, -26), Vector2(-26, -25), Vector2(8, -26), Vector2(8, -8), Vector2(-27, 4),
		Vector2(15, 3.5), Vector2(-18.3, 27.2), Vector2(27.5, 28.6), Vector2(-4.0, 12.5),
		Vector2(28.0, 21.0),
	]
	# Round-crowned trees replace the old stacked green slabs; their trunks are decoy blockers.
	var tree_defs: Array = []
	var blockers: Array = []
	for t: Vector2 in trees:
		tree_defs.append([Vector3(t.x, 0.0, t.y), 7.0 + float((int(t.x) + int(t.y)) % 3) * 0.6])
		blockers.append([t, 1.25])
	var bushes := [
		Vector4(-3.6, -24.5, 1.2, 1.2), Vector4(12, -24, 1.2, 1.2), Vector4(8, 18.5, 1.2, 1.2),
		Vector4(-28.6, 15.5, 1.2, 1.2), Vector4(3.3, -12, 1.2, 1.2), Vector4(-16, -27, 1.2, 1.2),
	]
	var bush_defs: Array = []
	for b: Vector4 in bushes:
		bush_defs.append([Vector3(b.x, 0.0, b.y), minf(b.z, b.w) * 0.55])
		blockers.append([Vector2(b.x, b.y), maxf(b.z, b.w) * 0.6])
	var pk_lunchbox_early := PropLibrary.id_of("Lunchbox")
	var fixed := [
		# --- benches around the park
		[37, Vector3(-8.2, 0, -4.0), 0],
		[37, Vector3(4.5, 0, 14.5), 180], [37, Vector3(-14, 0, 6), 90],
		[37, Vector3(19.2, 0, 6), 90], [37, Vector3(19.2, 0, 10.5), 90], [37, Vector3(19.2, 0, 14), 90],
		[37, Vector3(-19.0, 0, -7.7), 180], [37, Vector3(27.6, 0, 25.0), 270],
		[37, Vector3(-17, 0, 19), 270],
		[37, Vector3(-5.9, 0, 29.2), 180], [37, Vector3(5.9, 0, 29.2), 180],
		# --- tree stumps
		[38, Vector3(-21, 0, -9), 0], [38, Vector3(-14, 0, 7.75), 0], [38, Vector3(20, 0, -3), 0],
		[38, Vector3(-5.2, 0, -9.4), 0], [38, Vector3(12, 0, 18.5), 0], [38, Vector3(-26.5, 0, -4.5), 0],
		[38, Vector3(10, 0, 19.5), 0], [38, Vector3(-26.5, 0, 9.5), 0],
		# --- picnic tables (gazebo and pond included)
		[39, Vector3(-18, 0, -12), 0], [39, Vector3(-12, 0, -9.4), 90],
		[39, Vector3(-21.5, 0, -7.5), 0], [39, Vector3(-13, 0, -15.5), 90],
		[39, Vector3(-10.5, 0, -18.5), 0], [39, Vector3(-20, 0.28, -17), 0],
		[39, Vector3(12, 0, 27.8), 0],
		# --- traffic signs / hydrants
		[40, Vector3(-4, 0, 22), 0], [40, Vector3(18, 0, 4), 270],
		[40, Vector3(-20, 0, -2), 90], [40, Vector3(21.8, 0, -13.0), 0],
		[41, Vector3(4.2, 0, 16), 0], [41, Vector3(-10, 0, -4), 90], [41, Vector3(10, 0, 18.5), 0],
		[41, Vector3(21.5, 0, -13.5), 0], [41, Vector3(-6.5, 0, 20.5), 0], [41, Vector3(15.8, 0, 20.5), 0],
		# --- bins (toilet, kiosk, court, pond, garden, entrance)
		[6, Vector3(-6.5, 0, -4.6), 0], [6, Vector3(8.5, 0, -9.5), 0], [6, Vector3(-11, 0, 5.5), 0],
		[6, Vector3(21.2, 0, -16.8), 0], [6, Vector3(-5.0, 0, -19.6), 0], [6, Vector3(29.2, 0, 2.9), 0],
		[6, Vector3(15.3, 0, 21.9), 0], [6, Vector3(-17.0, 0, 9.0), 0],
		[6, Vector3(28.7, 0, -15.4), 0], [6, Vector3(7.6, 0, 24.2), 0], [6, Vector3(13.0, 0, -17.0), 0],
		[6, Vector3(2.9, 0, 13.8), 0], [6, Vector3(5.0, 0, 25.8), 0],
		# --- toilet block interior
		[25, Vector3(15.55, 0, -21.35), 0], [25, Vector3(18, 0, -21.35), 0], [25, Vector3(20.45, 0, -21.35), 0],
		[26, Vector3(14.5, 0, -17.5), 90], [26, Vector3(14.5, 0, -18.7), 90],
		[13, Vector3(21.1, 0, -21.0), 0], [3, Vector3(20.8, 0, -17.6), 0],
		# --- sandbox toys
		[4, Vector3(4.8, 0, 5.8), 0], [4, Vector3(6.0, 0, 6.9), 0],
		[pail, Vector3(4.0, 0, 4.8), 20], [pail, Vector3(5.5, 0, 6.5), 0], [pail, Vector3(6.2, 0, 4.4), 40],
		# --- playground play equipment and clutter
		[spring, Vector3(8.3, 0, 4.2), 90], [spring, Vector3(8.3, 0, 5.7), 90], [spring, Vector3(8.3, 0, 7.2), 90],
		[parklamp, Vector3(17.0, 0, 15.0), 0], [parklamp, Vector3(3.2, 0, 15.2), 0],
		[basket, Vector3(5.1, 0.49, 14.5), 0], [cooler, Vector3(3.12, 0, 14.5), 0],
		[basket, Vector3(7.8, 0, 9.5), 0],
		# --- picnic lawn: grills, coolers and baskets on the tables
		[grill, Vector3(-9.5, 0, -11.3), 90], [grill, Vector3(-22.3, 0, -13.5), 0],
		[cooler, Vector3(-17.0, 0, -13.6), 90], [cooler, Vector3(-23.1, 0, -7.2), 0],
		[basket, Vector3(-18.0, 0.79, -12.0), 0], [basket, Vector3(-21.5, 0.79, -7.5), 0],
		[basket, Vector3(-13.0, 0.79, -15.5), 0],
		# four folding chairs around the gazebo table
		[52, Vector3(-20, 0.28, -15.83), 180], [52, Vector3(-20, 0.28, -18.17), 0],
		[52, Vector3(-21.27, 0.28, -17), 90], [52, Vector3(-18.73, 0.28, -17), 270],
		# kiosk counter snacks
		[53, Vector3(-5.9, 1.05, -18.4), 90], [32, Vector3(-5.9, 1.05, -17.4), 90],
		[33, Vector3(-5.9, 1.05, -16.4), 90], [pk_lunchbox_early, Vector3(-5.9, 1.05, -15.6), 90],
		[cooler, Vector3(-4.9, 0, -18.9), 0],
		# --- garden: flowers on the beds, pots, tools and ornaments
		[flowerpot, Vector3(-26.2, 0.5, 11), 0], [flowerpot, Vector3(-24.8, 0.5, 14), 0],
		[flowerpot, Vector3(-26.2, 0.5, 17), 0], [flowerpot, Vector3(-21.7, 0.5, 11), 0],
		[flowerpot, Vector3(-20.3, 0.5, 14), 0], [flowerpot, Vector3(-21.7, 0.5, 17), 0],
		[50, Vector3(-25.2, 0.5, 11), 0], [50, Vector3(-21.9, 0.5, 14), 0],
		[wheelbarrow, Vector3(-18.5, 0, 11.5), 0],
		[13, Vector3(-22.0, 0, 19.0), 0], [13, Vector3(-17.0, 0, 17.5), 0],
		[planter, Vector3(-26.3, 0, 22), 0], [planter, Vector3(-24.3, 0, 22), 0],
		[planter, Vector3(-22.3, 0, 22), 0], [planter, Vector3(-20.3, 0, 22), 0],
		[birdbath, Vector3(-19.0, 0, 25.5), 0],
		[gnome, Vector3(-24.5, 0, 24.6), 20], [gnome, Vector3(-23.9, 0, 25.2), -20],
		[gnome, Vector3(-18.0, 0, 22.5), 40],
		[flowerpot, Vector3(-26.8, 0, 20.0), 0], [flowerpot, Vector3(-16.9, 0, 20.8), 0],
		# --- maintenance yard
		[dumpster, Vector3(23.8, 0, -26.5), 90],
		[48, Vector3(23.4, 0, -18.5), 90], [47, Vector3(23.4, 0.45, -18.5), 0],
		[49, Vector3(23.4, 0, -20.2), 0],
		[2, Vector3(23.4, 0, -21.4), 0], [2, Vector3(24.5, 0, -21.8), 0],
		[50, Vector3(27.0, 0.95, -27.57), 0], [50, Vector3(28.2, 0.95, -27.57), 0],
		[13, Vector3(26.8, 0, -25.0), 0], [wheelbarrow, Vector3(27.5, 0, -20.6), 90],
		[47, Vector3(28.6, 0, -17.0), 0], [48, Vector3(28.5, 0, -22.8), 0],
		# --- sports court
		[45, Vector3(21.5, 0, 6.0), 0], [45, Vector3(26.5, 0, 9.0), 0],
		[45, Vector3(22.5, 0, 13.5), 0], [45, Vector3(25.8, 0, 15.8), 0],
		[cooler, Vector3(19.2, 0, 8.2), 0],
		# --- duck pond
		[duck, Vector3(18.0, 0, 24.5), 20], [duck, Vector3(22.6, 0, 27.3), -30],
		[duck, Vector3(23.5, 0, 24.0), 60],
		[basket, Vector3(12.0, 0.79, 27.8), 0], [cooler, Vector3(13.4, 0, 22.6), 0],
		# --- entrance
		[flowerpot, Vector3(-6.5, 0.5, 24.2), 0], [flowerpot, Vector3(-5.8, 0.5, 24.2), 0],
		[flowerpot, Vector3(-5.1, 0.5, 24.2), 0], [flowerpot, Vector3(5.1, 0.5, 24.2), 0],
		[flowerpot, Vector3(5.8, 0.5, 24.2), 0], [flowerpot, Vector3(6.5, 0.5, 24.2), 0],
	]
	var marks: Array = [
		# sands and water sit above the tinted floors, so nothing z-fights
		[Rect2(3.2, 3.9, 3.6, 3.6), Color(0.8, 0.7, 0.45)],
		[Rect2(16, 22, 10, 6), Color(0.25, 0.48, 0.62)],
		# basketball court lines
		[Rect2(19.9, 2.2, 0.12, 15.6), Color(0.9, 0.88, 0.8)],
		[Rect2(28.38, 2.2, 0.12, 15.6), Color(0.9, 0.88, 0.8)],
		[Rect2(19.9, 2.2, 8.6, 0.12), Color(0.9, 0.88, 0.8)],
		[Rect2(19.9, 17.68, 8.6, 0.12), Color(0.9, 0.88, 0.8)],
		[Rect2(19.9, 10.0, 8.6, 0.1), Color(0.9, 0.88, 0.8)],
		[Rect2(22.1, 13.0, 4.4, 0.1), Color(0.9, 0.88, 0.8)],
		[Rect2(22.1, 13.0, 0.1, 4.7), Color(0.9, 0.88, 0.8)],
		[Rect2(26.4, 13.0, 0.1, 4.7), Color(0.9, 0.88, 0.8)],
		# hopscotch by the sandbox
		[Rect2(9.3, 3.4, 0.5, 0.5), Color(0.95, 0.92, 0.8)],
		[Rect2(9.9, 4.1, 0.5, 0.5), Color(0.95, 0.8, 0.35)],
		[Rect2(9.3, 4.8, 0.5, 0.5), Color(0.95, 0.92, 0.8)],
		[Rect2(9.9, 5.5, 0.5, 0.5), Color(0.95, 0.8, 0.35)],
		[Rect2(9.3, 6.2, 0.5, 0.5), Color(0.95, 0.92, 0.8)],
		# crosswalk inside the park gate
		[Rect2(-2.4, 25.5, 0.55, 1.4), Color(0.92, 0.9, 0.82)],
		[Rect2(-1.5, 25.5, 0.55, 1.4), Color(0.92, 0.9, 0.82)],
		[Rect2(-0.6, 25.5, 0.55, 1.4), Color(0.92, 0.9, 0.82)],
		[Rect2(0.3, 25.5, 0.55, 1.4), Color(0.92, 0.9, 0.82)],
		[Rect2(1.2, 25.5, 0.55, 1.4), Color(0.92, 0.9, 0.82)],
		[Rect2(2.1, 25.5, 0.55, 1.4), Color(0.92, 0.9, 0.82)],
		# maintenance yard hazard lines
		[Rect2(23.4, -14.25, 3.2, 0.12), Color(0.95, 0.68, 0.2)],
		[Rect2(26.4, -24.05, 2.8, 0.12), Color(0.95, 0.68, 0.2)],
	]
	var panels: Array = [
		# stone base along the park hedge
		[Vector3(0, 0.38, 29.72), Vector3(59.4, 0.76, 0.08), Color(0.28, 0.23, 0.17)],
		[Vector3(0, 0.38, -29.72), Vector3(59.4, 0.76, 0.08), Color(0.28, 0.23, 0.17)],
		[Vector3(29.72, 0.38, 0), Vector3(0.08, 0.76, 59.4), Color(0.28, 0.23, 0.17)],
		[Vector3(-29.72, 0.38, 0), Vector3(0.08, 0.76, 59.4), Color(0.28, 0.23, 0.17)],
		# toilet block: tiled outside, door frame, fascia, interior tiles and mirrors
		[Vector3(13.79, 1.25, -19), Vector3(0.02, 2.2, 5.8), Color(0.62, 0.72, 0.75)],
		[Vector3(22.21, 1.25, -19), Vector3(0.02, 2.2, 5.8), Color(0.62, 0.72, 0.75)],
		[Vector3(16.85, 1.15, -16.0), Vector3(0.3, 2.3, 0.55), Color(0.3, 0.42, 0.44)],
		[Vector3(19.15, 1.15, -16.0), Vector3(0.3, 2.3, 0.55), Color(0.3, 0.42, 0.44)],
		[Vector3(18.0, 2.3, -16.0), Vector3(2.6, 0.2, 0.55), Color(0.3, 0.42, 0.44)],
		[Vector3(18.0, 2.63, -22.25), Vector3(8.6, 0.12, 0.1), Color(0.32, 0.34, 0.34)],
		[Vector3(18.0, 2.63, -15.75), Vector3(8.6, 0.12, 0.1), Color(0.32, 0.34, 0.34)],
		[Vector3(13.75, 2.63, -19), Vector3(0.1, 0.12, 6.5), Color(0.32, 0.34, 0.34)],
		[Vector3(22.25, 2.63, -19), Vector3(0.1, 0.12, 6.5), Color(0.32, 0.34, 0.34)],
		[Vector3(13.77, 2.24, -19), Vector3(0.06, 0.08, 5.9), Color(0.42, 0.5, 0.52)],
		[Vector3(22.23, 2.24, -19), Vector3(0.06, 0.08, 5.9), Color(0.42, 0.5, 0.52)],
		[Vector3(13.77, 0.1, -19), Vector3(0.06, 0.2, 5.9), Color(0.4, 0.46, 0.48)],
		[Vector3(22.23, 0.1, -19), Vector3(0.06, 0.2, 5.9), Color(0.4, 0.46, 0.48)],
		[Vector3(15.5, 2.24, -15.77), Vector3(2.9, 0.08, 0.06), Color(0.42, 0.5, 0.52)],
		[Vector3(20.5, 2.24, -15.77), Vector3(2.9, 0.08, 0.06), Color(0.42, 0.5, 0.52)],
		[Vector3(15.5, 0.1, -15.77), Vector3(2.9, 0.2, 0.06), Color(0.4, 0.46, 0.48)],
		[Vector3(20.5, 0.1, -15.77), Vector3(2.9, 0.2, 0.06), Color(0.4, 0.46, 0.48)],
		[Vector3(14.21, 1.0, -19), Vector3(0.02, 1.8, 5.6), Color(0.7, 0.8, 0.82)],
		[Vector3(21.79, 1.0, -19), Vector3(0.02, 1.8, 5.6), Color(0.7, 0.8, 0.82)],
		[Vector3(18, 1.0, -21.79), Vector3(7.4, 1.8, 0.02), Color(0.7, 0.8, 0.82)],
		[Vector3(15.5, 1.0, -16.21), Vector3(2.9, 1.8, 0.02), Color(0.7, 0.8, 0.82)],
		[Vector3(20.5, 1.0, -16.21), Vector3(2.9, 1.8, 0.02), Color(0.7, 0.8, 0.82)],
		[Vector3(14.21, 1.65, -18.1), Vector3(0.02, 0.8, 2.2), Color(0.55, 0.7, 0.8), "mirror", Vector3(1, 0, 0)],
		[Vector3(16.0, 2.54, -19.0), Vector3(1.2, 0.02, 0.4), Color(0.95, 0.95, 0.88)],
		[Vector3(20.0, 2.54, -19.0), Vector3(1.2, 0.02, 0.4), Color(0.95, 0.95, 0.88)],
		[Vector3(16.4, 2.85, -19.2), Vector3(1.1, 0.2, 0.7), Color(0.42, 0.44, 0.46)],
		[Vector3(20.4, 2.82, -20.1), Vector3(0.75, 0.14, 0.6), Color(0.46, 0.48, 0.5)],
		# kiosk front: awning stripes, menu board and roof fascia
		[Vector3(-5.3, 1.95, -17), Vector3(0.08, 0.35, 4.2), Color(0.8, 0.35, 0.28)],
		[Vector3(-5.29, 1.95, -18.5), Vector3(0.09, 0.35, 0.5), Color(0.92, 0.88, 0.75)],
		[Vector3(-5.29, 1.95, -16.5), Vector3(0.09, 0.35, 0.5), Color(0.92, 0.88, 0.75)],
		# menu boards hang flat on the counter front (they floated in the serving window)
		[Vector3(-5.595, 0.62, -18.2), Vector3(0.03, 0.6, 0.9), Color(0.18, 0.2, 0.22)],
		[Vector3(-5.595, 0.62, -15.9), Vector3(0.03, 0.6, 0.9), Color(0.18, 0.2, 0.22)],
		[Vector3(-5.575, 0.64, -18.2), Vector3(0.02, 0.42, 0.7), Color(0.92, 0.88, 0.7)],
		[Vector3(-5.575, 0.64, -15.9), Vector3(0.02, 0.42, 0.7), Color(0.9, 0.85, 0.65)],
		[Vector3(-6.95, 2.3, -19.28), Vector3(3.5, 0.12, 0.08), Color(0.42, 0.24, 0.2)],
		[Vector3(-6.95, 2.3, -14.72), Vector3(3.5, 0.12, 0.08), Color(0.42, 0.24, 0.2)],
		[Vector3(-5.22, 2.3, -17), Vector3(0.08, 0.12, 4.5), Color(0.42, 0.24, 0.2)],
		[Vector3(-6.95, 2.31, -17), Vector3(3.2, 0.02, 4.2), Color(0.6, 0.45, 0.32)],
		# gazebo frieze and roof fascia
		[Vector3(-20, 2.45, -19.66), Vector3(5.0, 0.4, 0.06), Color(0.3, 0.2, 0.12)],
		[Vector3(-20, 2.45, -14.34), Vector3(5.0, 0.4, 0.06), Color(0.3, 0.2, 0.12)],
		[Vector3(-22.66, 2.45, -17), Vector3(0.06, 0.4, 5.0), Color(0.3, 0.2, 0.12)],
		[Vector3(-17.34, 2.45, -17), Vector3(0.06, 0.4, 5.0), Color(0.3, 0.2, 0.12)],
		[Vector3(-20, 2.83, -19.62), Vector3(5.3, 0.12, 0.12), Color(0.32, 0.18, 0.14)],
		[Vector3(-20, 2.83, -14.38), Vector3(5.3, 0.12, 0.12), Color(0.32, 0.18, 0.14)],
		[Vector3(-22.62, 2.83, -17), Vector3(0.12, 0.12, 5.3), Color(0.32, 0.18, 0.14)],
		[Vector3(-17.38, 2.83, -17), Vector3(0.12, 0.12, 5.3), Color(0.32, 0.18, 0.14)],
		# shed door frame, shelves and roof fascia
		[Vector3(26.55, 1.0, -24.35), Vector3(0.3, 2.0, 0.4), Color(0.36, 0.26, 0.16)],
		[Vector3(28.85, 1.0, -24.35), Vector3(0.3, 2.0, 0.4), Color(0.36, 0.26, 0.16)],
		[Vector3(27.7, 2.21, -24.35), Vector3(2.6, 0.1, 0.4), Color(0.36, 0.26, 0.16)],
		[Vector3(28.84, 1.05, -26.2), Vector3(0.05, 0.85, 2.0), Color(0.55, 0.42, 0.28)],
		[Vector3(27.7, 2.18, -24.32), Vector3(3.2, 0.1, 0.1), Color(0.3, 0.3, 0.28)],
		# slide tower planks and a little lookout opening
		[Vector3(12, 0.5, 7.11), Vector3(2.2, 0.10, 0.04), Color(0.48, 0.25, 0.15)],
		[Vector3(12, 1.0, 7.11), Vector3(2.2, 0.10, 0.04), Color(0.56, 0.3, 0.17)],
		[Vector3(10.89, 0.55, 6.0), Vector3(0.04, 0.1, 2.2), Color(0.48, 0.25, 0.15)],
		[Vector3(10.89, 1.15, 6.0), Vector3(0.04, 0.1, 2.2), Color(0.56, 0.3, 0.17)],
		[Vector3(10.89, 1.75, 6.0), Vector3(0.04, 0.1, 2.2), Color(0.48, 0.25, 0.15)],
		[Vector3(10.86, 1.55, 6.0), Vector3(0.08, 0.6, 0.8), Color(0.22, 0.16, 0.12)],
		[Vector3(10.84, 1.85, 6.0), Vector3(0.06, 0.06, 1.0), Color(0.7, 0.55, 0.35)],
		[Vector3(10.84, 1.25, 6.0), Vector3(0.06, 0.06, 1.0), Color(0.7, 0.55, 0.35)],
		# climbing frame bars
		[Vector3(15.5, 2.15, 6.5), Vector3(2.15, 0.08, 0.08), Color(0.32, 0.46, 0.56)],
		[Vector3(15.5, 2.15, 8.5), Vector3(2.15, 0.08, 0.08), Color(0.32, 0.46, 0.56)],
		[Vector3(14.5, 2.15, 7.5), Vector3(0.08, 0.08, 2.15), Color(0.32, 0.46, 0.56)],
		[Vector3(16.5, 2.15, 7.5), Vector3(0.08, 0.08, 2.15), Color(0.32, 0.46, 0.56)],
		[Vector3(15.5, 2.15, 7.17), Vector3(2.0, 0.06, 0.06), Color(0.8, 0.45, 0.25)],
		[Vector3(15.5, 2.15, 7.83), Vector3(2.0, 0.06, 0.06), Color(0.8, 0.45, 0.25)],
		# seesaw handles
		[Vector3(14.15, 1.25, 13.2), Vector3(0.05, 0.35, 0.05), Color(0.85, 0.3, 0.2)],
		[Vector3(16.25, 1.25, 13.2), Vector3(0.05, 0.35, 0.05), Color(0.85, 0.3, 0.2)],
		# gate: caps, beam and noticeboard
		[Vector3(-3.2, 2.86, 27.5), Vector3(0.95, 0.12, 0.95), Color(0.62, 0.45, 0.32)],
		[Vector3(3.2, 2.86, 27.5), Vector3(0.95, 0.12, 0.95), Color(0.62, 0.45, 0.32)],
		[Vector3(0, 3.12, 27.5), Vector3(7.4, 0.34, 0.34), Color(0.38, 0.27, 0.16)],
		[Vector3(5.2, 1.7, 22.2), Vector3(0.1, 1.2, 2.2), Color(0.46, 0.32, 0.2)],
		[Vector3(5.2, 0.55, 21.65), Vector3(0.12, 1.1, 0.12), Color(0.38, 0.27, 0.16)],
		[Vector3(5.2, 0.55, 22.75), Vector3(0.12, 1.1, 0.12), Color(0.38, 0.27, 0.16)],
		# garden arch top (the climbing leaves are bushes, below)
		[Vector3(-22, 2.3, 7.8), Vector3(2.4, 0.18, 0.26), Color(0.38, 0.27, 0.16)],
		# garden hedge caps
		[Vector3(-25.5, 1.02, 7.8), Vector3(5.0, 0.06, 0.4), Color(0.27, 0.52, 0.25)],
		[Vector3(-18.5, 1.02, 7.8), Vector3(5.0, 0.06, 0.4), Color(0.27, 0.52, 0.25)],
		[Vector3(-16.2, 1.02, 11.0), Vector3(0.4, 0.06, 6.0), Color(0.27, 0.52, 0.25)],
		[Vector3(-16.2, 1.02, 23.0), Vector3(0.4, 0.06, 10.0), Color(0.27, 0.52, 0.25)],
		[Vector3(-19.5, 0.92, -6.2), Vector3(9.0, 0.06, 0.4), Color(0.27, 0.52, 0.25)],
		[Vector3(-7.6, 0.92, -6.2), Vector3(6.8, 0.06, 0.4), Color(0.27, 0.52, 0.25)],
		[Vector3(-24.3, 0.92, -16.0), Vector3(0.4, 0.06, 6.0), Color(0.27, 0.52, 0.25)],
		# basketball backboard and rim
		[Vector3(24.2, 3.0, 19.05), Vector3(1.9, 1.25, 0.08), Color(0.92, 0.92, 0.9)],
		[Vector3(24.2, 3.0, 19.0), Vector3(0.7, 0.55, 0.02), Color(0.85, 0.25, 0.2)],
		[Vector3(24.2, 2.85, 18.35), Vector3(0.9, 0.06, 0.06), Color(0.95, 0.5, 0.15)],
		[Vector3(23.75, 2.85, 18.7), Vector3(0.06, 0.06, 0.75), Color(0.95, 0.5, 0.15)],
		[Vector3(24.65, 2.85, 18.7), Vector3(0.06, 0.06, 0.75), Color(0.95, 0.5, 0.15)],
		[Vector3(23.8, 2.55, 18.4), Vector3(0.02, 0.55, 0.02), Color(0.9, 0.9, 0.85)],
		[Vector3(24.6, 2.55, 18.4), Vector3(0.02, 0.55, 0.02), Color(0.9, 0.9, 0.85)],
		[Vector3(23.8, 2.55, 19.0), Vector3(0.02, 0.55, 0.02), Color(0.9, 0.9, 0.85)],
		[Vector3(24.6, 2.55, 19.0), Vector3(0.02, 0.55, 0.02), Color(0.9, 0.9, 0.85)],
		# pond stones and reeds
		[Vector3(16.2, 0.05, 27.3), Vector3(0.8, 0.1, 0.5), Color(0.6, 0.61, 0.57)],
		[Vector3(25.6, 0.05, 22.3), Vector3(0.9, 0.1, 0.5), Color(0.6, 0.61, 0.57)],
		[Vector3(22.3, 0.05, 22.2), Vector3(1.2, 0.1, 0.4), Color(0.6, 0.61, 0.57)],
		[Vector3(18.2, 0.05, 22.2), Vector3(1.0, 0.1, 0.4), Color(0.6, 0.61, 0.57)],
		[Vector3(16.6, 0.6, 22.4), Vector3(0.06, 1.2, 0.06), Color(0.28, 0.5, 0.24)],
		[Vector3(16.9, 0.5, 22.2), Vector3(0.06, 1.0, 0.06), Color(0.32, 0.55, 0.26)],
		[Vector3(25.5, 0.55, 27.5), Vector3(0.06, 1.1, 0.06), Color(0.28, 0.5, 0.24)],
		[Vector3(25.2, 0.45, 27.7), Vector3(0.06, 0.9, 0.06), Color(0.32, 0.55, 0.26)],
		[Vector3(17.2, 0.5, 27.4), Vector3(0.06, 1.0, 0.06), Color(0.3, 0.52, 0.25)],
	]
	var windows := [
		[Vector3(15.5, 2.02, -15.77), Vector3(1.8, 0.45, 0.06), 0.0],
		[Vector3(20.5, 2.02, -15.77), Vector3(1.8, 0.45, 0.06), 0.0],
		[Vector3(22.22, 2.02, -19.0), Vector3(2.2, 0.45, 0.06), 90.0],
		[Vector3(13.78, 2.02, -19.0), Vector3(2.2, 0.45, 0.06), 270.0],
		[Vector3(29.14, 1.6, -26.2), Vector3(1.1, 0.5, 0.06), 90.0],
	]
	var signs := [
		[Vector3(18, 2.52, -15.66), 0.0, "TOILETS", 2.4, Color(0.1, 0.3, 0.3)],
		[Vector3(13.72, 1.75, -17.05), 270.0, "TOILETS", 1.5, Color(0.1, 0.3, 0.3)],
		[Vector3(7.5, 2.35, 2.42), 180.0, "PLAYGROUND", 3.0, Color(0.3, 0.18, 0.1)],
		[Vector3(-8, 2.35, -6.85), 0.0, "PICNIC AREA", 2.8, Color(0.27, 0.18, 0.1)],
		[Vector3(-18.5, 2.35, 7.55), 180.0, "GARDEN", 2.2, Color(0.16, 0.3, 0.16)],
		[Vector3(17.8, 2.35, 2.35), 180.0, "SPORTS COURT", 2.8, Color(0.15, 0.2, 0.3)],
		[Vector3(14.9, 2.35, 21.9), 270.0, "DUCK POND", 2.4, Color(0.12, 0.24, 0.3)],
		[Vector3(25.0, 2.52, -14.41), 0.0, "MAINTENANCE", 2.2, Color(0.3, 0.22, 0.1)],
		[Vector3(0, 3.48, 27.45), 180.0, "WELCOME TO STILLWATER PARK", 3.8, Color(0.22, 0.3, 0.16)],
		[Vector3(5.12, 2.0, 22.2), 270.0, "PARK MAP", 1.6, Color(0.12, 0.2, 0.12)],
		[Vector3(-5.18, 2.2, -17), 90.0, "SNACKS", 1.8, Color(0.42, 0.2, 0.12)],
	]
	var lights := [
		[Vector3(-4.0, 2.85, 22.6), warm, 9.0],
		[Vector3(12.8, 2.85, 15.2), warm, 10.0],
		[Vector3(-14.8, 2.85, -10.8), warm, 10.0],
		[Vector3(-18.0, 2.85, 9.2), warm, 8.0],
		[Vector3(19.2, 2.85, 2.7), white_light, 10.0],
		[Vector3(15.2, 2.85, 26.8), warm, 8.0],
		[Vector3(-8.0, 2.85, -22.5), warm, 8.0],
		[Vector3(26.8, 2.85, -16.5), amber, 7.0],
		[Vector3(16.6, 2.85, 3.4), warm, 9.0],
		[Vector3(-22.0, 2.85, 26.0), warm, 8.0],
	]
	# --- Second quality pass: materials, paving and dressing -------------------------------
	# Explicit surface kinds so hedges read as foliage, the toilet shell as plaster,
	# garden beds as timber/soil, and the park stone as concrete.
	for b: Dictionary in blocks:
		var bc: Color = b["color"]
		if bc.g > bc.r + 0.08 and bc.g > bc.b + 0.08:
			b["mat"] = "grass"
		elif bc == restroom:
			b["mat"] = "plaster"
		elif bc == soil:
			b["mat"] = "dirt"
		elif bc == stone:
			b["mat"] = "concrete"
		elif bc == wood:
			b["mat"] = "wood"

	var dress: Array = []       # extra non-colliding accent panels
	var solid_extra: Array = [] # extra solid boxes (fence posts, deck edges, gate leaves)
	var ceiling: Array = []     # flush ceiling lamp fixtures
	var shelf: Array = []       # non-interactive look-alike props (out of reach)
	var rail_extra: Array = []  # extra waist-high railings
	var ramps: Array = [
		{"pos": Vector3(12, 1.1, 8.2), "size": Vector3(1.1, 0.15, 4.6),
			"rot": Vector3(27.6, 0, 0), "color": Color(0.25, 0.55, 0.75)},
		{"pos": Vector3(15.2, 0.85, 13.2), "size": Vector3(3.2, 0.1, 0.32),
			"rot": Vector3(0, 0, 12), "color": Color(0.85, 0.35, 0.22)},
	]
	var tints: Array = [
		[Rect2(-2.5, -30, 5, 60), path_grey, "concrete"], # main path
		[Rect2(-30, -2, 27.5, 4), path_grey, "concrete"], # west cross path
		[Rect2(2.5, -2, 27.5, 4), path_grey, "concrete"], # east cross path
		[Rect2(2.5, 24, 13.5, 2.5), path_grey, "concrete"], # spur to the duck pond
		[Rect2(2.5, 2.5, 15.5, 13.5), Color(0.45, 0.38, 0.28), "dirt"], # playground woodchips
		[Rect2(-24, -20, 20, 14), Color(0.3, 0.48, 0.25)], # picnic lawn
		[Rect2(-28, 8, 12, 20), Color(0.26, 0.45, 0.24)], # garden beds
		[Rect2(19.6, 2, 9.2, 16), asphalt, "asphalt"], # sports court
		[Rect2(22.5, -28.5, 7, 14), Color(0.58, 0.58, 0.54), "concrete"], # maintenance yard
	]
	var extra_tints: Array = [
		[Rect2(2.5, -18.5, 10.7, 4.3), path_grey, 0.011, 0.02, "concrete"], # path to the toilets
		[Rect2(13.2, -16.0, 9.6, 2.0), path_grey, 0.011, 0.02, "concrete"], # toilet forecourt
		[Rect2(23.4, -14.6, 2.4, 12.6), path_grey, 0.011, 0.02, "concrete"], # path to the yard gate
		[Rect2(-9.0, -5.4, 6.5, 1.8), path_grey, 0.011, 0.02, "concrete"], # picnic lawn approach
		[Rect2(-23.5, 2.0, 2.6, 5.8), path_grey, 0.011, 0.02, "concrete"], # garden gate path
		[Rect2(18.0, 2.0, 1.6, 2.0), path_grey, 0.011, 0.02, "concrete"], # court approach
		[Rect2(-7.0, 22.4, 14.0, 7.6), Color(0.6, 0.58, 0.52), 0.023, 0.012, "concrete"], # entrance plaza
		[Rect2(-23.5, -20.5, 7.0, 7.0), Color(0.58, 0.56, 0.5), 0.022, 0.012, "concrete"], # gazebo patio
		[Rect2(-11.0, -14.5, 4.0, 4.0), Color(0.54, 0.54, 0.5), 0.022, 0.012, "concrete"], # BBQ pad
		[Rect2(3.8, 10.5, 6.4, 3.0), Color(0.33, 0.3, 0.27), 0.023, 0.012, "dirt"], # rubber under swings
		[Rect2(10.5, 4.4, 2.6, 2.8), Color(0.33, 0.3, 0.27), 0.023, 0.012, "dirt"], # rubber under slide
		[Rect2(26.5, -28.0, 2.4, 3.6), Color(0.55, 0.55, 0.52), 0.011, 0.02, "concrete"], # shed floor
	]
	tints.append_array(extra_tints)
	# Solid underlays for the chequered floors: the 1 cm tile gaps must not show grass.
	tints.append([Rect2(14.2, -21.8, 7.6, 5.6), Color(0.52, 0.64, 0.7), 0.004, 0.012, "tile"])
	tints.append([Rect2(-8.05, -18.85, 2.3, 3.6), Color(0.55, 0.58, 0.56), 0.004, 0.012, "tile"])
	var checker: Array = [
		[Rect2(14.2, -21.8, 7.6, 5.6), 1.0, Color(0.76, 0.78, 0.76), Color(0.64, 0.7, 0.74)],
		[Rect2(-8.05, -18.85, 2.3, 3.6), 0.5, Color(0.82, 0.8, 0.72), Color(0.62, 0.64, 0.6)], # kiosk
	]
	# --- Toilet block: real ceiling and roof plant, tiled dado and stall detail
	dress.append([Vector3(18, 2.50, -19), Vector3(7.6, 0.06, 5.6), Color(0.94, 0.93, 0.88), "plaster"])
	dress.append([Vector3(18, 2.80, -19), Vector3(8.3, 0.08, 6.1), Color(0.56, 0.57, 0.54), "concrete"])
	dress.append([Vector3(15.2, 2.99, -18.2), Vector3(1.5, 0.36, 1.0), Color(0.55, 0.57, 0.59), "metal"])
	dress.append([Vector3(20.2, 2.95, -20.7), Vector3(0.35, 0.5, 0.35), Color(0.4, 0.42, 0.44), "metal"])
	dress.append([Vector3(15.6, 2.92, -20.9), Vector3(0.28, 0.42, 0.28), Color(0.4, 0.42, 0.44), "metal"])
	dress.append([Vector3(17.08, 1.15, -16.05), Vector3(0.22, 2.3, 0.5), Color(0.24, 0.36, 0.4), "painted_metal"])
	dress.append([Vector3(18.92, 1.15, -16.05), Vector3(0.22, 2.3, 0.5), Color(0.24, 0.36, 0.4), "painted_metal"])
	dress.append([Vector3(18, 2.34, -16.05), Vector3(2.1, 0.2, 0.5), Color(0.24, 0.36, 0.4), "painted_metal"])
	dress.append([Vector3(18, 0.035, -15.95), Vector3(2.0, 0.07, 0.35), Color(0.36, 0.36, 0.34), "concrete"])
	for sy: float in [1.16]:
		for wx3: float in [15.55, 20.45]: # either side of the door (the rail ran across it at waist height)
			dress.append([Vector3(wx3, sy, -16.21), Vector3(2.5, 0.06, 0.06), Color(0.34, 0.46, 0.5), "tile"])
		dress.append([Vector3(18, sy, -21.79), Vector3(7.2, 0.06, 0.06), Color(0.34, 0.46, 0.5), "tile"])
		dress.append([Vector3(14.21, sy, -19), Vector3(0.06, 0.06, 5.4), Color(0.34, 0.46, 0.5), "tile"])
		dress.append([Vector3(21.79, sy, -19), Vector3(0.06, 0.06, 5.4), Color(0.34, 0.46, 0.5), "tile"])
	for sx: float in [15.55, 18.0, 20.45]:
		dress.append([Vector3(sx, 1.72, -21.85), Vector3(0.5, 0.06, 0.18), Color(0.78, 0.78, 0.74), "painted_metal"])
		dress.append([Vector3(sx, 0.74, -21.88), Vector3(0.16, 0.3, 0.1), Color(0.9, 0.9, 0.86), "painted_metal"])
	dress.append([Vector3(20.9, 1.45, -21.8), Vector3(0.6, 0.4, 0.2), Color(0.88, 0.88, 0.84), "painted_metal"])
	dress.append([Vector3(17.2, 1.35, -21.78), Vector3(0.5, 0.6, 0.05), Color(0.72, 0.82, 0.86), "glass"])
	dress.append([Vector3(18.0, 0.02, -18.6), Vector3(0.2, 0.02, 0.2), Color(0.32, 0.34, 0.34), "metal"])
	dress.append([Vector3(22.06, 1.45, -16.25), Vector3(0.14, 2.5, 0.14), Color(0.32, 0.34, 0.34), "metal"])
	dress.append([Vector3(13.94, 1.45, -16.25), Vector3(0.14, 2.5, 0.14), Color(0.32, 0.34, 0.34), "metal"])
	# Rebuild the toilet front wall with real window openings: the glass now shows the park
	# instead of a painted panel. Each wing gets a 1.8 x 0.45 m hole at 1.8-2.25 m.
	for wx2: float in [15.5, 20.5]:
		solid_extra.append([Vector3(wx2, 0.9, -16), Vector3(3.0, 1.8, 0.4), restroom, "plaster"])
		solid_extra.append([Vector3(wx2, 2.425, -16), Vector3(3.0, 0.35, 0.4), restroom, "plaster"])
		solid_extra.append([Vector3(wx2 - 1.2, 2.025, -16), Vector3(0.6, 0.45, 0.4), restroom, "plaster"])
		solid_extra.append([Vector3(wx2 + 1.2, 2.025, -16), Vector3(0.6, 0.45, 0.4), restroom, "plaster"])
	dress.append([Vector3(15.5, 1.35, -15.66), Vector3(1.9, 0.28, 0.28), Color(0.44, 0.3, 0.18), "wood"])
	dress.append([Vector3(20.5, 1.35, -15.66), Vector3(1.9, 0.28, 0.28), Color(0.44, 0.3, 0.18), "wood"])
	bush_defs.append([Vector3(15.5, 1.48, -15.66), 0.2])
	bush_defs.append([Vector3(20.5, 1.48, -15.66), 0.2])
	# Crown moulding and a skirting board inside the toilet block.
	for ty: float in [0.1, 2.44]:
		var tw := 0.04 if ty < 1.0 else 0.06
		for wx3: float in [15.5, 20.5]:
			dress.append([Vector3(wx3, ty, -16.22), Vector3(2.6, 0.2 if ty < 1.0 else 0.08, tw), Color(0.34, 0.46, 0.5), "painted_metal"])
		dress.append([Vector3(18, ty, -21.78), Vector3(7.4, 0.2 if ty < 1.0 else 0.08, tw), Color(0.34, 0.46, 0.5), "painted_metal"])
		dress.append([Vector3(14.22, ty, -19), Vector3(tw, 0.2 if ty < 1.0 else 0.08, 5.4), Color(0.34, 0.46, 0.5), "painted_metal"])
		dress.append([Vector3(21.78, ty, -19), Vector3(tw, 0.2 if ty < 1.0 else 0.08, 5.4), Color(0.34, 0.46, 0.5), "painted_metal"])

	# --- Snack kiosk: ceiling, counter joinery, shelves and a glazed display
	platforms.append({"r": Vector4(-7.1, -15, 1.2, 0.3), "y": 2.28, "t": 0.22, "color": Color(0.56, 0.42, 0.28), "mat": "wood"}) # door head
	blockers.append([Vector2(-7.1, -15.9), 0.9]) # keep the staff door clear inside
	dress.append([Vector3(-6.82, 2.30, -17), Vector3(2.4, 0.06, 3.7), Color(0.93, 0.9, 0.8), "plaster"])
	dress.append([Vector3(-5.62, 1.09, -17), Vector3(0.55, 0.08, 4.2), Color(0.63, 0.47, 0.3), "wood"])
	dress.append([Vector3(-5.64, 0.56, -17), Vector3(0.06, 1.02, 3.9), Color(0.5, 0.36, 0.23), "wood"])
	# wall shelves deep enough for the stock, with headroom for a can stack (1.21.0)
	for sy: float in [0.95, 1.62]:
		dress.append([Vector3(-7.8, sy, -17.2), Vector3(0.5, 0.06, 2.8), Color(0.4, 0.28, 0.16), "wood"])
	for uz: float in [-18.57, -15.83]:
		dress.append([Vector3(-7.6, 0.825, uz), Vector3(0.06, 1.65, 0.06), Color(0.4, 0.28, 0.16), "wood"])
	dress.append([Vector3(-5.58, 1.44, -16.4), Vector3(0.42, 0.05, 1.1), Color(0.78, 0.84, 0.86), "glass"])
	dress.append([Vector3(-5.58, 1.2, -16.4), Vector3(0.42, 0.45, 0.05), Color(0.78, 0.84, 0.86), "glass"])
	dress.append([Vector3(-5.38, 1.17, -18.8), Vector3(0.1, 2.3, 0.1), Color(0.38, 0.28, 0.18), "wood"])
	dress.append([Vector3(-5.38, 1.17, -15.2), Vector3(0.1, 2.3, 0.1), Color(0.38, 0.28, 0.18), "wood"])
	dress.append([Vector3(-5.38, 2.3, -17), Vector3(0.1, 0.1, 3.7), Color(0.38, 0.28, 0.18), "wood"])
	for i in 7:
		shelf.append([32 if i % 3 != 0 else 33, Vector3(-7.78, 0.98 if i < 4 else 1.65, -18.22 + float(i % 4) * 0.7), 90])
	ceiling.append([Vector3(-6.82, 2.28, -17), warm, 4.2, 0.85])
	shelf.append([53, Vector3(-7.78, 1.65, -16.12), 90])

	# --- Gazebo: raised timber deck, railings, ceiling planks and flower boxes
	platforms.append({"r": Vector4(-20, -17, 5.4, 5.4), "y": 0.14, "t": 0.28,
		"color": Color(0.45, 0.31, 0.19), "mat": "wood_floor"})
	blockers.append([Vector2(-20, -17), 2.9])
	rail_extra.append([Vector3(-22.5, 0.28, -19.5), Vector3(-17.5, 0.28, -19.5), Color(0.45, 0.3, 0.18)])
	rail_extra.append([Vector3(-22.5, 0.28, -19.5), Vector3(-22.5, 0.28, -14.5), Color(0.45, 0.3, 0.18)])
	rail_extra.append([Vector3(-17.5, 0.28, -19.5), Vector3(-17.5, 0.28, -14.5), Color(0.45, 0.3, 0.18)])
	dress.append([Vector3(-20, 2.70, -17), Vector3(5.2, 0.04, 5.2), Color(0.63, 0.47, 0.29), "wood_floor"])
	dress.append([Vector3(-20, 2.58, -19.55), Vector3(5.2, 0.12, 0.12), Color(0.35, 0.24, 0.14), "wood"])
	dress.append([Vector3(-20, 2.58, -14.45), Vector3(5.2, 0.12, 0.12), Color(0.35, 0.24, 0.14), "wood"])
	dress.append([Vector3(-22.55, 2.58, -17), Vector3(0.12, 0.12, 5.0), Color(0.35, 0.24, 0.14), "wood"])
	dress.append([Vector3(-17.45, 2.58, -17), Vector3(0.12, 0.12, 5.0), Color(0.35, 0.24, 0.14), "wood"])
	dress.append([Vector3(-20, 3.42, -17), Vector3(0.16, 0.5, 0.16), Color(0.4, 0.28, 0.16), "wood"]) # finial
	dress.append([Vector3(-20, 1.44, -19.45), Vector3(4.6, 0.22, 0.25), Color(0.42, 0.3, 0.18), "wood"])
	bush_defs.append([Vector3(-21.7, 1.5, -19.45), 0.26])
	bush_defs.append([Vector3(-20.0, 1.5, -19.45), 0.26])
	bush_defs.append([Vector3(-18.3, 1.5, -19.45), 0.26])
	dress.append([Vector3(-22.45, 1.42, -17.0), Vector3(0.25, 0.22, 3.6), Color(0.42, 0.3, 0.18), "wood"])
	bush_defs.append([Vector3(-22.45, 1.48, -18.1), 0.24])
	bush_defs.append([Vector3(-22.45, 1.48, -16.2), 0.24])

	# --- Tool shed: lined ceiling, timber cladding, workbench and tool wall
	dress.append([Vector3(27.7, 2.16, -26.35), Vector3(2.4, 0.02, 3.2), Color(0.8, 0.75, 0.64), "plaster"])
	dress.append([Vector3(27.7, 2.33, -26.2), Vector3(3.1, 0.08, 4.0), Color(0.36, 0.36, 0.34), "metal"])
	dress.append([Vector3(28.88, 1.05, -26.2), Vector3(0.06, 2.0, 3.6), Color(0.52, 0.4, 0.25), "wood"])
	dress.append([Vector3(26.52, 1.05, -26.2), Vector3(0.06, 2.0, 3.6), Color(0.52, 0.4, 0.25), "wood"])
	dress.append([Vector3(27.7, 1.05, -28.0), Vector3(2.3, 2.0, 0.06), Color(0.47, 0.35, 0.22), "wood"])
	dress.append([Vector3(28.64, 1.55, -26.1), Vector3(0.44, 0.06, 2.0), Color(0.4, 0.28, 0.16), "wood"])
	shelf.append([50, Vector3(28.64, 1.58, -26.7), 90])
	shelf.append([13, Vector3(28.64, 1.58, -26.1), 20])
	shelf.append([59, Vector3(28.64, 1.58, -25.55), 90])
	dress.append([Vector3(26.95, 1.4, -27.95), Vector3(0.22, 0.18, 0.06), Color(0.62, 0.24, 0.18), "metal"])
	dress.append([Vector3(27.35, 1.4, -27.95), Vector3(0.22, 0.18, 0.06), Color(0.3, 0.45, 0.6), "metal"])
	dress.append([Vector3(27.75, 1.4, -27.95), Vector3(0.22, 0.18, 0.06), Color(0.75, 0.6, 0.2), "metal"])
	ceiling.append([Vector3(27.7, 2.14, -26.2), amber, 3.6, 0.7])
	# --- Playground equipment: slide tower deck/roof, ladder, rails and murals
	platforms.append({"r": Vector4(12, 6, 2.5, 2.5), "y": 2.27, "t": 0.14,
		"color": Color(0.74, 0.56, 0.32), "mat": "wood_floor"})
	for px: float in [10.85, 13.15]:
		for pz: float in [4.85, 7.15]:
			solid_extra.append([Vector3(px, 2.72, pz), Vector3(0.12, 0.9, 0.12), Color(0.3, 0.52, 0.68), "painted_metal"])
	platforms.append({"r": Vector4(12, 6, 2.9, 2.9), "y": 3.24, "t": 0.16,
		"color": Color(0.26, 0.48, 0.66), "mat": "painted_metal"})
	dress.append([Vector3(12, 3.4, 6), Vector3(1.8, 0.14, 1.8), Color(0.34, 0.58, 0.76), "painted_metal"])
	rail_extra.append([Vector3(10.9, 2.34, 4.9), Vector3(13.1, 2.34, 4.9), Color(0.3, 0.52, 0.68)])
	rail_extra.append([Vector3(10.9, 2.34, 4.9), Vector3(10.9, 2.34, 7.1), Color(0.3, 0.52, 0.68)])
	rail_extra.append([Vector3(13.1, 2.34, 4.9), Vector3(13.1, 2.34, 7.1), Color(0.3, 0.52, 0.68)])
	for i in 6:
		dress.append([Vector3(12, 0.32 + float(i) * 0.32, 4.86), Vector3(0.62, 0.05, 0.08), Color(0.62, 0.66, 0.68), "metal"])
	dress.append([Vector3(11.72, 1.15, 4.87), Vector3(0.06, 1.8, 0.06), Color(0.3, 0.33, 0.34), "metal"])
	dress.append([Vector3(12.28, 1.15, 4.87), Vector3(0.06, 1.8, 0.06), Color(0.3, 0.33, 0.34), "metal"])
	dress.append([Vector3(13.12, 1.25, 6), Vector3(0.04, 0.9, 1.4), Color(0.9, 0.42, 0.28), "painted"])
	dress.append([Vector3(10.88, 1.25, 6), Vector3(0.04, 0.9, 1.4), Color(0.95, 0.76, 0.3), "painted"])
	dress.append([Vector3(13.12, 1.8, 6), Vector3(0.04, 0.12, 1.6), Color(0.96, 0.9, 0.72), "painted"])
	dress.append([Vector3(10.88, 1.8, 6), Vector3(0.04, 0.12, 1.6), Color(0.96, 0.9, 0.72), "painted"])
	# three swings: a flat 0.5 m seat on two chains each (were two park benches in the air)
	for sx: float in [5.7, 7.0, 8.3]:
		dress.append([Vector3(sx, 0.56, 12), Vector3(0.5, 0.05, 0.24), Color(0.16, 0.17, 0.2), "painted"])
		for side: float in [-0.23, 0.23]:
			dress.append([Vector3(sx + side, 1.79, 12), Vector3(0.03, 2.44, 0.03), Color(0.5, 0.52, 0.54), "metal"])
	# swing A-frame legs and the seesaw base plate
	ramps.append({"pos": Vector3(4.8, 1.45, 11.6), "size": Vector3(0.1, 3.0, 0.1),
		"rot": Vector3(15, 0, 0), "color": metal, "mat": "metal"})
	ramps.append({"pos": Vector3(4.8, 1.45, 12.4), "size": Vector3(0.1, 3.0, 0.1),
		"rot": Vector3(-15, 0, 0), "color": metal, "mat": "metal"})
	ramps.append({"pos": Vector3(9.2, 1.45, 11.6), "size": Vector3(0.1, 3.0, 0.1),
		"rot": Vector3(15, 0, 0), "color": metal, "mat": "metal"})
	ramps.append({"pos": Vector3(9.2, 1.45, 12.4), "size": Vector3(0.1, 3.0, 0.1),
		"rot": Vector3(-15, 0, 0), "color": metal, "mat": "metal"})
	blockers.append([Vector2(4.8, 11.7), 0.3])
	blockers.append([Vector2(4.8, 12.3), 0.3])
	blockers.append([Vector2(9.2, 11.7), 0.3])
	blockers.append([Vector2(9.2, 12.3), 0.3])
	dress.append([Vector3(15.2, 0.09, 13.2), Vector3(1.2, 0.12, 0.9), Color(0.4, 0.42, 0.44), "metal"])
	# sandbox corner caps
	for sx: float in [3.05, 6.95]:
		for sz: float in [3.85, 7.75]:
			dress.append([Vector3(sx, 0.36, sz), Vector3(0.3, 0.12, 0.3), Color(0.48, 0.34, 0.2), "wood"])
	# climbing frame caps
	for px: float in [14.5, 16.5]:
		for pz: float in [6.5, 8.5]:
			dress.append([Vector3(px, 2.26, pz), Vector3(0.22, 0.1, 0.22), Color(0.86, 0.62, 0.22), "painted_metal"])

	# --- Sports court: chain fence, floodlights, scoreboard and sideline benches
	var fence_col := Color(0.34, 0.37, 0.4)
	for i in 7:
		solid_extra.append([Vector3(28.72, 1.0, 2.5 + float(i) * 2.5), Vector3(0.12, 2.0, 0.12), fence_col, "painted_metal"])
	solid_extra.append([Vector3(28.72, 1.9, 10.1), Vector3(0.1, 0.1, 15.2), fence_col, "metal"])
	solid_extra.append([Vector3(28.72, 1.15, 10.1), Vector3(0.08, 0.08, 15.2), fence_col, "metal"])
	for i in 5:
		solid_extra.append([Vector3(19.75 + float(i) * 2.2, 1.0, 17.8), Vector3(0.12, 2.0, 0.12), fence_col, "painted_metal"])
	solid_extra.append([Vector3(24.2, 1.9, 17.8), Vector3(9.1, 0.1, 0.1), fence_col, "metal"])
	solid_extra.append([Vector3(24.2, 1.15, 17.8), Vector3(9.1, 0.08, 0.08), fence_col, "metal"])
	for fx: float in [19.3, 28.4]:
		solid_extra.append([Vector3(fx, 2.0, 17.4), Vector3(0.14, 4.0, 0.14), Color(0.3, 0.32, 0.34), "metal"])
		dress.append([Vector3(fx, 4.05, 17.4), Vector3(0.5, 0.3, 0.7), Color(0.92, 0.92, 0.84), "painted_metal"])
		dress.append([Vector3(fx, 4.23, 17.4), Vector3(0.3, 0.08, 0.5), Color(0.7, 0.74, 0.7), "glass"])
	dress.append([Vector3(19.55, 2.45, 9.0), Vector3(0.12, 1.3, 2.4), Color(0.2, 0.25, 0.32), "painted_metal"])
	dress.append([Vector3(19.62, 2.45, 9.0), Vector3(0.04, 1.1, 2.2), Color(0.18, 0.28, 0.36), "glass"])
	dress.append([Vector3(19.55, 0.9, 9.0), Vector3(0.1, 1.8, 0.1), Color(0.34, 0.36, 0.38), "metal"])
	dress.append([Vector3(19.60, 0.72, 6.0), Vector3(0.1, 1.44, 0.1), Color(0.34, 0.36, 0.38), "metal"])
	dress.append([Vector3(26.4, 0.7, 27.65), Vector3(0.1, 1.4, 0.1), Color(0.36, 0.3, 0.2), "wood"])
	for bx: float in [21.6, 26.8]:
		blockers.append([Vector2(bx, 19.2), 1.0])
		dress.append([Vector3(bx, 0.45, 19.2), Vector3(1.8, 0.09, 0.42), Color(0.5, 0.36, 0.22), "wood"])
		dress.append([Vector3(bx, 0.82, 19.38), Vector3(1.8, 0.45, 0.08), Color(0.5, 0.36, 0.22), "wood"])
		dress.append([Vector3(bx - 0.7, 0.22, 19.2), Vector3(0.08, 0.45, 0.36), Color(0.3, 0.3, 0.3), "metal"])
		dress.append([Vector3(bx + 0.7, 0.22, 19.2), Vector3(0.08, 0.45, 0.36), Color(0.3, 0.3, 0.3), "metal"])
		for side: float in [-0.7, 0.7]:
			dress.append([Vector3(bx + side, 0.5, 19.44), Vector3(0.06, 1.0, 0.05), Color(0.3, 0.3, 0.3), "metal"])

	# --- Duck pond: stone rim, inner water, lily pads, reeds and a timber jetty
	dress.append([Vector3(21, 0.075, 21.9), Vector3(10.8, 0.15, 0.45), Color(0.47, 0.48, 0.44), "concrete"])
	dress.append([Vector3(21, 0.075, 28.1), Vector3(10.8, 0.15, 0.45), Color(0.47, 0.48, 0.44), "concrete"])
	dress.append([Vector3(15.8, 0.075, 25), Vector3(0.45, 0.15, 6.8), Color(0.47, 0.48, 0.44), "concrete"])
	dress.append([Vector3(26.2, 0.075, 25), Vector3(0.45, 0.15, 6.8), Color(0.47, 0.48, 0.44), "concrete"])
	for c: Vector2 in [Vector2(15.9, 22.1), Vector2(26.1, 22.1), Vector2(15.9, 27.9), Vector2(26.1, 27.9)]:
		dress.append([Vector3(c.x, 0.07, c.y), Vector3(0.55, 0.14, 0.55), Color(0.5, 0.51, 0.47), "concrete"])
	tints.append([Rect2(16, 22, 10, 6), Color(0.2, 0.38, 0.48), 0.024, 0.012, "water"]) # MapLife draws the water over it
	for reed: Vector3 in [Vector3(16.3, 0.6, 22.4), Vector3(16.5, 0.5, 27.6), Vector3(25.7, 0.55, 22.4),
			Vector3(25.6, 0.65, 27.5), Vector3(22.5, 0.5, 22.3), Vector3(19.0, 0.45, 27.7),
			Vector3(18.0, 0.6, 22.4), Vector3(24.2, 0.5, 27.6)]:
		# a clump of five stems, two with brown heads (was one green stick)
		for k in 5:
			var off := Vector3([0.0, 0.13, -0.11, 0.06, -0.15][k], 0, [0.0, 0.08, 0.1, -0.12, -0.07][k])
			var rh: float = reed.y * 2.0 * [1.0, 0.82, 0.9, 0.7, 0.75][k]
			dress.append([Vector3(reed.x, rh * 0.5, reed.z) + off, Vector3(0.025, rh, 0.025), Color(0.28, 0.5, 0.24).lightened(0.04 * float(k)), "grass"])
			if k < 2:
				dress.append([Vector3(reed.x, rh - 0.1, reed.z) + off, Vector3(0.05, 0.2, 0.05), Color(0.36, 0.22, 0.12), "wood"])
	# life ring on a post at the east bank, facing the water
	solid_extra.append([Vector3(27.3, 0.8, 22.4), Vector3(0.1, 1.6, 0.1), Color(0.4, 0.28, 0.16), "wood"])
	dress.append([Vector3(27.23, 1.25, 22.4), Vector3(0.04, 0.84, 0.84), Color(0.93, 0.92, 0.88), "painted"])
	for k in 8:
		var ang := TAU * float(k) / 8.0
		dress.append([Vector3(27.18, 1.25 + sin(ang) * 0.27, 22.4 + cos(ang) * 0.27), Vector3(0.09, 0.2, 0.2),
			Color(0.9, 0.36, 0.14) if k % 2 == 0 else Color(0.96, 0.95, 0.92), "painted"])
	solid_extra.append([Vector3(21.4, 0.16, 23.0), Vector3(1.4, 0.16, 2.4), Color(0.48, 0.34, 0.2), "wood_floor"])
	for px: float in [20.75, 22.05]:
		for pz: float in [21.9, 24.1]:
			dress.append([Vector3(px, 0.18, pz), Vector3(0.12, 0.45, 0.12), Color(0.4, 0.28, 0.16), "wood"])
	blockers.append([Vector2(21.4, 23.0), 1.5])

	# Climbers on the garden arch: small leaf clumps up both posts and along the beam
	for k in 4:
		bush_defs.append([Vector3(-23.0 - 0.05 * float(k % 2), 0.9 + float(k) * 0.4, 7.8), 0.15])
		bush_defs.append([Vector3(-21.0 + 0.05 * float(k % 2), 0.75 + float(k) * 0.42, 7.8), 0.15])
	for k in 6:
		bush_defs.append([Vector3(-23.05 + float(k) * 0.42, 2.3, 7.8 + (0.04 if k % 2 == 0 else -0.04)), 0.17])
	# --- Garden: timber bed rims, soil tops, crop rows, trellis, water butt and compost
	for bx: float in [-25.5, -21.0]:
		for bz: float in [11.0, 14.0, 17.0]:
			dress.append([Vector3(bx, 0.56, bz - 0.5), Vector3(3.05, 0.12, 0.1), Color(0.4, 0.28, 0.16), "wood"])
			dress.append([Vector3(bx, 0.56, bz + 0.5), Vector3(3.05, 0.12, 0.1), Color(0.4, 0.28, 0.16), "wood"])
			dress.append([Vector3(bx - 1.5, 0.56, bz), Vector3(0.1, 0.12, 1.0), Color(0.4, 0.28, 0.16), "wood"])
			dress.append([Vector3(bx + 1.5, 0.56, bz), Vector3(0.1, 0.12, 1.0), Color(0.4, 0.28, 0.16), "wood"])
			dress.append([Vector3(bx, 0.53, bz), Vector3(2.9, 0.04, 0.9), Color(0.3, 0.22, 0.14), "dirt"])
			for i in 3:
				bush_defs.append([Vector3(bx - 0.9 + float(i) * 0.9, 0.53, bz), 0.16])
	for bx: float in [-25.5, -21.0]:
		for bz: float in [11.0, 14.0, 17.0]:
			for i in 3:
				dress.append([Vector3(bx - 0.9 + float(i) * 0.9, 0.7, bz), Vector3(0.09, 0.1, 0.09),
					[Color(0.9, 0.35, 0.25), Color(0.95, 0.78, 0.25), Color(0.9, 0.55, 0.2)][i], "painted"])
	for tz: float in [11.0, 14.0, 17.0]:
		dress.append([Vector3(-27.25, 0.9, tz), Vector3(0.06, 1.8, 0.06), Color(0.36, 0.26, 0.15), "wood"])
		dress.append([Vector3(-27.25, 1.3, tz - 0.55), Vector3(0.05, 0.05, 1.1), Color(0.36, 0.26, 0.15), "wood"])
		dress.append([Vector3(-27.25, 0.95, tz - 0.55), Vector3(0.05, 0.05, 1.1), Color(0.36, 0.26, 0.15), "wood"])
	solid_extra.append([Vector3(-27.4, 0.55, 8.32), Vector3(0.6, 1.1, 0.6), Color(0.28, 0.34, 0.3), "painted_metal"])
	dress.append([Vector3(-27.4, 1.13, 8.32), Vector3(0.2, 0.06, 0.2), Color(0.38, 0.4, 0.38), "metal"])
	for i in 4:
		dress.append([Vector3(-27.4, 0.12 + float(i) * 0.24, 24.0), Vector3(0.85, 0.06, 0.06), Color(0.4, 0.28, 0.16), "wood"])
		dress.append([Vector3(-27.4, 0.12 + float(i) * 0.24, 24.5), Vector3(0.85, 0.06, 0.06), Color(0.4, 0.28, 0.16), "wood"])
	dress.append([Vector3(-27.4, 0.5, 24.25), Vector3(0.06, 1.0, 0.85), Color(0.36, 0.26, 0.16), "wood"])
	dress.append([Vector3(-16.9, 0.9, 8.4), Vector3(0.06, 1.8, 1.8), Color(0.45, 0.32, 0.2), "wood"])
	dress.append([Vector3(-16.85, 1.2, 8.0), Vector3(0.1, 0.45, 0.12), Color(0.7, 0.25, 0.2), "metal"])
	dress.append([Vector3(-16.85, 1.2, 8.6), Vector3(0.1, 0.45, 0.12), Color(0.3, 0.45, 0.6), "metal"])
	dress.append([Vector3(-16.85, 1.35, 9.2), Vector3(0.1, 0.3, 0.28), Color(0.76, 0.6, 0.22), "metal"])

	# --- Picnic lawn: string lights, a BBQ prep table, blankets and party clutter
	for px: float in [-9.0, -3.4]:
		solid_extra.append([Vector3(px, 1.45, -7.1), Vector3(0.12, 2.9, 0.12), Color(0.4, 0.28, 0.16), "wood"])
		blockers.append([Vector2(px, -7.1), 0.3])
	dress.append([Vector3(-6.2, 2.72, -7.1), Vector3(5.6, 0.035, 0.035), Color(0.2, 0.2, 0.2), "metal"])
	for i in 7:
		dress.append([Vector3(-8.7 + float(i) * 0.82, 2.6, -7.1), Vector3(0.09, 0.12, 0.09), Color(1.0, 0.9, 0.6), "painted"])
	solid_extra.append([Vector3(-12.6, 0.72, -13.8), Vector3(2.2, 0.08, 0.8), Color(0.5, 0.36, 0.22), "wood"])
	dress.append([Vector3(-13.5, 0.34, -13.8), Vector3(0.1, 0.68, 0.7), Color(0.32, 0.3, 0.28), "metal"])
	dress.append([Vector3(-11.7, 0.34, -13.8), Vector3(0.1, 0.68, 0.7), Color(0.32, 0.3, 0.28), "metal"])
	marks.append([Rect2(-16.0, -4.9, 2.0, 1.4), Color(0.24, 0.36, 0.56)]) # blanket with a light border
	for e: Rect2 in [Rect2(-15.92, -4.82, 1.84, 0.08), Rect2(-15.92, -3.66, 1.84, 0.08)]:
		marks.append([e, Color(0.9, 0.88, 0.8)])
	dress.append([Vector3(-14.8, 0.06, -4.4), Vector3(0.3, 0.06, 0.3), Color(0.85, 0.8, 0.6), "painted"])
	dress.append([Vector3(-15.2, 0.06, -4.0), Vector3(0.28, 0.08, 0.28), Color(0.32, 0.45, 0.6), "painted"])

	# --- Maintenance yard: workbench, pegboard tools, open gate leaves and security lamp
	# the pegboard hangs inside, over the bench (it and a second bench ran out through the shed wall)
	dress.append([Vector3(27.7, 1.6, -27.955), Vector3(2.2, 0.9, 0.03), Color(0.48, 0.35, 0.22), "wood"])
	for i in 5:
		dress.append([Vector3(26.86 + float(i) * 0.42, 1.8, -27.93), Vector3(0.16, 0.3, 0.05),
			[Color(0.7, 0.25, 0.2), Color(0.3, 0.45, 0.6), Color(0.82, 0.68, 0.2), Color(0.4, 0.4, 0.38), Color(0.55, 0.3, 0.5)][i], "metal"])
	dress.append([Vector3(23.93, 0.65, -14.15), Vector3(0.07, 1.3, 1.8), Color(0.32, 0.4, 0.36), "painted_metal"])
	dress.append([Vector3(26.07, 0.65, -14.15), Vector3(0.07, 1.3, 1.8), Color(0.32, 0.4, 0.36), "painted_metal"])
	for i in 4:
		dress.append([Vector3(23.9, 0.3 + float(i) * 0.28, -13.9), Vector3(0.12, 0.05, 1.4), Color(0.5, 0.52, 0.5), "metal"])
		dress.append([Vector3(26.1, 0.3 + float(i) * 0.28, -13.9), Vector3(0.12, 0.05, 1.4), Color(0.5, 0.52, 0.5), "metal"])

	# --- Park entrance: gate finials and leaves, low walls, bike racks and notice frames
	for sx: float in [-3.2, 3.2]:
		dress.append([Vector3(sx, 3.02, 27.5), Vector3(0.25, 0.35, 0.25), Color(0.55, 0.38, 0.24), "wood"])
		dress.append([Vector3(sx, 2.3, 27.0), Vector3(0.24, 0.3, 0.24), Color(1.0, 0.88, 0.6), "painted"])
	# open gate leaves and the low walls either side: solid now (you could walk through them)
	for sx: float in [-3.1, 3.1]:
		solid_extra.append([Vector3(sx, 0.75, 25.7), Vector3(0.06, 1.4, 2.8), Color(0.28, 0.34, 0.3), "metal"])
		for i in 4:
			dress.append([Vector3(sx, 0.2 + float(i) * 0.36, 25.7), Vector3(0.12, 0.06, 2.84), Color(0.38, 0.44, 0.4), "metal"])
	for sx: float in [-6.4, 6.4]:
		solid_extra.append([Vector3(sx, 0.35, 24.85), Vector3(5.2, 0.7, 0.35), Color(0.55, 0.53, 0.47), "concrete"])
		solid_extra.append([Vector3(sx * 0.852, 0.35, 27.15), Vector3(3.3, 0.7, 0.35), Color(0.55, 0.53, 0.47), "concrete"]) # ends before the bikes
	for hx: float in [7.4, 8.4]:
		dress.append([Vector3(hx, 0.45, 23.4), Vector3(0.06, 0.9, 0.06), Color(0.54, 0.56, 0.58), "metal"])
		dress.append([Vector3(hx, 0.9, 23.4), Vector3(0.06, 0.06, 0.7), Color(0.54, 0.56, 0.58), "metal"])
	dress.append([Vector3(5.14, 1.15, 22.2), Vector3(0.04, 1.4, 2.6), Color(0.33, 0.23, 0.14), "wood"])
	# the map itself (the board was blank): lawn, paths, pond, court, playground and garden
	for mp: Array in [[0.0, 0.0, 1.9, 0.96, Color(0.45, 0.64, 0.38)], [0.0, 0.0, 0.16, 0.96, Color(0.86, 0.84, 0.76)],
			[0.0, 0.0, 1.9, 0.14, Color(0.86, 0.84, 0.76)], [0.62, -0.3, 0.42, 0.2, Color(0.3, 0.55, 0.78)],
			[0.66, 0.28, 0.4, 0.26, Color(0.32, 0.34, 0.36)], [0.27, -0.27, 0.26, 0.28, Color(0.85, 0.62, 0.3)],
			[-0.62, -0.28, 0.44, 0.26, Color(0.5, 0.36, 0.22)], [-0.55, 0.28, 0.5, 0.28, Color(0.36, 0.52, 0.3)]]:
		var mh: float = 0.02 if float(mp[2]) > 1.8 and float(mp[3]) > 0.5 else 0.03
		dress.append([Vector3(5.115 - mh * 0.5, 1.12 + float(mp[1]), 22.2 - float(mp[0])), Vector3(mh, float(mp[3]), float(mp[2])), mp[4], "painted"])
	dress.append([Vector3(5.08, 0.55, 21.2), Vector3(0.12, 1.1, 0.12), Color(0.38, 0.27, 0.16), "wood"])
	dress.append([Vector3(5.08, 0.55, 23.2), Vector3(0.12, 1.1, 0.12), Color(0.38, 0.27, 0.16), "wood"])
	for fx: float in [-6.5, -5.8, -5.1, 5.1, 5.8, 6.5]:
		bush_defs.append([Vector3(fx, 0.5, 24.2), 0.22])
		dress.append([Vector3(fx, 0.75, 24.2), Vector3(0.1, 0.1, 0.1), Color(0.9, 0.4, 0.3), "painted"])

	# --- Main paths: stone edging, gullies, bollards and a fingerpost
	for side: float in [-2.72, 2.72]:
		dress.append([Vector3(side, 0.028, -16.0), Vector3(0.12, 0.04, 28.0), Color(0.46, 0.46, 0.42), "concrete"])
		dress.append([Vector3(side, 0.028, 12.0), Vector3(0.12, 0.04, 20.0), Color(0.46, 0.46, 0.42), "concrete"])
	for gz: float in [-1.9, 2.2]:
		dress.append([Vector3(0.0, 0.034, gz), Vector3(1.1, 0.02, 0.45), Color(0.28, 0.3, 0.3), "metal"])
	for bpos: Vector2 in [Vector2(-2.9, 4.0), Vector2(2.9, 4.0), Vector2(-2.9, -4.0), Vector2(2.9, -4.0)]:
		solid_extra.append([Vector3(bpos.x, 0.45, bpos.y), Vector3(0.16, 0.9, 0.16), Color(0.34, 0.36, 0.36), "painted_metal"])
		dress.append([Vector3(bpos.x, 0.93, bpos.y), Vector3(0.24, 0.08, 0.24), Color(0.95, 0.78, 0.32), "painted_metal"])
	solid_extra.append([Vector3(10.6, 1.36, 2.15), Vector3(0.12, 2.72, 0.12), Color(0.36, 0.26, 0.16), "wood"])

	# --- Painted detail: stepping stones, court circle, oil stains and playground threshold
	for sz: float in [8.6, 9.8, 11.0, 12.2, 13.4, 14.6, 15.8, 17.0, 18.2, 19.4, 20.6]:
		marks.append([Rect2(-23.9, sz, 0.8, 0.62), stone])
	marks.append([Rect2(23.85, 8.3, 0.7, 0.12), Color(0.9, 0.88, 0.8)])
	marks.append([Rect2(23.85, 11.58, 0.7, 0.12), Color(0.9, 0.88, 0.8)])
	marks.append([Rect2(22.5, 9.85, 0.12, 0.7), Color(0.9, 0.88, 0.8)])
	marks.append([Rect2(25.78, 9.85, 0.12, 0.7), Color(0.9, 0.88, 0.8)])
	for cpos: Vector2 in [Vector2(22.9, 8.65), Vector2(25.05, 8.65), Vector2(22.9, 10.9), Vector2(25.05, 10.9)]:
		marks.append([Rect2(cpos.x, cpos.y, 0.5, 0.5), Color(0.9, 0.88, 0.8)])
	marks.append([Rect2(24.95, -25.6, 0.5, 0.4), Color(0.5, 0.5, 0.47)]) # faint drips, not black squares
	marks.append([Rect2(26.0, -19.5, 0.6, 0.45), Color(0.5, 0.5, 0.47)])
	marks.append([Rect2(26.5, -19.2, 0.35, 0.3), Color(0.52, 0.52, 0.49)])
	marks.append([Rect2(8.6, 2.1, 2.0, 0.35), Color(0.58, 0.56, 0.5)])
	# mown stripes across the north meadow
	for i in 6:
		tints.append([Rect2(-29.0 + float(i) * 4.0, -29.0, 2.2, 6.0), Color(0.34, 0.55, 0.3), 0.006, 0.01, "grass"])

	# --- Map prop rework: hand-placed activity zones (replaces the random lawn scatter).
	# Every group sits where park users would leave it: toys in the play area, bags and
	# pushchairs by the parents' benches, baskets on the picnic tables, kit by the court.
	var pk_park_grill := PropLibrary.id_of("Park Grill")
	var pk_picnic_basket := PropLibrary.id_of("Picnic Basket")
	var pk_planter_box := PropLibrary.id_of("Planter Box")
	var pk_bird_bath := PropLibrary.id_of("Bird Bath")
	var pk_garden_gnome := PropLibrary.id_of("Garden Gnome")
	var pk_flower_pot := PropLibrary.id_of("Flower Pot")
	var pk_sand_pail := PropLibrary.id_of("Sand Pail")
	var pk_cooler := PropLibrary.id_of("Cooler")
	var pk_wheelbarrow := PropLibrary.id_of("Wheelbarrow")
	var pk_rubber_duck := PropLibrary.id_of("Rubber Duck")
	var pk_hurdle := PropLibrary.id_of("Hurdle")
	var pk_bike_rack := PropLibrary.id_of("Bike Rack")
	var pk_potted_flower := PropLibrary.id_of("Potted Flower")
	var pk_wet_floor_sign := PropLibrary.id_of("Wet Floor Sign")
	var pk_mop_bucket := PropLibrary.id_of("Mop Bucket")
	var pk_bread_loaf := PropLibrary.id_of("Bread Loaf")
	var pk_step_ladder := PropLibrary.id_of("Step Ladder")
	var pk_sack_pile := PropLibrary.id_of("Sack Pile")
	var pk_recycle_bin := PropLibrary.id_of("Recycle Bin")
	var pk_teddy_bear := PropLibrary.id_of("Teddy Bear")
	var pk_toy_chest := PropLibrary.id_of("Toy Chest")
	var pk_tricycle := PropLibrary.id_of("Tricycle")
	var pk_scooter := PropLibrary.id_of("Scooter")
	var pk_tool_cart := PropLibrary.id_of("Tool Cart")
	var pk_ball_cart := PropLibrary.id_of("Ball Cart")
	var pk_skateboard := PropLibrary.id_of("Skateboard")
	var pk_juice_bottles := PropLibrary.id_of("Juice Bottles")
	var pk_toilet_paper := PropLibrary.id_of("Toilet Paper")
	var pk_water_pack := PropLibrary.id_of("Water Pack")
	var pk_sports_bag := PropLibrary.id_of("Sports Bag")
	var pk_bicycle := PropLibrary.id_of("Bicycle")
	var pk_stroller := PropLibrary.id_of("Stroller")
	var pk_umbrella_stand := PropLibrary.id_of("Umbrella Stand")
	var pk_lunchbox := PropLibrary.id_of("Lunchbox")
	var pk_water_bottle := PropLibrary.id_of("Water Bottle")
	var pk_book_pile := PropLibrary.id_of("Book Pile")
	var pk_cushion := PropLibrary.id_of("Cushion")
	var pk_shoe_pair := PropLibrary.id_of("Shoe Pair")
	var pk_towel_stack := PropLibrary.id_of("Towel Stack")
	# The north meadow is closed off as scenery behind a 2.2 m hedge and a locked field gate
	# (both above the jump apex), so the open lawn left in play is small.
	blocks.append({"r": Vector4(-16.25, -21.0, 27.5, 0.4), "h": 3.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(8.15, -21.0, 11.3, 0.4), "h": 3.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(0.0, -21.0, 5.0, 0.3), "h": 3.0, "color": Color(0.42, 0.3, 0.18), "mat": "wood"})
	blocks.append({"r": Vector4(22.425, -22.0, 0.75, 0.8), "h": 3.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(11.1, -12.725, 11.0, 0.35), "h": 1.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(7.8, -5.075, 4.4, 0.35), "h": 1.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(14.4, -5.075, 4.4, 0.35), "h": 1.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(5.775, -11.175, 0.35, 2.75), "h": 1.0, "color": hedge, "mat": "grass"})
	blocks.append({"r": Vector4(16.425, -8.9, 0.35, 7.3), "h": 1.0, "color": hedge, "mat": "grass"})
	# (1.32.0) chest-high hedges staggered along the two long paths across the park, which could be seen down end to end:
	# cover to break a chase round, at 1.2 m still low enough to see a hunter's head over
	for hg: Vector4 in [Vector4(-19.0, -0.8, 4.0, 0.6), Vector4(-8.5, 1.2, 4.0, 0.6), Vector4(8.0, -0.9, 4.0, 0.6),
			Vector4(18.0, 1.0, 4.0, 0.6), Vector4(1.0, -14.0, 0.6, 4.0), Vector4(-1.2, -7.0, 0.6, 4.0), Vector4(1.2, 7.0, 0.6, 4.0),
			Vector4(-1.2, 13.5, 0.6, 3.0)]:
		blocks.append({"r": hg, "h": 1.2, "color": hedge, "mat": "grass"})
		blocks.append({"r": Vector4(hg.x, hg.y, hg.z + 0.24, hg.w + 0.24), "h": 0.28, "color": Color(0.58, 0.55, 0.5), "mat": "concrete"}) # its kerb
	signs.append([Vector3(0, 1.6, -20.8), 0.0, "MEADOW CLOSED", 2.4, Color(0.3, 0.22, 0.12)])
	# gate detail on the park face: board seams, top and bottom rails, posts with caps
	for gx in 9:
		panels.append([Vector3(-2.0 + float(gx) * 0.5, 1.5, -20.83), Vector3(0.04, 2.95, 0.03), Color(0.3, 0.21, 0.12), "wood"])
	for gy: float in [0.35, 2.7]:
		panels.append([Vector3(0, gy, -20.81), Vector3(4.8, 0.18, 0.06), Color(0.34, 0.24, 0.14), "wood"])
	for gx: float in [-2.42, 2.42]:
		panels.append([Vector3(gx, 1.55, -20.8), Vector3(0.26, 3.1, 0.14), Color(0.32, 0.23, 0.13), "wood"])
		panels.append([Vector3(gx, 3.13, -20.8), Vector3(0.34, 0.08, 0.2), Color(0.25, 0.18, 0.1), "wood"])
	blocks.append({"r": Vector4(20.6, -8.2, 4.0, 2.0), "h": 0.45, "color": soil, "mat": "dirt"})
	blocks.append({"r": Vector4(28.0, -8.5, 2.4, 6.0), "h": 0.45, "color": soil, "mat": "dirt"})
	marks.append([Rect2(-6.6, 7.6, 2.2, 1.6), Color(0.72, 0.2, 0.18)])
	marks.append([Rect2(-6.45, 7.75, 1.9, 0.08), Color(0.92, 0.9, 0.84)])
	marks.append([Rect2(-6.45, 8.95, 1.9, 0.08), Color(0.92, 0.9, 0.84)])
	marks.append([Rect2(-17.6, -9.2, 2.0, 1.5), Color(0.2, 0.42, 0.7)])
	marks.append([Rect2(-13.4, 21.05, 1.6, 1.1), Color(0.95, 0.75, 0.3)])
	marks.append([Rect2(-10.4, 20.65, 1.6, 1.1), Color(0.3, 0.62, 0.8)])
	marks.append([Rect2(-13.0, 24.85, 1.6, 1.1), Color(0.95, 0.75, 0.3)])
	marks.append([Rect2(-9.6, 25.25, 1.6, 1.1), Color(0.3, 0.62, 0.8)])
	# Playground: tricycles, scooters and skateboards left lying, a teddy in the sand, a toy chest
	_put(fixed, [
		[pk_tricycle, 9.6, 0.0, 9.0, 35.0], [pk_tricycle, 14.2, 0.0, 10.6, 200.0], [pk_tricycle, 3.9, 0.0, 9.6, 290.0], [pk_scooter, 11.2, 0.0, 13.4, 70.0],
		[pk_scooter, 16.8, 0.0, 11.8, 160.0], [pk_scooter, 6.8, 0.0, 9.3, 250.0], [pk_skateboard, 10.8, 0.0, 11.0, 20.0], [pk_skateboard, 13.4, 0.0, 9.0, 110.0],
		[pk_skateboard, 16.2, 0.0, 4.0, 300.0], [4, 4.4, 0.0, 7.0, 0.0], [pk_teddy_bear, 4.9, 0.0, 4.35, 140.0], [pk_teddy_bear, 15.9, 0.0, 14.9, 220.0],
		[pk_sand_pail, 3.6, 0.0, 6.4, 0.0], [pk_toy_chest, 17.0, 0.0, 9.0, 270.0]
	])
	# Parents' benches: four benches facing the play area, pushchairs between, bags, coolers and drinks
	_put(fixed, [
		[37, 4.6, 0.0, 17.1, 180.0], [37, 8.4, 0.0, 17.1, 180.0], [37, 12.2, 0.0, 17.1, 180.0], [37, 16.0, 0.0, 17.1, 180.0],
		[pk_stroller, 6.5, 0.0, 17.25, 100.5], [pk_stroller, 10.3, 0.0, 17.25, 81.5], [pk_stroller, 14.1, 0.0, 17.25, 106.3], [pk_picnic_basket, 8.9, 0.49, 17.1, 188.3],
		[pk_sports_bag, 15.4, 0.49, 17.1, 189.2], [pk_water_bottle, 4.0, 0.49, 17.05, 0.0], [pk_water_bottle, 12.75, 0.49, 17.1, 0.0], [pk_water_bottle, 16.6, 0.49, 17.05, 0.0],
		[pk_lunchbox, 5.1, 0.49, 17.1, -23.3], [pk_lunchbox, 11.7, 0.49, 17.15, 7.6], [pk_lunchbox, 15.95, 0.49, 17.15, 27.4], [pk_cooler, 4.6, 0.0, 18.05, -2.1],
		[pk_cooler, 11.0, 0.0, 18.05, 1.5], [pk_sports_bag, 9.4, 0.0, 18.0, 24.1], [pk_sports_bag, 16.0, 0.0, 18.1, -23.3], [pk_juice_bottles, 5.4, 0.0, 18.1, 28.5],
		[pk_juice_bottles, 13.0, 0.0, 18.05, 29.1], [6, 17.7, 0.0, 17.0, -4.7], [pk_recycle_bin, 17.7, 0.0, 17.75, -8.3]
	])
	# Family picnic: two tables with baskets and coolers, a grill, a blanket with cushions and books, bins
	_put(fixed, [
		[39, -9.6, 0.0, 7.0, 0.0], [pk_picnic_basket, -9.9, 0.79, 6.9, -11.9], [pk_juice_bottles, -9.0, 0.79, 7.1, -11.1], [pk_cooler, -11.25, 0.0, 8.4, 13.1],
		[39, -8.6, 0.0, 12.6, 90.0], [pk_picnic_basket, -8.5, 0.79, 12.3, 4.5], [pk_lunchbox, -8.7, 0.79, 13.1, 24.1], [pk_cooler, -7.2, 0.0, 14.2, 102.8],
		[pk_park_grill, -13.4, 0.0, 9.6, 90.0], [pk_sack_pile, -13.4, 0.0, 10.75, 4.0], [pk_cushion, -6.0, 0.0, 8.0, 16.9], [pk_cushion, -4.9, 0.0, 8.6, -4.2],
		[pk_book_pile, -5.6, 0.0, 8.75, 32.8], [pk_picnic_basket, -6.2, 0.0, 8.75, 32.9], [pk_juice_bottles, -4.9, 0.0, 7.95, 39.6], [pk_teddy_bear, -5.3, 0.0, 9.6, 200.0],
		[6, -3.25, 0.0, 10.6, 1.5], [pk_recycle_bin, -3.25, 0.0, 11.3, -7.7]
	])
	# Rose garden: low hedge square with planters, two benches facing a bird bath, flower pots
	_put(fixed, [
		[pk_planter_box, 7.0, 0.0, -11.9, 0.0], [pk_planter_box, 15.2, 0.0, -11.9, 0.0], [pk_planter_box, 7.0, 0.0, -6.0, 0.0], [pk_planter_box, 15.2, 0.0, -6.0, 0.0],
		[pk_bird_bath, 11.1, 0.0, -9.0, 0.0], [37, 11.1, 0.0, -11.4, 0.0], [37, 11.1, 0.0, -6.6, 180.0], [pk_flower_pot, 9.4, 0.0, -11.9, -16.9],
		[pk_flower_pot, 12.8, 0.0, -11.9, -14.3], [pk_flower_pot, 6.6, 0.0, -8.7, 7.5], [pk_flower_pot, 15.6, 0.0, -8.0, -8.3], [pk_flower_pot, 13.9, 0.0, -9.0, 23.1],
		[pk_flower_pot, 13.9, 0.0, -10.4, -15.0], [pk_book_pile, 11.6, 0.49, -11.4, -0.3], [pk_water_bottle, 10.6, 0.49, -6.6, 0.0]
	])
	# Park entrance: two racks with four bikes, bins and a helmet bag
	_put(fixed, [
		[pk_bike_rack, 8.2, 0.0, 29.3, 0.0], [pk_bike_rack, 10.2, 0.0, 29.3, 0.0], [pk_bicycle, 7.7, 0.0, 28.05, 93.0], [pk_bicycle, 8.7, 0.0, 28.05, 90.5],
		[pk_bicycle, 9.7, 0.0, 28.05, 91.7], [pk_bicycle, 10.7, 0.0, 28.05, 90.8], [pk_sports_bag, 11.4, 0.0, 29.4, -22.5], [6, 15.0, 0.0, 29.1, 8.3],
		[pk_recycle_bin, 15.7, 0.0, 29.1, -6.5]
	])
	# Duck pond: benches facing the water, bread for the ducks, more ducks, a bird bath
	_put(fixed, [
		[37, 18.3, 0.0, 21.0, 0.0], [37, 22.6, 0.0, 21.0, 0.0], [pk_bread_loaf, 18.0, 0.49, 21.0, 18.6], [pk_bread_loaf, 22.9, 0.49, 21.05, -11.8],
		[pk_bread_loaf, 20.5, 0.0, 21.6, -39.9], [pk_picnic_basket, 24.25, 0.0, 21.45, 13.0], [pk_rubber_duck, 17.6, 0.0, 23.4, 40.0], [pk_rubber_duck, 17.3, 0.0, 26.9, 200.0],
		[pk_rubber_duck, 24.6, 0.0, 26.9, 120.0], [pk_bird_bath, 25.9, 0.0, 21.0, 0.0], [pk_book_pile, 27.6, 0.49, 24.6, 15.2], [pk_stroller, 16.6, 0.0, 20.8, 8.3]
	])
	# Sports court: ball cart and loose balls, bags and water by the benches, a cone drill
	_put(fixed, [
		[pk_ball_cart, 27.7, 0.0, 3.0, 5.4], [45, 27.0, 0.0, 3.9, 0.0], [45, 20.7, 0.0, 16.8, 0.0], [pk_sports_bag, 20.2, 0.0, 7.4, 89.7],
		[pk_sports_bag, 20.2, 0.0, 11.9, 94.1], [pk_sports_bag, 18.4, 0.0, 16.6, 74.1], [pk_water_pack, 19.2, 0.49, 6.5, 90.0], [pk_water_pack, 19.2, 0.49, 10.9, 90.0],
		[pk_water_pack, 20.15, 0.0, 8.6, -14.0], [pk_water_bottle, 18.6, 0.0, 14.4, 0.0], [3, 27.6, 0.0, 10.8, 0.0], [3, 27.6, 0.0, 12.3, 0.0],
		[3, 27.6, 0.0, 13.8, 0.0]
	])
	# Maintenance yard: sack piles, a barrel group, the tool cart and a ladder by the shed
	_put(fixed, [
		[pk_sack_pile, 27.7, 0.0, -15.2, 5.9], [pk_sack_pile, 27.75, 0.0, -15.8, 7.5], [pk_sack_pile, 27.72, 0.8, -15.5, 2.1], [2, 24.9, 0.0, -22.9, 16.8],
		[pk_tool_cart, 25.8, 0.0, -26.6, 88.0], [13, 23.9, 0.0, -22.75, -28.6], [13, 23.35, 0.0, -22.6, 20.6]
	])
	# Park lawn: bench and bin groups along the cross paths, alternating sides
	_put(fixed, [
		[37, -12.5, 0.0, 2.75, 180.0], [6, -11.3, 0.0, 2.75, -0.3], [37, -19.0, 0.0, -2.75, 0.0], [6, -17.8, 0.0, -2.75, -7.5],
		[37, -26.0, 0.0, 2.75, 180.0], [6, -24.8, 0.0, 2.75, 4.9], [37, 21.5, 0.0, -2.75, 0.0], [6, 22.75, 0.0, -2.75, 3.5],
		[37, 3.3, 0.0, 20.5, 270.0], [37, -3.3, 0.0, 17.0, 90.0], [6, 3.35, 0.0, 21.75, -5.8], [6, -3.35, 0.0, 15.75, -6.3]
	])
	# Playground: kids' shoes by the sandbox, more pails and balls, drinks on the bench
	_put(fixed, [
		[pk_shoe_pair, 2.7, 0.0, 5.2, 80.0], [pk_shoe_pair, 2.7, 0.0, 6.0, 95.0], [pk_shoe_pair, 7.5, 0.0, 8.6, 30.0], [pk_sand_pail, 4.4, 0.0, 5.3, 0.0],
		[pk_sand_pail, 6.4, 0.0, 5.7, 0.0], [4, 13.9, 0.0, 12.6, 0.0], [pk_water_bottle, 4.1, 0.49, 14.5, 0.0], [pk_juice_bottles, 3.5, 0.0, 13.6, 18.1]
	])
	# Garden beds: compost sacks and water butts, pots waiting to be planted, a second barrow, gnomes
	_put(fixed, [
		[pk_sack_pile, -27.3, 0.0, 9.0, 84.2], [pk_sack_pile, -27.3, 0.0, 9.75, 90.4], [pk_sack_pile, -27.3, 0.8, 9.35, 83.5], [2, -19.0, 0.0, 9.9, 8.1],
		[2, -17.75, 0.0, 10.3, -2.6], [pk_potted_flower, -19.3, 0.0, 18.9, -10.5], [pk_potted_flower, -18.8, 0.0, 18.5, -1.7], [pk_potted_flower, -19.5, 0.0, 18.2, -27.4],
		[pk_potted_flower, -18.6, 0.0, 19.25, 24.6], [pk_wheelbarrow, -23.3, 0.0, 19.6, 31.5], [pk_garden_gnome, -27.3, 0.0, 27.0, 120.0], [pk_garden_gnome, -21.0, 0.0, 26.8, 230.0],
		[pk_step_ladder, -27.4, 0.0, 16.0, 90.0], [pk_flower_pot, -26.8, 0.0, 19.4, 26.7], [37, -17.0, 0.0, 23.5, 270.0]
	])
	# Picnic lawn: drinks and lunchboxes on every table, coolers, a blanket group, bins by the kiosk
	_put(fixed, [
		[pk_juice_bottles, -18.5, 0.79, -12.2, -26.6], [pk_lunchbox, -17.4, 0.79, -11.8, -23.5], [pk_juice_bottles, -12.2, 0.79, -9.7, -19.4], [pk_picnic_basket, -11.8, 0.79, -9.2, -6.1],
		[pk_lunchbox, -13.2, 0.79, -15.0, 1.1], [pk_bread_loaf, -10.6, 0.79, -18.8, 4.0], [pk_juice_bottles, -10.2, 0.79, -18.3, -17.0], [pk_cooler, -13.6, 0.0, -9.7, -2.9],
		[pk_cooler, -11.3, 0.0, -20.2, -3.3], [pk_cushion, -17.1, 0.0, -8.8, -1.5], [pk_cushion, -16.2, 0.0, -8.4, 21.6], [pk_book_pile, -16.6, 0.0, -8.9, -7.2],
		[pk_sports_bag, -15.3, 0.0, -8.6, -15.9], [pk_recycle_bin, -4.4, 0.0, -19.6, 0.6], [6, -15.0, 0.0, -19.6, 0.9]
	])
	# Toilet block: loo rolls by the stalls, a mop and sign at the door
	_put(fixed, [
		[pk_toilet_paper, 16.6, 0.0, -21.5, -16.9], [pk_toilet_paper, 19.65, 0.0, -21.5, -12.7], [pk_toilet_paper, 21.5, 0.0, -20.6, 12.8], [pk_mop_bucket, 21.35, 0.0, -18.6, -8.2],
		[pk_wet_floor_sign, 20.45, 0.0, -16.85, 4.3]
	])
	# South lawn: towels and cushions laid out, umbrellas, a cooler, balls and drinks
	_put(fixed, [
		[pk_towel_stack, -13.05, 0.0, 21.6, -19.1], [pk_cushion, -12.25, 0.0, 21.6, 25.2], [pk_towel_stack, -10.05, 0.0, 21.2, 3.5], [pk_cushion, -9.25, 0.0, 21.2, -20.8],
		[pk_towel_stack, -12.65, 0.0, 25.4, 6.8], [pk_cushion, -11.85, 0.0, 25.4, 21.7], [pk_towel_stack, -9.25, 0.0, 25.8, 4.8], [pk_cushion, -8.45, 0.0, 25.8, -11.5],
		[pk_cooler, -11.1, 0.0, 20.8, 10.0], [4, -10.5, 0.0, 24.6, 0.0], [pk_cooler, -11.0, 0.0, 23.5, -14.0], [4, -7.4, 0.0, 23.3, 0.0],
		[pk_water_bottle, -12.5, 0.0, 22.4, 0.0], [pk_water_bottle, -9.2, 0.0, 25.0, 0.0], [pk_book_pile, -13.4, 0.0, 25.5, 15.8], [pk_juice_bottles, -8.0, 0.0, 21.6, 14.8],
		[pk_sports_bag, -14.2, 0.0, 22.6, 2.0], [pk_shoe_pair, -13.4, 0.0, 21.0, 16.9]
	])
	# Park lawn: compost bays: sacks, barrels as water butts, a barrow and planters
	_put(fixed, [
		[pk_sack_pile, -28.9, 0.0, 3.0, 95.5], [pk_sack_pile, -28.9, 0.0, 3.7, 84.9], [2, -28.95, 0.0, 4.9, -7.2], [2, -28.95, 0.0, 5.9, 9.1],
		[pk_wheelbarrow, -25.4, 0.0, 5.4, 78.6], [pk_planter_box, -27.6, 0.0, -4.6, 90.0], [pk_planter_box, -27.6, 0.0, -6.2, 90.0]
	])
	# Park lawn: a bench by the toilet path with a pushchair and bags
	_put(fixed, [
		[37, 20.5, 0.0, -12.9, 0.0], [pk_stroller, 22.0, 0.0, -12.6, 81.4], [pk_sports_bag, 20.0, 0.49, -12.9, 2.4], [6, 18.9, 0.0, -12.9, 0.3]
	])
	# Sports court: a hurdle drill and stray balls
	_put(fixed, [
		[pk_hurdle, 25.0, 0.0, 4.5, 90.0], [pk_hurdle, 25.0, 0.0, 6.3, 90.0], [pk_hurdle, 25.0, 0.0, 8.1, 90.0], [45, 23.6, 0.0, 9.4, 0.0],
		[45, 28.3, 0.0, 16.8, 0.0]
	])
	# Duck pond: more ducks and bread by the table
	_put(fixed, [
		[pk_rubber_duck, 19.3, 0.0, 26.6, 80.0], [pk_rubber_duck, 25.2, 0.0, 23.4, 300.0]
	])
	# Park lawn: planted beds on the east lawn with flowers to hide among, a bench facing each
	_put(fixed, [
		[pk_potted_flower, 19.2, 0.45, -8.6, -5.8], [pk_potted_flower, 20.4, 0.45, -7.8, 28.3], [pk_potted_flower, 21.9, 0.45, -8.5, 26.8], [pk_flower_pot, 19.9, 0.45, -8.7, 2.9],
		[pk_flower_pot, 21.2, 0.45, -7.75, 19.5], [37, 20.6, 0.0, -5.8, 180.0], [pk_book_pile, 20.1, 0.49, -5.8, -13.5], [pk_potted_flower, 27.4, 0.45, -10.8, 29.3],
		[pk_potted_flower, 28.5, 0.45, -9.4, -2.9], [pk_potted_flower, 27.5, 0.45, -7.6, 12.5], [pk_potted_flower, 28.6, 0.45, -6.2, -11.3], [pk_flower_pot, 28.6, 0.45, -10.9, 20.5],
		[pk_flower_pot, 27.4, 0.45, -9.1, 8.9], [pk_flower_pot, 28.4, 0.45, -7.7, -28.2], [pk_flower_pot, 27.4, 0.45, -6.1, 2.5], [pk_garden_gnome, 28.0, 0.45, -8.5, 250.0],
		[pk_bird_bath, 28.0, 0.0, -4.4, 0.0], [37, 26.9, 0.0, -13.2, 0.0], [pk_water_bottle, 27.4, 0.49, -13.2, 0.0]
	])
	# Park lawn: a bench walk along the meadow hedge
	_put(fixed, [
		[37, 6.5, 0.0, -20.45, 0.0], [37, 10.5, 0.0, -20.45, 0.0], [6, 8.5, 0.0, -20.45, 0.8], [pk_flower_pot, 4.9, 0.0, -20.5, 20.7],
		[pk_flower_pot, 12.1, 0.0, -20.5, -11.2], [pk_water_bottle, 6.0, 0.49, -20.45, 0.0], [pk_lunchbox, 10.9, 0.49, -20.45, 20.0]
	])
	# Park lawn: drinks, books and bags left on the path benches
	_put(fixed, [
		[pk_book_pile, -12.0, 0.49, 2.75, 16.7], [pk_water_bottle, -13.1, 0.49, 2.75, 0.0], [pk_lunchbox, -18.5, 0.49, -2.75, -25.7], [pk_juice_bottles, -20.3, 0.0, -2.85, -11.4],
		[pk_water_bottle, -25.5, 0.49, 2.75, 0.0], [pk_sports_bag, -27.25, 0.0, 2.8, -20.9], [pk_book_pile, 21.0, 0.49, -2.75, -1.8], [pk_water_bottle, 22.0, 0.49, -2.75, 0.0],
		[pk_lunchbox, 3.3, 0.49, 20.0, -30.0], [pk_water_bottle, 3.3, 0.49, 21.0, 0.0], [pk_book_pile, -3.3, 0.49, 16.6, 28.7], [pk_juice_bottles, -3.3, 0.49, 17.5, 15.7],
		[pk_water_bottle, 21.0, 0.49, -12.9, 0.0]
	])
	# Park entrance: a scooter and skateboard left inside the gate, a kit bag and a bottle
	_put(fixed, [
		[pk_scooter, -3.6, 0.0, 23.4, 80.0], [pk_skateboard, 3.6, 0.0, 23.2, 10.0], [pk_sports_bag, -3.7, 0.0, 25.6, 30.0], [pk_water_bottle, 3.5, 0.0, 25.9, 0.0]
	])
	# Polish pass 1.15.0: the entrance held 4 props (0.3 per 10 m2): bins at the gate, planters and
	# pots against the low walls on both sides of the path, another kit bag.
	_put(fixed, [
		[pk_recycle_bin, -3.46, 0.0, 24.5, 4.0], [pk_flower_pot, -3.6, 0.0, 26.4, 18.0], [pk_planter_box, -4.05, 0.0, 29.25, 0.0], [6, 3.45, 0.0, 24.5, -6.0],
		[pk_flower_pot, 3.55, 0.0, 25.4, -11.0], [pk_planter_box, 4.05, 0.0, 29.25, 0.0], [pk_sports_bag, 3.8, 0.0, 26.6, -30.0]
	])
	# Family picnic: a third group on a blanket in the far corner (cushions, basket, drinks, a ball).
	_put(fixed, [
		[pk_cushion, -14.6, 0.0, 13.6, 12.0], [pk_cushion, -13.7, 0.0, 14.1, -20.0], [pk_picnic_basket, -14.3, 0.0, 14.6, 35.0], [pk_juice_bottles, -13.5, 0.0, 13.2, 8.0],
		[pk_book_pile, -15.1, 0.0, 14.5, -14.0], [4, -12.4, 0.0, 14.9, 0.0], [pk_cooler, -15.2, 0.0, 12.6, 80.0]
	])

	# --- Signage and additional lighting
	signs.append([Vector3(19.65, 2.5, 9.0), 90.0, "0 - 0", 1.0, Color(0.12, 0.2, 0.3)])
	signs.append([Vector3(19.65, 1.4, 6.0), 90.0, "COURT RULES", 1.3, Color(0.13, 0.2, 0.3)])
	signs.append([Vector3(26.4, 1.5, 27.65), 270.0, "NO DIVING", 1.2, Color(0.12, 0.24, 0.3)])
	signs.append([Vector3(10.6, 2.46, 2.05), 180.0, "PICNIC LAWN >", 1.9, Color(0.28, 0.2, 0.1)])
	signs.append([Vector3(10.6, 1.8, 2.05), 180.0, "< DUCK POND", 1.9, Color(0.16, 0.26, 0.16)])
	ceiling.append([Vector3(16.2, 2.48, -19), white_light, 4.5, 0.9])
	ceiling.append([Vector3(19.8, 2.48, -19), white_light, 4.5, 0.9])
	lights.append([Vector3(-22.7, 2.32, -19.7), warm, 4.0])
	lights.append([Vector3(-17.3, 2.32, -14.3), warm, 4.0])
	lights.append([Vector3(-6.2, 2.6, -7.1), warm, 5.0])
	lights.append([Vector3(-18.8, 2.6, 14.0), warm, 8.0])
	lights.append([Vector3(21.0, 2.85, 21.2), warm, 8.0])
	lights.append([Vector3(28.4, 3.82, 17.4), white_light, 10.0])
	lights.append([Vector3(19.3, 3.82, 17.4), white_light, 10.0])
	lights.append([Vector3(25.4, 1.95, -19.2), amber, 6.0])
	lights.append([Vector3(0, 2.85, 27.5), warm, 7.0])
	lights.append([Vector3(13.0, 2.9, 7.0), warm, 9.0])
	lights.append([Vector3(-3.2, 2.9, -3.4), warm, 10.0])
	lights.append([Vector3(-3.2, 2.9, 8.0), warm, 10.0])
	lights.append([Vector3(-3.2, 2.9, 18.0), warm, 10.0])
	# Small posters and lantern fittings
	dress.append([Vector3(16.3, 0.85, -15.78), Vector3(0.55, 0.7, 0.03), Color(0.9, 0.88, 0.78), "painted"])
	dress.append([Vector3(19.7, 0.85, -15.78), Vector3(0.55, 0.7, 0.03), Color(0.86, 0.3, 0.24), "painted"])
	dress.append([Vector3(-22.7, 2.52, -19.7), Vector3(0.26, 0.32, 0.26), Color(0.95, 0.82, 0.45), "painted_metal"])
	dress.append([Vector3(-17.3, 2.52, -14.3), Vector3(0.26, 0.32, 0.26), Color(0.95, 0.82, 0.45), "painted_metal"])
	# Posts for the new park lamps (garden, pond, playground and main path).
	for lp: Array in [[-18.8, 14.0, 2.6], [21.0, 21.2, 2.85], [13.0, 7.0, 2.9],
			[-3.2, 8.0, 2.9], [-3.2, -3.4, 2.9], [-3.2, 18.0, 2.9]]:
		var lh := float(lp[2])
		solid_extra.append([Vector3(float(lp[0]), (lh - 0.15) * 0.5, float(lp[1])),
			Vector3(0.1, lh - 0.15, 0.1), Color(0.2, 0.26, 0.22), "look:lamp"])
		blockers.append([Vector2(float(lp[0]), float(lp[1])), 0.35])

	# --- Maintenance yard service clutter (visual only)
	# two wheelie bins beside the gate (they stood in it, and were only painted air)
	for bz: float in [-15.35, -16.2]:
		solid_extra.append([Vector3(23.2, 0.53, bz), Vector3(0.6, 0.86, 0.7), Color(0.24, 0.34, 0.26), "painted_metal"])
		solid_extra.append([Vector3(23.2, 1.0, bz), Vector3(0.64, 0.08, 0.74), Color(0.18, 0.26, 0.2), "painted_metal"])
		dress.append([Vector3(23.42, 0.09, bz), Vector3(0.18, 0.18, 0.5), Color(0.16, 0.16, 0.16), "metal"])
	dress.append([Vector3(22.23, 1.35, -18.0), Vector3(0.06, 1.2, 1.1), Color(0.4, 0.44, 0.46), "metal"])
	dress.append([Vector3(22.23, 2.55, -18.0), Vector3(0.12, 0.25, 0.25), Color(0.5, 0.52, 0.52), "metal"])
	dress.append([Vector3(22.23, 1.25, -20.4), Vector3(0.16, 0.6, 0.6), Color(0.56, 0.2, 0.18), "painted_metal"])
	dress.append([Vector3(22.2, 2.9, -21.0), Vector3(0.3, 0.6, 0.3), Color(0.4, 0.42, 0.42), "metal"])
	for i in 3:
		solid_extra.append([Vector3(28.7, 0.12 + float(i) * 0.26, -19.2), Vector3(1.0, 0.1, 0.8), Color(0.46, 0.32, 0.2), "wood"])
		dress.append([Vector3(28.4, 0.06 + float(i) * 0.26, -19.2), Vector3(0.12, 0.2, 0.7), Color(0.32, 0.24, 0.16), "wood"])
	for i in 3: # old tyres (was one black box)
		shelf.append([9, Vector3(28.7, 0.3 * float(i), -21.6), 25 * i])
	dress.append([Vector3(25.4, 1.05, -19.2), Vector3(0.08, 2.1, 0.08), Color(0.35, 0.37, 0.38), "metal"])
	dress.append([Vector3(25.4, 0.06, -19.2), Vector3(0.36, 0.1, 0.36), Color(0.3, 0.32, 0.32), "metal"])
	dress.append([Vector3(25.4, 2.1, -19.2), Vector3(0.45, 0.3, 0.35), Color(0.9, 0.86, 0.64), "painted_metal"])
	dress.append([Vector3(26.55, 1.2, -24.28), Vector3(0.55, 0.55, 0.12), Color(0.62, 0.3, 0.18), "painted_metal"])
	dress.append([Vector3(26.55, 1.2, -24.22), Vector3(0.35, 0.35, 0.04), Color(0.24, 0.24, 0.22), "painted_metal"])
	dress.append([Vector3(22.07, 1.25, -20.4), Vector3(0.16, 0.6, 0.6), Color(0.56, 0.2, 0.18), "painted_metal"])
	# ================= outside the hedge: horizon and backdrop =================
	# All visual only: the playable map ends at the 2.6 m boundary hedge.
	var out_grass := Color(0.3, 0.5, 0.27)
	dress.append([Vector3(0, -0.18, 0), Vector3(150, 0.2, 150), out_grass, "grass"])
	dress.append([Vector3(0, -0.04, 39.0), Vector3(150, 0.12, 7.0), Color(0.33, 0.35, 0.36), "asphalt"])
	dress.append([Vector3(0, 0.02, 35.0), Vector3(150, 0.1, 1.6), Color(0.58, 0.58, 0.54), "concrete"])
	dress.append([Vector3(0, 0.02, 43.0), Vector3(150, 0.1, 1.6), Color(0.58, 0.58, 0.54), "concrete"])
	dress.append([Vector3(0, 0.075, 34.2), Vector3(150, 0.05, 0.16), Color(0.68, 0.68, 0.62), "concrete"])
	dress.append([Vector3(0, 0.075, 43.8), Vector3(150, 0.05, 0.16), Color(0.68, 0.68, 0.62), "concrete"])
	for i in 24:
		dress.append([Vector3(-69.0 + float(i) * 6.0, 0.045, 39.0), Vector3(2.6, 0.02, 0.13), Color(0.86, 0.84, 0.7), "painted_metal"])
	for i in 7:
		dress.append([Vector3(-3.3 + float(i) * 1.1, 0.045, 39.0), Vector3(0.55, 0.02, 4.4), Color(0.88, 0.86, 0.76), "painted_metal"])
	# Neighbouring houses, with roofs, windows and doors facing the park.
	var house_cols := [Color(0.72, 0.67, 0.58), Color(0.66, 0.58, 0.47), Color(0.7, 0.62, 0.53), Color(0.6, 0.62, 0.56)]
	for i in 7:
		var hx := -48.0 + float(i) * 16.0
		var hc: Color = house_cols[i % 4]
		dress.append([Vector3(hx, 2.92, 52.0), Vector3(10.0, 6.0, 8.0), hc, "plaster"])
		dress.append([Vector3(hx, 6.17, 52.0), Vector3(11.2, 0.5, 9.2), Color(0.36, 0.24, 0.2), "painted_metal"])
		dress.append([Vector3(hx, 6.48, 52.0), Vector3(9.4, 0.3, 7.6), Color(0.42, 0.28, 0.22), "painted_metal"])
		dress.append([Vector3(hx + 3.2, 6.8, 52.6), Vector3(0.5, 1.2, 0.5), Color(0.46, 0.3, 0.24), "painted_metal"])
		for wx: float in [-3.2, 0.0, 3.2]:
			dress.append([Vector3(hx + wx, 3.7, 47.90), Vector3(1.45, 1.55, 0.05), Color(0.88, 0.86, 0.8), "painted"])
			dress.append([Vector3(hx + wx, 3.7, 47.94), Vector3(1.2, 1.3, 0.04), Color(0.3, 0.4, 0.5), "glass"])
		dress.append([Vector3(hx, 1.2, 47.9), Vector3(1.2, 2.4, 0.08), Color(0.34, 0.24, 0.16), "wood"])
		dress.append([Vector3(hx, 0.12, 47.6), Vector3(2.2, 0.24, 0.8), Color(0.56, 0.54, 0.48), "concrete"])
		dress.append([Vector3(hx, 2.16, 47.8), Vector3(0.36, 0.3, 0.14), Color(0.95, 0.86, 0.62), "painted"])
	# A second row of houses and a corner shop further away.
	for i in 5:
		var hx2 := -40.0 + float(i) * 20.0
		dress.append([Vector3(hx2, 2.5, 62.0), Vector3(12.0, 5.0, 8.0), house_cols[(i + 2) % 4], "plaster"])
		dress.append([Vector3(hx2, 5.25, 62.0), Vector3(13.0, 0.4, 8.8), Color(0.34, 0.3, 0.28), "painted_metal"])
		for wx2: float in [-3.4, 0.0, 3.4]:
			dress.append([Vector3(hx2 + wx2, 3.0, 57.94), Vector3(1.2, 1.3, 0.05), Color(0.32, 0.4, 0.46), "glass"])
	dress.append([Vector3(46.0, 2.1, 51.0), Vector3(10.0, 4.2, 7.0), Color(0.78, 0.72, 0.58), "plaster"])
	dress.append([Vector3(46.0, 4.45, 51.0), Vector3(11.0, 0.45, 8.0), Color(0.42, 0.3, 0.24), "painted_metal"])
	for wx3: float in [-2.8, 0.4, 3.2]:
		dress.append([Vector3(46.0 + wx3, 2.4, 47.45), Vector3(1.4, 1.2, 0.05), Color(0.3, 0.4, 0.5), "glass"])
	# East and west neighbours, seen over the side hedges.
	for i in 4:
		var hz := -22.0 + float(i) * 15.0
		dress.append([Vector3(43.0, 2.8, hz), Vector3(8.0, 5.6, 9.0), house_cols[i % 4], "plaster"])
		dress.append([Vector3(43.0, 5.85, hz), Vector3(9.0, 0.4, 10.0), Color(0.38, 0.28, 0.22), "painted_metal"])
		for wz: float in [-2.6, 2.6]:
			dress.append([Vector3(38.94, 3.4, hz + wz), Vector3(0.05, 1.3, 1.2), Color(0.3, 0.4, 0.5), "glass"])
		dress.append([Vector3(-43.0, 2.8, hz), Vector3(8.0, 5.6, 9.0), house_cols[(i + 1) % 4], "plaster"])
		dress.append([Vector3(-43.0, 5.85, hz), Vector3(9.0, 0.4, 10.0), Color(0.38, 0.28, 0.22), "painted_metal"])
		for wz2: float in [-2.6, 2.6]:
			dress.append([Vector3(-38.94, 3.4, hz + wz2), Vector3(0.05, 1.3, 1.2), Color(0.3, 0.4, 0.5), "glass"])
	# North side: a works depot, a water tower and a line of trees.
	dress.append([Vector3(-30.0, 3.0, -50.0), Vector3(14.0, 6.0, 8.0), Color(0.55, 0.57, 0.55), "painted_metal"])
	dress.append([Vector3(-30.0, 6.15, -50.0), Vector3(15.0, 0.4, 9.0), Color(0.3, 0.32, 0.34), "metal"])
	dress.append([Vector3(-30.0, 2.0, -45.9), Vector3(4.0, 3.6, 0.12), Color(0.28, 0.3, 0.32), "metal"])
	for lx: float in [-34.0, -26.0]:
		for lz: float in [-53.0, -47.0]:
			dress.append([Vector3(lx, 4.0, lz), Vector3(0.35, 8.0, 0.35), Color(0.44, 0.46, 0.44), "metal"])
	dress.append([Vector3(-30.0, 8.4, -50.0), Vector3(4.2, 2.6, 4.2), Color(0.6, 0.62, 0.6), "painted_metal"])
	dress.append([Vector3(-30.0, 9.9, -50.0), Vector3(4.6, 0.4, 4.6), Color(0.34, 0.36, 0.36), "metal"])
	dress.append([Vector3(-30.0, 11.3, -50.0), Vector3(0.35, 2.4, 0.35), Color(0.4, 0.42, 0.4), "metal"])
	# Outside trees and huge soft green hills give a real horizon over the hedge.
	var outside_trees := [
		Vector2(-15, -37), Vector2(-6, -38), Vector2(5, -36), Vector2(17, -38), Vector2(28, -36),
		Vector2(-23, 36), Vector2(-11, 37), Vector2(1, 36.5), Vector2(13, 37), Vector2(25, 36),
		Vector2(-36, -12), Vector2(-35.5, 3), Vector2(-36, 16), Vector2(-35.5, 27),
		Vector2(35.5, -8), Vector2(36, 5), Vector2(36, 18), Vector2(35.5, 29),
		Vector2(-34, 45), Vector2(-12, 47), Vector2(9, 46), Vector2(31, 45),
	]
	for t: Vector2 in outside_trees:
		tree_defs.append([Vector3(t.x, -0.08, t.y), 8.0 + float((int(t.x) * 3 + int(t.y)) % 3) * 0.8])
	var hills := [
		Vector3(-62, -3.0, -64), Vector3(-24, -2.4, -72), Vector3(16, -3.0, -66),
		Vector3(56, -2.6, -56), Vector3(-78, -3.0, 2), Vector3(78, -3.0, 4),
		Vector3(-38, -2.5, 76), Vector3(4, -2.8, 82), Vector3(42, -2.6, 76),
	]
	for h: Vector3 in hills:
		bush_defs.append([h, 9.0])
	# Thicker hedge clumps just outside the boundary break up the straight wall line.
	for p: float in [-27.0, -19.0, -11.0, -3.0, 5.0, 13.0, 21.0, 28.0]:
		bush_defs.append([Vector3(p, -0.04, -32.0), 1.85])
		bush_defs.append([Vector3(p, -0.04, 32.0), 1.85])
	for p2: float in [-25.0, -16.0, -7.0, 2.0, 11.0, 20.0, 27.0]:
		bush_defs.append([Vector3(-32.0, -0.04, p2), 1.85])
		bush_defs.append([Vector3(32.0, -0.04, p2), 1.85])
	# Street furniture outside the gate and on the street.
	shelf.append([70, Vector3(-34.0, 0.07, 35.4), 0])  # Park Lamp
	shelf.append([70, Vector3(-8.0, 0.07, 35.4), 0])
	shelf.append([70, Vector3(18.0, 0.07, 35.4), 0])
	shelf.append([70, Vector3(40.0, 0.07, 35.4), 0])
	shelf.append([93, Vector3(-24.0, 0.02, 40.6), 90])  # Car
	shelf.append([93, Vector3(16.0, 0.02, 40.6), 270])
	shelf.append([93, Vector3(44.0, 0.02, 37.0), 0])
	shelf.append([66, Vector3(38.0, -0.08, 44.0), 90])  # Dumpster
	shelf.append([6, Vector3(-3.6, 0.07, 34.6), 0])     # Trash Can
	# A few wildflower clumps in the meadow.
	for f: Vector2 in [Vector2(-24, -27), Vector2(-16, -24), Vector2(-6, -28), Vector2(11, -27), Vector2(16, -25)]:
		bush_defs.append([Vector3(f.x, 0.0, f.y), 0.5])
		for i in 3:
			dress.append([Vector3(f.x - 0.35 + float(i) * 0.35, 0.42, f.y + 0.05), Vector3(0.09, 0.1, 0.09),
				[Color(0.95, 0.8, 0.3), Color(0.9, 0.5, 0.7), Color(0.95, 0.92, 0.85)][i], "painted"])

	panels.append_array(dress)

	# --- map pass (1.19.0): fill the park centre and west gap, entrance and pond fixes (see WORKLOG)
	_put(fixed, [
		# Kickabout corner south of the west cross path (the garden gate path stays clear)
		[37, -18.6, 0.0, 5.7, 180.0], [pk_sports_bag, -17.2, 0.0, 5.75, 25.0], [pk_sports_bag, -20.1, 0.0, 5.5, -15.0],
		[pk_sports_bag, -18.0, 0.0, 4.9, 70.0], [4, -17.6, 0.0, 3.5, 0.0], [4, -19.4, 0.0, 3.2, 0.0],
		[pk_water_bottle, -19.0, 0.0, 4.75, 0.0], [pk_water_bottle, -18.45, 0.0, 4.6, 0.0], [pk_water_bottle, -16.5, 0.0, 4.3, 0.0],
		[pk_cooler, -20.3, 0.0, 4.4, 80.0], [6, -16.3, 0.0, 5.9, 0.0], [pk_recycle_bin, -15.6, 0.0, 5.9, 0.0],
		# Main path: bench + bin + one dropped thing every 6-8 m, alternating sides (3 m+ off pair 3's point)
		[37, -3.35, 0.0, -15.0, 90.0], [6, -3.35, 0.0, -13.55, 0.0], [pk_water_bottle, -3.95, 0.0, -15.5, 0.0],
		[37, 3.35, 0.0, -9.0, 270.0], [6, 3.35, 0.0, -10.45, 0.0], [pk_sports_bag, 3.95, 0.0, -8.4, 30.0],
		[37, -3.35, 0.0, 3.8, 90.0], [6, -3.35, 0.0, 5.25, 0.0], [pk_book_pile, -3.85, 0.0, 3.3, 15.0],
		# North lawn: a picnic blanket by the hedge benches
		[pk_cushion, 3.3, 0.0, -20.3, 10.0], [pk_cushion, 4.0, 0.0, -20.35, -25.0],
		[pk_picnic_basket, 3.35, 0.0, -19.55, -10.0], [pk_picnic_basket, 4.85, 0.0, -19.5, 15.0], [pk_juice_bottles, 4.1, 0.0, -19.7, 30.0],
		[pk_cooler, 2.95, 0.0, -18.95, 0.0],
		# Duck pond edge: a bin and a pushchair between the benches
		[6, 25.0, 0.0, 21.75, 0.0], [pk_stroller, 20.45, 0.0, 21.15, 85.0],
		# Park entrance: a second scooter and skateboard (their twins had landed on the main path)
		[pk_scooter, -3.3, 0.0, 22.6, 40.0], [pk_skateboard, 3.3, 0.0, 22.5, -25.0],
		# Traffic signs in pairs at their junctions (each was alone)
		[40, 3.4, 0.0, 18.7, 0.0], [40, 18.0, 0.0, -2.6, 270.0], [40, -20.0, 0.0, 2.35, 90.0], [40, 23.0, 0.0, -11.9, 0.0],
		# Sports court: a second ball cart, water by the west benches
		[pk_ball_cart, 25.0, 0.0, 17.2, 180.0], [pk_water_bottle, 18.7, 0.0, 7.4, 0.0], [pk_water_bottle, 18.65, 0.0, 11.8, 0.0]
	])
	# 1.21.0: groups for the open lawns, the court's edges and the toilet path
	_put(fixed, [
		# Court edge, north side: a team's bags and water; south side: spare hurdles
		[pk_sports_bag, 22.4, 0.0, 2.75, 12.0], [pk_sports_bag, 23.2, 0.0, 2.8, -24.0], [pk_water_pack, 23.9, 0.0, 2.75, 8.0],
		[pk_towel_stack, 24.4, 0.0, 2.8, -15.0], [pk_hurdle, 21.9, 0.0, 17.2, 4.0], [pk_hurdle, 22.95, 0.0, 17.2, -5.0],
		[pk_towel_stack, 23.8, 0.0, 17.25, 20.0],
		# Toilet path: a pushchair, a scooter and a ball left against the rose garden hedge
		[pk_stroller, 7.3, 0.0, -13.6, 95.0], [pk_scooter, 8.3, 0.0, -13.45, 12.0], [pk_sports_bag, 9.1, 0.0, -13.4, -18.0],
		[4, 9.9, 0.0, -13.5, 0.0], [6, 10.8, 0.0, -13.4, 4.0],
		# Story circle on the west lawn: stumps round a pile of books
		[38, -27.6, 0.0, -11.2, 10.0], [38, -26.0, 0.0, -12.5, -20.0], [38, -27.9, 0.0, -13.3, 35.0], [38, -25.9, 0.0, -10.2, 0.0],
		[pk_book_pile, -26.8, 0.0, -11.8, 25.0], [pk_teddy_bear, -27.2, 0.0, -12.3, 130.0], [pk_cushion, -26.5, 0.0, -11.1, -12.0],
		# East cross path: a bench with its bin, a pushchair and a bag
		[37, 10.0, 0.0, -3.3, 0.0], [6, 11.4, 0.0, -3.35, 3.0], [pk_stroller, 8.5, 0.0, -3.4, 80.0], [pk_sports_bag, 10.4, 0.49, -3.3, -10.0],
		[pk_skateboard, 12.2, 0.0, -2.8, 40.0],
		# Park entrance: a second bench by the west low wall
		[37, -8.1, 0.0, 29.2, 180.0]
	])
	marks.append([Rect2(2.9, -20.7, 2.4, 1.7), Color(0.78, 0.25, 0.22)]) # the north lawn blanket
	_off_seats(fixed)

	return {
		"name": "Playground",
		"desc": "Big outdoor park: playground, picnic lawn, garden, duck pond and sports court.",
		"outside_name": "Park lawn",
		"half": 30.0, "seed": 20261211, "wall_h": 2.6,
		"floor_color": grass, "wall_color": Color(0.24, 0.42, 0.2),
		"floor_mat": "grass", "wall_mat": "grass",
		"sky_top": Color(0.3, 0.55, 0.9), "sky_horizon": Color(0.78, 0.85, 0.92),
		"sun_rot": Vector3(-35, 40, 0), "sun_color": Color(1.0, 0.92, 0.78),
		"prop_spawn": Vector3(0, 1, 0), "hunter_spawn": Vector3(18, 1, -19),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (436 decoys, open park); the game adds 10 s per prop above 4.
		"hunt_time": 160.0,
		"spawn_pairs": [
			[Vector3(-9.5, 1, 4.5), Vector3(20.5, 1, 24.5)],
			[Vector3(20.5, 1, 14.5), Vector3(-19.5, 1, -11.5)],
			[Vector3(8.5, 1, -15.5), Vector3(-23.5, 1, -1.5)],
			[Vector3(0.5, 1, -3.5), Vector3(28.5, 1, 8.5)],
		],
		"tints": tints,
		"checker": checker,
		"floor_marks": marks,
		"walls": [],
		"gaps": [[Vector2(-7.1, -15.0), 1.2, "x", "kiosk staff door"], [Vector2(18.0, -16.0), 1.6, "x", "toilet block door"],
			[Vector2(15.55, -19.65), 1.1, "x", "left stall"], [Vector2(18.0, -19.65), 1.1, "x", "middle stall"],
			[Vector2(20.45, -19.65), 1.1, "x", "right stall"], [Vector2(25.0, -14.6), 1.8, "x", "yard gate"],
			[Vector2(27.7, -24.4), 2.0, "x", "tool shed"], [Vector2(-22.0, 7.8), 1.8, "x", "garden arch"],
			[Vector2(-16.2, 16.0), 4.0, "z", "garden beds, east side"], [Vector2(-13.0, -6.2), 4.0, "x", "picnic lawn, south side"],
			[Vector2(0.0, 25.7), 5.0, "x", "park gate"]],
		"blocks": blocks,
		"platforms": platforms,
		"ramps": ramps,
		"fixed_decoys": fixed,
		"rooms": [],
		"room_names": [
			[Rect2(3.0, 16.0, 15.6, 3.0), "Parents' benches", -1.0, 10.0],
			[Rect2(-16.0, 4.0, 13.5, 12.0), "Family picnic", -1.0, 10.0],
			[Rect2(5.6, -12.9, 11.0, 8.0), "Rose garden", -1.0, 10.0],
			[Rect2(7.0, 26.6, 9.5, 3.2), "Bike park", -1.0, 10.0],
			[Rect2(14, -22, 8, 6), "Toilet block", -1.0, 10.0],
			[Rect2(22.5, -28.5, 7, 14), "Maintenance yard", -1.0, 10.0],
			[Rect2(19.6, 2, 9.2, 16), "Sports court", -1.0, 10.0],
			[Rect2(16, 22, 10, 6), "Duck pond", -1.0, 10.0],
			[Rect2(2.5, 2.5, 15.5, 13.5), "Playground", -1.0, 10.0],
			[Rect2(-24, -20, 20, 14), "Picnic lawn", -1.0, 10.0],
			[Rect2(-28, 8, 12, 20), "Garden beds", -1.0, 10.0],
			[Rect2(-15, 18, 12, 10), "South lawn", -1.0, 10.0],
			[Rect2(-4.5, 22, 9, 8), "Park entrance", -1.0, 10.0],
			[Rect2(2.5, -21, 11.5, 8), "North lawn", -1.0, 10.0], # was Rect2(3, -13, 15, 9): under the rose garden
		],
		# Night lamps on the path edges (the generic grid stood bare poles in the middle of the
		# main path and in the garden's pots).
		"night_lamps": [
			[Vector3(-2.9, 2.7, -16.5), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(-18.6, 2.7, 2.4), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(18.6, 2.7, -2.4), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(-2.9, 2.7, 20.0), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(-15.5, 2.7, 20.5), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(4.9, 2.7, -13.4), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(26.2, 2.7, -2.8), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(-27.0, 2.7, -2.8), Color(1.0, 0.93, 0.78), 15.0, 2.1],
			[Vector3(8.5, 2.7, -19.2), Color(1.0, 0.93, 0.78), 15.0, 2.1],
		],
		"lights": lights,
		"wall_panels": panels,
		"windows": windows,
		"signs": signs,
		"solids": solid_extra,
		# invisible caps over the 2.6 m boundary hedge: from the yard shed roof a hunter could get
		# onto it and walk the whole map edge (and drop into the closed meadow)
		"barriers": [
			[Vector3(0, 7.0, 30.0), Vector3(60.0, 8.8, 0.5)],
			[Vector3(0, 7.0, -30.0), Vector3(60.0, 8.8, 0.5)],
			[Vector3(-30.0, 7.0, 0), Vector3(0.5, 8.8, 60.0)],
			[Vector3(30.0, 7.0, 0), Vector3(0.5, 8.8, 60.0)],
			# and over the yard hedge by the shed, where a prop could balance out of sight
			[Vector3(29.56, 3.1, -22.1), Vector3(0.67, 3.8, 15.4)],
			[Vector3(26.2, 3.1, -29.1), Vector3(7.2, 3.8, 1.55)],
		],
		"ceiling_lights": ceiling,
		"shelf_dressing": shelf,
		"railings": rail_extra,
		"trees": tree_defs,
		"bushes": bush_defs,
		"scatter_blockers": blockers,
	}
