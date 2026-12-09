class_name MapBuilder
extends RefCounted
## Builds maps in code from the definitions below. Every peer builds the same
## map because decoy placement uses each map's fixed random seed - keep it that way.
##
## To add a map: write a `_def_<name>()` returning the same kind of Dictionary,
## and append it to `defs()`. Map ids are synced, so only APPEND.
##
## Definition keys:
##   name, half (map is 2*half square), seed, wall_h, floor_color, wall_color
##   boundary_h: height of the outer map-edge walls only (defaults to wall_h)
##   tints:  [[Rect2(x, z, w, d), Color]]          coloured floor areas (visual only)
##   checker: [[Rect2, tile, Color, Color]]         chequered floor tiles (visual only)
##   floor_marks: [[Rect2(x, z, w, d), Color, y?]]  painted floor stripes (visual only)
##   walls:  [Vector4(cx, cz, size_x, size_z)]       full-height walls
##   blocks: [{"r": Vector4(cx, cz, sx, sz), "h": height, "color": Color,
##             "top": [prop ids], "n": count}]      solid furniture; "top"/"n" put decoys on it
##   rooms:  [[Rect2(x, z, w, d), count, [prop ids]]]   decoys scattered on the floor
##   platforms: [{"r": Vector4(cx, cz, sx, sz), "y": centre height, "t": thickness,
##                "color": Color}]                    upper floors / raised slabs
##   ramps: [{"pos": Vector3, "size": Vector3, "rot": Vector3 degrees, "color": Color}]
##   upper_rooms: [[Rect2, count, [prop ids], y]]         decoys on upper floors
##   fixed_decoys: [[prop id, Vector3 pos, yaw degrees]]  guaranteed placements
##   prop_spawn, hunter_spawn: Vector3 (feet position)
##   sky_top, sky_horizon: Color;  sun_rot: Vector3 degrees;  sun_color: Color
##   lights: [[Vector3 pos, Color, range, night_scale?]] (optional accents; night_scale defaults to 1)
##   ceiling_lights: [[Vector3 pos (ceiling), Color, range, energy]]  flush ceiling lamps
##   wainscot_color, trim_color: Color               baseboard/wainscot finish on all walls
##   wall_panels: [[Vector3 center, Vector3 size, Color]]  non-colliding accent panels
##   solids: [[Vector3 center, Vector3 size, Color]]        extra solid boxes (headers, upper infill)
##   windows: [[Vector3 center, Vector3 size, yaw]]  high strip windows with frames
##   beams: [[Vector3 center, Vector3 size, Color]]  non-colliding roof trusses
##   hang_lights: [[Vector3 pos, Color, range, energy]] hanging lamps with chains
##   signs: [[Vector3 pos, yaw, String text, width, Color]] wall signs
##   doorways: [[Vector2 centre, width, "x"|"z"]]    door frames with infill above
##   railings: [[Vector3 a, Vector3 b, Color]]        solid waist-high balustrade between floor points

static var _defs: Array = []
static var _grain: Texture2D
static var _lamp_mat: StandardMaterial3D
static var _window_mat: StandardMaterial3D


static func defs() -> Array:
	if _defs.is_empty():
		_defs = [_def_warehouse(), _def_office(), _def_house(), _def_supermarket(), _def_playground(), _def_school()]
	return _defs


static func count() -> int:
	return defs().size()


static func map_name(id: int) -> String:
	return str(defs()[clampi(id, 0, count() - 1)]["name"])


static func desc(id: int) -> String:
	return str(defs()[clampi(id, 0, count() - 1)].get("desc", ""))


## Name of the named room containing `pos` on this map, or "Outside".
static func room_at(map_id: int, pos: Vector3) -> String:
	for r in _def(map_id).get("room_names", []):
		var rect: Rect2 = r[0]
		if pos.y >= float(r[2]) and pos.y <= float(r[3]) and rect.has_point(Vector2(pos.x, pos.z)):
			return str(r[1])
	return str(_def(map_id).get("outside_name", "Outside"))


static func _def(id: int) -> Dictionary:
	return defs()[clampi(id, 0, count() - 1)]


# ---------------------------------------------------------------- map 0: Warehouse Block

static func _def_warehouse() -> Dictionary:
	var concrete := Color(0.4, 0.41, 0.39)
	var steel := Color(0.52, 0.54, 0.56)
	var steel_dark := Color(0.29, 0.31, 0.33)
	var wood := Color(0.58, 0.42, 0.25)
	var cream := Color(0.84, 0.82, 0.75)
	var warm := Color(1.0, 0.92, 0.76)
	var cool := Color(0.82, 0.92, 1.0)
	var purple := Color(0.85, 0.5, 1.0)
	var amber := Color(1.0, 0.68, 0.34)
	var hud_yellow := Color(0.94, 0.74, 0.16)
	var walls := [
		Vector4(10, 14, 0.4, 8), Vector4(10, 26, 0.4, 8), Vector4(14, 10, 8, 0.4), Vector4(26, 10, 8, 0.4),
		Vector4(-10, 14, 0.4, 8), Vector4(-10, 26, 0.4, 8), Vector4(-14, 10, 8, 0.4), Vector4(-26, 10, 8, 0.4),
		Vector4(-10, -14, 0.4, 8), Vector4(-10, -26, 0.4, 8), Vector4(-14, -10, 8, 0.4), Vector4(-26, -10, 8, 0.4),
	]
	var blocks: Array = []
	var platforms: Array = []
	var fixed: Array = []
	var doorways: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var beams: Array = []
	var hang: Array = []
	var signs: Array = []

	# Doorways: two per corner room. Widths stay 4 m, so paths are never tight.
	doorways = [
		[Vector2(20, 10), 4.0, "x"], [Vector2(10, 20), 4.0, "z"], # break room
		[Vector2(-20, 10), 4.0, "x"], [Vector2(-10, 20), 4.0, "z"], # rec room
		[Vector2(-20, -10), 4.0, "x"], [Vector2(-10, -20), 4.0, "z"], # storage
	]

	# --- break room (NE): kitchen run, pantry wall, dining set, island and lockers
	blocks.append({"r": Vector4(28.9, 19, 1.6, 14), "h": 0.95, "color": cream})
	for px: float in [13.0, 17.0, 21.0, 25.0]:
		blocks.append({"r": Vector4(px, 29.0, 3.2, 1.4), "h": 2.3, "color": Color(0.52, 0.42, 0.32)})
	blocks.append({"r": Vector4(16, 16, 4, 2.2), "h": 0.75, "color": wood})
	blocks.append({"r": Vector4(24, 22, 4, 1.6), "h": 0.95, "color": steel})

	# --- rec room (NW): couch set, TV wall, card table and two arcade cabinets
	blocks.append({"r": Vector4(-20, 20.5, 3.6, 2.0), "h": 0.7, "color": Color(0.46, 0.32, 0.2)})
	blocks.append({"r": Vector4(-20, 29.25, 3.0, 0.7), "h": 0.5, "color": wood})
	blocks.append({"r": Vector4(-26.5, 16.5, 2.2, 1.4), "h": 0.75, "color": wood})

	# --- storage (SW): three long pallet racks with open shelf levels
	var rack_slots: Array[float] = [-26.2, -24.3, -22.4, -19.6, -17.7, -15.8]
	var rack_z: Array[float] = [-15.0, -22.0, -29.0]
	for rz: float in rack_z:
		blocks.append({"r": Vector4(-21, rz, 13, 1.2), "h": 0.15, "color": steel_dark})
		for px: float in [-27.4, -21.0, -14.6]:
			blocks.append({"r": Vector4(px, rz, 0.18, 1.2), "h": 2.6, "color": steel})
		for ly: float in [0.85, 1.55, 2.25]:
			platforms.append({"r": Vector4(-21, rz, 13, 1.2), "y": ly, "t": 0.08, "color": steel})
	blocks.append({"r": Vector4(-26.5, -10.9, 6.5, 1.2), "h": 1.0, "color": steel}) # workbench

	# --- central aisle: one tarped cargo stack and a column line down both sides
	blocks.append({"r": Vector4(-6.5, -26.6, 3.0, 2.2), "h": 1.8, "color": Color(0.28, 0.36, 0.32)})
	for cx: float in [-9.45, 9.45]:
		for cz: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
			blocks.append({"r": Vector4(cx, cz, 0.35, 0.35), "h": 4.0, "color": steel_dark})

	# --- loading bay (east) and hunter staging (SE)
	blocks.append({"r": Vector4(28.9, 0, 1.6, 8), "h": 1.0, "color": steel})
	blocks.append({"r": Vector4(24, 6, 3.0, 1.6), "h": 0.95, "color": wood})
	blocks.append({"r": Vector4(14, -24, 3.4, 1.6), "h": 0.95, "color": steel_dark})
	blocks.append({"r": Vector4(29.0, -20, 1.4, 8), "h": 2.0, "color": steel})

	# --- west bay: dispatch desk and a packing table
	blocks.append({"r": Vector4(-26, 7.2, 4.2, 1.5), "h": 1.0, "color": wood})
	blocks.append({"r": Vector4(-20, 2, 2.6, 1.5), "h": 0.9, "color": steel})

	# --- break room dressing
	fixed.append([53, Vector3(28.9, 0.98, 14.0), 270]) # coffee maker
	fixed.append([12, Vector3(28.9, 0.98, 16.0), 270]) # microwave
	fixed.append([33, Vector3(28.9, 0.98, 18.0), 0]) # cans
	fixed.append([46, Vector3(28.9, 0.98, 20.0), 0]) # lunch tray
	fixed.append([32, Vector3(28.9, 0.98, 22.0), 270]) # cereal
	fixed.append([33, Vector3(28.9, 0.98, 24.0), 0]) # more cans
	fixed.append([5, Vector3(28.85, 0, 27.6), 270]) # fridge
	fixed.append([55, Vector3(10.7, 0, 26.2), 90]) # vending machine
	fixed.append([8, Vector3(26.8, 0, 10.8), 0]) # water cooler
	fixed.append([37, Vector3(25.5, 0, 10.7), 0]) # bench
	fixed.append([15, Vector3(28.9, 0, 10.8), 0]) # plant
	fixed.append([54, Vector3(17.2, 0, 10.7), 0]) # fire extinguisher
	fixed.append([19, Vector3(13.6, 0, 16.0), 90]) # dining chairs
	fixed.append([19, Vector3(18.4, 0, 16.0), 270])
	fixed.append([19, Vector3(16.0, 0, 13.7), 0])
	fixed.append([19, Vector3(16.0, 0, 18.3), 180])
	fixed.append([46, Vector3(15.0, 0.78, 16.0), 0]) # table tray
	fixed.append([33, Vector3(17.0, 0.78, 16.0), 0]) # table cans
	fixed.append([20, Vector3(23.2, 0, 23.4), 0]) # island stools
	fixed.append([20, Vector3(24.6, 0, 23.4), 0])
	fixed.append([53, Vector3(24.0, 0.98, 22.0), 270]) # island coffee maker
	fixed.append([33, Vector3(23.2, 0.98, 22.0), 0]) # island cans
	fixed.append([42, Vector3(10.6, 0, 12.4), 90]) # lockers
	fixed.append([42, Vector3(10.6, 0, 13.0), 90])
	fixed.append([42, Vector3(10.6, 0, 13.6), 90])
	fixed.append([47, Vector3(13.0, 2.3, 29.0), 0]) # boxes on the pantry units
	fixed.append([47, Vector3(21.0, 2.3, 29.0), 0])

	# --- rec room dressing
	fixed.append([10, Vector3(-20, 0, 23.4), 180]) # couch facing the coffee table
	fixed.append([10, Vector3(-24, 0, 20.5), 90])
	fixed.append([10, Vector3(-16, 0, 20.5), 270])
	fixed.append([29, Vector3(-21, 0.74, 20.5), 0]) # table lamp
	fixed.append([33, Vector3(-19, 0.74, 20.5), 0]) # cans
	fixed.append([27, Vector3(-20, 0.5, 29.1), 180]) # TV on its stand
	fixed.append([28, Vector3(-27, 0, 29.3), 180]) # bookshelves
	fixed.append([28, Vector3(-13, 0, 29.3), 180])
	fixed.append([11, Vector3(-28.7, 0, 26.5), 0]) # floor lamps
	fixed.append([11, Vector3(-11.2, 0, 28.9), 0])
	fixed.append([51, Vector3(-10.65, 0, 13.2), 270]) # arcades
	fixed.append([51, Vector3(-10.65, 0, 14.2), 270])
	fixed.append([20, Vector3(-12.1, 0, 13.2), 90]) # arcade stool
	fixed.append([44, Vector3(-26.5, 0.75, 16.5), 0]) # globe on the card table
	for cz: float in [14.9, 18.1]:
		fixed.append([52, Vector3(-26.5, 0, cz), 0 if cz < 16.0 else 180]) # folding chairs
	for cx: float in [-28.6, -24.4]:
		fixed.append([52, Vector3(cx, 0, 16.5), 90 if cx < -26.0 else 270])
	fixed.append([7, Vector3(-28, 0, 10.7), 0]) # sideboards
	fixed.append([7, Vector3(-12.5, 0, 10.7), 0])
	fixed.append([30, Vector3(-20, 0, 17.6), 0]) # rug
	fixed.append([15, Vector3(-28.8, 0, 12.2), 0]) # plant

	# --- storage racks: short goods on the lower levels, crates up top
	var goods_a: Array[int] = [47, 1, 50, 13, 47, 48]
	var goods_b: Array[int] = [1, 50, 47, 13, 48, 1]
	var goods_c: Array[int] = [13, 47, 1, 50, 47, 48]
	var slot_i := 0
	for ly: float in [0.15, 0.89, 1.59]:
		for sx: float in rack_slots:
			fixed.append([goods_a[slot_i % goods_a.size()], Vector3(sx, ly, -15.0), 0.0])
			slot_i += 1
	for ly: float in [0.15, 0.89]:
		for sx: float in rack_slots:
			fixed.append([goods_b[slot_i % goods_b.size()], Vector3(sx, ly, -22.0), 0.0])
			slot_i += 1
	for sx: float in rack_slots:
		fixed.append([goods_c[slot_i % goods_c.size()], Vector3(sx, 0.15, -29.0), 0.0])
		slot_i += 1
	for i in 4:
		fixed.append([49 if i % 2 == 0 else 0, Vector3(rack_slots[i], 2.29, -29.0), 0.0])
	fixed.append([50, Vector3(-28.5, 1.0, -10.9), 0]) # workbench tools
	fixed.append([1, Vector3(-26.8, 1.0, -10.9), 0])
	fixed.append([13, Vector3(-25.2, 1.0, -10.9), 0])
	fixed.append([49, Vector3(-23.8, 1.0, -10.9), 0])
	fixed.append([0, Vector3(-12.6, 0, -11.8), 0]) # crate stack by the door
	fixed.append([0, Vector3(-12.6, 1.0, -11.8), 0])
	fixed.append([1, Vector3(-12.6, 2.0, -11.8), 0])
	fixed.append([2, Vector3(-12.4, 0, -27.5), 0]) # barrels
	fixed.append([2, Vector3(-11.4, 0, -27.5), 0])
	fixed.append([54, Vector3(-10.5, 0, -17.6), 270]) # extinguisher by the door

	# --- central aisle props
	fixed.append([0, Vector3(-7.1, 1.8, -27.0), 20]) # cargo top crates
	fixed.append([0, Vector3(-5.9, 1.8, -26.2), 70])
	for pz: float in [12.8, 14.1, 15.4, 16.7]:
		fixed.append([48, Vector3(7.6, 0, pz), 0]) # pallet row
	fixed.append([2, Vector3(-7.4, 0, 4.0), 0]) # barrels
	fixed.append([2, Vector3(-7.4, 0, 5.0), 0])
	fixed.append([2, Vector3(-6.4, 0, 4.5), 0])
	fixed.append([9, Vector3(7.5, 0, -14.0), 0]) # tire stack
	fixed.append([9, Vector3(7.5, 0.3, -14.0), 0])
	fixed.append([9, Vector3(8.7, 0, -14.5), 0])
	fixed.append([3, Vector3(4.4, 0, -6.0), 0]) # cones
	fixed.append([3, Vector3(5.0, 0, -6.8), 0])
	for pz: float in [19.2, 20.5, 21.8]:
		fixed.append([48, Vector3(-7.7, 0, pz), 0]) # west pallet row
	fixed.append([0, Vector3(-7.1, 0, -7.8), 0]) # cargo stack by the west door
	fixed.append([0, Vector3(-7.1, 1.0, -7.8), 0])
	fixed.append([1, Vector3(-7.1, 2.0, -7.8), 0])

	# --- loading bay dressing
	fixed.append([50, Vector3(28.9, 1.0, -2.5), 0])
	fixed.append([49, Vector3(28.9, 1.0, 0.0), 0])
	fixed.append([1, Vector3(28.9, 1.0, 2.0), 0])
	fixed.append([49, Vector3(24.0, 0.95, 6.0), 0])
	fixed.append([50, Vector3(23.2, 0.95, 6.0), 0])
	fixed.append([47, Vector3(24.8, 0.95, 6.0), 0])
	fixed.append([9, Vector3(28.6, 0, -8.0), 0])
	fixed.append([9, Vector3(28.6, 0.3, -8.0), 0])
	fixed.append([9, Vector3(28.6, 0.6, -8.0), 0])
	fixed.append([2, Vector3(12.4, 0, 8.6), 0])
	fixed.append([2, Vector3(13.4, 0, 8.6), 0])
	fixed.append([48, Vector3(12.2, 0, -6.0), 0])
	fixed.append([48, Vector3(13.4, 0, -6.0), 0])
	fixed.append([3, Vector3(11.2, 0, -9.2), 0])

	# --- hunter staging dressing
	fixed.append([49, Vector3(13.2, 0.95, -24.0), 0])
	fixed.append([50, Vector3(14.4, 0.95, -24.0), 0])
	fixed.append([1, Vector3(15.4, 0.95, -24.0), 0])
	for lx: float in [14.2, 14.8, 15.4, 16.0]:
		fixed.append([42, Vector3(lx, 0, -29.2), 0]) # lockers
	fixed.append([37, Vector3(26.5, 0, -29.2), 0]) # bench
	fixed.append([2, Vector3(28.3, 0, -27.0), 0])
	fixed.append([2, Vector3(28.3, 0, -26.0), 0])
	fixed.append([54, Vector3(29.45, 0, -15.0), 270])
	fixed.append([3, Vector3(12, 0, -12), 0])
	fixed.append([47, Vector3(28.9, 2.0, -22.0), 0])
	fixed.append([49, Vector3(28.9, 2.0, -20.0), 0])
	fixed.append([1, Vector3(28.9, 2.0, -18.0), 0])

	# --- west bay dressing
	fixed.append([18, Vector3(-27.2, 1.0, 7.0), 180]) # monitors
	fixed.append([18, Vector3(-25.6, 1.0, 7.0), 180])
	fixed.append([16, Vector3(-24.4, 1.0, 7.2), 0]) # printer
	fixed.append([14, Vector3(-26, 0, 5.9), 0]) # office chair
	fixed.append([17, Vector3(-29.05, 0, 1.6), 90]) # filing cabinets
	fixed.append([17, Vector3(-29.05, 0, 2.4), 90])
	fixed.append([48, Vector3(-14.2, 0, -9.2), 0]) # pallets
	fixed.append([48, Vector3(-15.5, 0, -9.2), 0])
	fixed.append([15, Vector3(-28.8, 0, 9.0), 0]) # plant
	fixed.append([8, Vector3(-22.5, 0, 7.8), 0]) # water cooler
	fixed.append([9, Vector3(-28.6, 0, -6.0), 0]) # tire
	fixed.append([1, Vector3(-20.7, 0.9, 2.0), 0]) # packing table boxes
	fixed.append([47, Vector3(-19.3, 0.9, 2.0), 0])

	# --- floor markings: main aisle, loading bay, staging pad, rack aisles
	marks.append([Rect2(-3.55, -29.5, 0.16, 59.0), hud_yellow])
	marks.append([Rect2(3.39, -29.5, 0.16, 59.0), hud_yellow])
	marks.append([Rect2(12, -9.2, 16, 0.16), hud_yellow])
	marks.append([Rect2(12, 9.04, 16, 0.16), hud_yellow])
	marks.append([Rect2(11.84, -9.2, 0.16, 18.4), hud_yellow])
	marks.append([Rect2(27.84, -9.2, 0.16, 18.4), hud_yellow])
	marks.append([Rect2(11.5, -29.3, 16.5, 0.16), amber])
	marks.append([Rect2(11.5, -11.4, 16.5, 0.16), amber])
	marks.append([Rect2(11.5, -29.3, 0.16, 17.9), amber])
	marks.append([Rect2(27.85, -29.3, 0.16, 17.9), amber])
	marks.append([Rect2(16.0, -24.1, 8.0, 0.14), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(16.0, -16.0, 8.0, 0.14), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(16.0, -24.1, 0.14, 8.1), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(23.9, -24.1, 0.14, 8.1), Color(0.95, 0.55, 0.2)])
	# Painted "H" inside the hunter spawn ring.
	marks.append([Rect2(17.6, -21.7, 0.35, 3.4), Color(0.95, 0.78, 0.3)])
	marks.append([Rect2(22.05, -21.7, 0.35, 3.4), Color(0.95, 0.78, 0.3)])
	marks.append([Rect2(17.6, -20.15, 4.8, 0.35), Color(0.95, 0.78, 0.3)])
	for rz: float in rack_z:
		marks.append([Rect2(-27.7, rz - 0.84, 13.2, 0.12), hud_yellow])
		marks.append([Rect2(-27.7, rz + 0.72, 13.2, 0.12), hud_yellow])
	marks.append([Rect2(-29.7, -11.65, 6.4, 0.12), hud_yellow])

	# --- accent walls, pegboard and the roller door on the loading bay
	panels = [
		[Vector3(29.70, 1.35, 19.0), Vector3(0.02, 0.9, 14.0), Color(0.55, 0.72, 0.72)], # backsplash
		[Vector3(-20.0, 1.2, 29.70), Vector3(18.0, 2.0, 0.02), Color(0.34, 0.17, 0.18)], # rec accent wall
		[Vector3(20.0, 1.1, -29.70), Vector3(16.0, 1.7, 0.02), Color(0.22, 0.25, 0.28)], # staging wall
		[Vector3(-29.70, 1.25, -20.0), Vector3(0.02, 0.35, 18.0), Color(0.95, 0.75, 0.2)], # storage stripe
		[Vector3(-26.5, 1.9, -10.26), Vector3(6.4, 1.0, 0.02), Color(0.52, 0.42, 0.3)], # pegboard
		[Vector3(29.745, 1.6, 0.0), Vector3(0.008, 3.1, 8.0), Color(0.52, 0.54, 0.55)], # roller door
	]
	for sy: float in [0.55, 0.95, 1.35, 1.75, 2.15, 2.55]:
		panels.append([Vector3(29.735, sy, 0.0), Vector3(0.008, 0.06, 8.0), Color(0.4, 0.42, 0.44)])
	panels.append([Vector3(29.70, 3.22, 0.0), Vector3(0.02, 0.28, 8.4), hud_yellow])
	# Counter cabinets, pantry doors and table tops so the large furniture slabs read as furniture.
	panels.append([Vector3(28.08, 0.45, 19.0), Vector3(0.02, 0.8, 13.8), Color(0.72, 0.7, 0.62)])
	for hz: float in [13.2, 16.4, 19.6, 22.8]:
		panels.append([Vector3(28.06, 0.62, hz), Vector3(0.03, 0.04, 0.28), steel])
	panels.append([Vector3(28.9, 0.965, 19.0), Vector3(1.7, 0.03, 14.1), Color(0.6, 0.62, 0.6)])
	for pax: float in [13.0, 17.0, 21.0, 25.0]:
		panels.append([Vector3(pax - 0.79, 1.35, 28.28), Vector3(1.44, 1.95, 0.02), Color(0.6, 0.49, 0.37)])
		panels.append([Vector3(pax + 0.79, 1.35, 28.28), Vector3(1.44, 1.95, 0.02), Color(0.6, 0.49, 0.37)])
		panels.append([Vector3(pax - 0.22, 1.35, 28.26), Vector3(0.05, 0.22, 0.03), steel])
		panels.append([Vector3(pax + 0.22, 1.35, 28.26), Vector3(0.05, 0.22, 0.03), steel])
	panels.append([Vector3(16, 0.765, 16), Vector3(4.1, 0.03, 2.3), Color(0.68, 0.5, 0.3)])
	panels.append([Vector3(24, 0.965, 22), Vector3(4.1, 0.03, 1.7), Color(0.72, 0.74, 0.75)])
	panels.append([Vector3(-20, 0.715, 20.5), Vector3(3.8, 0.03, 2.2), Color(0.5, 0.35, 0.22)])
	panels.append([Vector3(-20, 0.735, 20.5), Vector3(2.6, 0.01, 0.4), Color(0.48, 0.16, 0.18)])

	# --- high strip windows on all outer walls (the loading bay keeps its roller door)
	windows = [
		[Vector3(20, 2.9, 29.69), Vector3(13, 1.0, 0.06), 180.0],
		[Vector3(-20, 2.9, 29.69), Vector3(13, 1.0, 0.06), 180.0],
		[Vector3(0, 2.9, 29.69), Vector3(14, 1.0, 0.06), 180.0],
		[Vector3(-20, 2.9, -29.69), Vector3(13, 1.0, 0.06), 0.0],
		[Vector3(20, 2.9, -29.69), Vector3(13, 1.0, 0.06), 0.0],
		[Vector3(0, 2.9, -29.69), Vector3(14, 1.0, 0.06), 0.0],
		[Vector3(29.69, 2.9, 20), Vector3(13, 1.0, 0.06), 270.0],
		[Vector3(29.69, 2.9, -20), Vector3(13, 1.0, 0.06), 270.0],
		[Vector3(-29.69, 2.9, 20), Vector3(13, 1.0, 0.06), 90.0],
		[Vector3(-29.69, 2.9, 0), Vector3(14, 1.0, 0.06), 90.0],
		[Vector3(-29.69, 2.9, -20), Vector3(13, 1.0, 0.06), 90.0],
	]

	# --- exposed roof trusses and hanging lamps
	for bz: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		beams.append([Vector3(0, 4.12, bz), Vector3(59.6, 0.18, 0.22), steel_dark])
	for bx: float in [-20.0, -6.0, 6.0, 20.0]:
		beams.append([Vector3(bx, 4.28, 0.0), Vector3(0.16, 0.14, 59.6), steel_dark])
	hang = [
		[Vector3(20, 2.9, 20), warm, 12.0, 1.6],
		[Vector3(26, 2.9, 13.5), warm, 8.0, 1.2],
		[Vector3(-20, 2.9, 20), warm, 12.0, 1.6],
		[Vector3(-13, 2.9, 14), purple, 6.0, 1.0],
		[Vector3(-20, 2.9, -16), cool, 11.0, 1.5],
		[Vector3(-20, 2.9, -26), cool, 11.0, 1.4],
		[Vector3(-26, 2.7, -10.7), amber, 6.0, 1.1],
		[Vector3(0, 2.9, -24), warm, 13.0, 1.5],
		[Vector3(0, 2.9, -8), warm, 13.0, 1.5],
		[Vector3(0, 2.9, 8), warm, 13.0, 1.5],
		[Vector3(0, 2.9, 24), warm, 13.0, 1.5],
		[Vector3(20, 2.9, 0), cool, 12.0, 1.5],
		[Vector3(20, 2.9, -20), warm, 13.0, 1.6],
		[Vector3(27.5, 2.8, -26), amber, 8.0, 1.2],
		[Vector3(-20, 2.9, 0), warm, 12.0, 1.5],
		[Vector3(-26, 2.75, 7.2), warm, 7.0, 1.2],
	]

	# --- room signs mounted above the door frames and on the long walls
	signs = [
		[Vector3(20, 3.45, 10.26), 0.0, "BREAK ROOM", 2.8, Color(0.1, 0.3, 0.28)],
		[Vector3(10.26, 3.45, 20), 90.0, "BREAK ROOM", 2.8, Color(0.1, 0.3, 0.28)],
		[Vector3(-20, 3.45, 10.26), 0.0, "REC ROOM", 2.4, Color(0.36, 0.12, 0.14)],
		[Vector3(-10.26, 3.45, 20), 270.0, "REC ROOM", 2.4, Color(0.36, 0.12, 0.14)],
		[Vector3(-20, 3.45, -10.26), 180.0, "STORAGE", 2.4, Color(0.2, 0.22, 0.2)],
		[Vector3(-10.26, 3.45, -20), 270.0, "STORAGE", 2.4, Color(0.2, 0.22, 0.2)],
		[Vector3(29.70, 2.5, -9.0), 270.0, "LOADING BAY 1", 3.0, Color(0.42, 0.25, 0.08)],
		[Vector3(20, 3.7, -29.70), 0.0, "HUNTER STAGING", 3.2, Color(0.3, 0.1, 0.1)],
		[Vector3(-29.70, 2.5, 8.5), 90.0, "DISPATCH", 2.4, Color(0.1, 0.16, 0.3)],
	]

	return {
		"name": "Warehouse Block",
		"desc": "Break room, rec room, pallet racks and a loading dock under one roof.",
		"outside_name": "Warehouse floor",
		"half": 30.0, "seed": 20261208, "wall_h": 4.0,
		"floor_color": concrete, "wall_color": Color(0.84, 0.82, 0.75),
		"wainscot_color": Color(0.36, 0.45, 0.46), "trim_color": Color(0.17, 0.19, 0.2),
		"sky_top": Color(0.35, 0.55, 0.85), "sky_horizon": Color(0.75, 0.82, 0.9),
		"sun_rot": Vector3(-55, -35, 0), "sun_color": Color(1.0, 0.96, 0.88),
		"prop_spawn": Vector3(0, 1, 2), "hunter_spawn": Vector3(20, 1, -20),
		"tints": [
			[Rect2(-30, 10, 20, 20), Color(0.44, 0.31, 0.21)], # rec room boards
			[Rect2(-30, -30, 20, 20), Color(0.35, 0.36, 0.37)], # storage concrete
			[Rect2(10, -30, 20, 20), Color(0.44, 0.2, 0.18)], # hunter staging
			[Rect2(-30, -10, 20, 20), Color(0.4, 0.41, 0.41)], # west bay
			[Rect2(10, -10, 20, 20), Color(0.49, 0.48, 0.45)], # loading bay
			[Rect2(-10, -30, 20, 60), Color(0.47, 0.46, 0.43)], # central aisle
		],
		"checker": [[Rect2(10, 10, 20, 20), 2.0, Color(0.76, 0.75, 0.7), Color(0.46, 0.55, 0.52)]],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"fixed_decoys": fixed,
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"beams": beams,
		"hang_lights": hang,
		"signs": signs,
		"doorways": doorways,
		"rooms": [
			[Rect2(10, 10, 20, 20), 12, [32, 33, 46, 19, 20, 6, 1, 13, 15, 53]], # break room
			[Rect2(-30, 10, 20, 20), 12, [4, 15, 19, 20, 29, 10, 11, 16, 33, 6, 1, 7]], # rec room
			[Rect2(-30, -30, 20, 20), 4, [0, 1, 2, 13, 47, 49, 50, 48]], # storage aisles
			[Rect2(-10, -30, 20, 60), 12, [0, 1, 2, 3, 9, 13, 47, 48, 49, 50]], # central aisle
			[Rect2(10, -10, 20, 20), 6, [0, 1, 2, 3, 9, 47, 48, 49, 50]], # loading bay
			[Rect2(10, -30, 20, 20), 6, [0, 1, 2, 3, 47, 48, 49, 50]], # hunter staging
			[Rect2(-30, -10, 20, 20), 6, [0, 1, 2, 9, 3, 47, 48, 49]], # west bay
		],
		"room_names": [
			[Rect2(10, 10, 20, 20), "Break room", -1.0, 10.0],
			[Rect2(-30, 10, 20, 20), "Rec room", -1.0, 10.0],
			[Rect2(-30, -30, 20, 20), "Storage room", -1.0, 10.0],
			[Rect2(10, -30, 20, 20), "Hunter staging", -1.0, 10.0],
			[Rect2(-30, -10, 20, 20), "West bay", -1.0, 10.0],
			[Rect2(10, -10, 20, 20), "Loading bay", -1.0, 10.0],
			[Rect2(-10, -30, 20, 60), "Central aisle", -1.0, 10.0],
		],
		"lights": [
			[Vector3(27.8, 2.1, 23), Color(1.0, 0.55, 0.3), 5.0],
			[Vector3(-11.2, 2.3, 13.7), Color(0.7, 0.35, 1.0), 4.5],
			[Vector3(-11.3, 2.3, -18.5), Color(1.0, 0.7, 0.35), 5.0],
			[Vector3(28.5, 2.2, -6), Color(0.5, 0.75, 1.0), 5.0],
			[Vector3(11.5, 2.2, -28), Color(1.0, 0.4, 0.25), 4.5],
			[Vector3(-28.8, 2.2, 7), Color(1.0, 0.85, 0.65), 4.5],
		],
	}


# ---------------------------------------------------------------- map 1: Office

static func _def_office() -> Dictionary:
	var walls := [
		# reception (hunters start here), door in the middle
		Vector4(-13, -16, 22, 0.4), Vector4(13, -16, 22, 0.4),
		# conference room (east), door at z -7..-3
		Vector4(14, -11.5, 0.4, 9), Vector4(14, -0.5, 0.4, 5), Vector4(19, 2, 10, 0.4),
		# storage (west)
		Vector4(-14, -11.5, 0.4, 9), Vector4(-14, -0.5, 0.4, 5), Vector4(-19, 2, 10, 0.4),
		# break room (north-west), door at z 14..18
		Vector4(-14, 11, 0.4, 6), Vector4(-14, 21, 0.4, 6), Vector4(-19, 8, 10, 0.4),
		# server room (north-east)
		Vector4(14, 11, 0.4, 6), Vector4(14, 21, 0.4, 6), Vector4(19, 8, 10, 0.4),
	]
	var partition := Color(0.45, 0.5, 0.62)
	var desk := Color(0.75, 0.68, 0.55)
	var blocks := [
		{"r": Vector4(-8, -20, 4, 1), "h": 1.1, "color": desk, "top": [18, 16], "n": 2}, # reception desk
		{"r": Vector4(19, -7, 6, 2.2), "h": 0.75, "color": Color(0.35, 0.25, 0.18), "top": [18, 16], "n": 3}, # conference table
		{"r": Vector4(-23, 16, 1, 8), "h": 0.95, "color": Color(0.85, 0.85, 0.82), "top": [12, 13], "n": 3}, # break room counter
		{"r": Vector4(-22, -12, 0.8, 7), "h": 2.4, "color": METAL_SHELF, "top": [1, 13], "n": 3}, # storage shelves
		{"r": Vector4(-18, -12, 0.8, 7), "h": 2.4, "color": METAL_SHELF, "top": [1, 0], "n": 2},
		{"r": Vector4(0, 17, 3, 1.2), "h": 0.45, "color": Color(0.35, 0.25, 0.18), "top": [13, 18], "n": 1}, # lounge coffee table
	]
	# Cubicle farm: 4 x 3 cubicles, each with low partitions and a desk.
	for cx: float in [-9.0, -3.0, 3.0, 9.0]:
		for cz: float in [-9.0, -3.0, 3.0]:
			blocks.append({"r": Vector4(cx, cz - 2.0, 4.4, 0.12), "h": 1.4, "color": partition})
			blocks.append({"r": Vector4(cx - 2.2, cz, 0.12, 4.0), "h": 1.4, "color": partition})
			blocks.append({"r": Vector4(cx + 0.2, cz - 1.45, 3.0, 0.8), "h": 0.75, "color": desk, "top": [18, 18, 16, 13], "n": 2})
	return {
		"name": "Office",
		"desc": "Cubicle farm, conference room, server room and break room.",
		"outside_name": "Office floor",
		"half": 24.0, "seed": 777, "wall_h": 3.4,
		"floor_color": Color(0.36, 0.4, 0.48), "wall_color": Color(0.88, 0.87, 0.84),
		"sky_top": Color(0.2, 0.3, 0.55), "sky_horizon": Color(0.85, 0.65, 0.5),
		"sun_rot": Vector3(-35, 60, 0), "sun_color": Color(1.0, 0.82, 0.62),
		"prop_spawn": Vector3(0, 1, 13), "hunter_spawn": Vector3(0, 1, -20),
		"tints": [
			[Rect2(-24, -24, 48, 8), Color(0.55, 0.48, 0.4)], # reception
			[Rect2(14, -16, 10, 18), Color(0.4, 0.3, 0.25)], # conference
			[Rect2(-24, 8, 10, 16), Color(0.8, 0.8, 0.76)], # break room
			[Rect2(14, 8, 10, 16), Color(0.25, 0.27, 0.3)], # server room
			[Rect2(-12, 10, 24, 14), Color(0.45, 0.32, 0.3)], # lounge carpet
		],
		"walls": walls,
		"blocks": blocks,
		"rooms": [
			[Rect2(-12, -12, 24, 18), 30, [14, 14, 6, 17, 15, 8, 1, 16]], # cubicle farm
			[Rect2(14, -16, 10, 18), 12, [14, 14, 15, 8, 6]], # conference
			[Rect2(-24, -16, 10, 18), 20, [0, 1, 2, 13, 17, 3]], # storage
			[Rect2(-24, 8, 10, 16), 15, [5, 8, 6, 20, 19, 15, 21]], # break room
			[Rect2(14, 8, 10, 16), 14, [22, 22, 22, 17, 1, 0]], # server room
			[Rect2(-12, 10, 24, 14), 18, [10, 11, 15, 20, 4, 19]], # lounge
			[Rect2(-24, -24, 48, 8), 6, [15, 8, 6, 14]], # reception
		],
		"room_names": [
			[Rect2(-12, -12, 24, 18), "Cubicle farm", -1.0, 10.0],
			[Rect2(14, -16, 10, 18), "Conference room", -1.0, 10.0],
			[Rect2(-24, -16, 10, 18), "Storage room", -1.0, 10.0],
			[Rect2(-24, 8, 10, 16), "Break room", -1.0, 10.0],
			[Rect2(14, 8, 10, 16), "Server room", -1.0, 10.0],
			[Rect2(-12, 10, 24, 14), "Lounge", -1.0, 10.0],
			[Rect2(-24, -24, 48, 8), "Reception", -1.0, 10.0],
		],
		"lights": [
			[Vector3(19, 2.8, 16), Color(0.3, 1.0, 0.5), 9.0],
			[Vector3(-19, 2.8, 16), Color(1.0, 0.9, 0.7), 9.0],
		],
	}

# ---------------------------------------------------------------- map 2: House

static func _def_house() -> Dictionary:
	var wall := Color(0.9, 0.86, 0.78)
	var wood := Color(0.6, 0.44, 0.28)
	var wood_dark := Color(0.4, 0.28, 0.18)
	var wood_floor := Color(0.62, 0.47, 0.34)
	var desk := Color(0.72, 0.62, 0.46)
	var fence := Color(0.45, 0.32, 0.2)
	var stone := Color(0.64, 0.62, 0.57)
	var roof_col := Color(0.58, 0.56, 0.52)
	var shed_col := Color(0.36, 0.28, 0.22)
	var trim := Color(0.3, 0.24, 0.18)
	var dining := PropLibrary.id_of("Dining Table")
	var wardrobe := PropLibrary.id_of("Wardrobe")
	var nightstand := PropLibrary.id_of("Nightstand")
	var armchair := PropLibrary.id_of("Armchair")
	var stove := PropLibrary.id_of("Stove")
	var kitchen_sink := PropLibrary.id_of("Kitchen Sink")
	var flower_pot := PropLibrary.id_of("Flower Pot")
	var gnome := PropLibrary.id_of("Garden Gnome")
	var barbecue := PropLibrary.id_of("Barbecue")
	var car := PropLibrary.id_of("Car")
	var walls := [
		# Outer shell: garden door west (z -2..2), hall + bedroom doors to the garage south.
		Vector4(0, -10, 24, 0.4), Vector4(12, 0, 0.4, 20),
		Vector4(-12, -6, 0.4, 8), Vector4(-12, 6, 0.4, 8),
		Vector4(-7, 10, 10, 0.4), Vector4(3, 10, 2, 0.4), Vector4(9.5, 10, 5, 0.4),
		# Central hall walls: 2 m doors at z -4..-2 and z 6..8 (used on both floors).
		Vector4(2, -7, 0.4, 6), Vector4(2, 2, 0.4, 8), Vector4(2, 9, 0.4, 2),
		Vector4(-2, -7, 0.4, 6), Vector4(-2, 2, 0.4, 8), Vector4(-2, 9, 0.4, 2),
		# Room dividers between the north and south rooms.
		Vector4(-7, 2, 10, 0.4), Vector4(7, 2, 10, 0.4),
	]
	var blocks := []
	var platforms := []
	var ramps: Array = []
	var fixed: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var doorways: Array = []
	var lights: Array = []
	var ceiling: Array = []

	# --- garden fence with a west gate, gate leaves leaning open, raised beds and the shed
	blocks.append({"r": Vector4(-21, -6.75, 0.25, 10.5), "h": 1.3, "color": fence})
	blocks.append({"r": Vector4(-21, 6.75, 0.25, 10.5), "h": 1.3, "color": fence})
	blocks.append({"r": Vector4(-16.5, -12, 9, 0.25), "h": 1.3, "color": fence})
	blocks.append({"r": Vector4(-16.5, 12, 9, 0.25), "h": 1.3, "color": fence})
	blocks.append({"r": Vector4(-20.2, -1.55, 1.5, 0.12), "h": 1.15, "color": fence})
	blocks.append({"r": Vector4(-20.2, 1.55, 1.5, 0.12), "h": 1.15, "color": fence})
	# Shed walls (hunter-side landmark in the far garden corner), 1.2 m door in the south wall.
	blocks.append({"r": Vector4(-18.3, -11.4, 4.4, 0.16), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-20.5, -9.75, 0.16, 3.3), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-16.1, -9.75, 0.16, 3.3), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-19.8, -8.1, 1.4, 0.16), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-17.0, -8.1, 1.8, 0.16), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-19.9, -9.75, 0.5, 2.4), "h": 0.85, "color": wood_dark}) # shed bench
	# Raised vegetable beds and the south flower bed.
	blocks.append({"r": Vector4(-19.0, -5.2, 3.0, 1.4), "h": 0.3, "color": Color(0.33, 0.24, 0.16)})
	blocks.append({"r": Vector4(-19.0, -2.6, 3.0, 1.4), "h": 0.3, "color": Color(0.33, 0.24, 0.16)})
	blocks.append({"r": Vector4(-16.9, 11.35, 7.6, 0.8), "h": 0.35, "color": stone})
	# Two climbing trees hide the boundary wall and give the garden some height.
	for tree: Vector2 in [Vector2(-19.8, 3.0), Vector2(-16.3, 9.9)]:
		blocks.append({"r": Vector4(tree.x, tree.y, 0.55, 0.55), "h": 5.0, "color": Color(0.42, 0.28, 0.16)})
		platforms.append({"r": Vector4(tree.x, tree.y, 5.0, 5.0), "y": 4.9, "t": 0.8, "color": Color(0.22, 0.48, 0.2)})
		platforms.append({"r": Vector4(tree.x, tree.y, 3.4, 3.4), "y": 5.7, "t": 0.8, "color": Color(0.26, 0.54, 0.24)})
		platforms.append({"r": Vector4(tree.x, tree.y, 2.2, 2.2), "y": 6.5, "t": 0.8, "color": Color(0.3, 0.58, 0.26)})

	# --- kitchen: L counter, sink/stove run, island, pantry and a dining set
	blocks.append({"r": Vector4(-6.9, -9.4, 9.2, 1.0), "h": 0.92, "color": desk})
	blocks.append({"r": Vector4(-11.3, -6.38, 1.0, 5.05), "h": 0.92, "color": desk})
	blocks.append({"r": Vector4(-6.9, -5.4, 4.0, 1.8), "h": 0.95, "color": desk})

	# --- living room: media sideboard, coffee table and the fireplace breast
	blocks.append({"r": Vector4(7, -9.35, 4.6, 0.9), "h": 0.7, "color": wood})
	blocks.append({"r": Vector4(7, -8.1, 3.0, 1.6), "h": 0.45, "color": desk})
	blocks.append({"r": Vector4(7, 1.65, 3.0, 0.5), "h": 1.05, "color": Color(0.62, 0.38, 0.3)})

	# --- bedroom dresser (on the living-room wall, clear of the garage door)
	blocks.append({"r": Vector4(7.0, 2.55, 2.6, 0.55), "h": 0.95, "color": wood})
	blocks.append({"r": Vector4(-8, 13.5, 0.3, 7.0), "h": 3.3, "color": wall})
	blocks.append({"r": Vector4(8, 13.5, 0.3, 7.0), "h": 3.3, "color": wall})
	blocks.append({"r": Vector4(-5.5, 17, 5.0, 0.3), "h": 3.3, "color": wall})
	blocks.append({"r": Vector4(5.5, 17, 5.0, 0.3), "h": 3.3, "color": wall})
	blocks.append({"r": Vector4(-7.2, 13.5, 1.2, 5.0), "h": 0.95, "color": METAL_SHELF})
	blocks.append({"r": Vector4(7.4, 14.6, 0.6, 3.0), "h": 1.1, "color": METAL_SHELF})

	# --- upper floor: side rooms, back landing, east catwalk, front balcony and the roofs
	platforms.append({"r": Vector4(-6.9, 0, 10.2, 20), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(6.9, 0, 10.2, 20), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0, -4.5, 3.6, 11), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0.8, 5.0, 2.0, 8.0), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0, 9.5, 3.6, 1.0), "y": 3.25, "t": 0.3, "color": wood_floor})
	platforms.append({"r": Vector4(0, 0, 25.2, 21.2), "y": 6.73, "t": 0.28, "color": roof_col})
	platforms.append({"r": Vector4(0, 13.5, 16.6, 7.6), "y": 3.40, "t": 0.26, "color": Color(0.4, 0.4, 0.42)})
	platforms.append({"r": Vector4(-18.3, -9.75, 4.8, 3.6), "y": 2.48, "t": 0.18, "color": Color(0.32, 0.26, 0.22)})

	# --- staircase: a wide straight flight against the west hall wall, open catwalk east of it
	ramps.append({"pos": Vector3(-1.0, 1.58, 4.95), "size": Vector3(1.6, 0.3, 8.6),
		"rot": Vector3(23, 0, 0), "color": wood_floor})
	ramps.append({"pos": Vector3(-0.27, 2.58, 4.95), "size": Vector3(0.09, 0.09, 8.6),
		"rot": Vector3(23, 0, 0), "color": wood_dark})
	ramps.append({"pos": Vector3(-1.78, 2.58, 4.95), "size": Vector3(0.09, 0.09, 8.6),
		"rot": Vector3(23, 0, 0), "color": wood_dark})
	for step in 9:
		var sz := 1.5 + step * 0.8
		var sy := 3.4 - (sz - 0.99) * 0.4245
		ramps.append({"pos": Vector3(-1.0, sy - 0.02, sz), "size": Vector3(1.6, 0.05, 0.5),
			"rot": Vector3(23, 0, 0), "color": wood_dark})
	for pz: float in [2.0, 3.5, 5.0, 6.5, 8.0]:
		var py := 3.4 - (pz - 0.99) * 0.4245
		panels.append([Vector3(-0.27, py + 0.43, pz), Vector3(0.07, 0.86, 0.07), trim])
	panels.append([Vector3(-0.27, 0.6, 9.02), Vector3(0.12, 1.2, 0.12), wood_dark])
	panels.append([Vector3(-0.27, 4.02, 0.95), Vector3(0.12, 1.24, 0.12), wood_dark])

	# --- kitchen dressing (all props sit on their counter/island/floor, never in a wall)
	fixed.append([kitchen_sink, Vector3(-3.3, 0.92, -9.4), 0])
	fixed.append([stove, Vector3(-8.6, 0.92, -9.4), 0])
	fixed.append([12, Vector3(-5.1, 0.92, -9.4), 0]) # microwave
	fixed.append([53, Vector3(-4.3, 0.92, -9.4), 0]) # coffee maker
	fixed.append([32, Vector3(-9.7, 0.92, -9.4), 0]) # cereal
	fixed.append([32, Vector3(-9.3, 0.92, -9.4), 0])
	fixed.append([33, Vector3(-6.6, 0.92, -9.4), 0]) # cans
	fixed.append([46, Vector3(-7.5, 0.92, -9.4), 0]) # lunch tray
	fixed.append([34, Vector3(-10.5, 0.92, -9.4), 0]) # watermelon
	fixed.append([53, Vector3(-11.3, 0.92, -8.3), 90])
	fixed.append([33, Vector3(-11.3, 0.92, -5.1), 90])
	fixed.append([1, Vector3(-11.3, 0.92, -4.6), 90])
	fixed.append([5, Vector3(-11.3, 0, -3.0), 90]) # fridge
	fixed.append([wardrobe, Vector3(-2.55, 0, -6.0), 270]) # pantry cupboard
	fixed.append([20, Vector3(-8.5, 0, -4.0), 0])
	fixed.append([20, Vector3(-6.9, 0, -4.0), 0])
	fixed.append([20, Vector3(-5.3, 0, -4.0), 0])
	fixed.append([dining, Vector3(-6.8, 0, 0.35), 0])
	fixed.append([19, Vector3(-8.4, 0, 0.35), 90])
	fixed.append([19, Vector3(-5.2, 0, 0.35), 270])
	fixed.append([19, Vector3(-6.8, 0, -0.4), 0])
	fixed.append([19, Vector3(-6.8, 0, 1.1), 180])
	fixed.append([46, Vector3(-7.2, 0.78, 0.35), 0])
	fixed.append([33, Vector3(-6.3, 0.78, 0.5), 0])
	fixed.append([33, Vector3(-6.0, 0.95, -5.4), 0])
	fixed.append([46, Vector3(-7.4, 0.95, -5.4), 0])
	fixed.append([15, Vector3(-2.7, 0, 1.2), 0]) # plant
	fixed.append([6, Vector3(-2.55, 0, -8.0), 0]) # bin

	# --- living room: TV wall, three-piece seating around the rug, reading nook, fireplace
	fixed.append([27, Vector3(7, 0.7, -9.35), 0]) # TV faces the room
	fixed.append([15, Vector3(5.4, 0.7, -9.35), 0])
	fixed.append([1, Vector3(8.8, 0.7, -9.35), 0])
	fixed.append([33, Vector3(8.15, 0.7, -9.35), 0])
	fixed.append([10, Vector3(7, 0, -6.0), 180]) # couch faces the TV
	fixed.append([armchair, Vector3(4.0, 0, -7.7), 90])
	fixed.append([armchair, Vector3(10.0, 0, -7.7), 270])
	fixed.append([30, Vector3(7, 0, -7.85), 0]) # rug
	fixed.append([29, Vector3(7, 0.45, -8.1), 0])
	fixed.append([33, Vector3(7.95, 0.45, -8.1), 0])
	fixed.append([46, Vector3(6.1, 0.45, -8.1), 0])
	fixed.append([28, Vector3(11.55, 0, 0.5), 270]) # bookshelf
	fixed.append([armchair, Vector3(9.6, 0, -0.4), 270])
	fixed.append([11, Vector3(8.4, 0, -1.4), 0])
	fixed.append([7, Vector3(3.3, 0, 1.55), 180]) # console
	fixed.append([29, Vector3(3.3, 0.9, 1.55), 0])
	fixed.append([15, Vector3(2.7, 0, -9.1), 0])
	fixed.append([15, Vector3(11.3, 0, -9.4), 0])
	fixed.append([8, Vector3(11.45, 0, -8.6), 0])
	fixed.append([1, Vector3(6.2, 1.18, 1.5), 0]) # mantel boxes
	fixed.append([33, Vector3(7.8, 1.18, 1.5), 0])

	# --- bathroom: tub, toilet, basin, washer pair, shower corner and linen shelf
	fixed.append([24, Vector3(-9.7, 0, 9.15), 0]) # bath
	fixed.append([25, Vector3(-11.3, 0, 4.6), 90]) # toilet
	fixed.append([26, Vector3(-11.3, 0, 6.6), 90]) # basin
	fixed.append([21, Vector3(-4.6, 0, 9.2), 180]) # washers
	fixed.append([21, Vector3(-3.7, 0, 9.2), 180])
	fixed.append([32, Vector3(-4.35, 1.58, 9.62), 0])
	fixed.append([32, Vector3(-3.75, 1.58, 9.62), 0])
	fixed.append([30, Vector3(-7.4, 0, 7.4), 0]) # bath mat
	fixed.append([6, Vector3(-2.7, 0, 9.1), 0])
	fixed.append([6, Vector3(-3.0, 0, 7.7), 0]) # laundry basket
	fixed.append([33, Vector3(-2.45, 1.47, 3.05), 0]) # shower bottles
	fixed.append([13, Vector3(-2.45, 1.47, 3.45), 0])
	fixed.append([15, Vector3(-2.7, 0, 5.0), 0])

	# --- bedroom: bed, nightstands, wardrobe, desk, dresser and soft furnishings
	fixed.append([23, Vector3(10.9, 0, 7.5), 270])
	fixed.append([nightstand, Vector3(11.35, 0, 6.2), 270])
	fixed.append([nightstand, Vector3(11.35, 0, 8.8), 270])
	fixed.append([29, Vector3(11.35, 0.62, 6.2), 0])
	fixed.append([29, Vector3(11.35, 0.62, 8.8), 0])
	fixed.append([wardrobe, Vector3(2.7, 0, 4.1), 90])
	fixed.append([43, Vector3(4.0, 0, 3.4), 0]) # desk
	fixed.append([19, Vector3(4.0, 0, 4.3), 180])
	fixed.append([18, Vector3(4.0, 0.75, 3.4), 0])
	fixed.append([30, Vector3(8.7, 0, 7.5), 0])
	fixed.append([15, Vector3(2.7, 0, 9.2), 0])
	fixed.append([15, Vector3(11.2, 0, 3.0), 0])
	fixed.append([6, Vector3(3.2, 0, 9.3), 0])
	fixed.append([29, Vector3(7.0, 0.95, 2.55), 0])
	fixed.append([1, Vector3(6.2, 0.95, 2.55), 0])
	fixed.append([33, Vector3(7.8, 0.95, 2.55), 0])

	# --- hallway: runner, bench, coat wall, console and plants
	fixed.append([37, Vector3(1.45, 0, 8.9), 270])
	fixed.append([1, Vector3(1.55, 0, 7.6), 0])
	fixed.append([1, Vector3(1.3, 0, 7.9), 0])
	fixed.append([7, Vector3(0, 0, -9.5), 0])
	fixed.append([29, Vector3(0, 0.9, -9.5), 0])
	fixed.append([1, Vector3(0.6, 0.9, -9.5), 0])
	fixed.append([15, Vector3(-1.4, 0, -8.9), 0])
	fixed.append([15, Vector3(1.5, 0, -2.0), 0])

	# --- garage: car, workbench, shelf, tyres, drums, crates and paint
	fixed.append([car, Vector3(4.5, 0, 13.6), 0])
	fixed.append([50, Vector3(-7.2, 0.95, 12.2), 0])
	fixed.append([13, Vector3(-7.2, 0.95, 13.1), 0])
	fixed.append([33, Vector3(-7.2, 0.95, 14.0), 0])
	fixed.append([1, Vector3(-7.2, 0.95, 14.8), 0])
	fixed.append([50, Vector3(7.4, 1.1, 14.6), 0])
	fixed.append([33, Vector3(7.4, 1.1, 13.8), 0])
	fixed.append([2, Vector3(-5.6, 0, 11.2), 0])
	fixed.append([2, Vector3(-4.8, 0, 11.2), 0])
	fixed.append([9, Vector3(-6.9, 0, 16.4), 0])
	fixed.append([9, Vector3(-6.9, 0.3, 16.4), 0])
	fixed.append([9, Vector3(-5.9, 0, 16.4), 0])
	fixed.append([0, Vector3(2.4, 0, 11.0), 0])
	fixed.append([0, Vector3(2.4, 1.0, 11.0), 0])
	fixed.append([13, Vector3(3.4, 0, 16.3), 0])
	fixed.append([13, Vector3(3.0, 0, 15.5), 0])
	fixed.append([2, Vector3(6.9, 0, 16.3), 0])
	fixed.append([54, Vector3(-2.7, 0, 10.7), 0]) # extinguisher by the house door

	# --- garden: shed tools, vegetable beds, patio set, barbecue and flowers
	fixed.append([50, Vector3(-19.9, 0.85, -10.4), 0])
	fixed.append([13, Vector3(-19.9, 0.85, -9.4), 0])
	fixed.append([34, Vector3(-19.8, 0.3, -5.2), 0])
	fixed.append([flower_pot, Vector3(-18.4, 0.3, -5.2), 0])
	fixed.append([gnome, Vector3(-19.8, 0.3, -2.6), 0])
	fixed.append([dining, Vector3(-16.6, 0, 7.0), 90])
	fixed.append([19, Vector3(-17.7, 0, 7.0), 90])
	fixed.append([19, Vector3(-15.5, 0, 7.0), 270])
	fixed.append([19, Vector3(-16.6, 0, 5.9), 0])
	fixed.append([19, Vector3(-16.6, 0, 8.1), 180])
	fixed.append([barbecue, Vector3(-19.6, 0, 6.8), 90])
	fixed.append([37, Vector3(-13.1, 0, 5.5), 270])
	fixed.append([flower_pot, Vector3(-19.6, 0.35, 11.35), 0])
	fixed.append([flower_pot, Vector3(-16.7, 0.35, 11.35), 0])
	fixed.append([flower_pot, Vector3(-14.0, 0, 10.5), 0])
	fixed.append([gnome, Vector3(-13.2, 0, 4.2), 0])
	fixed.append([15, Vector3(-13.0, 0, -2.5), 0])
	fixed.append([15, Vector3(-20.4, 0, 2.5), 0])
	fixed.append([38, Vector3(-15.5, 0, -5.5), 0]) # old tree stump seat

	# --- upstairs study: desk wall, bookshelves, reading pair, map and blackboard
	fixed.append([43, Vector3(-6.5, 3.4, -9.1), 0])
	fixed.append([19, Vector3(-6.5, 3.4, -8.2), 180])
	fixed.append([18, Vector3(-6.8, 4.15, -9.1), 0])
	fixed.append([16, Vector3(-6.2, 4.15, -9.1), 0])
	fixed.append([43, Vector3(-11.1, 3.4, -6.8), 90])
	fixed.append([19, Vector3(-10.2, 3.4, -6.8), 270])
	fixed.append([18, Vector3(-11.1, 4.15, -6.8), 90])
	fixed.append([28, Vector3(-10.3, 3.4, -9.5), 0])
	fixed.append([28, Vector3(-9.1, 3.4, -9.5), 0])
	fixed.append([28, Vector3(-3.5, 3.4, -9.5), 0])
	fixed.append([28, Vector3(-11.55, 3.4, -3.4), 90])
	fixed.append([28, Vector3(-11.55, 3.4, 3.4), 90])
	fixed.append([28, Vector3(-9.8, 3.4, 2.0), 180])
	fixed.append([28, Vector3(-4.2, 3.4, 2.0), 0])
	fixed.append([armchair, Vector3(-10.3, 3.4, 5.5), 90])
	fixed.append([armchair, Vector3(-4.6, 3.4, 8.7), 270])
	fixed.append([7, Vector3(-7.4, 3.4, 5.8), 0])
	fixed.append([29, Vector3(-7.4, 4.3, 5.8), 0])
	fixed.append([11, Vector3(-4.0, 3.4, 5.0), 0])
	fixed.append([44, Vector3(-8.2, 3.4, 8.8), 0])
	fixed.append([30, Vector3(-7.0, 3.4, -5.0), 0])
	fixed.append([30, Vector3(-7.0, 3.4, 6.5), 0])
	fixed.append([15, Vector3(-2.7, 3.4, -9.0), 0])
	fixed.append([15, Vector3(-11.3, 3.4, 8.8), 0])
	fixed.append([17, Vector3(-2.55, 3.4, -7.8), 270])
	fixed.append([17, Vector3(-2.55, 3.4, 3.0), 270])

	# --- upstairs bedroom: two beds, wardrobes, desk and dresser
	fixed.append([23, Vector3(10.9, 3.4, -5.0), 270])
	fixed.append([nightstand, Vector3(11.35, 3.4, -6.6), 270])
	fixed.append([nightstand, Vector3(11.35, 3.4, -3.4), 270])
	fixed.append([29, Vector3(11.35, 4.02, -6.6), 0])
	fixed.append([29, Vector3(11.35, 4.02, -3.4), 0])
	fixed.append([30, Vector3(8.7, 3.4, -5.0), 0])
	fixed.append([wardrobe, Vector3(2.7, 3.4, -8.8), 90])
	fixed.append([wardrobe, Vector3(2.7, 3.4, 4.6), 90])
	fixed.append([23, Vector3(7.0, 3.4, 8.9), 180])
	fixed.append([nightstand, Vector3(5.7, 3.4, 9.2), 180])
	fixed.append([nightstand, Vector3(8.3, 3.4, 9.2), 180])
	fixed.append([29, Vector3(5.7, 4.02, 9.2), 0])
	fixed.append([43, Vector3(4.2, 3.4, 2.6), 0])
	fixed.append([19, Vector3(4.2, 3.4, 3.5), 180])
	fixed.append([18, Vector3(4.2, 4.15, 2.6), 0])
	fixed.append([15, Vector3(2.8, 3.4, 9.0), 0])
	fixed.append([15, Vector3(11.3, 3.4, 1.5), 0])
	fixed.append([6, Vector3(3.1, 3.4, 9.2), 0])
	fixed.append([30, Vector3(7.3, 3.4, 7.6), 0])
	fixed.append([28, Vector3(11.55, 3.4, 2.6), 270])
	fixed.append([37, Vector3(9.0, 3.4, -5.0), 90]) # bench at the foot of the bed
	fixed.append([15, Vector3(2.8, 3.4, -1.0), 0])

	# --- upstairs landing: console, bench, runner rugs and plants
	fixed.append([7, Vector3(0, 3.4, -9.5), 0])
	fixed.append([15, Vector3(-1.4, 3.4, -8.9), 0])
	fixed.append([29, Vector3(0, 4.3, -9.5), 0])
	fixed.append([37, Vector3(1.3, 3.4, -4.5), 270])
	fixed.append([30, Vector3(0.7, 3.4, -6.5), 90])
	fixed.append([30, Vector3(0.7, 3.4, -2.5), 90])

	# --- floor overlays: checker tiles, hall runners, garden stone, garage parking
	marks.append([Rect2(0.05, -9.2, 1.5, 18.4), Color(0.46, 0.16, 0.18)])
	marks.append([Rect2(-0.03, -9.2, 0.08, 18.4), Color(0.78, 0.64, 0.34)])
	marks.append([Rect2(1.55, -9.2, 0.08, 18.4), Color(0.78, 0.64, 0.34)])
	marks.append([Rect2(0.05, -9.2, 1.5, 10.0), Color(0.46, 0.16, 0.18), 3.434]) # upper landing
	marks.append([Rect2(0.05, 1.2, 1.5, 7.4), Color(0.46, 0.16, 0.18), 3.434]) # catwalk
	marks.append([Rect2(-0.03, -9.2, 0.08, 10.0), Color(0.78, 0.64, 0.34), 3.434])
	marks.append([Rect2(1.55, -9.2, 0.08, 10.0), Color(0.78, 0.64, 0.34), 3.434])
	marks.append([Rect2(-0.03, 1.2, 0.08, 7.4), Color(0.78, 0.64, 0.34), 3.434])
	marks.append([Rect2(1.55, 1.2, 0.08, 7.4), Color(0.78, 0.64, 0.34), 3.434])
	marks.append([Rect2(-21, -0.8, 9.0, 1.6), stone]) # gate-to-house path
	marks.append([Rect2(-17.2, 0.8, 1.6, 3.4), stone]) # path to the patio
	marks.append([Rect2(-18.9, 4.2, 6.2, 5.4), stone]) # patio
	marks.append([Rect2(3.0, 10.9, 0.12, 5.6), Color(0.9, 0.75, 0.25)]) # parking lines
	marks.append([Rect2(6.0, 10.9, 0.12, 5.6), Color(0.9, 0.75, 0.25)])
	marks.append([Rect2(3.35, 11.3, 2.3, 4.8), Color(0.24, 0.24, 0.23)]) # oil stain
	marks.append([Rect2(5.4, 0.75, 3.2, 0.65), Color(0.36, 0.34, 0.32)]) # hearth
	marks.append([Rect2(-4.6, 2.2, 2.4, 2.4), stone]) # shower tray
	marks.append([Rect2(-19.7, -11.4, 4.4, 3.3), Color(0.4, 0.4, 0.42)]) # shed floor

	# --- wall panels: cabinet faces, tiling, panelling, art, glass and roof trim
	panels.append([Vector3(-6.9, 1.18, -9.76), Vector3(9.0, 0.52, 0.03), Color(0.55, 0.7, 0.67)])
	panels.append([Vector3(-6.9, 0.46, -8.88), Vector3(9.0, 0.62, 0.04), Color(0.6, 0.48, 0.36)])
	panels.append([Vector3(-10.78, 0.46, -6.38), Vector3(0.04, 0.62, 5.0), Color(0.6, 0.48, 0.36)])
	for ux: float in [-10.9, -9.95, -9.0, -8.05, -7.1, -6.15]:
		panels.append([Vector3(ux, 2.15, -9.76), Vector3(0.86, 0.64, 0.03), Color(0.55, 0.42, 0.3)])
		panels.append([Vector3(ux + 0.3, 2.12, -9.73), Vector3(0.16, 0.03, 0.03), Color(0.2, 0.2, 0.2)])
	for sx: float in [-10.5, -9.1, -7.7, -6.3, -4.9, -3.5]:
		panels.append([Vector3(sx, 0.46, -8.86), Vector3(0.02, 0.6, 0.03), Color(0.36, 0.28, 0.2)])
		panels.append([Vector3(sx + 0.28, 0.62, -8.85), Vector3(0.16, 0.03, 0.03), Color(0.24, 0.24, 0.24)])
	panels.append([Vector3(-3.3, 1.55, -9.72), Vector3(1.8, 0.04, 0.28), wood])
	panels.append([Vector3(-3.3, 2.1, -9.72), Vector3(1.8, 0.04, 0.28), wood])
	panels.append([Vector3(-6.9, 0.5, -4.48), Vector3(4.0, 0.82, 0.04), Color(0.6, 0.48, 0.36)])
	for ix: float in [-8.1, -7.1, -6.1, -5.1]:
		panels.append([Vector3(ix, 0.5, -4.45), Vector3(0.02, 0.78, 0.03), Color(0.36, 0.28, 0.2)])
		panels.append([Vector3(ix + 0.3, 0.68, -4.44), Vector3(0.16, 0.03, 0.03), Color(0.24, 0.24, 0.24)])

	panels.append([Vector3(7, 2.0, -9.76), Vector3(4.8, 2.1, 0.03), Color(0.22, 0.36, 0.36)])
	panels.append([Vector3(5.9, 1.35, -9.72), Vector3(1.6, 0.04, 0.25), wood])
	panels.append([Vector3(8.1, 1.62, -9.72), Vector3(1.4, 0.04, 0.25), wood])
	panels.append([Vector3(7, 2.1, 1.78), Vector3(2.4, 2.1, 0.04), Color(0.55, 0.35, 0.28)])
	panels.append([Vector3(7, 1.14, 1.35), Vector3(3.2, 0.08, 0.6), wood])
	panels.append([Vector3(7, 0.55, 1.385), Vector3(1.3, 0.7, 0.04), Color(0.1, 0.08, 0.07)])
	panels.append([Vector3(7, 0.42, 1.375), Vector3(1.1, 0.34, 0.02), Color(1.0, 0.5, 0.15)])
	panels.append([Vector3(7, 2.5, 1.75), Vector3(2.5, 1.0, 0.05), trim])
	panels.append([Vector3(7, 2.5, 1.72), Vector3(2.2, 0.75, 0.02), Color(0.85, 0.6, 0.35)])
	panels.append([Vector3(2.22, 2.2, -7.5), Vector3(0.04, 0.9, 1.3), trim])
	panels.append([Vector3(2.2, 2.2, -7.5), Vector3(0.02, 0.7, 1.0), Color(0.75, 0.62, 0.4)])

	panels.append([Vector3(-11.77, 0.8, 6.0), Vector3(0.03, 1.6, 7.4), Color(0.7, 0.82, 0.86)])
	panels.append([Vector3(-7, 0.8, 2.23), Vector3(9.4, 1.6, 0.03), Color(0.7, 0.82, 0.86)])
	panels.append([Vector3(-2.23, 0.8, 4.0), Vector3(0.03, 1.6, 3.6), Color(0.7, 0.82, 0.86)])
	panels.append([Vector3(-2.23, 0.8, 9.0), Vector3(0.03, 1.6, 1.6), Color(0.7, 0.82, 0.86)])
	panels.append([Vector3(-7, 0.8, 9.77), Vector3(9.4, 1.6, 0.03), Color(0.7, 0.82, 0.86)])
	for barm in [[Vector3(-11.76, 1.62, 6.0), Vector3(0.03, 0.06, 7.4)],
			[Vector3(-7, 1.62, 2.24), Vector3(9.4, 0.06, 0.03)],
			[Vector3(-2.24, 1.62, 6.0), Vector3(0.03, 0.06, 7.4)],
			[Vector3(-7, 1.62, 9.76), Vector3(9.4, 0.06, 0.03)]]:
		panels.append([barm[0], barm[1], Color(0.42, 0.58, 0.68)])
	panels.append([Vector3(-11.76, 1.75, 6.6), Vector3(0.03, 1.0, 0.8), trim])
	panels.append([Vector3(-11.74, 1.75, 6.6), Vector3(0.02, 0.86, 0.66), Color(0.72, 0.86, 0.92)])
	panels.append([Vector3(-4.6, 1.2, 2.9), Vector3(0.04, 2.2, 1.4), Color(0.62, 0.78, 0.84)])
	panels.append([Vector3(-4.0, 1.2, 4.6), Vector3(1.2, 2.2, 0.04), Color(0.62, 0.78, 0.84)])
	panels.append([Vector3(-4.6, 2.32, 2.9), Vector3(0.06, 0.06, 1.45), METAL_SHELF])
	panels.append([Vector3(-4.0, 2.32, 4.6), Vector3(1.25, 0.06, 0.06), METAL_SHELF])
	panels.append([Vector3(-6.6, 1.5, 9.76), Vector3(1.2, 0.05, 0.05), METAL_SHELF])
	panels.append([Vector3(-6.9, 1.05, 9.73), Vector3(0.4, 0.7, 0.03), Color(0.55, 0.72, 0.62)])
	panels.append([Vector3(-6.4, 1.05, 9.73), Vector3(0.4, 0.7, 0.03), Color(0.75, 0.55, 0.35)])
	panels.append([Vector3(-4.2, 1.55, 9.68), Vector3(1.8, 0.05, 0.3), wood])
	panels.append([Vector3(-2.45, 1.45, 3.25), Vector3(0.5, 0.04, 0.8), stone])
	panels.append([Vector3(-2.26, 1.9, 2.45), Vector3(0.05, 1.2, 0.05), METAL_SHELF])
	panels.append([Vector3(-2.26, 2.45, 2.6), Vector3(0.05, 0.05, 0.5), METAL_SHELF])
	panels.append([Vector3(-2.26, 2.4, 2.85), Vector3(0.22, 0.04, 0.22), METAL_SHELF])

	panels.append([Vector3(11.79, 2.0, 7.8), Vector3(0.02, 2.1, 3.8), Color(0.7, 0.52, 0.54)])
	panels.append([Vector3(11.76, 2.0, 7.5), Vector3(0.03, 1.5, 2.4), Color(0.55, 0.35, 0.4)])
	panels.append([Vector3(11.73, 2.9, 7.5), Vector3(0.04, 0.9, 1.4), trim])
	panels.append([Vector3(11.7, 2.9, 7.5), Vector3(0.02, 0.7, 1.15), Color(0.8, 0.7, 0.5)])
	panels.append([Vector3(-6.9, 2.0, 1.785), Vector3(9.4, 2.0, 0.03), Color(0.68, 0.74, 0.62)])
	panels.append([Vector3(1.78, 1.9, -7.0), Vector3(0.04, 0.8, 1.1), trim])
	panels.append([Vector3(1.76, 1.9, -7.0), Vector3(0.02, 0.6, 0.9), Color(0.55, 0.68, 0.78)])
	panels.append([Vector3(1.78, 1.9, 0.5), Vector3(0.04, 0.8, 1.1), trim])
	panels.append([Vector3(1.76, 1.9, 0.5), Vector3(0.02, 0.6, 0.9), Color(0.78, 0.6, 0.4)])
	panels.append([Vector3(1.76, 1.7, 8.75), Vector3(0.06, 0.06, 1.2), METAL_SHELF])
	for cz: float in [8.3, 8.65, 9.0, 9.35]:
		panels.append([Vector3(1.72, 1.78, cz), Vector3(0.06, 0.08, 0.06), METAL_SHELF])
	panels.append([Vector3(1.7, 1.35, 8.5), Vector3(0.16, 0.85, 0.35), Color(0.35, 0.42, 0.55)])
	panels.append([Vector3(1.7, 1.35, 8.95), Vector3(0.16, 0.85, 0.35), Color(0.6, 0.45, 0.28)])
	panels.append([Vector3(0, 2.0, -9.79), Vector3(1.2, 0.9, 0.03), trim])
	panels.append([Vector3(0, 2.0, -9.77), Vector3(1.0, 0.72, 0.02), Color(0.72, 0.86, 0.92)])

	panels.append([Vector3(-2.22, 5.3, -6.0), Vector3(0.03, 1.5, 2.4), Color(0.15, 0.24, 0.42)])
	panels.append([Vector3(-2.2, 5.3, -6.4), Vector3(0.02, 0.6, 0.9), Color(0.3, 0.55, 0.35)])
	panels.append([Vector3(-2.2, 5.2, -5.2), Vector3(0.02, 0.45, 0.55), Color(0.35, 0.6, 0.32)])
	panels.append([Vector3(-2.2, 5.55, -6.8), Vector3(0.02, 0.35, 0.5), Color(0.32, 0.58, 0.36)])
	panels.append([Vector3(-2.2, 5.65, -5.6), Vector3(0.02, 0.2, 0.35), Color(0.75, 0.75, 0.7)])
	panels.append([Vector3(-2.24, 5.3, -6.0), Vector3(0.04, 1.7, 2.6), trim])
	panels.append([Vector3(-11.78, 5.2, 4.0), Vector3(0.03, 1.3, 2.2), Color(0.16, 0.3, 0.24)])
	panels.append([Vector3(-11.73, 4.55, 4.0), Vector3(0.1, 0.05, 2.0), wood_dark])
	panels.append([Vector3(-7.0, 5.1, 9.78), Vector3(9.2, 1.6, 0.03), Color(0.62, 0.66, 0.55)])
	panels.append([Vector3(11.79, 4.9, -4.5), Vector3(0.02, 1.5, 2.6), Color(0.55, 0.62, 0.7)])
	panels.append([Vector3(11.75, 5.0, -5.0), Vector3(0.04, 1.1, 1.6), trim])
	panels.append([Vector3(11.72, 5.0, -5.0), Vector3(0.02, 0.85, 1.3), Color(0.7, 0.55, 0.35)])
	panels.append([Vector3(1.78, 4.9, -5.0), Vector3(0.04, 0.9, 1.2), trim])
	panels.append([Vector3(1.76, 4.9, -5.0), Vector3(0.02, 0.7, 0.95), Color(0.72, 0.86, 0.92)])

	panels.append([Vector3(-7.82, 1.7, 13.5), Vector3(0.03, 1.2, 4.6), Color(0.55, 0.45, 0.3)])
	panels.append([Vector3(-7.2, 0.93, 10.99), Vector3(1.2, 0.08, 0.04), wood_dark])
	panels.append([Vector3(7.4, 1.08, 13.1), Vector3(0.6, 0.08, 0.04), wood_dark])
	panels.append([Vector3(0, 2.9, 16.9), Vector3(6.0, 0.55, 0.04), Color(0.5, 0.52, 0.54)])
	for sy: float in [2.68, 2.82, 2.96, 3.1]:
		panels.append([Vector3(0, sy, 16.87), Vector3(6.0, 0.05, 0.03), Color(0.38, 0.4, 0.42)])
	panels.append([Vector3(-20.42, 1.4, -9.75), Vector3(0.03, 0.8, 2.2), wood_dark])
	panels.append([Vector3(0, 2.7, 9.3), Vector3(0.36, 0.1, 0.36), Color(0.95, 0.85, 0.6)])

	# Roof fascia, chimney and garage/shed trim.
	panels.append([Vector3(0, 6.78, -10.6), Vector3(25.4, 0.24, 0.14), trim])
	panels.append([Vector3(0, 6.78, 10.6), Vector3(25.4, 0.24, 0.14), trim])
	panels.append([Vector3(-12.6, 6.78, 0), Vector3(0.14, 0.24, 21.2), trim])
	panels.append([Vector3(12.6, 6.78, 0), Vector3(0.14, 0.24, 21.2), trim])
	panels.append([Vector3(9.8, 7.5, -7.0), Vector3(1.2, 1.7, 1.2), Color(0.5, 0.3, 0.24)])
	panels.append([Vector3(9.8, 8.4, -7.0), Vector3(1.4, 0.12, 1.4), trim])
	for rz: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		panels.append([Vector3(0, 6.88, rz), Vector3(25.0, 0.04, 0.12), Color(0.48, 0.46, 0.43)])
	panels.append([Vector3(0, 3.55, -10.9), Vector3(16.7, 0.18, 0.12), trim])
	panels.append([Vector3(0, 3.55, 17.3), Vector3(16.7, 0.18, 0.12), trim])
	panels.append([Vector3(-8.3, 3.55, 13.5), Vector3(0.12, 0.18, 7.6), trim])
	panels.append([Vector3(8.3, 3.55, 13.5), Vector3(0.12, 0.18, 7.6), trim])
	panels.append([Vector3(-18.3, 2.62, -11.55), Vector3(4.9, 0.14, 0.1), trim])
	panels.append([Vector3(-18.3, 2.62, -7.95), Vector3(4.9, 0.14, 0.1), trim])
	panels.append([Vector3(-20.7, 2.62, -9.75), Vector3(0.1, 0.14, 3.7), trim])
	panels.append([Vector3(-15.9, 2.62, -9.75), Vector3(0.1, 0.14, 3.7), trim])

	# Open door leaves (visual only): hall double doors, bedroom garage door and garden doors.
	panels.append([Vector3(1.89, 1.15, 9.35), Vector3(0.06, 2.3, 0.85), wood])
	panels.append([Vector3(-1.89, 1.15, 9.35), Vector3(0.06, 2.3, 0.85), wood])
	panels.append([Vector3(6.85, 1.12, 10.42), Vector3(0.06, 2.25, 0.8), wood])
	panels.append([Vector3(-11.35, 1.15, 1.86), Vector3(0.8, 2.3, 0.06), wood])
	panels.append([Vector3(-11.35, 1.15, -1.86), Vector3(0.8, 2.3, 0.06), wood])
	# Garden-door lantern and a climbing plant on the long west wall.
	panels.append([Vector3(-12.26, 2.55, 2.65), Vector3(0.2, 0.42, 0.26), Color(0.12, 0.12, 0.13)])
	panels.append([Vector3(-12.36, 2.55, 2.65), Vector3(0.08, 0.28, 0.16), Color(1.0, 0.85, 0.55)])
	panels.append([Vector3(-12.24, 2.15, 3.35), Vector3(0.03, 0.5, 0.45), Color(0.22, 0.44, 0.22)])
	panels.append([Vector3(-12.23, 2.55, 3.55), Vector3(0.03, 0.45, 0.4), Color(0.3, 0.52, 0.26)])
	panels.append([Vector3(-12.22, 2.85, 3.25), Vector3(0.02, 0.35, 0.35), Color(0.36, 0.58, 0.28)])
	panels.append([Vector3(-12.21, 2.35, 3.8), Vector3(0.02, 0.4, 0.3), Color(0.26, 0.48, 0.24)])
	panels.append([Vector3(-12.2, 2.05, 3.7), Vector3(0.02, 0.25, 0.3), Color(0.2, 0.4, 0.2)])
	panels.append([Vector3(-12.22, 2.6, 3.45), Vector3(0.02, 0.12, 0.12), Color(0.8, 0.35, 0.4)])
	panels.append([Vector3(-12.215, 2.3, 3.55), Vector3(0.02, 0.1, 0.1), Color(0.9, 0.88, 0.7)])
	panels.append([Vector3(-12.24, 0.55, 3.45), Vector3(0.3, 0.4, 0.8), wood_dark])

	# Window curtains (ground and upper).
	for cur: Array in [
			[Vector3(11.72, 1.95, -7.9), 2.0], [Vector3(11.72, 1.95, -4.9), 2.0],
			[Vector3(11.72, 1.95, -2.7), 1.9], [Vector3(11.72, 1.95, -0.3), 1.9],
			[Vector3(9.3, 1.95, 9.72), 1.8], [Vector3(11.5, 1.95, 9.72), 1.8],
			[Vector3(11.72, 4.95, -8.0), 2.0], [Vector3(11.72, 4.95, -6.0), 2.0],
			[Vector3(11.72, 4.95, -3.0), 2.0], [Vector3(11.72, 4.95, -1.0), 2.0]]:
		panels.append([cur[0], Vector3(0.08, float(cur[1]), 0.35), Color(0.85, 0.78, 0.62)])

	# Interior door trim: jamb posts, heads, the floor band and the upper infill.
	for zc: float in [-3.0, 7.0]:
		for xw: float in [-2.0, 2.0]:
			for s: float in [-1.0, 1.0]:
				panels.append([Vector3(xw, 1.45, zc + s * 1.1), Vector3(0.46, 2.9, 0.16), trim])
				panels.append([Vector3(xw, 4.5, zc + s * 1.1), Vector3(0.46, 2.2, 0.16), trim])
			panels.append([Vector3(xw, 2.95, zc), Vector3(0.46, 0.16, 2.36), trim])
			panels.append([Vector3(xw, 3.15, zc), Vector3(0.46, 0.42, 2.24), Color(0.85, 0.82, 0.75)])
			panels.append([Vector3(xw, 5.72, zc), Vector3(0.46, 0.16, 2.36), trim])
			panels.append([Vector3(xw, 6.2, zc), Vector3(0.46, 0.8, 2.24), wall])

	# Stair safety rails: the catwalk edge and the balcony above the front door.
	var railings := [
		[Vector3(-0.2, 3.4, 1.0), Vector3(-0.2, 3.4, 9.0), wood],
		[Vector3(-1.8, 3.4, 9.0), Vector3(-0.3, 3.4, 9.0), wood],
	]

	# Fence posts and rails, gate posts, and the shed door frame.
	for fz: float in [-11.9, -9.6, -7.3, -5.0, -2.7, -1.55, 1.55, 2.7, 5.0, 7.3, 9.6, 11.9]:
		panels.append([Vector3(-21, 0.7, fz), Vector3(0.34, 1.45, 0.18), Color(0.36, 0.25, 0.15)])
	for fx: float in [-20.4, -18.3, -16.2, -14.1, -12.0, -13.4, -15.5, -17.6, -19.7]:
		panels.append([Vector3(fx, 0.7, -12), Vector3(0.18, 1.45, 0.34), Color(0.36, 0.25, 0.15)])
		panels.append([Vector3(fx, 0.7, 12), Vector3(0.18, 1.45, 0.34), Color(0.36, 0.25, 0.15)])
	panels.append([Vector3(-21, 1.38, 0), Vector3(0.06, 0.1, 2.9), wood])
	panels.append([Vector3(-21, 0.75, 0), Vector3(0.05, 0.08, 2.9), wood])
	panels.append([Vector3(-21, 1.38, -11.9), Vector3(0.06, 0.1, 0.2), wood])
	panels.append([Vector3(-21, 1.38, 11.9), Vector3(0.06, 0.1, 0.2), wood])

	# --- windows: ground and upper, on the outer walls only
	windows = [
		[Vector3(-11.79, 1.85, -6.6), Vector3(2.6, 1.3, 0.06), 90.0],
		[Vector3(-11.79, 1.9, 5.6), Vector3(1.8, 1.1, 0.06), 90.0],
		[Vector3(11.79, 1.9, -6.4), Vector3(2.8, 1.4, 0.06), 270.0],
		[Vector3(11.79, 1.9, -1.5), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(11.79, 1.9, 4.8), Vector3(2.0, 1.3, 0.06), 270.0],
		[Vector3(10.4, 1.9, 9.79), Vector3(1.6, 1.2, 0.06), 180.0],
		[Vector3(-7.84, 1.9, 13.5), Vector3(2.0, 1.2, 0.06), 90.0],
		[Vector3(7.84, 1.9, 13.5), Vector3(2.0, 1.2, 0.06), 270.0],
		[Vector3(-11.79, 4.9, -7.0), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(-11.79, 4.9, -1.0), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(-11.79, 4.9, 5.0), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(-9.5, 4.9, -9.79), Vector3(2.4, 1.4, 0.06), 0.0],
		[Vector3(-5.0, 4.9, -9.79), Vector3(2.4, 1.4, 0.06), 0.0],
		[Vector3(11.79, 4.9, -7.0), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(11.79, 4.9, -2.0), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(11.79, 4.9, 5.0), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(5.0, 4.9, -9.79), Vector3(2.4, 1.4, 0.06), 0.0],
		[Vector3(9.0, 4.9, -9.79), Vector3(2.4, 1.4, 0.06), 0.0],
		[Vector3(10.4, 4.9, 9.79), Vector3(1.6, 1.3, 0.06), 180.0],
		[Vector3(3.0, 4.9, 9.79), Vector3(1.6, 1.3, 0.06), 180.0],
		[Vector3(8.5, 4.9, 9.79), Vector3(1.6, 1.3, 0.06), 180.0],
		[Vector3(0, 4.9, -9.79), Vector3(2.0, 1.4, 0.06), 0.0],
		[Vector3(0, 4.1, 9.73), Vector3(3.0, 1.0, 0.06), 180.0],
		[Vector3(-16.19, 1.4, -9.4), Vector3(1.0, 0.8, 0.06), 270.0],
		# Exterior faces (the wall itself stays solid; these give the outside real windows too).
		[Vector3(-12.21, 1.85, -6.6), Vector3(2.6, 1.3, 0.06), 270.0],
		[Vector3(-12.21, 1.9, 5.6), Vector3(1.8, 1.1, 0.06), 270.0],
		[Vector3(12.21, 1.9, -6.4), Vector3(2.8, 1.4, 0.06), 90.0],
		[Vector3(12.21, 1.9, -1.5), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(12.21, 1.9, 4.8), Vector3(2.0, 1.3, 0.06), 90.0],
		[Vector3(10.4, 1.9, 10.21), Vector3(1.6, 1.2, 0.06), 0.0],
		[Vector3(-8.16, 1.9, 13.5), Vector3(2.0, 1.2, 0.06), 270.0],
		[Vector3(8.16, 1.9, 13.5), Vector3(2.0, 1.2, 0.06), 90.0],
		[Vector3(-12.21, 4.9, -7.0), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(-12.21, 4.9, -1.0), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(-12.21, 4.9, 5.0), Vector3(2.2, 1.4, 0.06), 270.0],
		[Vector3(-9.5, 4.9, -10.21), Vector3(2.4, 1.4, 0.06), 180.0],
		[Vector3(-5.0, 4.9, -10.21), Vector3(2.4, 1.4, 0.06), 180.0],
		[Vector3(12.21, 4.9, -7.0), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(12.21, 4.9, -2.0), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(12.21, 4.9, 5.0), Vector3(2.2, 1.4, 0.06), 90.0],
		[Vector3(5.0, 4.9, -10.21), Vector3(2.4, 1.4, 0.06), 180.0],
		[Vector3(9.0, 4.9, -10.21), Vector3(2.4, 1.4, 0.06), 180.0],
		[Vector3(10.4, 4.9, 10.21), Vector3(1.6, 1.3, 0.06), 0.0],
		[Vector3(3.0, 4.9, 10.21), Vector3(1.6, 1.3, 0.06), 0.0],
		[Vector3(8.5, 4.9, 10.21), Vector3(1.6, 1.3, 0.06), 0.0],
		[Vector3(0, 4.9, -10.21), Vector3(2.0, 1.4, 0.06), 180.0],
		[Vector3(0, 4.1, 10.27), Vector3(3.0, 1.0, 0.06), 0.0],
		[Vector3(-16.03, 1.4, -9.4), Vector3(1.0, 0.8, 0.06), 90.0],
	]
	doorways = [
		[Vector2(0, 10), 4.0, "x"],
		[Vector2(5.5, 10), 3.0, "x"],
		[Vector2(-12, 0), 4.0, "z"],
	]

	lights = [
		[Vector3(7, 0.8, 2.1), Color(1.0, 0.52, 0.22), 4.5, 0.55], # fireplace
		[Vector3(-7, 1.6, -9.2), Color(1.0, 0.82, 0.55), 4.0, 0.6], # under-cabinet
		[Vector3(-11.2, 1.9, 6.6), Color(0.72, 0.88, 1.0), 3.5, 0.6], # mirror light
		[Vector3(7, 1.3, -9.3), Color(0.45, 0.7, 1.0), 4.0, 0.55], # TV glow
		[Vector3(11.2, 0.9, 7.5), Color(1.0, 0.72, 0.4), 3.0, 0.5], # bedside
		[Vector3(-6.5, 4.35, -9.0), Color(1.0, 0.82, 0.5), 3.5, 0.6], # study desk
		[Vector3(11.2, 4.2, -5.0), Color(1.0, 0.72, 0.4), 3.0, 0.5], # upstairs bedside
		[Vector3(-7.0, 2.3, 13.5), Color(1.0, 0.88, 0.62), 5.5, 0.85], # garage work light
		[Vector3(-16.0, 2.2, 7.0), Color(1.0, 0.78, 0.45), 7.0, 0.8], # patio
		[Vector3(-21.0, 2.0, 0.0), Color(1.0, 0.8, 0.5), 4.5, 0.7], # gate
		[Vector3(-18.3, 2.0, -9.7), Color(1.0, 0.85, 0.55), 4.0, 0.7], # shed
		[Vector3(0, 2.6, 9.2), Color(1.0, 0.85, 0.6), 4.0, 0.7], # porch
		[Vector3(7.0, 6.0, -5.0), Color(1.0, 0.9, 0.75), 5.0, 0.9],
		[Vector3(-7.0, 6.0, 5.0), Color(1.0, 0.9, 0.75), 5.0, 0.9],
		[Vector3(7.0, 6.0, 5.0), Color(1.0, 0.9, 0.75), 5.0, 0.9],
		[Vector3(-12.5, 2.3, 2.65), Color(1.0, 0.8, 0.5), 3.2, 0.35], # garden-door lantern
		[Vector3(0, 2.8, 18.2), Color(1.0, 0.88, 0.65), 6.0, 0.7], # driveway lamp
	]

	ceiling = [
		[Vector3(-6.9, 3.06, -5.5), Color(1.0, 0.93, 0.8), 8.0, 1.3],
		[Vector3(-6.9, 3.06, 0.4), Color(1.0, 0.93, 0.8), 7.0, 1.1],
		[Vector3(6.9, 3.06, -6.4), Color(1.0, 0.9, 0.75), 8.5, 1.3],
		[Vector3(6.9, 3.06, -0.6), Color(1.0, 0.9, 0.75), 7.0, 1.1],
		[Vector3(-7.0, 3.06, 6.0), Color(0.85, 0.94, 1.0), 6.5, 1.0],
		[Vector3(7.0, 3.06, 6.0), Color(1.0, 0.88, 0.72), 6.5, 1.0],
		[Vector3(0.7, 3.06, -6.5), Color(1.0, 0.92, 0.78), 6.0, 0.95],
		[Vector3(0.7, 3.06, 4.5), Color(1.0, 0.92, 0.78), 6.5, 1.0],
		[Vector3(0.7, 3.06, 8.4), Color(1.0, 0.92, 0.78), 6.0, 0.95],
		[Vector3(0, 3.28, 13.5), Color(0.92, 0.96, 1.0), 7.0, 1.15],
		[Vector3(4.8, 3.28, 13.5), Color(0.92, 0.96, 1.0), 7.0, 1.15],
		[Vector3(-4.5, 3.28, 13.5), Color(0.92, 0.96, 1.0), 7.0, 1.15],
		[Vector3(10.0, 3.06, 3.0), Color(1.0, 0.88, 0.72), 6.0, 1.0],
		[Vector3(-7.0, 6.45, -5.0), Color(1.0, 0.93, 0.8), 8.5, 1.25],
		[Vector3(-7.0, 6.45, 5.0), Color(1.0, 0.93, 0.8), 8.0, 1.2],
		[Vector3(7.0, 6.45, -5.0), Color(1.0, 0.9, 0.75), 8.5, 1.25],
		[Vector3(7.0, 6.45, 5.0), Color(1.0, 0.9, 0.75), 8.0, 1.2],
		[Vector3(0.7, 6.45, 5.0), Color(1.0, 0.92, 0.8), 6.0, 1.0],
		[Vector3(0, 6.45, -5.0), Color(1.0, 0.92, 0.8), 7.0, 1.05],
	]

	return {
		"name": "House",
		"desc": "Two floors, kitchen, bathroom, bedroom, garage and fenced garden.",
		"outside_name": "Outside",
		"half": 24.0, "seed": 20261209, "wall_h": 6.6, "boundary_h": 2.6,
		"floor_color": Color(0.34, 0.46, 0.3), "wall_color": wall,
		"wainscot_color": Color(0.76, 0.7, 0.6), "trim_color": trim,
		"sky_top": Color(0.3, 0.5, 0.82), "sky_horizon": Color(0.82, 0.78, 0.66),
		"sun_rot": Vector3(-42, 55, 0), "sun_color": Color(1.0, 0.88, 0.7),
		"prop_spawn": Vector3(7, 1, -4), "hunter_spawn": Vector3(0, 1, 14),
		"tints": [
			[Rect2(2, -10, 10, 12), Color(0.6, 0.45, 0.32)], # living room wood
			[Rect2(2, 2, 10, 8), Color(0.62, 0.45, 0.48)], # bedroom carpet
			[Rect2(-2, -10, 4, 20), Color(0.56, 0.42, 0.3)], # hall
			[Rect2(-8, 10, 16, 7), Color(0.48, 0.48, 0.5)], # garage
			[Rect2(-21, -12, 9, 24), Color(0.3, 0.52, 0.28)], # garden lawn
			[Rect2(-4.5, 17, 9, 7), Color(0.6, 0.58, 0.54)], # driveway
		],
		"checker": [
			[Rect2(-12, -10, 10, 12), 1.0, Color(0.82, 0.79, 0.7), Color(0.55, 0.38, 0.28)],
			[Rect2(-12, 2, 10, 8), 0.8, Color(0.84, 0.87, 0.89), Color(0.55, 0.68, 0.76)],
		],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"ramps": ramps,
		"fixed_decoys": fixed,
		"solids": [
			[Vector3(0, 4.82, 10), Vector3(4.0, 3.56, 0.44), wall],
			[Vector3(5.5, 4.82, 10), Vector3(3.0, 3.56, 0.44), wall],
			[Vector3(-12, 4.82, 0), Vector3(0.44, 3.56, 4.0), wall],
		],
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"doorways": doorways,
		"railings": railings,
		"rooms": [
			[Rect2(2.5, -9.5, 9, 11), 6, [10, 11, 15, 19, 1, 33]], # living
			[Rect2(-11.5, -9.5, 9, 11), 5, [1, 32, 33, 6, 15, 20]], # kitchen
			[Rect2(-11.5, 2.5, 9, 7), 3, [6, 13, 15]], # bathroom
			[Rect2(2.5, 2.5, 9, 7), 5, [15, 1, 28, 19, 33]], # bedroom
			[Rect2(-1.5, -9, 3, 5), 2, [1, 15]], # hall (north end, keep the stair clear)
			[Rect2(-7.5, 10.5, 15, 6), 3, [47, 49, 2]], # garage
			[Rect2(-20.5, -7.5, 8, 18), 3, [15, 1, 6]], # garden
		],
		"room_names": [
			[Rect2(-11.8, -9.8, 9.6, 11.6), "Kitchen", -1.0, 3.2],
			[Rect2(2.2, -9.8, 9.6, 11.6), "Living room", -1.0, 3.2],
			[Rect2(-11.8, 2.2, 9.6, 7.6), "Bathroom", -1.0, 3.2],
			[Rect2(2.2, 2.2, 9.6, 7.6), "Bedroom", -1.0, 3.2],
			[Rect2(-1.8, -9.8, 3.6, 19.6), "Hallway", -1.0, 3.2],
			[Rect2(-8, 10, 16, 7), "Garage", -1.0, 3.2],
			[Rect2(-20.5, -11.5, 8.5, 23), "Garden", -1.0, 3.2],
			[Rect2(-11.8, -9.8, 9.6, 19.6), "Study", 3.2, 8.0],
			[Rect2(2.2, -9.8, 9.6, 19.6), "Upstairs bedroom", 3.2, 8.0],
			[Rect2(-1.8, -9.8, 3.6, 19.6), "Upstairs landing", 3.2, 8.0],
		],
		"upper_rooms": [
			[Rect2(-11.5, -9.5, 9, 19), 6, [28, 15, 14, 19, 29, 18], 3.4], # study
			[Rect2(2.5, -9.5, 9, 19), 5, [15, 1, 19, 29, 28], 3.4], # upper bedroom
			[Rect2(-1.5, -9.5, 3, 10), 2, [15, 1], 3.4], # landing
		],
		"ceiling_lights": ceiling,
		"lights": lights,
	}


# ---------------------------------------------------------------- map 3: Supermarket

static func _def_supermarket() -> Dictionary:
	var steel := Color(0.55, 0.57, 0.6)
	var shelf := Color(0.62, 0.64, 0.66)
	var counter := Color(0.75, 0.7, 0.58)
	var walls := [
		Vector4(0, -18, 44, 0.4), Vector4(22, 0, 0.4, 36),
		Vector4(-22, 0, 0.4, 36),
		Vector4(-12.5, 18, 19, 0.4), Vector4(12.5, 18, 19, 0.4), # entrance gap x -3..3
		# storage room
		Vector4(-12, -13.5, 0.4, 9),
		Vector4(-20, -9, 4, 0.4), Vector4(-14, -9, 4, 0.4), # door x -18..-16
	]
	var blocks := [
		# long shelf aisles: base + end panels + upper boards added below
		{"r": Vector4(-17, 10, 4, 3), "h": 0.8, "color": counter}, # produce display
		{"r": Vector4(17, 0, 4, 6), "h": 1.0, "color": counter}, # bakery counter
		{"r": Vector4(-20, -14.5, 2, 4), "h": 1.6, "color": shelf, "top": [0, 1, 13, 17], "n": 2}, # storage shelves
		{"r": Vector4(-15, -16, 3, 2), "h": 1.6, "color": shelf, "top": [17, 1, 0], "n": 1},
	]
	var shelf_x := [-9.0, -3.0, 3.0, 9.0]
	var platforms := []
	var fixed := []
	var goods_low := [32, 1, 13, 32, 1, 13, 32, 1] # cereal, small box, paint bucket (short shelves)
	var goods_top := [33, 34, 32, 1, 33, 34, 33, 34] # cans, melon, cereal, box on top
	var gi := 0
	for sx: float in shelf_x:
		blocks.append({"r": Vector4(sx, -2, 1.2, 20), "h": 0.4, "color": shelf})
		blocks.append({"r": Vector4(sx, -12, 1.2, 0.3), "h": 2.4, "color": steel})
		blocks.append({"r": Vector4(sx, 8, 1.2, 0.3), "h": 2.4, "color": steel})
		# solid back panel down the middle, so each aisle is its own corridor (no seeing across the store)
		blocks.append({"r": Vector4(sx, -2, 0.1, 20), "h": 2.25, "color": shelf})
		for level_y: float in [1.0, 1.6, 2.25]:
			platforms.append({"r": Vector4(sx, -2, 1.2, 20), "y": level_y, "t": 0.08, "color": steel})
		for slot: float in [-10.5, -8.0, -5.5, -3.0, -0.5, 2.0, 4.5, 6.8]:
			for ly: float in [0.4, 1.04, 1.64]:
				var id: int = goods_top[gi % goods_top.size()] if ly > 1.5 else goods_low[gi % goods_low.size()]
				var side := -0.33 if gi % 2 == 0 else 0.33 # alternate faces of the shelf
				fixed.append([id, Vector3(sx + side, ly, slot), 0.0])
				gi += 1
	# checkout lanes + fixed registers and carts
	for cx: float in [-9.0, 0.0, 9.0]:
		blocks.append({"r": Vector4(cx, 13, 5, 1.4), "h": 1.0, "color": counter})
		fixed.append([36, Vector3(cx, 1.0, 12.8), 0.0])
	for cx: float in [-13.0, -4.5, 4.5, 13.0]:
		fixed.append([31, Vector3(cx, 0, 15), 0.0])
	# freezer row
	for fx: float in [-9.0, -3.0, 3.0, 9.0]:
		fixed.append([35, Vector3(fx, 0, -15.6), 0.0])
	# produce and bakery goods
	fixed.append([34, Vector3(-17.5, 0.8, 10.5), 0])
	fixed.append([33, Vector3(-16.0, 0.8, 10.5), 0])
	fixed.append([32, Vector3(-18.0, 0.8, 9.2), 90])
	fixed.append([32, Vector3(17, 1.0, 0.5), 90])
	fixed.append([34, Vector3(17, 1.0, 2.5), 0])
	return {
		"name": "Supermarket",
		"desc": "Long shelf aisles, checkout lanes, freezers and a storage room.",
		"outside_name": "Store floor",
		"half": 26.0, "seed": 20261210, "wall_h": 4.8,
		"floor_color": Color(0.3, 0.31, 0.33), "wall_color": Color(0.82, 0.83, 0.8),
		"sky_top": Color(0.3, 0.48, 0.8), "sky_horizon": Color(0.8, 0.82, 0.85),
		"sun_rot": Vector3(-70, 20, 0), "sun_color": Color(1.0, 0.95, 0.85),
		"prop_spawn": Vector3(0, 1, 0), "hunter_spawn": Vector3(-17, 1, -14),
		"tints": [
			[Rect2(-22, -18, 44, 36), Color(0.72, 0.75, 0.78)], # store tiles
			[Rect2(-22, -18, 10, 9), Color(0.5, 0.5, 0.52)], # storage concrete
			[Rect2(-22, 8, 44, 10), Color(0.55, 0.58, 0.62)], # entrance tiles
			[Rect2(12, -12, 10, 16), Color(0.65, 0.6, 0.5)], # bakery corner
			[Rect2(-22, 10, 10, 8), Color(0.5, 0.62, 0.4)], # produce corner
		],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"rooms": [
			[Rect2(-11.5, -11.5, 23, 19), 25, [1, 32, 33, 34, 13, 6, 1, 32, 33]], # aisles
			[Rect2(-11.5, 9, 23, 3), 10, [1, 32, 33, 34, 13, 31]], # entrance
			[Rect2(-13, 10.5, 26, 2), 5, [1, 6, 13]], # checkout floor
			[Rect2(-21, -17, 8, 7), 12, [0, 1, 2, 17, 13, 6]], # storage
			[Rect2(-11, -17, 22, 4), 8, [1, 32, 33, 34, 13]], # freezer aisle
			[Rect2(12.5, -11, 8, 15), 10, [32, 33, 34, 1, 13, 6]], # bakery/produce side
		],
		"room_names": [
			[Rect2(-11.5, -11.5, 23, 19), "Aisles", -1.0, 10.0],
			[Rect2(-11.5, 9, 23, 3), "Entrance", -1.0, 10.0],
			[Rect2(-13, 10.5, 26, 2), "Checkout", -1.0, 10.0],
			[Rect2(-21, -17, 8, 7), "Storage room", -1.0, 10.0],
			[Rect2(-11, -17, 22, 4), "Freezer aisle", -1.0, 10.0],
			[Rect2(12.5, -11, 8, 15), "Bakery & produce", -1.0, 10.0],
		],
		"fixed_decoys": fixed,
		"lights": [
			[Vector3(-9, 3.6, -2), Color(1.0, 0.96, 0.86), 12.0],
			[Vector3(9, 3.6, -2), Color(1.0, 0.96, 0.86), 12.0],
			[Vector3(0, 3.6, 10), Color(1.0, 0.95, 0.82), 12.0],
			[Vector3(-17, 3.0, -13), Color(0.85, 0.95, 1.0), 9.0],
			[Vector3(17, 3.4, 0), Color(1.0, 0.9, 0.72), 9.0],
			[Vector3(0, 3.6, 14), Color(1.0, 0.95, 0.85), 10.0],
			[Vector3(-3, 3.4, -14), Color(0.8, 0.92, 1.0), 8.0],
		],
	}


# ---------------------------------------------------------------- map 4: Playground park

static func _def_playground() -> Dictionary:
	var grass := Color(0.32, 0.52, 0.28)
	var wood := Color(0.55, 0.4, 0.24)
	var metal := Color(0.55, 0.57, 0.6)
	var restroom := Color(0.85, 0.85, 0.78)
	var leaf := Color(0.2, 0.46, 0.2)
	var blocks := [
		# toilet block walls (door on the south side)
		{"r": Vector4(14, -19, 0.4, 6), "h": 2.6, "color": restroom},
		{"r": Vector4(22, -19, 0.4, 6), "h": 2.6, "color": restroom},
		{"r": Vector4(18, -22, 8.4, 0.4), "h": 2.6, "color": restroom},
		{"r": Vector4(15.5, -16, 3, 0.4), "h": 2.6, "color": restroom},
		{"r": Vector4(20.5, -16, 3, 0.4), "h": 2.6, "color": restroom},
		# sandbox border
		{"r": Vector4(6, -2, 4.2, 0.2), "h": 0.3, "color": wood},
		{"r": Vector4(6, 2, 4.2, 0.2), "h": 0.3, "color": wood},
		{"r": Vector4(4, 0, 0.2, 4.2), "h": 0.3, "color": wood},
		{"r": Vector4(8, 0, 0.2, 4.2), "h": 0.3, "color": wood},
		# slide tower
		{"r": Vector4(12, 2, 2.2, 2.2), "h": 2.2, "color": Color(0.7, 0.35, 0.2)},
		# swing frame posts
		{"r": Vector4(4.8, 8, 0.18, 0.18), "h": 3.0, "color": metal},
		{"r": Vector4(9.2, 8, 0.18, 0.18), "h": 3.0, "color": metal},
	]
	var platforms := [
		{"r": Vector4(18, -19, 8.4, 6.4), "y": 2.65, "t": 0.2, "color": Color(0.5, 0.52, 0.55)}, # toilet roof
		{"r": Vector4(12, 2, 2.6, 2.6), "y": 2.35, "t": 0.15, "color": Color(0.25, 0.45, 0.65)}, # slide roof
		{"r": Vector4(7, 8, 4.8, 0.22), "y": 3.0, "t": 0.15, "color": metal}, # swing bar
	]
	var trees := [
		Vector2(-22, -12), Vector2(-15, 6), Vector2(-6, 16), Vector2(-25, 20),
		Vector2(20, -4), Vector2(24, 12), Vector2(2, -22), Vector2(-2, 24), Vector2(21, 24),
	]
	for t: Vector2 in trees:
		blocks.append({"r": Vector4(t.x, t.y, 0.7, 0.7), "h": 5.0, "color": Color(0.42, 0.28, 0.16)})
		platforms.append({"r": Vector4(t.x, t.y, 5.0, 5.0), "y": 5.2, "t": 0.9, "color": leaf})
		platforms.append({"r": Vector4(t.x, t.y, 3.6, 3.6), "y": 6.0, "t": 0.9, "color": leaf})
		platforms.append({"r": Vector4(t.x, t.y, 2.2, 2.2), "y": 6.8, "t": 0.9, "color": leaf})
	var fixed := [
		# benches / seats
		[37, Vector3(-8, 0, -2), 90], [37, Vector3(8, 0, -10), 0], [37, Vector3(0, 0, 12), 0],
		[37, Vector3(-14, 0, 6), 90], [37, Vector3(20, 0, 6), 270],
		[37, Vector3(5.8, 0.7, 8), 0], [37, Vector3(8.2, 0.7, 8), 0],
		# stumps
		[38, Vector3(-21, 0, -9), 0], [38, Vector3(-14, 0, 7), 0], [38, Vector3(20, 0, -3), 0],
		[38, Vector3(1, 0, -13), 0], [38, Vector3(21, 0, 15), 0],
		# picnic tables
		[39, Vector3(-18, 0, -12), 0], [39, Vector3(-12, 0, -7), 90], [39, Vector3(-20, 0, 16), 0],
		# signs
		[40, Vector3(-4, 0, 22), 0], [40, Vector3(4, 0, -20), 90], [40, Vector3(18, 0, 4), 270],
		[40, Vector3(-20, 0, -2), 90],
		# hydrants
		[41, Vector3(0, 0, 16), 0], [41, Vector3(-10, 0, -2), 90], [41, Vector3(10, 0, 18), 0],
		[41, Vector3(24, 0, -14), 0],
		# bins
		[6, Vector3(-6.5, 0, -2), 0], [6, Vector3(8.5, 0, -9.5), 0], [6, Vector3(-11, 0, 5.5), 0],
		# toilet block interior
		[25, Vector3(15.5, 0, -20.5), 180], [26, Vector3(20.5, 0, -20.5), 0],
		[25, Vector3(15.5, 0, -17.5), 180],
		# sandbox toys
		[4, Vector3(6, 0, 0), 0], [13, Vector3(7, 0, 1), 0], [1, Vector3(5, 0, -1), 0],
	]
	return {
		"name": "Playground",
		"desc": "Outdoor park with slide, swings, sandbox and picnic lawn.",
		"outside_name": "Park lawn",
		"half": 30.0, "seed": 20261211, "wall_h": 2.6,
		"floor_color": grass, "wall_color": Color(0.24, 0.42, 0.2),
		"sky_top": Color(0.3, 0.55, 0.9), "sky_horizon": Color(0.78, 0.85, 0.92),
		"sun_rot": Vector3(-35, 40, 0), "sun_color": Color(1.0, 0.92, 0.78),
		"prop_spawn": Vector3(0, 1, 0), "hunter_spawn": Vector3(18, 1, -19),
		"tints": [
			[Rect2(-2.5, -30, 5, 60), Color(0.62, 0.6, 0.55)], # main path
			[Rect2(-30, -2, 60, 4), Color(0.62, 0.6, 0.55)], # cross path
			[Rect2(0, -8, 18, 20), Color(0.45, 0.38, 0.28)], # playground woodchips
			[Rect2(4, -2, 4, 4), Color(0.8, 0.7, 0.45)], # sandbox sand
			[Rect2(-24, -20, 20, 14), Color(0.3, 0.48, 0.25)], # picnic lawn
			[Rect2(-28, 8, 12, 20), Color(0.26, 0.45, 0.24)], # garden beds
			[Rect2(14, -22, 8, 6), Color(0.7, 0.72, 0.68)], # toilet tiles
		],
		"walls": [],
		"blocks": blocks,
		"platforms": platforms,
		"ramps": [
			{"pos": Vector3(12, 1.1, 4.2), "size": Vector3(1.1, 0.15, 4.6),
				"rot": Vector3(27.6, 0, 0), "color": Color(0.25, 0.55, 0.75)},
		],
		"fixed_decoys": fixed,
		"rooms": [
			[Rect2(0, -8, 18, 20), 25, [37, 38, 40, 41, 3, 4, 6, 1, 15, 20]], # playground
			[Rect2(-24, -20, 20, 14), 25, [39, 37, 38, 6, 15, 1, 0]], # picnic
			[Rect2(-28, 8, 12, 20), 15, [15, 38, 3, 13, 6, 1]], # garden
			[Rect2(15, -21, 6, 4), 3, [25, 26, 13]], # toilet
			[Rect2(-28, -28, 56, 56), 40, [3, 41, 40, 37, 38, 6, 15, 1, 13, 4, 20]], # park lawn
		],
		"room_names": [
			[Rect2(0, -8, 18, 20), "Playground", -1.0, 10.0],
			[Rect2(-24, -20, 20, 14), "Picnic lawn", -1.0, 10.0],
			[Rect2(-28, 8, 12, 20), "Garden beds", -1.0, 10.0],
			[Rect2(15, -21, 6, 4), "Toilet block", -1.0, 10.0],
			[Rect2(-28, -28, 56, 56), "Park lawn", -1.0, 10.0],
		],
		"lights": [
			[Vector3(18, 2.2, -19), Color(1.0, 0.95, 0.85), 5.0],
		],
	}


# ---------------------------------------------------------------- map 5: School

static func _def_school() -> Dictionary:
	var wall := Color(0.85, 0.84, 0.78)
	var metal := Color(0.55, 0.57, 0.6)
	var walls := [
		# school shell (entrance on the east)
		Vector4(-24, 0, 0.4, 40), Vector4(0, -20, 48, 0.4), Vector4(0, 20, 48, 0.4),
		Vector4(24, -11, 0.4, 18), Vector4(24, 11, 0.4, 18),
		# hallway north wall: classroom A door -16..-14, classroom B -2..0, staff 12..14
		Vector4(-20, -4, 8, 0.4), Vector4(-8, -4, 12, 0.4), Vector4(6, -4, 12, 0.4), Vector4(19, -4, 10, 0.4),
		# hallway south wall: cafeteria door -14..-12, gym door 2..4
		Vector4(-19, 4, 10, 0.4), Vector4(-5, 4, 14, 0.4), Vector4(14, 4, 20, 0.4),
		# classroom dividers and cafeteria/gym divider
		Vector4(-8, -12, 0.4, 16), Vector4(8, -12, 0.4, 16), Vector4(-1, 12, 0.4, 16),
	]
	var blocks := [
		{"r": Vector4(-21, 8, 2, 10), "h": 1.0, "color": Color(0.7, 0.72, 0.74), "top": [46, 13, 1, 6], "n": 3}, # cafeteria counter
		{"r": Vector4(23, 10, 0.4, 3), "h": 2.6, "color": Color(0.35, 0.38, 0.42)}, # gym backboard post
	]
	var fixed := [
		# hallway lockers (north)
		[42, Vector3(-22, 0, -3.6), 0], [42, Vector3(-20, 0, -3.6), 0], [42, Vector3(-18, 0, -3.6), 0],
		[42, Vector3(-12, 0, -3.6), 0], [42, Vector3(-10, 0, -3.6), 0], [42, Vector3(-8, 0, -3.6), 0],
		[42, Vector3(-6, 0, -3.6), 0], [42, Vector3(-4, 0, -3.6), 0],
		[42, Vector3(2, 0, -3.6), 0], [42, Vector3(4, 0, -3.6), 0], [42, Vector3(6, 0, -3.6), 0],
		[42, Vector3(8, 0, -3.6), 0], [42, Vector3(10, 0, -3.6), 0],
		[42, Vector3(16, 0, -3.6), 0], [42, Vector3(18, 0, -3.6), 0], [42, Vector3(20, 0, -3.6), 0],
		# hallway lockers (south)
		[42, Vector3(-22, 0, 3.6), 180], [42, Vector3(-20, 0, 3.6), 180], [42, Vector3(-18, 0, 3.6), 180],
		[42, Vector3(-16, 0, 3.6), 180], [42, Vector3(-10, 0, 3.6), 180], [42, Vector3(-8, 0, 3.6), 180],
		[42, Vector3(-6, 0, 3.6), 180], [42, Vector3(-4, 0, 3.6), 180], [42, Vector3(-2, 0, 3.6), 180],
		[42, Vector3(0, 0, 3.6), 180], [42, Vector3(6, 0, 3.6), 180], [42, Vector3(8, 0, 3.6), 180],
		[42, Vector3(10, 0, 3.6), 180], [42, Vector3(12, 0, 3.6), 180], [42, Vector3(14, 0, 3.6), 180],
		[42, Vector3(16, 0, 3.6), 180], [42, Vector3(18, 0, 3.6), 180], [42, Vector3(20, 0, 3.6), 180],
		# classroom A desks + chairs + teacher desk + globe
		[43, Vector3(-20, 0, -10), 0], [43, Vector3(-16, 0, -10), 0], [43, Vector3(-12, 0, -10), 0],
		[43, Vector3(-20, 0, -14), 0], [43, Vector3(-16, 0, -14), 0], [43, Vector3(-12, 0, -14), 0],
		[19, Vector3(-20, 0, -8.9), 0], [19, Vector3(-16, 0, -8.9), 0], [19, Vector3(-12, 0, -8.9), 0],
		[19, Vector3(-20, 0, -12.9), 0], [19, Vector3(-16, 0, -12.9), 0], [19, Vector3(-12, 0, -12.9), 0],
		[43, Vector3(-22, 0, -18), 0], [44, Vector3(-22, 0.75, -18), 0],
		# classroom B desks + chairs + teacher desk + globe
		[43, Vector3(-4, 0, -10), 0], [43, Vector3(0, 0, -10), 0], [43, Vector3(4, 0, -10), 0],
		[43, Vector3(-4, 0, -14), 0], [43, Vector3(0, 0, -14), 0], [43, Vector3(4, 0, -14), 0],
		[19, Vector3(-4, 0, -8.9), 0], [19, Vector3(0, 0, -8.9), 0], [19, Vector3(4, 0, -8.9), 0],
		[19, Vector3(-4, 0, -12.9), 0], [19, Vector3(0, 0, -12.9), 0], [19, Vector3(4, 0, -12.9), 0],
		[43, Vector3(6, 0, -18), 0], [44, Vector3(6, 0.75, -18), 0],
		# staff room
		[43, Vector3(16, 0, -12), 0], [19, Vector3(16, 0, -10.9), 0], [6, Vector3(22, 0, -18), 0],
		# cafeteria picnic tables + trays
		[39, Vector3(-18, 0, 8), 0], [39, Vector3(-18, 0, 14), 0],
		[39, Vector3(-8, 0, 8), 0], [39, Vector3(-8, 0, 14), 0],
		[46, Vector3(-18, 0.75, 8), 0], [46, Vector3(-18, 0.75, 14), 0],
		[46, Vector3(-8, 0.75, 8), 0], [46, Vector3(-8, 0.75, 14), 0],
		# gym balls
		[45, Vector3(4, 0, 8), 0], [45, Vector3(8, 0, 14), 0], [45, Vector3(14, 0, 8), 0],
		[45, Vector3(20, 0, 12), 0], [45, Vector3(16, 0, 18), 0], [45, Vector3(6, 0, 18), 0],
		[4, Vector3(10, 0, 6), 0], [4, Vector3(18, 0, 6), 0],
	]
	return {
		"name": "School",
		"desc": "Classrooms, a locker hallway, gym and cafeteria.",
		"outside_name": "School yard",
		"half": 28.0, "seed": 20261212, "wall_h": 4.2,
		"floor_color": Color(0.4, 0.48, 0.34), "wall_color": wall,
		"sky_top": Color(0.32, 0.52, 0.85), "sky_horizon": Color(0.8, 0.83, 0.88),
		"sun_rot": Vector3(-50, 35, 0), "sun_color": Color(1.0, 0.95, 0.85),
		"prop_spawn": Vector3(0, 1, 0), "hunter_spawn": Vector3(16, 1, -16),
		"tints": [
			[Rect2(-24, -20, 16, 16), Color(0.6, 0.5, 0.4)], # classroom A
			[Rect2(-8, -20, 16, 16), Color(0.58, 0.52, 0.44)], # classroom B
			[Rect2(8, -20, 16, 16), Color(0.5, 0.45, 0.52)], # staff room
			[Rect2(-24, -4, 48, 8), Color(0.7, 0.72, 0.74)], # hallway tiles
			[Rect2(-24, 4, 23, 16), Color(0.66, 0.7, 0.64)], # cafeteria
			[Rect2(-1, 4, 25, 16), Color(0.64, 0.53, 0.34)], # gym wood
			[Rect2(2, 6, 8, 5), Color(0.3, 0.45, 0.7)], # blue mat
			[Rect2(12, 12, 8, 5), Color(0.7, 0.3, 0.28)], # red mat
		],
		"walls": walls,
		"blocks": blocks,
		"fixed_decoys": fixed,
		"rooms": [
			[Rect2(-23, -19, 14, 14), 10, [43, 19, 44, 1, 6, 32]], # classroom A
			[Rect2(-7, -19, 14, 14), 10, [43, 19, 44, 1, 6, 32]], # classroom B
			[Rect2(9, -19, 14, 14), 6, [43, 19, 1, 6, 32]], # staff room
			[Rect2(-22, -3.2, 44, 6.4), 15, [1, 6, 13, 42, 19, 32]], # hallway
			[Rect2(-23, 5, 21, 14), 15, [39, 46, 19, 6, 1, 32]], # cafeteria
			[Rect2(0, 5, 23, 14), 12, [45, 4, 3, 1, 6]], # gym
		],
		"room_names": [
			[Rect2(-23, -19, 14, 14), "Classroom A", -1.0, 10.0],
			[Rect2(-7, -19, 14, 14), "Classroom B", -1.0, 10.0],
			[Rect2(9, -19, 14, 14), "Staff room", -1.0, 10.0],
			[Rect2(-22, -3.2, 44, 6.4), "Hallway", -1.0, 10.0],
			[Rect2(-23, 5, 21, 14), "Cafeteria", -1.0, 10.0],
			[Rect2(0, 5, 23, 14), "Gym", -1.0, 10.0],
			[Rect2(-28, -28, 56, 56), "School yard", -1.0, 10.0],
		],
		"lights": [
			[Vector3(0, 3.4, 0), Color(1.0, 0.95, 0.85), 14.0],
			[Vector3(-16, 3.4, -12), Color(1.0, 0.95, 0.85), 10.0],
			[Vector3(0, 3.4, -12), Color(1.0, 0.95, 0.85), 10.0],
			[Vector3(16, 3.4, -12), Color(1.0, 0.9, 0.8), 9.0],
			[Vector3(-12, 3.4, 12), Color(1.0, 0.95, 0.85), 11.0],
			[Vector3(12, 3.4, 12), Color(1.0, 0.92, 0.8), 12.0],
		],
	}


const METAL_SHELF := Color(0.45, 0.47, 0.5)


# ---------------------------------------------------------------- building

static func build(root: Node3D, map_id: int, night := false) -> Node3D:
	var d := _def(map_id)
	var map := Node3D.new()
	map.name = "Map"
	root.add_child(map)
	_environment(map, d, night)
	var half: float = d["half"]
	var wall_h: float = d["wall_h"]

	_solid(map, Vector3(0, -0.5, 0), Vector3(half * 2, 1, half * 2), d["floor_color"])
	for t in d["tints"]:
		_floor_tint(map, t[0], t[1])
	for ch in d.get("checker", []):
		_checker(map, ch[0], float(ch[1]), ch[2], ch[3])
	for fm in d.get("floor_marks", []):
		_floor_tint(map, fm[0], fm[1], float(fm[2]) if fm.size() > 2 else 0.034, 0.012)

	var wall_color: Color = d["wall_color"]
	var boundary_h: float = float(d.get("boundary_h", wall_h))
	_solid(map, Vector3(0, boundary_h / 2, -half), Vector3(half * 2, boundary_h, 0.5), wall_color)
	_solid(map, Vector3(0, boundary_h / 2, half), Vector3(half * 2, boundary_h, 0.5), wall_color)
	_solid(map, Vector3(-half, boundary_h / 2, 0), Vector3(0.5, boundary_h, half * 2), wall_color)
	_solid(map, Vector3(half, boundary_h / 2, 0), Vector3(0.5, boundary_h, half * 2), wall_color)
	for w: Vector4 in d["walls"]:
		_solid(map, Vector3(w.x, wall_h / 2, w.y), Vector3(w.z, wall_h, w.w), wall_color)
	if d.has("wainscot_color"):
		_wall_trim(map, d)
	for p in d.get("wall_panels", []):
		_visual_box(map, p[0], p[1], p[2])
	for s in d.get("solids", []):
		_solid(map, s[0], s[1], s[2])
	for win in d.get("windows", []):
		_window(map, win[0], win[1], float(win[2]))
	for dw in d.get("doorways", []):
		_door_frame(map, dw[0], float(dw[1]), str(dw[2]), d)
	for rl in d.get("railings", []):
		_railing(map, rl[0], rl[1], rl[2])
	for bm in d.get("beams", []):
		_visual_box(map, bm[0], bm[1], bm[2])

	for l in d.get("lights", []):
		var light := OmniLight3D.new()
		light.position = l[0]
		light.light_color = l[1]
		light.omni_range = float(l[2]) * (1.25 if night else 1.0)
		var night_scale := float(l[3]) if l.size() > 3 else 1.0
		light.light_energy = PH.NIGHT_LIGHT_ENERGY * night_scale if night else 1.5
		map.add_child(light)
		if night:
			_lamp_fixture(map, l[0])
	for cl in d.get("ceiling_lights", []):
		_ceiling_lamp(map, cl[0], cl[1], float(cl[2]), float(cl[3]) if cl.size() > 3 else 1.25, night)
	for hl in d.get("hang_lights", []):
		_hang_lamp(map, hl[0], hl[1], float(hl[2]), float(hl[3]), night)
	if night:
		_night_lamps(map, d)

	for pf: Dictionary in d.get("platforms", []):
		var pr: Vector4 = pf["r"]
		_solid(map, Vector3(pr.x, float(pf["y"]), pr.y), Vector3(pr.z, float(pf.get("t", 0.3)), pr.w),
			pf.get("color", Color(0.5, 0.4, 0.3)))
	for rp: Dictionary in d.get("ramps", []):
		_ramp(map, rp["pos"], rp["size"], rp.get("rot", Vector3.ZERO), rp.get("color", Color(0.5, 0.4, 0.3)))

	var rng := RandomNumberGenerator.new()
	rng.seed = int(d["seed"])
	var n := 0
	var occupied: Array = [] # [Vector2 pos, radius] circles or Rect2 areas
	for b: Dictionary in d["blocks"]:
		var r: Vector4 = b["r"]
		var h: float = b["h"]
		_solid(map, Vector3(r.x, h / 2, r.y), Vector3(r.z, h, r.w), b.get("color", Color(0.4, 0.32, 0.25)))
		occupied.append(Rect2(r.x - r.z / 2, r.y - r.w / 2, r.z, r.w))
		# Decoys on top of the block.
		if b.has("top"):
			var top_ids: Array = b["top"]
			var rect := Rect2(r.x - r.z / 2, r.y - r.w / 2, r.z, r.w)
			n += _scatter(map, rng, rect, h, int(b.get("n", 1)), top_ids, [], n, 0.05)
	var ps: Vector3 = d["prop_spawn"]
	var hs: Vector3 = d["hunter_spawn"]
	occupied.append([Vector2(ps.x, ps.z), 4.0])
	occupied.append([Vector2(hs.x, hs.z), 4.0])
	var upper_occupied: Array = [] # separate list: the upper floor may overlap lower rooms
	for fd in d.get("fixed_decoys", []):
		var id: int = int(fd[0])
		var pos: Vector3 = fd[1]
		_decoy(map, id, pos, deg_to_rad(float(fd[2])), n)
		var rad := maxf(PropLibrary.size(id).x, PropLibrary.size(id).z) * 0.5
		if pos.y > 1.0:
			upper_occupied.append([Vector2(pos.x, pos.z), rad])
		else:
			occupied.append([Vector2(pos.x, pos.z), rad])
		n += 1
	for room in d["rooms"]:
		n += _scatter(map, rng, room[0], 0.0, room[1], room[2], occupied, n, 1.0)
	for room in d.get("upper_rooms", []):
		n += _scatter(map, rng, room[0], float(room[3]), room[1], room[2], upper_occupied, n, 1.0)
	for sg in d.get("signs", []):
		_sign(map, sg[0], float(sg[1]), str(sg[2]), float(sg[3]), sg[4])
	return map


## Places up to `want` decoys inside `rect` at height `y`. Returns how many were placed.
static func _scatter(map: Node3D, rng: RandomNumberGenerator, rect: Rect2, y: float, want: int,
		ids: Array, occupied: Array, first_index: int, edge: float) -> int:
	var placed := 0
	var tries := 0
	while placed < want and tries < want * 40:
		tries += 1
		var id: int = ids[rng.randi() % ids.size()]
		var s := PropLibrary.size(id)
		var radius := Vector2(s.x, s.z).length() * 0.5
		var margin := radius + edge
		if rect.size.x < margin * 2 or rect.size.y < margin * 2:
			margin = minf(rect.size.x, rect.size.y) * 0.5 - 0.01
		var pos := Vector2(
			rng.randf_range(rect.position.x + margin, rect.end.x - margin),
			rng.randf_range(rect.position.y + margin, rect.end.y - margin))
		var yaw := rng.randf() * TAU
		if not _free(occupied, pos, radius):
			continue
		occupied.append([pos, radius])
		_decoy(map, id, Vector3(pos.x, y, pos.y), yaw, first_index + placed)
		placed += 1
	return placed


static func lobby_spawn(map_id: int, i: int) -> Vector3:
	var a := i * TAU / 8.0
	var center: Vector3 = _def(map_id)["prop_spawn"]
	return center + Vector3(cos(a), 0, sin(a)) * (2.0 + floori(i / 8.0) * 1.5)


static func prop_spawn(map_id: int, i: int) -> Vector3:
	return lobby_spawn(map_id, i)


static func hunter_spawn(map_id: int, i: int) -> Vector3:
	var center: Vector3 = _def(map_id)["hunter_spawn"]
	return center + Vector3((i % 3) * 1.5 - 1.5, 0, floori(i / 3.0) * 1.5)


static func _free(occupied: Array, pos: Vector2, radius: float) -> bool:
	for o in occupied:
		if o is Rect2:
			if (o as Rect2).grow(radius + 0.3).has_point(pos):
				return false
			continue
		var op: Vector2 = o[0]
		var orad: float = o[1]
		if pos.distance_to(op) < radius + orad + 0.4:
			return false
	return true


static func _environment(map: Node3D, d: Dictionary, night := false) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	map.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	map.add_child(sun)
	_style_environment(env, sky_mat, sun, d, night, PH.WEATHER_OFF)


## Sky, sun, fog and glow for a map at night and/or in rain or snow. Called at build time and
## again live when the host changes the weather, so the grey sky needs no map rebuild.
static func _style_environment(env: Environment, sky_mat: ProceduralSkyMaterial, sun: DirectionalLight3D,
		d: Dictionary, night: bool, weather: int) -> void:
	var top: Color = d["sky_top"]
	var horizon: Color = d["sky_horizon"]
	var ground_horizon := horizon
	var sky_energy := 1.0
	var ground_energy := 1.0
	var ambient := 0.75
	var glow := 0.4
	var glow_threshold := 1.2
	var fog_color := Color(0, 0, 0, 0)
	var fog_density := 0.0
	var sun_rot: Vector3 = d["sun_rot"]
	var sun_color: Color = d["sun_color"]
	var sun_energy := 1.1
	if night:
		top = Color(0.015, 0.02, 0.06)
		horizon = Color(0.05, 0.07, 0.14)
		ground_horizon = Color(0.03, 0.04, 0.09)
		sky_energy = 0.5
		ground_energy = 0.4
		ambient = PH.NIGHT_AMBIENT
		glow = 0.85
		glow_threshold = 1.0
		fog_color = Color(0.05, 0.07, 0.13) # thin blue haze so the dark corners still read as depth
		fog_density = 0.004
		sun_rot = Vector3(-62, -40, 0)
		sun_color = Color(0.62, 0.72, 1.0)
		sun_energy = 0.16 # moonlight
	if weather != PH.WEATHER_OFF: # grey, wet sky and a dimmer sun
		top = top.lerp(PH.WEATHER_SKY_GREY, PH.WEATHER_SKY_BLEND).darkened(0.12)
		horizon = horizon.lerp(PH.WEATHER_SKY_GREY, PH.WEATHER_SKY_BLEND)
		ground_horizon = ground_horizon.lerp(PH.WEATHER_SKY_GREY, PH.WEATHER_SKY_BLEND)
		sky_energy *= 0.72
		ground_energy *= 0.72
		ambient = PH.WEATHER_AMBIENT_NIGHT if night else PH.WEATHER_AMBIENT_DAY
		glow = 0.3
		fog_color = PH.WEATHER_FOG_NIGHT if night else PH.WEATHER_FOG_COLOR
		fog_density = PH.WEATHER_FOG_DENSITY
		sun_energy = PH.WEATHER_SUN_NIGHT if night else PH.WEATHER_SUN_DAY
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = ground_horizon
	sky_mat.sky_energy_multiplier = sky_energy
	sky_mat.ground_energy_multiplier = ground_energy
	env.ambient_light_energy = ambient
	env.glow_intensity = glow
	env.glow_hdr_threshold = glow_threshold
	env.fog_enabled = fog_density > 0.0
	if env.fog_enabled:
		env.fog_light_color = fog_color
		env.fog_density = fog_density
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_color
	sun.light_energy = sun_energy


## Restyles an already built map for the host's weather (sky/sun/fog only; no geometry changes).
static func apply_weather(map: Node3D, map_id: int, weather: int, night: bool) -> void:
	if map == null:
		return
	var we: WorldEnvironment = null
	var sun: DirectionalLight3D = null
	for c: Node in map.get_children():
		if we == null and c is WorldEnvironment:
			we = c as WorldEnvironment
		elif sun == null and c is DirectionalLight3D:
			sun = c as DirectionalLight3D
	if we == null or we.environment == null or sun == null:
		return
	var env: Environment = we.environment
	if env.sky == null or not (env.sky.sky_material is ProceduralSkyMaterial):
		return
	_style_environment(env, env.sky.sky_material as ProceduralSkyMaterial, sun, _def(map_id), night, weather)


## Warm glowing bulb for the map's own lamps (visual only).
static func _lamp_fixture(map: Node3D, pos: Vector3) -> void:
	if _lamp_mat == null:
		_lamp_mat = StandardMaterial3D.new()
		_lamp_mat.albedo_color = Color(1.0, 0.95, 0.8)
		_lamp_mat.emission_enabled = true
		_lamp_mat.emission = Color(1.0, 0.9, 0.65)
		_lamp_mat.emission_energy_multiplier = 2.0
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	bulb.mesh = sphere
	bulb.material_override = _lamp_mat
	bulb.position = pos
	map.add_child(bulb)


## A flush ceiling lamp: a pale plate, a glowing bulb and a soft omni light. `pos` is the ceiling.
static func _ceiling_lamp(map: Node3D, pos: Vector3, color: Color, range_m: float, energy: float,
		night: bool) -> void:
	var g := Node3D.new()
	g.position = pos
	map.add_child(g)
	var plate := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.3
	cyl.bottom_radius = 0.34
	cyl.height = 0.07
	cyl.radial_segments = 20
	plate.mesh = cyl
	plate.material_override = PropLibrary.color_material(Color(0.93, 0.9, 0.82))
	plate.position.y = -0.035
	g.add_child(plate)
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.2
	sphere.radial_segments = 16
	sphere.rings = 8
	bulb.mesh = sphere
	bulb.material_override = PropLibrary.color_material(color, true)
	bulb.position.y = -0.11
	g.add_child(bulb)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.18, 0)
	light.light_color = color
	light.omni_range = range_m * (1.2 if night else 1.0)
	light.light_energy = energy * (1.35 if night else 1.0)
	light.shadow_enabled = false
	map.add_child(light)


## A grid of soft lamps spread over the whole map, so night rounds stay readable.
static func _night_lamps(map: Node3D, d: Dictionary) -> void:
	var half: float = d["half"]
	var wall_h: float = d["wall_h"]
	var outdoor := wall_h < 3.0
	var y := 2.7 if outdoor else minf(wall_h - 0.4, 3.0)
	var offsets: Array[float] = [-0.62, 0.0, 0.62]
	for ox in offsets:
		for oz in offsets:
			if ox == 0.0 and oz == 0.0:
				continue # the map's own lamps usually cover the middle
			_lamp(map, Vector3(ox * half, y, oz * half), Color(1.0, 0.93, 0.78), 15.0, 2.1, outdoor)
	if wall_h > 5.0: # two-storey maps: a second, dimmer layer for the upper floor
		for ox in offsets:
			for oz in offsets:
				if ox == 0.0 and oz == 0.0:
					continue
				_lamp(map, Vector3(ox * half, wall_h - 1.5, oz * half), Color(1.0, 0.9, 0.75), 12.0, 1.7, false)


static func _lamp(map: Node3D, pos: Vector3, color: Color, range_m: float, energy: float, pole: bool) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.omni_range = range_m
	light.light_energy = energy
	light.shadow_enabled = false
	map.add_child(light)
	_lamp_fixture(map, pos)
	var post := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.05
	cyl.height = maxf(pos.y - (0.1 if pole else 0.15), 0.1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.18, 0.2)
	post.mesh = cyl
	post.material_override = mat
	post.position = pos - Vector3(0, cyl.height * 0.5 + 0.13, 0)
	map.add_child(post)


## Subtle world-space grain so walls and floors aren't flat colour.
static func _surface_material(color: Color) -> Material:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08
		noise.fractal_octaves = 3
		var ramp := Gradient.new() # squeeze the noise into a narrow, light range
		ramp.set_color(0, Color(0.86, 0.86, 0.86))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		var tex := NoiseTexture2D.new()
		tex.noise = noise
		tex.color_ramp = ramp
		tex.seamless = true
		tex.width = 256
		tex.height = 256
		_grain = tex
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = _grain
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.3, 0.3, 0.3)
	mat.roughness = 0.9
	return mat


static func _solid(map: Node3D, center: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _surface_material(color)
	body.add_child(mi)
	map.add_child(body)


## A rotated solid slab (stairs), with the same grain material as walls.
static func _ramp(map: Node3D, pos: Vector3, size: Vector3, rot: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _surface_material(color)
	body.add_child(mi)
	map.add_child(body)


static func _floor_tint(map: Node3D, rect: Rect2, color: Color, y := 0.01, thickness := 0.02) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(rect.size.x, thickness, rect.size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _surface_material(color)
	mi.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	map.add_child(mi)


## A flat, non-colliding decorative box: trim, beams, accent panels and signs.
static func _visual_box(map: Node3D, center: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = PropLibrary.color_material(color)
	mi.position = center
	map.add_child(mi)


## Chequered floor tiles (visual only), e.g. the warehouse break room.
static func _checker(map: Node3D, rect: Rect2, tile: float, color_a: Color, color_b: Color) -> void:
	tile = maxf(tile, 0.5)
	var cols := maxi(1, roundi(rect.size.x / tile))
	var rows := maxi(1, roundi(rect.size.y / tile))
	var sx := rect.size.x / float(cols)
	var sz := rect.size.y / float(rows)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(sx - 0.01, 0.024, sz - 0.01)
	var mat_a := PropLibrary.color_material(color_a)
	var mat_b := PropLibrary.color_material(color_b)
	for ix in cols:
		for iz in rows:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat_a if (ix + iz) % 2 == 0 else mat_b
			mi.position = Vector3(rect.position.x + (ix + 0.5) * sx, 0.012, rect.position.y + (iz + 0.5) * sz)
			map.add_child(mi)


## Baseboards and wainscot on both faces of every wall, plus the inner faces of the
## outer shell and a dark cap along the wall tops. Called when a map defines wainscot_color.
static func _wall_trim(map: Node3D, d: Dictionary) -> void:
	var wall_h: float = d["wall_h"]
	var half: float = d["half"]
	var boundary_h: float = float(d.get("boundary_h", wall_h))
	var wain: Color = d.get("wainscot_color", Color(0.4, 0.46, 0.47))
	var trim: Color = d.get("trim_color", Color(0.17, 0.19, 0.2))
	var wh := minf(0.95, wall_h * 0.28)
	# Outer shell, inner faces only.
	_wall_band(map, "x", 0.0, half * 2.0 - 0.5, half - 0.25, -1.0, wh, wain, trim)
	_wall_band(map, "x", 0.0, half * 2.0 - 0.5, -half + 0.25, 1.0, wh, wain, trim)
	_wall_band(map, "z", 0.0, half * 2.0 - 0.5, half - 0.25, -1.0, wh, wain, trim)
	_wall_band(map, "z", 0.0, half * 2.0 - 0.5, -half + 0.25, 1.0, wh, wain, trim)
	_visual_box(map, Vector3(0, boundary_h + 0.035, half), Vector3(half * 2.0, 0.07, 0.6), trim)
	_visual_box(map, Vector3(0, boundary_h + 0.035, -half), Vector3(half * 2.0, 0.07, 0.6), trim)
	_visual_box(map, Vector3(half, boundary_h + 0.035, 0), Vector3(0.6, 0.07, half * 2.0), trim)
	_visual_box(map, Vector3(-half, boundary_h + 0.035, 0), Vector3(0.6, 0.07, half * 2.0), trim)
	# Interior partitions, both faces.
	for w: Vector4 in d["walls"]:
		var sx := w.z
		var sz := w.w
		if sx >= sz:
			_wall_band(map, "x", w.x, sx, w.y + sz * 0.5, -1.0, wh, wain, trim)
			_wall_band(map, "x", w.x, sx, w.y - sz * 0.5, 1.0, wh, wain, trim)
		else:
			_wall_band(map, "z", w.y, sz, w.x + sx * 0.5, -1.0, wh, wain, trim)
			_wall_band(map, "z", w.y, sz, w.x - sx * 0.5, 1.0, wh, wain, trim)
		_visual_box(map, Vector3(w.x, wall_h + 0.03, w.y), Vector3(sx + 0.04, 0.06, sz + 0.04), trim)


## One wall face: wainscot panel and a protruding baseboard. `inward` points into the room.
static func _wall_band(map: Node3D, axis: String, along_center: float, along_len: float,
		face: float, inward: float, wh: float, wain: Color, trim: Color) -> void:
	if axis == "x":
		_visual_box(map, Vector3(along_center, wh * 0.5, face + inward * 0.02),
			Vector3(along_len, wh, 0.02), wain)
		_visual_box(map, Vector3(along_center, 0.09, face + inward * 0.045),
			Vector3(along_len, 0.18, 0.03), trim)
	else:
		_visual_box(map, Vector3(face + inward * 0.02, wh * 0.5, along_center),
			Vector3(0.02, wh, along_len), wain)
		_visual_box(map, Vector3(face + inward * 0.045, 0.09, along_center),
			Vector3(0.03, 0.18, along_len), trim)


## A steel door frame with a wall infill above the opening (visual only; the wall gap
## already has collision-free air, the frame just makes the opening read as a doorway).
static func _door_frame(map: Node3D, center: Vector2, width: float, axis: String, d: Dictionary) -> void:
	var wall_h: float = d["wall_h"]
	var wall_color: Color = d["wall_color"]
	var trim: Color = d.get("trim_color", Color(0.17, 0.19, 0.2))
	var h := minf(2.9, wall_h - 0.8)
	var post := 0.2
	var depth := 0.54
	if axis == "x":
		for s: float in [-1.0, 1.0]:
			_visual_box(map, Vector3(center.x + s * (width * 0.5 + post * 0.5), h * 0.5, center.y),
				Vector3(post, h, depth), trim)
		_visual_box(map, Vector3(center.x, h + 0.07, center.y), Vector3(width + post * 2.0, 0.14, depth), trim)
		_visual_box(map, Vector3(center.x, (h + 0.14 + wall_h) * 0.5, center.y),
			Vector3(width + post * 2.0, wall_h - (h + 0.14), 0.4), wall_color)
	else:
		for s: float in [-1.0, 1.0]:
			_visual_box(map, Vector3(center.x, h * 0.5, center.y + s * (width * 0.5 + post * 0.5)),
				Vector3(depth, h, post), trim)
		_visual_box(map, Vector3(center.x, h + 0.07, center.y), Vector3(depth, 0.14, width + post * 2.0), trim)
		_visual_box(map, Vector3(center.x, (h + 0.14 + wall_h) * 0.5, center.y),
			Vector3(0.4, wall_h - (h + 0.14), width + post * 2.0), wall_color)


## A solid waist-high balustrade between two floor points, with a protruding top rail.
## Keeps players from walking off an upper floor without looking like a plain wall.
static func _railing(map: Node3D, a: Vector3, b: Vector3, color: Color) -> void:
	var mid := (a + b) * 0.5
	var length := a.distance_to(b)
	var yaw := atan2(b.x - a.x, b.z - a.z)
	var body := StaticBody3D.new()
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = Vector3(mid.x, mid.y + 0.52, mid.z)
	body.rotation.y = yaw
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.1, 1.04, length)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _surface_material(color)
	body.add_child(mi)
	map.add_child(body)
	# Top rail and posts sit proud of the panel so it reads as joinery, not plaster.
	var rail_mid := Vector3(mid.x, mid.y + 1.06, mid.z)
	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.18, 0.09, length + 0.08)
	rail.mesh = rm
	rail.material_override = PropLibrary.color_material(color.darkened(0.18))
	rail.position = rail_mid
	rail.rotation.y = yaw
	map.add_child(rail)
	var posts := maxi(2, roundi(length / 1.1))
	for i in range(posts + 1):
		var t := float(i) / float(posts)
		var p := a.lerp(b, t)
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.14, 1.12, 0.14)
		post.mesh = pm
		post.material_override = PropLibrary.color_material(color.darkened(0.12))
		post.position = Vector3(p.x, p.y + 0.56, p.z)
		map.add_child(post)


## A high strip window: dark frame, mullions, lit glass and a sill that faces the room.
static func _window(map: Node3D, center: Vector3, size: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.position = center
	g.rotation_degrees.y = yaw_deg
	map.add_child(g)
	var w := size.x
	var h := size.y
	if _window_mat == null:
		_window_mat = StandardMaterial3D.new()
		_window_mat.albedo_color = Color(0.62, 0.78, 0.92)
		_window_mat.emission_enabled = true
		_window_mat.emission = Color(0.45, 0.65, 0.9)
		_window_mat.emission_energy_multiplier = 0.7
		_window_mat.roughness = 0.2
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(w, h, 0.03)
	glass.mesh = gm
	glass.material_override = _window_mat
	g.add_child(glass)
	var frame_mat := PropLibrary.color_material(Color(0.22, 0.24, 0.26))
	var pieces: Array = [
		[Vector3(0, h * 0.5 + 0.07, 0.02), Vector3(w + 0.28, 0.14, 0.1)],
		[Vector3(0, -h * 0.5 - 0.07, 0.02), Vector3(w + 0.28, 0.14, 0.1)],
		[Vector3(-w * 0.5 - 0.07, 0, 0.02), Vector3(0.14, h + 0.28, 0.1)],
		[Vector3(w * 0.5 + 0.07, 0, 0.02), Vector3(0.14, h + 0.28, 0.1)],
		[Vector3(0, -h * 0.5 - 0.2, 0.06), Vector3(w + 0.5, 0.08, 0.24)],
	]
	var mullions := maxi(1, roundi(w / 1.6))
	for i in range(1, mullions):
		var mx := -w * 0.5 + w * float(i) / float(mullions)
		pieces.append([Vector3(mx, 0, 0.035), Vector3(0.05, h, 0.08)])
	for p: Array in pieces:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = frame_mat
		mi.position = p[0]
		g.add_child(mi)


## A hanging warehouse lamp: chain, shade, glowing bulb and an omni light.
static func _hang_lamp(map: Node3D, pos: Vector3, color: Color, range_m: float, energy: float, night: bool) -> void:
	var lamp := Node3D.new()
	lamp.position = pos
	map.add_child(lamp)
	var chain_h := maxf(4.1 - (pos.y + 0.38), 0.2)
	var chain := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.011
	cm.bottom_radius = 0.011
	cm.height = chain_h
	cm.radial_segments = 8
	chain.mesh = cm
	chain.material_override = PropLibrary.color_material(Color(0.3, 0.31, 0.32))
	chain.position.y = 0.38 + chain_h * 0.5
	lamp.add_child(chain)
	var shade := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.1
	sm.bottom_radius = 0.34
	sm.height = 0.26
	sm.radial_segments = 24
	shade.mesh = sm
	shade.material_override = PropLibrary.color_material(Color(0.25, 0.28, 0.3))
	shade.position.y = 0.25
	lamp.add_child(shade)
	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.11
	bm.height = 0.22
	bm.radial_segments = 16
	bm.rings = 8
	bulb.mesh = bm
	bulb.material_override = PropLibrary.color_material(color, true)
	bulb.position.y = 0.02
	lamp.add_child(bulb)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.12, 0)
	light.light_color = color
	light.omni_range = range_m * (1.25 if night else 1.0)
	light.light_energy = PH.NIGHT_LIGHT_ENERGY if night else energy
	map.add_child(light)


## A wall sign: dark backing board with a white label facing into the room.
static func _sign(map: Node3D, pos: Vector3, yaw_deg: float, text: String, width: float, bg: Color) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	map.add_child(g)
	var border := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width + 0.08, 0.63, 0.04)
	border.mesh = bm
	border.material_override = PropLibrary.color_material(Color(0.09, 0.1, 0.1))
	border.position.z = -0.02
	g.add_child(border)
	var back := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(width, 0.55, 0.06)
	back.mesh = rm
	back.material_override = PropLibrary.color_material(bg)
	g.add_child(back)
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = 0.0055
	label.modulate = Color(0.98, 0.96, 0.9)
	label.outline_size = 8
	label.outline_modulate = Color(0.06, 0.06, 0.06)
	label.position = Vector3(0, 0, 0.04)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.add_child(label)


## A world prop that prop players can copy (and hunters get punished for shooting).
static func _decoy(map: Node3D, id: int, pos: Vector3, yaw: float, index: int) -> void:
	var s := PropLibrary.size(id)
	var body := StaticBody3D.new()
	body.name = "Decoy%d" % index
	body.collision_layer = PH.LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	body.set_meta("prop_id", id)
	body.add_to_group("decoy")
	var cs := CollisionShape3D.new()
	cs.shape = PropLibrary.shape(id)
	cs.position.y = s.y * 0.5
	body.add_child(cs)
	body.add_child(PropLibrary.make_visual(id))
	map.add_child(body)
