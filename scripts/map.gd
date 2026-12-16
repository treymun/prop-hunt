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
##   lights: [[Vector3 pos, Color, range, night_scale?, bulb?]] (optional accents; night_scale defaults to 1; bulb false = no glowing
##     ball at night: the map draws the lamp itself (1.33.0))
##   ceiling_lights: [[Vector3 pos (ceiling), Color, range, energy]]  flush ceiling lamps
##   night_lamps: [[Vector3 pos, Color, range, energy]] (optional; replaces the generic night lamp grid; [] = none)
##   wainscot_color, trim_color: Color               baseboard/wainscot finish on all walls
##   arts: [[Vector3 centre, Vector3 facing, float w, float h]]  a picture or poster (scripts/map_art.gd)
##   wall_panels: [[Vector3 center, Vector3 size, Color, mat?]]  non-colliding accent panels (mat "mirror": 5th value = the way it faces; "look:van" and others: see Scenery)
##   solids: [[Vector3 center, Vector3 size, Color, mat?]]        extra solid boxes (headers, upper infill)
##   windows: [[Vector3 center, Vector3 size, yaw, clear_or_sides?]]  windows with frames; a bool 4th
##            value = clear glass (real openings), an int = sides (2 mirrors frame/sill both ways)
##   barriers: [[Vector3 center, Vector3 size]]                   invisible collision boxes (seal low boundaries,
##                                                                 stop jumping through a low perimeter wall)
##   boundary_openings: [[side, center, width, bottom, top]]  holes in the outer shell
##     (side = "north" (-z), "south" (+z), "west" (-x), "east" (+x)) so a window can
##     actually look outside; the shell is built in segments around each opening.
##   set_dressing: [[prop id, Vector3 pos, yaw]]     non-interactive prop visuals (decor only)
##   models: [[res path, Vector3 pos, yaw deg, Vector3 size, scale, name?, flames?]]  (1.33.0) a model file standing there, visual
##     only (its footprint `size` keeps wall decoration off it; what blocks the way is in "barriers"). Not built without a screen.
##     name: the node's name under "Models" (a trap moves it); flames: candle flames on it, points in its own space (unscaled).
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

## One file per map (1.31.2), in map-id order: append only, a map's number is its place here (saved settings, votes and
## the network use it). A new map: copy scripts/maps/office.gd, change it, add its path at the end.
const MAP_FILES := ["res://scripts/maps/warehouse.gd", "res://scripts/maps/office.gd", "res://scripts/maps/house.gd",
	"res://scripts/maps/supermarket.gd", "res://scripts/maps/playground.gd", "res://scripts/maps/school.gd",
	"res://scripts/maps/manor.gd", "res://scripts/maps/metro.gd", "res://scripts/maps/harbor.gd",
	"res://scripts/maps/dockyard.gd",
	"res://scripts/maps/plaza.gd",
	"res://scripts/maps/rooftop.gd",
	"res://scripts/maps/sawmill.gd"]

static var _defs: Array = []
static var _overlays := {} # map id -> [[Rect2, y, kind], ...] floor tints for surface_kind
static var _lamp_mat: StandardMaterial3D
static var _window_mat: StandardMaterial3D
static var _window_mat_clear: StandardMaterial3D


static func defs() -> Array:
	if _defs.is_empty():
		for i in MAP_FILES.size():
			_defs.append(base_def(i))
		for i in _defs.size():
			MapDressing.merge(_defs[i], i) # map pass 3 additions (scripts/map_dressing.gd)
	return _defs


static func count() -> int:
	return defs().size()


## One map's own layout, before MapDressing adds to it (tools/dress_check.gd, tools/data_dump.gd).
static func base_def(id: int) -> Dictionary:
	return (load(MAP_FILES[id]) as GDScript).call("def")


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


## (1.33.0) The games a map is made for, from its "modes" (a map without them is a Prop Hunt map). The menus, the lobby and
## the votes offer only those maps for a game; --map= (the tests, the tools) still reaches any map in any game.
static func made_for(id: int) -> Array:
	return defs()[clampi(id, 0, count() - 1)].get("modes", [PH.Mode.PROP_HUNT])


## The maps made for `mode`, in map order (all of them while no map is made for it).
static func maps_for_mode(mode: int) -> Array[int]:
	var out: Array[int] = []
	for i in count():
		if made_for(i).has(mode):
			out.append(i)
	if out.is_empty():
		for i in count():
			out.append(i)
	return out


static func fits(id: int, mode: int) -> bool:
	return maps_for_mode(mode).has(id)


static func desc(id: int) -> String:
	return str(defs()[clampi(id, 0, count() - 1)].get("desc", ""))


## Name of the named room containing `pos` on this map, or "Outside".
static func room_at(map_id: int, pos: Vector3) -> String:
	for r in _def(map_id).get("room_names", []):
		var rect: Rect2 = r[0]
		if pos.y >= float(r[2]) and pos.y <= float(r[3]) and rect.has_point(Vector2(pos.x, pos.z)):
			return str(r[1])
	return str(_def(map_id).get("outside_name", "Outside"))


## The floor plan of that room: {"rect": Rect2}; {} outside of every room.
static func room_rect(map_id: int, pos: Vector3) -> Dictionary:
	for r in _def(map_id).get("room_names", []):
		if pos.y >= float(r[2]) and pos.y <= float(r[3]) and (r[0] as Rect2).has_point(Vector2(pos.x, pos.z)):
			return {"rect": r[0]}
	return {}


## The looping outdoor ambience this map plays (1.33.0: the shooter maps name their own in "amb_out").
static func outdoor_ambience(id: int) -> String:
	return str(_def(id).get("amb_out", "amb_outdoor_loop"))


static func _def(id: int) -> Dictionary:
	return defs()[clampi(id, 0, count() - 1)]


const METAL_SHELF := Color(0.45, 0.47, 0.5) # (the maps' shelving; scripts/maps/ use it)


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
	night = night or bool(d.get("night", false)) # (1.33.0: a map made to be seen at night is never seen by day)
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
		if t.size() > 4 and str(t[4]) == "water" and map_id == 4 and MapLife.of(map) != null:
			continue # MapLife draws the park's pond there: two sheets that close flicker (1.35.1: only the park, the
			# Sawmill's creek was skipped too and never drawn at all)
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
		elif pk.begins_with("look:"): # [.., yaw]
			var sc := Scenery.of(map)
			if sc:
				sc.add(pk.substr(5), p[0], p[1], p[2], float(p[4]) if p.size() > 4 else 0.0)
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

	for pl in d.get("plumes", []): # (1.33.1) [at, "smoke" | "leaves", box half size]: a slow endless drift
		_plume(map, pl[0], str(pl[1]), pl[2] if pl.size() > 2 else Vector3(0.5, 0.2, 0.5))
	for l in d.get("lights", []):
		var light := OmniLight3D.new()
		light.position = l[0]
		light.light_color = l[1]
		light.omni_range = float(l[2]) * (1.25 if night else 1.0)
		var night_scale := float(l[3]) if l.size() > 3 else 1.0
		light.light_energy = PH.NIGHT_LIGHT_ENERGY * night_scale if night else 1.5 * PH.GRAPHICS_LAMP_DAY_SCALE
		MapLight.place(light, map_id, night, light.position.y + MapLight.CEILING_GAP)
		map.add_child(light)
		if night and (l.size() < 5 or bool(l[4])):
			light.set_meta("bulb", _lamp_fixture(map, l[0])) # (NightRooms turns both off together)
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
	_add_models(map, d.get("models", []))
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
	Scenery.finish(map, night)
	MapArt.commit(map)
	WallLooks.floor_dirt(map, d, map_id)
	var zg := MapDetail.zguard
	print("[PH] z-fighting guard: %d boxes, %d relaxed, %d unresolved" % [zg.boxes.size(), zg.relaxed, zg.unresolved])
	MapDetail.zguard = null
	_find_floors(map)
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
		env.ssao_intensity = 1.6 if q == 1 else 1.75 # (more hides people in corners that Low shows plainly: tools/fair_check.gd)
		env.ssao_power = 1.7
		env.ssao_detail = 0.4 if q == 1 else 0.6
		env.ssao_light_affect = 0.12
	# Screen-space bounce light on High: floors tint the walls and corners fill in softly.
	env.ssil_enabled = q >= 2
	if q >= 2:
		env.ssil_radius = 3.0
		env.ssil_intensity = 0.8 if not night or MapLight.look(_build_id).has("open") else MapLight.NIGHT_BOUNCE # (1.32.0, tools/fair_check.gd)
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
		if float(d.get("night_fog", 0.0)) > 0.0: # (1.33.0, Harborlight Pier) the fog off the bay, the same on every quality
			fog_density = float(d["night_fog"])
			fog_color = d.get("night_fog_color", fog_color)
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
	env.set_meta("night", night) # (Settings: the brightness slider may not turn night into day)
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
static func _lamp_fixture(map: Node3D, pos: Vector3) -> MeshInstance3D:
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
	return bulb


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
	MapLight.place(light, _build_id, true, pos.y + MapLight.CEILING_GAP, pole)
	map.add_child(light)
	light.set_meta("bulb", _lamp_fixture(map, pos))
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


static var _floors: Array = [] # [rect, its upper side] of every sheet that lies on the floor of the map that stands


## Coloured floors, tiles and rugs are thin sheets on top of the floor people walk on. Looked up when the map stands: the z-fighting
## guard moves them by millimetres.
static func _find_floors(map: Node3D) -> void:
	_floors = []
	for c in map.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or mi.name.begins_with("Water") or not mi.basis.is_equal_approx(Basis.IDENTITY):
			continue
		var m := mi.material_override as BaseMaterial3D
		var box := mi.transform * mi.mesh.get_aabb()
		if box.size.y < 0.1 and minf(box.size.x, box.size.z) > 0.9 and (m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED): # (no painted lines)
			_floors.append([Rect2(box.position.x, box.position.z, box.size.x, box.size.z), box.end.y])


## How far (m) the floor one sees at `at` lies over the one people walk on there: shoes drawn at the walked height would stand in it
## (1.29.0).
static func floor_over(at: Vector3) -> float:
	var best := 0.0
	var spot := Vector2(at.x, at.z)
	for f: Array in _floors:
		var over: float = float(f[1]) - at.y
		if over > best and over < 0.06 and (f[0] as Rect2).has_point(spot):
			best = over
	return best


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
	var look := ""
	if kind.begins_with("look:"): # Scenery draws it; the box below stays its collision
		look = kind.substr(5)
		kind = Scenery.MADE_OF[look]
		var sc := Scenery.of(map)
		if sc:
			sc.add(look, center, size, color)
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
	mi.visible = look == ""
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
	if k == "water":
		mi.name = "Water"
		if DisplayServer.get_name() != "headless":
			mi.material_override = MapLife.still_water(rect)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
## (1.33.1) A never-ending drift that is part of the map: a chimney's smoke going up and bending in the wind, or autumn leaves
## coming down out of the trees. Same count on Low, Medium and High ("exact"); it hides nobody (smoke up high, leaves tiny).
static func _plume(map: Node3D, at: Vector3, kind: String, box: Vector3) -> void:
	var o: Dictionary
	if kind == "leaves":
		o = {"amount": 26, "exact": true, "life": 7.0, "dir": Vector3.DOWN, "spread": 30.0, "vel": Vector2(0.3, 0.7),
			"grav": Vector3(0.35, -0.25, 0.12), "damp": 0.2, "scale": Vector2(0.07, 0.12), "box": box, "spin": 220.0,
			"ramp": [Color(0.85, 0.42, 0.12, 0.0), Color(0.82, 0.4, 0.1, 1.0), Color(0.7, 0.3, 0.08, 1.0), Color(0.6, 0.28, 0.1, 0.0)]}
	else:
		o = {"amount": 22, "exact": true, "life": 6.0, "dir": Vector3.UP, "spread": 12.0, "vel": Vector2(0.8, 1.3),
			"grav": Vector3(0.45, 0.12, 0.15), "damp": 0.1, "scale": Vector2(0.7, 1.1), "grow": Vector2(0.6, 3.2), "box": box,
			"spin": 15.0, "ramp": [Color(0.62, 0.6, 0.58, 0.0), Color(0.6, 0.58, 0.56, 0.42), Color(0.7, 0.68, 0.66, 0.0)]}
	var p := Fx.emit(map, at, Fx.quad("smoke"), o)
	if p == null:
		return
	p.one_shot = false
	p.explosiveness = 0.0
	p.preprocess = float(o["life"]) # (already drifting when the round starts)
	p.remove_from_group("drifts")
	p.restart()


static func _wall_trim(map: Node3D, d: Dictionary) -> void:
	var wall_h: float = d["wall_h"]
	var half: float = d["half"]
	var boundary_h: float = float(d.get("boundary_h", wall_h))
	var wain: Color = d.get("wainscot_color", Color(0.4, 0.46, 0.47))
	var trim: Color = d.get("trim_color", Color(0.23, 0.25, 0.265))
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
	var trim: Color = d.get("trim_color", Color(0.23, 0.25, 0.265))
	var finish := str(d.get("trim_mat", "metal"))
	var h := head if head > 0.0 else minf(2.9, wall_h - 0.8)
	var post := 0.2 if width > 1.7 else 0.12 # slim on narrow doors: the wide one touched side walls
	var depth := 0.54 if width > 1.7 else 0.48
	if axis == "x":
		for s: float in [-1.0, 1.0]:
			_visual_box(map, Vector3(center.x + s * (width * 0.5 + post * 0.5), h * 0.5, center.y),
				Vector3(post, h, depth), trim, finish)
		_visual_box(map, Vector3(center.x, h + 0.07, center.y), Vector3(width + post * 2.0, 0.14, depth), trim, finish)
		if head <= 0.0:
			_visual_box(map, Vector3(center.x, (h + 0.14 + wall_h) * 0.5, center.y),
				Vector3(width + post * 2.0, wall_h - (h + 0.14), 0.4), wall_color, wall_kind)
	else:
		for s: float in [-1.0, 1.0]:
			_visual_box(map, Vector3(center.x, h * 0.5, center.y + s * (width * 0.5 + post * 0.5)),
				Vector3(depth, h, post), trim, finish)
		_visual_box(map, Vector3(center.x, h + 0.07, center.y), Vector3(depth, 0.14, width + post * 2.0), trim, finish)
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
## (1.33.0) The maps made for Zombies stand real furniture about: model files, one copy each, sharing their meshes.
static func _add_models(map: Node3D, entries: Array) -> void:
	if entries.is_empty() or DisplayServer.get_name() == "headless":
		return
	var root := Node3D.new()
	root.name = "Models"
	map.add_child(root)
	var scenes := {}
	for e: Array in entries:
		var path := str(e[0])
		if not scenes.has(path):
			scenes[path] = load(path) as PackedScene
		var ps: PackedScene = scenes[path]
		if ps == null:
			push_warning("[PH] map model missing: " + path)
			continue
		var n := ps.instantiate() as Node3D
		n.position = e[1]
		n.rotation.y = deg_to_rad(float(e[2]))
		if e.size() > 4:
			n.scale = Vector3.ONE * float(e[4])
		if e.size() > 5 and str(e[5]) != "":
			n.name = str(e[5])
		if e.size() > 6:
			for f: Vector3 in e[6]: # small flames that move with it
				var fm := MeshInstance3D.new()
				var fb := BoxMesh.new()
				fb.size = Vector3(0.024, 0.055, 0.024)
				fm.mesh = fb
				fm.material_override = Materials.surface("painted", Color(1.0, 0.66, 0.32), false, 2.6)
				fm.position = f + Vector3(0, 0.03, 0)
				fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(fm)
		root.add_child(n, true)
	print("[PH] map models: %d (%d files)" % [entries.size(), scenes.size()])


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
