extends MapBuilder
## Map 6 (1.33.0): Blackhollow Manor, made for Zombies. A gothic house at night: you start in the Entry Foyer (four boarded
## windows) and buy your way into the Grand Hall, the Library and the Dining Room, out to the Moonlit Courtyard round its
## fountain (the place to lead a train), down to the Servants' Cellar (the breaker that brings the power back), the Flooded
## Crypt (three Soul Lanterns open its vault, where the forge waits) and up the Clockwork Belltower. The dead come over the
## lawns, through the windows. Everything Zombies needs is under "zombies" (HordePlan.kit); the rooms come from ZKit.

const H := 4.4 # m: the rooms' ceilings (5.4 left too much bare wall over the furniture)
const UP := 9.2 # the house's eaves (what the courtyard sees)
const TOWER := 17.0
const WC := Color(0.5, 0.46, 0.42) # the walls' own colour and surface: WallLooks puts each room's paper, brick or stone on them
const WM := "plaster"
const MD := "res://assets/maps/manor/" # the house's own models (Tripo, 1.33.0)
const SIZE := { # each as made: width, height, depth (its front to -z)
	"angel": Vector3(1.33, 2.1, 0.85), "armchair": Vector3(0.87, 1.15, 0.81), "armour": Vector3(0.88, 1.95, 0.86),
	"bell": Vector3(2.13, 2.4, 1.18), "bookcase": Vector3(1.31, 2.7, 0.59), "candelabra": Vector3(0.54, 1.6, 0.52),
	"casks": Vector3(2.2, 0.94, 1.11), "chair": Vector3(0.44, 1.05, 0.45), "chandelier": Vector3(1.45, 1.9, 1.48),
	"clock": Vector3(0.69, 2.25, 0.44), "coffin": Vector3(0.73, 0.86, 2.05), "deadtree": Vector3(6.8, 6.5, 2.95),
	"fence": Vector3(3.0, 2.52, 0.38), "fireplace": Vector3(2.3, 3.77, 0.95), "fountain": Vector3(3.6, 3.52, 3.42),
	"gears": Vector3(1.6, 3.06, 1.26), "gramophone": Vector3(0.4, 0.62, 0.43), "graves": Vector3(2.4, 2.05, 0.44),
	"handbell": Vector3(0.15, 0.22, 0.15), "lantern": Vector3(0.17, 0.45, 0.18), "radio": Vector3(0.5, 0.52, 0.18),
	"sarcophagus": Vector3(2.3, 0.78, 0.83), "table": Vector3(1.29, 1.0, 2.5),
	# (1.33.1 polish) the dark rooms' own things
	"winerack": Vector3(2.52, 2.4, 0.78), "workbench": Vector3(2.2, 1.79, 1.04), "ossuary": Vector3(2.98, 2.3, 1.18),
	# (1.35.0 polish)
	"altar": Vector3(1.25, 1.15, 0.68), "trunks": Vector3(1.68, 1.50, 1.17), "boiler": Vector3(1.86, 2.50, 1.88),
	"candlestand": Vector3(0.75, 2.0, 0.78),
}
const STAND := [Vector3(-0.004, 1.999, -0.003), Vector3(0.032, 1.84, 0.312), Vector3(0.303, 1.831, 0.109), Vector3(-0.201, 1.828, 0.211),
	Vector3(-0.002, 1.828, -0.294), Vector3(-0.307, 1.825, 0.004), Vector3(0.281, 1.82, -0.061)] # the candle stand's seven wicks
const CANDELABRA := [Vector3(0.0, 1.6, -0.005), Vector3(-0.108, 1.444, -0.218), Vector3(0.148, 1.434, -0.192), Vector3(0.221, 1.432, 0.103),
	Vector3(-0.228, 1.428, -0.002), Vector3(-0.09, 1.422, 0.209)] # its candle tips (found from the white of the wax)
const LANTERNS := [Vector3(-7.0, 0, 5.0), Vector3(-17.0, 0, -6.0), Vector3(-6.0, 0, -12.5)] # the Soul Lanterns (the forge's quest)
const CHANDELIER := [Vector3(-0.644, 0.954, -0.012), Vector3(0.47, 0.939, -0.421), Vector3(-0.464, 0.935, 0.472), Vector3(-0.013, 0.935, -0.637),
	Vector3(-0.426, 0.925, -0.494), Vector3(0.54, 0.914, 0.406), Vector3(0.004, 0.895, 0.649), Vector3(0.627, 0.889, 0.037)]


static func def() -> Dictionary:
	var stone := Color(0.33, 0.32, 0.31)
	var stone_dark := Color(0.22, 0.21, 0.21)
	var plaster := Color(0.46, 0.4, 0.33)
	var paper_red := Color(0.32, 0.1, 0.1)
	var paper_green := Color(0.13, 0.2, 0.15)
	var oak := Color(0.24, 0.15, 0.09)
	var oak_light := Color(0.4, 0.27, 0.16)
	var iron := Color(0.07, 0.07, 0.08)
	var brass := Color(0.62, 0.48, 0.22)
	var candle := Color(1.0, 0.66, 0.32)
	var moon := Color(0.55, 0.65, 0.95)
	var p := ZKit.Plan.new()
	ZKit.base_h = H # (1.35.1) walls taller than the rooms keep their height
	var c: Color

	# ---------------------------------------------------------------- the outer walls (the windows the dead come in by)
	ZKit.run(p, "x", 18.0, -10.0, 10.0, H, WC, WM, [], [-5.5, 5.5], -1.0) # Foyer, south (the front doors between)
	ZKit.run(p, "z", -10.0, 14.0, 18.0, H, WC, WM, [], [16.0], 1.0) # Foyer, west
	ZKit.run(p, "z", 10.0, 14.0, 18.0, H, WC, WM, [], [16.0], -1.0) # Foyer, east
	ZKit.run(p, "x", 14.0, -28.0, -10.0, H, WC, WM, [], [-19.0], -1.0) # Library, south
	ZKit.run(p, "z", -28.0, -8.0, 14.0, H, WC, WM, [], [-1.0, 8.0], 1.0) # Library, west
	ZKit.run(p, "x", 14.0, 10.0, 28.0, H, WC, WM, [], [19.0], -1.0) # Dining Room, south
	ZKit.run(p, "z", 28.0, -8.0, 14.0, H, WC, WM, [], [-1.0, 8.0], -1.0) # Dining Room, east
	ZKit.run(p, "z", -28.0, -30.0, -8.0, H, WC, WM, [], [-19.0], 1.0) # Cellar, west
	ZKit.run(p, "x", -30.0, -28.0, -10.0, H, WC, WM, [], [-19.0], 1.0) # Cellar, north
	ZKit.run(p, "x", -30.0, -10.0, 10.0, H, WC, WM, [[0.0, 2.4]], [-8.0, 8.0], 1.0) # Courtyard, north (the Belltower door)
	ZKit.run(p, "x", -30.0, 10.0, 28.0, H, WC, WM, [], [15.0], 1.0) # Crypt, north
	ZKit.run(p, "z", 28.0, -30.0, -8.0, H, WC, WM, [], [-15.0], -1.0) # Crypt, east
	ZKit.run(p, "z", -6.0, -42.0, -30.0, H, WC, WM, [], [-36.0], 1.0) # Belltower, west
	ZKit.run(p, "z", 6.0, -42.0, -30.0, H, WC, WM, [], [-36.0], -1.0) # Belltower, east
	ZKit.run(p, "x", -42.0, -6.0, 6.0, H, WC, WM, [], [0.0], 1.0) # Belltower, north

	# ---------------------------------------------------------------- the inner walls (the paid doors)
	ZKit.run(p, "z", -10.0, -8.0, 14.0, H, WC, WM, [[0.0, 2.2], [11.0, 2.0]]) # Library | Grand Hall, Foyer
	ZKit.run(p, "z", 10.0, -8.0, 14.0, H, WC, WM, [[0.0, 2.2]]) # Grand Hall | Dining Room
	ZKit.run(p, "x", 8.0, -10.0, 10.0, H, WC, WM, [[0.0, 3.0]]) # Foyer | Grand Hall
	ZKit.run(p, "x", -8.0, -28.0, 28.0, H, WC, WM, [[-19.0, 2.0], [0.0, 3.0], [19.0, 2.0]]) # the courtyard side
	ZKit.run(p, "z", -10.0, -30.0, -8.0, H, WC, WM, [[-19.0, 2.4]]) # Cellar | Courtyard
	ZKit.run(p, "z", 10.0, -30.0, -8.0, H, WC, WM, [[-19.0, 2.4]]) # Courtyard | Crypt
	ZKit.run(p, "z", 20.0, -30.0, -22.0, H, WC, WM) # the vault
	ZKit.run(p, "x", -22.0, 20.0, 28.0, H, WC, WM, [[24.0, 2.4]])

	ZKit.door(p, Vector3(0, 0, 8), 3.0, "x", 750, "the Grand Hall")
	ZKit.door(p, Vector3(-10, 0, 11), 2.0, "z", 750, "the Library")
	ZKit.door(p, Vector3(-10, 0, 0), 2.2, "z", 1000, "the Library")
	ZKit.door(p, Vector3(10, 0, 0), 2.2, "z", 1000, "the Dining Room")
	ZKit.door(p, Vector3(0, 0, -8), 3.0, "x", 1000, "the Moonlit Courtyard")
	ZKit.door(p, Vector3(-19, 0, -8), 2.0, "x", 1000, "the Servants' Cellar")
	ZKit.door(p, Vector3(19, 0, -8), 2.0, "x", 1250, "the Flooded Crypt")
	ZKit.door(p, Vector3(-10, 0, -19), 2.4, "z", 750, "the Servants' Cellar")
	ZKit.door(p, Vector3(10, 0, -19), 2.4, "z", 750, "the Flooded Crypt")
	ZKit.door(p, Vector3(0, 0, -30), 2.4, "x", 1250, "the Belltower")
	ZKit.door(p, Vector3(24, 0, -22), 2.4, "x", -1, "the Crypt Vault") # (the Soul Lanterns open it)

	# ---------------------------------------------------------------- floors and ceilings
	var foyer := Rect2(-10, 8, 20, 10)
	var hall := Rect2(-10, -8, 20, 16)
	var library := Rect2(-28, -8, 18, 22)
	var dining := Rect2(10, -8, 18, 22)
	var yard := Rect2(-10, -30, 20, 22)
	var cellar := Rect2(-28, -30, 18, 22)
	var crypt := Rect2(10, -30, 18, 22)
	var tower := Rect2(-6, -42, 12, 12)
	var checker: Array = [[foyer, 1.0, Color(0.33, 0.3, 0.26), Color(0.11, 0.1, 0.09), "block"]] # (old worn marble, not a glossy board)
	ZKit.floor_of(p, hall, Color(0.3, 0.2, 0.13), "wood_floor")
	ZKit.floor_of(p, library, Color(0.27, 0.18, 0.11), "wood_floor")
	ZKit.floor_of(p, dining, Color(0.29, 0.19, 0.12), "wood_floor")
	ZKit.floor_of(p, cellar, Color(0.3, 0.29, 0.27), "block")
	ZKit.floor_of(p, crypt, Color(0.2, 0.21, 0.21), "block")
	ZKit.floor_of(p, tower, Color(0.27, 0.26, 0.25), "block")
	ZKit.floor_of(p, Rect2(-10, -30, 20, 22), Color(0.36, 0.35, 0.33), "block") # the courtyard's flags
	for r: Rect2 in [foyer, hall]:
		ZKit.ceiling(p, r, H, Color(0.34, 0.3, 0.26), "ceiling", 4.0, oak)
	for r: Rect2 in [library, dining]:
		ZKit.ceiling(p, r, H, Color(0.3, 0.26, 0.22), "ceiling", 3.0, oak)
	for r: Rect2 in [cellar, crypt]:
		ZKit.ceiling(p, r, H, Color(0.24, 0.23, 0.22), "block", 3.6, Color(0.2, 0.15, 0.1))
	p.solids.append([Vector3(0, TOWER + 0.2, -36), Vector3(12.4, 0.4, 12.4), stone_dark, "block"]) # the tower's roof inside

	# ---------------------------------------------------------------- what the courtyard and the lawns see: a house two floors high
	for f: Array in [["x", -8.0, -10.0, 10.0, -1.0], ["z", -10.0, -30.0, -8.0, 1.0], ["z", 10.0, -30.0, -8.0, -1.0]]:
		var a: float = f[2]
		var b: float = f[3]
		var mid := (a + b) * 0.5
		if f[0] == "x":
			p.solids.append([Vector3(mid, (H + UP) * 0.5, f[1]), Vector3(b - a + 0.6, UP - H, 0.4), WC, WM])
		else:
			p.solids.append([Vector3(f[1], (H + UP) * 0.5, mid), Vector3(0.4, UP - H, b - a + 0.6), WC, WM])
		var n := int((b - a) / 4.0)
		for i in n:
			var at := a + (b - a) * (i + 0.5) / n
			var out: float = f[4]
			var lit := (i * 7 + int(a)) % 3 != 0
			var pane := Color(0.95, 0.62, 0.3) if lit else Color(0.05, 0.06, 0.09)
			if f[0] == "x":
				p.panels.append([Vector3(at, 7.0, f[1] + out * 0.23), Vector3(1.4, 2.1, 0.06), oak, "wood"])
				p.lit.append([Vector3(at, 7.0, f[1] + out * 0.27), Vector3(1.1, 1.8, 0.02), pane, 0.7 if lit else 0.05])
				p.panels.append([Vector3(at, 7.0, f[1] + out * 0.29), Vector3(0.06, 1.8, 0.02), oak, "wood"])
			else:
				p.panels.append([Vector3(f[1] + out * 0.23, 7.0, at), Vector3(0.06, 2.1, 1.4), oak, "wood"])
				p.lit.append([Vector3(f[1] + out * 0.27, 7.0, at), Vector3(0.02, 1.8, 1.1), pane, 0.7 if lit else 0.05])
				p.panels.append([Vector3(f[1] + out * 0.29, 7.0, at), Vector3(0.02, 1.8, 0.06), oak, "wood"])
	# the outer shell: the walls go on up to the eaves all round
	for e: Array in [[Vector3(0, 0, 18), 20.0, "x"], [Vector3(-19, 0, 14), 18.0, "x"], [Vector3(19, 0, 14), 18.0, "x"], [Vector3(-28, 0, 3), 22.0, "z"],
			[Vector3(28, 0, 3), 22.0, "z"], [Vector3(-28, 0, -19), 22.0, "z"], [Vector3(28, 0, -19), 22.0, "z"], [Vector3(-19, 0, -30), 18.0, "x"],
			[Vector3(19, 0, -30), 18.0, "x"], [Vector3(-10, 0, 16), 4.0, "z"], [Vector3(10, 0, 16), 4.0, "z"]]:
		var at: Vector3 = e[0]
		var len: float = e[1]
		var s := Vector3(len + 0.3, UP - H, 0.3) if e[2] == "x" else Vector3(0.3, UP - H, len + 0.3)
		p.solids.append([Vector3(at.x, (H + UP) * 0.5, at.z), s, WC, WM])
	# roofs: slate slopes over each wing, a parapet over the courtyard
	for r: Array in [[Vector3(0, UP + 1.6, 13), Vector3(21, 0.3, 12), Vector3(-28, 0, 0)], [Vector3(-19, UP + 1.9, 3), Vector3(19, 0.3, 24), Vector3(0, 0, 22)],
			[Vector3(19, UP + 1.9, 3), Vector3(19, 0.3, 24), Vector3(0, 0, -22)], [Vector3(-19, UP + 1.9, -19), Vector3(19, 0.3, 23), Vector3(0, 0, 22)],
			[Vector3(19, UP + 1.9, -19), Vector3(19, 0.3, 23), Vector3(0, 0, -22)], [Vector3(0, UP + 1.0, 0), Vector3(21, 0.3, 17), Vector3(0, 0, 0)]]:
		p.ramps.append({"pos": r[0], "size": r[1], "rot": r[2], "color": Color(0.16, 0.17, 0.2), "mat": "boards"})
	# the belltower goes up and up, the belfry open on four sides
	for s: Array in [[Vector3(0, 0, -30), "x"], [Vector3(0, 0, -42), "x"], [Vector3(-6, 0, -36), "z"], [Vector3(6, 0, -36), "z"]]:
		var at: Vector3 = s[0]
		var lower := Vector3(12.3, 13.0 - H, 0.3) if s[1] == "x" else Vector3(0.3, 13.0 - H, 12.3)
		p.solids.append([Vector3(at.x, (H + 13.0) * 0.5, at.z), lower, WC, WM])
		for k: float in [-1.0, 1.0]: # the belfry's corner piers
			var pier := Vector3(at.x + k * 5.2, 15.0, at.z) if s[1] == "x" else Vector3(at.x, 15.0, at.z + k * 5.2)
			p.solids.append([pier, Vector3(1.9, 4.0, 0.3) if s[1] == "x" else Vector3(0.3, 4.0, 1.9), stone, "block"])
		p.solids.append([Vector3(at.x, TOWER - 0.15, at.z), Vector3(12.3, 0.3, 0.3) if s[1] == "x" else Vector3(0.3, 0.3, 12.3), stone_dark, "block"])
		# the clock face on each side, high up
		var face := Vector3(at.x, 10.6, at.z) + (Vector3(0, 0, -0.2 if at.z < -36 else 0.2) if s[1] == "x" else Vector3(-0.2 if at.x < 0 else 0.2, 0, 0))
		p.lit.append([face, Vector3(2.4, 2.4, 0.05) if s[1] == "x" else Vector3(0.05, 2.4, 2.4), Color(0.95, 0.86, 0.6), 0.9])
	p.ramps.append({"pos": Vector3(0, TOWER + 2.4, -36), "size": Vector3(9.0, 0.3, 13.4), "rot": Vector3(0, 0, 35), "color": Color(0.14, 0.15, 0.18), "mat": "boards"})
	p.ramps.append({"pos": Vector3(0, TOWER + 2.4, -36), "size": Vector3(9.0, 0.3, 13.4), "rot": Vector3(0, 0, -35), "color": Color(0.14, 0.15, 0.18), "mat": "boards"})

	# ---------------------------------------------------------------- inside, room by room
	_foyer(p, oak, oak_light, brass, candle, paper_red)
	_hall(p, oak, oak_light, brass, candle, paper_red, stone)
	_library(p, oak, oak_light, brass, candle, paper_green)
	_dining(p, oak, oak_light, brass, candle, paper_red)
	_yard(p, stone, stone_dark, iron, moon, candle)
	_cellar(p, oak, stone_dark, iron)
	_crypt(p, stone, stone_dark, iron, moon)
	_tower(p, oak, iron, brass, stone_dark)
	_grounds(p, stone, stone_dark, iron, moon)
	_polish_135(p, oak)

	for at: Vector3 in LANTERNS: # the Soul Lanterns' stone pedestals (HordeQuest puts a lantern on each)
		p.blocks.append({"r": Vector4(at.x, at.z, 0.66, 0.66), "h": 0.16, "color": stone_dark, "mat": "block"})
		p.blocks.append({"r": Vector4(at.x, at.z, 0.46, 0.46), "h": 0.92, "color": stone, "mat": "block"})
		p.solids.append([at + Vector3(0, 0.96, 0), Vector3(0.6, 0.08, 0.6), stone_dark, "block"]) # (its cap, wider)

	c = Color(0.05, 0.06, 0.1)
	var kit := {
		"key": "manor", "models": MD, "wonder": Arsenal.COIL,
		"start": Vector3(0, 0, 16.0), # (on the open floor before the front doors: at 13 people stood on the stairs)
		"windows": p.windows,
		"doors": p.doors,
		"things": [
			[Arsenal.MPISTOL, "Entry Foyer", Vector3(-6.0, 1.45, 8.23), PI],
			[Arsenal.DOUBLE, "Entry Foyer", Vector3(6.0, 1.45, 8.23), PI],
			[Arsenal.CARBINE, "Grand Hall", Vector3(9.77, 1.45, -5.0), PI * 0.5],
			[Arsenal.MARKSMAN, "Library", Vector3(-14.0, 1.45, 13.79), 0.0],
			[Arsenal.PDW, "Dining Room", Vector3(14.0, 1.45, -7.77), PI],
			[Arsenal.BULLPUP, "Moonlit Courtyard", Vector3(-9.77, 1.45, -12.0), -PI * 0.5],
			[Arsenal.SHOTGUN, "Servants' Cellar", Vector3(-27.77, 1.45, -25.4), -PI * 0.5],
			[Arsenal.AK, "Flooded Crypt", Vector3(10.23, 1.45, -12.0), -PI * 0.5],
			[Arsenal.BATTLE, "Clockwork Belltower", Vector3(-3.5, 1.45, -30.21), 0.0],
			[HordePlan.CRATE, "Grand Hall", Vector3(6.5, 0, -7.4), PI],
			[HordePlan.BENCH, "Crypt Vault", Vector3(24.0, 0, -29.4), PI],
			[HordePlan.DRINK + Perks.TOUGH, "Grand Hall", Vector3(-9.33, 0, -5.0), -PI * 0.5],
			[HordePlan.DRINK + Perks.QUICK, "Library", Vector3(-27.35, 0, 3.5), -PI * 0.5],
			[HordePlan.DRINK + Perks.LEGS, "Moonlit Courtyard", Vector3(9.33, 0, -12.0), PI * 0.5],
			[HordePlan.DRINK + Perks.FRIEND, "Dining Room", Vector3(24.0, 0, 13.35), 0.0],
			[HordePlan.DRINK + Perks.DOUBLE, "Servants' Cellar", Vector3(-27.35, 0, -13.0), -PI * 0.5],
			[HordePlan.DRINK + Perks.BOOM, "Flooded Crypt", Vector3(24.0, 0, -8.67), 0.0],
			[HordePlan.DRINK + Perks.TONIC, "Clockwork Belltower", Vector3(-5.35, 0, -32.5), -PI * 0.5],
			[HordePlan.DRINK + Perks.STATIC, "Dining Room", Vector3(27.35, 0, 3.5), PI * 0.5],
		],
		# the other places the crate goes to after it flies off
		"crates": [[Vector3(6.5, 0, -7.4), PI], [Vector3(-24.0, 0, 13.4), 0.0], [Vector3(-27.4, 0, -24.0), -PI * 0.5], [Vector3(-4.0, 0, -29.4), PI]],
		"power": {"at": Vector3(-10.27, 1.35, -26.0), "yaw": PI * 0.5, "room": "Servants' Cellar"},
		"forge_quest": {"kind": "lanterns", "door": 10, "kills": 12, "reach": 7.0, "hint": "kill the dead near the three Soul Lanterns to light them",
			"at": LANTERNS,
			"names": ["Grand Hall", "Library", "Moonlit Courtyard"]},
		"build": {"kind": "shield", "name": "Lantern Riot Shield", "at": Vector3(-14.0, 0, 6.6), "yaw": 0.0,
			"parts": [[Vector3(-22.5, 0.88, -26.6), "a lantern"], [Vector3(-2.9, 0.03, -21.4), "a door's iron plate"], [Vector3(13.4, 0.95, 13.55), "a strap of leather"]]},
		"traps": [
			{"kind": "chandelier", "name": "Chandelier Drop", "price": 1000, "lever": Vector3(9.85, 1.3, 3.5), "lever_yaw": PI * 0.5,
				"zone": Rect2(-3.4, -3.4, 6.8, 6.8), "y": 0.0, "lasts": 1.2, "rest": 45.0},
			{"kind": "shock", "name": "Shock Gate", "price": 1000, "lever": Vector3(-9.85, 1.3, -22.4), "lever_yaw": -PI * 0.5,
				"zone": Rect2(-11.6, -20.4, 3.2, 2.8), "y": 0.0, "lasts": 25.0, "rest": 40.0},
		],
		"logs": [
			[Vector3(-7.3, 0.9, 17.57), "radio_manor_1"], [Vector3(-26.0, 0.76, -21.8), "radio_manor_2"],
			[Vector3(26.2, 1.05, -12.5), "radio_manor_3"], [Vector3(4.4, 0.76, -40.8), "radio_manor_4"],
		],
		"songs": {"kind": "gramophone", "sound": "song_manor", "at": [[Vector3(-26.5, 0.95, -6.6), PI * 0.25], [Vector3(26.6, 0.95, -6.4), -PI * 0.25],
			[Vector3(-4.6, 0.0, -40.6), 0.0]]},
		"quest": {"kind": "bells", "name": "The Belltower Ritual", "at": [Vector3(-22.6, 0.76, 9.6), Vector3(-12.0, 0.76, -27.6), Vector3(26.9, 1.05, -9.4)],
			"heart": Vector3(0, 0, -36.0), "hold": 60.0},
		"exfil": Vector3(0, 0, 16.2),
		"zombies": [ZombieBody.K.BUTLER, ZombieBody.K.DIGGER, ZombieBody.K.MOURNER],
		"special": ZombieBody.K.CRAWLER,
		"special_name": "Crypt Crawler Frenzy",
		"boss": ZombieBody.K.GRAVEKEEPER,
		"boss_name": "the Gravekeeper",
		"special_light": Color(0.55, 0.9, 0.55),
		"intro": ["BLACKHOLLOW MANOR", "Hollow Fen, 1931", "The last night of the Blackhollow line"],
		# the end of a game: the camera glides over these behind the results ([from, to, look at])
		"fly": [
			[Vector3(0, 2.3, 17.2), Vector3(0, 2.7, 11.5), Vector3(0, 1.4, -2.0)],
			[Vector3(-8.6, 3.2, 6.6), Vector3(-3.0, 3.4, 6.6), Vector3(4.0, 0.6, -4.0)],
			[Vector3(-8.0, 10.0, -9.0), Vector3(8.0, 10.5, -9.0), Vector3(0, 0, -22.0)],
			[Vector3(-12.0, 2.7, 12.6), Vector3(-12.0, 2.9, 5.0), Vector3(-24.0, 1.0, -2.0)],
			[Vector3(-5.0, 3.0, -12.0), Vector3(5.0, 3.6, -14.0), Vector3(0, 11.0, -30.0)],
		],
	}

	ZKit.base_h = 0.0
	return {
		"name": "Blackhollow Manor",
		"desc": "Zombies: a gothic manor at night, its lawns full of the dead. Board the windows, bring the power back, open the crypt.",
		"modes": [PH.Mode.ZOMBIES],
		"night": true,
		"outside_name": "the grounds",
		"half": 48.0, "seed": 20261216, "wall_h": H, "boundary_h": 3.2,
		"boundary_style": {"type": "railing", "solid": 0.7, "top": 2.6, "color": Color(0.06, 0.06, 0.07)},
		"floor_color": Color(0.13, 0.17, 0.1), "wall_color": WC,
		"floor_mat": "grass", "wall_mat": WM,
		"wainscot_color": Color(0.2, 0.13, 0.08), "trim_color": oak, "trim_mat": "wood",
		"sky_top": c, "sky_horizon": Color(0.12, 0.14, 0.2),
		"sun_rot": Vector3(-38, 140, 0), "sun_color": moon,
		"prop_spawn": Vector3(0, 1, 13), "hunter_spawn": Vector3(0, 1, -2),
		"spawn_pairs": [[Vector3(0, 1, 13), Vector3(0, 1, -19)]],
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
			[foyer, "Entry Foyer", -1.0, H], [hall, "Grand Hall", -1.0, H], [library, "Library", -1.0, H], [dining, "Dining Room", -1.0, H],
			[yard, "Moonlit Courtyard", -1.0, 30.0], [cellar, "Servants' Cellar", -1.0, H], [Rect2(10, -22, 18, 14), "Flooded Crypt", -1.0, H],
			[Rect2(10, -30, 10, 8), "Flooded Crypt", -1.0, H], [Rect2(20, -30, 8, 8), "Crypt Vault", -1.0, H], [tower, "Clockwork Belltower", -1.0, TOWER],
		],
		"zombies": kit,
	}


# ---------------------------------------------------------------------------------------------------------------- rooms

## (1.33.0) One of the house's models (SIZE names it); returns the room it takes up.
static func _m(p: ZKit.Plan, name: String, at: Vector3, yaw: float, solid := true, scale := 1.0, label := "", flames: Array = []) -> Vector3:
	return ZKit.thing(p, MD + name + ".glb", at, yaw, SIZE[name], solid, scale, label, flames)


## A wrought-iron chandelier from the ceiling over `at`, its candles burning and its light.
static func _chandelier(p: ZKit.Plan, at: Vector3, scale: float, candle: Color, reach: float, energy: float, label := "") -> void:
	var y := H - (SIZE["chandelier"] as Vector3).y * scale
	_m(p, "chandelier", Vector3(at.x, y, at.z), 0.0, false, scale, label, CHANDELIER)
	p.lights.append([Vector3(at.x, y + 0.92 * scale, at.z), candle, reach, energy, false])


## A long-case clock against a wall (its box stops under 2.1 m: a thin tall box reads as a wall's end to the map checker).
static func _clock(p: ZKit.Plan, at: Vector3, yaw: float) -> void:
	var s := _m(p, "clock", at, yaw, false)
	p.barriers.append([at + Vector3(0, 1.0, 0), Vector3(s.x, 2.0, s.z)])


## A standing candelabra, its candles lit.
static func _candelabra(p: ZKit.Plan, at: Vector3, yaw: float, candle: Color, reach := 5.0, energy := 0.5) -> void:
	_m(p, "candelabra", at, yaw, true, 1.0, "", CANDELABRA)
	p.lights.append([at + Vector3(0, 1.8, 0), candle, reach, energy, false])


## (1.33.1) A tall wrought-iron candle stand, its seven candles lit, and their light.
static func _stand(p: ZKit.Plan, at: Vector3, candle: Color, reach := 7.0, energy := 0.85) -> void:
	_m(p, "candlestand", at, 0.0, true, 1.0, "", STAND)
	p.lights.append([at + Vector3(0, 2.2, 0), candle, reach, energy, false])


## A brass sconce on a wall face (`n` points into the room), a candle burning in it.
static func _sconce(p: ZKit.Plan, at: Vector3, n: Vector3, candle: Color, reach := 5.0, energy := 0.5) -> void:
	var flat := func(w: float, h: float, d: float) -> Vector3:
		return Vector3(d, h, w) if absf(n.x) > 0.5 else Vector3(w, h, d)
	var brass := Color(0.55, 0.42, 0.2)
	p.panels.append([at + n * 0.025, flat.call(0.14, 0.3, 0.05), brass, "metal"])
	p.panels.append([at + n * 0.1 + Vector3(0, -0.06, 0), flat.call(0.05, 0.05, 0.14), brass, "metal"])
	p.panels.append([at + n * 0.17 + Vector3(0, -0.02, 0), flat.call(0.11, 0.03, 0.11), brass, "metal"])
	p.lit.append([at + n * 0.17 + Vector3(0, 0.08, 0), Vector3(0.035, 0.15, 0.035), Color(0.92, 0.88, 0.78), 0.15])
	p.lit.append([at + n * 0.17 + Vector3(0, 0.185, 0), Vector3(0.022, 0.05, 0.022), candle, 2.6])
	p.lights.append([at + n * 0.35 + Vector3(0, 0.2, 0), candle, reach, energy, false])


## Tall bookcases side by side along a wall face from `a` to `b` (the model, scaled to `h` when lower).
static func _bookcase(p: ZKit.Plan, axis: String, face: float, out: float, a: float, b: float, h: float, _oak: Color, _seed: int) -> void:
	var s: Vector3 = SIZE["bookcase"]
	var k := minf(1.0, h / s.y)
	var n := maxi(1, int((b - a) / (s.x * k) + 0.15))
	var step := (b - a) / n
	k = minf(k, step / s.x)
	var deep := s.z * k
	var yaw := (180.0 if out > 0.0 else 0.0) if axis == "x" else (-90.0 if out > 0.0 else 90.0)
	var at := face + out * deep * 0.5
	for i in n:
		var along := a + step * (i + 0.5)
		_m(p, "bookcase", Vector3(along, 0, at) if axis == "x" else Vector3(at, 0, along), yaw, false, k)
	var mid := (a + b) * 0.5
	var solid := maxf(deep, 0.68) # (as deep as the old shelves: thinner, the map checker reads a gap between two as a doorway)
	var sat := face + out * solid * 0.5
	p.barriers.append([Vector3(mid, s.y * k * 0.5, sat) if axis == "x" else Vector3(sat, s.y * k * 0.5, mid),
		Vector3(b - a, s.y * k, solid) if axis == "x" else Vector3(solid, s.y * k, b - a)])


## Chairs along both long sides of a table `span` long and `wide` across, facing it.
static func _chairs(p: ZKit.Plan, cen: Vector2, along_x: bool, span: float, wide: float) -> void:
	var m := maxi(1, int(span / 0.95))
	for i in m:
		var o := -span * 0.5 + span * (i + 0.5) / m
		for s: float in [-1.0, 1.0]:
			var off := s * (wide * 0.5 + 0.3)
			var at := Vector3(cen.x + o, 0, cen.y + off) if along_x else Vector3(cen.x + off, 0, cen.y + o)
			var yaw := (0.0 if s > 0.0 else 180.0) if along_x else (90.0 if s > 0.0 else -90.0)
			_m(p, "chair", at, yaw)


## A long dining table (the model, end to end to fill `r`) with its chairs.
static func _table(p: ZKit.Plan, r: Rect2, _oak: Color, chairs: bool) -> void:
	var cen := r.get_center()
	var along_x := r.size.x > r.size.y
	var t: Vector3 = SIZE["table"]
	var n := maxi(1, roundi(maxf(r.size.x, r.size.y) / t.z))
	var span := t.z * n
	for i in n:
		var o := -span * 0.5 + t.z * (i + 0.5)
		_m(p, "table", Vector3(cen.x + o, 0, cen.y) if along_x else Vector3(cen.x, 0, cen.y + o), 90.0 if along_x else 0.0, false)
	p.barriers.append([Vector3(cen.x, 0.38, cen.y), Vector3(span, 0.76, t.x) if along_x else Vector3(t.x, 0.76, span)])
	if chairs:
		_chairs(p, cen, along_x, span, t.x)


## A plain writing table: its top, apron and turned legs.
static func _desk(p: ZKit.Plan, r: Rect2, oak: Color, chairs: bool) -> void:
	var cen := r.get_center()
	var top := 0.76
	p.panels.append([Vector3(cen.x, top - 0.03, cen.y), Vector3(r.size.x, 0.06, r.size.y), oak, "wood"])
	p.panels.append([Vector3(cen.x, top - 0.13, cen.y), Vector3(r.size.x - 0.16, 0.14, r.size.y - 0.16), oak.darkened(0.25), "wood"])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			p.panels.append([Vector3(cen.x + sx * (r.size.x * 0.5 - 0.11), (top - 0.06) * 0.5, cen.y + sz * (r.size.y * 0.5 - 0.11)),
				Vector3(0.08, top - 0.06, 0.08), oak.darkened(0.15), "wood"])
	p.barriers.append([Vector3(cen.x, top * 0.5, cen.y), Vector3(r.size.x, top, r.size.y)])
	if chairs:
		_chairs(p, cen, r.size.x > r.size.y, maxf(r.size.x, r.size.y), minf(r.size.x, r.size.y))


## A cabinet at a wall (sideboard, the gramophone's stand): its body on a plinth, a top that overhangs, panelled doors, brass pulls.
static func _cabinet(p: ZKit.Plan, at: Vector3, w: float, d: float, h: float, oak: Color, n: Vector3) -> void:
	var across := absf(n.x) > 0.5
	var sz := func(a: float, hh: float, b: float) -> Vector3:
		return Vector3(b, hh, a) if across else Vector3(a, hh, b)
	p.blocks.append({"r": Vector4(at.x, at.z, d if across else w, w if across else d), "h": h - 0.04, "color": oak, "mat": "wood"})
	p.panels.append([at + Vector3(0, h - 0.02, 0), sz.call(w + 0.06, 0.04, d + 0.05), oak.lightened(0.06), "wood"])
	p.panels.append([at + Vector3(0, 0.05, 0) + n * 0.01, sz.call(w + 0.02, 0.1, d + 0.02), oak.darkened(0.35), "wood"])
	var doors := maxi(1, int(w / 0.55))
	for i in doors:
		var o := -w * 0.5 + w * (i + 0.5) / doors
		var side := Vector3(o, 0, 0) if not across else Vector3(0, 0, o)
		var front := at + side + n * (d * 0.5 + 0.012)
		p.panels.append([front + Vector3(0, (h - 0.1) * 0.5 + 0.1, 0), sz.call(w / doors - 0.08, h - 0.3, 0.02), oak.darkened(0.12), "wood"])
		p.panels.append([front + n * 0.015 + Vector3(0, h * 0.62, 0) + side.normalized() * -0.08 * signf(o), sz.call(0.03, 0.1, 0.03), Color(0.62, 0.48, 0.22), "metal"])


## Candles that burn on something: a warm small lamp and the flames.
static func _candles(p: ZKit.Plan, at: Vector3, candle: Color, n := 3, reach := 5.5, energy := 0.9) -> void:
	for i in n:
		var o := Vector3((i - (n - 1) * 0.5) * 0.11, 0, 0)
		p.lit.append([at + o + Vector3(0, 0.12, 0), Vector3(0.035, 0.2, 0.035), Color(0.92, 0.88, 0.78), 0.15])
		p.lit.append([at + o + Vector3(0, 0.25, 0), Vector3(0.022, 0.05, 0.022), candle, 2.6])
	p.lights.append([at + Vector3(0, 0.45, 0), candle, reach, energy, false])


## A portrait in a gilt frame (MapArt draws the picture).
static func _portrait(p: ZKit.Plan, at: Vector3, facing: Vector3, w: float, h: float) -> void:
	var gilt := Color(0.62, 0.47, 0.2)
	var flat := func(ww: float, hh: float, d: float) -> Vector3:
		return Vector3(d, hh, ww) if absf(facing.x) > 0.5 else Vector3(ww, hh, d)
	p.panels.append([at + facing * 0.02, flat.call(w + 0.26, h + 0.26, 0.08), gilt, "metal"])
	p.panels.append([at + facing * 0.035, flat.call(w + 0.1, h + 0.1, 0.09), gilt.darkened(0.25), "metal"])
	p.panels.append([at + facing * 0.04, flat.call(w + 0.02, h + 0.02, 0.1), Color(0.08, 0.05, 0.03), "wood"])
	p.arts.append([at + facing * 0.092, facing, w, h])
	# a brass picture light over it
	p.panels.append([at + facing * 0.12 + Vector3(0, h * 0.5 + 0.22, 0), flat.call(w * 0.55, 0.06, 0.1), gilt.darkened(0.1), "metal"])
	p.lit.append([at + facing * 0.15 + Vector3(0, h * 0.5 + 0.18, 0), flat.call(w * 0.5, 0.02, 0.04), Color(1.0, 0.82, 0.55), 1.6])
	p.lights.append([at + facing * 0.7 + Vector3(0, h * 0.5 - 0.1, 0), Color(1.0, 0.78, 0.5), 3.2, 0.55, false])


## Burial niches in three tiers along a wall face, from `a` to `b`: a stone frame, the dark hollow, now and then bones or a candle.
static func _niches(p: ZKit.Plan, axis: String, face: float, out: float, a: float, b: float, stone: Color, _moon: Color) -> void:
	var n := maxi(1, int((b - a) / 1.15))
	var step := (b - a) / n
	var k := int(absf(face * 7.0 + a * 3.0))
	for i in n:
		var along := a + step * (i + 0.5)
		for y: float in [0.62, 1.42, 2.22]:
			k += 1
			var at := Vector3(along, y, face) if axis == "x" else Vector3(face, y, along)
			var o := Vector3(0, 0, out) if axis == "x" else Vector3(out, 0, 0)
			var flat := func(w: float, h: float, d: float) -> Vector3:
				return Vector3(w, h, d) if axis == "x" else Vector3(d, h, w)
			p.panels.append([at + o * 0.03, flat.call(step - 0.2, 0.66, 0.06), stone.lightened(0.06), "block"])
			p.panels.append([at + o * 0.065, flat.call(step - 0.42, 0.46, 0.02), Color(0.025, 0.025, 0.03), "block"])
			if k % 5 == 0:
				p.panels.append([at + o * 0.1 + Vector3(0, -0.17, 0), flat.call(step - 0.6, 0.1, 0.05), Color(0.62, 0.58, 0.5), "block"])
			elif k % 7 == 0:
				p.lit.append([at + o * 0.1 + Vector3(0, -0.13, 0), Vector3(0.04, 0.16, 0.04), Color(0.92, 0.88, 0.78), 0.15])
				p.lit.append([at + o * 0.1 + Vector3(0, -0.02, 0), Vector3(0.022, 0.05, 0.022), Color(1.0, 0.66, 0.32), 2.6])


## A lantern on an iron post, lit.
static func _post_lamp(p: ZKit.Plan, at: Vector3, iron: Color, candle: Color, tall := 2.8, reach := 7.0, energy := 0.65) -> void:
	p.panels.append([at + Vector3(0, tall * 0.5, 0), Vector3(0.1, tall, 0.1), iron, "metal"])
	p.panels.append([at + Vector3(0, tall - 0.02, 0), Vector3(0.2, 0.04, 0.2), iron, "metal"])
	_m(p, "lantern", at + Vector3(0, tall, 0), 0.0, false, 1.4)
	p.lit.append([at + Vector3(0, tall + 0.3, 0), Vector3(0.1, 0.16, 0.1), candle, 2.2])
	p.lights.append([at + Vector3(0, tall + 0.45, 0), candle, reach, energy, false])


static func _foyer(p: ZKit.Plan, oak: Color, oak_light: Color, brass: Color, candle: Color, _paper: Color) -> void:
	# the front doors (shut until the way out is called), their frame and fanlight
	p.panels.append([Vector3(0, 1.45, 17.84), Vector3(2.4, 2.9, 0.1), oak.darkened(0.2), "wood"])
	for s: float in [-1.0, 1.0]:
		p.panels.append([Vector3(s * 0.6, 1.45, 17.78), Vector3(1.08, 2.7, 0.04), oak, "wood"])
		p.panels.append([Vector3(s * 0.12, 1.3, 17.74), Vector3(0.05, 0.3, 0.05), brass, "metal"])
		p.panels.append([Vector3(s * 1.45, 1.75, 17.82), Vector3(0.3, 3.5, 0.16), oak.darkened(0.1), "wood"])
		_candelabra(p, Vector3(s * 2.5, 0, 17.42), 0.0, candle, 5.0, 0.45)
	p.panels.append([Vector3(0, 3.25, 17.8), Vector3(3.2, 0.3, 0.2), oak.darkened(0.1), "wood"])
	p.lit.append([Vector3(0, 3.75, 17.84), Vector3(2.2, 0.7, 0.03), Color(0.35, 0.42, 0.65), 0.4])
	# the grand stair up to a landing the rubble has closed: a loop round its foot
	for i in 7:
		p.blocks.append({"r": Vector4(0, 13.9 - i * 0.34, 3.6, 0.34), "h": 0.18 * (i + 1), "color": oak.darkened(0.05), "mat": "wood"})
		p.panels.append([Vector3(0, 0.18 * (i + 1) + 0.005, 13.9 - i * 0.34), Vector3(2.6, 0.01, 0.3), Color(0.38, 0.06, 0.07), "carpet"])
	p.blocks.append({"r": Vector4(0, 10.9, 3.6, 1.0), "h": 1.36, "color": oak.darkened(0.05), "mat": "wood"})
	p.blocks.append({"r": Vector4(0, 10.45, 4.4, 0.4), "h": 3.2, "color": Color(0.3, 0.28, 0.26), "mat": "block"}) # fallen masonry closes it
	for s: float in [-1.0, 1.0]:
		p.railings.append([Vector3(s * 1.85, 0.2, 14.05), Vector3(s * 1.85, 1.42, 11.6), oak_light])
		p.blocks.append({"r": Vector4(s * 1.85, 14.15, 0.26, 0.26), "h": 1.25, "color": oak_light, "mat": "wood"})
		p.lit.append([Vector3(s * 1.85, 1.4, 14.15), Vector3(0.08, 0.12, 0.08), candle, 2.4])
	# a rug, the hall table with the radio, the long-case clock, the suits of armour by the hall doors, portraits, the chandelier
	p.marks.append([Rect2(-3.2, 15.0, 6.4, 2.4), Color(0.3, 0.07, 0.07), 0.026, "carpet"])
	_cabinet(p, Vector3(-7.6, 0, 17.57), 1.6, 0.55, 0.9, oak, Vector3(0, 0, -1))
	_candles(p, Vector3(-8.15, 0.9, 17.57), candle, 2, 5.0, 0.6)
	_clock(p, Vector3(7.8, 0, 17.62), 0.0)
	for s: float in [-1.0, 1.0]:
		_m(p, "armour", Vector3(s * 2.4, 0, 8.58), 180.0)
	_portrait(p, Vector3(-4.5, 2.7, 8.17), Vector3(0, 0, 1), 1.3, 1.7)
	_portrait(p, Vector3(4.5, 2.7, 8.17), Vector3(0, 0, 1), 1.3, 1.7)
	_chandelier(p, Vector3(0, 0, 12.6), 1.0, candle, 11.0, 2.0)
	for s: float in [-1.0, 1.0]:
		_sconce(p, Vector3(s * 9.85, 2.3, 12.0), Vector3(-s, 0, 0), candle, 5.0, 0.55)
	ZKit.pilasters(p, "x", 8.15, 1.0, -9.6, 9.6, 3.2, H, Color(0.3, 0.29, 0.28))
	p.signs.append([Vector3(0, 3.6, 8.2), 0.0, "BLACKHOLLOW", 2.6, Color(0.1, 0.07, 0.05)])
	p.panels.append([Vector3(0, H - 0.25, 13.0), Vector3(19.8, 0.3, 0.2), oak, "wood"])


static func _hall(p: ZKit.Plan, oak: Color, _oak_light: Color, _brass: Color, candle: Color, _paper: Color, stone: Color) -> void:
	# the great stone fireplace on the courtyard wall, its fire, the candelabras either side
	_m(p, "fireplace", Vector3(-5.0, 0, -7.37), 180.0)
	p.lit.append([Vector3(-5.0, 0.12, -7.25), Vector3(0.8, 0.06, 0.3), Color(1.0, 0.36, 0.08), 3.2])
	p.lights.append([Vector3(-5.0, 0.8, -6.3), Color(1.0, 0.5, 0.2), 7.5, 1.2, false])
	for x: float in [-6.75, -3.25]:
		_candelabra(p, Vector3(x, 0, -7.55), 0.0, candle, 4.5, 0.4)
	# the great chandelier over the middle (it drops on the dead: the trap)
	_chandelier(p, Vector3(0, 0, 0), 1.12, candle, 14.0, 2.8, "TrapChandelier")
	p.marks.append([Rect2(-4.5, -4.0, 9.0, 8.0), Color(0.28, 0.05, 0.06), 0.026, "carpet"])
	p.marks.append([Rect2(-4.2, -3.7, 8.4, 7.4), Color(0.45, 0.32, 0.12), 0.027, "carpet"])
	p.marks.append([Rect2(-3.9, -3.4, 7.8, 6.8), Color(0.3, 0.06, 0.07), 0.028, "carpet"])
	# columns down both sides
	for x: float in [-6.6, 6.6]:
		for z: float in [-4.5, 0.0, 4.5]:
			if absf(z) < 0.1 and x < 0.0:
				continue
			p.blocks.append({"r": Vector4(x, z, 0.62, 0.62), "h": H, "color": stone.lightened(0.08), "mat": "block"})
	# wing chairs by the fire, the sideboard, the clock, portraits of the Blackhollows, suits of armour by the courtyard doors
	_m(p, "armchair", Vector3(-3.3, 0, -5.6), 43.0)
	_m(p, "armchair", Vector3(-6.9, 0, -5.6), -46.0)
	_cabinet(p, Vector3(6.4, 0, 7.55), 2.8, 0.6, 0.92, oak, Vector3(0, 0, -1))
	_candles(p, Vector3(6.4, 0.92, 7.55), candle, 3, 6.0, 0.7)
	_clock(p, Vector3(9.63, 0, 6.6), 90.0)
	for z: float in [-5.0, 5.0]:
		_portrait(p, Vector3(9.83, 2.8, z if z < 0 else 4.0), Vector3(-1, 0, 0), 1.4, 1.9)
	_portrait(p, Vector3(-9.83, 2.9, 5.0), Vector3(1, 0, 0), 1.6, 2.1)
	for s: float in [-1.0, 1.0]:
		_m(p, "armour", Vector3(s * 2.4, 0, -7.42), 180.0)
		_sconce(p, Vector3(s * 9.85, 2.4, -2.5), Vector3(-s, 0, 0), candle, 6.0, 0.5)


static func _library(p: ZKit.Plan, oak: Color, oak_light: Color, _brass: Color, candle: Color, _paper: Color) -> void:
	# shelves round the walls, between the windows and the doors
	_bookcase(p, "z", -27.85, 1.0, -7.6, -2.0, 3.4, oak, 11)
	_bookcase(p, "z", -27.85, 1.0, 0.0, 2.8, 3.4, oak, 12)
	_bookcase(p, "z", -27.85, 1.0, 9.0, 13.6, 3.4, oak, 13)
	_bookcase(p, "x", 13.85, -1.0, -27.6, -20.0, 3.4, oak, 14)
	_bookcase(p, "x", 13.85, -1.0, -18.0, -15.4, 3.4, oak, 15)
	_bookcase(p, "z", -10.15, -1.0, 2.0, 9.6, 3.4, oak, 16)
	_bookcase(p, "z", -10.15, -1.0, -7.6, -1.6, 3.4, oak, 17)
	_bookcase(p, "x", -7.85, 1.0, -27.6, -20.4, 3.4, oak, 18)
	_bookcase(p, "x", -7.85, 1.0, -17.6, -10.6, 3.4, oak, 19)
	# free-standing stacks in the middle make the aisles
	for z: float in [-3.0, 2.2]:
		for s: float in [-1.0, 1.0]:
			_bookcase(p, "x", z, s, -21.5, -16.5, 2.5, oak, int(z * 10.0 + s * 3.0 + 40.0))
	# reading tables with a green-shaded lamp, two wing chairs by a candelabra
	_desk(p, Rect2(-15.8, 5.6, 3.2, 1.6), oak_light, true)
	p.panels.append([Vector3(-14.2, 0.84, 6.4), Vector3(0.03, 0.16, 0.03), Color(0.62, 0.48, 0.22), "metal"])
	p.panels.append([Vector3(-14.2, 0.77, 6.4), Vector3(0.16, 0.02, 0.12), Color(0.62, 0.48, 0.22), "metal"])
	p.lit.append([Vector3(-14.2, 0.95, 6.4), Vector3(0.3, 0.06, 0.18), Color(0.25, 0.75, 0.35), 1.4])
	p.lights.append([Vector3(-14.2, 1.4, 6.4), Color(0.75, 1.0, 0.7), 5.0, 0.5, false])
	_desk(p, Rect2(-24.6, 8.6, 2.6, 1.4), oak_light, true)
	_candles(p, Vector3(-23.6, 0.76, 9.3), candle, 3, 6.0, 0.7)
	_m(p, "armchair", Vector3(-20.3, 0, 10.4), -90.0)
	_m(p, "armchair", Vector3(-17.7, 0, 10.4), 90.0)
	_candelabra(p, Vector3(-21.4, 0, 11.4), 0.0, candle, 5.0, 0.45)
	p.marks.append([Rect2(-26.0, 4.8, 13.6, 6.6), Color(0.14, 0.2, 0.14), 0.026, "carpet"])
	# the globe, the ladder on its rail, the gramophone's cabinet
	p.blocks.append({"r": Vector4(-12.2, 12.6, 0.7, 0.7), "h": 0.9, "color": oak, "mat": "wood"})
	p.panels.append([Vector3(-12.2, 1.22, 12.6), Vector3(0.5, 0.5, 0.5), Color(0.36, 0.3, 0.18), "painted"])
	p.panels.append([Vector3(-12.2, 1.22, 12.6), Vector3(0.62, 0.62, 0.04), Color(0.62, 0.48, 0.22), "metal"])
	_cabinet(p, Vector3(-26.5, 0, -6.6), 0.8, 0.7, 0.95, oak.darkened(0.1), Vector3(0, 0, 1))
	p.panels.append([Vector3(-27.4, 1.7, -4.8), Vector3(0.06, 3.4, 0.5), oak_light, "wood"])
	_chandelier(p, Vector3(-19.0, 0, -0.6), 0.85, candle, 10.0, 1.7)
	_chandelier(p, Vector3(-19.0, 0, 9.6), 0.85, candle, 10.0, 1.6)
	_sconce(p, Vector3(-27.85, 2.4, 5.6), Vector3(1, 0, 0), candle, 5.0, 0.45)
	p.signs.append([Vector3(-12.6, 3.7, 13.8), 180.0, "LIBRARY", 1.8, Color(0.1, 0.07, 0.04)])


static func _dining(p: ZKit.Plan, oak: Color, _oak_light: Color, _brass: Color, candle: Color, _paper: Color) -> void:
	# the long table set for a dinner nobody came to, under two chandeliers
	_table(p, Rect2(15.0, 1.1, 8.4, 1.5), oak, true)
	_chandelier(p, Vector3(17.2, 0, 1.85), 1.0, candle, 11.0, 2.0)
	_chandelier(p, Vector3(21.6, 0, 1.85), 1.0, candle, 11.0, 2.0)
	p.marks.append([Rect2(13.8, -0.6, 11.0, 4.9), Color(0.3, 0.07, 0.07), 0.026, "carpet"])
	# the sideboard with the silver, the china cabinet, the gramophone's cabinet, the clock
	_cabinet(p, Vector3(13.4, 0, 13.55), 2.4, 0.55, 0.95, oak, Vector3(0, 0, -1))
	p.blocks.append({"r": Vector4(11.8, -7.5, 2.0, 0.6), "h": 2.3, "color": oak.darkened(0.15), "mat": "wood"})
	for k in 4:
		p.lit.append([Vector3(11.1 + k * 0.45, 1.6, -7.18), Vector3(0.3, 0.02, 0.02), Color(0.7, 0.7, 0.65), 0.3])
	_cabinet(p, Vector3(26.6, 0, -6.4), 0.8, 0.8, 0.95, oak.darkened(0.1), Vector3(0, 0, 1))
	_clock(p, Vector3(27.63, 0, 12.6), 90.0)
	_candelabra(p, Vector3(15.5, 0, -7.35), 0.0, candle, 4.5, 0.4)
	_candelabra(p, Vector3(15.4, 0, 13.4), 0.0, candle, 4.5, 0.4)
	_m(p, "fireplace", Vector3(22.4, 0, -7.37), 180.0)
	p.lit.append([Vector3(22.4, 0.12, -7.25), Vector3(0.8, 0.06, 0.3), Color(1.0, 0.36, 0.08), 3.2])
	p.lights.append([Vector3(22.4, 0.8, -6.3), Color(1.0, 0.5, 0.2), 8.0, 1.3, false])
	_portrait(p, Vector3(10.17, 2.6, -4.0), Vector3(1, 0, 0), 1.6, 1.3)
	_portrait(p, Vector3(10.17, 2.6, 6.0), Vector3(1, 0, 0), 1.2, 1.6)
	for z: float in [-4.5, 11.0]:
		_sconce(p, Vector3(27.85, 2.4, z), Vector3(-1, 0, 0), candle, 5.0, 0.45)
	p.signs.append([Vector3(13.6, 3.7, 13.8), 180.0, "DINING ROOM", 2.2, Color(0.1, 0.07, 0.04)])


static func _yard(p: ZKit.Plan, _stone: Color, stone_dark: Color, iron: Color, moon: Color, candle: Color) -> void:
	# the fountain in the middle (the loop goes round it): its basin is about as high as a hip
	var k := 1.25
	_m(p, "fountain", Vector3(0, 0, -19.0), 20.0, false, k)
	for b: Vector3 in [Vector3(4.4, 1.3, 2.3), Vector3(2.3, 1.3, 4.4), Vector3(3.6, 1.3, 3.6)]:
		p.barriers.append([Vector3(0, 0.65, -19.0), b])
	p.barriers.append([Vector3(0, 2.9, -19.0), Vector3(1.6, 3.2, 1.6)])
	# stone planters at the loop's corners, hedges, two dead trees
	for x: float in [-6.0, 6.0]:
		for z: float in [-26.0, -12.0]:
			p.blocks.append({"r": Vector4(x, z, 2.0, 2.0), "h": 0.9, "color": stone_dark, "mat": "block"})
			p.bushes.append([Vector3(x, 0.9, z), 1.1])
	for z: float in [-23.0, -15.0]:
		p.bushes.append([Vector3(-9.0, 0.0, z), 0.8])
		if z > -20.0:
			p.bushes.append([Vector3(9.0, 0.0, z), 0.8])
	for t: Array in [[Vector3(-7.2, 0, -27.8), 20.0], [Vector3(7.4, 0, -10.6), -70.0]]:
		_m(p, "deadtree", t[0], t[1], false, 0.62)
		p.barriers.append([(t[0] as Vector3) + Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6)])
	# lanterns on iron posts, moonlight from above
	for at: Vector3 in [Vector3(-4.0, 0, -23.0), Vector3(4.0, 0, -15.0), Vector3(-4.0, 0, -11.0), Vector3(4.0, 0, -27.0)]:
		_post_lamp(p, at, iron, candle)
	p.lights.append([Vector3(0, 8.0, -19.0), moon, 16.0, 0.35, false])
	# the steps and the archway up to the belltower's door
	p.panels.append([Vector3(0, 3.4, -29.82), Vector3(3.6, 1.3, 0.3), stone_dark, "block"])
	p.signs.append([Vector3(0, 4.3, -29.7), 0.0, "IN NOCTE CONSILIUM", 3.2, Color(0.12, 0.12, 0.12)])


static func _cellar(p: ZKit.Plan, oak: Color, _stone_dark: Color, iron: Color) -> void:
	var bulb := Color(1.0, 0.75, 0.45)
	# wine racks, casks on their cradles, the servants' long table, the breaker on its wall
	for z: float in [-29.4, -8.6]:
		for x in [-26.0, -23.0, -15.0, -12.0]:
			if z > -9.0 and x > -20.0 and x < -18.0:
				continue
			_m(p, "winerack", Vector3(x, 0, -29.42 if z < -20.0 else -8.58), 180.0 if z < -20.0 else 0.0) # (1.33.1: were plain boxes)
	_m(p, "casks", Vector3(-22.5, 0, -26.6), 0.0)
	_m(p, "casks", Vector3(-14.0, 0, -24.0), 90.0)
	_m(p, "casks", Vector3(-14.0, 0, -14.6), -90.0)
	_table(p, Rect2(-24.0, -18.6, 1.4, 4.6), oak, true)
	_desk(p, Rect2(-26.45, -22.1, 0.9, 0.6), oak, false)
	_desk(p, Rect2(-12.35, -27.95, 0.7, 0.7), oak, false)
	for at: Vector3 in [Vector3(-19.0, H - 0.8, -24.0), Vector3(-19.0, H - 0.8, -14.0), Vector3(-25.0, H - 0.8, -19.0), Vector3(-13.0, H - 0.8, -19.0)]:
		p.panels.append([at + Vector3(0, 0.4, 0), Vector3(0.02, 0.8, 0.02), iron, "metal"])
		p.lit.append([at, Vector3(0.1, 0.14, 0.1), bulb, 2.2])
		p.lights.append([at + Vector3(0, -0.2, 0), bulb, 9.0, 1.0, false])
	# pipes along the ceiling to the breaker
	p.panels.append([Vector3(-19.0, H - 0.4, -29.6), Vector3(17.6, 0.12, 0.12), Color(0.35, 0.3, 0.25), "metal"])
	p.panels.append([Vector3(-10.21, (H - 0.34 + 1.5) * 0.5, -27.6), Vector3(0.12, H - 0.34 - 1.5, 0.12), Color(0.35, 0.3, 0.25), "metal"])
	p.signs.append([Vector3(-10.2, 2.4, -26.0), 270.0, "DANGER - MAINS", 1.0, Color(0.55, 0.06, 0.04)])
	_m(p, "workbench", Vector3(-10.7, 0, -12.2), 90.0) # (1.33.1) the handyman's bench by the stairs up


static func _crypt(p: ZKit.Plan, stone: Color, stone_dark: Color, _iron: Color, moon: Color) -> void:
	var green := Color(0.45, 1.0, 0.6)
	# black water a hand deep over the flags, the old lords in their tombs in rows, coffins by the vault, its iron gate
	# (1.35.1) real water now (it was a near-black sheet the tours read as a rug): a hand deep over the whole crypt, the vault dry
	p.marks.append([Rect2(10.2, -21.8, 17.6, 13.6), Color(0.05, 0.08, 0.08), 0.045, "water"])
	p.marks.append([Rect2(10.2, -29.8, 9.6, 7.6), Color(0.05, 0.08, 0.08), 0.045, "water"])
	for x: float in [14.0, 18.0, 22.0]:
		for z: float in [-12.6, -17.4]:
			if x > 21.0 and z < -15:
				continue
			_m(p, "sarcophagus", Vector3(x, 0, z), 90.0 if int(x) % 8 == 6 else -90.0)
	for z: float in [-26.0, -23.0]:
		p.blocks.append({"r": Vector4(12.0, z, 3.4, 0.6), "h": 1.8, "color": stone_dark, "mat": "block"})
	for n: Array in [["x", -29.85, 1.0, 10.6, 13.9], ["x", -29.85, 1.0, 17.0, 19.6], ["z", 27.85, -1.0, -19.6, -16.3], ["z", 27.85, -1.0, -13.7, -12.0],
			["x", -8.15, -1.0, 10.6, 17.6], ["x", -8.15, -1.0, 20.4, 22.8], ["x", -8.15, -1.0, 25.2, 27.4],
			["z", 20.15, 1.0, -29.6, -22.4], ["z", 27.85, -1.0, -29.6, -22.4]]:
		_niches(p, n[0], n[1], n[2], n[3], n[4], stone, moon)
	_m(p, "coffin", Vector3(15.4, 0, -27.6), 90.0)
	_m(p, "coffin", Vector3(15.9, 0, -24.4), 84.0)
	_m(p, "angel", Vector3(27.0, 0, -20.9), 135.0)
	_m(p, "ossuary", Vector3(11.8, 0, -29.24), 180.0) # (1.33.1) the old bones against the north wall
	for at: Vector3 in [Vector3(21.2, 0, -28.9), Vector3(26.8, 0, -28.9)]: # the vault's tall candles either side of the forge
		_stand(p, at, Color(1.0, 0.66, 0.32))
	for at: Vector3 in [Vector3(16.0, 0, -15.0), Vector3(20.0, 0, -15.0), Vector3(12.4, 0, -20.2)]:
		_candelabra(p, at, 0.0, Color(1.0, 0.66, 0.32), 6.0, 0.7)
	# the vault: its gate of bars (the boards HordeShop puts there are iron), the forge's light behind
	p.lights.append([Vector3(24.0, 3.0, -26.0), Color(0.6, 0.85, 1.0), 8.0, 0.6, false])
	p.signs.append([Vector3(24.0, 3.3, -21.8), 0.0, "REQUIESCANT", 2.0, Color(0.1, 0.1, 0.1)])
	for at: Vector3 in [Vector3(10.21, 2.6, -21.0), Vector3(27.81, 2.6, -11.0), Vector3(16.0, 2.6, -29.81)]:
		p.lit.append([at, Vector3(0.12, 0.2, 0.12), green, 1.6])
		p.lights.append([at + Vector3(0, -0.4, 0), green, 8.0, 0.8, false])
	p.lights.append([Vector3(19.0, H - 0.5, -15.0), moon, 10.0, 0.5, false])
	p.blocks.append({"r": Vector4(26.2, -12.5, 0.9, 0.8), "h": 1.05, "color": stone, "mat": "block"})
	p.blocks.append({"r": Vector4(26.9, -9.4, 0.7, 0.7), "h": 1.05, "color": stone, "mat": "block"})
	# (1.35.1) the two pedestals (a radio, a bell) were bare cubes in the water: a moulded cap and a foot on each
	for r: Vector4 in [Vector4(26.2, -12.5, 0.9, 0.8), Vector4(26.9, -9.4, 0.7, 0.7)]:
		p.panels.append([Vector3(r.x, 1.0, r.y), Vector3(r.z + 0.16, 0.1, r.w + 0.16), stone.darkened(0.12), "block"])
		p.panels.append([Vector3(r.x, 0.9, r.y), Vector3(r.z + 0.06, 0.06, r.w + 0.06), stone.darkened(0.2), "block"])
		p.panels.append([Vector3(r.x, 0.11, r.y), Vector3(r.z + 0.2, 0.22, r.w + 0.2), stone.darkened(0.25), "block"])


static func _tower(p: ZKit.Plan, oak: Color, _iron: Color, _brass: Color, _stone_dark: Color) -> void:
	var lamp := Color(1.0, 0.7, 0.4)
	# the great bell high up on two beams, its rope down to the floor; the clockwork against the walls
	for x: float in [-0.95, 0.95]:
		p.panels.append([Vector3(x, 12.3, -36.0), Vector3(0.34, 0.4, 11.7), oak.darkened(0.2), "wood"])
	_m(p, "bell", Vector3(0, 12.5, -36.0), 90.0, false)
	p.panels.append([Vector3(0, 6.2, -36.0), Vector3(0.05, 12.4, 0.05), Color(0.55, 0.45, 0.3), "fabric"])
	p.panels.append([Vector3(0, 0.04, -36.0), Vector3(0.36, 0.08, 0.36), Color(0.5, 0.4, 0.27), "fabric"]) # (its slack coiled on the floor)
	_m(p, "gears", Vector3(-5.22, 0, -38.8), -90.0)
	_m(p, "gears", Vector3(5.22, 0, -33.4), 90.0)
	_desk(p, Rect2(3.7, -41.2, 1.4, 0.8), oak, false)
	for at: Vector3 in [Vector3(-3.2, 0, -41.3), Vector3(2.3, 0, -41.3), Vector3(-2.6, 0, -30.7)]: # (1.33.1) it was dark
		_stand(p, at, lamp)
	for at: Vector3 in [Vector3(-5.78, 2.8, -34.4), Vector3(5.78, 2.8, -38.6)]:
		p.lit.append([at, Vector3(0.18, 0.26, 0.18), lamp, 1.8])
		p.lights.append([at + Vector3(0, -0.3, 0), lamp, 7.0, 0.6, false])
	p.lights.append([Vector3(0, 11.0, -36.0), Color(0.6, 0.65, 0.9), 10.0, 0.4, false])


static func _grounds(p: ZKit.Plan, _stone: Color, _stone_dark: Color, iron: Color, moon: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7313
	# the drive from the gates to the front doors, gravel and lamps
	p.tints.append([Rect2(-2.5, 18.4, 5.0, 29.0), Color(0.34, 0.32, 0.28), 0.012, 0.024, "dirt"])
	for z: float in [24.0, 32.0, 40.0]:
		for s: float in [-1.0, 1.0]:
			_post_lamp(p, Vector3(s * 3.4, 0, z), iron, Color(1.0, 0.7, 0.4), 3.2, 8.0, 0.55)
	# the gates in the railings, shut
	_m(p, "fence", Vector3(0, 0, 47.55), 0.0, false, 1.55)
	# the family's graves in two plots on the north lawn (clear of the ways to the windows), an angel over each
	for side: float in [-1.0, 1.0]:
		for g: Vector2 in [Vector2(38.5, -44.5), Vector2(28.5, -44.3), Vector2(33.5, -46.0), Vector2(38.2, -38.6), Vector2(28.8, -38.9)]:
			var at := Vector3(g.x * side, 0, g.y)
			_m(p, "graves", at, 180.0 + rng.randf_range(-12.0, 12.0), false)
			p.barriers.append([at + Vector3(0, 0.9, 0), Vector3(2.2, 1.8, 0.5)])
		_m(p, "angel", Vector3(33.5 * side, 0, -40.5), 180.0)
		p.tints.append([Rect2(23.5 if side > 0 else -43.5, -47.5, 20.0, 12.0), Color(0.16, 0.15, 0.12), 0.012, 0.024, "dirt"])
	# dead trees about the lawns, the hedges along the drive
	for at: Vector3 in [Vector3(-36, 0, 26), Vector3(-40, 0, -8), Vector3(36, 0, 30), Vector3(40, 0, -6), Vector3(-44, 0, -30),
			Vector3(44, 0, -28), Vector3(-18, 0, 38), Vector3(20, 0, 40), Vector3(-42, 0, 10), Vector3(42, 0, 14)]:
		_m(p, "deadtree", at, rng.randf_range(0.0, 360.0), false, rng.randf_range(0.95, 1.35))
		p.barriers.append([at + Vector3(0, 2.0, 0), Vector3(0.9, 4.0, 0.9)])
	for z in range(20, 46, 3):
		p.bushes.append([Vector3(-6.0, 0, float(z)), 0.9])
		p.bushes.append([Vector3(6.0, 0, float(z)), 0.9])
	p.lights.append([Vector3(-30.0, 12.0, 30.0), moon, 30.0, 0.25, false])
	p.lights.append([Vector3(30.0, 12.0, -30.0), moon, 30.0, 0.25, false])


## (1.35.0) The rooms the 1.34 tours still showed bare: the belltower's clock face and scaffold, the cellar's boiler and the
## family's trunks, an altar in the crypt and more candles in the dark water. Kept to the walls: the middles stay open to run.
static func _polish_135(p: ZKit.Plan, oak: Color) -> void:
	var lamp := Color(1.0, 0.7, 0.4)
	var bronze := Color(0.36, 0.27, 0.16)
	# the belltower: the great clock's face on the inside of the north wall, high over the window, lit from behind
	var cf := Vector3(0, 9.6, -41.78)
	p.panels.append([cf, Vector3(3.8, 3.8, 0.06), bronze.darkened(0.3), "metal"])
	p.lit.append([cf + Vector3(0, 0, 0.04), Vector3(3.2, 3.2, 0.01), Color(0.95, 0.85, 0.62), 0.7])
	for k in 12:
		var a := TAU * k / 12.0
		var big := k % 3 == 0
		p.panels.append([cf + Vector3(sin(a) * 1.35, cos(a) * 1.35, 0.07), Vector3(0.12 if big else 0.07, 0.34 if big else 0.2, 0.02), Color(0.08, 0.07, 0.06), "metal"])
	p.beams.append([cf + Vector3(0.25, 0.45, 0.1), Vector3(0.1, 1.0, 0.03), Color(0.06, 0.05, 0.05)]) # the hands at ten past one
	p.beams.append([cf + Vector3(0.45, 0.05, 0.11), Vector3(0.95, 0.07, 0.03), Color(0.06, 0.05, 0.05)])
	p.lights.append([cf + Vector3(0, 0, 1.2), Color(1.0, 0.85, 0.6), 7.0, 0.5, false])
	# a timber scaffold up the walls to the bell (out of reach overhead), chains hanging off it
	for y: float in [5.6, 8.2]:
		for z: float in [-41.6, -30.4]:
			p.beams.append([Vector3(0, y, z), Vector3(11.4, 0.22, 0.22), oak.darkened(0.3)])
		for x: float in [-5.6, 5.6]:
			p.beams.append([Vector3(x, y, -36.0), Vector3(0.22, 0.22, 11.4), oak.darkened(0.3)])
	for c: Vector2 in [Vector2(-5.6, -41.6), Vector2(5.6, -41.6), Vector2(-5.6, -30.4), Vector2(5.6, -30.4)]:
		p.beams.append([Vector3(c.x, 8.6, c.y), Vector3(0.24, 17.2 - 8.6 + 8.6, 0.24), oak.darkened(0.35)])
	for at: Vector3 in [Vector3(-3.5, 6.6, -41.3), Vector3(3.8, 7.0, -30.7), Vector3(-5.3, 6.2, -33.0)]:
		p.beams.append([at, Vector3(0.05, 2.4, 0.05), Color(0.2, 0.19, 0.18)])
	_m(p, "gears", Vector3(-5.22, 0, -33.0), -90.0)
	_m(p, "trunks", Vector3(4.6, 0, -31.0), 180.0)
	# the cellar: the house's old boiler by the west wall, its flue up into the dark; the family's trunks stored by it
	_m(p, "boiler", Vector3(-26.9, 0, -12.2), 90.0)
	p.panels.append([Vector3(-27.2, (H + 2.6) * 0.5, -12.2), Vector3(0.3, H - 2.6, 0.3), Color(0.18, 0.16, 0.15), "metal"])
	p.lit.append([Vector3(-26.0, 0.5, -12.2), Vector3(0.02, 0.24, 0.4), Color(1.0, 0.45, 0.12), 2.4]) # its fire through the grate
	p.lights.append([Vector3(-25.4, 0.6, -12.2), Color(1.0, 0.5, 0.2), 5.0, 0.9, false])
	_m(p, "trunks", Vector3(-26.8, 0, -24.2), 90.0)
	# the crypt: an altar by the west wall, its candles; tall candles in the far corners so the water is not black
	_m(p, "altar", Vector3(11.1, 0, -12.6), 90.0)
	_candles(p, Vector3(11.1, 1.2, -12.6), Color(1.0, 0.66, 0.32), 3, 5.0, 0.8)
	for at: Vector3 in [Vector3(10.9, 0, -9.0), Vector3(23.4, 0, -8.9), Vector3(27.1, 0, -16.8)]:
		_stand(p, at, lamp, 7.0, 0.8)
