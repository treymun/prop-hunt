extends MapBuilder
## Map 12 (1.33.0): Sawmill Crossing, made for Team Deathmatch (2v2 and 4v4), Free for All and Hold the Room. An old timber
## mill in the mountains in autumn, split down the middle by a shallow creek. Each side has its millhouse (the saw hall below,
## a loft ring above with windows looking across the water, two ways up: inside and up the back), a cedar yard and a log yard
## of stacked timber, and a shed by the water (the Wheelhouse with its wheel turning in the creek; the Drying Shed). The
## Covered Bridge crosses in the middle; two stony fords cross at the ends. The whole map is the same turned half way round
## (point symmetry): both teams get the same ground.

const L := 3.6 # m: the millhouses' loft floor
const MH := 7.2 # their walls
const BD := 0.35 # the covered bridge's deck
const WOOD := Color(0.52, 0.34, 0.2)
const DARK := Color(0.3, 0.2, 0.13)
const MD := "res://assets/maps/sawmill/" # the mill's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"saw": Vector3(7.0, 3.45, 1.94), "logs": Vector3(4.07, 2.6, 3.04), "lumber": Vector3(3.3, 3.0, 2.54), "cart": Vector3(4.4, 1.7, 1.71),
	"wheel": Vector3(4.57, 4.4, 1.14), "stump": Vector3(1.6, 1.56, 1.54), "lantern": Vector3(2.01, 3.2, 0.46),
	"gearbox": Vector3(3.0, 2.58, 2.17), # (1.33.1 polish)
	"wagon": Vector3(1.45, 1.9, 4.09), # (1.35.0)
}
const LAMP := Color(1.0, 0.8, 0.52)


static func def() -> Dictionary:
	var grass := Color(0.44, 0.44, 0.24)
	var p := ZKit.Plan.new()

	# ---------------------------------------------------------------- the creek
	p.tints.append([Rect2(-36, -3.2, 72, 6.4), Color(0.22, 0.3, 0.28), 0.03, 0.02, "water"])
	for s: float in [-1.0, 1.0]: # its stony banks: low walls with the fords, the bridge and two gaps left open
		var z := s * 3.45
		for seg: Vector2 in [Vector2(-36.0, -27.5), Vector2(-20.5, -16.2), Vector2(-9.5, -3.2), Vector2(3.2, 9.5), Vector2(16.2, 20.5), Vector2(27.5, 36.0)]:
			p.solids.append([Vector3((seg.x + seg.y) * 0.5, 0.25, z), Vector3(seg.y - seg.x, 0.5, 0.5), Color(0.5, 0.48, 0.44), "block"])
	for x: float in [-24.0, 24.0]: # the fords: a scatter of flat stones under the water
		for i in 6:
			p.marks.append([Rect2(x - 2.6 + (i % 3) * 1.9, -2.6 + int(i / 3) * 2.8, 1.3, 1.1), Color(0.46, 0.44, 0.4), 0.045, "block"])
	p.marks.append([Rect2(-36, -3.6, 72, 0.4), Color(0.36, 0.32, 0.26), 0.02, "dirt"])
	p.marks.append([Rect2(-36, 3.2, 72, 0.4), Color(0.36, 0.32, 0.26), 0.02, "dirt"])

	_bridge(p)
	for s: float in [1.0, -1.0]: # (1: the north half, -1: the same turned round to the south)
		_mill(p, s)
		_cedar_yard(p, s)
		_log_yard(p, s)
		_paths(p, s)
	_wheelhouse(p)
	_drying_shed(p)
	_woods(p)
	_wagons(p)

	var pairs := [[Vector3(-6, 1, -33.0), Vector3(6, 1, 33.0)], [Vector3(-31, 1, -31.0), Vector3(31, 1, 31.0)],
		[Vector3(31, 1, -31.0), Vector3(-31, 1, 31.0)]]
	return {
		"name": "Sawmill Crossing",
		"desc": "Team fights: an old mountain sawmill in autumn across a shallow creek. Two millhouses, the Covered Bridge, the timber yards.",
		"modes": [PH.Mode.TDM, PH.Mode.FFA, PH.Mode.ROOM],
		"outside_name": "the mill yard",
		"half": 36.0, "spot_half": 35.0, "seed": 20261222, "wall_h": MH, "boundary_h": 4.0,
		"boundary_style": {"type": "timber", "top": 1.9, "color": Color(0.46, 0.32, 0.2)},
		"floor_color": grass, "wall_color": WOOD,
		"floor_mat": "grass", "wall_mat": "boards",
		"wainscot_color": DARK, "trim_color": DARK, "trim_mat": "wood",
		"sky_top": Color(0.36, 0.55, 0.82), "sky_horizon": Color(0.92, 0.84, 0.7),
		"sun_rot": Vector3(-32, 205, 0), "sun_color": Color(1.0, 0.86, 0.66),
		"amb_out": "amb_mill_loop",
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
		"plumes": p.plumes,
		"set_dressing": p.dressing,
		"models": p.models,
		"barriers": p.barriers,
		"closed_outside": true,
		"night_lamps": [],
		"rooms": [],
		"levels": [0.0, L],
		"room_names": [
			[Rect2(-12, -30, 24, 14), "North Mill", -1.0, L], [Rect2(-12, 16, 24, 14), "South Mill", -1.0, L],
			[Rect2(-12, -30, 24, 14), "North Mill Loft", L - 0.3, MH], [Rect2(-12, 16, 24, 14), "South Mill Loft", L - 0.3, MH],
			[Rect2(-3, -9, 6, 18), "Covered Bridge", -1.0, 4.0], [Rect2(8, -12, 8, 7), "Wheelhouse", -1.0, 3.2],
			[Rect2(-16, 5, 8, 7), "Drying Shed", -1.0, 3.2], [Rect2(-36, -30, 22, 24), "Cedar Yard", -1.0, 30.0],
			[Rect2(14, 6, 22, 24), "Cedar Stacks", -1.0, 30.0], [Rect2(16, -30, 20, 16), "Log Yard", -1.0, 30.0],
			[Rect2(-36, 14, 20, 16), "Timber Lot", -1.0, 30.0], [Rect2(-36, -3.2, 72, 6.4), "Mill Creek", -1.0, 30.0],
		],
	}


# ---------------------------------------------------------------------------------------------------------------- pieces

static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0) -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale)


static func _tag(p: ZKit.Plan, at: Vector3, yaw: float, text: String, size: float, board: Color) -> void:
	p.signs.append([at, yaw, text, size, board])


## Turned half way round for the south half (s = -1): a point, a rectangle, a yaw.
static func _pt(s: float, v: Vector3) -> Vector3:
	return Vector3(v.x * s, v.y, v.z * s)


static func _rc(s: float, r: Rect2) -> Rect2:
	return r if s > 0.0 else Rect2(-r.position.x - r.size.x, -r.position.y - r.size.y, r.size.x, r.size.y)


static func _yaw(s: float, y: float) -> float:
	return y if s > 0.0 else fmod(y + 180.0, 360.0)


## A wall with openings ([middle, width, bottom, top]) for that half.
static func _wo(p: ZKit.Plan, s: float, axis: String, fixed: float, a: float, b: float, base: float, top: float, holes: Array,
		c: Color, mat: String) -> void:
	var hs: Array = []
	for h: Array in holes:
		hs.append([float(h[0]) * s, h[1], h[2], h[3]])
	ZKit.cut(p, axis, fixed * s, minf(a * s, b * s), maxf(a * s, b * s), 0.3, base, top, hs, c, mat)


static func _box(p: ZKit.Plan, s: float, at: Vector3, size: Vector3, c: Color, mat: String) -> void:
	p.solids.append([_pt(s, at) + Vector3(0, size.y * 0.5, 0), size, c, mat])


## A ramp for that half: `rot` as for the north half (its turn flips the tilt).
static func _mramp(p: ZKit.Plan, s: float, at: Vector3, size: Vector3, rot: Vector3, c: Color, mat: String) -> void:
	p.ramps.append({"pos": _pt(s, at), "size": size, "rot": rot * Vector3(s, 1, s), "color": c, "mat": mat})


## A millhouse (north: x -12..12, z -30..-16): the saw hall with the head saw, a loft ring at 3.6 m round a gap over the hall's
## front (windows across the creek), a stair up inside and one up the back to a loft door, a roof.
static func _mill(p: ZKit.Plan, s: float) -> void:
	var n := s > 0.0
	var dn := ZKit.DOOR_TOP
	p.marks.append([_rc(s, Rect2(-11.85, -29.85, 23.7, 13.7)), Color(0.5, 0.36, 0.23), 0.02, "wood_floor"]) # the hall's plank floor
	# the ground floor's walls (front: two doors and the wide log doors; back: a door; sides: a door each)
	_wo(p, s, "x", -16.0, -12.0, 12.0, 0.0, L, [[-7.0, 2.6, 0.0, dn], [7.0, 2.6, 0.0, dn], [0.0, 4.0, 0.0, 3.2],
		[-10.4, 1.4, 1.1, 2.4], [10.4, 1.4, 1.1, 2.4]], WOOD, "boards")
	_wo(p, s, "x", -30.0, -12.0, 12.0, 0.0, L, [[0.0, 2.4, 0.0, dn], [-7.0, 1.6, 1.1, 2.4]], WOOD, "boards")
	_wo(p, s, "z", -12.0, -30.0, -16.0, 0.0, L, [[-23.0, 2.4, 0.0, dn], [-27.5, 1.4, 1.1, 2.4], [-19.0, 1.4, 1.1, 2.4]], WOOD, "boards")
	_wo(p, s, "z", 12.0, -30.0, -16.0, 0.0, L, [[-23.0, 2.4, 0.0, dn], [-27.5, 1.4, 1.1, 2.4], [-19.0, 1.4, 1.1, 2.4]], WOOD, "boards")
	for d: Array in [[Vector2(-7, -16), 2.6, "x"], [Vector2(7, -16), 2.6, "x"], [Vector2(0, -16), 4.0, "x"], [Vector2(0, -30), 2.4, "x"],
			[Vector2(-12, -23), 2.4, "z"], [Vector2(12, -23), 2.4, "z"]]:
		var c: Vector2 = d[0]
		p.doorways.append([Vector2(c.x * s, c.y * s), d[1], d[2], true])
	# the loft's walls: windows all along the front (across the creek), two at each side, the back door at x 9.5
	var lw := WOOD.darkened(0.08)
	_wo(p, s, "x", -16.0, -12.0, 12.0, L, MH, [[-8.5, 2.2, L + 0.95, L + 2.4], [-3.0, 2.2, L + 0.95, L + 2.4],
		[3.0, 2.2, L + 0.95, L + 2.4], [8.5, 2.2, L + 0.95, L + 2.4]], lw, "boards")
	_wo(p, s, "x", -30.0, -12.0, 12.0, L, MH, [[9.5, 1.6, L, L + dn], [-4.0, 1.6, L + 1.0, L + 2.3]], lw, "boards")
	_wo(p, s, "z", -12.0, -30.0, -16.0, L, MH, [[-21.5, 1.6, L + 1.0, L + 2.3], [-27.0, 1.6, L + 1.0, L + 2.3]], lw, "boards")
	_wo(p, s, "z", 12.0, -30.0, -16.0, L, MH, [[-21.5, 1.6, L + 1.0, L + 2.3], [-27.0, 1.6, L + 1.0, L + 2.3]], lw, "boards")
	p.doorways.append([Vector2(9.5 * s, -30.0 * s), 1.6, "x", false, L]) # (its trim below: MapBuilder frames from the ground)
	for x: float in [8.62, 10.38]:
		p.beams.append([_pt(s, Vector3(x, L + dn * 0.5, -30.0)), Vector3(0.16, dn, 0.4), DARK])
	p.beams.append([_pt(s, Vector3(9.5, L + dn + 0.08, -30.0)), Vector3(1.92, 0.16, 0.4), DARK])
	# the loft ring (back, front, the two sides) and the railings round its gap
	var plank := Color(0.46, 0.32, 0.2)
	for r: Rect2 in [Rect2(-12, -30, 24, 6), Rect2(-12, -18.5, 24, 2.5), Rect2(-12, -24, 2.5, 5.5), Rect2(9.5, -24, 2.5, 5.5)]:
		var q := _rc(s, r)
		p.solids.append([Vector3(q.get_center().x, L - 0.12, q.get_center().y), Vector3(q.size.x, 0.24, q.size.y), plank, "wood_floor"])
	for r: Array in [[Vector3(-9.5, L, -24.0), Vector3(-1.2, L, -24.0)], [Vector3(-9.5, L, -18.5), Vector3(9.5, L, -18.5)],
			[Vector3(9.5, L, -24.0), Vector3(9.5, L, -18.5)], [Vector3(-9.5, L, -21.4), Vector3(-9.5, L, -18.5)], [Vector3(0.5, L, -24.0), Vector3(9.5, L, -24.0)]]:
		p.railings.append([_pt(s, r[0]), _pt(s, r[1]), DARK])
	# inside: the stair from the hall up west onto the loft's west side (along the back loft's edge)
	var a := rad_to_deg(atan(L / 9.0))
	_mramp(p, s, Vector3(-4.85, L * 0.5, -22.65), Vector3(9.7, 0.22, 2.5), Vector3(0, 0, -a), plank, "wood_floor")
	# outside: the stair up the back wall east to the loft door, its landing
	_mramp(p, s, Vector3(3.1, L * 0.5, -32.25), Vector3(9.7, 0.22, 2.5), Vector3(0, 0, a), plank, "wood_floor")
	var land := _rc(s, Rect2(7.6, -33.6, 3.8, 3.6))
	p.solids.append([Vector3(land.get_center().x, L - 0.12, land.get_center().y), Vector3(land.size.x, 0.24, land.size.y), plank, "wood_floor"])
	for c: Vector2 in [Vector2(7.8, -33.4), Vector2(11.2, -33.4)]:
		_box(p, s, Vector3(c.x, 0, c.y), Vector3(0.24, L - 0.24, 0.24), DARK, "wood")
	p.railings.append([_pt(s, Vector3(7.6, L, -33.6)), _pt(s, Vector3(11.4, L, -33.6)), DARK])
	p.railings.append([_pt(s, Vector3(11.4, L, -33.6)), _pt(s, Vector3(11.4, L, -30.0)), DARK])
	p.railings.append([_pt(s, Vector3(-1.8, L, -33.55)), _pt(s, Vector3(7.6, L, -33.55)), DARK])
	# the roof (over the loft) and its timbers
	var roof := _rc(s, Rect2(-12.6, -30.6, 25.2, 15.2))
	p.solids.append([Vector3(roof.get_center().x, MH + 0.14, roof.get_center().y), Vector3(roof.size.x, 0.28, roof.size.y), Color(0.32, 0.22, 0.18), "boards"])
	p.solids.append([Vector3(roof.get_center().x, MH + 0.5, roof.get_center().y), Vector3(roof.size.x - 3.0, 0.44, roof.size.y - 6.0), Color(0.3, 0.2, 0.16), "boards"])
	for x: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		p.beams.append([_pt(s, Vector3(x, MH - 0.2, -23.0)), Vector3(0.26, 0.34, 13.6), DARK])
	# in the hall: the head saw under the back loft, sawdust, a stump and a lantern; lamps above
	_m(p, "saw", _pt(s, Vector3(2.0, 0, -27.0)), _yaw(s, 0.0))
	p.marks.append([_rc(s, Rect2(-3.0, -29.4, 6.0, 1.6)), Color(0.78, 0.64, 0.42), 0.03, "dirt"]) # sawdust
	_m(p, "stump", _pt(s, Vector3(-9.0, 0, -27.8)), _yaw(s, 30.0))
	_box(p, s, Vector3(8.6, 0, -19.0), Vector3(2.4, 1.0, 1.4), DARK, "wood") # a workbench
	_m(p, "lumber", _pt(s, Vector3(-8.4, 0, -19.6)), _yaw(s, 0.0))
	for x: float in [-6.0, 0.0, 6.0]:
		p.hang.append([_pt(s, Vector3(x, L - 0.95, -17.3)), LAMP, 9.0, 1.0, L - 0.24]) # (under the front loft)
		p.hang.append([_pt(s, Vector3(x, MH - 1.2, -27.0)), LAMP, 9.0, 0.9, MH])
	_tag(p, _pt(s, Vector3(0, 4.2, -15.82)), _yaw(s, 0.0), "NORTH MILL" if n else "SOUTH MILL", 2.2, Color(0.25, 0.16, 0.1))
	_tag(p, _pt(s, Vector3(0, 2.6, -29.82)), _yaw(s, 0.0), "KEEP HANDS CLEAR OF THE SAW", 1.4, Color(0.7, 0.2, 0.14))
	# (1.33.1) the boiler's chimney through the roof, smoking: you can tell which way is which mill from anywhere
	var ch := _pt(s, Vector3(-8.5, 0, -27.5))
	p.solids.append([Vector3(ch.x, MH + 1.8, ch.z), Vector3(1.1, 3.6, 1.1), Color(0.5, 0.26, 0.2), "brick"])
	p.solids.append([Vector3(ch.x, MH + 3.68, ch.z), Vector3(1.3, 0.16, 1.3), Color(0.35, 0.2, 0.16), "brick"])
	p.plumes.append([Vector3(ch.x, MH + 3.9, ch.z), "smoke", Vector3(0.3, 0.1, 0.3)])
	# names for the yard's parts where a call-out lands (painted on the boards)
	_tag(p, _pt(s, Vector3(-12.17, 3.32, -23.0)), _yaw(s, 270.0), "SAW HALL", 0.8, Color(0.25, 0.16, 0.1))


## The Covered Bridge over the middle of the creek: a timber deck 0.35 m up, slatted sides with windows, a roof.
static func _bridge(p: ZKit.Plan) -> void:
	var plank := Color(0.48, 0.33, 0.2)
	var red := Color(0.55, 0.2, 0.15)
	p.solids.append([Vector3(0, BD * 0.5, 0), Vector3(6.0, BD, 18.0), plank, "wood_floor"])
	var a := rad_to_deg(atan(BD / 2.0))
	p.ramps.append({"pos": Vector3(0, BD * 0.5, -10.0), "size": Vector3(6.0, 0.12, 2.05), "rot": Vector3(-a, 0, 0), "color": plank, "mat": "wood_floor"})
	p.ramps.append({"pos": Vector3(0, BD * 0.5, 10.0), "size": Vector3(6.0, 0.12, 2.05), "rot": Vector3(a, 0, 0), "color": plank, "mat": "wood_floor"})
	for x: float in [-3.0, 3.0]:
		ZKit.cut(p, "z", x, -9.0, 9.0, 0.24, BD, BD + 3.2,
			[[-5.0, 2.0, BD + 1.0, BD + 2.2], [0.0, 2.0, BD + 1.0, BD + 2.2], [5.0, 2.0, BD + 1.0, BD + 2.2]], red, "boards")
	p.solids.append([Vector3(0, BD + 3.32, 0), Vector3(7.4, 0.24, 19.0), Color(0.3, 0.22, 0.18), "boards"])
	p.solids.append([Vector3(0, BD + 3.66, 0), Vector3(4.6, 0.44, 19.0), Color(0.28, 0.2, 0.16), "boards"])
	p.solids.append([Vector3(0, BD + 4.0, 0), Vector3(1.8, 0.3, 19.0), Color(0.26, 0.18, 0.14), "boards"])
	for z: float in [-7.5, -2.5, 2.5, 7.5]:
		p.beams.append([Vector3(0, BD + 2.95, z), Vector3(5.8, 0.24, 0.24), DARK]) # (into the side walls)
	for z: float in [-6.0, 6.0]:
		p.hang.append([Vector3(0, BD + 2.5, z), LAMP, 8.0, 0.9, BD + 3.2])
	_tag(p, Vector3(0, BD + 2.9, -9.06), 180.0, "MILL CREEK BRIDGE 1896", 1.6, Color(0.25, 0.16, 0.1))
	_tag(p, Vector3(0, BD + 2.9, 9.06), 0.0, "MILL CREEK BRIDGE 1896", 1.6, Color(0.25, 0.16, 0.1))


## A cedar yard (north-west): rows of stacked boards on skids, lanes between them, a sawhorse and a lantern.
static func _cedar_yard(p: ZKit.Plan, s: float) -> void:
	for at: Array in [[Vector3(-31.0, 0, -25.5), 0.0], [Vector3(-24.5, 0, -25.5), 0.0], [Vector3(-31.5, 0, -17.5), 90.0],
			[Vector3(-24.0, 0, -18.0), 0.0], [Vector3(-18.5, 0, -12.0), 90.0], [Vector3(-30.0, 0, -10.0), 0.0], [Vector3(-23.5, 0, -8.5), 0.0]]:
		_m(p, "lumber", _pt(s, at[0]), _yaw(s, float(at[1])))
	_box(p, s, Vector3(-27.5, 0, -14.0), Vector3(2.4, 0.9, 0.5), DARK, "wood") # a sawhorse
	_m(p, "lantern", _pt(s, Vector3(-20.0, 0, -22.0)), _yaw(s, 0.0))
	p.lights.append([_pt(s, Vector3(-20.0, 3.0, -22.0)), LAMP, 10.0, 0.6, false])
	_tag(p, _pt(s, Vector3(-35.7, 1.5, -18.0)), _yaw(s, 90.0), "CEDAR YARD" if s > 0.0 else "CEDAR STACKS", 1.4, Color(0.3, 0.2, 0.12))


## A log yard (north-east): log piles, the logging cart, a chopping stump.
static func _log_yard(p: ZKit.Plan, s: float) -> void:
	_m(p, "logs", _pt(s, Vector3(24.0, 0, -27.0)), _yaw(s, 0.0))
	_m(p, "logs", _pt(s, Vector3(31.5, 0, -19.5)), _yaw(s, 90.0))
	_m(p, "logs", _pt(s, Vector3(21.0, 0, -19.0)), _yaw(s, 0.0))
	_m(p, "cart", _pt(s, Vector3(27.5, 0, -15.0)), _yaw(s, 20.0))
	_m(p, "stump", _pt(s, Vector3(33.0, 0, -9.5)), _yaw(s, 0.0))
	_m(p, "lantern", _pt(s, Vector3(17.0, 0, -15.0)), _yaw(s, 0.0))
	p.lights.append([_pt(s, Vector3(17.0, 3.0, -15.0)), LAMP, 10.0, 0.6, false])


## The dirt tracks: from the millhouses' doors down to the bridge and the fords, and the back road.
static func _paths(p: ZKit.Plan, s: float) -> void:
	var dirt := Color(0.45, 0.36, 0.26)
	for r: Rect2 in [Rect2(-2.5, -16, 5, 5), Rect2(-36, -34, 72, 3.6), Rect2(-26, -15, 4, 11.5), Rect2(22, -12, 4, 8.5), Rect2(-12, -15.5, 24, 3.6)]:
		p.marks.append([_rc(s, r), dirt, 0.016, "dirt"])
	_m(p, "lantern", _pt(s, Vector3(-4.4, 0, -11.5)), _yaw(s, 0.0))
	p.lights.append([_pt(s, Vector3(-4.4, 3.0, -11.5)), LAMP, 9.0, 0.55, false])


## The Wheelhouse (north bank, east): a timber shed with its wheel in the creek, the gearing inside.
static func _wheelhouse(p: ZKit.Plan) -> void:
	p.marks.append([Rect2(8.15, -11.85, 7.7, 6.7), Color(0.5, 0.36, 0.23), 0.02, "wood_floor"])
	ZKit.cut(p, "z", 8.0, -12.0, -5.0, 0.3, 0.0, 3.2, [[-8.5, 2.2, 0.0, ZKit.DOOR_TOP]], WOOD, "boards")
	ZKit.cut(p, "z", 16.0, -12.0, -5.0, 0.3, 0.0, 3.2, [[-9.5, 1.4, 1.1, 2.3]], WOOD, "boards")
	ZKit.cut(p, "x", -12.0, 8.0, 16.0, 0.3, 0.0, 3.2, [[13.5, 2.2, 0.0, ZKit.DOOR_TOP]], WOOD, "boards")
	ZKit.cut(p, "x", -5.0, 8.0, 16.0, 0.3, 0.0, 3.2, [[10.0, 1.4, 1.1, 2.3]], WOOD, "boards")
	p.doorways.append([Vector2(8.0, -8.5), 2.2, "z", true])
	p.doorways.append([Vector2(13.5, -12.0), 2.2, "x", true])
	ZKit.ceiling(p, Rect2(7.6, -12.4, 8.8, 7.8), 3.2, Color(0.32, 0.22, 0.18), "boards")
	_m(p, "wheel", Vector3(13.5, 0, -3.2), 0.0)
	_m(p, "gearbox", Vector3(13.5, 0, -6.24), 0.0) # the gearing the wheel drives (1.33.1: a model, not a grey block)
	p.beams.append([Vector3(13.5, 1.0, -4.6), Vector3(0.3, 0.3, 2.2), Color(0.25, 0.25, 0.25)]) # the axle through the wall
	p.hang.append([Vector3(11.0, 2.5, -8.5), LAMP, 8.0, 0.9, 3.2])
	_tag(p, Vector3(10.4, 2.7, -12.18), 180.0, "WHEELHOUSE", 1.2, Color(0.25, 0.16, 0.1))
	_tag(p, Vector3(13.5, 2.8, -5.17), 180.0, "MIND THE GEARS", 0.8, Color(0.7, 0.2, 0.14))


## The Drying Shed (south bank, west; the Wheelhouse turned round): open slatted sides, boards racked to dry.
static func _drying_shed(p: ZKit.Plan) -> void:
	p.marks.append([Rect2(-15.85, 5.15, 7.7, 6.7), Color(0.5, 0.36, 0.23), 0.02, "wood_floor"])
	ZKit.cut(p, "z", -8.0, 5.0, 12.0, 0.3, 0.0, 3.2, [[8.5, 2.2, 0.0, ZKit.DOOR_TOP]], WOOD, "boards")
	ZKit.cut(p, "z", -16.0, 5.0, 12.0, 0.3, 0.0, 3.2, [[9.5, 1.4, 1.1, 2.3]], WOOD, "boards")
	ZKit.cut(p, "x", 12.0, -16.0, -8.0, 0.3, 0.0, 3.2, [[-13.5, 2.2, 0.0, ZKit.DOOR_TOP]], WOOD, "boards")
	ZKit.cut(p, "x", 5.0, -16.0, -8.0, 0.3, 0.0, 3.2, [[-10.0, 1.4, 1.1, 2.3]], WOOD, "boards")
	p.doorways.append([Vector2(-8.0, 8.5), 2.2, "z", true])
	p.doorways.append([Vector2(-13.5, 12.0), 2.2, "x", true])
	ZKit.ceiling(p, Rect2(-16.4, 4.6, 8.8, 7.8), 3.2, Color(0.32, 0.22, 0.18), "boards")
	p.blocks.append({"r": Vector4(-13.5, 6.2, 2.6, 1.2), "h": 1.4, "color": Color(0.58, 0.38, 0.24), "mat": "wood"}) # boards racked
	for z: float in [6.5, 10.5]:
		p.beams.append([Vector3(-12.0, 2.6, z), Vector3(7.6, 0.12, 0.12), DARK]) # drying racks overhead
	p.hang.append([Vector3(-11.0, 2.5, 8.5), LAMP, 8.0, 0.9, 3.2])
	_tag(p, Vector3(-10.4, 2.7, 12.18), 0.0, "DRYING SHED", 1.2, Color(0.25, 0.16, 0.1))


## The woods round the mill: autumn trees inside the fence corners and a deep ring of them outside it.
static func _woods(p: ZKit.Plan) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1896
	var g := Color(0.4, 0.4, 0.22)
	for r: Rect2 in [Rect2(-70, -70, 140, 34), Rect2(-70, 36, 140, 34), Rect2(-70, -36, 34, 72), Rect2(36, -36, 34, 72)]: # the ground past the fence
		p.solids.append([Vector3(r.get_center().x, -0.5, r.get_center().y), Vector3(r.size.x, 1.0, r.size.y), g, "grass"])
	for c: Vector2 in [Vector2(-34, -34), Vector2(-17, -34), Vector2(34, -24), Vector2(34, 2), Vector2(-34, 8)]:
		for s: float in [1.0, -1.0]:
			p.trees.append([Vector3(c.x * s, 0, c.y * s), 7.0 + absf(c.x + c.y) * 0.05])
			p.plumes.append([Vector3(c.x * s, 5.5, c.y * s), "leaves", Vector3(2.5, 0.6, 2.5)]) # (1.33.1) its leaves coming down
	for i in 56:
		var a := TAU * i / 56.0 + rng.randf_range(-0.04, 0.04)
		var r := rng.randf_range(39.0, 50.0)
		p.trees.append([Vector3(cos(a) * r, 0, sin(a) * r), rng.randf_range(8.0, 13.0)])
	for i in 40: # a second, further ring so no gap shows the edge of the world
		var a := TAU * (i + 0.5) / 40.0
		var r := rng.randf_range(52.0, 62.0)
		p.trees.append([Vector3(cos(a) * r, 0, sin(a) * r), rng.randf_range(10.0, 15.0)])


## (1.35.0) Timber wagons loaded and chained, in the Timber Lot and the Log Yard.
static func _wagons(p: ZKit.Plan) -> void:
	_m(p, "wagon", Vector3(-24.0, 0, 22.0), 20.0)
	_m(p, "wagon", Vector3(33.5, 0, -25.5), 0.0)
