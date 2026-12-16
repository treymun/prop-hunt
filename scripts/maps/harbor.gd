extends MapBuilder
## Map 8 (1.33.0): Harborlight Pier, made for Zombies. A 1950s seaside pier at low tide, the fog in off the bay: you start in
## the Pier Gatehouse and buy your way into the neon Midway Arcade (a carousel, a shooting gallery that pays per tin duck), the
## Cannery (its generator is the power), out along the Boardwalk to the Tidepool Loop, the beached Tugboat and the Lighthouse at
## the pier's end. Climb the lighthouse (or ride the pulley lift up from the tug), light the lamp, and its beam opens the tug's
## cargo hold, where the Gun Forge is. Three lens prisms charge the lens; then hold the tug's radio until the boat comes. The dead
## wade in off the mudflats through the hoardings. Everything Zombies needs is under "zombies" (HordePlan.kit).

const H := 4.2 # m: the gatehouse
const HC := 7.0 # the cannery
const HW := 4.4 # the hoardings round the open-air parts (nobody jumps them)
const HY := 4.8 # the tug's yard fence (a little higher: the deck is up)
const TOP := 12.0 # the lighthouse's lamp floor
const GLASS := 15.4 # ...its lantern glass up to here
const DECK := 3.3 # the tug's deck
const WC := Color(0.62, 0.6, 0.55) # the walls' own colour: WallLooks puts each room's boards, brick or block on them
const WM := "plaster"
const MD := "res://assets/maps/harbor/" # the pier's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"arcade": Vector3(0.83, 1.9, 0.94), "bell": Vector3(0.49, 0.6, 0.27), "cannery": Vector3(5.0, 2.64, 1.48),
	"carousel": Vector3(8.0, 8.54, 8.06), "foghorn": Vector3(3.65, 2.2, 1.35), "generator": Vector3(2.8, 1.45, 1.07),
	"kiosk": Vector3(2.79, 3.4, 2.76), "lamp": Vector3(1.27, 2.4, 1.39), "lamppost": Vector3(0.98, 4.2, 0.72),
	"prism": Vector3(0.47, 0.4, 0.33), "radio": Vector3(0.9, 0.53, 0.89), "rowboat": Vector3(3.6, 0.64, 1.46),
	"shield": Vector3(0.74, 1.0, 0.41), "stall": Vector3(4.2, 5.56, 5.16), "traps": Vector3(2.07, 1.41, 1.14),
	"wheelhouse": Vector3(4.0, 5.5, 9.12),
	# (1.33.1 polish) the dark rooms' own things
	"fishcrates": Vector3(1.3, 1.5, 1.09), "cargonet": Vector3(2.6, 2.22, 3.16), "keeperdesk": Vector3(1.5, 1.82, 1.53),
	# (1.35.0 polish)
	"conveyor": Vector3(0.64, 1.15, 3.77), "buoys": Vector3(3.16, 1.30, 2.89), "barrels": Vector3(2.21, 1.40, 1.76), "diver": Vector3(1.71, 1.95, 1.08),
	"anchor": Vector3(2.6, 0.76, 3.07),
}
const STOPS := [Vector3(27.5, DECK, -27.0), Vector3(4.0, TOP, -38.8)] # the pulley lift's two stops (the hold's deck, the lamp's balcony)
const SODIUM := Color(1.0, 0.7, 0.38) # the pier's lamps
const NEON := [Color(1.0, 0.25, 0.45), Color(0.3, 0.85, 1.0), Color(1.0, 0.8, 0.25), Color(0.45, 1.0, 0.5)]


static func def() -> Dictionary:
	var boards := Color(0.42, 0.34, 0.25)
	var boards_dark := Color(0.26, 0.21, 0.16)
	var iron := Color(0.16, 0.17, 0.17)
	var red := Color(0.62, 0.12, 0.09)
	var cream := Color(0.86, 0.8, 0.66)
	var teal := Color(0.16, 0.42, 0.42)
	var rock := Color(0.24, 0.24, 0.23)
	var sand := Color(0.3, 0.27, 0.21)
	var hull := Color(0.08, 0.08, 0.09)
	var p := ZKit.Plan.new()
	ZKit.base_h = H # (1.35.1) walls taller than the rooms keep their height

	var gate := Rect2(-12, 26, 24, 10)
	var midway := Rect2(-12, 4, 24, 22)
	var cannery := Rect2(-38, 4, 26, 32)
	var board := Rect2(-6, -40, 12, 44)
	var tide := Rect2(-38, -32, 32, 36)
	var tug := Rect2(6, -34, 26, 22)
	var hold := Rect2(24, -31, 7, 8)
	var tower := Rect2(-6, -52, 12, 12)

	# ---------------------------------------------------------------- the outer walls (the windows the dead climb in by)
	ZKit.run(p, "x", 36.0, -12.0, 12.0, H, WC, WM, [], [-6.0, 6.0], -1.0) # Gatehouse, south (the street side)
	ZKit.run(p, "z", 12.0, 26.0, 36.0, H, WC, WM, [], [31.0], -1.0) # Gatehouse, east
	ZKit.run(p, "x", 36.0, -38.0, -12.0, HC, WC, WM, [], [-32.0, -16.0], -1.0) # Cannery, south
	ZKit.run(p, "z", -38.0, 4.0, 36.0, HC, WC, WM, [], [12.0, 28.0], 1.0) # Cannery, west
	ZKit.run(p, "z", 12.0, 4.0, 26.0, HW, WC, WM, [], [8.0, 24.0], -1.0) # Midway, east
	ZKit.run(p, "x", 4.0, 6.0, 12.0, HW, WC, WM, [], [9.0], 1.0) # Midway, the corner by the pier
	ZKit.run(p, "z", 6.0, -12.0, 4.0, HW, WC, WM, [], [-6.0], -1.0) # Boardwalk, east (by the midway)
	ZKit.run(p, "z", 6.0, -40.0, -34.0, HW, WC, WM, [], [-37.0], -1.0) # Boardwalk, east (by the lighthouse)
	ZKit.run(p, "z", -6.0, -40.0, -32.0, HW, WC, WM, [], [-36.0], 1.0) # Boardwalk, west (by the lighthouse)
	ZKit.run(p, "z", -38.0, -32.0, 4.0, HW, WC, WM, [], [-22.0, -6.0], 1.0) # Tidepool Loop, west (the sea wall)
	ZKit.run(p, "x", -32.0, -38.0, -6.0, HW, WC, WM, [], [-30.0, -16.0], 1.0) # Tidepool Loop, north
	ZKit.run(p, "x", -34.0, 6.0, 32.0, HY, WC, WM, [], [12.0, 26.0], 1.0) # the tug's yard, north
	ZKit.run(p, "z", 32.0, -34.0, -12.0, HY, WC, WM, [], [-16.0], -1.0) # the tug's yard, east
	ZKit.run(p, "x", -12.0, 6.0, 32.0, HY, WC, WM, [], [16.0, 26.0], -1.0) # the tug's yard, south
	ZKit.run(p, "x", -52.0, -6.0, 6.0, TOP, WC, WM, [], [-2.0], 1.0) # the lighthouse, north (its one window, under the landing)
	ZKit.run(p, "z", -6.0, -52.0, -40.0, TOP, WC, WM) # the lighthouse, west
	ZKit.run(p, "z", 6.0, -52.0, -40.0, TOP, WC, WM) # the lighthouse, east

	# ---------------------------------------------------------------- the inner walls (the paid doors)
	ZKit.run(p, "x", 26.0, -12.0, 12.0, H, WC, WM, [[0.0, 3.0]]) # Gatehouse | Midway
	ZKit.run(p, "z", -12.0, 4.0, 36.0, HC, WC, WM, [[15.0, 2.4], [31.0, 2.4]]) # Cannery | Midway, Gatehouse
	ZKit.run(p, "x", 4.0, -12.0, 6.0, HW, WC, WM, [[0.0, 3.0]]) # Midway | Boardwalk, Tidepool
	ZKit.run(p, "x", 4.0, -38.0, -12.0, HC, WC, WM, [[-26.0, 2.4]]) # Cannery | Tidepool
	ZKit.run(p, "z", -6.0, -32.0, 4.0, HW, WC, WM, [[-14.0, 2.4]]) # Boardwalk | Tidepool
	ZKit.run(p, "z", 6.0, -34.0, -12.0, HY, WC, WM, [[-23.0, 2.4]]) # Boardwalk | the tug's yard
	ZKit.run(p, "x", -40.0, -6.0, 6.0, TOP, WC, WM, [[0.0, 2.4]]) # Boardwalk | Lighthouse
	ZKit.run(p, "x", -31.0, 24.0, 31.0, DECK - 0.3, WC, WM) # the cargo hold (the tug's bow, broken off): its sides and ends
	ZKit.run(p, "x", -23.0, 24.0, 31.0, DECK - 0.3, WC, WM, [[27.5, 2.0]])
	ZKit.run(p, "z", 24.0, -31.0, -23.0, DECK - 0.3, WC, WM)
	ZKit.run(p, "z", 31.0, -31.0, -23.0, DECK - 0.3, WC, WM)

	ZKit.door(p, Vector3(0, 0, 26), 3.0, "x", 750, "the Midway Arcade")
	ZKit.door(p, Vector3(-12, 0, 31), 2.4, "z", 750, "the Cannery")
	ZKit.door(p, Vector3(-12, 0, 15), 2.4, "z", 1000, "the Cannery")
	ZKit.door(p, Vector3(0, 0, 4), 3.0, "x", 1000, "the Boardwalk")
	ZKit.door(p, Vector3(-26, 0, 4), 2.4, "x", 1000, "the Tidepool Loop")
	ZKit.door(p, Vector3(-6, 0, -14), 2.4, "z", 1000, "the Tidepool Loop")
	ZKit.door(p, Vector3(6, 0, -23), 2.4, "z", 1250, "the Wrecked Tugboat")
	ZKit.door(p, Vector3(0, 0, -40), 2.4, "x", 1250, "the Lighthouse")
	ZKit.door(p, Vector3(27.5, 0, -23), 2.0, "x", -1, "the Cargo Hold") # (the lighthouse's beam opens it)

	# ---------------------------------------------------------------- floors, ceilings
	ZKit.floor_of(p, gate, Color(0.36, 0.28, 0.2), "wood_floor")
	ZKit.floor_of(p, midway, Color(0.4, 0.31, 0.22), "boards")
	ZKit.floor_of(p, board, boards, "boards")
	ZKit.floor_of(p, cannery, Color(0.34, 0.34, 0.32), "concrete")
	ZKit.floor_of(p, tide, sand, "dirt")
	ZKit.floor_of(p, tug, Color(0.27, 0.25, 0.22), "dirt")
	ZKit.floor_of(p, hold, Color(0.24, 0.22, 0.2), "painted_metal")
	ZKit.floor_of(p, tower, Color(0.42, 0.4, 0.36), "concrete")
	ZKit.ceiling(p, gate, H, Color(0.5, 0.42, 0.32), "wood", 3.0, boards_dark)
	ZKit.ceiling(p, cannery, HC, Color(0.3, 0.31, 0.31), "ceiling_metal", 4.0, iron)
	p.solids.append([Vector3(hold.get_center().x, DECK - 0.15, hold.get_center().y), Vector3(7.3, 0.3, 8.3), hull, "painted_metal"]) # the foredeck over the hold

	_gatehouse(p, boards, boards_dark, cream, red, teal)
	_midway(p, boards, boards_dark, cream, red, iron)
	_cannery(p, iron, boards_dark, teal)
	_boardwalk(p, boards_dark, iron, red)
	_tidepools(p, rock, iron)
	_tugboat(p, hull, red, iron, boards)
	_lighthouse(p, iron, red, cream)
	_out_there(p)
	_polish_135(p)

	var kit := {
		"key": "harbor", "models": MD, "wonder": Arsenal.TIDE,
		"start": Vector3(0, 0, 31.0),
		"windows": p.windows,
		"doors": p.doors,
		"door_hints": {8: "the lighthouse's beam opens the hold: light the lamp at the top of the tower"},
		"things": [
			[Arsenal.MPISTOL, "Pier Gatehouse", Vector3(-6.0, 1.45, 26.23), PI],
			[Arsenal.DOUBLE, "Pier Gatehouse", Vector3(6.0, 1.45, 26.23), PI],
			[Arsenal.CARBINE, "Midway Arcade", Vector3(-9.0, 1.45, 4.23), PI],
			[Arsenal.PDW, "Midway Arcade", Vector3(11.77, 1.45, 13.5), PI * 0.5],
			[Arsenal.SHOTGUN, "Cannery", Vector3(-37.77, 1.45, 32.5), -PI * 0.5],
			[Arsenal.AK, "Cannery", Vector3(-34.0, 1.45, 4.23), PI],
			[Arsenal.MARKSMAN, "The Boardwalk", Vector3(5.77, 1.45, 1.0), PI * 0.5],
			[Arsenal.BULLPUP, "The Boardwalk", Vector3(-5.77, 1.45, -24.0), -PI * 0.5],
			[Arsenal.BATTLE, "Wrecked Tugboat", Vector3(21.0, 1.45, -12.23), 0.0],
			[Arsenal.LMG, "Tidepool Loop", Vector3(-37.77, 1.45, -14.0), -PI * 0.5],
			[HordePlan.CRATE, "The Boardwalk", Vector3(-5.4, 0, -5.0), -PI * 0.5],
			[HordePlan.BENCH, "Cargo Hold", Vector3(27.5, 0, -30.4), PI],
			[HordePlan.DRINK + Perks.TOUGH, "Pier Gatehouse", Vector3(11.33, 0, 28.5), PI * 0.5],
			[HordePlan.DRINK + Perks.QUICK, "Midway Arcade", Vector3(-11.33, 0, 7.0), -PI * 0.5],
			[HordePlan.DRINK + Perks.LEGS, "The Boardwalk", Vector3(5.33, 0, -13.5), PI * 0.5],
			[HordePlan.DRINK + Perks.DOUBLE, "Cannery", Vector3(-26.0, 0, 35.33), 0.0],
			[HordePlan.DRINK + Perks.BOOM, "Tidepool Loop", Vector3(-31.0, 0, 3.33), 0.0],
			[HordePlan.DRINK + Perks.FRIEND, "Wrecked Tugboat", Vector3(8.5, 0, -12.67), 0.0],
			[HordePlan.DRINK + Perks.TONIC, "Lighthouse Tower", Vector3(2.0, 0, -51.33), PI],
			[HordePlan.DRINK + Perks.STATIC, "Cannery", Vector3(-17.0, 0, 4.67), PI],
		],
		# the other places the crate goes to after it flies off
		"crates": [[Vector3(-5.4, 0, -5.0), -PI * 0.5], [Vector3(-37.4, 0, 8.0), -PI * 0.5], [Vector3(-21.0, 0, -31.4), PI], [Vector3(17.0, 0, -33.4), PI]],
		"power": {"at": Vector3(-37.73, 1.35, 24.0), "yaw": -PI * 0.5, "room": "the Cannery", "sound": "generator"},
		"hums": [[Vector3(-37.0, 1.0, 20.0), "hum_generator_loop", -6.0],
			[Vector3(-44.0, 1.0, -14.0), "hum_sea_loop", -6.0, true], [Vector3(38.0, 1.0, -23.0), "hum_sea_loop", -6.0, true],
			[Vector3(0.0, 1.0, -58.0), "hum_sea_loop", -4.0, true], [Vector3(18.0, 1.0, -2.0), "hum_sea_loop", -8.0, true]],
		"forge_quest": {"kind": "beam", "door": 8, "at": [], "lamp": Vector3(-1.0, TOP + 0.2, -46.0),
			"console": [Vector3(-4.4, TOP, -42.6), 0.0, "Lamp room"],
			"use": "Light the lighthouse lamp", "busy": "The lamp is warming up: %d s",
			"call": "%s lit the lighthouse lamp", "call_sound": "beam_on",
			"hint": "light the lamp at the top of the lighthouse, once the power is on: its beam opens the tug's hold",
			"open": "The beam swings over the bay: the tug's cargo hold is open, and the Gun Forge in it"},
		"build": {"kind": "shield", "name": "Flak Shield", "model": "shield", "at": Vector3(0.0, 0, 35.25), "yaw": 0.0,
			"parts": [[Vector3(-36.6, 0.92, 6.0), "a hatch plate", "plate"], [Vector3(-24.0, 0.57, -26.0), "a leather strap", "strap"],
				[Vector3(10.0, 0.92, -33.3), "a life ring", "ring"]]},
		"traps": [
			{"kind": "carousel", "name": "Carousel", "price": 1000, "lever": Vector3(-11.85, 1.3, 11.0), "lever_yaw": -PI * 0.5,
				"zone": Rect2(-8.5, 6.5, 11.0, 11.0), "y": 0.0, "lasts": 20.0, "rest": 45.0},
			{"kind": "foghorn", "name": "Foghorn", "price": 1000, "lever": Vector3(5.85, 1.3, -27.0), "lever_yaw": PI * 0.5,
				"zone": Rect2(-6.0, -32.0, 12.0, 6.0), "y": 0.0, "lasts": 15.0, "rest": 40.0, "horn": Vector3(-5.0, 1.6, -29.0)},
		],
		"logs": [
			[Vector3(-10.0, 0.9, 35.3), "radio_harbor_1"], [Vector3(-11.2, 0.9, 24.9), "radio_harbor_2"],
			[Vector3(-36.0, 0.8, -30.0), "radio_harbor_3"], [Vector3(29.8, DECK + 0.9, -30.2), "radio_harbor_4"],
		],
		"songs": {"kind": "bell", "sound": "song_harbor", "use": "A ship's bell: ring it", "ping": "toy_bell",
			"plays": "A sea shanty drifts in on the fog...",
			"at": [[Vector3(-37.7, 2.4, 16.5), -PI * 0.5], [Vector3(-24.0, 2.4, -31.7), PI], [Vector3(-4.6, 4.9, -51.7), PI]]},
		"quest": {"kind": "prisms", "name": "Signal the Boat", "item": "prism", "model": "prism", "pick": "part_pick",
			"at": [Vector3(-20.0, 0.92, 35.3), Vector3(-27.0, 1.22, -22.0), Vector3(25.0, 0.92, -30.2)],
			"switches": [[Vector3(-3.0, TOP, -49.4), 0.0]], "switch_name": "lens", "switch_use": "Charge the lens",
			"switch_done": "The lens is charged", "switch_first": "charge the lens at the top of the lighthouse",
			"heart": Vector3(25.4, DECK, -24.0), "hold": 60.0,
			"use": "Send the signal: hold the tugboat", "began": "%s is signalling the boat: hold the tugboat for %d seconds!",
			"hold_hud": "Hold the tugboat: %d s", "done": "The boat has seen you: every drink is yours", "medal": "The boat is coming",
			"toll": "foghorn", "toll_up": 4.0},
		"stall": {"name": "The shooting gallery", "at": Vector3(6.6, 1.0, 19.0), "price": 250, "yaw": PI * 0.5,
			"along": Vector3(0, 0, 1), "swing": 0.45,
			"targets": [Vector3(10.9, 1.5, 17.7), Vector3(10.9, 1.5, 18.6), Vector3(10.9, 1.5, 19.5), Vector3(10.9, 1.5, 20.4),
				Vector3(11.2, 2.15, 18.0), Vector3(11.2, 2.15, 18.9), Vector3(11.2, 2.15, 19.8), Vector3(11.2, 2.15, 20.6)]},
		"shuttle": {"kind": "pulley", "noun": "pulley lift", "stops": STOPS, "sound": "zipline", "mow": false, "half": 1.0, "wide": 1.0,
			"consoles": [[Vector3(29.8, DECK, -24.6), 0.0], [Vector3(2.2, TOP, -41.0), 0.0]],
			"names": ["the tugboat", "the lighthouse"], "price": 500, "ride": 6.0},
		"exfil": Vector3(0.0, 0, -34.0),
		"zombies": [ZombieBody.K.CANNERY, ZombieBody.K.FISHER, ZombieBody.K.BARKER],
		"special": ZombieBody.K.WRETCH,
		"special_name": "Siren Fog Wave",
		"special_fog": 0.085,
		"boss": ZombieBody.K.DIVER,
		"boss_name": "the Deep-Sea Diver",
		"special_light": Color(0.6, 0.8, 0.85),
		"intro": ["HARBORLIGHT PIER", "Port Halvard, 1958", "The fog came in and never left"],
		# the end of a game: the camera glides over these behind the results ([from, to, look at])
		"fly": [
			[Vector3(0, 2.4, 34.5), Vector3(0, 2.6, 27.0), Vector3(0, 1.2, 15.0)],
			[Vector3(9, 6.0, 24.0), Vector3(-9, 6.5, 24.0), Vector3(-3, 1.5, 12.0)],
			[Vector3(0, 3.0, 2.0), Vector3(0, 3.5, -30.0), Vector3(0, 8.0, -46.0)],
			[Vector3(10, 7.0, -14.0), Vector3(28, 7.5, -16.0), Vector3(18, 3.0, -23.0)],
			[Vector3(-10, 6.0, -2.0), Vector3(-30, 6.5, -4.0), Vector3(-22, 1.0, -16.0)],
		],
	}

	ZKit.base_h = 0.0
	return {
		"name": "Harborlight Pier",
		"desc": "Zombies: a foggy seaside pier at low tide. Start the generator, light the lighthouse, signal the boat.",
		"modes": [PH.Mode.ZOMBIES],
		"night": true,
		"night_fog": 0.026, "night_fog_color": Color(0.16, 0.2, 0.25),
		"outside_name": "the mudflats",
		"half": 62.0, "spot_half": 52.0, "seed": 20261218, "wall_h": H, "boundary_h": 20.0,
		"floor_color": Color(0.17, 0.16, 0.13), "wall_color": WC,
		"floor_mat": "dirt", "wall_mat": WM,
		"wainscot_color": teal, "trim_color": boards_dark, "trim_mat": "wood",
		"sky_top": Color(0.03, 0.04, 0.06), "sky_horizon": Color(0.1, 0.12, 0.15),
		"sun_rot": Vector3(-60, 40, 0), "sun_color": Color(0.4, 0.45, 0.55),
		"prop_spawn": Vector3(0, 1, 31), "hunter_spawn": Vector3(0, 1, -10),
		"spawn_pairs": [[Vector3(0, 1, 31), Vector3(0, 1, -10)]],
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
			[gate, "Pier Gatehouse", -1.0, H], [midway, "Midway Arcade", -1.0, 30.0], [cannery, "Cannery", -1.0, HC],
			[hold, "Cargo Hold", -1.0, DECK - 0.4], [tug, "Wrecked Tugboat", -1.0, 30.0], [tide, "Tidepool Loop", -1.0, 30.0],
			[board, "The Boardwalk", -1.0, 30.0], [tower, "Lantern Room", TOP - 0.5, 18.0], [tower, "Lighthouse Tower", -1.0, TOP - 0.5],
		],
		"zombies": kit,
	}


# ---------------------------------------------------------------------------------------------------------------- pieces

## One of the pier's models (SIZE names it); returns the room it takes up.
static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0, label := "") -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale, label)


## A harbour lamp post and its sodium light.
static func _post(p: ZKit.Plan, at: Vector3, yaw := 0.0, energy := 0.8) -> void:
	_m(p, "lamppost", at, yaw)
	p.lights.append([at + Vector3(0, 3.9, 0), SODIUM, 11.0, energy, false])
	p.lit.append([at + Vector3(0, 3.95, 0), Vector3(0.16, 0.22, 0.16), SODIUM, 2.4])


## A string of coloured bulbs from `a` to `b`, sagging a little, and a few lights along it.
static func _bulbs(p: ZKit.Plan, a: Vector3, b: Vector3, n: int, lights := 2) -> void:
	for i in n:
		var k := (i + 0.5) / n
		var at := a.lerp(b, k) - Vector3.UP * sin(k * PI) * 0.5
		p.lit.append([at, Vector3(0.1, 0.12, 0.1), NEON[i % NEON.size()], 2.6])
	for i in lights:
		var k := (i + 0.5) / lights
		p.lights.append([a.lerp(b, k) - Vector3.UP * 0.8, Color(1.0, 0.75, 0.55), 9.0, 0.45, false])


## A ceiling lamp: a tin shade and its warm light.
static func _shade(p: ZKit.Plan, at: Vector3, reach := 8.0, energy := 0.7) -> void:
	p.panels.append([at + Vector3(0, 0.1, 0), Vector3(0.5, 0.2, 0.5), Color(0.18, 0.24, 0.22), "painted_metal"])
	p.lit.append([at - Vector3(0, 0.02, 0), Vector3(0.3, 0.04, 0.3), Color(1.0, 0.86, 0.62), 2.0])
	p.lights.append([at - Vector3(0, 0.5, 0), Color(1.0, 0.84, 0.6), reach, energy, false])


## A painted board with a word on it, its own lamp on it.
static func _board(p: ZKit.Plan, at: Vector3, yaw: float, text: String, w: float, h: float, back: Color, ink: Color, size: float) -> void:
	var n := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw))
	var s := Vector3(w, h, 0.06) if absf(n.z) > 0.5 else Vector3(0.06, h, w)
	p.panels.append([at, s, back, "painted"])
	p.signs.append([at + n * 0.04, yaw, text, size, ink])


## The Pier Gatehouse: the ticket kiosk, the turnstile rail, the shield's workbench, a radio on a shelf.
static func _gatehouse(p: ZKit.Plan, boards: Color, boards_dark: Color, cream: Color, red: Color, teal: Color) -> void:
	_m(p, "kiosk", Vector3(6.5, 0, 32.0), -90.0)
	p.blocks.append({"r": Vector4(0.0, 35.25, 1.9, 0.8), "h": 0.78, "color": boards_dark, "mat": "wood"}) # the workbench
	p.panels.append([Vector3(0.0, 2.0, 35.82), Vector3(1.9, 1.2, 0.04), Color(0.2, 0.24, 0.22), "painted_metal"]) # its tool board
	p.blocks.append({"r": Vector4(-10.0, 35.3, 1.2, 0.9), "h": 0.9, "color": boards_dark, "mat": "wood"}) # a shelf (a radio on it)
	for x: float in [-6.0, 6.0]:
		_shade(p, Vector3(x, H - 0.3, 29.0), 8.0, 0.6)
		_shade(p, Vector3(x, H - 0.3, 34.0), 8.0, 0.55)
	_board(p, Vector3(-7.0, 3.4, 26.18), 0.0, "HARBORLIGHT PIER", 6.0, 0.8, cream, red, 2.2)
	_board(p, Vector3(-11.82, 3.3, 31.0), 90.0, "CANNERY", 2.6, 0.45, teal, cream, 1.0)
	p.signs.append([Vector3(0, 3.3, 35.8), 180.0, "PIER OPEN 9 TILL LATE - ADMISSION 10c", 1.1, cream])
	p.panels.append([Vector3(0, 1.0, 35.84), Vector3(24.0, 0.1, 0.04), teal, "painted"]) # a painted band round the walls
	p.marks.append([Rect2(-2.0, 28.0, 4.0, 6.0), Color(0.3, 0.08, 0.07), 0.026, "carpet"]) # a worn runner from the gate


## The Midway Arcade, open to the night: the carousel (the trap), the shooting gallery, a row of arcade cabinets, bulbs strung across.
static func _midway(p: ZKit.Plan, boards: Color, boards_dark: Color, cream: Color, red: Color, iron: Color) -> void:
	_m(p, "carousel", Vector3(-3.0, 0, 12.0), 0.0, true, 1.0, "TrapCarousel")
	p.lights.append([Vector3(-3.0, 3.6, 12.0), Color(1.0, 0.78, 0.5), 12.0, 0.9, false]) # the bulbs under its canopy
	p.marks.append([Rect2(-8.0, 7.0, 10.0, 10.0), Color(0.5, 0.42, 0.2), 0.022, "painted"]) # the ring painted round it
	# the shooting gallery (its tin ducks are the quest's; bullets go in over the counter, so the booth is not solid)
	_m(p, "stall", Vector3(9.42, 0, 19.0), 90.0, false)
	p.blocks.append({"r": Vector4(9.42, 19.0, 5.16, 4.2), "h": 1.25, "color": red, "mat": "painted"}) # the counter (the booth behind it is its own)
	for z: float in [16.85, 21.15]: # the booth's sides keep people out of it
		p.barriers.append([Vector3(9.4, 1.6, z), Vector3(5.2, 3.2, 0.3)])
	p.lights.append([Vector3(10.0, 3.2, 19.0), Color(1.0, 0.85, 0.6), 7.0, 0.8, false])
	# the arcade cabinets along the west wall, a neon name over them
	for z: float in [19.6, 20.6, 21.6, 22.6]:
		_m(p, "arcade", Vector3(-11.4, 0, z), -90.0)
	p.lit.append([Vector3(-11.84, 3.0, 21.1), Vector3(0.04, 0.5, 3.6), NEON[1], 1.6])
	p.signs.append([Vector3(-11.8, 3.0, 21.1), 90.0, "ARCADE", 1.4, Color(0.05, 0.08, 0.12)])
	p.blocks.append({"r": Vector4(-11.2, 24.9, 1.2, 1.0), "h": 0.9, "color": boards_dark, "mat": "wood"}) # a crate (a radio on it)
	# the name over it all, the bulbs strung across, lamp posts at the corners
	_board(p, Vector3(0, 3.6, 4.18), 0.0, "HARBORLIGHT AMUSEMENTS", 9.0, 0.9, cream, red, 2.4)
	_board(p, Vector3(11.82, 3.6, 19.0), 270.0, "SHOOTING GALLERY", 4.0, 0.6, red, cream, 1.4)
	for i in 5:
		p.lit.append([Vector3(-4.0 + i * 2.0, 4.2, 4.2), Vector3(0.14, 0.14, 0.06), NEON[i % 4], 2.4])
	for c: Vector3 in [Vector3(-11.8, HW - 0.2, 4.2), Vector3(11.8, HW - 0.2, 4.2), Vector3(-11.8, HW - 0.2, 25.8), Vector3(6.0, HW - 0.2, 25.8)]:
		var from := Vector3(-3.0, 6.4, 12.0) + (Vector3(c.x + 3.0, 0, c.z - 12.0)).normalized() * 3.9
		_bulbs(p, from, c, 14)
	for at: Vector3 in [Vector3(-10.8, 0, 5.2), Vector3(10.8, 0, 5.2), Vector3(10.8, 0, 11.0), Vector3(4.0, 0, 24.8)]:
		_post(p, at, 0.0, 0.7)


## The Cannery: the generator (the power), the canning line, lobster traps stacked, the shelves the parts and a prism are on.
static func _cannery(p: ZKit.Plan, iron: Color, boards_dark: Color, teal: Color) -> void:
	_m(p, "generator", Vector3(-37.2, 0.12, 20.0), -90.0)
	p.blocks.append({"r": Vector4(-36.8, 20.0, 2.0, 3.6), "h": 0.12, "color": Color(0.22, 0.22, 0.21), "mat": "concrete"}) # its plinth
	_m(p, "cannery", Vector3(-25.0, 0, 20.0), 0.0)
	_m(p, "cannery", Vector3(-25.0, 0, 27.0), 180.0)
	_m(p, "traps", Vector3(-35.6, 0, 33.6), 90.0)
	_m(p, "traps", Vector3(-15.2, 0, 8.0), 0.0)
	p.blocks.append({"r": Vector4(-36.6, 6.0, 1.4, 0.7), "h": 0.9, "color": iron, "mat": "dark_steel"}) # a shelf (a plate on it)
	p.blocks.append({"r": Vector4(-20.0, 35.3, 1.8, 0.8), "h": 0.9, "color": boards_dark, "mat": "wood"}) # a bench (a prism on it)
	for x: float in [-32.0, -25.0, -18.0]:
		for z: float in [10.0, 20.0, 30.0]:
			_shade(p, Vector3(x, HC - 1.4, z), 11.0, 0.8) # (1.33.1: 0.55 left it murky)
	p.signs.append([Vector3(-37.8, 4.6, 20.0), 90.0, "CALLOWAY & SONS - CANNERY No. 3", 1.4, Color(0.85, 0.78, 0.6)])
	p.signs.append([Vector3(-37.8, 2.6, 24.0), 90.0, "GENERATOR", 0.8, Color(0.9, 0.75, 0.2)])
	p.panels.append([Vector3(-37.84, 1.2, 20.0), Vector3(0.04, 0.12, 32.0), teal, "painted"])
	p.marks.append([Rect2(-38.0, 22.8, 1.4, 2.4), Color(0.86, 0.66, 0.1)])
	p.marks.append([Rect2(-29.0, 22.4, 8.0, 2.2), Color(0.2, 0.22, 0.2), 0.022, "painted_metal"]) # the drain between the lines
	# (1.33.1) the day's catch stacked by the walls, waiting for the line
	_m(p, "fishcrates", Vector3(-29.0, 0, 35.2), 180.0)
	_m(p, "fishcrates", Vector3(-14.0, 0, 35.2), 180.0)
	_m(p, "fishcrates", Vector3(-19.0, 0, 4.75), 0.0)


## The Boardwalk out to the lighthouse: lamp posts, the foghorn (the trap) at its narrow middle, benches, the crate.
static func _boardwalk(p: ZKit.Plan, boards_dark: Color, iron: Color, red: Color) -> void:
	for z: float in [-2.0, -11.0, -21.5, -34.0]:
		_post(p, Vector3(-5.3, 0, z), 0.0)
	for z: float in [-1.5, -10.0, -19.5, -33.0]:
		_post(p, Vector3(5.3, 0, z), 0.0)
	_m(p, "foghorn", Vector3(-5.2, 0, -29.0), -90.0)
	p.signs.append([Vector3(5.82, 2.4, -27.0), 270.0, "FOGHORN - STAND CLEAR", 0.9, Color(0.85, 0.75, 0.2)])
	p.marks.append([Rect2(-6.0, -32.0, 12.0, 0.25), Color(0.85, 0.7, 0.15)])
	p.marks.append([Rect2(-6.0, -26.25, 12.0, 0.25), Color(0.85, 0.7, 0.15)])
	for z: float in [-9.0, -19.0]: # benches facing the boards
		p.blocks.append({"r": Vector4(-5.4, z, 0.6, 2.0), "h": 0.45, "color": boards_dark, "mat": "wood"})
		p.panels.append([Vector3(-5.72, 0.8, z), Vector3(0.08, 0.6, 2.0), boards_dark, "wood"])
	_m(p, "traps", Vector3(4.8, 0, -36.5), 90.0)
	p.signs.append([Vector3(0, 3.4, -39.82), 0.0, "HARBORLIGHT - 1871", 1.4, Color(0.85, 0.82, 0.72)])
	p.signs.append([Vector3(5.82, 3.3, -23.0), 270.0, "TO THE TUG - NO ADMITTANCE", 1.0, Color(0.85, 0.82, 0.72)])
	p.signs.append([Vector3(-5.82, 3.3, -14.0), 90.0, "TIDEPOOLS", 1.0, Color(0.85, 0.82, 0.72)])
	p.marks.append([Rect2(-0.08, -40.0, 0.16, 44.0), Color(0.2, 0.16, 0.12), 0.02, "wood"]) # the boards' seam down the middle


## The Tidepool Loop: a rocky cove under the sea wall, pools left by the tide, a rowboat turned over, a path round the big rocks.
static func _tidepools(p: ZKit.Plan, rock: Color, iron: Color) -> void:
	for r: Array in [[Vector4(-22.0, -14.0, 8.0, 6.0), 3.2], [Vector4(-18.0, -9.5, 4.0, 3.0), 2.0], [Vector4(-26.5, -18.0, 3.0, 3.0), 1.5],
			[Vector4(-27.0, -22.0, 3.0, 2.0), 1.2], [Vector4(-24.0, -26.0, 2.4, 1.6), 0.55], [Vector4(-36.0, -30.0, 3.0, 3.0), 0.8],
			[Vector4(-11.0, -28.0, 4.0, 3.0), 1.8], [Vector4(-34.0, -3.0, 3.0, 4.0), 2.2], [Vector4(-30.0, -10.0, 2.0, 2.0), 0.9],
			[Vector4(-13.0, -17.0, 2.0, 2.5), 1.1]]:
		var v: Vector4 = r[0]
		p.blocks.append({"r": v, "h": float(r[1]), "color": rock.lightened(fmod(absf(v.x * 0.07 + v.y * 0.05), 0.15)), "mat": "block"})
	for pool: Rect2 in [Rect2(-33.0, -16.0, 5.0, 4.0), Rect2(-15.0, -24.0, 4.0, 4.5), Rect2(-21.0, -3.0, 6.0, 3.0), Rect2(-31.0, -27.0, 4.0, 3.0)]:
		p.marks.append([pool, Color(0.05, 0.1, 0.12), 0.024, "glass"])
		p.marks.append([pool.grow(0.35), Color(0.16, 0.15, 0.12), 0.018, "dirt"])
	_m(p, "rowboat", Vector3(-12.0, 0, -4.0), 30.0)
	_m(p, "anchor", Vector3(-27.0, 0, -6.0), 30.0) # (1.33.1) an old anchor the tide left
	_m(p, "traps", Vector3(-35.6, 0, -17.0), 90.0)
	for at: Vector3 in [Vector3(-36.6, 0, -1.5), Vector3(-8.0, 0, -30.8), Vector3(-36.6, 0, -26.0)]:
		_post(p, at, 0.0, 0.75)
	p.lights.append([Vector3(-22.0, 4.6, -14.0), Color(0.55, 0.7, 0.9), 14.0, 0.35, false]) # the moon off the wet rocks


## The beached tug in its yard: the tug itself on the shingle, its bow broken off and stove in (the cargo hold, its deck up a
## gangway: the radio and the pulley lift are up there), lamp posts, a crate of life rings.
static func _tugboat(p: ZKit.Plan, _hull: Color, red: Color, iron: Color, boards: Color) -> void:
	_m(p, "wheelhouse", Vector3(16.0, 0, -21.5), 90.0, true, 1.6)
	p.marks.append([Rect2(6.5, -26.5, 19.0, 10.0), Color(0.2, 0.18, 0.15), 0.02, "dirt"]) # the scar it ploughed
	# the hold's black hull, the red boot-top, its deck's planks
	for z: float in [-31.16, -22.84]:
		for s: Array in ([[27.5, 7.3]] if z < -30.0 else [[25.0, 1.9], [30.0, 1.9]]): # (not over the hold's door)
			p.panels.append([Vector3(float(s[0]), 0.35, z), Vector3(float(s[1]), 0.5, 0.04), red, "painted_metal"])
			p.panels.append([Vector3(float(s[0]), DECK - 0.45, z), Vector3(float(s[1]), 0.12, 0.05), Color(0.8, 0.78, 0.72), "painted_metal"])
	p.solids.append([Vector3(27.5, DECK + 0.01, -27.0), Vector3(7.2, 0.02, 8.2), boards, "boards"])
	p.ramps.append({"pos": Vector3(20.8, DECK * 0.5, -29.0), "size": Vector3(7.2, 0.25, 2.2), "rot": Vector3(0, 0, 27.3), "color": boards, "mat": "boards"})
	var rail := Color(0.75, 0.72, 0.66)
	for r: Array in [[Vector3(24.1, DECK, -27.85), Vector3(24.1, DECK, -23.1)], [Vector3(24.1, DECK, -23.1), Vector3(30.9, DECK, -23.1)],
			[Vector3(30.9, DECK, -23.1), Vector3(30.9, DECK, -30.9)], [Vector3(30.9, DECK, -30.9), Vector3(24.1, DECK, -30.9)]]:
		p.railings.append([r[0], r[1], rail])
	# up top: the radio's table (the quest's heart), the log's table, a mast for the pulley's cable and its lamp
	p.solids.append([Vector3(25.4, DECK + 0.4, -23.7), Vector3(1.0, 0.8, 0.6), Color(0.3, 0.24, 0.17), "wood"])
	_m(p, "radio", Vector3(25.4, DECK + 0.8, -23.7), 180.0, false)
	p.solids.append([Vector3(29.8, DECK + 0.45, -30.2), Vector3(1.0, 0.9, 0.9), Color(0.3, 0.24, 0.17), "wood"])
	p.solids.append([Vector3(29.6, DECK + 3.0, -28.6), Vector3(0.25, 6.0, 0.25), iron, "painted_metal"])
	p.lights.append([Vector3(29.4, DECK + 5.6, -28.4), SODIUM, 12.0, 0.6, false])
	p.lit.append([Vector3(29.4, DECK + 5.8, -28.35), Vector3(0.2, 0.2, 0.2), SODIUM, 2.2])
	# in the hold: a crate (a prism on it), a lamp
	p.blocks.append({"r": Vector4(25.0, -30.2, 1.0, 0.8), "h": 0.9, "color": Color(0.32, 0.26, 0.18), "mat": "wood"})
	p.lights.append([Vector3(27.5, DECK - 0.8, -27.0), Color(1.0, 0.8, 0.55), 7.0, 0.55, false])
	p.lit.append([Vector3(27.5, DECK - 0.36, -27.0), Vector3(0.3, 0.06, 0.3), Color(1.0, 0.85, 0.6), 1.8])
	_m(p, "cargonet", Vector3(29.2, 0, -26.0), 90.0) # (1.33.1) the cargo she never landed
	p.lights.append([Vector3(25.0, 1.6, -29.0), Color(1.0, 0.7, 0.4), 5.0, 0.5, false]) # (a storm lantern on the crate)
	p.signs.append([Vector3(27.5, 2.6, -22.7), 0.0, "CARGO", 0.8, Color(0.85, 0.82, 0.72)])
	p.signs.append([Vector3(30.0, 1.4, -22.7), 0.0, "MARY CALLOWAY", 0.9, Color(0.85, 0.82, 0.72)])
	# the yard: lamp posts, a crate of life rings (a part on it), lobster traps
	for at: Vector3 in [Vector3(7.0, 0, -33.0), Vector3(31.0, 0, -13.0), Vector3(20.0, 0, -33.0), Vector3(7.0, 0, -13.0)]:
		_post(p, at, 0.0, 0.8)
	p.blocks.append({"r": Vector4(10.0, -33.3, 1.2, 0.8), "h": 0.9, "color": Color(0.32, 0.26, 0.18), "mat": "wood"})
	_m(p, "traps", Vector3(30.8, 0, -21.0), 90.0)


## The lighthouse: four flights of stairs up round its walls to the lamp; the lantern glass, the balcony the pulley lift comes to.
static func _lighthouse(p: ZKit.Plan, iron: Color, red: Color, cream: Color) -> void:
	var stone := Color(0.42, 0.42, 0.4)
	# the flights: west up to the north landing, east up to the south one, and again
	for f: Array in [[-4.7, 1.5, 26.57], [4.7, 4.5, -26.57], [-4.7, 7.5, 26.57], [4.7, 10.5, -26.57]]:
		p.ramps.append({"pos": Vector3(float(f[0]), float(f[1]), -45.6), "size": Vector3(2.2, 0.25, 6.708), "rot": Vector3(float(f[2]), 0, 0),
			"color": stone, "mat": "concrete"})
	for y: float in [3.0, 9.0]: # the north landings
		p.solids.append([Vector3(0, y - 0.15, -50.22), Vector3(11.7, 0.3, 3.25), stone, "concrete"])
	p.solids.append([Vector3(0, 5.85, -41.37), Vector3(11.7, 0.3, 2.45), stone, "concrete"]) # the south landing
	# the lamp floor, open where the last flight comes up
	p.solids.append([Vector3(-1.125, TOP - 0.15, -46.0), Vector3(9.45, 0.3, 11.7), stone, "concrete"])
	p.solids.append([Vector3(4.725, TOP - 0.15, -50.22), Vector3(2.25, 0.3, 3.25), stone, "concrete"])
	p.solids.append([Vector3(4.725, TOP - 0.15, -41.37), Vector3(2.25, 0.3, 2.45), stone, "concrete"])
	# the stair rails along the open middle
	for r: Array in [[Vector3(-3.6, 0, -42.6), Vector3(-3.6, 3.0, -48.6)], [Vector3(3.6, 3.0, -48.6), Vector3(3.6, 6.0, -42.6)],
			[Vector3(-3.6, 6.0, -42.6), Vector3(-3.6, 9.0, -48.6)], [Vector3(3.6, 9.0, -48.6), Vector3(3.6, TOP, -42.6)],
			[Vector3(-3.6, 3.0, -48.6), Vector3(3.6, 3.0, -48.6)], [Vector3(-3.6, 6.0, -42.6), Vector3(3.6, 6.0, -42.6)],
			[Vector3(-3.6, 9.0, -48.6), Vector3(3.6, 9.0, -48.6)], [Vector3(3.6, TOP, -48.6), Vector3(3.6, TOP, -42.6)]]:
		p.railings.append([r[0], r[1], iron])
	for at: Array in [[Vector3(-5.8, 2.4, -46.0), Vector3(1, 0, 0)], [Vector3(5.8, 5.4, -46.0), Vector3(-1, 0, 0)],
			[Vector3(0, 7.8, -40.2), Vector3(0, 0, -1)], [Vector3(0, 4.8, -51.8), Vector3(0, 0, 1)], [Vector3(0, 10.8, -51.8), Vector3(0, 0, 1)]]:
		var n: Vector3 = at[1]
		p.panels.append([at[0], Vector3(0.22, 0.3, 0.22), iron, "dark_steel"])
		p.lit.append([(at[0] as Vector3) + n * 0.12, Vector3(0.12, 0.16, 0.12), Color(1.0, 0.82, 0.55), 2.0])
		p.lights.append([(at[0] as Vector3) + n * 0.6, Color(1.0, 0.8, 0.55), 8.0, 0.6, false])
	# the lantern room: glass all round (a gap to the balcony on the south side), its roof and the cap over it
	var glass := Color(0.55, 0.66, 0.7)
	var gy := (TOP + GLASS) * 0.5
	var gh := GLASS - TOP
	p.solids.append([Vector3(0, gy, -52.0), Vector3(12.3, gh, 0.12), glass, "glass"])
	p.solids.append([Vector3(-6.0, gy, -46.0), Vector3(0.12, gh, 12.3), glass, "glass"])
	p.solids.append([Vector3(6.0, gy, -46.0), Vector3(0.12, gh, 12.3), glass, "glass"])
	p.solids.append([Vector3(-1.5, gy, -40.0), Vector3(9.0, gh, 0.12), glass, "glass"])
	p.solids.append([Vector3(5.5, gy, -40.0), Vector3(1.0, gh, 0.12), glass, "glass"])
	p.solids.append([Vector3(4.0, (TOP + ZKit.DOOR_TOP + GLASS) * 0.5, -40.0), Vector3(2.0, GLASS - TOP - ZKit.DOOR_TOP, 0.12), glass, "glass"])
	for c: Vector3 in [Vector3(-6, 0, -52), Vector3(6, 0, -52), Vector3(-6, 0, -40), Vector3(6, 0, -40)]: # the glazing's iron corners
		p.solids.append([Vector3(c.x, gy, c.z), Vector3(0.3, gh, 0.3), iron, "dark_steel"])
	p.solids.append([Vector3(0, GLASS + 0.15, -46.0), Vector3(13.0, 0.3, 13.0), iron, "dark_steel"])
	p.solids.append([Vector3(0, GLASS + 0.9, -46.0), Vector3(7.0, 1.2, 7.0), iron, "dark_steel"])
	p.solids.append([Vector3(0, GLASS + 1.8, -46.0), Vector3(2.4, 0.6, 2.4), iron, "dark_steel"])
	p.lit.append([Vector3(0, GLASS + 2.3, -46.0), Vector3(0.3, 0.3, 0.3), Color(1.0, 0.2, 0.15), 3.0]) # the red light on top
	p.panels.append([Vector3(0, TOP + 0.5, -46.0), Vector3(12.4, 1.0, 12.4), Color(0.3, 0.3, 0.3), "dark_steel"]) # (under the glass: a parapet band)
	# the balcony the pulley lift comes to, its rails
	p.solids.append([Vector3(4.0, TOP - 0.15, -38.72), Vector3(2.8, 0.3, 2.26), iron, "painted_metal"])
	p.railings.append([Vector3(2.6, TOP, -39.8), Vector3(2.6, TOP, -37.6), iron])
	p.railings.append([Vector3(5.4, TOP, -39.8), Vector3(5.4, TOP, -37.6), iron])
	for x: float in [-6.0, 6.0]: # nobody walks off the balcony along the boardwalk's walls into the sea
		p.barriers.append([Vector3(x, (HW + 16.0) * 0.5, -35.0), Vector3(0.4, 16.0 - HW, 10.0)])
	_m(p, "keeperdesk", Vector3(1.4, 0, -51.0), 180.0) # (1.33.1) the keeper's desk under the landing
	p.lights.append([Vector3(1.4, 2.3, -50.6), Color(1.0, 0.78, 0.5), 6.0, 0.7, false]) # (its oil lamp)
	# the lamp, the lens's charger, the lamp's switch (the kit puts the consoles there), a lamp for the room
	p.solids.append([Vector3(-1.0, TOP + 0.1, -46.0), Vector3(2.0, 0.2, 2.0), Color(0.5, 0.42, 0.25), "metal"]) # its brass plinth
	_m(p, "lamp", Vector3(-1.0, TOP + 0.2, -46.0), 0.0, true, 1.0, "BeamLamp")
	p.lights.append([Vector3(-1.0, TOP + 2.8, -46.0), Color(1.0, 0.9, 0.7), 9.0, 0.5, false])
	# outside: the white tower's red bands, its name
	for y: float in [4.0, 8.0]:
		for s: Array in [[Vector3(0, y, -52.2), Vector3(12.6, 1.0, 0.06)], [Vector3(-6.2, y, -46.0), Vector3(0.06, 1.0, 12.6)],
				[Vector3(6.2, y, -46.0), Vector3(0.06, 1.0, 12.6)], [Vector3(0, y, -39.8), Vector3(12.6, 1.0, 0.06)]]:
			p.panels.append([s[0], s[1], red, "painted"])
	p.signs.append([Vector3(-3.0, TOP + 2.4, -51.85), 0.0, "THE LENS", 0.8, Color(0.85, 0.78, 0.5)])


## Out on the mudflats (where the dead come from): a few far lamps on posts, the lit windows of the town behind the gate.
static func _out_there(p: ZKit.Plan) -> void:
	for at: Vector3 in [Vector3(-46, 3.0, 20.0), Vector3(-46, 3.0, -20.0), Vector3(-20, 3.0, -40.0), Vector3(18, 3.0, -42.0),
			Vector3(40, 3.0, -23.0), Vector3(22, 3.0, -4.0), Vector3(20, 3.0, 20.0), Vector3(0, 3.0, 44.0), Vector3(-26, 3.0, 44.0)]:
		p.lights.append([at, SODIUM, 13.0, 0.3, false])
		p.lit.append([at + Vector3(0, 0.3, 0), Vector3(0.18, 0.18, 0.18), SODIUM, 2.0])
		p.solids.append([at - Vector3(0, 1.4, 0), Vector3(0.18, 3.0, 0.18), Color(0.12, 0.1, 0.08), "wood"])


## (1.35.0) What the tours still showed bare: the cannery's floor (a third line), the cargo hold, the tidepools and the gatehouse.
static func _polish_135(p: ZKit.Plan) -> void:
	_m(p, "conveyor", Vector3(-25.0, 0, 11.0), 90.0, true, 1.3)
	_shade(p, Vector3(-25.0, HC - 1.4, 11.0), 9.0, 0.6)
	_m(p, "barrels", Vector3(-14.0, 0, 30.5), 90.0)
	_m(p, "buoys", Vector3(-36.4, 0, 12.0), 90.0)
	_m(p, "barrels", Vector3(29.7, 0, -29.6), 0.0) # the cargo hold
	_m(p, "buoys", Vector3(-36.2, 0, -9.4), 90.0) # the tidepools
	_m(p, "buoys", Vector3(-9.0, 0, -12.0), -30.0)
	_m(p, "diver", Vector3(10.7, 0, 35.2), 180.0) # the gatehouse's old diving suit by the kiosk
	p.lights.append([Vector3(10.7, 2.6, 34.2), Color(1.0, 0.82, 0.55), 4.0, 0.5, false])
