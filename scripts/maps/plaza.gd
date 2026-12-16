extends MapBuilder
## Map 10 (1.33.0): Old Town Plaza, made for Bomb (and Team Deathmatch, Hold the Room). A warm old European town on a summer
## afternoon: the attackers come up Station Road in the south; the defenders start in the Town Hall in the north. Site A is
## Fountain Square in the west (the stone fountain, the cafe's tables); Site B is the Market Courtyard in the east (the stalls,
## the flower cart, the paper kiosk). Mid splits in two heights: up the steps onto the Clocktower Terrace and through the arch
## under the clock, or down below it through the Wine Cellar, which comes out into the side streets. Rue des Arches (a
## colonnade) and Cooper's Row run up either side. Close corners for flashes and quiet defuses. Defenders get to both sites
## about 3 s first (tools/bomb_sites.gd).
## (1.35.0) Laid out again to play like a classic tactical bomb map: A Long up Rue des Arches through the gatehouse gates
## (Long Doors) to a wide way into Site A; Mid up the steps to the terrace (an open balcony over A, a door and a window
## onto B) or down through the cellar; B through the Passage du Tonnelier (Cooper's Row roofed over: two corners and a
## narrow B door). Both sites have cover to play round: the cafe's raised terrace, crate stacks, low walls, a loading dock.

const HH := 9.0 # m: the town's houses
const TH := 5.0 # the Town Hall's hall
const CELLAR := 3.0 # the Wine Cellar's ceiling (the terrace's floor is on it)
const TERRACE := 3.2 # the Clocktower Terrace
const TUN := 3.4 # (1.35.0) the Passage du Tonnelier's ceiling (Cooper's Row roofed over: B's tunnels)
const LONG_Z := 18.0 # (1.35.0) the gatehouse across Rue des Arches (Long Doors) ...
const LONG_X := -15.6 # ...and its gates
const WC := Color(0.86, 0.78, 0.62)
const WM := "plaster"
const MD := "res://assets/maps/plaza/" # the town's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"fountain": Vector3(6.0, 4.86, 6.01), "cafe": Vector3(2.21, 2.6, 1.67), "market": Vector3(3.6, 3.41, 2.74),
	"barrels": Vector3(2.4, 1.5, 1.1), "streetlamp": Vector3(1.13, 4.21, 0.64), "flowercart": Vector3(2.4, 2.16, 1.65),
	"kiosk": Vector3(2.72, 3.2, 1.83), "planter": Vector3(1.36, 2.2, 1.36),
	"crates": Vector3(1.05, 1.7, 0.88), "van": Vector3(3.73, 2.3, 1.86), # (1.35.0)
}
const ATT := Vector3(0, 1, 32.0) # the attackers' start (Station Road)
const DEF := Vector3(0, 1, -31.0) # the defenders' (the Town Hall)
const PLASTER := [Color(0.88, 0.72, 0.46), Color(0.82, 0.5, 0.36), Color(0.9, 0.86, 0.74), Color(0.66, 0.7, 0.56),
	Color(0.92, 0.8, 0.62), Color(0.76, 0.58, 0.44)]
const SHUTTER := [Color(0.22, 0.38, 0.3), Color(0.3, 0.42, 0.55), Color(0.5, 0.26, 0.2)]
const LAMP := Color(1.0, 0.84, 0.6)


static func def() -> Dictionary:
	var cobble := Color(0.56, 0.52, 0.46)
	var stone := Color(0.78, 0.72, 0.6)
	var iron := Color(0.14, 0.15, 0.14)
	var p := ZKit.Plan.new()
	ZKit.exact = true # (walls keep their own heights)

	var station := Rect2(-12, 24, 24, 14)
	var via := Rect2(-6, 2, 12, 22)
	var rue := Rect2(-24, -6, 12, 44)
	var cooper := Rect2(12, -6, 12, 44)
	var mid := Rect2(-12, -12, 24, 14) # the Wine Cellar, the terrace over it
	var square := Rect2(-12, -26, 24, 14)
	var hall := Rect2(-12, -38, 24, 12)
	var site_a := Rect2(-38, -38, 26, 32)
	var site_b := Rect2(12, -38, 26, 32)

	# ---------------------------------------------------------------- the town's edge is the map's own (half 38): house fronts all round
	# Station Road into the side streets, the side streets into the sites (archways)
	for s: float in [-1.0, 1.0]:
		ZKit.run(p, "z", s * 12.0, 24.0, 38.0, HH, WC, WM, [], [], 1.0, 0.3, Color(0.24, 0.17, 0.11), [[31.0, 5.0, 4.4]])
		ZKit.run(p, "x", -6.0, -24.0 if s < 0 else 12.0, -12.0 if s < 0 else 24.0, HH, WC, WM, [], [], 1.0, 0.3,
			Color(0.24, 0.17, 0.11), [_site_arch(s)])
		# the Town Hall Square onto the sites (an archway each side), the Town Hall's side doors
		ZKit.run(p, "z", s * 12.0, -26.0, -12.0, HH, WC, WM, [], [], 1.0, 0.3, Color(0.24, 0.17, 0.11), [[-19.0, 3.2, 3.8]]) # (under 3.9 m: no opening at the terrace's height)
		ZKit.run(p, "z", s * 12.0, -38.0, -26.0, HH, WC, "brick", [[-31.0, 2.4]])
		# the Wine Cellar's side doors into the side streets (its walls stop under the terrace)
		ZKit.run(p, "z", s * 12.0, -12.0, 2.0, CELLAR, stone, "block", [[-1.0, 2.2]])
	ZKit.run(p, "x", -26.0, -12.0, 12.0, HH, WC, "brick", [[-6.0, 2.4], [0.0, 3.0], [6.0, 2.4]]) # the Town Hall's front
	ZKit.run(p, "x", 2.0, -12.0, 12.0, CELLAR, stone, "block", [[-4.5, 2.2], [4.5, 2.2]]) # the cellar's doors off Via Centrale
	ZKit.run(p, "x", -12.0, -12.0, 12.0, CELLAR, stone, "block") # (its back, under the terrace's north steps)
	ZKit.ceiling(p, hall, TH, Color(0.9, 0.86, 0.78), "ceiling", 3.0, Color(0.36, 0.26, 0.18))
	p.solids.append([Vector3(0, (CELLAR + TERRACE) * 0.5, -5.0), Vector3(24.0, TERRACE - CELLAR, 14.0), stone, "block"]) # the terrace over the cellar
	_long_doors(p, stone, iron)
	_passage(p, stone, iron)
	_b_window(p, stone, iron)

	# ---------------------------------------------------------------- floors
	ZKit.floor_of(p, station, cobble, "block")
	ZKit.floor_of(p, via, cobble.lightened(0.04), "block")
	ZKit.floor_of(p, rue, cobble.darkened(0.03), "block")
	ZKit.floor_of(p, cooper, cobble.darkened(0.05), "block")
	ZKit.floor_of(p, mid, Color(0.42, 0.3, 0.24), "brick")
	ZKit.floor_of(p, square, Color(0.7, 0.64, 0.54), "block")
	ZKit.floor_of(p, hall, Color(0.62, 0.56, 0.48), "tile")
	ZKit.floor_of(p, site_a, Color(0.64, 0.6, 0.52), "block")
	ZKit.floor_of(p, site_b, Color(0.6, 0.55, 0.47), "block")

	# ---------------------------------------------------------------- the houses (solid blocks with their fronts dressed)
	_row(p, Rect2(-38, -5.7, 14, 43.65), [1.0], 4, 0) # west of Rue des Arches (its fronts face +x)
	_row(p, Rect2(24, -5.7, 14, 43.65), [-1.0], 4, 2)
	_row(p, Rect2(-12, 2.0, 6, 22.0), [1.0, -1.0], 2, 1) # either side of Via Centrale (fronts on both streets)
	_row(p, Rect2(6, 2.0, 6, 22.0), [-1.0, 1.0], 2, 3)

	_station(p, stone, iron)
	_terrace(p, stone, iron)
	_cellar(p, stone, iron)
	_town_hall(p, stone, iron)
	_fountain_square(p, stone, iron)
	_market(p, stone, iron)
	_side_streets(p, stone, iron)
	_town_edge(p, stone, iron)
	_deliveries(p)

	ZKit.exact = false
	return {
		"name": "Old Town Plaza",
		"desc": "Bomb: a warm old town square. Fountain Square, the Clocktower Terrace over the Wine Cellar, the Market Courtyard.",
		"modes": [PH.Mode.BOMB, PH.Mode.TDM, PH.Mode.ROOM],
		"outside_name": "the old town",
		"half": 38.0, "spot_half": 37.0, "levels": [0.0, TERRACE], "seed": 20261220, "wall_h": HH, "boundary_h": HH, # (the house fronts along the edge stand over it)
		"floor_color": cobble, "wall_color": WC,
		"floor_mat": "block", "wall_mat": WM,
		"wainscot_color": Color(0.6, 0.5, 0.4), "trim_color": Color(0.36, 0.26, 0.18), "trim_mat": "wood",
		"sky_top": Color(0.32, 0.52, 0.85), "sky_horizon": Color(0.92, 0.86, 0.76),
		"sun_rot": Vector3(-38, 52, 0), "sun_color": Color(1.0, 0.9, 0.74),
		"amb_out": "amb_plaza_loop",
		"prop_spawn": ATT, "hunter_spawn": DEF,
		"spawn_pairs": [[ATT, DEF], [Vector3(-18, 1, 30.0), Vector3(25, 1, -28.0)], [Vector3(18, 1, 30.0), Vector3(-25, 1, -28.0)]],
		"tints": p.tints,
		"checker": [],
		"floor_marks": p.marks,
		"walls": p.walls,
		"solids": p.solids,
		"blocks": p.blocks,
		"wall_panels": p.panels,
		"lit_panels": p.lit,
		"doorways": p.doorways,
		"ramps": p.ramps,
		"beams": p.beams,
		"lights": p.lights,
		"hang_lights": p.hang,
		"arts": p.arts,
		"signs": p.signs,
		"trees": p.trees,
		"bushes": p.bushes,
		"railings": p.railings,
		"set_dressing": p.dressing,
		"models": p.models,
		"barriers": p.barriers,
		"closed_outside": true,
		"night_lamps": [],
		"rooms": [],
		"room_names": [
			[hall, "Town Hall", -1.0, TH], [mid, "Clocktower Terrace", CELLAR - 0.1, 30.0], [mid, "Wine Cellar", -1.0, CELLAR - 0.1],
			[site_a, "Fountain Square", -1.0, 30.0], [site_b, "Market Courtyard", -1.0, 30.0], [square, "Town Hall Square", -1.0, 30.0],
			[station, "Station Road", -1.0, 30.0], [via, "Via Centrale", -1.0, 30.0],
			[Rect2(rue.position.x, rue.position.y, rue.size.x, LONG_Z - rue.position.y), "Rue des Arches", -1.0, 30.0],
			[Rect2(rue.position.x, LONG_Z, rue.size.x, rue.end.y - LONG_Z), "Gate Yard", -1.0, 30.0],
			[Rect2(cooper.position.x, cooper.position.y, cooper.size.x, 30.0), "Passage du Tonnelier", -1.0, TUN],
			[Rect2(cooper.position.x, 24.0, cooper.size.x, 14.0), "Cooper's Yard", -1.0, 30.0],
		],
	}


# ---------------------------------------------------------------------------------------------------------------- pieces

static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0) -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale)


static func _tag(p: ZKit.Plan, at: Vector3, yaw: float, text: String, size: float, board: Color) -> void:
	p.signs.append([at, yaw, text, size, board])


## A street lamp and its light.
static func _street_lamp(p: ZKit.Plan, at: Vector3, energy := 0.6) -> void:
	_m(p, "streetlamp", at, 0.0)
	p.lights.append([at + Vector3(0, 3.6, 0), LAMP, 10.0, energy, false])


## A row of `n` houses along z filling `r` (solid, each its own colour and height), fronts dressed on each side in `faces`
## (+1: the front looks along +x, -1: along -x): shuttered windows on two floors, a door, a cornice.
static func _row(p: ZKit.Plan, r: Rect2, faces: Array, n: int, seed: int) -> void:
	var long := r.size.y # (the rows run along z)
	for i in n:
		var z0 := r.position.y + long * float(i) / n
		var z1 := r.position.y + long * float(i + 1) / n
		var c: Color = PLASTER[(i + seed * 2) % PLASTER.size()]
		var h := HH + float((i * 7 + seed * 3) % 3) * 0.6
		p.blocks.append({"r": Vector4(r.get_center().x, (z0 + z1) * 0.5, r.size.x, z1 - z0 - 0.04), "h": h, "color": c, "mat": "plaster"})
		for face: float in faces:
			_front(p, r.get_center().x + face * (r.size.x * 0.5 + 0.03), face, z0, z1, h, c, i, seed)


static func _front(p: ZKit.Plan, fx: float, face: float, z0: float, z1: float, h: float, c: Color, i: int, seed: int) -> void:
	p.panels.append([Vector3(fx, h - 0.25, (z0 + z1) * 0.5), Vector3(0.24, 0.3, z1 - z0), c.darkened(0.25), "block"]) # the cornice
	p.panels.append([Vector3(fx, 0.45, (z0 + z1) * 0.5), Vector3(0.12, 0.9, z1 - z0), c.darkened(0.35), "block"]) # the plinth
	var sh: Color = SHUTTER[(i + seed) % SHUTTER.size()]
	var wins := maxi(int((z1 - z0) / 3.2), 1)
	for w in wins:
		var z := z0 + (z1 - z0) * (w + 0.5) / wins
		for y: float in [4.4, 7.0]:
			p.panels.append([Vector3(fx, y, z), Vector3(0.06, 1.5, 0.9), Color(0.12, 0.14, 0.16), "glass"])
			for s: float in [-0.68, 0.68]:
				p.panels.append([Vector3(fx + face * 0.02, y, z + s), Vector3(0.06, 1.5, 0.42), sh, "wood"])
			p.panels.append([Vector3(fx + face * 0.12, y - 0.85, z), Vector3(0.24, 0.12, 1.2), c.darkened(0.3), "block"]) # the sill
			if (w + i + int(y)) % 3 == 0: # a window box of flowers
				p.panels.append([Vector3(fx + face * 0.2, y - 0.7, z), Vector3(0.3, 0.28, 1.0), Color(0.42, 0.26, 0.16), "wood"])
				p.panels.append([Vector3(fx + face * 0.22, y - 0.48, z), Vector3(0.26, 0.18, 0.95), Color(0.75, 0.2, 0.3), "fabric"])
	if i % 2 == 0: # a front door
		var dz := (z0 + z1) * 0.5
		p.panels.append([Vector3(fx, 1.2, dz), Vector3(0.08, 2.4, 1.3), sh.darkened(0.3), "wood"])
		p.panels.append([Vector3(fx, 2.55, dz), Vector3(0.12, 0.3, 1.6), c.darkened(0.3), "block"])


const SHOPS := ["BOULANGERIE", "PHARMACIE", "TABAC - PRESSE", "LIBRAIRIE", "FROMAGERIE", "QUINCAILLERIE", "BOUCHERIE", "HORLOGERIE"]
const ROOF := Color(0.55, 0.27, 0.18) # the terracotta tiles


## (1.33.1 polish) The town's edge: the map's own border was blank beige over the squares. Tall house fronts along every part a
## player can see (the sites, the ends of the side streets, Station Road beside the station), each its own colour and height, a
## shop on the ground floor, shutters, balconies, a tiled roof with chimneys; washing on lines between some of them.
static func _town_edge(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	# [the wall's axis, where it is, from, to, its face (+1/-1), houses, first shop, the shop to leave out (the cafe)]
	for e: Array in [["z", -38.0, -38.0, -6.0, 1.0, 3, 0, -99.0], ["x", -38.0, -38.0, -12.0, 1.0, 3, 3, -25.0],
			["z", 38.0, -38.0, -6.0, -1.0, 3, 1, -99.0], ["x", -38.0, 12.0, 38.0, 1.0, 3, 5, -99.0],
			["x", 38.0, -24.0, -12.0, -1.0, 1, 2, -99.0], ["x", 38.0, 12.0, 24.0, -1.0, 1, 6, -99.0],
			["x", 38.0, -12.0, -7.0, -1.0, 1, 4, -99.0], ["x", 38.0, 7.0, 12.0, -1.0, 1, 7, -99.0]]:
		var n: int = e[5]
		for i in n:
			var a: float = float(e[2]) + (float(e[3]) - float(e[2])) * i / n
			var b: float = float(e[2]) + (float(e[3]) - float(e[2])) * (i + 1) / n
			var k: int = int(e[6]) + i
			var shop: String = "" if (a < float(e[7]) and b > float(e[7])) or b - a < 6.0 else SHOPS[k % SHOPS.size()]
			# (from the outer wall's inner face: it is 0.5 thick)
			_tall_front(p, e[0], float(e[1]) + float(e[4]) * 0.25, a, b, float(e[4]), HH + 1.4 + float((k * 5) % 4) * 0.8, k, shop, iron)
	# the town's own walls between the streets and the squares (blank plaster too): house fronts on each side a player sees
	var arch := [[31.0, 5.0, 4.4]]
	for sd: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			_dress(p, "z", sd * 12.0, 24.0, 38.0, f, HH, arch, 10 + int(sd + f + 2.0)) # Station Road and the side streets' ends
			_dress(p, "x", -6.0, -24.0 if sd < 0 else 12.0, -12.0 if sd < 0 else 24.0, f, HH, [_site_arch(sd)], 14 + int(sd + f + 2.0)) # into the sites
			_dress(p, "z", sd * 12.0, -26.0, -12.0, f, HH, [[-19.0, 3.2, 3.8]], 18 + int(sd + f + 2.0)) # the Town Hall Square
		_dress(p, "z", sd * 12.0, -38.0, -26.0, sd, HH, [[-31.0, 2.4, ZKit.DOOR_TOP]], 22 + int(sd + 1.0), Color(0.84, 0.78, 0.66), [6.4]) # the Town Hall's sides
	_dress(p, "x", -26.0, -12.0, 12.0, 1.0, HH, [[-6.0, 2.4, ZKit.DOOR_TOP], [0.0, 3.0, ZKit.DOOR_TOP], [6.0, 2.4, ZKit.DOOR_TOP]], 25,
		Color(0.86, 0.8, 0.68), [6.6], 0.01) # its front
	# the Town Hall's attic over its roof (the border showed above it), a clock in its gable
	_edge_panel(p, "x", -38.0, 0.0, 1.0, 0.03, (TH + HH + 2.2) * 0.5, 24.0, HH + 2.2 - TH, Color(0.86, 0.8, 0.7), "block")
	_edge_panel(p, "x", -38.0, 0.0, 1.0, 0.12, HH + 2.0, 24.6, 0.4, stone.darkened(0.2), "block")
	for x: float in [-8.0, -4.0, 4.0, 8.0]:
		_edge_panel(p, "x", -38.0, x, 1.0, 0.06, 8.0, 1.0, 1.8, Color(0.14, 0.16, 0.18), "glass")
	_edge_panel(p, "x", -38.0, 0.0, 1.0, 0.07, 8.2, 2.2, 2.2, Color(0.9, 0.88, 0.8), "painted")
	_edge_panel(p, "x", -38.0, 0.0, 1.0, 0.09, 8.2, 0.1, 0.9, Color(0.1, 0.1, 0.1), "metal") # its hands at ten to two
	_edge_panel(p, "x", -38.0, -0.3, 1.0, 0.09, 8.35, 0.7, 0.1, Color(0.1, 0.1, 0.1), "metal")
	# the station's attic over its front (the border's top showed above it)
	p.panels.append([Vector3(0, 8.9, 37.68), Vector3(14.0, 1.8, 0.1), Color(0.78, 0.7, 0.56), "block"])
	p.panels.append([Vector3(0, 9.85, 37.6), Vector3(14.6, 0.3, 0.3), stone.darkened(0.2), "block"])
	# washing on lines strung along some fronts between their windows (high over everyone's heads)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	for line: Array in [["z", -38.0, 1.0, -34.0, -27.0], ["x", -38.0, 1.0, 28.0, 35.0], ["z", 38.0, -1.0, -20.0, -13.0], ["x", -38.0, 1.0, -36.0, -31.0]]:
		var a0: float = line[3]
		var a1: float = line[4]
		_edge_panel(p, line[0], float(line[1]), (a0 + a1) * 0.5, float(line[2]), 1.1, 6.95, a1 - a0, 0.02, Color(0.85, 0.85, 0.8), "fabric", 0.02)
		for t in range(1, 8):
			var cloth: Color = [Color(0.92, 0.9, 0.85), Color(0.35, 0.45, 0.7), Color(0.8, 0.3, 0.28), Color(0.95, 0.85, 0.5)][rng.randi() % 4]
			var tall := rng.randf_range(0.45, 0.8)
			_edge_panel(p, line[0], float(line[1]), a0 + (a1 - a0) * t / 8.0, float(line[2]), 1.1, 6.95 - tall * 0.5, 0.55, tall, cloth, "fabric", 0.03)


## House fronts on one face of a town wall (`axis` at `line`, from `a` to `b`, facing `face`), `h` high, round its `holes`
## ([middle, width, top]: archways and doors): plaster in houses of their own colour, the cornice and its tiled eaves, shuttered
## windows on the floors over the arches, flower boxes, a door here and there. `base`: where the wall's face is off its line.
static func _dress(p: ZKit.Plan, axis: String, line: float, a: float, b: float, face: float, h: float, holes: Array, k: int,
		tint := Color(0, 0, 0, 0), rows: Array = [5.3, 7.5], base := 0.15) -> void:
	var n := maxi(int(round((b - a) / 7.0)), 1)
	for i in n:
		var a0 := a + (b - a) * i / n
		var a1 := a + (b - a) * (i + 1) / n
		var c: Color = tint if tint.a > 0.0 else PLASTER[(k * 3 + i * 5) % PLASTER.size()]
		var sh: Color = SHUTTER[(k + i) % SHUTTER.size()]
		# the plaster: full height where the wall is whole, over the top of each hole where it is not
		var cuts: Array = []
		for hole: Array in holes:
			var h0: float = float(hole[0]) - float(hole[1]) * 0.5
			var h1: float = float(hole[0]) + float(hole[1]) * 0.5
			if h1 > a0 and h0 < a1:
				cuts.append([maxf(h0, a0), minf(h1, a1), float(hole[2])])
		cuts.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		var at := a0
		for cut: Array in cuts + [[a1, a1, 0.0]]:
			if float(cut[0]) - at > 0.05:
				_edge_panel(p, axis, line, (at + float(cut[0])) * 0.5, face, base + 0.02, h * 0.5, float(cut[0]) - at, h, c, "plaster")
				_edge_panel(p, axis, line, (at + float(cut[0])) * 0.5, face, base + 0.08, 0.45, float(cut[0]) - at, 0.9, c.darkened(0.35), "block")
				if float(cut[0]) - at >= 3.0 and (k + i) % 2 == 0 and holes.size() < 2: # a front door
					_edge_panel(p, axis, line, (at + float(cut[0])) * 0.5, face, base + 0.06, 1.2, 1.2, 2.4, sh.darkened(0.3), "wood")
			if float(cut[1]) > float(cut[0]):
				_edge_panel(p, axis, line, (float(cut[0]) + float(cut[1])) * 0.5, face, base + 0.02, (float(cut[2]) + h) * 0.5,
					float(cut[1]) - float(cut[0]), h - float(cut[2]), c, "plaster")
			at = float(cut[1])
		_edge_panel(p, axis, line, (a0 + a1) * 0.5, face, base + 0.12, h - 0.2, a1 - a0, 0.4, c.darkened(0.3), "block", 0.24) # the cornice
		_edge_panel(p, axis, line, (a0 + a1) * 0.5, face, base + 0.2, h + 0.22, a1 - a0, 0.44, ROOF, "brick", 0.4) # the eaves
		var wins := maxi(int((a1 - a0) / 3.0), 1)
		for wi in wins:
			var u := a0 + (a1 - a0) * (wi + 0.5) / wins
			for y: float in rows:
				var clear := true
				for hole: Array in holes: # (no window over an arch's opening)
					if absf(u - float(hole[0])) < float(hole[1]) * 0.5 + 0.8 and y - 0.85 < float(hole[2]) + 0.3:
						clear = false
				if not clear:
					continue
				_edge_panel(p, axis, line, u, face, base + 0.04, y, 0.9, 1.5, Color(0.12, 0.14, 0.16), "glass")
				for sd: float in [-0.68, 0.68]:
					_edge_panel(p, axis, line, u + sd, face, base + 0.06, y, 0.42, 1.5, sh, "wood")
				_edge_panel(p, axis, line, u, face, base + 0.1, y - 0.85, 1.2, 0.12, c.darkened(0.3), "block", 0.18)
				if (wi + i + k + int(y)) % 3 == 0:
					_edge_panel(p, axis, line, u, face, base + 0.2, y - 0.7, 1.0, 0.28, Color(0.42, 0.26, 0.16), "wood", 0.28)
					_edge_panel(p, axis, line, u, face, base + 0.22, y - 0.48, 0.95, 0.18, [Color(0.75, 0.2, 0.3), Color(0.9, 0.6, 0.2), Color(0.85, 0.85, 0.9)][(k + i) % 3], "fabric", 0.24)


## A panel against the map's border on `axis` at `line`, its middle `u` along it, `out` m off it, facing `face`.
static func _edge_panel(p: ZKit.Plan, axis: String, line: float, u: float, face: float, out: float, y: float, along: float, h: float,
		c: Color, mat: String, thick := 0.04) -> void:
	if axis == "z":
		p.panels.append([Vector3(line + face * out, y, u), Vector3(thick, h, along), c, mat])
	else:
		p.panels.append([Vector3(u, y, line + face * out), Vector3(along, h, thick), c, mat])


## One tall house front against the border from `a` to `b`: plaster, a shop (or a door) under a striped awning, three or four
## floors of shuttered windows, a balcony, the cornice and its tiled roof, a chimney.
static func _tall_front(p: ZKit.Plan, axis: String, line: float, a: float, b: float, face: float, h: float, k: int, shop: String,
		iron: Color) -> void:
	var c: Color = PLASTER[(k * 4 + 1) % PLASTER.size()]
	var sh: Color = SHUTTER[k % SHUTTER.size()]
	var w := b - a
	var mid := (a + b) * 0.5
	var inset := 0.02 if axis == "z" else 0.03
	_edge_panel(p, axis, line, mid, face, inset, h * 0.5, w - 0.04, h, c, "plaster")
	_edge_panel(p, axis, line, mid, face, 0.1, 0.5, w - 0.04, 1.0, c.darkened(0.35), "block") # the plinth
	_edge_panel(p, axis, line, mid, face, 0.14, h - 0.2, w + 0.1, 0.4, c.darkened(0.3), "block", 0.28) # the cornice
	_edge_panel(p, axis, line, mid, face, 0.25, h + 0.25, w + 0.1, 0.5, ROOF, "brick", 0.5) # the roof's tiled eaves
	_edge_panel(p, axis, line, a + w * (0.25 + 0.5 * float(k % 2)), face, 0.45, h + 1.1, 0.9, 1.6, c.darkened(0.15), "brick", 0.9) # a chimney
	_edge_panel(p, axis, line, mid, face, 0.2, 3.7, w - 0.6, 0.16, c.darkened(0.25), "block", 0.2) # the band over the ground floor
	if shop != "": # the shopfront: its window, its door, a striped awning, its name
		_edge_panel(p, axis, line, mid - 1.0, face, 0.07, 1.65, minf(w - 3.6, 5.0), 2.3, Color(0.1, 0.12, 0.14), "glass")
		_edge_panel(p, axis, line, mid - 1.0, face, 0.09, 1.65, minf(w - 3.4, 5.2), 2.5, sh.darkened(0.2), "wood", 0.03)
		_edge_panel(p, axis, line, mid + minf(w - 3.6, 5.0) * 0.5 + 0.2, face, 0.08, 1.2, 1.1, 2.4, sh.darkened(0.35), "wood")
		for s in 5:
			var stripe: Color = Color(0.92, 0.9, 0.84) if s % 2 == 0 else [Color(0.7, 0.18, 0.16), Color(0.2, 0.36, 0.55), Color(0.2, 0.45, 0.3)][k % 3]
			_edge_panel(p, axis, line, mid - 1.0 + (s - 2) * minf(w - 3.0, 5.6) / 5.0, face, 0.6, 2.95, minf(w - 3.0, 5.6) / 5.0, 0.08, stripe, "fabric", 1.1)
		var at := Vector3(line + face * 0.12, 3.35, mid) if axis == "z" else Vector3(mid, 3.35, line + face * 0.12)
		var yaw := (90.0 if face > 0 else 270.0) if axis == "z" else (0.0 if face > 0 else 180.0)
		_tag(p, at, yaw, shop, 1.3, Color(0.16, 0.18, 0.2))
	elif w >= 6.0 or k % 2 == 0: # a front door
		_edge_panel(p, axis, line, mid, face, 0.07, 1.2, 1.3, 2.4, sh.darkened(0.3), "wood")
		_edge_panel(p, axis, line, mid, face, 0.12, 2.55, 1.6, 0.3, c.darkened(0.3), "block", 0.12)
	var wins := maxi(int(w / 3.0), 1)
	var rows: Array = [5.4, 8.0] if h < 11.4 else [5.4, 8.0, 10.6]
	for wi in wins:
		var u := a + w * (wi + 0.5) / wins
		for y: float in rows:
			_edge_panel(p, axis, line, u, face, 0.05, y, 0.9, 1.5, Color(0.12, 0.14, 0.16), "glass")
			for sd: float in [-0.68, 0.68]:
				_edge_panel(p, axis, line, u + sd, face, 0.07, y, 0.42, 1.5, sh, "wood")
			_edge_panel(p, axis, line, u, face, 0.12, y - 0.85, 1.2, 0.12, c.darkened(0.3), "block", 0.2) # the sill
			if y == 8.0 and (wi + k) % 2 == 0: # a balcony: its slab and its iron rail
				_edge_panel(p, axis, line, u, face, 0.4, y - 0.8, 1.6, 0.1, c.darkened(0.3), "block", 0.75)
				_edge_panel(p, axis, line, u, face, 0.76, y - 0.3, 1.6, 0.9, iron, "metal", 0.03)
			elif (wi + k + int(y)) % 3 == 0: # a window box of flowers
				_edge_panel(p, axis, line, u, face, 0.22, y - 0.7, 1.0, 0.28, Color(0.42, 0.26, 0.16), "wood", 0.3)
				_edge_panel(p, axis, line, u, face, 0.24, y - 0.48, 0.95, 0.18, [Color(0.75, 0.2, 0.3), Color(0.9, 0.6, 0.2), Color(0.85, 0.85, 0.9)][k % 3], "fabric", 0.26)


## Station Road: the old railway station's front closes the south end; a bench, planters, the station clock.
static func _station(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	p.panels.append([Vector3(0, 4.0, 37.68), Vector3(14.0, 8.0, 0.1), Color(0.8, 0.72, 0.58), "block"])
	for x: float in [-4.0, 0.0, 4.0]: # its tall arched windows (shut)
		p.panels.append([Vector3(x, 2.6, 37.6), Vector3(2.2, 4.4, 0.06), Color(0.16, 0.2, 0.22), "glass"])
	_tag(p, Vector3(0, 6.2, 37.58), 180.0, "GARE CENTRALE", 3.0, Color(0.2, 0.25, 0.3))
	_m(p, "planter", Vector3(-9.0, 0, 36.6), 0.0)
	_m(p, "planter", Vector3(9.0, 0, 36.6), 0.0)
	p.blocks.append({"r": Vector4(-6.5, 25.0, 3.0, 0.7), "h": 0.48, "color": Color(0.4, 0.3, 0.2), "mat": "wood"}) # a bench
	_street_lamp(p, Vector3(-10.8, 0, 26.0))
	_street_lamp(p, Vector3(10.8, 0, 26.0))
	_m(p, "flowercart", Vector3(7.0, 0, 30.5), -20.0)


## The Clocktower Terrace (mid, upper): steps up from Via Centrale, the clock tower with its arch over the steps down to the
## Town Hall Square, steps down into each site, balustrades along the edges.
static func _terrace(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	var step := Color(0.72, 0.66, 0.56)
	p.ramps.append({"pos": Vector3(0, TERRACE * 0.5, 5.5), "size": Vector3(4.0, 0.25, 7.7), "rot": Vector3(24.6, 0, 0), "color": step, "mat": "block"})
	p.ramps.append({"pos": Vector3(0, TERRACE * 0.5, -15.5), "size": Vector3(4.0, 0.25, 7.7), "rot": Vector3(-24.6, 0, 0), "color": step, "mat": "block"})
	p.ramps.append({"pos": Vector3(-15.5, TERRACE * 0.5, -8.0), "size": Vector3(7.7, 0.25, 2.4), "rot": Vector3(0, 0, 24.6), "color": step, "mat": "block"})
	p.ramps.append({"pos": Vector3(15.5, TERRACE * 0.5, -8.0), "size": Vector3(7.7, 0.25, 2.4), "rot": Vector3(0, 0, -24.6), "color": step, "mat": "block"})
	# (1.35.1) masonry under each flight (they were thin slabs in the air, seen from the street like floating stairs):
	# thin courses stepping up under the slab, each topped a little below the tread so none ever stands proud of it
	for f: Array in [[Vector2(0, 9.0), Vector2(0, -1), 4.0], [Vector2(0, -19.0), Vector2(0, 1), 4.0],
			[Vector2(-19.0, -8.0), Vector2(1, 0), 2.4], [Vector2(19.0, -8.0), Vector2(-1, 0), 2.4]]:
		var foot: Vector2 = f[0]
		var up: Vector2 = f[1]
		var wide: float = float(f[2]) - 0.04
		var run := 7.7 * cos(deg_to_rad(24.6))
		for k in 16: # courses 0.2 high, laid one on another (never overlapping), each starting where the tread clears it
			var top := (k + 1) * 0.2
			var from := (top + 0.03 - 0.137) * run / TERRACE
			if from >= run - 0.05:
				break
			var mid := foot + up * (from + run) * 0.5
			var size := Vector3(run - from, 0.2, wide) if up.x != 0.0 else Vector3(wide, 0.2, run - from)
			p.solids.append([Vector3(mid.x, top - 0.1, mid.y), size, step.darkened(0.08), "block"])
	var t := TERRACE
	for r: Array in [[Vector3(-11.9, t, 1.9), Vector3(-2.1, t, 1.9)], [Vector3(2.1, t, 1.9), Vector3(11.9, t, 1.9)],
			[Vector3(-11.9, t, 1.9), Vector3(-11.9, t, -6.7)], [Vector3(-11.9, t, -9.3), Vector3(-11.9, t, -11.9)],
			[Vector3(11.9, t, 1.9), Vector3(11.9, t, -6.7)], [Vector3(11.9, t, -9.3), Vector3(11.9, t, -11.9)],
			[Vector3(-11.9, t, -11.9), Vector3(-3.6, t, -11.9)], [Vector3(3.6, t, -11.9), Vector3(11.9, t, -11.9)]]:
		p.railings.append([r[0], r[1], stone])
	# the clock tower: two thick piers either side of the arch, solid above it, a belfry and a cap
	for x: float in [-3.0, 3.0]:
		p.solids.append([Vector3(x, (t + 16.0) * 0.5, -8.5), Vector3(1.0, 16.0 - t, 6.0), Color(0.8, 0.7, 0.54), "block"])
	p.solids.append([Vector3(0, (t + 3.2 + 15.0) * 0.5, -8.5), Vector3(5.0, 15.0 - t - 3.2, 6.0), Color(0.8, 0.7, 0.54), "block"])
	p.solids.append([Vector3(0, 16.3, -8.5), Vector3(7.4, 0.6, 6.8), Color(0.55, 0.36, 0.28), "block"]) # the cornice under the cap
	p.solids.append([Vector3(0, 17.4, -8.5), Vector3(5.0, 1.6, 4.6), Color(0.45, 0.28, 0.2), "brick"]) # the cap
	for z: float in [-5.44, -11.56]: # the clock faces, both sides
		var n := 1.0 if z > -8.5 else -1.0
		p.lit.append([Vector3(0, 12.5, z), Vector3(2.4, 2.4, 0.05), Color(0.96, 0.92, 0.8), 1.2])
		p.panels.append([Vector3(0, 12.95, z + n * 0.04), Vector3(0.12, 0.9, 0.03), iron, "metal"]) # the hands (ten to two)
		p.panels.append([Vector3(0.3, 12.65, z + n * 0.05), Vector3(0.7, 0.1, 0.03), iron, "metal"])
		_tag(p, Vector3(0, 7.2, z + n * 0.06), 0.0 if n > 0 else 180.0, "TEMPUS FUGIT", 1.6, Color(0.55, 0.4, 0.28))
	_street_lamp(p, Vector3(-10.5, t, 0.8), 0.5)
	_street_lamp(p, Vector3(10.5, t, 0.8), 0.5)
	_m(p, "planter", Vector3(-6.0, t, -10.8), 0.0)
	_m(p, "planter", Vector3(6.0, t, -10.8), 0.0)
	_m(p, "cafe", Vector3(-7.5, t, -3.0), 15.0)


## The Wine Cellar (mid, lower): brick under the terrace, barrels racked along the walls, the tower's footings, low lamps.
static func _cellar(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	for c: Vector2 in [Vector2(-3.0, -11.0), Vector2(3.0, -11.0), Vector2(-3.0, -6.0), Vector2(3.0, -6.0)]:
		p.solids.append([Vector3(c.x, CELLAR * 0.5, c.y), Vector3(1.0, CELLAR, 1.0), Color(0.5, 0.36, 0.28), "brick"])
	for at: Array in [[Vector3(-9.5, 0, -11.2), 0.0], [Vector3(-6.5, 0, -11.2), 0.0], [Vector3(6.5, 0, -11.2), 0.0], [Vector3(9.5, 0, -11.2), 0.0],
			[Vector3(-8.0, 0, 1.2), 180.0], [Vector3(8.0, 0, 1.2), 180.0], [Vector3(0, 0, -3.5), 90.0]]:
		_m(p, "barrels", at[0], float(at[1]))
	for x: float in [-7.0, 0.0, 7.0]:
		p.hang.append([Vector3(x, CELLAR - 0.7, -5.0), LAMP, 7.0, 0.55, CELLAR])
	_tag(p, Vector3(0, 2.3, 1.83), 180.0, "CAVE DU BEFFROI", 1.8, Color(0.4, 0.2, 0.18))
	# (1.35.1) its ceiling was the terrace's pale paving seen from under it: limewashed plaster gone dark, oak beams across
	p.panels.append([Vector3(0, CELLAR - 0.03, -5.0), Vector3(23.9, 0.02, 13.9), Color(0.55, 0.49, 0.42), "plaster"])
	for x: float in [-10.0, -6.5, -3.0, 0.5, 3.0, 6.5, 10.0]:
		if absf(x - 0.5) < 0.1:
			continue
		p.panels.append([Vector3(x, CELLAR - 0.16, -5.0), Vector3(0.3, 0.24, 13.9), Color(0.26, 0.17, 0.11), "wood"])


## The Town Hall (the defenders' start): a stone hall, its benches and notice boards; the square in front of it.
static func _town_hall(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	for x: float in [-7.0, 7.0]:
		p.blocks.append({"r": Vector4(x, -36.6, 4.0, 0.8), "h": 0.48, "color": Color(0.36, 0.26, 0.18), "mat": "wood"})
	p.blocks.append({"r": Vector4(0, -37.2, 4.0, 1.0), "h": 1.05, "color": Color(0.42, 0.3, 0.2), "mat": "wood"}) # the clerk's desk
	for x: float in [-6.0, 0.0, 6.0]:
		p.hang.append([Vector3(x, TH - 1.1, -32.0), LAMP, 9.0, 0.7, TH])
	_tag(p, Vector3(0, 4.2, -25.82), 0.0, "HOTEL DE VILLE", 3.0, Color(0.3, 0.26, 0.22))
	_tag(p, Vector3(0, 3.4, -37.72), 0.0, "LIBERTE - EGALITE", 1.8, Color(0.25, 0.3, 0.42))
	for x: float in [-9.0, 9.0]:
		_m(p, "planter", Vector3(x, 0, -24.8), 0.0)
	_street_lamp(p, Vector3(-10.8, 0, -13.2))
	_street_lamp(p, Vector3(10.8, 0, -13.2))


## Fountain Square (Site A): the fountain in the middle, the cafe's tables under the north wall, planters.
static func _fountain_square(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	_m(p, "fountain", Vector3(-26.0, 0, -24.0), 0.0)
	p.marks.append([Rect2(-31.0, -29.0, 10.0, 10.0), Color(0.74, 0.68, 0.56), 0.022, "block"]) # the paving round it
	# (1.35.0) the cafe's raised terrace in the north-west corner: a step up on two sides, its tables on it, a balustrade
	var deck := Color(0.7, 0.62, 0.5)
	p.blocks.append({"r": Vector4(-34.5, -34.5, 7.0, 7.0), "h": 1.1, "color": deck, "mat": "block"})
	p.blocks.append({"r": Vector4(-34.5, -30.5, 7.0, 1.0), "h": 0.55, "color": deck.darkened(0.08), "mat": "block"})
	p.blocks.append({"r": Vector4(-30.5, -34.5, 1.0, 7.0), "h": 0.55, "color": deck.darkened(0.08), "mat": "block"})
	p.railings.append([Vector3(-37.8, 1.1, -31.1), Vector3(-35.6, 1.1, -31.1), iron])
	p.railings.append([Vector3(-31.1, 1.1, -37.8), Vector3(-31.1, 1.1, -35.6), iron])
	for at: Array in [[Vector3(-34.0, 1.1, -35.0), 0.0], [Vector3(-33.0, 1.1, -32.6), 25.0], [Vector3(-17.5, 0, -33.5), -10.0], [Vector3(-35.0, 0, -12.0), 45.0]]:
		_m(p, "cafe", at[0], float(at[1]))
	_crates(p, Vector3(-30.2, 0, -16.2), 0.0) # the stack by the bomb site (the planter's corner)
	_crates(p, Vector3(-17.0, 0, -26.5), 90.0) # and one by the Town Hall Square's archway
	p.blocks.append({"r": Vector4(-24.0, -10.2, 5.0, 0.7), "h": 1.05, "color": stone, "mat": "block"}) # a low wall facing A Long
	p.blocks.append({"r": Vector4(-24.0, -10.2, 5.3, 0.9), "h": 0.12, "color": stone.darkened(0.15), "mat": "block"})
	p.panels.append([Vector3(-25.0, 3.4, -36.95), Vector3(9.0, 0.12, 1.6), Color(0.62, 0.16, 0.14), "fabric"]) # the cafe's awning
	_tag(p, Vector3(-25.0, 4.2, -37.72), 0.0, "CAFE DE LA FONTAINE", 2.4, Color(0.62, 0.16, 0.14))
	_m(p, "planter", Vector3(-20.0, 0, -16.0), 0.0)
	_m(p, "planter", Vector3(-36.6, 0, -20.0), 0.0)
	p.blocks.append({"r": Vector4(-15.5, -22.0, 1.2, 3.0), "h": 0.9, "color": stone, "mat": "block"}) # a stone trough
	p.marks.append([Rect2(-28.0, -19.0, 6.0, 6.0), Color(0.75, 0.2, 0.16), 0.024, "painted"]) # the site
	p.marks.append([Rect2(-27.6, -18.6, 5.2, 5.2), Color(0.64, 0.6, 0.52), 0.026, "block"])
	_tag(p, Vector3(-37.72, 3.4, -16.0), 90.0, "A - PLACE DE LA FONTAINE", 2.4, Color(0.75, 0.2, 0.16))
	_street_lamp(p, Vector3(-21.0, 0, -28.0))
	_street_lamp(p, Vector3(-36.8, 0, -8.0))


## The Market Courtyard (Site B): the stalls round three sides, the paper kiosk, the flower cart.
static func _market(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	_m(p, "market", Vector3(20.0, 0, -36.4), 180.0)
	_m(p, "market", Vector3(28.0, 0, -36.4), 180.0)
	_m(p, "market", Vector3(36.4, 0, -24.0), 90.0)
	_m(p, "market", Vector3(18.5, 0, -23.5), 0.0)
	_m(p, "kiosk", Vector3(35.6, 0, -9.5), 90.0, true, 1.2) # (taller than the terrace's level: no floor up there)
	_m(p, "flowercart", Vector3(16.5, 0, -12.5), 70.0)
	_m(p, "barrels", Vector3(29.0, 0, -13.5), 0.0)
	# (1.35.0) the market's loading dock in the north-east corner (a step up its front), crates on it and by the bomb site
	var dock := Color(0.5, 0.42, 0.36)
	p.blocks.append({"r": Vector4(34.5, -34.0, 7.0, 8.0), "h": 1.2, "color": dock, "mat": "brick"})
	p.blocks.append({"r": Vector4(30.5, -33.0, 1.0, 4.0), "h": 0.6, "color": dock.darkened(0.08), "mat": "block"})
	p.panels.append([Vector3(30.98, 1.16, -34.0), Vector3(0.06, 0.08, 8.0), Color(0.75, 0.6, 0.15), "painted"]) # its edge
	_crates(p, Vector3(35.6, 1.2, -36.0), 90.0)
	_crates(p, Vector3(29.8, 0, -17.8), 0.0)
	_crates(p, Vector3(20.4, 0, -15.2), 90.0)
	p.marks.append([Rect2(22.0, -19.0, 6.0, 6.0), Color(0.75, 0.2, 0.16), 0.024, "painted"])
	p.marks.append([Rect2(22.4, -18.6, 5.2, 5.2), Color(0.6, 0.55, 0.47), 0.026, "block"])
	_tag(p, Vector3(37.72, 3.4, -16.0), 270.0, "B - MARCHE COUVERT", 2.4, Color(0.75, 0.2, 0.16))
	for x: float in [16.0, 22.0, 30.0]: # bunting across the courtyard
		var end := -6.0 if x < 24.0 else -5.68 # (the arch wall's face; past x 24 the houses')
		p.beams.append([Vector3(x, 5.62, (-37.75 + end) * 0.5), Vector3(0.03, 0.03, end + 37.75), Color(0.2, 0.2, 0.2)]) # its wire, wall to wall
		for i in 6:
			p.lit.append([Vector3(x, 5.4, -36.0 + i * 5.6), Vector3(0.3, 0.4, 0.04),
				[Color(0.85, 0.2, 0.2), Color(0.95, 0.85, 0.3), Color(0.25, 0.45, 0.8)][(i + int(x)) % 3], 0.4])
	_street_lamp(p, Vector3(21.0, 0, -28.0))
	_street_lamp(p, Vector3(36.8, 0, -8.0))


## Rue des Arches (a colonnade along its west side) and Cooper's Row (the cooper's barrels and a wine shop).
static func _side_streets(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	var col := Color(0.86, 0.8, 0.68)
	var z := -2.0
	while z <= 34.0:
		p.solids.append([Vector3(-21.0, 2.0, z), Vector3(0.6, 4.0, 0.6), col, "block"])
		z += 4.5
	p.solids.append([Vector3(-22.5, 4.15, 16.0), Vector3(3.0, 0.3, 37.0), col.darkened(0.1), "block"]) # the colonnade's roof
	for zz: float in [4.0, 22.0]:
		p.hang.append([Vector3(-22.5, 3.3, zz), LAMP, 8.0, 0.5, 4.0])
	_tag(p, Vector3(-12.18, 4.8, 31.0), 270.0, "RUE DES ARCHES", 2.0, Color(0.25, 0.3, 0.42))
	for at: Array in [[Vector3(22.6, 0, 6.0), 90.0], [Vector3(22.6, 0, 13.0), 90.0], [Vector3(14.0, 0, 20.0), 0.0], [Vector3(22.6, 0, 28.0), 90.0]]:
		_m(p, "barrels", at[0], float(at[1]))
	p.panels.append([Vector3(23.4, 2.62, 9.5), Vector3(1.2, 0.1, 5.0), Color(0.3, 0.12, 0.16), "fabric"]) # the wine shop's awning (under the passage's beams)
	_tag(p, Vector3(23.82, 3.0, 9.5), 270.0, "VINS - TONNELLERIE", 1.4, Color(0.3, 0.12, 0.16))
	_tag(p, Vector3(12.18, 4.8, 31.0), 90.0, "RUE DU TONNELIER", 2.0, Color(0.25, 0.3, 0.42))
	_m(p, "cafe", Vector3(-15.0, 0, 14.0), 0.0)
	_m(p, "planter", Vector3(-13.0, 0, -4.4), 0.0)
	_m(p, "planter", Vector3(13.0, 0, 36.6), 0.0)
	for at: Vector3 in [Vector3(-13.0, 0, 6.0), Vector3(-13.0, 0, 24.5), Vector3(-1.0 - 4.2, 0, 12.0), Vector3(5.2, 0, 20.0)]:
		_street_lamp(p, at)


# ---------------------------------------------------------------------------------------------------------------- (1.35.0)

## The archway from a side street into a site: A Long's wide; B's a narrow door off to the east (out of the tunnel's line).
static func _site_arch(s: float) -> Array:
	return [-18.0, 7.0, 4.4] if s < 0.0 else [20.0, 2.8, 3.0]


## A stack of wooden crates (two on the floor, one on top), solid, with dark slats and a stencil.
static func _crates(p: ZKit.Plan, at: Vector3, yaw: float) -> void:
	var wood := Color(0.52, 0.38, 0.24)
	var along := Vector3(1.0, 0, 0) if absf(sin(deg_to_rad(yaw))) < 0.5 else Vector3(0, 0, 1.0)
	for k: float in [-0.62, 0.62]:
		var c := at + along * k
		p.blocks.append({"r": Vector4(c.x, c.z, 1.2, 1.2), "h": at.y + 1.15, "color": wood if k < 0 else wood.darkened(0.08), "mat": "wood"})
		for y: float in [0.35, 0.8]:
			p.panels.append([Vector3(c.x, at.y + y, c.z), Vector3(1.24, 0.06, 1.24), wood.darkened(0.35), "wood"])
	var top := at + along * -0.3
	p.blocks.append({"r": Vector4(top.x, top.z, 1.1, 1.1), "h": at.y + 2.2, "color": wood.lightened(0.05), "mat": "wood"})
	p.panels.append([Vector3(top.x, at.y + 1.7, top.z), Vector3(1.14, 0.06, 1.14), wood.darkened(0.35), "wood"])


## Long Doors: a gatehouse across Rue des Arches (1.2 m of stone, the house over it), one pair of gates, opened back against
## its south face; a lantern over the gates on each side, a name over them.
static func _long_doors(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	var gw := 3.2
	var gt := 3.6
	ZKit.cut(p, "x", LONG_Z, -24.0, -12.0, 1.2, 0.0, HH, [[LONG_X, gw, 0.0, gt]], Color(0.82, 0.72, 0.56), "block")
	for f: float in [-1.0, 1.0]:
		_dress(p, "x", LONG_Z, -24.0, -12.0, f, HH, [[LONG_X, gw, gt]], 30 + int(f + 1.0), Color(0, 0, 0, 0), [5.3, 7.5], 0.6)
		var fz := LONG_Z + f * 0.62
		# the arch's stone frame and keystone
		for sx: float in [-1.0, 1.0]:
			p.panels.append([Vector3(LONG_X + sx * (gw * 0.5 + 0.2), gt * 0.5, fz), Vector3(0.4, gt, 0.1), stone, "block"])
		p.panels.append([Vector3(LONG_X, gt + 0.2, fz), Vector3(gw + 0.8, 0.4, 0.1), stone, "block"])
		p.panels.append([Vector3(LONG_X, gt + 0.25, fz + f * 0.04), Vector3(0.5, 0.6, 0.1), stone.darkened(0.12), "block"])
		p.lights.append([Vector3(LONG_X + 2.4, gt + 0.4, LONG_Z + f * 1.0), LAMP, 8.0, 0.45, false])
		p.panels.append([Vector3(LONG_X + 2.4, gt + 0.4, LONG_Z + f * 0.75), Vector3(0.26, 0.4, 0.26), Color(1.0, 0.86, 0.6), "glass"])
	_tag(p, Vector3(LONG_X, gt + 1.4, LONG_Z + 0.68), 0.0, "PORTE DES ARCHES", 1.6, Color(0.3, 0.22, 0.16))
	_tag(p, Vector3(LONG_X, gt + 1.4, LONG_Z - 0.68), 180.0, "PORTE DES ARCHES", 1.6, Color(0.3, 0.22, 0.16))
	# the gates, opened back flat against the south face (iron-strapped oak)
	for sx: float in [-1.0, 1.0]:
		var gx := LONG_X + sx * (gw * 0.5 + 0.86)
		p.panels.append([Vector3(gx, gt * 0.48, LONG_Z + 0.7), Vector3(1.6, gt * 0.95, 0.12), Color(0.34, 0.22, 0.13), "wood"])
		for y: float in [0.5, 1.7, 2.9]:
			p.panels.append([Vector3(gx, y, LONG_Z + 0.77), Vector3(1.5, 0.1, 0.03), iron, "metal"])


## The Passage du Tonnelier: Cooper's Row roofed over (a house built across it, its timber ceiling under), from the Market
## Courtyard's side to Cooper's Yard: in at a low arch off to the west, a cross wall half way with its door to the east (two
## corners, no straight line through), the cellar's door into its north end, out by B's narrow door.
static func _passage(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	var r := Rect2(12.0, -6.0, 12.0, 30.0)
	ZKit.ceiling(p, r, TUN, Color(0.4, 0.33, 0.27), "wood", 2.4, Color(0.2, 0.13, 0.08))
	p.solids.append([Vector3(r.get_center().x, (TUN + 0.24 + HH) * 0.5, r.get_center().y), Vector3(r.size.x, HH - TUN - 0.24, r.size.y), WC, WM]) # the house over it
	p.solids.append([Vector3(12.0, (CELLAR + TUN + 0.1) * 0.5, -2.0), Vector3(0.3, TUN + 0.1 - CELLAR, 8.0), stone, "block"]) # (between the cellar's wall and it)
	# in from the yard: a low arch to the west in the house's front
	var mouth := [[16.0, 3.4, 3.2]]
	ZKit.run(p, "x", 24.0, 12.0, 24.0, HH, WC, WM, [], [], 1.0, 0.5, Color(0.24, 0.17, 0.11), mouth)
	_dress(p, "x", 24.0, 12.0, 24.0, 1.0, HH, mouth, 33, Color(0.84, 0.62, 0.44), [5.3, 7.5], 0.25)
	_tag(p, Vector3(16.0, 3.75, 24.28), 0.0, "PASSAGE DU TONNELIER", 1.5, Color(0.3, 0.12, 0.16))
	# the cross wall half way (old brick), its door to the east
	ZKit.run(p, "x", 8.0, 12.0, 24.0, TUN, Color(0.5, 0.34, 0.26), "brick", [[20.6, 2.6]])
	# its own lamps under the beams (warm, low), dark between them
	for at: Vector3 in [Vector3(16.0, TUN - 0.7, 19.0), Vector3(20.0, TUN - 0.7, 12.0), Vector3(15.0, TUN - 0.7, 3.0), Vector3(20.5, TUN - 0.7, -3.0)]:
		p.hang.append([at, LAMP, 7.0, 0.5, TUN])
	_m(p, "barrels", Vector3(13.2, 0, 1.8), 90.0)
	_m(p, "barrels", Vector3(22.6, 0, 20.5), 90.0)


## The terrace's B side: a house front closes it now (no balustrade over the Market Courtyard): a door to the steps down into
## the courtyard, and one window beside it to watch through.
static func _b_window(p: ZKit.Plan, stone: Color, iron: Color) -> void:
	var door := [-8.0, 2.6, CELLAR, TERRACE + 2.4]
	var win := [-10.65, 1.1, TERRACE + 1.0, TERRACE + 2.0]
	ZKit.cut(p, "z", 12.0, -12.0, -6.0, 0.4, CELLAR, HH, [door, win], Color(0.9, 0.82, 0.66), "plaster")
	# the passage's house over the terrace's other half (x 12, z -6..2), its face onto the terrace
	var c := Color(0.84, 0.62, 0.44)
	p.panels.append([Vector3(11.83, (TUN + HH) * 0.5, -2.0), Vector3(0.04, HH - TUN, 8.0), c, "plaster"])
	for z: float in [-4.0, 0.0]:
		for y: float in [5.4, 7.6]:
			p.panels.append([Vector3(11.8, y, z), Vector3(0.06, 1.4, 0.9), Color(0.12, 0.14, 0.16), "glass"])
			for sz: float in [-0.68, 0.68]:
				p.panels.append([Vector3(11.78, y, z + sz), Vector3(0.06, 1.4, 0.42), SHUTTER[1], "wood"])
	for side: float in [-1.0, 1.0]: # both faces of the new front: cornice, sills round the window, a lintel over the door
		var fx := 12.0 + side * 0.22
		p.panels.append([Vector3(fx, HH - 0.25, -9.0), Vector3(0.12, 0.3, 6.0), Color(0.6, 0.5, 0.4), "block"])
		p.panels.append([Vector3(fx, TERRACE + 0.95, -10.65), Vector3(0.12, 0.1, 1.4), stone, "block"])
		p.panels.append([Vector3(fx, TERRACE + 2.08, -10.65), Vector3(0.12, 0.16, 1.4), stone, "block"])
		p.panels.append([Vector3(fx, TERRACE + 2.55, -8.0), Vector3(0.12, 0.3, 3.0), stone, "block"])
	p.panels.append([Vector3(12.25, TERRACE + 2.6, -10.65), Vector3(0.5, 0.08, 1.5), Color(0.3, 0.42, 0.55), "fabric"]) # a little awning
	p.lights.append([Vector3(13.0, TERRACE + 3.0, -9.3), LAMP, 7.0, 0.4, false])
	_tag(p, Vector3(12.25, TERRACE + 3.3, -8.0), 90.0, "B", 1.2, Color(0.75, 0.2, 0.16))


## (1.35.0) The market's deliveries: a little van parked on Station Road, stacks of fruit crates where a fight needs cover.
static func _deliveries(p: ZKit.Plan) -> void:
	_m(p, "van", Vector3(-9.4, 0, 30.4), 90.0, true, 1.1)
	_m(p, "crates", Vector3(25.6, 0, -21.6), 8.0) # B, its north edge
	_m(p, "crates", Vector3(-35.0, 0, -15.0), -12.0) # A, the café side
	_m(p, "crates", Vector3(21.4, 0, 33.0), 20.0) # Cooper's Yard
	_m(p, "crates", Vector3(-21.6, 0, 31.0), -15.0) # Gate Yard
