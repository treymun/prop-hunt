extends MapBuilder
## Map 10 (1.33.0): Old Town Plaza, made for Bomb (and Team Deathmatch, Hold the Room). A warm old European town on a summer
## afternoon: the attackers come up Station Road in the south; the defenders start in the Town Hall in the north. Site A is
## Fountain Square in the west (the stone fountain, the cafe's tables); Site B is the Market Courtyard in the east (the stalls,
## the flower cart, the paper kiosk). Mid splits in two heights: up the steps onto the Clocktower Terrace and through the arch
## under the clock, or down below it through the Wine Cellar, which comes out into the side streets. Rue des Arches (a
## colonnade) and Cooper's Row run up either side. Close corners for flashes and quiet defuses. Defenders get to both sites
## about 3 s first (tools/bomb_sites.gd).

const HH := 9.0 # m: the town's houses
const TH := 5.0 # the Town Hall's hall
const CELLAR := 3.0 # the Wine Cellar's ceiling (the terrace's floor is on it)
const TERRACE := 3.2 # the Clocktower Terrace
const WC := Color(0.86, 0.78, 0.62)
const WM := "plaster"
const MD := "res://assets/maps/plaza/" # the town's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"fountain": Vector3(6.0, 4.86, 6.01), "cafe": Vector3(2.21, 2.6, 1.67), "market": Vector3(3.6, 3.41, 2.74),
	"barrels": Vector3(2.4, 1.5, 1.1), "streetlamp": Vector3(1.13, 4.21, 0.64), "flowercart": Vector3(2.4, 2.16, 1.65),
	"kiosk": Vector3(2.72, 3.2, 1.83), "planter": Vector3(1.36, 2.2, 1.36),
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
			Color(0.24, 0.17, 0.11), [[s * 18.0, 5.0, 4.4]])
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

	ZKit.exact = false
	return {
		"name": "Old Town Plaza",
		"desc": "Bomb: a warm old town square. Fountain Square, the Clocktower Terrace over the Wine Cellar, the Market Courtyard.",
		"modes": [PH.Mode.BOMB, PH.Mode.TDM, PH.Mode.ROOM],
		"outside_name": "the old town",
		"half": 38.0, "spot_half": 37.0, "levels": [0.0, TERRACE], "seed": 20261220, "wall_h": HH, "boundary_h": 14.0,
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
			[station, "Station Road", -1.0, 30.0], [via, "Via Centrale", -1.0, 30.0], [rue, "Rue des Arches", -1.0, 30.0],
			[cooper, "Cooper's Row", -1.0, 30.0],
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
	for at: Array in [[Vector3(-34.0, 0, -35.0), 0.0], [Vector3(-29.5, 0, -35.6), 30.0], [Vector3(-17.5, 0, -33.5), -10.0], [Vector3(-35.0, 0, -12.0), 45.0]]:
		_m(p, "cafe", at[0], float(at[1]))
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
	p.panels.append([Vector3(23.2, 3.3, 9.5), Vector3(1.6, 0.12, 6.0), Color(0.3, 0.12, 0.16), "fabric"]) # the wine shop's awning
	_tag(p, Vector3(23.82, 4.0, 9.5), 270.0, "VINS - TONNELLERIE", 2.2, Color(0.3, 0.12, 0.16))
	_tag(p, Vector3(12.18, 4.8, 31.0), 90.0, "RUE DU TONNELIER", 2.0, Color(0.25, 0.3, 0.42))
	_m(p, "cafe", Vector3(-15.0, 0, 14.0), 0.0)
	_m(p, "planter", Vector3(-13.0, 0, -4.4), 0.0)
	_m(p, "planter", Vector3(13.0, 0, 36.6), 0.0)
	for at: Vector3 in [Vector3(-13.0, 0, 6.0), Vector3(13.0, 0, 3.0), Vector3(-13.0, 0, 22.0), Vector3(13.0, 0, 18.0),
			Vector3(-1.0 - 4.2, 0, 12.0), Vector3(5.2, 0, 20.0)]:
		_street_lamp(p, at)
