extends MapBuilder
## Map 11 (1.33.0): Skyline Deck, made for Team Deathmatch, Free for All and Hold the Room. The roof of a glass tower at golden
## hour, the city spread out below. Two heights in a figure of eight: on the deck, a ring round the raised Helipad in the
## middle (open, the hill everybody wants); above it, a horseshoe at 3.6 m from the Penthouse Lounge's roof in the north
## over the Crane Catwalk in the east to the HVAC Deck in the south, with steps down at each end and from the catwalk's middle,
## so no way up is a dead end. The Penthouse Lounge (glass, a bar, sofas) and the plant room under the HVAC Deck are the close
## fights; the Water Tower Yard in the west and the Sky Garden in the east the long ones. A glass parapet and an invisible
## wall keep everybody on the roof.

const U := 3.64 # m: the upper level (the lounge's roof, the catwalk, the HVAC Deck)
const LH := 3.4 # the lounge's ceiling
const PAD := 1.2 # the helipad's top
const WC := Color(0.78, 0.8, 0.8)
const MD := "res://assets/maps/rooftop/" # the roof's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"hvac": Vector3(4.0, 1.81, 1.51), "watertank": Vector3(3.04, 7.0, 2.98), "antenna": Vector3(2.83, 9.0, 2.8),
	"sofa": Vector3(3.2, 0.98, 2.49), "bar": Vector3(4.12, 1.5, 1.25), "planter": Vector3(1.64, 2.6, 1.61), "vent": Vector3(1.79, 2.0, 1.85),
	"windsock": Vector3(3.8, 4.0, 1.34), # (1.33.1 polish)
	"chiller": Vector3(1.81, 2.2, 4.44), # (1.35.0)
}
const STEEL := Color(0.3, 0.32, 0.34)
const GOLD := Color(1.0, 0.78, 0.5)


static func def() -> Dictionary:
	var deck := Color(0.46, 0.46, 0.45)
	var p := ZKit.Plan.new()

	var lounge := Rect2(-15, -33.75, 30, 14.75)
	var hvac_deck := Rect2(-15, 19, 30, 14.75)
	var pad := Rect2(-9, -9, 18, 18)
	var yard := Rect2(-33.75, -19, 18.75, 38)
	var garden := Rect2(15, -19, 18.75, 38)
	var north := Rect2(-15, -19, 30, 10)
	var south := Rect2(-15, 9, 30, 10)
	var catwalk := Rect2(22, -26, 3, 52)

	# ---------------------------------------------------------------- floors
	ZKit.floor_of(p, north, deck.lightened(0.04), "concrete")
	ZKit.floor_of(p, south, deck.lightened(0.02), "concrete")
	ZKit.floor_of(p, yard, deck.darkened(0.04), "concrete")
	ZKit.floor_of(p, garden, Color(0.5, 0.36, 0.24), "wood_floor") # timber decking
	ZKit.floor_of(p, lounge, Color(0.2, 0.19, 0.18), "tile")
	ZKit.floor_of(p, hvac_deck, Color(0.36, 0.37, 0.38), "concrete") # (under the deck: the plant room)

	_tower_below(p)
	_helipad(p)
	_lounge(p)
	_upper(p)
	_yard(p)
	_garden(p)
	_plant_room(p)
	_crane(p)
	_skyline(p)
	_polish(p)
	_chillers(p)

	var pairs := [[Vector3(-30, 1, -24.0), Vector3(30, 1, 24.0)], [Vector3(30, 1, -24.0), Vector3(-30, 1, 24.0)],
		[Vector3(0, 1, -27.0), Vector3(0, 1, 27.0)]]
	return {
		"name": "Skyline Deck",
		"desc": "Team fights: a glass tower's roof at golden hour. The Helipad, the Penthouse Lounge, the Crane Catwalk and the HVAC Deck.",
		"modes": [PH.Mode.TDM, PH.Mode.FFA, PH.Mode.ROOM],
		"outside_name": "the roof",
		"half": 34.0, "spot_half": 33.0, "seed": 20261221, "wall_h": 8.0, "boundary_h": 7.0,
		"boundary_style": {"type": "railing", "solid": 1.1, "top": 2.4, "color": Color(0.62, 0.66, 0.68)},
		"floor_color": deck, "wall_color": WC,
		"floor_mat": "concrete", "wall_mat": "concrete",
		"wainscot_color": Color(0.36, 0.37, 0.38), "trim_color": Color(0.2, 0.21, 0.22), "trim_mat": "metal",
		"sky_top": Color(0.3, 0.4, 0.66), "sky_horizon": Color(1.0, 0.7, 0.44),
		"sun_rot": Vector3(-14, 238, 0), "sun_color": Color(1.0, 0.74, 0.48),
		"amb_out": "amb_roof_loop",
		"prop_spawn": pairs[0][0], "hunter_spawn": pairs[0][1],
		"spawn_pairs": pairs,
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
		"levels": [0.0, U],
		"room_names": [
			[pad, "Helipad", PAD - 0.3, 30.0], [lounge, "Penthouse Lounge", -1.0, LH], [lounge, "Penthouse Roof", LH, 30.0],
			[hvac_deck, "HVAC Deck", U - 0.3, 30.0], [hvac_deck, "Plant Room", -1.0, U - 0.3], [yard, "Water Tower Yard", -1.0, 30.0],
			[garden, "Sky Garden", -1.0, U - 0.3], [catwalk, "Crane Catwalk", U - 0.3, 30.0],
			[north, "North Terrace", -1.0, 30.0], [south, "South Terrace", -1.0, 30.0],
			# (1.33.1) the corners had no names of their own ("the roof")
			[Rect2(-33.75, -33.75, 18.75, 14.75), "Beacon Corner", -1.0, 30.0], [Rect2(15, -33.75, 18.75, 14.75), "Catwalk Stairs", -1.0, 30.0],
			[Rect2(-33.75, 19, 18.75, 14.75), "Meridian Sign", -1.0, 30.0], [Rect2(15, 19, 18.75, 14.75), "Crane Base", -1.0, 30.0],
		],
	}


# ---------------------------------------------------------------------------------------------------------------- pieces

static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0) -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale)


static func _tag(p: ZKit.Plan, at: Vector3, yaw: float, text: String, size: float, board: Color) -> void:
	p.signs.append([at, yaw, text, size, board])


## A box resting on a level (its feet at y).
static func _box(p: ZKit.Plan, at: Vector3, s: Vector3, c: Color, mat: String) -> void:
	p.solids.append([at + Vector3(0, s.y * 0.5, 0), s, c, mat])


## The tower under the roof: its glass sides falling away below the parapet (seen past the railings).
static func _tower_below(p: ZKit.Plan) -> void:
	p.solids.append([Vector3(0, -30.6, 0), Vector3(68.6, 60.0, 68.6), Color(0.3, 0.38, 0.46), "glass"])
	for i in 9: # the floors' spandrels: light bands round the tower every 4 m
		var y := -2.0 - i * 4.0
		for s: float in [-1.0, 1.0]:
			p.panels.append([Vector3(0, y, s * 34.36), Vector3(68.8, 0.5, 0.06), Color(0.72, 0.72, 0.7), "concrete"])
			p.panels.append([Vector3(s * 34.36, y, 0), Vector3(0.06, 0.5, 68.8), Color(0.72, 0.72, 0.7), "concrete"])


## The Helipad in the middle: a slab 1.2 m up, ramps north and south, steps east and west, its H and its edge lights.
static func _helipad(p: ZKit.Plan) -> void:
	var c := Color(0.42, 0.43, 0.42)
	p.solids.append([Vector3(0, PAD * 0.5, 0), Vector3(18.0, PAD, 18.0), c, "concrete"])
	var r := rad_to_deg(atan(PAD / 5.5))
	p.ramps.append({"pos": Vector3(0, PAD * 0.5, -11.75), "size": Vector3(4.0, 0.2, 5.65), "rot": Vector3(-r, 0, 0), "color": c, "mat": "concrete"})
	p.ramps.append({"pos": Vector3(0, PAD * 0.5, 11.75), "size": Vector3(4.0, 0.2, 5.65), "rot": Vector3(r, 0, 0), "color": c, "mat": "concrete"})
	var s := rad_to_deg(atan(PAD / 3.0))
	p.ramps.append({"pos": Vector3(-10.5, PAD * 0.5, 0), "size": Vector3(3.2, 0.2, 3.0), "rot": Vector3(0, 0, -s), "color": c, "mat": "concrete"})
	p.ramps.append({"pos": Vector3(10.5, PAD * 0.5, 0), "size": Vector3(3.2, 0.2, 3.0), "rot": Vector3(0, 0, s), "color": c, "mat": "concrete"})
	var y := PAD + 0.012
	var yellow := Color(0.95, 0.78, 0.18)
	var white := Color(0.94, 0.94, 0.9)
	for e: Rect2 in [Rect2(-8, -8, 16, 0.4), Rect2(-8, 7.6, 16, 0.4), Rect2(-8, -7.6, 0.4, 15.2), Rect2(7.6, -7.6, 0.4, 15.2)]:
		p.marks.append([e, yellow, y, "painted"])
	for e: Rect2 in [Rect2(-3.5, -4.0, 1.4, 8.0), Rect2(2.1, -4.0, 1.4, 8.0), Rect2(-2.1, -0.7, 4.2, 1.4)]:
		p.marks.append([e, white, y + 0.004, "painted"])
	for i in 8: # a ring of short white dashes round the H (the touchdown circle)
		var a := TAU * i / 8.0
		var d := Vector2(cos(a), sin(a)) * 5.8
		p.marks.append([Rect2(d.x - 0.5, d.y - 0.5, 1.0, 1.0), white, y + 0.004, "painted"])
	for x: float in [-8.7, -2.9, 2.9, 8.7]: # the edge lights (green), with a gap at each way up
		for z: float in [-8.85, 8.85]:
			if absf(x) > 2.5:
				p.lit.append([Vector3(x, PAD + 0.08, z), Vector3(0.22, 0.16, 0.22), Color(0.3, 1.0, 0.45), 1.6])
	for z: float in [-8.7, -4.0, 4.0, 8.7]:
		for x: float in [-8.85, 8.85]:
			if absf(z) > 2.0:
				p.lit.append([Vector3(x, PAD + 0.08, z), Vector3(0.22, 0.16, 0.22), Color(0.3, 1.0, 0.45), 1.6])
	# a little cover up there: a fuel cabinet and a foam cart, corners apart
	_box(p, Vector3(6.4, PAD, 6.4), Vector3(1.6, 1.1, 0.9), Color(0.78, 0.2, 0.16), "painted_metal")
	_box(p, Vector3(-6.4, PAD, -6.4), Vector3(0.9, 1.1, 1.6), Color(0.85, 0.85, 0.82), "painted_metal")
	# (1.35.1) the white box was a plain block on the pad: now the fire point, its doors, a red band, its sign and lamp
	for sx: float in [1.0, -1.0]:
		var fx := -6.4 + sx * 0.46
		for dz: float in [-0.38, 0.38]:
			p.panels.append([Vector3(fx, PAD + 0.6, -6.4 + dz), Vector3(0.02, 0.8, 0.7), Color(0.75, 0.75, 0.72), "painted_metal"])
			p.panels.append([Vector3(fx + sx * 0.012, PAD + 0.6, -6.4 + dz - signf(dz) * 0.26), Vector3(0.02, 0.16, 0.04), Color(0.25, 0.25, 0.25), "metal"])
		p.panels.append([Vector3(fx + sx * 0.005, PAD + 0.12, -6.4), Vector3(0.02, 0.14, 1.62), Color(0.78, 0.12, 0.1), "painted"])
	_tag(p, Vector3(-5.93, PAD + 0.98, -6.4), 90.0, "FIRE POINT", 0.6, Color(0.78, 0.12, 0.1))
	p.lit.append([Vector3(-6.4, PAD + 1.16, -6.4), Vector3(0.16, 0.12, 0.16), Color(1.0, 0.2, 0.12), 1.8])
	_tag(p, Vector3(6.4, PAD + 0.75, 6.84), 0.0, "JET A-1", 0.8, Color(0.78, 0.2, 0.16))
	p.lights.append([Vector3(0, 6.0, 0), GOLD, 16.0, 0.6, false])


## The Penthouse Lounge (north): low walls with big glass-less openings, a bar on the back wall, sofas, planters, pendant lights;
## its roof is the north end of the upper level.
static func _lounge(p: ZKit.Plan) -> void:
	var g := Color(0.86, 0.87, 0.86)
	var holes := [[-10.0, 3.0, 0.0, ZKit.DOOR_TOP], [0.0, 3.4, 0.0, ZKit.DOOR_TOP], [10.0, 3.0, 0.0, ZKit.DOOR_TOP],
		[-5.0, 4.2, 1.0, 2.8], [5.0, 4.2, 1.0, 2.8], [-13.4, 1.8, 1.0, 2.8], [13.4, 1.8, 1.0, 2.8]]
	ZKit.cut(p, "x", -19.0, -15.0, 15.0, 0.3, 0.0, LH, holes, g, "concrete") # its front
	for d: Vector2 in [Vector2(-10, -19), Vector2(0, -19), Vector2(10, -19)]:
		p.doorways.append([d, 3.4 if d.x == 0.0 else 3.0, "x", true])
	for s: float in [-1.0, 1.0]:
		ZKit.cut(p, "z", s * 15.0, -33.75, -19.0, 0.3, 0.0, LH,
			[[-26.0, 2.4, 0.0, ZKit.DOOR_TOP], [-22.0, 3.0, 1.0, 2.8], [-30.5, 3.6, 1.0, 2.8]], g, "concrete")
		p.doorways.append([Vector2(s * 15.0, -26.0), 2.4, "z", true])
	ZKit.cut(p, "x", -33.6, -15.0, 15.0, 0.3, 0.0, LH,
		[[-9.0, 6.0, 1.0, 2.9], [9.0, 6.0, 1.0, 2.9]], g, "concrete") # its back: the view
	for x: float in [-9.0, 9.0]:
		p.panels.append([Vector3(x, 1.95, -33.6), Vector3(6.0, 1.9, 0.04), Color(0.62, 0.78, 0.92), "glass"])
	ZKit.ceiling(p, Rect2(-15, -33.75, 30, 14.75), LH, Color(0.9, 0.9, 0.88), "ceiling", 0.0)
	var bar := _m(p, "bar", Vector3(0, 0, -31.6), 180.0)
	p.lit.append([Vector3(0, 2.2, -33.4), Vector3(6.0, 1.0, 0.04), Color(0.95, 0.72, 0.4), 0.7]) # the lit shelves behind the bar
	for i in 5:
		p.panels.append([Vector3(-2.4 + i * 1.2, 2.0, -33.36), Vector3(0.9, 0.06, 0.2), Color(0.3, 0.22, 0.16), "wood"])
	_tag(p, Vector3(0, 3.0, -33.42), 0.0, "THE SKYLINE", 1.6, Color(0.12, 0.12, 0.14))
	_m(p, "sofa", Vector3(-8.5, 0, -25.5), 0.0)
	_m(p, "sofa", Vector3(8.5, 0, -25.5), 0.0)
	_box(p, Vector3(-8.5, 0, -23.2), Vector3(1.6, 0.42, 0.8), Color(0.26, 0.18, 0.12), "wood") # low tables
	_box(p, Vector3(8.5, 0, -23.2), Vector3(1.6, 0.42, 0.8), Color(0.26, 0.18, 0.12), "wood")
	for at: Vector3 in [Vector3(-14.0, 0, -32.5), Vector3(14.0, 0, -32.5), Vector3(-14.0, 0, -20.0), Vector3(14.0, 0, -20.0)]:
		_m(p, "planter", at, 0.0)
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		p.hang.append([Vector3(x, LH - 0.9, -26.0), GOLD, 8.0, 0.6, LH])
	p.marks.append([Rect2(-11.5, -28.0, 6.0, 4.6), Color(0.5, 0.42, 0.34), 0.03, "carpet"]) # rugs
	p.marks.append([Rect2(5.5, -28.0, 6.0, 4.6), Color(0.42, 0.46, 0.5), 0.03, "carpet"])


## The upper level: the lounge's roof, the bridges, the Crane Catwalk, the HVAC Deck, and the five ways up.
static func _upper(p: ZKit.Plan) -> void:
	var grate := Color(0.4, 0.41, 0.42)
	# the bridges east from the lounge roof and the deck to the catwalk, the catwalk itself
	for r: Rect2 in [Rect2(15, -26, 7, 3), Rect2(15, 23, 7, 3), Rect2(22, -26, 3, 52)]:
		p.solids.append([Vector3(r.get_center().x, U - 0.1, r.get_center().y), Vector3(r.size.x, 0.2, r.size.y), grate, "metal"])
	p.solids.append([Vector3(0, U - 0.12, 26.375), Vector3(30.0, 0.24, 14.75), grate, "metal"]) # the HVAC Deck
	for x: float in [-13.0, -6.5, 0.0, 6.5, 13.0]: # its columns over the plant room
		for z: float in [20.5, 27.0, 32.5]:
			_box(p, Vector3(x, 0, z), Vector3(0.45, U - 0.24, 0.45), STEEL, "metal")
	for z: float in [-20.0, -12.0, -4.0, 9.0, 15.0, 20.0]: # the catwalk's legs (clear of its middle steps)
		for x: float in [22.2, 24.8]:
			_box(p, Vector3(x, 0, z), Vector3(0.25, U - 0.2, 0.25), STEEL, "metal")
	# railings: the catwalk both sides (gaps where the bridges and the middle steps meet it), the roofs' open edges
	var y := U
	var rails := [
		[Vector3(25.0, y, -26.0), Vector3(25.0, y, 26.0)], [Vector3(22.0, y, -26.0), Vector3(25.0, y, -26.0)],
		[Vector3(22.0, y, 26.0), Vector3(25.0, y, 26.0)],
		[Vector3(22.0, y, -22.9), Vector3(22.0, y, 2.8)], [Vector3(22.0, y, 6.2), Vector3(22.0, y, 22.9)],
		[Vector3(15.0, y, -26.1), Vector3(22.0, y, -26.1)], [Vector3(15.0, y, -22.9), Vector3(22.0, y, -22.9)],
		[Vector3(15.0, y, 22.9), Vector3(22.0, y, 22.9)], [Vector3(15.0, y, 26.1), Vector3(22.0, y, 26.1)],
		[Vector3(-11.9, y, -19.0), Vector3(15.0, y, -19.0)], [Vector3(15.0, y, -19.0), Vector3(15.0, y, -22.9)],
		[Vector3(15.0, y, -26.1), Vector3(15.0, y, -33.6)], [Vector3(-15.0, y, -19.0), Vector3(-15.0, y, -27.9)],
		[Vector3(-15.0, y, 19.0), Vector3(11.9, y, 19.0)], [Vector3(15.0, y, 19.0), Vector3(15.0, y, 22.9)],
		[Vector3(15.0, y, 26.1), Vector3(15.0, y, 33.6)], [Vector3(-15.0, y, 19.0), Vector3(-15.0, y, 27.9)],
	]
	for r: Array in rails:
		p.railings.append([r[0], r[1], Color(0.64, 0.68, 0.7)])
	# the ways up: west off the lounge roof and off the deck, a stair from the north terrace onto the lounge roof,
	# one from the catwalk's middle down beside the helipad, one from the south terrace onto the deck
	var a := rad_to_deg(atan(U / 9.0))
	var st := Color(0.5, 0.5, 0.5)
	p.ramps.append({"pos": Vector3(-19.5, U * 0.5, -29.5), "size": Vector3(9.7, 0.25, 3.0), "rot": Vector3(0, 0, a), "color": st, "mat": "metal"})
	p.ramps.append({"pos": Vector3(-19.5, U * 0.5, 29.5), "size": Vector3(9.7, 0.25, 3.0), "rot": Vector3(0, 0, a), "color": st, "mat": "metal"})
	p.ramps.append({"pos": Vector3(17.5, U * 0.5, 4.5), "size": Vector3(9.7, 0.25, 3.0), "rot": Vector3(0, 0, a), "color": st, "mat": "metal"})
	p.ramps.append({"pos": Vector3(-13.5, U * 0.5, -14.5), "size": Vector3(3.0, 0.25, 9.7), "rot": Vector3(a, 0, 0), "color": st, "mat": "metal"})
	p.ramps.append({"pos": Vector3(13.5, U * 0.5, 14.5), "size": Vector3(3.0, 0.25, 9.7), "rot": Vector3(-a, 0, 0), "color": st, "mat": "metal"})
	# cover on the upper level: the HVAC Deck's units and vents, a skylight and two vents on the lounge roof
	_m(p, "hvac", Vector3(-7.0, U, 24.5), 0.0)
	_m(p, "hvac", Vector3(6.5, U, 29.5), 0.0)
	_m(p, "vent", Vector3(0.0, U, 22.5), 0.0)
	_m(p, "vent", Vector3(-11.5, U, 31.5), 0.0)
	_m(p, "vent", Vector3(11.0, U, 22.0), 0.0)
	_box(p, Vector3(-4.0, U, -27.0), Vector3(5.0, 0.9, 3.0), Color(0.55, 0.58, 0.6), "metal") # the lounge's skylight
	p.panels.append([Vector3(-4.0, U + 0.92, -27.0), Vector3(4.6, 0.04, 2.6), Color(0.62, 0.78, 0.92), "glass"])
	_m(p, "vent", Vector3(7.0, U, -30.0), 0.0)
	_box(p, Vector3(10.0, U, -23.5), Vector3(1.0, 1.1, 3.0), Color(0.4, 0.42, 0.44), "metal") # a duct box
	_tag(p, Vector3(25.3, U + 1.3, 0.0), 90.0, "CRANE 2 - KEEP CLEAR", 1.4, Color(0.95, 0.72, 0.12))
	for z: float in [-16.0, 0.0, 16.0]:
		p.lights.append([Vector3(23.5, U + 2.4, z), GOLD, 9.0, 0.5, false])


## The Water Tower Yard (west): the tower on its legs, the telecom mast, the stair core (a small room both ways through), vents.
static func _yard(p: ZKit.Plan) -> void:
	_m(p, "watertank", Vector3(-27.0, 0, -9.0), 0.0)
	_m(p, "antenna", Vector3(-29.5, 0, 13.0), 0.0)
	# the stair core: the building's stair comes up here (shut), a room with a door north and south
	var core := Color(0.72, 0.72, 0.7)
	ZKit.cut(p, "z", -24.0, -2.0, 6.0, 0.3, 0.0, 3.2, [], core, "concrete")
	ZKit.cut(p, "z", -18.0, -2.0, 6.0, 0.3, 0.0, 3.2, [[2.0, 1.6, 1.1, 2.4]], core, "concrete")
	ZKit.cut(p, "x", -2.0, -24.0, -18.0, 0.3, 0.0, 3.2, [[-21.0, 1.6, 0.0, ZKit.DOOR_TOP]], core, "concrete")
	ZKit.cut(p, "x", 6.0, -24.0, -18.0, 0.3, 0.0, 3.2, [[-21.0, 1.6, 0.0, ZKit.DOOR_TOP]], core, "concrete")
	p.doorways.append([Vector2(-21.0, -2.0), 1.6, "x", true])
	p.doorways.append([Vector2(-21.0, 6.0), 1.6, "x", true])
	ZKit.ceiling(p, Rect2(-24, -2, 6, 8), 3.2, Color(0.8, 0.8, 0.78), "ceiling", 0.0)
	_box(p, Vector3(-22.8, 0, 2.0), Vector3(1.6, 1.0, 3.0), Color(0.5, 0.52, 0.5), "painted_metal") # the lift motor cabinet
	p.hang.append([Vector3(-21.0, 2.5, 2.0), Color(0.95, 0.97, 1.0), 6.0, 0.5, 3.2])
	_tag(p, Vector3(-21.0, 2.95, -2.18), 180.0, "STAIR B - ROOF", 1.0, Color(0.15, 0.4, 0.25))
	_m(p, "vent", Vector3(-31.5, 0, 3.0), 0.0)
	_m(p, "hvac", Vector3(-20.0, 0, -15.5), 90.0)
	_m(p, "vent", Vector3(-31.0, 0, -22.0), 0.0)
	_box(p, Vector3(-18.0, 0, 13.5), Vector3(2.4, 1.1, 1.2), Color(0.42, 0.43, 0.42), "concrete") # a cable trough
	p.lights.append([Vector3(-24.0, 5.0, 8.0), GOLD, 12.0, 0.5, false])


## The Sky Garden (east, under the catwalk): decking, olive trees in planters, sofas round a fire table, a pergola.
static func _garden(p: ZKit.Plan) -> void:
	for at: Vector3 in [Vector3(18.0, 0, -15.0), Vector3(30.5, 0, -16.5), Vector3(18.0, 0, 11.5), Vector3(31.0, 0, 15.0),
			Vector3(28.0, 0, 0.0), Vector3(19.0, 0, -4.0)]:
		_m(p, "planter", at, 0.0)
	_m(p, "sofa", Vector3(30.0, 0, -7.0), 90.0)
	_m(p, "sofa", Vector3(30.0, 0, 7.0), 90.0)
	_box(p, Vector3(26.8, 0, -7.0), Vector3(1.2, 0.5, 2.2), Color(0.2, 0.2, 0.2), "concrete") # fire tables
	_box(p, Vector3(26.8, 0, 7.0), Vector3(1.2, 0.5, 2.2), Color(0.2, 0.2, 0.2), "concrete")
	for z: float in [-7.0, 7.0]:
		p.lit.append([Vector3(26.8, 0.52, z), Vector3(0.9, 0.04, 1.8), Color(1.0, 0.55, 0.2), 1.4])
	for x: float in [27.0, 33.0]: # the pergola over the sofas
		for z: float in [-11.0, 11.0]:
			_box(p, Vector3(x, 0, z), Vector3(0.22, 3.0, 0.22), Color(0.36, 0.24, 0.16), "wood")
	for i in 9:
		p.beams.append([Vector3(30.0, 3.08, -10.0 + i * 2.5), Vector3(6.4, 0.16, 0.14), Color(0.36, 0.24, 0.16)])
	p.solids.append([Vector3(27.0, 3.08, 0), Vector3(0.24, 0.16, 22.4), Color(0.36, 0.24, 0.16), "wood"])
	p.solids.append([Vector3(33.0, 3.08, 0), Vector3(0.24, 0.16, 22.4), Color(0.36, 0.24, 0.16), "wood"])
	for z: float in [-7.5, -2.5, 2.5, 7.5]: # (from the pergola's slats)
		p.hang.append([Vector3(30.0, 2.6, z), GOLD, 7.0, 0.5, 3.0])
	_tag(p, Vector3(33.4, 1.6, 0.0), 270.0, "SKY GARDEN", 1.4, Color(0.2, 0.32, 0.22))


## The plant room under the HVAC Deck (south, low and dim): pipes, pumps, a boiler, the deck's columns.
static func _plant_room(p: ZKit.Plan) -> void:
	var pipe := Color(0.62, 0.3, 0.2)
	_box(p, Vector3(-9.5, 0, 31.8), Vector3(5.0, 2.2, 2.4), Color(0.5, 0.52, 0.54), "painted_metal") # the boiler
	_box(p, Vector3(9.5, 0, 31.8), Vector3(4.0, 1.6, 2.0), Color(0.3, 0.42, 0.55), "painted_metal") # pumps
	_box(p, Vector3(3.0, 0, 25.0), Vector3(2.2, 1.2, 1.2), Color(0.3, 0.42, 0.55), "painted_metal")
	_box(p, Vector3(-3.5, 0, 22.0), Vector3(1.2, 1.2, 2.2), Color(0.5, 0.52, 0.54), "painted_metal")
	for z: float in [21.0, 30.0]:
		p.beams.append([Vector3(0, U - 0.6, z), Vector3(29.0, 0.3, 0.3), pipe])
	p.beams.append([Vector3(-12.0, U - 0.9, 26.0), Vector3(0.24, 0.24, 13.0), Color(0.3, 0.55, 0.35)])
	for x: float in [-8.0, 0.0, 8.0]:
		p.hang.append([Vector3(x, U - 0.9, 26.0), Color(0.95, 0.9, 0.75), 8.0, 0.75, U - 0.24]) # (1.33.1: 0.45 left it flat and dark)
	# (1.33.1) gauges and warning lamps on the boiler, a warm glow off it
	for k in 3:
		p.lit.append([Vector3(-11.0 + k * 1.5, 1.6, 30.58), Vector3(0.36, 0.36, 0.02), Color(0.95, 0.92, 0.8), 0.9])
	p.lit.append([Vector3(-7.4, 1.95, 30.58), Vector3(0.14, 0.14, 0.02), Color(1.0, 0.3, 0.1), 2.4])
	p.lights.append([Vector3(-9.5, 1.2, 29.6), Color(1.0, 0.55, 0.25), 5.0, 0.5, false])
	_tag(p, Vector3(-9.5, 1.6, 30.58), 180.0, "PLANT ROOM - HOT", 1.2, Color(0.75, 0.2, 0.16))


## (1.33.1 polish) The roof's own life: the lounge's roof a dark membrane, not glaring white; a windsock on the helipad; an
## aviation beacon in the north-west corner; the tower's lit name on its frame in the south-west corner, its back to the city.
static func _polish(p: ZKit.Plan) -> void:
	p.marks.append([Rect2(-14.9, -33.65, 29.8, 14.55), Color(0.3, 0.3, 0.3), U + 0.012, "concrete"])
	p.marks.append([Rect2(-14.9, 19.1, 29.8, 14.55), Color(0.34, 0.35, 0.36), U + 0.012, "concrete"]) # (the HVAC Deck's too)
	_m(p, "windsock", Vector3(7.9, PAD, -7.9), 225.0, false)
	p.barriers.append([Vector3(7.9, PAD + 2.0, -7.9), Vector3(0.3, 4.0, 0.3)])
	p.lights.append([Vector3(7.9, PAD + 4.3, -7.9), Color(1.0, 0.2, 0.15), 4.0, 0.4, false])
	# the beacon: a lattice mast, its red light blinking at the top (lit: it shows on every setting)
	_box(p, Vector3(-31.5, 0, -31.5), Vector3(1.2, 0.5, 1.2), Color(0.4, 0.4, 0.4), "concrete")
	p.beams.append([Vector3(-31.5, 4.5, -31.5), Vector3(0.18, 8.0, 0.18), Color(0.85, 0.2, 0.15)])
	for y: float in [2.0, 4.0, 6.0]:
		p.beams.append([Vector3(-31.5, y, -31.5), Vector3(0.6, 0.06, 0.06), Color(0.9, 0.9, 0.88)])
	p.lit.append([Vector3(-31.5, 8.7, -31.5), Vector3(0.4, 0.4, 0.4), Color(1.0, 0.15, 0.1), 3.0])
	p.barriers.append([Vector3(-31.5, 4.0, -31.5), Vector3(1.2, 8.0, 1.2)])
	# the tower's name on its steel frame along the west edge, lit gold (over the parapet: nothing to hide behind)
	for z: float in [21.5, 31.5]:
		p.beams.append([Vector3(-33.62, 3.0, z), Vector3(0.12, 6.0, 0.12), STEEL])
	for y: float in [2.6, 5.4]:
		p.beams.append([Vector3(-33.62, y, 26.5), Vector3(0.1, 0.1, 10.4), STEEL])
	p.lit.append([Vector3(-33.7, 4.0, 26.5), Vector3(0.03, 2.4, 10.0), Color(1.0, 0.82, 0.5), 1.4])
	_tag(p, Vector3(-33.66, 4.0, 26.5), 90.0, "THE MERIDIAN", 3.2, Color(0.08, 0.1, 0.16))
	p.lights.append([Vector3(-31.8, 4.0, 26.5), GOLD, 9.0, 0.6, false])


## The tower crane over the south-east corner (out of reach): a lattice mast, its cab and its jib over the roof.
static func _crane(p: ZKit.Plan) -> void:
	var y0 := 0.0
	var top := 26.0
	_box(p, Vector3(30.5, 0, 30.5), Vector3(2.4, 1.0, 2.4), Color(0.4, 0.4, 0.4), "concrete") # its footing
	var yellow := Color(0.95, 0.72, 0.12)
	for c: Vector2 in [Vector2(29.6, 29.6), Vector2(31.4, 29.6), Vector2(29.6, 31.4), Vector2(31.4, 31.4)]:
		p.beams.append([Vector3(c.x, (1.0 + top) * 0.5, c.y), Vector3(0.16, top - 1.0, 0.16), yellow])
	var y := 2.0
	while y < top:
		for s: float in [29.6, 31.4]:
			p.beams.append([Vector3(30.5, y, s), Vector3(1.8, 0.1, 0.1), yellow])
			p.beams.append([Vector3(s, y, 30.5), Vector3(0.1, 0.1, 1.8), yellow])
		y += 2.0
	p.beams.append([Vector3(30.5, top + 1.2, 30.5), Vector3(2.4, 2.2, 2.4), Color(0.85, 0.85, 0.82)]) # the cab
	p.beams.append([Vector3(30.5, top + 2.6, 4.0), Vector3(1.2, 0.9, 56.0), yellow]) # the jib, north over the roof
	p.beams.append([Vector3(30.5, top + 2.6, 40.0), Vector3(1.2, 0.9, 16.0), yellow]) # the counter-jib
	p.beams.append([Vector3(30.5, top + 1.8, 44.0), Vector3(2.0, 1.6, 4.0), Color(0.5, 0.5, 0.5)]) # its weights
	p.lit.append([Vector3(30.5, top + 3.2, -23.6), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.15, 0.1), 2.0]) # the jib's tip light
	p.barriers.append([Vector3(30.5, 4.0, 30.5), Vector3(2.4, 8.0, 2.4)])


## The city round the tower: other towers standing in the haze at golden hour, lower and higher, lit windows starting up.
static func _skyline(p: ZKit.Plan) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var tones := [Color(0.42, 0.46, 0.52), Color(0.55, 0.5, 0.46), Color(0.34, 0.4, 0.48), Color(0.62, 0.58, 0.52), Color(0.3, 0.33, 0.36)]
	for i in 30:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / 30.0
		var dist := rng.randf_range(60.0, 115.0)
		var c := Vector2(cos(a), sin(a)) * dist
		var w := rng.randf_range(10.0, 20.0)
		var dd := rng.randf_range(10.0, 20.0)
		var h := rng.randf_range(-18.0, 34.0) # its roof, against ours at 0
		var tone: Color = tones[rng.randi() % tones.size()]
		var base := -70.0
		p.solids.append([Vector3(c.x, (base + h) * 0.5, c.y), Vector3(w, h - base, dd), tone, "glass" if i % 2 == 0 else "concrete"])
		var to_us := -Vector2(c.x, c.y).normalized() # its face toward us: a few bands of warm lit windows
		var along_x := absf(to_us.x) > absf(to_us.y) # (that face looks along x)
		var face := Vector2(c.x + signf(to_us.x) * (w * 0.5 + 0.06), c.y) if along_x else Vector2(c.x, c.y + signf(to_us.y) * (dd * 0.5 + 0.06))
		var band := Vector3(0.05, 0.9, dd * 0.7) if along_x else Vector3(w * 0.7, 0.9, 0.05)
		for b in 4:
			var by := h - 3.0 - b * rng.randf_range(4.0, 9.0)
			if by < -40.0:
				break
			if rng.randf() < 0.55:
				p.lit.append([Vector3(face.x, by, face.y), band, Color(1.0, 0.82, 0.55), 0.8])
		if h > 10.0 and rng.randf() < 0.6: # a red light on the tall ones
			p.lit.append([Vector3(c.x, h + 1.0, c.y), Vector3(0.4, 0.4, 0.4), Color(1.0, 0.2, 0.15), 2.0])


## (1.35.0) Two big chiller units: cover on the HVAC deck and in Beacon Corner.
static func _chillers(p: ZKit.Plan) -> void:
	_m(p, "chiller", Vector3(-1.0, U, 30.5), 90.0)
	_m(p, "chiller", Vector3(-30.5, 0, -27.0), 0.0)
	_m(p, "hvac", Vector3(-8.0, U, -30.5), 0.0) # on the Penthouse Roof
	# stair huts in the two bare corners (cover to fight round, not open ground to cross)
	_hut(p, Vector3(-27.5, 0, 22.5), 90.0)
	_hut(p, Vector3(19.0, 0, 30.5), 90.0)


## (1.35.0) A roof-access stair hut: rendered block walls, a flat cap, a steel door lit by its lamp, a vent on top.
## `yaw` 90 = its door faces +x.
static func _hut(p: ZKit.Plan, at: Vector3, yaw: float) -> void:
	var s := Vector3(3.6, 3.0, 3.2)
	_box(p, at, s, Color(0.7, 0.7, 0.68), "concrete")
	_box(p, at + Vector3(0, s.y, 0), Vector3(s.x + 0.3, 0.18, s.z + 0.3), Color(0.42, 0.43, 0.44), "concrete")
	var fx := at.x + (s.x * 0.5 + 0.03) * (1.0 if yaw > 0.0 else -1.0)
	p.panels.append([Vector3(fx, 1.05, at.z), Vector3(0.05, 2.1, 1.0), Color(0.24, 0.27, 0.3), "metal"])
	p.beams.append([Vector3(fx, 1.0, at.z + 0.36), Vector3(0.08, 0.05, 0.14), Color(0.7, 0.7, 0.66)]) # its handle
	p.lit.append([Vector3(fx + 0.04 * signf(fx - at.x), 2.5, at.z), Vector3(0.12, 0.16, 0.3), Color(1.0, 0.85, 0.6), 1.6])
	p.lights.append([Vector3(fx + 0.6 * signf(fx - at.x), 2.4, at.z), GOLD, 6.0, 0.5, false])
	_tag(p, Vector3(fx + 0.02 * signf(fx - at.x), 2.75, at.z + 1.0), yaw, "ROOF ACCESS", 0.7, Color(0.12, 0.3, 0.16))
	_m(p, "vent", at + Vector3(0, s.y + 0.18, 0), 0.0)
