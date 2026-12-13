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
##   floor_mat, wall_mat: surface kind from scripts/materials.gd (concrete, plaster,
##     wood_floor, wood, tile, vinyl, carpet, grass, asphalt, metal, painted_metal, glass,
##     fabric, ...). Defaults are picked per map, so a map improves without listing them.
##   boundary_h: height of the outer map-edge walls only (defaults to wall_h)
##   levels: the heights of its floors, when there is more than one (wall decoration: MapDetail, MapFlavor)
##   open_windows: true cuts real holes in the outer shell for windows listed near a boundary,
##     so the glass shows the sky and any outside backdrop (default false = decorative glass)
##   tints:  [[Rect2(x, z, w, d), Color, y?, thickness?, mat?]]  coloured floor areas (visual only);
##           the optional trailing `mat` overrides the guessed floor kind (a String may also
##           stand in for y when no y is needed: [Rect2, Color, "tile"])
##   checker: [[Rect2, tile, Color, Color, mat?]]   chequered floor tiles (visual only)
##   floor_marks: [[Rect2(x, z, w, d), Color, y?, mat?]]  painted floor stripes / rugs (visual only)
##   walls:  [Vector4(cx, cz, size_x, size_z)]       full-height walls (use wall_mat)
##   blocks: [{"r": Vector4(cx, cz, sx, sz), "h": height, "color": Color, "mat": String?,
##             "top": [prop ids], "n": count}]      solid furniture; "top"/"n" put decoys on it;
##             without "mat" a surface kind is guessed from the colour (brown = wood, grey = metal)
##   rooms:  [[Rect2(x, z, w, d), count, [prop ids]]]   decoys scattered on the floor
##   wall_clutter: [[Rect2, count, [prop ids], y?]]  decoys lined up with their backs to real walls
##     (never beside a doorway/opening, 1.3 m kept clear in front); see `_wall_scatter`
##   extra_top: [prop ids]  added to every block's "top" list (e.g. desk fans on all desks)
##   platforms: [{"r": Vector4(cx, cz, sx, sz), "y": centre height, "t": thickness,
##                "color": Color, "mat": String?}]     upper floors / raised slabs
##   ramps: [{"pos": Vector3, "size": Vector3, "rot": Vector3 degrees, "color": Color, "mat": String?}]
##   upper_rooms: [[Rect2, count, [prop ids], y]]         decoys on upper floors
##   fixed_decoys: [[prop id, Vector3 pos, yaw degrees]]  guaranteed placements
##   shelf_dressing: [[prop id, Vector3 pos, yaw degrees]]  non-interactive look-alike stock (visual only)
##   prop_spawn, hunter_spawn: Vector3 (feet position)
##   sky_top, sky_horizon: Color;  sun_rot: Vector3 degrees;  sun_color: Color
##   lights: [[Vector3 pos, Color, range, night_scale?]] (optional accents; night_scale defaults to 1)
##   ceiling_lights: [[Vector3 pos (ceiling), Color, range, energy]]  flush ceiling lamps
##   night_lamps: [[Vector3 pos, Color, range, energy]] (optional; replaces the generic night lamp grid; [] = none)
##   wainscot_color, trim_color: Color               baseboard/wainscot finish on all walls
##   arts: [[Vector3 centre, Vector3 facing, float w, float h]]  a picture or poster (scripts/map_art.gd)
##   wall_panels: [[Vector3 center, Vector3 size, Color, mat?]]  non-colliding accent panels (mat "mirror": 5th value = the way it faces)
##   solids: [[Vector3 center, Vector3 size, Color, mat?]]        extra solid boxes (headers, upper infill)
##   windows: [[Vector3 center, Vector3 size, yaw, clear_or_sides?]]  windows with frames; a bool 4th
##            value = clear glass (real openings), an int = sides (2 mirrors frame/sill both ways)
##   barriers: [[Vector3 center, Vector3 size]]                   invisible collision boxes (seal low boundaries,
##                                                                 stop jumping through a low perimeter wall)
##   boundary_openings: [[side, center, width, bottom, top]]  holes in the outer shell
##     (side = "north" (-z), "south" (+z), "west" (-x), "east" (+x)) so a window can
##     actually look outside; the shell is built in segments around each opening.
##   set_dressing: [[prop id, Vector3 pos, yaw]]     non-interactive prop visuals (decor only)
##   lit_panels: [[Vector3 center, Vector3 size, Color, energy?]]  glowing visual panels
##     (screens, LED strips, exit signs, city windows at night)
##   films: [[Vector3 center, Vector2 size, Vector3 facing]]  screens with a film running on them (MapLife)
##   hoops: [[Vector3 center, yaw]]                  wall-mounted basketball hoops (visual only)
##   trees: [[Vector3 base, height]]                 leafy yard trees (solid trunk, round canopy)
##   beams: [[Vector3 center, Vector3 size, Color]]  non-colliding roof trusses
##   hang_lights: [[Vector3 pos, Color, range, energy]] hanging lamps with chains
##   signs: [[Vector3 pos, yaw, String text, width, Color]] wall signs
##   doorways: [[Vector2 centre, width, "x"|"z", frame?, floor y?, head height?]]    door frames with infill
##             above; head height > 0 = the map builds the wall over the opening itself
##   gaps: [[Vector2 centre, width, "x"|"z", name, floor y?]]    openings in fences and hedges: no frame, but
##             props keep clear of them and tools/map_check.gd tests them like doors
##   railings: [[Vector3 a, Vector3 b, Color]]        solid waist-high balustrade between floor points
##   bushes: [[Vector3 base, radius]]                 leafy shrubs, round crowns (visual only)
##   scatter_blockers: [[Vector2 centre, radius, floor_y?]] invisible spots decoys must not spawn on (tree
##                                                    trunks, the upstairs House door); floor_y > 1 = upper floor

static var _defs: Array = []
static var _overlays := {} # map id -> [[Rect2, y, kind], ...] floor tints for surface_kind
static var _lamp_mat: StandardMaterial3D
static var _window_mat: StandardMaterial3D
static var _window_mat_clear: StandardMaterial3D


static func defs() -> Array:
	if _defs.is_empty():
		_defs = [_def_warehouse(), _def_office(), _def_house(), _def_supermarket(), _def_playground(), _def_school()]
		for i in _defs.size():
			MapDressing.merge(_defs[i], i) # map pass 3 additions (scripts/map_dressing.gd)
	return _defs


static func count() -> int:
	return defs().size()


## Drop all cached visual materials so the next map build uses the new graphics quality.
## Window glass lives in this class rather than Materials, so clear it here too.
static func refresh_graphics() -> void:
	ViewArms._looks.clear() # (made again for the next pair of arms)
	_window_mat = null
	_window_mat_clear = null
	Materials.refresh()
	WallLooks.refresh()
	MapArt.refresh()
	PropLibrary.refresh_graphics()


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
	var concrete := Color(0.52, 0.52, 0.5)
	var steel := Color(0.52, 0.54, 0.56)
	var steel_dark := Color(0.29, 0.31, 0.33)
	var wood := Color(0.58, 0.42, 0.25)
	var cream := Color(0.84, 0.82, 0.75)
	var warm := Color(1.0, 0.92, 0.76)
	var cool := Color(0.82, 0.92, 1.0)
	var purple := Color(0.85, 0.5, 1.0)
	var amber := Color(1.0, 0.68, 0.34)
	var hud_yellow := Color(0.94, 0.74, 0.16)
	var ceiling := Color(0.7, 0.69, 0.65)
	var ceiling_trim := Color(0.34, 0.36, 0.38)
	var break_tile := Color(0.83, 0.81, 0.74)
	var break_tile_b := Color(0.57, 0.53, 0.45)
	var rec_floor := Color(0.52, 0.38, 0.26)
	var pipe_red := Color(0.56, 0.16, 0.13)
	var hazard := Color(0.93, 0.76, 0.18)
	var id_car := PropLibrary.id_of("Car")
	var id_dumpster := PropLibrary.id_of("Dumpster")
	var id_park_lamp := PropLibrary.id_of("Park Lamp")
	var id_rug := PropLibrary.id_of("Rug")
	var id_toolbox := PropLibrary.id_of("Toolbox")
	var id_archive := PropLibrary.id_of("Archive Box")
	var id_scale := PropLibrary.id_of("Produce Scale")
	var id_mop := PropLibrary.id_of("Mop Bucket")
	var id_can := PropLibrary.id_of("Can Stack")
	var id_cereal := PropLibrary.id_of("Cereal Box")
	var id_coffee := PropLibrary.id_of("Coffee Maker")
	var id_crate := PropLibrary.id_of("Metal Crate")
	var id_box := PropLibrary.id_of("Cardboard Box")
	var id_pallet := PropLibrary.id_of("Pallet Stack")
	var id_pencil := PropLibrary.id_of("Pencil Cup")
	var id_plant := PropLibrary.id_of("Potted Plant")
	# Map prop rework: the corner cells are split into rooms on 0.2 m partitions (1.4 m doors with trims);
	# the cell walls keep 2.2 m framed doors. All walls come from _wall_openings below.
	var walls: Array = []
	var solids: Array = []
	var wall_col := Color(0.84, 0.82, 0.75)
	var trim := Color(0.3, 0.32, 0.32)
	var stall_col := Color(0.42, 0.55, 0.58)
	var bench := PropLibrary.id_of("Bench")
	var arcade := PropLibrary.id_of("Arcade Cabinet")
	var archive := PropLibrary.id_of("Archive Box")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var armchair := PropLibrary.id_of("Armchair")
	var mop := PropLibrary.id_of("Mop Bucket")
	var ladder := PropLibrary.id_of("Step Ladder")
	var gas := PropLibrary.id_of("Gas Cylinder")
	var sacks := PropLibrary.id_of("Sack Pile")
	var desk_fan := PropLibrary.id_of("Desk Fan")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var guitar := PropLibrary.id_of("Guitar Stand")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var tool_cart := PropLibrary.id_of("Tool Cart")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var mug := PropLibrary.id_of("Mug")
	var book_pile := PropLibrary.id_of("Book Pile")
	var cushion := PropLibrary.id_of("Cushion")
	var shoes := PropLibrary.id_of("Shoe Pair")
	var towels := PropLibrary.id_of("Towel Stack")
	var fruit_bowl := PropLibrary.id_of("Fruit Bowl")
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

	# --- a real roof: liner panels around ten skylights (four over the aisle, six over the rooms)
	for side_x: float in [-27.5, -12.5, 12.5, 27.5]:
		platforms.append({"r": Vector4(side_x, 0, 5, 60), "y": 4.08, "t": 0.18,
			"color": ceiling, "mat": "painted_metal"})
	for band_x: float in [-20.0, 20.0]:
		for band: Vector2 in [Vector2(-27, 6), Vector2(-10, 12), Vector2(10, 12), Vector2(27, 6)]:
			platforms.append({"r": Vector4(band_x, band.x, 10, band.y), "y": 4.08, "t": 0.18,
				"color": ceiling, "mat": "painted_metal"})
	for band: Vector2 in [Vector2(-26, 8), Vector2(-12, 4), Vector2(0, 4), Vector2(12, 4), Vector2(26, 8)]:
		platforms.append({"r": Vector4(0, band.x, 20, band.y), "y": 4.08, "t": 0.18,
			"color": ceiling, "mat": "painted_metal"})
	for sky: Vector2 in [Vector2(0, -18), Vector2(0, -6), Vector2(0, 6), Vector2(0, 18),
			Vector2(20, -20), Vector2(20, 0), Vector2(20, 20),
			Vector2(-20, -20), Vector2(-20, 0), Vector2(-20, 20)]:
		var sx := sky.x
		var sz := sky.y
		# Sky visible from the floor; the glass is clear and casts no shadow.
		panels.append([Vector3(sx, 4.045, sz), Vector3(9.7, 0.04, 7.7), Color(0.55, 0.72, 0.9, 0.6), "glass"])
		panels.append([Vector3(sx, 4.02, sz - 4.03), Vector3(10.4, 0.14, 0.18), steel_dark, "metal"])
		panels.append([Vector3(sx, 4.02, sz + 4.03), Vector3(10.4, 0.14, 0.18), steel_dark, "metal"])
		panels.append([Vector3(sx - 5.03, 4.02, sz), Vector3(0.18, 0.14, 8.2), steel_dark, "metal"])
		panels.append([Vector3(sx + 5.03, 4.02, sz), Vector3(0.18, 0.14, 8.2), steel_dark, "metal"])
		for mx: float in [-2.5, 2.5]:
			panels.append([Vector3(sx + mx, 4.015, sz), Vector3(0.07, 0.08, 7.7), ceiling_trim, "metal"])
	# Roof deck seams and a slightly drawn-in fascia make the liner read as panels, not one slab.
	for seam: float in [-27.0, -21.0, -15.0, -9.0, -3.0, 3.0, 9.0, 15.0, 21.0, 27.0]:
		panels.append([Vector3(0, 3.985, seam), Vector3(59.4, 0.035, 0.07), Color(0.47, 0.49, 0.51), "metal"])
	for seam_x: float in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]:
		panels.append([Vector3(seam_x, 3.985, 0), Vector3(0.07, 0.035, 59.4), Color(0.47, 0.49, 0.51), "metal"])

	# --- floor markings: rack lanes in the hall, painted floor-stock bays, dock staging lanes, staging pad
	for rx: float in [-5.0, 0.0, 5.0]:
		for side: float in [-1.0, 1.0]:
			marks.append([Rect2(rx + side * 0.72 - 0.06, -28.2, 0.12, 16.4), hud_yellow])
			marks.append([Rect2(rx + side * 0.72 - 0.06, 11.8, 0.12, 16.4), hud_yellow])
	for fb: Vector2 in [Vector2(-6.6, -7.2), Vector2(6.6, -7.2), Vector2(-6.6, 8.3), Vector2(6.6, 8.3),
			Vector2(-3.0, -6.0), Vector2(3.0, 6.0)]: # the last two: map pass 1.19.0
		marks.append([Rect2(fb.x - 1.4, fb.y - 0.7, 2.8, 0.1), hud_yellow])
		marks.append([Rect2(fb.x - 1.4, fb.y + 0.6, 2.8, 0.1), hud_yellow])
		marks.append([Rect2(fb.x - 1.4, fb.y - 0.7, 0.1, 1.4), hud_yellow])
		marks.append([Rect2(fb.x + 1.3, fb.y - 0.7, 0.1, 1.4), hud_yellow])
	for lz: float in [-7.3, -4.95, -2.6, 0.85, 2.15]: # 0.85 / 2.15: the third staging row (1.19.0)
		marks.append([Rect2(12.8, lz, 6.0, 0.12), hud_yellow])
	marks.append([Rect2(23.4, -5.2, 0.12, 10.4), amber])
	marks.append([Rect2(16.0, -24.1, 8.0, 0.14), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(16.0, -16.0, 8.0, 0.14), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(16.0, -24.1, 0.14, 8.1), Color(0.95, 0.55, 0.2)])
	marks.append([Rect2(23.9, -24.1, 0.14, 8.1), Color(0.95, 0.55, 0.2)])
	# Painted "H" inside the hunter spawn ring.
	marks.append([Rect2(17.6, -21.7, 0.35, 3.4), Color(0.95, 0.78, 0.3)])
	marks.append([Rect2(22.05, -21.7, 0.35, 3.4), Color(0.95, 0.78, 0.3)])
	marks.append([Rect2(17.6, -20.15, 4.8, 0.35), Color(0.95, 0.78, 0.3)])
	for rz: float in [-14.6, -19.4, -24.2]:
		marks.append([Rect2(-27.6, rz - 0.78, 13.2, 0.1), hud_yellow])
		marks.append([Rect2(-27.6, rz + 0.68, 13.2, 0.1), hud_yellow])
	marks.append([Rect2(29.1, -12.95, 0.5, 0.5), Color(0.85, 0.2, 0.15)]) # forklift charge point
	marks.append([Rect2(25.7, -14.3, 2.6, 3.4), Color(0.2, 0.45, 0.25)])

	# --- accent walls, pegboard and the roller door on the loading bay
	# (append, never `panels =`: until 1.21.0 that threw away the skylight glass, bars and roof seams)
	panels.append_array([
		[Vector3(-25.15, 1.2, 29.70), Vector3(9.0, 2.0, 0.02), Color(0.34, 0.17, 0.18), "fabric"], # rec accent wall
		[Vector3(20.0, 1.1, -29.70), Vector3(16.0, 1.7, 0.02), Color(0.22, 0.25, 0.28), "painted_metal"], # staging wall
		[Vector3(-29.70, 1.25, -20.0), Vector3(0.02, 0.35, 18.0), Color(0.95, 0.75, 0.2), "painted"], # storage stripe
		[Vector3(-26.5, 1.9, -10.26), Vector3(6.4, 1.0, 0.02), Color(0.52, 0.42, 0.3), "wood"], # pegboard
		[Vector3(29.745, 1.6, 0.0), Vector3(0.008, 3.1, 8.0), Color(0.52, 0.54, 0.55), "metal"], # roller door
	])
	for sy: float in [0.55, 0.95, 1.35, 1.75, 2.15, 2.55]:
		panels.append([Vector3(29.735, sy, 0.0), Vector3(0.008, 0.06, 8.0), Color(0.4, 0.42, 0.44), "metal"])
	panels.append([Vector3(29.70, 3.22, 0.0), Vector3(0.02, 0.28, 8.4), hud_yellow, "painted"])
	# --- room features (visual only) for the split cells
	# Kitchenette: tiled splashback, sink and tap in the counter, wall cupboards.
	panels.append([Vector3(20.25, 1.35, 29.68), Vector3(5.2, 0.8, 0.02), Color(0.6, 0.78, 0.74), "tile"])
	panels.append([Vector3(22.2, 0.935, 29.38), Vector3(0.62, 0.012, 0.44), Color(0.64, 0.67, 0.69), "metal"])
	panels.append([Vector3(22.2, 0.93, 29.38), Vector3(0.46, 0.008, 0.3), Color(0.16, 0.18, 0.2), "metal"])
	panels.append([Vector3(22.2, 1.08, 29.62), Vector3(0.04, 0.26, 0.04), Color(0.7, 0.72, 0.74), "metal"])
	panels.append([Vector3(19.6, 2.1, 29.5), Vector3(4.0, 0.7, 0.36), Color(0.7, 0.68, 0.61), "painted"])
	for seam_x: float in [18.6, 19.6, 20.6]:
		panels.append([Vector3(seam_x, 2.1, 29.31), Vector3(0.02, 0.66, 0.02), Color(0.55, 0.53, 0.47), "painted"])
	# Break room: noticeboard and clock; shift office: rota board; meeting room: whiteboard.
	panels.append([Vector3(13.75, 1.68, 29.66), Vector3(2.2, 0.95, 0.04), Color(0.66, 0.52, 0.3), "wood"])
	for note_x: float in [13.1, 13.5, 14.1, 14.45]:
		panels.append([Vector3(note_x, 1.75, 29.63), Vector3(0.24, 0.3, 0.015), Color(0.92, 0.9, 0.82), "painted"])
	panels.append([Vector3(10.24, 2.4, 25.8), Vector3(0.04, 0.54, 0.54), Color(0.94, 0.93, 0.88), "painted"])
	panels.append([Vector3(26.5, 1.58, 29.66), Vector3(2.6, 1.1, 0.04), Color(0.9, 0.9, 0.86), "painted"])
	panels.append([Vector3(26.5, 1.58, 29.69), Vector3(2.7, 1.2, 0.02), Color(0.3, 0.32, 0.34), "metal"])
	panels.append([Vector3(29.66, 1.6, 16.6), Vector3(0.04, 1.0, 2.4), Color(0.92, 0.92, 0.9), "painted"])
	# First aid box and green cross; security office monitor wall; tool crib pegboard.
	panels.append([Vector3(21.32, 1.7, 10.95), Vector3(0.06, 0.6, 0.5), Color(0.92, 0.92, 0.9), "painted"])
	panels.append([Vector3(21.28, 1.7, 10.95), Vector3(0.02, 0.3, 0.1), Color(0.2, 0.55, 0.3), "painted"])
	panels.append([Vector3(21.28, 1.7, 10.95), Vector3(0.02, 0.1, 0.3), Color(0.2, 0.55, 0.3), "painted"])
	for mx: float in [-19.2, -17.8, -16.4]:
		panels.append([Vector3(mx, 1.8, 29.66), Vector3(1.2, 0.7, 0.05), Color(0.1, 0.11, 0.13), "painted_metal"])
		panels.append([Vector3(mx, 1.8, 29.63), Vector3(1.05, 0.58, 0.01), Color(0.2, 0.32, 0.36), "painted"])
	panels.append([Vector3(-27.6, 1.9, 10.24), Vector3(3.4, 1.1, 0.03), Color(0.52, 0.42, 0.3), "wood"])
	# Toilets: tiled dado on the stall walls.
	panels.append([Vector3(15.12, 0.7, 14.4), Vector3(0.02, 1.4, 8.6), Color(0.78, 0.84, 0.86), "tile"])
	# Rec room: panelled accent wall, dartboard and string lights, inside the rec room only.
	for bx: float in [-28.8, -27.0, -25.2, -23.4, -21.6]:
		panels.append([Vector3(bx, 1.2, 29.64), Vector3(0.08, 1.86, 0.1), Color(0.27, 0.13, 0.14), "wood"])
	panels.append([Vector3(-25.15, 2.22, 29.66), Vector3(9.0, 0.12, 0.06), Color(0.52, 0.36, 0.22), "wood"])
	panels.append([Vector3(-24.6, 2.6, 29.6), Vector3(0.62, 0.62, 0.05), Color(0.78, 0.3, 0.2), "painted"])
	for lx2: float in [-28.5, -26.5, -24.5, -22.5]:
		panels.append([Vector3(lx2, 2.9, 29.5), Vector3(0.1, 0.1, 0.05), Color(1.0, 0.78, 0.4), "painted_metal"])
	# Fire-hose cabinet and safety posters in the storage room.
	panels.append([Vector3(-29.68, 2.55, -11.5), Vector3(0.04, 0.9, 2.0), Color(0.15, 0.16, 0.17), "metal"])
	panels.append([Vector3(-29.64, 2.55, -11.5), Vector3(0.03, 0.76, 1.86), Color(0.9, 0.88, 0.8), "painted"])
	panels.append([Vector3(-29.62, 2.6, -11.5), Vector3(0.02, 0.52, 0.52), Color(0.2, 0.42, 0.24), "painted"])
	panels.append([Vector3(-11.0, 2.2, -29.68), Vector3(1.8, 1.0, 0.04), Color(0.78, 0.44, 0.18), "painted"])
	panels.append([Vector3(-11.0, 2.2, -29.65), Vector3(0.5, 0.5, 0.02), Color(0.92, 0.88, 0.75), "painted"])
	# Staging: briefing board on the east wall, equipment shelf and a weapons rack.
	panels.append([Vector3(29.65, 2.1, -28.22), Vector3(0.05, 1.15, 2.5), Color(0.62, 0.48, 0.28), "wood"])
	for bz4: float in [-29.0, -28.5, -27.9, -27.3]:
		panels.append([Vector3(29.62, 2.3, bz4), Vector3(0.015, 0.5, 0.4), Color(0.92, 0.9, 0.82), "painted"])
	panels.append([Vector3(12.4, 1.6, -29.6), Vector3(1.8, 0.06, 0.48), Color(0.5, 0.4, 0.28), "wood"])
	panels.append([Vector3(12.4, 2.3, -29.6), Vector3(1.8, 0.06, 0.48), Color(0.5, 0.4, 0.28), "wood"])
	for rx2: float in [11.7, 13.1]:
		panels.append([Vector3(rx2, 1.95, -29.62), Vector3(0.06, 1.5, 0.06), steel, "metal"])
	# Loading bay: roller door tracks, bumpers, dock leveler and hazard chevrons.
	panels.append([Vector3(29.45, 1.6, -4.15), Vector3(0.32, 3.2, 0.16), steel_dark, "metal"])
	panels.append([Vector3(29.45, 1.6, 4.15), Vector3(0.32, 3.2, 0.16), steel_dark, "metal"])
	panels.append([Vector3(29.35, 3.35, 0.0), Vector3(0.55, 0.5, 8.6), Color(0.4, 0.42, 0.44), "metal"])
	for bz2: float in [-3.4, 3.4]:
		panels.append([Vector3(29.15, 0.5, bz2), Vector3(0.5, 0.8, 0.5), hazard, "painted_metal"])
		panels.append([Vector3(29.15, 0.5, bz2), Vector3(0.51, 0.2, 0.51), Color(0.16, 0.16, 0.17), "painted_metal"])
	panels.append([Vector3(27.9, 0.03, 0.0), Vector3(3.4, 0.06, 7.4), Color(0.4, 0.42, 0.44), "metal"])
	for hz3: float in [-3.0, 0.0, 3.0]:
		panels.append([Vector3(27.9, 0.065, hz3), Vector3(3.4, 0.01, 0.3), Color(0.3, 0.31, 0.33), "metal"])
	# Crown trim under the roof: outer shell and the corner-room partitions.
	for face: float in [30.0 - 0.31, -30.0 + 0.31]:
		panels.append([Vector3(0, 3.93, face), Vector3(59.2, 0.14, 0.1), Color(0.3, 0.32, 0.32), "painted"])
		panels.append([Vector3(face, 3.93, 0), Vector3(0.1, 0.14, 59.2), Color(0.3, 0.32, 0.32), "painted"])
	# Structural pilasters along the outer walls and base/cap details on the aisle columns.
	for side: Vector4 in [Vector4(-10, -29.72, 1, 0), Vector4(10, -29.72, 1, 0),
			Vector4(-10, 29.72, 1, 0), Vector4(10, 29.72, 1, 0)]:
		panels.append([Vector3(side.x, 1.95, side.y), Vector3(0.6, 3.8, 0.34), Color(0.66, 0.64, 0.58), "concrete"])
		panels.append([Vector3(side.x, 0.2, side.y), Vector3(0.8, 0.4, 0.5), Color(0.4, 0.4, 0.38), "concrete"])
		panels.append([Vector3(side.x, 3.82, side.y), Vector3(0.8, 0.16, 0.5), Color(0.4, 0.4, 0.38), "concrete"])
	for side: Vector4 in [Vector4(-29.72, -10, 0, 1), Vector4(29.72, -10, 0, 1),
			Vector4(-29.72, 10, 0, 1), Vector4(29.72, 10, 0, 1)]:
		panels.append([Vector3(side.x, 1.95, side.y), Vector3(0.34, 3.8, 0.6), Color(0.66, 0.64, 0.58), "concrete"])
		panels.append([Vector3(side.x, 0.2, side.y), Vector3(0.5, 0.4, 0.8), Color(0.4, 0.4, 0.38), "concrete"])
		panels.append([Vector3(side.x, 3.82, side.y), Vector3(0.5, 0.16, 0.8), Color(0.4, 0.4, 0.38), "concrete"])
	for cx in [-9.45, 9.45]:
		for cz in [-24.0, -12.0, 0.0, 12.0, 24.0]:
			panels.append([Vector3(cx, 0.2, cz), Vector3(0.56, 0.36, 0.56), steel_dark, "metal"])
			panels.append([Vector3(cx, 0.5, cz), Vector3(0.4, 0.12, 0.4), hud_yellow, "painted"])
			panels.append([Vector3(cx, 3.9, cz), Vector3(0.52, 0.12, 0.52), steel_dark, "metal"])
	# Surface conduit with junction boxes: the small industrial cabling that makes a shell feel used.
	panels.append([Vector3(29.68, 3.55, 0), Vector3(0.06, 0.08, 56.0), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(-29.68, 3.55, 0), Vector3(0.06, 0.08, 56.0), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(0, 3.55, 29.68), Vector3(56.0, 0.08, 0.06), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(0, 3.55, -29.68), Vector3(56.0, 0.08, 0.06), Color(0.22, 0.23, 0.24), "metal"])
	for jz: float in [-24.0, -8.0, 8.0, 24.0]:
		panels.append([Vector3(29.62, 3.55, jz), Vector3(0.16, 0.26, 0.34), Color(0.18, 0.19, 0.2), "metal"])
		panels.append([Vector3(-29.62, 3.55, jz), Vector3(0.16, 0.26, 0.34), Color(0.18, 0.19, 0.2), "metal"])
	panels.append([Vector3(29.6, 2.35, 27.4), Vector3(0.1, 2.6, 0.08), Color(0.22, 0.23, 0.24), "metal"])
	panels.append([Vector3(-29.6, 2.35, -28.6), Vector3(0.1, 2.6, 0.08), Color(0.22, 0.23, 0.24), "metal"])
	# Steel thresholds make the six cell doors read as real passages.
	for door: Array in [[Vector2(20, 10), 2.2, "x"], [Vector2(10, 20), 2.2, "z"],
			[Vector2(-20, 10), 2.2, "x"], [Vector2(-10, 20), 2.2, "z"],
			[Vector2(-20, -10), 2.2, "x"], [Vector2(-10, -20), 2.2, "z"]]:
		var dc: Vector2 = door[0]
		if str(door[2]) == "x":
			panels.append([Vector3(dc.x, 0.025, dc.y), Vector3(float(door[1]), 0.035, 0.7), Color(0.4, 0.42, 0.43), "metal"])
		else:
			panels.append([Vector3(dc.x, 0.025, dc.y), Vector3(0.7, 0.035, float(door[1])), Color(0.4, 0.42, 0.43), "metal"])

	# --- outside: the yard and backdrop seen through the new window holes (visual only)
	var yard := Color(0.3, 0.31, 0.3)
	var grass_out := Color(0.3, 0.42, 0.25)
	var brick := Color(0.5, 0.32, 0.25)
	var slate := Color(0.38, 0.4, 0.43)
	panels.append([Vector3(0, -0.55, 0), Vector3(600, 1.0, 600), grass_out, "grass"]) # distant ground
	# Four asphalt aprons hug the building so the wall never meets empty void.
	panels.append([Vector3(0, -0.5, -54), Vector3(150, 1.0, 48), yard, "asphalt"])
	panels.append([Vector3(0, -0.5, 54), Vector3(150, 1.0, 48), yard, "asphalt"])
	panels.append([Vector3(-54, -0.5, 0), Vector3(48, 1.0, 60), yard, "asphalt"])
	panels.append([Vector3(54, -0.5, 0), Vector3(48, 1.0, 60), yard, "asphalt"])
	# Distant simple warehouses and offices: enough silhouette to make the yard feel real.
	for b: Array in [
		[Vector3(-18.0, 5.5, 52.0), Vector3(16.0, 11.0, 12.0), brick],
		[Vector3(14.0, 4.0, 56.0), Vector3(20.0, 8.0, 14.0), slate],
		[Vector3(42.0, 6.5, 50.0), Vector3(14.0, 13.0, 12.0), Color(0.46, 0.46, 0.44)],
		[Vector3(-44.0, 4.5, 54.0), Vector3(18.0, 9.0, 12.0), Color(0.52, 0.44, 0.36)],
		[Vector3(-15.0, 4.0, -54.0), Vector3(18.0, 8.0, 14.0), slate],
		[Vector3(16.0, 6.0, -58.0), Vector3(16.0, 12.0, 12.0), Color(0.44, 0.34, 0.3)],
		[Vector3(46.0, 5.0, -52.0), Vector3(14.0, 10.0, 14.0), Color(0.48, 0.5, 0.52)],
		[Vector3(-50.0, 5.0, -50.0), Vector3(20.0, 10.0, 12.0), Color(0.4, 0.42, 0.44)],
		[Vector3(54.0, 4.0, -18.0), Vector3(12.0, 8.0, 16.0), brick],
		[Vector3(58.0, 6.5, 20.0), Vector3(14.0, 13.0, 12.0), slate],
		[Vector3(-56.0, 4.5, 18.0), Vector3(14.0, 9.0, 18.0), Color(0.44, 0.46, 0.42)],
		[Vector3(-58.0, 6.0, -16.0), Vector3(12.0, 12.0, 14.0), Color(0.52, 0.4, 0.32)],
	]:
		var bc: Vector3 = b[0]
		var bs: Vector3 = b[1]
		panels.append([bc, bs, b[2], "concrete"])
		panels.append([bc + Vector3(0, bs.y * 0.5 + 0.12, 0),
			Vector3(bs.x + 0.8, 0.24, bs.z + 0.8), Color(0.24, 0.26, 0.28), "metal"])
		# A band of windows and a rooftop unit make each mass read as a building.
		if absf(bc.z) > absf(bc.x):
			var face_z := signf(bc.z)
			panels.append([bc + Vector3(0, bs.y * 0.1, -face_z * (bs.z * 0.5 + 0.02)),
				Vector3(bs.x * 0.7, bs.y * 0.32, 0.05), Color(0.16, 0.2, 0.24), "glass"])
			panels.append([bc + Vector3(0, bs.y * 0.5 + 0.4, 0),
				Vector3(bs.x * 0.3, 0.7, bs.z * 0.3), Color(0.34, 0.36, 0.38), "metal"])
		else:
			var face_x := signf(bc.x)
			panels.append([bc + Vector3(-face_x * (bs.x * 0.5 + 0.02), bs.y * 0.1, 0),
				Vector3(0.05, bs.y * 0.32, bs.z * 0.7), Color(0.16, 0.2, 0.24), "glass"])
			panels.append([bc + Vector3(0, bs.y * 0.5 + 0.4, 0),
				Vector3(bs.x * 0.3, 0.7, bs.z * 0.3), Color(0.34, 0.36, 0.38), "metal"])
	# Low hedge and fence lines frame the yard; a yard light post outside the dock.
	for hedge_x: float in [-46.0, -28.0]:
		panels.append([Vector3(hedge_x, 0.55, 43.0), Vector3(16.0, 1.1, 1.0), Color(0.2, 0.36, 0.2), "grass"])
	panels.append([Vector3(38.0, 0.55, -42.0), Vector3(26.0, 1.1, 1.0), Color(0.2, 0.36, 0.2), "grass"])
	for fz2: float in [-40.0, -20.0, 0.0, 20.0, 40.0]:
		panels.append([Vector3(47.0, 0.9, fz2), Vector3(0.12, 1.8, 0.12), steel_dark, "metal"])
	panels.append([Vector3(47.0, 1.6, 0), Vector3(0.08, 0.08, 80.0), steel, "metal"])
	panels.append([Vector3(47.0, 0.9, 0), Vector3(0.08, 0.08, 80.0), steel, "metal"])
	# Painted parking bays on the east apron.
	for pz3: float in [-12.0, -4.0, 4.0, 12.0]:
		marks.append([Rect2(33.0, pz3, 12.0, 0.12), Color(0.88, 0.86, 0.74)])
	marks.append([Rect2(33.0, -13.0, 0.12, 26.0), Color(0.88, 0.86, 0.74)])

	# --- high strip windows on all outer walls (the loading bay keeps its roller door).
	# The trailing true makes the builder cut a real hole, so the glass shows the yard.
	windows = [
		[Vector3(0.0, 2.9, 29.69), Vector3(14.0, 1.0, 0.06), 180.0, true],
		[Vector3(-25.25, 2.9, 29.69), Vector3(8.5, 1.0, 0.06), 180.0, true],
		[Vector3(-17.75, 2.9, 29.69), Vector3(4.5, 1.0, 0.06), 180.0, true],
		[Vector3(-12.5, 2.9, 29.69), Vector3(4.0, 1.0, 0.06), 180.0, true],
		[Vector3(13.75, 2.9, 29.69), Vector3(6.5, 1.0, 0.06), 180.0, true],
		[Vector3(26.5, 2.9, 29.69), Vector3(6.0, 1.0, 0.06), 180.0, true],
		[Vector3(-20.0, 2.9, -29.69), Vector3(13.0, 1.0, 0.06), 0.0, true],
		[Vector3(20.0, 2.9, -29.69), Vector3(13.0, 1.0, 0.06), 0.0, true],
		[Vector3(0.0, 2.9, -29.69), Vector3(14.0, 1.0, 0.06), 0.0, true],
		[Vector3(29.69, 2.9, 25.0), Vector3(7.0, 1.0, 0.06), 270.0, true],
		[Vector3(29.69, 2.9, 16.6), Vector3(3.4, 1.0, 0.06), 270.0, true],
		[Vector3(29.69, 2.9, 12.2), Vector3(3.4, 1.0, 0.06), 270.0, true],
		[Vector3(29.69, 2.9, -20.0), Vector3(13.0, 1.0, 0.06), 270.0, true],
		[Vector3(-29.69, 2.9, 25.6), Vector3(8.0, 1.0, 0.06), 90.0, true],
		[Vector3(-29.69, 2.9, 14.4), Vector3(7.8, 1.0, 0.06), 90.0, true],
		[Vector3(-29.69, 2.9, 0.0), Vector3(14.0, 1.0, 0.06), 90.0, true],
		[Vector3(-29.69, 2.9, -20.0), Vector3(13.0, 1.0, 0.06), 90.0, true],
	]


	# --- roof trusses, purlins, sprinkler mains and hanging lamps
	for bz: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		beams.append([Vector3(0, 3.86, bz), Vector3(59.6, 0.18, 0.22), steel_dark])
	for bx: float in [-20.0, -6.0, 6.0, 20.0]:
		beams.append([Vector3(bx, 3.94, 0.0), Vector3(0.16, 0.14, 59.6), steel_dark])
	# Truss hangers and diagonal-ish braces give the roof some depth below the liner.
	for bz3: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		for bx3: float in [-20.0, -6.0, 6.0, 20.0]:
			beams.append([Vector3(bx3, 3.96, bz3), Vector3(0.12, 0.14, 0.12), ceiling_trim])
	for pipe_x: float in [-8.8, 8.8]:
		panels.append([Vector3(pipe_x, 3.9, 0), Vector3(0.07, 0.07, 56.0), pipe_red, "metal"])
		for hz4: float in [-24.0, -18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0, 24.0]:
			panels.append([Vector3(pipe_x, 3.82, hz4), Vector3(0.16, 0.18, 0.16), Color(0.5, 0.3, 0.24), "metal"])
			panels.append([Vector3(pipe_x, 3.74, hz4), Vector3(0.05, 0.08, 0.05), Color(0.3, 0.2, 0.18), "metal"])
	# Main ventilation duct along the aisle, with hangers and grilles.
	panels.append([Vector3(6.9, 3.58, 0), Vector3(1.0, 0.55, 48.0), Color(0.64, 0.66, 0.68), "metal"])
	for dz2: float in [-24.0, -18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0, 24.0]:
		panels.append([Vector3(6.9, 3.9, dz2), Vector3(0.06, 0.55, 0.06), steel_dark, "metal"])
		panels.append([Vector3(6.36, 3.5, dz2), Vector3(0.02, 0.26, 0.8), Color(0.34, 0.36, 0.38), "metal"])
	for duct_z: float in [-20.0, -8.0, 4.0, 16.0]:
		panels.append([Vector3(6.9, 3.84, duct_z), Vector3(1.1, 0.12, 1.4), Color(0.5, 0.52, 0.54), "metal"])
	hang = [
		[Vector3(2.5, 2.9, -20), warm, 11.0, 3.6, 4.0], # from a skylight bar, over the aisle
		[Vector3(2.5, 2.9, 20), warm, 11.0, 3.6, 4.0],
		[Vector3(-20, 2.9, -12), cool, 10.0, 3.6],
		[Vector3(-20, 2.9, -26), cool, 10.0, 3.4],
		[Vector3(-26, 2.7, -10.7), amber, 6.0, 3.2],
		[Vector3(20, 2.9, 3), cool, 11.0, 3.8, 3.9],
		[Vector3(-20, 2.9, 0), warm, 11.0, 3.8, 3.9],
		[Vector3(20, 2.9, -26), warm, 12.0, 4.0],
		[Vector3(27.5, 2.8, -26), amber, 8.0, 3.4],
		[Vector3(-25.2, 2.9, 25.6), purple, 6.0, 3.0],
		[Vector3(13.75, 2.9, 25.6), warm, 6.5, 3.0],
	]


	# --- room signs mounted above the door frames and on the long walls
	signs = [
		[Vector3(20.0, 2.62, 10.3), 180.0, "STAFF AREA", 2.0, Color(0.1, 0.3, 0.28)],
		[Vector3(10.3, 2.62, 20.0), 270.0, "STAFF AREA", 2.0, Color(0.1, 0.3, 0.28)],
		[Vector3(-20.0, 2.62, 10.3), 180.0, "WORKSHOP", 2.0, Color(0.36, 0.12, 0.14)],
		[Vector3(-10.3, 2.62, 20.0), 90.0, "WORKSHOP", 2.0, Color(0.36, 0.12, 0.14)],
		[Vector3(-20.0, 2.62, -10.3), 0.0, "STORAGE", 2.0, Color(0.2, 0.22, 0.2)],
		[Vector3(-10.3, 2.62, -20.0), 90.0, "STORAGE", 2.0, Color(0.2, 0.22, 0.2)],
		[Vector3(27.8, 2.62, 9.88), 180.0, "DRIVERS", 1.3, Color(0.2, 0.24, 0.24)],
		[Vector3(13.75, 2.62, 21.32), 0.0, "BREAK ROOM", 1.5, Color(0.1, 0.3, 0.28)],
		[Vector3(20.25, 2.62, 21.32), 0.0, "KITCHEN", 1.3, Color(0.1, 0.3, 0.28)],
		[Vector3(26.5, 2.62, 21.32), 0.0, "SHIFT OFFICE", 1.5, Color(0.16, 0.22, 0.34)],
		[Vector3(12.5, 2.62, 18.68), 180.0, "LOCKERS", 1.3, Color(0.2, 0.24, 0.24)],
		[Vector3(18.68, 2.62, 12.2), 270.0, "MEN", 0.9, Color(0.16, 0.28, 0.42)],
		[Vector3(18.68, 2.62, 16.6), 270.0, "WOMEN", 1.0, Color(0.42, 0.18, 0.3)],
		[Vector3(21.32, 2.62, 12.2), 90.0, "FIRST AID", 1.3, Color(0.16, 0.42, 0.24)],
		[Vector3(22.4, 2.62, 18.68), 180.0, "MEETING", 1.2, Color(0.16, 0.22, 0.34)],
		[Vector3(-25.25, 2.62, 21.32), 0.0, "REC ROOM", 1.4, Color(0.36, 0.12, 0.14)],
		[Vector3(-17.75, 2.62, 21.32), 0.0, "SECURITY", 1.3, Color(0.16, 0.22, 0.34)],
		[Vector3(-12.5, 2.62, 21.32), 0.0, "PARTS", 1.0, Color(0.2, 0.24, 0.24)],
		[Vector3(-21.32, 2.62, 14.4), 270.0, "TOOL CRIB", 1.3, Color(0.36, 0.26, 0.12)],
		[Vector3(-25.6, 2.62, 18.68), 180.0, "TOOL CRIB", 1.3, Color(0.36, 0.26, 0.12)],
		[Vector3(-18.68, 2.62, 12.2), 90.0, "CLEANER", 1.2, Color(0.2, 0.24, 0.24)],
		[Vector3(-14.4, 2.62, 18.68), 180.0, "PPE", 0.8, Color(0.52, 0.4, 0.1)],
		[Vector3(29.70, 2.95, -7.0), 270.0, "LOADING BAY 1", 3.0, Color(0.42, 0.25, 0.08)],
		[Vector3(28.1, 2.75, -29.70), 0.0, "HUNTER STAGING", 2.6, Color(0.3, 0.1, 0.1)],
		[Vector3(-29.70, 2.5, 8.5), 90.0, "DISPATCH", 2.4, Color(0.1, 0.16, 0.3)],
		[Vector3(-29.70, 2.75, -4.8), 90.0, "PARCELS OUT", 2.0, Color(0.2, 0.3, 0.22)],
		[Vector3(-29.70, 3.35, -11.5), 90.0, "FIRE HOSE", 1.6, Color(0.5, 0.12, 0.1)],
		[Vector3(12.4, 2.65, -29.63), 0.0, "EQUIPMENT", 1.6, Color(0.25, 0.3, 0.36)],
		[Vector3(29.62, 2.98, -28.0), 270.0, "BRIEFING", 1.5, Color(0.32, 0.18, 0.16)],
		[Vector3(29.70, 2.2, -5.5), 270.0, "DOCK LEVELER", 1.6, Color(0.36, 0.28, 0.12)],
		[Vector3(29.70, 2.45, 6.5), 270.0, "FORKLIFT ZONE", 2.2, Color(0.52, 0.4, 0.1)],
		[Vector3(29.70, 2.1, -12.7), 270.0, "NO SMOKING", 1.5, Color(0.55, 0.14, 0.12)],
		[Vector3(29.70, 2.6, -12.7), 270.0, "CHARGING", 1.4, Color(0.2, 0.42, 0.24)],
		[Vector3(-14.45, 2.75, -14.6), 90.0, "RACK A", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-14.45, 2.75, -19.4), 90.0, "RACK B", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-14.45, 2.75, -24.2), 90.0, "RACK C", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-5.0, 2.85, 11.95), 180.0, "AISLE 1N", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(-5.0, 2.85, -11.95), 0.0, "AISLE 1S", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(0.0, 2.85, 11.95), 180.0, "AISLE 2N", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(0.0, 2.85, -11.95), 0.0, "AISLE 2S", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(5.0, 2.85, 11.95), 180.0, "AISLE 3N", 1.2, Color(0.22, 0.24, 0.24)],
		[Vector3(5.0, 2.85, -11.95), 0.0, "AISLE 3S", 1.2, Color(0.22, 0.24, 0.24)],
	]


	# --- non-interactive dressing (visual only: no collision, no decoy count, no shadows)
	var dressing: Array = [
		# outside: parked cars, dumpster, lamps and yard clutter seen through the windows
		[id_car, Vector3(38.0, 0, -8.0), 90],
		[id_car, Vector3(38.0, 0, 1.0), 90],
		[id_car, Vector3(38.0, 0, 10.0), 90],
		[id_car, Vector3(-38.0, 0, -4.0), 270],
		[id_car, Vector3(-38.0, 0, 5.0), 270],
		[id_dumpster, Vector3(34.0, 0, 18.0), 270],
		[id_dumpster, Vector3(-34.0, 0, -18.0), 90],
		[id_park_lamp, Vector3(32.0, 0, -20.0), 0],
		[id_park_lamp, Vector3(32.0, 0, 22.0), 0],
		[id_park_lamp, Vector3(-32.0, 0, 20.0), 0],
		[id_park_lamp, Vector3(-32.0, 0, -20.0), 0],
		[id_pallet, Vector3(33.5, 0, 27.0), 0],
		[id_box, Vector3(33.5, 0.46, 27.0), 15],
	]
	# --- map prop rework: partitions, doors, racks, furniture blocks and hand-placed clusters
	_wall_openings(walls, solids, "z", 10.0, 10.0, 29.7, 0.4, 0.0, 4.0, [[20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C1
	_wall_openings(walls, solids, "x", 10.0, 10.0, 29.7, 0.4, 0.0, 4.0, [[20.0, 2.2, 0.0, 2.8], [27.8, 1.4, 0.0, 2.8]], wall_col, "plaster") # C2
	_wall_openings(walls, solids, "z", -10.0, 10.0, 29.7, 0.4, 0.0, 4.0, [[20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C3
	_wall_openings(walls, solids, "x", 10.0, -29.7, -10.0, 0.4, 0.0, 4.0, [[-20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C4
	_wall_openings(walls, solids, "z", -10.0, -29.7, -10.0, 0.4, 0.0, 4.0, [[-20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C5
	_wall_openings(walls, solids, "x", -10.0, -29.7, -10.0, 0.4, 0.0, 4.0, [[-20.0, 2.2, 0.0, 2.8]], wall_col, "plaster") # C6
	_wall_openings(walls, solids, "z", 18.8, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.2, 1.4, 0.0, 2.3], [16.6, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE1
	_wall_openings(walls, solids, "z", 21.2, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.2, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE2
	_wall_openings(walls, solids, "x", 18.8, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.5, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE3
	_wall_openings(walls, solids, "x", 18.8, 21.2, 29.7, 0.2, 0.0, 4.0, [[22.4, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE4
	_wall_openings(walls, solids, "x", 21.2, 10.0, 29.7, 0.2, 0.0, 4.0, [[13.75, 1.4, 0.0, 2.3], [20.25, 1.4, 0.0, 2.3], [26.5, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE5
	_wall_openings(walls, solids, "z", 17.5, 21.2, 29.7, 0.2, 0.0, 4.0, [[26.0, 1.4, 0.0, 2.3]], wall_col, "plaster") # NE6
	_wall_openings(walls, solids, "z", 23.0, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE7
	_wall_openings(walls, solids, "z", 15.0, 10.0, 18.8, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE8
	_wall_openings(walls, solids, "x", 14.4, 15.0, 18.8, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE9
	_wall_openings(walls, solids, "x", 14.4, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE10
	_wall_openings(walls, solids, "z", 25.6, 10.0, 14.4, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NE11
	_wall_openings(walls, solids, "z", -18.8, 10.0, 18.8, 0.2, 0.0, 4.0, [[12.2, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW1
	_wall_openings(walls, solids, "z", -21.2, 10.0, 18.8, 0.2, 0.0, 4.0, [[14.4, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW2
	_wall_openings(walls, solids, "x", 18.8, -29.7, -21.2, 0.2, 0.0, 4.0, [[-25.6, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW3
	_wall_openings(walls, solids, "x", 18.8, -18.8, -10.0, 0.2, 0.0, 4.0, [[-14.4, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW4
	_wall_openings(walls, solids, "x", 21.2, -29.7, -10.0, 0.2, 0.0, 4.0, [[-25.25, 1.4, 0.0, 2.3], [-17.75, 1.4, 0.0, 2.3], [-12.5, 1.4, 0.0, 2.3]], wall_col, "plaster") # NW5
	_wall_openings(walls, solids, "z", -20.5, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NW6
	_wall_openings(walls, solids, "z", -15.0, 21.2, 29.7, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NW7
	_wall_openings(walls, solids, "x", 14.4, -18.8, -10.0, 0.2, 0.0, 4.0, [], wall_col, "plaster") # NW8
	for dt: Array in [["z", 18.8, 12.2, 0.0], ["z", 18.8, 16.6, 0.0], ["z", 21.2, 12.2, 0.0], ["x", 18.8, 12.5, 0.0], ["x", 18.8, 22.4, 0.0], ["x", 21.2, 13.75, 0.0], ["x", 21.2, 20.25, 0.0], ["x", 21.2, 26.5, 0.0], ["z", 17.5, 26.0, 0.0], ["z", -18.8, 12.2, 0.0], ["z", -21.2, 14.4, 0.0], ["x", 18.8, -25.6, 0.0], ["x", 18.8, -14.4, 0.0], ["x", 21.2, -25.25, 0.0], ["x", 21.2, -17.75, 0.0], ["x", 21.2, -12.5, 0.0], ["x", 10.0, 27.8, 0.0]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)
	doorways = [
		[Vector2(10.0, 20.0), 2.2, "z"],
		[Vector2(20.0, 10.0), 2.2, "x"],
		[Vector2(27.8, 10.0), 1.4, "x", false],
		[Vector2(-10.0, 20.0), 2.2, "z"],
		[Vector2(-20.0, 10.0), 2.2, "x"],
		[Vector2(-10.0, -20.0), 2.2, "z"],
		[Vector2(-20.0, -10.0), 2.2, "x"],
		[Vector2(18.8, 12.2), 1.4, "z", false],
		[Vector2(18.8, 16.6), 1.4, "z", false],
		[Vector2(21.2, 12.2), 1.4, "z", false],
		[Vector2(12.5, 18.8), 1.4, "x", false],
		[Vector2(22.4, 18.8), 1.4, "x", false],
		[Vector2(13.75, 21.2), 1.4, "x", false],
		[Vector2(20.25, 21.2), 1.4, "x", false],
		[Vector2(26.5, 21.2), 1.4, "x", false],
		[Vector2(17.5, 26.0), 1.4, "z", false],
		[Vector2(-18.8, 12.2), 1.4, "z", false],
		[Vector2(-21.2, 14.4), 1.4, "z", false],
		[Vector2(-25.6, 18.8), 1.4, "x", false],
		[Vector2(-14.4, 18.8), 1.4, "x", false],
		[Vector2(-25.25, 21.2), 1.4, "x", false],
		[Vector2(-17.75, 21.2), 1.4, "x", false],
		[Vector2(-12.5, 21.2), 1.4, "x", false],
	]
	blocks.append({"r": Vector4(-9.45, -24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, -12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, 0.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, 12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-9.45, 24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, -24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, -12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, 0.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, 12.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(9.45, 24.0, 0.35, 0.35), "h": 4.0, "color": steel_dark, "mat": "painted_metal"})
	blocks.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, 27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-5.0, -12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, 27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(0.0, -12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, 27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -27.91, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -25.2, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -22.49, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -17.51, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -14.8, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(5.0, -12.09, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -14.6, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -14.6, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -14.6, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -19.4, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -19.4, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -19.4, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -24.2, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -24.2, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -24.2, 0.18, 1.2), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "h": 0.15, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-27.31, -29.05, 0.18, 0.9), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-21.0, -29.05, 0.18, 0.9), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-14.69, -29.05, 0.18, 0.9), "h": 2.6, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(-26.4, -10.85, 6.4, 1.1), "h": 1.0, "color": steel, "mat": "wood"})
	blocks.append({"r": Vector4(28.9, 0.0, 1.6, 8.0), "h": 1.0, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(13.8, 8.1, 2.6, 1.0), "h": 0.95, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-22.0, -6.0, 2.8, 1.0), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.0, -2.6, 2.8, 1.0), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.0, 0.8, 2.8, 1.0), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-29.35, -4.8, 0.7, 7.6), "h": 0.4, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-28.9, 6.7, 1.4, 3.0), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(29.0, -20.0, 1.4, 8.0), "h": 2.0, "color": steel, "mat": "metal"})
	blocks.append({"r": Vector4(13.9, -29.3, 3.4, 0.8), "h": 0.95, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(12.8, 24.2, 1.8, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(12.8, 27.4, 1.8, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(20.25, 29.39, 5.3, 0.62), "h": 0.92, "color": cream, "mat": "painted"})
	blocks.append({"r": Vector4(19.8, 25.0, 1.2, 1.2), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(24.7, 28.2, 1.6, 0.8), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(27.7, 28.2, 1.6, 0.8), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(22.35, 10.6, 2.0, 0.7), "h": 0.62, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(26.05, 13.3, 0.6, 2.0), "h": 0.92, "color": cream, "mat": "painted"})
	blocks.append({"r": Vector4(29.1, 12.4, 1.0, 1.0), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(25.6, 16.6, 1.2, 1.7), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-25.0, 25.425, 1.1, 0.65), "h": 0.45, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.1, 22.7, 1.0, 1.0), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.75, 29.3, 5.3, 0.8), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-14.6, 25.9, 0.6, 7.0), "h": 0.4, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-10.5, 25.9, 0.6, 7.0), "h": 0.4, "color": steel_dark, "mat": "metal"})
	blocks.append({"r": Vector4(-24.6, 10.5, 2.4, 0.6), "h": 0.9, "color": steel_dark, "mat": "metal", "table": true})
	blocks.append({"r": Vector4(-12.1, 10.55, 3.8, 0.6), "h": 0.9, "color": steel_dark, "mat": "metal", "table": true})
	platforms.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, 25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-5.0, -14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, 25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(0.0, -14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, 25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -25.2, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(5.0, -14.8, 1.2, 5.6), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -14.6, 12.8, 1.2), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -19.4, 12.8, 1.2), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -24.2, 12.8, 1.2), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "y": 0.85, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "y": 1.55, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-21.0, -29.05, 12.8, 0.9), "y": 2.25, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-29.35, -4.8, 0.7, 7.6), "y": 1.05, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-29.35, -4.8, 0.7, 7.6), "y": 1.75, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-14.6, 25.9, 0.6, 7.0), "y": 1.05, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-14.6, 25.9, 0.6, 7.0), "y": 1.75, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-10.5, 25.9, 0.6, 7.0), "y": 1.05, "t": 0.08, "color": steel, "mat": "metal"})
	platforms.append({"r": Vector4(-10.5, 25.9, 0.6, 7.0), "y": 1.75, "t": 0.08, "color": steel, "mat": "metal"})
	panels.append([Vector3(16.25, 1.0, 11.45), Vector3(2.4, 2.0, 0.05), stall_col, "painted"])
	panels.append([Vector3(16.25, 1.0, 12.9), Vector3(2.4, 2.0, 0.05), stall_col, "painted"])
	panels.append([Vector3(16.25, 1.0, 15.85), Vector3(2.4, 2.0, 0.05), stall_col, "painted"])
	panels.append([Vector3(16.25, 1.0, 17.3), Vector3(2.4, 2.0, 0.05), stall_col, "painted"])
	# Visual stock on rack boards between and above the decoys (not collidable, not decoys).
	dressing.append([133, Vector3(-5.3, 0.15, 14.04), 267.9])
	dressing.append([133, Vector3(-5.3, 0.89, 14.04), 270.7])
	dressing.append([59, Vector3(-5.3, 1.59, 12.76), 267.1])
	dressing.append([47, Vector3(-5.3, 2.29, 12.76), 89.1])
	dressing.append([49, Vector3(-5.3, 2.29, 14.04), 90.0])
	dressing.append([1, Vector3(-4.7, 0.15, 14.04), 85.3])
	dressing.append([59, Vector3(-4.7, 0.89, 12.76), 85.3])
	dressing.append([132, Vector3(-4.7, 0.89, 14.04), 93.1])
	dressing.append([1, Vector3(-4.7, 1.59, 12.76), 92.6])
	dressing.append([47, Vector3(-4.7, 2.29, 12.76), 92.4])
	dressing.append([49, Vector3(-4.7, 2.29, 14.04), 95.4])
	dressing.append([133, Vector3(-5.3, 0.15, 15.56), 270.8])
	dressing.append([50, Vector3(-5.3, 1.59, 15.56), 269.4])
	dressing.append([49, Vector3(-5.3, 2.29, 15.56), 84.3])
	dressing.append([59, Vector3(-5.3, 2.29, 16.84), 84.5])
	dressing.append([49, Vector3(-4.7, 2.29, 15.56), 95.0])
	dressing.append([59, Vector3(-4.7, 2.29, 16.84), 92.4])
	dressing.append([1, Vector3(-5.3, 0.15, 23.16), 268.5])
	dressing.append([133, Vector3(-5.3, 0.15, 24.44), 268.1])
	dressing.append([133, Vector3(-5.3, 0.89, 24.44), 275.5])
	dressing.append([47, Vector3(-5.3, 2.29, 23.16), 85.9])
	dressing.append([49, Vector3(-5.3, 2.29, 24.44), 90.2])
	dressing.append([1, Vector3(-4.7, 1.59, 23.16), 84.3])
	dressing.append([47, Vector3(-4.7, 2.29, 23.16), 89.1])
	dressing.append([49, Vector3(-4.7, 2.29, 24.44), 95.1])
	dressing.append([1, Vector3(-5.3, 0.15, 27.24), 269.8])
	dressing.append([133, Vector3(-5.3, 0.89, 25.96), 271.2])
	dressing.append([129, Vector3(-5.3, 0.89, 27.24), 274.3])
	dressing.append([59, Vector3(-5.3, 1.59, 27.24), 264.2])
	dressing.append([49, Vector3(-5.3, 2.29, 25.96), 97.2])
	dressing.append([59, Vector3(-5.3, 2.29, 27.24), 89.4])
	dressing.append([132, Vector3(-4.7, 0.89, 25.96), 93.2])
	dressing.append([59, Vector3(-4.7, 0.89, 27.24), 88.6])
	dressing.append([1, Vector3(-4.7, 1.59, 25.96), 91.6])
	dressing.append([1, Vector3(-4.7, 1.59, 27.24), 84.9])
	dressing.append([49, Vector3(-4.7, 2.29, 25.96), 88.6])
	dressing.append([59, Vector3(-4.7, 2.29, 27.24), 84.9])
	dressing.append([133, Vector3(-5.3, 0.15, -25.96), 271.8])
	dressing.append([129, Vector3(-5.3, 0.89, -27.24), 265.0])
	dressing.append([133, Vector3(-5.3, 0.89, -25.96), 267.4])
	dressing.append([59, Vector3(-5.3, 1.59, -27.24), 270.0])
	dressing.append([47, Vector3(-5.3, 2.29, -27.24), 97.4])
	dressing.append([49, Vector3(-5.3, 2.29, -25.96), 89.6])
	dressing.append([59, Vector3(-4.7, 0.15, -27.24), 92.9])
	dressing.append([1, Vector3(-4.7, 0.15, -25.96), 92.4])
	dressing.append([132, Vector3(-4.7, 0.89, -25.96), 91.1])
	dressing.append([1, Vector3(-4.7, 1.59, -27.24), 94.3])
	dressing.append([47, Vector3(-4.7, 2.29, -27.24), 87.4])
	dressing.append([49, Vector3(-4.7, 2.29, -25.96), 87.1])
	dressing.append([133, Vector3(-5.3, 0.15, -24.44), 273.7])
	dressing.append([50, Vector3(-5.3, 1.59, -24.44), 269.2])
	dressing.append([59, Vector3(-5.3, 1.59, -23.16), 267.0])
	dressing.append([49, Vector3(-5.3, 2.29, -24.44), 82.8])
	dressing.append([59, Vector3(-5.3, 2.29, -23.16), 94.0])
	dressing.append([132, Vector3(-4.7, 0.89, -24.44), 85.2])
	dressing.append([1, Vector3(-4.7, 1.59, -24.44), 96.0])
	dressing.append([49, Vector3(-4.7, 2.29, -24.44), 84.5])
	dressing.append([59, Vector3(-4.7, 2.29, -23.16), 86.3])
	dressing.append([1, Vector3(-5.3, 0.15, -16.84), 275.9])
	dressing.append([133, Vector3(-5.3, 0.15, -15.56), 267.0])
	dressing.append([59, Vector3(-5.3, 1.59, -16.84), 267.5])
	dressing.append([47, Vector3(-5.3, 2.29, -16.84), 93.1])
	dressing.append([49, Vector3(-5.3, 2.29, -15.56), 84.4])
	dressing.append([132, Vector3(-4.7, 0.89, -15.56), 87.1])
	dressing.append([47, Vector3(-4.7, 2.29, -16.84), 95.9])
	dressing.append([49, Vector3(-4.7, 2.29, -15.56), 91.7])
	dressing.append([1, Vector3(-5.3, 0.15, -12.76), 275.6])
	dressing.append([59, Vector3(-5.3, 1.59, -12.76), 269.6])
	dressing.append([49, Vector3(-5.3, 2.29, -14.04), 89.6])
	dressing.append([59, Vector3(-5.3, 2.29, -12.76), 96.4])
	dressing.append([1, Vector3(-4.7, 0.15, -14.04), 92.9])
	dressing.append([132, Vector3(-4.7, 0.89, -14.04), 85.6])
	dressing.append([1, Vector3(-4.7, 1.59, -12.76), 84.6])
	dressing.append([49, Vector3(-4.7, 2.29, -14.04), 96.0])
	dressing.append([59, Vector3(-4.7, 2.29, -12.76), 87.6])
	dressing.append([1, Vector3(-0.3, 0.15, 12.76), 265.3])
	dressing.append([129, Vector3(-0.3, 0.89, 12.76), 267.3])
	dressing.append([133, Vector3(-0.3, 0.89, 14.04), 271.3])
	dressing.append([47, Vector3(-0.3, 2.29, 12.76), 89.6])
	dressing.append([49, Vector3(-0.3, 2.29, 14.04), 88.5])
	dressing.append([1, Vector3(0.3, 1.59, 12.76), 90.1])
	dressing.append([1, Vector3(0.3, 1.59, 14.04), 91.7])
	dressing.append([47, Vector3(0.3, 2.29, 12.76), 92.2])
	dressing.append([49, Vector3(0.3, 2.29, 14.04), 95.2])
	dressing.append([1, Vector3(-0.3, 0.15, 16.84), 268.1])
	dressing.append([129, Vector3(-0.3, 0.89, 16.84), 265.6])
	dressing.append([49, Vector3(-0.3, 2.29, 15.56), 86.5])
	dressing.append([59, Vector3(-0.3, 2.29, 16.84), 92.3])
	dressing.append([49, Vector3(0.3, 2.29, 15.56), 97.6])
	dressing.append([59, Vector3(0.3, 2.29, 16.84), 96.0])
	dressing.append([133, Vector3(-0.3, 0.15, 24.44), 275.3])
	dressing.append([129, Vector3(-0.3, 0.89, 23.16), 267.6])
	dressing.append([133, Vector3(-0.3, 0.89, 24.44), 274.9])
	dressing.append([59, Vector3(-0.3, 1.59, 23.16), 268.8])
	dressing.append([50, Vector3(-0.3, 1.59, 24.44), 269.6])
	dressing.append([47, Vector3(-0.3, 2.29, 23.16), 85.5])
	dressing.append([49, Vector3(-0.3, 2.29, 24.44), 91.4])
	dressing.append([59, Vector3(0.3, 0.15, 23.16), 84.3])
	dressing.append([59, Vector3(0.3, 0.89, 23.16), 90.3])
	dressing.append([1, Vector3(0.3, 1.59, 23.16), 84.1])
	dressing.append([1, Vector3(0.3, 1.59, 24.44), 92.0])
	dressing.append([47, Vector3(0.3, 2.29, 23.16), 88.3])
	dressing.append([49, Vector3(0.3, 2.29, 24.44), 94.0])
	dressing.append([1, Vector3(-0.3, 0.15, 27.24), 269.9])
	dressing.append([133, Vector3(-0.3, 0.89, 25.96), 264.7])
	dressing.append([129, Vector3(-0.3, 0.89, 27.24), 269.6])
	dressing.append([49, Vector3(-0.3, 2.29, 25.96), 84.3])
	dressing.append([59, Vector3(-0.3, 2.29, 27.24), 98.0])
	dressing.append([1, Vector3(0.3, 0.15, 25.96), 91.5])
	dressing.append([59, Vector3(0.3, 0.15, 27.24), 87.7])
	dressing.append([59, Vector3(0.3, 0.89, 27.24), 91.4])
	dressing.append([49, Vector3(0.3, 2.29, 25.96), 90.2])
	dressing.append([59, Vector3(0.3, 2.29, 27.24), 94.6])
	dressing.append([133, Vector3(-0.3, 0.15, -25.96), 274.8])
	dressing.append([50, Vector3(-0.3, 1.59, -25.96), 271.2])
	dressing.append([47, Vector3(-0.3, 2.29, -27.24), 84.8])
	dressing.append([49, Vector3(-0.3, 2.29, -25.96), 87.5])
	dressing.append([1, Vector3(0.3, 0.15, -25.96), 88.1])
	dressing.append([1, Vector3(0.3, 1.59, -25.96), 88.8])
	dressing.append([47, Vector3(0.3, 2.29, -27.24), 94.3])
	dressing.append([49, Vector3(0.3, 2.29, -25.96), 87.8])
	dressing.append([1, Vector3(-0.3, 0.15, -23.16), 275.9])
	dressing.append([133, Vector3(-0.3, 0.89, -24.44), 270.1])
	dressing.append([50, Vector3(-0.3, 1.59, -24.44), 270.6])
	dressing.append([59, Vector3(-0.3, 1.59, -23.16), 270.0])
	dressing.append([49, Vector3(-0.3, 2.29, -24.44), 84.1])
	dressing.append([59, Vector3(-0.3, 2.29, -23.16), 96.4])
	dressing.append([1, Vector3(0.3, 0.15, -24.44), 89.9])
	dressing.append([59, Vector3(0.3, 0.15, -23.16), 84.3])
	dressing.append([59, Vector3(0.3, 0.89, -23.16), 93.4])
	dressing.append([1, Vector3(0.3, 1.59, -24.44), 94.4])
	dressing.append([49, Vector3(0.3, 2.29, -24.44), 86.7])
	dressing.append([59, Vector3(0.3, 2.29, -23.16), 83.0])
	dressing.append([133, Vector3(-0.3, 0.89, -15.56), 264.3])
	dressing.append([47, Vector3(-0.3, 2.29, -16.84), 83.3])
	dressing.append([49, Vector3(-0.3, 2.29, -15.56), 87.1])
	dressing.append([59, Vector3(0.3, 0.15, -16.84), 84.1])
	dressing.append([59, Vector3(0.3, 0.89, -16.84), 84.2])
	dressing.append([132, Vector3(0.3, 0.89, -15.56), 93.5])
	dressing.append([47, Vector3(0.3, 2.29, -16.84), 97.1])
	dressing.append([49, Vector3(0.3, 2.29, -15.56), 97.4])
	dressing.append([1, Vector3(-0.3, 0.15, -12.76), 265.4])
	dressing.append([129, Vector3(-0.3, 0.89, -12.76), 266.3])
	dressing.append([50, Vector3(-0.3, 1.59, -14.04), 267.9])
	dressing.append([49, Vector3(-0.3, 2.29, -14.04), 82.9])
	dressing.append([59, Vector3(-0.3, 2.29, -12.76), 93.6])
	dressing.append([1, Vector3(0.3, 1.59, -14.04), 86.1])
	dressing.append([49, Vector3(0.3, 2.29, -14.04), 85.7])
	dressing.append([59, Vector3(0.3, 2.29, -12.76), 87.1])
	dressing.append([1, Vector3(4.7, 0.15, 12.76), 271.6])
	dressing.append([133, Vector3(4.7, 0.15, 14.04), 269.2])
	dressing.append([133, Vector3(4.7, 0.89, 14.04), 275.0])
	dressing.append([59, Vector3(4.7, 1.59, 12.76), 272.8])
	dressing.append([50, Vector3(4.7, 1.59, 14.04), 274.5])
	dressing.append([47, Vector3(4.7, 2.29, 12.76), 89.6])
	dressing.append([49, Vector3(4.7, 2.29, 14.04), 93.9])
	dressing.append([132, Vector3(5.3, 0.89, 14.04), 94.4])
	dressing.append([1, Vector3(5.3, 1.59, 14.04), 90.0])
	dressing.append([47, Vector3(5.3, 2.29, 12.76), 88.3])
	dressing.append([49, Vector3(5.3, 2.29, 14.04), 88.4])
	dressing.append([129, Vector3(4.7, 0.89, 16.84), 273.6])
	dressing.append([49, Vector3(4.7, 2.29, 15.56), 88.7])
	dressing.append([59, Vector3(4.7, 2.29, 16.84), 91.2])
	dressing.append([1, Vector3(5.3, 0.15, 15.56), 94.8])
	dressing.append([59, Vector3(5.3, 0.15, 16.84), 90.4])
	dressing.append([1, Vector3(5.3, 1.59, 16.84), 92.7])
	dressing.append([49, Vector3(5.3, 2.29, 15.56), 84.5])
	dressing.append([59, Vector3(5.3, 2.29, 16.84), 84.6])
	dressing.append([133, Vector3(4.7, 0.15, 24.44), 271.1])
	dressing.append([129, Vector3(4.7, 0.89, 23.16), 269.7])
	dressing.append([133, Vector3(4.7, 0.89, 24.44), 274.6])
	dressing.append([47, Vector3(4.7, 2.29, 23.16), 86.0])
	dressing.append([49, Vector3(4.7, 2.29, 24.44), 85.5])
	dressing.append([59, Vector3(5.3, 0.15, 23.16), 95.6])
	dressing.append([132, Vector3(5.3, 0.89, 24.44), 84.8])
	dressing.append([1, Vector3(5.3, 1.59, 23.16), 84.6])
	dressing.append([47, Vector3(5.3, 2.29, 23.16), 96.1])
	dressing.append([49, Vector3(5.3, 2.29, 24.44), 94.4])
	dressing.append([133, Vector3(4.7, 0.89, 25.96), 267.0])
	dressing.append([50, Vector3(4.7, 1.59, 25.96), 268.6])
	dressing.append([59, Vector3(4.7, 1.59, 27.24), 272.2])
	dressing.append([49, Vector3(4.7, 2.29, 25.96), 85.7])
	dressing.append([59, Vector3(4.7, 2.29, 27.24), 93.5])
	dressing.append([59, Vector3(5.3, 0.15, 27.24), 95.0])
	dressing.append([1, Vector3(5.3, 1.59, 25.96), 95.4])
	dressing.append([49, Vector3(5.3, 2.29, 25.96), 96.8])
	dressing.append([59, Vector3(5.3, 2.29, 27.24), 88.1])
	dressing.append([1, Vector3(4.7, 0.15, -27.24), 264.7])
	dressing.append([133, Vector3(4.7, 0.15, -25.96), 266.2])
	dressing.append([129, Vector3(4.7, 0.89, -27.24), 271.9])
	dressing.append([59, Vector3(4.7, 1.59, -27.24), 265.3])
	dressing.append([50, Vector3(4.7, 1.59, -25.96), 270.7])
	dressing.append([47, Vector3(4.7, 2.29, -27.24), 97.5])
	dressing.append([49, Vector3(4.7, 2.29, -25.96), 88.5])
	dressing.append([59, Vector3(5.3, 0.15, -27.24), 89.6])
	dressing.append([59, Vector3(5.3, 0.89, -27.24), 92.1])
	dressing.append([1, Vector3(5.3, 1.59, -27.24), 92.9])
	dressing.append([1, Vector3(5.3, 1.59, -25.96), 85.8])
	dressing.append([47, Vector3(5.3, 2.29, -27.24), 85.4])
	dressing.append([49, Vector3(5.3, 2.29, -25.96), 87.0])
	dressing.append([1, Vector3(4.7, 0.15, -23.16), 272.5])
	dressing.append([49, Vector3(4.7, 2.29, -24.44), 91.0])
	dressing.append([59, Vector3(4.7, 2.29, -23.16), 83.1])
	dressing.append([132, Vector3(5.3, 0.89, -24.44), 95.4])
	dressing.append([49, Vector3(5.3, 2.29, -24.44), 94.8])
	dressing.append([59, Vector3(5.3, 2.29, -23.16), 86.2])
	dressing.append([133, Vector3(4.7, 0.15, -15.56), 266.0])
	dressing.append([129, Vector3(4.7, 0.89, -16.84), 264.3])
	dressing.append([59, Vector3(4.7, 1.59, -16.84), 271.9])
	dressing.append([47, Vector3(4.7, 2.29, -16.84), 88.1])
	dressing.append([49, Vector3(4.7, 2.29, -15.56), 88.2])
	dressing.append([59, Vector3(5.3, 0.15, -16.84), 87.6])
	dressing.append([1, Vector3(5.3, 0.15, -15.56), 93.5])
	dressing.append([59, Vector3(5.3, 0.89, -16.84), 86.9])
	dressing.append([1, Vector3(5.3, 1.59, -15.56), 92.7])
	dressing.append([47, Vector3(5.3, 2.29, -16.84), 84.7])
	dressing.append([49, Vector3(5.3, 2.29, -15.56), 94.3])
	dressing.append([1, Vector3(4.7, 0.15, -12.76), 270.6])
	dressing.append([133, Vector3(4.7, 0.89, -14.04), 265.7])
	dressing.append([129, Vector3(4.7, 0.89, -12.76), 273.2])
	dressing.append([50, Vector3(4.7, 1.59, -14.04), 271.8])
	dressing.append([49, Vector3(4.7, 2.29, -14.04), 82.8])
	dressing.append([59, Vector3(4.7, 2.29, -12.76), 94.0])
	dressing.append([1, Vector3(5.3, 0.15, -14.04), 95.8])
	dressing.append([1, Vector3(5.3, 1.59, -14.04), 88.3])
	dressing.append([49, Vector3(5.3, 2.29, -14.04), 87.9])
	dressing.append([59, Vector3(5.3, 2.29, -12.76), 83.2])
	dressing.append([133, Vector3(-23.687, 0.15, -14.9), 175.4])
	dressing.append([1, Vector3(-22.66, 0.15, -14.9), 176.5])
	dressing.append([133, Vector3(-26.767, 0.89, -14.9), 176.2])
	dressing.append([133, Vector3(-24.713, 0.89, -14.9), 177.9])
	dressing.append([129, Vector3(-23.687, 0.89, -14.9), 175.6])
	dressing.append([133, Vector3(-22.66, 0.89, -14.9), 182.4])
	dressing.append([50, Vector3(-25.74, 1.59, -14.9), 175.2])
	dressing.append([59, Vector3(-22.66, 1.59, -14.9), 178.5])
	dressing.append([50, Vector3(-21.633, 1.59, -14.9), 184.0])
	dressing.append([47, Vector3(-26.767, 2.29, -14.9), 5.0])
	dressing.append([49, Vector3(-25.74, 2.29, -14.9), -2.6])
	dressing.append([59, Vector3(-24.713, 2.29, -14.9), -7.3])
	dressing.append([47, Vector3(-23.687, 2.29, -14.9), -6.6])
	dressing.append([49, Vector3(-22.66, 2.29, -14.9), 7.9])
	dressing.append([59, Vector3(-21.633, 2.29, -14.9), 6.5])
	dressing.append([59, Vector3(-23.687, 0.15, -14.3), -3.7])
	dressing.append([59, Vector3(-21.633, 0.15, -14.3), 2.5])
	dressing.append([59, Vector3(-26.767, 0.89, -14.3), 1.3])
	dressing.append([1, Vector3(-22.66, 1.59, -14.3), -3.5])
	dressing.append([1, Vector3(-21.633, 1.59, -14.3), 4.5])
	dressing.append([47, Vector3(-26.767, 2.29, -14.3), -6.4])
	dressing.append([49, Vector3(-25.74, 2.29, -14.3), -2.2])
	dressing.append([59, Vector3(-24.713, 2.29, -14.3), 6.6])
	dressing.append([47, Vector3(-23.687, 2.29, -14.3), 2.0])
	dressing.append([49, Vector3(-22.66, 2.29, -14.3), 7.7])
	dressing.append([59, Vector3(-21.633, 2.29, -14.3), -6.6])
	dressing.append([133, Vector3(-20.367, 0.15, -14.9), 184.4])
	dressing.append([1, Vector3(-19.34, 0.15, -14.9), 177.1])
	dressing.append([1, Vector3(-17.287, 0.15, -14.9), 183.0])
	dressing.append([133, Vector3(-16.26, 0.15, -14.9), 183.6])
	dressing.append([1, Vector3(-15.233, 0.15, -14.9), 175.2])
	dressing.append([129, Vector3(-18.313, 0.89, -14.9), 177.9])
	dressing.append([133, Vector3(-17.287, 0.89, -14.9), 180.7])
	dressing.append([129, Vector3(-16.26, 0.89, -14.9), 182.4])
	dressing.append([59, Vector3(-19.34, 1.59, -14.9), 180.1])
	dressing.append([59, Vector3(-17.287, 1.59, -14.9), 179.3])
	dressing.append([49, Vector3(-20.367, 2.29, -14.9), 6.9])
	dressing.append([59, Vector3(-19.34, 2.29, -14.9), -7.2])
	dressing.append([47, Vector3(-18.313, 2.29, -14.9), -1.8])
	dressing.append([49, Vector3(-17.287, 2.29, -14.9), -1.5])
	dressing.append([59, Vector3(-16.26, 2.29, -14.9), 7.6])
	dressing.append([47, Vector3(-15.233, 2.29, -14.9), -4.4])
	dressing.append([59, Vector3(-20.367, 0.15, -14.3), -1.3])
	dressing.append([1, Vector3(-19.34, 0.15, -14.3), 0.0])
	dressing.append([59, Vector3(-18.313, 0.15, -14.3), -0.9])
	dressing.append([1, Vector3(-17.287, 0.15, -14.3), 4.4])
	dressing.append([59, Vector3(-16.26, 0.15, -14.3), -2.8])
	dressing.append([132, Vector3(-20.367, 0.89, -14.3), 0.5])
	dressing.append([59, Vector3(-19.34, 0.89, -14.3), -0.2])
	dressing.append([132, Vector3(-18.313, 0.89, -14.3), -3.2])
	dressing.append([132, Vector3(-16.26, 0.89, -14.3), -4.4])
	dressing.append([59, Vector3(-15.233, 0.89, -14.3), -4.3])
	dressing.append([1, Vector3(-20.367, 1.59, -14.3), 3.5])
	dressing.append([1, Vector3(-18.313, 1.59, -14.3), -4.5])
	dressing.append([1, Vector3(-15.233, 1.59, -14.3), -1.5])
	dressing.append([49, Vector3(-20.367, 2.29, -14.3), -6.8])
	dressing.append([59, Vector3(-19.34, 2.29, -14.3), -0.6])
	dressing.append([47, Vector3(-18.313, 2.29, -14.3), -6.8])
	dressing.append([49, Vector3(-17.287, 2.29, -14.3), 7.8])
	dressing.append([59, Vector3(-16.26, 2.29, -14.3), -1.0])
	dressing.append([47, Vector3(-15.233, 2.29, -14.3), 0.6])
	dressing.append([1, Vector3(-26.767, 0.15, -19.7), 179.5])
	dressing.append([133, Vector3(-25.74, 0.15, -19.7), 177.3])
	dressing.append([133, Vector3(-23.687, 0.15, -19.7), 180.9])
	dressing.append([129, Vector3(-25.74, 0.89, -19.7), 176.8])
	dressing.append([133, Vector3(-22.66, 0.89, -19.7), 178.3])
	dressing.append([129, Vector3(-21.633, 0.89, -19.7), 178.9])
	dressing.append([59, Vector3(-26.767, 1.59, -19.7), 181.3])
	dressing.append([59, Vector3(-24.713, 1.59, -19.7), 183.4])
	dressing.append([50, Vector3(-21.633, 1.59, -19.7), 181.3])
	dressing.append([47, Vector3(-26.767, 2.29, -19.7), 5.6])
	dressing.append([49, Vector3(-25.74, 2.29, -19.7), -0.1])
	dressing.append([59, Vector3(-24.713, 2.29, -19.7), -3.5])
	dressing.append([47, Vector3(-23.687, 2.29, -19.7), -4.7])
	dressing.append([49, Vector3(-22.66, 2.29, -19.7), 4.9])
	dressing.append([59, Vector3(-21.633, 2.29, -19.7), -6.0])
	dressing.append([1, Vector3(-26.767, 0.15, -19.1), 3.4])
	dressing.append([1, Vector3(-24.713, 0.15, -19.1), -2.9])
	dressing.append([1, Vector3(-22.66, 0.15, -19.1), 4.2])
	dressing.append([59, Vector3(-21.633, 0.15, -19.1), -4.2])
	dressing.append([59, Vector3(-26.767, 0.89, -19.1), -5.9])
	dressing.append([59, Vector3(-24.713, 0.89, -19.1), 5.2])
	dressing.append([59, Vector3(-22.66, 0.89, -19.1), -0.2])
	dressing.append([132, Vector3(-21.633, 0.89, -19.1), -5.1])
	dressing.append([1, Vector3(-26.767, 1.59, -19.1), 4.3])
	dressing.append([1, Vector3(-25.74, 1.59, -19.1), 4.3])
	dressing.append([47, Vector3(-26.767, 2.29, -19.1), -1.9])
	dressing.append([49, Vector3(-25.74, 2.29, -19.1), 2.9])
	dressing.append([59, Vector3(-24.713, 2.29, -19.1), 6.3])
	dressing.append([47, Vector3(-23.687, 2.29, -19.1), -1.8])
	dressing.append([49, Vector3(-22.66, 2.29, -19.1), 1.4])
	dressing.append([59, Vector3(-21.633, 2.29, -19.1), -4.2])
	dressing.append([133, Vector3(-17.287, 0.89, -19.7), 185.9])
	dressing.append([133, Vector3(-15.233, 0.89, -19.7), 184.5])
	dressing.append([50, Vector3(-20.367, 1.59, -19.7), 183.7])
	dressing.append([59, Vector3(-19.34, 1.59, -19.7), 184.9])
	dressing.append([50, Vector3(-16.26, 1.59, -19.7), 178.2])
	dressing.append([59, Vector3(-15.233, 1.59, -19.7), 176.3])
	dressing.append([49, Vector3(-20.367, 2.29, -19.7), -7.8])
	dressing.append([59, Vector3(-19.34, 2.29, -19.7), -4.7])
	dressing.append([47, Vector3(-18.313, 2.29, -19.7), 0.7])
	dressing.append([49, Vector3(-17.287, 2.29, -19.7), 5.5])
	dressing.append([59, Vector3(-16.26, 2.29, -19.7), 6.7])
	dressing.append([47, Vector3(-15.233, 2.29, -19.7), 3.0])
	dressing.append([59, Vector3(-16.26, 0.15, -19.1), -4.8])
	dressing.append([1, Vector3(-15.233, 0.15, -19.1), 4.8])
	dressing.append([132, Vector3(-20.367, 0.89, -19.1), -0.5])
	dressing.append([59, Vector3(-19.34, 0.89, -19.1), 2.9])
	dressing.append([132, Vector3(-18.313, 0.89, -19.1), -3.6])
	dressing.append([132, Vector3(-16.26, 0.89, -19.1), -1.9])
	dressing.append([1, Vector3(-18.313, 1.59, -19.1), 4.3])
	dressing.append([1, Vector3(-15.233, 1.59, -19.1), 0.1])
	dressing.append([49, Vector3(-20.367, 2.29, -19.1), 5.6])
	dressing.append([59, Vector3(-19.34, 2.29, -19.1), 6.6])
	dressing.append([47, Vector3(-18.313, 2.29, -19.1), 3.4])
	dressing.append([49, Vector3(-17.287, 2.29, -19.1), -5.9])
	dressing.append([59, Vector3(-16.26, 2.29, -19.1), 6.6])
	dressing.append([47, Vector3(-15.233, 2.29, -19.1), -4.3])
	dressing.append([1, Vector3(-26.767, 0.15, -24.5), 177.6])
	dressing.append([133, Vector3(-25.74, 0.15, -24.5), 184.6])
	dressing.append([1, Vector3(-24.713, 0.15, -24.5), 181.6])
	dressing.append([133, Vector3(-23.687, 0.15, -24.5), 180.7])
	dressing.append([133, Vector3(-21.633, 0.15, -24.5), 179.1])
	dressing.append([133, Vector3(-26.767, 0.89, -24.5), 174.6])
	dressing.append([129, Vector3(-25.74, 0.89, -24.5), 174.3])
	dressing.append([129, Vector3(-23.687, 0.89, -24.5), 181.8])
	dressing.append([133, Vector3(-22.66, 0.89, -24.5), 179.2])
	dressing.append([129, Vector3(-21.633, 0.89, -24.5), 179.2])
	dressing.append([59, Vector3(-26.767, 1.59, -24.5), 183.8])
	dressing.append([50, Vector3(-25.74, 1.59, -24.5), 174.2])
	dressing.append([50, Vector3(-23.687, 1.59, -24.5), 185.4])
	dressing.append([50, Vector3(-21.633, 1.59, -24.5), 175.0])
	dressing.append([47, Vector3(-26.767, 2.29, -24.5), -7.9])
	dressing.append([49, Vector3(-25.74, 2.29, -24.5), -5.5])
	dressing.append([59, Vector3(-24.713, 2.29, -24.5), -4.3])
	dressing.append([47, Vector3(-23.687, 2.29, -24.5), 0.6])
	dressing.append([49, Vector3(-22.66, 2.29, -24.5), 1.7])
	dressing.append([59, Vector3(-21.633, 2.29, -24.5), 2.9])
	dressing.append([1, Vector3(-26.767, 0.15, -23.9), -0.3])
	dressing.append([59, Vector3(-25.74, 0.15, -23.9), -5.7])
	dressing.append([1, Vector3(-24.713, 0.15, -23.9), 0.5])
	dressing.append([59, Vector3(-24.713, 0.89, -23.9), -2.8])
	dressing.append([59, Vector3(-22.66, 0.89, -23.9), -5.9])
	dressing.append([1, Vector3(-26.767, 1.59, -23.9), 3.0])
	dressing.append([1, Vector3(-25.74, 1.59, -23.9), -4.1])
	dressing.append([1, Vector3(-24.713, 1.59, -23.9), -1.2])
	dressing.append([1, Vector3(-23.687, 1.59, -23.9), 3.0])
	dressing.append([1, Vector3(-22.66, 1.59, -23.9), 0.3])
	dressing.append([1, Vector3(-21.633, 1.59, -23.9), -5.1])
	dressing.append([47, Vector3(-26.767, 2.29, -23.9), 2.6])
	dressing.append([49, Vector3(-25.74, 2.29, -23.9), -6.8])
	dressing.append([59, Vector3(-24.713, 2.29, -23.9), 3.7])
	dressing.append([47, Vector3(-23.687, 2.29, -23.9), 7.5])
	dressing.append([49, Vector3(-22.66, 2.29, -23.9), 4.0])
	dressing.append([59, Vector3(-21.633, 2.29, -23.9), 6.0])
	dressing.append([133, Vector3(-16.26, 0.15, -24.5), 178.7])
	dressing.append([1, Vector3(-15.233, 0.15, -24.5), 183.6])
	dressing.append([133, Vector3(-19.34, 0.89, -24.5), 183.9])
	dressing.append([129, Vector3(-18.313, 0.89, -24.5), 177.4])
	dressing.append([133, Vector3(-15.233, 0.89, -24.5), 181.8])
	dressing.append([50, Vector3(-20.367, 1.59, -24.5), 176.0])
	dressing.append([59, Vector3(-19.34, 1.59, -24.5), 184.7])
	dressing.append([50, Vector3(-18.313, 1.59, -24.5), 178.9])
	dressing.append([50, Vector3(-16.26, 1.59, -24.5), 177.5])
	dressing.append([49, Vector3(-20.367, 2.29, -24.5), -0.3])
	dressing.append([59, Vector3(-19.34, 2.29, -24.5), -0.7])
	dressing.append([47, Vector3(-18.313, 2.29, -24.5), -0.7])
	dressing.append([49, Vector3(-17.287, 2.29, -24.5), -3.7])
	dressing.append([59, Vector3(-16.26, 2.29, -24.5), -2.0])
	dressing.append([47, Vector3(-15.233, 2.29, -24.5), -6.0])
	dressing.append([1, Vector3(-19.34, 0.15, -23.9), -4.6])
	dressing.append([1, Vector3(-15.233, 0.15, -23.9), -0.2])
	dressing.append([59, Vector3(-19.34, 0.89, -23.9), -1.0])
	dressing.append([132, Vector3(-18.313, 0.89, -23.9), 2.2])
	dressing.append([59, Vector3(-15.233, 0.89, -23.9), 1.3])
	dressing.append([1, Vector3(-20.367, 1.59, -23.9), 3.7])
	dressing.append([1, Vector3(-17.287, 1.59, -23.9), 4.0])
	dressing.append([1, Vector3(-16.26, 1.59, -23.9), 2.5])
	dressing.append([49, Vector3(-20.367, 2.29, -23.9), -2.0])
	dressing.append([59, Vector3(-19.34, 2.29, -23.9), 3.8])
	dressing.append([47, Vector3(-18.313, 2.29, -23.9), -4.5])
	dressing.append([49, Vector3(-17.287, 2.29, -23.9), -3.6])
	dressing.append([59, Vector3(-16.26, 2.29, -23.9), -2.1])
	dressing.append([47, Vector3(-15.233, 2.29, -23.9), 6.2])
	dressing.append([47, Vector3(-26.767, 0.15, -29.05), -1.7])
	dressing.append([47, Vector3(-22.66, 0.15, -29.05), -4.1])
	dressing.append([133, Vector3(-21.633, 0.15, -29.05), -4.9])
	dressing.append([133, Vector3(-24.713, 0.89, -29.05), -4.0])
	dressing.append([129, Vector3(-21.633, 0.89, -29.05), -0.1])
	dressing.append([50, Vector3(-25.74, 1.59, -29.05), -4.6])
	dressing.append([59, Vector3(-24.713, 1.59, -29.05), 6.0])
	dressing.append([59, Vector3(-22.66, 1.59, -29.05), -5.0])
	dressing.append([50, Vector3(-21.633, 1.59, -29.05), -4.1])
	dressing.append([47, Vector3(-26.767, 2.29, -29.05), -0.5])
	dressing.append([49, Vector3(-25.74, 2.29, -29.05), -6.6])
	dressing.append([59, Vector3(-24.713, 2.29, -29.05), 6.6])
	dressing.append([47, Vector3(-23.687, 2.29, -29.05), 3.2])
	dressing.append([49, Vector3(-22.66, 2.29, -29.05), 2.2])
	dressing.append([59, Vector3(-21.633, 2.29, -29.05), 1.5])
	dressing.append([59, Vector3(-19.34, 0.15, -29.05), 4.0])
	dressing.append([47, Vector3(-18.313, 0.15, -29.05), 4.4])
	dressing.append([47, Vector3(-16.26, 0.15, -29.05), 0.9])
	dressing.append([132, Vector3(-19.34, 0.89, -29.05), -0.4])
	dressing.append([59, Vector3(-18.313, 0.89, -29.05), -5.0])
	dressing.append([132, Vector3(-15.233, 0.89, -29.05), 3.4])
	dressing.append([1, Vector3(-19.34, 1.59, -29.05), -0.9])
	dressing.append([1, Vector3(-16.26, 1.59, -29.05), -4.3])
	dressing.append([1, Vector3(-15.233, 1.59, -29.05), -5.6])
	dressing.append([49, Vector3(-20.367, 2.29, -29.05), 2.8])
	dressing.append([59, Vector3(-19.34, 2.29, -29.05), -4.7])
	dressing.append([47, Vector3(-18.313, 2.29, -29.05), -1.7])
	dressing.append([49, Vector3(-17.287, 2.29, -29.05), 7.0])
	dressing.append([59, Vector3(-16.26, 2.29, -29.05), 2.1])
	dressing.append([47, Vector3(-15.233, 2.29, -29.05), -2.3])
	dressing.append([47, Vector3(-29.35, 1.79, -8.1), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -7.2), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -7.2), 90.0])
	dressing.append([47, Vector3(-29.35, 1.79, -6.3), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -5.4), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -5.4), 90.0])
	dressing.append([47, Vector3(-29.35, 1.79, -4.5), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -3.6), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -3.6), 90.0])
	dressing.append([47, Vector3(-29.35, 1.79, -2.7), 90.0])
	dressing.append([1, Vector3(-29.35, 1.09, -1.6), 90.0])
	dressing.append([1, Vector3(-29.35, 1.79, -1.6), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 22.85), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 22.85), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 23.7), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 24.55), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 24.55), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 25.4), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 26.25), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 26.25), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 27.1), 90.0])
	dressing.append([1, Vector3(-14.6, 1.09, 27.95), 90.0])
	dressing.append([59, Vector3(-14.6, 1.79, 27.95), 90.0])
	dressing.append([1, Vector3(-14.6, 1.79, 28.8), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 22.85), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 22.85), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 23.7), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 24.55), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 24.55), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 25.4), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 26.25), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 26.25), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 27.1), 90.0])
	dressing.append([1, Vector3(-10.5, 1.09, 27.95), 90.0])
	dressing.append([59, Vector3(-10.5, 1.79, 27.95), 90.0])
	dressing.append([1, Vector3(-10.5, 1.79, 28.8), 90.0])
	# Main hall: three double racks per half in 5.6 m bays; 3.7-3.8 m aisles; a cross aisle at the side doors
	_put(fixed, [
		[1, -5.3, 0.15, 12.76, 264.8], [detergent, -5.3, 0.89, 12.76, 268.1], [50, -5.3, 1.59, 14.04, 275.9], [archive, -4.7, 0.15, 12.76, 85.5],
		[1, -4.7, 1.59, 14.04, 85.5], [water_pack, -5.3, 0.89, 15.56, 266.1], [detergent, -5.3, 0.89, 16.84, 274.1], [archive, -5.3, 1.59, 16.84, 273.9],
		[1, -4.7, 0.15, 15.56, 95.8], [archive, -4.7, 0.15, 16.84, 93.5], [loo_roll, -4.7, 0.89, 15.56, 87.5], [archive, -4.7, 0.89, 16.84, 90.9],
		[1, -4.7, 1.59, 15.56, 86.9], [detergent, -5.3, 0.89, 23.16, 272.0], [50, -5.3, 1.59, 24.44, 269.5], [archive, -4.7, 0.15, 23.16, 86.3],
		[1, -4.7, 0.15, 24.44, 93.6], [archive, -4.7, 0.89, 23.16, 88.7], [loo_roll, -4.7, 0.89, 24.44, 85.5], [1, -4.7, 1.59, 24.44, 86.1],
		[50, -5.3, 1.59, 25.96, 274.5], [1, -4.7, 0.15, 25.96, 88.8], [archive, -4.7, 0.15, 27.24, 95.5], [50, -5.3, 1.59, -25.96, 264.9],
		[archive, -4.7, 0.89, -27.24, 95.1], [1, -4.7, 1.59, -25.96, 91.1], [detergent, -5.3, 0.89, -23.16, 266.6], [1, -4.7, 0.15, -24.44, 85.0],
		[archive, -4.7, 0.15, -23.16, 94.0], [archive, -4.7, 0.89, -23.16, 86.1], [1, -4.7, 1.59, -23.16, 95.1], [detergent, -5.3, 0.89, -16.84, 267.9],
		[water_pack, -5.3, 0.89, -15.56, 269.9], [50, -5.3, 1.59, -15.56, 274.2], [archive, -4.7, 0.15, -16.84, 88.6], [1, -4.7, 0.15, -15.56, 92.1],
		[archive, -4.7, 0.89, -16.84, 95.5], [1, -4.7, 1.59, -16.84, 93.5], [1, -4.7, 1.59, -15.56, 91.0], [water_pack, -5.3, 0.15, -14.04, 272.2],
		[water_pack, -5.3, 0.89, -14.04, 266.6], [detergent, -5.3, 0.89, -12.76, 271.2], [50, -5.3, 1.59, -14.04, 268.6], [archive, -4.7, 0.15, -12.76, 91.6],
		[archive, -4.7, 0.89, -12.76, 84.9], [1, -4.7, 1.59, -14.04, 93.1], [water_pack, -0.3, 0.15, 14.04, 271.7], [archive, -0.3, 1.59, 12.76, 273.9],
		[50, -0.3, 1.59, 14.04, 276.0], [archive, 0.3, 0.15, 12.76, 95.6], [1, 0.3, 0.15, 14.04, 86.3], [archive, 0.3, 0.89, 12.76, 94.5],
		[loo_roll, 0.3, 0.89, 14.04, 88.1], [water_pack, -0.3, 0.15, 15.56, 266.9], [water_pack, -0.3, 0.89, 15.56, 274.6], [archive, -0.3, 1.59, 16.84, 273.3],
		[1, 0.3, 0.15, 15.56, 93.3], [archive, 0.3, 0.15, 16.84, 93.4], [loo_roll, 0.3, 0.89, 15.56, 92.0], [archive, 0.3, 0.89, 16.84, 88.3],
		[1, 0.3, 1.59, 15.56, 86.5], [1, 0.3, 1.59, 16.84, 85.3], [water_pack, -0.3, 0.15, 25.96, 272.0], [50, -0.3, 1.59, 25.96, 271.6],
		[archive, -0.3, 1.59, 27.24, 269.0], [1, 0.3, 1.59, 27.24, 86.8], [1, -0.3, 0.15, -27.24, 268.1], [detergent, -0.3, 0.89, -27.24, 268.5],
		[water_pack, -0.3, 0.89, -25.96, 272.6], [archive, -0.3, 1.59, -27.24, 270.4], [archive, 0.3, 0.15, -27.24, 91.3], [archive, 0.3, 0.89, -27.24, 90.0],
		[loo_roll, 0.3, 0.89, -25.96, 90.7], [water_pack, -0.3, 0.15, -24.44, 271.8], [detergent, -0.3, 0.89, -23.16, 269.9], [loo_roll, 0.3, 0.89, -24.44, 91.7],
		[water_pack, -0.3, 0.15, -15.56, 272.1], [detergent, -0.3, 0.89, -16.84, 266.9], [50, -0.3, 1.59, -15.56, 273.0], [1, 0.3, 0.15, -15.56, 86.6],
		[1, 0.3, 1.59, -15.56, 94.2], [water_pack, -0.3, 0.15, -14.04, 264.5], [water_pack, -0.3, 0.89, -14.04, 270.3], [archive, 0.3, 0.15, -12.76, 94.7],
		[loo_roll, 0.3, 0.89, -14.04, 87.3], [archive, 0.3, 0.89, -12.76, 91.6], [1, 0.3, 1.59, -12.76, 91.4], [detergent, 4.7, 0.89, 12.76, 267.4],
		[archive, 5.3, 0.15, 12.76, 95.5], [1, 5.3, 1.59, 12.76, 91.8], [water_pack, 4.7, 0.15, 15.56, 266.4], [water_pack, 4.7, 0.89, 15.56, 271.8],
		[archive, 4.7, 1.59, 16.84, 270.8], [loo_roll, 5.3, 0.89, 15.56, 92.4], [archive, 5.3, 0.89, 16.84, 90.8], [1, 5.3, 1.59, 15.56, 93.8],
		[1, 4.7, 0.15, 23.16, 274.6], [archive, 4.7, 1.59, 23.16, 273.0], [50, 4.7, 1.59, 24.44, 275.2], [1, 5.3, 0.15, 24.44, 85.6],
		[archive, 5.3, 0.89, 23.16, 92.7], [1, 5.3, 1.59, 24.44, 87.3], [water_pack, 4.7, 0.15, 25.96, 264.4], [1, 4.7, 0.15, 27.24, 273.4],
		[detergent, 4.7, 0.89, 27.24, 264.3], [loo_roll, 5.3, 0.89, 25.96, 91.8], [archive, 5.3, 0.89, 27.24, 85.1], [1, 5.3, 1.59, 27.24, 87.5],
		[water_pack, 4.7, 0.89, -25.96, 275.8], [1, 5.3, 0.15, -25.96, 87.0], [loo_roll, 5.3, 0.89, -25.96, 86.1], [water_pack, 4.7, 0.15, -24.44, 270.3],
		[detergent, 4.7, 0.89, -23.16, 270.3], [1, 5.3, 0.15, -24.44, 93.4], [archive, 5.3, 0.15, -23.16, 85.1], [archive, 5.3, 0.89, -23.16, 91.7],
		[1, 5.3, 1.59, -24.44, 88.3], [1, 5.3, 1.59, -23.16, 88.5], [water_pack, 4.7, 0.89, -15.56, 266.3], [50, 4.7, 1.59, -15.56, 275.1],
		[loo_roll, 5.3, 0.89, -15.56, 88.6], [1, 5.3, 1.59, -16.84, 88.0], [water_pack, 4.7, 0.15, -14.04, 268.3], [archive, 4.7, 1.59, -12.76, 271.2],
		[archive, 5.3, 0.15, -12.76, 95.8], [loo_roll, 5.3, 0.89, -14.04, 91.1], [archive, 5.3, 0.89, -12.76, 85.7], [1, 5.3, 1.59, -12.76, 84.5],
		[48, -7.23, 0.0, -7.2, -0.9], [48, -5.97, 0.0, -7.2, 2.9], [47, -7.23, 0.45, -7.2, 2.9], [47, -7.23, 1.05, -7.2, -8.0],
		[1, -7.23, 1.65, -7.2, 5.8], [49, -5.97, 0.45, -7.2, 1.0], [48, 5.97, 0.0, -7.2, 3.0], [48, 7.23, 0.0, -7.2, -0.9],
		[water_pack, 5.77, 0.45, -7.42, -3.4], [water_pack, 6.17, 0.45, -7.42, 5.2], [water_pack, 5.77, 0.45, -6.98, -4.2], [water_pack, 6.17, 0.45, -6.98, 0.0],
		[2, 7.23, 0.45, -7.2, -15.0], [48, -7.23, 0.0, 8.3, 2.4], [48, -5.97, 0.0, 8.3, -2.8], [sacks, -7.23, 0.45, 8.1, 5.4],
		[sacks, -7.23, 0.45, 8.58, 0.0], [47, -5.97, 0.45, 8.3, 3.7], [1, -5.97, 1.05, 8.3, -9.7], [48, 5.97, 0.0, 8.3, 1.0],
		[48, 7.23, 0.0, 8.3, 2.0], [49, 5.97, 0.45, 8.3, 3.4], [49, 5.97, 1.25, 8.3, -1.7], [2, 7.23, 0.45, 8.3, 12.0],
		[134, -7.4, 0.0, 10.8, 86.7], [107, -2.5, 0.0, -14.6, 5.9], [102, 2.6, 0.0, 25.4, 175.1], [ladder, -3.9, 0.0, 15.0, 90.0],
		[ladder, 3.9, 0.0, -25.2, 270.0], [ladder, 1.1, 0.0, 13.2, 90.0], [94, 2.6, 0.0, -19.2, 26.7], [mop, 3.2, 0.0, -20.4, -3.7],
		[3, 1.9, 0.0, -21.0, 13.6], [3, 3.4, 0.0, -18.6, -5.3], [3, 1.8, 0.0, -18.2, -16.0], [54, -9.0, 0.0, -23.55, 90.0],
		[54, -9.0, 0.0, 12.45, 90.0], [54, -9.0, 0.0, 27.0, 90.0], [54, 9.0, 0.0, -12.45, 270.0], [6, -8.9, 0.0, -0.6, -3.1],
		[recycle, -8.9, 0.0, 0.6, 9.6], [recycle, 8.9, 0.0, 0.6, -1.1], [6, 8.9, 0.0, -0.6, 2.4], [recycle, 9.0, 0.0, 23.4, 7.5]
	])
	# Storage room: four racks (one on the back wall) with 3.6 m aisles, a sack corner and a packing bench
	_put(fixed, [
		[1, -26.77, 0.15, -14.9, 181.5], [water_pack, -25.74, 0.15, -14.9, 178.8], [water_pack, -21.63, 0.15, -14.9, 182.6], [detergent, -25.74, 0.89, -14.9, 183.8],
		[detergent, -21.63, 0.89, -14.9, 184.2], [archive, -26.77, 1.59, -14.9, 185.9], [archive, -24.71, 1.59, -14.9, 174.6], [50, -23.69, 1.59, -14.9, 175.0],
		[1, -26.77, 0.15, -14.3, 0.4], [archive, -25.74, 0.15, -14.3, -1.5], [1, -24.71, 0.15, -14.3, 3.8], [1, -22.66, 0.15, -14.3, 2.9],
		[loo_roll, -25.74, 0.89, -14.3, 3.6], [archive, -24.71, 0.89, -14.3, 0.9], [loo_roll, -23.69, 0.89, -14.3, -0.7], [1, -25.74, 1.59, -14.3, 0.0],
		[1, -24.71, 1.59, -14.3, -4.3], [water_pack, -18.31, 0.15, -14.9, 177.9], [detergent, -20.37, 0.89, -14.9, 179.0], [water_pack, -19.34, 0.89, -14.9, 178.2],
		[50, -20.37, 1.59, -14.9, 179.8], [50, -18.31, 1.59, -14.9, 174.4], [50, -16.26, 1.59, -14.9, 180.1], [archive, -15.23, 1.59, -14.9, 180.5],
		[1, -15.23, 0.15, -14.3, 3.8], [archive, -17.29, 0.89, -14.3, -0.2], [1, -19.34, 1.59, -14.3, 4.8], [1, -17.29, 1.59, -14.3, 1.3],
		[1, -16.26, 1.59, -14.3, 0.1], [1, -24.71, 0.15, -19.7, 182.0], [1, -22.66, 0.15, -19.7, 185.4], [water_pack, -21.63, 0.15, -19.7, 183.0],
		[water_pack, -26.77, 0.89, -19.7, 181.2], [water_pack, -24.71, 0.89, -19.7, 184.4], [50, -25.74, 1.59, -19.7, 181.7], [archive, -23.69, 0.15, -19.1, 4.8],
		[loo_roll, -25.74, 0.89, -19.1, 3.7], [loo_roll, -23.69, 0.89, -19.1, -4.8], [1, -24.71, 1.59, -19.1, 4.6], [1, -23.69, 1.59, -19.1, 2.2],
		[1, -19.34, 0.15, -19.7, 185.5], [water_pack, -18.31, 0.15, -19.7, 183.5], [1, -17.29, 0.15, -19.7, 181.9], [water_pack, -16.26, 0.15, -19.7, 178.2],
		[1, -15.23, 0.15, -19.7, 176.8], [detergent, -20.37, 0.89, -19.7, 182.5], [detergent, -18.31, 0.89, -19.7, 182.4], [50, -18.31, 1.59, -19.7, 181.2],
		[archive, -17.29, 1.59, -19.7, 176.4], [archive, -20.37, 0.15, -19.1, 4.2], [1, -19.34, 0.15, -19.1, 3.8], [archive, -18.31, 0.15, -19.1, -4.0],
		[1, -17.29, 0.15, -19.1, -2.1], [archive, -17.29, 0.89, -19.1, -5.4], [1, -20.37, 1.59, -19.1, 1.1], [1, -19.34, 1.59, -19.1, -5.4],
		[1, -16.26, 1.59, -19.1, 3.0], [water_pack, -24.71, 0.89, -24.5, 181.4], [archive, -24.71, 1.59, -24.5, 182.3], [archive, -23.69, 0.15, -23.9, -3.1],
		[archive, -21.63, 0.15, -23.9, 4.2], [archive, -26.77, 0.89, -23.9, 4.1], [loo_roll, -25.74, 0.89, -23.9, 0.0], [loo_roll, -23.69, 0.89, -23.9, -1.3],
		[loo_roll, -21.63, 0.89, -23.9, 5.1], [water_pack, -20.37, 0.15, -24.5, 174.0], [water_pack, -18.31, 0.15, -24.5, 183.6], [1, -17.29, 0.15, -24.5, 184.2],
		[detergent, -16.26, 0.89, -24.5, 178.4], [archive, -17.29, 1.59, -24.5, 174.7], [archive, -20.37, 0.15, -23.9, 2.6], [archive, -18.31, 0.15, -23.9, -4.3],
		[1, -17.29, 0.15, -23.9, -3.0], [archive, -16.26, 0.15, -23.9, -5.1], [loo_roll, -20.37, 0.89, -23.9, -0.9], [archive, -17.29, 0.89, -23.9, 0.4],
		[1, -19.34, 1.59, -23.9, -1.3], [1, -18.31, 1.59, -23.9, -1.1], [water_pack, -25.74, 0.15, -29.05, -4.7], [water_pack, -23.69, 0.15, -29.05, 1.1],
		[detergent, -25.74, 0.89, -29.05, 1.1], [detergent, -23.69, 0.89, -29.05, 2.2], [archive, -26.77, 1.59, -29.05, -4.5], [47, -20.37, 0.15, -29.05, -0.2],
		[archive, -15.23, 0.15, -29.05, 4.0], [archive, -20.37, 0.89, -29.05, -5.1], [loo_roll, -17.29, 0.89, -29.05, -4.1], [archive, -16.26, 0.89, -29.05, -2.3],
		[1, -20.37, 1.59, -29.05, -4.3], [50, -28.6, 1.0, -10.85, -14.2], [50, -27.9, 1.0, -10.85, 12.7], [1, -25.0, 1.0, -10.85, -3.3],
		[1, -24.2, 1.0, -10.85, 3.6], [sacks, -12.0, 0.0, -27.8, 2.5], [sacks, -12.0, 0.0, -28.6, 3.4], [sacks, -11.2, 0.0, -28.6, -3.3],
		[sacks, -12.0, 0.8, -28.6, 8.1], [2, -11.0, 0.0, -26.4, 2.1], [2, -11.0, 0.0, -25.4, 2.1], [2, -11.95, 0.0, -26.4, 1.3],
		[107, -12.3, 0.0, -16.8, 87.3], [102, -10.75, 0.0, -13.0, 277.8], [ladder, -13.8, 0.0, -21.8, 0.0]
	])
	# Loading dock: two staging rows of mixed pallets, a forklift, pallet jacks, hand trucks, barriers at the leveler
	_put(fixed, [
		[48, 13.4, 0.0, -6.6, 0.7], [47, 13.15, 0.45, -6.6, -4.6], [47, 13.15, 1.05, -6.6, -12.1], [48, 14.6, 0.0, -6.6, 2.8],
		[water_pack, 14.2, 0.45, -6.8, -5.7], [water_pack, 14.6, 0.45, -6.8, 1.5], [water_pack, 15.0, 0.45, -6.8, 0.9], [water_pack, 14.6, 0.45, -6.38, 1.9],
		[48, 17.0, 0.0, -6.6, -2.8], [49, 17.0, 0.45, -6.6, -2.5], [48, 18.2, 0.0, -6.6, 0.6], [2, 18.2, 0.45, -6.6, 19.4],
		[48, 13.4, 0.0, -3.4, 0.5], [47, 13.15, 0.45, -3.4, -7.1], [47, 13.15, 1.05, -3.4, -6.7], [48, 14.6, 0.0, -3.4, -0.6],
		[sacks, 14.6, 0.45, -3.6, 3.4], [sacks, 14.6, 0.45, -3.12, 4.1], [48, 17.0, 0.0, -3.4, 0.5], [48, 17.0, 0.45, -3.4, 4.8],
		[48, 18.2, 0.0, -3.4, 0.8], [water_pack, 17.8, 0.45, -3.6, -4.1], [water_pack, 18.2, 0.45, -3.6, -3.2], [water_pack, 18.6, 0.45, -3.6, -2.5],
		[water_pack, 18.2, 0.45, -3.18, -3.3], [134, 24.3, 0.0, 6.8, 92.6], [107, 21.0, 0.0, -6.6, 85.8], [107, 21.2, 0.0, -3.0, 69.2],
		[102, 29.29, 0.0, 5.4, 271.4], [102, 29.28, 0.0, 6.2, 272.6], [102, 29.28, 0.0, 7.0, 272.3], [125, 26.9, 0.0, 4.7, 1.5],
		[125, 25.4, 0.0, 4.7, -0.3], [125, 26.9, 0.0, -4.7, -1.5], [3, 27.9, 0.0, -6.4, 17.3], [3, 27.9, 0.0, 6.0, -1.8],
		[3, 24.4, 0.0, -4.7, 10.1], [18, 13.2, 0.95, 8.2, 180.0], [binders, 14.1, 0.95, 8.2, 8.0], [binders, 14.4, 0.95, 8.25, 5.1],
		[mug, 14.75, 0.95, 7.9, 11.7], [14, 13.6, 0.0, 7.0, 182.6], [8, 11.6, 0.0, 9.52, 0.0], [54, 29.4, 0.0, -8.6, 270.0]
	])
	# Packing bay: three packing tables with stock, parcel shelves on the wall, outgoing pallets, dispatch desk
	_put(fixed, [
		[47, -22.8, 0.9, -6.0, 6.8], [1, -21.9, 0.9, -6.15, 4.1], [1, -21.2, 0.9, -5.85, -15.1], [47, -24.05, 0.0, -6.0, -7.9],
		[47, -22.8, 0.9, -2.6, -9.3], [1, -21.9, 0.9, -2.75, 9.4], [1, -21.2, 0.9, -2.45, -10.0], [47, -24.05, 0.0, -2.6, 4.7],
		[47, -22.8, 0.9, 0.8, 9.4], [1, -21.9, 0.9, 0.65, -3.6], [1, -21.2, 0.9, 0.95, -11.9], [47, -24.05, 0.0, 0.8, 2.6],
		[1, -29.35, 0.4, -8.1, 83.3], [archive, -29.35, 1.09, -8.1, 93.4], [47, -29.35, 0.4, -7.2, 96.0], [archive, -29.35, 0.4, -6.3, 90.1],
		[1, -29.35, 1.09, -6.3, 85.7], [1, -29.35, 0.4, -5.4, 95.4], [1, -29.35, 0.4, -4.5, 95.1], [archive, -29.35, 1.09, -4.5, 97.4],
		[47, -29.35, 0.4, -3.6, 97.4], [archive, -29.35, 0.4, -2.7, 94.2], [1, -29.35, 1.09, -2.7, 91.9], [1, -29.35, 0.4, -1.6, 97.1],
		[48, -13.6, 0.0, -7.0, 92.0], [47, -13.6, 0.45, -7.1, -11.2], [48, -13.6, 0.0, -5.6, 90.6], [47, -13.6, 0.45, -5.7, -12.5],
		[48, -13.6, 0.0, -4.2, 89.0], [47, -13.6, 0.45, -4.3, -12.8], [47, -13.6, 1.05, -5.6, -7.2], [102, -15.2, 0.0, -8.3, 9.2],
		[107, -15.3, 0.0, 3.6, 94.3], [18, -28.6, 0.75, 6.2, 90.0], [18, -28.6, 0.75, 7.2, 90.0], [pencil_cup, -28.9, 0.75, 5.5, 0.0],
		[binders, -28.6, 0.75, 7.9, 90.0], [14, -27.6, 0.0, 6.7, 286.2], [17, -29.35, 0.0, 4.4, 90.0], [17, -29.35, 0.0, 3.8, 90.0],
		[17, -29.35, 0.0, 3.2, 90.0], [16, -26.2, 0.0, 8.8, -2.9], [6, -27.0, 0.0, 8.9, 0.2], [recycle, -17.2, 0.0, -9.1, 3.9],
		[recycle, -16.5, 0.0, -9.1, -2.3]
	])
	# Hunter staging: benches facing the briefing wall, lockers, kit table, forklift charging corner
	_put(fixed, [
		[50, 12.7, 0.95, -29.3, -9.8], [sports_bag, 13.5, 0.95, -29.3, -9.5], [50, 14.3, 0.95, -29.3, -1.3], [sports_bag, 15.1, 0.95, -29.3, -3.5],
		[bench, 24.6, 0.0, -21.6, 90.0], [bench, 24.6, 0.0, -18.6, 90.0], [42, 17.3, 0.0, -29.42, 0.0], [42, 17.8, 0.0, -29.42, 0.0],
		[42, 18.3, 0.0, -29.42, 0.0], [42, 18.8, 0.0, -29.42, 0.0], [42, 19.3, 0.0, -29.42, 0.0], [42, 19.8, 0.0, -29.42, 0.0],
		[sports_bag, 21.0, 0.0, -29.45, -4.3], [sports_bag, 21.75, 0.0, -29.43, -7.2], [sports_bag, 22.5, 0.0, -29.43, 7.7], [water_pack, 23.0, 0.0, -29.47, 0.0],
		[water_pack, 23.4, 0.0, -29.47, 0.8], [water_pack, 23.2, 0.37, -29.45, 7.0], [134, 27.0, 0.0, -12.7, 1.1], [gas, 28.7, 0.0, -10.55, 0.0],
		[gas, 29.05, 0.0, -10.55, 0.0], [gas, 29.4, 0.0, -10.55, 0.0], [9, 24.6, 0.0, -10.9, 17.7], [9, 24.6, 0.3, -10.9, 28.3],
		[9, 25.5, 0.0, -10.9, -2.7], [2, 16.0, 0.0, -11.0, -19.5], [2, 16.95, 0.0, -11.0, 8.4], [125, 22.0, 0.0, -12.4, 1.6],
		[3, 23.2, 0.0, -12.6, 17.9], [3, 20.8, 0.0, -12.6, -13.6], [3, 23.6, 0.0, -13.4, 8.8], [54, 10.45, 0.0, -16.0, 90.0],
		[6, 27.6, 0.0, -28.9, 6.2]
	])
	# Break room: two tables of four with lunch things, a couch, vending pair, cooler and bins
	_put(fixed, [
		[19, 12.37, 0.0, 23.34, -14.3], [19, 13.25, 0.0, 23.38, 1.0], [19, 12.33, 0.0, 25.0, 199.5], [19, 13.23, 0.0, 24.98, 169.4],
		[19, 12.39, 0.0, 26.54, -22.8], [19, 13.24, 0.0, 26.64, -14.3], [19, 12.38, 0.0, 28.23, 164.1], [19, 13.3, 0.0, 28.16, 191.4],
		[mug, 12.3, 0.75, 24.05, 45.1], [mug, 13.3, 0.75, 24.4, 54.9], [145, 12.8, 0.75, 24.25, -29.4], [145, 12.4, 0.75, 27.55, -18.4],
		[145, 13.2, 0.75, 27.25, -39.3], [mug, 12.9, 0.75, 27.6, 37.1], [55, 15.4, 0.0, 29.24, 180.0], [55, 16.94, 0.0, 28.4, 270.0],
		[8, 17.17, 0.0, 23.3, 270.0], [10, 10.68, 0.0, 28.4, 90.0], [6, 16.9, 0.0, 22.0, 7.3], [recycle, 16.25, 0.0, 22.0, -0.8],
		[15, 10.5, 0.0, 22.0, 0.0]
	])
	# Kitchenette: counter run with sink, microwave and coffee, two fridges, a small table with stools
	_put(fixed, [
		[12, 18.2, 0.92, 29.38, 180.0], [12, 21.0, 0.92, 29.38, 180.0], [53, 19.4, 0.92, 29.38, 180.0], [mug, 19.9, 0.92, 29.4, -73.6],
		[mug, 20.15, 0.92, 29.4, 2.4], [mug, 20.4, 0.92, 29.4, -86.6], [fruit_bowl, 22.3, 0.92, 29.38, 3.6], [fruit_bowl, 21.85, 0.92, 29.38, 10.2],
		[5, 22.47, 0.0, 27.9, 270.0], [5, 22.47, 0.0, 26.95, 270.0], [fruit_bowl, 19.8, 0.75, 25.0, 11.0], [20, 18.75, 0.0, 25.0, 22.5],
		[20, 20.85, 0.0, 25.0, 29.1], [20, 19.8, 0.0, 26.05, -14.5], [water_pack, 22.6, 0.0, 22.0, 1.2], [water_pack, 22.6, 0.0, 22.42, 0.0],
		[water_pack, 22.6, 0.37, 22.0, 0.0], [6, 18.0, 0.0, 21.8, -9.6]
	])
	# Shift office: two desks with screens, a filing run, archive boxes, printer and a rota board
	_put(fixed, [
		[18, 24.8, 0.75, 28.3, 180.0], [14, 24.61, 0.0, 27.15, 163.4], [binders, 24.15, 0.75, 28.3, -11.8], [18, 27.8, 0.75, 28.3, 180.0],
		[14, 27.8, 0.0, 27.15, 181.6], [binders, 27.15, 0.75, 28.3, 6.2], [pencil_cup, 25.3, 0.75, 28.35, 0.0], [desk_fan, 28.3, 0.75, 28.3, 200.0],
		[17, 29.37, 0.0, 22.0, 270.0], [17, 29.37, 0.0, 22.55, 270.0], [17, 29.37, 0.0, 23.1, 270.0], [17, 29.37, 0.0, 23.65, 270.0],
		[archive, 29.4, 0.0, 24.5, 95.4], [archive, 29.4, 0.38, 24.5, 91.5], [archive, 29.4, 0.0, 25.05, 88.4], [7, 23.38, 0.0, 25.2, 90.0],
		[16, 23.4, 0.9, 25.2, 90.0], [binders, 23.45, 0.9, 24.76, 90.0], [14, 25.9, 0.0, 24.2, 73.2], [6, 28.0, 0.0, 21.8, -8.2],
		[15, 29.2, 0.0, 29.2, 0.0]
	])
	# Locker room: two locker runs, a bench down the middle with kit, coat rack
	_put(fixed, [
		[42, 10.48, 0.0, 10.55, 90.0], [42, 10.48, 0.0, 11.07, 90.0], [42, 10.48, 0.0, 11.59, 90.0], [42, 10.48, 0.0, 12.11, 90.0],
		[42, 10.48, 0.0, 12.63, 90.0], [42, 10.48, 0.0, 13.15, 90.0], [42, 10.48, 0.0, 13.67, 90.0], [42, 10.48, 0.0, 14.19, 90.0],
		[42, 10.48, 0.0, 14.71, 90.0], [42, 14.62, 0.0, 10.55, 270.0], [42, 14.62, 0.0, 11.07, 270.0], [42, 14.62, 0.0, 11.59, 270.0],
		[42, 14.62, 0.0, 12.11, 270.0], [42, 14.62, 0.0, 12.63, 270.0], [42, 14.62, 0.0, 13.15, 270.0], [bench, 12.55, 0.0, 14.4, 90.0],
		[sports_bag, 12.55, 0.9, 13.9, 91.7], [towels, 12.55, 0.9, 14.7, -14.0], [towels, 12.55, 0.9, 15.05, -2.6], [towels, 12.6, 1.2, 14.88, 4.2],
		[sports_bag, 11.4, 0.0, 16.6, 5.8], [sports_bag, 13.7, 0.0, 11.0, -0.5], [sports_bag, 14.3, 0.0, 16.9, 63.4], [shoes, 14.55, 0.0, 15.2, 104.7],
		[shoes, 14.55, 0.0, 15.6, 71.0], [shoes, 14.55, 0.0, 16.0, 100.5], [coat_rack, 10.6, 0.0, 18.3, 90.0], [6, 14.5, 0.0, 18.3, -1.3]
	])
	# Men's toilets: two stalls, basins on the corridor wall, paper stock and a bin
	_put(fixed, [
		[25, 15.48, 0.0, 10.82, 90.0], [loo_roll, 15.35, 0.0, 10.4, 3.2], [25, 15.48, 0.0, 12.27, 90.0], [loo_roll, 15.35, 0.0, 11.85, -2.3],
		[26, 18.42, 0.0, 13.7, 270.0], [6, 18.38, 0.0, 10.55, -0.4], [loo_roll, 17.85, 0.0, 10.4, -14.0], [loo_roll, 17.85, 0.45, 10.4, -20.0]
	])
	# Women's toilets: two stalls, basins on the corridor wall, paper stock and a bin
	_put(fixed, [
		[25, 15.48, 0.0, 15.22, 90.0], [loo_roll, 15.35, 0.0, 14.8, 4.3], [25, 15.48, 0.0, 16.67, 90.0], [loo_roll, 15.35, 0.0, 16.25, 1.6],
		[26, 18.42, 0.0, 18.1, 270.0], [6, 18.4, 0.0, 14.85, -8.6], [loo_roll, 17.85, 0.0, 14.8, -8.4], [loo_roll, 17.85, 0.45, 14.8, -10.2]
	])
	# First aid room: treatment couch, cabinet with towels, basin, chair and water
	_put(fixed, [
		[cushion, 21.75, 0.62, 10.6, 9.0], [towels, 22.9, 0.62, 10.6, 2.8], [7, 24.6, 0.0, 14.03, 180.0], [towels, 24.25, 0.9, 14.03, -5.6],
		[towels, 24.85, 0.9, 14.03, -0.9], [26, 25.22, 0.0, 11.4, 270.0], [14, 23.4, 0.0, 12.5, 201.9], [54, 21.45, 0.0, 13.95, 90.0],
		[6, 25.0, 0.0, 10.55, 0.9]
	])
	# Drivers' room: drinks machine, coffee counter, a table for four, coats
	_put(fixed, [
		[55, 27.0, 0.0, 13.85, 180.0], [53, 26.05, 0.92, 13.85, 90.0], [mug, 26.0, 0.92, 13.3, -70.6], [mug, 26.1, 0.92, 13.05, 27.9],
		[mug, 26.0, 0.92, 12.75, -50.9], [52, 29.1, 0.0, 11.32, 10.8], [52, 29.1, 0.0, 13.47, 199.2], [52, 28.09, 0.0, 12.38, 91.0],
		[coat_rack, 26.0, 0.0, 11.2, 90.0]
	])
	# Meeting room: table for six, a flipchart, water and a plant
	_put(fixed, [
		[14, 24.4, 0.0, 16.13, 73.8], [14, 26.8, 0.0, 16.19, 272.6], [14, 24.4, 0.0, 17.07, 101.4], [14, 26.8, 0.0, 17.06, 270.3],
		[14, 29.1, 0.0, 15.1, 314.7], [bottle, 25.68, 0.75, 15.95, 0.0], [bottle, 25.76, 0.75, 16.45, 0.0], [bottle, 25.54, 0.75, 16.85, 0.0],
		[bottle, 25.58, 0.75, 17.25, 0.0], [binders, 25.3, 0.75, 16.1, -7.3], [binders, 25.9, 0.75, 16.65, -9.8], [binders, 25.35, 0.75, 17.15, -18.3],
		[58, 29.32, 0.0, 16.6, 270.0], [15, 29.15, 0.0, 18.2, 0.0], [6, 21.65, 0.0, 14.9, 5.3]
	])
	# Staff corridor: extinguisher, cooler and a plant; 2.4 m clear
	_put(fixed, [
		[54, 29.4, 0.0, 20.0, 270.0]
	])
	# Rec room: sofa group round a rug, arcade pair, card table, bean bags, guitar corner
	_put(fixed, [
		[arcade, -28.7, 0.0, 29.27, 180.0], [arcade, -27.7, 0.0, 29.27, 180.0], [10, -25.0, 0.0, 23.9, 0.0], [10, -25.0, 0.0, 26.95, 180.0],
		[armchair, -26.9, 0.0, 25.4, 82.0], [armchair, -23.1, 0.0, 25.4, 273.6], [book_pile, -25.25, 0.45, 25.4, -18.2], [book_pile, -24.75, 0.45, 25.5, 10.8],
		[book_pile, -24.75, 0.67, 25.5, 9.8], [bean_bag, -29.0, 0.0, 22.3, 0.8], [bean_bag, -28.0, 0.0, 22.0, 39.1], [bean_bag, -21.4, 0.0, 28.9, 23.2],
		[52, -22.11, 0.0, 21.61, -15.7], [52, -22.07, 0.0, 23.73, 191.4], [52, -23.18, 0.0, 22.72, 102.3], [guitar, -23.0, 0.0, 29.39, 180.0],
		[11, -29.3, 0.0, 27.2, 0.0]
	])
	# Security office: CCTV desk with four screens, filing, lockers, a server cabinet
	_put(fixed, [
		[18, -19.6, 0.75, 29.35, 182.4], [18, -18.7, 0.75, 29.35, 183.0], [18, -17.0, 0.75, 29.35, 177.9], [18, -16.1, 0.75, 29.35, 185.9],
		[14, -18.9, 0.0, 28.2, 192.3], [14, -16.6, 0.0, 28.1, 180.8], [mug, -17.85, 0.75, 29.4, 75.4], [mug, -15.5, 0.75, 29.25, 64.1],
		[mug, -20.1, 0.75, 29.2, -54.3], [binders, -17.5, 0.75, 29.3, 6.5], [17, -15.43, 0.0, 24.6, 270.0], [17, -15.43, 0.0, 25.15, 270.0],
		[17, -15.43, 0.0, 25.7, 270.0], [22, -19.97, 0.0, 23.2, 90.0], [42, -20.12, 0.0, 25.9, 90.0], [42, -20.12, 0.0, 26.45, 90.0],
		[42, -20.12, 0.0, 27.0, 90.0], [coat_rack, -15.7, 0.0, 21.9, 0.0], [6, -19.9, 0.0, 21.8, 9.3]
	])
	# Parts store: shelving down both walls with small parts, crates and a tyre stack
	_put(fixed, [
		[50, -14.6, 0.4, 22.85, 88.2], [archive, -14.6, 0.4, 23.7, 85.2], [50, -14.6, 1.09, 23.7, 92.3], [1, -14.6, 0.4, 24.55, 86.8],
		[1, -14.6, 0.4, 25.4, 95.4], [1, -14.6, 1.09, 25.4, 97.9], [50, -14.6, 0.4, 26.25, 94.8], [archive, -14.6, 0.4, 27.1, 87.7],
		[50, -14.6, 1.09, 27.1, 86.7], [1, -14.6, 0.4, 27.95, 88.3], [1, -14.6, 0.4, 28.8, 89.4], [1, -14.6, 1.09, 28.8, 83.7],
		[1, -10.5, 0.4, 22.85, 262.7], [50, -10.5, 0.4, 23.7, 266.7], [50, -10.5, 1.09, 23.7, 275.1], [archive, -10.5, 0.4, 24.55, 264.7],
		[1, -10.5, 0.4, 25.4, 263.8], [1, -10.5, 1.09, 25.4, 272.2], [1, -10.5, 0.4, 26.25, 268.5], [50, -10.5, 0.4, 27.1, 272.2],
		[50, -10.5, 1.09, 27.1, 263.4], [archive, -10.5, 0.4, 27.95, 276.0], [1, -10.5, 0.4, 28.8, 275.7], [1, -10.5, 1.09, 28.8, 267.8],
		[49, -12.5, 0.0, 29.1, -2.1], [9, -13.7, 0.0, 28.85, -38.6], [9, -13.7, 0.3, 28.85, 5.2], [9, -13.7, 0.6, 28.85, -11.2]
	])
	# Tool crib: two workbenches with toolboxes, tool carts, gas cylinders, cable drums, a ladder
	_put(fixed, [
		[105, -28.6, 0.0, 10.6, 0.0], [105, -26.8, 0.0, 10.6, 0.0], [50, -25.4, 0.9, 10.5, 92.3], [50, -24.85, 0.9, 10.5, 87.1],
		[50, -24.3, 0.9, 10.5, 87.0], [50, -23.75, 0.9, 10.5, 91.9], [tool_cart, -24.0, 0.0, 12.2, 0.4], [tool_cart, -22.5, 0.0, 13.0, 263.1],
		[gas, -29.52, 0.0, 15.6, 90.0], [gas, -29.52, 0.0, 16.0, 90.0], [gas, -29.52, 0.0, 16.4, 90.0], [135, -29.41, 0.0, 13.2, 90.0],
		[135, -29.41, 0.0, 12.0, 90.0], [49, -29.2, 0.0, 18.2, 1.7], [49, -28.3, 0.0, 18.2, -0.6], [ladder, -22.2, 0.0, 17.6, 270.0],
		[102, -24.4, 0.0, 18.28, 3.3], [54, -21.55, 0.0, 10.45, 270.0]
	])
	# Cleaner's store: mop buckets and signs, a chemical shelf, paper stock and bins
	_put(fixed, [
		[detergent, -13.7, 0.9, 10.55, -11.2], [detergent, -13.4, 0.9, 10.55, 15.2], [detergent, -13.1, 0.9, 10.55, -13.0], [detergent, -12.4, 0.9, 10.55, 19.5],
		[detergent, -12.1, 0.9, 10.55, 14.4], [mop, -18.2, 0.0, 10.5, 14.3], [mop, -17.55, 0.0, 10.5, 3.9], [mop, -16.9, 0.0, 10.5, -2.7],
		[94, -16.2, 0.0, 10.45, 9.2], [94, -15.6, 0.0, 10.45, -2.5], [94, -15.0, 0.0, 10.45, 7.5], [loo_roll, -10.45, 0.0, 13.6, -2.1],
		[loo_roll, -10.45, 0.45, 13.6, -11.0], [loo_roll, -10.45, 0.0, 12.9, -7.1], [loo_roll, -10.85, 0.0, 13.6, -16.2], [recycle, -11.0, 0.0, 12.0, -2.5],
		[recycle, -11.0, 0.0, 11.35, 0.6], [6, -18.3, 0.0, 13.8, -2.8]
	])
	# PPE store: hi-vis on racks, boot boxes, hard-hat cartons, cones and barriers
	_put(fixed, [
		[coat_rack, -18.3, 0.0, 15.0, 0.0], [coat_rack, -17.4, 0.0, 15.0, 0.0], [42, -16.2, 0.0, 14.78, 0.0], [42, -15.68, 0.0, 14.78, 0.0],
		[42, -15.16, 0.0, 14.78, 0.0], [42, -14.64, 0.0, 14.78, 0.0], [47, -13.5, 0.0, 14.88, -0.6], [47, -12.75, 0.0, 14.89, 2.0],
		[47, -12.0, 0.0, 14.9, 3.9], [47, -13.4, 0.6, 14.89, 1.4], [1, -11.25, 0.0, 14.85, 4.0], [1, -10.6, 0.0, 14.84, -1.3],
		[1, -10.9, 0.45, 14.88, -10.6], [3, -10.55, 0.0, 16.4, -7.9], [3, -10.55, 0.0, 17.0, -9.5], [3, -10.55, 0.0, 17.6, -11.9],
		[125, -11.6, 0.0, 18.4, 0.3], [shoes, -16.7, 0.0, 18.4, 10.6], [shoes, -16.25, 0.0, 18.45, 15.2], [shoes, -16.45, 0.0, 18.05, -21.3]
	])
	# --- map pass (1.19.0): fill the open east/west floor and the bare corners (see WORKLOG)
	# Stock racks at x = +-10 (like the hall's) split the packing bay, hall and loading dock: a hunter
	# in the middle of the hall saw both outer walls. The z 0 cross aisle between the side doors stays open.
	var rack_mix := [47, 1, 47, 59, 47, 133, 1, 47, 132, 47, 1, 59, 47, 129]
	var rk := 0
	for rc: Vector2 in [Vector2(-10.0, -5.2), Vector2(-10.0, 5.2), Vector2(10.0, -5.2), Vector2(10.0, 5.2)]:
		blocks.append({"r": Vector4(rc.x, rc.y, 1.2, 5.6), "h": 0.15, "color": steel_dark, "mat": "metal"})
		for uz: float in [-2.71, 0.0, 2.71]:
			blocks.append({"r": Vector4(rc.x, rc.y + uz, 1.2, 0.18), "h": 2.6, "color": steel, "mat": "metal"})
		# Mesh back panel down the middle: without it the gaps between boxes still showed the far wall.
		blocks.append({"r": Vector4(rc.x, rc.y, 0.04, 5.6), "h": 2.6, "color": steel_dark, "mat": "painted_metal"})
		for py: float in [0.85, 1.55, 2.25]:
			platforms.append({"r": Vector4(rc.x, rc.y, 1.2, 5.6), "y": py, "t": 0.08, "color": steel, "mat": "metal"})
		for fx: float in [-0.38, 0.38]: # boxes overhang the 1.2 m deck a little, clear of the back panel
			for lvl: float in [0.15, 0.89, 1.59, 2.29]:
				for sz: float in [-2.2, -1.36, -0.52, 0.52, 1.36, 2.2]:
					rk += 1
					if rk % 9 == 4:
						continue # a gap now and then: room for one more box
					var rid: int = rack_mix[rk % rack_mix.size()]
					var ryaw := (90.0 if fx > 0.0 else 270.0) + float((rk * 37) % 11 - 5)
					var rpos := Vector3(rc.x + fx, lvl, rc.y + sz)
					if lvl < 1.0 and rk % 8 == 0:
						fixed.append([rid, rpos, ryaw]) # a few real hiding spots in each rack
					else:
						dressing.append([rid, rpos, ryaw])
	_put(fixed, [
		# Hall middle: two more floor-stock bays and a restock group (pallet jack, hand truck, boxes)
		[48, -3.63, 0.0, -6.0, -0.9], [48, -2.37, 0.0, -6.0, 2.9], [47, -3.63, 0.45, -6.0, 2.9], [47, -3.63, 1.05, -6.0, -8.0],
		[49, -2.37, 0.45, -6.0, 1.0], [48, 2.37, 0.0, 6.0, 1.0], [48, 3.63, 0.0, 6.0, 2.0], [49, 2.37, 0.45, 6.0, 3.4],
		[sacks, 3.63, 0.45, 5.8, 5.4], [sacks, 3.63, 0.45, 6.28, -2.0], [102, -4.75, 0.0, 5.0, 20.0], [107, -3.2, 0.0, 5.4, 80.0],
		[47, -4.05, 0.0, 6.35, 6.0], [47, -3.2, 0.0, 6.42, -5.0], [47, -4.02, 0.6, 6.36, 24.0], [47, -2.1, 0.0, 6.0, -25.0],
		# Hunter staging: a returns cage, a tyre and barrier store, a second bench row (the pad stays clear)
		[49, 12.5, 0.0, -14.2, 2.0], [49, 13.35, 0.0, -14.25, -5.0], [49, 12.55, 0.8, -14.2, 8.0], [47, 14.3, 0.0, -14.3, 14.0],
		[47, 12.6, 0.0, -15.2, -9.0], [47, 13.45, 0.0, -15.25, 5.0], [47, 14.3, 0.0, -15.2, -4.0], [1, 13.45, 0.6, -15.25, 33.0],
		[1, 14.3, 0.6, -14.3, -17.0], [102, 15.3, 0.0, -15.0, 250.0],
		[9, 12.2, 0.0, -25.6, 10.0], [9, 12.2, 0.3, -25.6, -15.0], [9, 12.2, 0.6, -25.6, 30.0], [9, 13.1, 0.0, -25.7, 5.0],
		[125, 14.6, 0.0, -24.4, 88.0], [125, 14.6, 0.0, -26.0, 92.0], [3, 15.55, 0.0, -23.6, 12.0], [3, 15.4, 0.0, -26.9, -20.0],
		[bench, 18.05, 0.0, -14.6, 0.0], [bench, 19.95, 0.0, -14.6, 0.0], [sports_bag, 16.6, 0.0, -14.2, 20.0],
		[sports_bag, 21.2, 0.0, -14.25, -30.0], [sports_bag, 18.9, 0.0, -13.85, 8.0], [water_pack, 21.3, 0.0, -15.2, 0.0],
		[water_pack, 21.68, 0.0, -15.2, 5.0],
		# Loading dock: a third staging row at z 1.5 and a parcel group at (22, 2)
		[48, 13.4, 0.0, 1.5, 0.5], [47, 13.15, 0.45, 1.5, -7.1], [48, 14.6, 0.0, 1.5, -0.6], [sacks, 14.6, 0.45, 1.3, 3.4],
		[sacks, 14.6, 0.45, 1.78, 4.1], [48, 17.0, 0.0, 1.5, 0.5], [48, 18.2, 0.0, 1.5, 0.8], [water_pack, 17.8, 0.45, 1.3, -4.1],
		[water_pack, 18.2, 0.45, 1.3, -3.2], [47, 21.55, 0.0, 1.6, 6.0], [47, 22.4, 0.0, 1.62, -5.0], [47, 21.57, 0.6, 1.61, 22.0],
		[47, 22.45, 0.0, 2.5, 12.0], [1, 21.5, 0.0, 2.5, -14.0], [102, 23.2, 0.0, 2.0, 95.0],
		# Packing bay: a second outgoing-pallet lane (3 m clear of pair 3's prop point) and a parcel trolley
		[48, -13.6, 0.0, 2.2, 91.0], [47, -13.6, 0.45, 2.1, -10.0], [48, -13.6, 0.0, 3.6, 89.5], [47, -13.6, 0.45, 3.5, 8.0],
		[48, -13.6, 0.0, 5.0, 90.4], [102, -17.2, 0.0, 4.6, 200.0], [47, -18.05, 0.0, 3.9, 15.0], [47, -17.2, 0.0, 3.75, -12.0],
		[1, -17.55, 0.6, 3.85, 30.0],
		# Staff corridor (2.4 m): wall groups no deeper than 0.7 m, 3 m clear round pair 3's hunter point
		[water_pack, 15.4, 0.0, 20.86, 3.0], [water_pack, 15.8, 0.0, 20.86, -6.0], [94, 24.6, 0.0, 20.82, 8.0], [mop, 25.25, 0.0, 20.82, -12.0],
		[6, 14.3, 0.0, 19.22, 4.0], [recycle, 15.0, 0.0, 19.23, -3.0], [47, 25.6, 0.0, 19.29, 6.0], [47, 26.35, 0.0, 19.29, -9.0],
		# Rec corridor
		[water_pack, -28.4, 0.0, 20.86, -4.0], [water_pack, -28.0, 0.0, 20.86, 7.0], [6, -22.7, 0.0, 20.78, -5.0], [recycle, -22.0, 0.0, 20.77, 3.0],
		[94, -17.7, 0.0, 19.16, -8.0], [mop, -17.05, 0.0, 19.16, 10.0], [47, -13.15, 0.0, 19.29, -4.0], [47, -12.38, 0.0, 19.29, 5.0],
		# Copies for lone disguises (the twin pass put the ladder's and plant's copies in walls)
		[desk_fan, 24.15, 0.75, 27.97, 160.0], [cushion, 22.3, 0.62, 10.6, -12.0], [11, -22.1, 0.0, 26.5, 0.0],
		[guitar, -22.35, 0.0, 29.39, 175.0], [ladder, -27.3, 0.0, 18.25, 0.0], [15, 23.0, 0.0, 14.95, 0.0]
	])
	dressing.append_array([
		[1, Vector3(-3.63, 1.65, -6.0), 5.8], [49, Vector3(2.37, 1.25, 6.0), -1.7], [47, Vector3(13.15, 1.05, 1.5), -6.7],
		[133, Vector3(18.6, 0.45, 1.3), -2.5], [133, Vector3(18.2, 0.45, 1.72), -3.3], [47, Vector3(-13.6, 1.05, 3.6), -6.0],
		[1, Vector3(-13.55, 0.45, 5.0), 12.0]
	])
	# --- 1.21.0: the open floors get real obstacles. Strapped pallet loads and the packing line are
	# structure (solid, not fake props), so they cost none of the map's fake-prop limit.
	for pl: Array in [
			[Vector2(-6.45, -2.9), 1.25, 0], [Vector2(-5.1, -2.9), 0.95, 1], # hall, west of the middle
			[Vector2(6.45, 2.9), 1.25, 2], [Vector2(5.1, 2.9), 0.95, 0],
			[Vector2(-0.65, -9.3), 0.95, 1], [Vector2(0.7, -9.3), 1.25, 2],
			[Vector2(-0.65, 9.3), 1.25, 0], [Vector2(0.7, 9.3), 0.95, 1],
			[Vector2(22.7, -8.9), 1.25, 2], [Vector2(24.05, -8.9), 1.25, 0], [Vector2(22.7, -7.6), 0.95, 1], # dock
			[Vector2(16.4, 5.3), 1.25, 1], [Vector2(17.75, 5.3), 0.95, 2],
			[Vector2(13.6, -18.4), 1.25, 0], [Vector2(14.95, -18.4), 0.95, 2], # staging
			[Vector2(26.6, -26.2), 1.25, 1], [Vector2(26.6, -24.9), 0.95, 0],
			[Vector2(-25.9, -8.0), 0.95, 2], [Vector2(-17.0, 8.6), 1.25, 1]]: # packing bay
		_pallet_load(blocks, panels, pl[0], float(pl[1]), int(pl[2]))
	# Packing line: a roller conveyor between the packing tables and the outgoing pallets.
	blocks.append({"r": Vector4(-17.8, -3.2, 0.7, 7.6), "h": 0.62, "color": Color(0.24, 0.27, 0.3), "mat": "painted_metal", "plain": true})
	for ry in 37:
		panels.append([Vector3(-17.8, 0.635, -6.9 + 0.2056 * ry), Vector3(0.58, 0.03, 0.09), Color(0.62, 0.65, 0.68), "metal"])
	for rs: float in [-0.33, 0.33]:
		panels.append([Vector3(-17.8 + rs, 0.65, -3.2), Vector3(0.05, 0.08, 7.64), Color(0.85, 0.62, 0.12), "painted_metal"])
	_put(fixed, [
		[47, -17.8, 0.66, -6.3, 4.0], [1, -17.8, 0.66, -4.3, -7.0], [47, -17.8, 0.66, -1.4, 3.0], [archive, -17.8, 0.66, 0.1, 85.0],
		[1, -5.1, 1.1, -2.9, 14.0], [1, 5.1, 1.1, 2.9, -11.0], [50, -0.65, 1.1, -9.3, 20.0], [1, 0.7, 1.1, 9.3, 8.0],
		[1, 22.7, 1.1, -7.6, -16.0], [1, 17.75, 1.1, 5.3, 12.0], [1, 14.95, 1.1, -18.4, 9.0], [50, 26.6, 1.1, -24.9, 35.0],
		# Tool crib: a layout table in the middle of the floor, with a stool and the job on it
		[50, -26.2, 0.82, 15.5, 8.0], [13, -24.9, 0.82, 15.6, 0.0], [20, -25.5, 0.0, 16.55, 10.0], [135, -27.9, 0.0, 14.4, 20.0],
		# Security office: a small table for the shift log
		[14, -17.9, 0.0, 26.2, 10.0], [binders, -18.1, 0.75, 25.2, 80.0], [mug, -17.5, 0.75, 25.1, 30.0]
	])
	dressing.append_array([
		[1, Vector3(-17.8, 0.66, -5.3), 6.0], [47, Vector3(-17.8, 0.66, -2.5), -5.0], [1, Vector3(-17.8, 0.66, -0.5), 11.0]
	])
	blocks.append({"r": Vector4(-25.5, 15.5, 1.9, 0.9), "h": 0.82, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.9, 25.2, 1.3, 0.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	dressing = _vary_racks(dressing)
	# Staff corridor W: extinguisher and bin
	_put(fixed, [
		[54, -29.4, 0.0, 20.0, 90.0]
	])

	return {
		"name": "Warehouse Block",
		"desc": "Racked aisles, a packing bay, a loading dock, a staff block and a workshop under one roof.",
		"outside_name": "Warehouse floor",
		"half": 30.0, "seed": 20261208, "wall_h": 4.0,
		"floor_color": concrete, "wall_color": Color(0.84, 0.82, 0.75),
		"floor_mat": "concrete", "wall_mat": "concrete", "open_windows": true,
		"wainscot_color": Color(0.36, 0.45, 0.46), "trim_color": Color(0.17, 0.19, 0.2),
		"sky_top": Color(0.35, 0.55, 0.85), "sky_horizon": Color(0.75, 0.82, 0.9),
		"sun_rot": Vector3(-55, -35, 0), "sun_color": Color(1.0, 0.96, 0.88),
		"prop_spawn": Vector3(0, 1, 2), "hunter_spawn": Vector3(20, 1, -20),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (679 decoys, one big hall); the game adds 10 s per prop above 4.
		"hunt_time": 180.0,
		"spawn_pairs": [
			[Vector3(0, 1, 2), Vector3(21.5, 1, -21.5)],
			[Vector3(-21.5, 1, 14.5), Vector3(-21.5, 1, -25.5)],
			[Vector3(6.5, 1, -11.5), Vector3(-7.5, 1, 24.5)],
			[Vector3(-13.5, 1, -1.5), Vector3(20.5, 1, 18.5)],
		],
		"tints": [
			[Rect2(-30, 21.2, 9.5, 8.8), rec_floor, "wood_floor"], # rec room boards
			[Rect2(-30, -30, 20, 20), Color(0.48, 0.48, 0.47), "concrete"], # storage concrete
			[Rect2(10, -30, 20, 20), Color(0.5, 0.27, 0.24), 0.01, 0.02, "concrete"], # hunter staging
			[Rect2(-30, -10, 20, 20), Color(0.55, 0.54, 0.52), "concrete"], # packing bay
			[Rect2(10, -10, 20, 20), Color(0.6, 0.58, 0.54), "concrete"], # loading dock
			[Rect2(-10, -30, 20, 60), Color(0.62, 0.6, 0.56), "concrete"], # main hall
			[Rect2(10, 18.8, 20, 2.4), Color(0.56, 0.6, 0.62), "vinyl"], # staff corridor
			[Rect2(-30, 18.8, 20, 2.4), Color(0.56, 0.6, 0.62), "vinyl"], # staff corridor W
			[Rect2(18.8, 10, 2.4, 8.8), Color(0.56, 0.6, 0.62), "vinyl"],
			[Rect2(-21.2, 10, 2.4, 8.8), Color(0.56, 0.6, 0.62), "vinyl"],
			[Rect2(23, 21.2, 7, 8.8), Color(0.36, 0.38, 0.44), "carpet"], # shift office
			[Rect2(21.2, 14.4, 8.8, 4.4), Color(0.36, 0.38, 0.44), "carpet"], # meeting room
			[Rect2(-20.5, 21.2, 5.5, 8.8), Color(0.34, 0.36, 0.4), "carpet"], # security office
			[Rect2(10, 10, 5, 8.8), Color(0.6, 0.62, 0.6), "vinyl"], # locker room
			[Rect2(21.2, 10, 4.4, 4.4), Color(0.8, 0.82, 0.82), "vinyl"], # first aid
			[Rect2(25.6, 10, 4.4, 4.4), Color(0.55, 0.5, 0.42), "vinyl"], # drivers' room
			[Rect2(-30, 10, 8.8, 8.8), Color(0.5, 0.5, 0.48), "concrete"], # tool crib
			[Rect2(-15, 21.2, 5, 8.8), Color(0.5, 0.5, 0.48), "concrete"], # parts store
			[Rect2(-18.8, 10, 8.8, 8.8), Color(0.52, 0.54, 0.52), "vinyl"], # cleaner's and PPE stores
		],
		"checker": [[Rect2(10, 21.2, 13, 8.8), 1.0, break_tile, break_tile_b], [Rect2(15, 10, 3.8, 8.8), 0.6, Color(0.86, 0.88, 0.88), Color(0.62, 0.7, 0.74)]],
		"walls": walls,
		"solids": solids,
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
		"shelf_dressing": dressing,
		"night_lamps": [],
		"trees": [
			[Vector3(39.0, 0, -22.0), 8.0],
			[Vector3(43.0, 0, 25.0), 7.5],
			[Vector3(-42.0, 0, 24.0), 8.5],
			[Vector3(-37.0, 0, -23.0), 7.0],
			[Vector3(18.0, 0, 39.0), 9.0],
			[Vector3(-16.0, 0, -39.0), 8.0],
		],
		"room_names": [
			[Rect2(-30.0, -30.0, 20.0, 20.0), "Storage room", -1.0, 10.0],
			[Rect2(10.0, -10.0, 20.0, 20.0), "Loading dock", -1.0, 10.0],
			[Rect2(-30.0, -10.0, 20.0, 20.0), "Packing bay", -1.0, 10.0],
			[Rect2(10.0, -30.0, 20.0, 20.0), "Hunter staging", -1.0, 10.0],
			[Rect2(10.0, 21.2, 7.5, 8.8), "Break room", -1.0, 10.0],
			[Rect2(17.5, 21.2, 5.5, 8.8), "Kitchenette", -1.0, 10.0],
			[Rect2(23.0, 21.2, 7.0, 8.8), "Shift office", -1.0, 10.0],
			[Rect2(10.0, 10.0, 5.0, 8.8), "Locker room", -1.0, 10.0],
			[Rect2(15.0, 10.0, 3.8, 4.4), "Men's toilets", -1.0, 10.0],
			[Rect2(15.0, 14.4, 3.8, 4.4), "Women's toilets", -1.0, 10.0],
			[Rect2(21.2, 10.0, 4.4, 4.4), "First aid room", -1.0, 10.0],
			[Rect2(25.6, 10.0, 4.4, 4.4), "Drivers' room", -1.0, 10.0],
			[Rect2(21.2, 14.4, 8.8, 4.4), "Meeting room", -1.0, 10.0],
			[Rect2(10.0, 18.8, 20.0, 2.4), "Staff corridor", -1.0, 10.0],
			[Rect2(-30.0, 21.2, 9.5, 8.8), "Rec room", -1.0, 10.0],
			[Rect2(-20.5, 21.2, 5.5, 8.8), "Security office", -1.0, 10.0],
			[Rect2(-15.0, 21.2, 5.0, 8.8), "Parts store", -1.0, 10.0],
			[Rect2(-30.0, 10.0, 8.8, 8.8), "Tool crib", -1.0, 10.0],
			[Rect2(-18.8, 10.0, 8.8, 4.4), "Cleaner's store", -1.0, 10.0],
			[Rect2(-18.8, 14.4, 8.8, 4.4), "PPE store", -1.0, 10.0],
			[Rect2(-30.0, 18.8, 20.0, 2.4), "Rec corridor", -1.0, 10.0],
			[Rect2(18.8, 10, 2.4, 8.8), "Staff corridor", -1.0, 10.0],
			[Rect2(-21.2, 10, 2.4, 8.8), "Rec corridor", -1.0, 10.0],
			[Rect2(-10, -30, 20, 60), "Main hall", -1.0, 10.0],
		],
		"lights": [
			[Vector3(16.0, 2.1, 28.6), Color(1.0, 0.55, 0.3), 3.5], # vending glow
			[Vector3(-27.6, 2.3, 28.6), Color(0.7, 0.35, 1.0), 4.5], # arcade glow
			[Vector3(-11.3, 2.3, -18.5), Color(1.0, 0.7, 0.35), 5.0],
			[Vector3(28.5, 2.2, -6), Color(0.5, 0.75, 1.0), 5.0],
			[Vector3(11.5, 2.2, -28), Color(1.0, 0.4, 0.25), 4.5],
			[Vector3(-28.8, 2.2, 7), Color(1.0, 0.85, 0.65), 4.5],
			[Vector3(27.4, 3.0, 3.0), Color(1.0, 0.7, 0.35), 4.0], # dock light
			[Vector3(20.25, 2.5, 28.6), Color(1.0, 0.82, 0.58), 4.0], # kitchen warm corner
		],
		"ceiling_lights": [
			[Vector3(13.75, 3.98, 25.6), warm, 8.0, 2.8], # Break room
			[Vector3(20.25, 3.98, 25.6), warm, 8.0, 2.8], # Kitchenette
			[Vector3(26.5, 3.98, 25.6), warm, 8.0, 2.8], # Shift office
			[Vector3(12.5, 3.98, 14.4), warm, 8.0, 2.8], # Locker room
			[Vector3(16.9, 3.98, 12.2), cool, 5.0, 2.4], # Men's toilets
			[Vector3(16.9, 3.98, 15.4), cool, 5.0, 2.4], # Women's toilets
			[Vector3(23.4, 3.98, 12.2), cool, 5.0, 2.4], # First aid room
			[Vector3(27.8, 3.98, 12.2), warm, 5.0, 2.4], # Drivers' room
			[Vector3(25.6, 3.98, 16.6), warm, 8.0, 2.4], # Meeting room
			[Vector3(15.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(25.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(-25.25, 3.98, 25.6), warm, 8.0, 2.8], # Rec room
			[Vector3(-17.75, 3.98, 25.6), cool, 8.0, 2.8], # Security office
			[Vector3(-12.5, 3.98, 25.6), cool, 8.0, 2.8], # Parts store
			[Vector3(-25.6, 3.98, 14.4), cool, 8.0, 2.8], # Tool crib
			[Vector3(-14.4, 3.98, 12.2), cool, 8.0, 2.4], # Cleaner's store
			[Vector3(-14.4, 3.98, 16.6), cool, 8.0, 2.4], # PPE store
			[Vector3(-25.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(-15.0, 3.98, 20.0), warm, 6.0, 2.2],
			[Vector3(-22.0, 3.98, -14.0), cool, 12.0, 3.0],
			[Vector3(22.0, 3.98, -14.0), Color(1.0, 0.74, 0.5), 12.0, 3.0],
			[Vector3(14.0, 3.98, 0.0), cool, 12.0, 3.0],
			[Vector3(-14.0, 3.98, 0.0), warm, 12.0, 3.0],
			[Vector3(0.0, 3.98, 0.0), warm, 14.0, 3.2],
			[Vector3(0.0, 3.98, 12.9), warm, 10.0, 3.0],
			[Vector3(0.0, 3.98, -12.9), warm, 10.0, 3.0],
		],
	}


# ---------------------------------------------------------------- map 1: Office

static func _def_office() -> Dictionary:
	var desk := Color(0.76, 0.69, 0.56)
	var cream := Color(0.87, 0.85, 0.79)
	var wood := Color(0.52, 0.38, 0.25)
	var partition_a := Color(0.5, 0.56, 0.65)
	var partition_b := Color(0.58, 0.61, 0.66)
	var accent_navy := Color(0.18, 0.25, 0.35)
	var accent_green := Color(0.27, 0.38, 0.32)
	var accent_teal := Color(0.23, 0.44, 0.45)
	var charcoal := Color(0.17, 0.19, 0.22)
	var wall := Color(0.9, 0.89, 0.86)
	var trim := Color(0.36, 0.3, 0.24)
	var walls: Array = []
	var solids: Array = [
		[Vector3(0, 4.1, 0), Vector3(48, 0.2, 48), Color(0.93, 0.94, 0.95), "plaster"],
	]
	var blocks: Array = []
	var fixed: Array = []
	var platforms: Array = []
	var panels: Array = []
	var set_dress: Array = []
	var bench := PropLibrary.id_of("Bench")
	var arcade := PropLibrary.id_of("Arcade Cabinet")
	var coffee_table := PropLibrary.id_of("Coffee Table")
	var archive := PropLibrary.id_of("Archive Box")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var book_bag := PropLibrary.id_of("Book Bag")
	var armchair := PropLibrary.id_of("Armchair")
	var kitchen_sink := PropLibrary.id_of("Kitchen Sink")
	var flower_pot := PropLibrary.id_of("Potted Flower")
	var mop := PropLibrary.id_of("Mop Bucket")
	var ladder := PropLibrary.id_of("Step Ladder")
	var desk_fan := PropLibrary.id_of("Desk Fan")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var shredder := PropLibrary.id_of("Shredder")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var vacuum := PropLibrary.id_of("Vacuum")
	var scooter := PropLibrary.id_of("Scooter")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var tool_cart := PropLibrary.id_of("Tool Cart")
	var skateboard := PropLibrary.id_of("Skateboard")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var bicycle := PropLibrary.id_of("Bicycle")
	var umbrella := PropLibrary.id_of("Umbrella Stand")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var mug := PropLibrary.id_of("Mug")
	var book_pile := PropLibrary.id_of("Book Pile")
	var cushion := PropLibrary.id_of("Cushion")
	var shoes := PropLibrary.id_of("Shoe Pair")
	var towels := PropLibrary.id_of("Towel Stack")
	var kettle := PropLibrary.id_of("Kettle")
	var fruit_bowl := PropLibrary.id_of("Fruit Bowl")
	# --- floor plan (map prop rework, docs/MAP_PROP_REFERENCE.md): lobby and six offices on the
	# north side, a 2 m corridor, store/copy/training/mail/break rooms and toilets down the west
	# side, meeting/print/records rooms, phone booths, IT and the server room down the east side,
	# three double cubicle rows in the middle and lounge/games/library/locker/bike/wellness/first
	# aid rooms along the south. 0.2 m partitions to the ceiling, 1.4 m doors.
	_wall_openings(walls, solids, "x", -16.0, -24.0, 24.0, 0.2, 0.0, 4.0, [[-9.0, 1.4, 0.0, 2.3], [0.0, 4.0, 0.0, 2.8], [9.0, 1.4, 0.0, 2.3], [16.5, 1.4, 0.0, 2.3]], wall, "plaster") # S1
	_wall_openings(walls, solids, "x", -18.0, -24.0, -6.0, 0.2, 0.0, 4.0, [[-21.0, 1.4, 0.0, 2.3], [-15.0, 1.4, 0.0, 2.3], [-9.0, 1.4, 0.0, 2.3]], wall, "plaster") # S2
	_wall_openings(walls, solids, "x", -18.0, 6.0, 24.0, 0.2, 0.0, 4.0, [[9.0, 1.4, 0.0, 2.3], [15.0, 1.4, 0.0, 2.3], [21.0, 1.4, 0.0, 2.3]], wall, "plaster") # S3
	_wall_openings(walls, solids, "z", -18.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S4
	_wall_openings(walls, solids, "z", -12.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S5
	_wall_openings(walls, solids, "z", -6.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S6
	_wall_openings(walls, solids, "z", 6.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S7
	_wall_openings(walls, solids, "z", 12.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S8
	_wall_openings(walls, solids, "z", 18.0, -24.0, -18.0, 0.2, 0.0, 4.0, [], wall, "plaster") # S9
	_wall_openings(walls, solids, "z", -14.0, -16.0, 24.0, 0.2, 0.0, 4.0, [[-13.0, 1.4, 0.0, 2.3], [-7.0, 1.4, 0.0, 2.3], [-2.5, 1.4, 0.0, 2.3], [0.5, 1.4, 0.0, 2.3], [5.0, 1.4, 0.0, 2.3], [12.0, 1.4, 0.0, 2.3], [18.0, 1.4, 0.0, 2.3], [22.0, 1.4, 0.0, 2.3]], wall, "plaster") # W1
	_wall_openings(walls, solids, "x", -10.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W2
	_wall_openings(walls, solids, "x", -4.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W3
	_wall_openings(walls, solids, "x", 2.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W4
	_wall_openings(walls, solids, "x", 8.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W5
	_wall_openings(walls, solids, "x", 16.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W6
	_wall_openings(walls, solids, "x", 20.0, -24.0, -14.0, 0.2, 0.0, 4.0, [], wall, "plaster") # W7
	_wall_openings(walls, solids, "z", -19.0, -16.0, -4.0, 0.2, 0.0, 4.0, [[-13.0, 1.4, 0.0, 2.3], [-7.0, 1.4, 0.0, 2.3]], wall, "plaster") # W8
	_wall_openings(walls, solids, "z", -19.0, 2.0, 8.0, 0.2, 0.0, 4.0, [[5.0, 1.4, 0.0, 2.3]], wall, "plaster") # W9
	_wall_openings(walls, solids, "z", 14.0, -16.0, 24.0, 0.2, 0.0, 4.0, [[-13.6, 2.0, 2.65, 3.65], [-10.4, 2.0, 2.65, 3.65], [-12.0, 1.4, 0.0, 2.3], [-5.0, 1.4, 0.0, 2.3], [0.5, 1.4, 0.0, 2.3], [4.25, 1.4, 0.0, 2.3], [6.75, 1.4, 0.0, 2.3], [11.0, 1.4, 0.0, 2.3]], wall, "plaster") # E1
	_wall_openings(walls, solids, "x", -8.0, 14.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E2
	_wall_openings(walls, solids, "x", -2.0, 14.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E3
	_wall_openings(walls, solids, "x", 3.0, 14.0, 19.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E4
	_wall_openings(walls, solids, "x", 5.5, 14.0, 19.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E5
	_wall_openings(walls, solids, "x", 8.0, 14.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # E6
	_wall_openings(walls, solids, "x", 14.0, 14.0, 24.0, 0.2, 0.0, 4.0, [[17.0, 1.4, 0.0, 2.3]], wall, "plaster") # E7
	_wall_openings(walls, solids, "z", 19.0, -2.0, 8.0, 0.2, 0.0, 4.0, [[0.5, 1.4, 0.0, 2.3]], wall, "plaster") # E8
	_wall_openings(walls, solids, "x", 10.0, -14.0, 14.0, 0.2, 0.0, 4.0, [[-11.0, 1.4, 0.0, 2.3], [-5.0, 1.4, 0.0, 2.3], [2.0, 1.4, 0.0, 2.3], [10.0, 1.4, 0.0, 2.3]], wall, "plaster") # N1
	_wall_openings(walls, solids, "z", -2.0, 10.0, 17.0, 0.2, 0.0, 4.0, [[13.5, 1.4, 0.0, 2.3]], wall, "plaster") # N2
	_wall_openings(walls, solids, "z", 6.0, 10.0, 17.0, 0.2, 0.0, 4.0, [[13.5, 1.4, 0.0, 2.3]], wall, "plaster") # N3
	_wall_openings(walls, solids, "x", 17.0, -14.0, 14.0, 0.2, 0.0, 4.0, [[-10.0, 1.4, 0.0, 2.3], [-4.0, 1.4, 0.0, 2.3], [5.0, 1.4, 0.0, 2.3], [11.0, 1.4, 0.0, 2.3]], wall, "plaster") # N4
	_wall_openings(walls, solids, "z", -6.0, 17.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # N5
	_wall_openings(walls, solids, "z", 2.0, 17.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # N6
	_wall_openings(walls, solids, "z", 8.0, 17.0, 24.0, 0.2, 0.0, 4.0, [], wall, "plaster") # N7
	for sz: Array in [[-14.6, -12.7], [-11.3, -9.4]]: # the walls under the meeting room's inner windows
		for side: float in [-1.0, 1.0]:
			_wall_sill_trim(panels, "z", 14.0, sz[0], sz[1], 2.65, 0.2, side, Color(0.55, 0.6, 0.64), Color(0.17, 0.19, 0.2))
	for dt: Array in [
			["x", -16.0, -9.0, 0.0], ["x", -16.0, 9.0, 0.0], ["x", -16.0, 16.5, 0.0], ["x", -18.0, -21.0, 0.0],
			["x", -18.0, -15.0, 0.0], ["x", -18.0, -9.0, 0.0], ["x", -18.0, 9.0, 0.0], ["x", -18.0, 15.0, 0.0],
			["x", -18.0, 21.0, 0.0], ["z", -14.0, -13.0, 0.0], ["z", -14.0, -7.0, 0.0], ["z", -14.0, -2.5, 0.0],
			["z", -14.0, 0.5, 0.0], ["z", -14.0, 5.0, 0.0], ["z", -14.0, 12.0, 0.0], ["z", -14.0, 18.0, 0.0],
			["z", -14.0, 22.0, 0.0], ["z", -19.0, -13.0, 0.0], ["z", -19.0, -7.0, 0.0], ["z", -19.0, 5.0, 0.0],
			["z", 14.0, -12.0, 0.0], ["z", 14.0, -5.0, 0.0], ["z", 14.0, 0.5, 0.0], ["z", 14.0, 4.25, 0.0],
			["z", 14.0, 6.75, 0.0], ["z", 14.0, 11.0, 0.0], ["x", 14.0, 17.0, 0.0], ["z", 19.0, 0.5, 0.0],
			["x", 10.0, -11.0, 0.0], ["x", 10.0, -5.0, 0.0], ["x", 10.0, 2.0, 0.0], ["x", 10.0, 10.0, 0.0],
			["z", -2.0, 13.5, 0.0], ["z", 6.0, 13.5, 0.0], ["x", 17.0, -10.0, 0.0], ["x", 17.0, -4.0, 0.0],
			["x", 17.0, 5.0, 0.0], ["x", 17.0, 11.0, 0.0]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)

	# --- built-in furniture: cubicle partitions and desks, counters, shelving, stall walls
	blocks.append({"r": Vector4(-6.8, -11.4, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-10.77, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.77, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(6.8, -11.4, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -12.225, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -10.575, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.83, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(2.83, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -11.81, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -10.99, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-6.8, -4.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-10.77, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.77, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(6.8, -4.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -5.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, -3.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.83, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(2.83, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -5.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, -4.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-6.8, 1.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-11.6, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-9.2, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-6.8, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-4.4, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(-10.77, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.77, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.37, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-5.97, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-3.57, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(6.8, 1.8, 9.6, 0.1), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.0, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(4.4, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(6.8, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(9.2, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, 0.975, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(11.6, 2.625, 0.1, 1.55), "h": 1.4, "color": partition_a, "mat": "fabric"})
	blocks.append({"r": Vector4(2.83, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(2.83, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(5.23, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.63, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, 1.39, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(10.03, 2.21, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(4.65, -20.6, 0.7, 3.2), "h": 1.05, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-4.4, -20.0, 0.7, 1.2), "h": 0.45, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-21.5, -22.0, 2.2, 0.8), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-15.0, -21.3, 2.0, 1.2), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-10.2, -23.4, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-7.8, -23.4, 1.5, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(8.8, -21.85, 2.4, 0.9), "h": 0.75, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(14.7, -22.0, 2.2, 0.8), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(21.025, -23.4, 5.45, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-15.65, -4.925, 1.5, 1.55), "h": 0.9, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-21.4, -1.75, 0.7, 3.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-19.0, -1.75, 0.7, 3.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-16.7, -1.75, 0.7, 3.8), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.15, 7.6, 3.5, 0.6), "h": 0.9, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-16.6, 5.95, 1.4, 0.8), "h": 0.9, "color": wood, "mat": "wood", "table": true}) # mail room sorting table
	blocks.append({"r": Vector4(-23.45, 11.15, 0.6, 6.1), "h": 0.92, "color": cream, "mat": "wood"})
	blocks.append({"r": Vector4(-20.0, 10.6, 1.2, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-17.2, 13.6, 1.2, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(-22.3, 19.15, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
	blocks.append({"r": Vector4(-20.9, 19.15, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
	blocks.append({"r": Vector4(-19.5, 19.15, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
	blocks.append({"r": Vector4(-22.3, 23.0, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
	blocks.append({"r": Vector4(-20.9, 23.0, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
	blocks.append({"r": Vector4(-19.5, 23.0, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
	blocks.append({"r": Vector4(19.1, -12.0, 5.0, 1.4), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(19.5, -5.0, 3.0, 1.2), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(17.125, 3.37, 0.55, 0.5), "h": 0.55, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(17.125, 5.87, 0.55, 0.5), "h": 0.55, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(20.075, 8.45, 7.35, 0.7), "h": 0.75, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-10.6, 13.6, 0.6, 1.1), "h": 0.45, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(-6.0, 13.6, 0.6, 1.1), "h": 0.45, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(4.0, 10.35, 2.0, 0.5), "h": 0.5, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(8.425, 19.7, 0.75, 2.0), "h": 0.62, "color": wood, "mat": "wood", "table": true})

	# Open shelving in the stores (1.21.0: these were solid blocks). Things stand on the boards with
	# gaps between them; about half are real decoys, the rest look-alikes.
	var water_jug := PropLibrary.id_of("Paint Bucket")
	for su: Array in [
			[Vector4(-16.5, -15.625, 4.8, 0.55), 2, [archive, archive, water_pack, -1, archive, loo_roll, archive, -1]], # storage
			[Vector4(-18.625, -14.575, 0.55, 1.55), 2, [archive, -1, loo_roll, archive, archive]],
			[Vector4(-18.625, -11.15, 0.55, 2.1), 3, [archive, water_pack, -1, archive, archive, water_pack, loo_roll]],
			[Vector4(-21.425, -15.625, 4.65, 0.55), 2, [archive, archive, binders, archive, -1, archive, archive]], # archive
			[Vector4(-21.8, -13.025, 2.4, 0.55), 2, [archive, -1, archive, binders, archive]],
			[Vector4(-21.425, -9.625, 4.65, 0.55), 3, [binders, book_pile, archive, pencil_cup, -1, binders, towels, book_pile]], # stationery
			[Vector4(-23.475, -6.725, 0.55, 5.25), 2, [loo_roll, water_pack, archive, -1, binders, loo_roll, water_jug]],
			[Vector4(-21.875, 7.625, 3.75, 0.55), 2, [detergent, loo_roll, -1, towels, detergent, water_jug, loo_roll]], # cleaner
			[Vector4(23.475, 3.0, 0.55, 9.8), 2, [archive, archive, binders, archive, -1, archive, book_pile]], # records
			[Vector4(21.175, 3.0, 0.55, 7.0), 2, [archive, -1, archive, archive, binders, -1, archive]]]:
		_stock_shelf(fixed, set_dress, su[0], _shelf_unit(solids, su[0], 1.8, 4, METAL_SHELF, "metal"), su[1], su[2])

	# --- hand-placed rooms: anchors against the walls, companions beside them, clutter on every
	# desk and shelf; door lanes kept 1.3 m clear, 1.2 m+ lanes everywhere.
	# Cubicle farm: three double rows of 2.4 m cubicles either side of a 4 m spine
	_put(fixed, [
		[14, -10.7, 0.0, -12.67, -10.4], [18, -10.8, 0.75, -11.68, 183.8], [binders, -11.35, 0.75, -11.75, 35.0], [flower_pot, -9.63, 0.0, -11.82, 5.4],
		[14, -10.72, 0.0, -10.03, 203.7], [18, -10.8, 0.75, -11.12, -0.1], [desk_fan, -11.35, 0.75, -11.05, 27.2], [archive, -9.63, 0.0, -10.98, 4.8],
		[14, -8.37, 0.0, -12.75, -28.9], [18, -8.4, 0.75, -11.68, 182.2], [160, -8.95, 0.75, -11.75, -28.0], [book_bag, -7.23, 0.0, -11.82, -5.2],
		[14, -8.27, 0.0, -10.02, 200.7], [18, -8.4, 0.75, -11.12, -4.3], [pencil_cup, -8.95, 0.75, -11.05, -23.1], [mug, -7.85, 0.75, -11.0, 24.3],
		[6, -7.23, 0.0, -10.98, 3.6], [14, -6.03, 0.0, -12.79, -24.7], [18, -6.0, 0.75, -11.68, 181.4], [book_pile, -6.55, 0.75, -11.75, 5.9],
		[mug, -5.45, 0.75, -11.8, -1.6], [14, -5.95, 0.0, -9.99, 170.0], [18, -6.0, 0.75, -11.12, -1.1], [desk_fan, -6.55, 0.75, -11.05, -30.5],
		[17, -4.83, 0.0, -10.98, 0.0], [14, -3.68, 0.0, -12.85, 19.0], [18, -3.6, 0.75, -11.68, 179.4], [53, -4.15, 0.75, -11.75, 30.1],
		[mug, -3.05, 0.75, -11.8, -11.0], [6, -2.43, 0.0, -11.82, -1.6], [14, -3.59, 0.0, -9.98, 196.3], [18, -3.6, 0.75, -11.12, 0.0],
		[desk_fan, -4.15, 0.75, -11.05, 20.4], [flower_pot, -2.43, 0.0, -10.98, -3.8], [14, 2.97, 0.0, -12.71, -9.2], [18, 2.8, 0.75, -11.68, 177.4],
		[pencil_cup, 2.25, 0.75, -11.75, 26.9], [145, 3.35, 0.75, -11.8, 11.8], [archive, 3.97, 0.0, -11.82, -3.0],
		[14, 2.85, 0.0, -10.03, 197.6], [18, 2.8, 0.75, -11.12, 5.9], [mug, 2.25, 0.75, -11.05, -39.3], [145, 3.35, 0.75, -11.0, -12.2],
		[47, 5.3, 0.0, -12.65, -5.2], [47, 5.3, 0.6, -12.65, 16.8], [47, 6.2, 0.0, -12.7, -3.6], [archive, 5.0, 0.75, -11.8, 167.2],
		[14, 5.27, 0.0, -10.0, 171.9], [18, 5.2, 0.75, -11.12, 1.9], [mug, 4.65, 0.75, -11.05, 1.8], [pencil_cup, 5.75, 0.75, -11.0, 35.3],
		[archive, 6.37, 0.0, -10.98, -7.2], [14, 7.72, 0.0, -12.75, -25.0], [18, 7.6, 0.75, -11.68, 180.6], [mug, 7.05, 0.75, -11.75, -25.7],
		[pencil_cup, 8.15, 0.75, -11.8, -27.3], [17, 8.77, 0.0, -11.82, 180.0], [14, 7.72, 0.0, -9.93, 200.4], [18, 7.6, 0.75, -11.12, 2.8],
		[pencil_cup, 7.05, 0.75, -11.05, -32.5], [binders, 8.15, 0.75, -11.0, -25.5], [6, 8.77, 0.0, -10.98, -4.8], [14, 10.02, 0.0, -12.88, 18.8],
		[18, 10.0, 0.75, -11.68, 184.2], [160, 9.45, 0.75, -11.75, 36.1], [14, 9.93, 0.0, -10.07, 201.2], [18, 10.0, 0.75, -11.12, -4.1],
		[74, 9.45, 0.75, -11.05, -27.3], [pencil_cup, 10.55, 0.75, -11.0, 36.6], [archive, 11.17, 0.0, -10.98, -0.3], [14, -10.72, 0.0, -6.16, 4.3],
		[18, -10.8, 0.75, -5.08, 174.6], [desk_fan, -11.35, 0.75, -5.15, 17.5], [binders, -10.25, 0.75, -5.2, -11.2], [book_bag, -9.63, 0.0, -5.22, -5.2],
		[14, -10.74, 0.0, -3.44, 183.3], [18, -10.8, 0.75, -4.52, 1.8], [pencil_cup, -11.35, 0.75, -4.45, 13.1], [6, -9.63, 0.0, -4.38, 1.6],
		[14, -8.39, 0.0, -6.17, 4.8], [18, -8.4, 0.75, -5.08, 185.6], [book_pile, -8.95, 0.75, -5.15, 16.1], [archive, -7.23, 0.0, -5.22, -1.3],
		[14, -7.8, 0.0, -2.25, 320.0], [18, -8.4, 0.75, -4.52, -2.4], [pencil_cup, -8.95, 0.75, -4.45, 30.9],
		[binders, -7.85, 0.75, -4.4, -2.8], [14, -5.9, 0.0, -6.24, 10.7], [18, -6.0, 0.75, -5.08, 179.9], [binders, -6.55, 0.75, -5.15, -38.4],
		[book_pile, -5.45, 0.75, -5.2, 37.2], [6, -4.83, 0.0, -5.22, 2.5], [14, -5.92, 0.0, -3.52, 163.8], [18, -6.0, 0.75, -4.52, -4.2],
		[binders, -6.55, 0.75, -4.45, 39.4], [160, -5.45, 0.75, -4.4, -38.7], [flower_pot, -4.83, 0.0, -4.38, -0.8], [14, -3.57, 0.0, -6.27, -4.6],
		[18, -3.6, 0.75, -5.08, 175.8], [29, -4.15, 0.75, -5.15, -21.7], [archive, -2.43, 0.0, -5.22, 0.7],
		[14, -3.49, 0.0, -3.41, 158.9], [18, -3.6, 0.75, -4.52, -5.7], [desk_fan, -4.15, 0.75, -4.45, -18.5], [book_bag, -2.43, 0.0, -4.38, -3.4],
		[14, 2.86, 0.0, -6.25, 0.7], [18, 2.8, 0.75, -5.08, 184.0], [pencil_cup, 2.25, 0.75, -5.15, 28.8], [binders, 3.35, 0.75, -5.2, 24.5],
		[14, 2.94, 0.0, -3.39, 175.8], [18, 2.8, 0.75, -4.52, 4.4], [160, 2.25, 0.75, -4.45, 29.7], [binders, 3.35, 0.75, -4.4, -24.7],
		[archive, 3.97, 0.0, -4.38, 3.9], [14, 5.35, 0.0, -6.21, 9.8], [18, 5.2, 0.75, -5.08, 184.3], [book_pile, 4.65, 0.75, -5.15, -20.1],
		[binders, 5.75, 0.75, -5.2, 19.1], [17, 6.37, 0.0, -5.22, 180.0], [14, 5.2, 0.0, -3.51, 200.9], [18, 5.2, 0.75, -4.52, -5.4],
		[desk_fan, 4.65, 0.75, -4.45, 0.4], [6, 6.37, 0.0, -4.38, -6.3], [14, 7.57, 0.0, -6.06, 6.2], [18, 7.28, 0.75, -5.08, 174.0],
		[pencil_cup, 7.62, 0.75, -5.4, -4.5], [18, 7.95, 0.75, -5.08, 188.0], [flower_pot, 8.77, 0.0, -5.22, 7.1], [14, 7.54, 0.0, -3.42, 210.0],
		[18, 7.6, 0.75, -4.52, 2.7], [desk_fan, 7.05, 0.75, -4.45, 32.2], [14, 10.12, 0.0, -6.25, 11.1], [18, 10.0, 0.75, -5.08, 184.2],
		[book_pile, 9.45, 0.75, -5.15, -2.6], [book_bag, 11.17, 0.0, -5.22, -4.7], [14, 10.01, 0.0, -3.44, 205.8], [18, 10.0, 0.75, -4.52, -3.3],
		[mug, 9.45, 0.75, -4.45, -19.6], [6, 11.17, 0.0, -4.38, -0.8], [14, -10.88, 0.0, 0.33, 3.9], [18, -10.8, 0.75, 1.52, 174.1],
		[binders, -11.35, 0.75, 1.45, -29.7], [146, -10.25, 0.75, 1.4, 21.1], [archive, -9.63, 0.0, 1.38, -0.1],
		[14, -10.83, 0.0, 3.23, 199.9], [18, -10.8, 0.75, 2.08, -4.5], [book_pile, -11.35, 0.75, 2.15, -17.5], [17, -9.63, 0.0, 2.22, 0.0],
		[14, -8.4, 0.0, 0.39, 0.5], [18, -8.4, 0.75, 1.52, 182.9], [mug, -8.95, 0.75, 1.45, -25.7], [desk_fan, -7.85, 0.75, 1.4, 15.5],
		[14, -8.44, 0.0, 3.17, 165.5], [18, -8.4, 0.75, 2.08, 0.2], [mug, -8.95, 0.75, 2.15, -16.5], [pencil_cup, -7.85, 0.75, 2.2, -22.0],
		[flower_pot, -7.23, 0.0, 2.22, 0.0], [14, -5.96, 0.0, 0.37, 4.9], [18, -6.0, 0.75, 1.52, 184.3], [book_pile, -6.55, 0.75, 1.45, -35.1],
		[pencil_cup, -5.45, 0.75, 1.4, 6.5], [archive, -4.83, 0.0, 1.38, 6.6], [14, -5.97, 0.0, 3.25, 175.1],
		[18, -6.0, 0.75, 2.08, 3.9], [book_pile, -6.55, 0.75, 2.15, -1.7], [bottle, -5.45, 0.75, 2.2, -19.4], [book_bag, -4.83, 0.0, 2.22, 0.5],
		[14, -3.43, 0.0, 0.45, -27.5], [18, -3.6, 0.75, 1.52, 178.8], [binders, -4.15, 0.75, 1.45, 20.0], [6, -2.43, 0.0, 1.38, 3.7],
		[14, -3.66, 0.0, 3.11, 207.6], [18, -3.6, 0.75, 2.08, -1.4], [book_pile, -4.15, 0.75, 2.15, -6.4], [145, -3.05, 0.75, 2.2, -22.2],
		[14, 2.9, 0.0, 0.43, -16.6], [18, 2.8, 0.75, 1.52, 178.8], [mug, 2.25, 0.75, 1.45, -21.6], [binders, 3.35, 0.75, 1.4, 1.3],
		[17, 3.97, 0.0, 1.38, 180.0], [14, 2.8, 0.0, 2.85, 180.0],
		[6, 3.97, 0.0, 2.22, -7.7], [14, 5.17, 0.0, 0.48, 6.6], [18, 5.2, 0.75, 1.52, 183.4],
		[145, 4.65, 0.75, 1.45, -18.7], [book_pile, 5.75, 0.75, 1.4, -22.4], [flower_pot, 6.37, 0.0, 1.38, -2.1], [14, 5.36, 0.0, 3.27, 184.5],
		[18, 5.2, 0.75, 2.08, -2.8], [binders, 4.65, 0.75, 2.15, 26.6], [mug, 5.75, 0.75, 2.2, -25.6], [archive, 6.37, 0.0, 2.22, 4.4],
		[14, 7.53, 0.0, 0.53, 0.2], [18, 7.6, 0.75, 1.52, 185.9], [bottle, 7.05, 0.75, 1.45, 19.3], [book_pile, 8.15, 0.75, 1.4, -38.5],
		[14, 7.73, 0.0, 3.28, 160.9], [18, 7.6, 0.75, 2.08, -0.4], [binders, 7.05, 0.75, 2.15, 12.1], [mug, 8.15, 0.75, 2.2, 20.4],
		[6, 8.77, 0.0, 2.22, 6.0], [14, 9.91, 0.0, 0.31, -27.7], [18, 10.0, 0.75, 1.52, 177.8], [desk_fan, 9.45, 0.75, 1.45, 23.2],
		[146, 10.55, 0.75, 1.4, -14.0], [archive, 11.17, 0.0, 1.38, 3.0], [14, 10.18, 0.0, 3.13, 155.0],
		[18, 10.0, 0.75, 2.08, 3.4], [book_pile, 9.45, 0.75, 2.15, 37.1], [mug, 10.55, 0.75, 2.2, 2.9], [17, 11.17, 0.0, 2.22, 0.0],
		[7, -1.73, 0.0, -11.4, 90.0], [16, -1.73, 0.9, -11.15, 90.0], [archive, -1.73, 0.9, -11.72, 89.2], [recycle, 1.65, 0.0, -11.73, -4.7],
		[recycle, 1.65, 0.0, -11.07, -0.1], [15, -11.92, 0.0, -11.4, 0.0], [15, 11.92, 0.0, -11.4, 0.0], [8, -1.75, 0.0, -5.1, 0.0],
		[15, -1.68, 0.0, -4.4, 0.0], [7, 1.73, 0.0, -4.8, 270.0], [16, 1.73, 0.9, -5.05, 270.0], [binders, 1.73, 0.9, -4.45, 270.0],
		[15, -11.92, 0.0, -4.8, 0.0], [15, 11.92, 0.0, -4.8, 0.0], [recycle, -1.65, 0.0, 1.47, -7.1], [recycle, -1.65, 0.0, 2.13, -9.5],
		[8, 1.75, 0.0, 1.5, 0.0], [15, 1.68, 0.0, 2.2, 0.0], [15, -11.92, 0.0, 1.8, 0.0], [15, 11.92, 0.0, 1.8, 0.0],
		[10, -8.0, 0.0, 9.42, 180.0], [6, -9.4, 0.0, 9.56, -1.9], [15, -6.7, 0.0, 9.57, 180.0], [10, 6.0, 0.0, 9.42, 180.0],
		[6, 4.6, 0.0, 9.54, -7.1], [15, 7.3, 0.0, 9.57, 180.0]
	])
	# South strip of the farm (1.21.0): a print island, a project table and planting
	blocks.append({"r": Vector4(-7.0, 6.3, 2.6, 0.7), "h": 0.9, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(7.0, 6.3, 2.6, 1.1), "h": 0.75, "color": desk, "mat": "wood", "table": true})
	_put(fixed, [
		[16, -7.85, 0.9, 6.3, 180.0], [16, -6.15, 0.9, 6.3, 180.0], [binders, -7.1, 0.9, 6.25, 10.0], [binders, -6.85, 0.9, 6.3, -6.0],
		[57, -9.0, 0.0, 6.3, 270.0], [recycle, -5.3, 0.0, 6.3, 4.0], [archive, -4.75, 0.0, 6.4, 92.0],
		[14, 6.4, 0.0, 5.3, 8.0], [14, 7.7, 0.0, 5.25, -14.0], [14, 6.3, 0.0, 7.3, 172.0], [14, 7.6, 0.0, 7.35, 190.0],
		[book_pile, 6.4, 0.75, 6.4, 20.0], [binders, 7.3, 0.75, 6.2, 60.0], [mug, 7.75, 0.75, 6.45, 10.0], [mug, 6.0, 0.75, 6.1, 70.0],
		[58, 9.3, 0.0, 6.3, 270.0],
		[62, -12.6, 0.0, 7.6, 90.0], [15, -12.6, 0.0, 6.5, 0.0], [62, 12.6, 0.0, 8.2, 90.0], [15, 12.6, 0.0, 9.35, 0.0]
	])
	# Reception: reception desk on the east side, waiting group opposite, coats by the windows
	_put(fixed, [
		[18, 4.65, 1.05, -20.9, 90.0], [18, 4.65, 1.05, -19.7, 90.0], [pencil_cup, 4.65, 1.05, -21.9, 0.0], [binders, 4.7, 1.05, -19.35, 90.0],
		[mug, 4.75, 1.05, -20.3, 120.0], [mug, 4.6, 1.05, -21.55, 40.0], [mug, 4.8, 1.05, -20.0, 200.0], [14, 5.5, 0.0, -20.6, 287.3],
		[17, 5.57, 0.0, -23.2, 270.0], [17, 5.57, 0.0, -22.6, 270.0], [recycle, 3.6, 0.0, -16.5, 1.9], [10, -5.42, 0.0, -20.0, 90.0],
		[book_pile, -4.4, 0.45, -20.35, 20.0], [book_pile, -4.4, 0.45, -19.7, 70.0], [book_pile, -4.4, 0.67, -19.7, 40.0], [armchair, -4.4, 0.0, -21.6, 22.9],
		[armchair, -4.4, 0.0, -18.45, 170.6], [11, -5.65, 0.0, -22.6, 0.0], [15, -5.55, 0.0, -23.4, 0.0], [coat_rack, -3.2, 0.0, -23.47, 0.0],
		[umbrella, -2.4, 0.0, -23.48, 0.0], [15, 1.45, 0.0, -23.42, 0.0], [10, 0.0, 0.0, -23.2, 0.0], [8, 2.6, 0.0, -23.48, 0.0], [archive, 3.5, 0.0, -23.5, 4.0], [archive, 3.5, 0.38, -23.5, -7.0], [15, -2.75, 0.0, -16.5, 0.0], [15, 2.75, 0.0, -16.5, 0.0]
	])
	# HR office: desk facing the door, filing run, archive stack
	_put(fixed, [
		[14, -21.5, 0.0, -22.95, -11.9], [18, -21.2, 0.75, -22.15, 0.0], [pencil_cup, -22.3, 0.75, -21.85, 0.0], [binders, -20.7, 0.75, -21.9, 30.0],
		[14, -22.0, 0.0, -20.6, 170.8], [14, -20.9, 0.0, -20.5, 201.8], [17, -23.42, 0.0, -23.3, 90.0], [17, -23.42, 0.0, -22.75, 90.0],
		[17, -23.42, 0.0, -22.2, 90.0], [28, -18.31, 0.0, -20.3, 270.0], [archive, -18.55, 0.0, -23.4, 3.4], [archive, -18.55, 0.38, -23.4, 16.1],
		[archive, -19.1, 0.0, -23.45, 12.8], [15, -23.4, 0.0, -18.5, 0.0], [6, -19.85, 0.0, -22.0, 4.0], [binders, -23.45, 1.3, -22.75, 90.0],
		[binders, -23.45, 1.3, -22.2, 80.0]
	])
	# Interview room: small table with four chairs, water and a flipchart
	_put(fixed, [
		[14, -15.5, 0.0, -22.45, -14.1], [14, -14.5, 0.0, -22.45, -11.9], [14, -15.5, 0.0, -20.25, 186.2], [14, -14.5, 0.0, -20.20, 173.1],
		[bottle, -15.4, 0.75, -21.45, 0.0], [bottle, -14.6, 0.75, -21.25, 0.0], [bottle, -15.0, 0.75, -21.10, 0.0], [binders, -14.4, 0.75, -21.60, 80.0],
		[58, -13.0, 0.0, -23.37, 0.0], [8, -17.67, 0.0, -23.3, 90.0], [15, -12.6, 0.0, -18.6, 0.0], [15, -17.5, 0.0, -18.6, 0.0],
		[6, -12.45, 0.0, -21.6, 7.7]
	])
	# Accounts office: two desks back to the wall, filing cabinets and a shredder
	_put(fixed, [
		[14, -10.12, 0.0, -22.5, 183.1], [18, -10.2, 0.75, -23.45, 0.0], [binders, -10.75, 0.75, -23.4, 6.2], [mug, -9.7, 0.75, -23.3, 17.5],
		[14, -7.87, 0.0, -22.5, 200.7], [18, -7.8, 0.75, -23.45, 0.0], [binders, -8.35, 0.75, -23.4, -9.7], [mug, -7.3, 0.75, -23.3, -28.5],
		[17, -11.57, 0.0, -21.2, 90.0], [17, -11.57, 0.0, -20.6, 90.0], [17, -11.57, 0.0, -20.0, 90.0], [17, -6.43, 0.0, -21.5, 270.0],
		[shredder, -6.38, 0.0, -20.8, 270.0], [recycle, -6.47, 0.0, -20.15, 275.1], [mug, -11.55, 1.3, -20.6, 70.0], [binders, -11.55, 1.3, -21.2, 90.0],
		[binders, -11.55, 1.3, -20.0, 90.0], [archive, -6.4, 0.0, -18.55, -7.6], [15, -11.5, 0.0, -18.55, 0.0]
	])
	# Director's office: big desk, two bookshelves, a sitting corner with a globe
	_put(fixed, [
		[14, 8.8, 0.0, -22.85, 9.3], [18, 9.2, 0.75, -21.95, 0.0], [29, 7.85, 0.75, -21.85, 0.0], [book_pile, 9.75, 0.75, -21.7, 20.0],
		[14, 8.3, 0.0, -20.55, 172.1], [14, 9.4, 0.0, -20.5, 160.0], [28, 6.7, 0.0, -23.54, 0.0], [28, 10.95, 0.0, -23.54, 0.0],
		[armchair, 6.65, 0.0, -19.4, 95.2], [44, 11.5, 0.0, -19.0, 0.0], [15, 11.45, 0.0, -21.0, 0.0], [15, 6.55, 0.0, -18.55, 0.0],
		[book_pile, 6.55, 0.0, -21.2, 30.0]
	])
	# Manager's office: desk, two visitor chairs, filing and a coat rack
	_put(fixed, [
		[14, 14.7, 0.0, -22.95, 10.8], [18, 15.0, 0.75, -22.15, 0.0], [desk_fan, 13.85, 0.75, -21.9, 20.0], [mug, 15.55, 0.75, -21.8, 0.0],
		[14, 14.2, 0.0, -20.55, 179.6], [14, 15.3, 0.0, -20.5, 185.1],
		[17, 17.57, 0.0, -23.2, 270.0], [17, 17.57, 0.0, -22.6, 270.0], [28, 12.3, 0.0, -21.0, 90.0], [coat_rack, 17.4, 0.0, -18.65, 0.0],
		[15, 12.55, 0.0, -18.55, 0.0], [archive, 17.4, 0.0, -19.6, -11.9]
	])
	# IT helpdesk: two benches of screens, spare kit in boxes
	_put(fixed, [
		[18, 19.2, 0.75, -23.45, 5.9], [18, 20.4, 0.75, -23.45, 7.5], [18, 21.9, 0.75, -23.45, 2.1], [18, 23.0, 0.75, -23.45, 4.5],
		[14, 19.8, 0.0, -22.45, 157.8], [14, 22.4, 0.0, -22.4, 156.2], [desk_fan, 21.15, 0.75, -23.4, 13.8], [mug, 18.6, 0.75, -23.35, 0.0],
		[mug, 20.9, 0.75, -23.3, 80.0], [mug, 23.5, 0.75, -23.3, 30.0], [22, 23.32, 0.0, -20.5, 270.0], [47, 18.55, 0.0, -19.9, 16.8],
		[47, 18.55, 0.6, -19.9, 10.7], [47, 19.3, 0.0, -18.6, 14.3], [135, 22.3, 0.0, -18.6, 0.0], [tool_cart, 18.6, 0.0, -21.2, 92.0]
	])
	# Storage room: shelving on two walls, box stacks in front, hand truck and ladder
	_put(fixed, [
		[47, -18.0, 0.0, -14.8, -0.4], [archive, -18.0, 0.6, -14.9, -11.2],
		[47, -16.4, 0.0, -14.8, -6.9], [archive, -16.4, 0.6, -14.9, -9.5], [47, -16.8, 0.0, -10.6, -8.0], [47, -16.8, 0.6, -10.6, 3.1],
		[47, -16.0, 0.0, -10.6, 0.7],
		[102, -14.55, 0.0, -11.0, 270.0],
		[ladder, -15.0, 0.0, -14.3, 0.0], [1, -18.6, 1.8, -11.2, 90.0], [1, -18.6, 1.8, -10.5, 90.0], [1, -18.6, 1.8, -14.6, 90.0],
		[archive, -16.0, 1.8, -15.62, 0.0], [archive, -17.4, 1.8, -15.62, 0.0]
	])
	# Archive room: two shelf rows with archive boxes, a ladder
	_put(fixed, [
		[archive, -22.6, 0.38, -10.45, 6.0], [archive, -19.4, 0.0, -14.9, 4.0], [archive, -19.4, 0.38, -14.9, -9.0],
		
		
		[ladder, -19.65, 0.0, -11.0, 90.0], [archive, -23.5, 0.0, -10.45, -10.3],
		[archive, -22.6, 0.0, -10.45, -12.6], [archive, -22.0, 0.0, -10.5, 8.4], [archive, -22.5, 1.8, -13.03, 0.0], [archive, -21.5, 1.8, -13.03, 0.0]
	])
	# Copy room: two copiers, shredder and recycling, paper stock on a cabinet
	_put(fixed, [
		[57, -17.6, 0.0, -9.51, 0.0], [57, -16.2, 0.0, -9.51, 0.0], [7, -17.0, 0.0, -4.38, 180.0], [archive, -17.4, 0.9, -4.45, 9.0],
		[binders, -16.6, 0.9, -4.5, 8.7], [shredder, -14.38, 0.0, -8.9, 270.0], [recycle, -14.46, 0.0, -8.25, 274.3], [recycle, -14.45, 0.0, -4.55, 271.5],
		[archive, -18.55, 0.0, -5.45, -9.1], [archive, -18.55, 0.38, -5.45, 18.1], [archive, -18.55, 0.0, -4.93, -5.6], [6, -14.55, 0.0, -9.53, 1.6],
		[47, -18.45, 0.0, -8.95, 3.5], [47, -18.45, 0.0, -8.25, 2.3], [47, -18.45, 0.6, -8.95, -0.2], [binders, -16.0, 0.9, -5.3, 7.5],
		[binders, -15.25, 0.9, -4.6, 19.1], [1, -16.0, 0.9, -4.6, 7.7]
	])
	# Stationery store: shelves of supplies, boxes and water stock
	_put(fixed, [
		[1, -20.4, 0.0, -8.95, -6.5], [47, -19.65, 0.0, -8.95, 6.5],
		
		
		[47, -19.65, 0.0, -4.6, -17.0], [47, -19.65, 0.6, -4.6, 7.1], [102, -20.4, 0.0, -4.55, 180.0], [1, -23.47, 1.8, -8.2, 90.0]
	])
	# Training room: three table columns facing the screen on the west wall
	_put(fixed, [
		[52, -20.71, 0.0, -3.10, 253.8], [52, -20.67, 0.0, -2.20, 273.3], [52, -20.69, 0.0, -1.30, 264.5], [52, -20.66, 0.0, -0.35, 264.0],
		[binders, -21.40, 0.75, -2.75, 79.4], [bottle, -21.50, 0.75, -0.25, 0.0], [pencil_cup, -21.35, 0.75, -1.55, 0.0], [52, -18.26, 0.0, -3.05, 271.8],
		[52, -18.20, 0.0, -2.20, 279.6], [52, -18.31, 0.0, -1.25, 282.0], [52, -18.26, 0.0, -0.35, 251.1], [binders, -19.00, 0.75, -2.15, 91.0],
		[bottle, -19.10, 0.75, -0.75, 0.0], [pencil_cup, -18.95, 0.75, -1.15, 0.0], [52, -15.93, 0.0, -3.00, 257.9], [52, -15.97, 0.0, -1.75, 286.4],
		[52, -16.02, 0.0, -0.60, 246.5], [binders, -16.70, 0.75, -1.55, 71.0], [bottle, -16.80, 0.75, -1.25, 0.0], [pencil_cup, -16.65, 0.75, -0.75, 0.0],
		[58, -23.2, 0.0, -3.3, 60.0], [124, -23.2, 0.0, 1.35, 0.0], [15, -14.6, 0.0, 1.55, 0.0], [7, -19.0, 0.0, 1.63, 180.0], [53, -19.3, 0.9, 1.63, 180.0], [mug, -18.9, 0.9, 1.6, 20.0], [mug, -18.65, 0.9, 1.65, 80.0], [6, -14.55, 0.0, -3.5, 6.0]
	])
	# Mail room: sorting bench, parcels on the floor, mail trolley
	_put(fixed, [
		[1, -18.4, 0.9, 7.57, 0.0], [1, -17.6, 0.9, 7.57, 3.0], [binders, -16.0, 0.9, 7.6, 9.6], [47, -18.45, 0.0, 2.5, -8.2],
		[47, -18.45, 0.6, 2.5, 13.5], [47, -17.6, 0.0, 2.55, -12.0], [1, -16.8, 0.0, 2.45, -6.0], [102, -16.0, 0.0, 2.55, 0.0],
		[archive, -18.55, 0.0, 3.45, -8.8], [archive, -17.0, 0.9, 5.95, 5.0], [archive, -16.4, 0.9, 6.0, -8.0], [1, -15.0, 0.0, 2.5, 4.0], [1, -15.0, 0.45, 2.5, -10.0], [shredder, -18.6, 0.0, 6.3, 90.0], [recycle, -14.6, 0.0, 7.5, 6.8]
	])
	# Cleaner's store: mops, buckets, wet floor signs and stock
	_put(fixed, [
		
		[mop, -23.3, 0.0, 2.55, 14.5], [mop, -22.6, 0.0, 2.55, 6.0], [94, -23.45, 0.0, 3.6, 86.2],
		[94, -23.45, 0.0, 4.15, 80.7], [94, -23.45, 0.0, 4.7, 94.0], [vacuum, -19.55, 0.0, 2.45, 0.0], [6, -21.8, 0.0, 3.0, 3.7],
		[loo_roll, -23.0, 1.8, 7.62, 0.0], [loo_roll, -21.6, 1.8, 7.62, 0.0]
	])
	# Break room: counter run with sink, fridge and appliances, two tables, vending pair, bin trio
	_put(fixed, [
		[kitchen_sink, -23.45, 0.92, 11.2, 90.0], [12, -23.45, 0.92, 9.0, 90.0], [53, -23.45, 0.92, 12.2, 90.0], [kettle, -23.45, 0.92, 12.75, 90.0],
		[kettle, -23.45, 0.92, 13.4, 90.0], [kettle, -23.45, 0.92, 10.6, 90.0], [fruit_bowl, -23.45, 0.92, 8.45, 0.0], [mug, -23.45, 0.92, 9.75, 0.0],
		[mug, -23.35, 0.92, 10.05, 50.0], [mug, -23.55, 0.92, 13.9, 100.0], [5, -23.32, 0.0, 14.75, 90.0], [water_pack, -20.3, 0.0, 8.35, 13.8],
		[water_pack, -20.3, 0.37, 8.35, -17.2], [96, -19.75, 0.0, 8.35, -10.8], [19, -19.93, 0.0, 9.79, -5.1], [19, -19.94, 0.0, 11.39, 204.0],
		[19, -20.9, 0.0, 10.58, 104.4], [19, -19.12, 0.0, 10.54, 277.1], [mug, -20.25, 0.75, 10.7, 18.5], [fruit_bowl, -19.8, 0.75, 10.5, 19.5],
		[19, -17.23, 0.0, 12.75, -8.1], [19, -17.16, 0.0, 14.37, 181.4], [19, -18.1, 0.0, 13.55, 88.1], [mug, -17.45, 0.75, 13.7, 40.2],
		[fruit_bowl, -17.0, 0.75, 13.4, -2.9], [55, -21.9, 0.0, 8.55, 0.0], [8, -20.95, 0.0, 8.33, 0.0], [6, -16.2, 0.0, 15.56, 2.4],
		[recycle, -15.55, 0.0, 15.54, -3.6], [recycle, -14.9, 0.0, 15.55, 1.4], [15, -14.55, 0.0, 8.55, 0.0]
	])
	# Men's toilets: three stalls on the far wall, two basins by the door
	_put(fixed, [
		[25, -23.0, 0.0, 19.52, 180.0], [loo_roll, -22.55, 0.0, 19.65, 2.6], [25, -21.6, 0.0, 19.52, 180.0], [loo_roll, -21.15, 0.0, 19.65, 1.8],
		[25, -20.2, 0.0, 19.52, 180.0], [loo_roll, -19.75, 0.0, 19.65, 0.4], [26, -16.6, 0.0, 16.38, 0.0], [26, -15.7, 0.0, 16.38, 0.0], [26, -14.8, 0.0, 16.38, 0.0], [loo_roll, -18.2, 0.0, 16.4, 5.0], [loo_roll, -18.2, 0.45, 16.4, -8.0],
		[6, -17.6, 0.0, 16.45, -8.9], [94, -18.4, 0.0, 18.0, -2.8], [mop, -19.35, 0.0, 16.4, -2.1]
	])
	# Women's toilets: three stalls on the far wall, two basins by the door
	_put(fixed, [
		[25, -23.0, 0.0, 23.37, 180.0], [loo_roll, -22.55, 0.0, 23.5, 3.7], [25, -21.6, 0.0, 23.37, 180.0], [loo_roll, -21.15, 0.0, 23.5, 6.9],
		[25, -20.2, 0.0, 23.37, 180.0], [loo_roll, -19.75, 0.0, 23.5, -2.8], [26, -16.6, 0.0, 20.38, 0.0], [26, -15.7, 0.0, 20.38, 0.0], [26, -14.8, 0.0, 20.38, 0.0], [loo_roll, -18.2, 0.0, 20.4, 5.0], [loo_roll, -18.2, 0.45, 20.4, -8.0],
		[6, -17.6, 0.0, 20.45, 8.0], [94, -18.4, 0.0, 22.0, 7.6], [mop, -19.35, 0.0, 20.4, 12.0]
	])
	# Meeting room: long table, ten chairs, TV on the end wall, coffee cabinet
	_put(fixed, [
		[14, 17.14, 0.0, -13.25, -7.2], [14, 17.13, 0.0, -10.75, 168.4], [14, 18.42, 0.0, -13.7, 15.6], [14, 18.34, 0.0, -10.75, 162.8],
		[14, 19.52, 0.0, -13.25, 17.5], [14, 19.69, 0.0, -10.25, 172.6], [14, 20.73, 0.0, -13.25, 12.2], [14, 20.83, 0.0, -10.75, 195.2],
		[14, 16.6, 0.0, -8.75, 180.0], [14, 22.2, 0.0, -12.0, 289.3], [bottle, 17.5, 0.75, -12.3, 32.6], [binders, 19.2, 0.75, -11.7, 9.7],
		[mug, 20.6, 0.75, -12.2, -22.7], [pencil_cup, 18.3, 0.75, -12.1, 0.0], [7, 23.47, 0.0, -12.0, 270.0], [27, 23.45, 0.9, -12.0, 270.0],
		[58, 22.8, 0.0, -15.52, 0.0], [7, 18.0, 0.0, -8.38, 180.0], [53, 17.6, 0.9, -8.37, 180.0], [mug, 18.25, 0.9, -8.35, 0.0],
		[mug, 18.5, 0.9, -8.4, 70.0], [15, 14.55, 0.0, -15.4, 0.0], [15, 23.4, 0.0, -8.55, 0.0], [6, 15.0, 0.0, -8.55, -1.8]
	])
	# Small meeting room: table for six, screen on the wall, whiteboard
	_put(fixed, [
		[14, 18.86, 0.0, -6.01, -24.7], [14, 20.24, 0.0, -6.02, -10.8], [14, 18.81, 0.0, -3.85, 180.0], [14, 20.18, 0.0, -3.87, 202.0],
		[14, 17.41, 0.0, -5.01, 89.2], [14, 21.47, 0.0, -5.06, 276.9], [bottle, 18.5, 0.75, -5.1, 0.0], [bottle, 19.5, 0.75, -4.85, 0.0],
		[bottle, 20.5, 0.75, -5.1, 0.0], [7, 23.47, 0.0, -5.0, 270.0], [27, 23.45, 0.9, -5.0, 270.0], [15, 23.4, 0.0, -2.55, 0.0],
		[15, 14.6, 0.0, -7.45, 0.0], [8, 16.4, 0.0, -7.65, 0.0], [7, 18.6, 0.0, -2.38, 180.0], [53, 18.3, 0.9, -2.38, 180.0], [mug, 18.7, 0.9, -2.35, 30.0], [mug, 18.95, 0.9, -2.4, 120.0], [binders, 19.2, 0.75, -5.2, 12.0], [124, 15.0, 0.0, -2.65, 90.0]
	])
	# Print room: copier, two printers on cabinets, paper and recycling
	_put(fixed, [
		[57, 16.2, 0.0, -1.51, 0.0], [57, 14.95, 0.0, -1.51, 0.0], [archive, 17.15, 0.0, -1.6, 3.0], [archive, 17.15, 0.38, -1.6, -8.0], [7, 17.3, 0.0, 2.62, 180.0], [16, 17.0, 0.9, 2.55, 180.0], [archive, 17.7, 0.9, 2.6, -2.9],
		[recycle, 18.45, 0.0, -1.45, 4.7], [recycle, 18.45, 0.0, -0.72, 4.5], [shredder, 14.6, 0.0, 2.5, 90.0], [archive, 15.3, 0.0, 2.55, 1.5],
		[archive, 15.3, 0.38, 2.55, 13.0]
	])
	# Records room: two open shelf rows of files, a few boxes being sorted
	_put(fixed, [
		[archive, 20.6, 0.0, -1.62, 0.9], [archive, 20.6, 0.38, -1.62, 8.0], [archive, 21.2, 0.0, -1.62, -4.0], [archive, 19.45, 0.0, 5.4, 92.0], [archive, 19.45, 0.38, 5.4, 84.0],
		
		
		
		
		[ladder, 19.45, 0.0, 4.2, 0.0],
		[102, 19.6, 0.0, 7.4, 180.0], [archive, 23.47, 1.8, 0.5, 90.0], [archive, 23.47, 1.8, 3.0, 90.0], [archive, 23.47, 1.8, 5.5, 90.0],
		[47, 19.6, 0.0, -1.45, -8.1]
	])
	# Phone booth A: armchair, side table and a lamp
	_put(fixed, [
		[armchair, 18.38, 0.0, 4.25, 270.0], [11, 18.65, 0.0, 3.4, 0.0], [flower_pot, 18.6, 0.0, 5.1, 0.0], [bottle, 16.6, 0.0, 5.15, 0.0],
		[book_pile, 17.12, 0.55, 3.37, -25.7], [book_pile, 17.12, 0.77, 3.37, -11.4]
	])
	# Phone booth B: armchair, side table and a lamp
	_put(fixed, [
		[armchair, 18.38, 0.0, 6.75, 270.0], [11, 18.65, 0.0, 5.85, 0.0], [flower_pot, 18.55, 0.0, 7.6, 0.0], [bottle, 16.6, 0.0, 7.65, 0.0],
		[book_pile, 17.12, 0.55, 5.87, 5.6], [book_pile, 17.12, 0.77, 5.87, -18.1]
	])
	# IT office: three desks with screens, spare kit and a cable drum
	_put(fixed, [
		[18, 17.0, 0.75, 8.35, 185.7], [18, 18.3, 0.75, 8.35, 183.8], [18, 20.0, 0.75, 8.35, 181.9], [18, 21.4, 0.75, 8.35, 180.1],
		[18, 23.0, 0.75, 8.35, 172.4], [14, 17.63, 0.0, 9.56, 170.6], [14, 20.51, 0.0, 9.6, 150.2], [14, 22.56, 0.0, 9.62, 191.4],
		[desk_fan, 19.2, 0.75, 8.4, 2.1], [mug, 22.3, 0.75, 8.5, 0.0], [mug, 17.6, 0.75, 8.45, 50.0], [mug, 20.7, 0.75, 8.5, 120.0],
		[tool_cart, 23.2, 0.0, 12.6, 270.0], [47, 19.0, 0.0, 13.4, 1.3], [47, 19.0, 0.6, 13.4, -3.5], [47, 19.8, 0.0, 13.45, -3.3],
		[135, 21.0, 0.0, 13.4, 0.0], [22, 23.35, 0.0, 10.6, 270.0]
	])
	# Server room: two rows of racks either side of a 1.2 m cold aisle
	_put(fixed, [
		[22, 18.2, 0.0, 16.4, 90.0], [22, 18.2, 0.0, 17.2, 90.0], [22, 18.2, 0.0, 18.0, 90.0], [22, 18.2, 0.0, 18.8, 90.0],
		[22, 18.2, 0.0, 19.6, 90.0], [22, 18.2, 0.0, 20.4, 90.0], [22, 21.4, 0.0, 16.4, 270.0], [22, 21.4, 0.0, 17.2, 270.0], [22, 21.4, 0.0, 18.0, 270.0],
		[22, 21.4, 0.0, 18.8, 270.0], [22, 21.4, 0.0, 19.6, 270.0], [22, 21.4, 0.0, 20.4, 270.0], [tool_cart, 15.0, 0.0, 22.8, 90.0], [135, 22.9, 0.0, 23.46, 0.0],
		[135, 21.7, 0.0, 23.46, 0.0], [47, 15.0, 0.0, 14.55, 13.9], [47, 15.0, 0.6, 14.55, -24.3], [47, 15.8, 0.0, 14.6, 2.4],
		[ladder, 23.2, 0.0, 15.2, 270.0], [54, 14.45, 0.0, 18.6, 0.0]
	])
	# Lounge: two seating groups on rugs, bookshelf, plants and lamps
	_put(fixed, [
		[10, -12.05, 0.0, 13.6, 90.0], [book_pile, -10.6, 0.45, 13.4, 39.0], [mug, -10.55, 0.45, 13.95, 11.5],
		[mug, -10.7, 0.45, 13.7, -10.0], [armchair, -9.35, 0.0, 12.6, 264.9], [armchair, -9.35, 0.0, 14.65, 264.4],
		[10, -4.55, 0.0, 13.6, 270.0], [book_pile, -6.00, 0.45, 13.4, 22.7], [mug, -5.95, 0.45, 13.95, 79.8], [armchair, -7.25, 0.0, 12.6, 77.2],
		[armchair, -7.25, 0.0, 14.65, 84.8], [28, -8.0, 0.0, 16.69, 180.0], [11, -13.6, 0.0, 16.55, 0.0], [11, -2.4, 0.0, 10.5, 0.0],
		[15, -13.55, 0.0, 10.45, 0.0], [15, -2.45, 0.0, 16.5, 0.0], [book_pile, -9.0, 0.0, 16.5, 30.0]
	])
	# Games room: arcade row, bean bags facing a TV, a ball basket
	_put(fixed, [
		[arcade, -0.05, 0.0, 16.47, 180.0], [arcade, 0.9, 0.0, 16.47, 180.0], [arcade, 1.85, 0.0, 16.47, 180.0], [27, 4.0, 0.5, 10.35, 0.0],
		[bean_bag, 2.4, 0.0, 12.4, -2.1], [bean_bag, 3.45, 0.0, 12.8, -5.0], [bean_bag, 4.45, 0.0, 12.25, 5.5], [126, 5.45, 0.0, 11.35, 90.0],
		[136, 5.6, 0.0, 10.45, 270.0], [15, -1.5, 0.0, 10.5, 0.0], [20, -1.5, 0.0, 14.8, -29.5]
	])
	# Library: shelf wall, reading chairs, a globe
	_put(fixed, [
		[28, 13.7, 0.0, 12.4, 270.0], [28, 13.7, 0.0, 13.45, 270.0], [28, 13.7, 0.0, 14.5, 270.0], [28, 13.7, 0.0, 15.55, 270.0],
		[armchair, 8.0, 0.0, 11.4, 124.8], [armchair, 8.0, 0.0, 15.6, 62.2], [11, 6.5, 0.0, 10.5, 0.0], [coffee_table, 8.1, 0.0, 13.5, 90.0],
		[book_pile, 8.05, 0.5, 13.25, 20.0], [book_pile, 8.15, 0.5, 13.75, 70.0], [44, 12.6, 0.0, 16.4, 0.0], [armchair, 9.3, 0.0, 15.9, 163.4],
		[bean_bag, 11.6, 0.0, 11.9, 0.0], [book_pile, 13.3, 0.0, 16.55, 30.0]
	])
	# Locker room: lockers on two walls, bench, kit bags and coats
	_put(fixed, [
		[42, -6.38, 0.0, 17.45, 270.0], [42, -6.38, 0.0, 17.97, 270.0], [42, -6.38, 0.0, 18.49, 270.0], [42, -6.38, 0.0, 19.01, 270.0],
		[42, -6.38, 0.0, 19.53, 270.0], [42, -6.38, 0.0, 20.05, 270.0], [42, -6.38, 0.0, 20.57, 270.0], [42, -6.38, 0.0, 21.09, 270.0],
		[42, -6.38, 0.0, 21.61, 270.0], [42, -6.38, 0.0, 22.13, 270.0], [42, -6.38, 0.0, 22.65, 270.0], [42, -6.38, 0.0, 23.17, 270.0],
		[bench, -10.0, 0.0, 23.42, 180.0], [bench, -9.0, 0.0, 21.9, 0.0], [sports_bag, -11.6, 0.0, 23.4, -19.9], [sports_bag, -8.4, 0.0, 23.35, 0.7], [sports_bag, -7.3, 0.0, 17.5, 78.1],
		[coat_rack, -13.3, 0.0, 23.35, 0.0], [umbrella, -12.4, 0.0, 23.45, 0.0], [shoes, -12.3, 0.0, 17.31, -7.4], [shoes, -11.85, 0.0, 17.31, -6.7],
		[shoes, -11.4, 0.0, 17.34, -21.2], [6, -13.5, 0.0, 19.9, -0.2]
	])
	# Bike store: bikes in a rack, kit bags and a pump toolbox
	_put(fixed, [
		[bicycle, -5.3, 0.0, 22.85, 91.3], [bicycle, -4.25, 0.0, 22.85, 86.4], [bicycle, -3.2, 0.0, 22.85, 91.6], [bicycle, -2.15, 0.0, 22.85, 90.1],
		[scooter, -0.6, 0.0, 23.3, 80.0], [skateboard, 1.35, 0.0, 22.4, 20.0], [sports_bag, 1.3, 0.0, 18.0, 8.8], [50, -5.55, 0.0, 17.6, 90.0],
		[sports_bag, 0.4, 0.0, 17.6, 17.4], [sports_bag, 1.5, 0.0, 18.9, 88.7], [scooter, 0.5, 0.0, 23.3, 100.0], [bicycle, -5.0, 0.0, 19.3, -4.0],
		[bicycle, -5.02, 0.0, 20.35, 0.6], [bicycle, -5.0, 0.0, 21.4, 3.6], [47, 1.52, 0.0, 20.35, 270.7], [47, 1.52, 0.0, 21.15, 270.4],
		[47, 1.49, 0.6, 20.4, 274.9]
	])
	# Wellness room: mats, bean bags, plants and soft light
	_put(fixed, [
		[78, 4.5, 0.0, 22.6, -2.0], [78, 4.5, 0.0, 22.0, -6.2], [78, 4.5, 0.55, 22.0, 1.5], [bean_bag, 2.8, 0.0, 19.3, 17.4],
		[bean_bag, 7.1, 0.0, 18.3, 29.2], [15, 2.5, 0.0, 23.35, 0.0], [15, 7.45, 0.0, 23.35, 0.0], [15, 7.45, 0.0, 20.7, 0.0],
		[11, 2.45, 0.0, 21.4, 0.0], [bottle, 6.0, 0.0, 23.5, 0.0], [bottle, 6.35, 0.0, 23.5, 0.0], [bottle, 3.6, 0.0, 20.95, 0.0],
		[78, 4.0, 0.0, 20.3, 87.5], [78, 5.9, 0.0, 20.3, 90.4], [cushion, 3.4, 0.0, 21.35, 0.4], [cushion, 5.9, 0.0, 21.55, 18.0],
		[cushion, 6.95, 0.0, 21.9, -20.6]
	])
	# First aid room: cot, cabinet, basin and a chair
	_put(fixed, [
		[10, 11.0, 0.0, 23.27, 180.0], [7, 9.0, 0.0, 23.47, 180.0], [54, 8.4, 0.0, 22.9, 0.0], [26, 13.62, 0.0, 19.8, 270.0],
		[14, 10.6, 0.0, 20.2, 200.0], [6, 13.4, 0.0, 17.55, 4.1], [towels, 8.65, 0.9, 23.42, 1.4], [towels, 9.25, 0.9, 23.42, 10.0],
		[towels, 9.25, 1.2, 23.42, 0.0], [cushion, 8.42, 0.62, 20.3, 97.2], [towels, 8.42, 0.62, 19.2, 3.5], [52, 13.45, 0.0, 21.6, 265.8],
		[52, 13.45, 0.0, 22.3, 278.9], [15, 13.4, 0.0, 23.35, 0.0]
	])
	# Corridor: plants at the ends, a water cooler and recycling between the doors
	_put(fixed, [
		[15, -23.4, 0.0, -17.0, 0.0], [15, 23.4, 0.0, -17.0, 0.0], [15, -7.6, 0.0, -16.45, 0.0], [8, -12.0, 0.0, -16.33, 180.0],
		[recycle, -18.0, 0.0, -16.46, 184.6], [recycle, 12.2, 0.0, -16.48, 187.7], [recycle, 19.0, 0.0, -16.46, 183.9], [6, 12.95, 0.0, -16.46, 186.5]
	])

	# --- room features (visual only)
	# Lobby: navy feature wall with a brass reveal behind the coat corner.
	panels.append([Vector3(0, 1.75, -23.73), Vector3(11.6, 1.7, 0.02), accent_navy])
	panels.append([Vector3(0, 0.88, -23.71), Vector3(11.6, 0.04, 0.04), Color(0.8, 0.68, 0.38)])
	# Break room: tiled splashback, wall cupboards and a warm strip under them.
	panels.append([Vector3(-23.73, 1.25, 11.15), Vector3(0.02, 0.62, 6.1), accent_teal, "tile"])
	for bz: float in [8.75, 10.05, 11.35, 12.65, 13.6]:
		panels.append([Vector3(-23.5, 2.15, bz), Vector3(0.45, 0.72, 1.22 if bz < 13.0 else 0.6), cream, "wood"])
		panels.append([Vector3(-23.27, 2.0, bz + 0.3), Vector3(0.02, 0.16, 0.03), charcoal, "metal"])
	# Toilets: tiled dado on the stall wall.
	for tz: float in [19.88, 23.73]:
		panels.append([Vector3(-21.6, 0.95, tz), Vector3(4.2, 1.9, 0.02), Color(0.78, 0.86, 0.88), "tile"])
	for mz: float in [16.14, 20.14]: # mirrors over the basins
		for mx: float in [-16.6, -15.7, -14.8]:
			panels.append([Vector3(mx, 1.6, mz), Vector3(0.6, 0.8, 0.02), charcoal, "painted_metal"])
			panels.append([Vector3(mx, 1.6, mz + 0.012), Vector3(0.54, 0.74, 0.02), Color(0.7, 0.78, 0.82), "mirror", Vector3(0, 0, 1)])
	# Meeting rooms: whiteboards on the north walls.
	for wb: Array in [[Vector3(19.4, 1.65, -15.88), 3.0], [Vector3(19.5, 1.65, -7.88), 2.4]]:
		panels.append([wb[0], Vector3(float(wb[1]) + 0.08, 1.18, 0.03), Color(0.62, 0.64, 0.66), "metal"])
		panels.append([wb[0] + Vector3(0, 0, 0.012), Vector3(float(wb[1]), 1.1, 0.02), Color(0.95, 0.96, 0.95), "painted"])
		panels.append([wb[0] + Vector3(0, -0.6, 0.04), Vector3(float(wb[1]) * 0.6, 0.04, 0.07), Color(0.62, 0.64, 0.66), "metal"])
	# Training room: projector screen on the west wall.
	panels.append([Vector3(-23.72, 1.9, -1.0), Vector3(0.03, 1.7, 3.0), charcoal, "painted_metal"])
	panels.append([Vector3(-23.7, 1.9, -1.0), Vector3(0.02, 1.55, 2.85), Color(0.95, 0.95, 0.93), "painted"])
	# Server room: dark acoustic panels and a yellow hazard band at the door.
	panels.append([Vector3(23.73, 1.8, 19.0), Vector3(0.02, 2.6, 9.6), charcoal, "painted_metal"])
	# Director's office: timber panelling; lounge green and games-room violet feature walls.
	panels.append([Vector3(8.9, 1.45, -23.73), Vector3(5.6, 2.1, 0.02), Color(0.42, 0.3, 0.2), "wood"])
	# (split around the 1.4 m doors at x -10, -4 and 5, trims included)
	panels.append([Vector3(-12.30, 1.6, 16.88), Vector3(3.00, 2.2, 0.02), accent_green])
	panels.append([Vector3(-7.00, 1.6, 16.88), Vector3(4.40, 2.2, 0.02), accent_green])
	panels.append([Vector3(-2.70, 1.6, 16.88), Vector3(1.00, 2.2, 0.02), accent_green])
	panels.append([Vector3(1.20, 1.6, 16.88), Vector3(6.00, 2.2, 0.02), Color(0.3, 0.22, 0.42)])

	var windows: Array = [
		[Vector3(-21.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(-15.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(-9.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(9.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(15.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(21.0, 3.15, -23.69), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(-10.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(-2.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(5.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(11.0, 3.15, 23.69), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(-23.69, 3.15, -21.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(-23.69, 3.15, -13.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(-23.69, 3.15, 12.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(-23.69, 3.15, 22.0), Vector3(2.6, 0.9, 0.06), 90.0, true],
		[Vector3(23.69, 3.15, -21.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, -12.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, -5.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, 3.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		[Vector3(23.69, 3.15, 11.0), Vector3(2.6, 0.9, 0.06), 270.0, true],
		# interior glazing from the meeting room onto the cubicle farm
		[Vector3(14.0, 3.15, -13.6), Vector3(2.0, 1.0, 0.06), 270.0],
		[Vector3(14.0, 3.15, -10.4), Vector3(2.0, 1.0, 0.06), 270.0],
	]
	# Real holes in the outer shell behind the high windows, so they look out at the sky.
	var boundary_openings: Array = [
		["north", -21.0, 3.0, 2.65, 3.65], ["north", -15.0, 3.0, 2.65, 3.65], ["north", -9.0, 3.0, 2.65, 3.65], ["north", 9.0, 3.0, 2.65, 3.65],
		["north", 15.0, 3.0, 2.65, 3.65], ["north", 21.0, 3.0, 2.65, 3.65], ["south", -10.0, 3.0, 2.65, 3.65], ["south", -2.0, 3.0, 2.65, 3.65],
		["south", 5.0, 3.0, 2.65, 3.65], ["south", 11.0, 3.0, 2.65, 3.65], ["west", -21.0, 2.6, 2.65, 3.65], ["west", -13.0, 2.6, 2.65, 3.65],
		["west", 12.0, 2.6, 2.65, 3.65], ["west", 22.0, 2.6, 2.65, 3.65], ["east", -21.0, 2.6, 2.65, 3.65], ["east", -12.0, 2.6, 2.65, 3.65],
		["east", -5.0, 2.6, 2.65, 3.65], ["east", 3.0, 2.6, 2.65, 3.65], ["east", 11.0, 2.6, 2.65, 3.65],
	]
	# --- outside the building: pavement, road, parked cars, trees and a distant skyline
	var lit: Array = []
	var trees: Array = []
	# ground aprons (visual only; the play area ends at the shell)
	panels.append([Vector3(0, -0.12, -48), Vector3(150, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	panels.append([Vector3(0, -0.12, 48), Vector3(150, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	panels.append([Vector3(-48, -0.12, 0), Vector3(48, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	panels.append([Vector3(48, -0.12, 0), Vector3(48, 0.2, 48), Color(0.34, 0.46, 0.3), "grass"])
	# a 3 m pavement ring hugging the building
	panels.append([Vector3(0, 0.005, -25.5), Vector3(56, 0.03, 3.0), Color(0.66, 0.65, 0.6), "concrete"])
	panels.append([Vector3(0, 0.005, 25.5), Vector3(56, 0.03, 3.0), Color(0.66, 0.65, 0.6), "concrete"])
	panels.append([Vector3(-25.5, 0.005, 0), Vector3(3.0, 0.03, 56), Color(0.66, 0.65, 0.6), "concrete"])
	panels.append([Vector3(25.5, 0.005, 0), Vector3(3.0, 0.03, 56), Color(0.66, 0.65, 0.6), "concrete"])
	# street to the north, with kerbs and lane dashes
	panels.append([Vector3(0, -0.005, -36.5), Vector3(112, 0.03, 7.0), Color(0.22, 0.22, 0.24), "asphalt"])
	panels.append([Vector3(0, 0.006, -32.6), Vector3(112, 0.04, 0.45), Color(0.72, 0.71, 0.66), "concrete"])
	panels.append([Vector3(0, 0.006, -40.4), Vector3(112, 0.04, 0.45), Color(0.72, 0.71, 0.66), "concrete"])
	for i in range(27):
		panels.append([Vector3(-52.0 + float(i) * 4.0, 0.015, -36.5), Vector3(1.9, 0.02, 0.16), Color(0.9, 0.89, 0.78), "painted"])
	# parking apron to the west of the building with painted bays
	panels.append([Vector3(-35.5, 0.002, 0), Vector3(16.0, 0.03, 26.0), Color(0.23, 0.23, 0.25), "asphalt"])
	for i in range(7):
		panels.append([Vector3(-43.0 + float(i) * 2.4, 0.02, 0), Vector3(0.1, 0.02, 5.0), Color(0.88, 0.87, 0.78), "painted"])
	# hedge and rail fence framing the north car park
	for i in range(27):
		panels.append([Vector3(-26.0 + float(i) * 2.0, 0.45, -29.8), Vector3(1.9, 0.9, 0.55), Color(0.25, 0.4, 0.24), "grass"])
	# a real metal fence along the car-park edge, visible from the storage/west windows
	for i in range(14):
		panels.append([Vector3(-43.4, 0.55, -13.0 + float(i) * 2.0), Vector3(0.07, 1.1, 0.07), Color(0.24, 0.26, 0.28), "metal"])
	panels.append([Vector3(-43.4, 0.45, 0.0), Vector3(0.05, 0.05, 26.0), Color(0.24, 0.26, 0.28), "metal"])
	panels.append([Vector3(-43.4, 1.0, 0.0), Vector3(0.05, 0.05, 26.0), Color(0.24, 0.26, 0.28), "metal"])
	# simple skyline: towers beyond the street with a band of lit windows facing the office
	var towers: Array = [
		[-58.0, -58.0, 14.0, 20.0, 10.0, Color(0.52, 0.55, 0.58)],
		[-40.0, -64.0, 10.0, 27.0, 10.0, Color(0.58, 0.6, 0.63)],
		[-22.0, -59.0, 12.0, 17.0, 9.0, Color(0.5, 0.54, 0.56)],
		[-2.0, -67.0, 16.0, 31.0, 13.0, Color(0.46, 0.5, 0.55)],
		[19.0, -60.0, 11.0, 23.0, 9.0, Color(0.57, 0.58, 0.6)],
		[37.0, -65.0, 13.0, 19.0, 10.0, Color(0.51, 0.56, 0.59)],
		[57.0, -58.0, 12.0, 25.0, 10.0, Color(0.54, 0.55, 0.58)],
		[56.0, -22.0, 12.0, 18.0, 12.0, Color(0.5, 0.54, 0.57)],
		[60.0, 6.0, 14.0, 23.0, 12.0, Color(0.56, 0.58, 0.6)],
		[53.0, 31.0, 12.0, 16.0, 12.0, Color(0.5, 0.53, 0.56)],
		[-57.0, -20.0, 12.0, 17.0, 12.0, Color(0.55, 0.57, 0.6)],
		[-61.0, 9.0, 14.0, 21.0, 12.0, Color(0.48, 0.52, 0.55)],
		[-55.0, 35.0, 10.0, 15.0, 10.0, Color(0.56, 0.58, 0.6)],
		[-28.0, 59.0, 14.0, 23.0, 12.0, Color(0.5, 0.54, 0.57)],
		[0.0, 62.0, 20.0, 18.0, 12.0, Color(0.55, 0.57, 0.6)],
		[30.0, 59.0, 16.0, 21.0, 12.0, Color(0.48, 0.52, 0.56)],
	]
	for t: Array in towers:
		var tx: float = float(t[0])
		var tz: float = float(t[1])
		var tw: float = float(t[2])
		var th: float = float(t[3])
		var td: float = float(t[4])
		var tc: Color = t[5]
		tc = tc.darkened(0.16)
		panels.append([Vector3(tx, th * 0.5 - 0.02, tz), Vector3(tw, th, td), tc, "concrete"])
		panels.append([Vector3(tx, th + 0.35, tz), Vector3(tw + 0.5, 0.7, td + 0.5), tc.darkened(0.25), "concrete"])
		panels.append([Vector3(tx, th * 0.55, tz), Vector3(tw + 0.15, th * 0.86, td + 0.15), tc.lightened(0.06), "plaster"])
		# 3 lit window bands on the face that looks toward the office
		var face_z := tz + td * 0.5 + 0.08 if tz < 0.0 else tz - td * 0.5 - 0.08
		var face_x := tx - tw * 0.5 - 0.08 if tx > 0.0 else tx + tw * 0.5 + 0.08
		if absf(tz) > absf(tx): # north/south tower: window bands on the z face
			for trow in 4:
				lit.append([Vector3(tx, th * (0.2 + 0.19 * float(trow)), face_z),
					Vector3(tw * 0.78, 0.32, 0.06), Color(0.72, 0.82, 0.92), 0.22])
		else:
			for trow in 4:
				lit.append([Vector3(face_x, th * (0.2 + 0.19 * float(trow)), tz),
					Vector3(0.06, 0.32, td * 0.78), Color(0.72, 0.82, 0.92), 0.22])
	# a home tower accent on the closest block, so the skyline has some colour
	lit.append([Vector3(-2.0, 24.0, -60.4), Vector3(8.0, 0.4, 0.08), Color(1.0, 0.55, 0.25), 1.4])
	# trees, parked cars and street furniture outside
	trees = [
		[Vector3(-31.0, 0, -26.5), 7.5], [Vector3(29.0, 0, -26.0), 8.0],
		[Vector3(-46.0, 0, 10.0), 7.0], [Vector3(33.0, 0, 12.0), 7.5],
		[Vector3(-27.0, 0, 30.0), 8.5], [Vector3(22.0, 0, 33.0), 7.0],
		[Vector3(38.0, 0, -18.0), 6.5], [Vector3(-35.0, 0, -16.0), 7.0],
		[Vector3(44.0, 0, 25.0), 8.0], [Vector3(-48.0, 0, 27.0), 7.5],
	]
	for i in range(5):
		set_dress.append([93, Vector3(-41.0 + float(i) * 2.4, 0.0, -1.0), 0.0])
	set_dress.append([70, Vector3(-26.0, 0, -27.8), 0.0])
	set_dress.append([70, Vector3(0.0, 0, -27.8), 0.0])
	set_dress.append([70, Vector3(26.0, 0, -27.8), 0.0])
	set_dress.append([70, Vector3(28.0, 0, 6.0), 90.0])
	set_dress.append([70, Vector3(-28.0, 0, -8.0), 270.0])
	set_dress.append([37, Vector3(-20.0, 0, 27.5), 180.0])
	set_dress.append([37, Vector3(14.0, 0, 27.5), 180.0])
	set_dress.append([62, Vector3(24.0, 0, 27.0), 0.0])
	var marks: Array = []
	# carpet runner down the spine between the cubicle rows, lobby and corridor mats
	marks.append([Rect2(-1.0, -15.9, 2.0, 25.8), Color(0.28, 0.34, 0.44)])
	marks.append([Rect2(-1.8, -17.2, 3.6, 0.9), Color(0.45, 0.2, 0.2), 0.03, "fabric"])
	marks.append([Rect2(-1.4, -22.9, 2.8, 1.2), Color(0.3, 0.3, 0.32), 0.03, "fabric"])
	# rugs under the meeting table, the director's sitting corner and the wellness mats
	marks.append([Rect2(15.9, -13.5, 6.4, 3.0), Color(0.16, 0.26, 0.3), 0.03, "fabric"])
	marks.append([Rect2(6.4, -20.6, 2.4, 2.4), Color(0.45, 0.32, 0.22), 0.03, "fabric"])
	marks.append([Rect2(3.0, 20.4, 3.2, 3.2), Color(0.4, 0.5, 0.42), 0.03, "fabric"])
	# yellow safety lines in the stores and the server-room cold aisle
	marks.append([Rect2(-18.9, -14.9, 0.1, 4.7), Color(0.92, 0.72, 0.2)])
	marks.append([Rect2(16.3, 14.2, 1.4, 0.14), Color(0.92, 0.72, 0.2)]) # hazard band inside the server room door
	marks.append([Rect2(18.65, 15.6, 0.08, 5.4), Color(0.35, 0.6, 0.85)])
	marks.append([Rect2(20.95, 15.6, 0.08, 5.4), Color(0.35, 0.6, 0.85)])
	# --- lived-in dressing (visual only: no collision, no decoy count)
	set_dress.append([75, Vector3(19.0, 0.75, -11.75), 0.0])
	set_dress.append([74, Vector3(-16.95, 0.75, 13.85), 5.0])
	var hang: Array = [
		[Vector3(-20.0, 3.05, 10.6), Color(1.0, 0.9, 0.72), 5.0, 1.0], # break tables
		[Vector3(-17.2, 3.05, 13.6), Color(1.0, 0.9, 0.72), 5.0, 1.0],
		[Vector3(19.1, 3.05, -12.0), Color(1.0, 0.92, 0.78), 6.0, 1.1], # meeting table
		[Vector3(-10.6, 3.05, 13.6), Color(1.0, 0.88, 0.7), 5.0, 0.95], # lounge groups
		[Vector3(-6.0, 3.05, 13.6), Color(1.0, 0.88, 0.7), 5.0, 0.95],
		[Vector3(8.8, 3.05, -21.6), Color(1.0, 0.88, 0.7), 4.5, 0.9], # director
		[Vector3(-4.4, 3.05, -20.0), Color(1.0, 0.9, 0.74), 5.0, 0.95], # lobby seating
	]
	var signs: Array = [
		[Vector3(0, 2.75, -23.7), 0.0, "ORDINARY OBJECTS LTD", 4.4, Color(0.92, 0.88, 0.7)],
		[Vector3(5.88, 2.5, -20.5), 270.0, "RECEPTION", 1.8, Color(0.3, 0.22, 0.12)],
		[Vector3(0, 3.2, -15.88), 0.0, "OFFICE", 2.2, Color(0.12, 0.16, 0.22)],
		[Vector3(-21.0, 2.72, -17.88), 0.0, "HR", 0.9, Color(0.16, 0.2, 0.26)],
		[Vector3(-15.0, 2.72, -17.88), 0.0, "INTERVIEW", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(-9.0, 2.72, -17.88), 0.0, "ACCOUNTS", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(9.0, 2.72, -17.88), 0.0, "DIRECTOR", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(15.0, 2.72, -17.88), 0.0, "MANAGER", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(21.0, 2.72, -17.88), 0.0, "IT HELPDESK", 1.6, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, -13.0), 90.0, "STORAGE", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, -7.0), 90.0, "COPY ROOM", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, -1.0), 90.0, "TRAINING", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 5.0), 90.0, "MAIL ROOM", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 12.0), 90.0, "BREAK ROOM", 1.6, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 18.0), 90.0, "MEN", 0.9, Color(0.16, 0.2, 0.26)],
		[Vector3(-13.88, 2.72, 22.0), 90.0, "WOMEN", 1.1, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, -12.0), 270.0, "MEETING", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, -5.0), 270.0, "MEETING 2", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, 0.5), 270.0, "PRINT", 1.0, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, 5.5), 270.0, "PHONE", 1.0, Color(0.16, 0.2, 0.26)],
		[Vector3(13.88, 2.72, 11.0), 270.0, "IT", 0.7, Color(0.16, 0.2, 0.26)],
		[Vector3(-8.0, 2.72, 9.88), 180.0, "LOUNGE", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(2.0, 2.72, 9.88), 180.0, "GAMES", 1.2, Color(0.16, 0.2, 0.26)],
		[Vector3(10.0, 2.72, 9.88), 180.0, "LIBRARY", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(-10.0, 2.72, 16.88), 180.0, "LOCKERS", 1.3, Color(0.16, 0.2, 0.26)],
		[Vector3(-4.0, 2.72, 16.88), 180.0, "BIKES", 1.0, Color(0.16, 0.2, 0.26)],
		[Vector3(5.0, 2.72, 16.88), 180.0, "WELLNESS", 1.4, Color(0.16, 0.2, 0.26)],
		[Vector3(11.0, 2.72, 16.88), 180.0, "FIRST AID", 1.5, Color(0.16, 0.2, 0.26)],
		[Vector3(17.0, 2.72, 13.88), 180.0, "SERVER ROOM", 1.8, Color(0.16, 0.2, 0.26)],
		[Vector3(-19.0, 2.75, 15.88), 180.0, "PLEASE RECYCLE", 1.8, Color(0.2, 0.32, 0.22)],
		[Vector3(23.64, 2.9, 19.0), 270.0, "AUTHORISED STAFF ONLY", 2.4, Color(0.75, 0.2, 0.15)],
	]
	var doorways: Array = [
		[Vector2(-9.0, -16.0), 1.4, "x", false],
		[Vector2(0.0, -16.0), 4.0, "x", false],
		[Vector2(9.0, -16.0), 1.4, "x", false],
		[Vector2(16.5, -16.0), 1.4, "x", false],
		[Vector2(-21.0, -18.0), 1.4, "x", false],
		[Vector2(-15.0, -18.0), 1.4, "x", false],
		[Vector2(-9.0, -18.0), 1.4, "x", false],
		[Vector2(9.0, -18.0), 1.4, "x", false],
		[Vector2(15.0, -18.0), 1.4, "x", false],
		[Vector2(21.0, -18.0), 1.4, "x", false],
		[Vector2(-14.0, -13.0), 1.4, "z", false],
		[Vector2(-14.0, -7.0), 1.4, "z", false],
		[Vector2(-14.0, -2.5), 1.4, "z", false],
		[Vector2(-14.0, 0.5), 1.4, "z", false],
		[Vector2(-14.0, 5.0), 1.4, "z", false],
		[Vector2(-14.0, 12.0), 1.4, "z", false],
		[Vector2(-14.0, 18.0), 1.4, "z", false],
		[Vector2(-14.0, 22.0), 1.4, "z", false],
		[Vector2(-19.0, -13.0), 1.4, "z", false],
		[Vector2(-19.0, -7.0), 1.4, "z", false],
		[Vector2(-19.0, 5.0), 1.4, "z", false],
		[Vector2(14.0, -12.0), 1.4, "z", false],
		[Vector2(14.0, -5.0), 1.4, "z", false],
		[Vector2(14.0, 0.5), 1.4, "z", false],
		[Vector2(14.0, 4.25), 1.4, "z", false],
		[Vector2(14.0, 6.75), 1.4, "z", false],
		[Vector2(14.0, 11.0), 1.4, "z", false],
		[Vector2(17.0, 14.0), 1.4, "x", false],
		[Vector2(19.0, 0.5), 1.4, "z", false],
		[Vector2(-11.0, 10.0), 1.4, "x", false],
		[Vector2(-5.0, 10.0), 1.4, "x", false],
		[Vector2(2.0, 10.0), 1.4, "x", false],
		[Vector2(10.0, 10.0), 1.4, "x", false],
		[Vector2(-2.0, 13.5), 1.4, "z", false],
		[Vector2(6.0, 13.5), 1.4, "z", false],
		[Vector2(-10.0, 17.0), 1.4, "x", false],
		[Vector2(-4.0, 17.0), 1.4, "x", false],
		[Vector2(5.0, 17.0), 1.4, "x", false],
		[Vector2(11.0, 17.0), 1.4, "x", false],
	]
	# --- proper ceiling: a plaster slab, a painted drop-grid and structural beams ----
	var beams: Array = []
	var grid_c := Color(0.76, 0.76, 0.74)
	for i in range(-10, 11):
		var gv := float(i) * 2.4
		beams.append([Vector3(gv, 3.955, 0), Vector3(0.035, 0.03, 47.7), grid_c, "painted_metal"])
		beams.append([Vector3(0, 3.955, gv), Vector3(47.7, 0.03, 0.035), grid_c, "painted_metal"])
	for bz: float in [-12.0, 6.0, 10.0]:
		beams.append([Vector3(0, 3.78, bz), Vector3(28.2, 0.4, 0.28), Color(0.83, 0.82, 0.78), "plaster"])
	beams.append([Vector3(0, 3.78, 4.0), Vector3(0.28, 0.4, 40.2), Color(0.83, 0.82, 0.78), "plaster"])
	# perimeter crown moulding, HVAC grilles and a red sprinkler main
	beams.append([Vector3(0, 3.9, -23.72), Vector3(47.4, 0.12, 0.08), Color(0.78, 0.77, 0.73), "plaster"])
	beams.append([Vector3(0, 3.9, 23.72), Vector3(47.4, 0.12, 0.08), Color(0.78, 0.77, 0.73), "plaster"])
	beams.append([Vector3(-23.72, 3.9, 0), Vector3(0.08, 0.12, 47.4), Color(0.78, 0.77, 0.73), "plaster"])
	beams.append([Vector3(23.72, 3.9, 0), Vector3(0.08, 0.12, 47.4), Color(0.78, 0.77, 0.73), "plaster"])
	for vent: Vector3 in [Vector3(-20.0, 3.97, -7.0), Vector3(7.0, 3.97, 9.5), Vector3(-19.0, 3.97, 17.0), Vector3(19.5, 3.97, 5.0)]:
		panels.append([vent, Vector3(1.5, 0.05, 0.7), Color(0.35, 0.37, 0.4), "painted_metal"])
		for slat in range(5):
			panels.append([vent + Vector3(-0.55 + float(slat) * 0.275, -0.035, 0), Vector3(0.08, 0.02, 0.55), Color(0.16, 0.17, 0.19), "metal"])
	beams.append([Vector3(0, 3.88, 8.0), Vector3(28.0, 0.07, 0.07), Color(0.65, 0.2, 0.18), "painted_metal"])
	beams.append([Vector3(19.0, 3.88, 16.0), Vector3(0.07, 0.07, 15.0), Color(0.65, 0.2, 0.18), "painted_metal"])
	for spr: float in [-9.0, -3.0, 3.0, 9.0]:
		beams.append([Vector3(spr, 3.86, 8.0), Vector3(0.06, 0.1, 0.06), Color(0.7, 0.35, 0.25), "metal"])
	# --- room lighting: every area gets a fixture, warm or cool as fits ------------
	var ceiling: Array = [
		[Vector3(-2.64, 3.98, -20.0), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Reception
		[Vector3(2.64, 3.98, -20.0), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Reception
		[Vector3(-21.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # HR office
		[Vector3(-15.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Interview room
		[Vector3(-9.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Accounts office
		[Vector3(9.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Director's office
		[Vector3(15.0, 3.98, -21.0), Color(1.0, 0.92, 0.8), 5.6, 1.02], # Manager's office
		[Vector3(21.0, 3.98, -21.0), Color(0.86, 0.93, 1.0), 5.6, 1.02], # IT helpdesk
		[Vector3(-15.0, 3.98, -17.0), Color(1.0, 0.93, 0.82), 7.0, 0.9], # corridor
		[Vector3(15.0, 3.98, -17.0), Color(1.0, 0.93, 0.82), 7.0, 0.9], # corridor
		[Vector3(-16.5, 3.98, -13.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Storage room
		[Vector3(-21.5, 3.98, -13.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Archive room
		[Vector3(-16.5, 3.98, -7.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Copy room
		[Vector3(-21.5, 3.98, -7.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Stationery store
		[Vector3(-21.2, 3.98, -1.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Training room
		[Vector3(-16.8, 3.98, -1.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Training room
		[Vector3(-16.5, 3.98, 5.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Mail room
		[Vector3(-21.5, 3.98, 5.0), Color(0.86, 0.93, 1.0), 5.6, 0.98], # Cleaner's store
		[Vector3(-21.2, 3.98, 12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Break room
		[Vector3(-16.8, 3.98, 12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Break room
		[Vector3(-19.0, 3.98, 18.0), Color(0.86, 0.93, 1.0), 8.0, 1.04], # Men's toilets
		[Vector3(-19.0, 3.98, 22.0), Color(0.86, 0.93, 1.0), 8.0, 1.04], # Women's toilets
		[Vector3(16.8, 3.98, -12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Meeting room
		[Vector3(21.2, 3.98, -12.0), Color(1.0, 0.92, 0.8), 6.5, 1.2], # Meeting room
		[Vector3(16.8, 3.98, -5.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Small meeting room
		[Vector3(21.2, 3.98, -5.0), Color(1.0, 0.92, 0.8), 6.5, 1.16], # Small meeting room
		[Vector3(16.5, 3.98, 0.5), Color(0.86, 0.93, 1.0), 5.0, 0.95], # Print room
		[Vector3(21.5, 3.98, 3.0), Color(0.86, 0.93, 1.0), 8.0, 1.1], # Records room
		[Vector3(16.5, 3.98, 4.25), Color(1.0, 0.92, 0.8), 5.0, 0.88], # Phone booth A
		[Vector3(16.5, 3.98, 6.75), Color(1.0, 0.92, 0.8), 5.0, 0.88], # Phone booth B
		[Vector3(16.8, 3.98, 11.0), Color(0.86, 0.93, 1.0), 6.5, 1.16], # IT office
		[Vector3(21.2, 3.98, 11.0), Color(0.86, 0.93, 1.0), 6.5, 1.16], # IT office
		[Vector3(16.8, 3.98, 19.0), Color(0.6, 0.82, 1.0), 6.5, 1.2], # Server room
		[Vector3(21.2, 3.98, 19.0), Color(0.6, 0.82, 1.0), 6.5, 1.2], # Server room
		[Vector3(-7.0, 3.98, -12.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-7.0, 3.98, -6.0), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-7.0, 3.98, 0.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-7.0, 3.98, 7.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, -12.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, -6.0), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, 0.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(7.0, 3.98, 7.5), Color(0.88, 0.94, 1.0), 7.5, 1.1], # cubicle farm
		[Vector3(-10.64, 3.98, 13.5), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Lounge
		[Vector3(-5.36, 3.98, 13.5), Color(1.0, 0.92, 0.8), 7.4, 1.2], # Lounge
		[Vector3(2.0, 3.98, 13.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Games room
		[Vector3(10.0, 3.98, 13.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Library
		[Vector3(-10.0, 3.98, 20.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Locker room
		[Vector3(-2.0, 3.98, 20.5), Color(1.0, 0.92, 0.8), 6.8, 1.14], # Bike store
		[Vector3(5.0, 3.98, 20.5), Color(1.0, 0.92, 0.8), 6.2, 1.05], # Wellness room
		[Vector3(11.0, 3.98, 20.5), Color(0.86, 0.93, 1.0), 6.2, 1.05], # First aid room
	]
	# exit signs over the main openings, LED strips on the server racks, warm strip under the
	# break-room cupboards
	lit.append([Vector3(0, 3.1, -15.88), Vector3(0.42, 0.18, 0.06), Color(0.2, 1.0, 0.45), 1.6])
	lit.append([Vector3(-13.88, 3.1, 12.0), Vector3(0.06, 0.18, 0.42), Color(0.2, 1.0, 0.45), 1.6])
	lit.append([Vector3(13.88, 3.1, 11.0), Vector3(0.06, 0.18, 0.42), Color(0.2, 1.0, 0.45), 1.6])
	lit.append([Vector3(-10.0, 3.1, 16.88), Vector3(0.42, 0.18, 0.06), Color(0.2, 1.0, 0.45), 1.6])
	for uz: float in [8.75, 10.05, 11.35, 12.65]:
		lit.append([Vector3(-23.4, 1.78, uz), Vector3(0.18, 0.02, 1.1), Color(1.0, 0.9, 0.7), 0.8])
	# --- map pass (1.19.0): small clutter in the lounge, games room, library and server room,
	# reception companions, a second projector cart (see WORKLOG)
	set_dress.append([30, Vector3(-10.6, 0.0, 13.6), 90.0]) # lounge rugs: floor dressing now
	set_dress.append([30, Vector3(-6.0, 0.0, 13.6), 90.0])
	var toolbox := PropLibrary.id_of("Toolbox")
	_put(fixed, [
		# Lounge: cushions, mugs on the coffee tables, books by the armchairs
		[cushion, -13.4, 0.0, 15.05, 15.0], [cushion, -13.35, 0.0, 15.8, -20.0], [cushion, -7.0, 0.0, 16.4, 30.0], [cushion, -6.45, 0.0, 16.45, -10.0],
		[mug, -6.10, 0.45, 13.7, 40.0], [mug, -10.45, 0.45, 13.1, 160.0], [book_pile, -9.3, 0.0, 11.6, 25.0], [book_pile, -7.2, 0.0, 15.5, -15.0],
		# Games room: two more bean bags, water and kit bags
		[bean_bag, 2.9, 0.0, 13.9, 8.0], [bean_bag, 4.0, 0.0, 14.1, -6.0], [bottle, 3.2, 0.5, 10.35, 0.0], [bottle, 1.6, 0.0, 13.4, 0.0],
		[bottle, 5.1, 0.0, 14.6, 0.0], [sports_bag, -1.45, 0.0, 12.4, 80.0], [sports_bag, 2.9, 0.0, 15.6, -10.0],
		# Library: books by the shelf wall, mugs on the coffee table, floor cushions
		[book_pile, 13.25, 0.0, 12.0, 20.0], [book_pile, 13.25, 0.0, 14.0, -30.0], [book_pile, 10.1, 0.0, 12.2, 45.0],
		[mug, 7.95, 0.5, 13.5, 10.0], [mug, 8.25, 0.5, 13.5, 100.0], [cushion, 10.85, 0.0, 12.6, 20.0], [cushion, 12.0, 0.0, 13.1, -25.0],
		# Server room: boxes, archive boxes, toolboxes by the tool cart, a third cable spool
		[47, 15.0, 0.0, 15.35, 6.0], [47, 15.0, 0.6, 15.35, -8.0], [47, 15.8, 0.0, 15.4, 3.0], [47, 15.8, 0.6, 15.4, -5.0],
		[47, 19.6, 0.6, -1.45, 7.0], # records room: a stacked box, so its automatic twin no longer lands in the wall
		[archive, 14.5, 0.0, 20.0, 90.0], [archive, 14.5, 0.0, 20.5, 92.0], [archive, 14.5, 0.38, 20.0, 88.0],
		[toolbox, 16.0, 0.0, 23.3, 4.0], [toolbox, 16.7, 0.0, 23.3, -6.0], [135, 20.4, 0.0, 23.46, 0.0],
		# Reception: a second umbrella stand and floor lamp, a third armchair facing the couch
		[umbrella, -1.9, 0.0, -23.48, 0.0], [11, -5.65, 0.0, -18.5, 0.0], [armchair, -3.2, 0.0, -20.0, 270.0],
		# Small meeting room: the projector cart's companion (its automatic twin clipped the wall)
		[124, 16.1, 0.0, -2.65, 90.0]
	])

	return {
		"name": "Office",
		"desc": "A full office floor: lobby, private offices, cubicle rows, meeting rooms, stores, IT, a break room, lounge and lockers.",
		"outside_name": "Office floor",
		"half": 24.0, "seed": 777, "wall_h": 4.0,
		"floor_color": Color(0.42, 0.46, 0.53), "wall_color": Color(0.9, 0.89, 0.86),
		"floor_mat": "carpet", "wall_mat": "plaster",
		"wainscot_color": Color(0.55, 0.6, 0.64), "trim_color": Color(0.17, 0.19, 0.2),
		"sky_top": Color(0.2, 0.3, 0.55), "sky_horizon": Color(0.85, 0.65, 0.5),
		"sun_rot": Vector3(-35, 60, 0), "sun_color": Color(1.0, 0.82, 0.62),
		"prop_spawn": Vector3(0, 1, -20), "hunter_spawn": Vector3(-10, 1, 19.5),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (791 decoys, many small rooms); the game adds 10 s per prop above 4.
		"hunt_time": 185.0,
		"spawn_pairs": [
			[Vector3(0, 1, -20), Vector3(-10, 1, 19.5)],
			[Vector3(0.25, 1, -9.75), Vector3(19.8, 1, 14.9)], # 2 m+ off the racks (map pass 1.19.0)
			[Vector3(-19.5, 1, 14.5), Vector3(15.3, 1, -12.0)], # out of the meeting table's chair ring
			[Vector3(10.5, 1, 14.5), Vector3(-21.5, 1, 12.5)],
		],
		"tints": [
			[Rect2(-14, -16, 28, 26), Color(0.47, 0.51, 0.59), "carpet"], # cubicle farm
			[Rect2(-6.0, -24.0, 12.0, 8.0), Color(0.7, 0.66, 0.6), "tile"], # Reception
			[Rect2(-24.0, -18.0, 48.0, 2.0), Color(0.66, 0.63, 0.58), "tile"], # Corridor
			[Rect2(-24.0, -24.0, 6.0, 6.0), Color(0.5, 0.44, 0.4), "carpet"], # HR office
			[Rect2(-18.0, -24.0, 6.0, 6.0), Color(0.42, 0.46, 0.5), "carpet"], # Interview room
			[Rect2(-12.0, -24.0, 6.0, 6.0), Color(0.46, 0.5, 0.44), "carpet"], # Accounts office
			[Rect2(6.0, -24.0, 6.0, 6.0), Color(0.58, 0.44, 0.3), "wood_floor"], # Director's office
			[Rect2(12.0, -24.0, 6.0, 6.0), Color(0.44, 0.42, 0.5), "carpet"], # Manager's office
			[Rect2(18.0, -24.0, 6.0, 6.0), Color(0.48, 0.5, 0.52), "carpet"], # IT helpdesk
			[Rect2(-19.0, -16.0, 5.0, 6.0), Color(0.48, 0.49, 0.48), "concrete"], # Storage room
			[Rect2(-24.0, -16.0, 5.0, 6.0), Color(0.46, 0.47, 0.46), "concrete"], # Archive room
			[Rect2(-19.0, -10.0, 5.0, 6.0), Color(0.58, 0.6, 0.6), "tile"], # Copy room
			[Rect2(-24.0, -10.0, 5.0, 6.0), Color(0.5, 0.5, 0.48), "concrete"], # Stationery store
			[Rect2(-24.0, -4.0, 10.0, 6.0), Color(0.38, 0.44, 0.52), "carpet"], # Training room
			[Rect2(-19.0, 2.0, 5.0, 6.0), Color(0.58, 0.55, 0.48), "tile"], # Mail room
			[Rect2(-24.0, 2.0, 5.0, 6.0), Color(0.5, 0.52, 0.5), "concrete"], # Cleaner's store
			[Rect2(14.0, -16.0, 10.0, 8.0), Color(0.42, 0.32, 0.26), "carpet"], # Meeting room
			[Rect2(14.0, -8.0, 10.0, 6.0), Color(0.36, 0.4, 0.46), "carpet"], # Small meeting room
			[Rect2(14.0, -2.0, 5.0, 5.0), Color(0.56, 0.6, 0.6), "tile"], # Print room
			[Rect2(19.0, -2.0, 5.0, 10.0), Color(0.48, 0.49, 0.48), "concrete"], # Records room
			[Rect2(14.0, 3.0, 5.0, 2.5), Color(0.4, 0.32, 0.3), "carpet"], # Phone booth A
			[Rect2(14.0, 5.5, 5.0, 2.5), Color(0.3, 0.36, 0.4), "carpet"], # Phone booth B
			[Rect2(14.0, 8.0, 10.0, 6.0), Color(0.46, 0.48, 0.52), "carpet"], # IT office
			[Rect2(-14.0, 10.0, 12.0, 7.0), Color(0.6, 0.47, 0.34), "wood_floor"], # Lounge
			[Rect2(-2.0, 10.0, 8.0, 7.0), Color(0.3, 0.28, 0.46), "carpet"], # Games room
			[Rect2(6.0, 10.0, 8.0, 7.0), Color(0.56, 0.42, 0.3), "wood_floor"], # Library
			[Rect2(-14.0, 17.0, 8.0, 7.0), Color(0.6, 0.62, 0.62), "tile"], # Locker room
			[Rect2(-6.0, 17.0, 8.0, 7.0), Color(0.5, 0.5, 0.49), "concrete"], # Bike store
			[Rect2(2.0, 17.0, 6.0, 7.0), Color(0.64, 0.52, 0.38), "wood_floor"], # Wellness room
			[Rect2(8.0, 17.0, 6.0, 7.0), Color(0.78, 0.8, 0.8), "tile"], # First aid room
		],
		"checker": [
			[Rect2(-24, 8, 10, 8), 1.2, Color(0.85, 0.82, 0.74), Color(0.6, 0.56, 0.48)], # break room
			[Rect2(-24, 16, 10, 8), 0.6, Color(0.9, 0.92, 0.9), Color(0.62, 0.7, 0.74)], # toilets
			[Rect2(14, 14, 10, 10), 1.2, Color(0.34, 0.37, 0.42), Color(0.24, 0.27, 0.31)], # server room raised floor
		],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"solids": solids,
		"fixed_decoys": fixed,
		"floor_marks": marks,
		"wall_panels": panels,
		"lit_panels": lit,
		"set_dressing": set_dress,
		"windows": windows,
		"boundary_openings": boundary_openings,
		"beams": beams,
		"trees": trees,
		"ceiling_lights": ceiling,
		"hang_lights": hang,
		"signs": signs,
		"doorways": doorways,
		"night_lamps": [],
		"room_names": [
			[Rect2(-6.0, -24.0, 12.0, 8.0), "Reception", -1.0, 10.0],
			[Rect2(-24.0, -24.0, 6.0, 6.0), "HR office", -1.0, 10.0],
			[Rect2(-18.0, -24.0, 6.0, 6.0), "Interview room", -1.0, 10.0],
			[Rect2(-12.0, -24.0, 6.0, 6.0), "Accounts office", -1.0, 10.0],
			[Rect2(6.0, -24.0, 6.0, 6.0), "Director's office", -1.0, 10.0],
			[Rect2(12.0, -24.0, 6.0, 6.0), "Manager's office", -1.0, 10.0],
			[Rect2(18.0, -24.0, 6.0, 6.0), "IT helpdesk", -1.0, 10.0],
			[Rect2(-24, -18, 18, 2), "West corridor", -1.0, 10.0],
			[Rect2(6, -18, 18, 2), "East corridor", -1.0, 10.0],
			[Rect2(-19.0, -16.0, 5.0, 6.0), "Storage room", -1.0, 10.0],
			[Rect2(-24.0, -16.0, 5.0, 6.0), "Archive room", -1.0, 10.0],
			[Rect2(-19.0, -10.0, 5.0, 6.0), "Copy room", -1.0, 10.0],
			[Rect2(-24.0, -10.0, 5.0, 6.0), "Stationery store", -1.0, 10.0],
			[Rect2(-24.0, -4.0, 10.0, 6.0), "Training room", -1.0, 10.0],
			[Rect2(-19.0, 2.0, 5.0, 6.0), "Mail room", -1.0, 10.0],
			[Rect2(-24.0, 2.0, 5.0, 6.0), "Cleaner's store", -1.0, 10.0],
			[Rect2(-24.0, 8.0, 10.0, 8.0), "Break room", -1.0, 10.0],
			[Rect2(-24.0, 16.0, 10.0, 4.0), "Men's toilets", -1.0, 10.0],
			[Rect2(-24.0, 20.0, 10.0, 4.0), "Women's toilets", -1.0, 10.0],
			[Rect2(14.0, -16.0, 10.0, 8.0), "Meeting room", -1.0, 10.0],
			[Rect2(14.0, -8.0, 10.0, 6.0), "Small meeting room", -1.0, 10.0],
			[Rect2(14.0, -2.0, 5.0, 5.0), "Print room", -1.0, 10.0],
			[Rect2(19.0, -2.0, 5.0, 10.0), "Records room", -1.0, 10.0],
			[Rect2(14.0, 3.0, 5.0, 2.5), "Phone booth A", -1.0, 10.0],
			[Rect2(14.0, 5.5, 5.0, 2.5), "Phone booth B", -1.0, 10.0],
			[Rect2(14.0, 8.0, 10.0, 6.0), "IT office", -1.0, 10.0],
			[Rect2(14.0, 14.0, 10.0, 10.0), "Server room", -1.0, 10.0],
			[Rect2(-14.0, -16.0, 28.0, 26.0), "Cubicle farm", -1.0, 10.0],
			[Rect2(-14.0, 10.0, 12.0, 7.0), "Lounge", -1.0, 10.0],
			[Rect2(-2.0, 10.0, 8.0, 7.0), "Games room", -1.0, 10.0],
			[Rect2(6.0, 10.0, 8.0, 7.0), "Library", -1.0, 10.0],
			[Rect2(-14.0, 17.0, 8.0, 7.0), "Locker room", -1.0, 10.0],
			[Rect2(-6.0, 17.0, 8.0, 7.0), "Bike store", -1.0, 10.0],
			[Rect2(2.0, 17.0, 6.0, 7.0), "Wellness room", -1.0, 10.0],
			[Rect2(8.0, 17.0, 6.0, 7.0), "First aid room", -1.0, 10.0],
		],
		"lights": [
			[Vector3(19.8, 2.4, 18.0), Color(0.3, 0.75, 1.0), 5.5], # server rack LEDs
			[Vector3(18.4, 1.3, 23.0), Color(0.3, 1.0, 0.45), 3.5],
			[Vector3(0.0, 1.6, 16.2), Color(0.75, 0.4, 1.0), 4.0, 0.7], # arcade glow
			[Vector3(-13.6, 1.5, 16.55), Color(1.0, 0.82, 0.55), 3.5, 0.6], # lounge lamps
			[Vector3(-2.4, 1.5, 10.5), Color(1.0, 0.82, 0.55), 3.5, 0.6],
			[Vector3(6.5, 1.5, 10.5), Color(1.0, 0.82, 0.55), 3.5, 0.6], # library lamp
			[Vector3(-5.65, 1.5, -22.6), Color(1.0, 0.82, 0.55), 3.5, 0.6], # lobby lamp
			[Vector3(2.45, 1.5, 21.4), Color(1.0, 0.8, 0.55), 3.5, 0.55], # wellness lamp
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
	var wain := Color(0.76, 0.7, 0.6)
	var dining := PropLibrary.id_of("Dining Table")
	var wardrobe := PropLibrary.id_of("Wardrobe")
	var nightstand := PropLibrary.id_of("Nightstand")
	var armchair := PropLibrary.id_of("Armchair")
	var stove := PropLibrary.id_of("Stove")
	var kitchen_sink := PropLibrary.id_of("Kitchen Sink")
	var flower_pot := PropLibrary.id_of("Potted Flower")
	var gnome := PropLibrary.id_of("Lawn Gnome")
	var barbecue := PropLibrary.id_of("Barbecue")
	var car := PropLibrary.id_of("Car")
	var bench := PropLibrary.id_of("Bench")
	var stump := PropLibrary.id_of("Tree Stump")
	var arcade := PropLibrary.id_of("Arcade Cabinet")
	var coffee_table := PropLibrary.id_of("Coffee Table")
	var archive := PropLibrary.id_of("Archive Box")
	var planter := PropLibrary.id_of("Planter Box")
	var bird_bath := PropLibrary.id_of("Bird Bath")
	var pot_plant := PropLibrary.id_of("Flower Pot")
	var pail := PropLibrary.id_of("Sand Pail")
	var cooler := PropLibrary.id_of("Cooler")
	var wheelbarrow := PropLibrary.id_of("Wheelbarrow")
	var duck := PropLibrary.id_of("Rubber Duck")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var book_bag := PropLibrary.id_of("Book Bag")
	var easel := PropLibrary.id_of("Art Easel")
	var piano := PropLibrary.id_of("Upright Piano")
	var bike_rack := PropLibrary.id_of("Bike Rack")
	var mop := PropLibrary.id_of("Mop Bucket")
	var ladder := PropLibrary.id_of("Step Ladder")
	var gas := PropLibrary.id_of("Gas Cylinder")
	var sacks := PropLibrary.id_of("Sack Pile")
	var desk_fan := PropLibrary.id_of("Desk Fan")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var shredder := PropLibrary.id_of("Shredder")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var basket := PropLibrary.id_of("Laundry Basket")
	var vacuum := PropLibrary.id_of("Vacuum")
	var teddy := PropLibrary.id_of("Teddy Bear")
	var toy_chest := PropLibrary.id_of("Toy Chest")
	var guitar := PropLibrary.id_of("Guitar Stand")
	var dog_bed := PropLibrary.id_of("Dog Bed")
	var tricycle := PropLibrary.id_of("Tricycle")
	var scooter := PropLibrary.id_of("Scooter")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var tool_cart := PropLibrary.id_of("Tool Cart")
	var juice := PropLibrary.id_of("Juice Bottles")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var chips := PropLibrary.id_of("Chip Bags")
	var pasta := PropLibrary.id_of("Pasta Boxes")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var mini_fridge := PropLibrary.id_of("Mini Fridge")
	var dresser := PropLibrary.id_of("Dresser")
	var mirror := PropLibrary.id_of("Floor Mirror")
	var ironing := PropLibrary.id_of("Ironing Board")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var bicycle := PropLibrary.id_of("Bicycle")
	var stroller := PropLibrary.id_of("Stroller")
	var umbrella := PropLibrary.id_of("Umbrella Stand")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var music_stand := PropLibrary.id_of("Music Stand")
	var snare := PropLibrary.id_of("Snare Drum")
	var mug := PropLibrary.id_of("Mug")
	var book_pile := PropLibrary.id_of("Book Pile")
	var cushion := PropLibrary.id_of("Cushion")
	var shoes := PropLibrary.id_of("Shoe Pair")
	var towels := PropLibrary.id_of("Towel Stack")
	var toaster := PropLibrary.id_of("Toaster")
	var kettle := PropLibrary.id_of("Kettle")
	var pot := PropLibrary.id_of("Cooking Pot")
	var fruit_bowl := PropLibrary.id_of("Fruit Bowl")
	var vase := PropLibrary.id_of("Vase")
	var walls: Array = [
		# Central hall walls: 2 m doors at z -4..-2, and on the east side at z 6..8 (both floors). The
		# west side had that second door too, into the side of the stairs: walled up in 1.21.0.
		Vector4(2, -7, 0.4, 6), Vector4(2, 2, 0.4, 8), Vector4(2, 9, 0.4, 2),
		Vector4(-2, -7, 0.4, 6), Vector4(-2, 4, 0.4, 12),
	]
	var blocks: Array = []
	var platforms: Array = []
	var ramps: Array = []
	var fixed: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var solids: Array = []
	var doorways: Array = []
	var lights: Array = []
	var ceiling: Array = []
	var trees: Array = []
	var signs: Array = []
	var dressing: Array = []

	# --- outer shell, split around the windows so every pane looks at the real outside
	var north_holes: Array = [[-9.5, 2.4, 4.2, 5.6], [-5.0, 2.4, 4.2, 5.6], [0.0, 2.0, 4.2, 5.6],
		[5.0, 2.4, 4.2, 5.6], [9.0, 2.4, 4.2, 5.6], [10.5, 1.8, 1.2, 2.6]]
	# Back door from the hall: the props' lobby is on the back lawn (no room is big enough for the
	# spawn ring since the rooms were right-sized).
	_wall_with_openings(walls, solids, panels, "x", -10.0, -12.0, 12.0, 0.4, 0.0, 6.6, north_holes + [[0.0, 1.6, 0.0, 2.3]],
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "x", -10.0, north_holes)
	var east_holes: Array = [[-6.4, 2.8, 1.2, 2.6], [-1.5, 2.2, 1.2, 2.6], [4.8, 2.0, 1.25, 2.55],
		[-7.0, 2.2, 4.2, 5.6], [-2.0, 2.2, 4.2, 5.6], [5.0, 2.2, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "z", 12.0, -10.0, 10.0, 0.4, 0.0, 6.6, east_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "z", 12.0, east_holes)
	var west_n_holes: Array = [[-6.6, 2.6, 1.2, 2.5], [-7.0, 2.2, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "z", -12.0, -10.0, -2.0, 0.4, 0.0, 6.6, west_n_holes,
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "z", -12.0, west_n_holes)
	var west_s_holes: Array = [[4.0, 1.4, 1.6, 2.4], [8.0, 1.6, 1.2, 2.4], [4.0, 1.6, 4.2, 5.6], [8.0, 1.8, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "z", -12.0, 2.0, 10.0, 0.4, 0.0, 6.6, west_s_holes,
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "z", -12.0, west_s_holes)
	# Garden double door: a 2 m x 2.3 m opening with real wall on both sides (was a 4 m gap).
	var west_door_win: Array = [[-1.0, 2.0, 4.2, 5.6]]
	var west_door_holes: Array = west_door_win + [[0.0, 2.0, 0.0, 2.3]]
	_wall_with_openings(walls, solids, panels, "z", -12.0, -2.0, 2.0, 0.4, 0.0, 6.6, west_door_holes,
		wall, "plaster", 1.0, wain, trim, true)
	_window_row(windows, "z", -12.0, west_door_win)
	var south_w_holes: Array = [[-9.7, 1.4, 1.9, 2.9], [-9.25, 1.6, 4.2, 5.6], [-4.75, 1.6, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, -12.0, -2.0, 0.4, 0.0, 6.6, south_w_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "x", 10.0, south_w_holes)
	var south_a_holes: Array = [[3.0, 1.6, 4.2, 5.6]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, 2.0, 4.0, 0.4, 0.0, 6.6, south_a_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "x", 10.0, south_a_holes)
	var south_b_holes: Array = [[8.5, 1.6, 4.2, 5.6], [10.4, 1.6, 4.2, 5.6], [10.4, 1.6, 1.3, 2.5]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, 7.0, 12.0, 0.4, 0.0, 6.6, south_b_holes,
		wall, "plaster", -1.0, wain, trim, true)
	_window_row(windows, "x", 10.0, south_b_holes)
	var south_door_holes: Array = [[0.0, 2.0, 3.6, 4.6]]
	_wall_with_openings(walls, solids, panels, "x", 10.0, -2.0, 2.0, 0.4, 3.04, 6.6, south_door_holes,
		wall, "plaster", -1.0, wain, trim, false)
	_window_row(windows, "x", 10.0, south_door_holes)
	solids.append([Vector3(5.5, 4.82, 10.0), Vector3(3.0, 3.56, 0.44), wall, "plaster"])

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
	var shed_window: Array = [[-9.4, 1.0, 1.0, 1.8]]
	_wall_with_openings(walls, solids, panels, "z", -16.1, -11.4, -8.1, 0.16, 0.0, 2.4, shed_window,
		shed_col, "wood", 1.0, wain, trim, false)
	_window_row(windows, "z", -16.1, shed_window)
	blocks.append({"r": Vector4(-19.8, -8.1, 1.4, 0.16), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-17.0, -8.1, 1.8, 0.16), "h": 2.4, "color": shed_col})
	blocks.append({"r": Vector4(-19.9, -9.75, 0.5, 2.4), "h": 0.85, "color": wood_dark}) # shed bench
	# Raised vegetable beds and the south flower bed.
	blocks.append({"r": Vector4(-19.0, -5.2, 3.0, 1.4), "h": 0.3, "color": Color(0.33, 0.24, 0.16)})
	blocks.append({"r": Vector4(-19.0, -2.6, 3.0, 1.4), "h": 0.3, "color": Color(0.33, 0.24, 0.16)})
	blocks.append({"r": Vector4(-16.9, 11.35, 7.6, 0.8), "h": 0.35, "color": stone})
	# Two trees hide the boundary wall and give the garden some height (real trees since 1.21.0).
	trees.append([Vector3(-19.8, 0, 3.0), 6.5])
	trees.append([Vector3(-16.3, 0, 9.9), 6.0])

	var garage_side: Array = [[13.5, 2.0, 1.0, 1.8]]
	var garage_wall := Color(0.74, 0.72, 0.68)
	_wall_with_openings(walls, solids, panels, "z", -8.0, 10.0, 17.0, 0.3, 0.0, 3.3, [],
		garage_wall, "concrete", 1.0, wain, trim, false)
	_wall_with_openings(walls, solids, panels, "z", 8.0, 10.0, 17.0, 0.3, 0.0, 3.3, garage_side,
		garage_wall, "concrete", -1.0, wain, trim, false)
	_window_row(windows, "z", 8.0, garage_side)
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
	platforms.append({"r": Vector4(0, 13.76, 16.6, 7.08), "y": 3.40, "t": 0.26, "color": Color(0.4, 0.4, 0.42)})
	platforms.append({"r": Vector4(-18.3, -9.75, 4.8, 3.6), "y": 2.48, "t": 0.18, "color": Color(0.32, 0.26, 0.22)})

	# --- shallow pitched roof over the flat slab (slopes, ridge and stepped gable ends)
	ramps.append({"pos": Vector3(0, 8.175, 5.45), "size": Vector3(25.8, 0.24, 11.2),
		"rot": Vector3(12.7, 0, 0), "color": Color(0.44, 0.42, 0.4), "mat": "asphalt"})
	ramps.append({"pos": Vector3(0, 8.175, -5.45), "size": Vector3(25.8, 0.24, 11.2),
		"rot": Vector3(-12.7, 0, 0), "color": Color(0.44, 0.42, 0.4), "mat": "asphalt"})
	panels.append([Vector3(0, 9.42, 0), Vector3(25.9, 0.16, 0.34), Color(0.24, 0.23, 0.22), "painted_metal"])
	panels.append([Vector3(0, 6.93, 10.97), Vector3(25.9, 0.14, 0.16), Color(0.24, 0.23, 0.22), "metal"])
	panels.append([Vector3(0, 6.93, -10.97), Vector3(25.9, 0.14, 0.16), Color(0.24, 0.23, 0.22), "metal"])
	for dp: Vector2 in [Vector2(12.26, 10.26), Vector2(-12.26, 10.26), Vector2(12.26, -10.26), Vector2(-12.26, -10.26)]:
		panels.append([Vector3(dp.x, 3.35, dp.y), Vector3(0.09, 6.5, 0.09), Color(0.26, 0.27, 0.27), "metal"])
	for gr in range(10):
		var gy := 6.9 + float(gr) * 0.25
		var gw := 21.2 * (9.4 - (gy + 0.125)) / 2.45
		panels.append([Vector3(12.23, gy + 0.125, 0), Vector3(0.1, 0.25, gw), wall, "plaster"])
		panels.append([Vector3(-12.23, gy + 0.125, 0), Vector3(0.1, 0.25, gw), wall, "plaster"])
	panels.append([Vector3(12.24, 7.7, 0), Vector3(0.06, 0.55, 0.7), Color(0.16, 0.18, 0.18), "painted_metal"])
	panels.append([Vector3(-12.24, 7.7, 0), Vector3(0.06, 0.55, 0.7), Color(0.16, 0.18, 0.18), "painted_metal"])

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

	# --- interior layout (map prop rework): the four big rooms per floor are split into real-sized
	# rooms along shared wall lines; each partition carries its doors for both floors.
	_wall_openings(walls, solids, "x", -4.5, -12.0, -2.0, 0.2, 0.0, 6.6, [[-9.75, 1.4, 0.0, 2.3], [-3.25, 1.4, 0.0, 2.3], [-9.75, 1.4, 3.4, 5.7], [-3.25, 1.4, 3.4, 5.7]], wall, "plaster") # W1
	_wall_openings(walls, solids, "z", -6.5, -10.0, -4.5, 0.2, 0.0, 6.6, [[-7.25, 1.4, 0.0, 2.3], [-7.25, 1.4, 3.4, 5.7]], wall, "plaster") # W2
	_wall_openings(walls, solids, "z", -7.5, -4.5, 2.0, 0.2, 0.0, 6.6, [], wall, "plaster") # W3
	_wall_openings(walls, solids, "z", -4.5, -4.5, 2.0, 0.2, 0.0, 6.6, [[-3.0, 1.4, 0.0, 2.3], [0.25, 1.4, 0.0, 2.3], [-3.0, 1.4, 3.4, 5.7], [0.25, 1.4, 3.4, 5.7]], wall, "plaster") # W4
	_wall_openings(walls, solids, "x", -1.5, -7.5, -4.5, 0.2, 0.0, 6.6, [], wall, "plaster") # W5
	_wall_openings(walls, solids, "x", 2.0, -12.0, -2.0, 0.2, 0.0, 6.6, [[-10.0, 1.4, 0.0, 2.3], [-3.25, 1.4, 0.0, 2.3], [-10.0, 1.4, 3.4, 5.7], [-3.25, 1.4, 3.4, 5.7]], wall, "plaster") # W6
	_wall_openings(walls, solids, "z", -8.5, 2.1, 6.0, 0.2, 0.0, 6.6, [[2.9, 1.4, 0.0, 2.3]], wall, "plaster") # W7
	_wall_openings(walls, solids, "x", 6.0, -12.0, -2.0, 0.2, 0.0, 6.6, [[-3.25, 1.4, 0.0, 2.3], [-3.25, 1.4, 3.4, 5.7]], wall, "plaster") # W8
	_wall_openings(walls, solids, "z", -6.5, 6.0, 10.0, 0.2, 0.0, 6.6, [[8.0, 1.4, 0.0, 2.3], [8.0, 1.4, 3.4, 5.7]], wall, "plaster") # W9
	_wall_openings(walls, solids, "x", -4.5, 2.0, 12.0, 0.2, 0.0, 6.6, [[4.25, 1.4, 0.0, 2.3], [7.75, 1.4, 0.0, 2.3], [10.5, 1.4, 0.0, 2.3], [4.25, 1.4, 3.4, 5.7], [7.75, 1.4, 3.4, 5.7], [10.5, 1.4, 3.4, 5.7]], wall, "plaster") # E1
	_wall_openings(walls, solids, "z", 6.5, -10.0, -4.5, 0.2, 0.0, 6.6, [[-7.25, 1.4, 0.0, 2.3]], wall, "plaster") # E2
	_wall_openings(walls, solids, "z", 9.0, -4.5, 2.0, 0.2, 0.0, 6.6, [[-1.25, 1.4, 0.0, 2.3], [-1.25, 1.4, 3.4, 5.7]], wall, "plaster") # E3
	_wall_openings(walls, solids, "x", 2.0, 2.0, 12.0, 0.2, 0.0, 6.6, [[3.0, 1.4, 0.0, 2.3], [3.0, 1.4, 3.4, 5.7], [8.0, 1.4, 3.4, 5.7]], wall, "plaster") # E4
	_wall_openings(walls, solids, "z", 7.0, 2.0, 10.0, 0.2, 0.0, 6.6, [[8.25, 1.4, 0.0, 2.3], [8.25, 1.4, 3.4, 5.7]], wall, "plaster") # E5
	_wall_openings(walls, solids, "x", 5.5, 2.0, 7.0, 0.2, 0.0, 6.6, [[4.5, 1.4, 0.0, 2.3], [4.5, 1.4, 3.4, 5.7]], wall, "plaster") # E6
	_wall_openings(walls, solids, "x", 7.0, 7.1, 12.0, 0.2, 0.0, 6.6, [[8.3, 2.4, 0.0, 3.4]], wall, "plaster") # E7
	_wall_openings(walls, solids, "z", 9.5, 7.0, 10.0, 0.2, 0.0, 6.6, [[8.4, 1.4, 0.0, 2.3], [8.4, 1.4, 3.4, 5.7]], wall, "plaster") # E8
	# Upstairs there is a door at x 8; the wall under it is solid, so it carries the panels through.
	_wall_sill_trim(panels, "x", 2.0, 7.3, 8.7, 3.4, 0.2, 1.0, wain, trim)
	_wall_sill_trim(panels, "x", 2.0, 7.3, 8.7, 3.4, 0.2, -1.0, wain, trim)
	for dt: Array in [
			["x", -4.5, -9.75, 0.0], ["x", -4.5, -3.25, 0.0], ["x", -4.5, -9.75, 3.4], ["x", -4.5, -3.25, 3.4],
			["z", -6.5, -7.25, 0.0], ["z", -6.5, -7.25, 3.4], ["z", -4.5, -3.0, 0.0], ["z", -4.5, 0.25, 0.0],
			["z", -4.5, -3.0, 3.4], ["z", -4.5, 0.25, 3.4], ["x", 2.0, -10.0, 0.0], ["x", 2.0, -3.25, 0.0],
			["x", 2.0, -10.0, 3.4], ["x", 2.0, -3.25, 3.4], ["z", -8.5, 2.9, 0.0], ["x", 6.0, -3.25, 0.0],
			["x", 6.0, -3.25, 3.4], ["z", -6.5, 8.0, 0.0], ["z", -6.5, 8.0, 3.4], ["x", -4.5, 4.25, 0.0],
			["x", -4.5, 7.75, 0.0], ["x", -4.5, 10.5, 0.0], ["x", -4.5, 4.25, 3.4], ["x", -4.5, 7.75, 3.4],
			["x", -4.5, 10.5, 3.4], ["z", 6.5, -7.25, 0.0], ["z", 9.0, -1.25, 0.0], ["z", 9.0, -1.25, 3.4],
			["x", 2.0, 3.0, 0.0], ["x", 2.0, 3.0, 3.4], ["x", 2.0, 8.0, 3.4], ["z", 7.0, 8.25, 0.0],
			["z", 7.0, 8.25, 3.4], ["x", 5.5, 4.5, 0.0], ["x", 5.5, 4.5, 3.4], ["z", 9.5, 8.4, 0.0],
			["z", 9.5, 8.4, 3.4]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)

	# --- built-in furniture: counters, shelving, stands (fronts are added by MapDetail)
	blocks.append({"r": Vector4(-11.0, -9.5, 1.6, 0.6), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-11.5, -7.6, 0.6, 3.2), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-8.5, -9.5, 1.8, 0.6), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-9.2, -6.8, 1.6, 0.8), "h": 0.92, "color": desk, "mat": "wood"})
	blocks.append({"r": Vector4(-11.55, -2.45, 0.5, 2.0), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-6.35, -4.15, 2.1, 0.5), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-7.15, -3.0, 0.5, 1.8), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-6.35, -1.85, 2.1, 0.5), "h": 0.9, "color": Color(0.6, 0.48, 0.36), "mat": "wood"})
	blocks.append({"r": Vector4(-4.7, 6.35, 1.4, 0.5), "h": 0.5, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(8.5, -9.575, 2.2, 0.45), "h": 0.55, "color": wood, "mat": "wood"})
	blocks.append({"r": Vector4(6.2, 1.65, 3.0, 0.5), "h": 1.05, "color": Color(0.62, 0.38, 0.3), "mat": "painted"})
	for sy: float in _shelf_unit(solids, Vector4(6.625, 3.75, 0.55, 3.2), 1.6, 4, METAL_SHELF, "metal"):
		if sy > 1.5:
			continue
		for k in 4: # look-alike boxes on the boards, a gap left on each
			if (k + int(sy * 10.0)) % 4 != 0:
				dressing.append([archive if k % 2 == 0 else 13, Vector3(6.62, sy, 2.55 + float(k) * 0.8), 88.0])
	blocks.append({"r": Vector4(18.5, -3.0, 0.9, 0.9), "h": 0.3, "color": stone, "mat": "concrete"})
	blocks.append({"r": Vector4(14.85, 15.05, 3.9, 0.2), "h": 1.3, "color": fence, "mat": "wood"})
	blocks.append({"r": Vector4(16.6, -10.5, 6.0, 0.8), "h": 1.8, "color": Color(0.18, 0.34, 0.17), "mat": "grass"})
	blocks.append({"r": Vector4(0.0, -20.5, 0.8, 4.6), "h": 1.8, "color": Color(0.18, 0.34, 0.17), "mat": "grass"})
	solids.append([Vector3(-6.35, 3.85, -4.175), Vector3(2.1, 0.9, 0.45), Color(0.6, 0.48, 0.36), "wood"])
	solids.append([Vector3(-7.175, 3.85, -3.0), Vector3(0.45, 0.9, 1.9), Color(0.6, 0.48, 0.36), "wood"])
	solids.append([Vector3(-6.35, 3.85, -1.825), Vector3(2.1, 0.9, 0.45), Color(0.6, 0.48, 0.36), "wood"])
	solids.append([Vector3(-10.35, 3.65, 6.45), Vector3(1.2, 0.5, 0.6), Color(0.92, 0.9, 0.86), "fabric"])
	solids.append([Vector3(5.5, 3.65, 1.65), Vector3(1.8, 0.5, 0.5), wood, "wood"])

	# --- hand-placed rooms (map prop rework): anchors against the walls, companions beside them,
	# clutter on every surface; door lanes kept 1.3 m clear on both floors.
	# Kitchen: L counter with the stove and sink, fridge at the end, island with stools
	_put(fixed, [
		[stove, -9.8, 0.0, -9.41, 0.0], [5, -7.08, 0.0, -9.37, 0.0], [kitchen_sink, -8.5, 0.92, -9.5, 0.0], [53, -7.85, 0.92, -9.48, 0.0],
		[kettle, -9.2, 0.92, -9.45, -10.5], [toaster, -10.6, 0.92, -9.52, 8.6], [101, -11.2, 0.92, -9.6, 91.9], [101, -11.5, 0.92, -9.35, 10.0],
		[12, -11.53, 0.92, -8.6, 90.0], [fruit_bowl, -11.5, 0.92, -7.6, 0.0], [pot, -11.5, 0.92, -7.05, 10.4], [flower_pot, -11.5, 0.92, -6.45, 0.0],
		[pot, -10.0, 0.96, -9.6, -15.7], [pot, -9.6, 0.96, -9.25, -5.2], [mug, -9.75, 0.92, -6.95, 177.5], [mug, -9.45, 0.92, -6.62, 24.1],
		[mug, -8.65, 0.92, -6.9, -117.7], [juice, -9.1, 0.92, -6.9, 83.9], [101, -8.75, 0.92, -6.6, -12.8], [20, -9.67, 0.0, -7.58, 23.0],
		[20, -9.16, 0.0, -7.73, 20.8], [20, -8.58, 0.0, -7.56, -27.0], [6, -6.93, 0.0, -5.65, 262.4], [recycle, -6.94, 0.0, -4.95, 274.4],
		[mop, -11.45, 0.0, -4.98, 20.0]
	])
	# Dining room: six-seat table, sideboard and a tall plant
	_put(fixed, [
		[dining, -4.1, 0.0, -8.25, 0.0], [19, -4.6, 0.0, -9.1, 17.0], [19, -3.6, 0.0, -9.1, 7.1], [19, -4.6, 0.0, -7.4, 192.0],
		[19, -3.6, 0.0, -7.35, 167.5], [19, -5.45, 0.0, -8.25, 83.3], [19, -2.75, 0.0, -8.25, 271.2], [vase, -4.1, 0.8, -8.25, 0.0],
		[fruit_bowl, -3.6, 0.8, -8.4, 0.0], [mug, -4.75, 0.8, -8.0, -84.0], [mug, -3.35, 0.8, -8.05, 42.8], [vase, -4.65, 0.8, -8.5, 26.5],
		[7, -6.12, 0.0, -5.4, 90.0], [book_pile, -6.12, 0.9, -5.75, 90.0], [mug, -6.1, 0.9, -5.38, 108.1], [mug, -6.17, 0.9, -5.18, 112.1],
		[vase, -6.12, 0.9, -4.95, 0.0], [15, -2.55, 0.0, -9.47, 0.0], [11, -6.15, 0.0, -9.55, 0.0]
	])
	# Utility room: washers and dryer on the party wall, sink, ironing board, garden-door shoes
	_put(fixed, [
		[21, -7.96, 0.0, -3.95, 270.0], [21, -7.96, 0.0, -3.2, 270.0], [21, -7.96, 0.0, -2.45, 270.0], [detergent, -7.91, 0.9, -4.07, 12.6],
		[detergent, -7.88, 0.9, -3.05, -5.5], [towels, -7.96, 0.9, -2.45, 277.9], [basket, -7.89, 0.0, -1.6, 279.5], [basket, -7.89, 0.0, -1.0, 258.1],
		[26, -7.88, 0.0, -0.15, 270.0], [ironing, -7.83, 0.0, 1.2, 270.0], [mop, -11.45, 0.0, -4.0, 15.0], [vacuum, -10.85, 0.0, -4.15, 0.0],
		[detergent, -11.55, 0.9, -3.15, 104.6], [towels, -11.55, 0.9, -2.5, 90.8], [towels, -11.55, 1.2, -2.5, 86.2], [basket, -11.55, 0.9, -1.85, 2.1],
		[shoes, -11.55, 0.0, 1.3, 92.0], [shoes, -11.18, 0.0, 1.28, 74.9], [shoes, -11.55, 0.0, 1.72, 100.0], [umbrella, -10.95, 0.0, 1.7, 90.0]
	])
	# Pantry: U of counter-height shelving, stock on the shelves above
	_put(fixed, [
		[32, -7.15, 0.9, -4.18, -5.6], [32, -6.79, 0.9, -4.18, -5.0], [32, -6.43, 0.9, -4.18, -5.5], [pasta, -5.85, 0.9, -4.2, 5.8],
		[33, -7.15, 0.9, -3.5, 0.0], [33, -7.15, 0.9, -2.88, 0.0], [juice, -7.16, 0.9, -2.34, 90.0], [chips, -7.0, 0.9, -1.84, 1.2],
		[chips, -6.32, 0.9, -1.84, 3.8], [toaster, -5.62, 0.9, -1.85, -6.1], [water_pack, -4.85, 0.0, -4.15, 5.0], [water_pack, -4.85, 0.37, -4.15, 6.8],
		[sacks, -4.87, 0.0, -1.96, 90.0]
	])
	# WC
	_put(fixed, [
		[25, -7.02, 0.0, 0.4, 90.0], [26, -6.3, 0.0, -1.12, 0.0], [loo_roll, -7.2, 0.0, 1.55, -2.8], [loo_roll, -7.2, 0.45, 1.55, 13.3],
		[loo_roll, -6.82, 0.0, 1.62, -3.1], [6, -6.95, 0.0, -1.05, 0.7], [15, -5.0, 0.0, 1.55, 0.0]
	])
	# Back passage: coat rack and shoes, a console between the pantry and WC doors
	_put(fixed, [
		[7, -4.12, 0.0, -1.65, 90.0], [vase, -4.12, 0.9, -1.95, 0.0], [book_pile, -4.1, 0.9, -1.35, -18.0], [coat_rack, -2.48, 0.0, -0.4, 270.0],
		[shoes, -2.4, 0.0, -1.75, 281.5], [shoes, -2.42, 0.0, -1.33, 268.0], [shoes, -2.4, 0.0, 0.24, 290.4], [umbrella, -4.2, 0.0, 1.5, 0.0]
	])
	# Bathroom: bath under the window wall, toilet and basin, laundry basket
	_put(fixed, [
		[24, -10.92, 0.0, 5.47, 0.0], [25, -11.42, 0.0, 3.2, 90.0], [26, -8.88, 0.0, 4.92, 270.0], [loo_roll, -11.6, 0.0, 2.4, 3.0],
		[loo_roll, -11.6, 0.45, 2.4, 0.8], [loo_roll, -11.25, 0.0, 2.36, 8.3], [basket, -8.95, 0.0, 5.55, 13.0], [20, -11.5, 0.0, 4.15, 8.0], [towels, -11.5, PropLibrary.size(20).y, 4.15, 12.0],
		[towels, -8.95, 0.48, 5.55, 102.5], [6, -9.0, 0.0, 4.3, -0.2], [detergent, -8.95, 1.0, 4.92, 270.0], [towels, -8.95, 0.78, 5.55, 100.0]
	])
	# Playroom: toy chests, rug with toys, bean bags and a low bookshelf
	_put(fixed, [
		[28, -8.2, 0.0, 4.5, 90.0], [toy_chest, -7.45, 0.0, 5.53, 180.0], [toy_chest, -4.55, 0.0, 5.53, 180.0], [30, -5.9, 0.0, 4.75, 0.0],
		[bean_bag, -7.55, 0.0, 4.22, -4.1], [bean_bag, -4.55, 0.0, 4.3, -4.1], [teddy, -7.45, 0.62, 5.53, 186.4], [teddy, -4.45, 0.62, 5.53, 184.4],
		[teddy, -6.5, 0.06, 4.5, 30.0], [4, -5.4, 0.06, 4.45, 0.0], [45, -5.95, 0.06, 5.1, 0.0], [book_pile, -6.5, 0.06, 5.15, -27.9],
		[book_pile, -5.15, 0.06, 5.08, -1.4], [cushion, -4.55, 0.5, 4.3, -19.0], [book_pile, -5.95, 0.06, 4.1, 5.0], [bean_bag, -6.6, 0.0, 2.65, 15.0]
	])
	# Kids' bedroom: bed by the window wall, desk under the playroom wall, wardrobe
	_put(fixed, [
		[23, -10.97, 0.0, 7.15, 90.0], [nightstand, -11.53, 0.0, 8.62, 90.0], [29, -11.53, 0.62, 8.62, 0.0], [wardrobe, -7.65, 0.0, 9.45, 180.0],
		[43, -8.7, 0.0, 6.43, 0.0], [73, -8.73, 0.0, 7.1, 163.1], [pencil_cup, -8.4, 0.75, 6.43, 17.8], [pencil_cup, -8.8, 0.75, 6.48, 0.0],
		[29, -9.1, 0.75, 6.43, 0.0], [teddy, -11.2, 0.75, 6.7, 75.9], [30, -9.15, 0.0, 8.3, 0.0], [teddy, -9.4, 0.06, 8.6, 203.2],
		[book_bag, -9.6, 0.0, 9.55, 163.5], [basket, -11.45, 0.0, 9.45, -15.0], [shoes, -10.4, 0.0, 9.55, 181.6], [teddy, -10.6, 0.75, 7.6, 60.0],
		[book_pile, -9.6, 0.0, 6.35, 20.0], [mug, -9.6, 0.22, 6.35, 35.0], [shoes, -10.75, 0.0, 8.55, 100.0], [shoes, -10.85, 0.0, 9.55, 170.0]
	])
	# Snug: couch facing the TV stand, armchair, dog bed
	_put(fixed, [
		[27, -4.7, 0.5, 6.38, 0.0], [10, -4.3, 0.0, 9.32, 180.0], [armchair, -5.85, 0.0, 9.3, 180.0], [11, -2.75, 0.0, 9.45, 0.0],
		[dog_bed, -5.95, 0.0, 6.55, -1.6], [cushion, -2.75, 0.0, 8.95, 21.5], [cushion, -2.75, 0.16, 8.95, -10.3], [cushion, -2.8, 0.0, 8.35, 25.0]
	])
	# Home office: two desks under the north wall, filing run, printer cabinet, archive stack
	_put(fixed, [
		[43, 3.0, 0.0, -9.47, 0.0], [43, 4.25, 0.0, -9.47, 0.0], [14, 2.95, 0.0, -8.63, 202.3], [14, 4.3, 0.0, -8.58, 132.5],
		[18, 3.0, 0.75, -9.57, 0.0], [18, 4.25, 0.75, -9.57, 0.0], [desk_fan, 2.58, 0.75, -9.42, 16.0], [mug, 3.42, 0.75, -9.35, 173.5],
		[mug, 4.7, 0.75, -9.35, 63.4], [pencil_cup, 3.83, 0.75, -9.57, 0.0], [17, 2.53, 0.0, -7.6, 90.0], [binders, 2.53, 1.3, -7.6, 75.3],
		[17, 2.53, 0.0, -7.05, 90.0], [binders, 2.53, 1.3, -7.05, 77.3], [17, 2.53, 0.0, -6.5, 90.0], [binders, 2.53, 1.3, -6.5, 84.9],
		[28, 6.2, 0.0, -9.25, 270.0], [7, 5.65, 0.0, -4.88, 180.0], [16, 5.65, 0.9, -4.88, 180.0], [shredder, 6.12, 0.0, -5.65, 270.0],
		[archive, 2.5, 0.0, -4.97, 3.3], [archive, 2.5, 0.38, -4.97, -0.6], [archive, 2.5, 0.0, -5.45, -2.1]
	])
	# Den: TV on a low sideboard, couch, coffee table on a rug, two armchairs
	_put(fixed, [
		[27, 8.5, 0.55, -9.58, 0.0], [vase, 7.62, 0.55, -9.58, 0.0], [book_pile, 9.35, 0.55, -9.58, -14.2], [10, 9.5, 0.0, -7.4, 180.0],
		[30, 9.5, 0.0, -8.55, 0.0], [coffee_table, 9.5, 0.06, -8.6, 0.0], [mug, 9.15, 0.56, -8.7, 132.7], [mug, 9.8, 0.56, -8.45, 40.6],
		[book_pile, 9.5, 0.56, -8.7, 8.8], [armchair, 11.3, 0.0, -8.4, 270.4], [armchair, 7.6, 0.0, -8.55, 84.9], [11, 11.5, 0.0, -9.5, 0.0],
		[28, 6.8, 0.0, -9.27, 90.0], [dog_bed, 11.35, 0.0, -6.4, 5.6], [cushion, 10.95, 0.0, -7.2, -11.7], [mug, 9.9, 0.56, -8.8, 160.0],
		[book_pile, 9.35, 0.77, -9.58, 25.0], [cushion, 8.2, 0.0, -6.75, 20.0], [cushion, 10.95, 0.16, -7.2, 50.0]
	])
	# Living room: couch facing the fireplace, armchairs either side, TV on the mantel
	_put(fixed, [
		[27, 6.2, 1.05, 1.6, 180.0], [vase, 5.05, 1.05, 1.6, 0.0], [vase, 7.35, 1.05, 1.6, 0.0], [10, 6.2, 0.0, -1.6, 0.0],
		[30, 6.2, 0.0, -0.4, 0.0], [coffee_table, 6.2, 0.06, -0.45, 0.0], [bottle, 5.95, 0.56, -0.5, -5.2], [mug, 6.45, 0.56, -0.35, -129.1],
		[mug, 6.53, 0.56, -0.63, -95.0], [armchair, 4.4, 0.0, 0.55, 87.8], [armchair, 8.0, 0.0, 0.55, 275.8], [11, 3.95, 0.0, 1.6, 0.0],
		[28, 2.45, 0.0, 0.42, 90.0], [28, 8.7, 0.0, -3.4, 270.0], [7, 2.48, 0.0, -0.9, 90.0], [book_pile, 2.48, 0.9, -1.2, 5.7],
		[flower_pot, 2.48, 0.9, -0.6, 0.0], [7, 6.0, 0.0, -4.12, 0.0], [vase, 5.7, 0.9, -4.12, 0.0], [fruit_bowl, 6.25, 0.9, -4.12, 0.0],
		[15, 7.65, 0.0, -2.3, 0.0], [cushion, 4.85, 0.0, -1.6, -15.3], [cushion, 4.85, 0.16, -1.6, -6.2], [mug, 2.48, 1.12, -1.2, 115.0],
		[mug, 6.52, 0.9, -4.12, 200.0], [cushion, 4.85, 0.32, -1.6, 35.0]
	])
	# Music room: upright piano, guitar stands, music stands and snare drums
	_put(fixed, [
		[piano, 10.45, 0.0, 1.47, 180.0], [20, 10.45, 0.0, 0.6, 9.2], [guitar, 9.65, 0.0, 0.15, 29.9], [guitar, 11.5, 0.0, 0.3, 264.3],
		[guitar, 11.5, 0.0, -0.8, 264.6], [music_stand, 10.85, 0.0, -0.2, 200.0], [music_stand, 11.5, 0.0, -3.0, 261.7], [snare, 11.5, 0.0, -2.2, -14.9],
		[snare, 11.5, 0.0, -1.62, -16.6], [book_pile, 10.0, 1.25, 1.47, 1.9], [vase, 10.95, 1.25, 1.47, 0.0], [snare, 10.95, 0.0, -1.9, 20.0]
	])
	# Storage room: metal shelving with boxes, suitcases and the step ladder
	_put(fixed, [
		[47, 5.9, 0.0, 2.55, 2.2], [47, 5.9, 0.6, 2.55, 1.4], [47, 5.88, 0.0, 3.32, 4.6], [archive, 5.95, 0.0, 4.15, 4.2],
		[archive, 5.95, 0.38, 4.15, 10.9], [archive, 5.95, 0.0, 4.65, 0.9], [archive, 6.62, 1.6, 3.4, 83.1], [archive, 6.62, 1.6, 4.4, 87.9],
		[ladder, 4.3, 0.0, 2.4, 90.0], [sports_bag, 2.45, 0.0, 4.3, 82.9], [sports_bag, 2.45, 0.0, 4.95, 81.0], [vacuum, 2.42, 0.0, 3.65, 90.0]
	])
	# Mudroom: bench and shoes by the garage door, coat racks, shoe cabinet
	_put(fixed, [
		[bench, 3.1, 0.0, 9.47, 180.0], [shoes, 2.95, 0.0, 8.75, 177.6], [shoes, 3.35, 0.0, 8.8, 173.8], [shoes, 3.72, 0.0, 8.7, 194.8],
		[coat_rack, 2.48, 0.0, 8.55, 90.0], [coat_rack, 5.55, 0.0, 6.03, 90.0], [umbrella, 5.55, 0.0, 6.85, 0.0], [7, 6.62, 0.0, 6.35, 270.0],
		[shoes, 6.62, 0.9, 6.1, 268.9], [shoes, 6.62, 0.9, 6.55, 262.3]
	])
	# Guest bedroom: bed on the north wall, wardrobe, dresser under the window
	_put(fixed, [
		[23, 9.5, 0.0, 2.93, 0.0], [nightstand, 7.45, 0.0, 6.4, 90.0], [nightstand, 10.82, 0.0, 2.37, 0.0], [29, 7.45, 0.62, 6.4, 0.0],
		[29, 10.82, 0.62, 2.37, 0.0], [cushion, 9.0, 0.75, 2.65, 3.6], [cushion, 10.0, 0.75, 2.65, -12.9], [wardrobe, 7.46, 0.0, 5.0, 90.0],
		[dresser, 11.47, 0.0, 4.8, 270.0], [book_pile, 11.47, 0.92, 4.5, -7.1], [vase, 11.47, 0.92, 5.1, 0.0], [mirror, 11.59, 0.0, 6.15, 270.0],
		[armchair, 9.8, 0.0, 6.2, 200.0], [basket, 11.45, 0.0, 3.3, -17.3], [sports_bag, 9.1, 0.0, 3.97, -0.5], [sports_bag, 9.85, 0.0, 3.97, 5.6],
		[30, 9.5, 0.0, 4.85, 0.0], [15, 7.45, 0.0, 9.45, 0.0], [cushion, 9.5, 0.75, 3.25, 20.0], [sports_bag, 10.6, 0.0, 3.97, 8.0],
		[book_pile, 11.47, 1.14, 4.5, 80.0], [mug, 11.47, 1.36, 4.5, 100.0]
	])
	# Guest en-suite
	_put(fixed, [
		[25, 11.42, 0.0, 7.55, 270.0], [26, 11.1, 0.0, 9.52, 180.0], [loo_roll, 10.3, 0.0, 7.35, 0.9], [loo_roll, 10.3, 0.45, 7.35, 24.9],
		[loo_roll, 10.7, 0.0, 7.35, 0.9], [towels, 11.5, 0.0, 8.45, 82.2], [towels, 11.5, 0.3, 8.45, 93.1]
	])
	# Hallway: back door at the north end, console, coat rack and shoes by the mudroom door
	_put(fixed, [
		[7, -1.52, 0.0, -7.2, 90.0], [vase, -1.52, 0.9, -7.55, 0.0], [mug, -1.52, 0.9, -6.9, 9.1], [15, -1.4, 0.0, -8.9, 0.0],
		[15, 1.45, 0.0, -1.4, 0.0], [coat_rack, 1.52, 0.0, 4.6, 270.0], [shoes, 1.55, 0.0, 5.3, 257.0], [shoes, 1.5, 0.0, 5.78, 294.1],
		[shoes, 1.55, 0.0, 3.85, 263.4], [bench, 1.45, 0.0, 2.5, 270.0], [umbrella, 1.55, 0.0, 1.3, 270.0], [15, 1.4, 0.0, -9.35, 0.0]
	])
	# Garage: car, workbench and shelf stock, tyres, bikes, boxes, bins by the door
	_put(fixed, [
		[50, -7.2, 0.95, 11.6, 88.9], [13, -7.3, 0.95, 12.5, 0.0], [13, -7.3, 0.95, 12.95, 0.0],
		[13, -6.95, 0.95, 12.75, 0.0], [50, -7.2, 0.95, 15.4, 91.2], [2, -5.5, 0.0, 10.63, 0.0], [2, -4.62, 0.0, 10.63, 0.0],
		[gas, -3.95, 0.0, 10.38, 0.0], [ladder, -3.3, 0.0, 10.7, 0.0], [tool_cart, -6.45, 0.0, 10.6, 0.0], [54, -2.85, 0.0, 10.75, 0.0],
		[47, -7.4, 0.0, 16.47, -4.6], [47, -7.4, 0.6, 16.45, 6.0], [47, -6.65, 0.0, 16.47, -2.4], [47, -6.62, 0.6, 16.45, -6.0],
		[wheelbarrow, -5.5, 0.0, 16.5, 0.0], [9, -4.35, 0.0, 16.4, 2.0], [9, -4.35, 0.3, 16.4, -5.6], [9, -4.35, 0.6, 16.4, 0.8],
		[9, -3.5, 0.0, 16.4, 0.0], [cooler, 6.6, 0.0, 16.56, -3.3], [47, 7.45, 0.0, 16.45, -1.8], [6, 4.6, 0.0, 16.5, 7.3],
		[recycle, 5.3, 0.0, 16.5, 2.9], [bicycle, 6.72, 0.0, 12.1, 92.0], [bicycle, 7.4, 0.0, 12.1, 88.0], [13, 7.4, 1.1, 13.5, 0.0],
		[13, 7.4, 1.1, 13.9, 0.0], [50, 7.4, 1.1, 14.6, 90.0], [1, 7.4, 1.1, 15.5, 4.8]
	])
	# Library: bookshelf wall, reading pair under the window, globe
	_put(fixed, [
		[28, -2.41, 3.4, -9.29, 270.0], [28, -2.41, 3.4, -8.28, 270.0], [28, -2.41, 3.4, -7.27, 270.0], [28, -2.41, 3.4, -6.32, 270.0],
		[armchair, -5.55, 3.4, -9.2, 15.0], [armchair, -4.0, 3.4, -9.2, -15.0], [11, -4.78, 3.4, -9.55, 0.0], [coffee_table, -4.6, 3.4, -8.2, 0.0],
		[book_pile, -4.85, 3.9, -8.2, 2.8], [vase, -4.3, 3.9, -8.15, 22.4], [mug, -4.55, 3.9, -8.05, 129.1], [44, -6.05, 3.4, -5.1, 0.0],
		[book_pile, -2.95, 3.4, -9.5, -28.8], [bean_bag, -5.2, 3.4, -5.25, -9.8]
	])
	# Study: two desks under the window, filing run, printer cabinet
	_put(fixed, [
		[43, -11.05, 3.4, -9.47, 0.0], [43, -9.8, 3.4, -9.47, 0.0], [14, -11.0, 3.4, -8.61, 162.9], [14, -9.79, 3.4, -8.56, 178.3],
		[18, -10.95, 4.15, -9.57, 0.0], [18, -9.8, 4.15, -9.57, 0.0], [pencil_cup, -11.5, 4.15, -9.42, 0.0], [pencil_cup, -9.35, 4.15, -9.47, 0.0],
		[mug, -10.6, 4.15, -9.35, -170.7], [desk_fan, -10.22, 4.15, -9.42, 7.1], [17, -6.93, 3.4, -9.52, 270.0], [binders, -6.93, 4.7, -9.52, 259.8],
		[17, -6.93, 3.4, -9.0, 270.0], [binders, -6.93, 4.7, -9.0, 260.2], [17, -6.93, 3.4, -8.48, 270.0], [binders, -6.93, 4.7, -8.48, 289.9],
		[28, -11.2, 3.4, -4.8, 180.0], [7, -8.45, 3.4, -4.88, 180.0], [16, -8.45, 4.3, -4.88, 180.0], [archive, -7.0, 3.4, -4.83, -5.3],
		[archive, -7.0, 3.78, -4.83, 10.0], [archive, -7.55, 3.4, -4.83, -6.8]
	])
	# Teen bedroom: bed on the party wall, desk and wardrobe on the window wall
	_put(fixed, [
		[23, -8.43, 3.4, -1.5, 270.0], [nightstand, -7.87, 3.4, -2.85, 270.0], [29, -7.87, 4.02, -2.85, 0.0], [43, -11.47, 3.4, -3.6, 90.0],
		[14, -10.81, 3.4, -3.62, 288.2], [18, -11.47, 4.15, -3.6, 90.0], [book_pile, -11.47, 4.15, -3.18, -7.5], [mug, -11.42, 4.15, -4.05, -70.5],
		[wardrobe, -11.45, 3.4, 1.1, 90.0], [bean_bag, -11.3, 3.4, -1.0, 7.7], [guitar, -8.0, 3.4, 0.45, 185.0], [basket, -7.95, 3.4, 1.5, 1.5],
		[sports_bag, -8.9, 3.4, 1.55, -7.0], [shoes, -11.0, 3.4, 0.15, 26.5], [shoes, -10.55, 3.4, 0.1, -39.2], [45, -11.45, 3.4, -2.0, 0.0],
		[cushion, -8.4, 4.15, -1.0, 4.7], [book_bag, -11.45, 3.4, -2.7, 78.9], [cushion, -8.4, 4.15, -1.9, 40.0], [cushion, -11.3, 3.9, -1.0, 15.0],
		[shoes, -10.1, 3.4, 0.15, 200.0], [book_pile, -9.5, 3.4, -0.3, 30.0]
	])
	# Linen cupboard: slatted shelves of towels and toilet rolls
	_put(fixed, [
		[towels, -7.05, 4.3, -4.17, 3.3], [towels, -6.55, 4.3, -4.17, 2.6], [towels, -6.05, 4.3, -4.17, 1.1], [loo_roll, -7.17, 4.3, -3.5, -4.4],
		[loo_roll, -7.17, 4.3, -2.95, 3.9], [detergent, -7.17, 4.3, -2.4, 80.0], [towels, -7.05, 4.3, -1.83, -6.2], [towels, -6.5, 4.3, -1.83, 2.0],
		[loo_roll, -5.75, 4.3, -1.83, 5.2], [vacuum, -4.95, 3.4, -4.2, 0.0], [basket, -4.9, 3.4, -1.9, 7.5], [basket, -4.9, 3.88, -1.9, 9.3]
	])
	# Upstairs WC
	_put(fixed, [
		[25, -7.02, 3.4, 0.4, 90.0], [26, -6.3, 3.4, -1.12, 0.0], [loo_roll, -7.2, 3.4, 1.55, -5.5], [loo_roll, -7.2, 3.85, 1.55, -18.7],
		[loo_roll, -6.82, 3.4, 1.62, -1.6], [6, -6.95, 3.4, -1.05, 3.8], [15, -5.0, 3.4, 1.55, 0.0]
	])
	# Upstairs corridor
	_put(fixed, [
		[7, -4.12, 3.4, -1.65, 90.0], [vase, -4.12, 4.3, -1.95, 0.0], [book_pile, -4.1, 4.3, -1.35, -11.9], [28, -2.41, 3.4, -0.4, 270.0],
		[basket, -2.5, 3.4, 0.42, -5.0], [book_pile, -4.12, 4.52, -1.35, 110.0], [book_pile, -4.12, 4.74, -1.35, 70.0]
	])
	# Shower room: walk-in shower in the corner, toilet and basin
	_put(fixed, [
		[25, -11.42, 3.4, 3.2, 90.0], [26, -11.3, 3.4, 5.62, 180.0], [towels, -10.3, 3.4, 5.65, 0.2], [towels, -10.3, 3.7, 5.65, -5.6],
		[basket, -11.5, 3.4, 4.35, 12.0], [loo_roll, -11.6, 3.4, 2.4, -0.7], [loo_roll, -11.6, 3.85, 2.4, -23.2], [loo_roll, -11.25, 3.4, 2.36, -2.2]
	])
	# Home cinema: two rows facing the screen wall, bean bags at the front
	_put(fixed, [
		[10, -6.0, 3.4, 3.2, 270.0], [armchair, -6.0, 3.4, 4.85, 270.0], [10, -4.6, 3.4, 3.2, 270.0], [armchair, -4.6, 3.4, 4.85, 270.0],
		[bean_bag, -7.55, 3.4, 2.65, -24.1], [cushion, -7.55, 3.9, 2.65, 9.8], [bean_bag, -7.55, 3.4, 3.75, 12.8], [bean_bag, -7.55, 3.4, 4.85, -3.9],
		[cushion, -7.55, 3.9, 4.85, -24.3], [mini_fridge, -6.0, 3.4, 5.6, 180.0], [chips, -6.0, 4.26, 5.6, 90.0], [bottle, -5.3, 3.4, 2.4, 0.0],
		[bottle, -5.3, 3.4, 4.4, 0.0], [bottle, -5.25, 3.4, 5.6, 0.0]
	])
	# Box room: single bed, toy chest and boxes waiting to be unpacked
	_put(fixed, [
		[23, -4.15, 3.4, 8.97, 180.0], [nightstand, -2.75, 3.4, 9.53, 180.0], [29, -2.75, 4.02, 9.53, 0.0], [47, -6.0, 3.4, 6.5, 0.6],
		[47, -6.0, 4.0, 6.5, -7.4], [47, -5.25, 3.4, 6.52, -5.3], [toy_chest, -5.85, 3.4, 9.43, 180.0], [teddy, -5.85, 4.02, 9.43, 175.3],
		[teddy, -4.6, 4.15, 8.95, 173.7], [sports_bag, -4.4, 3.4, 6.4, -5.5], [cushion, -3.7, 4.15, 8.95, -6.3], [teddy, -3.6, 4.15, 9.5, 200.0]
	])
	# Nursery: cot on the north wall, changing dresser, rocking armchair, stroller
	_put(fixed, [
		[dresser, -8.0, 3.4, 6.43, 0.0], [towels, -8.3, 4.32, 6.43, -4.1], [book_pile, -7.7, 4.32, 6.43, -3.2], [armchair, -11.12, 3.4, 9.12, 30.0],
		[stroller, -7.2, 3.4, 9.3, 0.0], [toy_chest, -9.3, 3.4, 9.43, 180.0], [teddy, -9.3, 4.02, 9.43, 161.5], [teddy, -8.4, 3.4, 9.4, 160.0],
		[30, -9.2, 3.4, 7.9, 0.0], [duck, -9.6, 3.46, 8.0, 30.0], [cushion, -8.7, 3.46, 7.65, 27.6], [cushion, -8.65, 3.46, 8.3, -6.3],
		[basket, -11.45, 3.4, 7.6, 19.1], [teddy, -10.35, 3.9, 6.45, 170.0], [cushion, -9.75, 3.46, 8.75, 50.0], [mug, -7.7, 4.54, 6.43, 40.0],
		[book_pile, -10.25, 3.4, 9.55, 15.0]
	])
	# Craft room: big work table, easels by the window, supply shelves
	_put(fixed, [
		[dining, 4.3, 3.4, -7.9, 0.0], [19, 3.8, 3.4, -8.75, 15.9], [19, 4.8, 3.4, -8.75, 1.5], [19, 4.3, 3.4, -7.05, 165.2],
		[19, 2.75, 3.4, -7.9, 108.6], [pencil_cup, 3.6, 4.2, -7.75, 0.0], [pencil_cup, 4.9, 4.2, -8.1, 0.0], [pencil_cup, 4.2, 4.2, -8.15, 0.0],
		[pencil_cup, 3.9, 4.2, -8.0, -5.4], [mug, 5.0, 4.2, -7.65, 49.7], [easel, 5.85, 3.4, -9.35, 200.0], [easel, 5.85, 3.4, -6.3, 160.0],
		[28, 2.4, 3.4, -9.0, 90.0], [28, 2.4, 3.4, -6.0, 90.0], [47, 2.65, 3.4, -5.0, -3.0], [47, 2.65, 4.0, -5.0, 2.2],
		[13, 2.78, 3.4, -9.6, 0.0], [13, 3.17, 3.4, -9.6, 0.0], [13, 2.97, 3.8, -9.6, 0.0]
	])
	# Spare bedroom: bed under the window, wardrobe, dresser, boxes in storage
	_put(fixed, [
		[23, 9.0, 3.4, -8.97, 0.0], [nightstand, 7.68, 3.4, -9.53, 0.0], [nightstand, 10.32, 3.4, -9.53, 0.0], [29, 7.68, 4.02, -9.53, 0.0],
		[29, 10.32, 4.02, -9.53, 0.0], [cushion, 8.5, 4.15, -9.3, -3.7], [cushion, 9.5, 4.15, -9.3, -15.6], [wardrobe, 6.96, 3.4, -6.6, 90.0],
		[dresser, 11.47, 3.4, -7.0, 270.0], [vase, 11.47, 4.32, -6.7, 0.0], [basket, 11.5, 3.4, -5.35, -3.0], [47, 7.05, 3.4, -9.4, -2.6],
		[47, 7.05, 4.0, -9.4, -4.2], [47, 7.05, 3.4, -8.65, 4.0], [30, 9.0, 3.4, -7.2, 0.0], [sports_bag, 9.0, 3.46, -7.3, 20.0],
		[mirror, 11.59, 3.4, -8.6, 270.0], [cushion, 9.0, 4.15, -8.7, 25.0]
	])
	# Family room: couch facing the TV, bean bags, games on the coffee table
	_put(fixed, [
		[27, 5.5, 3.9, 1.62, 180.0], [10, 5.5, 3.4, -1.3, 0.0], [30, 5.5, 3.4, 0.15, 90.0], [coffee_table, 5.5, 3.46, -0.15, 0.0],
		[book_pile, 5.2, 3.96, -0.15, 8.9], [bottle, 5.6, 3.96, -0.1, 4.0], [mug, 5.9, 3.96, 0.0, 44.5], [mug, 5.92, 3.96, -0.3, 154.6],
		[bean_bag, 4.2, 3.4, 0.8, -8.1], [bean_bag, 7.25, 3.4, -0.4, -5.3], [cushion, 4.2, 3.9, 0.8, -20.5], [cushion, 7.25, 3.9, -0.4, 26.5],
		[armchair, 3.9, 3.4, -1.0, 85.5], [11, 2.5, 3.4, -1.4, 0.0], [28, 8.7, 3.4, -3.4, 270.0], [mug, 5.2, 4.18, -0.15, 140.0],
		[cushion, 5.0, 3.46, 0.95, 30.0], [book_pile, 3.9, 3.4, -2.2, 20.0]
	])
	# Games room: two arcade cabinets, a games table with stools, ball corner
	_put(fixed, [
		[arcade, 9.75, 3.4, 1.47, 180.0], [arcade, 10.85, 3.4, 1.47, 180.0], [coffee_table, 10.55, 3.4, -0.05, 0.0], [book_pile, 10.35, 3.9, -0.05, -9.2],
		[book_pile, 10.8, 3.9, 0.0, 22.4], [20, 10.55, 3.4, 0.6, 1.5], [20, 11.45, 3.4, -0.05, 19.6], [20, 9.65, 3.4, 0.1, -5.9],
		[45, 11.5, 3.4, -3.0, 0.0], [45, 11.5, 3.4, -2.45, 0.0], [bean_bag, 11.35, 3.4, -1.5, 1.0], [book_pile, 10.35, 4.12, -0.05, 15.0],
		[45, 11.5, 3.4, -3.55, 0.0]
	])
	# Laundry: washer and dryer run, ironing board, baskets
	_put(fixed, [
		[21, 6.54, 3.4, 2.55, 270.0], [21, 6.54, 3.4, 3.3, 270.0], [21, 6.54, 3.4, 4.05, 270.0], [detergent, 6.59, 4.3, 2.45, 7.0],
		[detergent, 6.59, 4.3, 3.42, 1.4], [detergent, 6.59, 4.3, 4.05, 7.5], [ironing, 4.5, 3.4, 2.33, 0.0], [towels, 4.2, 4.3, 2.33, -0.7],
		[towels, 4.8, 4.3, 2.33, 6.0], [basket, 5.6, 3.4, 4.95, -4.5], [basket, 2.6, 3.4, 4.9, 3.8], [basket, 2.6, 3.88, 4.9, -6.1],
		[26, 2.48, 3.4, 3.9, 90.0]
	])
	# Main bedroom: bed on the window wall, dresser and mirror, armchair
	_put(fixed, [
		[23, 4.7, 3.4, 8.97, 180.0], [nightstand, 3.4, 3.4, 9.53, 180.0], [nightstand, 6.0, 3.4, 9.53, 180.0], [29, 3.4, 4.02, 9.53, 0.0],
		[29, 6.0, 4.02, 9.53, 0.0], [cushion, 4.2, 4.15, 9.3, -11.4], [cushion, 5.2, 4.15, 9.3, -9.2], [dresser, 6.2, 3.4, 5.93, 0.0],
		[vase, 5.9, 4.32, 5.93, 0.0], [book_pile, 6.5, 4.32, 5.93, 19.0], [mirror, 6.65, 3.4, 7.0, 270.0], [armchair, 2.68, 3.4, 8.62, 91.0],
		[basket, 2.65, 3.4, 9.4, 0.0], [30, 4.7, 3.4, 7.5, 0.0], [cushion, 4.7, 4.15, 8.75, 15.0], [book_pile, 6.5, 4.54, 5.92, 70.0],
		[book_pile, 6.5, 4.76, 5.93, 40.0], [shoes, 3.5, 3.46, 7.85, 5.0], [shoes, 3.9, 3.46, 7.9, -10.0], [shoes, 4.3, 3.46, 7.85, 15.0]
	])
	# Kids' bedroom 2: bed by the window, desk, toy chest, scooter
	_put(fixed, [
		[23, 10.97, 3.4, 3.15, 270.0], [nightstand, 11.53, 3.4, 4.6, 270.0], [29, 11.53, 4.02, 4.6, 0.0], [43, 8.5, 3.4, 6.57, 180.0],
		[73, 8.51, 3.4, 5.76, 7.0], [book_pile, 8.8, 4.15, 6.57, -2.8], [pencil_cup, 8.2, 4.15, 6.57, 0.0], [toy_chest, 7.47, 3.4, 4.2, 90.0],
		[teddy, 7.47, 4.02, 4.2, 81.6], [teddy, 11.0, 4.15, 2.6, 288.3], [4, 9.4, 3.4, 2.55, 0.0], [scooter, 7.55, 3.4, 5.6, 94.2],
		[bean_bag, 10.9, 3.4, 6.2, 29.0], [book_bag, 9.75, 3.4, 6.6, 161.1], [shoes, 7.5, 3.4, 6.55, 179.7], [30, 9.15, 3.4, 4.6, 0.0],
		[teddy, 10.6, 4.15, 3.6, 240.0], [book_pile, 8.8, 4.37, 6.57, 50.0], [book_pile, 8.8, 4.59, 6.57, 20.0], [shoes, 9.85, 3.46, 4.4, 80.0],
		[shoes, 9.9, 3.46, 3.95, 100.0]
	])
	# Walk-in wardrobe
	_put(fixed, [
		[wardrobe, 7.8, 3.4, 9.45, 180.0], [shoes, 7.85, 3.4, 7.3, 11.0], [shoes, 8.3, 3.4, 7.3, 11.8], [shoes, 8.75, 3.4, 7.3, -12.5],
		[shoes, 9.2, 3.4, 7.3, -4.1], [basket, 9.05, 3.4, 9.5, 0.1]
	])
	# En-suite
	_put(fixed, [
		[24, 11.42, 3.4, 7.97, 270.0], [25, 11.42, 3.4, 9.45, 270.0], [26, 10.2, 3.4, 9.52, 180.0], [loo_roll, 10.3, 3.4, 7.35, -8.7],
		[loo_roll, 10.3, 3.85, 7.35, -20.7], [loo_roll, 10.7, 3.4, 7.35, -6.0], [towels, 9.88, 3.4, 7.32, 4.0], [towels, 9.88, 3.7, 7.32, -5.0]
	])
	# Upstairs landing: console, bench, bookshelf and runners
	_put(fixed, [
		[7, 0.0, 3.4, -9.52, 0.0], [29, 0.0, 4.3, -9.52, 0.0], [vase, -0.42, 4.3, -9.52, 0.0], [book_pile, 0.42, 4.3, -9.52, -8.4],
		[15, -1.4, 3.4, -8.9, 0.0], [bench, 1.3, 3.4, -8.2, 270.0], [30, 0.7, 3.4, -6.2, 90.0], [30, 0.7, 3.4, -2.5, 90.0],
		[28, -1.59, 3.4, -6.5, 90.0], [basket, -1.5, 3.4, -5.2, -17.1], [book_pile, 0.42, 4.52, -9.52, 40.0], [book_pile, 0.42, 4.74, -9.52, 10.0],
		[15, 1.45, 3.4, -1.0, 0.0]
	])
	# Garden: patio set with barbecue and cooler, veg beds, potting corner by the shed, bins by the gate
	_put(fixed, [
		[50, -19.9, 0.85, -10.4, 0.0], [13, -19.9, 0.85, -9.4, 0.0], [flower_pot, -19.8, 0.3, -5.2, 0.0], [flower_pot, -18.4, 0.3, -5.2, 0.0],
		[gnome, -19.8, 0.3, -2.6, 0.0], [dining, -16.6, 0.0, 7.0, 90.0], [19, -17.7, 0.0, 7.0, 102.7], [19, -15.5, 0.0, 7.0, 261.2],
		[19, -16.6, 0.0, 5.72, 12.8], [19, -16.6, 0.0, 8.28, 194.8], [barbecue, -19.6, 0.0, 6.8, 90.0], [cooler, -19.6, 0.0, 5.55, -4.2],
		[bench, -13.1, 0.0, 5.5, 270.0], [flower_pot, -19.6, 0.35, 11.35, 0.0], [flower_pot, -16.7, 0.35, 11.35, 0.0], [gnome, -15.3, 0.35, 11.35, 20.0],
		[flower_pot, -14.0, 0.0, 10.5, 0.0], [gnome, -13.2, 0.0, 4.2, 0.0], [15, -13.0, 0.0, -2.5, 0.0], [15, -20.4, 0.0, 4.85, 0.0],
		[stump, -15.5, 0.0, -5.5, 0.0], [bird_bath, -14.5, 0.0, -2.4, 0.0], [wheelbarrow, -14.0, 0.0, 2.6, 20.0], [planter, -14.8, 0.0, -11.54, 0.0],
		[planter, -13.2, 0.0, -11.54, 0.0], [pot_plant, -15.2, 0.0, -10.6, -17.5], [pot_plant, -14.55, 0.0, -10.55, 19.3], [pot_plant, -13.75, 0.0, -10.62, -11.4],
		[sacks, -12.72, 0.0, -10.4, 91.5], [6, -20.45, 0.0, 2.0, -4.0], [recycle, -20.5, 0.0, 3.95, 7.5]
	])
	# Back garden: washing line, vegetable plot, sandpit, compost corner, benches on the house wall
	_put(fixed, [
		[basket, -3.45, 0.0, -15.3, -21.4], [basket, 3.45, 0.0, -15.4, -8.9], [basket, -2.9, 0.0, -12.4, 15.1], [bench, -6.0, 0.0, -10.53, 180.0],
		[flower_pot, -7.2, 0.0, -10.48, 0.0], [flower_pot, -4.8, 0.0, -10.48, 0.0], [bench, 6.0, 0.0, -10.53, 180.0], [flower_pot, 4.8, 0.0, -10.48, 0.0],
		[recycle, 7.25, 0.0, -10.54, -4.9], [planter, -10.4, 0.0, -15.6, 0.0], [planter, -8.6, 0.0, -15.6, 0.0], [planter, -6.8, 0.0, -15.6, 0.0],
		[pot_plant, -10.95, 0.0, -14.6, 7.9], [pot_plant, -10.25, 0.0, -14.6, 14.7], [pot_plant, -8.0, 0.0, -14.6, -13.2], [pot_plant, -6.3, 0.0, -14.6, 14.1],
		[gnome, -9.4, 0.0, -14.6, -29.9], [gnome, -7.25, 0.0, -14.6, -37.7], [gnome, -5.6, 0.0, -14.6, 35.4], [wheelbarrow, -4.6, 0.0, -15.4, 20.0],
		[sacks, -11.6, 0.0, -15.6, 84.2], [sacks, -11.6, 0.0, -14.85, 91.6], [bird_bath, -8.6, 0.0, -13.4, 0.0], [pail, 11.3, 0.05, -17.6, -10.7],
		[pail, 12.4, 0.05, -16.3, 19.3], [pail, 12.8, 0.05, -17.8, 12.6], [4, 9.6, 0.0, -16.0, 0.0], [4, 14.4, 0.0, -17.3, 0.0],
		[toy_chest, 9.4, 0.0, -18.0, 90.0], [tricycle, 14.6, 0.0, -16.2, 200.0], [scooter, 14.5, 0.0, -18.6, 160.0], [bench, 12.0, 0.0, -20.0, 0.0],
		[recycle, -20.0, 0.0, -13.0, 5.3], [recycle, -19.3, 0.0, -13.0, -1.3], [stump, -15.0, 0.0, -14.0, 0.0], [stump, -14.1, 0.0, -14.6, 0.0],
		[sacks, -16.2, 0.0, -13.2, 14.1], [wheelbarrow, -16.4, 0.0, -14.6, 160.0]
	])
	# East lawn: fire pit with stumps, bike rack, bench and bird bath, bin store by the drive
	_put(fixed, [
		[stump, 17.2, 0.0, -2.2, -14.8], [stump, 19.8, 0.0, -2.2, 7.5], [stump, 18.5, 0.0, -4.4, 35.4], [bench, 18.5, 0.0, -0.9, 180.0],
		[bike_rack, 14.6, 0.0, 3.0, 0.0], [bicycle, 14.2, 0.0, 4.2, 93.8], [bicycle, 15.05, 0.0, 4.2, 93.3], [scooter, 16.1, 0.0, 3.4, 80.0],
		[bench, 16.0, 0.0, 8.0, 90.0], [bird_bath, 16.2, 0.0, 10.0, 0.0], [pot_plant, 16.1, 0.0, 6.6, 1.4], [pot_plant, 16.6, 0.0, 6.65, 15.4],
		[6, 13.4, 0.0, 14.55, 4.9], [6, 14.1, 0.0, 14.55, -5.6], [recycle, 14.85, 0.0, 14.55, 5.8], [recycle, 15.55, 0.0, 14.55, -2.7],
		[recycle, 16.25, 0.0, 14.55, -0.9]
	])
	# Front garden: flower beds by the drive, bench between pots
	_put(fixed, [
		[planter, -10.5, 0.0, 20.3, 0.0], [planter, -8.6, 0.0, 20.3, 0.0], [pot_plant, -12.0, 0.0, 19.6, 5.0], [pot_plant, -7.3, 0.0, 19.55, 12.7],
		[pot_plant, -11.8, 0.0, 21.3, -17.6], [gnome, -10.9, 0.0, 21.4, 10.0], [gnome, -8.0, 0.0, 21.5, -20.0], [bench, 9.0, 0.0, 21.6, 180.0],
		[pot_plant, 7.85, 0.0, 21.7, 2.9], [pot_plant, 10.15, 0.0, 21.7, -1.6], [planter, 12.6, 0.0, 20.3, 0.0]
	])
	# Polish pass 1.15.0: the lawns held 0.5-0.7 props per 10 m2 (a laundry basket alone on the
	# grass). Ten activity zones against the fence, each a group of look-alikes with its anchor:
	# allotment, wood store, kids' corner, flower bed and patio on the east lawn; potting row,
	# camping gear and log store along the back fence; bins and gnomes, bikes and toys out front.
	var picnic_table := PropLibrary.id_of("Picnic Table")
	var picnic_basket := PropLibrary.id_of("Picnic Basket")
	var folding := PropLibrary.id_of("Folding Chair")
	var skateboard := PropLibrary.id_of("Skateboard")
	_put(fixed, [
		# east lawn: allotment in the far corner
		[planter, 20.6, 0.0, -22.39, 0.0], [planter, 22.0, 0.0, -22.39, 0.0], [planter, 20.6, 0.0, -20.9, 0.0], [planter, 22.0, 0.0, -20.9, 0.0],
		[pot_plant, 19.6, 0.0, -22.0, 12.0], [pot_plant, 22.45, 0.0, -21.65, -8.0], [pot_plant, 22.41, 0.0, -19.9, 21.0], [gnome, 20.9, 0.0, -21.65, -20.0],
		[sacks, 19.7, 0.0, -19.3, 85.0], [wheelbarrow, 21.9, 0.0, -18.9, 20.0],
		# east lawn: wood store and compost bins
		[stump, 22.3, 0.0, -12.8, 12.0], [stump, 21.4, 0.0, -12.8, -30.0], [stump, 22.3, 0.0, -11.9, 44.0], [6, 22.4, 0.0, -10.6, 3.0],
		[6, 22.4, 0.0, -9.9, -6.0], [sacks, 21.6, 0.0, -10.2, 80.0],
		# east lawn: kids' corner by the fire pit
		[4, 21.8, 0.0, -4.5, 0.0], [4, 21.0, 0.0, -3.4, 0.0], [toy_chest, 22.36, 0.0, -2.4, 270.0], [scooter, 22.25, 0.0, -0.9, 200.0],
		[tricycle, 21.7, 0.0, -5.6, 130.0], [skateboard, 22.47, 0.0, -5.3, 75.0],
		# east lawn: flower bed with gnomes
		[planter, 22.39, 0.0, 4.9, 90.0], [planter, 22.39, 0.0, 6.5, 90.0], [pot_plant, 21.5, 0.0, 4.4, 9.0], [pot_plant, 21.5, 0.0, 7.4, -14.0],
		[pot_plant, 21.5, 0.0, 5.9, 30.0], [gnome, 20.8, 0.0, 6.6, -30.0], [gnome, 20.9, 0.0, 5.1, 40.0],
		# east lawn: patio with a picnic table, a second barbecue and coolers
		[picnic_table, 21.0, 0.0, 15.0, 0.0], [picnic_basket, 20.7, 0.79, 15.1, 14.0], [cooler, 22.44, 0.0, 14.3, 90.0], [cooler, 22.4, 0.0, 15.3, 84.0],
		[barbecue, 21.3, 0.0, 12.7, 0.0], [folding, 19.6, 0.0, 14.4, 250.0], [folding, 19.5, 0.0, 15.5, 290.0], [picnic_basket, 22.33, 0.0, 16.4, 25.0],
		# back garden: potting row along the back fence
		[planter, -3.0, 0.0, -22.39, 0.0], [planter, -1.4, 0.0, -22.39, 0.0], [planter, 1.4, 0.0, -22.39, 0.0], [pot_plant, -3.4, 0.0, -21.6, 14.0],
		[pot_plant, -1.0, 0.0, -21.6, -9.0], [pot_plant, 2.0, 0.0, -21.6, 27.0], [sacks, 2.6, 0.0, -22.34, 85.0], [sacks, 3.25, 0.0, -22.34, 95.0],
		[wheelbarrow, -4.8, 0.0, -21.9, 160.0],
		# back garden: camping chairs, cooler and bags
		[folding, 14.6, 0.0, -22.38, 20.0], [folding, 15.6, 0.0, -22.41, -10.0], [folding, 16.6, 0.0, -22.36, -30.0], [cooler, 17.6, 0.0, -22.41, 5.0],
		[sports_bag, 14.2, 0.0, -21.7, 40.0], [sports_bag, 18.2, 0.0, -21.9, -25.0],
		# back garden: log store and water butts
		[stump, -22.3, 0.0, -22.3, 0.0], [stump, -21.4, 0.0, -22.3, 25.0], [stump, -22.3, 0.0, -21.4, -40.0], [2, -19.5, 0.0, -22.25, 8.0],
		[2, -18.6, 0.0, -22.27, -5.0], [6, -17.6, 0.0, -22.38, 4.0],
		# front garden: bins by the west gate and a gnome bed
		[recycle, -22.39, 0.0, 19.4, 90.0], [recycle, -22.37, 0.0, 20.1, 86.0], [6, -22.39, 0.0, 20.85, 92.0], [gnome, -20.2, 0.0, 22.11, 10.0],
		[gnome, -19.4, 0.0, 22.06, -25.0], [gnome, -18.6, 0.0, 22.05, 30.0], [pot_plant, -21.0, 0.0, 22.11, 4.0], [pot_plant, -17.9, 0.0, 22.08, -12.0],
		# front garden: bikes along the fence, toys and a pushchair
		[bicycle, 19.5, 0.0, 22.05, 0.0], [bicycle, 21.4, 0.0, 22.01, 3.0], [scooter, 17.6, 0.0, 21.94, 30.0], [tricycle, 22.31, 0.0, 20.6, 250.0],
		[skateboard, 19.8, 0.0, 21.2, 80.0], [stroller, 17.6, 0.0, 20.9, 15.0], [planter, 22.39, 0.0, 19.2, 90.0]
	])

	# Kitchen: tiled splashback, wall cabinets, cooker hood and a mug shelf.
	panels.append([Vector3(-9.7, 1.21, -9.78), Vector3(4.2, 0.58, 0.03), Color(0.55, 0.7, 0.67), "tile"])
	panels.append([Vector3(-11.78, 1.06, -8.6), Vector3(0.03, 0.28, 1.2), Color(0.55, 0.7, 0.67), "tile"])
	for ux: float in [-11.35, -10.55, -8.95, -8.15]:
		panels.append([Vector3(ux, 2.15, -9.6), Vector3(0.76, 0.64, 0.36), Color(0.55, 0.42, 0.3), "wood"])
		panels.append([Vector3(ux + 0.25, 2.0, -9.41), Vector3(0.16, 0.03, 0.03), Color(0.2, 0.2, 0.2), "metal"])
	panels.append([Vector3(-9.8, 1.9, -9.55), Vector3(0.8, 0.36, 0.5), Color(0.72, 0.73, 0.74), "metal"])
	panels.append([Vector3(-9.8, 2.5, -9.65), Vector3(0.3, 0.84, 0.3), Color(0.72, 0.73, 0.74), "metal"])
	# Pantry and linen cupboard: open shelf boards above the counter-height units.
	for sb: Array in [[-4.22, 1.45], [-4.22, 1.95]]:
		panels.append([Vector3(-6.35, float(sb[1]), float(sb[0])), Vector3(2.1, 0.04, 0.36), wood, "wood"])
	for sb2: float in [1.45, 1.95]:
		panels.append([Vector3(-7.22, sb2, -3.0), Vector3(0.36, 0.04, 1.8), wood, "wood"])
		panels.append([Vector3(-6.35, sb2 + 3.4, -4.22), Vector3(2.1, 0.04, 0.36), wood, "wood"])
		panels.append([Vector3(-6.35, sb2 + 3.4, -1.78), Vector3(2.1, 0.04, 0.36), wood, "wood"])
	# Living room fireplace (centred on the new living room's south wall).
	panels.append([Vector3(6.2, 2.1, 1.78), Vector3(2.4, 2.1, 0.04), Color(0.55, 0.35, 0.28)])
	panels.append([Vector3(6.2, 0.6, 1.385), Vector3(1.2, 0.64, 0.04), Color(0.09, 0.08, 0.07), "painted_metal"])
	panels.append([Vector3(6.2, 0.3, 1.375), Vector3(0.86, 0.3, 0.02), Color(1.0, 0.5, 0.15), "painted"])
	panels.append([Vector3(6.2, 0.16, 1.34), Vector3(0.72, 0.13, 0.14), Color(0.28, 0.18, 0.1), "wood"])
	panels.append([Vector3(6.3, 0.3, 1.335), Vector3(0.5, 0.12, 0.12), Color(0.32, 0.2, 0.11), "wood"])
	panels.append([Vector3(6.1, 0.32, 1.32), Vector3(0.55, 0.11, 0.11), Color(0.24, 0.15, 0.09), "wood"])
	for fp: float in [-0.78, 0.78]:
		panels.append([Vector3(6.2 + fp, 0.55, 1.36), Vector3(0.26, 1.15, 0.07), stone, "concrete"])
	panels.append([Vector3(6.2, 1.17, 1.36), Vector3(1.82, 0.2, 0.08), stone, "concrete"])
	panels.append([Vector3(6.2, 0.04, 1.12), Vector3(2.1, 0.1, 0.62), stone, "concrete"])
	panels.append([Vector3(6.2, 2.5, 1.75), Vector3(2.5, 1.0, 0.05), trim])
	panels.append([Vector3(6.2, 2.5, 1.72), Vector3(2.2, 0.75, 0.02), Color(0.85, 0.6, 0.35)])
	# Den: feature wall behind the TV and a floating shelf.
	panels.append([Vector3(8.4, 2.0, -9.77), Vector3(2.6, 2.1, 0.03), Color(0.22, 0.36, 0.36)])
	panels.append([Vector3(8.4, 1.62, -9.72), Vector3(1.4, 0.04, 0.25), wood])
	# Home cinema screen, nursery cot rails, upstairs walk-in shower.
	panels.append([Vector3(-8.38, 5.0, 4.0), Vector3(0.04, 1.9, 3.2), Color(0.1, 0.1, 0.11), "painted_metal"])
	for cp: Vector2 in [Vector2(-10.95, 6.15), Vector2(-9.75, 6.15), Vector2(-10.95, 6.75), Vector2(-9.75, 6.75)]:
		panels.append([Vector3(cp.x, 3.9, cp.y), Vector3(0.06, 1.0, 0.06), Color(0.95, 0.93, 0.88), "wood"])
	for cr2: float in [6.15, 6.75]:
		panels.append([Vector3(-10.35, 4.36, cr2), Vector3(1.2, 0.05, 0.05), Color(0.95, 0.93, 0.88), "wood"])
		for sl in range(9):
			panels.append([Vector3(-10.83 + float(sl) * 0.12, 4.13, cr2), Vector3(0.025, 0.46, 0.025), Color(0.95, 0.93, 0.88), "wood"])
	panels.append([Vector3(-9.9, 4.5, 5.25), Vector3(0.03, 2.2, 1.3), Color(0.74, 0.83, 0.84), "glass"])
	panels.append([Vector3(-9.25, 4.5, 4.6), Vector3(1.3, 2.2, 0.03), Color(0.74, 0.83, 0.84), "glass"])
	panels.append([Vector3(-8.65, 5.6, 5.5), Vector3(0.06, 0.06, 0.4), METAL_SHELF, "metal"])
	panels.append([Vector3(-8.75, 5.5, 5.5), Vector3(0.22, 0.04, 0.22), METAL_SHELF, "metal"])
	# Bathroom mirrors over the basins.
	for mr: Array in [[Vector3(-8.62, 1.75, 4.92), true], [Vector3(-11.78, 5.15, 2.6), true],
			[Vector3(-6.3, 1.75, -1.38), false], [Vector3(-6.3, 5.15, -1.38), false]]:
		var mp: Vector3 = mr[0]
		var msz := Vector3(0.03, 0.8, 0.6) if bool(mr[1]) else Vector3(0.6, 0.8, 0.03)
		panels.append([mp, msz + Vector3(0.0, 0.1, 0.0) + (Vector3(0, 0, 0.1) if bool(mr[1]) else Vector3(0.1, 0, 0)), trim, "metal"])
		panels.append([mp + (Vector3(0.012 if mp.x < -10.0 else -0.012, 0, 0) if bool(mr[1]) else Vector3(0, 0, 0.012)), msz, Color(0.72, 0.86, 0.92), "mirror",
			Vector3(1.0 if mp.x < -10.0 else -1.0, 0, 0) if bool(mr[1]) else Vector3(0, 0, 1)])
	# Washing line between two posts behind the house, a few things pegged out.
	for wp: float in [-3.0, 3.0]:
		panels.append([Vector3(wp, 1.1, -14.5), Vector3(0.08, 2.2, 0.08), Color(0.6, 0.6, 0.62), "metal"])
	panels.append([Vector3(0, 2.1, -14.5), Vector3(6.0, 0.02, 0.02), Color(0.85, 0.85, 0.85), "painted"])
	for cl: Array in [[-2.1, Color(0.85, 0.85, 0.8), 0.55], [-1.3, Color(0.4, 0.55, 0.75), 0.7], [-0.4, Color(0.8, 0.4, 0.35), 0.5],
			[0.5, Color(0.9, 0.85, 0.55), 0.6], [1.4, Color(0.55, 0.7, 0.6), 0.75], [2.2, Color(0.85, 0.85, 0.8), 0.5]]:
		panels.append([Vector3(float(cl[0]), 2.08 - float(cl[2]) * 0.5, -14.5), Vector3(0.55, float(cl[2]), 0.02), cl[1], "washing"])
	# Fire pit stones and logs on the east lawn.
	for fs in range(8):
		var fa := float(fs) * TAU / 8.0
		panels.append([Vector3(18.5 + cos(fa) * 0.55, 0.36, -3.0 + sin(fa) * 0.55), Vector3(0.22, 0.14, 0.22), stone, "concrete"])
	panels.append([Vector3(18.5, 0.36, -3.0), Vector3(0.7, 0.1, 0.12), Color(0.3, 0.2, 0.12), "wood"])
	panels.append([Vector3(18.5, 0.38, -3.0), Vector3(0.12, 0.1, 0.7), Color(0.26, 0.17, 0.1), "wood"])

	# Bathroom tiling (to 1.2 m) in every bathroom, WC and en-suite, both floors.
	panels.append([Vector3(-11.325, 0.6, 2.118), Vector3(0.95, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.875, 0.6, 2.118), Vector3(0.55, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-10.2, 0.6, 5.882), Vector3(3.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-11.782, 0.6, 4.0), Vector3(0.03, 1.2, 3.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.618, 0.6, 4.825), Vector3(0.03, 1.2, 2.15), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 0.6, -1.382), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 0.6, 1.882), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-7.382, 0.6, 0.25), Vector3(0.03, 1.2, 3.3), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 0.6, -1.0), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 0.6, 1.5), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 0.6, 7.118), Vector3(2.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 0.6, 9.782), Vector3(2.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 0.6, 7.325), Vector3(0.03, 1.2, 0.45), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 0.6, 9.525), Vector3(0.03, 1.2, 0.55), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(11.782, 0.6, 8.45), Vector3(0.03, 1.2, 2.7), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-11.325, 4.0, 2.118), Vector3(0.95, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.875, 4.0, 2.118), Vector3(0.55, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-10.2, 4.0, 5.882), Vector3(3.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-11.782, 3.77, 4.0), Vector3(0.03, 0.74, 3.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-8.618, 4.0, 4.0), Vector3(0.03, 1.2, 3.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 4.0, -1.382), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-6.0, 4.0, 1.882), Vector3(2.8, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-7.382, 4.0, 0.25), Vector3(0.03, 1.2, 3.3), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 4.0, -1.0), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(-4.618, 4.0, 1.5), Vector3(0.03, 1.2, 0.8), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 4.0, 7.118), Vector3(2.2, 1.2, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(10.7, 3.77, 9.782), Vector3(2.2, 0.74, 0.03), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 4.0, 7.325), Vector3(0.03, 1.2, 0.45), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(9.618, 4.0, 9.525), Vector3(0.03, 1.2, 0.55), Color(0.8, 0.87, 0.87), "tile"])
	panels.append([Vector3(11.782, 4.0, 8.45), Vector3(0.03, 1.2, 2.7), Color(0.8, 0.87, 0.87), "tile"])

	# Sandpit edging on the back lawn.
	blocks.append({"r": Vector4(12.0, -18.5, 3.0, 0.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	blocks.append({"r": Vector4(12.0, -15.5, 3.0, 0.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	blocks.append({"r": Vector4(10.5, -17.0, 0.2, 3.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	blocks.append({"r": Vector4(13.5, -17.0, 0.2, 3.2), "h": 0.25, "color": wood_dark, "mat": "wood"})
	marks.append([Rect2(10.6, -18.4, 2.8, 2.8), Color(0.86, 0.78, 0.56), 0.036, "concrete"]) # sand
	marks.append([Rect2(5.4, 0.75, 1.6, 0.65), Color(0.36, 0.34, 0.32), 0.036, "tile"]) # hearth
	marks.append([Rect2(-9.9, 4.6, 1.3, 1.3), stone, 3.434, "tile"]) # shower tray
	marks.append([Rect2(-9.3, -9.15, 1.6, 0.6), Color(0.55, 0.28, 0.24), 0.036, "carpet"]) # kitchen mat
	marks.append([Rect2(-1.1, -11.3, 2.2, 1.1), stone, 0.04, "concrete"]) # back step
	marks.append([Rect2(-0.6, -9.75, 1.2, 0.5), Color(0.45, 0.3, 0.22), 0.036, "carpet"]) # door mat

	# --- floor overlays: checker tiles, hall runners, garden stone, garage parking
	marks.append([Rect2(0.05, -9.2, 1.5, 18.4), Color(0.46, 0.16, 0.18), 0.034, "carpet"]) # ground runner
	marks.append([Rect2(-0.03, -9.2, 0.08, 18.4), Color(0.78, 0.64, 0.34), 0.034, "fabric"])
	marks.append([Rect2(1.55, -9.2, 0.08, 18.4), Color(0.78, 0.64, 0.34), 0.034, "fabric"])
	marks.append([Rect2(0.05, -9.2, 1.5, 10.0), Color(0.46, 0.16, 0.18), 3.434, "carpet"]) # landing
	marks.append([Rect2(0.05, 1.2, 1.5, 7.4), Color(0.46, 0.16, 0.18), 3.434, "carpet"]) # catwalk
	marks.append([Rect2(-0.03, -9.2, 0.08, 10.0), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(1.55, -9.2, 0.08, 10.0), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(-0.03, 1.2, 0.08, 7.4), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(1.55, 1.2, 0.08, 7.4), Color(0.78, 0.64, 0.34), 3.434, "fabric"])
	marks.append([Rect2(-1.0, 8.9, 2.0, 1.0), Color(0.3, 0.3, 0.32), 0.036, "fabric"]) # hall doormat
	marks.append([Rect2(-21, -0.8, 9.0, 1.6), stone, 0.036, "concrete"]) # gate-to-house path
	marks.append([Rect2(-17.2, 0.8, 1.6, 3.4), stone, 0.036, "concrete"]) # path to the patio
	marks.append([Rect2(-18.9, 4.2, 6.2, 5.4), stone, 0.036, "concrete"]) # patio
	marks.append([Rect2(-20.3, -8.0, 1.0, 6.4), stone, 0.036, "concrete"]) # path to the shed
	marks.append([Rect2(3.0, 10.9, 0.12, 5.6), Color(0.9, 0.75, 0.25), 0.034, "painted_metal"])
	marks.append([Rect2(6.0, 10.9, 0.12, 5.6), Color(0.9, 0.75, 0.25), 0.034, "painted_metal"])
	marks.append([Rect2(3.35, 11.3, 2.3, 4.8), Color(0.24, 0.24, 0.23), 0.034, "asphalt"]) # oil stain
	marks.append([Rect2(-20.42, -11.32, 4.24, 3.14), Color(0.4, 0.4, 0.42), 0.036, "wood"]) # shed floor

	# --- wall panels: hall art and coat hooks, garage pegboard and door, shed shelf, porch light
	panels.append([Vector3(1.78, 1.9, -7.0), Vector3(0.04, 0.8, 1.1), trim])
	panels.append([Vector3(1.76, 1.9, -7.0), Vector3(0.02, 0.6, 0.9), Color(0.55, 0.68, 0.78)])
	panels.append([Vector3(1.78, 1.9, 0.5), Vector3(0.04, 0.8, 1.1), trim])
	panels.append([Vector3(1.76, 1.9, 0.5), Vector3(0.02, 0.6, 0.9), Color(0.78, 0.6, 0.4)])
	panels.append([Vector3(1.76, 1.7, 8.75), Vector3(0.06, 0.06, 1.2), METAL_SHELF])
	for cz: float in [8.3, 8.65, 9.0, 9.35]:
		panels.append([Vector3(1.72, 1.78, cz), Vector3(0.06, 0.08, 0.06), METAL_SHELF])
	panels.append([Vector3(1.7, 1.35, 8.5), Vector3(0.16, 0.85, 0.35), Color(0.35, 0.42, 0.55)])
	panels.append([Vector3(1.7, 1.35, 8.95), Vector3(0.16, 0.85, 0.35), Color(0.6, 0.45, 0.28)])
	panels.append([Vector3(1.78, 4.9, -5.0), Vector3(0.04, 0.9, 1.2), trim])
	panels.append([Vector3(1.76, 4.9, -5.0), Vector3(0.02, 0.7, 0.95), Color(0.72, 0.86, 0.92)])
	panels.append([Vector3(-7.2, 0.93, 10.99), Vector3(1.2, 0.08, 0.04), wood_dark])
	panels.append([Vector3(7.4, 1.08, 13.1), Vector3(0.6, 0.08, 0.04), wood_dark])
	panels.append([Vector3(0, 2.9, 16.9), Vector3(6.0, 0.55, 0.04), Color(0.5, 0.52, 0.54)])
	for sy: float in [2.68, 2.82, 2.96, 3.1]:
		panels.append([Vector3(0, sy, 16.87), Vector3(6.0, 0.05, 0.03), Color(0.38, 0.4, 0.42)])
	panels.append([Vector3(-20.4, 1.6, -9.75), Vector3(0.03, 0.8, 2.2), wood_dark])
	panels.append([Vector3(-20.23, 1.43, -9.75), Vector3(0.36, 0.04, 2.2), wood_dark, "wood"])
	panels.append([Vector3(0.7, 3.02, 9.3), Vector3(0.36, 0.1, 0.36), Color(0.95, 0.85, 0.6)])

	# Roof fascia, chimney and garage/shed trim.
	panels.append([Vector3(0, 6.78, -10.6), Vector3(25.4, 0.24, 0.14), trim])
	panels.append([Vector3(0, 6.78, 10.6), Vector3(25.4, 0.24, 0.14), trim])
	panels.append([Vector3(-12.6, 6.78, 0), Vector3(0.14, 0.24, 21.2), trim])
	panels.append([Vector3(12.6, 6.78, 0), Vector3(0.14, 0.24, 21.2), trim])
	panels.append([Vector3(9.8, 7.5, -7.0), Vector3(1.2, 1.7, 1.2), Color(0.5, 0.3, 0.24)])
	panels.append([Vector3(9.8, 8.4, -7.0), Vector3(1.4, 0.12, 1.4), trim])
	for rz: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		panels.append([Vector3(0, 6.88, rz), Vector3(25.0, 0.04, 0.12), Color(0.48, 0.46, 0.43)])
	panels.append([Vector3(0, 3.55, 17.3), Vector3(16.7, 0.18, 0.12), trim])
	panels.append([Vector3(-8.3, 3.55, 13.78), Vector3(0.12, 0.18, 7.04), trim])
	panels.append([Vector3(8.3, 3.55, 13.78), Vector3(0.12, 0.18, 7.04), trim])
	panels.append([Vector3(-18.3, 2.62, -11.55), Vector3(4.9, 0.14, 0.1), trim])
	panels.append([Vector3(-18.3, 2.62, -7.95), Vector3(4.9, 0.14, 0.1), trim])
	panels.append([Vector3(-20.7, 2.62, -9.75), Vector3(0.1, 0.14, 3.7), trim])
	panels.append([Vector3(-15.9, 2.62, -9.75), Vector3(0.1, 0.14, 3.7), trim])

	# Open door leaves (visual only): back door and garden doors.
	for ls: float in [-1.0, 1.0]: # back door: two glazed leaves folded into the hall
		panels.append([Vector3(ls * 0.9, 1.12, -9.33), Vector3(0.05, 2.2, 0.76), Color(0.2, 0.34, 0.3), "wood"])
		panels.append([Vector3(ls * 0.9, 1.6, -9.33), Vector3(0.07, 0.85, 0.5), Color(0.74, 0.83, 0.84), "glass"])
		panels.append([Vector3(ls * 0.86, 1.05, -9.03), Vector3(0.05, 0.04, 0.12), METAL_SHELF, "metal"])
	panels.append([Vector3(-11.32, 1.13, 0.96), Vector3(0.95, 2.25, 0.06), wood])
	panels.append([Vector3(-11.32, 1.13, -0.96), Vector3(0.95, 2.25, 0.06), wood])
	var bushes: Array = []
	# Garden-door lantern and a climbing plant on the long west wall.
	panels.append([Vector3(-12.26, 2.55, 2.65), Vector3(0.2, 0.42, 0.26), Color(0.12, 0.12, 0.13)])
	panels.append([Vector3(-12.36, 2.55, 2.65), Vector3(0.08, 0.28, 0.16), Color(1.0, 0.85, 0.55)])
	# (leafy clumps since 1.21.0: the old green squares also hung over the bathroom window)
	for iv: Array in [[0.72, 3.25, 0.26], [0.72, 3.65, 0.24], [1.05, 2.95, 0.24], [1.4, 2.8, 0.22], [1.75, 2.95, 0.22], [2.75, 2.95, 0.22], [3.0, 2.6, 0.24]]:
		bushes.append([Vector3(-12.25, float(iv[0]), float(iv[1])), float(iv[2])])
	panels.append([Vector3(-12.24, 0.55, 3.45), Vector3(0.3, 0.4, 0.8), wood_dark])

	# (The windows' curtains are cloth on rails now: MapDetail._curtains.)
	# Interior door trim: jamb posts, heads, the floor band and the upper infill.
	for zc: float in [-3.0, 7.0]:
		for xw: float in [-2.0, 2.0]:
			if xw < 0.0 and zc > 0.0:
				continue # solid wall beside the stairs
			for s: float in [-1.0, 1.0]:
				panels.append([Vector3(xw, 1.45, zc + s * 1.1), Vector3(0.46, 2.9, 0.16), trim, "wood"])
				panels.append([Vector3(xw, 4.5, zc + s * 1.1), Vector3(0.46, 2.2, 0.16), trim, "wood"])
			panels.append([Vector3(xw, 2.95, zc), Vector3(0.46, 0.16, 2.36), trim, "wood"])
			panels.append([Vector3(xw, 3.15, zc), Vector3(0.46, 0.42, 2.24), Color(0.85, 0.82, 0.75)])
			panels.append([Vector3(xw, 5.72, zc), Vector3(0.46, 0.16, 2.36), trim, "wood"])
			panels.append([Vector3(xw, 6.2, zc), Vector3(0.46, 0.8, 2.24), wall])

	# Garden gate in the front fence where the walk meets it (visual: the fence collision stays).
	for gx: float in [-1.08, 1.08]:
		panels.append([Vector3(gx, 1.02, 23.74), Vector3(0.13, 2.04, 0.12), Color(0.36, 0.25, 0.16), "wood"])
		panels.append([Vector3(gx, 2.07, 23.74), Vector3(0.18, 0.05, 0.16), Color(0.3, 0.21, 0.13), "wood"])
	for gy: float in [0.4, 1.0, 1.6]:
		panels.append([Vector3(0, gy, 23.76), Vector3(2.03, 0.1, 0.05), Color(0.42, 0.29, 0.18), "wood"])
	panels.append([Vector3(0.82, 1.05, 23.72), Vector3(0.12, 0.05, 0.04), Color(0.2, 0.2, 0.2), "metal"]) # latch
	panels.append([Vector3(0, 1.0, 23.775), Vector3(0.03, 1.8, 0.02), Color(0.12, 0.09, 0.06)]) # gap between the leaves


	# Stair safety rails: the catwalk edge and the balcony above the front door.
	var railings := [
		[Vector3(-0.2, 3.4, 1.0), Vector3(-0.2, 3.4, 9.0), wood],
		[Vector3(-1.8, 3.4, 9.0), Vector3(-0.3, 3.4, 9.0), wood],
	]

	# Fence posts and rails, gate posts, and the shed door frame.
	for fz: float in [-11.9, -9.6, -7.3, -5.0, -2.7, -1.55, 1.55, 2.7, 5.0, 7.3, 9.6, 11.9]:
		panels.append([Vector3(-21, 0.7, fz), Vector3(0.34, 1.45, 0.18), Color(0.36, 0.25, 0.15), "wood"])
	for fx: float in [-20.4, -18.3, -16.2, -14.1, -12.0, -13.4, -15.5, -17.6, -19.7]:
		panels.append([Vector3(fx, 0.7, -12), Vector3(0.18, 1.45, 0.34), Color(0.36, 0.25, 0.15), "wood"])
		panels.append([Vector3(fx, 0.7, 12), Vector3(0.18, 1.45, 0.34), Color(0.36, 0.25, 0.15), "wood"])
	panels.append([Vector3(-21, 1.38, -11.9), Vector3(0.06, 0.1, 0.2), wood])
	panels.append([Vector3(-21, 1.38, 11.9), Vector3(0.06, 0.1, 0.2), wood])

	# --- painted ceilings under the upper floor and the roof (the slabs alone read as
	# dark wood from below). Each room gets a soft colour match to its walls/furniture.
	for cr: Array in [
			[Rect2(-11.8, -9.8, 5.2, 5.2), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(-6.4, -9.8, 4.2, 5.2), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(-11.8, -4.4, 4.2, 6.3), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(-7.4, -4.4, 2.8, 2.8), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(-7.4, -1.4, 2.8, 3.3), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(-4.4, -4.4, 2.2, 6.3), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(-11.8, 2.1, 3.2, 3.8), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(-8.4, 2.1, 6.2, 3.8), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(-11.8, 6.1, 5.2, 3.7), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(-6.4, 6.1, 4.2, 3.7), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(2.2, -9.8, 4.2, 5.2), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(6.6, -9.8, 5.2, 5.2), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(2.2, -4.4, 6.7, 6.3), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(9.1, -4.4, 2.7, 6.3), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(2.2, 2.1, 4.7, 3.3), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(2.2, 5.6, 4.7, 4.2), 3.075, Color(0.97, 0.92, 0.89)],
			[Rect2(7.1, 2.1, 4.7, 4.8), 3.075, Color(0.95, 0.91, 0.84)],
			[Rect2(7.1, 7.1, 2.3, 2.7), 3.075, Color(0.96, 0.92, 0.85)],
			[Rect2(9.6, 7.1, 2.2, 2.7), 3.075, Color(0.9, 0.94, 0.95)],
			[Rect2(-11.8, -9.8, 5.2, 5.2), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(-6.4, -9.8, 4.2, 5.2), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(-11.8, -4.4, 4.2, 6.3), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(-7.4, -4.4, 2.8, 2.8), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(-7.4, -1.4, 2.8, 3.3), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(-4.4, -4.4, 2.2, 6.3), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(-11.8, 2.1, 3.2, 3.8), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(-8.4, 2.1, 6.2, 3.8), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(-11.8, 6.1, 5.2, 3.7), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(-6.4, 6.1, 4.2, 3.7), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(2.2, -9.8, 4.2, 5.2), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(6.6, -9.8, 5.2, 5.2), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(2.2, -4.4, 6.7, 6.3), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(9.1, -4.4, 2.7, 6.3), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(2.2, 2.1, 4.7, 3.3), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(2.2, 5.6, 4.7, 4.2), 6.565, Color(0.95, 0.91, 0.84)],
			[Rect2(9.6, 7.1, 2.2, 2.7), 6.565, Color(0.96, 0.92, 0.85)],
			[Rect2(7.1, 2.1, 4.7, 4.8), 6.565, Color(0.9, 0.94, 0.95)],
			[Rect2(7.1, 7.1, 2.3, 2.7), 6.565, Color(0.97, 0.92, 0.89)],
			[Rect2(-1.8, -9.6, 3.6, 10.3), 3.075, Color(0.95, 0.92, 0.85)], # hall north
			[Rect2(-0.15, 0.7, 1.95, 9.1), 3.075, Color(0.95, 0.92, 0.85)], # hall by the stair
			[Rect2(-7.8, 10.2, 15.6, 6.6), 3.245, Color(0.83, 0.85, 0.85)], # garage
			[Rect2(-1.8, -9.6, 3.6, 19.4), 6.565, Color(0.95, 0.92, 0.85)]]: # landing
		var r: Rect2 = cr[0]
		panels.append([Vector3(r.get_center().x, float(cr[1]), r.get_center().y),
			Vector3(r.size.x, 0.03, r.size.y), cr[2], "plaster"])
	# Crown moulding at the ceiling lines, and the upper-floor version.
	for cr: Array in [
			[Rect2(-11.8, -9.8, 5.2, 5.2), 3.02], [Rect2(-6.4, -9.8, 4.2, 5.2), 3.02], [Rect2(-11.8, -4.4, 4.2, 6.3), 3.02],
			[Rect2(-7.4, -4.4, 2.8, 2.8), 3.02], [Rect2(-7.4, -1.4, 2.8, 3.3), 3.02], [Rect2(-4.4, -4.4, 2.2, 6.3), 3.02],
			[Rect2(-11.8, 2.1, 3.2, 3.8), 3.02], [Rect2(-8.4, 2.1, 6.2, 3.8), 3.02], [Rect2(-11.8, 6.1, 5.2, 3.7), 3.02],
			[Rect2(-6.4, 6.1, 4.2, 3.7), 3.02], [Rect2(2.2, -9.8, 4.2, 5.2), 3.02], [Rect2(6.6, -9.8, 5.2, 5.2), 3.02],
			[Rect2(2.2, -4.4, 6.7, 6.3), 3.02], [Rect2(9.1, -4.4, 2.7, 6.3), 3.02], [Rect2(2.2, 2.1, 4.7, 3.3), 3.02],
			[Rect2(2.2, 5.6, 4.7, 4.2), 3.02], [Rect2(7.1, 2.1, 4.7, 4.8), 3.02], [Rect2(7.1, 7.1, 2.3, 2.7), 3.02],
			[Rect2(9.6, 7.1, 2.2, 2.7), 3.02], [Rect2(-11.8, -9.8, 5.2, 5.2), 6.5], [Rect2(-6.4, -9.8, 4.2, 5.2), 6.5],
			[Rect2(-11.8, -4.4, 4.2, 6.3), 6.5], [Rect2(-7.4, -4.4, 2.8, 2.8), 6.5], [Rect2(-7.4, -1.4, 2.8, 3.3), 6.5],
			[Rect2(-4.4, -4.4, 2.2, 6.3), 6.5], [Rect2(-11.8, 2.1, 3.2, 3.8), 6.5], [Rect2(-8.4, 2.1, 6.2, 3.8), 6.5],
			[Rect2(-11.8, 6.1, 5.2, 3.7), 6.5], [Rect2(-6.4, 6.1, 4.2, 3.7), 6.5], [Rect2(2.2, -9.8, 4.2, 5.2), 6.5],
			[Rect2(6.6, -9.8, 5.2, 5.2), 6.5], [Rect2(2.2, -4.4, 6.7, 6.3), 6.5], [Rect2(9.1, -4.4, 2.7, 6.3), 6.5],
			[Rect2(2.2, 2.1, 4.7, 3.3), 6.5], [Rect2(2.2, 5.6, 4.7, 4.2), 6.5], [Rect2(9.6, 7.1, 2.2, 2.7), 6.5],
			[Rect2(7.1, 2.1, 4.7, 4.8), 6.5], [Rect2(7.1, 7.1, 2.3, 2.7), 6.5], [Rect2(-1.8, -9.6, 3.6, 19.4), 3.02],
			[Rect2(-7.8, 10.2, 15.6, 6.6), 3.19], [Rect2(-1.8, -9.6, 3.6, 19.4), 6.5]]:
		var r: Rect2 = cr[0]
		var cy: float = float(cr[1])
		panels.append([Vector3(r.get_center().x, cy, r.position.y), Vector3(r.size.x, 0.11, 0.06), trim, "wood"])
		panels.append([Vector3(r.get_center().x, cy, r.end.y), Vector3(r.size.x, 0.11, 0.06), trim, "wood"])
		panels.append([Vector3(r.position.x, cy, r.get_center().y), Vector3(0.06, 0.11, r.size.y), trim, "wood"])
		panels.append([Vector3(r.end.x, cy, r.get_center().y), Vector3(0.06, 0.11, r.size.y), trim, "wood"])
	# Ceiling beams: a country-house touch in the living rooms, exposed joists in the garage.
	for bm: Array in [
			[Vector3(5.55, 2.97, -2.4), Vector3(6.6, 0.14, 0.2)], # living
			[Vector3(5.55, 2.97, -0.2), Vector3(6.6, 0.14, 0.2)],
			[Vector3(-9.2, 2.97, -7.2), Vector3(5.1, 0.14, 0.2)], # kitchen
			[Vector3(9.2, 2.97, -7.2), Vector3(5.1, 0.14, 0.2)], # den
			[Vector3(5.55, 6.46, -2.4), Vector3(6.6, 0.14, 0.2)], # family room
			[Vector3(5.55, 6.46, -0.2), Vector3(6.6, 0.14, 0.2)],
			[Vector3(-9.2, 6.46, -7.2), Vector3(5.1, 0.14, 0.2)], # study
			[Vector3(0, 3.17, 11.6), Vector3(15.5, 0.16, 0.2)], # garage joists
			[Vector3(0, 3.17, 13.5), Vector3(15.5, 0.16, 0.2)],
			[Vector3(0, 3.17, 15.4), Vector3(15.5, 0.16, 0.2)]]:
		panels.append([bm[0], bm[1], wood_dark, "wood"])

	# --- outdoors: ground beyond the boundary, front garden, side/back lawns, neighbours
	panels.append([Vector3(0, -0.08, 0), Vector3(170, 0.1, 170), Color(0.32, 0.48, 0.28), "grass"])
	# A soft far tree line keeps the horizon from ending in a hard green edge.
	for hz: Array in [[Vector3(0, 1.6, -62), Vector3(158, 3.2, 4.0)],
			[Vector3(0, 1.6, 62), Vector3(158, 3.2, 4.0)],
			[Vector3(-62, 1.6, 0), Vector3(4.0, 3.2, 120.0)],
			[Vector3(62, 1.6, 0), Vector3(4.0, 3.2, 120.0)]]:
		panels.append([hz[0], hz[1], Color(0.2, 0.35, 0.19), "grass"])
	panels.append([Vector3(0, 0.0, 27.6), Vector3(130, 0.06, 2.2), Color(0.62, 0.6, 0.56), "concrete"])
	panels.append([Vector3(0, 0.01, 31.3), Vector3(130, 0.06, 5.6), Color(0.32, 0.32, 0.32), "asphalt"])
	panels.append([Vector3(0, 0.0, 34.8), Vector3(130, 0.06, 2.0), Color(0.62, 0.6, 0.56), "concrete"])
	for i in range(-22, 23):
		panels.append([Vector3(float(i) * 3.0, 0.035, 31.3), Vector3(1.6, 0.02, 0.12),
			Color(0.86, 0.78, 0.34), "painted_metal"])
	# Boundary hedges hide the tall map wall and frame the property.
	for hb: Vector4 in [Vector4(-23.28, 0, 0.96, 47.5), Vector4(23.28, 0, 0.96, 47.5),
			Vector4(0, -23.28, 46.0, 0.96), Vector4(-14.1, 23.28, 18.2, 0.96),
			Vector4(14.1, 23.28, 18.2, 0.96)]:
		blocks.append({"r": hb, "h": 1.3, "color": Color(0.18, 0.34, 0.17), "mat": "grass"})
	# Front picket fence (two rails) with a driveway gate gap.
	for seg: Array in [[-23.2, -5.2], [5.2, 23.2]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var n := int(round((b - a) / 1.7))
		for i in range(n + 1):
			var px := a + (b - a) * float(i) / float(n)
			panels.append([Vector3(px, 0.55, 22.5), Vector3(0.12, 1.1, 0.12), Color(0.4, 0.3, 0.2), "wood"])
		panels.append([Vector3((a + b) * 0.5, 0.86, 22.5), Vector3(b - a, 0.08, 0.06), Color(0.46, 0.35, 0.23), "wood"])
		panels.append([Vector3((a + b) * 0.5, 0.44, 22.5), Vector3(b - a, 0.08, 0.06), Color(0.46, 0.35, 0.23), "wood"])
	panels.append([Vector3(-4.75, 0.66, 22.5), Vector3(0.18, 1.32, 0.18), Color(0.42, 0.32, 0.21), "wood"]) # gate post
	panels.append([Vector3(-4.75, 1.34, 22.5), Vector3(0.25, 0.05, 0.25), Color(0.36, 0.27, 0.18), "wood"]) # and its cap
	panels.append([Vector3(4.75, 0.66, 22.5), Vector3(0.18, 1.32, 0.18), Color(0.42, 0.32, 0.21), "wood"]) # gate post
	panels.append([Vector3(4.75, 1.34, 22.5), Vector3(0.25, 0.05, 0.25), Color(0.36, 0.27, 0.18), "wood"]) # and its cap
	# Mailbox and two garden lamp posts by the drive.
	panels.append([Vector3(5.35, 0.6, 22.1), Vector3(0.1, 1.2, 0.1), Color(0.32, 0.24, 0.16), "wood"])
	panels.append([Vector3(5.35, 1.35, 22.1), Vector3(0.38, 0.32, 0.55), Color(0.32, 0.42, 0.5), "painted_metal"])
	panels.append([Vector3(5.55, 1.55, 21.9), Vector3(0.06, 0.22, 0.06), Color(0.75, 0.12, 0.1), "metal"])
	for lp: Array in [[Vector3(5.8, 0, 20.8), 2.65], [Vector3(-6.2, 0, 20.8), 2.65],
			[Vector3(-18.0, 0, 1.5), 2.4], [Vector3(-18.0, 0, -5.0), 2.4],
			[Vector3(-14.0, 0, 10.0), 2.4], [Vector3(20.0, 0, 12.0), 2.4],
			[Vector3(-8.0, 0, -18.0), 2.4]]:
		var lp_pos: Vector3 = lp[0]
		var lp_h: float = float(lp[1])
		panels.append([lp_pos + Vector3(0, lp_h * 0.5, 0), Vector3(0.1, lp_h, 0.1), Color(0.2, 0.21, 0.22), "metal"])
		panels.append([lp_pos + Vector3(0, lp_h + 0.01, 0), Vector3(0.26, 0.05, 0.26), Color(0.16, 0.17, 0.18), "metal"])
		panels.append([lp_pos + Vector3(0, lp_h + 0.14, 0), Vector3(0.24, 0.26, 0.24), Color(1.0, 0.87, 0.6), "glass"])
		panels.append([lp_pos + Vector3(0, lp_h + 0.29, 0), Vector3(0.3, 0.06, 0.3), Color(0.16, 0.17, 0.18), "metal"])
		panels.append([lp_pos + Vector3(0, lp_h + 0.35, 0), Vector3(0.36, 0.06, 0.36), Color(0.13, 0.14, 0.15), "metal"])
	# Garden tap and hose by the garden door.
	panels.append([Vector3(-12.19, 0.85, 2.35), Vector3(0.12, 0.12, 0.12), METAL_SHELF, "metal"])
	panels.append([Vector3(-12.12, 0.45, 2.35), Vector3(0.32, 0.32, 0.32), Color(0.2, 0.38, 0.28), "painted_metal"])
	# Trees: inside the property, then a soft tree line beyond the hedge.
	for tr: Array in [
			[Vector3(15.0, 0, 20.0), 7.0], [Vector3(-16.0, 0, 19.0), 6.5],
			[Vector3(20.0, 0, 10.0), 7.5], [Vector3(20.0, 0, 2.0), 6.5],
			[Vector3(20.0, 0, -7.0), 8.0], [Vector3(18.0, 0, -16.0), 7.0],
			[Vector3(-18.0, 0, -16.0), 8.0], [Vector3(-6.0, 0, -19.0), 7.0],
			[Vector3(8.0, 0, -19.0), 8.0], [Vector3(-22.6, 0, 0.0), 7.5],
			[Vector3(-22.4, 0, 8.0), 6.5], [Vector3(-22.7, 0, -8.0), 7.0],
			[Vector3(30.0, 0, 20.0), 8.0], [Vector3(-32.0, 0, 14.0), 9.0],
			[Vector3(34.0, 0, -8.0), 8.0], [Vector3(-34.0, 0, -18.0), 9.0],
			[Vector3(30.0, 0, -26.0), 8.0], [Vector3(-28.0, 0, -32.0), 9.0],
			[Vector3(0.0, 0, -36.0), 8.0], [Vector3(-27.0, 0, -34.0), 7.5],
			[Vector3(8.0, 0, 36.0), 7.5], [Vector3(-8.0, 0, 37.0), 8.0]]:
		trees.append([tr[0], float(tr[1])])
	# Neighbour houses beyond the boundary (visual only; the play area wall hides their base).
	var glass_col := Color(0.16, 0.2, 0.24)
	for nh: Array in [
			[Vector3(-21.0, 0, 41.0), Color(0.78, 0.7, 0.58), Color(0.32, 0.22, 0.2), "s", Color(0.7, 0.4, 0.3)],
			[Vector3(0.0, 0, 42.0), Color(0.72, 0.74, 0.7), Color(0.24, 0.24, 0.26), "s", Color(0.3, 0.42, 0.55)],
			[Vector3(19.0, 0, 41.0), Color(0.76, 0.66, 0.56), Color(0.28, 0.2, 0.18), "s", Color(0.5, 0.35, 0.25)],
			[Vector3(-12.0, 0, -38.0), Color(0.74, 0.72, 0.64), Color(0.3, 0.22, 0.2), "n", Color(0.4, 0.5, 0.4)],
			[Vector3(12.0, 0, -38.0), Color(0.7, 0.68, 0.6), Color(0.24, 0.24, 0.26), "n", Color(0.55, 0.4, 0.3)],
			[Vector3(38.0, 0, 6.0), Color(0.74, 0.7, 0.62), Color(0.3, 0.22, 0.2), "e", Color(0.55, 0.45, 0.3)],
			[Vector3(-38.0, 0, -6.0), Color(0.72, 0.72, 0.66), Color(0.24, 0.24, 0.26), "w", Color(0.35, 0.45, 0.55)]]:
		var nb: Vector3 = nh[0]
		var nb_wall: Color = nh[1]
		var nb_roof: Color = nh[2]
		var facing: String = nh[3]
		var nb_door: Color = nh[4]
		panels.append([nb + Vector3(0, 2.4, 0), Vector3(10.0, 4.8, 7.0), nb_wall, "plaster"])
		panels.append([nb + Vector3(0, 4.9, 0), Vector3(11.0, 0.3, 8.0), nb_roof, "painted_metal"])
		panels.append([nb + Vector3(0, 5.24, 0), Vector3(8.4, 0.3, 6.0), nb_roof, "painted_metal"])
		panels.append([nb + Vector3(0, 5.58, 0), Vector3(5.4, 0.3, 4.0), nb_roof, "painted_metal"])
		panels.append([nb + Vector3(2.9, 6.1, 0), Vector3(0.9, 1.5, 0.9), Color(0.5, 0.32, 0.26), "painted_metal"])
		var face: Vector3
		var lateral: Vector3
		var win_size: Vector3
		var door_size: Vector3
		match facing:
			"s":
				face = nb + Vector3(0, 0, -3.54)
				lateral = Vector3(1, 0, 0)
				win_size = Vector3(1.35, 1.25, 0.08)
				door_size = Vector3(1.05, 2.25, 0.1)
			"n":
				face = nb + Vector3(0, 0, 3.54)
				lateral = Vector3(1, 0, 0)
				win_size = Vector3(1.35, 1.25, 0.08)
				door_size = Vector3(1.05, 2.25, 0.1)
			"e":
				face = nb + Vector3(-5.04, 0, 0)
				lateral = Vector3(0, 0, 1)
				win_size = Vector3(0.08, 1.25, 1.35)
				door_size = Vector3(0.1, 2.25, 1.05)
			_:
				face = nb + Vector3(5.04, 0, 0)
				lateral = Vector3(0, 0, 1)
				win_size = Vector3(0.08, 1.25, 1.35)
				door_size = Vector3(0.1, 2.25, 1.05)
		for wx: float in [-2.8, 2.8]:
			panels.append([face + lateral * wx + Vector3(0, 2.55, 0), win_size, glass_col, "glass"])
		panels.append([face + Vector3(0, 1.15, 0), door_size, nb_door, "wood"])
		panels.append([face + Vector3(0, 2.35, 0), Vector3(absf(lateral.x) * 1.3 + 0.12, 0.12, absf(lateral.z) * 1.3 + 0.12),
			Color(0.9, 0.88, 0.8), "painted_metal"])
	# A neighbour car on a distant drive and a street lamp by the road.
	dressing.append([93, Vector3(-14.5, 0.02, 36.2), 90])
	panels.append([Vector3(10.0, 2.6, 29.3), Vector3(0.16, 5.2, 0.16), Color(0.2, 0.21, 0.22), "metal"])
	panels.append([Vector3(10.0, 5.2, 29.3), Vector3(0.5, 0.24, 0.5), Color(0.2, 0.21, 0.22), "metal"])
	# Potted plants on the patio and by the front door.
	dressing.append([90, Vector3(-13.3, 0.03, 9.0), 0])
	dressing.append([90, Vector3(-2.25, 0, 10.45), 0])
	dressing.append([90, Vector3(6.8, 0, 17.7), 0])
	# Continuous plinth around the outside (the split wall slices each carry baseboard,
	# which would otherwise show as patchy beige blocks on the render).
	var plinth := Color(0.72, 0.67, 0.57)
	for pb: Array in [
			[Vector3(-6.6, 0.5, -10.24), Vector3(11.2, 1.0, 0.06)], # open at the back door
			[Vector3(6.6, 0.5, -10.24), Vector3(11.2, 1.0, 0.06)],
			[Vector3(12.24, 0.5, 0), Vector3(0.06, 1.0, 20.4)],
			[Vector3(-12.24, 0.5, -5.7), Vector3(0.06, 1.0, 9.0)],
			[Vector3(-12.24, 0.5, 5.7), Vector3(0.06, 1.0, 9.0)],
			[Vector3(-10.0, 0.5, 10.24), Vector3(4.4, 1.0, 0.06)],
			[Vector3(10.0, 0.5, 10.24), Vector3(4.4, 1.0, 0.06)],
			[Vector3(-8.24, 0.5, 13.5), Vector3(0.06, 1.0, 6.9)],
			[Vector3(8.24, 0.5, 13.5), Vector3(0.06, 1.0, 6.9)],
			[Vector3(-5.5, 0.5, 17.24), Vector3(4.9, 1.0, 0.06)],
			[Vector3(5.5, 0.5, 17.24), Vector3(4.9, 1.0, 0.06)]]:
		var psize: Vector3 = pb[1]
		panels.append([pb[0], psize, plinth, "plaster"])
		panels.append([pb[0] + Vector3(0, 0.52, 0), Vector3(psize.x + 0.03, 0.06, psize.z + 0.03),
			Color(0.3, 0.24, 0.18), "wood"])
	# House number and a pair of wall lanterns above the garage.
	signs.append([Vector3(6.3, 2.28, 17.32), 0.0, "No. 12", 0.9, Color(0.18, 0.3, 0.22)])
	for wx: float in [-6.3, 6.3]:
		panels.append([Vector3(wx, 2.45, 17.25), Vector3(0.16, 0.38, 0.08), Color(0.16, 0.17, 0.18), "metal"])
		panels.append([Vector3(wx, 2.45, 17.3), Vector3(0.1, 0.24, 0.06), Color(1.0, 0.85, 0.55), "painted"])
	# Window boxes with flowers on the ground-floor outer windows.
	for wb: Array in [
			[Vector3(12.32, 1.08, -6.4), Vector3(0.35, 0.22, 1.5)],
			[Vector3(12.32, 1.08, -1.5), Vector3(0.35, 0.22, 1.2)],
			[Vector3(12.32, 1.08, 4.8), Vector3(0.35, 0.22, 1.1)],
			[Vector3(10.5, 1.08, -10.32), Vector3(1.5, 0.22, 0.35)],
			[Vector3(10.4, 1.08, 10.32), Vector3(1.4, 0.22, 0.35)],
			[Vector3(-12.32, 1.08, -6.6), Vector3(0.35, 0.22, 1.9)]]:
		var wpos: Vector3 = wb[0]
		var wsize: Vector3 = wb[1]
		panels.append([wpos, wsize, Color(0.34, 0.26, 0.17), "wood"])
		for fi in range(3):
			var fx := (float(fi) - 1.0) * wsize.x * 0.3
			var fz := (float(fi) - 1.0) * wsize.z * 0.3
			bushes.append([wpos + Vector3(fx, 0.02, fz), 0.2])
		for fi in range(7): # small flower heads among the leaves
			var along := (float(fi) / 6.0 - 0.5) * 0.86
			var fc: Color = [Color(0.85, 0.3, 0.35), Color(0.95, 0.8, 0.3), Color(0.9, 0.85, 0.8)][fi % 3]
			panels.append([wpos + Vector3(wsize.x * along if wsize.x > 1.0 else 0.06 * float(fi % 3 - 1), 0.3 + 0.03 * float(fi % 2),
				wsize.z * along if wsize.z > 1.0 else 0.06 * float(fi % 3 - 1)), Vector3(0.07, 0.06, 0.07), fc, "fabric"])

	# --- window shutters on the outside faces (flanking every pane)
	for win: Array in windows:
		var wc: Vector3 = win[0]
		var ws: Vector3 = win[1]
		var wy := float(win[2])
		var z_wall := absf(wy) < 0.5 or absf(wy - 180.0) < 0.5
		var out_sign := signf(wc.z) if z_wall else signf(wc.x)
		if absf(wc.x + 16.1) < 0.1:
			out_sign = 1.0 # the shed's window looks east, into the garden
		var outv := Vector3(0, 0, out_sign) if z_wall else Vector3(out_sign, 0, 0)
		for s: float in [-1.0, 1.0]:
			var off := Vector3(ws.x * 0.5 + 0.26, 0, 0) if z_wall else Vector3(0, 0, ws.x * 0.5 + 0.26)
			var sh_size := Vector3(0.32, ws.y + 0.12, 0.06) if z_wall else Vector3(0.06, ws.y + 0.12, 0.32)
			var reach := 0.11 if absf(wc.x + 16.1) < 0.1 else 0.23 # the shed wall is only 16 cm thick
			panels.append([wc + off * s + outv * reach, sh_size, Color(0.34, 0.38, 0.3), "wood"])

	# --- gallery walls and lived-in detail (all non-colliding dressing)
	for art: Array in [
			# living room, west wall
			[Vector3(2.23, 2.35, -6.1), Vector3(0.05, 0.9, 1.15), Color(0.33, 0.48, 0.54), Vector3(1, 0, 0)],
			[Vector3(4.6, 2.35, -9.77), Vector3(1.0, 0.8, 0.05), Color(0.42, 0.28, 0.34), Vector3(0, 0, 1)], # TV wall
			# hall, east wall and stair wall
			[Vector3(1.77, 2.25, -1.0), Vector3(0.05, 0.75, 0.95), Color(0.62, 0.52, 0.36), Vector3(-1, 0, 0)],
			[Vector3(-1.76, 4.35, 3.0), Vector3(0.04, 0.8, 1.0), Color(0.38, 0.52, 0.55), Vector3(1, 0, 0)],
			[Vector3(-1.76, 4.75, 5.1), Vector3(0.04, 0.65, 0.8), Color(0.68, 0.48, 0.3), Vector3(1, 0, 0)],
			[Vector3(-1.76, 4.25, 7.2), Vector3(0.04, 0.9, 1.1), Color(0.55, 0.4, 0.5), Vector3(1, 0, 0)],
			# bedroom, north wall
			[Vector3(5.4, 2.2, 2.125), Vector3(0.7, 0.55, 0.05), Color(0.55, 0.4, 0.35), Vector3(0, 0, 1)],
			[Vector3(9.5, 2.3, 2.125), Vector3(0.95, 0.7, 0.05), Color(0.42, 0.5, 0.58), Vector3(0, 0, 1)],
			# bathroom, north wall
			# study
			# upper bedroom
			[Vector3(2.23, 5.0, 4.0), Vector3(0.05, 0.8, 1.0), Color(0.58, 0.42, 0.44), Vector3(1, 0, 0)],
			# garage
			[Vector3(-7.84, 2.35, 15.7), Vector3(0.05, 0.5, 0.7), Color(0.6, 0.5, 0.32), Vector3(1, 0, 0)]]:
		var c: Vector3 = art[0]
		var s: Vector3 = art[1]
		var ac: Color = art[2]
		var inward: Vector3 = art[3]
		panels.append([c, s, trim, "wood"])
		var inner_off := inward * 0.035
		var shrink := Vector3(absf(inner_off.x) * 1.2, 0.14, absf(inner_off.z) * 1.2)
		panels.append([c + inner_off, s - shrink, ac, "painted"])

	# Wall clocks: hall and kitchen.
	for clk: Array in [[Vector3(1.76, 2.35, 5.0), -1.0], [Vector3(-2.23, 2.3, -7.0), -1.0]]:
		var cp: Vector3 = clk[0]
		var side: float = float(clk[1])
		panels.append([cp, Vector3(0.05, 0.52, 0.52), trim, "wood"])
		panels.append([cp + Vector3(side * 0.03, 0, 0), Vector3(0.02, 0.42, 0.42), Color(0.92, 0.9, 0.82)])
		panels.append([cp + Vector3(side * 0.045, 0.06, 0), Vector3(0.015, 0.18, 0.03), Color(0.15, 0.15, 0.16)])
		panels.append([cp + Vector3(side * 0.045, 0, 0.07), Vector3(0.015, 0.03, 0.14), Color(0.15, 0.15, 0.16)])

	# North hall gallery, study south wall and the upstairs bedroom feature wall.
	for art2: Array in [
			[Vector3(-1.76, 2.2, -8.2), Vector3(0.04, 0.75, 0.95), Color(0.55, 0.42, 0.32)],
			[Vector3(-1.76, 2.35, -6.2), Vector3(0.04, 0.95, 0.7), Color(0.35, 0.48, 0.5)],
			[Vector3(-3.0, 4.9, 9.77), Vector3(1.0, 0.65, 0.04), Color(0.43, 0.52, 0.4)],
			[Vector3(11.77, 4.85, 2.8), Vector3(0.04, 1.1, 0.85), Color(0.33, 0.44, 0.5)]]:
		var ac2: Vector3 = art2[0]
		var as2: Vector3 = art2[1]
		var col2: Color = art2[2]
		panels.append([ac2, as2, trim, "wood"])
		var in2 := Vector3(0, 0, -0.035) if ac2.z > 0 else (Vector3(0.035, 0, 0) if ac2.x < 0 else Vector3(-0.035, 0, 0))
		panels.append([ac2 + in2, as2 - Vector3(absf(in2.x) * 1.2, 0.14, absf(in2.z) * 1.2), col2, "painted"])
	# Garage pegboard, workbench shelf, wall cabinet and hose reel.
	panels.append([Vector3(-7.83, 2.05, 14.5), Vector3(0.05, 1.15, 4.4), Color(0.58, 0.46, 0.3), "wood"])
	for tool: Array in [[12.6, Color(0.55, 0.55, 0.58), 0.5], [13.2, Color(0.75, 0.15, 0.12), 0.35],
			[13.8, Color(0.25, 0.35, 0.55), 0.6], [14.5, Color(0.85, 0.7, 0.2), 0.4],
			[15.2, Color(0.35, 0.55, 0.35), 0.3], [16.0, Color(0.6, 0.6, 0.62), 0.45]]:
		panels.append([Vector3(-7.78, 2.25, float(tool[0])), Vector3(0.05, float(tool[2]), 0.1), tool[1], "metal"])
	panels.append([Vector3(-7.55, 2.58, 14.5), Vector3(0.55, 0.07, 4.4), wood, "wood"])
	panels.append([Vector3(-7.57, 2.25, 11.2), Vector3(0.55, 0.95, 1.3), Color(0.4, 0.32, 0.22), "wood"])
	panels.append([Vector3(7.84, 1.75, 12.0), Vector3(0.08, 0.55, 0.55), Color(0.18, 0.18, 0.2), "metal"])
	panels.append([Vector3(7.8, 1.75, 12.0), Vector3(0.05, 0.38, 0.38), Color(0.2, 0.45, 0.35), "painted_metal"])
	panels.append([Vector3(0, 3.2, 10.2), Vector3(3.0, 0.5, 0.08), Color(0.45, 0.47, 0.5), "painted_metal"]) # garage door head
	# Utility clutter under the workbench and by the garden door.
	panels.append([Vector3(-7.2, 0.35, 15.6), Vector3(1.0, 0.55, 0.8), Color(0.42, 0.4, 0.36), "painted_metal"])
	panels.append([Vector3(-11.6, 0.55, -1.2), Vector3(0.3, 1.1, 0.3), Color(0.24, 0.24, 0.26), "metal"]) # broom
	panels.append([Vector3(-11.45, 0.2, -1.2), Vector3(0.5, 0.1, 0.3), Color(0.55, 0.45, 0.3), "wood"])
	# A few cables so the rooms read as lived-in (all non-colliding).
	panels.append([Vector3(-4.6, 0.03, 12.8), Vector3(5.0, 0.02, 0.05), Color(0.75, 0.65, 0.2), "painted_metal"])
	# Smoke detectors on the hall ceilings.
	for sd: Vector3 in [Vector3(0, 3.0, -6.8), Vector3(0, 3.0, 6.2), Vector3(-0.6, 6.49, 0.0)]:
		panels.append([sd, Vector3(0.28, 0.06, 0.28), Color(0.9, 0.9, 0.88), "painted"])

	# --- non-interactive clutter (shelf_dressing): no collision, no decoy count
	for d: Array in [
			# pantry shelf boards: cereal, cans, pasta, crisps, juice
			[32, Vector3(-7.1, 1.47, -4.25), 0], [32, Vector3(-6.75, 1.47, -4.25), 0], [32, Vector3(-6.4, 1.47, -4.25), 0],
			[131, Vector3(-5.8, 1.47, -4.25), 0], [33, Vector3(-7.0, 1.97, -4.22), 0], [33, Vector3(-6.4, 1.97, -4.22), 0],
			[130, Vector3(-7.22, 1.47, -3.3), 90], [128, Vector3(-7.22, 1.97, -2.6), 90], [131, Vector3(-7.22, 1.97, -3.4), 90],
			# linen cupboard shelves
			[155, Vector3(-7.0, 4.87, -4.22), 0], [155, Vector3(-6.4, 4.87, -4.22), 0], [155, Vector3(-5.8, 5.37, -4.22), 0],
			[132, Vector3(-6.9, 4.87, -1.78), 0], [155, Vector3(-6.2, 5.37, -1.78), 0],
			# garage wall shelf
			[1, Vector3(-7.5, 2.62, 13.4), 0], [13, Vector3(-7.5, 2.62, 14.6), 0],
			# shed shelf
			[13, Vector3(-20.22, 1.45, -9.4), 0], [13, Vector3(-20.22, 1.45, -10.2), 0]]:
		dressing.append([int(d[0]), d[1], float(d[2])])

	# The window planes were generated together with the wall openings above, so the
	# glass, frame and hole can never drift apart.
	doorways = [
		[Vector2(0, 10), 4.0, "x", true, 0.0, 2.9],
		[Vector2(5.5, 10), 3.0, "x", true, 0.0, 2.9],
		[Vector2(-12, 0), 2.0, "z", true, 0.0, 2.3],
		[Vector2(0, -10), 1.6, "x", true, 0.0, 2.3], # back door from the hall to the back lawn
		[Vector2(-9.75, -4.5), 1.4, "x", false],
		[Vector2(-3.25, -4.5), 1.4, "x", false],
		[Vector2(-6.5, -7.25), 1.4, "z", false],
		[Vector2(-4.5, -3.0), 1.4, "z", false],
		[Vector2(-4.5, 0.25), 1.4, "z", false],
		[Vector2(-10.0, 2.0), 1.4, "x", false],
		[Vector2(-3.25, 2.0), 1.4, "x", false],
		[Vector2(-8.5, 2.9), 1.4, "z", false],
		[Vector2(-3.25, 6.0), 1.4, "x", false],
		[Vector2(-6.5, 8.0), 1.4, "z", false],
		[Vector2(4.25, -4.5), 1.4, "x", false],
		[Vector2(7.75, -4.5), 1.4, "x", false],
		[Vector2(10.5, -4.5), 1.4, "x", false],
		[Vector2(6.5, -7.25), 1.4, "z", false],
		[Vector2(9.0, -1.25), 1.4, "z", false],
		[Vector2(3.0, 2.0), 1.4, "x", false],
		[Vector2(8.0, 2.0), 1.4, "x", false, 3.4], # upstairs only: family room to kids' bedroom 2
		[Vector2(7.0, 8.25), 1.4, "z", false],
		[Vector2(4.5, 5.5), 1.4, "x", false],
		[Vector2(9.5, 8.4), 1.4, "z", false],
	]

	lights = [
		[Vector3(6.2, 0.8, 1.2), Color(1.0, 0.52, 0.22), 4.5, 0.55], # fireplace
		[Vector3(-9.6, 1.6, -9.3), Color(1.0, 0.82, 0.55), 3.5, 0.6], # under-cabinet
		[Vector3(-9.1, 1.9, 4.92), Color(0.72, 0.88, 1.0), 3.0, 0.5], # bathroom mirror light
		[Vector3(8.5, 1.3, -9.3), Color(0.45, 0.7, 1.0), 3.5, 0.55], # den TV glow
		[Vector3(8.18, 1.0, 2.4), Color(1.0, 0.72, 0.4), 2.6, 0.45], # guest bedside
		[Vector3(-10.4, 4.35, -9.0), Color(1.0, 0.82, 0.5), 3.0, 0.5], # study desks
		[Vector3(3.4, 4.4, 9.4), Color(1.0, 0.72, 0.4), 2.8, 0.45], # main bedside
		[Vector3(-7.0, 2.3, 13.5), Color(1.0, 0.88, 0.62), 5.5, 0.85], # garage work light
		[Vector3(-16.0, 2.2, 7.0), Color(1.0, 0.78, 0.45), 7.0, 0.8], # patio
		[Vector3(-21.0, 2.0, 0.0), Color(1.0, 0.8, 0.5), 4.5, 0.7], # gate
		[Vector3(-18.3, 2.0, -9.7), Color(1.0, 0.85, 0.55), 4.0, 0.7], # shed
		[Vector3(0, 2.6, 9.2), Color(1.0, 0.85, 0.6), 4.0, 0.7], # porch
		[Vector3(-12.5, 2.3, 2.65), Color(1.0, 0.8, 0.5), 3.2, 0.35], # garden-door lantern
		[Vector3(0, 2.8, 18.2), Color(1.0, 0.88, 0.65), 6.0, 0.7], # driveway lamp
		[Vector3(3.95, 1.55, 1.6), Color(1.0, 0.8, 0.5), 3.0, 0.45], # living floor lamp
		[Vector3(11.5, 1.55, -9.5), Color(1.0, 0.8, 0.5), 3.0, 0.45], # den floor lamp
		[Vector3(-1.6, 2.7, 5.0), Color(1.0, 0.84, 0.58), 3.5, 0.45], # stair sconce
		[Vector3(0, 3.0, 17.0), Color(0.9, 0.95, 1.0), 4.5, 0.6], # garage opening
		[Vector3(-8.0, 5.0, 4.0), Color(0.5, 0.62, 1.0), 4.0, 0.6], # cinema screen glow
		[Vector3(10.3, 4.6, 1.2), Color(0.8, 0.45, 1.0), 3.0, 0.5], # arcade glow
		[Vector3(-4.78, 4.95, -9.55), Color(1.0, 0.8, 0.5), 2.8, 0.4], # library lamp
		[Vector3(18.5, 0.6, -3.0), Color(1.0, 0.55, 0.25), 4.0, 0.7], # fire pit
		[Vector3(6.3, 2.5, 17.3), Color(1.0, 0.82, 0.55), 4.0, 0.55], # garage front lantern
		[Vector3(-6.3, 2.5, 17.3), Color(1.0, 0.82, 0.55), 4.0, 0.55],
		[Vector3(0, 2.6, -10.7), Color(1.0, 0.84, 0.58), 4.5, 0.6], # back door lantern
	]
	ceiling = [
		[Vector3(-9.2, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(-4.3, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(-9.7, 3.05, -1.25), Color(1.0, 0.92, 0.78), 5.8, 1.4],
		[Vector3(-6.0, 3.05, -3.0), Color(1.0, 0.92, 0.78), 3.7, 0.99],
		[Vector3(-6.0, 3.05, 0.25), Color(1.0, 0.92, 0.78), 4.0, 1.03],
		[Vector3(-3.3, 3.05, -1.25), Color(1.0, 0.92, 0.78), 5.8, 1.17],
		[Vector3(-10.2, 3.05, 4.0), Color(1.0, 0.92, 0.78), 4.3, 1.11],
		[Vector3(-5.3, 3.05, 4.0), Color(1.0, 0.92, 0.78), 5.7, 1.4],
		[Vector3(-9.2, 3.05, 7.95), Color(1.0, 0.92, 0.78), 5.1, 1.33],
		[Vector3(-4.3, 3.05, 7.95), Color(1.0, 0.92, 0.78), 4.5, 1.22],
		[Vector3(4.3, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(9.2, 3.05, -7.2), Color(1.0, 0.92, 0.78), 5.1, 1.4],
		[Vector3(5.55, 3.05, -1.25), Color(1.0, 0.92, 0.78), 6.0, 1.4],
		[Vector3(10.45, 3.05, -1.25), Color(1.0, 0.92, 0.78), 5.8, 1.26],
		[Vector3(4.55, 3.05, 3.75), Color(1.0, 0.92, 0.78), 4.8, 1.22],
		[Vector3(4.55, 3.05, 7.7), Color(1.0, 0.92, 0.78), 4.8, 1.34],
		[Vector3(9.45, 3.05, 4.5), Color(1.0, 0.92, 0.78), 4.9, 1.4],
		[Vector3(8.25, 3.05, 8.45), Color(1.0, 0.92, 0.78), 3.6, 0.94],
		[Vector3(10.7, 3.05, 8.45), Color(1.0, 0.92, 0.78), 3.6, 0.93],
		[Vector3(-9.2, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(-4.3, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(-9.7, 6.45, -1.25), Color(1.0, 0.92, 0.8), 5.8, 1.4],
		[Vector3(-6.0, 6.45, -3.0), Color(1.0, 0.92, 0.8), 3.7, 0.99],
		[Vector3(-6.0, 6.45, 0.25), Color(1.0, 0.92, 0.8), 4.0, 1.03],
		[Vector3(-3.3, 6.45, -1.25), Color(1.0, 0.92, 0.8), 5.8, 1.17],
		[Vector3(-10.2, 6.45, 4.0), Color(1.0, 0.92, 0.8), 4.3, 1.11],
		[Vector3(-5.3, 6.45, 4.0), Color(1.0, 0.92, 0.8), 5.7, 1.4],
		[Vector3(-9.2, 6.45, 7.95), Color(1.0, 0.92, 0.8), 5.1, 1.33],
		[Vector3(-4.3, 6.45, 7.95), Color(1.0, 0.92, 0.8), 4.5, 1.22],
		[Vector3(4.3, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(9.2, 6.45, -7.2), Color(1.0, 0.92, 0.8), 5.1, 1.4],
		[Vector3(5.55, 6.45, -1.25), Color(1.0, 0.92, 0.8), 6.0, 1.4],
		[Vector3(10.45, 6.45, -1.25), Color(1.0, 0.92, 0.8), 5.8, 1.26],
		[Vector3(4.55, 6.45, 3.75), Color(1.0, 0.92, 0.8), 4.8, 1.22],
		[Vector3(4.55, 6.45, 7.7), Color(1.0, 0.92, 0.8), 4.8, 1.34],
		[Vector3(10.7, 6.45, 8.45), Color(1.0, 0.92, 0.8), 3.6, 0.93],
		[Vector3(9.45, 6.45, 4.5), Color(1.0, 0.92, 0.8), 4.9, 1.4],
		[Vector3(8.25, 6.45, 8.45), Color(1.0, 0.92, 0.8), 3.6, 0.94],
		[Vector3(0.7, 3.05, -6.5), Color(1.0, 0.92, 0.78), 6.5, 1.1],
		[Vector3(0.7, 3.05, 4.5), Color(1.0, 0.92, 0.78), 7.0, 1.1],
		[Vector3(0.7, 3.05, 8.4), Color(1.0, 0.92, 0.78), 6.5, 1.05],
		[Vector3(0, 3.10, 13.5), Color(0.92, 0.96, 1.0), 7.5, 1.35],
		[Vector3(4.8, 3.10, 13.5), Color(0.92, 0.96, 1.0), 7.5, 1.35],
		[Vector3(-4.5, 3.10, 13.5), Color(0.92, 0.96, 1.0), 7.5, 1.35],
		[Vector3(0.7, 6.45, 5.0), Color(1.0, 0.92, 0.8), 6.5, 1.1],
		[Vector3(0, 6.45, -5.0), Color(1.0, 0.92, 0.8), 7.5, 1.15],
	]
	# --- map pass (1.19.0): back-garden play corner and table, side-yard bins and bikes, garage clutter
	# where the car was a decoy, kitchen companions, an upstairs coat corner (see WORKLOG)
	dressing.append([car, Vector3(4.5, 0.0, 13.6), 0.0]) # solid scenery now (barrier), not a disguise
	_put(fixed, [
		# Back garden: kids' play corner on the bare west lawn (5 m+ off pair 1's hunter point)
		[toy_chest, -15.0, 0.0, -20.2, 0.0], [tricycle, -13.6, 0.0, -19.6, 30.0], [4, -14.2, 0.0, -18.6, 0.0], [4, -12.9, 0.0, -20.4, 0.0],
		[scooter, -12.4, 0.0, -19.0, 110.0], [pail, -15.6, 0.0, -19.0, 15.0], [skateboard, -15.9, 0.0, -18.3, 60.0],
		# Back garden: a picnic table by the tree with a basket and a cooler
		[picnic_table, -9.5, 0.0, -20.3, 0.0], [picnic_basket, -9.8, 0.9, -20.3, 10.0], [cooler, -11.2, 0.0, -20.6, 90.0],
		[folding, -11.1, 0.0, -19.3, 250.0],
		# Side yard by the garage: bin store, bike rack, garden tools
		[6, -9.0, 0.0, 16.3, 0.0], [6, -9.7, 0.0, 16.3, 4.0], [recycle, -10.4, 0.0, 16.3, -3.0], [recycle, -11.1, 0.0, 16.3, 2.0],
		[bike_rack, -14.0, 0.0, 16.6, 0.0], [bicycle, -14.4, 0.0, 15.4, 93.0], [bicycle, -13.55, 0.0, 15.4, 90.0], [scooter, -12.6, 0.0, 15.6, 80.0],
		[wheelbarrow, -21.6, 0.0, 13.2, 90.0], [sacks, -21.9, 0.0, 14.5, 90.0], [2, -21.8, 0.0, 15.6, 0.0],
		# Front garden: pots and a planter along the garage front (the drive stays clear)
		[pot_plant, -7.4, 0.0, 17.45, 8.0], [planter, -6.2, 0.0, 17.45, 0.0], [pot_plant, -5.0, 0.0, 17.45, -12.0],
		# Garage: clutter on the open floor west of the walk lane
		[47, -5.0, 0.0, 13.0, 4.0], [47, -5.0, 0.6, 13.0, -6.0], [1, -4.25, 0.0, 13.0, 12.0], [13, -4.2, 0.0, 13.75, 0.0],
		[13, -3.8, 0.0, 13.6, 0.0], [sacks, -5.0, 0.0, 14.0, 90.0],
		# Kitchen: a second juice and fruit bowl
		[juice, -11.5, 0.92, -8.07, 90.0], [fruit_bowl, -9.78, 0.92, -6.6, 0.0],
		# 1.21.0: bare middles filled. Utility: an ironing corner; laundry: baskets to sort; study: a
		# reading corner; shed: bags and tins; gardens: groups out on the grass, not along the hedges
		[ironing, -9.75, 0.0, -2.0, 0.0], [basket, -9.0, 0.0, -1.35, 12.0], [basket, 5.15, 3.4, 3.55, 8.0], [basket, 5.15, 3.4, 2.95, -14.0],
		[armchair, -8.35, 3.4, -5.95, 180.0], [coffee_table, -8.45, 3.4, -7.1, 0.0], [book_pile, -8.7, 3.9, -7.1, 20.0], [mug, -8.15, 3.9, -7.0, 60.0],
		[11, -7.6, 3.4, -5.75, 0.0], [sacks, -16.75, 0.0, -10.6, 90.0], [sacks, -16.75, 0.0, -9.9, 84.0], [13, -17.6, 0.0, -11.0, 0.0], [13, -18.0, 0.0, -11.05, 0.0],
		[mop, -18.7, 0.0, -11.0, 10.0],
		[folding, 5.2, 0.0, -16.6, 30.0], [folding, 6.5, 0.0, -16.4, -25.0], [cooler, 5.9, 0.0, -17.6, 8.0], [picnic_basket, 5.1, 0.0, -17.7, -20.0],
		[4, 7.0, 0.0, -17.6, 0.0], [tricycle, -11.6, 0.0, 19.0, 40.0], [4, -13.2, 0.0, 18.8, 0.0], [bench, -18.4, 0.0, 19.6, 200.0],
		[pot_plant, -19.6, 0.0, 19.3, 8.0], [pot_plant, -17.2, 0.0, 20.1, -12.0], [gnome, -17.5, 0.0, 18.2, 30.0],
		# Upstairs landing: coat rack and shoes on the wall between the family room and main bedroom doors
		[coat_rack, 1.52, 3.4, 3.4, 270.0], [shoes, 1.55, 3.4, 4.0, 257.0], [shoes, 1.5, 3.4, 4.45, 290.0], [umbrella, 1.55, 3.4, 2.75, 270.0]
	])
	_off_seats(fixed)

	return {
		"name": "House",
		"desc": "A big family house: two floors of real-sized rooms, garage, fenced garden and lawns.",
		"outside_name": "Outside",
		"half": 24.0, "seed": 20261209, "wall_h": 6.6, "boundary_h": 2.6, "levels": [0.0, 3.4],
		# a timber privacy fence you can see the neighbours over (collision still 2.6 m)
		"boundary_style": {"type": "timber", "top": 1.9, "color": Color(0.56, 0.41, 0.27)},
		"floor_color": Color(0.34, 0.46, 0.3), "wall_color": wall,
		"floor_mat": "grass", "wall_mat": "plaster",
		"wainscot_color": wain, "trim_color": trim,
		"sky_top": Color(0.3, 0.5, 0.82), "sky_horizon": Color(0.82, 0.78, 0.66),
		"sun_rot": Vector3(-42, 55, 0), "sun_color": Color(1.0, 0.88, 0.7),
		"prop_spawn": Vector3(0, 1, -13.5), "hunter_spawn": Vector3(0, 1, 14),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (800 decoys on two storeys + gardens); the game adds 10 s per prop above 4.
		"hunt_time": 200.0,
		"spawn_pairs": [
			[Vector3(-1.5, 1, -11.5), Vector3(-17.5, 1, 20.5)],
			[Vector3(6.5, 1, 22.5), Vector3(-21.5, 1, -17.5)],
			[Vector3(-11.5, 1, 0.5), Vector3(20.5, 1, 18.5)],
			[Vector3(-21.5, 1, -15.5), Vector3(8.5, 4.4, -1.5)],
		],
		"tints": [
			[Rect2(-6.5, -10, 4.5, 5.5), Color(0.78, 0.58, 0.38), 0.011, 0.02, "wood_floor"], # dining
			[Rect2(-12, -4.5, 4.5, 6.5), Color(0.74, 0.74, 0.7), 0.011, 0.02, "tile"], # utility
			[Rect2(-7.5, -4.5, 3.0, 3.0), Color(0.7, 0.68, 0.62), 0.011, 0.02, "tile"], # pantry
			[Rect2(-4.5, -4.5, 2.5, 6.5), Color(0.78, 0.56, 0.36), 0.011, 0.02, "wood_floor"], # back passage
			[Rect2(-8.5, 2, 6.5, 4), Color(0.45, 0.6, 0.7), 0.011, 0.02, "carpet"], # playroom
			[Rect2(-12, 6, 5.5, 4), Color(0.62, 0.52, 0.66), 0.011, 0.02, "carpet"], # kids' bedroom
			[Rect2(-6.5, 6, 4.5, 4), Color(0.56, 0.42, 0.36), 0.011, 0.02, "carpet"], # snug
			[Rect2(2, -10, 4.5, 5.5), Color(0.72, 0.54, 0.36), 0.011, 0.02, "wood_floor"], # home office
			[Rect2(6.5, -10, 5.5, 5.5), Color(0.82, 0.58, 0.36), 0.011, 0.02, "wood_floor"], # den
			[Rect2(2, -4.5, 10, 6.5), Color(0.82, 0.58, 0.36), 0.011, 0.02, "wood_floor"], # living + music
			[Rect2(2, 2, 5, 3.5), Color(0.6, 0.58, 0.54), 0.011, 0.02, "concrete"], # storage
			[Rect2(2, 5.5, 5, 4.5), Color(0.62, 0.48, 0.4), 0.011, 0.02, "tile"], # mudroom
			[Rect2(7, 2, 5, 5), Color(0.64, 0.56, 0.46), 0.011, 0.02, "carpet"], # guest bedroom
			[Rect2(7, 7, 2.5, 3), Color(0.64, 0.56, 0.46), 0.011, 0.02, "carpet"],
			[Rect2(9.5, 7, 2.5, 3), Color(0.8, 0.84, 0.84), 0.011, 0.02, "tile"], # guest en-suite
			[Rect2(-2, -10, 4, 20), Color(0.78, 0.56, 0.36), 0.011, 0.02, "wood_floor"], # hall
			[Rect2(-8, 10, 16, 7), Color(0.6, 0.57, 0.5), 0.011, 0.02, "concrete"], # garage
			[Rect2(-21, -12, 9, 24), Color(0.3, 0.46, 0.26), 0.011, 0.02, "grass"], # garden
			[Rect2(-4.5, 17, 9, 7), Color(0.4, 0.4, 0.39), 0.011, 0.02, "asphalt"], # driveway
			[Rect2(-1.0, 17.2, 2.0, 6.6), Color(0.62, 0.6, 0.55), 0.03, 0.02, "concrete"], # front walk
			[Rect2(-6.5, -10, 4.5, 5.5), Color(0.72, 0.54, 0.36), 3.415, 0.02, "wood_floor"], # library
			[Rect2(-12, -10, 5.5, 5.5), Color(0.56, 0.59, 0.48), 3.415, 0.02, "carpet"], # study
			[Rect2(-12, -4.5, 4.5, 6.5), Color(0.4, 0.46, 0.58), 3.415, 0.02, "carpet"], # teen bedroom
			[Rect2(-7.5, -4.5, 3.0, 3.0), Color(0.72, 0.54, 0.36), 3.415, 0.02, "wood_floor"], # linen
			[Rect2(-7.5, -1.5, 3.0, 3.5), Color(0.86, 0.88, 0.86), 3.415, 0.02, "tile"], # upstairs WC
			[Rect2(-4.5, -4.5, 2.5, 6.5), Color(0.78, 0.56, 0.36), 3.415, 0.02, "wood_floor"], # corridor
			[Rect2(-12, 2, 3.5, 4), Color(0.86, 0.9, 0.9), 3.415, 0.02, "tile"], # shower room
			[Rect2(-8.5, 2, 6.5, 4), Color(0.45, 0.16, 0.18), 3.415, 0.02, "carpet"], # home cinema
			[Rect2(-6.5, 6, 4.5, 4), Color(0.6, 0.62, 0.5), 3.415, 0.02, "carpet"], # box room
			[Rect2(-12, 6, 5.5, 4), Color(0.86, 0.8, 0.72), 3.415, 0.02, "carpet"], # nursery
			[Rect2(2, -10, 4.5, 5.5), Color(0.72, 0.54, 0.36), 3.415, 0.02, "wood_floor"], # craft room
			[Rect2(6.5, -10, 5.5, 5.5), Color(0.64, 0.56, 0.46), 3.415, 0.02, "carpet"], # spare bedroom
			[Rect2(2, -4.5, 7, 6.5), Color(0.5, 0.56, 0.5), 3.415, 0.02, "carpet"], # family room
			[Rect2(9, -4.5, 3, 6.5), Color(0.36, 0.4, 0.55), 3.415, 0.02, "carpet"], # games room
			[Rect2(2, 2, 5, 3.5), Color(0.8, 0.82, 0.8), 3.415, 0.02, "tile"], # laundry
			[Rect2(2, 5.5, 5, 4.5), Color(0.64, 0.56, 0.46), 3.415, 0.02, "carpet"], # main bedroom
			[Rect2(7, 2, 5, 5), Color(0.55, 0.62, 0.48), 3.415, 0.02, "carpet"], # kids' bedroom 2
			[Rect2(7, 7, 2.5, 3), Color(0.64, 0.56, 0.46), 3.415, 0.02, "carpet"], # walk-in wardrobe
			[Rect2(9.5, 7, 2.5, 3), Color(0.86, 0.9, 0.9), 3.415, 0.02, "tile"], # en-suite
			[Rect2(-1.6, -9.5, 3.2, 10.1), Color(0.78, 0.56, 0.36), 3.415, 0.02, "wood_floor"], # landing
			[Rect2(-0.1, 0.6, 1.7, 8.9), Color(0.78, 0.56, 0.36), 3.415, 0.02, "wood_floor"], # catwalk
		],
		"checker": [
			[Rect2(-12, -10, 5.5, 5.5), 0.8, Color(0.87, 0.82, 0.7), Color(0.52, 0.55, 0.44), "painted"], # kitchen
			[Rect2(-12, 2, 3.5, 4), 0.6, Color(0.9, 0.92, 0.9), Color(0.68, 0.76, 0.76), "painted"], # bathroom
			[Rect2(-7.5, -1.5, 3.0, 3.5), 0.6, Color(0.9, 0.92, 0.9), Color(0.62, 0.68, 0.74), "painted"], # WC
			[Rect2(9.5, 7, 2.5, 3), 0.6, Color(0.9, 0.92, 0.9), Color(0.68, 0.76, 0.76), "painted"], # guest en-suite
		],
		"walls": walls,
		"blocks": blocks,
		# The garden fences run 0.3-0.4 m behind the shed (x -21 and z -12): only a tiny prop could
		# squeeze in there, out of every hunter's sight. Fill both gaps.
		"barriers": [[Vector3(4.5, 0.775, 13.6), Vector3(1.9, 1.55, 4.2)], # the parked car (map pass 1.19.0)
			[Vector3(-20.7, 0.65, -9.75), Vector3(0.42, 1.3, 3.4)],
			[Vector3(-18.6, 0.65, -11.68), Vector3(5.0, 1.3, 0.42)],
			# caps over the 2.6 m boundary: the back-garden bed (1.3 m) and the 1.8 m divider made a
			# staircase onto the fence top, from where a hunter could walk the edge or drop outside
			[Vector3(0, 7.0, 24.0), Vector3(48.0, 8.8, 0.5)],
			[Vector3(0, 7.0, -24.0), Vector3(48.0, 8.8, 0.5)],
			[Vector3(-24.0, 7.0, 0), Vector3(0.5, 8.8, 48.0)],
			[Vector3(24.0, 7.0, 0), Vector3(0.5, 8.8, 48.0)]],
		"platforms": platforms,
		"ramps": ramps,
		"fixed_decoys": fixed,
		"solids": solids,
		"trees": trees,
		"bushes": bushes,
		"signs": signs,
		"shelf_dressing": dressing,
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"doorways": doorways,
		"gaps": [[Vector2(-21.0, 0.0), 2.9, "z", "garden gate"], [Vector2(8.3, 7.0), 2.4, "x", "guest alcove"],
			[Vector2(-18.5, -8.1), 1.2, "x", "shed door"]],
		"railings": railings,
		"room_names": [
			[Rect2(-11.9, -9.9, 5.4, 5.4), "Kitchen", -1.0, 3.2],
			[Rect2(-6.5, -9.9, 4.4, 5.4), "Dining room", -1.0, 3.2],
			[Rect2(-11.9, -4.5, 4.4, 6.5), "Utility room", -1.0, 3.2],
			[Rect2(-7.5, -4.5, 3.0, 3.0), "Pantry", -1.0, 3.2],
			[Rect2(-7.5, -1.5, 3.0, 3.5), "WC", -1.0, 3.2],
			[Rect2(-4.5, -4.5, 2.4, 6.5), "Back passage", -1.0, 3.2],
			[Rect2(-11.9, 2.0, 3.4, 4.0), "Bathroom", -1.0, 3.2],
			[Rect2(-8.5, 2.0, 6.4, 4.0), "Playroom", -1.0, 3.2],
			[Rect2(-11.9, 6.0, 5.4, 3.9), "Kids' bedroom", -1.0, 3.2],
			[Rect2(-6.5, 6.0, 4.4, 3.9), "Snug", -1.0, 3.2],
			[Rect2(2.1, -9.9, 4.4, 5.4), "Home office", -1.0, 3.2],
			[Rect2(6.5, -9.9, 5.4, 5.4), "Den", -1.0, 3.2],
			[Rect2(2.1, -4.5, 6.9, 6.5), "Living room", -1.0, 3.2],
			[Rect2(9.0, -4.5, 2.9, 6.5), "Music room", -1.0, 3.2],
			[Rect2(2.1, 2.0, 4.9, 3.5), "Storage room", -1.0, 3.2],
			[Rect2(2.1, 5.5, 4.9, 4.4), "Mudroom", -1.0, 3.2],
			[Rect2(7.0, 2.0, 4.9, 5.0), "Guest bedroom", -1.0, 3.2],
			[Rect2(7.0, 7.0, 2.5, 2.9), "Guest bedroom", -1.0, 3.2],
			[Rect2(9.5, 7.0, 2.4, 2.9), "Guest en-suite", -1.0, 3.2],
			[Rect2(-11.9, -9.9, 5.4, 5.4), "Study", 3.2, 8.0],
			[Rect2(-6.5, -9.9, 4.4, 5.4), "Library", 3.2, 8.0],
			[Rect2(-11.9, -4.5, 4.4, 6.5), "Teen bedroom", 3.2, 8.0],
			[Rect2(-7.5, -4.5, 3.0, 3.0), "Linen cupboard", 3.2, 8.0],
			[Rect2(-7.5, -1.5, 3.0, 3.5), "Upstairs WC", 3.2, 8.0],
			[Rect2(-4.5, -4.5, 2.4, 6.5), "Upstairs corridor", 3.2, 8.0],
			[Rect2(-11.9, 2.0, 3.4, 4.0), "Shower room", 3.2, 8.0],
			[Rect2(-8.5, 2.0, 6.4, 4.0), "Home cinema", 3.2, 8.0],
			[Rect2(-11.9, 6.0, 5.4, 3.9), "Nursery", 3.2, 8.0],
			[Rect2(-6.5, 6.0, 4.4, 3.9), "Box room", 3.2, 8.0],
			[Rect2(2.1, -9.9, 4.4, 5.4), "Craft room", 3.2, 8.0],
			[Rect2(6.5, -9.9, 5.4, 5.4), "Spare bedroom", 3.2, 8.0],
			[Rect2(2.1, -4.5, 6.9, 6.5), "Family room", 3.2, 8.0],
			[Rect2(9.0, -4.5, 2.9, 6.5), "Games room", 3.2, 8.0],
			[Rect2(2.1, 2.0, 4.9, 3.5), "Laundry", 3.2, 8.0],
			[Rect2(2.1, 5.5, 4.9, 4.4), "Main bedroom", 3.2, 8.0],
			[Rect2(9.5, 7.0, 2.4, 2.9), "En-suite", 3.2, 8.0],
			[Rect2(7.0, 2.0, 4.9, 5.0), "Kids' bedroom 2", 3.2, 8.0],
			[Rect2(7.0, 7.0, 2.5, 2.9), "Walk-in wardrobe", 3.2, 8.0],
			[Rect2(-1.8, -9.8, 3.6, 19.6), "Hallway", -1.0, 3.2],
			[Rect2(-8, 10, 16, 7), "Garage", -1.0, 3.2],
			[Rect2(-1.8, -9.8, 3.6, 19.6), "Upstairs landing", 3.2, 8.0],
			[Rect2(-20.9, -11.9, 8.9, 23.8), "Garden", -1.0, 3.2],
			[Rect2(12.2, -24.0, 11.8, 41.0), "East lawn", -1.0, 3.2],
			[Rect2(-24.0, -24.0, 48.0, 13.8), "Back garden", -1.0, 3.2],
			[Rect2(-24.0, 17.0, 48.0, 7.0), "Front garden", -1.0, 3.2],
		],
		"ceiling_lights": ceiling,
		"lights": lights,
		"hang_lights": [[Vector3(-9.2, 2.3, -6.8), Color(1.0, 0.9, 0.7), 4.5, 1.0, 3.08],
			[Vector3(-4.1, 2.3, -8.25), Color(1.0, 0.88, 0.66), 4.0, 0.9, 3.08]],
		"films": [[Vector3(-8.34, 5.0, 4.0), Vector2(3.0, 1.7), Vector3.RIGHT]],
		"lit_panels": [[Vector3(-8.35, 5.0, 4.0), Vector3(0.02, 1.7, 3.0), Color(0.55, 0.7, 1.0), 0.8],
			[Vector3(9.75, 4.75, 1.26), Vector3(0.6, 0.45, 0.02), Color(0.6, 0.4, 1.0), 1.0],
			[Vector3(10.85, 4.75, 1.26), Vector3(0.6, 0.45, 0.02), Color(1.0, 0.45, 0.6), 1.0]],
		# Replace the generic night lamp grid (its tall posts stood in the garden) with
		# real-looking path lamps and one street lamp beyond the front hedge.
		"night_lamps": [
			[Vector3(5.8, 2.79, 20.8), Color(1.0, 0.86, 0.6), 7.0, 1.7],
			[Vector3(-6.2, 2.79, 20.8), Color(1.0, 0.86, 0.6), 7.0, 1.7],
			[Vector3(-18.0, 2.54, 1.5), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(-18.0, 2.54, -5.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(-14.0, 2.54, 10.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(20.0, 2.54, 12.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(-8.0, 2.54, -18.0), Color(1.0, 0.86, 0.62), 5.0, 1.4],
			[Vector3(10.0, 5.0, 29.3), Color(1.0, 0.92, 0.72), 11.0, 2.2],
		],
	}


# ---------------------------------------------------------------- map 3: Supermarket

static func _def_supermarket() -> Dictionary:
	var steel := Color(0.55, 0.57, 0.6)
	var shelf := Color(0.62, 0.64, 0.66)
	var counter := Color(0.78, 0.72, 0.58)
	var wood := Color(0.56, 0.42, 0.26)
	var cold := Color(0.58, 0.76, 0.85)
	var warm := Color(1.0, 0.94, 0.82)
	var cool := Color(0.82, 0.93, 1.0)
	var teal := Color(0.15, 0.33, 0.34)
	var dark := Color(0.16, 0.18, 0.19)
	var cream := Color(0.91, 0.89, 0.83)
	var asphalt := Color(0.32, 0.33, 0.33)
	var hedge := Color(0.2, 0.42, 0.22)
	# New props are looked up by name, so parallel branches may append props in any order.
	var wet_sign := PropLibrary.id_of("Wet Floor Sign")
	var produce_crate := PropLibrary.id_of("Produce Crate")
	var soda_crate := PropLibrary.id_of("Soda Crate")
	var basket := PropLibrary.id_of("Shopping Basket")
	var bakery_rack := PropLibrary.id_of("Bakery Rack")
	var mop := PropLibrary.id_of("Mop Bucket")
	var scale := PropLibrary.id_of("Produce Scale")
	var loaf := PropLibrary.id_of("Bread Loaf")
	var car := PropLibrary.id_of("Car")
	var park_lamp := PropLibrary.id_of("Park Lamp")
	var planter := PropLibrary.id_of("Planter Box")
	var cooler := PropLibrary.id_of("Cooler")
	var bench := PropLibrary.id_of("Bench")
	var bike_rack := PropLibrary.id_of("Bike Rack")
	var plant := PropLibrary.id_of("Potted Plant")
	var flower := PropLibrary.id_of("Potted Flower")
	var cart := PropLibrary.id_of("Shopping Cart")
	var dumpster := PropLibrary.id_of("Dumpster")
	var pallet := PropLibrary.id_of("Pallet Stack")
	var cardboard := PropLibrary.id_of("Cardboard Box")
	var metal_crate := PropLibrary.id_of("Metal Crate")

	var walls := [
		# storage room (the wall to the freezer aisle is cut below for a goods door)
		Vector4(-20, -9, 4, 0.4), Vector4(-14, -9, 4, 0.4), # door x -18..-16
	]
	var blocks: Array = []
	var platforms: Array = []
	var solids: Array = []
	var fixed: Array = []
	var dressing: Array = []
	var doorways: Array = []
	var marks: Array = []
	var panels: Array = []
	var windows: Array = []
	var beams: Array = []
	var trees: Array = []
	var hang: Array = []
	var signs: Array = []
	var lit: Array = []
	var lights: Array = []
	var trim := Color(0.36, 0.3, 0.24)
	var desk_col := Color(0.76, 0.69, 0.56)
	var archive := PropLibrary.id_of("Archive Box")
	var ladder := PropLibrary.id_of("Step Ladder")
	var sacks := PropLibrary.id_of("Sack Pile")
	var coat_rack := PropLibrary.id_of("Coat Rack")
	var recycle := PropLibrary.id_of("Recycle Bin")
	var loo_roll := PropLibrary.id_of("Toilet Paper")
	var water_pack := PropLibrary.id_of("Water Pack")
	var sports_bag := PropLibrary.id_of("Sports Bag")
	var stroller := PropLibrary.id_of("Stroller")
	var umbrella := PropLibrary.id_of("Umbrella Stand")
	var binders := PropLibrary.id_of("Binders")
	var mug := PropLibrary.id_of("Mug")
	# Map prop rework: a 2 m goods door from the stock room to the freezer aisle, and the old open
	# stock corner split into a staff room and the manager's office (0.2 m partitions, 1.4 m doors).
	_wall_openings(walls, solids, "z", -12.0, -18.0, -9.0, 0.4, 0.0, 4.8, [[-15.5, 2.0, 0.0, 2.4]], cream, "plaster")
	_wall_openings(walls, solids, "x", -12.0, 12.0, 22.0, 0.2, 0.0, 4.8, [[14.5, 1.4, 0.0, 2.3], [19.6, 1.4, 0.0, 2.3]], cream, "plaster") # B1
	_wall_openings(walls, solids, "z", 12.0, -18.0, -12.0, 0.2, 0.0, 4.8, [], cream, "plaster") # B2
	_wall_openings(walls, solids, "z", 17.2, -18.0, -12.0, 0.2, 0.0, 4.8, [], cream, "plaster") # B3
	for dt: Array in [["x", -12.0, 14.5, 0.0], ["x", -12.0, 19.6, 0.0]]:
		_house_door_trim(panels, str(dt[0]), float(dt[1]), float(dt[2]), float(dt[3]), trim)

	# ---- shell: real window openings, storefront bulkheads and a framed entrance
	# The storefront is cut into the wall so the glass shows the apron and street instead
	# of a lit panel. Piers stay in `walls` (they keep the wainscot), sills and headers
	# become plain solids, and the window planes are double-sided.
	var front_l_holes: Array = [
		[-17.2, 6.4, 0.95, 3.15],
		[-7.4, 6.6, 0.95, 3.15],
	]
	var front_r_holes: Array = [
		[7.3, 6.4, 0.95, 3.15],
		[16.6, 6.8, 0.95, 3.15],
	]
	_wall_openings(walls, solids, "x", 18.0, -22.0, -3.0, 0.4, 0.0, 4.8, front_l_holes, cream, "plaster")
	_wall_openings(walls, solids, "x", 18.0, 3.0, 22.0, 0.4, 0.0, 4.8, front_r_holes, cream, "plaster")
	_glass_row(windows, "x", 18.0, front_l_holes)
	_glass_row(windows, "x", 18.0, front_r_holes)
	var east_holes: Array = [
		[-15.0, 4.0, 2.75, 3.8],
		[-8.0, 5.0, 1.2, 3.15],
		[1.2, 5.4, 2.2, 3.4],
		[11.4, 4.4, 2.2, 3.4],
	]
	_wall_openings(walls, solids, "z", 22.0, -18.0, 18.0, 0.4, 0.0, 4.8, east_holes, cream, "plaster")
	_glass_row(windows, "z", 22.0, east_holes)
	var west_holes: Array = [
		[-13.5, 4.4, 2.3, 3.4],
		[-1.0, 6.0, 2.7, 3.6],
		[7.0, 3.0, 2.0, 3.2],
		[12.5, 5.6, 2.0, 3.3],
	]
	_wall_openings(walls, solids, "z", -22.0, -18.0, 18.0, 0.4, 0.0, 4.8, west_holes, cream, "plaster")
	_glass_row(windows, "z", -22.0, west_holes)
	var back_holes: Array = [
		[-17.0, 4.4, 2.3, 3.4],
		[-6.5, 4.4, 2.6, 3.5], # under the ceiling bulkhead (it cut off the top 40%)
		[5.1, 4.4, 2.6, 3.5],
		[14.6, 3.6, 2.3, 3.4],
	]
	_wall_openings(walls, solids, "x", -18.0, -22.0, 22.0, 0.4, 0.0, 4.8, back_holes, cream, "plaster")
	_glass_row(windows, "x", -18.0, back_holes)

	# Storefront bulkhead under the front glass, inside and out, plus a stone sill.
	for bay: Array in [front_l_holes, front_r_holes]:
		for h: Array in bay:
			var hx: float = float(h[0])
			var hw: float = float(h[1])
			var hb: float = float(h[2])
			panels.append([Vector3(hx, hb * 0.5, 18.225), Vector3(hw, hb, 0.04), teal, "tile"])
			panels.append([Vector3(hx, hb * 0.5, 17.775), Vector3(hw, hb, 0.04), teal, "tile"])
			panels.append([Vector3(hx, hb + 0.03, 18.27), Vector3(hw + 0.12, 0.07, 0.14), steel, "metal"])
			panels.append([Vector3(hx, hb + 0.03, 17.73), Vector3(hw + 0.12, 0.07, 0.14), steel, "metal"])

	# Recessed sliding doors either side of the 2.4 m entrance opening.
	for side: float in [-1.0, 1.0]:
		var dx := side * 2.05
		solids.append([Vector3(dx, 1.43, 18.0), Vector3(1.85, 2.76, 0.07), Color(0.55, 0.72, 0.8, 0.3), "glass"])
		panels.append([Vector3(dx, 1.43, 18.04), Vector3(1.95, 0.07, 0.08), dark, "metal"])
		panels.append([Vector3(dx, 1.45, 17.96), Vector3(1.95, 0.07, 0.08), dark, "metal"])
		panels.append([Vector3(dx - 0.93, 1.43, 18.0), Vector3(0.07, 2.8, 0.1), dark, "metal"])
		panels.append([Vector3(dx + 0.93, 1.43, 18.0), Vector3(0.07, 2.8, 0.1), dark, "metal"])
		panels.append([Vector3(dx + side * 0.67, 1.15, 17.94), Vector3(0.05, 0.5, 0.06), steel, "metal"])
	panels.append([Vector3(0, 2.86, 18.0), Vector3(6.1, 0.08, 0.12), dark, "metal"])
	panels.append([Vector3(0, 3.2, 18.0), Vector3(5.7, 0.6, 0.06), Color(0.55, 0.72, 0.8, 0.3), "glass"])
	panels.append([Vector3(0, 2.88, 17.96), Vector3(5.7, 0.06, 0.08), dark, "metal"])
	panels.append([Vector3(0, 3.5, 17.96), Vector3(5.7, 0.06, 0.08), dark, "metal"])

	# A shallow lower bulkhead around the sales floor, so the ceiling has a real edge.
	for bh in [
		[Vector4(0, 17.45, 44, 1.1), 3.72],
		[Vector4(0, -17.45, 44, 1.1), 3.72],
		[Vector4(-21.45, 0, 1.1, 36), 3.72],
		[Vector4(21.45, 0, 1.1, 36), 3.72],
	]:
		platforms.append({"r": bh[0], "y": bh[1], "t": 0.22, "color": Color(0.82, 0.81, 0.77), "mat": "painted"})
	for bx: float in [-19.0, -15.0, -11.0, -7.0, -3.0, 1.0, 5.0, 9.0, 13.0, 17.0]:
		for bz: float in [17.42, -17.42]:
			panels.append([Vector3(bx, 3.58, bz), Vector3(0.18, 0.04, 0.18), warm, "painted"])
	for bz: float in [-14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0]:
		for bx: float in [-21.42, 21.42]:
			panels.append([Vector3(bx, 3.58, bz), Vector3(0.18, 0.04, 0.18), cool, "painted"])

	platforms.append({"r": Vector4(0, 0, 44, 36), "y": 4.28, "t": 0.36, "color": Color(0.86, 0.85, 0.81), "mat": "painted"})
	for gx: float in [-18.0, -14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0, 18.0]:
		panels.append([Vector3(gx, 4.075, 0), Vector3(0.05, 0.03, 36.0), Color(0.7, 0.71, 0.72)])
	for gz: float in [-14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0]:
		panels.append([Vector3(0, 4.08, gz), Vector3(44.0, 0.03, 0.05), Color(0.7, 0.71, 0.72)])
	for vent: Array in [[-12.0, -6.0], [0.0, -6.0], [12.0, -6.0], [-12.0, 4.0], [0.0, 4.0], [12.0, 4.0]]:
		panels.append([Vector3(float(vent[0]), 4.07, float(vent[1])), Vector3(1.4, 0.04, 0.9), Color(0.42, 0.44, 0.46)])
	# HVAC duct, sprinkler main and ceiling sensors: the store reads as a working building.
	beams.append([Vector3(0, 3.97, -1.6), Vector3(41.0, 0.42, 0.8), Color(0.62, 0.64, 0.65), "metal"])
	beams.append([Vector3(0, 4.03, 5.4), Vector3(41.0, 0.07, 0.07), Color(0.55, 0.16, 0.13), "painted_metal"])
	for bx: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		panels.append([Vector3(bx, 3.73, -1.6), Vector3(1.0, 0.08, 0.5), Color(0.3, 0.32, 0.33)])
		panels.append([Vector3(bx, 4.07, -1.6), Vector3(0.05, 0.16, 0.05), steel])
		panels.append([Vector3(bx, 4.03, 2.0), Vector3(0.05, 0.08, 6.8), Color(0.55, 0.16, 0.13)])
	for cam: Array in [[-2.0, 17.2], [2.0, 17.2], [-19.0, 0.0], [19.0, 0.0]]:
		panels.append([Vector3(float(cam[0]), 3.86, float(cam[1])), Vector3(0.24, 0.16, 0.4), dark, "painted_metal"])
		panels.append([Vector3(float(cam[0]), 3.98, float(cam[1])), Vector3(0.05, 0.12, 0.05), steel])

	doorways = [
		[Vector2(0, 18), 2.2, "x", false], # entrance, between the sliding panels
		[Vector2(-17, -9), 2.0, "x"], # storage room
		[Vector2(-12, -15.5), 2.0, "z"], # goods door to the freezer aisle
		[Vector2(14.5, -12.0), 1.4, "x", false],
		[Vector2(19.6, -12.0), 1.4, "x", false],
	]

	# ---- exterior shell and service alley
	# The boundary is a 1.1 m wall with steel railings to 2.4 m ("boundary_style"); its collision
	# still runs to boundary_h, so nobody can jump out, but you see the street through it.

	# ground beyond the play boundary: a road and a row of simple neighbourhood buildings
	platforms.append({"r": Vector4(0, 58.0, 140, 64), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})
	platforms.append({"r": Vector4(-58.0, 0, 64, 52), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})
	platforms.append({"r": Vector4(58.0, 0, 64, 52), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})
	platforms.append({"r": Vector4(0, -58.0, 140, 64), "y": -0.3, "t": 0.6, "color": asphalt, "mat": "asphalt"})

	# ---- front apron: pavement, kerb, parking bays, bollards, trolley bay and planting
	# (the floor colours live in `tints`; the paint and street furniture live here)
	for px: float in [-20.0, -17.6, -15.2, -12.8, -10.4, -8.0, -5.6, 6.0, 8.4, 10.8, 13.2, 15.6, 18.0, 20.4]:
		marks.append([Rect2(px, 20.2, 0.09, 4.7), Color(0.78, 0.78, 0.72)])
	for px: float in [-19.0, -16.4, -14.0, -11.6, -9.2, -6.8, 7.2, 9.6, 12.0, 14.4, 16.8, 19.2]:
		panels.append([Vector3(px, 0.1, 20.55), Vector3(1.2, 0.2, 0.22), Color(0.62, 0.62, 0.58), "concrete"])
	marks.append([Rect2(-2.6, 20.0, 5.2, 0.09), Color(0.5, 0.68, 0.5)])
	marks.append([Rect2(-2.6, 24.71, 5.2, 0.09), Color(0.5, 0.68, 0.5)])
	marks.append([Rect2(-2.6, 20.0, 0.09, 4.8), Color(0.5, 0.68, 0.5)])
	marks.append([Rect2(2.51, 20.0, 0.09, 4.8), Color(0.5, 0.68, 0.5)])
	signs.append([Vector3(-6.0, 3.45, 18.28), 0.0, "PICK UP / DROP OFF", 2.6, Color(0.14, 0.3, 0.26)])
	panels.append([Vector3(0, 0.07, 19.7), Vector3(52.0, 0.14, 0.18), Color(0.64, 0.64, 0.6), "concrete"])
	for px: float in [-20.0, -16.0, -12.0, -8.0, 8.0, 12.0, 16.0, 20.0]:
		panels.append([Vector3(px, 0.45, 19.45), Vector3(0.14, 0.9, 0.14), dark, "metal"])
		panels.append([Vector3(px, 0.74, 19.45), Vector3(0.16, 0.08, 0.16), Color(0.9, 0.86, 0.62), "painted"])
	# Trolley bay and a promotion table outside the entrance.
	marks.append([Rect2(-11.4, 19.9, 3.6, 1.7), Color(0.5, 0.53, 0.56)])
	marks.append([Rect2(-11.4, 19.9, 3.6, 0.08), Color(0.9, 0.8, 0.35)])
	for i in 4:
		dressing.append([cart, Vector3(-10.9 + i * 0.55, 0, 20.9), 90.0])
	blocks.append({"r": Vector4(-17.0, 22.6, 1.8, 0.55), "h": 0.52, "color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
	blocks.append({"r": Vector4(17.0, 22.6, 1.8, 0.55), "h": 0.52, "color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
	for px: float in [-17.0, 17.0]:
		for hx: float in [-0.55, 0.0, 0.55]:
			panels.append([Vector3(px + hx, 0.82, 22.6), Vector3(0.48, 0.55, 0.45), hedge, "grass"])
	# Benches facing the storefront.
	for bx: float in [-13.0, 13.0]:
		blocks.append({"r": Vector4(bx, 23.9, 1.9, 0.55), "h": 0.44, "color": Color(0.42, 0.3, 0.2), "mat": "wood"})
		panels.append([Vector3(bx, 0.72, 24.12), Vector3(1.9, 0.55, 0.08), Color(0.42, 0.3, 0.2), "wood"])
		for lx: float in [-0.75, 0.75]:
			panels.append([Vector3(bx + lx, 0.22, 23.9), Vector3(0.1, 0.44, 0.45), dark, "metal"])
	# A delivery van parked by the loading corner (solid, detailed body).
	blocks.append({"r": Vector4(21.2, 23.4, 4.4, 2.0), "h": 1.55, "color": Color(0.88, 0.88, 0.84), "mat": "painted_metal"})
	panels.append([Vector3(21.2, 1.9, 23.4), Vector3(3.9, 0.65, 1.92), Color(0.88, 0.88, 0.84), "painted_metal"])
	panels.append([Vector3(21.2, 2.2, 23.4), Vector3(1.2, 0.2, 1.2), Color(0.62, 0.64, 0.65), "metal"])
	# Long side facing the store: cab window, cargo door, handles and rub strip.
	for sz: float in [22.36, 24.44]:
		panels.append([Vector3(21.2, 0.72, sz), Vector3(4.18, 0.55, 0.05), Color(0.82, 0.83, 0.8), "painted_metal"])
		panels.append([Vector3(19.9, 1.52, sz), Vector3(1.15, 0.58, 0.04), Color(0.32, 0.45, 0.52, 0.4), "glass"])
		panels.append([Vector3(22.15, 1.5, sz), Vector3(1.75, 0.75, 0.03), Color(0.86, 0.87, 0.84), "painted_metal"])
		panels.append([Vector3(22.15, 1.5, sz + (-0.03 if sz < 23.0 else 0.03)), Vector3(1.55, 0.06, 0.02), Color(0.7, 0.71, 0.7), "metal"])
		panels.append([Vector3(22.95, 1.35, sz), Vector3(0.08, 0.35, 0.05), dark, "metal"])
		panels.append([Vector3(21.2, 1.13, sz), Vector3(4.2, 0.12, 0.05), Color(0.5, 0.52, 0.53), "metal"])
	# Windscreen, bumpers and four wheels.
	panels.append([Vector3(18.97, 1.52, 23.4), Vector3(0.05, 0.75, 1.65), Color(0.32, 0.45, 0.52, 0.4), "glass"])
	for bx: float in [18.94, 23.46]:
		panels.append([Vector3(bx, 0.42, 23.4), Vector3(0.1, 0.32, 1.98), Color(0.22, 0.24, 0.25), "metal"])
		panels.append([Vector3(bx, 1.15, 23.4), Vector3(0.08, 0.16, 1.9), Color(0.78, 0.79, 0.76), "metal"])
	for wx: float in [19.7, 22.7]:
		for wz: float in [22.34, 24.46]:
			panels.append([Vector3(wx, 0.34, wz), Vector3(0.68, 0.68, 0.16), Color(0.12, 0.13, 0.14), "painted_metal"])
	signs.append([Vector3(21.2, 1.72, 22.31), 180.0, "FRESH FOODS", 2.8, Color(0.12, 0.36, 0.32)])
	signs.append([Vector3(23.51, 1.8, 23.4), 90.0, "DELIVERIES", 2.0, Color(0.22, 0.24, 0.26)])
	# Street trees in the apron corners.
	trees.append([Vector3(-23.4, 0, 23.6), 5.6])

	# ---- facade: stone plinth, fascia, parapet, downpipes, sconces, vents and service doors
	for sx: float in [-22.27, 22.27]:
		panels.append([Vector3(sx, 0.49, 0.0), Vector3(0.08, 0.98, 36.6), Color(0.42, 0.42, 0.4), "concrete"])
	panels.append([Vector3(0, 0.49, -18.27), Vector3(44.6, 0.98, 0.08), Color(0.42, 0.42, 0.4), "concrete"])
	panels.append([Vector3(0, 4.42, 18.31), Vector3(44.0, 0.34, 0.12), teal, "painted_metal"])
	panels.append([Vector3(0, 4.42, -18.31), Vector3(44.0, 0.34, 0.12), teal, "painted_metal"])
	panels.append([Vector3(-22.31, 4.42, 0), Vector3(0.12, 0.34, 36.0), teal, "painted_metal"])
	panels.append([Vector3(22.31, 4.42, 0), Vector3(0.12, 0.34, 36.0), teal, "painted_metal"])
	panels.append([Vector3(0, 4.79, 18.2), Vector3(44.3, 0.14, 0.55), dark, "metal"])
	panels.append([Vector3(0, 4.79, -18.2), Vector3(44.3, 0.14, 0.55), dark, "metal"])
	panels.append([Vector3(-22.2, 4.79, 0), Vector3(0.55, 0.14, 36.3), dark, "metal"])
	panels.append([Vector3(22.2, 4.79, 0), Vector3(0.55, 0.14, 36.3), dark, "metal"])
	for dp: Array in [[-22.32, 17.7], [-22.32, -17.7], [22.32, 17.7], [22.32, -17.7]]:
		panels.append([Vector3(float(dp[0]), 2.35, float(dp[1])), Vector3(0.09, 4.4, 0.09), dark, "metal"])
		panels.append([Vector3(float(dp[0]), 0.16, float(dp[1])), Vector3(0.18, 0.12, 0.18), dark, "metal"])
	for vent_x: float in [-14.0, 13.0]:
		panels.append([Vector3(vent_x, 4.02, 18.36), Vector3(1.3, 0.55, 0.1), Color(0.38, 0.4, 0.41), "metal"])
		for vy: float in [-0.18, -0.06, 0.06, 0.18]:
			panels.append([Vector3(vent_x, 4.02 + vy, 18.42), Vector3(1.15, 0.035, 0.03), Color(0.24, 0.26, 0.27)])
	for vent_z: float in [-6.0, 7.0]:
		panels.append([Vector3(22.36, 4.02, vent_z), Vector3(0.1, 0.55, 1.3), Color(0.38, 0.4, 0.41), "metal"])
		for vy: float in [-0.18, -0.06, 0.06, 0.18]:
			panels.append([Vector3(22.42, 4.02 + vy, vent_z), Vector3(0.03, 0.035, 1.15), Color(0.24, 0.26, 0.27)])
	for vent_z: float in [-8.0]:
		panels.append([Vector3(-22.36, 4.02, vent_z), Vector3(0.1, 0.55, 1.3), Color(0.38, 0.4, 0.41), "metal"])
		for vy: float in [-0.18, -0.06, 0.06, 0.18]:
			panels.append([Vector3(-22.42, 4.02 + vy, vent_z), Vector3(0.03, 0.035, 1.15), Color(0.24, 0.26, 0.27)])
	# Warm sconces wash the storefront at night; they read as small metal lanterns by day.
	for sx: float in [-16.0, -8.0, 8.0, 16.0]:
		panels.append([Vector3(sx, 3.12, 18.38), Vector3(0.2, 0.4, 0.2), dark, "metal"])
		panels.append([Vector3(sx, 3.12, 18.49), Vector3(0.12, 0.26, 0.04), warm, "glass"])
		lights.append([Vector3(sx, 3.08, 18.62), warm, 5.5, 0.7])
	# Two big exterior department posters fill the piers between the shop windows.
	for ep: Array in [[-12.35, 2.9, 2.55, Color(0.24, 0.42, 0.22), "FRESH PRODUCE", Color(0.16, 0.34, 0.18)],
			[11.85, 2.7, 2.35, Color(0.46, 0.32, 0.18), "WEEKLY DEALS", Color(0.52, 0.16, 0.12)]]:
		var epx: float = float(ep[0])
		var epw: float = float(ep[2])
		panels.append([Vector3(epx, 2.15, 18.34), Vector3(epw, 1.1, 0.06), ep[3], "painted_metal"])
		signs.append([Vector3(epx, 2.15, 18.39), 0.0, str(ep[4]), epw - 0.2, ep[5]])
	# Goods-in roller door, canopy and dock markings on the rear elevation.
	panels.append([Vector3(0, 1.6, -18.38), Vector3(5.0, 3.2, 0.1), Color(0.36, 0.38, 0.39), "painted_metal"])
	for sy: float in [0.4, 0.8, 1.2, 1.6, 2.0, 2.4, 2.8]:
		panels.append([Vector3(0, sy, -18.44), Vector3(4.85, 0.06, 0.05), Color(0.24, 0.26, 0.27)])
	panels.append([Vector3(0, 3.34, -18.42), Vector3(5.4, 0.16, 0.16), Color(0.9, 0.78, 0.2), "painted_metal"])
	panels.append([Vector3(0, 3.55, -18.95), Vector3(5.6, 0.1, 1.3), Color(0.2, 0.22, 0.23), "metal"])
	for dx: float in [-2.9, 2.9]:
		panels.append([Vector3(dx, 1.7, -18.44), Vector3(0.12, 3.4, 0.18), dark, "metal"])
	signs.append([Vector3(0, 3.9, -18.44), 180.0, "GOODS IN  ·  DELIVERIES", 3.6, Color(0.2, 0.22, 0.24)])
	panels.append([Vector3(0, 0.12, -18.82), Vector3(5.4, 0.24, 0.9), Color(0.55, 0.55, 0.51), "concrete"])
	marks.append([Rect2(-2.4, -20.5, 4.8, 0.12), Color(0.9, 0.78, 0.2)])
	panels.append([Vector3(11.75, 2.2, -18.35), Vector3(2.4, 1.05, 0.06), Color(0.3, 0.42, 0.34), "painted_metal"])
	signs.append([Vector3(11.75, 2.2, -18.4), 180.0, "STAFF PARKING", 2.2, Color(0.18, 0.34, 0.2)])
	panels.append([Vector3(-11.75, 2.0, -18.36), Vector3(1.8, 0.8, 0.05), Color(0.54, 0.5, 0.4), "painted_metal"])
	signs.append([Vector3(-11.75, 2.0, -18.41), 180.0, "RECEIVING", 1.6, Color(0.4, 0.28, 0.12)])
	panels.append([Vector3(3.6, 1.9, -18.26), Vector3(0.7, 0.45, 0.12), Color(0.32, 0.34, 0.35), "metal"])
	panels.append([Vector3(-3.0, 1.45, -18.36), Vector3(0.45, 0.9, 0.14), Color(0.5, 0.22, 0.14), "painted_metal"])
	lights.append([Vector3(0.0, 3.1, -18.7), warm, 8.0, 0.8])
	# Staff doors on the back and side elevations (visual service doors).
	panels.append([Vector3(8.0, 1.1, -18.31), Vector3(1.25, 2.2, 0.1), Color(0.3, 0.34, 0.35), "painted_metal"])
	panels.append([Vector3(8.0, 2.24, -18.33), Vector3(1.45, 0.12, 0.16), dark, "metal"])
	panels.append([Vector3(8.0, 1.1, -18.37), Vector3(0.06, 0.36, 0.06), steel, "metal"])
	panels.append([Vector3(8.25, 2.65, -18.34), Vector3(1.8, 0.5, 0.2), Color(0.36, 0.12, 0.12), "painted"])
	panels.append([Vector3(22.31, 1.1, -11.7), Vector3(0.1, 2.2, 1.2), Color(0.3, 0.34, 0.35), "painted_metal"])
	panels.append([Vector3(22.33, 2.24, -11.7), Vector3(0.16, 0.12, 1.4), dark, "metal"])
	panels.append([Vector3(22.37, 1.1, -11.7), Vector3(0.06, 0.36, 0.06), steel, "metal"])
	panels.append([Vector3(-22.31, 1.1, -16.7), Vector3(0.1, 2.2, 1.2), Color(0.3, 0.34, 0.35), "painted_metal"])
	panels.append([Vector3(-22.33, 2.24, -16.7), Vector3(0.16, 0.12, 1.4), dark, "metal"])
	panels.append([Vector3(-22.37, 1.1, -16.7), Vector3(0.06, 0.36, 0.06), steel, "metal"])

	# ---- service alley: dumpsters, pallets, condensers, pipes and a low hedge screen
	for dz: float in [-8.0, 8.0]:
		blocks.append({"r": Vector4(dz, -24.2, 2.0, 1.1), "h": 1.35, "color": Color(0.2, 0.36, 0.27), "mat": "painted_metal"})
		panels.append([Vector3(dz, 1.42, -24.2), Vector3(2.08, 0.14, 1.16), Color(0.16, 0.3, 0.22), "painted_metal"])
		panels.append([Vector3(dz - 0.6, 1.5, -24.2), Vector3(0.55, 0.03, 0.9), dark, "metal"])
		for wx: float in [-0.7, 0.7]:
			panels.append([Vector3(dz + wx, 0.18, -23.6), Vector3(0.25, 0.36, 0.15), Color(0.1, 0.11, 0.12), "painted_metal"])
		signs.append([Vector3(dz, 1.05, -23.62), 0.0, "WASTE ONLY", 1.5, Color(0.18, 0.3, 0.2)])
	for pz: float in [-19.1, -20.1]:
		dressing.append([pallet, Vector3(-14.5, 0, pz), 90.0])
		dressing.append([cardboard, Vector3(-14.5, 0.45, pz), 20.0])
	dressing.append([metal_crate, Vector3(14.2, 0, -19.0), 0.0])
	dressing.append([metal_crate, Vector3(14.2, 0.8, -19.0), 15.0])
	dressing.append([pallet, Vector3(15.6, 0, -19.0), 0.0])
	# Wall-mounted condensers and pipework on the east alley.
	for az: float in [-2.5, 5.5]:
		panels.append([Vector3(22.42, 3.3, az), Vector3(0.32, 0.9, 1.3), Color(0.6, 0.62, 0.63), "metal"])
		panels.append([Vector3(22.6, 3.3, az), Vector3(0.04, 0.7, 1.1), Color(0.42, 0.44, 0.45), "metal"])
		for vy: float in [-0.22, 0.0, 0.22]:
			panels.append([Vector3(22.63, 3.3 + vy, az), Vector3(0.02, 0.05, 0.9), dark])
	panels.append([Vector3(22.38, 1.9, -8.8), Vector3(0.1, 3.2, 0.1), Color(0.36, 0.37, 0.36), "metal"])
	panels.append([Vector3(22.38, 1.9, -3.0), Vector3(0.1, 3.2, 0.1), Color(0.36, 0.37, 0.36), "metal"])
	panels.append([Vector3(22.38, 0.9, 8.8), Vector3(0.35, 1.8, 0.5), Color(0.34, 0.36, 0.36), "metal"])
	signs.append([Vector3(22.27, 2.6, 15.7), 90.0, "DELIVERIES", 2.2, Color(0.22, 0.24, 0.26)])
	panels.append([Vector3(22.36, 2.2, 6.4), Vector3(0.06, 1.0, 2.2), Color(0.56, 0.4, 0.24), "painted_metal"])
	signs.append([Vector3(22.41, 2.2, 6.4), 90.0, "FRESHLY BAKED", 2.0, Color(0.42, 0.26, 0.1)])
	panels.append([Vector3(22.31, 2.85, 14.3), Vector3(0.22, 0.5, 0.22), dark, "metal"])
	lights.append([Vector3(22.56, 2.75, 14.3), cool, 6.0, 0.7])
	panels.append([Vector3(-22.31, 2.85, 5.0), Vector3(0.22, 0.5, 0.22), dark, "metal"])
	lights.append([Vector3(-22.56, 2.75, 5.0), cool, 6.0, 0.7])
	panels.append([Vector3(25.65, 2.85, 8.0), Vector3(0.22, 0.5, 0.22), dark, "metal"])
	panels.append([Vector3(25.7, 1.85, 8.0), Vector3(0.08, 1.5, 0.08), dark, "metal"]) # lamp pole on the low wall
	lights.append([Vector3(25.47, 2.75, 8.0), cool, 6.0, 0.7])
	dressing.append([6, Vector3(24.7, 0, -9.0), 0.0])
	dressing.append([48, Vector3(24.7, 0, 1.1), 90.0])
	dressing.append([cardboard, Vector3(24.7, 0.45, 1.1), 20.0])
	dressing.append([metal_crate, Vector3(24.9, 0, -2.2), 90.0])
	panels.append([Vector3(25.7, 0.03, 0.0), Vector3(0.3, 0.05, 5.0), Color(0.16, 0.17, 0.18), "metal"])
	panels.append([Vector3(25.72, 0.62, 6.0), Vector3(0.04, 0.75, 1.05), Color(0.56, 0.48, 0.3), "painted_metal"])
	signs.append([Vector3(25.66, 0.62, 6.0), 270.0, "NO PARKING", 0.95, Color(0.44, 0.14, 0.1)])
	signs.append([Vector3(8.25, 2.65, -18.46), 180.0, "STAFF ENTRANCE", 1.8, Color(0.3, 0.12, 0.12)])
	signs.append([Vector3(22.36, 3.12, -11.7), 90.0, "STAFF ONLY", 1.8, Color(0.3, 0.12, 0.12)])
	# A couple of hedge planter runs soften the long service walls.
	for hz: float in [-21.5, -16.0, -10.5, 4.0, 10.0, 15.5]:
		for side: float in [-1.0, 1.0]:
			blocks.append({"r": Vector4(side * 25.3, hz, 0.8, 3.4), "h": 0.48,
				"color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
			for bi in 3:
				var bz := hz - 1.15 + float(bi) * 1.15
				var bh := 0.55 + 0.15 * float(bi % 2)
				panels.append([Vector3(side * 25.3, 0.48 + bh * 0.5, bz), Vector3(0.7, bh, 1.0), hedge, "grass"])
	for hx: float in [-20.5, -12.0, 12.0, 20.5]:
		blocks.append({"r": Vector4(hx, -25.3, 3.4, 0.8), "h": 0.48,
			"color": Color(0.48, 0.47, 0.43), "mat": "concrete"})
		for bi in 3:
			var bx := hx - 1.15 + float(bi) * 1.15
			var bh := 0.55 + 0.15 * float(bi % 2)
			panels.append([Vector3(bx, 0.48 + bh * 0.5, -25.3), Vector3(1.0, bh, 0.7), hedge, "grass"])
	# Front boundary planting, seen through the entrance and the shop windows.
	for hx: float in [-18.0, -9.0, 9.0, 18.0]: # the middle bed gave way to the props' lobby
		blocks.append({"r": Vector4(hx, 25.05, 4.2, 0.85), "h": 0.4,
			"color": Color(0.46, 0.45, 0.42), "mat": "concrete"})
		for bi in 4:
			var bx := hx - 1.55 + float(bi) * 1.03
			var bh := 0.8 + 0.2 * float((bi + absi(int(hx))) % 2)
			panels.append([Vector3(bx, 0.4 + bh * 0.5, 25.05), Vector3(0.95, bh, 0.7), hedge, "grass"])
	# Wall-mounted alley lights.
	for al: Array in [[-9.4, -18.31, 0.0], [22.31, -5.1, 90.0]]:
		panels.append([Vector3(float(al[0]), 3.15, float(al[1])), Vector3(0.22, 0.3, 0.22), dark, "metal"])
	lights.append([Vector3(-9.4, 3.0, -18.66), cool, 7.0, 0.8])
	lights.append([Vector3(22.66, 3.0, -5.0), cool, 7.0, 0.8])

	# ---- across the boundary: road, markings, tall lamps, parked cars, trees and a skyline
	marks.append([Rect2(-70.0, 32.95, 140.0, 0.1), Color(0.85, 0.78, 0.5)])
	marks.append([Rect2(-70.0, 33.25, 140.0, 0.1), Color(0.85, 0.78, 0.5)])
	for zx: float in [-1.8, -1.2, -0.6, 0.0, 0.6, 1.2, 1.8]:
		marks.append([Rect2(zx, 29.2, 0.34, 7.6), Color(0.86, 0.86, 0.82)])
	for sx: float in [-24.0, 0.0, 24.0]:
		panels.append([Vector3(sx, 2.7, 27.1), Vector3(0.14, 5.4, 0.14), Color(0.28, 0.29, 0.3), "metal"])
		panels.append([Vector3(sx, 5.34, 27.6), Vector3(0.14, 0.12, 1.1), Color(0.28, 0.29, 0.3), "metal"])
		panels.append([Vector3(sx, 5.24, 28.05), Vector3(0.55, 0.2, 0.45), Color(0.86, 0.84, 0.72), "painted_metal"])
		lights.append([Vector3(sx, 5.08, 28.05), warm, 15.0, 0.9])
	for cx: float in [-13.0, 3.0, 19.0]:
		dressing.append([car, Vector3(cx, 0, 30.6), 90.0])
	for tx: float in [-34.0, -20.0, 10.0, 30.0, 48.0]:
		trees.append([Vector3(tx, 0, 38.6), 7.0 + absf(tx) * 0.025])
	var blocks_front: Array = [
		[-44.0, 11.0, 16.0, Color(0.62, 0.52, 0.42), Color(0.18, 0.3, 0.34), "MARKET"],
		[-25.0, 8.0, 15.0, Color(0.78, 0.73, 0.62), Color(0.44, 0.25, 0.14), "CAFE"],
		[-6.0, 14.0, 18.0, Color(0.7, 0.63, 0.53), Color(0.2, 0.34, 0.3), "HIGH STREET"],
		[15.0, 9.0, 16.0, Color(0.72, 0.65, 0.55), Color(0.16, 0.36, 0.26), "PHARMACY"],
		[36.0, 12.0, 17.0, Color(0.55, 0.5, 0.45), Color(0.36, 0.14, 0.14), "CINEMA"],
	]
	for b: Array in blocks_front:
		var bx: float = float(b[0])
		var bh: float = float(b[1])
		var bw: float = float(b[2])
		var body: Color = b[3]
		var accent: Color = b[4]
		var label: String = str(b[5])
		panels.append([Vector3(bx, bh * 0.5, 47.0), Vector3(bw, bh, 10.0), body, "concrete"])
		panels.append([Vector3(bx, bh + 0.16, 47.0), Vector3(bw + 0.5, 0.32, 10.5), dark, "metal"])
		panels.append([Vector3(bx, 1.6, 41.94), Vector3(bw - 2.0, 2.4, 0.08), Color(0.3, 0.42, 0.5), "glass"])
		panels.append([Vector3(bx, 3.0, 42.3), Vector3(bw - 1.2, 0.16, 0.9), accent, "painted_metal"])
		for fy: float in [6.0, 8.6, 11.2, 13.8]:
			if fy < bh - 1.2:
				panels.append([Vector3(bx, fy, 41.93), Vector3(bw - 2.0, 1.0, 0.06), Color(0.34, 0.45, 0.53), "glass"])
				panels.append([Vector3(bx, fy + 0.66, 41.92), Vector3(bw - 2.0, 0.2, 0.05), dark, "painted_metal"])
		for mx: float in [-0.33, 0.0, 0.33]:
			panels.append([Vector3(bx + bw * mx * 0.5, 1.6, 41.99), Vector3(0.1, 2.4, 0.05), dark, "metal"])
		signs.append([Vector3(bx, 3.75, 42.02), 180.0, label, minf(bw - 2.0, 4.2), accent])
		panels.append([Vector3(bx - bw * 0.24, bh + 1.0, 47.0), Vector3(2.2, 1.4, 2.2), Color(0.45, 0.46, 0.47), "metal"])
		panels.append([Vector3(bx + bw * 0.22, bh + 0.7, 46.0), Vector3(1.4, 0.8, 1.4), Color(0.55, 0.56, 0.55), "metal"])
	# A far tree line and simple side-street buildings close every window view.
	for tx: float in [-62.0, -50.0, 56.0, 68.0]:
		trees.append([Vector3(tx, 0, 44.0), 9.0])
	for sx: float in [-40.0, 40.0]:
		panels.append([Vector3(sx, 5.0, 10.0), Vector3(14.0, 10.0, 30.0), Color(0.6, 0.57, 0.5), "concrete"])
		panels.append([Vector3(sx, 10.2, 10.0), Vector3(14.5, 0.4, 30.5), dark, "metal"])
		for fy: float in [3.0, 6.0, 9.0]:
			panels.append([Vector3(sx + (7.05 if sx < 0.0 else -7.05), fy, 10.0), Vector3(0.06, 1.1, 26.0),
				Color(0.36, 0.46, 0.53), "glass"])
	# Rear service road backdrop: low industrial units and trees behind the back wall.
	for b in [[-29.0, 7.0, 15.0, Color(0.55, 0.5, 0.45), "STORAGE"],
			[0.0, 9.0, 18.0, Color(0.48, 0.55, 0.6), "WORKS"],
			[29.0, 6.0, 15.0, Color(0.6, 0.55, 0.48), "DEPOT"]]:
		var bx: float = float(b[0])
		var bh: float = float(b[1])
		var bw: float = float(b[2])
		var body: Color = b[3]
		panels.append([Vector3(bx, bh * 0.5, -38.0), Vector3(bw, bh, 8.0), body, "concrete"])
		panels.append([Vector3(bx, bh + 0.18, -38.0), Vector3(bw + 0.4, 0.36, 8.4), dark, "metal"])
		panels.append([Vector3(bx, 2.0, -33.94), Vector3(bw - 2.0, 1.8, 0.06), Color(0.32, 0.42, 0.48), "glass"])
		panels.append([Vector3(bx, 4.2, -33.92), Vector3(bw - 1.4, 0.16, 0.7), Color(0.28, 0.3, 0.31), "painted_metal"])
		signs.append([Vector3(bx, 3.3, -33.9), 0.0, str(b[4]), minf(bw - 4.0, 3.4), Color(0.2, 0.22, 0.24)])
	for tx: float in [-42.0, -16.0, 16.0, 42.0]:
		trees.append([Vector3(tx, 0, -31.0), 7.5])


	# ---- ceiling lamps: bright enough that no corner of the store goes dark
	for lz: float in [-8.0, 0.0, 7.0]:
		for lx: float in [-9.0, 0.0, 9.0]:
			hang.append([Vector3(lx, 3.25, lz), warm, 12.0, 1.5])
	for lz: float in [-2.0, 8.0, 15.0]:
		hang.append([Vector3(-17.0, 3.15, lz), warm, 11.0, 1.4])
		hang.append([Vector3(17.0, 3.15, lz), Color(1.0, 0.89, 0.72) if lz < 0.0 else warm, 11.0, 1.4])
	for lx: float in [-17.0, 0.0]:
		hang.append([Vector3(lx, 3.2, -15.0), Color(0.8, 0.87, 0.93), 11.0, 1.4])
	hang.append([Vector3(14.6, 3.2, -15.0), warm, 6.0, 1.0]) # staff room
	hang.append([Vector3(19.6, 3.2, -15.0), warm, 6.0, 1.0]) # manager's office
	hang.append([Vector3(-17.0, 3.2, -11.0), warm, 9.0, 1.1])
	hang.append([Vector3(-17.0, 3.2, -16.3), Color(0.8, 0.87, 0.93), 9.0, 1.1])
	hang.append([Vector3(16.0, 3.2, -11.0), Color(0.8, 0.87, 0.93), 9.0, 1.1])
	hang.append([Vector3(0.0, 3.15, 11.0), warm, 12.0, 1.5])
	hang.append([Vector3(0.0, 3.15, 16.0), warm, 11.0, 1.4])

	# ---- checkout lanes with belts, impulse shelves, baskets and queue markings
	var lane_x: Array[float] = [-9.0, 0.0, 9.0]
	for li in lane_x.size():
		var cx: float = lane_x[li]
		blocks.append({"r": Vector4(cx, 13, 5, 1.4), "h": 1.0, "color": counter})
		panels.append([Vector3(cx, 1.012, 13.15), Vector3(3.4, 0.024, 0.9), Color(0.16, 0.17, 0.19)])
		panels.append([Vector3(cx, 1.03, 12.7), Vector3(0.08, 0.06, 0.2), Color(0.55, 0.57, 0.6)])
		panels.append([Vector3(cx, 0.54, 13.71), Vector3(4.7, 0.72, 0.02), Color(0.62, 0.55, 0.42)])
		panels.append([Vector3(cx, 0.1, 13.72), Vector3(4.7, 0.2, 0.03), Color(0.22, 0.24, 0.26)])
		panels.append([Vector3(cx, 1.01, 13.73), Vector3(4.8, 0.04, 0.05), Color(0.4, 0.42, 0.44)])
		signs.append([Vector3(cx, 0.56, 13.735), 0.0, "TODAY'S DEALS", 2.0,
			Color(0.62, 0.12, 0.1) if li % 2 == 0 else Color(0.14, 0.32, 0.24)])
		fixed.append([36, Vector3(cx, 1.0, 12.9), 0.0]) # register
		fixed.append([32, Vector3(cx - 1.85, 1.0, 13.0), 90.0]) # cereal impulse
		if li < 2:
			fixed.append([33, Vector3(cx + 1.85, 1.0, 13.0), 270.0]) # cans impulse
		fixed.append([basket, Vector3(cx + 2.0, 0, 14.35), 0.0])
		marks.append([Rect2(cx - 2.25, 14.25, 0.1, 2.9), Color(0.9, 0.86, 0.62)])
		marks.append([Rect2(cx + 2.25, 14.25, 0.1, 2.9), Color(0.9, 0.86, 0.62)])
		signs.append([Vector3(cx, 3.34, 12.35), 0.0, "LANE %d" % (li + 1), 1.4, Color(0.14, 0.28, 0.4)])
		for rx: float in [-0.55, 0.55]:
			panels.append([Vector3(cx + rx, 3.88, 12.35), Vector3(0.03, 0.45, 0.03), Color(0.18, 0.2, 0.22)])
		# Counter joinery: end caps, top rim, card reader, printer and bag stack.
		for ex: float in [-2.53, 2.53]:
			panels.append([Vector3(cx + ex, 0.52, 13.0), Vector3(0.06, 0.92, 1.38), Color(0.44, 0.34, 0.22), "wood"])
			panels.append([Vector3(cx + ex, 1.02, 13.0), Vector3(0.1, 0.05, 1.5), dark, "metal"])
		panels.append([Vector3(cx, 1.02, 12.28), Vector3(5.06, 0.05, 0.1), dark, "metal"])
		panels.append([Vector3(cx, 1.02, 13.72), Vector3(5.06, 0.05, 0.1), dark, "metal"])
		panels.append([Vector3(cx - 1.35, 1.09, 13.52), Vector3(0.26, 0.14, 0.18), dark, "painted_metal"])
		panels.append([Vector3(cx - 1.35, 1.16, 13.47), Vector3(0.18, 0.07, 0.02), Color(0.55, 0.85, 0.62), "glass"])
		panels.append([Vector3(cx + 1.3, 1.09, 12.75), Vector3(0.28, 0.18, 0.3), Color(0.72, 0.74, 0.75), "painted_metal"])
		for bag: float in [0.0, 0.36, 0.72]:
			panels.append([Vector3(cx + 2.25, 1.08 + bag, 12.7), Vector3(0.3, 0.3, 0.22), Color(0.92, 0.88, 0.76), "fabric"])
		# A row of magazines at the lane head makes the counter feel stocked.
		for mi in 5:
			panels.append([Vector3(cx - 2.1 + float(mi) * 0.23, 1.14, 13.62), Vector3(0.2, 0.26, 0.03),
				[Color(0.7, 0.2, 0.18), Color(0.2, 0.4, 0.62), Color(0.85, 0.7, 0.2), Color(0.28, 0.55, 0.32), Color(0.6, 0.3, 0.6)][mi]])
		panels.append([Vector3(cx - 2.1, 0.98, 13.6), Vector3(1.15, 0.04, 0.18), dark, "metal"])

	# ---- grocery gondolas (map prop rework): five gondolas, each in two 7 m runs either side of a
	# cross aisle, 3 m clear aisles and an end cap at both ends of every run. Each run is a section.
	var shelf_x: Array[float] = [-8.4, -4.2, 0.0, 4.2, 8.4]
	var runs: Array = [[-8.0, 7.0], [2.5, 7.0]] # [centre z, length]
	var chips := PropLibrary.id_of("Chip Bags")
	var pasta := PropLibrary.id_of("Pasta Boxes")
	var juice := PropLibrary.id_of("Juice Bottles")
	var water := PropLibrary.id_of("Water Pack")
	var detergent := PropLibrary.id_of("Detergent Jug")
	var tissue := PropLibrary.id_of("Toilet Paper")
	# [run A (back), run B (front)] per gondola: decoy section, then the static fill
	var shelf_sections: Array = [
		[33, pasta, 33, pasta], [32, chips, loaf, pasta],
		[pasta, 33, 32, 33], [chips, 32, chips, loaf],
		[juice, water, soda_crate, juice], [soda_crate, juice, water, 1],
		[tissue, detergent, tissue, 1], [detergent, tissue, detergent, juice],
		[detergent, tissue, detergent, tissue], [32, 33, pasta, chips],
	]
	var shelf_fill: Array = [
		[33, pasta, 33, chips], [32, chips, pasta, loaf],
		[pasta, 33, 32, 33], [chips, 32, chips, loaf],
		[juice, water, soda_crate, juice], [soda_crate, juice, water, juice],
		[tissue, detergent, tissue, detergent], [detergent, tissue, detergent, tissue],
		[detergent, tissue, detergent, tissue], [32, 33, pasta, chips],
	]
	var headers: Array = [
		["CANS", "PASTA"], ["SNACKS", "BREAD"], ["DRY GOODS", "CANS"], ["SNACKS", "CEREAL"], ["JUICE", "WATER"],
		["DRINKS", "SODA"], ["PAPER", "HOUSEHOLD"], ["HOUSEHOLD", "LAUNDRY"], ["CLEANING", "CLEANING"], ["BREAKFAST", "SNACKS"],
	]
	var slot_off: Array[float] = [-2.55, -0.85, 0.85, 2.55]
	var goods_levels: Array[float] = [0.4, 1.08, 1.80]
	var gi := 0
	for si in shelf_x.size():
		var sx: float = shelf_x[si]
		for ri in runs.size():
			var rz: float = float(runs[ri][0])
			var rl: float = float(runs[ri][1])
			var sec := si * 2 + ri
			blocks.append({"r": Vector4(sx, rz, 1.2, rl), "h": 0.4, "color": shelf})
			blocks.append({"r": Vector4(sx, rz - rl * 0.5 + 0.15, 1.2, 0.3), "h": 2.7, "color": steel})
			blocks.append({"r": Vector4(sx, rz + rl * 0.5 - 0.15, 1.2, 0.3), "h": 2.7, "color": steel})
			# solid back panel down the middle, so each aisle is its own corridor
			blocks.append({"r": Vector4(sx, rz, 0.1, rl), "h": 2.48, "color": shelf})
			for level_y: float in [1.04, 1.76, 2.48]:
				platforms.append({"r": Vector4(sx, rz, 1.2, rl), "y": level_y, "t": 0.08, "color": steel})
			for side: float in [-1.0, 1.0]:
				for price_y: float in [1.06, 1.78]:
					panels.append([Vector3(sx + side * 0.617, price_y, rz), Vector3(0.012, 0.05, rl - 0.4), Color(0.92, 0.86, 0.62)])
				panels.append([Vector3(sx + side * 0.615, 2.46, rz), Vector3(0.02, 0.12, rl - 0.2), Color(0.34, 0.36, 0.38)])
				signs.append([Vector3(sx + side * 0.66, 2.72, rz + rl * 0.5 - 0.75), 90.0 if side < 0.0 else 270.0,
					str(headers[sec][0 if side < 0.0 else 1]), 1.0, Color(0.18, 0.3, 0.36)])
			var rows := {} # "side:level" -> [[z, half width], ...]
			for off: float in slot_off:
				for li in 3:
					var section: Array = shelf_sections[sec]
					var id: int = int(section[gi % section.size()])
					var side_index: int = gi % 2
					var side: float = -0.33 if side_index == 0 else 0.33
					fixed.append([id, Vector3(sx + side, goods_levels[li], rz + off), 270.0 if side_index == 0 else 90.0])
					var key := "%d:%d" % [side_index, li]
					var row: Array = rows.get(key, [])
					row.append([rz + off, PropLibrary.size(id).x * 0.5])
					rows[key] = row
					gi += 1
			# dense static stock: same prop visuals, but not decoys and not collidable
			for side_index in 2:
				for li in 3:
					_shelf_row(dressing, shelf_fill[sec], sx + (-0.33 if side_index == 0 else 0.33), goods_levels[li],
						270.0 if side_index == 0 else 90.0, rz - rl * 0.5 + 0.35, rz + rl * 0.5 - 0.35, rows.get("%d:%d" % [side_index, li], []))
			# end caps (their promotions are hand-placed decoys)
			for e: float in [-1.0, 1.0]:
				var ez := rz + e * (rl * 0.5 + 0.3)
				blocks.append({"r": Vector4(sx, ez, 1.2, 0.6), "h": 0.9, "color": counter})
				panels.append([Vector3(sx, 0.92, ez), Vector3(1.24, 0.03, 0.64), Color(0.66, 0.68, 0.7)])
	# Structural columns down the long span, with painted bases and caps.
	for col: Array in [[-12.0, -8.0], [-12.0, 6.0], [12.0, -8.0], [12.0, 6.0]]:
		var colx: float = float(col[0])
		var colz: float = float(col[1])
		blocks.append({"r": Vector4(colx, colz, 0.5, 0.5), "h": 4.08, "color": teal, "mat": "painted_metal"})
		panels.append([Vector3(colx, 0.18, colz), Vector3(0.68, 0.36, 0.68), dark, "painted_metal"])
		panels.append([Vector3(colx, 3.9, colz), Vector3(0.66, 0.2, 0.66), dark, "painted_metal"])
		panels.append([Vector3(colx, 0.95, colz), Vector3(0.54, 0.08, 0.54), Color(0.9, 0.82, 0.55), "painted"])

	# ---- stock room (map prop rework): racks on the back and west walls (base, two boards, uprights),
	# pallets with loads, a box block, milk crates by the doors; the hunters' spawn stays clear.
	for rk: Array in [[Vector4(-17.1, -17.3, 9.0, 1.0), true], [Vector4(-21.3, -14.4, 1.0, 4.4), false]]:
		var rr: Vector4 = rk[0]
		blocks.append({"r": rr, "h": 0.4, "color": shelf})
		for level_y: float in [1.04, 1.76]:
			platforms.append({"r": rr, "y": level_y, "t": 0.08, "color": steel})
		var along_x: bool = rk[1]
		var n_up := int(roundf((rr.z if along_x else rr.w) / 1.5))
		for u in n_up + 1:
			var t := -0.5 + float(u) / float(n_up)
			for edge: float in [-0.47, 0.47]:
				var up := Vector3(rr.x + t * rr.z, 1.05, rr.y + edge * rr.w) if along_x else Vector3(rr.x + edge * rr.z, 1.05, rr.y + t * rr.w)
				panels.append([up, Vector3(0.06, 2.1, 0.06), Color(0.25, 0.4, 0.62), "painted_metal"])
	# Back-room detail: first-aid box, strip curtain, safety board.
	panels.append([Vector3(-12.21, 1.75, -12.3), Vector3(0.05, 0.7, 0.45), cream, "painted"])
	panels.append([Vector3(-12.18, 1.75, -12.3), Vector3(0.02, 0.32, 0.1), Color(0.72, 0.12, 0.1), "painted"])
	panels.append([Vector3(-12.18, 1.75, -12.3), Vector3(0.02, 0.1, 0.32), Color(0.72, 0.12, 0.1), "painted"])
	for strip in 5:
		panels.append([Vector3(-17.9 + float(strip) * 0.36, 1.65, -9.0), Vector3(0.3, 2.1, 0.03),
			Color(0.62, 0.76, 0.8, 0.16), "glass"])
	panels.append([Vector3(-17.0, 2.8, -9.0), Vector3(2.0, 0.1, 0.12), steel, "metal"])
	signs.append([Vector3(-17.0, 3.42, -9.23), 180.0, "STOCK ROOM", 2.0, Color(0.2, 0.24, 0.24)])
	panels.append([Vector3(-21.4, 1.9, -9.25), Vector3(0.9, 0.55, 0.04), Color(0.9, 0.78, 0.2), "painted"])
	panels.append([Vector3(-21.4, 1.9, -9.22), Vector3(0.72, 0.12, 0.02), dark, "painted"])

	# ---- west wall: a long dairy chiller, promotion island and break bench
	blocks.append({"r": Vector4(-21.4, -1.0, 1.2, 14.0), "h": 0.4, "color": shelf})
	blocks.append({"r": Vector4(-21.89, -1.0, 0.2, 14.0), "h": 2.48, "color": shelf})
	for level_y: float in [1.04, 1.76, 2.48]:
		platforms.append({"r": Vector4(-21.4, -1.0, 1.2, 14.0), "y": level_y, "t": 0.08, "color": steel})
		panels.append([Vector3(-20.79, level_y + 0.02, -1.0), Vector3(0.012, 0.05, 14.0), Color(0.92, 0.86, 0.62)])
	var dairy_slots: Array[float] = [-5.6, -1.6, 2.4]
	# Milk, juice and chilled packs (it held soup, cereal and watermelon). The middle shelf carries
	# cartons, yoghurt and cheese built from small boxes: the prop list has no dairy of its own.
	var dairy_ids := [juice, water, cooler, water, juice, soda_crate, juice, water, juice]
	var dairy_avoid: Array = [[], [], []]
	var di := 0
	for slot: float in dairy_slots:
		for li in 3:
			var id: int = int(dairy_ids[di % dairy_ids.size()])
			fixed.append([id, Vector3(-21.05, goods_levels[li], slot), 90.0])
			(dairy_avoid[li] as Array).append([slot, PropLibrary.size(id).x * 0.5])
			di += 1
	_shelf_row(dressing, [water, juice], -21.05, goods_levels[0], 90.0, -7.3, 5.3, dairy_avoid[0])
	_shelf_row(dressing, [juice, juice, water], -21.05, goods_levels[2], 90.0, -7.3, 5.3, dairy_avoid[2])
	var pack_n := 0
	var pack_z := -7.2
	while pack_z < 5.1:
		var clear := true
		for av: Array in dairy_avoid[1]:
			if absf(pack_z - float(av[0])) < 0.24 + float(av[1]):
				clear = false
		if clear:
			_dairy_pack(panels, Vector3(-21.0, goods_levels[1], pack_z), (pack_n / 4) % 3)
		pack_n += 1
		pack_z += 0.43
	# Framed glass doors on the dairy chiller, with handles and a proper header.
	for dz: float in [-6.0, -3.8, -1.6, 0.6, 2.8, 5.0]:
		panels.append([Vector3(-20.71, 1.5, dz), Vector3(0.03, 1.85, 2.06), Color(0.58, 0.76, 0.84, 0.35), "glass"])
		for edge: float in [-1.06, 1.06]:
			panels.append([Vector3(-20.68, 1.5, dz + edge), Vector3(0.05, 1.95, 0.07), dark, "metal"])
		panels.append([Vector3(-20.68, 0.56, dz), Vector3(0.05, 0.07, 2.18), dark, "metal"])
		panels.append([Vector3(-20.68, 2.44, dz), Vector3(0.05, 0.07, 2.18), dark, "metal"])
		panels.append([Vector3(-20.64, 1.32, dz + 0.86), Vector3(0.06, 0.55, 0.05), steel, "metal"])
	panels.append([Vector3(-20.68, 2.6, -1.0), Vector3(0.04, 0.28, 13.8), Color(0.14, 0.3, 0.36), "painted_metal"])
	signs.append([Vector3(-20.64, 2.6, -1.0), 90.0, "DAIRY", 1.6, Color(0.1, 0.28, 0.34)])
	# Milk crates and a promotion card at the end of the run.
	for i in 3:
		dressing.append([soda_crate, Vector3(-20.6, 0, 6.1 - i * 0.45), 90.0])
		dressing.append([soda_crate, Vector3(-20.6, 0.4, 6.1 - i * 0.45), 90.0])
	blocks.append({"r": Vector4(-16.2, 2.6, 3.0, 1.6), "h": 1.0, "color": counter})
	fixed.append([32, Vector3(-17.1, 1.0, 2.3), 90.0])
	fixed.append([33, Vector3(-16.2, 1.0, 2.9), 0.0])
	fixed.append([soda_crate, Vector3(-15.3, 1.0, 2.4), 0.0])
	# (map pass 1.19.0: the break bench and vending machine moved to Customer service; a restock
	# group stands where they were)
	fixed.append([6, Vector3(-12.7, 0, 7.4), 0.0]) # bin
	fixed.append([54, Vector3(-21.58, 0, -8.6), 90.0]) # extinguisher

	# ---- produce corner: display tables, a low bin, a scale and a spill
	blocks.append({"r": Vector4(-17.6, 9.5, 5.6, 1.4), "h": 0.85, "color": counter})
	blocks.append({"r": Vector4(-21.0, 14.2, 1.4, 5.6), "h": 0.85, "color": counter})
	blocks.append({"r": Vector4(-12.9, 16.6, 2.4, 1.2), "h": 0.55, "color": wood}) # 2 m+ off pair 2's hunter point
	fixed.append([34, Vector3(-19.4, 0.85, 9.5), 20.0])
	fixed.append([produce_crate, Vector3(-18.4, 0.85, 9.4), 90.0])
	fixed.append([produce_crate, Vector3(-17.3, 0.85, 9.5), 270.0])
	fixed.append([scale, Vector3(-16.2, 0.85, 9.4), 90.0])
	fixed.append([produce_crate, Vector3(-21.0, 0.85, 12.6), 90.0])
	fixed.append([34, Vector3(-21.0, 0.85, 13.6), 0.0])
	fixed.append([34, Vector3(-13.45, 0.55, 16.6), 0.0])
	fixed.append([produce_crate, Vector3(-12.25, 0.55, 16.5), 0.0])
	fixed.append([wet_sign, Vector3(-15.2, 0, 12.0), 20.0])
	panels.append([Vector3(-17.6, 0.42, 10.21), Vector3(5.4, 0.7, 0.02), Color(0.42, 0.58, 0.36)])
	panels.append([Vector3(-17.6, 0.84, 9.5), Vector3(5.7, 0.02, 1.5), Color(0.36, 0.5, 0.3)])
	panels.append([Vector3(-20.29, 0.42, 14.2), Vector3(0.02, 0.7, 5.4), Color(0.42, 0.58, 0.36)])
	panels.append([Vector3(-21.0, 0.84, 14.2), Vector3(1.5, 0.02, 5.7), Color(0.36, 0.5, 0.3)])
	panels.append([Vector3(-12.9, 0.28, 17.21), Vector3(2.3, 0.4, 0.02), Color(0.45, 0.32, 0.18)])
	marks.append([Rect2(-21.7, 7.9, 9.5, 0.12), Color(0.85, 0.9, 0.75)])
	# Table joinery: stone tops, slatted skirts, corner posts and price cards.
	for side: float in [-1.0, 1.0]:
		for slat in 3:
			panels.append([Vector3(-17.6, 0.28 + float(slat) * 0.18, 9.5 + side * 0.705),
				Vector3(5.5, 0.1, 0.04), Color(0.32, 0.44, 0.25), "painted_metal"])
			panels.append([Vector3(-21.0 + side * 0.705, 0.28 + float(slat) * 0.18, 14.2),
				Vector3(0.04, 0.1, 5.5), Color(0.32, 0.44, 0.25), "painted_metal"])
	panels.append([Vector3(-17.6, 0.825, 9.5), Vector3(5.8, 0.06, 1.55), Color(0.82, 0.8, 0.72), "painted_metal"])
	panels.append([Vector3(-21.0, 0.825, 14.2), Vector3(1.55, 0.06, 5.8), Color(0.82, 0.8, 0.72), "painted_metal"])
	for post: Array in [[-20.3, 8.8], [-20.3, 10.2], [-14.9, 8.8], [-14.9, 10.2], [-20.3, 11.5], [-20.3, 16.9]]:
		panels.append([Vector3(float(post[0]), 0.45, float(post[1])), Vector3(0.08, 0.9, 0.08), wood, "wood"])
	signs.append([Vector3(-17.6, 1.18, 10.24), 0.0, "PICK OF THE DAY", 2.2, Color(0.18, 0.4, 0.2)])
	signs.append([Vector3(-20.32, 1.18, 14.2), 90.0, "LOCAL GREENS", 2.0, Color(0.18, 0.4, 0.2)])
	panels.append([Vector3(-17.6, 0.86, 9.5), Vector3(1.0, 0.02, 0.7), Color(0.24, 0.24, 0.22), "painted_metal"])
	# Fine misting line over the produce tables.
	panels.append([Vector3(-17.6, 2.5, 8.75), Vector3(5.8, 0.06, 0.06), Color(0.82, 0.84, 0.85), "metal"])
	for mz: float in [-19.9, -18.1, -16.3, -14.5]:
		panels.append([Vector3(mz, 2.42, 8.75), Vector3(0.05, 0.18, 0.05), Color(0.82, 0.84, 0.85), "metal"])
		panels.append([Vector3(mz, 2.33, 8.75), Vector3(0.14, 0.05, 0.14), cold, "glass"])
	for extra: Array in [[-20.1, 0.855, 9.5, 0.0], [-21.0, 0.855, 15.2, 0.0], [-21.0, 0.855, 16.4, 90.0]]:
		dressing.append([produce_crate, Vector3(float(extra[0]), float(extra[1]), float(extra[2])), float(extra[3])])

	# ---- bakery and deli: service counter, bread island, racks and stools
	blocks.append({"r": Vector4(21.3, 3.0, 1.8, 8.0), "h": 1.05, "color": counter})
	blocks.append({"r": Vector4(16.6, -2.8, 3.2, 1.4), "h": 0.9, "color": wood})
	panels.append([Vector3(20.39, 1.55, 3.0), Vector3(0.02, 0.75, 7.8), Color(0.6, 0.78, 0.85, 0.35), "glass"])
	for gz: float in [-0.2, 1.4, 3.0, 4.6, 6.0]:
		panels.append([Vector3(20.38, 1.55, gz), Vector3(0.03, 0.75, 0.05), Color(0.2, 0.24, 0.26)])
	panels.append([Vector3(20.38, 1.95, 3.0), Vector3(0.04, 0.06, 8.0), Color(0.2, 0.24, 0.26)])
	panels.append([Vector3(21.78, 2.7, 5.15), Vector3(0.02, 0.8, 2.2), Color(0.18, 0.2, 0.2)])
	for k in 4: # price lines on the menu board behind the counter
		panels.append([Vector3(21.76, 2.95 - 0.17 * float(k), 4.75), Vector3(0.012, 0.04, 0.9 - 0.12 * float(k % 2)), cream, "painted"])
		panels.append([Vector3(21.76, 2.95 - 0.17 * float(k), 5.85), Vector3(0.012, 0.04, 0.3), Color(0.95, 0.78, 0.4), "painted"])
	fixed.append([loaf, Vector3(21.2, 1.05, 0.0), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 0.9), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 1.8), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 3.2), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 4.4), 90.0])
	fixed.append([loaf, Vector3(21.2, 1.05, 5.6), 90.0])
	fixed.append([loaf, Vector3(16.0, 0.9, -2.8), 10.0])
	fixed.append([loaf, Vector3(16.7, 0.9, -3.0), 190.0])
	fixed.append([bakery_rack, Vector3(21.0, 0, -4.6), 270.0])
	fixed.append([bakery_rack, Vector3(21.0, 0, -7.2), 270.0])
	fixed.append([20, Vector3(19.9, 0, 1.4), 0.0])
	fixed.append([54, Vector3(21.58, 0, -9.4), 270.0])
	panels.append([Vector3(14.99, 0.45, -2.8), Vector3(0.02, 0.8, 1.4), Color(0.45, 0.32, 0.18)])
	panels.append([Vector3(16.6, 0.91, -2.8), Vector3(3.3, 0.02, 1.5), Color(0.62, 0.46, 0.28)])
	# Case joinery, display tiers and deli kit.
	panels.append([Vector3(21.3, 1.03, 3.0), Vector3(1.9, 0.05, 8.1), Color(0.86, 0.85, 0.79), "painted_metal"])
	panels.append([Vector3(20.48, 0.45, 3.0), Vector3(0.05, 0.9, 7.8), Color(0.44, 0.34, 0.22), "wood"])
	panels.append([Vector3(20.48, 0.08, 3.0), Vector3(0.05, 0.16, 7.8), dark, "metal"])
	# Two glass shelves with steel edges and a wooden tray each: the loaves seemed to float (1.21.0)
	for shelf_y: float in [1.33, 1.64]:
		panels.append([Vector3(21.12, shelf_y, 3.0), Vector3(1.32, 0.02, 7.6), Color(0.6, 0.8, 0.86, 0.4), "glass"])
		panels.append([Vector3(20.46, shelf_y, 3.0), Vector3(0.03, 0.05, 7.6), steel, "metal"])
		panels.append([Vector3(21.2, shelf_y + 0.02, 3.0), Vector3(0.46, 0.02, 7.4), Color(0.5, 0.34, 0.2), "wood"])
		for zi in 9:
			dressing.append([loaf, Vector3(21.2, shelf_y + 0.03, -0.35 + float(zi) * 0.84 + (0.1 if shelf_y > 1.5 else 0.0)), 90.0])
	for gz: float in [-0.2, 1.4, 3.0, 4.6, 6.0]:
		panels.append([Vector3(20.42, 1.55, gz), Vector3(0.03, 0.8, 0.05), dark, "metal"])
	# Bread island: top cap, legs, lower shelf and a talking sign.
	panels.append([Vector3(16.6, 0.93, -2.8), Vector3(3.35, 0.05, 1.55), Color(0.72, 0.54, 0.34), "wood"])
	for lx: float in [15.2, 18.0]:
		for lz: float in [-3.35, -2.25]:
			panels.append([Vector3(lx, 0.46, lz), Vector3(0.09, 0.9, 0.09), Color(0.34, 0.24, 0.15), "wood"])
	panels.append([Vector3(16.6, 0.3, -2.8), Vector3(2.9, 0.05, 1.2), Color(0.58, 0.43, 0.28), "wood"])
	signs.append([Vector3(16.6, 1.22, -2.8), 0.0, "FRESH BREAD", 1.8, Color(0.5, 0.3, 0.12)])
	# Warm bakery pendants and a pair of cake display cards.
	hang.append([Vector3(19.4, 2.55, 1.2), Color(1.0, 0.85, 0.6), 5.0, 0.9])
	hang.append([Vector3(19.4, 2.55, 5.0), Color(1.0, 0.85, 0.6), 5.0, 0.9])
	hang.append([Vector3(16.6, 2.5, -2.8), Color(1.0, 0.88, 0.66), 4.5, 0.8])
	for cake: Array in [[0.4, Color(0.86, 0.68, 0.42)], [2.2, Color(0.78, 0.42, 0.36)], [4.6, Color(0.9, 0.82, 0.6)]]:
		panels.append([Vector3(20.55, 1.1, float(cake[0])), Vector3(0.3, 0.1, 0.3), cake[1], "painted"])
		panels.append([Vector3(20.55, 1.2, float(cake[0])), Vector3(0.22, 0.1, 0.22), Color(0.9, 0.78, 0.62), "painted"])

	# ---- staff room and manager's office (map prop rework; the old open stock corner)
	panels.append([Vector3(14.6, 1.7, -17.79), Vector3(1.6, 1.0, 0.03), Color(0.62, 0.48, 0.32), "fabric"]) # rota board
	for note: Array in [[14.1, 1.85, Color(0.97, 0.95, 0.85)], [14.6, 1.6, Color(0.9, 0.8, 0.45)], [15.1, 1.8, Color(0.8, 0.9, 0.95)]]:
		panels.append([Vector3(float(note[0]), float(note[1]), -17.76), Vector3(0.3, 0.38, 0.01), note[2], "painted"])
	panels.append([Vector3(13.75, 1.25, -17.79), Vector3(3.3, 0.55, 0.02), Color(0.55, 0.7, 0.67), "tile"]) # splashback
	panels.append([Vector3(19.6, 1.9, -17.79), Vector3(1.3, 0.9, 0.03), Color(0.24, 0.3, 0.4), "painted"]) # office: sales chart
	panels.append([Vector3(19.6, 1.9, -17.77), Vector3(1.1, 0.7, 0.01), Color(0.9, 0.9, 0.86), "painted"])
	for k in 5:
		panels.append([Vector3(19.2 + 0.2 * float(k), 1.63 + 0.5 * [0.2, 0.3, 0.26, 0.4, 0.5][k], -17.76),
			Vector3(0.13, [0.2, 0.3, 0.26, 0.4, 0.5][k], 0.012), Color(0.2, 0.46, 0.62), "painted"])
	signs.append([Vector3(14.5, 2.65, -11.88), 0.0, "STAFF ONLY", 1.5, Color(0.2, 0.24, 0.24)])
	signs.append([Vector3(19.6, 2.65, -11.88), 0.0, "MANAGER", 1.3, Color(0.2, 0.24, 0.24)])

	# ---- entrance: trolley bay, baskets, promotion table, plants and a mat
	for i in 3:
		fixed.append([31, Vector3(-8.8 + i * 0.62, 0, 16.8), 90.0])
	marks.append([Rect2(-9.4, 15.9, 5.3, 1.9), Color(0.52, 0.55, 0.58)])
	marks.append([Rect2(-9.4, 15.86, 5.3, 0.1), Color(0.92, 0.8, 0.35)])
	fixed.append([basket, Vector3(4.0, 0, 16.6), 0.0])
	fixed.append([basket, Vector3(4.7, 0, 16.6), 0.0])
	blocks.append({"r": Vector4(8.8, 16.3, 3.2, 1.4), "h": 1.0, "color": counter})
	fixed.append([32, Vector3(7.9, 1.0, 16.2), 90.0])
	fixed.append([33, Vector3(8.8, 1.0, 16.4), 0.0])
	fixed.append([soda_crate, Vector3(9.6, 1.0, 16.2), 0.0])
	fixed.append([15, Vector3(10.8, 0, 17.0), 0.0])
	fixed.append([15, Vector3(-11.2, 0, 17.0), 0.0])
	marks.append([Rect2(-2.6, 17.25, 5.2, 0.6), Color(0.3, 0.32, 0.34)])

	# ---- customer service and flower table in the east entrance corner
	blocks.append({"r": Vector4(20.8, 11.4, 2.4, 4.2), "h": 1.05, "color": counter})
	fixed.append([18, Vector3(21.0, 1.05, 10.4), 270.0])
	fixed.append([16, Vector3(21.0, 1.05, 11.3), 270.0])
	fixed.append([37, Vector3(16.2, 0, 16.7), 180.0])
	fixed.append([15, Vector3(12.7, 0, 17.0), 0.0])
	blocks.append({"r": Vector4(16.4, 13.6, 2.4, 1.2), "h": 0.95, "color": wood})
	fixed.append([15, Vector3(15.55, 0.95, 13.4), 0.0])
	fixed.append([15, Vector3(17.25, 0.95, 13.4), 0.0])
	fixed.append([55, Vector3(21.3, 0, 16.6), 270.0])
	# Customer service desk joinery, counter cards, clock and a parcel shelf.
	panels.append([Vector3(19.57, 0.52, 11.4), Vector3(0.05, 0.9, 4.1), Color(0.46, 0.35, 0.22), "wood"])
	panels.append([Vector3(19.57, 0.08, 11.4), Vector3(0.06, 0.16, 4.1), dark, "metal"])
	panels.append([Vector3(20.8, 1.07, 11.4), Vector3(2.5, 0.05, 4.3), Color(0.85, 0.83, 0.76), "painted_metal"])
	panels.append([Vector3(20.8, 0.97, 9.27), Vector3(2.4, 0.05, 0.08), dark, "metal"])
	panels.append([Vector3(20.8, 0.97, 13.53), Vector3(2.4, 0.05, 0.08), dark, "metal"])
	signs.append([Vector3(19.54, 0.68, 11.4), 270.0, "RETURNS & PARCELS", 2.6, Color(0.14, 0.24, 0.36)])
	signs.append([Vector3(21.7, 3.1, 15.4), 270.0, "10:24", 0.9, Color(0.16, 0.18, 0.2)])
	for py: float in [0.95, 1.5]: # parcel shelves with real depth (the boxes hung in the air)
		panels.append([Vector3(21.55, py, 8.45), Vector3(0.46, 0.05, 1.3), steel, "metal"])
		for bz: float in [7.9, 9.0]:
			panels.append([Vector3(21.62, py - 0.12, bz), Vector3(0.3, 0.2, 0.04), steel, "metal"])
	signs.append([Vector3(21.72, 2.3, 8.45), 270.0, "COLLECT", 1.2, Color(0.18, 0.34, 0.28)])
	for pc: Array in [[archive, 0.975, 8.1, 88.0], [archive, 0.975, 8.75, 94.0], [archive, 1.525, 8.2, 91.0], [water, 1.525, 8.8, 90.0]]:
		dressing.append([int(pc[0]), Vector3(21.55, float(pc[1]), float(pc[2])), float(pc[3])])
	# Noticeboard, posters and a plant by the entrance.
	panels.append([Vector3(11.85, 2.14, 17.76), Vector3(1.9, 1.05, 0.05), Color(0.42, 0.3, 0.2), "wood"])
	signs.append([Vector3(11.85, 3.02, 17.74), 180.0, "COMMUNITY NOTICEBOARD", 2.4, Color(0.24, 0.3, 0.32)])
	dressing.append([basket, Vector3(5.4, 0, 16.6), 0.0])
	dressing.append([basket, Vector3(5.4, 0.3, 16.6), 0.0])
	# Entrance mats and a sanitising stand.
	marks.append([Rect2(-2.4, 18.85, 4.8, 0.85), Color(0.18, 0.2, 0.21)])
	panels.append([Vector3(-4.4, 0.55, 16.85), Vector3(0.12, 1.1, 0.12), dark, "metal"])
	panels.append([Vector3(-4.4, 1.15, 16.85), Vector3(0.28, 0.2, 0.22), cream, "painted_metal"])
	panels.append([Vector3(-4.4, 1.28, 16.85), Vector3(0.2, 0.06, 0.12), cold, "glass"])
	# Flower display table: stone top, slatted skirt and a price card.
	panels.append([Vector3(16.4, 0.93, 13.6), Vector3(2.5, 0.05, 1.3), Color(0.8, 0.77, 0.69), "painted"])
	for sy: float in [0.25, 0.5, 0.75]:
		panels.append([Vector3(15.18, sy, 13.6), Vector3(0.04, 0.16, 1.15), Color(0.42, 0.3, 0.2), "wood"])
		panels.append([Vector3(16.4, sy, 14.22), Vector3(2.3, 0.16, 0.04), Color(0.42, 0.3, 0.2), "wood"])
	signs.append([Vector3(16.4, 1.16, 14.22), 0.0, "FLOWERS", 0.8, Color(0.32, 0.2, 0.34)])
	for fp: Array in [[16.1, 0.955, 13.93, 0.0], [16.7, 0.955, 13.93, 20.0], [16.4, 0.955, 13.3, 90.0]]:
		dressing.append([flower, Vector3(float(fp[0]), float(fp[1]), float(fp[2])), float(fp[3])])
	for leg: Array in [[15.25, 13.0], [17.55, 13.0], [15.25, 14.2], [17.55, 14.2]]:
		panels.append([Vector3(float(leg[0]), 0.45, float(leg[1])), Vector3(0.1, 0.9, 0.1), Color(0.32, 0.22, 0.14), "wood"])

	# ---- freezer row along the back wall plus a central chest freezer
	for fx: float in [-10.4, -6.8, -3.2, 3.2, 6.8, 10.4]:
		fixed.append([35, Vector3(fx, 0, -17.36), 0.0])
	blocks.append({"r": Vector4(0, -15.0, 2.4, 1.2), "h": 1.0, "color": Color(0.9, 0.9, 0.88)})
	panels.append([Vector3(0, 1.02, -14.45), Vector3(2.0, 0.04, 0.05), Color(0.4, 0.6, 0.7)])
	panels.append([Vector3(0, 0.7, -14.39), Vector3(2.1, 0.36, 0.02), Color(0.55, 0.76, 0.86, 0.35), "glass"])
	panels.append([Vector3(0, 0.5, -14.39), Vector3(2.2, 0.04, 0.03), Color(0.3, 0.32, 0.34)])
	panels.append([Vector3(0, 0.94, -14.39), Vector3(2.2, 0.05, 0.03), Color(0.3, 0.32, 0.34)])
	panels.append([Vector3(0, 0.14, -14.38), Vector3(2.3, 0.26, 0.03), Color(0.72, 0.72, 0.7)])
	fixed.append([1, Vector3(-0.8, 1.0, -15.0), 4.0])
	marks.append([Rect2(-11.8, -12.1, 23.6, 0.12), Color(0.65, 0.82, 0.9)])
	# Frosty floor aprons, an ICE stand and extra stock in the chest freezer.
	panels.append([Vector3(-7.6, 0.035, -16.0), Vector3(4.0, 0.02, 1.0), Color(0.82, 0.9, 0.94), "painted"])
	panels.append([Vector3(7.6, 0.035, -16.0), Vector3(4.0, 0.02, 1.0), Color(0.82, 0.9, 0.94), "painted"])
	panels.append([Vector3(-11.77, 1.9, -13.3), Vector3(0.06, 0.8, 1.3), Color(0.64, 0.8, 0.9), "painted_metal"])
	signs.append([Vector3(-11.7, 1.9, -13.3), 90.0, "ICE", 1.0, Color(0.12, 0.34, 0.48)])
	dressing.append([soda_crate, Vector3(-0.12, 1.0, -15.0), 0.0])
	dressing.append([cooler, Vector3(0.7, 1.0, -15.0), 0.0])
	# two more chest freezers, so the aisle is not one bare floor
	for cf: Array in [[-4.3, 0], [3.8, 1]]:
		var fx2: float = float(cf[0])
		blocks.append({"r": Vector4(fx2, -14.7, 2.2, 1.0), "h": 0.92, "color": Color(0.9, 0.9, 0.88), "plain": true})
		for gz: float in [-14.185, -15.215]:
			panels.append([Vector3(fx2, 0.66, gz), Vector3(2.0, 0.32, 0.02), Color(0.5, 0.72, 0.84), "painted_metal"])
			lit.append([Vector3(fx2, 0.85, gz + signf(gz + 14.7) * 0.008), Vector3(2.04, 0.035, 0.02), Color(0.66, 0.9, 1.0), 1.5]) # cold light round the rim
			panels.append([Vector3(fx2, 0.12, gz), Vector3(2.18, 0.24, 0.02), Color(0.34, 0.36, 0.38), "painted_metal"])
		for k in 4:
			dressing.append([chips if (k + int(cf[1])) % 2 == 0 else cooler, Vector3(fx2 - 0.78 + float(k) * 0.52, 0.92, -14.7), 90.0])
	signs.append([Vector3(0.0, 3.16, -12.7), 0.0, "FROZEN GOODS  ·  ICE CREAM", 3.6, Color(0.12, 0.3, 0.42)])
	for rod: float in [-1.45, 1.45]:
		panels.append([Vector3(rod, 3.75, -12.7), Vector3(0.04, 0.72, 0.04), dark, "metal"])

	# ---- wall signs, posters, pilasters and crown trim
	signs.append([Vector3(0.0, 3.26, 17.72), 180.0, "WELCOME", 3.0, Color(0.16, 0.32, 0.38)])
	signs.append([Vector3(4.4, 3.26, 17.72), 180.0, "OPEN 7 DAYS", 2.4, Color(0.2, 0.24, 0.28)])
	signs.append([Vector3(0.0, 3.95, 18.22), 0.0, "SHELF LIFE", 4.6, Color(0.12, 0.22, 0.34)])
	panels.append([Vector3(0.0, 3.02, 18.55), Vector3(8.0, 0.14, 1.0), Color(0.55, 0.12, 0.1)])
	panels.append([Vector3(0.0, 2.9, 19.05), Vector3(8.0, 0.3, 0.05), Color(0.45, 0.1, 0.09)])
	signs.append([Vector3(-8.4, 0.48, 6.64), 0.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(8.4, 0.48, 6.64), 0.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(-8.4, 0.48, -12.14), 180.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(8.4, 0.48, -12.14), 180.0, "SALE", 0.9, Color(0.62, 0.12, 0.1)])
	signs.append([Vector3(-8.0, 3.26, 17.72), 180.0, "TROLLEYS", 2.2, Color(0.2, 0.24, 0.28)])
	signs.append([Vector3(-17.0, 3.26, 17.72), 180.0, "FRESH PRODUCE", 3.4, Color(0.16, 0.34, 0.16)])
	signs.append([Vector3(20.3, 2.82, 3.0), 270.0, "BAKERY & DELI", 3.4, Color(0.42, 0.26, 0.1)])
	signs.append([Vector3(20.32, 2.16, 3.0), 270.0, "BREAD CAKES COFFEE", 4.2, Color(0.1, 0.12, 0.12)])
	signs.append([Vector3(20.32, 2.5, 11.4), 270.0, "CUSTOMER SERVICE", 3.2, Color(0.14, 0.24, 0.36)])
	signs.append([Vector3(0.0, 3.2, -17.72), 0.0, "FROZEN", 2.4, Color(0.12, 0.3, 0.42)])
	signs.append([Vector3(-17.0, 3.42, -8.77), 0.0, "STAFF ONLY", 1.8, Color(0.36, 0.12, 0.12)])
	signs.append([Vector3(16.8, 3.2, 17.72), 180.0, "OPEN 8AM - 10PM", 3.0, Color(0.24, 0.3, 0.32)])
	var aisle_names := ["AISLE 1  SNACKS", "AISLE 2  DRINKS", "AISLE 3  HOUSEHOLD"]
	var aisle_centers: Array[float] = [-6.0, 0.0, 6.0]
	for ai in aisle_centers.size():
		signs.append([Vector3(aisle_centers[ai], 3.3, 8.5), 0.0, aisle_names[ai], 2.6, Color(0.12, 0.26, 0.36)])
		for rx: float in [-0.9, 0.9]:
			panels.append([Vector3(aisle_centers[ai] + rx, 3.86, 8.5), Vector3(0.03, 0.5, 0.03), Color(0.18, 0.2, 0.22)])
	# Department posters: a coloured board with a hanging sign in front of it.
	for poster: Array in [
		[-12.35, 17.74, 2.2, 2.7, 180.0, Color(0.28, 0.44, 0.24), "FARM FRESH", Color(0.16, 0.34, 0.18)],
		[21.78, -3.5, 2.1, 2.5, 270.0, Color(0.56, 0.4, 0.24), "FRESHLY BAKED", Color(0.42, 0.26, 0.1)],
		[21.78, 15.8, 2.1, 2.5, 270.0, Color(0.3, 0.42, 0.5), "WE'RE HIRING", Color(0.14, 0.24, 0.36)],
		[-21.78, -7.65, 2.2, 3.0, 90.0, Color(0.28, 0.44, 0.24), "ORGANIC & LOCAL", Color(0.16, 0.34, 0.18)],
		[-21.78, 3.75, 2.1, 2.0, 90.0, Color(0.3, 0.42, 0.5), "CHILLED", Color(0.14, 0.24, 0.36)],
	]:
		var px: float = float(poster[0])
		var pz: float = float(poster[1])
		var py: float = float(poster[2])
		var pw: float = float(poster[3])
		var pyaw: float = float(poster[4])
		if absf(pyaw) < 1.0 or absf(pyaw) > 179.0:
			panels.append([Vector3(px, py, pz), Vector3(pw, 1.05, 0.05), poster[5], "painted_metal"])
			signs.append([Vector3(px, py, pz + (0.04 if pyaw < 1.0 else -0.04)), pyaw, str(poster[6]), minf(pw - 0.2, 2.4), poster[7]])
		else:
			panels.append([Vector3(px, py, pz), Vector3(0.05, 1.05, pw), poster[5], "painted_metal"])
			signs.append([Vector3(px + (-0.04 if pyaw > 179.0 else 0.04), py, pz), pyaw, str(poster[6]), minf(pw - 0.2, 2.4), poster[7]])
	# Structural pilasters around the shop walls (kept clear of the big posters).
	for px: float in [-21.0, -3.55, 3.55, 21.0]:
		panels.append([Vector3(px, 1.95, 17.78), Vector3(0.36, 3.9, 0.05), teal, "painted_metal"])
		panels.append([Vector3(px, 3.87, 17.75), Vector3(0.56, 0.16, 0.12), dark, "painted_metal"])
		panels.append([Vector3(px, 0.18, 17.75), Vector3(0.56, 0.36, 0.12), dark, "painted_metal"])
	for pz: float in [-11.75, 0.0, 11.75]:
		panels.append([Vector3(0.0 if pz == 0.0 else pz, 1.95, -17.78), Vector3(0.36, 3.9, 0.05), teal, "painted_metal"])
		panels.append([Vector3(0.0 if pz == 0.0 else pz, 3.87, -17.75), Vector3(0.56, 0.16, 0.12), dark, "painted_metal"])
	for pz: float in [-17.5, -11.75, 6.55]:
		panels.append([Vector3(21.78, 1.95, pz), Vector3(0.05, 3.9, 0.36), teal, "painted_metal"])
		panels.append([Vector3(21.75, 3.87, pz), Vector3(0.12, 0.16, 0.56), dark, "painted_metal"])
		panels.append([Vector3(21.75, 0.18, pz), Vector3(0.12, 0.36, 0.56), dark, "painted_metal"])
	for pz: float in [-16.85, 9.1, 16.65]:
		panels.append([Vector3(-21.78, 1.95, pz), Vector3(0.05, 3.9, 0.36), teal, "painted_metal"])
		panels.append([Vector3(-21.75, 3.87, pz), Vector3(0.12, 0.16, 0.56), dark, "painted_metal"])
		panels.append([Vector3(-21.75, 0.18, pz), Vector3(0.12, 0.36, 0.56), dark, "painted_metal"])
	# Crown line at the ceiling bulkhead edge and cap rail over the wainscot.
	panels.append([Vector3(0, 3.61, 16.9), Vector3(43.9, 0.14, 0.05), dark, "painted_metal"])
	panels.append([Vector3(0, 3.61, -16.9), Vector3(43.9, 0.14, 0.05), dark, "painted_metal"])
	panels.append([Vector3(-20.9, 3.61, 0), Vector3(0.05, 0.14, 33.8), dark, "painted_metal"])
	panels.append([Vector3(20.9, 3.61, 0), Vector3(0.05, 0.14, 33.8), dark, "painted_metal"])
	panels.append([Vector3(21.79, 1.0, 0), Vector3(0.04, 0.06, 35.8), dark, "wood"])
	panels.append([Vector3(-21.79, 1.0, 0), Vector3(0.04, 0.06, 35.8), dark, "wood"])
	panels.append([Vector3(0, 1.0, -17.79), Vector3(43.8, 0.06, 0.04), dark, "wood"])
	# Department bands on the solid parts of the walls.
	panels.append([Vector3(-12.35, 1.25, 17.79), Vector3(3.1, 0.5, 0.03), Color(0.42, 0.58, 0.38), "painted_metal"])
	panels.append([Vector3(21.79, 1.08, -1.75), Vector3(0.04, 0.16, 18.2), Color(0.52, 0.38, 0.22), "wood"])
	panels.append([Vector3(0.0, 2.2, -17.79), Vector3(22.0, 0.5, 0.03), Color(0.28, 0.45, 0.55), "painted_metal"])
	# Small fire points and speakers finish the walls without adding objects.
	for fp: Array in [[-21.75, 1.3, -9.2, 90.0], [21.75, 1.3, 7.5, 270.0], [-12.25, 1.3, -17.6, 0.0]]:
		panels.append([Vector3(float(fp[0]), float(fp[1]), float(fp[2])), Vector3(0.08, 0.42, 0.28), Color(0.72, 0.1, 0.1), "painted_metal"])
	for sp: Array in [[-21.7, 3.55, 6.0], [21.7, 3.55, -6.0], [2.2, 3.4, -17.7]]:
		panels.append([Vector3(float(sp[0]), float(sp[1]), float(sp[2])), Vector3(0.26, 0.34, 0.16), cream, "painted_metal"])

	# --- hand-placed clusters (map prop rework): end-cap promotions, aisle carts and restocks, the stock
	# room, staff room and office, produce bins, checkout extras, car park and service alley.
	blocks.append({"r": Vector4(13.75, -17.5, 3.3, 0.6), "h": 0.92, "color": counter, "mat": "wood"})
	blocks.append({"r": Vector4(14.5, -14.7, 1.6, 0.9), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	blocks.append({"r": Vector4(19.6, -16.05, 2.0, 0.7), "h": 0.75, "color": desk_col, "mat": "wood"})
	# Aisles: abandoned carts, dropped baskets, two restocking groups, a spill
	_put(fixed, [
		[pasta, -8.65, 0.9, -11.8, 5.8], [pasta, -8.1, 0.9, -11.8, -6.4], [96, -8.7, 0.9, -4.2, 5.5], [water_pack, -8.1, 0.9, -4.2, -1.8],
		[water_pack, -8.7, 0.9, -1.3, 1.3], [water_pack, -8.1, 0.9, -1.3, -4.7], [water_pack, -8.7, 1.27, -1.3, 9.7], [32, -8.7, 0.9, 6.3, 3.0],
		[96, -8.1, 0.9, 6.3, 7.0], [96, -4.5, 0.9, -11.8, 2.4], [96, -3.9, 0.9, -11.8, -7.7], [chips, -4.55, 0.9, -4.2, 4.1],
		[chips, -3.88, 0.9, -4.2, -2.7], [96, -4.5, 0.9, -1.3, -2.2], [water_pack, -3.9, 0.9, -1.3, 2.6], [water_pack, -4.5, 0.9, 6.3, -4.9],
		[water_pack, -3.9, 0.9, 6.3, 5.7], [water_pack, -4.5, 1.27, 6.3, -8.7], [juice, -0.3, 0.9, -11.8, -3.7], [96, 0.3, 0.9, -11.8, 6.7],
		[96, -0.3, 0.9, -4.2, 6.3], [96, 0.3, 0.9, -4.2, 6.8], [juice, -0.3, 0.9, -1.3, -5.2], [juice, 0.3, 0.9, -1.3, 4.1],
		[96, -0.3, 0.9, 6.3, 6.9], [water_pack, 0.3, 0.9, 6.3, -1.0], [96, -0.3, 1.3, 6.3, 8.4], [water_pack, 3.9, 0.9, -11.8, -3.1],
		[water_pack, 4.5, 0.9, -11.8, -1.4], [water_pack, 3.9, 1.27, -11.8, -7.2], [loo_roll, 3.9, 0.9, -4.2, 7.6], [96, 4.5, 0.9, -4.2, 7.5],
		[96, 3.9, 0.9, -1.3, 5.9], [96, 4.5, 0.9, -1.3, -5.7], [96, 3.9, 1.3, -1.3, -4.6], [loo_roll, 3.9, 0.9, 6.3, -1.3],
		[loo_roll, 4.5, 0.9, 6.3, 1.3], [96, 8.1, 0.9, -11.8, -6.5], [water_pack, 8.7, 0.9, -11.8, -4.2], [water_pack, 8.1, 0.9, -4.2, -0.5],
		[water_pack, 8.7, 0.9, -4.2, 4.1], [water_pack, 8.1, 1.27, -4.2, -8.3], [detergent, 8.1, 0.9, -1.3, -4.7], [96, 8.7, 0.9, -1.3, 6.7],
		[96, 8.1, 0.9, 6.3, -3.5], [96, 8.7, 0.9, 6.3, 5.9], [31, -6.15, 0.0, -8.6, 13.8], [31, 2.25, 0.0, 3.4, 163.7],
		[31, -10.6, 0.0, 1.2, 102.6], [97, -2.2, 0.0, 4.4, 19.6], [97, 6.45, 0.0, -6.2, 35.9], [97, -6.0, 0.0, 0.4, -21.7],
		[97, 10.4, 0.0, -9.6, -39.5], [47, -3.22, 0.0, -10.2, 1.3], [47, -3.22, 0.0, -9.45, -1.0], [47, -3.22, 0.0, -8.7, -1.3],
		[47, -3.22, 0.0, -7.95, -1.5], [47, -3.22, 0.6, -9.45, -6.2], [102, -2.55, 0.0, -7.0, 186.0], [122, -3.3, 0.0, -6.95, 3.2],
		[47, 5.18, 0.0, 0.0, -0.5], [47, 5.18, 0.0, 0.75, -2.0], [47, 5.18, 0.0, 1.5, 0.7], [47, 5.18, 0.0, 2.25, 1.2],
		[47, 5.18, 0.6, 0.75, 1.2], [102, 5.8, 0.0, 3.3, -0.3], [122, 5.1, 0.0, 3.25, -4.9], [122, 5.1, 0.0, 3.85, -4.1],
		[94, 2.0, 0.0, -7.6, 18.8], [mop, 1.25, 0.0, -6.7, 10.7], [96, -6.6, 0.0, 8.0, -7.6], [96, -6.0, 0.0, 8.0, -2.8],
		[96, -6.3, 0.4, 8.0, -1.5], [96, 6.0, 0.0, 8.0, 2.6], [96, 6.6, 0.0, 8.0, 6.6], [96, 6.3, 0.4, 8.0, -1.3],
		[water_pack, -2.1, 0.0, 8.1, -8.4], [water_pack, -1.7, 0.0, 8.1, -2.8], [water_pack, -1.9, 0.37, 8.1, -1.9], [water_pack, 1.9, 0.0, 8.1, -8.9],
		[water_pack, 2.3, 0.0, 8.1, 7.3]
	])
	# Freezer aisle: ice melt by the freezers, a restock of water, baskets
	_put(fixed, [
		[94, -5.0, 0.0, -16.3, 12.0], [mop, -5.6, 0.0, -16.5, 2.6], [water_pack, 1.6, 0.0, -15.9, 5.9], [water_pack, 2.0, 0.0, -15.9, 7.5],
		[water_pack, 1.8, 0.37, -15.9, 0.7], [97, -8.6, 0.0, -14.0, 4.6], [97, 9.0, 0.0, -13.6, -17.5], [122, 11.5, 0.0, -16.6, 6.8],
		[122, 11.5, 0.0, -16.0, 6.8], [122, 11.5, 0.0, -15.4, -0.8]
	])
	# Storage room: racks on two walls, pallets with loads, box blocks, milk crates, trucks
	_put(fixed, [
		[47, -20.2, 0.4, -17.3, -4.2], [1, -19.3, 0.4, -17.3, 1.3], [water_pack, -17.5, 0.4, -17.3, -0.8], [loo_roll, -16.6, 0.4, -17.3, 0.2],
		[47, -14.8, 0.4, -17.3, -3.2], [47, -13.9, 0.4, -17.3, 4.9], [1, -21.3, 0.4, -15.9, 95.3], [water_pack, -21.3, 0.4, -14.1, 90.5],
		[47, -21.3, 0.4, -13.2, 93.4], [47, -20.2, 1.08, -17.3, -0.2], [1, -19.3, 1.08, -17.3, 4.4], [water_pack, -17.5, 1.08, -17.3, 1.7],
		[loo_roll, -16.6, 1.08, -17.3, -0.5], [47, -14.8, 1.08, -17.3, 0.1], [47, -13.9, 1.08, -17.3, 6.0], [1, -21.3, 1.08, -15.9, 90.2],
		[water_pack, -21.3, 1.08, -14.1, 94.8], [47, -21.3, 1.08, -13.2, 88.1], [47, -21.1, 1.8, -17.3, 5.3], [1, -19.3, 1.8, -17.3, 3.7],
		[water_pack, -18.4, 1.8, -17.3, 4.0], [loo_roll, -16.6, 1.8, -17.3, 2.8], [47, -15.7, 1.8, -17.3, -2.3], [sacks, -13.9, 1.8, -17.3, 1.2],
		[1, -13.0, 1.8, -17.3, 1.8], [water_pack, -21.3, 1.8, -15.9, 95.8], [47, -21.3, 1.8, -15.0, 86.2], [47, -21.3, 1.8, -13.2, 87.9],
		[48, -13.3, 0.0, -12.9, 92.3], [47, -13.3, 0.45, -12.9, 92.2], [47, -13.3, 1.05, -12.9, 98.8], [1, -13.3, 1.65, -12.9, 12.5],
		[48, -13.3, 0.0, -11.6, 87.2], [water_pack, -13.55, 0.45, -11.9, 1.3], [water_pack, -13.05, 0.45, -11.9, -7.9], [water_pack, -13.55, 0.45, -11.4, -5.7],
		[water_pack, -13.05, 0.45, -11.4, 2.2], [water_pack, -13.3, 0.82, -11.65, -5.0], [48, -13.3, 0.0, -10.3, 88.2], [122, -13.58, 0.45, -10.57, 0.3],
		[122, -13.02, 0.45, -10.57, 2.1], [122, -13.58, 0.45, -10.03, 2.5], [47, -19.6, 0.0, -16.25, 5.0], [47, -19.6, 0.0, -15.5, -2.0],
		[47, -18.85, 0.0, -16.25, 4.8], [47, -18.85, 0.0, -15.5, 2.4], [47, -18.1, 0.0, -16.25, -2.0], [47, -18.1, 0.0, -15.5, 1.8],
		[47, -19.6, 0.6, -16.25, -2.6], [47, -18.85, 0.6, -16.25, -8.4], [47, -18.85, 0.6, -15.5, 5.2], [122, -21.4, 0.0, -9.6, -3.3],
		[122, -20.85, 0.0, -9.6, 2.4], [122, -20.3, 0.0, -9.6, 2.6], [122, -19.75, 0.0, -9.6, 0.7], [122, -19.2, 0.0, -9.6, -1.3],
		[122, -15.45, 0.0, -9.6, -3.8], [122, -14.9, 0.0, -9.6, -3.6], [122, -14.35, 0.0, -9.6, -1.5], [107, -16.2, 0.0, -16.0, 85.8],
		[102, -21.25, 0.0, -11.6, 85.3], [ladder, -14.9, 0.0, -14.9, 90.0], [sacks, -21.35, 0.0, -10.6, 97.1], [sacks, -21.35, 0.8, -10.6, 93.1],
		[54, -12.5, 0.0, -13.3, 270.0]
	])
	# Staff room: kitchenette counter, table for four, fridge, lockers, coats
	_put(fixed, [
		[12, 12.55, 0.92, -17.5, 0.0], [53, 13.3, 0.92, -17.55, 0.0], [mug, 13.8, 0.92, -17.4, 85.5], [mug, 14.05, 0.92, -17.4, 35.4],
		[mug, 14.3, 0.92, -17.4, -74.3], [5, 15.95, 0.0, -17.35, 0.0], [19, 14.15, 0.0, -15.45, 4.6], [19, 14.94, 0.0, -15.48, -5.6],
		[19, 14.04, 0.0, -13.85, 180.5], [19, 14.84, 0.0, -13.86, 193.9], [mug, 14.2, 0.75, -14.7, 72.1], [mug, 14.8, 0.75, -14.55, 5.8],
		[mug, 14.5, 0.75, -14.4, -12.2], [42, 16.8, 0.0, -16.9, 270.0], [42, 16.8, 0.0, -16.35, 270.0], [42, 16.8, 0.0, -15.8, 270.0],
		[42, 16.8, 0.0, -15.25, 270.0], [coat_rack, 16.65, 0.0, -12.75, 0.0], [6, 12.45, 0.0, -12.6, -4.5], [recycle, 12.45, 0.0, -13.3, 6.1],
		[sports_bag, 15.9, 0.0, -12.65, -6.1]
	])
	# Manager's office: desk with a screen, filing run, cash safe, archive boxes
	_put(fixed, [
		[14, 19.6, 0.0, -16.95, -7.7], [18, 19.8, 0.75, -16.15, 0.0], [binders, 18.85, 0.75, -15.95, 18.9], [binders, 20.3, 0.75, -15.95, 12.8],
		[binders, 21.45, 1.3, -16.7, 90.0], [14, 19.4, 0.0, -14.9, 160.1], [17, 21.47, 0.0, -17.3, 270.0], [17, 21.47, 0.0, -16.7, 270.0],
		[17, 21.47, 0.0, -16.1, 270.0], [archive, 21.5, 0.0, -14.4, 91.9], [archive, 21.5, 0.0, -13.45, 96.9], [archive, 21.5, 0.0, -12.95, 86.7],
		[archive, 21.5, 0.38, -13.45, 89.9], [15, 17.7, 0.0, -17.4, 0.0], [coat_rack, 17.75, 0.0, -12.75, 0.0]
	])
	# Produce: fruit bin block, crates stacked beside it, watermelons, a basket
	_put(fixed, [
		[123, -18.3, 0.0, 12.3, -0.8], [123, -18.3, 0.0, 13.25, -0.1], [123, -17.35, 0.0, 12.3, -1.9], [123, -17.35, 0.0, 13.25, -2.8],
		[123, -16.4, 0.0, 12.3, -0.1], [123, -16.4, 0.0, 13.25, -1.6], [95, -15.55, 0.0, 13.3, -6.3], [95, -15.55, 0.4, 13.3, 3.4],
		[95, -15.55, 0.0, 13.9, 7.6], [34, -13.1, 0.0, 15.25, 29.2], [34, -12.4, 0.0, 15.35, 6.4], [34, -12.6, 0.0, 14.45, 12.9],
		[97, -18.6, 0.0, 15.6, -18.0], [95, -15.3, 0.85, 9.5, -9.2]
	])
	# Checkout: chip bags by each register, nested basket stacks at the lane heads
	_put(fixed, [
		[chips, -9.8, 1.0, 13.5, -0.1], [chips, -8.2, 1.0, 13.5, -4.9], [97, -7.0, 0.3, 14.35, -4.2], [97, -7.0, 0.6, 14.35, -5.8],
		[chips, -0.8, 1.0, 13.5, -3.8], [chips, 0.8, 1.0, 13.5, 4.0], [97, 2.0, 0.3, 14.35, -2.4], [97, 2.0, 0.6, 14.35, 4.2],
		[chips, 8.2, 1.0, 13.5, 0.5], [chips, 9.8, 1.0, 13.5, 3.2], [97, 11.0, 0.3, 14.35, -3.5], [97, 11.0, 0.6, 14.35, -6.0],
		[6, -11.6, 0.0, 11.5, 5.0], [recycle, -11.6, 0.0, 10.8, -5.9]
	])
	# Entrance: cart corral of eight by the doors, basket stacks, a wet-weather sign
	_put(fixed, [
		[31, -6.94, 0.0, 16.8, 90.0], [31, -6.32, 0.0, 16.8, 90.0], [31, -5.7, 0.0, 16.8, 90.0], [31, -5.08, 0.0, 16.8, 90.0],
		[31, -4.46, 0.0, 16.8, 90.0], [97, 4.0, 0.3, 16.6, 0.0], [97, 4.7, 0.3, 16.6, 0.0], [94, 1.9, 0.0, 16.4, 209.5],
		[umbrella, -2.2, 0.0, 17.4, 0.0]
	])
	# Bakery & deli: flour sacks by the racks, milk crates at the counter end, bread
	_put(fixed, [
		[sacks, 21.45, 0.0, -10.5, 93.7], [sacks, 21.45, 0.0, -11.25, 92.0], [sacks, 21.45, 0.8, -10.5, 84.3], [122, 21.3, 0.0, 7.5, 0.7],
		[122, 20.75, 0.0, 7.5, -1.0], [122, 20.2, 0.0, 7.5, 7.9], [101, 17.4, 0.9, -2.85, 25.0], [98, 13.0, 0.0, -11.2, 0.0]
	])
	# Customer service: parcels behind the desk, a pushchair and a plant
	_put(fixed, [
		[47, 21.35, 0.0, 14.2, -2.7], [47, 21.35, 0.6, 14.2, 4.3], [1, 21.4, 0.0, 15.0, 11.8], [stroller, 11.9, 0.0, 15.4, 0.0], [stroller, 12.75, 0.0, 15.6, 14.0],
		[recycle, 18.4, 0.0, 17.4, 4.7]
	])
	# Dairy aisle: milk crates restock and a basket
	_put(fixed, [
		[122, -20.35, 0.0, -7.4, -4.2], [122, -20.35, 0.0, -6.85, 2.1], [122, -20.35, 0.0, -6.3, 1.8], [97, -16.2, 0.0, -3.0, -3.0],
		[96, -17.1, 1.0, 3.0, 3.5]
	])
	# Car park: stray carts, a coned-off bay, bins by the doors, plants
	_put(fixed, [
		[31, -4.4, 0.0, 24.2, 70.8], [31, 5.0, 0.0, 21.0, 199.4],
		[car, -6.8, 0.0, 22.35, 0.0], [car, 6.95, 0.0, 22.35, 180.0], [31, 12.6, 0.0, 21.4, 125.8], [3, -20.0, 0.0, 20.6, -2.2],
		[3, -19.2, 0.0, 20.7, -13.6], [3, -18.4, 0.0, 20.6, 15.9], [3, -21.0, 0.0, 21.4, 0.2], [125, -19.0, 0.0, 21.8, 3.0],
		[125, -20.5, 0.0, 23.6, 90.6], [6, -4.0, 0.0, 18.55, 6.0], [recycle, -3.3, 0.0, 18.55, 5.8], [recycle, 3.3, 0.0, 18.55, -1.0],
		[6, 4.0, 0.0, 18.55, 6.7], [15, -14.5, 0.0, 18.6, 0.0], [15, 14.5, 0.0, 18.6, 0.0], [15, -5.0, 0.0, 18.6, 0.0]
	])
	# Service alley: pallets and crates at goods-in, bin stores, barriers, sacks
	_put(fixed, [
		[48, -4.2, 0.0, -19.4, 0.1], [47, -4.2, 0.45, -19.4, -9.7], [48, -2.9, 0.0, -19.4, -3.4], [water_pack, -3.1, 0.45, -19.4, 2.4],
		[water_pack, -2.7, 0.45, -19.4, 3.5], [122, 3.2, 0.0, -19.0, 3.2], [122, 3.75, 0.0, -19.0, 2.4], [122, 4.3, 0.0, -19.0, -2.0],
		[122, 3.2, 0.0, -19.6, -6.3], [107, 5.6, 0.0, -19.8, 86.9], [102, -5.6, 0.0, -19.0, 9.1], [125, -1.0, 0.0, -23.0, -0.1],
		[125, 1.0, 0.0, -23.0, -3.8], [recycle, -10.0, 0.0, -24.0, 4.0], [recycle, -10.7, 0.0, -24.0, -5.7], [6, -11.4, 0.0, -24.0, 2.5],
		[recycle, 10.0, 0.0, -24.0, -6.9], [6, 10.7, 0.0, -24.0, -0.5], [6, 11.4, 0.0, -24.0, -6.8], [sacks, -23.0, 0.0, -4.0, 82.3],
		[sacks, -23.0, 0.0, -4.75, 82.3], [sacks, -23.0, 0.0, -5.5, 92.6], [48, -24.0, 0.0, 8.0, 86.8], [47, -24.0, 0.45, 8.0, -11.8],
		[122, -23.0, 0.0, 12.5, -2.0], [122, -23.0, 0.0, 13.05, 0.1], [122, -23.0, 0.0, 13.6, 1.7], [125, 23.4, 0.0, 12.0, 90.6],
		[3, 23.0, 0.0, 10.5, 17.1], [3, 23.1, 0.0, 13.5, 16.7], [3, 23.5, 0.0, 14.2, 17.6], [122, 23.0, 0.0, -12.5, -3.8],
		[122, 23.0, 0.0, -13.05, -6.7], [122, 23.0, 0.0, -13.6, 5.0]
	])
	# --- map pass (1.19.0): fill the bare bakery, dairy and customer-service floors, cart bays and
	# alley pallets (see WORKLOG)
	blocks.append({"r": Vector4(14.5, 2.5, 2.4, 1.2), "h": 0.9, "color": counter}) # bakery display island
	blocks.append({"r": Vector4(-16.0, -5.5, 1.2, 2.4), "h": 0.9, "color": counter}) # dairy promo island
	for bx: float in [-14.6, 9.55]: # car park cart bays: a back rail and two side rails
		blocks.append({"r": Vector4(bx, 22.7, 3.0, 0.06), "h": 0.9, "color": Color(0.2, 0.42, 0.24), "mat": "metal"})
		for sx: float in [-1.5, 1.5]:
			blocks.append({"r": Vector4(bx + sx, 21.95, 0.06, 1.5), "h": 0.9, "color": Color(0.2, 0.42, 0.24), "mat": "metal"})
	_put(fixed, [
		# Bakery: bread and juice on the island, two bread racks, a restock group, a cart in the queue
		[101, 13.65, 0.9, 2.25, 4.0], [101, 13.65, 0.9, 2.75, -8.0], [101, 14.15, 0.9, 2.25, 12.0], [101, 14.15, 0.9, 2.75, 0.0],
		[128, 15.0, 0.9, 2.5, 0.0], [128, 15.5, 0.9, 2.5, 6.0], [98, 14.2, 0.0, -6.8, 0.0], [98, 15.3, 0.0, -6.8, 0.0],
		[122, 13.4, 0.0, -9.6, 2.0], [122, 13.95, 0.0, -9.6, -3.0], [122, 14.5, 0.0, -9.6, 4.0], [sacks, 15.4, 0.0, -9.7, 2.0],
		[sacks, 15.4, 0.8, -9.7, -4.0], [47, 13.6, 0.0, -10.4, 5.0], [31, 17.4, 0.0, -0.6, 10.0], [97, 17.2, 0.0, 0.9, -12.0],
		[97, 16.6, 0.0, 1.3, 20.0],
		# Dairy: a promo island with crates at its end, a restock where the bench was
		[128, -16.25, 0.9, -6.2, 0.0], [128, -15.75, 0.9, -6.2, 5.0], [128, -16.25, 0.9, -5.6, -4.0], [32, -15.75, 0.9, -5.6, 0.0],
		[32, -16.0, 0.9, -4.9, 6.0], [122, -16.35, 0.0, -7.1, 1.0], [122, -15.75, 0.0, -7.1, -2.0], [122, -15.15, 0.0, -7.1, 3.0],
		[102, -18.6, 0.0, 6.8, 0.0], [47, -17.7, 0.0, 6.8, 3.0], [47, -17.7, 0.6, 6.8, -5.0], [47, -16.95, 0.0, 6.8, -2.0],
		[47, -16.2, 0.0, 6.8, 6.0], [122, -15.3, 0.0, 6.8, 2.0], [122, -15.3, 0.0, 6.25, -3.0],
		# Customer service: the moved bench (waiting, facing the desk) and a returns pile
		[37, 12.8, 0.0, 10.6, 90.0], [55, 12.6, 0.0, -14.9, 90.0], # vending machine in the Staff room
		[47, 17.7, 0.0, 9.0, 4.0], [47, 17.7, 0.6, 9.0, -6.0], [47, 16.9, 0.0, 9.0, 8.0], [47, 17.7, 0.0, 9.8, -3.0],
		[1, 16.9, 0.6, 9.0, 15.0], [1, 16.15, 0.0, 9.0, -10.0], [1, 16.9, 0.0, 9.75, 22.0], [97, 15.4, 0.0, 9.1, -5.0],
		[97, 15.4, 0.35, 9.1, 8.0],
		# Freezer aisle: a cart and baskets, a water and milk restock
		[31, 7.2, 0.0, -15.0, 75.0], [97, 7.4, 0.0, -16.6, 10.0], [97, -8.0, 0.0, -15.2, -20.0], [water_pack, -8.5, 0.0, -16.7, 3.0],
		[water_pack, -8.1, 0.0, -16.7, -4.0], [water_pack, -8.3, 0.37, -16.7, 6.0], [122, -7.5, 0.0, -16.7, 2.0], [122, -6.95, 0.0, -16.7, -3.0],
		# Car park: two cart bays (8 m+ off pair 0's prop point), bin pairs at the far corners
		[31, -15.55, 0.0, 21.9, 0.0], [31, -14.6, 0.0, 21.9, 1.0], [31, -13.65, 0.0, 21.9, -1.0],
		[31, 8.6, 0.0, 21.9, 0.0], [31, 9.55, 0.0, 21.9, -1.0], [31, 10.5, 0.0, 21.9, 1.0],
		[6, -23.6, 0.0, 19.4, 0.0], [recycle, -23.0, 0.0, 19.4, 4.0], [6, 22.4, 0.0, 19.4, -3.0], [recycle, 23.0, 0.0, 19.4, 0.0],
		# Service alley: pallet clusters at both ends
		[48, -21.6, 0.0, -22.2, 90.0], [47, -21.6, 0.45, -22.2, 5.0], [48, -20.3, 0.0, -22.2, 92.0], [water_pack, -20.5, 0.45, -22.4, 0.0],
		[water_pack, -20.1, 0.45, -22.4, 4.0], [122, -19.2, 0.0, -22.4, 2.0],
		[48, 17.0, 0.0, -22.2, 88.0], [47, 17.0, 0.45, -22.2, -4.0], [48, 18.3, 0.0, -22.2, 91.0], [sacks, 18.3, 0.45, -22.2, 90.0],
		[122, 19.4, 0.0, -22.4, 15.0], [122, 19.95, 0.0, -22.4, 0.0], [48, -24.0, 0.0, 9.3, 88.0]
	])

	# --- 1.21.0: structure for the bare floors. Solid stands and strapped pallet loads cost no fake props.
	for pl: Array in [[-18.9, -12.4, 1.05, 0], [-18.9, -11.1, 0.7, 1], # storage: a middle row
			[-23.0, -10.0, 1.1, 0], [-23.0, 2.2, 0.75, 2], [23.0, -16.6, 1.1, 1], [23.0, 4.6, 0.8, 0], # side alleys
			[-8.3, -19.2, 0.9, 2], [11.6, -19.3, 1.1, 0], [12.9, -19.3, 0.6, 1]]: # behind the store
		_pallet_load(blocks, panels, Vector2(float(pl[0]), float(pl[1])), float(pl[2]), int(pl[3]))
	# promotion bins: checkout front, bakery and dairy, each with its own goods heaped on top
	for pb: Array in [[0.0, 10.3, 1.3, 0.8, chips, Color(0.62, 0.16, 0.12)], [-7.6, 10.4, 1.3, 0.8, pasta, Color(0.16, 0.36, 0.5)],
			[7.6, 10.4, 1.3, 0.8, juice, Color(0.2, 0.42, 0.24)], [14.9, 5.5, 2.0, 0.9, loaf, Color(0.5, 0.34, 0.2)],
			[17.6, -8.2, 1.8, 0.9, loaf, Color(0.5, 0.34, 0.2)], [-16.6, -0.9, 2.0, 0.9, juice, Color(0.86, 0.88, 0.88)]]:
		var bw: float = float(pb[2])
		var bd: float = float(pb[3])
		blocks.append({"r": Vector4(float(pb[0]), float(pb[1]), bw, bd), "h": 0.78, "color": pb[5], "plain": true})
		panels.append([Vector3(float(pb[0]), 0.765, float(pb[1])), Vector3(bw + 0.06, 0.05, bd + 0.06), steel, "metal"])
		panels.append([Vector3(float(pb[0]), 0.06, float(pb[1])), Vector3(bw + 0.02, 0.12, bd + 0.02), dark, "metal"])
		var gw := PropLibrary.size(int(pb[4])).x + 0.07
		var gn := int((bw - 0.06) / gw)
		for k in gn * 2:
			dressing.append([int(pb[4]), Vector3(float(pb[0]) + (float(k % gn) - float(gn - 1) * 0.5) * gw, 0.79,
				float(pb[1]) + (0.2 if k >= gn else -0.2)), 5.0 * float((k * 7) % 5 - 2)])
	# till-queue stands between the lanes
	for qx: float in [-4.5, 4.5]:
		blocks.append({"r": Vector4(qx, 12.9, 0.5, 1.5), "h": 1.25, "color": shelf, "plain": true})
		panels.append([Vector3(qx, 1.27, 12.9), Vector3(0.56, 0.05, 1.56), teal, "painted_metal"])
		for k in 2:
			dressing.append([chips, Vector3(qx, 1.295, 12.55 + float(k) * 0.7), 88.0 + 5.0 * float(k)])
		for k in 3:
			for side: float in [-1.0, 1.0]:
				for hy: float in [0.4, 0.75, 1.08]:
					panels.append([Vector3(qx + side * 0.265, hy, 12.42 + float(k) * 0.48), Vector3(0.03, 0.2, 0.36),
						[Color(0.78, 0.24, 0.2), Color(0.9, 0.72, 0.26), Color(0.26, 0.48, 0.7)][(k + int(hy * 10.0)) % 3], "painted"])

	return {
		"name": "Supermarket",
		"desc": "Short stocked aisles, a bakery counter, freezers, produce, a busy checkout and a back-of-house.",
		"outside_name": "Car park",
		"half": 26.0, "seed": 20261210, "wall_h": 4.8, "boundary_h": 2.6,
		"boundary_style": {"type": "railing", "solid": 1.1, "top": 2.4, "color": Color(0.16, 0.19, 0.19)},
		"floor_color": Color(0.56, 0.57, 0.55), "wall_color": cream,
		"floor_mat": "concrete", "wall_mat": "plaster",
		"wainscot_color": Color(0.4, 0.51, 0.48), "trim_color": Color(0.17, 0.19, 0.2),
		"sky_top": Color(0.3, 0.48, 0.8), "sky_horizon": Color(0.8, 0.82, 0.85),
		"sun_rot": Vector3(-70, 20, 0), "sun_color": Color(1.0, 0.95, 0.85),
		"prop_spawn": Vector3(0, 1, 21.8), "hunter_spawn": Vector3(-17, 1, -14),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (511 decoys, long aisles); the game adds 10 s per prop above 4.
		"hunt_time": 165.0,
		"spawn_pairs": [
			[Vector3(0, 1, 21.8), Vector3(-17, 1, -14)],
			[Vector3(-5.5, 1, 6.5), Vector3(20.5, 1, -19.5)],
			[Vector3(18.5, 1, 4.5), Vector3(-15.5, 1, 16.5)],
			[Vector3(-15.5, 1, -13.5), Vector3(14.5, 1, 14.5)],
		],
		"tints": [
			[Rect2(-22, -18, 44, 36), Color(0.58, 0.59, 0.57), 0.006, 0.012, "concrete"], # sales floor
			[Rect2(-22, -18, 10, 9), Color(0.45, 0.46, 0.46), 0.018, 0.012, "concrete"], # storage
			[Rect2(-12, -18, 24, 6), Color(0.54, 0.55, 0.54), 0.02, 0.012, "concrete"], # freezer aisle
			[Rect2(-22, -9, 10, 17), Color(0.5, 0.53, 0.53), 0.02, 0.012, "concrete"], # dairy aisle
			[Rect2(-22, 8, 10, 10), Color(0.4, 0.5, 0.34), 0.022, 0.012, "vinyl"], # produce
			[Rect2(-12, 8, 24, 7), Color(0.62, 0.63, 0.6), 0.018, 0.012, "concrete"], # checkout
			[Rect2(12, -18, 5.2, 6), Color(0.62, 0.52, 0.4), 0.018, 0.012, "vinyl"], # staff room
			[Rect2(17.2, -18, 4.8, 6), Color(0.42, 0.44, 0.5), 0.018, 0.012, "carpet"], # manager's office
			[Rect2(12, -12, 10, 20), Color(0.61, 0.53, 0.4), 0.02, 0.012, "vinyl"], # bakery & deli
			[Rect2(12, 8, 10, 10), Color(0.58, 0.52, 0.42), 0.02, 0.012, "vinyl"], # customer service
			[Rect2(-26, 18, 52, 1.7), Color(0.62, 0.62, 0.58), 0.024, 0.012, "concrete"], # front pavement
			[Rect2(-26, 19.7, 52, 6.3), Color(0.26, 0.27, 0.27), 0.02, 0.012, "asphalt"], # car park
			[Rect2(-26, -25.5, 4, 43.5), Color(0.4, 0.41, 0.4), 0.02, 0.012, "concrete"], # west alley to the rear
			[Rect2(22, -25.5, 4, 43.5), Color(0.4, 0.41, 0.4), 0.02, 0.012, "concrete"], # east alley to the rear
			[Rect2(-22, -25.5, 44, 7.5), Color(0.4, 0.41, 0.4), 0.02, 0.012, "concrete"], # full rear apron
			[Rect2(-70, 26, 140, 2.8), Color(0.6, 0.6, 0.57), 0.014, 0.012, "concrete"], # near street pavement
			[Rect2(-70, 28.8, 140, 8.7), Color(0.24, 0.25, 0.25), 0.012, 0.012, "asphalt"], # road
			[Rect2(-70, 37.5, 140, 4.5), Color(0.6, 0.6, 0.57), 0.014, 0.012, "concrete"], # far pavement
			[Rect2(-70, 42, 140, 6), Color(0.46, 0.46, 0.43), 0.012, 0.012, "concrete"], # shop forecourts
		],
		"checker": [[Rect2(-12, 15, 24, 3), 1.0, Color(0.7, 0.72, 0.73), Color(0.45, 0.47, 0.49), "vinyl"]],
		"walls": walls,
		"blocks": blocks,
		"platforms": platforms,
		"solids": solids,
		"barriers": [
			[Vector3(0, 7.0, 26.0), Vector3(52.0, 8.8, 0.5)],
			[Vector3(0, 7.0, -26.0), Vector3(52.0, 8.8, 0.5)],
			[Vector3(-26.0, 7.0, 0), Vector3(0.5, 8.8, 52.0)],
			[Vector3(26.0, 7.0, 0), Vector3(0.5, 8.8, 52.0)],
		],
		"beams": beams,
		"trees": trees,
		"windows": windows,
		"room_names": [
			[Rect2(-12, -12, 24, 20), "Aisles", -1.0, 10.0],
			[Rect2(-12, -18, 24, 6), "Freezer aisle", -1.0, 10.0],
			[Rect2(-22, -18, 10, 9), "Storage room", -1.0, 10.0],
			[Rect2(-22, -9, 10, 17), "Dairy aisle", -1.0, 10.0],
			[Rect2(-22, 8, 10, 10), "Produce", -1.0, 10.0],
			[Rect2(-12, 8, 24, 7), "Checkout", -1.0, 10.0],
			[Rect2(-12, 15, 24, 3), "Entrance", -1.0, 10.0],
			[Rect2(12, -12, 10, 20), "Bakery & deli", -1.0, 10.0],
			[Rect2(12, 8, 10, 10), "Customer service", -1.0, 10.0],
			[Rect2(12, -18, 5.2, 6), "Staff room", -1.0, 10.0],
			[Rect2(17.2, -18, 4.8, 6), "Manager's office", -1.0, 10.0],
			[Rect2(-26, 18, 52, 8), "Car park", -1.0, 10.0],
			[Rect2(-26, -22, 4, 40), "Service alley", -1.0, 10.0],
			[Rect2(22, -22, 4, 40), "Service alley", -1.0, 10.0],
			[Rect2(-22, -22, 44, 4), "Service alley", -1.0, 10.0],
		],
		"fixed_decoys": fixed,
		"shelf_dressing": dressing,
		"floor_marks": marks,
		"wall_panels": panels,
		"hang_lights": hang,
		"night_lamps": [],
		"signs": signs,
		"lit_panels": lit,
		"doorways": doorways,
		"lights": lights + [
			[Vector3(-17.5, 2.2, 12.0), Color(0.62, 1.0, 0.55), 5.0],
			[Vector3(16.5, 2.2, 2.0), Color(1.0, 0.72, 0.4), 5.0],
			[Vector3(0, 2.2, -15.5), Color(0.8, 0.88, 0.96), 5.0],
			[Vector3(-9, 2.4, 13.0), Color(1.0, 0.86, 0.55), 5.0],
			[Vector3(9, 2.4, 13.0), Color(1.0, 0.86, 0.55), 5.0],
			[Vector3(-21.0, 2.0, -1.0), Color(0.86, 0.93, 1.0), 5.0],
		],
	}


## One facing of chilled goods, 0.4 m wide: milk cartons, yoghurt pots or cheese (1.21.0).
static func _dairy_pack(panels: Array, at: Vector3, look: int) -> void:
	for k in 4:
		var z := at.z - 0.15 + float(k) * 0.1
		if look == 0:
			panels.append([Vector3(at.x, at.y + 0.12, z), Vector3(0.3, 0.24, 0.085), Color(0.95, 0.96, 0.97), "painted"])
			panels.append([Vector3(at.x, at.y + 0.1, z), Vector3(0.305, 0.07, 0.09), Color(0.2, 0.42, 0.72) if k % 2 == 0 else Color(0.25, 0.58, 0.35), "painted"])
			panels.append([Vector3(at.x + 0.1, at.y + 0.255, z), Vector3(0.04, 0.03, 0.04), Color(0.2, 0.42, 0.72), "painted"])
		elif look == 1:
			for lv in 2:
				panels.append([Vector3(at.x, at.y + 0.05 + float(lv) * 0.105, z), Vector3(0.3, 0.095, 0.085),
					[Color(0.96, 0.94, 0.9), Color(0.92, 0.62, 0.68), Color(0.95, 0.85, 0.55), Color(0.7, 0.62, 0.84)][(k + lv) % 4], "painted"])
		elif k % 2 == 0:
			panels.append([Vector3(at.x, at.y + 0.07, z + 0.05), Vector3(0.28, 0.14, 0.18), Color(0.95, 0.76, 0.3), "painted"])
			panels.append([Vector3(at.x, at.y + 0.07, z + 0.05), Vector3(0.285, 0.14, 0.05), Color(0.74, 0.2, 0.16), "painted"])
			panels.append([Vector3(at.x, at.y + 0.18, z + 0.05), Vector3(0.22, 0.08, 0.16), Color(0.97, 0.88, 0.62), "painted"])


# ---------------------------------------------------------------- map 4: Playground park

static func _def_playground() -> Dictionary:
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
		{"r": Vector4(16.9, -20.8, 0.14, 2.4), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		{"r": Vector4(19.1, -20.8, 0.14, 2.4), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		# stall fronts with a 1.1 m opening each, so all three read as stalls (1.21.0)
		{"r": Vector4(14.6, -19.65, 0.8, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		{"r": Vector4(16.535, -19.65, 0.87, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		{"r": Vector4(17.21, -19.65, 0.48, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		{"r": Vector4(18.79, -19.65, 0.48, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		{"r": Vector4(19.535, -19.65, 0.73, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
		{"r": Vector4(21.4, -19.65, 0.8, 0.1), "h": 2.05, "color": Color(0.62, 0.66, 0.66)},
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
		{"r": Vector4(-4.0, 22.6, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(12.8, 15.2, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(-14.8, -10.8, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(-18.0, 9.2, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(19.2, 2.7, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(15.2, 26.8, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(-8.0, -22.5, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(26.8, -16.5, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(16.6, 3.4, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
		{"r": Vector4(-22.0, 26.0, 0.12, 0.12), "h": 2.7, "color": Color(0.2, 0.26, 0.22)},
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
		# street lamp housings
		[Vector3(-4.0, 2.7, 22.6), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(12.8, 2.7, 15.2), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(-14.8, 2.7, -10.8), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(-18.0, 2.7, 9.2), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(19.2, 2.7, 2.7), Vector3(0.34, 0.16, 0.34), Color(0.78, 0.86, 0.95)],
		[Vector3(15.2, 2.7, 26.8), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(-8.0, 2.7, -22.5), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(26.8, 2.7, -16.5), Vector3(0.34, 0.16, 0.34), Color(0.95, 0.78, 0.45)],
		[Vector3(16.6, 2.7, 3.4), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
		[Vector3(-22.0, 2.7, 26.0), Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62)],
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
			Vector3(0.1, lh - 0.15, 0.1), Color(0.22, 0.28, 0.24), "metal"])
		dress.append([Vector3(float(lp[0]), lh - 0.1, float(lp[1])),
			Vector3(0.34, 0.16, 0.34), Color(0.92, 0.85, 0.62), "painted_metal"])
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


# ---------------------------------------------------------------- map 5: School

## Classroom A is classroom B mirrored about the x = -8 divider: add a decoy at a B-wing
## position, mirrored when m is -1 (yaw mirrors with it).
static func _mx(fixed: Array, m: float, id: int, pos: Vector3, yaw: float) -> void:
	fixed.append([id, _mxv(m, pos), fmod(yaw * m + 720.0, 360.0)])


static func _mxv(m: float, v: Vector3) -> Vector3:
	return Vector3(-8.0 + m * (v.x + 8.0), v.y, v.z)


static func _def_school() -> Dictionary:
	var wall := Color(0.88, 0.86, 0.8)
	var desk := Color(0.74, 0.62, 0.44)
	var wood := Color(0.52, 0.38, 0.24)
	var dark_wood := Color(0.34, 0.23, 0.14)
	var steel := Color(0.55, 0.57, 0.6)
	var cream := Color(0.86, 0.85, 0.8)
	var chalk := Color(0.93, 0.94, 0.9)
	var wain := Color(0.38, 0.5, 0.58)
	var trim := Color(0.14, 0.19, 0.27)
	var ceil_tile := Color(0.84, 0.83, 0.78)
	var ceil_warm := Color(0.88, 0.86, 0.8)
	var ceil_cool := Color(0.82, 0.84, 0.85)
	var ceil_gym := Color(0.46, 0.49, 0.52)
	var ceil_seam := Color(0.62, 0.63, 0.61)
	var frame := Color(0.23, 0.18, 0.14)
	var warm := Color(1.0, 0.93, 0.82)
	var cool := Color(0.86, 0.94, 1.0)
	var green_exit := Color(0.12, 0.35, 0.18)
	# School-pass props are looked up by name so parallel prop additions can never shift an id.
	var school_chair := PropLibrary.id_of("School Chair")
	var textbooks := PropLibrary.id_of("Textbook Stack")
	var pencil_cup := PropLibrary.id_of("Pencil Cup")
	var book_bag := PropLibrary.id_of("Book Bag")
	var trophy_case := PropLibrary.id_of("Trophy Cabinet")
	var gym_mat := PropLibrary.id_of("Gym Mat")
	var hurdle := PropLibrary.id_of("Hurdle")
	var fountain := PropLibrary.id_of("Water Fountain")
	var easel := PropLibrary.id_of("Art Easel")
	var piano := PropLibrary.id_of("Upright Piano")
	var bike_rack := PropLibrary.id_of("Bike Rack")
	var id_park_lamp := PropLibrary.id_of("Park Lamp")
	var id_car := PropLibrary.id_of("Car")
	var walls: Array = []
	var solids: Array = []
	var platforms: Array = []
	var blocks: Array = []
	var fixed: Array = []
	var panels: Array = []
	var windows: Array = []
	var marks: Array = []
	var hang: Array = []
	var signs: Array = []
	var bushes: Array = []
	var trees: Array = []
	var hoops: Array = []
	var beams: Array = []
	var dressing: Array = []
	var doorways := [
		[Vector2(-15, -4), 2.0, "x"], [Vector2(-1, -4), 2.0, "x"], [Vector2(13, -4), 2.0, "x"],
		[Vector2(-13, 4), 2.0, "x"], [Vector2(3, 4), 2.0, "x"],
		[Vector2(-13, 20), 2.0, "x"], # cafeteria back door to the school yard
		[Vector2(24, 0), 4.0, "z"],
	]

	# --- shell: interior partitions stay full walls, the outside faces are built with real
	# window openings (sill + header keep collision) so the glass shows sky, trees and yard.
	walls.append_array([
		# hallway north wall: classroom A door -16..-14, classroom B -2..0, staff 12..14
		Vector4(-20, -4, 8, 0.4), Vector4(-8, -4, 12, 0.4), Vector4(6, -4, 12, 0.4), Vector4(19, -4, 10, 0.4),
		# hallway south wall: cafeteria door -14..-12, gym door 2..4
		Vector4(-19, 4, 10, 0.4), Vector4(-5, 4, 14, 0.4), Vector4(14, 4, 20, 0.4),
		# classroom dividers and cafeteria/gym divider
		Vector4(-8, -12, 0.4, 16), Vector4(8, -12, 0.4, 16), Vector4(-1, 12, 0.4, 16),
	])
	_holed_wall(walls, solids, panels, "x", -20.0, -24.0, 24.0,
		[[-23.4, -20.6], [-17.2, -14.8], [-10.8, -8.2], [-7.7, -5.3], [-1.2, 1.2], [4.8, 7.2], [10.0, 13.0], [19.6, 22.8]],
		wall, "plaster", wain, trim, 1.0)
	_holed_wall(walls, solids, panels, "x", 20.0, -24.0, -14.0, [[-22.2, -19.6], [-17.4, -14.8]], # one each: a single window straddled the pantry wall
		wall, "plaster", wain, trim, -1.0)
	_holed_wall(walls, solids, panels, "x", 20.0, -12.0, 24.0,
		[[-7.7, -4.3], [3.5, 6.5], [13.5, 16.5]],
		wall, "plaster", wain, trim, -1.0)
	_holed_wall(walls, solids, panels, "z", -24.0, -20.0, 20.0,
		[[-19.4, -16.4], [-9.5, -6.5], [15.4, 18.6]],
		wall, "plaster", wain, trim, 1.0)
	_holed_wall(walls, solids, panels, "z", 24.0, -20.0, -2.0, [[-13.6, -10.4]],
		wall, "plaster", wain, trim, -1.0)
	_holed_wall(walls, solids, panels, "z", 24.0, 2.0, 20.0, [[6.5, 9.5], [13.5, 16.5]],
		wall, "plaster", wain, trim, -1.0)

	# --- ceilings: a real roof liner over every room, on the same 4.03 m plane so the
	# wall tops meet it. The gym keeps two glazed skylights between steel bands.
	platforms.append({"r": Vector4(-16.1, -12.0, 16.2, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_tile, "mat": "painted"})
	platforms.append({"r": Vector4(0.0, -12.0, 16.0, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_cool, "mat": "painted"})
	platforms.append({"r": Vector4(16.1, -12.0, 16.2, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_warm, "mat": "painted"})
	platforms.append({"r": Vector4(0.0, 0.0, 48.4, 8.0), "y": 4.03, "t": 0.14,
		"color": ceil_tile, "mat": "painted"})
	platforms.append({"r": Vector4(-12.6, 12.0, 23.2, 16.0), "y": 4.03, "t": 0.14,
		"color": ceil_warm, "mat": "painted"})
	# Gym roof bands + two 3x3 clear skylights (x 2.5-5.5, 10.5-13.5).
	platforms.append({"r": Vector4(11.6, 7.0, 25.2, 6.0), "y": 4.03, "t": 0.14,
		"color": ceil_gym, "mat": "painted_metal"})
	platforms.append({"r": Vector4(11.6, 16.6, 25.2, 7.2), "y": 4.03, "t": 0.14,
		"color": ceil_gym, "mat": "painted_metal"})
	for band: Array in [[0.75, 3.5], [8.0, 5.0], [18.85, 10.7]]:
		platforms.append({"r": Vector4(float(band[0]), 11.5, float(band[1]), 3.0), "y": 4.03, "t": 0.14,
			"color": ceil_gym, "mat": "painted_metal"})
	for sx: float in [4.0, 12.0]: # (a third straddled the PE store wall and let in slivers of sun)
		panels.append([Vector3(sx, 4.005, 11.5), Vector3(3.0, 0.03, 3.0),
			Color(0.6, 0.78, 0.94, 0.6), "glass"])
		panels.append([Vector3(sx, 3.975, 9.95), Vector3(3.26, 0.1, 0.18), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx, 3.975, 13.05), Vector3(3.26, 0.1, 0.18), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx - 1.54, 3.975, 11.5), Vector3(0.18, 0.1, 3.26), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx + 1.54, 3.975, 11.5), Vector3(0.18, 0.1, 3.26), Color(0.24, 0.27, 0.3), "metal"])
		panels.append([Vector3(sx, 3.97, 11.5), Vector3(0.06, 0.08, 3.0), Color(0.3, 0.33, 0.35), "metal"])
	# Roof deck seams and rooftop plant, visible from the overhead/free-camera views.
	for seam_z: float in [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:
		panels.append([Vector3(0, 4.115, seam_z), Vector3(47.2, 0.012, 0.07), Color(0.56, 0.57, 0.55), "painted_metal"])
	for seam_x: float in [-16.0, -8.0, 8.0, 16.0]:
		panels.append([Vector3(seam_x, 4.115, 0.0), Vector3(0.07, 0.012, 38.0), Color(0.56, 0.57, 0.55), "painted_metal"])
	for ac: Vector3 in [Vector3(-14.0, 0, -10.0), Vector3(15.0, 0, -14.0),
			Vector3(9.0, 0, 15.0), Vector3(-16.0, 0, 13.0)]:
		panels.append([ac + Vector3(0, 4.38, 0), Vector3(1.8, 0.55, 1.25), Color(0.55, 0.57, 0.58), "metal"])
		panels.append([ac + Vector3(0, 4.67, 0), Vector3(1.4, 0.06, 0.9), Color(0.34, 0.36, 0.37), "metal"])
		panels.append([ac + Vector3(0.4, 4.38, 0.63), Vector3(0.7, 0.36, 0.03), Color(0.25, 0.27, 0.28), "metal"])
	for vent: Vector3 in [Vector3(-4.0, 0, -16.0), Vector3(4.0, 0, 10.0), Vector3(20.0, 0, -3.0)]:
		panels.append([vent + Vector3(0, 4.22, 0), Vector3(0.7, 0.25, 0.7), Color(0.42, 0.45, 0.46), "metal"])
		panels.append([vent + Vector3(0, 4.36, 0), Vector3(0.86, 0.05, 0.86), Color(0.3, 0.32, 0.33), "metal"])
	# Acoustic ceiling grid lines, kept under the slabs so the rooms read as fitted-out ceilings.
	for gx: float in [-22.0, -18.0, -14.0, -10.0]:
		panels.append([Vector3(gx, 3.952, -12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gz: float in [-19.0, -15.0, -11.0, -7.0]:
		panels.append([Vector3(-16.0, 3.952, gz), Vector3(16.0, 0.012, 0.025), ceil_seam, "painted"])
		panels.append([Vector3(0.0, 3.952, gz), Vector3(16.0, 0.012, 0.025), ceil_seam, "painted"])
		panels.append([Vector3(16.0, 3.952, gz), Vector3(16.0, 0.012, 0.025), ceil_seam, "painted"])
	for gx2: float in [-7.0, -3.0, 1.0, 5.0]:
		panels.append([Vector3(gx2, 3.952, -12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gx3: float in [9.0, 13.0, 17.0, 21.0]:
		panels.append([Vector3(gx3, 3.952, -12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gx4: float in [-22.0, -18.0, -14.0, -10.0, -6.0, -2.0, 2.0, 6.0, 10.0, 14.0, 18.0, 22.0]:
		panels.append([Vector3(gx4, 3.952, 0.0), Vector3(0.025, 0.012, 8.0), ceil_seam, "painted"])
	for gx5: float in [-20.0, -16.0, -12.0, -8.0, -4.0]:
		panels.append([Vector3(gx5, 3.952, 12.0), Vector3(0.025, 0.012, 16.0), ceil_seam, "painted"])
	for gz2: float in [7.0, 11.0, 15.0, 19.0]:
		panels.append([Vector3(-12.6, 3.952, gz2), Vector3(23.2, 0.012, 0.025), ceil_seam, "painted"])


	# --- Classroom B wing (map prop rework, docs/MAP_PROP_REFERENCE.md): the old 16 x 16 m
	# art room is now a 12 x 9 m classroom facing a board on its west wall, plus a music room,
	# a library, an art store and a science prep room off a short corridor from the hallway.
	# Desks, shelves and counters stay square; chairs, bags and boxes get real variation.
	var lunchbox := PropLibrary.id_of("Lunchbox")
	var pencil_case := PropLibrary.id_of("Pencil Case")
	var bottle := PropLibrary.id_of("Water Bottle")
	var binders := PropLibrary.id_of("Binders")
	var music_stand := PropLibrary.id_of("Music Stand")
	var snare := PropLibrary.id_of("Snare Drum")
	var guitar_stand := PropLibrary.id_of("Guitar Stand")
	var bean_bag := PropLibrary.id_of("Bean Bag")
	var rj := RandomNumberGenerator.new()
	rj.seed = 51213
	walls.append_array([
		Vector4(-4.9, -11.0, 6.2, 0.4), Vector4(2.575, -11.0, 5.55, 0.4), Vector4(7.325, -11.0, 1.35, 0.4),
		Vector4(-2.4, -9.625, 0.4, 2.75), Vector4(-2.4, -5.475, 0.4, 2.95),
		Vector4(0.4, -9.625, 0.4, 2.75), Vector4(0.4, -5.475, 0.4, 2.95),
		Vector4(4.0, -19.325, 0.4, 1.35), Vector4(4.0, -14.175, 0.4, 6.35),
		Vector4(6.8, -15.6, 2.4, 0.4),
	])
	doorways.append_array([
		[Vector2(-1.0, -11.0), 1.6, "x"], [Vector2(6.0, -11.0), 1.3, "x"],
		[Vector2(-2.4, -7.6), 1.3, "z"], [Vector2(0.4, -7.6), 1.3, "z"],
		[Vector2(4.0, -18.0), 1.3, "z"], [Vector2(4.9, -15.6), 1.3, "x"],
	])

	# Classrooms B and A share one layout: A is B mirrored about the x = -8 divider (both
	# boards hang on it), with its own seed so chairs and desk clutter differ.
	for m: float in [1.0, -1.0]:
		rj.seed = 51213 if m > 0.0 else 61213
		var seat_spots: Array = []
		if m < 0.0:
			# Classroom B: teacher's corner by the board (north-west).
			blocks.append({"r": Vector4(-8.0 + m * 1.8, -18.3, 0.7, 1.5), "h": 0.76, "color": desk, "mat": "wood"})
			_mx(fixed, m, 14, Vector3(-7.15, 0, -18.25), 90.0 + rj.randf_range(-30.0, 30.0)) # teacher chair
			_mx(fixed, m, 18, Vector3(-6.25, 0.76, -18.55), 270)
			_mx(fixed, m, binders, Vector3(-6.2, 0.76, -17.85), 268)
			_mx(fixed, m, pencil_cup, Vector3(-6.0, 0.76, -18.95), 0)
			_mx(fixed, m, 44, Vector3(-7.35, 0, -19.45), rj.randf_range(0.0, 360.0)) # globe (hero)
			_mx(fixed, m, 6, Vector3(-5.4, 0, -19.38), rj.randf_range(-15.0, 15.0))
			_mx(fixed, m, 111, Vector3(-4.7, 0, -19.45), rj.randf_range(-20.0, 20.0))
			_mx(fixed, m, 124, Vector3(-7.0, 0, -12.0), 90) # projector cart
			_mx(fixed, m, 6, Vector3(-2.6, 0, -11.62), rj.randf_range(-15.0, 15.0))
			_mx(fixed, m, 6, Vector3(3.35, 0, -19.38), rj.randf_range(-15.0, 15.0))
			# 12 two-pupil desks, 3 columns x 4 rows facing west, 1.2 m aisles and 1.3 m outer lanes.
			var cols_b: Array[float] = [-18.5, -16.1, -13.65] # 1.8 m clear inside the corridor door
			var rows_b: Array[float] = [-4.8, -2.9, -1.0, 0.9]
			var empty_seats := {"1:1": true, "8:0": true} # two missing chairs (vacancies)
			for ri in rows_b.size():
				for ci in cols_b.size():
					var dx: float = rows_b[ri] + rj.randf_range(-0.05, 0.05)
					var dz: float = cols_b[ci] + rj.randf_range(-0.06, 0.06)
					var di := ri * cols_b.size() + ci
					_mx(fixed, m, 43, Vector3(dx, 0, dz), 90.0 + rj.randf_range(-2.0, 2.0))
					for side in 2:
						var sz := dz + (-0.3 if side == 0 else 0.3)
						if empty_seats.has("%d:%d" % [di, side]):
							continue
						seat_spots.append(Vector3(dx + rj.randf_range(-0.1, 0.1), 0.75, sz + rj.randf_range(-0.05, 0.05)))
						var cx := dx + 0.75 + rj.randf_range(0.0, 0.08)
						var cyaw := 270.0 + rj.randf_range(-6.0, 6.0)
						var roll := rj.randf()
						var last_row := ri == rows_b.size() - 1
						if roll < 0.34: # pulled out and turned
							cx += rj.randf_range(0.05, 0.15) if last_row else rj.randf_range(0.2, 0.45)
							cyaw += rj.randf_range(12.0, 30.0) * (1.0 if rj.randf() < 0.5 else -1.0)
							sz += -0.04 if side == 0 else 0.04 # turned chairs splay apart
						elif roll > 0.82: # clearly out of place: swung side-on to chat
							cx += 0.1 if last_row else 0.3
							cyaw = (180.0 if side == 0 else 0.0) + rj.randf_range(-25.0, 25.0)
						_mx(fixed, m, school_chair, Vector3(cx, 0, sz + rj.randf_range(-0.04, 0.04)), cyaw)
					# book bags beside 8 desks, one per row in each inner aisle
					var bag_side := 0
					if ci == 0 and ri % 2 == 0:
						bag_side = 1
					elif ci == 1:
						bag_side = -1 if ri % 2 == 1 else 0
						if ri % 2 == 1:
							_mx(fixed, m, book_bag, Vector3(dx + 0.75 + rj.randf_range(-0.05, 0.1), 0, dz + 0.86), rj.randf_range(-12.0, 12.0))
					elif ci == 2 and ri % 2 == 0:
						bag_side = -1
					if bag_side != 0:
						_mx(fixed, m, book_bag, Vector3(dx + 0.75 + rj.randf_range(-0.05, 0.1), 0, dz + 0.86 * bag_side), rj.randf_range(-12.0, 12.0) + (180.0 if rj.randf() < 0.5 else 0.0))
		else:
			# Classroom B (map pass 1.19.0): no longer A's mirror. Teacher's corner at the south end of
			# the board wall, ten desks pushed into five face-to-face groups of four, a reading corner
			# in the sixth slot, a 1.3 m centre aisle (x -1.7..-0.4) and a 1 m+ back lane.
			blocks.append({"r": Vector4(-6.2, -12.8, 0.7, 1.5), "h": 0.76, "color": desk, "mat": "wood"})
			fixed.append([14, Vector3(-7.15, 0, -12.85), 90.0 + rj.randf_range(-30.0, 30.0)]) # teacher chair
			fixed.append([18, Vector3(-6.25, 0.76, -12.55), 270])
			fixed.append([binders, Vector3(-6.2, 0.76, -13.25), 268])
			fixed.append([pencil_cup, Vector3(-6.0, 0.76, -12.2), 0])
			fixed.append([44, Vector3(-7.35, 0, -11.6), rj.randf_range(0.0, 360.0)]) # globe (hero)
			fixed.append([6, Vector3(-5.4, 0, -11.6), rj.randf_range(-15.0, 15.0)])
			fixed.append([111, Vector3(-4.7, 0, -11.55), rj.randf_range(-20.0, 20.0)])
			fixed.append([124, Vector3(-7.0, 0, -18.9), 90]) # projector cart
			fixed.append([6, Vector3(-2.6, 0, -11.62), rj.randf_range(-15.0, 15.0)])
			fixed.append([6, Vector3(3.35, 0, -19.38), rj.randf_range(-15.0, 15.0)])
			for pc: Vector2 in [Vector2(-3.0, -18.5), Vector2(0.9, -18.5), Vector2(-3.0, -15.6), Vector2(0.9, -15.6), Vector2(-3.0, -12.7)]:
				for dside: float in [-1.0, 1.0]: # -1: the west desk, its pupils sit west of it facing east
					var gdx := pc.x + dside * 0.3 + rj.randf_range(-0.03, 0.03)
					fixed.append([43, Vector3(gdx, 0, pc.y + rj.randf_range(-0.04, 0.04)), (90.0 if dside < 0.0 else 270.0) + rj.randf_range(-3.0, 3.0)])
					# chairs never pull out into the centre aisle, and only a little into the back lane
					var pull_max := 0.25
					if (pc.x < -1.0 and dside > 0.0) or (pc.x > -1.0 and dside < 0.0):
						pull_max = 0.0
					elif pc.x > -1.0:
						pull_max = 0.1
					for gsz: float in [-0.3, 0.3]:
						seat_spots.append(Vector3(gdx + rj.randf_range(-0.1, 0.1), 0.75, pc.y + gsz + rj.randf_range(-0.05, 0.05)))
						var gcx := pc.x + dside * 1.05
						var gyaw := (90.0 if dside < 0.0 else 270.0) + rj.randf_range(-6.0, 6.0)
						var groll := rj.randf()
						if groll < 0.3 and pull_max > 0.0: # pulled out and turned
							gcx += dside * rj.randf_range(0.05, pull_max)
							gyaw += rj.randf_range(12.0, 30.0) * (1.0 if rj.randf() < 0.5 else -1.0)
						elif groll > 0.85: # swung side-on to chat
							gyaw = (180.0 if gsz < 0.0 else 0.0) + rj.randf_range(-25.0, 25.0)
						fixed.append([school_chair, Vector3(gcx, 0, pc.y + gsz * 1.05 + rj.randf_range(-0.03, 0.03)), gyaw])
			for gbb: Vector2 in [Vector2(-4.05, -17.6), Vector2(-1.95, -19.4), Vector2(-0.15, -17.6), Vector2(1.95, -19.4),
					Vector2(-4.05, -14.7), Vector2(1.95, -14.7), Vector2(-1.95, -13.6), Vector2(-4.0, -11.75)]:
				fixed.append([book_bag, Vector3(gbb.x, 0, gbb.y), rj.randf_range(-12.0, 12.0) + (180.0 if rj.randf() < 0.5 else 0.0)])
			# reading corner in the empty group slot
			fixed.append([bean_bag, Vector3(0.3, 0, -12.45), 20.0])
			fixed.append([bean_bag, Vector3(1.6, 0, -12.0), -15.0])
			fixed.append([textbooks, Vector3(0.9, 0, -13.4), rj.randf_range(-20.0, 20.0)])
			fixed.append([textbooks, Vector3(1.4, 0.0, -13.1), rj.randf_range(-20.0, 20.0)])
			fixed.append([bottle, Vector3(0.95, 0, -11.6), 0])
			fixed.append([pencil_case, Vector3(0.4, 0, -13.4), rj.randf_range(0.0, 360.0)])
		# Desk-top clutter: 20 small things over 22 seats, leaving two bare places.
		for i in range(seat_spots.size() - 1, 0, -1):
			var j := rj.randi_range(0, i)
			var tmp: Vector3 = seat_spots[i]
			seat_spots[i] = seat_spots[j]
			seat_spots[j] = tmp
		var desk_items: Array = [textbooks, textbooks, textbooks, textbooks, pencil_cup, pencil_cup, pencil_cup,
			pencil_cup, pencil_case, pencil_case, pencil_case, pencil_case, bottle, bottle, bottle, bottle, bottle,
			lunchbox, lunchbox, lunchbox]
		for k in (desk_items.size() if m < 0.0 else desk_items.size() - 2): # B: 18 over 20 seats
			_mx(fixed, m, desk_items[k], seat_spots[k], rj.randf_range(0.0, 360.0))
		_mx(fixed, m, lunchbox, Vector3(-2.1, 0, -14.2 if m > 0.0 else -14.75), rj.randf_range(0.0, 360.0)) # dropped by a bag (out of B's centre aisle)
		# Back wall: two bookshelves, a cabinet with binders, the cubby with bags.
		_mx(fixed, m, 28, Vector3(3.62, 0, -16.65), 270)
		_mx(fixed, m, 28, Vector3(3.62, 0, -15.62), 270)
		_mx(fixed, m, 7, Vector3(3.55, 0, -14.38), 270)
		_mx(fixed, m, binders, Vector3(3.55, 0.9, -14.8), 270.0 + rj.randf_range(-8.0, 8.0))
		_mx(fixed, m, binders, Vector3(3.6, 0.9, -14.5), 270.0 + rj.randf_range(-8.0, 8.0))
		_mx(fixed, m, textbooks, Vector3(3.55, 0.9, -14.06), rj.randf_range(-15.0, 15.0))
		_mx(fixed, m, 28, Vector3(3.62, 0, -13.25), 270)
		blocks.append({"r": Vector4(-8.0 + m * 11.6, -12.0, 0.4, 1.5), "h": 1.0, "color": wood, "mat": "wood"})
		for cb: float in [-12.48, -12.0, -11.52]:
			_mx(fixed, m, book_bag, Vector3(3.6, 1.0, cb), 270.0 + rj.randf_range(-15.0, 15.0))

	# --- Classroom A wing (mirror of the B wing's walls): classroom A, a book store and a
	# supply room off it, a computer lab and a lost property room off corridor A.
	walls.append_array([
		Vector4(-11.1, -11.0, 6.2, 0.4), Vector4(-18.575, -11.0, 5.55, 0.4), Vector4(-23.325, -11.0, 1.35, 0.4),
		Vector4(-13.6, -9.625, 0.4, 2.75), Vector4(-13.6, -5.475, 0.4, 2.95),
		Vector4(-16.4, -9.625, 0.4, 2.75), Vector4(-16.4, -5.475, 0.4, 2.95),
		Vector4(-20.0, -19.325, 0.4, 1.35), Vector4(-20.0, -14.175, 0.4, 6.35),
		Vector4(-22.8, -15.6, 2.4, 0.4),
	])
	doorways.append_array([
		[Vector2(-15.0, -11.0), 1.6, "x"], [Vector2(-22.0, -11.0), 1.3, "x"],
		[Vector2(-13.6, -7.6), 1.3, "z"], [Vector2(-16.4, -7.6), 1.3, "z"],
		[Vector2(-20.0, -18.0), 1.3, "z"], [Vector2(-20.9, -15.6), 1.3, "x"],
	])
	var office_chair := 14
	var monitor := 18
	rj.seed = 61214
	# Computer lab: benches on the south and west walls and a double-sided island.
	blocks.append({"r": Vector4(-20.25, -4.55, 7.1, 0.7), "h": 0.75, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	blocks.append({"r": Vector4(-23.5, -7.6, 0.6, 4.4), "h": 0.75, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	blocks.append({"r": Vector4(-19.6, -8.9, 3.2, 1.2), "h": 0.75, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	for cx3: float in [-22.5, -21.2, -19.9, -18.6]:
		fixed.append([monitor, Vector3(cx3, 0.75, -4.6), 180.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(cx3 + rj.randf_range(-0.1, 0.1), 0, -5.4 - rj.randf_range(0.0, 0.3)), rj.randf_range(-35.0, 35.0)])
	fixed.append([16, Vector3(-17.6, 0.75, -4.55), 180]) # printer
	for cz3: float in [-9.0, -7.6, -6.2]:
		fixed.append([monitor, Vector3(-23.5, 0.75, cz3), 90.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(-22.75 + rj.randf_range(0.0, 0.15), 0, cz3 + rj.randf_range(-0.08, 0.08)), 270.0 + rj.randf_range(-35.0, 35.0)])
	for ix3: float in [-20.4, -18.8]:
		fixed.append([monitor, Vector3(ix3, 0.75, -9.2), 180.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([monitor, Vector3(ix3, 0.75, -8.6), rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(ix3 + rj.randf_range(-0.1, 0.1), 0, -10.05), rj.randf_range(-30.0, 30.0)])
		fixed.append([office_chair, Vector3(ix3 + rj.randf_range(-0.1, 0.1), 0, -7.75), 180.0 + rj.randf_range(-30.0, 30.0)])
	for dfan: Vector3 in [Vector3(-23.45, 0.75, -4.55), Vector3(-23.5, 0.75, -8.3), Vector3(-19.6, 0.75, -8.9)]:
		fixed.append([PropLibrary.id_of("Desk Fan"), dfan, rj.randf_range(0.0, 360.0)])
	for cpc: Vector3 in [Vector3(-19.35, 0.75, -4.45), Vector3(-23.55, 0.75, -6.9), Vector3(-21.0, 0.75, -9.0)]:
		fixed.append([pencil_cup, cpc, 0])
	for cbt: Vector3 in [Vector3(-23.45, 0.75, -5.6), Vector3(-18.3, 0.75, -4.4), Vector3(-20.0, 0.75, -9.25)]:
		fixed.append([bottle, cbt, rj.randf_range(0.0, 360.0)])
	for cbn: Vector3 in [Vector3(-23.5, 0.75, -9.55), Vector3(-18.2, 0.75, -8.85), Vector3(-16.95, 0.75, -4.5)]:
		fixed.append([binders, cbn, rj.randf_range(-15.0, 15.0) + (90.0 if cbn.x < -23.0 else 0.0)])
	fixed.append([59, Vector3(-17.0, 0, -5.55), rj.randf_range(-10.0, 10.0)])
	fixed.append([59, Vector3(-17.0, 0.38, -5.55), rj.randf_range(-25.0, 25.0)])
	fixed.append([59, Vector3(-17.05, 0, -6.15), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(-23.4, 0, -10.4), rj.randf_range(-15.0, 15.0)])
	fixed.append([111, Vector3(-17.0, 0, -10.4), rj.randf_range(-15.0, 15.0)])
	fixed.append([15, Vector3(-16.95, 0, -9.6), rj.randf_range(-15.0, 15.0)])

	rj.seed = 61215
	# Lost property: coat racks, sorting baskets, a table of lunchboxes and bottles,
	# bags and boxes along the walls.
	for crx: float in [-12.45, -11.55, -10.65]:
		fixed.append([PropLibrary.id_of("Coat Rack"), Vector3(crx, 0, -10.5), rj.randf_range(-3.0, 3.0)])
	for lbz: float in [-10.3, -9.6, -8.9]:
		fixed.append([PropLibrary.id_of("Laundry Basket"), Vector3(-8.6, 0, lbz), rj.randf_range(-15.0, 15.0)])
	blocks.append({"r": Vector4(-10.8, -7.3, 1.8, 0.9), "h": 0.75, "color": wood, "mat": "wood"})
	for lpt: Array in [[lunchbox, -11.4, -7.5], [lunchbox, -10.3, -7.05], [bottle, -10.9, -7.6], [bottle, -10.05, -7.55],
			[pencil_case, -11.05, -7.0], [pencil_case, -10.55, -7.5], [pencil_case, -11.5, -7.05]]:
		fixed.append([int(lpt[0]), Vector3(float(lpt[1]), 0.75, float(lpt[2])), rj.randf_range(0.0, 360.0)])
	fixed.append([lunchbox, Vector3(-9.6, 0, -9.55), rj.randf_range(0.0, 360.0)])
	fixed.append([bottle, Vector3(-13.1, 0, -6.25), rj.randf_range(0.0, 360.0)])
	fixed.append([37, Vector3(-12.45, 0, -5.55), 0]) # bench for waiting pupils
	fixed.append([PropLibrary.id_of("Umbrella Stand"), Vector3(-13.15, 0, -10.5), 0])
	fixed.append([7, Vector3(-8.48, 0, -7.6), 270]) # cabinet of found valuables
	for cbt2: Array in [[lunchbox, -8.5, -8.0], [bottle, -8.45, -7.55], [pencil_case, -8.5, -7.2]]:
		fixed.append([int(cbt2[0]), Vector3(float(cbt2[1]), 0.9, float(cbt2[2])), rj.randf_range(0.0, 360.0)])
	fixed.append([textbooks, Vector3(-11.15, 0, -5.7), rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-11.1, 0.75, -7.35), rj.randf_range(-20.0, 20.0)])
	for lbg: Vector2 in [Vector2(-9.3, -10.35), Vector2(-9.85, -10.4), Vector2(-12.9, -4.65), Vector2(-12.35, -4.6), Vector2(-9.6, -8.3)]:
		fixed.append([book_bag, Vector3(lbg.x, 0, lbg.y), rj.randf_range(-20.0, 20.0)])
	var sports_bag := PropLibrary.id_of("Sports Bag")
	fixed.append([sports_bag, Vector3(-11.55, 0, -4.6), rj.randf_range(-8.0, 8.0)])
	fixed.append([sports_bag, Vector3(-10.8, 0, -4.62), 180.0 + rj.randf_range(-8.0, 8.0)])
	fixed.append([sports_bag, Vector3(-11.2, 0.42, -4.6), rj.randf_range(-15.0, 15.0)])
	fixed.append([47, Vector3(-8.75, 0, -4.75), 8.0])
	fixed.append([47, Vector3(-8.75, 0.6, -4.75), 30.0])
	fixed.append([47, Vector3(-8.8, 0, -5.62), -10.0])
	for bball: Vector2 in [Vector2(-9.45, -6.4), Vector2(-8.8, -6.6), Vector2(-9.4, -7.2)]:
		fixed.append([45, Vector3(bball.x, 0, bball.y), 0.0])

	rj.seed = 61216
	# Book store: shelves on the west and north walls, archive stacks and textbook piles.
	for bsz: float in [-19.3, -18.25, -17.2]:
		fixed.append([28, Vector3(-23.625, 0, bsz), 90])
	for bsx: float in [-22.6, -21.55]:
		fixed.append([28, Vector3(bsx, 0, -19.625), 0])
	# archive stacks in the south-west corner, carton stack against the west shelves
	fixed.append([59, Vector3(-23.45, 0, -16.12), 90.0 + rj.randf_range(-4.0, 4.0)])
	fixed.append([59, Vector3(-23.45, 0.38, -16.12), 90.0 + rj.randf_range(-5.0, 5.0)])
	fixed.append([59, Vector3(-23.45, 0.76, -16.12), 90.0 + rj.randf_range(-6.0, 6.0)])
	fixed.append([59, Vector3(-22.85, 0, -16.08), rj.randf_range(-5.0, 5.0)])
	fixed.append([59, Vector3(-22.85, 0.38, -16.08), rj.randf_range(-6.0, 6.0)])
	fixed.append([47, Vector3(-23.05, 0, -18.7), 4.0])
	fixed.append([47, Vector3(-23.05, 0.6, -18.7), 11.0])
	fixed.append([47, Vector3(-23.05, 0, -17.85), -5.0])
	fixed.append([textbooks, Vector3(-22.85, 0.76, -16.08), rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-23.15, 0.6, -17.95), rj.randf_range(-6.0, 6.0)])
	fixed.append([textbooks, Vector3(-23.05, 1.2, -18.7), rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-21.9, 0, -19.2), rj.randf_range(-12.0, 12.0)])
	for bbx: float in [-22.25, -22.05]:
		fixed.append([binders, Vector3(bbx, 0, -16.0), rj.randf_range(-6.0, 6.0)])
	fixed.append([binders, Vector3(-22.85, 0.6, -17.65), rj.randf_range(-6.0, 6.0)])

	rj.seed = 61217
	# Supply room (cleaning and paper): a shelf on the west wall, buckets and signs.
	blocks.append({"r": Vector4(-23.5, -13.6, 0.6, 3.2), "h": 1.2, "color": METAL_SHELF, "mat": "metal"})
	var detergent := PropLibrary.id_of("Detergent Jug")
	var toilet_paper := PropLibrary.id_of("Toilet Paper")
	for dj: float in [-14.85, -14.45, -14.05]:
		fixed.append([detergent, Vector3(-23.5, 1.2, dj), 90.0 + rj.randf_range(-20.0, 20.0)])
	for tpz: float in [-13.2, -12.55]:
		fixed.append([toilet_paper, Vector3(-23.5, 1.2, tpz), rj.randf_range(-10.0, 10.0)])
	for tpz2: float in [-13.4, -12.95]:
		fixed.append([toilet_paper, Vector3(-22.95, 0, tpz2), rj.randf_range(-10.0, 10.0)])
	for pbz: float in [-14.75, -14.35, -13.95]:
		fixed.append([13, Vector3(-22.95, 0, pbz), rj.randf_range(0.0, 360.0)])
	for wfz: float in [-13.95, -13.4, -12.85]:
		fixed.append([PropLibrary.id_of("Wet Floor Sign"), Vector3(-20.5, 0, wfz), 90.0 + rj.randf_range(-4.0, 4.0)])
	var mop_bucket := PropLibrary.id_of("Mop Bucket")
	fixed.append([mop_bucket, Vector3(-20.55, 0, -12.25), rj.randf_range(-10.0, 10.0)])
	fixed.append([mop_bucket, Vector3(-20.6, 0, -11.6), rj.randf_range(-10.0, 10.0)])
	fixed.append([mop_bucket, Vector3(-22.2, 0, -12.75), rj.randf_range(-10.0, 10.0)])
	fixed.append([PropLibrary.id_of("Vacuum"), Vector3(-23.5, 0, -11.6), 90])

	rj.seed = 61218
	# Corridor A: fountain and a few bags, lanes clear (mirror of corridor B).
	fixed.append([fountain, Vector3(-14.05, 0, -6.0), 270])
	fixed.append([book_bag, Vector3(-14.05, 0, -9.2), rj.randf_range(-15.0, 15.0)])
	fixed.append([book_bag, Vector3(-14.05, 0, -8.7), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([sports_bag, Vector3(-15.85, 0, -6.3), 280.0 + rj.randf_range(-12.0, 12.0)])
	fixed.append([book_bag, Vector3(-15.9, 0, -5.6), rj.randf_range(-12.0, 12.0)])

	rj.seed = 51214 # each room has its own sequence, so edits in one never move another
	# Music room (hero: the upright piano): two arcs of chairs and stands face the piano wall,
	# drums in the south-west corner, guitars on the north wall.
	fixed.append([piano, Vector3(-7.4, 0, -9.6), 90])
	fixed.append([20, Vector3(-6.7, 0, -9.5), rj.randf_range(0.0, 90.0)])
	fixed.append([20, Vector3(-6.7, 0, -5.35), rj.randf_range(0.0, 90.0)])
	fixed.append([20, Vector3(-7.55, 0, -8.4), rj.randf_range(0.0, 90.0)])
	fixed.append([28, Vector3(-7.62, 0, -7.4), 90])
	fixed.append([7, Vector3(-5.0, 0, -4.45), 180])
	fixed.append([textbooks, Vector3(-5.25, 0.9, -4.45), 180.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-7.4, 1.25, -9.95), 90.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([textbooks, Vector3(-7.4, 0, -6.6), rj.randf_range(0.0, 360.0)])
	for sd: Vector2 in [Vector2(-7.25, -5.0), Vector2(-6.65, -4.72), Vector2(-7.3, -5.7)]:
		fixed.append([snare, Vector3(sd.x, 0, sd.y), rj.randf_range(0.0, 360.0)])
	for gs: float in [-5.5, -4.75, -4.0]:
		fixed.append([guitar_stand, Vector3(gs, 0, -10.45 + rj.randf_range(-0.05, 0.05)), rj.randf_range(-14.0, 14.0)])
	fixed.append([6, Vector3(-2.95, 0, -10.38), rj.randf_range(-15.0, 15.0)])
	for mc: Vector3 in [Vector3(-5.3, -9.75, 285), Vector3(-5.25, -9.05, 285), Vector3(-4.2, -9.8, 290),
			Vector3(-4.15, -9.1, 288), Vector3(-5.3, -6.15, 255), Vector3(-5.25, -5.45, 255),
			Vector3(-4.2, -5.95, 252), Vector3(-4.15, -5.2, 250)]:
		fixed.append([school_chair, Vector3(mc.x + rj.randf_range(-0.08, 0.12), 0, mc.y), mc.z + rj.randf_range(-12.0, 12.0)])
	for ms: Vector2 in [Vector2(-6.15, -9.4), Vector2(-6.1, -8.7), Vector2(-6.05, -6.2), Vector2(-6.05, -5.5)]:
		fixed.append([music_stand, Vector3(ms.x, 0, ms.y), 90.0 + rj.randf_range(-15.0, 15.0)])
	for mb: Vector2 in [Vector2(-3.45, -9.75), Vector2(-3.55, -5.6), Vector2(-3.4, -4.75)]:
		fixed.append([book_bag, Vector3(mb.x, 0, mb.y), rj.randf_range(0.0, 360.0)])
	for mw: Vector2 in [Vector2(-4.7, -9.55), Vector2(-4.65, -5.75), Vector2(-3.45, -8.95), Vector2(-5.75, -4.85)]:
		fixed.append([bottle, Vector3(mw.x, 0, mw.y), rj.randf_range(0.0, 360.0)])

	rj.seed = 51215
	# Library: shelf runs on the south and east walls, a reading table with six chairs, and a
	# soft corner (couch, armchair, bean bags) on the rug. Lane from the corridor door to the
	# science door kept clear along z -8.2..-7.0 and x 5.35..6.65.
	for bi in 5:
		fixed.append([28, Vector3(1.2 + float(bi) * 1.05, 0, -4.375), 180])
	for bz: float in [-6.6, -7.65, -10.3]:
		fixed.append([28, Vector3(7.625, 0, bz), 270])
	fixed.append([10, Vector3(5.3, 0, -6.55), 180]) # couch
	fixed.append([11, Vector3(4.0, 0, -6.72), 0]) # floor lamp
	for bb: Vector2 in [Vector2(1.95, -5.55), Vector2(3.2, -6.05), Vector2(4.4, -5.35)]:
		fixed.append([bean_bag, Vector3(bb.x, 0, bb.y), rj.randf_range(0.0, 360.0)])
	for lb: Vector2 in [Vector2(0.95, -5.6), Vector2(2.75, -4.95), Vector2(1.6, -4.85)]:
		fixed.append([book_bag, Vector3(lb.x, 0, lb.y), rj.randf_range(0.0, 360.0)])
	blocks.append({"r": Vector4(2.9, -9.5, 2.4, 1.0), "h": 0.75, "color": wood, "mat": "wood"})
	for lc: Vector3 in [Vector3(2.3, -10.3, 0), Vector3(3.5, -10.3, 0), Vector3(2.3, -8.65, 180),
			Vector3(3.5, -8.65, 180), Vector3(1.4, -9.5, 90), Vector3(4.4, -9.5, 270)]:
		var pull := rj.randf_range(0.0, 0.12)
		var away := Vector2(-sin(deg_to_rad(lc.z)), -cos(deg_to_rad(lc.z))) * pull
		fixed.append([19, Vector3(lc.x + away.x, 0, lc.y + away.y), lc.z + rj.randf_range(-25.0, 25.0)])
	for lt: Array in [[textbooks, 2.25, -9.7], [textbooks, 3.8, -9.3], [binders, 3.0, -9.75], [binders, 3.35, -9.25],
			[pencil_case, 2.6, -9.25], [pencil_case, 4.0, -9.75], [pencil_case, 1.9, -9.3],
			[bottle, 1.85, -9.75], [bottle, 3.1, -9.2]]:
		fixed.append([int(lt[0]), Vector3(float(lt[1]), 0.75, float(lt[2])), rj.randf_range(-20.0, 20.0) + (90.0 if rj.randf() < 0.5 else 0.0)])
	fixed.append([bottle, Vector3(2.65, 0, -6.8), rj.randf_range(0.0, 360.0)])
	fixed.append([binders, Vector3(6.05, 0, -4.78), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([textbooks, Vector3(2.2, 0, -6.72), 10.0])
	fixed.append([textbooks, Vector3(1.6, 0, -10.5), 0.0])
	fixed.append([59, Vector3(7.55, 0, -8.45), 270.0 + rj.randf_range(-6.0, 6.0)])
	fixed.append([59, Vector3(7.55, 0.38, -8.45), 270.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(7.0, 0, -8.45), rj.randf_range(0.0, 360.0)])
	fixed.append([111, Vector3(7.05, 0, -10.4), rj.randf_range(-10.0, 10.0)]) # paper recycling by the door
	for lp: Vector2 in [Vector2(1.0, -10.4), Vector2(4.95, -10.42), Vector2(1.0, -6.3)]:
		fixed.append([15, Vector3(lp.x, 0, lp.y), rj.randf_range(-15.0, 15.0)])

	rj.seed = 51216
	# Art store (densest room): counter with the sink on the east wall, easels by the window,
	# boxes and paint stacked in front, a cupboard on the south wall.
	blocks.append({"r": Vector4(7.45, -17.75, 0.7, 3.5), "h": 0.9, "color": cream, "mat": "painted"})
	fixed.append([7, Vector3(6.35, 0, -16.05), 180])
	for ae: Vector3 in [Vector3(4.75, -19.35, 4), Vector3(5.6, -19.3, -4), Vector3(6.45, -19.38, 2)]:
		fixed.append([easel, Vector3(ae.x, 0, ae.y), ae.z + rj.randf_range(-2.0, 2.0)])
	for pb: Vector3 in [Vector3(7.45, 0.9, -17.9), Vector3(7.5, 0.9, -17.2), Vector3(7.4, 0.9, -16.55),
			Vector3(5.97, 0.9, -16.05), Vector3(6.75, 0, -16.6)]:
		fixed.append([13, pb, rj.randf_range(0.0, 360.0)])
	for pcup: Vector3 in [Vector3(7.6, 0.9, -18.4), Vector3(7.35, 0.9, -16.2), Vector3(6.82, 0.9, -15.98)]:
		fixed.append([pencil_cup, pcup, rj.randf_range(0.0, 360.0)])
	fixed.append([47, Vector3(6.6, 0, -17.3), 8.0 + rj.randf_range(-3.0, 3.0)])
	fixed.append([47, Vector3(6.6, 0.6, -17.3), 37.0 + rj.randf_range(-4.0, 4.0)])
	fixed.append([47, Vector3(5.75, 0, -17.4), -12.0 + rj.randf_range(-3.0, 3.0)])
	fixed.append([59, Vector3(5.95, 0, -16.55), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(5.95, 0.38, -16.55), rj.randf_range(-35.0, 35.0)])
	fixed.append([59, Vector3(6.42, 0.9, -16.07), 180.0 + rj.randf_range(-10.0, 10.0)])

	rj.seed = 51217
	# Science prep: bench on the east wall (microscopes come from MapDressing), stools,
	# a cupboard and mini fridge on the west wall, boxes by the library door.
	blocks.append({"r": Vector4(7.45, -13.9, 0.7, 2.8), "h": 0.92, "color": Color(0.24, 0.26, 0.28), "mat": "painted"})
	for st: float in [-15.0, -14.0, -13.0]:
		fixed.append([20, Vector3(6.7 + rj.randf_range(-0.1, 0.1), 0, st + rj.randf_range(-0.12, 0.12)), rj.randf_range(0.0, 90.0)])
	fixed.append([textbooks, Vector3(7.4, 0.92, -14.5), rj.randf_range(0.0, 360.0)])
	fixed.append([textbooks, Vector3(7.5, 0.92, -13.5), rj.randf_range(0.0, 360.0)])
	fixed.append([binders, Vector3(7.55, 0.92, -12.75), 270.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([7, Vector3(4.45, 0, -12.6), 90])
	fixed.append([binders, Vector3(4.45, 0.9, -12.95), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([binders, Vector3(4.5, 0.9, -12.62), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([textbooks, Vector3(4.45, 0.9, -12.2), rj.randf_range(0.0, 360.0)])
	fixed.append([136, Vector3(4.45, 0, -11.6), 90]) # sample fridge
	fixed.append([6, Vector3(4.55, 0, -13.6), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(7.5, 0, -12.0), 270.0 + rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(7.5, 0.38, -12.0), 270.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(7.05, 0, -11.5), rj.randf_range(-10.0, 10.0)])

	rj.seed = 51218
	# Wing corridor: a drinking fountain and a few bags against the walls, lanes clear.
	fixed.append([fountain, Vector3(-1.95, 0, -6.0), 90])
	fixed.append([book_bag, Vector3(-1.95, 0, -9.2), rj.randf_range(-15.0, 15.0)])
	fixed.append([book_bag, Vector3(-1.95, 0, -8.7), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Sports Bag"), Vector3(-0.15, 0, -6.3), 80.0 + rj.randf_range(-12.0, 12.0)])
	fixed.append([book_bag, Vector3(-0.1, 0, -5.6), rj.randf_range(-12.0, 12.0)])

	# --- Staff suite (map prop rework): the old 16 x 16 m staff room is now the staff room
	# (kitchenette, dining table, sofa group; hunter spawn), a copy room, a meeting room, a
	# resource store and the staff workroom behind the staff corridor.
	walls.append_array([
		Vector4(18.4, -18.925, 0.4, 2.15), Vector4(18.4, -14.7, 0.4, 3.7),
		Vector4(18.4, -9.1, 0.4, 4.9), Vector4(18.4, -4.675, 0.4, 1.35),
		Vector4(10.2, -10.0, 4.4, 0.4), Vector4(16.2, -10.0, 4.4, 0.4),
		Vector4(21.2, -14.4, 5.6, 0.4),
		Vector4(18.975, -8.0, 1.15, 0.4), Vector4(22.425, -8.0, 3.15, 0.4),
	])
	doorways.append_array([
		[Vector2(18.4, -17.2), 1.3, "z"], [Vector2(18.4, -12.2), 1.3, "z"], [Vector2(18.4, -6.0), 1.3, "z"],
		[Vector2(13.2, -10.0), 1.6, "x"], [Vector2(20.2, -8.0), 1.3, "x"],
	])
	var armchair := PropLibrary.id_of("Armchair")
	var filing := PropLibrary.id_of("Filing Cabinet")
	rj.seed = 51226
	# Staff room: kitchenette on the north wall, a six-seat table, the sofa group by the south wall.
	blocks.append({"r": Vector4(15.9, -19.15, 4.6, 0.9), "h": 0.95, "color": cream, "mat": "painted", "top": [53, 12, 46, lunchbox], "n": 4})
	blocks.append({"r": Vector4(11.3, -19.2, 2.4, 0.8), "h": 1.8, "color": Color(0.78, 0.76, 0.7), "mat": "painted", "top": [32, 33], "n": 2})
	blocks.append({"r": Vector4(12.8, -14.6, 2.8, 1.4), "h": 0.75, "color": wood, "mat": "wood", "table": true})
	fixed.append([5, Vector3(9.0, 0, -19.38), 0]) # fridge
	fixed.append([26, Vector3(13.0, 0, -19.25), 0]) # sink
	for sci in 6:
		var side_n := sci < 3
		var scx: float = 11.5 + float(sci % 3) * 1.3 + rj.randf_range(-0.08, 0.08)
		var pull := rj.randf_range(0.0, 0.3)
		var scz: float = (-15.65 - pull) if side_n else (-13.55 + pull)
		var syaw: float = (0.0 if side_n else 180.0) + rj.randf_range(-25.0, 25.0)
		if sci == 4:
			syaw += 55.0 # one chair left swung out
		fixed.append([19, Vector3(scx, 0, scz), syaw])
	for stt: Array in [[46, 11.95, -14.3, 3.0], [46, 13.55, -14.3, -4.0], [46, 12.75, -14.95, 2.0],
			[bottle, 12.6, -14.25, 0.0], [bottle, 13.0, -14.3, 0.0], [bottle, 12.2, -14.95, 0.0],
			[lunchbox, 13.85, -14.95, 90.0], [lunchbox, 11.7, -14.95, 90.0]]:
		fixed.append([int(stt[0]), Vector3(float(stt[1]), 0.75, float(stt[2])), float(stt[3]) + rj.randf_range(-4.0, 4.0)])
	fixed.append([10, Vector3(8.65, 0, -12.4), 90]) # couch on the west wall
	fixed.append([56, Vector3(9.75, 0, -12.4), 90.0 + rj.randf_range(-3.0, 3.0)]) # coffee table
	fixed.append([armchair, Vector3(9.8, 0, -13.85), rj.randf_range(-15.0, 15.0)])
	fixed.append([armchair, Vector3(9.8, 0, -10.95), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([15, Vector3(9.2, 0, -17.4), 0])
	fixed.append([15, Vector3(17.8, 0, -18.25), 0])
	fixed.append([15, Vector3(8.6, 0, -10.55), 0])
	fixed.append([28, Vector3(14.7, 0, -10.375), 180])
	fixed.append([28, Vector3(15.75, 0, -10.375), 180])
	rj.randf_range(-20.0, 20.0) # (the lunchbox is part of the counter top now: it clipped the coffee maker)
	for ctb: Vector3 in [Vector3(9.75, 0.5, -12.7), Vector3(9.75, 0.5, -12.1), Vector3(15.2, 0, -10.75)]:
		fixed.append([textbooks, ctb, rj.randf_range(-25.0, 25.0)])
	fixed.append([6, Vector3(12.3, 0, -18.45), rj.randf_range(-10.0, 10.0)])
	fixed.append([111, Vector3(11.6, 0, -18.45), rj.randf_range(-10.0, 10.0)])
	fixed.append([8, Vector3(17.85, 0, -10.55), 180]) # water cooler

	rj.seed = 51227
	# Copy room: copier, pigeon-hole shelf, filing cabinets, paper boxes and archive stacks.
	fixed.append([57, Vector3(23.25, 0, -16.9), 270]) # copier
	blocks.append({"r": Vector4(21.0, -19.5, 2.4, 0.6), "h": 1.8, "color": Color(0.62, 0.48, 0.32), "mat": "wood"})
	for cfx: float in [20.0, 20.55, 21.1]:
		fixed.append([filing, Vector3(cfx, 0, -14.9), 180])
		fixed.append([binders, Vector3(cfx + rj.randf_range(-0.08, 0.08), 1.3, -14.95), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(23.45, 0, -19.45), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(23.45, 0.38, -19.45), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(22.8, 0, -19.45), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(23.4, 0, -18.85), rj.randf_range(-12.0, 12.0)])
	fixed.append([47, Vector3(19.1, 0, -19.35), 8.0])
	fixed.append([47, Vector3(19.1, 0.6, -19.3), 12.0])
	fixed.append([47, Vector3(19.15, 0, -18.55), -9.0])
	blocks.append({"r": Vector4(20.9, -17.0, 1.6, 0.8), "h": 0.9, "color": Color(0.82, 0.82, 0.8), "mat": "painted"})
	fixed.append([59, Vector3(20.4, 0.9, -17.05), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(20.4, 1.28, -17.05), rj.randf_range(-20.0, 20.0)])
	fixed.append([binders, Vector3(21.1, 0.9, -17.15), rj.randf_range(-20.0, 20.0)])
	fixed.append([binders, Vector3(21.45, 0.9, -16.85), rj.randf_range(-20.0, 20.0)])
	fixed.append([pencil_cup, Vector3(21.5, 0.9, -17.25), 0])
	fixed.append([111, Vector3(22.7, 0, -15.0), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(23.4, 0, -15.05), rj.randf_range(-10.0, 10.0)])

	rj.seed = 51228
	# Meeting room: a six-seat table, TV on a cabinet, whiteboard on the west wall.
	blocks.append({"r": Vector4(21.6, -11.7, 1.2, 2.6), "h": 0.75, "color": dark_wood, "mat": "wood", "table": true})
	for mci in 6:
		var mwest := mci < 3
		var mz3: float = -12.6 + float(mci % 3) * 0.9 + rj.randf_range(-0.06, 0.06)
		var mpull := rj.randf_range(0.0, 0.25)
		fixed.append([office_chair, Vector3((20.4 - mpull) if mwest else (22.8 + mpull), 0, mz3),
			(90.0 if mwest else 270.0) + rj.randf_range(-30.0, 30.0)])
	for mtt: Array in [[binders, 21.4, -12.4], [binders, 21.85, -11.2], [binders, 21.35, -10.75],
			[bottle, 21.8, -12.1], [bottle, 21.35, -11.6], [bottle, 21.85, -10.6]]:
		fixed.append([int(mtt[0]), Vector3(float(mtt[1]), 0.75, float(mtt[2])), rj.randf_range(0.0, 360.0)])
	fixed.append([7, Vector3(22.6, 0, -8.45), 180])
	fixed.append([27, Vector3(22.6, 0.9, -8.5), 180]) # TV faces the table
	fixed.append([15, Vector3(23.4, 0, -13.8), 0])
	fixed.append([6, Vector3(19.0, 0, -13.85), rj.randf_range(-10.0, 10.0)])

	rj.seed = 51229
	# Resource store: a low metal shelf with paint and books, carton and archive stacks.
	blocks.append({"r": Vector4(21.6, -4.5, 4.2, 0.6), "h": 1.2, "color": METAL_SHELF, "mat": "metal"})
	for rsx: float in [20.0, 20.45, 20.9]:
		fixed.append([13, Vector3(rsx, 1.2, -4.5), rj.randf_range(0.0, 360.0)])
	for rtx: float in [21.9, 22.5, 23.1]:
		fixed.append([textbooks, Vector3(rtx, 1.2, -4.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([47, Vector3(23.3, 0, -7.2), 6.0])
	fixed.append([47, Vector3(23.3, 0.6, -7.2), 14.0])
	fixed.append([47, Vector3(23.3, 0, -6.4), -9.0])
	fixed.append([47, Vector3(22.5, 0, -7.25), 8.0])
	fixed.append([59, Vector3(21.75, 0, -7.5), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(21.75, 0.38, -7.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(21.75, 0, -6.95), rj.randf_range(-12.0, 12.0)])

	rj.seed = 51230
	# Staff workroom: a four-desk pod, lockers, a marking table, pigeon holes and the printer.
	blocks.append({"r": Vector4(10.4, -6.3, 2.4, 1.2), "h": 0.75, "color": desk, "mat": "wood"})
	for wpx: float in [9.8, 11.0]:
		fixed.append([monitor, Vector3(wpx, 0.75, -6.62), 180.0 + rj.randf_range(-6.0, 6.0)])
		fixed.append([monitor, Vector3(wpx, 0.75, -5.98), rj.randf_range(-6.0, 6.0)])
		fixed.append([office_chair, Vector3(wpx + rj.randf_range(-0.1, 0.1), 0, -7.3 - rj.randf_range(0.0, 0.2)), rj.randf_range(-35.0, 35.0)])
		fixed.append([office_chair, Vector3(wpx + rj.randf_range(-0.1, 0.1), 0, -5.3 + rj.randf_range(0.0, 0.15)), 180.0 + rj.randf_range(-35.0, 35.0)])
	for wdt: Array in [[binders, 9.35, -6.35], [binders, 11.45, -6.25], [pencil_cup, 10.4, -6.6], [pencil_cup, 10.45, -6.0],
			[bottle, 9.3, -5.85], [bottle, 11.5, -6.75], [textbooks, 10.4, -6.3]]:
		fixed.append([int(wdt[0]), Vector3(float(wdt[1]), 0.75, float(wdt[2])), rj.randf_range(-20.0, 20.0)])
	for wlz: float in [-9.45, -8.95, -8.45, -7.95, -7.45, -6.95]:
		fixed.append([42, Vector3(8.45, 0, wlz), 90])
	fixed.append([28, Vector3(8.375, 0, -5.6), 90])
	fixed.append([15, Vector3(8.6, 0, -4.6), 0])
	blocks.append({"r": Vector4(16.0, -9.5, 3.0, 0.5), "h": 1.8, "color": Color(0.62, 0.48, 0.32), "mat": "wood"})
	blocks.append({"r": Vector4(16.0, -7.6, 1.6, 0.9), "h": 0.75, "color": wood, "mat": "wood"})
	fixed.append([19, Vector3(15.5, 0, -8.5), rj.randf_range(-25.0, 25.0)])
	fixed.append([19, Vector3(16.5, 0, -8.55), rj.randf_range(-25.0, 25.0)])
	fixed.append([19, Vector3(17.2, 0, -7.6), 270.0 + rj.randf_range(-25.0, 25.0)])
	for mkt: Array in [[textbooks, 15.55, -7.65], [textbooks, 16.35, -7.4], [binders, 16.55, -7.85], [pencil_case, 15.95, -7.35]]:
		fixed.append([int(mkt[0]), Vector3(float(mkt[1]), 0.75, float(mkt[2])), rj.randf_range(-25.0, 25.0)])
	fixed.append([7, Vector3(16.0, 0, -4.5), 180])
	fixed.append([16, Vector3(16.1, 0.9, -4.5), 180]) # printer
	fixed.append([111, Vector3(14.6, 0, -4.55), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(17.15, 0, -4.55), rj.randf_range(-10.0, 10.0)])
	fixed.append([8, Vector3(17.9, 0, -4.55), 180]) # water cooler

	# --- Hallway (map prop rework): the old 8 m hall is now a 3.2 m corridor (z 0.6..3.8); the
	# north strip became toilets, the nurse, the head teacher, a janitor's closet, the school
	# office and the entrance lobby. Corridors A and B and the staff corridor run through it.
	var hall_x: Array = [-24.0, -20.65, -19.35, -16.0, -14.0, -11.65, -10.35, -5.65, -4.35, -2.0,
		0.0, 3.75, 5.05, 9.15, 10.45, 12.0, 14.0, 19.0]
	for hi in range(0, hall_x.size(), 2):
		var hx0: float = hall_x[hi]
		var hx1: float = hall_x[hi + 1]
		walls.append(Vector4((hx0 + hx1) * 0.5, 0.4, hx1 - hx0, 0.4))
	for sx2: float in [-16.4, -13.6, -2.4, 0.4, 8.0, 11.6]:
		walls.append(Vector4(sx2, -1.8, 0.4, 4.0))
	for dx2: float in [-8.0, 14.4, 19.0]: # side walls with a door in the middle
		walls.append(Vector4(dx2, -3.125, 0.4, 1.35))
		walls.append(Vector4(dx2, -0.475, 0.4, 1.35))
	doorways.append_array([
		[Vector2(-20.0, 0.4), 1.3, "x"], [Vector2(-15.0, 0.4), 2.0, "x"], [Vector2(-11.0, 0.4), 1.3, "x"],
		[Vector2(-5.0, 0.4), 1.3, "x"], [Vector2(-1.0, 0.4), 2.0, "x"], [Vector2(4.4, 0.4), 1.3, "x"],
		[Vector2(9.8, 0.4), 1.3, "x"], [Vector2(13.0, 0.4), 2.0, "x"],
		[Vector2(-8.0, -1.8), 1.3, "z"], [Vector2(14.4, -1.8), 1.3, "z"], [Vector2(19.0, -1.8), 1.3, "z"],
	])
	rj.seed = 51219
	# Hallway: locker runs between the doors, fountain, a bin pair, the bench with bags, one
	# wet floor sign by the mop bucket.
	for run: Array in [[-23.5, 0.85, 0.0, 6], [-9.75, 0.85, 0.0, 6],
			[-23.25, 3.55, 180.0, 7], [-10.75, 3.55, 180.0, 6], [6.8, 3.55, 180.0, 6]]:
		for li in int(run[3]):
			fixed.append([42, Vector3(float(run[0]) + float(li) * 0.5, 0, float(run[1])), float(run[2])])
	fixed.append([fountain, Vector3(5.2, 0, 3.5), 180])
	fixed.append([6, Vector3(-3.9, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([111, Vector3(-3.2, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([6, Vector3(-0.35, 0, 3.45), rj.randf_range(-5.0, 5.0)])
	fixed.append([111, Vector3(0.35, 0, 3.45), rj.randf_range(-5.0, 5.0)])
	fixed.append([book_bag, Vector3(-17.1, 0.45, 3.5), rj.randf_range(-25.0, 25.0)])
	fixed.append([book_bag, Vector3(-16.3, 0.45, 3.45), 180.0 + rj.randf_range(-25.0, 25.0)])
	var hall_sports := PropLibrary.id_of("Sports Bag")
	fixed.append([hall_sports, Vector3(-15.0, 0, 3.4), 90.0 + rj.randf_range(-12.0, 12.0)])
	fixed.append([hall_sports, Vector3(-15.65, 0.45, 3.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([hall_sports, Vector3(-18.4, 0, 2.95), rj.randf_range(-30.0, 30.0)])
	fixed.append([6, Vector3(15.3, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([111, Vector3(16.0, 0, 0.95), rj.randf_range(-5.0, 5.0)])
	fixed.append([15, Vector3(-12.0, 0, 0.95), 0])
	for hb: Vector3 in [Vector3(-16.6, 0.45, 3.62), Vector3(-6.4, 0, 1.25), Vector3(8.3, 0, 3.15)]:
		fixed.append([bottle, hb, rj.randf_range(0.0, 360.0)])
	fixed.append([book_bag, Vector3(-21.7, 0, 1.4), rj.randf_range(-35.0, 35.0)])
	fixed.append([book_bag, Vector3(-8.3, 0, 3.0), 180.0 + rj.randf_range(-35.0, 35.0)])
	fixed.append([book_bag, Vector3(7.6, 0, 3.0), 180.0 + rj.randf_range(-35.0, 35.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(11.0, 0, 0.9), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Wet Floor Sign"), Vector3(11.65, 0, 1.25), rj.randf_range(-30.0, 30.0)])
	fixed.append([15, Vector3(18.7, 0, 0.95), 0])

	rj.seed = 51220
	# Toilets (girls west, boys east, same layout): four stalls on the north wall, sinks on
	# the east wall with mirrors, spare paper and bins.
	var toilet := PropLibrary.id_of("Toilet")
	var t_sink := PropLibrary.id_of("Sink")
	var t_paper := PropLibrary.id_of("Toilet Paper")
	for ox: float in [0.0, 24.4]:
		for pxw: float in [-22.4, -21.0, -19.6, -18.2]:
			blocks.append({"r": Vector4(pxw + ox, -3.05, 0.06, 1.5), "h": 1.9, "color": Color(0.55, 0.68, 0.72), "mat": "painted"})
		for tx2: float in [-23.1, -21.7, -20.3, -18.9]:
			fixed.append([toilet, Vector3(tx2 + ox, 0, -3.42), 0])
			fixed.append([t_paper, Vector3(tx2 + ox + 0.48, 0, -3.62), rj.randf_range(-15.0, 15.0)])
		for sz4: float in [-3.3, -2.5, -1.7]:
			fixed.append([t_sink, Vector3(-16.86 + ox, 0, sz4), 270])
		fixed.append([6, Vector3(-17.0 + ox, 0, -0.55), rj.randf_range(-15.0, 15.0)])
		fixed.append([6, Vector3(-23.45 + ox, 0, -0.2), rj.randf_range(-15.0, 15.0)])
		fixed.append([t_paper, Vector3(-23.5 + ox, 0, -1.0), rj.randf_range(-20.0, 20.0)])

	rj.seed = 51221
	# Nurse: a bed on the west wall, desk with a monitor, a fridge for medicine, waiting chairs.
	fixed.append([PropLibrary.id_of("Bed"), Vector3(-12.6, 0, -2.75), 90])
	blocks.append({"r": Vector4(-9.6, -3.45, 1.4, 0.7), "h": 0.76, "color": desk, "mat": "wood"})
	fixed.append([office_chair, Vector3(-9.6 + rj.randf_range(-0.1, 0.1), 0, -2.75), 180.0 + rj.randf_range(-30.0, 30.0)])
	fixed.append([monitor, Vector3(-9.6, 0.76, -3.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([binders, Vector3(-10.1, 0.76, -3.5), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-9.1, 0.76, -3.35), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-11.35, 0.86, -3.35), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([136, Vector3(-11.35, 0, -3.5), 0])
	fixed.append([bottle, Vector3(-11.4, 0.86, -3.65), rj.randf_range(0.0, 360.0)])
	fixed.append([bottle, Vector3(-8.95, 0.76, -3.6), rj.randf_range(0.0, 360.0)])
	fixed.append([bottle, Vector3(-10.2, 0.76, -3.2), rj.randf_range(0.0, 360.0)])
	var n_basket := PropLibrary.id_of("Laundry Basket")
	fixed.append([n_basket, Vector3(-13.05, 0, -1.25), rj.randf_range(-15.0, 15.0)])
	fixed.append([n_basket, Vector3(-13.05, 0.48, -1.25), rj.randf_range(-25.0, 25.0)])
	fixed.append([n_basket, Vector3(-12.45, 0, -1.3), rj.randf_range(-15.0, 15.0)])
	fixed.append([school_chair, Vector3(-12.75, 0, -0.15), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([school_chair, Vector3(-12.15, 0, -0.12), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([school_chair, Vector3(-9.55, 0, -0.15), 180.0 + rj.randf_range(-25.0, 25.0)])
	fixed.append([6, Vector3(-8.6, 0, -0.2), rj.randf_range(-5.0, 5.0)])

	rj.seed = 51222
	# Head teacher: desk facing the door, two visitor chairs, shelves and filing cabinets.
	blocks.append({"r": Vector4(-5.2, -2.45, 1.6, 0.75), "h": 0.76, "color": dark_wood, "mat": "wood"})
	fixed.append([office_chair, Vector3(-5.2, 0, -3.35), rj.randf_range(-10.0, 10.0)])
	fixed.append([monitor, Vector3(-5.6, 0.76, -2.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([PropLibrary.id_of("Desk Fan"), Vector3(-4.65, 0.76, -2.6), rj.randf_range(-30.0, 30.0)])
	fixed.append([binders, Vector3(-4.6, 0.76, -2.25), rj.randf_range(-15.0, 15.0)])
	fixed.append([pencil_cup, Vector3(-5.9, 0.76, -2.25), 0])
	fixed.append([19, Vector3(-5.75, 0, -1.6), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([19, Vector3(-4.65, 0, -1.65), 180.0 + rj.randf_range(-15.0, 15.0)])
	fixed.append([19, Vector3(-6.9, 0, -0.2), rj.randf_range(-20.0, 20.0)])
	for hsz: float in [-3.3, -2.3, -1.3]:
		fixed.append([28, Vector3(-2.775, 0, hsz), 270])
	fixed.append([filing, Vector3(-7.45, 0, -3.5), 0])
	fixed.append([filing, Vector3(-6.9, 0, -3.5), 0])
	fixed.append([filing, Vector3(-6.35, 0, -3.5), 0])
	fixed.append([binders, Vector3(-6.35, 1.3, -3.45), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-7.45, 1.3, -3.5), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(-6.9, 1.3, -3.55), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(-3.2, 0, -0.15), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(-3.2, 0.38, -0.15), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(-3.75, 0, -0.1), rj.randf_range(-12.0, 12.0)])
	fixed.append([15, Vector3(-7.5, 0, -0.75), 0])

	rj.seed = 51223
	# Janitor's closet: stocked shelf, buckets, signs, a vacuum and spare paper.
	blocks.append({"r": Vector4(8.5, -2.2, 0.6, 2.8), "h": 1.2, "color": METAL_SHELF, "mat": "metal"})
	for jd: float in [-3.25, -2.85, -2.45]:
		fixed.append([PropLibrary.id_of("Detergent Jug"), Vector3(8.5, 1.2, jd), 90.0 + rj.randf_range(-20.0, 20.0)])
	for jt: float in [-1.75, -1.2]:
		fixed.append([t_paper, Vector3(8.5, 1.2, jt), rj.randf_range(-10.0, 10.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(10.95, 0, -3.45), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(10.95, 0, -2.85), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(10.4, 0, -3.45), rj.randf_range(-10.0, 10.0)])
	for jw: float in [-2.1, -1.55, -1.0]:
		fixed.append([PropLibrary.id_of("Wet Floor Sign"), Vector3(11.1, 0, jw), 90.0 + rj.randf_range(-5.0, 5.0)])
	fixed.append([PropLibrary.id_of("Vacuum"), Vector3(9.6, 0, -3.5), 0])
	fixed.append([t_paper, Vector3(8.55, 0, -0.35), rj.randf_range(-10.0, 10.0)])
	fixed.append([t_paper, Vector3(8.55, 0.45, -0.35), rj.randf_range(-20.0, 20.0)])

	rj.seed = 51224
	# School office: desk on the north wall, filing cabinets, a printer on a cabinet, archive stack.
	blocks.append({"r": Vector4(16.7, -3.45, 1.6, 0.7), "h": 0.76, "color": desk, "mat": "wood"})
	fixed.append([office_chair, Vector3(16.7 + rj.randf_range(-0.1, 0.1), 0, -2.65), 180.0 + rj.randf_range(-20.0, 20.0)])
	fixed.append([monitor, Vector3(16.4, 0.76, -3.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([pencil_cup, Vector3(17.2, 0.76, -3.35), 0])
	fixed.append([binders, Vector3(17.25, 0.76, -3.65), rj.randf_range(-15.0, 15.0)])
	for fx2: float in [15.15, 15.7, 16.25]:
		fixed.append([filing, Vector3(fx2, 0, -0.1), 180])
	fixed.append([7, Vector3(18.1, 0, -0.05), 180])
	fixed.append([16, Vector3(18.25, 0.9, -0.1), 180])
	fixed.append([binders, Vector3(17.7, 0.9, -0.05), rj.randf_range(-15.0, 15.0)])
	fixed.append([binders, Vector3(15.7, 1.3, -0.1), rj.randf_range(-15.0, 15.0)])
	fixed.append([59, Vector3(18.4, 0, -3.5), rj.randf_range(-8.0, 8.0)])
	fixed.append([59, Vector3(18.4, 0.38, -3.5), rj.randf_range(-20.0, 20.0)])
	fixed.append([59, Vector3(18.4, 0, -2.95), rj.randf_range(-12.0, 12.0)])
	fixed.append([15, Vector3(14.95, 0, -3.5), 0])

	rj.seed = 51225
	# Entrance lobby: bench and trophy cabinet on the north wall, plants and an umbrella stand.
	fixed.append([37, Vector3(21.0, 0, -3.45), 0])
	fixed.append([trophy_case, Vector3(22.95, 0, -3.55), 0])
	fixed.append([15, Vector3(19.6, 0, -3.5), 0])
	fixed.append([PropLibrary.id_of("Umbrella Stand"), Vector3(23.55, 0, -2.65), 90])
	fixed.append([book_bag, Vector3(20.35, 0, -2.9), rj.randf_range(-25.0, 25.0)])
	fixed.append([15, Vector3(23.45, 0, 3.45), 0])
	fixed.append([15, Vector3(22.75, 0, 3.45), 0])
	fixed.append([book_bag, Vector3(20.0, 0.45, 3.5), rj.randf_range(-25.0, 25.0)])
	fixed.append([book_bag, Vector3(20.9, 0.45, 3.45), 180.0 + rj.randf_range(-25.0, 25.0)])

	# --- Cafeteria (map prop rework): a kitchen and pantry behind the serving counter (x -18),
	# then the dining hall: two rows of four long tables with chairs and lunch, two small stool
	# tables, vending pair, bin station and water by the east wall.
	walls.append_array([
		Vector4(-18.0, 5.0, 0.4, 2.0), Vector4(-18.0, 12.175, 0.4, 0.35),
		Vector4(-18.0, 15.25, 0.4, 3.2), Vector4(-18.0, 19.075, 0.4, 1.85),
		Vector4(-22.025, 14.6, 3.95, 0.4), Vector4(-18.575, 14.6, 0.35, 0.4),
	])
	doorways.append_array([
		[Vector2(-18.0, 13.0), 1.3, "z"], [Vector2(-18.0, 17.5), 1.3, "z"], [Vector2(-19.4, 14.6), 1.3, "x"],
	])
	rj.seed = 51231
	blocks.append({"r": Vector4(-18.0, 9.0, 0.8, 6.0), "h": 0.95, "color": Color(0.62, 0.65, 0.66), "mat": "metal"})
	for tbz: float in [7.6, 8.9, 10.2]: # trays placed, not scattered: a random one kept landing on a juice
		fixed.append([46, Vector3(-18.0, 0.95, tbz), 90.0 + rj.randf_range(-10.0, 10.0)])
	for jbz: float in [6.3, 6.85]: # at the counter's south end (MapDressing adds one at 11.5)
		fixed.append([PropLibrary.id_of("Juice Bottles"), Vector3(-18.0, 0.95, jbz), 90.0 + rj.randf_range(-10.0, 10.0)])
	# Kitchen: counter and stoves, an island, fridge and freezer, milk crates by the hatch.
	blocks.append({"r": Vector4(-23.45, 9.0, 0.7, 6.0), "h": 0.95, "color": Color(0.62, 0.65, 0.66), "mat": "metal", "top": [12, 53, 46], "n": 3})
	blocks.append({"r": Vector4(-20.9, 9.0, 1.0, 3.0), "h": 0.95, "color": Color(0.62, 0.65, 0.66), "mat": "metal", "top": [46], "n": 3})
	var stove := PropLibrary.id_of("Stove")
	fixed.append([stove, Vector3(-22.6, 0, 4.56), 0])
	fixed.append([stove, Vector3(-21.75, 0, 4.56), 0])
	fixed.append([stove, Vector3(-20.9, 0, 4.56), 0])
	fixed.append([6, Vector3(-23.4, 0, 12.4), rj.randf_range(-10.0, 10.0)])
	fixed.append([5, Vector3(-23.35, 0, 13.93), 90]) # fridge
	fixed.append([35, Vector3(-22.15, 0, 13.95), 180]) # freezer
	var milk := PropLibrary.id_of("Milk Crates")
	for mkx: float in [-18.6, -19.2, -19.8]:
		fixed.append([milk, Vector3(mkx, 0, 4.5), rj.randf_range(-8.0, 8.0)])
	fixed.append([6, Vector3(-20.6, 0, 13.95), rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(-23.4, 0, 5.3), rj.randf_range(-10.0, 10.0)])
	fixed.append([PropLibrary.id_of("Mop Bucket"), Vector3(-19.4, 0, 5.25), rj.randf_range(-15.0, 15.0)])
	# Pantry: stocked shelves (food belongs here), water packs and cartons.
	blocks.append({"r": Vector4(-23.45, 17.3, 0.7, 4.6), "h": 1.2, "color": METAL_SHELF, "mat": "metal", "top": [32, 33], "n": 5})
	blocks.append({"r": Vector4(-21.4, 19.45, 3.4, 0.7), "h": 1.2, "color": METAL_SHELF, "mat": "metal", "top": [32, 33], "n": 4})
	var water_pack := PropLibrary.id_of("Water Pack")
	fixed.append([water_pack, Vector3(-20.7, 0, 18.05), rj.randf_range(-15.0, 15.0)])
	fixed.append([water_pack, Vector3(-21.2, 0.37, 18.0), rj.randf_range(-20.0, 20.0)])
	fixed.append([47, Vector3(-22.4, 0, 15.5), 7.0])
	fixed.append([47, Vector3(-22.4, 0.6, 15.5), 26.0])
	fixed.append([47, Vector3(-21.6, 0, 15.45), -12.0])

	rj.seed = 51232
	# Dining hall: tables run north-south, chairs on both long sides, a few seats empty or
	# pulled out, lunch on the tables.
	var lunch_items: Array = [46, 46, bottle, lunchbox, 46, bottle, pencil_case, lunchbox]
	var caf_seat := 0
	for tcol: float in [-15.0, -8.0]:
		for tz: float in [6.9, 10.0, 13.1, 16.2]:
			blocks.append({"r": Vector4(tcol, tz, 0.9, 2.4), "h": 0.76, "color": Color(0.72, 0.6, 0.42), "mat": "wood", "table": true})
			for side in 2:
				for k in 3:
					caf_seat += 1
					if caf_seat % 7 == 3:
						continue # an empty place
					var cx3: float = tcol + (-0.78 if side == 0 else 0.78)
					var pulled := rj.randf() < 0.3
					var cpull := rj.randf_range(0.15, 0.4) if pulled else rj.randf_range(0.0, 0.06)
					cx3 += -cpull if side == 0 else cpull
					var cyaw: float = (90.0 if side == 0 else 270.0) + (rj.randf_range(-30.0, 30.0) if pulled else rj.randf_range(-6.0, 6.0))
					fixed.append([school_chair, Vector3(cx3, 0, tz - 0.8 + float(k) * 0.8 + rj.randf_range(-0.05, 0.05)), cyaw])
			var n_items := 2 + (caf_seat % 3)
			for it in n_items:
				var iz: float = tz - 0.85 + float(it) * (1.7 / float(maxi(1, n_items - 1)))
				var ix: float = tcol + (-0.18 if it % 2 == 0 else 0.18)
				fixed.append([lunch_items[(caf_seat + it * 3) % lunch_items.size()], Vector3(ix, 0.76, iz), rj.randf_range(-20.0, 20.0)])
	# Two stool tables by the east wall.
	var stool := PropLibrary.id_of("Stool")
	for stz: float in [9.4, 15.5]: # 2 m+ off pair 2's hunter point (map pass 1.19.0)
		blocks.append({"r": Vector4(-4.4, stz, 1.1, 1.1), "h": 0.76, "color": Color(0.72, 0.6, 0.42), "mat": "wood", "table": true})
		for so: Vector2 in [Vector2(-0.92, 0), Vector2(0.92, 0), Vector2(0, -0.92), Vector2(0, 0.92)]:
			fixed.append([stool, Vector3(-4.4 + so.x + rj.randf_range(-0.04, 0.04), 0, stz + so.y + rj.randf_range(-0.04, 0.04)), rj.randf_range(0.0, 90.0)])
		fixed.append([46, Vector3(-4.55, 0.76, stz + 0.1), rj.randf_range(-25.0, 25.0)])
		fixed.append([bottle, Vector3(-4.15, 0.76, stz - 0.25), 0])
	# East wall: vending pair, water, bin station of three, plants.
	fixed.append([55, Vector3(-1.62, 0, 6.6), 270])
	fixed.append([55, Vector3(-1.62, 0, 7.75), 270])
	fixed.append([8, Vector3(-1.45, 0, 9.3), 270]) # water cooler
	fixed.append([6, Vector3(-1.55, 0, 10.4), rj.randf_range(-6.0, 6.0)])
	fixed.append([111, Vector3(-1.55, 0, 11.05), rj.randf_range(-6.0, 6.0)])
	fixed.append([6, Vector3(-1.55, 0, 11.7), rj.randf_range(-6.0, 6.0)])
	fixed.append([15, Vector3(-1.55, 0, 19.4), 0])
	fixed.append([15, Vector3(-1.55, 0, 4.6), 0])
	fixed.append([15, Vector3(-17.2, 0, 19.4), 0])
	for cbg: Vector3 in [Vector3(-8.0, 0, 11.55), Vector3(-15.0, 0, 14.65), Vector3(-8.0, 0, 8.45)]:
		fixed.append([book_bag, cbg, rj.randf_range(-12.0, 12.0) + (180.0 if cbg.z > 12.0 else 0.0)])

	# --- Gym (map prop rework): the court keeps its height but ends at x 19, where a PE store
	# and a changing room now stand. Bench row with kit bags and water on the north wall, the
	# equipment corner by the store door, loose balls and mats round the open court.
	walls.append_array([
		Vector4(19.0, 5.1, 0.4, 2.2), Vector4(19.0, 10.325, 0.4, 5.05), Vector4(19.0, 17.075, 0.4, 5.85),
		Vector4(21.5, 10.4, 4.6, 0.4),
	])
	doorways.append_array([[Vector2(19.0, 7.0), 1.6, "z"], [Vector2(19.0, 13.5), 1.3, "z"]])
	var g_sports := PropLibrary.id_of("Sports Bag")
	blocks.append({"r": Vector4(9.0, 18.0, 19.6, 1.2), "h": 0.6, "color": Color(0.62, 0.45, 0.28), "mat": "wood", "top": [45, g_sports], "n": 2})
	blocks.append({"r": Vector4(9.0, 19.1, 19.6, 1.0), "h": 1.2, "color": Color(0.55, 0.4, 0.25), "mat": "wood", "top": [45, g_sports, bottle], "n": 3})
	hoops = [
		[Vector3(18.72, 2.75, 10.0), 270.0],
		[Vector3(-0.72, 2.75, 10.0), 90.0],
		[Vector3(10.0, 2.75, 20.55), 0.0], # outdoor hoop on the cafeteria/gym yard wall
	]
	rj.seed = 51233
	for gbx: float in [6.3, 8.3, 10.3]:
		fixed.append([37, Vector3(gbx, 0, 4.55), rj.randf_range(-3.0, 3.0)])
	for gsb: Array in [[5.7, 5.2, 20.0], [7.1, 5.15, -15.0], [9.0, 5.25, 30.0], [10.9, 5.2, -5.0], [11.7, 4.55, 90.0]]:
		fixed.append([g_sports, Vector3(float(gsb[0]), 0, float(gsb[1])), float(gsb[2]) + rj.randf_range(-8.0, 8.0)])
	var g_water := PropLibrary.id_of("Water Pack")
	fixed.append([g_water, Vector3(12.2, 0, 4.45), rj.randf_range(-12.0, 12.0)])
	fixed.append([g_water, Vector3(12.65, 0, 4.45), rj.randf_range(-12.0, 12.0)])
	fixed.append([g_water, Vector3(12.4, 0.37, 4.45), rj.randf_range(-25.0, 25.0)])
	for gbt: Vector2 in [Vector2(6.0, 5.6), Vector2(8.8, 5.65), Vector2(10.2, 5.7)]:
		fixed.append([bottle, Vector3(gbt.x, 0, gbt.y), 0])
	for ghx: float in [13.6, 14.6, 15.6, 16.6]:
		fixed.append([hurdle, Vector3(ghx, 0, 4.7), rj.randf_range(-3.0, 3.0)])
	var ball_cart := PropLibrary.id_of("Ball Cart")
	fixed.append([ball_cart, Vector3(14.1, 0, 5.65), rj.randf_range(-6.0, 6.0)])
	fixed.append([ball_cart, Vector3(15.4, 0, 5.7), rj.randf_range(-6.0, 6.0)])
	for gcn: Vector2 in [Vector2(17.3, 4.55), Vector2(17.9, 4.55), Vector2(17.3, 5.15), Vector2(17.9, 5.15)]:
		fixed.append([3, Vector3(gcn.x, 0, gcn.y), 0.0])
	for gball: Vector2 in [Vector2(2.2, 16.7), Vector2(2.8, 16.95), Vector2(12.6, 16.75), Vector2(17.6, 8.7),
			Vector2(16.9, 9.1), Vector2(9.0, 11.0)]:
		fixed.append([45, Vector3(gball.x, 0, gball.y), 0.0])
	fixed.append([gym_mat, Vector3(-0.45, 0, 12.8), 90])
	fixed.append([gym_mat, Vector3(-0.45, 0, 14.2), 90])
	fixed.append([gym_mat, Vector3(-0.45, 0.55, 14.2), 90.0 + rj.randf_range(-4.0, 4.0)])
	fixed.append([6, Vector3(0.0, 0, 4.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([111, Vector3(0.65, 0, 4.6), rj.randf_range(-6.0, 6.0)])
	fixed.append([6, Vector3(18.35, 0, 16.6), rj.randf_range(-6.0, 6.0)])

	rj.seed = 51234
	# PE store: rolled mats stacked five high-and-wide, ball carts, cones and a ball pile.
	for gm: Vector3 in [Vector3(22.9, 0, 4.55), Vector3(22.9, 0.55, 4.55), Vector3(22.9, 0, 5.12),
			Vector3(22.9, 0.55, 5.12), Vector3(22.9, 1.1, 4.84)]:
		fixed.append([gym_mat, gm, rj.randf_range(-3.0, 3.0)])
	fixed.append([ball_cart, Vector3(20.9, 0, 4.65), rj.randf_range(-4.0, 4.0)])
	fixed.append([ball_cart, Vector3(23.3, 0, 7.2), 90.0 + rj.randf_range(-4.0, 4.0)])
	for scn: Vector2 in [Vector2(20.1, 9.65), Vector2(20.7, 9.65), Vector2(21.3, 9.65), Vector2(20.7, 9.05)]:
		fixed.append([3, Vector3(scn.x, 0, scn.y), 0.0])
	for sbl: Vector2 in [Vector2(22.4, 9.6), Vector2(22.95, 9.7), Vector2(22.65, 9.1)]:
		fixed.append([45, Vector3(sbl.x, 0, sbl.y), 0.0])

	rj.seed = 51235
	# Changing room: locker runs, two benches, kit bags, towel baskets and bottles.
	for clz in 8:
		fixed.append([42, Vector3(23.55, 0, 11.1 + float(clz) * 0.5), 270])
	for clx in 6:
		fixed.append([42, Vector3(20.0 + float(clx) * 0.5, 0, 19.55), 180])
	fixed.append([37, Vector3(21.6, 0, 12.9), 90.0 + rj.randf_range(-3.0, 3.0)])
	fixed.append([37, Vector3(21.6, 0, 16.6), 90.0 + rj.randf_range(-3.0, 3.0)])
	for csb: Vector2 in [Vector2(20.95, 12.4), Vector2(22.3, 16.0), Vector2(20.95, 17.65)]:
		fixed.append([g_sports, Vector3(csb.x, 0, csb.y), rj.randf_range(0.0, 360.0)])
	fixed.append([PropLibrary.id_of("Laundry Basket"), Vector3(19.55, 0, 18.6), rj.randf_range(-15.0, 15.0)])
	fixed.append([PropLibrary.id_of("Laundry Basket"), Vector3(19.55, 0, 17.95), rj.randf_range(-15.0, 15.0)])
	for cbt2: Vector2 in [Vector2(22.2, 13.3), Vector2(20.95, 16.9), Vector2(22.3, 17.4)]:
		fixed.append([bottle, Vector3(cbt2.x, 0, cbt2.y), 0])
	fixed.append([6, Vector3(19.6, 0, 11.0), rj.randf_range(-6.0, 6.0)])

	# --- School yard: benches and picnic tables along the strips, planters against
	# the building, a bike rack by the entrance and two blocky trees in the south lawn.
	trees = [
		[Vector3(-18.0, 0, 24.0), 5.2], [Vector3(18.0, 0, 24.0), 5.2],
		[Vector3(-18.0, 0, -24.0), 5.0], [Vector3(18.0, 0, -24.0), 5.0],
		[Vector3(-26.4, 0, 24.6), 6.4], [Vector3(26.4, 0, 24.6), 6.0],
		[Vector3(-26.5, 0, 12.0), 5.6], [Vector3(-26.5, 0, -2.0), 5.4],
		[Vector3(26.5, 0, -21.0), 5.2], [Vector3(0.0, 0, 26.4), 6.0],
		# trees close enough to the building to fill the classroom window views
		[Vector3(-22.0, 0, -23.6), 5.8], [Vector3(-9.5, 0, -23.4), 5.4],
		[Vector3(5.5, 0, -23.4), 5.6], [Vector3(20.0, 0, -23.2), 5.9],
		[Vector3(-12.8, 0, 25.6), 5.4], [Vector3(4.2, 0, 26.0), 5.5],
		[Vector3(16.2, 0, 25.4), 5.2], [Vector3(-26.5, 0, -17.0), 5.6],
		[Vector3(-26.5, 0, -8.5), 5.4], [Vector3(26.6, 0, -17.0), 5.8],
		# beyond the yard wall: canopies and distant trees show over the boundary
		[Vector3(32.0, 0, 26.0), 8.4], [Vector3(-32.0, 0, 25.0), 7.8],
		[Vector3(34.0, 0, -8.0), 8.8], [Vector3(-33.0, 0, 6.0), 8.0],
		[Vector3(0.0, 0, 38.0), 9.5], [Vector3(-18.0, 0, 39.0), 8.6],
		[Vector3(22.0, 0, -37.0), 9.0], [Vector3(-8.0, 0, -38.0), 8.2],
		[Vector3(31.0, 0, 10.0), 12.0], [Vector3(31.5, 0, -31.0), 11.0],
	]
	fixed.append([37, Vector3(26.2, 0, -7.0), 270])
	fixed.append([37, Vector3(26.2, 0, 7.0), 270])
	fixed.append([39, Vector3(-8.0, 0, 24.5), 0])
	fixed.append([39, Vector3(8.0, 0, 24.5), 0])
	fixed.append([46, Vector3(-8.32, 0.79, 24.5), 0])
	fixed.append([46, Vector3(7.68, 0.79, 24.5), 0])
	fixed.append([PropLibrary.id_of("Planter Box"), Vector3(-18.0, 0, 20.7), 0])
	fixed.append([PropLibrary.id_of("Planter Box"), Vector3(-2.0, 0, 20.7), 0])
	fixed.append([PropLibrary.id_of("Planter Box"), Vector3(14.0, 0, 20.7), 0])
	fixed.append([PropLibrary.id_of("Flower Pot"), Vector3(25.4, 0, -4.8), 0])
	fixed.append([PropLibrary.id_of("Flower Pot"), Vector3(25.4, 0, 4.8), 0])
	fixed.append([6, Vector3(26.4, 0, -11.0), 0])
	fixed.append([bike_rack, Vector3(26.3, 0, 9.4), 90])
	# Yard activity zones (map prop rework, reference 3.6): each is a cluster round its own
	# anchor, with bench + bin groups along the strips between them. Replaces the random scatter.
	rj.seed = 51236
	var y_bench := 37
	var y_pot := PropLibrary.id_of("Flower Pot")
	var y_planter := PropLibrary.id_of("Planter Box")
	var y_bike := PropLibrary.id_of("Bicycle")
	var y_sports := PropLibrary.id_of("Sports Bag")
	# North-west picnic spot: two tables, cooler, bin pair.
	for ypt: Vector2 in [Vector2(-24.9, -26.5), Vector2(-25.3, -21.3)]: # apart: pair 0's hunter point was between
		fixed.append([39, Vector3(ypt.x, 0, ypt.y), 0])
		fixed.append([46, Vector3(ypt.x - 0.4, 0.79, ypt.y + rj.randf_range(-0.2, 0.2)), rj.randf_range(-20.0, 20.0)])
		fixed.append([bottle, Vector3(ypt.x + 0.35, 0.79, ypt.y + 0.15), 0])
		fixed.append([lunchbox, Vector3(ypt.x + 0.1, 0.79, ypt.y - 0.25), rj.randf_range(-30.0, 30.0)])
	fixed.append([PropLibrary.id_of("Cooler"), Vector3(-26.85, 0, -27.2), 90.0 + rj.randf_range(-10.0, 10.0)])
	fixed.append([6, Vector3(-26.95, 0, -20.75), 0])
	fixed.append([111, Vector3(-26.95, 0, -21.6), 0])
	fixed.append([111, Vector3(-26.95, 0, -20.3), 0]) # its own pair, so no automatic twin lands on pair 0's point
	# North strip: bench + bin groups alternating sides, bike parking in the middle.
	fixed.append([y_bench, Vector3(-14.5, 0, -26.95), 0])
	fixed.append([6, Vector3(-13.25, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([book_bag, Vector3(-15.75, 0, -27.0), rj.randf_range(-30.0, 30.0)])
	fixed.append([y_bench, Vector3(-6.0, 0, -20.85), 180])
	fixed.append([111, Vector3(-4.75, 0, -20.8), rj.randf_range(-8.0, 8.0)])
	for ybr: float in [-1.6, 0.2, 2.0]:
		fixed.append([bike_rack, Vector3(ybr, 0, -27.1), 0])
	for ybk: Array in [[-2.1, 0.0], [-1.15, 4.0], [0.6, -5.0], [2.45, 3.0]]:
		fixed.append([y_bike, Vector3(float(ybk[0]), 0, -25.85), 90.0 + float(ybk[1])])
	fixed.append([y_bench, Vector3(9.5, 0, -26.95), 0])
	fixed.append([6, Vector3(10.75, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_bench, Vector3(13.5, 0, -20.85), 180])
	fixed.append([111, Vector3(14.75, 0, -20.8), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_sports, Vector3(12.25, 0, -21.0), rj.randf_range(0.0, 360.0)])
	# North-east bin store behind the staff suite: dumpster, recycling row, flattened cartons.
	fixed.append([PropLibrary.id_of("Dumpster"), Vector3(23.4, 0, -26.8), 0])
	for yrb: float in [25.15, 25.8, 26.45]:
		fixed.append([111, Vector3(yrb, 0, -26.95), rj.randf_range(-6.0, 6.0)])
	fixed.append([6, Vector3(21.15, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([6, Vector3(21.8, 0, -27.0), rj.randf_range(-8.0, 8.0)])
	fixed.append([47, Vector3(22.55, 0, -25.6), 12.0])
	fixed.append([47, Vector3(23.35, 0, -25.65), -9.0])
	fixed.append([47, Vector3(22.57, 0.6, -25.6), 27.0])
	# West strip: the kitchen's bins and empty milk crates by its wall.
	fixed.append([PropLibrary.id_of("Dumpster"), Vector3(-26.75, 0, 4.9), 90])
	fixed.append([111, Vector3(-26.95, 0, 6.55), rj.randf_range(-6.0, 6.0)])
	fixed.append([111, Vector3(-26.95, 0, 7.2), rj.randf_range(-6.0, 6.0)])
	var y_milk := PropLibrary.id_of("Milk Crates")
	fixed.append([y_milk, Vector3(-26.95, 0, 3.3), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_milk, Vector3(-26.95, 0, 2.7), rj.randf_range(-8.0, 8.0)])
	fixed.append([y_milk, Vector3(-26.35, 0, 3.0), rj.randf_range(-15.0, 15.0)])
	# East strip: more bike parking by the entrance, a second bin.
	fixed.append([bike_rack, Vector3(26.3, 0, 13.3), 90])
	fixed.append([y_bike, Vector3(25.05, 0, 12.85), rj.randf_range(-4.0, 4.0)])
	fixed.append([y_bike, Vector3(25.05, 0, 13.75), rj.randf_range(-4.0, 4.0)])
	fixed.append([111, Vector3(26.4, 0, -11.65), 0])
	# South-west school garden round the bed: planters, pots, wheelbarrow and sacks.
	fixed.append([y_planter, Vector3(-23.3, 0, 20.72), 0])
	fixed.append([y_planter, Vector3(-21.7, 0, 20.72), 0])
	for ypp: Vector2 in [Vector2(-23.0, 24.2), Vector2(-22.45, 24.75), Vector2(-22.05, 25.35), Vector2(-21.9, 27.1), Vector2(-26.9, 23.3)]:
		fixed.append([y_pot, Vector3(ypp.x, 0, ypp.y), 0])
	fixed.append([PropLibrary.id_of("Wheelbarrow"), Vector3(-21.0, 0, 25.4), 30.0 + rj.randf_range(-8.0, 8.0)])
	var y_sack := PropLibrary.id_of("Sack Pile")
	fixed.append([y_sack, Vector3(-21.6, 0, 23.1), rj.randf_range(-15.0, 15.0)])
	fixed.append([y_sack, Vector3(-20.85, 0, 23.15), rj.randf_range(-15.0, 15.0)])
	fixed.append([y_sack, Vector3(-21.25, 0, 22.45), 90.0 + rj.randf_range(-15.0, 15.0)])
	# South play area off the cafeteria door: bench row with bags, loose balls, a cone slalom.
	fixed.append([y_bench, Vector3(-16.0, 0, 26.95), 180])
	fixed.append([y_bench, Vector3(-9.8, 0, 26.95), 180])
	fixed.append([book_bag, Vector3(-14.85, 0, 26.95), rj.randf_range(-20.0, 20.0)])
	fixed.append([book_bag, Vector3(-10.95, 0, 26.95), rj.randf_range(-20.0, 20.0)])
	fixed.append([book_bag, Vector3(-16.0, 0, 26.2), rj.randf_range(-30.0, 30.0)])
	fixed.append([y_sports, Vector3(-17.25, 0, 26.85), rj.randf_range(0.0, 360.0)])
	for yball: Vector2 in [Vector2(-15.5, 22.4), Vector2(-11.2, 23.9), Vector2(-15.0, 24.6)]:
		fixed.append([45, Vector3(yball.x, 0, yball.y), 0.0])
	for ycz in 4:
		fixed.append([3, Vector3(-10.0, 0, 21.6 + float(ycz) * 1.0), 0.0])
	# South picnic spots: three tables west of the middle, two by the four-square court.
	for ypt2: Vector2 in [Vector2(-4.6, 24.5), Vector2(5.2, 23.0)]:
		fixed.append([39, Vector3(ypt2.x, 0, ypt2.y), 0])
	for ytop: Vector3 in [Vector3(-4.95, 0.79, 24.3), Vector3(-4.2, 0.79, 24.7), Vector3(4.85, 0.79, 23.2),
			Vector3(5.55, 0.79, 22.8), Vector3(-7.7, 0.79, 24.75), Vector3(8.35, 0.79, 24.3)]:
		fixed.append([[46, bottle, lunchbox][int(absf(ytop.x * 10.0)) % 3], ytop, rj.randf_range(-25.0, 25.0)])
	fixed.append([6, Vector3(-3.15, 0, 20.75), 0])
	fixed.append([111, Vector3(-3.8, 0, 20.75), 0])
	fixed.append([PropLibrary.id_of("Cooler"), Vector3(6.9, 0, 26.6), rj.randf_range(-15.0, 15.0)])
	# Games corner by the hoop: ball cart, loose balls, bench with kit bags.
	fixed.append([PropLibrary.id_of("Ball Cart"), Vector3(15.65, 0, 20.85), rj.randf_range(-6.0, 6.0)])
	for yball2: Vector2 in [Vector2(11.9, 23.4), Vector2(9.4, 21.3), Vector2(13.0, 22.0), Vector2(10.6, 24.2)]:
		fixed.append([45, Vector3(yball2.x, 0, yball2.y), 0.0])
	fixed.append([y_bench, Vector3(14.8, 0, 26.95), 180])
	fixed.append([y_sports, Vector3(13.4, 0, 26.9), rj.randf_range(-20.0, 20.0)])
	fixed.append([g_water, Vector3(16.0, 0, 26.9), rj.randf_range(-15.0, 15.0)])
	fixed.append([6, Vector3(11.6, 0, 26.95), 0])
	# South-east: bench and pots by the corner hedge.
	fixed.append([y_bench, Vector3(21.35, 0, 26.55), 180])
	fixed.append([6, Vector3(19.35, 0, 26.6), 0])
	for ypp2: Vector2 in [Vector2(19.0, 20.8), Vector2(19.6, 20.75), Vector2(22.6, 20.8)]:
		fixed.append([y_pot, Vector3(ypp2.x, 0, ypp2.y), 0])

	# --- School yard architecture: entrance canopy, hedges, garden bed, boundary pilasters
	# and murals, plus a paved connection from the entrance to the south yard.
	blocks.append({"r": Vector4(27.55, -1.75, 0.22, 0.22), "h": 3.45, "color": steel, "mat": "painted_metal"})
	blocks.append({"r": Vector4(27.55, 1.75, 0.22, 0.22), "h": 3.45, "color": steel, "mat": "painted_metal"})
	platforms.append({"r": Vector4(26.0, 0.0, 3.6, 4.4), "y": 3.55, "t": 0.2,
		"color": Color(0.16, 0.26, 0.4), "mat": "painted_metal"})
	panels.append([Vector3(26.0, 3.44, 2.24), Vector3(3.8, 0.24, 0.18), Color(0.12, 0.19, 0.3), "painted_metal"])
	panels.append([Vector3(26.0, 3.44, -2.24), Vector3(3.8, 0.24, 0.18), Color(0.12, 0.19, 0.3), "painted_metal"])
	panels.append([Vector3(27.84, 3.44, 0.0), Vector3(0.18, 0.24, 4.6), Color(0.12, 0.19, 0.3), "painted_metal"])
	for door_z: float in [-2.75, 2.75]:
		panels.append([Vector3(24.34, 1.45, door_z), Vector3(0.07, 2.7, 1.6),
			Color(0.16, 0.24, 0.32), "painted_metal"])
		panels.append([Vector3(24.39, 1.75, door_z), Vector3(0.02, 1.4, 1.05),
			Color(0.62, 0.78, 0.92, 0.55), "glass"])
		panels.append([Vector3(24.4, 1.15, door_z + (0.5 if door_z > 0 else -0.5)),
			Vector3(0.03, 0.05, 0.22), Color(0.72, 0.7, 0.62), "metal"])
	blocks.append({"r": Vector4(-24.75, 27.25, 5.0, 0.6), "h": 0.85,
		"color": Color(0.28, 0.48, 0.27), "mat": "grass"})
	blocks.append({"r": Vector4(24.5, 27.25, 5.0, 0.6), "h": 0.85,
		"color": Color(0.3, 0.5, 0.28), "mat": "grass"})
	blocks.append({"r": Vector4(-27.25, 17.0, 0.6, 8.0), "h": 0.8,
		"color": Color(0.27, 0.46, 0.26), "mat": "grass"})
	blocks.append({"r": Vector4(27.25, 17.0, 0.6, 8.0), "h": 0.8,
		"color": Color(0.29, 0.49, 0.27), "mat": "grass"})
	blocks.append({"r": Vector4(-25.2, 25.2, 3.4, 1.3), "h": 0.45,
		"color": Color(0.36, 0.27, 0.18), "mat": "dirt"})
	for flower: Array in [[-26.4, 25.0, Color(0.85, 0.35, 0.3)], [-25.7, 25.3, Color(0.95, 0.8, 0.25)],
			[-25.0, 24.9, Color(0.85, 0.45, 0.75)], [-24.3, 25.3, Color(0.95, 0.6, 0.2)],
			[-23.8, 25.0, Color(0.9, 0.9, 0.85)]]:
		panels.append([Vector3(float(flower[0]), 0.52, float(flower[1])),
			Vector3(0.24, 0.16, 0.24), flower[2]])
	panels.append([Vector3(-25.2, 0.5, 25.2), Vector3(3.3, 0.12, 1.2), Color(0.32, 0.4, 0.24), "dirt"])
	# The yard boundary is a low brick wall with green railings ("boundary_style"), so the
	# street and houses outside show through; nothing is mounted on it any more.
	# Yard lamps (real helpers for night) and a gravel path from the entrance to the south yard.
	for lamp_pos: Vector3 in [Vector3(27.25, 0, -8.0), Vector3(27.25, 0, 8.0),
			Vector3(-27.25, 0, -8.0), Vector3(-27.25, 0, 8.0),
			Vector3(-20.0, 0, 26.9), Vector3(20.0, 0, 26.9),
			Vector3(-12.8, 0, 26.9), Vector3(-2.0, 0, 26.9), Vector3(12.8, 0, 26.9),
			Vector3(-20.0, 0, -26.9), Vector3(20.0, 0, -26.9)]:
		dressing.append([id_park_lamp, lamp_pos, 0])


	# --- Painted walls, whiteboards, noticeboards and room colour accents ---------
	panels.append([Vector3(-20.0, 2.2, -4.24), Vector3(2.6, 1.2, 0.02), Color(0.84, 0.78, 0.58)])
	for alpha: Array in [[-20.8, 2.4, Color(0.8, 0.25, 0.2)], [-20.0, 2.1, Color(0.2, 0.45, 0.75)], [-19.2, 2.35, Color(0.25, 0.6, 0.3)]]:
		panels.append([Vector3(float(alpha[0]), float(alpha[1]), -4.27), Vector3(0.3, 0.3, 0.02), alpha[2]])
	# Classrooms B and A (mirrored): feature wall under the windows, whiteboard on the
	# shared divider (the pupils face it), framed pupil art on the north wall.
	for m: float in [1.0, -1.0]:
		var feature := Color(0.38, 0.55, 0.58) if m > 0.0 else Color(0.55, 0.62, 0.48)
		panels.append([_mxv(m, Vector3(-0.1, 1.85, -19.76)), Vector3(7.8, 1.8, 0.02), feature])
		panels.append([_mxv(m, Vector3(-7.78, 2.1, -15.5)), Vector3(0.04, 1.65, 4.4), Color(0.22, 0.25, 0.27)])
		panels.append([_mxv(m, Vector3(-7.75, 2.1, -15.5)), Vector3(0.02, 1.48, 4.2), chalk])
		for stroke2: Array in [[-16.6, 2.3, 1.6, Color(0.8, 0.4, 0.2)], [-14.2, 2.15, 1.4, Color(0.2, 0.5, 0.75)], [-15.4, 1.8, 1.0, Color(0.55, 0.3, 0.65)]]:
			panels.append([_mxv(m, Vector3(-7.73, float(stroke2[1]), float(stroke2[0]) - (0.6 if m < 0.0 else 0.0))), Vector3(0.008, 0.035, float(stroke2[2])), stroke2[3]])
		panels.append([_mxv(m, Vector3(-7.73, 1.05, -15.5)), Vector3(0.03, 0.16, 4.2), Color(0.32, 0.36, 0.34)])
		for art_b: Array in [[-2.6, Color(0.75, 0.42, 0.3)], [-0.0, Color(0.3, 0.52, 0.72)], [2.6, Color(0.52, 0.7, 0.4)]]:
			panels.append([_mxv(m, Vector3(float(art_b[0]), 1.95, -19.74)), Vector3(1.0, 0.8, 0.03), frame, "wood"])
			panels.append([_mxv(m, Vector3(float(art_b[0]), 1.95, -19.72)), Vector3(0.84, 0.64, 0.02), art_b[1]])
	# Classroom A: alphabet cards above its board.
	for ai2 in 7:
		panels.append([Vector3(-8.23, 3.42, -17.3 + float(ai2) * 0.6), Vector3(0.03, 0.44, 0.5),
			[Color(0.9, 0.55, 0.45), Color(0.95, 0.78, 0.38), Color(0.55, 0.78, 0.5), Color(0.45, 0.68, 0.85),
			Color(0.72, 0.52, 0.82), Color(0.95, 0.62, 0.4), Color(0.4, 0.75, 0.72)][ai2]])
	for art2: Array in [[-12.4, Color(0.25, 0.5, 0.7)], [-14.2, Color(0.4, 0.62, 0.42)]]:
		panels.append([Vector3(7.76, 2.25, float(art2[0])), Vector3(0.03, 0.95, 1.1), Color(0.23, 0.18, 0.14)])
		panels.append([Vector3(7.73, 2.25, float(art2[0])), Vector3(0.02, 0.78, 0.92), art2[1]])
	panels.append([Vector3(-5.5, 2.2, -4.24), Vector3(2.8, 1.1, 0.02), Color(0.82, 0.74, 0.56)])
	for poster2: Array in [[-6.4, 2.3, Color(0.85, 0.45, 0.2)], [-5.5, 2.05, Color(0.25, 0.55, 0.75)], [-4.6, 2.3, Color(0.55, 0.3, 0.65)]]:
		panels.append([Vector3(float(poster2[0]), float(poster2[1]), -4.27), Vector3(0.5, 0.4, 0.02), poster2[2]])
	# Staff room: warm backsplash, upper cabinets, noticeboard and a wall clock.
	panels.append([Vector3(15.9, 1.45, -19.62), Vector3(4.6, 0.8, 0.02), Color(0.4, 0.56, 0.55), "tile"])
	for cz3: float in [14.3, 16.0, 17.35]:
		panels.append([Vector3(cz3, 2.35, -19.53), Vector3(1.7, 0.75, 0.4), cream, "painted"])
		panels.append([Vector3(cz3, 2.0, -19.32), Vector3(0.18, 0.05, 0.03), Color(0.2, 0.22, 0.24)])
	panels.append([Vector3(16.5, 2.2, -4.24), Vector3(3.4, 1.2, 0.02), Color(0.45, 0.32, 0.2), "wood"])
	for paper2: Array in [[15.6, 2.4, Color(0.95, 0.95, 0.88)], [16.7, 2.1, Color(0.92, 0.85, 0.55)], [17.7, 2.35, Color(0.8, 0.9, 0.95)]]:
		panels.append([Vector3(float(paper2[0]), float(paper2[1]), -4.27), Vector3(0.55, 0.4, 0.02), paper2[2]])
	# Hallway: noticeboards above the locker banks, an entrance mural and framed art.
	for board: Array in [[-22.25, 0.64, 1.0, 2.8], [-8.25, 0.64, 1.0, 3.6], [-21.05, 3.76, -1.0, 4.2],
			[-9.05, 3.76, -1.0, 3.4], [8.05, 3.76, -1.0, 3.2], [16.6, -3.76, 1.0, 2.6]]:
		var bw: float = float(board[3])
		var bdir: float = float(board[2])
		panels.append([Vector3(float(board[0]), 2.55, float(board[1])), Vector3(bw, 0.9, 0.03), Color(0.42, 0.3, 0.18)])
		panels.append([Vector3(float(board[0]), 2.55, float(board[1]) + 0.02 * bdir), Vector3(bw - 0.3, 0.72, 0.02), Color(0.78, 0.68, 0.5)])
		for paper_i in 2:
			panels.append([Vector3(float(board[0]) + (paper_i * 2 - 1) * bw * 0.22, 2.55, float(board[1]) + 0.04 * bdir),
				Vector3(0.68, 0.34, 0.01), Color(0.93, 0.9, 0.8) if paper_i == 0 else Color(0.86, 0.78, 0.55)])
	panels.append([Vector3(-23.75, 2.25, 2.2), Vector3(0.03, 2.3, 3.0), Color(0.22, 0.38, 0.58)])
	panels.append([Vector3(-23.72, 2.75, 2.2), Vector3(0.03, 0.75, 2.4), Color(0.94, 0.76, 0.25)])
	panels.append([Vector3(-23.69, 2.75, 2.2), Vector3(0.02, 0.56, 2.0), Color(0.16, 0.3, 0.5)])
	for art3: Array in [[20.6, Color(0.65, 0.38, 0.22)], [-18.0, Color(0.28, 0.5, 0.62)]]:
		var art3_z: float = -3.76 if float(art3[0]) > 0.0 else 0.64
		panels.append([Vector3(float(art3[0]), 2.55, art3_z), Vector3(1.6, 0.85, 0.04), Color(0.23, 0.18, 0.14)])
		panels.append([Vector3(float(art3[0]), 2.55, art3_z + 0.03), Vector3(1.4, 0.67, 0.02), art3[1]])
	# Cafeteria: tiled backsplash and menu boards behind the counter, a bright south wall.
	panels.append([Vector3(-23.78, 1.6, 9.0), Vector3(0.02, 1.4, 8.4), Color(0.65, 0.72, 0.7)])
	# menu boards hang over the serving counter, readable from the dining hall
	for mz: float in [7.0, 9.0, 11.0]:
		panels.append([Vector3(-18.0, 2.75, mz), Vector3(0.05, 0.8, 1.5), Color(0.16, 0.22, 0.26)])
		panels.append([Vector3(-17.97, 2.75, mz), Vector3(0.02, 0.64, 1.34), Color(0.2, 0.3, 0.26)])
		for line_i in 2:
			panels.append([Vector3(-17.955, 2.86 - line_i * 0.22, mz), Vector3(0.01, 0.035, 0.9), Color(0.9, 0.86, 0.7)])
		for rod: float in [-0.55, 0.55]:
			panels.append([Vector3(-18.0, 3.6, mz + rod), Vector3(0.02, 0.9, 0.02), Color(0.4, 0.42, 0.44), "metal"])
	# Cafeteria south wall: framed lunch posters sit below the high windows, never over them.
	for art4: Array in [[-22.0, Color(0.2, 0.45, 0.7)], [-9.8, Color(0.85, 0.4, 0.2)], [-2.6, Color(0.3, 0.6, 0.3)]]:
		panels.append([Vector3(float(art4[0]), 2.2, 19.73), Vector3(1.6, 0.9, 0.04), frame, "wood"])
		panels.append([Vector3(float(art4[0]), 2.2, 19.7), Vector3(1.4, 0.72, 0.02), art4[1]])
	# Gym: safety padding strips, a red/blue wall band and a scoreboard backing.
	panels.append([Vector3(18.78, 0.75, 10.3), Vector3(0.02, 1.3, 4.4), Color(0.28, 0.42, 0.66)])
	panels.append([Vector3(-0.78, 0.75, 10.0), Vector3(0.02, 1.3, 12.0), Color(0.62, 0.3, 0.28)])
	panels.append([Vector3(18.78, 2.9, 10.0), Vector3(0.02, 0.28, 11.0), Color(0.92, 0.83, 0.55)])
	panels.append([Vector3(-0.78, 2.9, 10.0), Vector3(0.02, 0.28, 15.0), Color(0.92, 0.83, 0.55)])
	for banner: Array in [[0.35, Color(0.8, 0.3, 0.25)], [16.0, Color(0.25, 0.45, 0.7)]]:
		panels.append([Vector3(float(banner[0]), 3.55, 4.24), Vector3(2.2, 0.7, 0.04), banner[1]])
	panels.append([Vector3(9.0, 3.15, 4.22), Vector3(5.0, 1.2, 0.02), Color(0.12, 0.14, 0.16)])
	# Yard: a blue entrance canopy band and school sign backing on the east wall.
	panels.append([Vector3(24.21, 3.35, 0.0), Vector3(0.01, 0.16, 5.4), Color(0.18, 0.3, 0.5)])
	panels.append([Vector3(24.21, 2.95, 0.0), Vector3(0.01, 1.3, 4.6), Color(0.12, 0.18, 0.26)])
	panels.append([Vector3(24.21, 2.95, 0.0), Vector3(0.012, 1.1, 4.2), Color(0.2, 0.34, 0.56)])
	# --- Furniture fronts so big solid blocks read as real desks, counters and shelves ---
	var book_cols: Array[Color] = [Color(0.7, 0.25, 0.22), Color(0.22, 0.42, 0.68), Color(0.86, 0.7, 0.24),
		Color(0.24, 0.56, 0.3), Color(0.55, 0.3, 0.62), Color(0.85, 0.55, 0.25)]
	# Classrooms B and A (mirrored): cubby front on the back wall, teacher desk front.
	for m: float in [1.0, -1.0]:
		panels.append([_mxv(m, Vector3(3.39, 0.5, -12.0)), Vector3(0.02, 0.98, 1.5), Color(0.34, 0.23, 0.14)])
		for sy3: float in [0.34, 0.68]:
			panels.append([_mxv(m, Vector3(3.38, sy3, -12.0)), Vector3(0.03, 0.04, 1.5), Color(0.46, 0.32, 0.19)])
		for dz3: float in [-0.25, 0.25]:
			panels.append([_mxv(m, Vector3(3.38, 0.5, -12.0 + dz3)), Vector3(0.03, 1.0, 0.045), Color(0.46, 0.32, 0.19)])
		for bin_j in 3:
			panels.append([_mxv(m, Vector3(3.37, 0.18, -12.5 + float(bin_j) * 0.5)), Vector3(0.05, 0.24, 0.36),
				book_cols[bin_j % book_cols.size()]])
			panels.append([_mxv(m, Vector3(3.37, 0.52, -12.5 + float(bin_j) * 0.5)), Vector3(0.05, 0.26, 0.34),
				book_cols[(bin_j + 2) % book_cols.size()], "fabric"])
		var tdz := -18.3 if m < 0.0 else -12.8 # B's teacher desk moved south (map pass 1.19.0)
		panels.append([_mxv(m, Vector3(-5.84, 0.42, tdz)), Vector3(0.03, 0.52, 1.46), Color(0.57, 0.43, 0.28)])
		panels.append([_mxv(m, Vector3(-5.84, 0.1, tdz)), Vector3(0.03, 0.14, 1.46), Color(0.3, 0.21, 0.13)])
		for oz2: float in [-0.4, 0.4]:
			panels.append([_mxv(m, Vector3(-5.82, 0.48, tdz + oz2)), Vector3(0.02, 0.035, 0.4), Color(0.28, 0.3, 0.32)])
	# Science prep bench edge and a periodic-table style chart above it.
	panels.append([Vector3(7.08, 0.9, -13.9), Vector3(0.03, 0.05, 2.8), Color(0.55, 0.57, 0.6), "metal"])
	panels.append([Vector3(4.22, 2.05, -13.4), Vector3(0.02, 1.0, 1.7), Color(0.95, 0.95, 0.92)])
	var chart_cols: Array[Color] = [Color(0.85, 0.45, 0.4), Color(0.95, 0.75, 0.35), Color(0.5, 0.75, 0.5), Color(0.45, 0.6, 0.85)]
	for ci2 in 18:
		for ri2 in 5:
			if (ri2 == 0 and ci2 > 0 and ci2 < 17) or (ri2 in [1, 2] and ci2 > 1 and ci2 < 12):
				continue # the gap in the top rows of a periodic table
			panels.append([Vector3(4.232, 2.35 - float(ri2) * 0.15, -12.652 - float(ci2) * 0.088), Vector3(0.026, 0.1, 0.062),
				chart_cols[0 if ci2 < 2 else (1 if ci2 < 12 else (2 if ci2 < 17 else 3))]])
	# Library: reading lamp glow strip and a notice board by the corridor door.
	panels.append([Vector3(0.62, 2.1, -9.4), Vector3(0.02, 0.9, 1.4), Color(0.45, 0.32, 0.2), "wood"])
	for note: Array in [[-9.75, 2.25, Color(0.95, 0.95, 0.88)], [-9.15, 2.0, Color(0.92, 0.85, 0.55)]]:
		panels.append([Vector3(0.64, float(note[1]), float(note[0])), Vector3(0.02, 0.3, 0.24), note[2]])
	# Music room: a staff-lines board above the piano.
	panels.append([Vector3(-7.77, 2.3, -9.6), Vector3(0.03, 0.9, 1.8), Color(0.93, 0.94, 0.9)])
	for line_i in 5:
		panels.append([Vector3(-7.75, 2.06 + float(line_i) * 0.12, -9.6), Vector3(0.01, 0.015, 1.6), Color(0.15, 0.15, 0.17)])

	# --- Lived-in detail: real clocks, classroom displays, coat hooks, projectors, kitchen
	# clutter, a serving sneeze guard and gym padding. All of it is non-colliding dressing.
	_wall_clock(panels, Vector3(-8.23, 2.8, -12.4), "nx")
	_wall_clock(panels, Vector3(-7.77, 2.8, -12.5), "px")
	_wall_clock(panels, Vector3(23.77, 2.8, -9.0), "nx")
	_wall_clock(panels, Vector3(17.5, 2.75, 3.77), "nz")
	_wall_clock(panels, Vector3(-1.23, 2.7, 6.2), "nx")
	_wall_clock(panels, Vector3(23.77, 3.3, 17.4), "nx")
	# Lost property (old classroom A east wall): a world map.
	panels.append([Vector3(-8.25, 2.2, -7.4), Vector3(0.03, 1.35, 2.3), frame, "wood"])
	panels.append([Vector3(-8.28, 2.2, -7.4), Vector3(0.02, 1.15, 2.1), Color(0.36, 0.58, 0.74)])
	for land: Array in [[-7.4, 2.35, 0.55, 0.42], [-7.8, 2.02, 0.35, 0.3], [-6.95, 2.62, 0.42, 0.26]]:
		panels.append([Vector3(-8.3, float(land[1]), float(land[0])),
			Vector3(0.01, float(land[3]), float(land[2])), Color(0.38, 0.65, 0.35)])
	for art_a: Array in [[-5.6, Color(0.55, 0.7, 0.4), 0.9, 0.7], [-7.6, Color(0.75, 0.45, 0.65), 0.9, 0.7]]:
		panels.append([Vector3(-23.77, 2.15, float(art_a[0])), Vector3(0.03, float(art_a[3]), float(art_a[2])),
			frame, "wood"])
		panels.append([Vector3(-23.75, 2.15, float(art_a[0])), Vector3(0.02, float(art_a[3]) - 0.16,
			float(art_a[2]) - 0.18), art_a[1]])
	# Projector and cable tray in each classroom, pointing at the board on the divider.
	for m: float in [1.0, -1.0]:
		panels.append([_mxv(m, Vector3(-3.6, 3.86, -15.5)), Vector3(0.08, 0.18, 0.08), Color(0.28, 0.3, 0.32), "metal"])
		panels.append([_mxv(m, Vector3(-3.6, 3.72, -15.5)), Vector3(0.42, 0.2, 0.62), Color(0.8, 0.79, 0.74), "painted"])
		panels.append([_mxv(m, Vector3(-3.84, 3.72, -15.5)), Vector3(0.06, 0.13, 0.13), Color(0.16, 0.2, 0.24), "glass"])
		panels.append([_mxv(m, Vector3(-1.3, 3.94, -15.5)), Vector3(4.4, 0.035, 0.06), Color(0.5, 0.5, 0.48), "metal"])
	# Art store sink in the counter, mirror and paper towels above it.
	panels.append([Vector3(7.45, 0.91, -18.95), Vector3(0.44, 0.02, 0.5), Color(0.32, 0.36, 0.38), "metal"])
	panels.append([Vector3(7.75, 1.02, -18.95), Vector3(0.05, 0.24, 0.05), Color(0.62, 0.64, 0.66), "metal"])
	panels.append([Vector3(7.66, 1.12, -18.95), Vector3(0.18, 0.05, 0.05), Color(0.62, 0.64, 0.66), "metal"])
	panels.append([Vector3(7.77, 1.75, -18.95), Vector3(0.03, 0.7, 0.85), frame, "wood"])
	panels.append([Vector3(7.75, 1.75, -18.95), Vector3(0.02, 0.6, 0.75), Color(0.62, 0.76, 0.86), "mirror", Vector3(-1, 0, 0)])
	panels.append([Vector3(7.73, 1.3, -18.3), Vector3(0.1, 0.25, 0.2), Color(0.8, 0.8, 0.78), "painted"])
	panels.append([Vector3(7.74, 2.9, -6.0), Vector3(0.06, 0.26, 1.7), Color(0.93, 0.93, 0.9), "painted"])
	panels.append([Vector3(7.7, 2.9, -6.0), Vector3(0.03, 0.1, 1.1), Color(0.55, 0.55, 0.52), "metal"])
	# Staff room: utensil rail, mugs, fruit, staff photos and coats by the door.
	panels.append([Vector3(15.9, 1.78, -19.56), Vector3(3.6, 0.04, 0.04), Color(0.36, 0.38, 0.4), "metal"])
	for utensil_x: float in [14.5, 15.2, 15.9, 16.6, 17.3]:
		panels.append([Vector3(utensil_x, 1.66, -19.56), Vector3(0.05, 0.22, 0.04),
			Color(0.6, 0.62, 0.6), "metal"])
	for mug_i in 4:
		panels.append([Vector3(16.6 + float(mug_i) * 0.4, 1.01, -19.2), Vector3(0.13, 0.13, 0.13),
			[Color(0.8, 0.35, 0.3), Color(0.3, 0.55, 0.75), Color(0.9, 0.82, 0.55), Color(0.4, 0.65, 0.45)][mug_i], "painted"])
	panels.append([Vector3(13.3, 0.8, -14.75), Vector3(0.28, 0.07, 0.28), Color(0.35, 0.25, 0.18), "wood"])
	for fruit_i in 3:
		panels.append([Vector3(13.22 + float(fruit_i) * 0.08, 0.86, -14.77 + float(fruit_i % 2) * 0.08),
			Vector3(0.1, 0.1, 0.1), [Color(0.85, 0.55, 0.2), Color(0.75, 0.25, 0.2), Color(0.5, 0.7, 0.3)][fruit_i], "painted"])
	for photo_i in 3:
		panels.append([Vector3(23.77, 2.25, -15.4 - float(photo_i) * 1.7), Vector3(0.03, 0.75, 1.05),
			frame, "wood"])
		panels.append([Vector3(23.75, 2.25, -15.4 - float(photo_i) * 1.7), Vector3(0.02, 0.6, 0.9),
			[Color(0.55, 0.65, 0.75), Color(0.7, 0.55, 0.4), Color(0.5, 0.65, 0.5)][photo_i]])
	panels.append([Vector3(10.4, 1.7, -4.24), Vector3(1.8, 0.05, 0.06), Color(0.4, 0.42, 0.44), "metal"])
	for coat2 in 2:
		panels.append([Vector3(9.95 + float(coat2) * 0.9, 1.58, -4.26), Vector3(0.05, 0.14, 0.1),
			Color(0.35, 0.37, 0.4), "metal"])
		panels.append([Vector3(9.95 + float(coat2) * 0.9, 1.18, -4.32), Vector3(0.4, 0.68, 0.12),
			Color(0.35, 0.4, 0.5) if coat2 == 0 else Color(0.55, 0.35, 0.3), "fabric"])
	# Hallway: benches, a class-photo strip, alarm/extinguisher stations and ceiling vents.
	for bench_x: float in [-16.5, 20.6]:
		blocks.append({"r": Vector4(bench_x, 3.5, 2.4, 0.55), "h": 0.45,
			"color": Color(0.5, 0.36, 0.23), "mat": "wood"})
		panels.append([Vector3(bench_x, 0.47, 3.5), Vector3(2.5, 0.05, 0.65), Color(0.58, 0.42, 0.27), "wood"])
		for leg_x2: float in [bench_x - 1.0, bench_x + 1.0]:
			panels.append([Vector3(leg_x2, 0.22, 3.5), Vector3(0.1, 0.45, 0.5), Color(0.36, 0.25, 0.16), "wood"])
	for pic_i in 4:
		panels.append([Vector3(-6.2 + float(pic_i) * 1.25, 2.0, 3.77), Vector3(0.95, 0.72, 0.04),
			frame, "wood"])
		panels.append([Vector3(-6.2 + float(pic_i) * 1.25, 2.0, 3.75), Vector3(0.8, 0.58, 0.02),
			[Color(0.6, 0.72, 0.82), Color(0.8, 0.7, 0.55), Color(0.55, 0.7, 0.6), Color(0.75, 0.6, 0.65)][pic_i]])
	panels.append([Vector3(0.35, 2.45, 0.64), Vector3(0.35, 0.35, 0.08), Color(0.8, 0.2, 0.15), "painted"])
	panels.append([Vector3(0.35, 2.45, 0.68), Vector3(0.16, 0.16, 0.02), Color(0.95, 0.9, 0.85), "painted"])
	panels.append([Vector3(11.4, 1.25, 0.66), Vector3(0.55, 0.95, 0.12), Color(0.72, 0.2, 0.16), "painted_metal"])
	panels.append([Vector3(11.4, 1.25, 0.73), Vector3(0.35, 0.6, 0.03), Color(0.82, 0.86, 0.88, 0.5), "glass"])
	for vent_x: float in [-17.0, 0.0, 17.0]:
		panels.append([Vector3(vent_x, 3.94, 2.2), Vector3(0.85, 0.04, 0.45), Color(0.35, 0.37, 0.38), "metal"])
	# Cafeteria: sneeze guard over the serving line, condiments station and north-wall posters.
	panels.append([Vector3(-18.0, 1.4, 9.0), Vector3(0.04, 0.55, 5.8), Color(0.65, 0.8, 0.9, 0.55), "glass"])
	panels.append([Vector3(-18.0, 1.7, 9.0), Vector3(0.07, 0.05, 5.9), Color(0.4, 0.42, 0.44), "metal"])
	for post_z: float in [6.15, 9.0, 11.85]:
		panels.append([Vector3(-18.0, 1.4, post_z), Vector3(0.06, 0.55, 0.06), Color(0.4, 0.42, 0.44), "metal"])
	blocks.append({"r": Vector4(-2.35, 17.6, 1.0, 0.75), "h": 0.9,
		"color": Color(0.52, 0.38, 0.24), "mat": "wood"})
	panels.append([Vector3(-2.35, 0.93, 17.6), Vector3(1.1, 0.05, 0.85), Color(0.58, 0.42, 0.27), "wood"])
	for cond: Array in [[-2.7, 17.6, Color(0.85, 0.3, 0.25)], [-2.4, 17.45, Color(0.9, 0.82, 0.4)],
			[-2.1, 17.6, Color(0.35, 0.55, 0.3)], [-2.4, 17.8, Color(0.5, 0.4, 0.3)]]:
		panels.append([Vector3(float(cond[0]), 1.05, float(cond[1])), Vector3(0.14, 0.24, 0.14),
			cond[2], "painted"])
	for caf_art: Array in [[-21.5, Color(0.9, 0.85, 0.55), 1.5, 0.9], [-8.5, Color(0.55, 0.75, 0.85), 1.6, 0.95]]:
		panels.append([Vector3(float(caf_art[0]), 2.25, 4.23), Vector3(float(caf_art[2]), float(caf_art[3]), 0.04),
			frame, "wood"])
		panels.append([Vector3(float(caf_art[0]), 2.25, 4.26), Vector3(float(caf_art[2]) - 0.16,
			float(caf_art[3]) - 0.16, 0.02), caf_art[1]])
	# Gym: low wall padding between the banners, scoreboard trim and bleacher aisle handrails.
	panels.append([Vector3(7.5, 0.8, 4.24), Vector3(4.6, 1.2, 0.06), Color(0.28, 0.42, 0.66), "fabric"])
	panels.append([Vector3(14.2, 0.8, 4.24), Vector3(4.6, 1.2, 0.06), Color(0.62, 0.3, 0.28), "fabric"])
	panels.append([Vector3(9.0, 3.78, 4.21), Vector3(5.35, 0.1, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	panels.append([Vector3(9.0, 2.52, 4.21), Vector3(5.35, 0.1, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	panels.append([Vector3(6.35, 3.15, 4.21), Vector3(0.1, 1.36, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	panels.append([Vector3(11.65, 3.15, 4.21), Vector3(0.1, 1.36, 0.04), Color(0.72, 0.62, 0.3), "metal"])
	for banner3: Array in [[4.8, Color(0.95, 0.78, 0.35)], [13.2, Color(0.95, 0.78, 0.35)]]:
		panels.append([Vector3(float(banner3[0]), 3.55, 4.20), Vector3(2.3, 0.78, 0.04), banner3[1], "painted"])
	for rail_x: float in [5.2, 12.8]:
		panels.append([Vector3(rail_x, 1.45, 17.35), Vector3(0.06, 0.06, 1.4), Color(0.4, 0.42, 0.44), "metal"])
		panels.append([Vector3(rail_x, 1.15, 18.0), Vector3(0.06, 0.55, 0.06), Color(0.4, 0.42, 0.44), "metal"])
		panels.append([Vector3(rail_x, 0.72, 17.35), Vector3(0.06, 1.45, 0.06), Color(0.4, 0.42, 0.44), "metal"])
	# Crown moulding just under the ceiling edge, room by room (visual only).
	for crown: Array in [
			[Vector3(-16.0, 3.9, -19.77), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(-16.0, 3.9, -4.23), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(-23.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(-8.23, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(0.0, 3.9, -19.77), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(0.0, 3.9, -4.23), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(-7.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(7.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(16.0, 3.9, -19.77), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(16.0, 3.9, -4.23), Vector3(16.0, 0.06, 0.06), trim],
			[Vector3(8.23, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(23.77, 3.9, -12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(-2.6, 3.9, 0.63), Vector3(42.4, 0.06, 0.06), trim],
		[Vector3(21.5, 3.9, -3.77), Vector3(4.6, 0.06, 0.06), trim],
			[Vector3(0.0, 3.9, 3.77), Vector3(47.6, 0.06, 0.06), trim],
			[Vector3(-23.77, 3.9, 0.0), Vector3(0.06, 0.06, 7.6), trim],
			[Vector3(23.77, 3.9, 0.0), Vector3(0.06, 0.06, 7.6), trim],
			[Vector3(-12.5, 3.9, 4.23), Vector3(23.0, 0.06, 0.06), trim],
			[Vector3(-12.5, 3.9, 19.77), Vector3(23.0, 0.06, 0.06), trim],
			[Vector3(-23.77, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(-1.23, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(11.5, 3.9, 4.23), Vector3(25.0, 0.06, 0.06), trim],
			[Vector3(11.5, 3.9, 19.77), Vector3(25.0, 0.06, 0.06), trim],
			[Vector3(-0.77, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim],
			[Vector3(23.77, 3.9, 12.0), Vector3(0.06, 0.06, 15.8), trim]]:
		panels.append([crown[0], crown[1], crown[2], "wood"])
	for banner4: float in [1.0, 10.0, 21.0]:
		panels.append([Vector3(banner4, 3.55, 19.78), Vector3(2.32, 0.8, 0.04), Color(0.62, 0.52, 0.3), "metal"])
	# Hanging plants soften the classroom/staff ceiling corners.
	for hp: Vector2 in [Vector2(-23.1, -18.9), Vector2(7.1, -18.9), Vector2(23.1, -18.9), Vector2(-5.9, -18.9)]:
		panels.append([Vector3(hp.x, 3.7, hp.y), Vector3(0.025, 0.52, 0.025), Color(0.32, 0.3, 0.27), "metal"])
		panels.append([Vector3(hp.x, 3.34, hp.y), Vector3(0.28, 0.22, 0.28), Color(0.6, 0.34, 0.24), "painted"])
		bushes.append([Vector3(hp.x, 3.4, hp.y), 0.24])
	# South school facade: a big painted sign wall and flagpole facing the yard.
	panels.append([Vector3(0.0, 2.1, 20.23), Vector3(4.6, 1.55, 0.04), Color(0.16, 0.34, 0.24), "painted"])
	panels.append([Vector3(0.0, 2.48, 20.28), Vector3(0.7, 0.7, 0.03), Color(0.95, 0.78, 0.22), "painted"])
	panels.append([Vector3(-0.15, 2.48, 20.3), Vector3(0.18, 0.44, 0.02), Color(0.16, 0.15, 0.12), "painted"])
	panels.append([Vector3(0.15, 2.56, 20.3), Vector3(0.9, 0.12, 0.02), Color(0.16, 0.15, 0.12), "painted"])
	blocks.append({"r": Vector4(-3.2, 22.9, 0.16, 0.16), "h": 6.0, "color": steel, "mat": "metal"})
	panels.append([Vector3(-2.7, 5.55, 22.9), Vector3(1.0, 0.62, 0.04), Color(0.92, 0.76, 0.24), "fabric"])
	panels.append([Vector3(-2.7, 5.55, 22.88), Vector3(0.32, 0.5, 0.02), Color(0.22, 0.2, 0.16), "fabric"])
	panels.append([Vector3(-3.2, 6.08, 22.9), Vector3(0.18, 0.18, 0.18), Color(0.86, 0.76, 0.3), "metal"])
	panels.append([Vector3(0.0, 0.08, 20.55), Vector3(5.4, 0.16, 0.55), Color(0.36, 0.27, 0.18), "dirt"])
	for bed_flower: Array in [[-2.2, 0.22, Color(0.85, 0.35, 0.3)], [-1.2, 0.24, Color(0.95, 0.8, 0.25)],
			[-0.2, 0.22, Color(0.85, 0.45, 0.75)], [0.8, 0.24, Color(0.95, 0.6, 0.2)],
			[1.8, 0.22, Color(0.9, 0.9, 0.85)]]:
		panels.append([Vector3(float(bed_flower[0]), float(bed_flower[1]), 20.55),
			Vector3(0.18, 0.18, 0.18), bed_flower[2], "grass"])
	# Two more posters on the cafeteria's north wall.
	for caf_poster: Array in [[-15.8, Color(0.8, 0.7, 0.45), 1.3], [-4.4, Color(0.5, 0.66, 0.78), 1.4]]:
		panels.append([Vector3(float(caf_poster[0]), 2.25, 4.23), Vector3(float(caf_poster[2]), 0.9, 0.04),
			frame, "wood"])
		panels.append([Vector3(float(caf_poster[0]), 2.25, 4.26), Vector3(float(caf_poster[2]) - 0.16, 0.74, 0.02),
			caf_poster[1]])

	# More hallway/student-life detail on the long blank wall stretches.
	for art_h: Array in [[-6.3, 2.1, Color(0.45, 0.6, 0.75)], [-4.1, 2.35, Color(0.75, 0.55, 0.35)],
			[-12.0, 2.2, Color(0.55, 0.72, 0.5)]]:
		panels.append([Vector3(float(art_h[0]), float(art_h[1]), -3.76), Vector3(1.2, 0.85, 0.04), frame, "wood"])
		panels.append([Vector3(float(art_h[0]), float(art_h[1]), -3.73), Vector3(1.0, 0.65, 0.02), art_h[2]])
	# Toilet mirrors over the sinks, and the nurse's eye chart.
	for ox2: float in [0.0, 24.4]:
		for mz2: float in [-3.3, -2.5, -1.7]:
			panels.append([Vector3(-16.62 + ox2, 1.65, mz2), Vector3(0.02, 0.7, 0.55), Color(0.7, 0.8, 0.86), "mirror", Vector3(-1, 0, 0)])
		# tiled wall behind the stalls (it also keeps auto wall decor out of the toilets)
		panels.append([Vector3(-20.2 + ox2, 1.25, -3.785), Vector3(7.2, 2.3, 0.02), Color(0.78, 0.84, 0.86), "tile"])
	panels.append([Vector3(-13.38, 1.9, -0.8), Vector3(0.02, 0.9, 0.6), Color(0.95, 0.95, 0.92), "painted"])
	for eye_i in 4:
		panels.append([Vector3(-13.36, 2.2 - float(eye_i) * 0.17, -0.8), Vector3(0.01, 0.08, 0.36 - float(eye_i) * 0.07), Color(0.12, 0.12, 0.12)])
	# Pigeon holes (copy room, workroom): a grid of slots with a few papers, and the meeting
	# room whiteboard.
	for ph: Array in [[21.0, -19.19, 2.4, 1.0], [16.0, -9.24, 3.0, -1.0]]:
		var phx: float = float(ph[0])
		var phz: float = float(ph[1])
		var phw: float = float(ph[2])
		for pr in 4:
			panels.append([Vector3(phx, 0.45 + float(pr) * 0.4, phz), Vector3(phw, 0.03, 0.03), Color(0.4, 0.3, 0.2), "wood"])
		for pc in int(phw / 0.4) + 1:
			panels.append([Vector3(phx - phw * 0.5 + float(pc) * 0.4, 1.0, phz), Vector3(0.03, 1.6, 0.03), Color(0.4, 0.3, 0.2), "wood"])
		for pp in 5:
			panels.append([Vector3(phx - phw * 0.5 + 0.2 + float((pp * 3) % int(phw / 0.4)) * 0.4, 0.6 + float(pp % 3) * 0.4, phz - 0.01 * float(ph[3])),
				Vector3(0.24, 0.05, 0.02), Color(0.95, 0.95, 0.9)])
	panels.append([Vector3(18.62, 1.6, -9.9), Vector3(0.03, 1.0, 2.0), Color(0.55, 0.57, 0.6), "metal"])
	panels.append([Vector3(18.64, 1.6, -9.9), Vector3(0.02, 0.9, 1.9), chalk])
	# Staff west wall: a menu board and a recipe shelf above the lockers.
	panels.append([Vector3(8.24, 2.15, -17.0), Vector3(0.03, 1.15, 2.4), Color(0.32, 0.24, 0.16), "wood"])
	panels.append([Vector3(8.26, 2.15, -17.0), Vector3(0.02, 0.98, 2.2), Color(0.6, 0.52, 0.38), "painted"])
	for menu_line in 3:
		panels.append([Vector3(8.275, 2.42 - float(menu_line) * 0.26, -17.0), Vector3(0.01, 0.04, 1.7),
			Color(0.9, 0.88, 0.8), "painted"])
	panels.append([Vector3(8.24, 1.65, -11.0), Vector3(0.03, 0.7, 1.8), Color(0.45, 0.32, 0.2), "wood"])
	panels.append([Vector3(8.26, 1.85, -11.0), Vector3(0.02, 0.18, 1.65), Color(0.6, 0.5, 0.36), "wood"])


	# --- Windows: the school's own windows are real openings (the shell segments above keep
	# collision); the one interior divider window stays glazed decor.
	windows = [
		[Vector3(-22.0, 3.25, -19.7), Vector3(2.8, 0.9, 0.06), 0.0, true],
		[Vector3(-16.0, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(-9.5, 3.25, -19.7), Vector3(2.6, 0.9, 0.06), 0.0, true],
		[Vector3(-23.7, 3.25, -17.9), Vector3(3.0, 0.9, 0.06), 90.0, true],
		[Vector3(-23.7, 3.25, -8.0), Vector3(3.0, 0.9, 0.06), 90.0, true],
		[Vector3(-6.5, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(0.0, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(6.0, 3.25, -19.7), Vector3(2.4, 0.9, 0.06), 0.0, true],
		[Vector3(7.7, 3.25, -17.9), Vector3(2.6, 0.9, 0.06), 270.0],
		[Vector3(11.5, 3.25, -19.7), Vector3(3.0, 0.9, 0.06), 0.0, true],
		[Vector3(21.2, 3.25, -19.7), Vector3(3.2, 0.9, 0.06), 0.0, true],
		[Vector3(23.7, 3.25, -12.0), Vector3(3.2, 0.9, 0.06), 270.0, true],
		[Vector3(-23.7, 3.25, 17.0), Vector3(3.2, 0.9, 0.06), 90.0, true],
		[Vector3(-20.9, 3.25, 19.7), Vector3(2.6, 0.9, 0.06), 180.0, true],
		[Vector3(-16.1, 3.25, 19.7), Vector3(2.6, 0.9, 0.06), 180.0, true],
		[Vector3(-6.0, 3.25, 19.7), Vector3(3.4, 0.9, 0.06), 180.0, true],
		[Vector3(5.0, 3.25, 19.7), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(15.0, 3.25, 19.7), Vector3(3.0, 0.9, 0.06), 180.0, true],
		[Vector3(23.7, 3.25, 8.0), Vector3(3.0, 0.9, 0.06), 270.0, true],
		[Vector3(23.7, 3.25, 15.0), Vector3(3.0, 0.9, 0.06), 270.0, true],
	]
	# Gym roof trusses (they meet the ceiling bands and skylight frames).
	for bz: float in [6.0, 9.5, 13.0, 16.5, 19.0]:
		beams.append([Vector3(11.5, 3.95, bz), Vector3(25.0, 0.22, 0.22), Color(0.3, 0.33, 0.35)])

	# --- Floor paint: hallway guide line and thresholds, cafeteria queue line and
	# crosswalk, gym court lines and free-throw lanes.
	marks.append([Rect2(-23.6, 2.14, 47.2, 0.12), Color(0.24, 0.42, 0.68)])
	marks.append([Rect2(-16.2, -4.12, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-2.2, -4.12, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(11.8, -4.12, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-14.2, 3.88, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(1.8, 3.88, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(23.88, -2.0, 0.24, 4.0), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-14.2, 20.3, 2.4, 0.24), Color(0.86, 0.76, 0.3)])
	marks.append([Rect2(-16.9, 6.0, 0.12, 6.0), Color(0.9, 0.78, 0.28)])
	marks.append([Rect2(-17.6, 5.9, 0.82, 0.12), Color(0.9, 0.78, 0.28)])
	for i in 3:
		marks.append([Rect2(24.4, -1.6 + i * 1.2, 3.4, 0.45), Color(0.9, 0.9, 0.86)])
	# Painted playground games on the south apron: hopscotch and a four-square court.
	for hop: Array in [[-13.8, 20.8, Color(0.88, 0.4, 0.3)], [-12.75, 20.8, Color(0.94, 0.78, 0.25)],
			[-13.25, 21.75, Color(0.3, 0.58, 0.9)], [-13.8, 22.7, Color(0.35, 0.65, 0.35)],
			[-12.75, 22.7, Color(0.8, 0.35, 0.65)]]:
		marks.append([Rect2(float(hop[0]), float(hop[1]), 0.85, 0.85), hop[2]])
	for quad: Array in [[9.9, 20.9, Color(0.35, 0.58, 0.88)], [10.9, 20.9, Color(0.85, 0.4, 0.32)],
			[9.9, 21.9, Color(0.35, 0.65, 0.38)], [10.9, 21.9, Color(0.9, 0.75, 0.25)]]:
		marks.append([Rect2(float(quad[0]), float(quad[1]), 0.9, 0.9), quad[2]])
	marks.append([Rect2(9.9, 21.82, 1.9, 0.06), Color(0.94, 0.94, 0.9)])
	marks.append([Rect2(10.81, 20.9, 0.06, 1.9), Color(0.94, 0.94, 0.9)])
	marks.append([Rect2(0.6, 6.0, 16.8, 0.1), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(0.6, 15.9, 16.8, 0.1), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(0.6, 6.0, 0.1, 10.0), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(17.3, 6.0, 0.1, 10.0), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(8.94, 6.0, 0.12, 10.0), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(0.6, 9.4, 3.0, 0.1), Color(0.92, 0.92, 0.88)])
	marks.append([Rect2(14.4, 9.4, 3.0, 0.1), Color(0.92, 0.92, 0.88)])

	# --- Ceiling lights -----------------------------------------------------------------
	hang = [
		[Vector3(-12.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(-18.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(-11.0, 3.1, -7.6), Color(1.0, 0.95, 0.84), 8.0, 1.2],
		[Vector3(-18.6, 3.1, -7.6), Color(0.95, 0.97, 1.0), 9.0, 1.3],
		[Vector3(-22.2, 3.1, -7.6), Color(0.95, 0.97, 1.0), 8.0, 1.2],
		[Vector3(-4.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(2.0, 3.1, -16.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(-4.0, 3.1, -8.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(2.0, 3.1, -8.0), Color(1.0, 0.95, 0.84), 9.0, 1.4],
		[Vector3(5.6, 3.1, -7.5), Color(1.0, 0.95, 0.84), 8.0, 1.2],
		[Vector3(11.0, 3.1, -17.0), Color(1.0, 0.93, 0.8), 9.0, 1.4],
		[Vector3(15.6, 3.1, -14.0), Color(1.0, 0.93, 0.8), 9.0, 1.4],
		[Vector3(10.6, 3.1, -7.0), Color(1.0, 0.95, 0.88), 8.0, 1.2],
		[Vector3(15.8, 3.1, -7.0), Color(1.0, 0.95, 0.88), 8.0, 1.2],
		[Vector3(21.2, 3.1, -17.2), Color(0.95, 0.97, 1.0), 7.0, 1.1],
		[Vector3(21.2, 3.1, -11.2), Color(1.0, 0.95, 0.88), 7.0, 1.1],
		[Vector3(-21.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(-14.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(-7.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(0.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(7.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(14.0, 3.1, 2.2), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(21.5, 3.1, 0.0), Color(0.9, 0.94, 1.0), 9.0, 1.3],
		[Vector3(-15.0, 3.1, 8.5), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(-8.0, 3.1, 8.5), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(-15.0, 3.1, 14.6), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(-8.0, 3.1, 14.6), Color(1.0, 0.93, 0.82), 9.0, 1.4],
		[Vector3(4.0, 3.3, 8.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(12.0, 3.3, 8.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(21.5, 3.1, 7.2), Color(0.95, 0.97, 1.0), 7.0, 1.1],
		[Vector3(4.0, 3.3, 15.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(12.0, 3.3, 15.0), Color(1.0, 0.9, 0.76), 10.0, 1.5],
		[Vector3(21.5, 3.1, 15.0), Color(0.95, 0.97, 1.0), 7.0, 1.1],
		[Vector3(16.5, 3.3, 11.5), Color(1.0, 0.9, 0.76), 10.0, 1.5],
	]

	# --- Signs --------------------------------------------------------------------------
	signs = [
		[Vector3(-15.0, 3.3, -4.24), 180.0, "HALLWAY", 2.2, Color(0.18, 0.26, 0.4)],
		[Vector3(-15.0, 3.3, -10.78), 0.0, "CLASSROOM A", 2.4, Color(0.18, 0.3, 0.48)],
		[Vector3(-16.18, 3.3, -7.6), 90.0, "COMPUTERS", 1.8, Color(0.2, 0.24, 0.32)],
		[Vector3(-13.82, 3.3, -7.6), 270.0, "LOST PROPERTY", 2.0, Color(0.45, 0.3, 0.15)],
		[Vector3(-19.78, 3.3, -18.0), 90.0, "BOOK STORE", 1.8, Color(0.3, 0.22, 0.15)],
		[Vector3(-22.0, 3.3, -10.78), 0.0, "SUPPLIES", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(-1.0, 3.3, -4.24), 180.0, "HALLWAY", 2.2, Color(0.18, 0.26, 0.4)],
		[Vector3(-1.0, 3.3, -10.78), 0.0, "CLASSROOM B", 2.4, Color(0.18, 0.36, 0.38)],
		[Vector3(-2.18, 3.3, -7.6), 90.0, "MUSIC", 1.4, Color(0.42, 0.2, 0.3)],
		[Vector3(0.18, 3.3, -7.6), 270.0, "LIBRARY", 1.6, Color(0.2, 0.32, 0.22)],
		[Vector3(3.78, 3.3, -18.0), 270.0, "ART STORE", 1.6, Color(0.5, 0.3, 0.15)],
		[Vector3(6.0, 3.3, -10.78), 0.0, "SCIENCE", 1.6, Color(0.15, 0.3, 0.45)],
		[Vector3(13.0, 3.3, -4.24), 180.0, "STAFF ROOM", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(-13.0, 3.3, 4.24), 0.0, "CAFETERIA", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(3.0, 3.3, 4.24), 0.0, "GYM", 2.0, Color(0.18, 0.28, 0.42)],
		[Vector3(-15.0, 3.3, 0.62), 0.0, "CLASSROOM A", 2.8, Color(0.18, 0.3, 0.48)],
		[Vector3(-20.0, 3.3, 0.62), 0.0, "GIRLS", 1.4, Color(0.5, 0.22, 0.32)],
		[Vector3(-11.0, 3.3, 0.62), 0.0, "NURSE", 1.4, Color(0.6, 0.18, 0.18)],
		[Vector3(-5.0, 3.3, 0.62), 0.0, "HEAD TEACHER", 2.0, Color(0.3, 0.22, 0.15)],
		[Vector3(4.4, 3.3, 0.62), 0.0, "BOYS", 1.4, Color(0.2, 0.3, 0.5)],
		[Vector3(9.8, 3.3, 0.62), 0.0, "JANITOR", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(19.22, 3.3, -1.8), 90.0, "OFFICE", 1.6, Color(0.18, 0.26, 0.4)],
		[Vector3(-1.0, 3.3, 0.62), 0.0, "CLASSROOM B", 2.8, Color(0.18, 0.36, 0.38)],
		[Vector3(13.0, 3.3, 0.62), 0.0, "STAFF ROOM", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(13.2, 3.3, -9.78), 0.0, "STAFF ROOM", 2.2, Color(0.32, 0.24, 0.16)],
		[Vector3(18.18, 3.3, -17.2), 270.0, "COPY ROOM", 1.8, Color(0.25, 0.25, 0.28)],
		[Vector3(18.18, 3.3, -12.2), 270.0, "MEETING", 1.8, Color(0.25, 0.25, 0.28)],
		[Vector3(18.18, 3.3, -6.0), 270.0, "STORE", 1.4, Color(0.25, 0.25, 0.28)],
		[Vector3(-13.0, 3.3, 3.72), 180.0, "CAFETERIA", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(3.0, 3.3, 3.72), 180.0, "GYM", 2.0, Color(0.18, 0.28, 0.42)],
		[Vector3(-13.0, 3.3, 20.24), 0.0, "CAFETERIA", 2.6, Color(0.32, 0.24, 0.16)],
		[Vector3(7.9, 3.3, 20.24), 0.0, "GYM", 2.0, Color(0.18, 0.28, 0.42)],
		[Vector3(-13.0, 3.3, 19.72), 180.0, "TO YARD", 2.0, Color(0.24, 0.32, 0.2)],
		[Vector3(23.72, 3.25, 0.0), 270.0, "MAIN ENTRANCE", 2.8, Color(0.18, 0.26, 0.4)],
		[Vector3(26.0, 3.18, 2.26), 0.0, "HIDEWELL SCHOOL", 3.6, Color(0.14, 0.22, 0.34)],
		[Vector3(9.0, 3.15, 4.28), 0.0, "HOME  0  -  0  GUEST", 4.6, Color(0.1, 0.12, 0.14)],
		[Vector3(18.78, 3.3, 7.0), 270.0, "PE STORE", 1.8, Color(0.18, 0.28, 0.42)],
		[Vector3(18.78, 3.3, 13.5), 270.0, "CHANGING", 1.8, Color(0.18, 0.28, 0.42)],
		[Vector3(-17.78, 3.45, 9.0), 90.0, "LUNCH", 2.2, Color(0.35, 0.24, 0.16)],
		[Vector3(-17.78, 3.3, 13.0), 90.0, "KITCHEN", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(-17.78, 3.3, 17.5), 90.0, "PANTRY", 1.6, Color(0.3, 0.3, 0.32)],
		[Vector3(22.95, 3.3, -3.72), 0.0, "TROPHIES", 1.8, Color(0.3, 0.24, 0.15)],
		[Vector3(0.0, 3.3, 20.24), 0.0, "HIDEWELL SCHOOL", 4.6, Color(0.14, 0.22, 0.34)],
		[Vector3(0.0, 1.78, 20.3), 0.0, "HOME OF THE CHAMELEONS", 3.2, Color(0.12, 0.3, 0.2)],
		[Vector3(29.42, 1.75, 0.0), 90.0, "HIDEWELL SCHOOL", 4.6, Color(0.14, 0.22, 0.34)],
	]

	# --- Beyond the boundary: a wide grass surround, a street with parked cars, simple
	# neighbouring houses and trees, all visual-only so the map edge never opens onto nothing.
	panels.append([Vector3(0, -0.58, 0), Vector3(190, 1.0, 190), Color(0.32, 0.43, 0.26), "grass"])
	panels.append([Vector3(41.0, -0.31, 0), Vector3(12.0, 0.6, 150), Color(0.33, 0.34, 0.35), "asphalt"])
	panels.append([Vector3(34.2, -0.30, 0), Vector3(2.4, 0.6, 150), Color(0.6, 0.61, 0.58), "concrete"])
	panels.append([Vector3(47.8, -0.30, 0), Vector3(2.4, 0.6, 150), Color(0.6, 0.61, 0.58), "concrete"])
	for dash_z: float in [-60.0, -52.0, -44.0, -36.0, -28.0, -20.0, -12.0, -4.0, 4.0,
			12.0, 20.0, 28.0, 36.0, 44.0, 52.0, 60.0]:
		panels.append([Vector3(41.0, 0.0, dash_z), Vector3(0.18, 0.02, 3.4), Color(0.85, 0.83, 0.72), "painted"])
	var house_cols: Array[Color] = [Color(0.8, 0.72, 0.6), Color(0.74, 0.66, 0.58), Color(0.67, 0.72, 0.72),
		Color(0.82, 0.76, 0.66), Color(0.72, 0.64, 0.58)]
	for hi in 7:
		var hz := -45.0 + float(hi) * 15.0
		var hx := 55.0 + float(hi % 2) * 4.0
		var hcol: Color = house_cols[hi % house_cols.size()]
		panels.append([Vector3(hx, 4.1, hz), Vector3(9.0, 8.2, 9.0), hcol, "plaster"])
		panels.append([Vector3(hx, 8.55, hz), Vector3(9.8, 0.7, 9.8), Color(0.32, 0.26, 0.22), "painted_metal"])
		panels.append([Vector3(hx - 4.53, 2.6, hz - 2.4), Vector3(0.06, 1.3, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.53, 2.6, hz + 2.4), Vector3(0.06, 1.3, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.53, 6.2, hz - 2.4), Vector3(0.06, 1.1, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.53, 6.2, hz + 2.4), Vector3(0.06, 1.1, 2.3),
			Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx - 4.56, 4.4, hz), Vector3(0.05, 3.0, 0.14), Color(0.28, 0.3, 0.32), "painted_metal"])
		panels.append([Vector3(hx - 4.56, 1.15, hz), Vector3(0.06, 2.3, 1.2), Color(0.32, 0.23, 0.17), "wood"])
		panels.append([Vector3(hx - 4.56, 1.45, hz), Vector3(0.05, 0.6, 0.18), Color(0.55, 0.4, 0.25), "metal"])
	for hi2 in 5:
		var hx2 := -36.0 + float(hi2) * 18.0
		panels.append([Vector3(hx2, 2.3, -44.0), Vector3(10.0, 4.6, 8.0),
			house_cols[(hi2 + 2) % house_cols.size()], "plaster"])
		panels.append([Vector3(hx2, 4.9, -44.0), Vector3(10.8, 0.65, 8.8), Color(0.34, 0.28, 0.24), "painted_metal"])
		for nw: float in [-2.8, 0.0, 2.8]:
			panels.append([Vector3(hx2 + nw, 2.2, -39.97), Vector3(1.7, 1.0, 0.05),
				Color(0.55, 0.72, 0.88, 0.6), "glass"])
		panels.append([Vector3(hx2, 2.1, 44.0), Vector3(9.0, 4.2, 7.0),
			house_cols[(hi2 + 3) % house_cols.size()], "plaster"])
		panels.append([Vector3(hx2, 4.55, 44.0), Vector3(9.8, 0.6, 7.8), Color(0.34, 0.28, 0.24), "painted_metal"])
		for sw: float in [-2.4, 0.0, 2.4]:
			panels.append([Vector3(hx2 + sw, 2.0, 40.53), Vector3(1.5, 0.95, 0.05),
				Color(0.55, 0.72, 0.88, 0.6), "glass"])
	for wz2 in 4:
		panels.append([Vector3(-46.0, 2.45, -28.0 + float(wz2) * 18.0), Vector3(8.0, 4.9, 10.0),
			house_cols[(wz2 + 1) % house_cols.size()], "plaster"])
		panels.append([Vector3(-46.0, 5.15, -28.0 + float(wz2) * 18.0), Vector3(8.8, 0.65, 10.8),
			Color(0.34, 0.28, 0.24), "painted_metal"])
		for ww: float in [-3.0, 0.0, 3.0]:
			panels.append([Vector3(-41.97, 2.2, -28.0 + float(wz2) * 18.0 + ww), Vector3(0.05, 1.0, 1.7),
				Color(0.55, 0.72, 0.88, 0.6), "glass"])
	for car_z: float in [-34.0, -18.0, -2.0, 14.0, 30.0]:
		dressing.append([id_car, Vector3(38.2, 0, car_z), 90])
	dressing.append([id_car, Vector3(44.2, 0, -10.0), 270])
	dressing.append([id_car, Vector3(44.2, 0, 22.0), 270])
	# A freestanding school sign by the entrance canopy, outside the fence.
	panels.append([Vector3(29.35, 1.75, 0.0), Vector3(0.12, 1.1, 5.0), Color(0.86, 0.84, 0.78), "painted"])
	for sign_z: float in [-2.4, 2.4]:
		panels.append([Vector3(29.35, 1.1, sign_z), Vector3(0.14, 2.2, 0.14), Color(0.22, 0.24, 0.26), "painted_metal"])
	panels.append([Vector3(29.4, -0.28, 0.0), Vector3(2.6, 0.6, 70.0), Color(0.6, 0.61, 0.58), "concrete"])
	for hedge_z: float in [-19.0, -6.0, 7.0, 19.0]:
		panels.append([Vector3(29.0, 0.37, hedge_z), Vector3(0.7, 0.9, 5.4), Color(0.28, 0.48, 0.27), "grass"])
	# Porch lights over the yard doors (fixtures sit outside the walls).
	for porch: Array in [[-13.0, 20.27], [10.0, 20.27]]:
		panels.append([Vector3(float(porch[0]), 2.95, float(porch[1])), Vector3(0.2, 0.3, 0.14),
			Color(0.2, 0.22, 0.24), "painted_metal"])

	var ceiling_lights: Array = [
		[Vector3(-10.5, 3.95, -5.4), warm, 7.0, 1.0],
		[Vector3(-15.5, 3.95, -18.4), warm, 7.0, 1.0],
		[Vector3(-22.0, 3.95, -17.8), warm, 6.0, 0.9],
		[Vector3(-22.0, 3.95, -13.3), warm, 6.0, 0.9],
		[Vector3(-15.0, 3.95, -7.6), warm, 6.0, 0.9],
		[Vector3(-6.0, 3.95, -8.2), warm, 7.0, 1.0],
		[Vector3(4.5, 3.95, -18.4), warm, 7.0, 1.0],
		[Vector3(6.0, 3.95, -13.3), warm, 6.0, 0.9],
		[Vector3(-1.0, 3.95, -7.6), warm, 6.0, 0.9],
		[Vector3(12.0, 3.95, -18.4), warm, 7.0, 1.0],
		[Vector3(21.2, 3.95, -6.0), Color(1.0, 0.9, 0.75), 5.0, 0.8],
		[Vector3(-21.0, 3.95, 9.0), warm, 8.0, 1.2],
		[Vector3(-21.0, 3.95, 17.2), warm, 6.0, 0.9],
		[Vector3(-3.0, 3.95, 7.0), warm, 7.0, 1.0],
		[Vector3(-3.0, 3.95, 16.0), warm, 7.0, 1.0],
		[Vector3(7.5, 3.95, 6.0), cool, 9.0, 1.4],
		[Vector3(18.0, 3.95, 17.5), cool, 9.0, 1.4],
		[Vector3(26.0, 3.5, 0.0), warm, 5.0, 1.0],
		[Vector3(-20.2, 3.95, -1.8), cool, 6.0, 0.9],
		[Vector3(4.2, 3.95, -1.8), cool, 6.0, 0.9],
		[Vector3(-10.8, 3.95, -1.8), warm, 6.0, 0.9],
		[Vector3(-5.2, 3.95, -1.8), warm, 6.0, 0.9],
		[Vector3(9.8, 3.95, -1.8), warm, 5.0, 0.8],
		[Vector3(13.0, 3.95, -1.8), warm, 5.0, 0.8],
		[Vector3(16.7, 3.95, -1.8), warm, 6.0, 0.9],
	]
	var lights: Array = [
		[Vector3(18.0, 2.9, 10.0), Color(0.35, 0.6, 1.0), 5.0],
		[Vector3(-0.2, 2.9, 10.0), Color(1.0, 0.4, 0.3), 5.0],
		[Vector3(-18.0, 2.4, 9.0), Color(1.0, 0.72, 0.42), 5.0],
		[Vector3(15.9, 2.6, -18.9), Color(1.0, 0.82, 0.55), 4.5],
		[Vector3(8.9, 2.5, -12.0), Color(0.45, 0.7, 1.0), 4.0],
		[Vector3(4.0, 1.6, -6.72), Color(1.0, 0.85, 0.62), 3.4],
		[Vector3(22.95, 2.35, -3.3), Color(1.0, 0.88, 0.68), 3.2],
		[Vector3(26.9, 2.6, -8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(26.9, 2.6, 8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-26.9, 2.6, -8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-26.9, 2.6, 8.0), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-20.0, 2.6, 26.9), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(20.0, 2.6, 26.9), Color(1.0, 0.86, 0.6), 7.0, 1.1],
		[Vector3(-12.8, 2.6, 26.9), Color(1.0, 0.86, 0.6), 8.0, 1.1],
		[Vector3(-2.0, 2.6, 26.9), Color(1.0, 0.86, 0.6), 8.0, 1.1],
		[Vector3(12.8, 2.6, 26.9), Color(1.0, 0.86, 0.6), 8.0, 1.1],
		[Vector3(-20.0, 2.6, -26.9), Color(1.0, 0.86, 0.6), 7.0, 1.0],
		[Vector3(20.0, 2.6, -26.9), Color(1.0, 0.86, 0.6), 7.0, 1.0],
		[Vector3(-13.0, 2.9, 20.45), Color(1.0, 0.82, 0.55), 6.0, 0.9],
		[Vector3(10.0, 2.9, 20.45), Color(1.0, 0.82, 0.55), 6.0, 0.9],
	]
	# --- map pass (1.19.0): gym south sideline, lobby companions, yard picnic copies (see WORKLOG)
	_put(fixed, [
		# Gym: a bench row on the south sideline facing the court (the court stays clear)
		[37, 5.0, 0.0, 16.55, 180.0], [37, 7.0, 0.0, 16.55, 180.0], [37, 9.0, 0.0, 16.55, 180.0],
		[g_sports, 4.6, 0.0, 15.95, 15.0], [g_sports, 6.4, 0.0, 15.95, -20.0], [g_sports, 8.2, 0.0, 15.9, 10.0], [g_sports, 9.6, 0.0, 15.95, -5.0],
		[bottle, 5.4, 0.0, 15.9, 0.0], [bottle, 7.5, 0.0, 15.85, 0.0], [bottle, 8.8, 0.0, 15.8, 0.0], [bottle, 10.15, 0.0, 16.2, 0.0],
		[g_water, 10.8, 0.0, 16.5, 5.0], [g_water, 11.25, 0.0, 16.5, -8.0],
		[gym_mat, 16.9, 0.0, 16.6, 0.0], [gym_mat, 16.9, 0.55, 16.6, 3.0], [ball_cart, 14.0, 0.0, 16.55, 4.0],
		# Entrance lobby: a second umbrella stand and book bag (2.5 m+ off pair 0's prop point)
		[PropLibrary.id_of("Umbrella Stand"), 23.58, 0.0, -3.04, 90.0], [book_bag, 21.7, 0.0, -2.9, 160.0],
		# Yard: a couple of lunches on the ground by the south tables
		[lunchbox, -5.9, 0.0, 25.6, 30.0], [bottle, 6.4, 0.0, 24.1, 0.0]
	])
	# --- 1.21.0: the bare corners of the yard, the gym floor, the dining hall and the staff corridor
	blocks.append({"r": Vector4(-5.6, -24.3, 3.6, 1.2), "h": 0.4, "color": Color(0.5, 0.36, 0.23), "mat": "wood", "plain": true})
	panels.append([Vector3(-5.6, 0.41, -24.3), Vector3(3.4, 0.04, 1.0), Color(0.27, 0.2, 0.14), "dirt"])
	for bx: float in [-6.9, -6.05, -5.2, -4.35]:
		bushes.append([Vector3(bx, 0.55, -24.3), 0.36])
	blocks.append({"r": Vector4(-11.4, 18.3, 2.0, 0.7), "h": 0.9, "color": Color(0.62, 0.65, 0.66), "mat": "metal"}) # tray return
	for pl: Array in [[Vector2(16.2, -22.4), 0.95, 0], [Vector2(26.6, -24.5), 1.25, 1]]: # a delivery by the bin store
		_pallet_load(blocks, panels, pl[0], float(pl[1]), int(pl[2]))
	_put(fixed, [
		# North lawn: the raised bed's pots, a PE warm-up lane
		[y_pot, -7.95, 0.0, -24.5, 0.0], [y_pot, -8.0, 0.0, -23.9, 20.0], [PropLibrary.id_of("Wheelbarrow"), -3.0, 0.0, -24.0, 60.0],
		[y_sack, -7.2, 0.0, -23.2, 12.0],
		[hurdle, 10.0, 0.0, -23.6, 90.0], [hurdle, 11.4, 0.0, -23.6, 88.0], [hurdle, 12.8, 0.0, -23.6, 93.0],
		[3, 9.0, 0.0, -22.6, 0.0], [3, 9.0, 0.0, -24.6, 0.0], [3, 13.9, 0.0, -22.6, 0.0], [3, 13.9, 0.0, -24.6, 0.0],
		[45, 14.7, 0.0, -23.9, 0.0], [y_sports, 8.1, 0.0, -23.3, 25.0],
		# West strip: a bench between the trees
		[y_bench, -26.95, 0.0, -12.6, 90.0], [6, -26.95, 0.0, -11.2, 5.0], [book_bag, -26.2, 0.0, -13.2, 30.0], [45, -25.5, 0.0, -12.0, 0.0],
		[y_bench, -26.95, 0.0, 9.3, 90.0], [book_bag, -26.3, 0.0, 10.1, -20.0],
		# South-east lawn: a picnic table with lunch, bags and a scooter
		[39, 22.4, 0.0, 23.5, 8.0], [46, 22.05, 0.79, 23.35, 12.0], [lunchbox, 22.8, 0.79, 23.7, 30.0], [bottle, 22.7, 0.79, 23.2, 0.0],
		[PropLibrary.id_of("Cooler"), 24.1, 0.0, 23.1, 80.0], [book_bag, 21.0, 0.0, 24.6, 15.0], [PropLibrary.id_of("Scooter"), 20.6, 0.0, 22.4, 40.0],
		# Gym: a dribbling slalom in the west half and two low hurdles in the east half
		[3, 3.0, 0.0, 13.6, 0.0], [3, 4.5, 0.0, 13.6, 0.0], [3, 6.0, 0.0, 13.6, 0.0], [3, 7.5, 0.0, 13.6, 0.0], [45, 2.1, 0.0, 13.3, 0.0],
		[hurdle, 12.4, 0.0, 8.0, 90.0], [hurdle, 14.2, 0.0, 8.0, 88.0], [gym_mat, 10.6, 0.0, 8.0, 90.0],
		# Dining hall: the tray return by the south wall
		[46, -12.0, 0.9, 18.3, 4.0], [46, -11.35, 0.9, 18.3, -6.0], [46, -10.8, 0.9, 18.32, 3.0], [46, -11.34, 1.1, 18.3, 9.0],
		[111, -9.95, 0.0, 18.5, 3.0], [milk, -12.85, 0.0, 18.5, 5.0],
		# Staff corridor: two waiting chairs and a paper delivery, 1.2 m clear
		[52, 12.12, 0.0, -2.5, 90.0], [52, 12.12, 0.0, -1.7, 90.0], [59, 13.93, 0.0, -3.05, 90.0], [59, 13.93, 0.38, -3.05, 80.0], [59, 13.93, 0.0, -0.5, 94.0]
	])
	_off_seats(fixed)

	return {
		"name": "School",
		"desc": "Two classroom wings (computer lab, library, music, art, science, lost property), toilets, nurse and offices off the locker hallway, a staff suite, cafeteria with kitchen, gym with PE store and changing room, and the school yard.",
		"outside_name": "School yard",
		"half": 28.0, "seed": 20261212, "wall_h": 4.2,
		# low brick wall + green railings; collision still runs to wall_h (4.2 m)
		"boundary_style": {"type": "railing", "solid": 1.0, "top": 2.4, "color": Color(0.13, 0.24, 0.17)},
		"floor_color": Color(0.4, 0.48, 0.34), "wall_color": wall,
		"floor_mat": "grass", "wall_mat": "plaster",
		"wainscot_color": Color(0.38, 0.5, 0.58), "trim_color": Color(0.14, 0.19, 0.27),
		"sky_top": Color(0.32, 0.52, 0.85), "sky_horizon": Color(0.8, 0.83, 0.88),
		"sun_rot": Vector3(-50, 35, 0), "sun_color": Color(1.0, 0.95, 0.85),
		"prop_spawn": Vector3(21.5, 1, 0.0), "hunter_spawn": Vector3(16.4, 1, -16.4),
		# Round spawns (1.18.0): a round picks one pair; props and hunters start 30 m+ apart
		# (tools/spawn_check.gd). The lobby keeps prop_spawn.
		# Default hunt time for this map (1.18.0): 130 s + 7 s per 100 decoys, +15 s for a second storey,
		# rounded to 5 s (1,010 decoys, the most rooms); the game adds 10 s per prop above 4.
		"hunt_time": 200.0,
		"spawn_pairs": [
			[Vector3(20.5, 1, 0.5), Vector3(-25.5, 1, -23.5)],
			[Vector3(-9.5, 1, 16.5), Vector3(24.5, 1, 22.5)],
			[Vector3(12.5, 1, -17.5), Vector3(-3.5, 1, 12.5)],
			[Vector3(12.5, 1, 14.5), Vector3(-21.5, 1, 12.5)],
		],
		"tints": [
			[Rect2(-20, -20, 12, 9), Color(0.6, 0.5, 0.39), "wood_floor"], # classroom A boards
			[Rect2(-24, -20, 4, 9), Color(0.72, 0.72, 0.7), "tile"], # book store + supply room
			[Rect2(-24, -11, 7.6, 7), Color(0.42, 0.46, 0.52), "carpet"], # computer lab
			[Rect2(-16.4, -11, 2.8, 7), Color(0.7, 0.72, 0.74), "tile"], # corridor A
			[Rect2(-13.6, -11, 5.6, 7), Color(0.5, 0.44, 0.36), "carpet"], # lost property
			[Rect2(-8, -20, 12, 9), Color(0.63, 0.53, 0.41), "wood_floor"], # classroom B boards
			[Rect2(4, -20, 4, 9), Color(0.74, 0.74, 0.72), "tile"], # art store + science prep
			[Rect2(-8, -11, 5.6, 7), Color(0.42, 0.3, 0.36), "carpet"], # music room
			[Rect2(-2.4, -11, 2.8, 7), Color(0.7, 0.72, 0.74), "tile"], # corridor B
			[Rect2(0.4, -11, 7.6, 7), Color(0.38, 0.44, 0.4), "carpet"], # library
			[Rect2(8, -20, 10.4, 10), Color(0.47, 0.47, 0.51), "carpet"], # staff room carpet
			[Rect2(8, -10, 10.4, 6), Color(0.42, 0.44, 0.5), "carpet"], # staff workroom
			[Rect2(18.4, -20, 5.6, 5.6), Color(0.72, 0.72, 0.7), "tile"], # copy room
			[Rect2(18.4, -14.4, 5.6, 6.4), Color(0.4, 0.34, 0.3), "carpet"], # meeting room
			[Rect2(18.4, -8, 5.6, 4), Color(0.6, 0.6, 0.58), "concrete"], # resource store
			[Rect2(-24, 0.4, 48, 3.6), Color(0.7, 0.72, 0.74), "tile"], # hallway tiles
			[Rect2(19, -4, 5, 4.4), Color(0.7, 0.72, 0.74), "tile"], # entrance lobby
			[Rect2(-24, -4, 7.6, 4.4), Color(0.78, 0.8, 0.82), "tile"], # girls' toilets
			[Rect2(0.4, -4, 7.6, 4.4), Color(0.78, 0.8, 0.82), "tile"], # boys' toilets
			[Rect2(-16.4, -4, 2.8, 4.4), Color(0.7, 0.72, 0.74), "tile"], # corridor A
			[Rect2(-2.4, -4, 2.8, 4.4), Color(0.7, 0.72, 0.74), "tile"], # corridor B
			[Rect2(-13.6, -4, 5.6, 4.4), Color(0.8, 0.82, 0.8), "tile"], # nurse
			[Rect2(-8, -4, 5.6, 4.4), Color(0.42, 0.3, 0.3), "carpet"], # head teacher
			[Rect2(8, -4, 3.6, 4.4), Color(0.6, 0.6, 0.58), "concrete"], # janitor
			[Rect2(11.6, -4, 2.8, 4.4), Color(0.5, 0.44, 0.36), "carpet"], # staff corridor
			[Rect2(14.4, -4, 4.6, 4.4), Color(0.42, 0.46, 0.52), "carpet"], # school office
			[Rect2(-18, 4, 17, 16), Color(0.66, 0.7, 0.64), "tile"], # cafeteria dining hall
			[Rect2(-24, 4, 6, 10.6), Color(0.76, 0.78, 0.76), "tile"], # kitchen
			[Rect2(-24, 14.6, 6, 5.4), Color(0.6, 0.6, 0.58), "concrete"], # pantry
			[Rect2(-1, 4, 20, 16), Color(0.64, 0.53, 0.34), "wood_floor"], # gym wood
			[Rect2(19, 4, 5, 6.4), Color(0.6, 0.6, 0.58), "concrete"], # PE store
			[Rect2(19, 10.4, 5, 9.6), Color(0.74, 0.78, 0.8), "tile"], # changing room
			[Rect2(1.4, -6.7, 3.2, 2.1), Color(0.55, 0.3, 0.28), 0.026, 0.02, "fabric"], # library rug
			[Rect2(1.0, -10.65, 3.8, 2.3), Color(0.3, 0.36, 0.5), 0.026, 0.02, "fabric"], # library table rug
			[Rect2(9.0, -13.4, 1.6, 2.0), Color(0.5, 0.38, 0.3), 0.026, 0.02, "fabric"], # staff rug
			[Rect2(20.4, -1.3, 3.0, 2.2), Color(0.28, 0.38, 0.52), 0.026, 0.02, "fabric"], # entrance mat
			[Rect2(-0.7, 6.6, 1.1, 4.4), Color(0.3, 0.45, 0.7), 0.03, 0.012, "fabric"], # blue mat, under the west hoop
			[Rect2(17.55, 8.0, 1.1, 4.2), Color(0.7, 0.3, 0.28), 0.03, 0.012, "fabric"], # red mat, under the east hoop
			[Rect2(24.2, -3.5, 3.6, 7.0), Color(0.62, 0.63, 0.6), 0.012, 0.018, "concrete"], # entrance path
			[Rect2(-14, 20.2, 28, 3.6), Color(0.62, 0.63, 0.6), 0.012, 0.018, "concrete"], # south apron
			[Rect2(24.8, 3.6, 2.6, 16.4), Color(0.6, 0.61, 0.58), 0.014, 0.018, "concrete"], # east path
		],
		"checker": [
			[Rect2(-23.8, 0.6, 47.6, 3.2), 1.5, Color(0.72, 0.73, 0.72), Color(0.58, 0.61, 0.63)],
			[Rect2(19.2, -3.8, 4.6, 4.4), 1.5, Color(0.72, 0.73, 0.72), Color(0.58, 0.61, 0.63)],
			[Rect2(-17.8, 4.3, 16.6, 15.4), 1.5, Color(0.74, 0.68, 0.56), Color(0.5, 0.44, 0.36)],
		],
		"walls": walls,
		"solids": solids,
		"platforms": platforms,
		"blocks": blocks,
		"fixed_decoys": fixed,
		"floor_marks": marks,
		"wall_panels": panels,
		"windows": windows,
		"hoops": hoops,
		"bushes": bushes,
		"trees": trees,
		"beams": beams,
		"hang_lights": hang,
		"ceiling_lights": ceiling_lights,
		"signs": signs,
		"doorways": doorways,
		"shelf_dressing": dressing,
		"night_lamps": [],
		# Decoys standing against walls (MapBuilder._wall_scatter), added in the map quality pass.
		"wall_clutter": [
		],
		"rooms": [
		],
		"room_names": [
			# out to the wall centre lines (x -24/-8/-1/8/24, z -20/-4/4/20), so standing by a wall
			# inside a room never reads "School yard"
			[Rect2(-20, -20, 12, 9), "Classroom A", -1.0, 10.0],
			[Rect2(-24, -20, 4, 4.4), "Book store", -1.0, 10.0],
			[Rect2(-24, -15.6, 4, 4.6), "Supply room", -1.0, 10.0],
			[Rect2(-24, -11, 7.6, 7), "Computer lab", -1.0, 10.0],
			[Rect2(-16.4, -11, 2.8, 11.4), "Corridor A", -1.0, 10.0],
			[Rect2(-13.6, -11, 5.6, 7), "Lost property", -1.0, 10.0],
			[Rect2(-8, -20, 12, 9), "Classroom B", -1.0, 10.0],
			[Rect2(4, -20, 4, 4.4), "Art store", -1.0, 10.0],
			[Rect2(4, -15.6, 4, 4.6), "Science prep", -1.0, 10.0],
			[Rect2(-8, -11, 5.6, 7), "Music room", -1.0, 10.0],
			[Rect2(-2.4, -11, 2.8, 11.4), "Corridor B", -1.0, 10.0],
			[Rect2(0.4, -11, 7.6, 7), "Library", -1.0, 10.0],
			[Rect2(8, -20, 10.4, 10), "Staff room", -1.0, 10.0],
			[Rect2(8, -10, 10.4, 6), "Staff workroom", -1.0, 10.0],
			[Rect2(18.4, -20, 5.6, 5.6), "Copy room", -1.0, 10.0],
			[Rect2(18.4, -14.4, 5.6, 6.4), "Meeting room", -1.0, 10.0],
			[Rect2(18.4, -8, 5.6, 4), "Resource store", -1.0, 10.0],
			[Rect2(-24, 0.4, 43, 3.6), "Hallway", -1.0, 10.0],
			[Rect2(19, -4, 5, 8), "Entrance lobby", -1.0, 10.0],
			[Rect2(-24, -4, 7.6, 4.4), "Girls' toilets", -1.0, 10.0],
			[Rect2(0.4, -4, 7.6, 4.4), "Boys' toilets", -1.0, 10.0],
			[Rect2(-13.6, -4, 5.6, 4.4), "Nurse", -1.0, 10.0],
			[Rect2(-8, -4, 5.6, 4.4), "Head teacher", -1.0, 10.0],
			[Rect2(8, -4, 3.6, 4.4), "Janitor", -1.0, 10.0],
			[Rect2(11.6, -4, 2.8, 4.4), "Staff corridor", -1.0, 10.0],
			[Rect2(14.4, -4, 4.6, 4.4), "School office", -1.0, 10.0],
			[Rect2(-18, 4, 17, 16), "Cafeteria", -1.0, 10.0],
			[Rect2(-24, 4, 6, 10.6), "Kitchen", -1.0, 10.0],
			[Rect2(-24, 14.6, 6, 5.4), "Pantry", -1.0, 10.0],
			[Rect2(-1, 4, 20, 16), "Gym", -1.0, 10.0],
			[Rect2(19, 4, 5, 6.4), "PE store", -1.0, 10.0],
			[Rect2(19, 10.4, 5, 9.6), "Changing room", -1.0, 10.0],
			[Rect2(-28, -28, 56, 56), "School yard", -1.0, 10.0],
		],
		"lights": lights,
	}


const METAL_SHELF := Color(0.45, 0.47, 0.5)


# ---------------------------------------------------------------- building

static var _lap_ms := 0


## Temporary build profiler (--build-profile): prints the time since the last lap.
static func _lap(label: String) -> void:
	if not OS.get_cmdline_user_args().has("--build-profile"):
		return
	var now := Time.get_ticks_msec()
	if label != "start":
		print("[PH] build lap: %-32s %5d ms" % [label, now - _lap_ms])
	_lap_ms = now


static var _build_id := 0 # the map being built or restyled (MapLight looks)


static func build(root: Node3D, map_id: int, night := false) -> Node3D:
	var d := _def(map_id)
	var map := Node3D.new()
	map.name = "Map"
	root.add_child(map)
	_lap("start")
	_build_id = map_id
	_environment(map, d, night)
	MapLife.begin(map, map_id)
	_lap("environment")
	var half: float = d["half"]
	var wall_h: float = d["wall_h"]
	var floor_kind := str(d.get("floor_mat", _default_floor_mat(map_id)))
	var wall_kind := str(d.get("wall_mat", _default_wall_mat(map_id)))

	WallLooks.begin(d, map_id, wall_kind)
	MapArt.begin()
	_solid(map, Vector3(0, -0.5, 0), Vector3(half * 2, 1, half * 2), d["floor_color"], floor_kind)
	for t in d["tints"]:
		if t.size() > 4 and str(t[4]) == "water" and MapLife.of(map) != null:
			continue # MapLife draws the real water there: two sheets that close flicker
		var ty: float = float(t[2]) if t.size() > 2 and not (t[2] is String) else 0.01
		var tt: float = float(t[3]) if t.size() > 3 else 0.02
		_floor_tint(map, t[0], t[1], ty, tt, _tint_mat(t))
	for ch in d.get("checker", []):
		_checker(map, ch[0], float(ch[1]), ch[2], ch[3], str(ch[4]) if ch.size() > 4 else "tile")
	for fm in d.get("floor_marks", []):
		_floor_tint(map, fm[0], fm[1], float(fm[2]) if fm.size() > 2 else 0.034, 0.012,
			str(fm[3]) if fm.size() > 3 else "painted_metal")

	_lap("floor + tints")
	var wall_color: Color = d["wall_color"]
	var boundary_h: float = float(d.get("boundary_h", wall_h))
	if bool(d.get("open_windows", false)):
		_build_boundary_walls(map, d, half, boundary_h, wall_color, wall_kind)
	else:
		_boundary_walls(map, half, boundary_h, wall_color, wall_kind, d.get("boundary_openings", []),
			d.get("boundary_style", {}))
	for w: Vector4 in d["walls"]:
		_solid(map, Vector3(w.x, wall_h / 2, w.y), Vector3(w.z, wall_h, w.w), wall_color, wall_kind)
	if d.has("wainscot_color"):
		_wall_trim(map, d)
	var life := MapLife.of(map)
	var covered := MapBoards.covered(d, map_id)
	covered.merge(MapFlavor.strip(d, map_id))
	var panel_no := -1
	for p in d.get("wall_panels", []):
		panel_no += 1
		if covered.has(panel_no): # the old bars and blank papers on a board that now has something to read
			continue
		var pk := str(p[3]) if p.size() > 3 else ""
		if pk == "clock": # hands that move (see _wall_clock)
			if life:
				life.clock(p[0], p[4], p[5])
		elif pk == "mirror": # a pane that shows the room, facing p[4]
			_visual_box(map, p[0], p[1], Color(0.62, 0.68, 0.7), "metal")
			_mirror(map, p[0], p[1], p[4])
		elif pk == "washing" and life:
			life.cloth(p[0], p[1], p[2])
		else:
			_visual_box(map, p[0], p[1], p[2], pk if pk != "washing" else "fabric")
	MapBoards.fill(map, d, map_id)
	MapArt.fill_frames(d, map_id)
	for ar in d.get("arts", []):
		MapArt.hang(map_id, ar[0], ar[1], ar[2], ar[3])
	for lp in d.get("lit_panels", []):
		var ls: Vector3 = lp[1]
		if life and ls.x * ls.y * ls.z < 0.0001: # status lights on racks and machines
			life.blink(lp[0], ls, lp[2])
			continue
		_lit_box(map, lp[0], lp[1], lp[2], float(lp[3]) if lp.size() > 3 else 1.2)
	for s in d.get("solids", []):
		_solid(map, s[0], s[1], s[2], str(s[3]) if s.size() > 3 else "")
		if (s[0] as Vector3).y - (s[1] as Vector3).y * 0.5 < 0.3:
			_furniture(map, s[1])
	for br in d.get("barriers", []):
		var body := StaticBody3D.new()
		body.collision_layer = PH.LAYER_WORLD
		body.collision_mask = 0
		body.position = br[0]
		var shape := BoxShape3D.new()
		shape.size = br[1]
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		map.add_child(body)
	for win in d.get("windows", []):
		# 4th value: bool = clear glazing (open_windows maps), int = sides (2 = framed both ways).
		var w4: Variant = win[3] if win.size() > 3 else null
		# Windows framed both ways sit in real wall holes (House, Supermarket): clear glass shows
		# the yard and car park instead of a pale frosted panel (quality pass 4).
		var clear_glass := (w4 is bool and bool(w4)) or (w4 is int and int(w4) >= 2)
		_window(map, win[0], win[1], float(win[2]), clear_glass, int(w4) if w4 is int else 1)
	if life:
		for fm2 in d.get("films", []):
			life.film(fm2[0], fm2[1], fm2[2])
	for hp in d.get("hoops", []):
		_hoop(map, hp[0], float(hp[1]))
	_lap("walls, panels, solids, windows")
	var foliage := Foliage.Builder.new()
	for tr in d.get("trees", []):
		_tree(map, tr[0], float(tr[1]), foliage)
	for bu in d.get("bushes", []):
		foliage.bush(bu[0], float(bu[1]))
	foliage.commit(map)
	_lap("foliage")
	for dw in d.get("doorways", []):
		if dw.size() > 3 and not bool(dw[3]):
			continue # the map draws its own trim (House interior doors stacked on two floors)
		_door_frame(map, dw[0], float(dw[1]), str(dw[2]), d, float(dw[5]) if dw.size() > 5 else 0.0)
	for rl in d.get("railings", []):
		_railing(map, rl[0], rl[1], rl[2])
	for bm in d.get("beams", []):
		_visual_box(map, bm[0], bm[1], bm[2], str(bm[3]) if bm.size() > 3 else "metal")

	for l in d.get("lights", []):
		var light := OmniLight3D.new()
		light.position = l[0]
		light.light_color = l[1]
		light.omni_range = float(l[2]) * (1.25 if night else 1.0)
		var night_scale := float(l[3]) if l.size() > 3 else 1.0
		light.light_energy = PH.NIGHT_LIGHT_ENERGY * night_scale if night else 1.5 * PH.GRAPHICS_LAMP_DAY_SCALE
		MapLight.place(light, map_id, night, light.position.y + MapLight.CEILING_GAP)
		map.add_child(light)
		if night:
			_lamp_fixture(map, l[0])
	for cl in d.get("ceiling_lights", []):
		_ceiling_lamp(map, cl[0], cl[1], float(cl[2]), float(cl[3]) if cl.size() > 3 else 1.25, night)
	for hl in d.get("hang_lights", []):
		_hang_lamp(map, hl[0], hl[1], float(hl[2]), float(hl[3]), night, float(hl[4]) if hl.size() > 4 else 4.1)
	if night:
		_night_lamps(map, d)

	for pf: Dictionary in d.get("platforms", []):
		var pr: Vector4 = pf["r"]
		_solid(map, Vector3(pr.x, float(pf["y"]), pr.y), Vector3(pr.z, float(pf.get("t", 0.3)), pr.w),
			pf.get("color", Color(0.5, 0.4, 0.3)), str(pf.get("mat", "")))
	for rp: Dictionary in d.get("ramps", []):
		_ramp(map, rp["pos"], rp["size"], rp.get("rot", Vector3.ZERO), rp.get("color", Color(0.5, 0.4, 0.3)),
			str(rp.get("mat", "")))

	_lap("doors, lights, platforms")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d["seed"])
	var n := 0
	var occupied: Array = [] # [Vector2 pos, radius] circles or Rect2 areas
	for b: Dictionary in d["blocks"]:
		var r: Vector4 = b["r"]
		var h: float = b["h"]
		_solid(map, Vector3(r.x, h / 2, r.y), Vector3(r.z, h, r.w), b.get("color", Color(0.4, 0.32, 0.25)),
			str(b.get("mat", "")))
		_furniture(map, Vector3(r.z, h, r.w))
		occupied.append(Rect2(r.x - r.z / 2, r.y - r.w / 2, r.z, r.w))
		# Decoys on top of the block.
		if b.has("top"):
			var top_ids: Array = b["top"] + d.get("extra_top", [])
			var rect := Rect2(r.x - r.z / 2, r.y - r.w / 2, r.z, r.w)
			n += _scatter(map, rng, rect, h, int(b.get("n", 1)), top_ids, [], n, 0.05)
	# Round tree trunks / shrubs are built by _tree and _bush, so their footprints are
	# listed separately to keep floor decoys out of them.
	var ps: Vector3 = d["prop_spawn"]
	var hs: Vector3 = d["hunter_spawn"]
	occupied.append([Vector2(ps.x, ps.z), 4.0])
	occupied.append([Vector2(hs.x, hs.z), 4.0])
	var upper_occupied: Array = [] # separate list: the upper floor may overlap lower rooms
	for sb in d.get("scatter_blockers", []): # [centre, radius, floor_y?]: upper-floor spots too
		var on_upper: bool = sb.size() > 2 and float(sb[2]) > 1.0
		(upper_occupied if on_upper else occupied).append([sb[0], float(sb[1])])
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
	_lap("blocks + fixed decoys")
	_add_shelf_stock(map, d.get("shelf_dressing", []))
	_add_set_dressing(map, d.get("set_dressing", []))
	var wall_short: Array = [] # [rect, y, missing, ids]: placed by the anchored floor pass below
	if d.has("wall_clutter"):
		var boxes := _solid_boxes(d)
		for dr in d.get("set_dressing", []) + d.get("shelf_dressing", []):
			var dp: Vector3 = dr[1]
			if dp.y < 0.5:
				var ds := PropLibrary.size(int(dr[0]))
				occupied.append([Vector2(dp.x, dp.z), maxf(ds.x, ds.z) * 0.5])
		var wall_want := 0
		var wall_n := n
		for wc in d["wall_clutter"]:
			var wy := float(wc[3]) if wc.size() > 3 else 0.0
			wall_want += int(wc[1])
			var got := _wall_scatter(map, rng, wc[0], wy, int(wc[1]), wc[2],
				upper_occupied if wy > 1.0 else occupied, boxes, d, n)
			n += got
			if got < int(wc[1]):
				var extra := _wall_scatter(map, rng, wc[0], wy, int(wc[1]) - got, wc[2],
					upper_occupied if wy > 1.0 else occupied, boxes, d, n, true)
				n += extra
				if got + extra < int(wc[1]):
					wall_short.append([wc[0], wy, int(wc[1]) - got - extra, wc[2]])
		print("[PH] wall clutter: %d of %d placed" % [n - wall_n, wall_want])
	# Floor decoys stand near walls, furniture or other decoys, backs to them (map pass 3:
	# fully random spots and yaws made rooms look like the props had been thrown in).
	var anchor_boxes := _solid_boxes(d)
	for room in d.get("rooms", []): # the House has no scatter rooms since the prop rework
		n += _room_scatter(map, rng, room[0], 0.0, room[1], room[2], occupied, anchor_boxes, d, n)
	for room in d.get("upper_rooms", []):
		n += _room_scatter(map, rng, room[0], float(room[3]), room[1], room[2], upper_occupied, anchor_boxes, d, n)
	# Wall props with no free wall left (doors, counters, a parked car) stand by furniture instead,
	# so busy rooms keep the hiding spots they were designed with.
	# Only smaller props: a vending machine, coat rack or bookshelf out on the floor looks wrong.
	var wall_only := {}
	for wn: String in MapDressing.WALL_FACING:
		wall_only[PropLibrary.id_of(wn)] = true
	for ws: Array in wall_short:
		var wsy: float = ws[1]
		var small: Array = []
		for wid in ws[3]:
			if not wall_only.has(int(wid)) and PropLibrary.size(int(wid)).y <= 1.3:
				small.append(wid)
		if small.is_empty():
			continue
		n += _room_scatter(map, rng, ws[0], wsy, int(ws[2]), small, upper_occupied if wsy > 1.0 else occupied,
			anchor_boxes, d, n)
	n += _twin_pass(map, rng, d, occupied, upper_occupied, anchor_boxes, n)
	for sg in d.get("signs", []):
		_sign(map, sg[0], float(sg[1]), str(sg[2]), float(sg[3]), sg[4], _sign_stands_free(d, anchor_boxes, sg[0], float(sg[1])),
			_sign_on_rods(d, sg[0], float(sg[1]), float(sg[3])))
	_lap("scatter + signs")
	_zguard_pass(map)
	MapFlavor.build(map, d, map_id)
	MapDetail.dress(map, d, map_id)
	MapArt.commit(map)
	WallLooks.floor_dirt(map, d, map_id)
	var zg := MapDetail.zguard
	print("[PH] z-fighting guard: %d boxes, %d relaxed, %d unresolved" % [zg.boxes.size(), zg.relaxed, zg.unresolved])
	MapDetail.zguard = null
	_lap("detail + z-fighting guard")
	MapLight.finish(map, d, map_id)
	MapLife.finish(map, d, map_id)
	if night:
		MapWeather.lamps(map, d)
	_lap("lamps, grass, hedges")
	return map


## Z-fighting guard pass (1.19.1, see MapDetail.ZGuard): grows every map box mesh (not props,
## not look-alikes) by a few millimetres so no two share a face plane. Structure (boxes under a
## collision body) first, then visual-only decoration, which always ends up in front; the
## Batch details built next by MapDetail.dress use the same guard.
static func _zguard_pass(map: Node3D) -> void:
	MapDetail.zguard = MapDetail.ZGuard.new()
	var found: Array = [] # [MeshInstance3D, Transform3D in map space, structure?]
	var flat: Array = [] # AABBs of floor planes and sign text: nothing grows through them
	_zguard_collect(map, Transform3D(), found, flat)
	for bb: AABB in flat + MapArt.held:
		MapDetail.zguard.hold(bb)
	for want_structure in [true, false]:
		for e: Array in found:
			if bool(e[2]) != want_structure:
				continue
			var mi: MeshInstance3D = e[0]
			var xf: Transform3D = e[1]
			var mesh := mi.mesh as BoxMesh
			var bb: AABB = xf * mesh.get_aabb()
			var lv := MapDetail.zguard.pick(bb, 0 if want_structure else 4, not want_structure)
			if lv == 0:
				continue
			var g := lv * MapDetail.ZGuard.STEP
			var grown := mesh.duplicate() as BoxMesh
			var sz := grown.size
			for i in 3:
				sz[i] += 2.0 * g / maxf(xf.basis[i].length(), 0.0001)
			grown.size = sz
			mi.mesh = grown


static func _zguard_collect(n: Node, xf: Transform3D, out: Array, flat: Array) -> void:
	for c in n.get_children():
		if c.is_in_group("decoy") or c.is_in_group("lookalike") or c.is_in_group("shelf_stock") 				or c.is_in_group("set_dressing") or not (c is Node3D):
			continue
		var cx := xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			# a box turned off the right angles gets its (larger) world AABB: a cautious fit
			out.append([c, cx, c.get_parent() is CollisionObject3D])
		elif c is MeshInstance3D and ((c as MeshInstance3D).mesh is PlaneMesh or (c as MeshInstance3D).mesh is QuadMesh):
			flat.append(cx * (c as MeshInstance3D).mesh.get_aabb())
		elif c is Label3D: # sign text stands a centimetre off its board
			flat.append(cx * AABB(Vector3(-0.4, -0.15, 0.0), Vector3(0.8, 0.3, 0.0)))
		_zguard_collect(c, cx, out, flat)


## Fake props that never get an automatic twin: fixtures a room has one of (a second stove or
## car looks wrong), wall units (they need a free wall, see `_wall_scatter`) and anything big.
const TWIN_SKIP := ["Car", "Stove", "Fridge", "Freezer", "Kitchen Sink", "Bathtub", "Upright Piano", "Bed",
	"Dining Table", "Forklift", "Server Rack", "Copier", "TV", "Trophy Cabinet", "Vending Machine",
	"Dumpster", "Water Fountain", "Arcade Cabinet", "Toilet", "Sink", "Cash Register", "Couch",
	"Pallet Jack", "Workbench", "Barbecue", "Picnic Table", "Rug", "Globe", "Microscope", "Coffee Table"]
## A fake prop with no copy of its type within this distance gets one beside it (polish pass
## 1.15.0: 7-24% of each map's props were "the odd one out", easy picks for a hunter).
const TWIN_RADIUS := 8.0
const TWIN_LANE := 1.1 # free floor a twin keeps from every wall, prop and fixture but its original


## Gives every lone fake prop a look-alike: a copy right beside it (or a hunter lane away) on the same floor or
## surface, turned a little differently, clear of walls, doorways and other props. Fixtures in
## TWIN_SKIP, big props and wall units are left alone. Returns how many twins were placed.
static func _twin_pass(map: Node3D, rng: RandomNumberGenerator, d: Dictionary, occupied: Array,
		upper_occupied: Array, boxes: Array, first_index: int) -> int:
	if OS.get_cmdline_user_args().has("--no-twins"): # debug: compare audits without the pass
		return 0
	var skip := {}
	for nm: String in TWIN_SKIP + MapDressing.WALL_FACING:
		skip[PropLibrary.id_of(nm)] = true
	var by_type := {} # id -> Array of Vector3
	var all: Array = [] # [id, pos, yaw]
	for c in map.get_children():
		if c is StaticBody3D and c.has_meta("prop_id") and c.is_in_group("decoy"):
			var id := int(c.get_meta("prop_id"))
			var p: Vector3 = (c as Node3D).position
			all.append([id, p, (c as Node3D).rotation.y])
			if not by_type.has(id):
				by_type[id] = []
			(by_type[id] as Array).append(p)
	for nm: String in ["Fire Extinguisher", "Hydrant"]: # dotted about on purpose: a pair looked wrong
		if (by_type.get(PropLibrary.id_of(nm), []) as Array).size() >= 4:
			skip[PropLibrary.id_of(nm)] = true
	var doors: Array = d.get("doorways", []) + d.get("gaps", [])
	var placed := 0
	for e: Array in all:
		var id: int = e[0]
		if skip.has(id):
			continue
		var s := PropLibrary.size(id)
		if s.y > 1.5 or s.x * s.z > 1.6:
			continue
		var pos: Vector3 = e[1]
		var lone := true
		for q: Vector3 in by_type[id]:
			if q != pos and q.distance_to(pos) <= TWIN_RADIUS:
				lone = false
				break
		if not lone:
			continue
		if _small_room(d, pos):
			continue # a phone booth or WC has no floor to spare: a twin walled hunters out of one
		var occ: Array = upper_occupied if pos.y > 1.0 else occupied
		var radius := Vector2(s.x, s.z).length() * 0.5
		var on_ground := pos.y < 0.05
		var start := rng.randf() * TAU
		var spot := Vector2.INF
		for ring: float in [0.08, 0.2, TWIN_LANE + 0.05]: # touching the original, or a full lane apart
			for k in 12:
				var ang := start + TAU * k / 12.0
				var c2 := Vector2(pos.x, pos.z) + Vector2(cos(ang), sin(ang)) * (radius * 2.0 + ring)
				if not _twin_spot_ok(c2, pos.y, s, radius, on_ground, occ, boxes, d, doors, Vector2(pos.x, pos.z)):
					continue
				spot = c2
				break
			if spot != Vector2.INF:
				break
		if spot == Vector2.INF:
			continue
		var yaw: float = float(e[2]) + rng.randf_range(-0.6, 0.6)
		var at := Vector3(spot.x, pos.y, spot.y)
		occ.append([spot, radius])
		(by_type[id] as Array).append(at)
		_decoy(map, id, at, yaw, first_index + placed)
		placed += 1
	print("[PH] twin pass: %d look-alikes added" % placed)
	return placed


## True when `pos` is inside a named room under 9 m2 (first match, as `room_at`).
static func _small_room(d: Dictionary, pos: Vector3) -> bool:
	for r in d.get("room_names", []):
		var rect: Rect2 = r[0]
		if rect.has_point(Vector2(pos.x, pos.z)) and pos.y + 0.3 >= float(r[2]) and pos.y + 0.3 < float(r[3]):
			return rect.get_area() < 9.0
	return false


static func _twin_spot_ok(c: Vector2, y: float, s: Vector3, radius: float, on_ground: bool, occ: Array,
		boxes: Array, d: Dictionary, doors: Array, origin: Vector2) -> bool:
	# Overlap with other props: the original itself is in `occ`, so allow touching it only.
	for o in occ:
		if o is Rect2:
			if (o as Rect2).grow(radius + 0.3).has_point(c):
				return false
			continue
		var op: Vector2 = o[0]
		var gap := c.distance_to(op) - radius - float(o[1])
		# Beside its original; anything else stays a full hunter lane (1.1 m) away, so a twin
		# never turns a walkable gap into a prop-only squeeze (Office records room, 1.15.0).
		if gap < (0.05 if op == origin else TWIN_LANE):
			return false
	# Same for walls and furniture: touching (back to the wall) is fine, a gap a hunter cannot
	# pass is not.
	for k in 8:
		var dv := Vector2.from_angle(TAU * k / 8.0)
		var t := radius + 0.2
		while t < radius + TWIN_LANE:
			if _blocked(boxes, d, c + dv * t, y + 0.2, y + 1.6):
				return false
			t += 0.15
	for g: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var gp := c + g * radius * 0.7
		if _blocked(boxes, d, gp, y + 0.05, y + maxf(s.y, 0.3)):
			return false
		# something to stand on: the ground, or the same floor/counter the original stands on
		if not on_ground and not _blocked(boxes, d, gp, y - 0.12, y - 0.01):
			return false
	for dw in doors:
		if c.distance_to(dw[0]) < float(dw[1]) * 0.5 + radius + 1.0:
			return false
	for tr in d.get("trees", []) + d.get("bushes", []): # trunks and shrubs are not in `boxes`
		var tp: Vector3 = tr[0]
		if c.distance_to(Vector2(tp.x, tp.z)) < radius + 0.8:
			return false
	return true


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
		# Square to the furniture with a little play, not spun to any angle.
		var yaw := float(rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.2, 0.2)
		if not _free(occupied, pos, radius):
			continue
		occupied.append([pos, radius])
		_decoy(map, id, Vector3(pos.x, y, pos.y), yaw, first_index + placed)
		placed += 1
	return placed


## Floor decoys for a room: each placement samples candidate spots and keeps the one
## closest to something it can belong to (a wall, furniture or another decoy, within
## ANCHOR_REACH), then turns its back to that anchor with a few degrees of play. Doorways
## keep 1 m clear. Falls back to the nearest-anchored valid spot so counts stay stable.
const ANCHOR_REACH := 1.6
static func _room_scatter(map: Node3D, rng: RandomNumberGenerator, rect: Rect2, y: float, want: int,
		ids: Array, occupied: Array, boxes: Array, d: Dictionary, first_index: int) -> int:
	var placed := 0
	var doors: Array = d.get("doorways", []) + d.get("gaps", [])
	var dirs: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
	# Indoors a prop belongs against a wall or furniture; only open parks (no walls) may
	# group props around each other (picnic gear by the tables, toys by the play kit).
	var outdoor := (d["walls"] as Array).is_empty()
	var reach := ANCHOR_REACH if outdoor else 1.0
	var rounds := 0
	while placed < want and rounds < want * 6:
		rounds += 1
		var id: int = ids[rng.randi() % ids.size()]
		var s := PropLibrary.size(id)
		var radius := Vector2(s.x, s.z).length() * 0.5
		var margin := minf(radius + 0.15, minf(rect.size.x, rect.size.y) * 0.5 - 0.01)
		var best := Vector2.INF
		var best_dist := INF
		var best_dir := Vector2.ZERO
		for c in 14:
			var pos := Vector2(
				rng.randf_range(rect.position.x + margin, rect.end.x - margin),
				rng.randf_range(rect.position.y + margin, rect.end.y - margin))
			if not _free(occupied, pos, radius):
				continue
			var clear := true
			for g: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				if _blocked(boxes, d, pos + g * radius * 0.7, y + 0.05, y + maxf(s.y, 0.3)):
					clear = false
					break
			if not clear:
				continue
			for dw in doors:
				if pos.distance_to(dw[0]) < float(dw[1]) * 0.5 + radius + 1.0:
					clear = false
			if not clear:
				continue
			# nearest anchor: a solid face in one of the four room directions...
			var dist := INF
			var dir := Vector2.ZERO
			for dv: Vector2 in dirs:
				var k := radius
				while k <= radius + reach:
					if _blocked(boxes, d, pos + dv * k, y + 0.1, y + 1.0):
						if k - radius < dist:
							dist = k - radius
							dir = dv
						break
					k += 0.12
			# ...or another decoy (props gather in groups instead of standing alone)
			for o in occupied:
				if outdoor and o is Array and (o as Array).size() == 2:
					var gap: float = pos.distance_to(o[0]) - radius - float(o[1])
					if gap < dist:
						dist = gap
						dir = ((o[0] as Vector2) - pos).normalized()
			if dist < best_dist:
				best_dist = dist
				best = pos
				best_dir = dir
		if best == Vector2.INF:
			continue
		if best_dist > reach and rounds < want * 3:
			continue # nothing to belong to here yet: try again, accept a loner only late
		var yaw := rng.randf_range(-0.12, 0.12)
		if best_dir != Vector2.ZERO:
			var away := -best_dir
			if absf(away.x) > absf(away.y):
				away = Vector2(signf(away.x), 0)
			else:
				away = Vector2(0, signf(away.y))
			yaw += atan2(away.x, away.y)
		occupied.append([best, radius])
		_decoy(map, id, Vector3(best.x, y, best.y), yaw, first_index + placed)
		placed += 1
	return placed


## Prop ids for a list of prop names (map defs name the props they add, so ids never matter).
static func _ids(names: Array) -> Array:
	var out: Array = []
	for n in names:
		out.append(PropLibrary.id_of(str(n)))
	return out


## Every collision box the map builds, as [centre Vector3, size Vector3] (walls, solids,
## barriers, blocks, platforms); ramps as their bounding box. Used by `_wall_scatter`.
static func _solid_boxes(d: Dictionary) -> Array:
	var out: Array = []
	var wall_h: float = d["wall_h"]
	for w: Vector4 in d["walls"]:
		out.append([Vector3(w.x, wall_h * 0.5, w.y), Vector3(w.z, wall_h, w.w)])
	for s in d.get("solids", []):
		out.append([s[0], s[1]])
	for br in d.get("barriers", []):
		out.append([br[0], br[1]])
	for b: Dictionary in d["blocks"]:
		var r: Vector4 = b["r"]
		out.append([Vector3(r.x, float(b["h"]) * 0.5, r.y), Vector3(r.z, float(b["h"]), r.w)])
	for pf: Dictionary in d.get("platforms", []):
		var pr: Vector4 = pf["r"]
		out.append([Vector3(pr.x, float(pf["y"]), pr.y), Vector3(pr.z, float(pf.get("t", 0.3)), pr.w)])
	for rp: Dictionary in d.get("ramps", []):
		var rs: Vector3 = rp["size"]
		var rb := Basis.from_euler((rp.get("rot", Vector3.ZERO) as Vector3) * (PI / 180.0))
		var box := AABB(rb * (rs * -0.5), Vector3.ZERO)
		for cx: float in [-0.5, 0.5]:
			for cy: float in [-0.5, 0.5]:
				for cz: float in [-0.5, 0.5]:
					box = box.expand(rb * Vector3(rs.x * cx, rs.y * cy, rs.z * cz))
		out.append([(rp["pos"] as Vector3) + box.get_center(), box.size])
	return out


## True when the floor point `p` is inside something solid between heights y0 and y1
## (a box from `_solid_boxes`, or the outer shell outside an opening).
static func _blocked(boxes: Array, d: Dictionary, p: Vector2, y0: float, y1: float) -> bool:
	var half: float = d["half"]
	if absf(p.x) >= half - 0.02 or absf(p.y) >= half - 0.02:
		for c in d.get("boundary_openings", []):
			var side := str(c[0])
			var along := p.x if side == "north" or side == "south" else p.y
			if absf(along - float(c[1])) < float(c[2]) * 0.5 and float(c[3]) < y1:
				return false
		return true
	for b in boxes:
		var c: Vector3 = b[0]
		var s: Vector3 = b[1]
		if c.y + s.y * 0.5 < y0 or c.y - s.y * 0.5 > y1:
			continue
		if absf(p.x - c.x) <= s.x * 0.5 and absf(p.y - c.z) <= s.z * 0.5:
			return true
	return false


## Lines the walls of `rect` with up to `want` decoys: each one stands with its back
## against a real wall (the whole back and 1 m either side must be wall, so it never
## narrows a doorway or opening), faces into the room, keeps 1.3 m of floor clear in
## front of it, and never overlaps walls, furniture, other decoys or dressing.
## Map defs list these as "wall_clutter": [[Rect2, want, ids(, floor y)]].
static func _wall_scatter(map: Node3D, rng: RandomNumberGenerator, rect: Rect2, y: float, want: int,
		ids: Array, occupied: Array, boxes: Array, d: Dictionary, first_index: int, relax := false) -> int:
	var placed := 0
	var tries := 0
	# relax (second pass for what did not fit): short wall stretches between doors and
	# corners are fine as long as the prop's own back is on wall and 1 m stays clear.
	var side_wall := 0.25 if relax else 1.0
	var front_clear := 1.0 if relax else 1.3
	var door_clear := 0.6 if relax else 0.9
	var doors: Array = d.get("doorways", []) + d.get("gaps", [])
	while placed < want and tries < want * 80:
		tries += 1
		var id: int = ids[rng.randi() % ids.size()]
		var s := PropLibrary.size(id)
		var hw := s.x * 0.5
		var hd := s.z * 0.5
		var nrm: Vector2
		var start: Vector2
		var tng: Vector2
		var length: float
		match rng.randi() % 4:
			0:
				nrm = Vector2(0, 1); tng = Vector2(1, 0); start = rect.position; length = rect.size.x
			1:
				nrm = Vector2(0, -1); tng = Vector2(1, 0); start = Vector2(rect.position.x, rect.end.y); length = rect.size.x
			2:
				nrm = Vector2(1, 0); tng = Vector2(0, 1); start = rect.position; length = rect.size.y
			_:
				nrm = Vector2(-1, 0); tng = Vector2(0, 1); start = Vector2(rect.end.x, rect.position.y); length = rect.size.y
		if length < s.x + 0.4:
			continue
		var edge := start + tng * rng.randf_range(hw + 0.2, length - hw - 0.2)
		# March outward from just inside the room to find the wall face.
		var face := INF
		var k := -0.8
		while k <= 1.4:
			if _blocked(boxes, d, edge - nrm * k, y + 0.4, y + 1.8):
				face = k
				break
			k += 0.05
		if face == INF:
			continue
		var centre := edge + nrm * (hd + 0.06 - face)
		var behind := centre - nrm * (hd + 0.15)
		var ok := true
		for f: float in [-1.0, 0.0, 1.0]:
			if not _blocked(boxes, d, behind + tng * (f * hw * 0.9), y + 0.4, y + 1.8):
				ok = false
		for f: float in [-1.0, 1.0]:
			if not _blocked(boxes, d, behind + tng * (f * (hw + side_wall)), y + 0.4, y + 1.8):
				ok = false
		if not ok:
			continue
		for gx: float in [-0.85, 0.0, 0.85]:
			for gz: float in [-0.85, 0.0, 0.85]:
				if _blocked(boxes, d, centre + tng * (gx * hw) + nrm * (gz * hd), y + 0.05, y + s.y):
					ok = false
		if not ok or _blocked(boxes, d, centre + nrm * (hd + front_clear), y + 0.05, y + 1.6):
			continue
		var radius := maxf(hw, hd) * 0.9
		for dw in doors:
			if centre.distance_to(dw[0]) < float(dw[1]) * 0.5 + radius + door_clear:
				ok = false
		if not ok or not _free(occupied, centre, radius):
			continue
		occupied.append([centre, radius])
		_decoy(map, id, Vector3(centre.x, y, centre.y), atan2(nrm.x, nrm.y), first_index + placed)
		placed += 1
	return placed


## Fills one shelf board from z0 to z1 with closely spaced static stock, skipping the
## real decoys already on that board (their z and half-width are in `avoid`).
static func _shelf_row(out: Array, ids: Array, x: float, y: float, yaw: float,
		z0: float, z1: float, avoid: Array) -> void:
	var z := z0
	var i := 0
	while z < z1:
		var id: int = int(ids[(i / 3) % ids.size()])
		var half: float = PropLibrary.size(id).x * 0.5
		var center := z + half
		if center + half > z1:
			break
		var blocked := false
		for a: Array in avoid:
			if absf(center - float(a[0])) < half + float(a[1]) + 0.06:
				blocked = true
				break
		if blocked:
			z += 0.18
			i += 1
			continue
		out.append([id, Vector3(x, y, center), yaw])
		z = center + half + 0.14
		i += 1


static func lobby_spawn(map_id: int, i: int) -> Vector3:
	return prop_spawn_at(_def(map_id)["prop_spawn"], i)


## Default hunting time on this map (the host's automatic hunt time starts from it).
static func hunt_time(map_id: int) -> float:
	return float(_def(map_id).get("hunt_time", PH.HUNT_TIME))


## The map's round spawn pairs, [[prop centre, hunter centre], ...] (1.18.0): the def's
## "spawn_pairs", or else its main pair. A round picks one (game.gd); tools/spawn_check.gd checks
## them all. The lobby always uses the main prop_spawn.
static func spawn_pairs(map_id: int) -> Array:
	var d := _def(map_id)
	if d.has("spawn_pairs"):
		return d["spawn_pairs"]
	return [[d["prop_spawn"], d["hunter_spawn"]]]


static func prop_spawn(map_id: int, i: int, pair := 0) -> Vector3:
	var pairs := spawn_pairs(map_id)
	return prop_spawn_at(pairs[clampi(pair, 0, pairs.size() - 1)][0], i)


static func hunter_spawn(map_id: int, i: int, pair := 0) -> Vector3:
	var pairs := spawn_pairs(map_id)
	return hunter_spawn_at(pairs[clampi(pair, 0, pairs.size() - 1)][1], i)


## Prop spots: two rings around the centre (8 at 2 m, then 8 at 3.5 m).
static func prop_spawn_at(center: Vector3, i: int) -> Vector3:
	var a := i * TAU / 8.0
	return center + Vector3(cos(a), 0, sin(a)) * (2.0 + floori(i / 8.0) * 1.5)


## Hunter spots: rows of three, 1.5 m apart.
static func hunter_spawn_at(center: Vector3, i: int) -> Vector3:
	return center + Vector3((i % 3) * 1.5 - 1.5, 0, floori(i / 3.0) * 1.5)


static var _spawn_shape: CapsuleShape3D


## Server (and tools/spawn_check.gd): `count` free standing spots around a spawn centre on the built
## map - the usual ring/grid first, then wider circles - each with floor at the centre's level, room
## for a standing player, a clear line from the centre (never through a wall) and 1.1 m from the
## others. Spots are feet + 1 m, like the map defs. Short of room, the plain pattern fills the rest.
static func spawn_spots(space: PhysicsDirectSpaceState3D, center: Vector3, count: int, hunters: bool, pad := true) -> Array:
	if _spawn_shape == null:
		_spawn_shape = CapsuleShape3D.new()
		_spawn_shape.radius = 0.4
		_spawn_shape.height = 1.8
	var tries: Array = []
	for i in 16 if not hunters else 9:
		tries.append(hunter_spawn_at(center, i) if hunters else prop_spawn_at(center, i))
	for r: float in [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0]:
		for i in 12:
			var a := (i + 0.5 * (int(r) % 2)) * TAU / 12.0
			tries.append(center + Vector3(cos(a), 0, sin(a)) * r)
	var floor0 := center.y - 1.0
	var out: Array = []
	for t: Vector3 in tries:
		if out.size() >= count:
			break
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(t + Vector3.UP * 0.5, t + Vector3.DOWN * 1.6, PH.LAYER_WORLD))
		if hit.is_empty():
			continue
		var fy: float = (hit["position"] as Vector3).y
		if absf(fy - floor0) > 0.45:
			continue # another level (a deck, a table top, a step down)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _spawn_shape
		q.transform = Transform3D(Basis.IDENTITY, Vector3(t.x, fy + 0.96, t.z))
		q.collision_mask = PH.LAYER_WORLD
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var spot := Vector3(t.x, fy + 1.0, t.z)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(center + Vector3.UP * 0.1, spot + Vector3.UP * 0.1, PH.LAYER_WORLD)).is_empty():
			continue # through a wall or furniture: another room, or behind a shelf
		var crowded := false
		for o: Vector3 in out:
			if Vector2(o.x - spot.x, o.z - spot.z).length() < 1.1:
				crowded = true
				break
		if not crowded:
			out.append(spot)
	var k := 0
	while pad and out.size() < count: # no room left: the plain pattern (players may nudge each other apart)
		out.append(hunter_spawn_at(center, k) if hunters else prop_spawn_at(center, k))
		k += 1
	return out


## Which way to look from a spawn spot (feet + 1 m): into the room, not at the wall in front of your nose. One of the good
## directions, not always the same. A prop's camera hangs `behind` metres behind it: that one wants room too, not a wall
## along its side.
static func open_yaw(space: PhysicsDirectSpaceState3D, spot: Vector3, behind := 0.0) -> float:
	var free: Array[float] = []
	for i in 24:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var eye := spot + Vector3.UP * 0.62
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + dir * 16.0, PH.LAYER_WORLD))
		free.append(16.0 if hit.is_empty() else eye.distance_to(hit["position"]))
	var scores: Array[float] = []
	for i in 24: # what the whole picture shows, and nothing close in the middle of it
		var sum := 0.0
		for k in range(-2, 3):
			sum += free[posmod(i + k, 24)]
		scores.append(sum / 5.0 + minf(free[i], minf(free[posmod(i - 1, 24)], free[(i + 1) % 24])))
		if behind > 0.0:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
			var eye := spot + Vector3.UP * 0.4
			var back := _clear(space, eye, -dir, behind)
			var cam := eye - dir * maxf(back - 0.25, 0.0)
			var room := 0.0
			for a: float in [-52.0, -36.0, -18.0, 18.0, 36.0, 52.0]:
				room += _clear(space, cam, dir.rotated(Vector3.UP, deg_to_rad(a)), 2.5) / 2.5 / 6.0
			scores[i] *= pow(room, 1.5) * (0.5 + 0.5 * back / behind)
	var top: float = scores.max()
	var good: Array = range(24).filter(func(i: int) -> bool: return scores[i] >= top * 0.85)
	return TAU * int(good.pick_random()) / 24.0


static func _clear(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, far: float) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * far, PH.LAYER_WORLD))
	return far if hit.is_empty() else from.distance_to(hit["position"])


## How many free spots spawn_spots finds without padding (tools/spawn_check.gd).
static func spawn_room(space: PhysicsDirectSpaceState3D, center: Vector3, want: int, hunters: bool) -> int:
	return spawn_spots(space, center, want, hunters, false).size()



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


## Current player quality (0 low, 1 medium, 2 high); safe in preview tools with no autoloads.
static func _gfx_quality() -> int:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var n := (loop as SceneTree).root.get_node_or_null("Settings")
		if n != null:
			return clampi(int(n.get("graphics_quality")), 0, 2)
	return 1


static func _environment(map: Node3D, d: Dictionary, night := false) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0 # restyled per map/time in _style_environment
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Filmic ACES keeps highlights from blowing out (the old FILMIC curve washed walls out).
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = PH.GRAPHICS_EXPOSURE_DAY
	env.tonemap_white = 1.2
	var q := _gfx_quality()
	env.ssao_enabled = q >= 1
	if q >= 1:
		env.ssao_radius = 0.9 if q == 1 else 1.25
		env.ssao_intensity = 1.7 if q == 1 else 2.2
		env.ssao_power = 1.8
		env.ssao_detail = 0.4 if q == 1 else 0.6
		env.ssao_light_affect = 0.12
	# Screen-space bounce light on High: floors tint the walls and corners fill in softly.
	env.ssil_enabled = q >= 2
	if q >= 2:
		env.ssil_radius = 3.0
		env.ssil_intensity = 0.8
		env.ssil_sharpness = 0.98
		env.ssil_normal_rejection = 1.0
	env.glow_enabled = q >= 1
	if q >= 1:
		env.glow_intensity = 0.35
		env.glow_strength = 1.0
		env.glow_bloom = 0.04
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_hdr_threshold = 1.25
		env.glow_hdr_scale = 1.6
		for i in range(1, 8):
			env.set("glow_levels/%d" % i, 0.0)
		if q >= 2:
			env.set("glow_levels/2", 0.15)
			env.set("glow_levels/3", 0.7)
			env.set("glow_levels/4", 0.4)
			env.set("glow_levels/5", 0.35)
			env.set("glow_levels/6", 0.18)
		else:
			env.set("glow_levels/3", 0.5)
			env.set("glow_levels/4", 0.2)
			env.set("glow_levels/5", 0.28)
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	map.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	# Soft, long-range sun shadows; Low uses one cheap orthogonal split.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q >= 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0 if q >= 2 else (70.0 if q >= 1 else 45.0)
	sun.directional_shadow_split_1 = 0.1
	sun.directional_shadow_split_2 = 0.25
	sun.directional_shadow_split_3 = 0.55
	sun.directional_shadow_blend_splits = q >= 2
	sun.shadow_blur = 1.6 if q >= 2 else (0.8 if q >= 1 else 0.0)
	sun.light_angular_distance = 0.7 if q >= 2 else (0.35 if q >= 1 else 0.0)
	sun.shadow_bias = 0.1
	sun.shadow_normal_bias = 2.0
	map.add_child(sun)
	_style_environment(env, sky_mat, sun, d, night, PH.WEATHER_OFF)
	MapSky.make(map)
	MapSky.style(map, d, night, PH.WEATHER_OFF)


## Sky, sun, fog and glow for a map at night and/or in rain or snow. Called at build time and
## again live when the host changes the weather, so the grey sky needs no map rebuild.
static func _style_environment(env: Environment, sky_mat: ProceduralSkyMaterial, sun: DirectionalLight3D,
		d: Dictionary, night: bool, weather: int) -> void:
	var top: Color = d["sky_top"]
	var horizon: Color = d["sky_horizon"]
	var ground_horizon := horizon
	var sky_energy := 1.0
	var ground_energy := 1.0
	var glow := PH.GRAPHICS_GLOW_DAY
	var glow_threshold := 1.25
	var exposure := PH.GRAPHICS_EXPOSURE_DAY
	var fog_color := Color(0, 0, 0, 0)
	var fog_density := 0.0
	var sun_rot: Vector3 = d["sun_rot"]
	var sun_color: Color = d["sun_color"]
	var sun_energy := 1.1
	if night:
		top = Color(0.03, 0.045, 0.12) # (1.27.0: a moonlit night; outside it was close to black)
		horizon = Color(0.13, 0.18, 0.33)
		ground_horizon = Color(0.05, 0.07, 0.14)
		sky_energy = 0.6
		ground_energy = 0.4
		glow = PH.GRAPHICS_GLOW_NIGHT
		glow_threshold = 1.15
		exposure = PH.GRAPHICS_EXPOSURE_NIGHT
		fog_color = Color(0.08, 0.11, 0.2) # thin blue haze so the dark corners still read as depth
		fog_density = 0.004
		sun_rot = MapLight.MOON
		sun_color = Color(0.6, 0.72, 1.0)
		sun_energy = PH.MOONLIGHT
	if weather != PH.WEATHER_OFF: # grey, wet sky and a dimmer sun
		top = top.lerp(PH.WEATHER_SKY_GREY, PH.WEATHER_SKY_BLEND).darkened(0.12)
		horizon = horizon.lerp(PH.WEATHER_SKY_GREY, PH.WEATHER_SKY_BLEND)
		ground_horizon = ground_horizon.lerp(PH.WEATHER_SKY_GREY, PH.WEATHER_SKY_BLEND)
		sky_energy *= 0.72
		ground_energy *= 0.72
		glow = 0.3
		glow_threshold = 1.0
		exposure = PH.GRAPHICS_EXPOSURE_WEATHER_NIGHT if night else PH.GRAPHICS_EXPOSURE_WEATHER_DAY
		fog_color = PH.WEATHER_FOG_NIGHT if night else PH.WEATHER_FOG_COLOR
		fog_density = PH.WEATHER_FOG_DENSITY
		sun_energy = PH.WEATHER_SUN_NIGHT if night else PH.WEATHER_SUN_DAY
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = ground_horizon
	sky_mat.ground_bottom_color = ground_horizon.darkened(0.35)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_curve = 0.08
	sky_mat.sun_angle_max = 22.0
	sky_mat.sun_curve = 0.12
	sky_mat.sky_energy_multiplier = sky_energy
	sky_mat.ground_energy_multiplier = ground_energy
	# A blue sky as the only ambient source turns every grey floor navy indoors, so each map has its own.
	MapLight.ambient(env, _build_id, night)
	if weather != PH.WEATHER_OFF:
		env.ambient_light_energy *= 0.92
		env.ambient_light_color = env.ambient_light_color.lerp(PH.WEATHER_SKY_GREY * 1.6, 0.35)
	env.glow_intensity = glow
	env.glow_hdr_threshold = glow_threshold
	env.tonemap_exposure = exposure
	if fog_density <= 0.0 and float(d.get("haze", 0.0)) > 0.0: # clear-day aerial haze for depth
		fog_density = float(d["haze"])
		fog_color = horizon.lerp(Color(0.85, 0.87, 0.9), 0.3)
	env.fog_enabled = fog_density > 0.0
	env.fog_sky_affect = 0.0 if not night and weather == PH.WEATHER_OFF else 1.0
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
	_build_id = map_id
	_style_environment(env, env.sky.sky_material as ProceduralSkyMaterial, sun, _def(map_id), night, weather)
	MapSky.style(map, _def(map_id), night, weather)
	MapLife.weather(map, weather, night)
	MapRooms.weather(map, _def(map_id), weather, night)
	MapWeather.dress(map, _def(map_id), weather, night)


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
	light.light_energy = energy * (1.35 if night else PH.GRAPHICS_LAMP_DAY_SCALE)
	light.shadow_enabled = false
	MapLight.place(light, _build_id, night, pos.y)
	light.set_meta("bulb", bulb)
	map.add_child(light)


## A grid of soft lamps spread over the whole map, so night rounds stay readable.
## A map may override the grid with its own `night_lamps` list (an empty list disables it).
static func _night_lamps(map: Node3D, d: Dictionary) -> void:
	if d.has("night_lamps"):
		for l in d["night_lamps"]:
			_lamp(map, l[0], l[1], float(l[2]), float(l[3]), false)
		return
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
	MapLight.place(light, _build_id, true, pos.y + MapLight.CEILING_GAP)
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


## One shared, procedurally textured material for a surface kind. "kind" is a
## Materials.KINDS entry (concrete, plaster, wood, tile, ...); when empty it is
## guessed from the colour so every existing map entry improves automatically.
## The surface kind (Materials kind name) under `hit`: the collider's own material, unless a
## floor tint (grass patch, rug, tiled area...) lies on top of it there. Used for footstep sounds.
static func surface_kind(map_id: int, collider: Object, hit: Vector3) -> String:
	var kind := ""
	if collider is Node:
		for c in (collider as Node).get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).material_override != null:
				var n := str((c as MeshInstance3D).material_override.resource_name)
				if n.begins_with("mat_"):
					kind = n.substr(4)
					break
	if not _overlays.has(map_id):
		var list: Array = []
		var d: Dictionary = defs()[clampi(map_id, 0, defs().size() - 1)]
		for t in d.get("tints", []):
			var ty: float = float(t[2]) if t.size() > 2 and not (t[2] is String) else 0.01
			var k := _tint_mat(t)
			list.append([t[0], ty, k if k != "" else Materials.guess_floor(t[1])])
		for ch in d.get("checker", []):
			list.append([ch[0], 0.026, str(ch[4]) if ch.size() > 4 else "tile"])
		_overlays[map_id] = list
	var best_y := -INF
	var at := Vector2(hit.x, hit.z)
	for o: Array in _overlays[map_id]:
		var r: Rect2 = o[0]
		var oy: float = o[1]
		if oy > best_y and absf(oy - hit.y) < 0.12 and r.has_point(at):
			best_y = oy
			kind = str(o[2])
	return kind


static func _surface_material(color: Color, kind := "") -> Material:
	var k := kind
	if k == "":
		k = Materials.guess_block(color)
	return Materials.surface(k, color)


static func _default_floor_mat(map_id: int) -> String:
	match map_id:
		0:
			return "concrete"
		1:
			return "carpet"
		3:
			return "tile"
		_:
			return "grass"


static func _default_wall_mat(map_id: int) -> String:
	return "grass" if map_id == 4 else "plaster"


## Optional surface kind on a tint entry: [rect, color, y, thickness, mat] or
## [rect, color, "mat"] (a String in the y slot).
static func _tint_mat(t: Array) -> String:
	if t.size() >= 5:
		return str(t[4])
	if t.size() == 3 and t[2] is String:
		return str(t[2])
	return ""


static func _solid(map: Node3D, center: Vector3, size: Vector3, color: Color, kind := "") -> void:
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
	var wall := WallLooks.for_box(color, kind)
	mi.material_override = wall if wall != null else Materials.surface(Materials.for_box(kind if kind != "" else Materials.guess_block(color), center, size), color)
	body.add_child(mi)
	map.add_child(body)


## Marks the block just built as low furniture when it is one (not a partition, not a floor or a stage):
## it may go see-through on a prop's own screen while it stands between the camera and that prop.
static func _furniture(map: Node3D, size: Vector3) -> void:
	if size.y < 1.7 and size.y > 0.3 and minf(size.x, size.z) > 0.3 and size.x * size.z < 80.0:
		map.get_child(-1).add_to_group("furniture")


## The four outer walls, built in segments around optional high window openings so a
## window really shows the sky and the surroundings beyond the map edge.
## Outer map-edge walls. `style` (a map's "boundary_style") swaps the plain wall for something
## you can see over, keeping the full-height collision so nobody can jump out:
##   {"type": "timber", "top": 1.9, "color": c}         wooden privacy fence (House)
##   {"type": "railing", "solid": 1.1, "top": 2.4, "color": c}  low wall + steel railings
static func _boundary_walls(map: Node3D, half: float, h: float, color: Color, kind: String, cuts: Array,
		style := {}) -> void:
	var sides := {"north": [], "south": [], "west": [], "east": []}
	var batch: MapDetail.Batch = MapDetail.Batch.new() if not style.is_empty() else null
	for c in cuts:
		var side := str(c[0])
		if not sides.has(side):
			continue
		var arr: Array = sides[side]
		arr.append([float(c[1]), float(c[2]), float(c[3]), float(c[4])])
	for side: String in sides:
		var list: Array = sides[side]
		list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var vertical := side == "west" or side == "east" # wall runs along z
		var face := -half if side == "north" or side == "west" else half
		var cursor := -half
		for c: Array in list:
			var center: float = float(c[0])
			var width: float = float(c[1])
			var bottom: float = clampf(float(c[2]), 0.0, h)
			var top: float = clampf(float(c[3]), bottom, h)
			var start := center - width * 0.5
			var end := center + width * 0.5
			_boundary_segment(map, vertical, face, cursor, start, 0.0, h, color, kind, style, batch)
			_boundary_segment(map, vertical, face, start, end, 0.0, bottom, color, kind, style, batch)
			_boundary_segment(map, vertical, face, start, end, top, h, color, kind, style, batch)
			cursor = end
		_boundary_segment(map, vertical, face, cursor, half, 0.0, h, color, kind, style, batch)
	if batch:
		batch.commit(map, "BoundaryFence")


static func _boundary_segment(map: Node3D, vertical: bool, face: float, a: float, b: float,
		y0: float, y1: float, color: Color, kind: String, style := {}, batch: MapDetail.Batch = null) -> void:
	if b - a < 0.01 or y1 - y0 < 0.01:
		return
	var solid_top := y1 if style.is_empty() else clampf(float(style.get("solid", 0.0)), y0, y1)
	if solid_top - y0 > 0.01:
		if vertical:
			_solid(map, Vector3(face, (y0 + solid_top) * 0.5, (a + b) * 0.5), Vector3(0.5, solid_top - y0, b - a), color, kind)
		else:
			_solid(map, Vector3((a + b) * 0.5, (y0 + solid_top) * 0.5, face), Vector3(b - a, solid_top - y0, 0.5), color, kind)
	if style.is_empty():
		return
	if y1 - solid_top > 0.01: # invisible collision for the see-through part
		var body := StaticBody3D.new()
		body.collision_layer = PH.LAYER_WORLD
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var mid := (solid_top + y1) * 0.5
		if vertical:
			body.position = Vector3(face, mid, (a + b) * 0.5)
			shape.size = Vector3(0.5, y1 - solid_top, b - a)
		else:
			body.position = Vector3((a + b) * 0.5, mid, face)
			shape.size = Vector3(b - a, y1 - solid_top, 0.5)
		cs.shape = shape
		body.add_child(cs)
		map.add_child(body)
	if y0 < 0.01 and batch:
		_fence_run(batch, vertical, face, a, b, style)


## Fence visuals for one boundary run, kept inside the 0.5 m collision slab so nobody clips them.
static func _fence_run(batch: MapDetail.Batch, vertical: bool, face: float, a: float, b: float, style: Dictionary) -> void:
	var inward := -signf(face)
	var col: Color = style.get("color", Color(0.5, 0.38, 0.26))
	var top := float(style.get("top", 1.9))
	# place(along, out, y, size_along, size_out, size_y): out is measured inward from the face line
	var place := func(along: float, out: float, y: float, sa: float, so: float, sy: float, c: Color, k: String) -> void:
		var off := face + inward * out
		if vertical:
			batch.box(Vector3(off, y, along), Vector3(so, sy, sa), c, k)
		else:
			batch.box(Vector3(along, y, off), Vector3(sa, sy, so), c, k)
	match str(style.get("type", "")):
		"timber":
			var bw := 0.13
			var gap := 0.012
			var t := a + 0.005
			var i := 0
			while t + bw <= b:
				var shade := 0.88 + MapDetail.hash01(int(t * 97.0) + int(face * 13.0)) * 0.2
				var bh := top - (0.0 if i % 2 == 0 else 0.03)
				place.call(t + bw * 0.5, 0.17, bh * 0.5, bw, 0.025, bh, col * shade, "wood")
				t += bw + gap
				i += 1
			for ry: float in [0.35, top - 0.35]:
				place.call((a + b) * 0.5, 0.205, ry, b - a, 0.04, 0.09, col * 0.82, "wood")
			var p := a + 1.2
			while p < b - 0.3:
				place.call(p, 0.2, (top + 0.06) * 0.5, 0.1, 0.09, top + 0.06, col * 0.75, "wood")
				place.call(p, 0.2, top + 0.08, 0.14, 0.12, 0.04, col * 0.7, "wood")
				p += 2.4
		"railing":
			var base := float(style.get("solid", 1.1))
			place.call((a + b) * 0.5, 0.0, base + 0.04, b - a, 0.6, 0.08, Color(0.62, 0.61, 0.58), "concrete")
			var bar := a + 0.065
			while bar < b - 0.02:
				place.call(bar, 0.05, (base + 0.08 + top) * 0.5, 0.022, 0.022, top - base - 0.08, col, "painted_metal")
				bar += 0.13
			for ry: float in [base + 0.22, top]:
				place.call((a + b) * 0.5, 0.05, ry, b - a, 0.05, 0.05, col, "painted_metal")
			var p := a + 1.0
			while p < b - 0.2:
				place.call(p, 0.05, (base + 0.08 + top + 0.08) * 0.5, 0.065, 0.065, top + 0.08 - base - 0.08, col * 0.85, "painted_metal")
				p += 2.0


## A rotated solid slab (stairs), with the same kind rules as walls.
static func _ramp(map: Node3D, pos: Vector3, size: Vector3, rot: Vector3, color: Color, kind := "") -> void:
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
	mi.material_override = _surface_material(color, kind)
	body.add_child(mi)
	map.add_child(body)


static func _floor_tint(map: Node3D, rect: Rect2, color: Color, y := 0.01, thickness := 0.02, kind := "") -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(rect.size.x, thickness, rect.size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var k := kind
	if k == "":
		k = Materials.guess_floor(color)
	mi.material_override = Materials.surface(k, color)
	mi.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	map.add_child(mi)


## A flat, non-colliding decorative box: trim, beams, accent panels and signs.
static func _mirror(map: Node3D, center: Vector3, size: Vector3, facing: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var g := Mirrors.pane(Vector2(maxf(size.x, size.z), size.y))
	g.transform = Transform3D(Basis(Vector3.UP.cross(facing), Vector3.UP, facing), center + facing * (absf(size.dot(facing)) * 0.5 + 0.004))
	map.add_child(g)


static func _visual_box(map: Node3D, center: Vector3, size: Vector3, color: Color, kind := "") -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var wall := WallLooks.for_panel(color, kind)
	mi.material_override = wall if wall != null else PropLibrary.color_material(color, false, Materials.for_box(kind if kind != "" else "painted", center, size))
	mi.position = center
	if kind == "glass": # skylights must let the sun through, not shade the whole roof
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(mi)


## Outer shell with real holes for windows listed near a map boundary ("open_windows").
## The wall below and above each window keeps its collision, so the map stays sealed.
static func _build_boundary_walls(map: Node3D, d: Dictionary, half: float, boundary_h: float,
		wall_color: Color, wall_kind: String) -> void:
	var openings := {"n": [], "s": [], "e": [], "w": []}
	for win in d.get("windows", []):
		var c: Vector3 = win[0]
		var sz: Vector3 = win[1]
		var side := ""
		if absf(c.z - half) < 1.0:
			side = "s"
		elif absf(c.z + half) < 1.0:
			side = "n"
		elif absf(c.x - half) < 1.0:
			side = "e"
		elif absf(c.x + half) < 1.0:
			side = "w"
		if side == "":
			continue # interior window: the wall it sits on is not the outer shell
		var along := c.x if side == "n" or side == "s" else c.z
		(openings[side] as Array).append([along, sz.x, c.y - sz.y * 0.5, c.y + sz.y * 0.5])
	for side: String in ["n", "s", "e", "w"]:
		var ops: Array = openings[side]
		ops.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var cursor := -half
		for op: Array in ops:
			var x0 := float(op[0]) - float(op[1]) * 0.5
			var x1 := float(op[0]) + float(op[1]) * 0.5
			if x0 > cursor:
				_boundary_piece(map, side, half, cursor, x0, 0.0, boundary_h, wall_color, wall_kind)
			_boundary_piece(map, side, half, x0, x1, 0.0, float(op[2]), wall_color, wall_kind)
			_boundary_piece(map, side, half, x0, x1, float(op[3]), boundary_h, wall_color, wall_kind)
			cursor = x1
		if cursor < half:
			_boundary_piece(map, side, half, cursor, half, 0.0, boundary_h, wall_color, wall_kind)


## One piece of an outer wall, from `a` to `b` along its length and `y0` to `y1` high.
static func _boundary_piece(map: Node3D, side: String, half: float, a: float, b: float,
		y0: float, y1: float, color: Color, kind: String) -> void:
	if b - a < 0.02 or y1 - y0 < 0.02:
		return
	var mid := (a + b) * 0.5
	var cy := (y0 + y1) * 0.5
	if side == "s":
		_solid(map, Vector3(mid, cy, half), Vector3(b - a, y1 - y0, 0.5), color, kind)
	elif side == "n":
		_solid(map, Vector3(mid, cy, -half), Vector3(b - a, y1 - y0, 0.5), color, kind)
	elif side == "e":
		_solid(map, Vector3(half, cy, mid), Vector3(0.5, y1 - y0, b - a), color, kind)
	else:
		_solid(map, Vector3(-half, cy, mid), Vector3(0.5, y1 - y0, b - a), color, kind)


## A flat, non-colliding box with an emissive material (screens, LED strips, lit windows).
static func _lit_box(map: Node3D, center: Vector3, size: Vector3, color: Color, energy: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materials.surface("painted", color, false, energy)
	mi.position = center
	map.add_child(mi)


## Chequered floor tiles (visual only), e.g. the warehouse break room.
static func _checker(map: Node3D, rect: Rect2, tile: float, color_a: Color, color_b: Color, kind := "tile") -> void:
	# Real floor tiles are 30-60 cm; bigger cells read as a giant board game.
	tile = clampf(tile * 0.5, 0.3, 0.6) if tile > 0.6 else maxf(tile, 0.3)
	var cols := maxi(1, roundi(rect.size.x / tile))
	var rows := maxi(1, roundi(rect.size.y / tile))
	var mesh := PlaneMesh.new()
	mesh.size = rect.size
	var mi := MeshInstance3D.new()
	mi.name = "Checker"
	mi.mesh = mesh
	mi.material_override = Materials.checker(kind, color_a, color_b, Vector2(cols, rows))
	mi.position = Vector3(rect.get_center().x, 0.026, rect.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	# Outer shell, inner faces only (a timber fence has no wainscot; a styled boundary brings its
	# own top, so the cap along the old wall top would float in the air).
	var style: Dictionary = d.get("boundary_style", {})
	if str(style.get("type", "")) != "timber":
		_wall_band(map, "x", 0.0, half * 2.0 - 0.5, half - 0.25, -1.0, wh, wain, trim)
		_wall_band(map, "x", 0.0, half * 2.0 - 0.5, -half + 0.25, 1.0, wh, wain, trim)
		_wall_band(map, "z", 0.0, half * 2.0 - 0.5, half - 0.25, -1.0, wh, wain, trim)
		_wall_band(map, "z", 0.0, half * 2.0 - 0.5, -half + 0.25, 1.0, wh, wain, trim)
	if style.is_empty():
		_visual_box(map, Vector3(0, boundary_h + 0.035, half), Vector3(half * 2.0, 0.07, 0.6), trim, "metal")
		_visual_box(map, Vector3(0, boundary_h + 0.035, -half), Vector3(half * 2.0, 0.07, 0.6), trim, "metal")
		_visual_box(map, Vector3(half, boundary_h + 0.035, 0), Vector3(0.6, 0.07, half * 2.0), trim, "metal")
		_visual_box(map, Vector3(-half, boundary_h + 0.035, 0), Vector3(0.6, 0.07, half * 2.0), trim, "metal")
	# Interior partitions, both faces. `inward` must point from each face into its room,
	# otherwise the trim ends up buried inside the wall.
	for w: Vector4 in d["walls"]:
		var sx := w.z
		var sz := w.w
		if _runs_x(w, d):
			_wall_band(map, "x", w.x, sx, w.y + sz * 0.5, 1.0, wh, wain, trim)
			_wall_band(map, "x", w.x, sx, w.y - sz * 0.5, -1.0, wh, wain, trim)
		else:
			_wall_band(map, "z", w.y, sz, w.x + sx * 0.5, 1.0, wh, wain, trim)
			_wall_band(map, "z", w.y, sz, w.x - sx * 0.5, -1.0, wh, wain, trim)
		_visual_box(map, Vector3(w.x, wall_h + 0.03, w.y), Vector3(sx + 0.04, 0.06, sz + 0.04), trim, "metal")


## A wall piece shorter than it is thick (a sliver beside a window or door): which way does its wall
## run? It continues the neighbour that touches it. Without this its panels went on the end faces and
## stuck out into the doorway (1.21.0).
static func _runs_x(w: Vector4, d: Dictionary) -> bool:
	if maxf(w.z, w.w) > 0.65:
		return w.z >= w.w
	var boxes: Array = []
	for o: Vector4 in d["walls"]:
		if o != w:
			boxes.append(o)
	for s: Array in d.get("solids", []):
		boxes.append(Vector4((s[0] as Vector3).x, (s[0] as Vector3).z, (s[1] as Vector3).x, (s[1] as Vector3).z))
	for o: Vector4 in boxes:
		if absf(o.y - w.y) < 0.1 and absf(o.w - w.w) < 0.05 and absf(absf(o.x - w.x) - (o.z + w.z) * 0.5) < 0.05:
			return true
		if absf(o.x - w.x) < 0.1 and absf(o.z - w.z) < 0.05 and absf(absf(o.y - w.y) - (o.w + w.w) * 0.5) < 0.05:
			return false
	return w.z >= w.w


## One wall face: wainscot panel and a protruding baseboard. `inward` points into the room.
static func _wall_band(map: Node3D, axis: String, along_center: float, along_len: float,
		face: float, inward: float, wh: float, wain: Color, trim: Color) -> void:
	if axis == "x":
		_visual_box(map, Vector3(along_center, wh * 0.5, face + inward * 0.02),
			Vector3(along_len, wh, 0.02), wain, "painted_metal")
		_visual_box(map, Vector3(along_center, 0.09, face + inward * 0.045),
			Vector3(along_len, 0.18, 0.03), trim, "wood")
	else:
		_visual_box(map, Vector3(face + inward * 0.02, wh * 0.5, along_center),
			Vector3(0.02, wh, along_len), wain, "painted_metal")
		_visual_box(map, Vector3(face + inward * 0.045, 0.09, along_center),
			Vector3(0.03, 0.18, along_len), trim, "wood")


## Adds one solid wall piece (axis "x" = runs along X at z=fixed, "z" = along Z at x=fixed).
static func _wall_piece(solids: Array, axis: String, fixed: float, c0: float, c1: float,
		y0: float, y1: float, thick: float, color: Color, kind: String) -> void:
	if c1 - c0 <= 0.001 or y1 - y0 <= 0.001:
		return
	var center: Vector3
	var size: Vector3
	if axis == "x":
		center = Vector3((c0 + c1) * 0.5, (y0 + y1) * 0.5, fixed)
		size = Vector3(c1 - c0, y1 - y0, thick)
	else:
		center = Vector3(fixed, (y0 + y1) * 0.5, (c0 + c1) * 0.5)
		size = Vector3(thick, y1 - y0, c1 - c0)
	solids.append([center, size, color, kind])


## Wainscot and baseboard on the room side of a wall sill under a window.
static func _wall_sill_trim(panels: Array, axis: String, fixed: float, c0: float, c1: float,
		sill_h: float, thick: float, inward: float, wain: Color, trim: Color) -> void:
	var wh := minf(0.95, sill_h - 0.02)
	if wh <= 0.05:
		return
	var mid := (c0 + c1) * 0.5
	if axis == "x":
		panels.append([Vector3(mid, wh * 0.5, fixed + inward * (thick * 0.5 + 0.02)),
			Vector3(c1 - c0, wh, 0.02), wain, "painted_metal"])
		panels.append([Vector3(mid, 0.09, fixed + inward * (thick * 0.5 + 0.045)),
			Vector3(c1 - c0, 0.18, 0.03), trim, "wood"])
	else:
		panels.append([Vector3(fixed + inward * (thick * 0.5 + 0.02), wh * 0.5, mid),
			Vector3(0.02, wh, c1 - c0), wain, "painted_metal"])
		panels.append([Vector3(fixed + inward * (thick * 0.5 + 0.045), 0.09, mid),
			Vector3(0.03, 0.18, c1 - c0), trim, "wood"])


## One full-height wall piece: into `walls` for trimmed house walls, else a plain solid.
static func _wall_full_piece(walls: Array, solids: Array, axis: String, fixed: float,
		c0: float, c1: float, base: float, top: float, thick: float, color: Color, kind: String,
		to_walls: bool) -> void:
	if c1 - c0 <= 0.001:
		return
	if to_walls and base <= 0.001:
		if axis == "x":
			walls.append(Vector4((c0 + c1) * 0.5, fixed, c1 - c0, thick))
		else:
			walls.append(Vector4(fixed, (c0 + c1) * 0.5, thick, c1 - c0))
	else:
		_wall_piece(solids, axis, fixed, c0, c1, base, top, thick, color, kind)


## Splits a straight wall into solid pieces around rectangular window holes, so the glass
## shows the real outside instead of a bright panel. `holes` are
## [along_center, width, y0, y1]. Ground-anchored walls (`to_walls`) put their full-height
## pieces into `walls` (they get the shared baseboard/wainscot trim); sills/headers become
## plain solids. Used by the House's outer shell and garage/shed walls.
static func _wall_with_openings(walls: Array, solids: Array, panels: Array, axis: String,
		fixed: float, a: float, b: float, thick: float, base: float, top: float, holes: Array,
		color: Color, kind: String, inward: float, wain: Color, trim: Color, to_walls: bool) -> void:
	# Slice the run at every hole edge. Ground and upper windows may share the same
	# along-coordinate (they stack), so each slice cuts around the local hole stack.
	var cuts: Array = [a, b]
	for h: Array in holes:
		cuts.append(float(h[0]) - float(h[1]) * 0.5)
		cuts.append(float(h[0]) + float(h[1]) * 0.5)
	cuts.sort()
	var edges: Array = []
	for c in cuts:
		if edges.is_empty() or absf(float(c) - float(edges[edges.size() - 1])) > 0.001:
			edges.append(float(c))
	for i in range(edges.size() - 1):
		var s0: float = float(edges[i])
		var s1: float = float(edges[i + 1])
		var mid := (s0 + s1) * 0.5
		var stack: Array = []
		for h: Array in holes:
			var h0 := float(h[0]) - float(h[1]) * 0.5
			var h1 := float(h[0]) + float(h[1]) * 0.5
			if h0 <= mid + 0.001 and h1 >= mid - 0.001:
				stack.append([maxf(float(h[2]), base), minf(float(h[3]), top)])
		if stack.is_empty():
			_wall_full_piece(walls, solids, axis, fixed, s0, s1, base, top, thick, color, kind, to_walls)
			continue
		stack.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
		var y := base
		for band: Array in stack:
			if float(band[0]) > y + 0.001:
				_wall_piece(solids, axis, fixed, s0, s1, y, float(band[0]), thick, color, kind)
			y = maxf(y, float(band[1]))
		if top > y + 0.001:
			_wall_piece(solids, axis, fixed, s0, s1, y, top, thick, color, kind)
	# Wainscot and baseboard on the room side of every window sill.
	if to_walls and base <= 0.001:
		for h: Array in holes:
			if float(h[2]) > 0.02:
				var runs: Array = [[float(h[0]) - float(h[1]) * 0.5, float(h[0]) + float(h[1]) * 0.5]]
				for door: Array in holes: # a window over a door: no panels across the doorway
					if float(door[2]) > 0.02:
						continue
					var d0 := float(door[0]) - float(door[1]) * 0.5
					var d1 := float(door[0]) + float(door[1]) * 0.5
					var left: Array = []
					for rn: Array in runs:
						left.append([rn[0], minf(rn[1], d0)])
						left.append([maxf(rn[0], d1), rn[1]])
					runs = left
				for rn: Array in runs:
					if float(rn[1]) - float(rn[0]) > 0.02:
						_wall_sill_trim(panels, axis, fixed, rn[0], rn[1], float(h[2]), thick, inward, wain, trim)


## Window planes for a wall run built with `_wall_with_openings`, centred in the wall.
## The frame is double-sided so it reads correctly from inside and outside.
static func _window_row(windows: Array, axis: String, fixed: float, holes: Array) -> void:
	for h: Array in holes:
		var y0: float = float(h[2])
		var y1: float = float(h[3])
		var yc := (y0 + y1) * 0.5
		if axis == "x":
			windows.append([Vector3(float(h[0]), yc, fixed), Vector3(float(h[1]), y1 - y0, 0.06), 0.0, 2])
		else:
			windows.append([Vector3(fixed, yc, float(h[0])), Vector3(float(h[1]), y1 - y0, 0.06), 90.0, 2])


## A steel door frame with a wall infill above the opening (visual only; the wall gap
## already has collision-free air, the frame just makes the opening read as a doorway).
## `head` > 0: the map builds the wall above the opening itself (windows over a door, House), so the
## frame stops at that height and adds no infill.
static func _door_frame(map: Node3D, center: Vector2, width: float, axis: String, d: Dictionary, head := 0.0) -> void:
	var wall_h: float = d["wall_h"]
	var wall_color: Color = d["wall_color"]
	var wall_kind := str(d.get("wall_mat", "plaster"))
	var trim: Color = d.get("trim_color", Color(0.17, 0.19, 0.2))
	var h := head if head > 0.0 else minf(2.9, wall_h - 0.8)
	var post := 0.2 if width > 1.7 else 0.12 # slim on narrow doors: the wide one touched side walls
	var depth := 0.54 if width > 1.7 else 0.48
	if axis == "x":
		for s: float in [-1.0, 1.0]:
			_visual_box(map, Vector3(center.x + s * (width * 0.5 + post * 0.5), h * 0.5, center.y),
				Vector3(post, h, depth), trim, "metal")
		_visual_box(map, Vector3(center.x, h + 0.07, center.y), Vector3(width + post * 2.0, 0.14, depth), trim, "metal")
		if head <= 0.0:
			_visual_box(map, Vector3(center.x, (h + 0.14 + wall_h) * 0.5, center.y),
				Vector3(width + post * 2.0, wall_h - (h + 0.14), 0.4), wall_color, wall_kind)
	else:
		for s: float in [-1.0, 1.0]:
			_visual_box(map, Vector3(center.x, h * 0.5, center.y + s * (width * 0.5 + post * 0.5)),
				Vector3(depth, h, post), trim, "metal")
		_visual_box(map, Vector3(center.x, h + 0.07, center.y), Vector3(depth, 0.14, width + post * 2.0), trim, "metal")
		if head <= 0.0:
			_visual_box(map, Vector3(center.x, (h + 0.14 + wall_h) * 0.5, center.y),
				Vector3(0.4, wall_h - (h + 0.14), width + post * 2.0), wall_color, wall_kind)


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


## Replace one straight wall run with solid slices around rectangular openings, so a
## window really shows the outside instead of a glowing panel stuck on the wall.
## `axis` "x" runs along X at z = fixed, "z" runs along Z at x = fixed. Holes are
## [along_center, width, y0, y1]. Ground-anchored, hole-free slices stay in `walls`
## (they keep the shared wainscot/baseboard trim); sills and headers go to `solids`.
## Appends [prop id, x, y, z, yaw] rows to a fixed_decoys (or shelf_dressing) list: the hand-placed
## House rooms use one compact table per room.
## Map pass (1.19.0): clutter inside a bench's or picnic table's collision box (seat height 0.49,
## table 0.79) was somewhere no player could stand, so a hider using that disguise stood out. Table
## things go up onto the box top (where a prop can stand); seat things go to the ground in front of
## the bench (the backrest is at the back), where bags and drinks end up anyway.
static func _off_seats(fixed: Array) -> void:
	var seats: Array = []
	for e: Array in fixed:
		if (int(e[0]) == 37 or int(e[0]) == 39) and (e[1] as Vector3).y < 0.4:
			seats.append(e)
	var used := {} # seat index -> Array of [x0, x1] taken in front of it
	for e: Array in fixed:
		var id := int(e[0])
		if id == 37 or id == 39:
			continue
		var pos: Vector3 = e[1]
		for si in seats.size():
			var st: Array = seats[si]
			var sp: Vector3 = st[1]
			var ss := PropLibrary.size(int(st[0]))
			if pos.y < sp.y + 0.25 or pos.y >= sp.y + ss.y - 0.01:
				continue
			var basis := Basis(Vector3.UP, deg_to_rad(float(st[2])))
			var local := basis.inverse() * (pos - sp)
			if absf(local.x) > ss.x * 0.5 or absf(local.z) > ss.z * 0.5:
				continue
			if int(st[0]) == 39:
				e[1] = Vector3(pos.x, sp.y + ss.y, pos.z)
				break
			var isz := PropLibrary.size(id)
			var w := maxf(isz.x, isz.z)
			var lx := clampf(local.x, -ss.x * 0.5 + w * 0.5, ss.x * 0.5 - w * 0.5)
			var taken: Array = used.get(si, [])
			for t: Array in taken: # side by side, never on top of each other
				if lx + w * 0.5 > float(t[0]) and lx - w * 0.5 < float(t[1]):
					lx = float(t[1]) + w * 0.5 + 0.04
			taken.append([lx - w * 0.5, lx + w * 0.5])
			used[si] = taken
			var ground := sp + basis * Vector3(lx, 0.0, ss.z * 0.5 + w * 0.5 + 0.06)
			e[1] = Vector3(ground.x, sp.y, ground.z)
			break


static func _put(list: Array, rows: Array) -> void:
	for r: Array in rows:
		list.append([int(r[0]), Vector3(float(r[1]), float(r[2]), float(r[3])), float(r[4])])


## A strapped pallet load: a wooden pallet with one solid block of cartons on it. Structure, not a
## fake prop: cover for open floors that costs none of a map's fake-prop limit. `h` is the load's height;
## its top (0.15 + h) is flat, so a prop can sit on it. `look` 0-2 picks carton, white wrap or blue crate.
static func _pallet_load(blocks: Array, panels: Array, at: Vector2, h: float, look: int) -> void:
	var body: Color = [Color(0.66, 0.5, 0.33), Color(0.78, 0.79, 0.78), Color(0.25, 0.38, 0.5)][look]
	var line := body.darkened(0.3)
	blocks.append({"r": Vector4(at.x, at.y, 1.2, 1.1), "h": 0.15, "color": Color(0.55, 0.42, 0.27), "mat": "wood"})
	blocks.append({"r": Vector4(at.x, at.y, 1.1, 1.0), "h": 0.15 + h, "color": body, "mat": "painted", "plain": true})
	for fz: float in [-1.0, 1.0]: # carton joints on the four sides, then two straps over the lot
		for r in 2:
			panels.append([Vector3(at.x, 0.15 + h * (r + 1) / 3.0, at.y + fz * 0.502), Vector3(1.1, 0.02, 0.012), line, "painted"])
			panels.append([Vector3(at.x + fz * 0.552, 0.15 + h * (r + 1) / 3.0, at.y), Vector3(0.012, 0.02, 1.0), line, "painted"])
		panels.append([Vector3(at.x, 0.15 + h * 0.5, at.y + fz * 0.503), Vector3(0.02, h, 0.01), line, "painted"])
		panels.append([Vector3(at.x + fz * 0.553, 0.15 + h * 0.5, at.y), Vector3(0.01, h, 0.02), line, "painted"])
		for sx: float in [-0.3, 0.3]:
			panels.append([Vector3(at.x + sx, 0.15 + h * 0.5, at.y + fz * 0.508), Vector3(0.035, h, 0.01), Color(0.12, 0.13, 0.14), "painted"])


## Warehouse rack stock (1.21.0). Every rack carried the same goods, and the top boxes of each back to
## back pair were pushed into each other. Top shelves now hold one big item, two slim sacks or nothing;
## a few bays carry one kind of goods, and two are half unpacked. Only look-alikes change, not fake props.
static func _vary_racks(stock: Array) -> Array:
	var out: Array = []
	var taken := {} # top-shelf spots already decided
	for e: Array in stock:
		var p: Vector3 = e[1]
		var hall := absf(p.z) > 11.9 and absf(p.x) < 5.7
		var store := p.x < -14.0 and p.z < -14.0 and p.z > -25.0
		if not (hall or store):
			out.append(e)
			continue
		var along := p.z if hall else p.x
		var lane := roundf(p.x / 5.0) * 5.0 if hall else -14.6 - 4.8 * roundf((-14.6 - p.z) / 4.8)
		var off := p.x - lane if hall else p.z - lane # which side of the rack
		var bay := absi(hash(Vector2i(roundi(lane * 10.0), floori((along - 14.8) / 2.6 if along > 0.0 else (along + 14.8) / 2.6))))
		if p.y > 2.2:
			var key := Vector2i(roundi(lane * 10.0), roundi(along * 10.0))
			if not taken.has(key):
				taken[key] = taken.size()
			var pick: int = int(taken[key]) % 5
			if PropLibrary.size(int(e[0])).x < 0.59:
				out.append(e) # slim goods fit side by side as they are
			elif pick == 2:
				continue
			elif pick == 1 or pick == 4:
				out.append([106, p, (90.0 if hall else 0.0) + 3.0 * signf(off)])
			elif off > 0.0:
				out.append([e[0], Vector3(lane, p.y, p.z) if hall else Vector3(p.x, p.y, lane), e[2]])
			continue
		match bay % 9:
			2: # all paint
				for s: float in [-0.21, 0.21]:
					out.append([13, p + (Vector3(0, 0, s) if hall else Vector3(s, 0, 0)), float(e[2])])
			5: # all paper goods and bottled water
				for s: float in [-0.21, 0.21]:
					out.append([132 if p.y > 0.5 else 133, p + (Vector3(0, 0, s) if hall else Vector3(s, 0, 0)), float(e[2])])
			7: # half unpacked
				if p.y < 0.5 or off > 0.0:
					out.append(e)
			_:
				out.append(e)
	return out


## An open shelf unit: end panels, posts and boards with gaps a small prop fits in (1.21.0: several
## rooms had one solid block instead). `r` is centre x, centre z, size x, size z; the top board ends
## at `h`, so things that stood on the old block still do. Returns the board heights.
static func _shelf_unit(solids: Array, r: Vector4, h: float, boards: int, col: Color, kind := "wood") -> Array:
	var along_x := r.z >= r.w
	var length := r.z if along_x else r.w
	var depth := r.w if along_x else r.z
	var bays := maxi(1, roundi(length / 1.5))
	for i in bays + 1:
		var off := clampf(-length * 0.5 + length * float(i) / bays, -length * 0.5 + 0.02, length * 0.5 - 0.02)
		var c := Vector3(r.x + off, h * 0.5 - 0.02, r.y) if along_x else Vector3(r.x, h * 0.5 - 0.02, r.y + off)
		solids.append([c, Vector3(0.04, h - 0.04, depth) if along_x else Vector3(depth, h - 0.04, 0.04), col.darkened(0.12), kind])
	var ys: Array = []
	for i in boards:
		var y := 0.12 + (h - 0.12) * float(i) / float(boards - 1)
		ys.append(y)
		solids.append([Vector3(r.x, y - 0.02, r.y), Vector3(r.z, 0.04, r.w), col, kind])
	return ys


## Stands things on the boards of a `_shelf_unit` (its return value is `ys`): `per` places in each
## 1.5 m bay, filled in turn from `pattern` (a prop id, or -1 for a gap a small prop can stand in).
## Every fifth thing is a real decoy, the rest look-alikes. The top board is left to the caller.
static func _stock_shelf(fixed: Array, dressing: Array, r: Vector4, ys: Array, per: int, pattern: Array) -> void:
	var along_x := r.z >= r.w
	var length := r.z if along_x else r.w
	var places := maxi(1, roundi(length / 1.5)) * per
	var n := 0
	for b in ys.size() - 1:
		for i in places:
			var id := int(pattern[(n + b) % pattern.size()])
			n += 1
			if id < 0:
				continue
			var off := length * ((float(i) + 0.5) / places - 0.5)
			var at := Vector3(r.x + off, float(ys[b]), r.y) if along_x else Vector3(r.x, float(ys[b]), r.y + off)
			var row := [id, at, (0.0 if along_x else 90.0) + [2.0, -2.5, 0.5, 3.0, -1.5][n % 5]]
			if n % 5 == 0:
				fixed.append(row)
			else:
				dressing.append(row)


## Jambs and head round a 1.4 m x 2.3 m interior door hole in a 0.2 m House partition.
static func _house_door_trim(panels: Array, axis: String, fixed: float, c: float, base: float, trim: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var p := c + s * 0.75
		if axis == "x":
			panels.append([Vector3(p, base + 1.15, fixed), Vector3(0.1, 2.3, 0.28), trim, "wood"])
		else:
			panels.append([Vector3(fixed, base + 1.15, p), Vector3(0.28, 2.3, 0.1), trim, "wood"])
	if axis == "x":
		panels.append([Vector3(c, base + 2.36, fixed), Vector3(1.6, 0.12, 0.28), trim, "wood"])
	else:
		panels.append([Vector3(fixed, base + 2.36, c), Vector3(0.28, 0.12, 1.6), trim, "wood"])


static func _wall_openings(walls: Array, solids: Array, axis: String, fixed: float, a: float, b: float,
		thick: float, base: float, top: float, holes: Array, color: Color, kind: String) -> void:
	var cuts: Array = [a, b]
	for h: Array in holes:
		cuts.append(float(h[0]) - float(h[1]) * 0.5)
		cuts.append(float(h[0]) + float(h[1]) * 0.5)
	cuts.sort()
	var edges: Array = []
	for c: float in cuts:
		if edges.is_empty() or absf(c - float(edges[edges.size() - 1])) > 0.001:
			edges.append(c)
	for i in range(edges.size() - 1):
		var s0: float = float(edges[i])
		var s1: float = float(edges[i + 1])
		var mid := (s0 + s1) * 0.5
		var stack: Array = []
		for h: Array in holes:
			var h0 := float(h[0]) - float(h[1]) * 0.5
			var h1 := float(h[0]) + float(h[1]) * 0.5
			if h0 <= mid + 0.001 and h1 >= mid - 0.001:
				stack.append([maxf(float(h[2]), base), minf(float(h[3]), top)])
		if stack.is_empty():
			_wall_solid_slice(walls, solids, axis, fixed, s0, s1, base, top, thick, color, kind, true)
			continue
		stack.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		var y := base
		for band: Array in stack:
			if float(band[0]) > y + 0.001:
				_wall_solid_slice(walls, solids, axis, fixed, s0, s1, y, float(band[0]), thick, color, kind, false)
			y = maxf(y, float(band[1]))
		if top > y + 0.001:
			_wall_solid_slice(walls, solids, axis, fixed, s0, s1, y, top, thick, color, kind, false)


## One slice of `_wall_openings`; full-height ground pieces can join `walls`.
static func _wall_solid_slice(walls: Array, solids: Array, axis: String, fixed: float,
		c0: float, c1: float, y0: float, y1: float, thick: float, color: Color, kind: String,
		full_height: bool) -> void:
	if c1 - c0 <= 0.001 or y1 - y0 <= 0.001:
		return
	if full_height and y0 <= 0.001:
		if axis == "x":
			walls.append(Vector4((c0 + c1) * 0.5, fixed, c1 - c0, thick))
		else:
			walls.append(Vector4(fixed, (c0 + c1) * 0.5, thick, c1 - c0))
		return
	if axis == "x":
		solids.append([Vector3((c0 + c1) * 0.5, (y0 + y1) * 0.5, fixed),
			Vector3(c1 - c0, y1 - y0, thick), color, kind])
	else:
		solids.append([Vector3(fixed, (y0 + y1) * 0.5, (c0 + c1) * 0.5),
			Vector3(thick, y1 - y0, c1 - c0), color, kind])


## Window planes for a run built with `_wall_openings` (double-sided frame).
static func _glass_row(windows: Array, axis: String, fixed: float, holes: Array) -> void:
	for h: Array in holes:
		var y0: float = float(h[2])
		var y1: float = float(h[3])
		if axis == "x":
			windows.append([Vector3(float(h[0]), (y0 + y1) * 0.5, fixed),
				Vector3(float(h[1]), y1 - y0, 0.06), 0.0, 2])
		else:
			windows.append([Vector3(fixed, (y0 + y1) * 0.5, float(h[0])),
				Vector3(float(h[1]), y1 - y0, 0.06), 90.0, 2])


## A wall run with real window openings. Segments between the openings stay full height;
## below and above each window a solid sill/header keeps the shell sealed (the window sits
## between 2.8 and 3.7 m, safely above a jump). Adds wainscot/baseboard across the sill and
## on both faces, so a carved facade still gets the same finish as the plain wall stretches.
static func _holed_wall(walls: Array, solids: Array, panels: Array, axis: String, fixed: float,
		a: float, b: float, openings: Array, wall_color: Color, wall_kind: String,
		wain: Color, trim: Color, inward: float) -> void:
	var cursor := a
	for o: Array in openings:
		var o0 := float(o[0])
		var o1 := float(o[1])
		if o0 > cursor + 0.01:
			if axis == "x":
				walls.append(Vector4((cursor + o0) * 0.5, fixed, o0 - cursor, 0.4))
			else:
				walls.append(Vector4(fixed, (cursor + o0) * 0.5, 0.4, o0 - cursor))
		var mid := (o0 + o1) * 0.5
		var width := o1 - o0
		if axis == "x":
			solids.append([Vector3(mid, 1.4, fixed), Vector3(width, 2.8, 0.4), wall_color, wall_kind])
			solids.append([Vector3(mid, 3.95, fixed), Vector3(width, 0.5, 0.4), wall_color, wall_kind])
		else:
			solids.append([Vector3(fixed, 1.4, mid), Vector3(0.4, 2.8, width), wall_color, wall_kind])
			solids.append([Vector3(fixed, 3.95, mid), Vector3(0.4, 0.5, width), wall_color, wall_kind])
		for side: float in [inward, -inward]:
			if axis == "x":
				panels.append([Vector3(mid, 0.475, fixed + side * 0.22), Vector3(width, 0.95, 0.02),
					wain, "painted_metal"])
				panels.append([Vector3(mid, 0.09, fixed + side * 0.245), Vector3(width, 0.18, 0.03),
					trim, "wood"])
			else:
				panels.append([Vector3(fixed + side * 0.22, 0.475, mid), Vector3(0.02, 0.95, width),
					wain, "painted_metal"])
				panels.append([Vector3(fixed + side * 0.245, 0.09, mid), Vector3(0.03, 0.18, width),
					trim, "wood"])
		cursor = o1
	if cursor < b - 0.01:
		if axis == "x":
			walls.append(Vector4((cursor + b) * 0.5, fixed, b - cursor, 0.4))
		else:
			walls.append(Vector4(fixed, (cursor + b) * 0.5, 0.4, b - cursor))


## A simple wall clock: dark rim, pale face, four tick marks and two hands. `facing` is the
## direction from the wall into the room ("px", "nx", "pz", "nz"). Adds non-colliding panels.
static func _wall_clock(out: Array, center: Vector3, facing: String, radius := 0.36) -> void:
	var rim := Color(0.11, 0.12, 0.13)
	var face := Color(0.96, 0.95, 0.9)
	var ink := Color(0.14, 0.15, 0.17)
	var n := Vector3.ZERO
	var right := Vector3.ZERO
	match facing:
		"pz":
			n = Vector3(0, 0, 1)
			right = Vector3(1, 0, 0)
		"nz":
			n = Vector3(0, 0, -1)
			right = Vector3(-1, 0, 0)
		"px":
			n = Vector3(1, 0, 0)
			right = Vector3(0, 0, -1)
		_:
			n = Vector3(-1, 0, 0)
			right = Vector3(0, 0, 1)
	var up := Vector3.UP
	var ns := n.abs()
	var rs := right.abs()
	var d := radius
	out.append([center, rs * (d * 2.0) + up * (d * 2.0) + ns * 0.05, rim, "painted_metal"])
	out.append([center + n * 0.03, rs * (d * 1.72) + up * (d * 1.72) + ns * 0.03, face, "painted"])
	for tick: Vector3 in [up, -up, right, -right]:
		var long := absf(tick.y) > 0.5
		out.append([center + tick * (d * 0.72) + n * 0.05,
			rs * (0.035 if long else d * 0.22) + up * (d * 0.22 if long else 0.035) + ns * 0.012,
			ink, "painted"])
	out.append([center, Vector3.ONE * 0.01, ink, "clock", n, d]) # the hands


## A high strip window: dark frame, mullions, lit glass and a sill that faces the room.
## `clear` = low-opacity glazing for real openings; `sides` = 2 mirrors the frame and sill so a
## window set in a real wall hole reads correctly from both the inside and the outside.
static func _window(map: Node3D, center: Vector3, size: Vector3, yaw_deg: float, clear := false, sides := 1) -> void:
	var g := Node3D.new()
	g.position = center
	g.rotation_degrees.y = yaw_deg
	map.add_child(g)
	var w := size.x
	var h := size.y
	var glass_mat: StandardMaterial3D
	if clear:
		# A real opening needs clean, low-opacity glazing so the sky and yard read through it.
		if _window_mat_clear == null:
			_window_mat_clear = StandardMaterial3D.new()
			_window_mat_clear.albedo_color = Color(0.62, 0.78, 0.92, 0.22)
			_window_mat_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_window_mat_clear.roughness = 0.08
			_window_mat_clear.metallic = 0.0
			_window_mat_clear.metallic_specular = 0.55
			_window_mat_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
			_window_mat_clear.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		glass_mat = _window_mat_clear
	else: # other maps keep the original frosted-looking window glass
		if _window_mat == null:
			_window_mat = Materials.surface("glass", Color(0.62, 0.78, 0.92), true, 0.45)
			_window_mat.roughness = 0.12
		glass_mat = _window_mat
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(w, h, 0.03)
	glass.mesh = gm
	glass.material_override = glass_mat
	g.add_child(glass)
	# Real windows are solid: players cannot jump through the opening, and shots stop
	# at the glass instead of passing through the wall hole.
	var pane := StaticBody3D.new()
	pane.collision_layer = PH.LAYER_WORLD
	pane.collision_mask = 0
	var pane_shape := BoxShape3D.new()
	pane_shape.size = Vector3(w, h, 0.08)
	var pane_cs := CollisionShape3D.new()
	pane_cs.shape = pane_shape
	pane.add_child(pane_cs)
	g.add_child(pane)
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
	if sides >= 2:
		var mirrored: Array = []
		for p: Array in pieces:
			var pos: Vector3 = p[0]
			mirrored.append([Vector3(pos.x, pos.y, -pos.z), p[1]])
		pieces.append_array(mirrored)
	for p: Array in pieces:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = frame_mat
		mi.position = p[0]
		g.add_child(mi)


## A wall-mounted gym hoop: backboard, painted target square, support arm, rim and net.
## The group's local +Z points out of the wall into the court.
static func _hoop(map: Node3D, center: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.position = center
	g.rotation_degrees.y = yaw_deg
	map.add_child(g)
	var frame := PropLibrary.color_material(Color(0.18, 0.2, 0.22))
	var board := PropLibrary.color_material(Color(0.93, 0.94, 0.9))
	var orange := PropLibrary.color_material(Color(0.95, 0.48, 0.14))
	var net := PropLibrary.color_material(Color(0.9, 0.9, 0.86))
	var parts: Array = [
		[Vector3(0, 0, 0), Vector3(1.8, 1.1, 0.06), board],
		[Vector3(0, 0.57, 0.02), Vector3(1.92, 0.08, 0.08), frame],
		[Vector3(0, -0.57, 0.02), Vector3(1.92, 0.08, 0.08), frame],
		[Vector3(-0.92, 0, 0.02), Vector3(0.08, 1.1, 0.08), frame],
		[Vector3(0.92, 0, 0.02), Vector3(0.08, 1.1, 0.08), frame],
		[Vector3(0, -0.1, 0.035), Vector3(0.62, 0.05, 0.02), orange],
		[Vector3(0, -0.48, 0.035), Vector3(0.62, 0.05, 0.02), orange],
		[Vector3(-0.29, -0.29, 0.035), Vector3(0.05, 0.44, 0.02), orange],
		[Vector3(0.29, -0.29, 0.035), Vector3(0.05, 0.44, 0.02), orange],
		[Vector3(0, -0.32, -0.24), Vector3(0.14, 0.14, 0.48), frame],
	]
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1]
		mi.mesh = bm
		mi.material_override = p[2]
		mi.position = p[0]
		g.add_child(mi)
	# Rim: twelve small boxes around a circle, plus four net strands.
	var rim_y := -0.55
	for i in 12:
		var a := TAU * float(i) / 12.0
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 0.045, 0.045)
		mi.mesh = bm
		mi.material_override = orange
		mi.position = Vector3(sin(a) * 0.22, rim_y, 0.33 + cos(a) * 0.22)
		mi.rotation.y = a
		g.add_child(mi)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.025, 0.36, 0.025)
			mi.mesh = bm
			mi.material_override = net
			mi.position = Vector3(sx * 0.17, rim_y - 0.2, 0.33 + sz * 0.17)
			g.add_child(mi)


## A leafy shrub: three overlapping low-poly spheres, visual only (no collision) so it can
## dress wall bases, flower beds and backdrops without changing the decoy layout.
## A leafy yard tree: the trunk collision here, the look from Foliage (quality pass 5: tapered
## trunk, branches and lumpy leaf clumps batched per map instead of three smooth spheres).
static func _tree(map: Node3D, base: Vector3, height: float, foliage: Foliage.Builder) -> void:
	var trunk_h := height * 0.62
	var trunk := StaticBody3D.new()
	trunk.collision_layer = PH.LAYER_WORLD
	trunk.collision_mask = 0
	trunk.position = base + Vector3(0, trunk_h * 0.5, 0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = trunk_h
	cs.shape = shape
	trunk.add_child(cs)
	map.add_child(trunk)
	foliage.tree(base, height)


## A hanging warehouse lamp: chain up to `ceiling`, shade, glowing bulb and an omni light.
static func _hang_lamp(map: Node3D, pos: Vector3, color: Color, range_m: float, energy: float, night: bool,
		ceiling := 4.1) -> void:
	var lamp := Node3D.new()
	lamp.position = pos
	map.add_child(lamp)
	var chain_h := maxf(ceiling - (pos.y + 0.38), 0.05)
	var chain := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.011
	cm.bottom_radius = 0.011
	cm.height = chain_h
	cm.radial_segments = 8
	chain.mesh = cm
	chain.material_override = PropLibrary.color_material(Color(0.3, 0.31, 0.32))
	chain.position.y = 0.38 + chain_h * 0.5
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # no big discs on the floor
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
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(bulb)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.12, 0)
	light.light_color = color
	light.omni_range = range_m * (1.25 if night else 1.0)
	light.light_energy = PH.NIGHT_LIGHT_ENERGY if night else energy * PH.GRAPHICS_LAMP_DAY_SCALE
	light.shadow_enabled = false
	MapLight.place(light, _build_id, night, ceiling)
	light.set_meta("bulb", bulb)
	map.add_child(light)
	var rooms := MapRooms.of(map)
	if rooms:
		rooms.swing(lamp, 0.38 + chain_h, 1.5)


## True when two thin rods hold a sign up from above: it sways a little (MapRooms).
static func _sign_on_rods(d: Dictionary, pos: Vector3, yaw_deg: float, width: float) -> bool:
	var along := Basis(Vector3.UP, deg_to_rad(yaw_deg)).x
	var n := 0
	for p: Array in d.get("wall_panels", []):
		var s := (p[1] as Vector3).abs()
		if s.x > 0.06 or s.z > 0.06 or s.y < 0.3:
			continue
		var o: Vector3 = (p[0] as Vector3) - pos
		if absf(o.y - s.y * 0.5 - 0.3) < 0.1 and absf(o.dot(along)) < width * 0.5 and (o - along * o.dot(along)).slide(Vector3.UP).length() < 0.1:
			n += 1
	return n >= 2


## True when a sign hangs or stands clear of any wall, so its back can be read too (1.21.0: they
## were blank black slabs from behind).
static func _sign_stands_free(d: Dictionary, boxes: Array, pos: Vector3, yaw_deg: float) -> bool:
	var back := -Basis(Vector3.UP, deg_to_rad(yaw_deg)).z
	var lim := float(d["half"]) - 0.6
	for r: float in [0.1, 0.2, 0.32]:
		var p := pos + back * r
		if absf(p.x) > lim or absf(p.z) > lim or _blocked(boxes, d, Vector2(p.x, p.z), pos.y - 0.2, pos.y + 0.2):
			return false
	return true


## A wall sign: dark backing board with a white label facing into the room (and one on the back
## when `two_sided`). Long text is drawn smaller so it never runs past the board (1.21.0).
static var _sign_font: FontFile


static func _sign(map: Node3D, pos: Vector3, yaw_deg: float, text: String, width: float, bg: Color,
		two_sided := false, rods := false) -> void:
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
	if _sign_font == null: # sharp near by, and smooth instead of broken up from across the map (1.23.0)
		_sign_font = (load("res://assets/fonts/BarlowCondensed-SemiBold.ttf") as FontFile).duplicate()
		_sign_font.generate_mipmaps = true
	var text_w := _sign_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	var px := minf(0.0036, (width - 0.16) / maxf(text_w, 1.0))
	for side: float in ([1.0, -1.0] if two_sided else [1.0]):
		var label := Label3D.new()
		label.text = text if side > 0.0 else _turn_arrow(text)
		label.font = _sign_font
		label.font_size = 96
		label.pixel_size = px
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if bg.get_luminance() > 0.5: # dark letters on a light board (1.25.0: cream on cream could not be read)
			label.modulate = Color(0.1, 0.13, 0.18)
			label.outline_size = 0
		else:
			label.modulate = Color(0.98, 0.96, 0.9)
			label.outline_size = 10
			label.outline_modulate = Color(0.06, 0.06, 0.06)
		# clear of the board even after the z-fighting guard has grown it by up to 2.4 cm
		label.position = Vector3(0, 0, 0.062 if side > 0.0 else -0.072)
		label.rotation.y = 0.0 if side > 0.0 else PI
		label.double_sided = false
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.add_child(label)
	var rooms := MapRooms.of(map)
	if rods and rooms:
		border.layers = MapLight.SWAYING
		back.layers = MapLight.SWAYING
		rooms.swing(g, 0.31, 1.1, true)


## Direction arrows point the other way on the back of a sign.
static func _turn_arrow(text: String) -> String:
	if text.ends_with(" >"):
		return "< " + text.trim_suffix(" >")
	if text.begins_with("< "):
		return text.trim_prefix("< ") + " >"
	return text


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
	body.add_child(PropLibrary.make_visual(id, PropLibrary.label_at(pos)))
	map.add_child(body)


## Look-alike stock: the same visual as a prop, but not a hiding spot (no "decoy" group, no
## prop_id) and invisible to movement. It sits on PH.LAYER_SHOTS so bullets, pellets and
## grenades treat it like a fake prop: before, shots passed straight through it, so spraying a
## stocked shelf cost a hunter nothing.
static func _add_shelf_stock(map: Node3D, entries: Array) -> void:
	if entries.is_empty():
		return
	print("[PH] shelf stock: %d look-alike goods" % entries.size())
	_add_lookalikes(map, entries, "ShelfStock", "shelf_stock", "Stock")


## Decorative prop visuals (same rules as shelf stock).
static func _add_set_dressing(map: Node3D, entries: Array) -> void:
	if entries.is_empty():
		return
	_add_lookalikes(map, entries, "SetDressing", "set_dressing", "Dress")


static func _add_lookalikes(map: Node3D, entries: Array, root_name: String, group: String, prefix: String) -> void:
	var root := Node3D.new()
	root.name = root_name
	root.add_to_group(group)
	map.add_child(root)
	var i := 0
	for e: Array in entries:
		var id := int(e[0])
		var body := StaticBody3D.new()
		body.name = "%s%d" % [prefix, i] # same name on every peer, for spray tags
		i += 1
		body.collision_layer = PH.LAYER_SHOTS
		body.collision_mask = 0
		body.position = e[1]
		body.rotation.y = deg_to_rad(float(e[2]))
		body.add_to_group("lookalike")
		body.set_meta("look_id", id) # bits that fly off it match (not a disguise: no prop_id)
		var cs := CollisionShape3D.new()
		cs.shape = PropLibrary.shape(id)
		cs.position.y = PropLibrary.size(id).y * 0.5
		body.add_child(cs)
		var v := PropLibrary.make_visual(id, PropLibrary.label_at(e[1]))
		_no_shadow(v)
		# 1.19.1: stock stands in tight rows and stacks; a 1.2 mm offset pattern keeps two models'
		# faces out of one plane (they flickered where they overlapped)
		v.position += Vector3(i % 3, (i / 3) % 2, (i / 6) % 3) * MapDetail.ZGuard.STEP
		body.add_child(v)
		root.add_child(body)


static func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)
