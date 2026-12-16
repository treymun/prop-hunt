extends MapBuilder
## Map 7 (1.33.0): Station 9 Metro, made for Zombies. A 1970s underground station shut since the outbreak: you start in the
## Ticket Concourse and buy your way down to the Platforms (two tracks, two stalled trains, a maintenance shuttle), out through
## the Maintenance Tunnels to the Substation, across to Signal Control and into the Turbine Hall, where the freight lift brings
## the Gun Forge down. Two breakers (the Substation's and the Turbine Hall's) lock the plant down for 25 s, then the power is
## back; three fuses and two track switches restart the reactor. The dead come out of the service voids round the station,
## through the vents and booth windows. Everything Zombies needs is under "zombies" (HordePlan.kit); the rooms come from ZKit.

const H := 4.2 # m: the low rooms (concourse, tunnels, substation, signal control)
const HP := 6.5 # the platforms' hall
const HT := 11.0 # the Turbine Hall
const HC := 3.4 # the freight lift's cage walls (its shaft open above them: the lift is seen coming down)
const ROOF := 12.0 # the rock over it all
const WC := Color(0.62, 0.62, 0.58) # the walls' own colour: WallLooks puts each room's tiles, block or brick on them
const WM := "plaster"
const MD := "res://assets/maps/metro/" # the station's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"turnstile": Vector3(0.47, 1.0, 1.04), "booth": Vector3(1.8, 2.6, 2.44), "bench": Vector3(2.0, 1.04, 0.74),
	"payphone": Vector3(0.53, 0.8, 0.27), "breaker": Vector3(1.03, 2.1, 1.15), "turbine": Vector3(10.0, 4.46, 3.84),
	"turret": Vector3(1.8, 1.4, 1.38), "fuse": Vector3(0.34, 0.27, 0.2), "motor": Vector3(0.3, 0.14, 0.19),
	"newsstand": Vector3(2.18, 2.5, 2.49), "pipes": Vector3(3.07, 2.6, 0.6), "console": Vector3(2.6, 1.02, 0.77),
	"switch": Vector3(0.85, 1.3, 2.97), "ticketmachine": Vector3(0.78, 1.9, 0.8), "barrels": Vector3(1.3, 1.0, 1.3),
	# (1.33.1 polish) the back rooms' own things
	"elecabinet": Vector3(3.0, 2.72, 0.87), "cabledrum": Vector3(1.35, 1.6, 2.11), "signaldesk": Vector3(3.4, 2.14, 2.11),
	"worklamp": Vector3(0.76, 1.9, 0.73),
	# (1.35.0 polish)
	"transformer": Vector3(2.65, 2.30, 1.80), "toolcart": Vector3(1.34, 1.25, 0.71), "sacks": Vector3(1.98, 1.30, 1.67),
}
const STOPS := [Vector3(-6, 0, -6), Vector3(36, 0, -6)] # the shuttle's two stops (the North Platform's track, the Turbine Hall's spur)
const TUBE := Color(0.86, 0.95, 1.0) # fluorescent tubes
const SODIUM := Color(1.0, 0.62, 0.3) # the service lamps


static func def() -> Dictionary:
	var tile := Color(0.78, 0.8, 0.74)
	var concrete := Color(0.4, 0.4, 0.38)
	var concrete_dark := Color(0.24, 0.24, 0.23)
	var steel := Color(0.22, 0.23, 0.24)
	var yellow := Color(0.86, 0.66, 0.1)
	var green := Color(0.13, 0.32, 0.24)
	var p := ZKit.Plan.new()
	ZKit.base_h = H # (1.35.1) walls taller than the rooms keep their height

	# ---------------------------------------------------------------- the outer walls (the windows the dead come in by)
	ZKit.run(p, "x", 22.0, -12.0, 12.0, H, WC, WM, [], [-7.0, 7.0], -1.0) # Concourse, south (the ticket windows)
	ZKit.run(p, "z", -12.0, 8.0, 22.0, H, WC, WM, [[15.0, 2.2]], [20.0], 1.0) # Concourse, west (the Tunnels' door; a vent)
	ZKit.run(p, "x", 8.0, -34.0, -12.0, HP, WC, WM, [], [-28.0], -1.0) # Platforms, south-west
	ZKit.run(p, "x", -16.0, -30.0, 26.0, HP, WC, WM, [], [-20.0, -4.0, 12.0], 1.0) # Platforms, north (the vents over the track)
	ZKit.run(p, "z", 26.0, 2.0, 8.0, HP, WC, WM, [], [5.0], -1.0) # Platforms, east end
	ZKit.run(p, "x", 18.0, -40.0, -12.0, H, WC, WM, [], [-24.0], -1.0) # Tunnels, south
	ZKit.run(p, "x", 12.0, -34.0, -12.0, H, WC, WM, [], [-26.0], 1.0) # Tunnels, north
	ZKit.run(p, "z", -40.0, -16.0, 18.0, H, WC, WM, [], [0.0, 12.0], 1.0) # Tunnels, west
	ZKit.run(p, "z", -34.0, 8.0, 12.0, H, WC, WM) # Tunnels: the short bit of wall over the platforms
	ZKit.run(p, "z", -46.0, -30.0, -16.0, H, WC, WM, [], [-23.0], 1.0) # Substation, west
	ZKit.run(p, "x", -30.0, -46.0, -30.0, H, WC, WM, [], [-42.0], 1.0) # Substation, north
	ZKit.run(p, "z", -30.0, -30.0, -16.0, H, WC, WM, [], [-19.0], -1.0) # Substation, east
	ZKit.run(p, "x", 22.0, 12.0, 26.0, H, WC, WM, [], [23.5], -1.0) # Signal Control, south
	ZKit.run(p, "z", 26.0, 8.0, 22.0, H, WC, WM, [], [15.0], -1.0) # Signal Control, east
	ZKit.run(p, "z", 46.0, -30.0, 2.0, HT, WC, WM, [], [-8.0, -18.0], -1.0) # Turbine Hall, east
	ZKit.run(p, "x", -30.0, 26.0, 46.0, HT, WC, WM, [], [31.0], 1.0) # Turbine Hall, north
	ZKit.run(p, "x", 2.0, 26.0, 46.0, HT, WC, WM, [], [36.0], -1.0) # Turbine Hall, south
	ZKit.run(p, "z", 26.0, -30.0, -16.0, HT, WC, WM, [], [-23.0], 1.0) # Turbine Hall, west (north of the Platforms)

	# ---------------------------------------------------------------- the inner walls (the paid doors)
	ZKit.run(p, "x", 8.0, -12.0, 12.0, HP, WC, WM, [[0.0, 3.0]]) # Concourse | Platforms
	ZKit.run(p, "z", 12.0, 8.0, 22.0, H, WC, WM, [[15.0, 2.2]]) # Concourse | Signal Control
	ZKit.run(p, "x", 8.0, 12.0, 26.0, HP, WC, WM, [[19.0, 2.2]]) # Signal Control | Platforms
	ZKit.run(p, "z", -34.0, -16.0, 8.0, HP, WC, WM, [[4.0, 2.2]]) # Tunnels | Platforms
	ZKit.run(p, "x", -16.0, -46.0, -34.0, H, WC, WM, [[-37.0, 2.4]]) # Tunnels | Substation
	ZKit.run(p, "x", -16.0, -34.0, -30.0, HP, WC, WM, [[-32.0, 2.0]]) # Platforms | Substation
	ZKit.run(p, "z", 26.0, -16.0, 2.0, HT, WC, WM, [[-12.0, 3.0], [-6.0, 4.0]]) # Platforms | Turbine Hall (a door; the track's gate)
	ZKit.run(p, "z", 38.0, -30.0, -24.0, HC, WC, WM) # the freight lift's cage
	ZKit.run(p, "x", -24.0, 38.0, 46.0, HC, WC, WM, [[42.0, 2.4]])

	ZKit.door(p, Vector3(0, 0, 8), 3.0, "x", 1000, "the Platforms")
	ZKit.door(p, Vector3(-12, 0, 15), 2.2, "z", 750, "the Maintenance Tunnels")
	ZKit.door(p, Vector3(12, 0, 15), 2.2, "z", 750, "Signal Control")
	ZKit.door(p, Vector3(19, 0, 8), 2.2, "x", 1000, "the Platforms")
	ZKit.door(p, Vector3(-34, 0, 4), 2.2, "z", 1000, "the Platforms")
	ZKit.door(p, Vector3(-37, 0, -16), 2.4, "x", 1000, "the Substation")
	ZKit.door(p, Vector3(-32, 0, -16), 2.0, "x", 1000, "the Substation")
	ZKit.door(p, Vector3(26, 0, -12), 3.0, "z", 1250, "the Turbine Hall")
	ZKit.door(p, Vector3(26, 0, -6), 4.0, "z", -1, "the Turbine Hall") # (the track's gate: the power opens it)
	ZKit.door(p, Vector3(42, 0, -24), 2.4, "x", -1, "the Freight Lift") # (the lift opens it)

	# ---------------------------------------------------------------- floors, ceilings, the rock over it all
	var concourse := Rect2(-12, 8, 24, 14)
	var platforms := Rect2(-34, -16, 60, 24)
	var tunnel_a := Rect2(-34, 12, 22, 6)
	var tunnel_b := Rect2(-40, -16, 6, 34)
	var sub := Rect2(-46, -30, 16, 14)
	var sig := Rect2(12, 8, 14, 14)
	var turbine := Rect2(26, -30, 20, 32)
	var checker: Array = [[concourse, 0.6, Color(0.72, 0.7, 0.64), Color(0.2, 0.22, 0.24), "tile"]]
	ZKit.floor_of(p, Rect2(-34, 0, 60, 8), Color(0.5, 0.48, 0.44), "tile") # the platforms' worn tiles
	ZKit.floor_of(p, Rect2(-34, -16, 60, 8), Color(0.5, 0.48, 0.44), "tile")
	ZKit.floor_of(p, Rect2(-34, -8, 60, 8), Color(0.2, 0.19, 0.18), "concrete") # the track bed
	ZKit.floor_of(p, Rect2(26, -8, 15, 4), Color(0.2, 0.19, 0.18), "concrete") # the spur into the Turbine Hall
	for r: Rect2 in [tunnel_a, tunnel_b, sub]:
		ZKit.floor_of(p, r, concrete_dark, "concrete")
	ZKit.floor_of(p, sig, Color(0.3, 0.33, 0.3), "vinyl")
	ZKit.floor_of(p, turbine, Color(0.33, 0.33, 0.31), "concrete")
	ZKit.ceiling(p, concourse, H, Color(0.7, 0.7, 0.66), "ceiling", 3.0, Color(0.3, 0.3, 0.3))
	ZKit.ceiling(p, platforms, HP, Color(0.36, 0.37, 0.36), "ceiling_metal", 5.0, steel)
	for r: Rect2 in [tunnel_a, tunnel_b, sub]:
		ZKit.ceiling(p, r, H, concrete_dark, "concrete", 4.0, steel)
	ZKit.ceiling(p, sig, H, Color(0.62, 0.62, 0.58), "ceiling")
	ZKit.ceiling(p, turbine, HT, Color(0.3, 0.3, 0.3), "ceiling_metal", 4.0, steel)
	p.solids.append([Vector3(0, ROOF + 0.3, -4), Vector3(112, 0.6, 112), Color(0.14, 0.13, 0.12), "concrete"])

	_platforms(p, steel, yellow, green, tile)
	_concourse(p, steel, yellow, green)
	_tunnels(p, steel, concrete, yellow)
	_substation(p, steel, yellow)
	_signal_room(p, steel, green)
	_turbine_hall(p, steel, yellow, concrete)
	_voids(p, concrete_dark)
	_polish_135(p)

	var kit := {
		"key": "metro", "models": MD, "wonder": Arsenal.CRYO,
		"start": Vector3(0, 0, 15.0),
		"windows": p.windows,
		"doors": p.doors,
		"door_hints": {8: "the track's gate opens once the power is back on"},
		"things": [
			[Arsenal.MPISTOL, "Ticket Concourse", Vector3(-6.0, 1.45, 8.23), PI],
			[Arsenal.DOUBLE, "Ticket Concourse", Vector3(6.0, 1.45, 8.23), PI],
			[Arsenal.CARBINE, "North Platform", Vector3(-12.0, 1.45, -15.77), PI],
			[Arsenal.PDW, "South Platform", Vector3(-16.0, 1.45, 7.77), 0.0],
			[Arsenal.SHOTGUN, "Maintenance Tunnels", Vector3(-18.0, 1.45, 17.77), 0.0],
			[Arsenal.AK, "Substation", Vector3(-38.0, 1.45, -29.77), PI],
			[Arsenal.MARKSMAN, "Signal Control", Vector3(25.77, 1.45, 11.0), PI * 0.5],
			[Arsenal.BULLPUP, "Signal Control", Vector3(12.23, 1.45, 11.0), -PI * 0.5],
			[Arsenal.BATTLE, "Turbine Hall", Vector3(26.23, 1.45, -27.0), -PI * 0.5],
			[Arsenal.LMG, "Turbine Hall", Vector3(45.77, 1.45, -22.0), PI * 0.5],
			[HordePlan.CRATE, "South Platform", Vector3(-6.0, 0, 7.4), 0.0],
			[HordePlan.BENCH, "Freight Lift", Vector3(42.0, 0, -29.4), PI],
			[HordePlan.DRINK + Perks.TOUGH, "North Platform", Vector3(-8.0, 0, -15.33), PI],
			[HordePlan.DRINK + Perks.QUICK, "South Platform", Vector3(-33.33, 0, 2.0), -PI * 0.5],
			[HordePlan.DRINK + Perks.LEGS, "South Platform", Vector3(24.0, 0, 7.33), 0.0],
			[HordePlan.DRINK + Perks.DOUBLE, "Maintenance Tunnels", Vector3(-39.33, 0, 6.0), -PI * 0.5],
			[HordePlan.DRINK + Perks.BOOM, "Substation", Vector3(-45.33, 0, -27.0), -PI * 0.5],
			[HordePlan.DRINK + Perks.FRIEND, "Turbine Hall", Vector3(40.0, 0, 1.33), 0.0],
			[HordePlan.DRINK + Perks.TONIC, "Turbine Hall", Vector3(45.33, 0, -2.5), PI * 0.5],
			[HordePlan.DRINK + Perks.STATIC, "Signal Control", Vector3(20.0, 0, 21.33), 0.0],
		],
		# the other places the crate goes to after it flies off
		"crates": [[Vector3(-6.0, 0, 7.4), 0.0], [Vector3(-26.0, 0, 17.4), 0.0], [Vector3(-45.4, 0, -19.5), -PI * 0.5], [Vector3(31.0, 0, 1.4), 0.0]],
		"power": {"at": Vector3(-45.73, 1.35, -20.0), "yaw": -PI * 0.5, "room": "the Substation and the Turbine Hall", "opens": 8,
			"breakers": [{"at": Vector3(-45.73, 1.35, -20.0), "yaw": -PI * 0.5, "room": "the Substation"},
				{"at": Vector3(45.73, 1.35, -13.0), "yaw": PI * 0.5, "room": "the Turbine Hall"}],
			"strobes": [Vector3(0, 5.6, -4.0), Vector3(-22, 5.6, -4.0), Vector3(16, 5.6, -4.0), Vector3(36, 9.5, -14.0), Vector3(-38, 3.6, -23.0),
				Vector3(0, 3.6, 15.0), Vector3(-37, 3.6, 4.0)]},
		"hums": [[Vector3(34, 2.2, -18.0), "hum_turbine_loop", -6.0]],
		"forge_quest": {"kind": "lift", "door": 9, "at": [], "cage": Vector3(42.0, 0, -27.2),
			"console": [Vector3(35.5, 0, -26.0), 0.0, "Lift console"],
			"hint": "the freight lift comes down from the console in the Turbine Hall, once the power is back",
			"open": "The freight lift is down: the Gun Forge is in its cage"},
		"build": {"kind": "turret", "name": "Sentry Turret", "at": Vector3(-22.0, 0, 7.25), "yaw": 0.0,
			"parts": [[Vector3(-42.0, 0.9, -26.0), "a turret motor", "motor"], [Vector3(-38.0, 1.0, 16.0), "an ammo belt", "belt"],
				[Vector3(24.5, 0.9, 8.6), "a gun barrel", "barrel"]]},
		"traps": [
			{"kind": "rail", "name": "Third Rail", "price": 1000, "lever": Vector3(-6.0, 1.3, 1.3), "lever_yaw": PI,
				"zone": Rect2(-14.0, -4.0, 16.0, 4.0), "y": 0.0, "lasts": 20.0, "rest": 45.0},
			{"kind": "steam", "name": "Steam Vent", "price": 1000, "lever": Vector3(-34.15, 1.3, -8.5), "lever_yaw": PI * 0.5,
				"zone": Rect2(-40.0, -6.0, 6.0, 4.0), "y": 0.0, "lasts": 15.0, "rest": 40.0},
		],
		"logs": [
			[Vector3(-4.0, 0.95, 21.55), "radio_metro_1"], [Vector3(-44.0, 0.9, -16.6), "radio_metro_2"],
			[Vector3(16.9, 1.02, 21.55), "radio_metro_3"], [Vector3(44.0, 1.0, 0.8), "radio_metro_4"],
		],
		"songs": {"kind": "payphone", "sound": "song_metro", "use": "A payphone: lift the receiver", "ping": "toy_phone",
			"plays": "A song crackles over the station's speakers...",
			"at": [[Vector3(-30.0, 0.9, 12.17), PI], [Vector3(12.17, 0.9, 19.0), -PI * 0.5], [Vector3(8.0, 0.9, -15.83), PI]]},
		"quest": {"kind": "fuses", "name": "Restart the Reactor", "item": "fuse", "model": "fuse", "pick": "part_pick",
			"at": [Vector3(-14.0, 0.92, 12.5), Vector3(15.2, 1.02, 21.55), Vector3(-26.6, 0.48, -15.5)],
			"switches": [[Vector3(-24.0, 0, -10.2), PI * 0.5], [Vector3(18.0, 0, -10.2), PI * 0.5]],
			"heart": Vector3(34.0, 0, -14.6), "hold": 60.0,
			"use": "Start the reactor: hold the Turbine Hall", "began": "%s started the reactor: hold the Turbine Hall for %d seconds!",
			"hold_hud": "Hold the Turbine Hall: %d s", "done": "The reactor is running: every drink is yours", "medal": "The reactor runs",
			"toll": "klaxon", "toll_up": 6.0},
		"shuttle": {"stops": STOPS, "consoles": [[Vector3(-6.0, 0, -10.4), 0.0], [Vector3(36.0, 0, -10.0), 0.0]],
			"names": ["the North Platform", "the Turbine Hall"], "price": 500, "ride": 5.0},
		"exfil": Vector3(10.0, 0, -12.0),
		"zombies": [ZombieBody.K.COMMUTER, ZombieBody.K.TRACKMAN, ZombieBody.K.ENGINEER],
		"special": ZombieBody.K.SPARK,
		"special_name": "Spark-Runner Wave",
		"boss": ZombieBody.K.HAZMAT,
		"boss_name": "the Hazmat Juggernaut",
		"special_light": Color(0.5, 0.8, 1.0),
		"intro": ["STATION 9 METRO", "Lower Halvard, 1979", "The last train never left"],
		# the end of a game: the camera glides over these behind the results ([from, to, look at])
		"fly": [
			[Vector3(0, 2.4, 20.5), Vector3(0, 2.6, 12.0), Vector3(0, 1.2, 0.0)],
			[Vector3(-30, 4.5, 6.0), Vector3(-10, 4.8, 6.0), Vector3(0, 1.0, -8.0)],
			[Vector3(20, 4.0, -14.0), Vector3(0, 4.4, -14.0), Vector3(-20, 1.0, -2.0)],
			[Vector3(30, 8.0, -2.0), Vector3(42, 8.5, -4.0), Vector3(34, 1.5, -18.0)],
			[Vector3(-38, 2.6, 16.0), Vector3(-37, 2.8, 0.0), Vector3(-37, 1.0, -14.0)],
		],
	}

	ZKit.base_h = 0.0
	return {
		"name": "Station 9 Metro",
		"desc": "Zombies: a dead subway station deep under the city. Throw the breakers, ride the shuttle, bring the freight lift down.",
		"modes": [PH.Mode.ZOMBIES],
		"night": true,
		"outside_name": "the service voids",
		"half": 52.0, "seed": 20261217, "wall_h": H, "boundary_h": ROOF,
		"floor_color": Color(0.2, 0.2, 0.19), "wall_color": WC,
		"floor_mat": "concrete", "wall_mat": WM,
		"wainscot_color": green, "trim_color": steel, "trim_mat": "metal",
		"sky_top": Color(0.02, 0.02, 0.025), "sky_horizon": Color(0.04, 0.04, 0.045),
		"sun_rot": Vector3(-70, 30, 0), "sun_color": Color(0.3, 0.3, 0.32),
		"prop_spawn": Vector3(0, 1, 15), "hunter_spawn": Vector3(0, 1, -12),
		"spawn_pairs": [[Vector3(0, 1, 15), Vector3(0, 1, -12)]],
		"tints": p.tints,
		"checker": checker,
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
			[concourse, "Ticket Concourse", -1.0, H], [Rect2(-34, 0, 60, 8), "South Platform", -1.0, HP],
			[Rect2(-34, -8, 60, 8), "The Tracks", -1.0, HP], [Rect2(-34, -16, 60, 8), "North Platform", -1.0, HP],
			[tunnel_a, "Maintenance Tunnels", -1.0, H], [tunnel_b, "Maintenance Tunnels", -1.0, H], [sub, "Substation", -1.0, H],
			[sig, "Signal Control", -1.0, H], [Rect2(26, -24, 20, 26), "Turbine Hall", -1.0, HT], [Rect2(26, -30, 12, 6), "Turbine Hall", -1.0, HT],
			[Rect2(38, -30, 8, 6), "Freight Lift", -1.0, HT],
		],
		"zombies": kit,
	}


# ---------------------------------------------------------------------------------------------------------------- pieces

## One of the station's models (SIZE names it); returns the room it takes up.
static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0) -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale)


## A fluorescent fitting hung under a ceiling at `y`: its steel tray, the lit tube, its light. `along_x`: the way it runs.
static func _tube(p: ZKit.Plan, at: Vector3, along_x: bool, reach := 9.0, energy := 0.75, length := 2.4) -> void:
	var s := Vector3(length, 0.08, 0.26) if along_x else Vector3(0.26, 0.08, length)
	p.panels.append([at + Vector3(0, 0.06, 0), s, Color(0.3, 0.31, 0.32), "painted_metal"])
	p.lit.append([at - Vector3(0, 0.02, 0), Vector3(s.x - 0.12, 0.04, 0.12) if along_x else Vector3(0.12, 0.04, s.z - 0.12), TUBE, 2.2])
	p.lights.append([at - Vector3(0, 0.4, 0), TUBE, reach, energy, false])


## A caged service lamp on a wall face (`n` points into the room), sodium orange.
static func _cage_lamp(p: ZKit.Plan, at: Vector3, n: Vector3, reach := 7.0, energy := 0.6) -> void:
	var flat := func(w: float, h: float, d: float) -> Vector3:
		return Vector3(d, h, w) if absf(n.x) > 0.5 else Vector3(w, h, d)
	p.panels.append([at + n * 0.05, flat.call(0.22, 0.3, 0.1), Color(0.18, 0.18, 0.17), "dark_steel"])
	p.lit.append([at + n * 0.14, flat.call(0.12, 0.16, 0.08), SODIUM, 2.4])
	p.lights.append([at + n * 0.5, SODIUM, reach, energy, false])


## A station name board: a lit enamel panel with the words on it (`yaw` 0: read from +z).
static func _board(p: ZKit.Plan, at: Vector3, yaw: float, text: String, w: float, h: float, back: Color, ink: Color, size: float) -> void:
	var n := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	var s := Vector3(w, h, 0.06) if absf(n.z) > 0.5 else Vector3(0.06, h, w)
	p.panels.append([at - n * 0.02, s + Vector3(0.12, 0.12, 0.0) if absf(n.z) > 0.5 else s + Vector3(0.0, 0.12, 0.12), Color(0.12, 0.12, 0.13), "metal"])
	p.lit.append([at + n * 0.02, s, back, 0.55])
	p.signs.append([at + n * 0.07, yaw, text, size, ink])


## A stalled subway car on the south track, its doors jammed open: one walks through it from the South Platform to the
## shuttle's track. A thin steel shell (window bays, two doorways a side), a raised floor, bench seats, poles, dim tubes.
static func _train(p: ZKit.Plan, x0: float, x1: float, number: String, steel: Color) -> void:
	var mid := (x0 + x1) * 0.5
	var len := x1 - x0
	var z := -2.0
	var body := Color(0.5, 0.5, 0.48) # brushed stainless, greyed by the years
	var top := 2.9 # its roof's underside
	var fl := 0.0 # its floor (level with the platforms, as the doorways are walked through)
	var doors: Array = [x0 + len * 0.3, x0 + len * 0.7] # two doorways a side, 1.3 m wide
	p.tints.append([Rect2(x0, z - 1.3, len, 2.6), Color(0.26, 0.25, 0.24), 0.012, 0.03, "vinyl"]) # its ribbed floor
	p.solids.append([Vector3(mid, top + 0.12, z), Vector3(len, 0.24, 2.8), Color(0.42, 0.42, 0.41), "metal"]) # its roof
	p.solids.append([Vector3(mid, top + 0.33, z), Vector3(len - 0.6, 0.18, 1.9), Color(0.38, 0.38, 0.37), "metal"]) # the raised clerestory
	for k in 3: # the roof's vent boxes
		p.panels.append([Vector3(x0 + len * (k + 0.5) / 3.0, top + 0.5, z), Vector3(1.1, 0.16, 0.9), Color(0.3, 0.3, 0.3), "dark_steel"])
	for x: float in [x0 + 0.05, x1 - 0.05]: # the cab ends
		p.solids.append([Vector3(x, (fl + top) * 0.5, z), Vector3(0.1, top - fl, 2.8), body, "car_paint"])
	for side: float in [-1.0, 1.0]:
		var face := z + side * 1.35
		var cuts: Array = []
		for d: float in doors:
			cuts.append([d - 0.65, d + 0.65])
		var a := x0
		for c: Array in cuts + [[x1, x1]]:
			var b: float = c[0]
			if b - a > 0.05:
				p.solids.append([Vector3((a + b) * 0.5, (fl + top) * 0.5, face), Vector3(b - a, top - fl, 0.1), body, "car_paint"])
				var cx := (a + b) * 0.5
				p.panels.append([Vector3(cx, 1.0, face + side * 0.06), Vector3(b - a, 0.16, 0.02), Color(0.62, 0.1, 0.08), "painted"]) # its red band
				p.panels.append([Vector3(cx, 1.88, face + side * 0.058), Vector3(b - a, 0.95, 0.015), Color(0.06, 0.06, 0.07), "dark_steel"]) # the window band
				p.panels.append([Vector3(cx, 0.22, face + side * 0.06), Vector3(b - a, 0.44, 0.02), Color(0.12, 0.12, 0.12), "dark_steel"]) # the skirt
				for r: float in [0.58, 0.68, 0.78, 2.5, 2.6]: # the fluted steel
					p.panels.append([Vector3(cx, r, face + side * 0.065), Vector3(b - a, 0.03, 0.02), Color(0.66, 0.66, 0.64), "metal"])
				var bays := maxi(1, int((b - a) / 1.9))
				for k in bays: # the windows in this stretch, lit faintly from inside
					var wx := a + (b - a) * (k + 0.5) / bays
					for f: float in [1.0, -1.0]:
						p.lit.append([Vector3(wx, 1.85, face + side * f * 0.06), Vector3(minf(1.4, (b - a) / bays - 0.3), 0.75, 0.02), Color(0.5, 0.62, 0.6), 0.22])
			if c[1] > c[0]:
				var d: float = (float(c[0]) + float(c[1])) * 0.5
				p.solids.append([Vector3(d, (fl + 2.3 + top) * 0.5, face), Vector3(1.3, top - fl - 2.1, 0.1), body, "car_paint"]) # over the doorway
				for k: float in [-1.0, 1.0]: # its two leaves, jammed half open
					p.panels.append([Vector3(d + k * 0.98, 1.25, face + side * 0.07), Vector3(0.62, 2.1, 0.03), Color(0.4, 0.42, 0.44), "metal"])
				p.marks.append([Rect2(d - 0.65, face - 0.12, 1.3, 0.24), Color(0.8, 0.62, 0.1)]) # the step's yellow nosing
			a = c[1]
		p.signs.append([Vector3(x0 + 1.2, 2.55, face + side * 0.08), 0.0 if side > 0 else 180.0, number, 0.9, Color(0.1, 0.1, 0.1)])
		# inside: bench seats along the wall between the doorways
		var seats: Array = [[x0 + 0.3, doors[0] - 0.8], [doors[0] + 0.8, doors[1] - 0.8], [doors[1] + 0.8, x1 - 0.3]]
		for st: Array in seats:
			var sa: float = st[0]
			var sb: float = st[1]
			if sb - sa > 0.5:
				p.blocks.append({"r": Vector4((sa + sb) * 0.5, face - side * 0.32, sb - sa, 0.5), "h": fl + 0.3, "color": Color(0.55, 0.32, 0.12), "mat": "vinyl"})
				p.panels.append([Vector3((sa + sb) * 0.5, fl + 0.65, face - side * 0.09), Vector3(sb - sa, 0.6, 0.06), Color(0.55, 0.32, 0.12), "painted"])
	for d: float in doors: # the grab poles by each doorway, a strip light along the roof
		for k: float in [-0.8, 0.8]:
			p.solids.append([Vector3(d + k, (fl + top) * 0.5, z), Vector3(0.05, top - fl, 0.05), Color(0.7, 0.72, 0.74), "metal"])
	p.lit.append([Vector3(mid, top - 0.03, z), Vector3(len - 1.0, 0.04, 0.16), Color(0.75, 0.85, 0.85), 0.9])
	p.lights.append([Vector3(mid - len * 0.25, top - 0.4, z), Color(0.75, 0.88, 0.9), 5.0, 0.35, false])
	p.lights.append([Vector3(mid + len * 0.25, top - 0.4, z), Color(0.75, 0.88, 0.9), 5.0, 0.35, false])
	for x: float in [x0, x1]: # the cab ends: a window and two lamps
		var s := 1.0 if x == x1 else -1.0
		p.panels.append([Vector3(x + s * 0.06, 1.5, z), Vector3(0.02, 2.4, 2.8), Color(0.08, 0.08, 0.09), "dark_steel"]) # the cab's dark face
		p.lit.append([Vector3(x + s * 0.08, 1.75, z), Vector3(0.02, 0.75, 1.5), Color(0.35, 0.45, 0.45), 0.18]) # its windscreen
		p.lit.append([Vector3(x + s * 0.08, 2.5, z), Vector3(0.02, 0.22, 1.3), Color(1.0, 0.62, 0.15), 1.4]) # the destination blind
		p.signs.append([Vector3(x + s * 0.1, 2.5, z), 90.0 if s > 0 else 270.0, "NOT IN SERVICE", 0.55, Color(0.15, 0.06, 0.0)])
		for k: float in [-0.95, 0.95]:
			p.lit.append([Vector3(x + s * 0.08, 0.75, z + k), Vector3(0.02, 0.16, 0.22), Color(0.95, 0.25, 0.15) if s < 0 else Color(1.0, 0.95, 0.8), 1.2])
		p.panels.append([Vector3(x + s * 0.08, 0.3, z), Vector3(0.04, 0.3, 1.9), Color(0.2, 0.2, 0.2), "dark_steel"]) # the coupler's plate


# ---------------------------------------------------------------------------------------------------------------- rooms

## The two platforms either side of the tracks, the stalled trains on the south track, the shuttle's on the north one.
static func _platforms(p: ZKit.Plan, steel: Color, yellow: Color, green: Color, tile: Color) -> void:
	# the rails and their sleepers (the north track: the shuttle's, on into the Turbine Hall)
	for t: Array in [[-6.0, -34.0, 41.0], [-2.0, -34.0, 26.0]]:
		var zc: float = t[0]
		var a: float = t[1]
		var b: float = t[2]
		var n := int((b - a) / 0.75)
		for i in n:
			var x := a + (b - a) * (i + 0.5) / n
			p.tints.append([Rect2(x - 0.12, zc - 1.25, 0.24, 2.5), Color(0.26, 0.2, 0.15), 0.014, 0.026, "wood"])
		for k: float in [-0.72, 0.72]:
			p.marks.append([Rect2(a, zc + k - 0.04, b - a, 0.08), Color(0.55, 0.56, 0.58)])
	p.marks.append([Rect2(-34, -2.1 - 0.05, 60.0, 0.1), Color(0.7, 0.62, 0.4)]) # the third rail, its cover yellowed
	# the platform edges: a white line and the yellow warning strip
	for z: float in [0.0, -8.0]:
		var s := 1.0 if z == 0.0 else -1.0
		p.marks.append([Rect2(-34, z + (0.0 if s > 0 else -0.5), 60.0, 0.5), yellow])
		p.marks.append([Rect2(-34, z + (0.55 if s > 0 else -0.65), 60.0, 0.1), Color(0.85, 0.85, 0.82)])
	_train(p, -27.0, -15.0, "1146", steel)
	_train(p, 3.0, 15.0, "1209", steel)
	# steel columns along both platforms (one carries the Third Rail's lever)
	for x: float in [-30.0, -22.0, -14.0, -6.0, 2.0, 10.0, 18.0]:
		for z: float in [1.0, -9.0]:
			if z == -9.0 and (x == -6.0 or x == -22.0 or x == 18.0): # (clear of the shuttle's console and the switches)
				continue
			p.solids.append([Vector3(x, HP * 0.5, z), Vector3(0.5, HP, 0.5), steel, "painted_metal"])
			p.panels.append([Vector3(x, 0.5, z), Vector3(0.56, 1.0, 0.56), green, "painted_metal"])
	# the lights: a row of tubes over each platform, fewer over the track
	for x in range(-30, 26, 6):
		_tube(p, Vector3(float(x), HP - 0.25, 4.0), true, 9.0, 0.7)
		_tube(p, Vector3(float(x), HP - 0.25, -12.0), true, 9.0, 0.7)
	for x in range(-27, 26, 12):
		_tube(p, Vector3(float(x), HP - 0.25, -4.0), true, 10.0, 0.45)
	# the names on the walls, and where the trains go
	_board(p, Vector3(-10.0, 3.2, -15.84), 0.0, "STATION 9", 6.0, 1.1, Color(0.85, 0.82, 0.72), Color(0.1, 0.2, 0.16), 2.6)
	_board(p, Vector3(14.0, 3.2, -15.84), 0.0, "NORTH PLATFORM  -  TO HALVARD CROSS", 7.0, 0.7, Color(0.85, 0.82, 0.72), Color(0.1, 0.2, 0.16), 1.4)
	_board(p, Vector3(-4.0, 3.4, 7.84), 180.0, "STATION 9", 6.0, 1.1, Color(0.85, 0.82, 0.72), Color(0.1, 0.2, 0.16), 2.6)
	_board(p, Vector3(-26.0, 3.4, 7.84), 180.0, "SOUTH PLATFORM  -  TO THE DOCKS", 7.0, 0.7, Color(0.85, 0.82, 0.72), Color(0.1, 0.2, 0.16), 1.4)
	p.signs.append([Vector3(25.84, 3.6, -6.0), 270.0, "TURBINE HALL - NO PASSENGERS", 1.0, Color(0.85, 0.75, 0.2)])
	# the North Platform: benches, the newsstand, a fuse left on a bench
	for x: float in [-26.0, 2.0]:
		_m(p, "bench", Vector3(x, 0, -15.45), 180.0)
	_m(p, "newsstand", Vector3(-16.0, 0, -13.6), 180.0)
	# the South Platform: benches, the turret's workbench by the wall, ticket machines by the concourse door
	_m(p, "bench", Vector3(-30.0, 0, 6.0), 0.0)
	_m(p, "bench", Vector3(12.0, 0, 5.8), 0.0)
	p.blocks.append({"r": Vector4(-22.0, 7.25, 1.9, 0.8), "h": 0.78, "color": Color(0.32, 0.3, 0.26), "mat": "wood"})
	p.panels.append([Vector3(-22.0, 2.0, 7.82), Vector3(1.9, 1.2, 0.04), Color(0.22, 0.24, 0.22), "painted_metal"]) # its tool board
	_m(p, "ticketmachine", Vector3(-3.5, 0, 7.55), 0.0)
	_m(p, "ticketmachine", Vector3(3.5, 0, 7.55), 0.0)
	# old posters
	for a: Array in [[Vector3(-30.0, 2.0, -15.85), 0.0], [Vector3(-2.0, 2.0, -15.85), 0.0], [Vector3(22.0, 2.0, -15.85), 0.0], [Vector3(-10.0, 2.0, 7.85), 180.0]]:
		var at: Vector3 = a[0]
		var n := 1.0 if float(a[1]) == 0.0 else -1.0
		p.panels.append([at, Vector3(1.4, 1.9, 0.04), Color(0.1, 0.1, 0.1), "metal"])
		p.lit.append([at + Vector3(0, 0, n * 0.03), Vector3(1.2, 1.7, 0.02), Color(0.7, 0.55, 0.35) if int(at.x) % 4 == 0 else Color(0.35, 0.5, 0.6), 0.18])


## Where one comes in: the ticket windows (boarded), the gate line, the booth.
static func _concourse(p: ZKit.Plan, steel: Color, yellow: Color, green: Color) -> void:
	_m(p, "booth", Vector3(0, 0, 20.6), 0.0)
	for x: float in [-6.0, -4.6, -3.2, 3.2, 4.6, 6.0]: # the gate line (the middle left open)
		_m(p, "turnstile", Vector3(x, 0, 11.0), 0.0)
	_m(p, "ticketmachine", Vector3(-11.4, 0, 12.0), -90.0)
	_m(p, "ticketmachine", Vector3(11.4, 0, 18.5), 90.0)
	p.blocks.append({"r": Vector4(-4.0, 21.55, 1.1, 0.45), "h": 0.95, "color": Color(0.3, 0.28, 0.24), "mat": "wood"}) # a shelf (a radio on it)
	for x in range(-9, 10, 6):
		for z: float in [11.0, 17.0]:
			_tube(p, Vector3(float(x), H - 0.2, z), true, 8.0, 0.55)
	_board(p, Vector3(0, 3.1, 8.16), 0.0, "TO ALL TRAINS", 3.6, 0.5, Color(0.85, 0.82, 0.72), Color(0.1, 0.2, 0.16), 1.2)
	_board(p, Vector3(-11.84, 3.1, 15.0), 90.0, "MAINTENANCE", 2.6, 0.45, Color(0.85, 0.7, 0.2), Color(0.1, 0.1, 0.1), 1.0)
	_board(p, Vector3(11.84, 3.1, 15.0), 270.0, "SIGNAL CONTROL", 2.8, 0.45, Color(0.85, 0.7, 0.2), Color(0.1, 0.1, 0.1), 1.0)
	p.panels.append([Vector3(0, 1.2, 21.86), Vector3(24.0, 0.12, 0.04), green, "painted_metal"]) # the tile band
	p.signs.append([Vector3(0, 3.35, 21.8), 180.0, "STATION 9 - LOWER HALVARD", 1.6, Color(0.1, 0.2, 0.16)])


## The service tunnels: pipes, the steam vent's choke, a store of barrels, caged lamps.
static func _tunnels(p: ZKit.Plan, steel: Color, concrete: Color, yellow: Color) -> void:
	_m(p, "pipes", Vector3(-20.0, 0, 12.4), 180.0)
	_m(p, "pipes", Vector3(-39.6, 0, -4.0), -90.0) # the steam vent: its pipes over the choke
	_m(p, "barrels", Vector3(-38.0, 0, 16.0), 0.0)
	_m(p, "barrels", Vector3(-36.2, 0, -14.6), 30.0)
	p.blocks.append({"r": Vector4(-14.0, 12.45, 1.2, 0.45), "h": 0.9, "color": steel, "mat": "dark_steel"}) # a shelf (a fuse on it)
	for at: Array in [[Vector3(-28, 2.9, 12.0), Vector3(0, 0, 1)], [Vector3(-16, 2.9, 18.0), Vector3(0, 0, -1)], [Vector3(-40, 2.9, 8.0), Vector3(1, 0, 0)],
			[Vector3(-40, 2.9, -10.0), Vector3(1, 0, 0)], [Vector3(-34, 2.9, -2.0), Vector3(-1, 0, 0)], [Vector3(-36, 2.9, 18.0), Vector3(0, 0, -1)]]:
		_cage_lamp(p, at[0], at[1])
	for z in range(-14, 18, 8):
		_tube(p, Vector3(-37.0, H - 0.2, float(z)), false, 7.0, 0.35)
	p.marks.append([Rect2(-40.0, -6.0, 6.0, 4.0), Color(0.55, 0.45, 0.1)]) # the vent's grating
	for x in range(0, 6):
		p.marks.append([Rect2(-39.6 + x * 1.0, -5.8, 0.08, 3.6), Color(0.1, 0.1, 0.1)])
	p.signs.append([Vector3(-34.17, 2.4, -8.5), 270.0, "DANGER - STEAM", 0.9, Color(0.75, 0.08, 0.05)])
	# (1.33.1) the crews' kit left where they dropped it: cable drums, work lights still burning
	_m(p, "cabledrum", Vector3(-31.0, 0, 17.15), 90.0)
	_m(p, "cabledrum", Vector3(-34.85, 0, -10.5), 0.0)
	for at: Vector3 in [Vector3(-16.0, 0, 17.1), Vector3(-38.9, 0, -12.5), Vector3(-28.0, 0, 12.75)]:
		_work_lamp(p, at)


## The Substation: breaker cabinets, the first of the two main breakers, a turret motor on a shelf.
static func _substation(p: ZKit.Plan, steel: Color, yellow: Color) -> void:
	_m(p, "breaker", Vector3(-30.6, 0, -28.0), 90.0)
	_m(p, "breaker", Vector3(-30.6, 0, -26.8), 90.0)
	_m(p, "breaker", Vector3(-30.6, 0, -25.6), 90.0)
	p.blocks.append({"r": Vector4(-42.0, -26.0, 1.2, 0.5), "h": 0.9, "color": steel, "mat": "dark_steel"})
	p.blocks.append({"r": Vector4(-44.0, -16.6, 1.2, 0.45), "h": 0.9, "color": steel, "mat": "dark_steel"})
	for x: float in [-42.0, -34.0]:
		_tube(p, Vector3(x, H - 0.2, -23.0), false, 8.0, 0.5)
	_cage_lamp(p, Vector3(-46.0, 2.9, -27.0), Vector3(1, 0, 0))
	p.signs.append([Vector3(-45.8, 2.5, -20.0), 90.0, "MAIN BREAKER 1", 0.9, Color(0.85, 0.75, 0.2)])
	p.marks.append([Rect2(-46.0, -21.2, 1.6, 2.4), yellow])
	_m(p, "elecabinet", Vector3(-35.0, 0, -29.39), 180.0) # (1.33.1) the switchgear along the north wall
	p.lit.append([Vector3(-35.0, 1.9, -28.94), Vector3(2.4, 0.04, 0.01), Color(1.0, 0.45, 0.15), 1.2]) # (its lamps glow)
	_work_lamp(p, Vector3(-34.4, 0, -17.0))


## (1.33.1) A builder's work light on its tripod, still burning.
static func _work_lamp(p: ZKit.Plan, at: Vector3) -> void:
	_m(p, "worklamp", at, 0.0)
	p.lit.append([at + Vector3(0, 1.78, -0.1), Vector3(0.6, 0.18, 0.04), Color(1.0, 0.95, 0.8), 2.0])
	p.lights.append([at + Vector3(0, 1.7, -0.6), Color(1.0, 0.9, 0.72), 8.0, 0.85, false])


## Signal Control: the desk under the track diagram, the Static Soda, a gun barrel on a shelf.
static func _signal_room(p: ZKit.Plan, steel: Color, green: Color) -> void:
	_m(p, "console", Vector3(16.0, 0, 21.55), 0.0)
	p.blocks.append({"r": Vector4(24.5, 8.6, 1.2, 0.5), "h": 0.9, "color": steel, "mat": "dark_steel"})
	# the track diagram over the desk: a long lit board with the lines on it
	p.panels.append([Vector3(18.0, 2.6, 21.86), Vector3(8.0, 1.6, 0.05), Color(0.1, 0.11, 0.12), "metal"])
	p.lit.append([Vector3(18.0, 2.6, 21.82), Vector3(7.6, 1.3, 0.02), Color(0.1, 0.2, 0.18), 0.35])
	for k in 3:
		p.lit.append([Vector3(18.0, 2.2 + k * 0.4, 21.8), Vector3(7.2, 0.04, 0.01), [Color(0.9, 0.2, 0.15), Color(0.95, 0.75, 0.2), Color(0.2, 0.85, 0.4)][k], 1.6])
	for x: float in [16.0, 22.0]:
		_tube(p, Vector3(x, H - 0.2, 15.0), false, 8.0, 0.5)
	p.signs.append([Vector3(18.0, 3.55, 21.8), 180.0, "SIGNAL CONTROL - LINE 9", 1.1, Color(0.85, 0.82, 0.72)])
	_m(p, "signaldesk", Vector3(24.77, 0, 18.6), 90.0) # (1.33.1) the dispatcher's desk, his chair pushed back
	p.lights.append([Vector3(23.6, 1.8, 18.6), Color(0.6, 0.9, 0.8), 4.0, 0.35, false]) # (its panel's glow)


## The Turbine Hall: the turbine (the reactor's heart), the second breaker, the freight lift's cage and its console, the spur.
static func _turbine_hall(p: ZKit.Plan, steel: Color, yellow: Color, concrete: Color) -> void:
	_m(p, "turbine", Vector3(34.0, 0, -18.0), 0.0)
	p.blocks.append({"r": Vector4(34.0, -18.0, 11.0, 4.6), "h": 0.15, "color": concrete, "mat": "concrete"}) # its plinth
	_m(p, "barrels", Vector3(44.0, 0, 0.8), 0.0)
	_m(p, "pipes", Vector3(30.0, 0, -29.6), 0.0)
	# the lift's cage: its frame up the shaft over the walls, warning stripes on the floor before its gate
	for x: float in [38.0, 46.0]:
		p.solids.append([Vector3(x, (HC + HT) * 0.5, -24.0), Vector3(0.3, HT - HC, 0.3), steel, "painted_metal"])
	p.solids.append([Vector3(42.0, HT - 0.4, -24.0), Vector3(8.3, 0.3, 0.3), steel, "painted_metal"])
	for k in 5:
		p.marks.append([Rect2(39.6 + k * 1.0, -23.6, 0.5, 1.2), yellow])
	p.signs.append([Vector3(42.0, HC + 0.3, -23.82), 0.0, "FREIGHT LIFT", 1.2, Color(0.9, 0.75, 0.2)])
	p.signs.append([Vector3(45.8, 2.5, -13.0), 270.0, "MAIN BREAKER 2", 0.9, Color(0.85, 0.75, 0.2)])
	# the spur's buffer stop
	p.solids.append([Vector3(41.4, 0.55, -6.0), Vector3(0.5, 1.1, 2.6), Color(0.6, 0.12, 0.08), "painted_metal"])
	# high bay lamps, a lit gauge board on the turbine's side
	for x: float in [30.0, 42.0]:
		for z: float in [-26.0, -14.0, -2.0]:
			p.panels.append([Vector3(x, HT - 0.6, z), Vector3(0.7, 0.4, 0.7), Color(0.2, 0.2, 0.2), "dark_steel"])
			p.lit.append([Vector3(x, HT - 0.82, z), Vector3(0.5, 0.04, 0.5), Color(1.0, 0.9, 0.75), 2.0])
			p.lights.append([Vector3(x, HT - 1.6, z), Color(1.0, 0.88, 0.7), 14.0, 0.85, false])
	p.signs.append([Vector3(34.0, 5.6, -16.0), 0.0, "REACTOR 9 - TURBINE B", 1.4, Color(0.9, 0.8, 0.3)])


## Out in the service voids (where the dead come from): rough rock walls, a few sodium lamps, pipe runs.
static func _voids(p: ZKit.Plan, concrete_dark: Color) -> void:
	for at: Vector3 in [Vector3(0, 4.0, 27.0), Vector3(-30, 4.0, 24.0), Vector3(30, 4.0, 26.0), Vector3(-50, 4.0, -6.0), Vector3(-40, 4.0, -38.0),
			Vector3(0, 4.0, -24.0), Vector3(36, 4.0, -38.0), Vector3(50, 4.0, -12.0), Vector3(50, 4.0, 10.0)]:
		p.lights.append([at, SODIUM, 14.0, 0.35, false])
		p.lit.append([at + Vector3(0, 0.3, 0), Vector3(0.18, 0.18, 0.18), SODIUM, 2.0])


## (1.35.0) The back rooms the tours still showed bare: the substation's transformer, the gangers' tool carts, freight waiting by
## the lift, the signal room's spare cabinet. Against the walls and in the corners: the loops stay open.
static func _polish_135(p: ZKit.Plan) -> void:
	_m(p, "transformer", Vector3(-43.6, 0, -21.6), 90.0)
	p.signs.append([Vector3(-42.4, 1.6, -21.6), 90.0, "DANGER 11 kV", 0.6, Color(0.85, 0.75, 0.2)])
	_m(p, "cabledrum", Vector3(-44.8, 0, -28.4), 0.0)
	_m(p, "toolcart", Vector3(-38.9, 0, 1.0), 90.0, true, 1.3) # the west tunnel
	_m(p, "toolcart", Vector3(-20.0, 0, 16.9), 90.0, true, 1.3) # the south tunnel, by its wall
	_m(p, "sacks", Vector3(44.6, 0, -28.6), 0.0) # freight by the lift
	_m(p, "sacks", Vector3(44.6, 0, -20.4), 90.0)
	_m(p, "toolcart", Vector3(28.4, 0, -4.0), 90.0, true, 1.3)
	_m(p, "elecabinet", Vector3(25.56, 0, 19.0), 90.0) # signal control's relay cabinet, on the east wall
	p.lit.append([Vector3(25.11, 1.9, 19.0), Vector3(0.01, 0.04, 2.4), Color(0.3, 1.0, 0.5), 1.2])
	_work_lamp(p, Vector3(14.2, 0, 9.2))
