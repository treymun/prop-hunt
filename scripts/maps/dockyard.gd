extends MapBuilder
## Map 9 (1.33.0): Cargo Dockyard, made for Bomb (and Team Deathmatch, Hold the Room). A sunlit container port: the attackers
## come in at the Truck Gate in the south; the defenders start in the Harbor Office on the quay in the north, between the two
## sites. Site A is the Customs Warehouse in the west (a catwalk round two walls, two ways in from the quay side to take it
## back); Site B is the Fuel Pier in the east, open to the water, its tanks the cover. Three lanes: the Container Stacks up
## the west, the Crane Yard in the middle under the gantry crane (a connector tunnel through the container walls on each
## side), Pump House Row up the east. Defenders get to both sites a good 3 s first (tools/bomb_sites.gd).
## (1.35.0) Laid out again to play like a classic tactical bomb map: A Main is one way through the stacks (a gap at the end
## of a container wall, a narrow alley, the yard in front of the warehouse); Mid is a funnel off the gate into the crane yard
## with one pair of Mid Doors onto the quay; B Main runs down the open row past the pump house to the pier's east arch, and
## B Short is its own strip from Mid's connector to the west arch. Cover on both sites to play round.

const WH := 8.0 # m: the Customs Warehouse
const HO := 3.8 # the offices on the quay
const HY := 6.0 # the yard's concrete walls (nobody climbs out)
const DECK := 3.6 # the warehouse catwalk
const CT := 2.59 # a container's height (one tier)
const WC := Color(0.66, 0.64, 0.6)
const WM := "concrete"
const MD := "res://assets/maps/dockyard/" # the yard's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"container": Vector3(6.06, 2.59, 2.34), "container2": Vector3(6.06, 2.59, 2.38), "crane": Vector3(24.0, 20.35, 8.21), "shipbow": Vector3(36.0, 33.0, 40.67),
	"tank": Vector3(9.0, 3.16, 2.71), "forklift": Vector3(2.48, 2.3, 1.36), "scanner": Vector3(4.0, 3.19, 2.78),
	"pallets": Vector3(2.19, 1.4, 1.79), "pump": Vector3(1.7, 1.6, 0.96), "bollard": Vector3(0.74, 0.7, 0.98),
	"drums": Vector3(1.56, 1.15, 1.29), "cabin": Vector3(7.03, 2.6, 3.75), # (1.35.0)
}
const ATT := Vector3(0, 1, 32.0) # the attackers' start (the Truck Gate)
const DEF := Vector3(0, 1, -29.0) # the defenders' (the Harbor Office)
const FLOOD := Color(1.0, 0.92, 0.78)


static func def() -> Dictionary:
	var asphalt := Color(0.3, 0.3, 0.3)
	var concrete := Color(0.55, 0.54, 0.51)
	var boards := Color(0.42, 0.34, 0.26)
	var steel := Color(0.22, 0.24, 0.25)
	var yellow := Color(0.85, 0.66, 0.12)
	var brick := Color(0.52, 0.34, 0.27)
	var p := ZKit.Plan.new()
	ZKit.exact = true # (walls keep their own heights)

	var gate := Rect2(-18, 24, 36, 14)
	var mid := Rect2(-18, -14, 36, 38)
	var quay := Rect2(-18, -24, 36, 10)
	var office := Rect2(-8, -34, 16, 10)
	var customs := Rect2(-18, -34, 10, 10)
	var weigh := Rect2(8, -34, 10, 10)
	var site_a := Rect2(-44, -34, 26, 28)
	var site_b := Rect2(18, -34, 26, 28)
	var stacks := Rect2(-44, -6, 26, 44)
	var pumps := Rect2(18, -6, 26, 44)

	# ---------------------------------------------------------------- the yard's outer walls (concrete, the quay's edge on the water)
	ZKit.run(p, "x", 38.0, -44.0, 44.0, HY, WC, WM, [], [], 1.0, 0.4)
	ZKit.run(p, "z", -44.0, -34.0, 38.0, HY, WC, WM, [], [], 1.0, 0.4)
	ZKit.run(p, "z", 44.0, -6.0, 38.0, HY, WC, WM, [], [], 1.0, 0.4)
	ZKit.run(p, "x", -34.0, -44.0, 18.0, HY, WC, WM, [], [], 1.0, 0.4) # (behind the warehouse and the offices)
	# the pier's edge: a kerb, a rail, and an invisible wall over it (the water is out of bounds)
	for e: Array in [[Vector3(31.0, 0.3, -34.1), Vector3(26.2, 0.6, 0.4)], [Vector3(44.1, 0.3, -20.0), Vector3(0.4, 0.6, 28.2)]]:
		p.solids.append([e[0], e[1], concrete, "concrete"])
		p.barriers.append([(e[0] as Vector3) + Vector3(0, HY * 0.5, 0), Vector3(maxf((e[1] as Vector3).x, 0.4), HY, maxf((e[1] as Vector3).z, 0.4))])
	p.railings.append([Vector3(18.4, 0.6, -33.8), Vector3(43.8, 0.6, -33.8), steel])
	p.railings.append([Vector3(43.8, 0.6, -33.8), Vector3(43.8, 0.6, -6.4), steel])

	# ---------------------------------------------------------------- the buildings on the quay
	ZKit.run(p, "z", -18.0, -34.0, -6.0, WH, WC, "brick", [[-29.0, 2.4], [-19.0, 3.0]]) # the warehouse's east wall
	ZKit.run(p, "x", -6.0, -44.0, -18.0, WH, WC, "brick", [[-24.0, 2.4]], [], 1.0, 0.3, Color(0.24, 0.17, 0.11), [[-34.0, 5.0, 4.6]]) # ...its south wall: A Main, the side door
	ZKit.run(p, "x", -24.0, -18.0, 18.0, HO, WC, "block", [[-13.0, 2.0], [-4.0, 2.0], [4.0, 2.0], [13.0, 2.0]]) # the offices' fronts on the quay
	ZKit.run(p, "z", -8.0, -34.0, -24.0, HO, WC, "block", [[-29.0, 2.0]])
	ZKit.run(p, "z", 8.0, -34.0, -24.0, HO, WC, "block", [[-29.0, 2.0]])
	ZKit.run(p, "z", 18.0, -34.0, -24.0, HO, WC, "block", [[-29.0, 2.0]]) # the weigh station onto the pier
	ZKit.run(p, "z", 18.0, -24.0, -6.0, HY, WC, WM, [], [], 1.0, 0.3, Color(0.24, 0.17, 0.11), [[-19.0, 6.0, 4.6]]) # the pier's back wall: open onto the quay
	ZKit.run(p, "x", -6.0, 18.0, 44.0, HY, WC, WM, [], [], 1.0, 0.3, Color(0.24, 0.17, 0.11), [[24.5, 5.0, 4.6], [37.5, 4.0, 4.6]]) # the pier | Pump House Row
	for r: Rect2 in [office, customs, weigh]:
		ZKit.ceiling(p, r, HO, Color(0.82, 0.82, 0.8), "ceiling", 0.0)
	ZKit.ceiling(p, site_a, WH, Color(0.4, 0.4, 0.4), "ceiling_metal", 4.4, steel)

	# ---------------------------------------------------------------- floors
	ZKit.floor_of(p, gate, asphalt, "asphalt")
	ZKit.floor_of(p, mid, asphalt.lightened(0.04), "asphalt")
	ZKit.floor_of(p, quay, concrete, "concrete")
	ZKit.floor_of(p, stacks, asphalt.darkened(0.04), "asphalt")
	ZKit.floor_of(p, pumps, concrete.darkened(0.1), "concrete")
	ZKit.floor_of(p, site_a, Color(0.5, 0.5, 0.48), "concrete")
	ZKit.floor_of(p, site_b, boards, "boards")
	ZKit.floor_of(p, office, Color(0.36, 0.4, 0.42), "vinyl")
	ZKit.floor_of(p, customs, Color(0.4, 0.42, 0.4), "vinyl")
	ZKit.floor_of(p, weigh, Color(0.42, 0.4, 0.37), "vinyl")

	_gate(p, steel, yellow)
	_crane_yard(p, steel, yellow)
	_quay(p, steel, yellow, concrete)
	_warehouse(p, steel, yellow)
	_pier(p, steel, yellow, concrete)
	_stacks(p)
	_pump_row(p, steel, brick)
	_offices(p, steel)
	_beyond(p, steel, concrete)
	_yard_kit(p)

	ZKit.exact = false
	return {
		"name": "Cargo Dockyard",
		"desc": "Bomb: a sunlit container port. The Customs Warehouse, the Crane Yard, the Fuel Pier.",
		"modes": [PH.Mode.BOMB, PH.Mode.TDM, PH.Mode.ROOM],
		"outside_name": "the harbour",
		"amb_out": "amb_dock_loop",
		"half": 50.0, "spot_half": 44.0, "seed": 20261219, "wall_h": HY, "boundary_h": 14.0,
		"boundary_style": {"type": "railing", "solid": 0.0, "top": 1.1, "color": Color(0.5, 0.52, 0.52)}, # (1.33.1: see-through: the port goes on past the yard)
		"floor_color": Color(0.07, 0.15, 0.17), "wall_color": WC, # (the ground left over is the water past the pier)
		"floor_mat": "painted", "wall_mat": WM,
		"wainscot_color": Color(0.3, 0.36, 0.4), "trim_color": steel, "trim_mat": "painted_metal",
		"sky_top": Color(0.28, 0.5, 0.82), "sky_horizon": Color(0.82, 0.86, 0.88),
		"sun_rot": Vector3(-52, 38, 0), "sun_color": Color(1.0, 0.94, 0.82),
		"prop_spawn": ATT, "hunter_spawn": DEF,
		"spawn_pairs": [[ATT, DEF], [Vector3(-31, 1, 30.0), Vector3(29, 1, -20.5)], [Vector3(31, 1, 30.0), Vector3(-31, 1, -26.0)]],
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
			[Rect2(22.0, -6.0, 6.0, 20.0), "B Short", -1.0, 30.0], [Rect2(-28.0, 2.0, 6.0, 16.0), "A Alley", -1.0, 30.0],
			[Rect2(-44.0, -6.0, 26.0, 8.0), "Warehouse Yard", -1.0, 30.0], [Rect2(-6.0, 12.0, 12.0, 12.0), "Top Mid", -1.0, 30.0],
			[office, "Harbor Office", -1.0, HO], [customs, "Customs Office", -1.0, HO], [weigh, "Weigh Station", -1.0, HO],
			[site_a, "Customs Warehouse", -1.0, WH], [site_b, "Fuel Pier", -1.0, 30.0], [quay, "Quay Road", -1.0, 30.0],
			[gate, "Truck Gate", -1.0, 30.0], [mid, "Crane Yard", -1.0, 30.0], [stacks, "Container Stacks", -1.0, 30.0],
			[pumps, "Pump House Row", -1.0, 30.0],
		],
	}


# ---------------------------------------------------------------------------------------------------------------- pieces

static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0) -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale)


## One shipping container (red or blue by `blue`), `tier` 0 on the ground, 1 on top of another.
static func _box(p: ZKit.Plan, x: float, z: float, yaw: float, tier := 0, blue := false) -> void:
	_m(p, "container2" if blue else "container", Vector3(x, tier * CT, z), yaw)


## A wall of containers along `axis` from `a` to `b` (each a little in or out, so their ends never fight), `tiers` high;
## `gaps`: [[middle, width]] left open at the bottom (the top tier bridges them: a tunnel).
static func _stack_run(p: ZKit.Plan, axis: String, fixed: float, a: float, b: float, tiers: int, gaps := [], seed := 0) -> void:
	var L: float = SIZE["container"].x
	var yaw := 0.0 if axis == "x" else 90.0
	for t in tiers:
		var spans: Array = [[a, b]]
		if t == 0:
			for g: Array in gaps:
				var out: Array = []
				for s: Array in spans:
					var lo := float(g[0]) - float(g[1]) * 0.5
					var hi := float(g[0]) + float(g[1]) * 0.5
					if hi <= float(s[0]) or lo >= float(s[1]):
						out.append(s)
						continue
					if lo > float(s[0]):
						out.append([float(s[0]), lo])
					if hi < float(s[1]):
						out.append([hi, float(s[1])])
				spans = out
		for s: Array in spans:
			var len := float(s[1]) - float(s[0])
			if len < 1.0:
				continue
			var n := maxi(ceili(len / L), 1)
			var step := 0.0 if n == 1 else (len - L) / (n - 1)
			for i in n:
				var c := float(s[0]) + L * 0.5 + step * i if n > 1 else (float(s[0]) + float(s[1])) * 0.5
				var off := 0.06 * (1 if (i + t + seed) % 2 == 0 else -1)
				var blue := (i * 3 + t + seed) % 5 < 2
				if axis == "x":
					_box(p, c, fixed + off, yaw, t, blue)
				else:
					_box(p, fixed + off, c, yaw, t, blue)


## A floodlight on a mast: the pole, the lamp head, its light.
static func _flood(p: ZKit.Plan, at: Vector3, h := 9.0, aim := Vector3.ZERO, energy := 1.0) -> void:
	p.solids.append([at + Vector3(0, h * 0.5, 0), Vector3(0.3, h, 0.3), Color(0.5, 0.52, 0.52), "painted_metal"])
	p.panels.append([at + Vector3(0, h + 0.2, 0), Vector3(1.4, 0.5, 0.5), Color(0.2, 0.2, 0.2), "painted_metal"])
	p.lit.append([at + Vector3(0, h, 0), Vector3(1.2, 0.08, 0.4), FLOOD, 2.6])
	p.lights.append([at + Vector3(0, h - 0.6, 0) + aim, FLOOD, 22.0, energy, false])


static func _tag(p: ZKit.Plan, at: Vector3, yaw: float, text: String, size: float, ink := Color(0.95, 0.95, 0.92)) -> void:
	p.signs.append([at, yaw, text, size, ink])


## The Truck Gate: the attackers come in here. Its gates (shut), the guard booth, a lorry's trailer parked up.
static func _gate(p: ZKit.Plan, steel: Color, yellow: Color) -> void:
	p.panels.append([Vector3(0, 2.2, 37.75), Vector3(12.0, 4.4, 0.12), Color(0.3, 0.33, 0.34), "painted_metal"]) # the gates
	for x: float in [-6.2, 6.2]:
		p.solids.append([Vector3(x, 2.6, 37.6), Vector3(0.5, 5.2, 0.5), yellow, "painted"])
	_tag(p, Vector3(0, 5.2, 37.62), 180.0, "HALVARD CONTAINER TERMINAL - GATE 3", 1.6)
	p.blocks.append({"r": Vector4(12.5, 34.5, 3.0, 2.6), "h": 2.7, "color": Color(0.7, 0.7, 0.66), "mat": "painted"}) # the guard booth
	p.panels.append([Vector3(12.5, 2.85, 34.5), Vector3(3.4, 0.2, 3.0), steel, "painted_metal"])
	# (1.35.1) the booth was a plain white box: a door onto the lane, windows all round, a sill band, a lamp and its name
	var frame := Color(0.86, 0.86, 0.82)
	var pane := Color(0.14, 0.18, 0.2)
	p.panels.append([Vector3(10.97, 1.05, 35.15), Vector3(0.05, 2.1, 0.9), Color(0.26, 0.3, 0.34), "painted_metal"]) # the door
	p.panels.append([Vector3(10.94, 1.0, 35.45), Vector3(0.04, 0.05, 0.14), steel, "metal"]) # its handle
	for w: Array in [[Vector3(10.98, 1.75, 33.95), Vector3(0.04, 1.0, 1.2)], [Vector3(12.5, 1.75, 33.18), Vector3(2.2, 1.0, 0.04)],
			[Vector3(12.5, 1.75, 35.82), Vector3(2.2, 1.0, 0.04)], [Vector3(14.02, 1.75, 34.5), Vector3(0.04, 1.0, 1.4)]]:
		var c: Vector3 = w[0]
		var sz: Vector3 = w[1]
		var out := Vector3(signf(c.x - 12.5) if sz.x < 0.1 else 0.0, 0, signf(c.z - 34.5) if sz.z < 0.1 else 0.0)
		p.panels.append([c, sz + Vector3(0.0 if sz.x < 0.1 else 0.14, 0.14, 0.0 if sz.z < 0.1 else 0.14), frame, "painted_metal"])
		p.panels.append([c + out * 0.015, sz, pane, "glass"])
		p.panels.append([c + out * 0.03 + Vector3(0, -0.56, 0), Vector3(sz.x + (0.0 if sz.x < 0.1 else 0.24), 0.06, sz.z + (0.0 if sz.z < 0.1 else 0.24)) + out.abs() * 0.12, frame, "painted_metal"]) # the sill
	p.panels.append([Vector3(12.5, 0.15, 34.5), Vector3(3.06, 0.3, 2.66), Color(0.85, 0.7, 0.12), "painted"]) # the kick band
	p.lit.append([Vector3(10.94, 2.35, 35.15), Vector3(0.08, 0.12, 0.34), Color(1.0, 0.86, 0.6), 1.6])
	p.lights.append([Vector3(10.6, 2.3, 35.15), Color(1.0, 0.86, 0.6), 4.0, 0.5, false])
	_tag(p, Vector3(12.5, 2.45, 33.17), 180.0, "GATE SECURITY", 0.32, Color(0.2, 0.25, 0.3))
	p.blocks.append({"r": Vector4(-11.0, 33.0, 2.6, 9.0), "h": 1.4, "color": Color(0.2, 0.2, 0.22), "mat": "painted_metal"}) # a trailer's bed
	_m(p, "container2", Vector3(-11.0, 1.4, 33.0), 90.0) # (its box on the bed)
	for z: float in [25.0, 36.5]:
		p.marks.append([Rect2(-17.0, z, 34.0, 0.2), Color(0.9, 0.9, 0.85)])
	p.marks.append([Rect2(-0.15, 26.0, 0.3, 10.0), Color(0.9, 0.75, 0.15)])
	_flood(p, Vector3(-17.0, 0, 37.0))
	_flood(p, Vector3(17.0, 0, 25.0))


## The Crane Yard (mid): under the gantry crane on its rails, a few containers and pallets for cover, the walls of containers
## either side with a connector tunnel through each.
static func _crane_yard(p: ZKit.Plan, steel: Color, yellow: Color) -> void:
	# the lane walls: two rows each, bridged over the tunnel
	for side: float in [-1.0, 1.0]:
		_stack_run(p, "z", side * 18.6, -6.0, 24.0, 2, [[10.0, 3.0]], 0 if side < 0 else 1)
		_stack_run(p, "z", side * 21.2, -6.0, 24.0, 2, [[10.0, 3.0]], 2 if side < 0 else 3)
		p.solids.append([Vector3(side * 19.9, 2.55, 10.0), Vector3(5.2, 0.1, 3.2), Color(0.15, 0.15, 0.15), "painted_metal"]) # the tunnel's roof (under the bridging boxes)
		p.lights.append([Vector3(side * 19.9, 2.2, 10.0), Color(1.0, 0.85, 0.6), 6.0, 0.6, false])
		p.lit.append([Vector3(side * 19.9, 2.48, 10.0), Vector3(0.6, 0.05, 0.2), Color(1.0, 0.85, 0.6), 1.8])
	_tag(p, Vector3(-17.25, 2.0, 12.2), 90.0, "CONNECTOR", 0.7, yellow)
	_tag(p, Vector3(17.25, 2.0, 12.2), 270.0, "CONNECTOR", 0.7, yellow)
	# the wall onto the gate (containers, an opening in the middle) and the line onto the quay
	_stack_run(p, "x", 24.0, -18.0, -3.5, 2, [], 1)
	_stack_run(p, "x", 24.0, 3.5, 18.0, 2, [], 4)
	_stack_run(p, "x", -14.0, -18.0, -2.0, 2, [], 0) # (1.35.0) two high, one gap: Mid Doors
	_stack_run(p, "x", -14.0, 2.0, 18.0, 2, [], 3)
	for side: float in [-1.0, 1.0]: # top mid: a funnel of containers off the gate's gap
		_stack_run(p, "z", side * 7.6, 12.0, 22.8, 2, [], 5 if side < 0 else 6)
	p.marks.append([Rect2(-2.0, -14.2, 4.0, 0.4), Color(0.9, 0.75, 0.15)])
	_tag(p, Vector3(0, 3.6, -12.75), 180.0, "MID", 1.0, Color(0.9, 0.75, 0.15))
	# the crane, its rails, its legs' feet; cover in the yard
	_m(p, "crane", Vector3(0, 0, 4.0), 0.0, false)
	for x: float in [-9.0, 9.0]: # its legs and wheels at each end (people walk under the frame: it is 2.25 m up)
		for z: float in [0.7, 7.3]:
			p.barriers.append([Vector3(x, 7.5, z), Vector3(1.6, 15.0, 1.6)])
		p.marks.append([Rect2(x - 0.5, -13.5, 1.0, 37.0), Color(0.22, 0.22, 0.22), 0.02, "asphalt"]) # its tyres' track
	p.barriers.append([Vector3(0, 3.22, 4.0), Vector3(18.4, 1.95, 7.8)]) # (its frame)
	_box(p, 12.5, 18.0, 90.0, 0, true) # (in the pockets either side of top mid)
	_box(p, -12.8, 16.5, 0.0, 0, false)
	_box(p, 6.0, -4.0, 0.0, 0, true)
	_box(p, -7.5, -2.5, 90.0)
	_m(p, "pallets", Vector3(-1.5, 0, 18.0), 15.0)
	_m(p, "pallets", Vector3(2.0, 0, -8.0), -10.0)
	_m(p, "pallets", Vector3(12.5, 0, 5.0), 0.0)
	_m(p, "forklift", Vector3(-12.5, 0, 7.0), 30.0)
	p.marks.append([Rect2(-17.5, -13.5, 35.0, 0.2), Color(0.9, 0.75, 0.15)])
	_flood(p, Vector3(-15.0, 0, 20.0))
	_flood(p, Vector3(15.0, 0, -11.0))


## Quay Road: the open road along the quay in front of the offices, from the warehouse to the pier.
static func _quay(p: ZKit.Plan, steel: Color, yellow: Color, concrete: Color) -> void:
	for x: float in [-15.0, -9.0, -3.0, 3.0, 9.0, 15.0]:
		p.marks.append([Rect2(x - 1.2, -19.1, 2.4, 0.2), Color(0.92, 0.92, 0.88)])
	p.blocks.append({"r": Vector4(-10.0, -18.0, 3.0, 1.0), "h": 1.05, "color": concrete, "mat": "concrete"}) # jersey barriers
	p.blocks.append({"r": Vector4(10.5, -20.5, 1.0, 3.0), "h": 1.05, "color": concrete, "mat": "concrete"})
	p.blocks.append({"r": Vector4(0.0, -16.0, 4.0, 1.0), "h": 1.05, "color": concrete, "mat": "concrete"})
	_m(p, "pallets", Vector3(-7.2, 0, -22.8), 0.0)
	_tag(p, Vector3(-17.82, 4.0, -19.0), 90.0, "CUSTOMS - A", 1.6, yellow)
	_tag(p, Vector3(17.82, 5.3, -19.0), 270.0, "FUEL PIER - B", 1.6, yellow)
	_tag(p, Vector3(0, 3.1, -23.82), 0.0, "HARBOUR MASTER", 1.2)


## The Customs Warehouse (Site A): a brick shed, a catwalk along the west and north walls (a stair up from the floor), the
## X-ray scanner and the inspection bays, pallets for cover.
static func _warehouse(p: ZKit.Plan, steel: Color, yellow: Color) -> void:
	var grate := Color(0.26, 0.27, 0.28)
	p.solids.append([Vector3(-31.5, DECK - 0.1, -32.5), Vector3(25.0, 0.2, 3.0), grate, "metal"]) # north catwalk
	p.solids.append([Vector3(-42.5, DECK - 0.1, -24.0), Vector3(3.0, 0.2, 14.0), grate, "metal"]) # west catwalk
	p.ramps.append({"pos": Vector3(-42.5, DECK * 0.5, -12.0), "size": Vector3(2.6, 0.2, 10.6), "rot": Vector3(-20.0, 0, 0), "color": grate, "mat": "metal"})
	p.railings.append([Vector3(-41.0, DECK, -31.0), Vector3(-19.0, DECK, -31.0), steel])
	p.railings.append([Vector3(-41.0, DECK, -31.0), Vector3(-41.0, DECK, -17.0), steel])
	for x: float in [-41.0, -30.0, -20.0]: # the posts under it
		p.solids.append([Vector3(x, (DECK - 0.2) * 0.5, -31.2), Vector3(0.2, DECK - 0.2, 0.2), steel, "painted_metal"])
	p.solids.append([Vector3(-41.2, (DECK - 0.2) * 0.5, -24.0), Vector3(0.2, DECK - 0.2, 0.2), steel, "painted_metal"])
	# the site: the scanner and its belt, pallets and a container to fight round
	_m(p, "scanner", Vector3(-31.0, 0, -15.0), 0.0)
	_box(p, -36.0, -24.0, 90.0, 0, true)
	_box(p, -37.8, -10.0, 0.0, 0, false) # (1.35.0) just inside A Main
	_m(p, "pallets", Vector3(-24.0, 0, -16.5), 90.0)
	_m(p, "pallets", Vector3(-27.0, 0, -22.5), 10.0)
	_m(p, "pallets", Vector3(-25.6, 0, -22.2), -5.0)
	_m(p, "pallets", Vector3(-28.0, 0, -27.5), 0.0)
	_m(p, "pallets", Vector3(-22.0, 0, -10.0), 20.0)
	p.blocks.append({"r": Vector4(-23.0, -31.0, 4.0, 1.4), "h": 1.0, "color": Color(0.4, 0.42, 0.44), "mat": "painted_metal"}) # the inspection bench
	p.marks.append([Rect2(-35.0, -24.0, 8.0, 8.0), Color(0.85, 0.2, 0.15), 0.022, "painted"]) # the site
	p.marks.append([Rect2(-34.6, -23.6, 7.2, 7.2), Color(0.5, 0.5, 0.48), 0.024, "concrete"])
	_tag(p, Vector3(-31.0, 5.2, -33.78), 0.0, "SITE A", 1.6, Color(0.85, 0.2, 0.15))
	_tag(p, Vector3(-43.82, 6.2, -20.0), 90.0, "HALVARD CUSTOMS - BONDED GOODS", 1.4, yellow)
	for x: float in [-38.0, -29.0, -22.0]:
		for z: float in [-27.0, -15.0]:
			p.hang.append([Vector3(x, WH - 1.6, z), Color(1.0, 0.94, 0.82), 12.0, 0.7, WH])


## The Fuel Pier (Site B): planked, open to the water on two sides; the fuel tanks, a pump, bollards on the edge.
static func _pier(p: ZKit.Plan, steel: Color, yellow: Color, concrete: Color) -> void:
	_m(p, "tank", Vector3(34.0, 0, -25.5), 0.0)
	_m(p, "tank", Vector3(27.0, 0, -12.5), 90.0)
	_m(p, "pump", Vector3(39.5, 0, -16.0), -90.0)
	_m(p, "pump", Vector3(22.0, 0, -31.5), 0.0)
	_box(p, 38.0, -10.5, 0.0, 0, false)
	_box(p, 22.5, -25.0, 90.0, 0, true) # (1.35.0) by the quay's arch, two high
	_box(p, 22.5, -25.0, 90.0, 1, false)
	_m(p, "pallets", Vector3(30.0, 0, -19.5), 0.0)
	_m(p, "pallets", Vector3(31.4, 0, -19.8), 12.0)
	for x: float in [21.0, 27.0, 33.0, 39.0]:
		_m(p, "bollard", Vector3(x, 0, -33.2), 0.0)
	for z: float in [-28.0, -21.0, -14.0]:
		_m(p, "bollard", Vector3(43.2, 0, z), 90.0)
	p.marks.append([Rect2(27.0, -24.0, 8.0, 8.0), Color(0.85, 0.2, 0.15), 0.022, "painted"])
	p.marks.append([Rect2(27.4, -23.6, 7.2, 7.2), Color(0.42, 0.34, 0.26), 0.024, "boards"])
	_tag(p, Vector3(18.22, 3.2, -10.0), 90.0, "SITE B", 1.6, Color(0.85, 0.2, 0.15))
	_tag(p, Vector3(43.0, 1.0, -6.3), 180.0, "NO SMOKING - FUEL", 0.8, yellow)
	_flood(p, Vector3(43.0, 0, -33.0))
	_flood(p, Vector3(19.0, 0, -7.0))


## (1.33.1 polish) Past the yard's walls (they were blank grey against the sky): the rest of the port. A container ship moored
## off the pier, the next berth's crane, stacks three high on the quays round the yard, the open water to the horizon.
static func _beyond(p: ZKit.Plan, steel: Color, concrete: Color) -> void:
	p.panels.append([Vector3(0, -0.05, 0), Vector3(420.0, 0.02, 420.0), Color(0.07, 0.15, 0.17), "water"]) # the bay out to the horizon
	for r: Rect2 in [Rect2(-50, -34, 6, 84), Rect2(44, -6, 6, 56), Rect2(-44, 38, 88, 12), Rect2(-50, -50, 68, 16)]: # the quays round the yard
		p.marks.append([r, concrete.darkened(0.08), 0.02, "concrete"])
	_m(p, "shipbow", Vector3(-10.0, 0, -70.5), 90.0, false) # (moored at the next berth past the warehouse, her side to the quay)
	_m(p, "crane", Vector3(-12.0, 0, -42.0), 0.0, false) # (the berth's own crane over her)
	_stack_run(p, "z", -47.2, -30.0, 46.0, 3, [], 5)
	_stack_run(p, "z", 47.2, -2.0, 46.0, 3, [], 6)
	_stack_run(p, "x", 42.2, -40.0, -6.0, 3, [], 7)
	_stack_run(p, "x", 42.2, 6.0, 40.0, 3, [], 8)
	for at: Vector3 in [Vector3(-47.2, 0, -33.0), Vector3(47.2, 0, -4.0), Vector3(0, 0, 44.0)]:
		_flood(p, at, 12.0, Vector3.ZERO, 0.5)


## The Container Stacks (the A lane; 1.35.0 laid out again as A Main): the stack yard by the gate, then one way on: the gap
## at the east end of a container wall, a narrow alley north between the stacks (Mid's connector tunnel comes into it half way),
## out into the yard in front of the warehouse (A Main's arch, the side door).
static func _stacks(p: ZKit.Plan) -> void:
	_stack_run(p, "x", 18.0, -44.0, -27.4, 2, [], 0) # the wall across (its gap: x -27.4..-22.4)
	_stack_run(p, "z", -28.2, 2.0, 17.0, 2, [], 2) # the alley's west side
	_stack_run(p, "x", 2.0, -44.0, -29.4, 2, [], 4) # the far stacks' face onto the warehouse yard
	p.barriers.append([Vector3(-36.4, 3.0, 10.0), Vector3(14.4, 6.0, 13.6)]) # (nobody gets in behind them)
	_box(p, -40.5, 27.0, 90.0, 0, true)
	_box(p, -40.5, 27.0, 90.0, 1)
	_box(p, -33.0, 23.5, 0.0, 0)
	_box(p, -40.0, -2.6, 0.0, 0, true) # (the warehouse yard: cover by A Main's arch)
	_m(p, "pallets", Vector3(-27.0, 0, 33.0), 0.0)
	_m(p, "pallets", Vector3(-24.6, 0, -2.4), 30.0)
	_m(p, "forklift", Vector3(-36.0, 0, 30.5), 100.0)
	for z: float in [6.0, 14.0]: # the alley's work lights, clipped to the stacks
		p.lit.append([Vector3(-26.98, 2.2, z), Vector3(0.05, 0.16, 0.5), FLOOD, 2.0])
		p.lights.append([Vector3(-26.4, 2.2, z), FLOOD, 6.0, 0.5, false])
	p.marks.append([Rect2(-26.2, 2.0, 3.6, 15.0), Color(0.26, 0.26, 0.26), 0.02, "asphalt"]) # its worn middle
	_flood(p, Vector3(-43.0, 0, 37.0))
	_flood(p, Vector3(-43.0, 0, -4.5))
	_tag(p, Vector3(-43.6, 4.4, 26.0), 90.0, "STACK ROW 14-22", 1.3)
	_tag(p, Vector3(-27.0, 4.0, 19.22), 0.0, "A", 1.6, Color(0.85, 0.2, 0.15))


## Pump House Row (the B lane): brick pump houses along the east wall, the pipes to the pier, a forklift and its pallets.
static func _pump_row(p: ZKit.Plan, steel: Color, brick: Color) -> void:
	for z: float in [28.0, 12.0]:
		p.blocks.append({"r": Vector4(40.0, z, 8.0, 7.0), "h": 3.6, "color": brick, "mat": "brick"})
		p.panels.append([Vector3(40.0, 3.75, z), Vector3(8.6, 0.3, 7.6), Color(0.25, 0.25, 0.26), "painted_metal"])
		_tag(p, Vector3(35.95, 2.6, z), 270.0, "PUMP HOUSE %d" % (1 if z > 20.0 else 2), 0.8)
		# (1.35.1) a steel door, a louvred vent and a lamp on each (they were blank brick)
		p.panels.append([Vector3(35.97, 1.05, z + 2.4), Vector3(0.05, 2.1, 1.1), Color(0.32, 0.36, 0.33), "painted_metal"])
		p.panels.append([Vector3(35.95, 2.18, z + 2.4), Vector3(0.06, 0.1, 1.3), Color(0.25, 0.25, 0.26), "painted_metal"])
		p.panels.append([Vector3(35.97, 1.3, z - 2.4), Vector3(0.05, 0.8, 1.2), Color(0.3, 0.3, 0.3), "painted_metal"])
		for k in 5:
			p.panels.append([Vector3(35.94, 1.0 + k * 0.15, z - 2.4), Vector3(0.04, 0.03, 1.1), Color(0.18, 0.18, 0.18), "metal"])
		p.lit.append([Vector3(35.93, 3.15, z + 2.4), Vector3(0.08, 0.12, 0.3), Color(1.0, 0.86, 0.6), 1.4])
	for y: float in [1.0, 1.6]:
		p.solids.append([Vector3(43.5, y, 4.0), Vector3(0.4, 0.4, 19.0), Color(0.5, 0.42, 0.18), "painted_metal"]) # pipes to the pier
	_stack_run(p, "z", 28.0, 18.0, 30.0, 2, [], 1)
	# (1.35.0) B Short: a strip of its own from Mid's connector tunnel to the pier's west arch (stacks round it)
	_stack_run(p, "z", 29.0, -6.0, 14.0, 2, [], 2)
	_stack_run(p, "x", 14.0, 21.8, 28.0, 2, [], 3)
	_tag(p, Vector3(27.78, 3.4, 4.0), 270.0, "B SHORT", 0.9, Color(0.85, 0.66, 0.12))
	_box(p, 24.0, 33.0, 0.0, 0, true)
	_m(p, "forklift", Vector3(33.0, 0, 21.0), -70.0)
	_m(p, "pallets", Vector3(33.5, 0, 24.5), 0.0)
	_m(p, "pallets", Vector3(25.2, 0, 2.0), 0.0)
	_m(p, "pallets", Vector3(33.0, 0, 1.5), 20.0) # (B Main: cover in front of the arch)
	_flood(p, Vector3(43.0, 0, 37.0))
	_flood(p, Vector3(43.0, 0, 0.0))


## The offices on the quay: the harbour master's (the defenders' start), customs and the weigh station.
static func _offices(p: ZKit.Plan, steel: Color) -> void:
	var desk := Color(0.42, 0.36, 0.3)
	p.blocks.append({"r": Vector4(-3.0, -32.6, 3.0, 1.0), "h": 0.78, "color": desk, "mat": "wood"})
	p.blocks.append({"r": Vector4(4.0, -32.6, 3.0, 1.0), "h": 0.78, "color": desk, "mat": "wood"})
	p.blocks.append({"r": Vector4(-14.0, -32.8, 4.0, 0.8), "h": 1.1, "color": Color(0.5, 0.52, 0.5), "mat": "painted_metal"}) # customs counter
	p.blocks.append({"r": Vector4(14.0, -32.8, 3.0, 0.8), "h": 1.0, "color": Color(0.5, 0.5, 0.45), "mat": "painted_metal"}) # the scales' desk
	p.marks.append([Rect2(10.0, -30.0, 6.0, 3.0), Color(0.2, 0.2, 0.2), 0.02, "metal"]) # the weighbridge plate
	for c: Vector3 in [Vector3(-4.0, HO - 0.1, -29.0), Vector3(4.0, HO - 0.1, -29.0), Vector3(-13.0, HO - 0.1, -29.0), Vector3(13.0, HO - 0.1, -29.0)]:
		p.lit.append([c + Vector3(0, 0.075, 0), Vector3(1.2, 0.05, 0.3), Color(0.95, 0.97, 1.0), 2.2]) # (flush under the ceiling)
		p.lights.append([c - Vector3(0, 0.4, 0), Color(0.95, 0.97, 1.0), 8.0, 0.6, false])
	_tag(p, Vector3(0, 2.4, -33.82), 0.0, "PORT OF HALVARD - HARBOUR MASTER", 0.9, Color(0.2, 0.25, 0.3))
	# (1.35.1) the harbour master's was a bare room with two desks: lockers by the east door, filing cabinets and the
	# tide board by the west one, a screen and a lamp on each desk
	var grey := Color(0.46, 0.5, 0.52)
	for z: float in [-33.35, -32.5, -31.65, -26.35, -25.5]:
		p.blocks.append({"r": Vector4(7.55, z, 0.5, 0.82), "h": 1.9, "color": grey, "mat": "painted_metal"})
		p.panels.append([Vector3(7.29, 1.6, z), Vector3(0.02, 0.18, 0.5), grey.darkened(0.35), "metal"]) # its vents
		p.panels.append([Vector3(7.29, 1.0, z + 0.3), Vector3(0.02, 0.12, 0.04), Color(0.75, 0.75, 0.72), "metal"]) # its handle
	for z: float in [-33.4, -32.6, -31.8]:
		p.blocks.append({"r": Vector4(-7.55, z, 0.6, 0.78), "h": 1.32, "color": Color(0.56, 0.54, 0.48), "mat": "painted_metal"})
		for k in 4:
			p.panels.append([Vector3(-7.24, 0.18 + k * 0.32, z), Vector3(0.02, 0.02, 0.72), Color(0.3, 0.3, 0.28), "metal"])
	p.panels.append([Vector3(-7.84, 1.75, -26.0), Vector3(0.04, 1.2, 2.4), Color(0.2, 0.16, 0.12), "wood"]) # the tide board's frame
	p.panels.append([Vector3(-7.81, 1.75, -26.0), Vector3(0.03, 1.06, 2.26), Color(0.12, 0.16, 0.2), "painted"])
	for k in 5:
		p.panels.append([Vector3(-7.79, 2.15 - k * 0.2, -26.0), Vector3(0.02, 0.03, 2.0), Color(0.85, 0.85, 0.8), "painted"])
	_tag(p, Vector3(-7.78, 2.47, -26.0), 90.0, "TIDES  -  BERTHS", 0.2)
	for x: float in [-3.0, 4.0]:
		p.panels.append([Vector3(x - 0.6, 1.0, -32.85), Vector3(0.56, 0.36, 0.04), Color(0.08, 0.08, 0.09), "painted_metal"]) # a screen
		p.lit.append([Vector3(x - 0.6, 1.0, -32.82), Vector3(0.5, 0.3, 0.01), Color(0.45, 0.65, 0.85), 0.7])
		p.panels.append([Vector3(x - 0.6, 0.82, -32.9), Vector3(0.1, 0.08, 0.1), Color(0.08, 0.08, 0.09), "painted_metal"])
		p.panels.append([Vector3(x + 0.9, 0.95, -32.9), Vector3(0.04, 0.34, 0.04), Color(0.2, 0.2, 0.2), "metal"]) # a lamp
		p.lit.append([Vector3(x + 0.9, 1.14, -32.85), Vector3(0.22, 0.08, 0.16), Color(1.0, 0.85, 0.55), 1.4])


## (1.35.0) Drums of oil on pallets where the fights are, and the stevedores' site cabin by the stacks.
static func _yard_kit(p: ZKit.Plan) -> void:
	_m(p, "drums", Vector3(25.0, 0, -26.5), 0.0) # B, the fuel pier
	_m(p, "drums", Vector3(-9.4, 0, -22.6), 15.0) # the office side of mid
	_m(p, "drums", Vector3(-24.8, 0, 33.0), -20.0) # the truck gate
	_m(p, "drums", Vector3(12.6, 0, 7.2), 30.0) # mid
	_m(p, "cabin", Vector3(-38.5, 0, 35.5), 0.0)
