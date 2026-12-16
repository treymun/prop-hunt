class_name MapDetail
extends RefCounted
## Quality pass 4 (2026-12): small static detail added at build time, after every decoy is
## placed. Everything is visual only (no collision, never a hiding spot) and is batched into
## one mesh per surface kind with the colour in vertex colours, so hundreds of pieces cost a
## handful of draw calls.
##  - Box furniture (desks, counters, cabinets built as plain blocks/solids; a block with
##    "table": true is dressed as a table) gets a worktop
##    with an overhang, a dark toe kick, door and drawer fronts with handles, and knee spaces
##    on desks - on the faces players can actually see.
##  - Long blank wall stretches get pictures, posters, notice boards, whiteboards, vents and
##    safety signs that suit the map; doorways get light switches.
##  - House windows get curtains.

const OUTDOOR_NAMES := ["Garden", "Front garden", "Back garden", "Car park", "Service alley", "School yard", "East lawn", "Outside",
	"Park lawn", "Warehouse floor", "Office floor", "the grounds", "Moonlit Courtyard"]
const FURNITURE_KINDS := ["wood", "painted", "painted_metal", "metal", ""]
const BARE := {6: ["Servants' Cellar", "Flooded Crypt", "Crypt Vault", "Clockwork Belltower"],
	7: ["Maintenance Tunnels", "Substation", "Turbine Hall", "Freight Lift", "The Tracks"],
	8: ["Tidepool Loop", "Wrecked Tugboat", "Cargo Hold", "Lighthouse Tower", "Lantern Room", "Cannery"],
	9: ["Truck Gate", "Crane Yard", "Quay Road", "Fuel Pier", "Container Stacks", "Pump House Row"], # (1.33.0) stone rooms: no pictures hung
	10: ["Station Road", "Via Centrale", "Clocktower Terrace", "Town Hall Square", "Fountain Square", "Market Courtyard",
		"Rue des Arches", "Cooper's Row"], # (1.33.0) the town's streets: no pictures hung
	11: ["Helipad", "Penthouse Roof", "HVAC Deck", "Plant Room", "Water Tower Yard", "Sky Garden", "Crane Catwalk", "North Terrace",
		"South Terrace"], # (1.33.0) the roof: only the lounge has pictures
	12: ["Covered Bridge", "Wheelhouse", "Drying Shed", "Cedar Yard", "Cedar Stacks", "Log Yard", "Timber Lot", "Mill Creek",
		"North Mill", "South Mill", "North Mill Loft", "South Mill Loft"]} # (1.33.0) a working mill: notices only, no pictures
const HANDLE := Color(0.72, 0.72, 0.7)
const KICK := Color(0.09, 0.09, 0.1)

static var _mats := {}
## The current build's z-fighting guard (see ZGuard); null outside MapBuilder.build().
static var zguard: ZGuard = null


## Z-fighting guard (1.19.1). Two box faces that face the same way in the same plane and
## overlap flicker ("z-fighting"): wall bands and door frames flush with the wall, overlapping
## shelf parts, crossing floor lines, tiles over wainscot. MapBuilder grows every map box by a
## whole number of STEPs per face, picked so no two boxes whose faces share a plane (or touch
## edge to edge in one) end up in the same plane. Structure starts at 0 mm; decoration (visual-
## only boxes and Batch details) always lands in front of what it dresses. Visual only: the
## collision shapes keep their exact sizes.
class ZGuard:
	const STEP := 0.0012 # m per level, per face
	const NEAR := 0.0011 # faces closer than this (after growth) would still flicker
	const CELL := 1.5
	const TOUCH := 0.02 # face rectangles this close count as meeting (growth closes the gap)
	const ORDER := 0.03 # parallel faces this close keep their front-to-back order
	const TRIES := 12
	var grid := {} # Vector2i -> [box index]
	var boxes: Array = [] # [AABB, level]
	var relaxed := 0 # boxes that had to let a nearby face change order
	var unresolved := 0 # boxes with no clear level (left as built)

	## Registers something that never grows (floor planes, sign text) so boxes keep behind it.
	func hold(bb: AABB) -> void:
		_add(bb, 0)

	## The level (growth = level * STEP per face) for box `bb`; registers it. `front`: start in
	## front of every face it shares a plane with (decoration over the wall or block it dresses).
	func pick(bb: AABB, min_level: int, front := false) -> int:
		var near := {}
		var gq := bb.grow(ORDER)
		for cx in range(int(floor(gq.position.x / CELL)), int(floor(gq.end.x / CELL)) + 1):
			for cz in range(int(floor(gq.position.z / CELL)), int(floor(gq.end.z / CELL)) + 1):
				for i: int in grid.get(Vector2i(cx, cz), []):
					near[i] = true
		var start := min_level
		var cap := 1 << 20 # highest level allowed
		if front:
			for i: int in near:
				var under := _coplanar(bb, boxes[i][0])
				if under == 1:
					start = maxi(start, int(boxes[i][1]) + 1)
				elif under == 2: # flush with an underside (a wall cap under the ceiling): stay hidden
					cap = mini(cap, int(boxes[i][1]) - 1)
		var order: Array = []
		if cap < start: # behind the underside: shrink if need be
			for t in TRIES:
				order.append(cap - t)
		else:
			for t in TRIES:
				order.append(start + t)
			for t in start:
				order.append(start - 1 - t)
		var thin := minf(bb.size.x, minf(bb.size.y, bb.size.z))
		# strict: no flicker and nearby faces keep their order; relaxed: no flicker only
		for strict in [true, false]:
			for lv: int in order:
				if lv > cap or thin + 2.0 * lv * STEP < 0.002:
					continue
				var ok := true
				for i: int in near:
					if _clash(bb, lv, boxes[i][0], int(boxes[i][1]), strict):
						ok = false
						break
				if ok:
					if not strict:
						relaxed += 1
					_add(bb, lv)
					return lv
		unresolved += 1 # stays as built
		print("[PH] z-fighting guard: no clear level for the box at ", bb)
		_add(bb, 0)
		return 0

	func _add(bb: AABB, lv: int) -> void:
		var idx := boxes.size()
		boxes.append([bb, lv])
		for cx in range(int(floor(bb.position.x / CELL)), int(floor(bb.end.x / CELL)) + 1):
			for cz in range(int(floor(bb.position.z / CELL)), int(floor(bb.end.z / CELL)) + 1):
				var key := Vector2i(cx, cz)
				if not grid.has(key):
					grid[key] = []
				grid[key].append(idx)

	static func _rects_meet(a: AABB, b: AABB, k: int, pad: float) -> bool:
		var u := (k + 1) % 3
		var w := (k + 2) % 3
		return minf(a.end[u], b.end[u]) - maxf(a.position[u], b.position[u]) > -pad 			and minf(a.end[w], b.end[w]) - maxf(a.position[w], b.position[w]) > -pad

	## Same-facing faces of a and b in one plane (before growth), with meeting rectangles:
	## 0 none, 1 a side or top face, 2 only undersides (faces looking down).
	static func _coplanar(a: AABB, b: AABB) -> int:
		var under := false
		for k in 3:
			if not _rects_meet(a, b, k, TOUCH):
				continue
			if absf(a.end[k] - b.end[k]) < NEAR:
				return 1
			if absf(a.position[k] - b.position[k]) < NEAR:
				if k != 1:
					return 1
				if a.position.y > 0.05: # undersides on the floor are never seen
					under = true
		return 2 if under else 0

	## Would a at level la and b at level lb leave two same-facing, meeting faces within NEAR of
	## each other, or swap the order of two that were up to ORDER apart?
	static func _clash(a: AABB, la: int, b: AABB, lb: int, strict := true) -> bool:
		var ga := la * STEP
		var gb := lb * STEP
		for k in 3:
			var d_top := a.end[k] - b.end[k]
			var d_bot := a.position[k] - b.position[k]
			if absf(d_top) >= ORDER and absf(d_bot) >= ORDER:
				continue
			if not _rects_meet(a, b, k, TOUCH):
				continue
			for pair in [[d_top, d_top + ga - gb, false], [-d_bot, -d_bot + ga - gb, true]]: # outward = positive
				var d0: float = pair[0]
				var d1: float = pair[1]
				if absf(d0) >= ORDER:
					continue
				if k == 1 and pair[2] and maxf(a.position.y, b.position.y) < 0.05:
					continue # undersides standing on the floor are never seen
				if absf(d1) < NEAR:
					return true
				if strict and absf(d0) >= NEAR and signf(d0) != signf(d1):
					return true
		return false


## Collects boxes per surface kind and builds them as one ArrayMesh each.
class Batch:
	var map: Node3D
	var tools := {} # kind -> SurfaceTool
	var count := 0

	## Returns how far the z-fighting guard made the box stand out on each side.
	func box(center: Vector3, size: Vector3, color: Color, kind := "painted") -> float:
		kind = Materials.finish(Materials.for_box(kind, center, size), color)
		var st: SurfaceTool = tools.get(kind)
		if st == null:
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[kind] = st
		count += 1
		var h := size * 0.5
		var grown := 0.0
		if MapDetail.zguard != null: # decoration: in front of the block or wall it dresses
			grown = MapDetail.zguard.pick(AABB(center - h, size), 4, true) * ZGuard.STEP
			h += Vector3.ONE * grown
		# +x, -x, +y, -y, +z, -z faces: normal, then two tangent axes
		var faces := [
			# tangent axes chosen so a x b == normal on every face (consistent winding)
			[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
			[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
			[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
		]
		for f: Array in faces:
			var n: Vector3 = f[0]
			var a: Vector3 = f[1]
			var b: Vector3 = f[2]
			var c := center + n * h
			var ea := a * h
			var eb := b * h
			var p0 := c - ea - eb
			var p1 := c + ea - eb
			var p2 := c + ea + eb
			var p3 := c - ea + eb
			for p: Vector3 in [p0, p2, p1, p0, p3, p2]:
				st.set_color(color)
				st.set_normal(n)
				st.add_vertex(p)
		return grown

	func commit(parent: Node3D, name: String, shadows := true) -> void:
		if tools.is_empty():
			return
		var root := Node3D.new()
		root.name = name
		parent.add_child(root)
		for kind: String in tools:
			var st: SurfaceTool = tools[kind]
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = MapDetail.vertex_material(kind)
			if not shadows:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)


## Stable 0..1 hash of an int (per-board / per-item tint variation that is the same every run).
static func hash01(n: int) -> float:
	var h := n * 374761393 + 668265263
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0x7FFFFFFF) / float(0x7FFFFFFF)


## The map surface material for `kind`, tinted per vertex instead of per material.
static func vertex_material(kind: String) -> StandardMaterial3D:
	var key := "%s|%d" % [kind, Materials.quality()]
	if _mats.has(key):
		return _mats[key]
	var m := (Materials.surface(kind if kind != "" else "painted", Color.WHITE) as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Materials.toned(kind if kind != "" else "painted", Color.WHITE)
	_mats[key] = m
	return m


static func dress(map: Node3D, d: Dictionary, map_id: int) -> void:
	var boxes := MapBuilder._solid_boxes(d)
	var furniture := Batch.new()
	var n_furn := _furniture(furniture, d, boxes)
	furniture.commit(map, "FurnitureDetail")
	var decor := Batch.new()
	decor.map = map
	var n_decor := 0
	var n_switch := 0
	if map_id != 4: # the park has no building walls to decorate
		var rng := RandomNumberGenerator.new()
		rng.seed = int(d["seed"]) * 31 + 7
		var blockers := _wall_blockers(map, d)
		for t in MapFlavor.taken:
			blockers.append(t.grow(0.1))
		n_decor = _wall_decor(decor, rng, d, map_id, boxes, blockers)
		n_switch = _switches(decor, d, boxes, map_id)
	if map_id == 2:
		_curtains(decor, d)
	decor.commit(map, "WallDetail", false)
	print("[PH] detail: %d furniture pieces dressed, %d wall decor, %d switches (%d + %d boxes)" % [
		n_furn, n_decor, n_switch, furniture.count, decor.count])


# ---------------------------------------------------------------------------- furniture

## Floor heights furniture can stand on: the ground and any upper floor slab.
static func _floor_levels(d: Dictionary) -> Array:
	var out: Array = (d.get("levels", [0.0]) as Array).duplicate()
	for r in d.get("upper_rooms", []):
		var y := float(r[3])
		if not out.has(y):
			out.append(y)
	return out


static func _furniture(b: Batch, d: Dictionary, boxes: Array) -> int:
	var items: Array = [] # [center, size, color, kind, has_top]
	for blk: Dictionary in d["blocks"]:
		if bool(blk.get("plain", false)):
			continue # pallet loads, conveyors: boxes that must not grow drawers
		var r: Vector4 = blk["r"]
		var h := float(blk["h"])
		items.append([Vector3(r.x, h * 0.5, r.y), Vector3(r.z, h, r.w), blk.get("color", Color(0.4, 0.32, 0.25)),
			str(blk.get("mat", "")), blk.has("top"), bool(blk.get("table", false))])
	var levels := _floor_levels(d)
	for s in d.get("solids", []):
		var c: Vector3 = s[0]
		var sz: Vector3 = s[1]
		var bottom := c.y - sz.y * 0.5
		var on_floor := false
		for lv: float in levels:
			if absf(bottom - lv) < 0.06:
				on_floor = true
		if on_floor:
			items.append([c, sz, s[2], str(s[3]) if s.size() > 3 else "", false, false])
	var n := 0
	for it: Array in items:
		var c: Vector3 = it[0]
		var s: Vector3 = it[1]
		var kind: String = it[3]
		var col: Color = it[2]
		if s.y < 0.45 or s.y > 1.25 or minf(s.x, s.z) < 0.45 or maxf(s.x, s.z) > 16.0:
			continue
		if not FURNITURE_KINDS.has(kind):
			continue
		if kind == "":
			kind = Materials.guess_block(col)
			if kind != "wood" and kind != "painted":
				continue
		_dress_piece(b, d, boxes, c, s, col, kind, bool(it[4]), bool(it[5]))
		n += 1
	return n


static func _dress_piece(b: Batch, d: Dictionary, boxes: Array, c: Vector3, s: Vector3, col: Color,
		kind: String, has_top: bool, is_table := false) -> void:
	var top_y := c.y + s.y * 0.5
	var bottom := c.y - s.y * 0.5
	# Worktop: overhangs 2.5 cm, a shade off the body (laminate counters get a stone-grey top).
	var top_col := col.darkened(0.18) if kind == "wood" else col.lerp(Color(0.62, 0.6, 0.57), 0.55)
	var top_kind := "wood" if kind == "wood" else ("metal" if kind == "metal" else "worktop")
	if kind == "metal":
		top_col = Color(0.7, 0.71, 0.72)
	b.box(Vector3(c.x, top_y - 0.018, c.z), Vector3(s.x + 0.05, 0.045, s.z + 0.05), top_col, top_kind)
	# Toe kick: a dark band that reads as a recessed plinth.
	var low := s.y < 0.62
	var kick_h := 0.05 if low else 0.09
	b.box(Vector3(c.x, bottom + kick_h * 0.5, c.z), Vector3(s.x + 0.008, kick_h, s.z + 0.008), KICK, "painted")
	if low:
		return # coffee tables, benches and TV units: top and plinth are enough
	# blocks marked "table" (dining and meeting tables) get legs and an apron, never drawers
	var desk := not is_table and s.y <= 0.8 and minf(s.x, s.z) <= 1.2
	# Fronts on every face a player can see (a face against a wall or another unit is skipped).
	for side in 4:
		var nrm := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][side] as Vector2
		var along_x := absf(nrm.y) > 0.5
		var length := s.x if along_x else s.z
		var depth := s.z if along_x else s.x
		if length < 0.55:
			continue
		var face_c := Vector2(c.x, c.z) + nrm * (depth * 0.5)
		var tng := Vector2(1, 0) if along_x else Vector2(0, 1)
		var seen := 0
		for f: float in [-0.35, 0.0, 0.35]:
			var p := face_c + nrm * 0.3 + tng * (f * length)
			if not MapBuilder._blocked(boxes, d, p, bottom + 0.2, top_y - 0.1):
				seen += 1
		if seen < 2:
			continue
		if desk and length >= 1.6 and length > depth * 1.4:
			_desk_front(b, face_c, nrm, tng, length, bottom + kick_h, top_y - 0.045, col)
		elif s.y <= 0.8:
			_table_front(b, face_c, nrm, tng, length, bottom + kick_h, top_y - 0.045, col)
		else:
			_cabinet_front(b, face_c, nrm, tng, length, bottom + kick_h, top_y - 0.045, col, kind)


## Doors and drawers across one face, with gaps and bar handles.
static func _cabinet_front(b: Batch, face_c: Vector2, nrm: Vector2, tng: Vector2, length: float,
		y0: float, y1: float, col: Color, kind: String) -> void:
	var units := maxi(1, roundi(length / 0.6))
	var uw := length / float(units)
	var panel_col := col.lightened(0.07)
	var pk := "wood" if kind == "wood" else "painted"
	var h := y1 - y0
	for i in units:
		var u := -length * 0.5 + uw * (float(i) + 0.5)
		var drawers := (i % 3 == 1) and h > 0.6
		if drawers:
			var rows := 3
			var rh := (h - 0.02) / float(rows)
			for r in rows:
				var yc := y0 + 0.01 + rh * (float(r) + 0.5)
				_panel(b, face_c, nrm, tng, u, yc, uw - 0.012, rh - 0.012, panel_col, pk)
				_handle(b, face_c, nrm, tng, u, yc + rh * 0.22, minf(0.16, uw * 0.4), true)
		else:
			var top_drawer := h > 0.6
			var door_h := h - (0.2 if top_drawer else 0.0) - 0.02
			var yc := y0 + 0.01 + door_h * 0.5
			_panel(b, face_c, nrm, tng, u, yc, uw - 0.012, door_h - 0.006, panel_col, pk)
			var hx := u + (uw * 0.36 if i % 2 == 0 else -uw * 0.36)
			_handle(b, face_c, nrm, tng, hx, yc + door_h * 0.32, 0.12, false)
			if top_drawer:
				var dy := y1 - 0.11
				_panel(b, face_c, nrm, tng, u, dy, uw - 0.012, 0.18, panel_col, pk)
				_handle(b, face_c, nrm, tng, u, dy, minf(0.16, uw * 0.4), true)


## A desk: drawer pedestals at both ends and a shadowed knee space between.
static func _desk_front(b: Batch, face_c: Vector2, nrm: Vector2, tng: Vector2, length: float,
		y0: float, y1: float, col: Color) -> void:
	var ped := minf(0.45, length * 0.28)
	var h := y1 - y0
	var panel_col := col.lightened(0.07)
	for s: float in [-1.0, 1.0]:
		var u := s * (length * 0.5 - ped * 0.5)
		var rh := (h - 0.02) / 3.0
		for r in 3:
			var yc := y0 + 0.01 + rh * (float(r) + 0.5)
			_panel(b, face_c, nrm, tng, u, yc, ped - 0.014, rh - 0.012, panel_col, "wood")
			_handle(b, face_c, nrm, tng, u, yc + rh * 0.2, 0.12, true)
	# knee space: a dark recess panel with a lighter modesty board at the back
	var knee := length - ped * 2.0 - 0.04
	_panel(b, face_c, nrm, tng, 0.0, y0 + h * 0.5 - 0.02, knee, h - 0.08, col.darkened(0.62), "painted", 0.004)


## A table: an apron under the top, corner legs and a shadowed gap between them.
static func _table_front(b: Batch, face_c: Vector2, nrm: Vector2, tng: Vector2, length: float,
		y0: float, y1: float, col: Color) -> void:
	var h := y1 - y0
	_panel(b, face_c, nrm, tng, 0.0, y1 - 0.05, length - 0.02, 0.09, col.lightened(0.05), "wood")
	for s: float in [-1.0, 1.0]:
		_panel(b, face_c, nrm, tng, s * (length * 0.5 - 0.05), y0 + h * 0.5, 0.09, h, col.darkened(0.08), "wood", 0.012)
	_panel(b, face_c, nrm, tng, 0.0, y0 + (h - 0.1) * 0.5, length - 0.22, h - 0.1, col.darkened(0.65), "painted", 0.004)


static func _panel(b: Batch, face_c: Vector2, nrm: Vector2, tng: Vector2, u: float, yc: float,
		w: float, h: float, col: Color, kind: String, proud := 0.008) -> void:
	var p := face_c + tng * u + nrm * (proud * 0.5)
	var size := Vector3(w if absf(tng.x) > 0.5 else proud, h, proud if absf(tng.x) > 0.5 else w)
	b.box(Vector3(p.x, yc, p.y), size, col, kind)


static func _handle(b: Batch, face_c: Vector2, nrm: Vector2, tng: Vector2, u: float, yc: float,
		w: float, horizontal: bool) -> void:
	var p := face_c + tng * u + nrm * 0.022
	var hw := w if horizontal else 0.016
	var hh := 0.016 if horizontal else w
	var size := Vector3(hw if absf(tng.x) > 0.5 else 0.02, hh, 0.02 if absf(tng.x) > 0.5 else hw)
	b.box(Vector3(p.x, yc, p.y), size, HANDLE, "metal")


# ---------------------------------------------------------------------------- walls

## Things a wall decoration must not overlap: windows, doorways, panels, signs and tall
## props. Each is an AABB (world space).
## What a wall item must keep clear of. `tight`: with less air around it. `props`: tall props that stand in front too.
static func _wall_blockers(map: Node3D, d: Dictionary, tight := false, props := true) -> Array:
	var out: Array = []
	var air := 0.15 if tight else 0.6
	var wall_h: float = d["wall_h"]
	for w in d.get("windows", []):
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		var yaw := int(round(float(w[2]))) % 180
		var size := Vector3(s.x + air, s.y + air, 0.8) if yaw == 0 else Vector3(0.8, s.y + air, s.x + air)
		out.append(AABB(c - size * 0.5, size))
	for dw in d.get("doorways", []) + d.get("gaps", []):
		var p: Vector2 = dw[0]
		var wd := float(dw[1]) + (0.55 if tight else 1.2)
		var size := Vector3(wd, wall_h * 2.0, 1.2) if str(dw[2]) == "x" else Vector3(1.2, wall_h * 2.0, wd)
		var low := 3.2 if dw.size() > 4 and float(dw[4]) > 1.0 else 0.0 # (a door upstairs only)
		out.append(AABB(Vector3(p.x, low, p.y) - Vector3(size.x, 0, size.z) * 0.5, size))
	for key in ["wall_panels", "lit_panels"]:
		var no := -1
		for p in d.get(key, []):
			no += 1
			if key == "wall_panels" and MapFlavor.gone.has(no):
				continue
			var c: Vector3 = p[0]
			var s: Vector3 = p[1]
			out.append(AABB(c - s * 0.5, s).grow(0.07 if tight else 0.25))
	for sg in d.get("signs", []):
		var pos: Vector3 = sg[0]
		var wd := float(sg[3]) + (0.16 if tight else 0.6)
		var yaw := int(round(float(sg[1]))) % 180
		var size := Vector3(wd, 1.1, 0.8) if yaw == 0 else Vector3(0.8, 1.1, wd)
		out.append(AABB(pos - size * 0.5, size))
	if not props:
		return out
	# Every placed prop taller than a table top (shelves, machines, lamps, plants) and all
	# look-alike set dressing above waist height.
	for n in map.get_children():
		if not n.is_in_group("decoy"):
			continue
		var s := PropLibrary.size(int(n.get_meta("prop_id", 0)))
		var p: Vector3 = (n as Node3D).position
		var r := maxf(s.x, s.z) * 0.5 + 0.1
		if s.y > 0.9:
			out.append(AABB(Vector3(p.x - r, p.y, p.z - r), Vector3(r * 2.0, s.y + 0.15, r * 2.0)))
	for e in d.get("set_dressing", []):
		var s := PropLibrary.size(int(e[0]))
		var p: Vector3 = e[1]
		var r := maxf(s.x, s.z) * 0.5 + 0.1
		out.append(AABB(Vector3(p.x - r, p.y, p.z - r), Vector3(r * 2.0, s.y + 0.15, r * 2.0)))
	for e in d.get("models", []): # (1.33.0)
		var s: Vector3 = e[3]
		var p: Vector3 = e[1]
		var r := maxf(s.x, s.z) * 0.5 + 0.1
		out.append(AABB(Vector3(p.x - r, p.y, p.z - r), Vector3(r * 2.0, s.y + 0.15, r * 2.0)))
	return out


static func _indoor(d: Dictionary, map_id: int, p: Vector3) -> bool:
	var name := MapBuilder.room_at(map_id, p)
	return name != "" and not OUTDOOR_NAMES.has(name)


## Every vertical wall face as [axis ("x" = runs along x), fixed coord, a, b, normal sign].
## `edge`: the map's own boundary counts as a wall too (the prop hunt buildings, whose outer walls stand on it). (1.35.1) The
## shooter and Zombies maps say no: their boundary is open air, a railing or a fence, and pictures hung on it floated in the sky.
static func _faces(d: Dictionary, edge := true) -> Array:
	var out: Array = []
	var half: float = d["half"]
	for w: Vector4 in d["walls"]:
		if w.z >= w.w:
			out.append(["x", w.y + w.w * 0.5, w.x - w.z * 0.5, w.x + w.z * 0.5, 1.0])
			out.append(["x", w.y - w.w * 0.5, w.x - w.z * 0.5, w.x + w.z * 0.5, -1.0])
		else:
			out.append(["z", w.x + w.z * 0.5, w.y - w.w * 0.5, w.y + w.w * 0.5, 1.0])
			out.append(["z", w.x - w.z * 0.5, w.y - w.w * 0.5, w.y + w.w * 0.5, -1.0])
	# Tall thin solids are wall pieces too (Supermarket and House shells are built as solids).
	for so in d.get("solids", []):
		var c: Vector3 = so[0]
		var sz: Vector3 = so[1]
		if sz.y < 2.2 or minf(sz.x, sz.z) > 0.8 or maxf(sz.x, sz.z) < 1.5 or c.y - sz.y * 0.5 > 0.1:
			continue
		if sz.x >= sz.z:
			out.append(["x", c.z + sz.z * 0.5, c.x - sz.x * 0.5, c.x + sz.x * 0.5, 1.0])
			out.append(["x", c.z - sz.z * 0.5, c.x - sz.x * 0.5, c.x + sz.x * 0.5, -1.0])
		else:
			out.append(["z", c.x + sz.x * 0.5, c.z - sz.z * 0.5, c.z + sz.z * 0.5, 1.0])
			out.append(["z", c.x - sz.x * 0.5, c.z - sz.z * 0.5, c.z + sz.z * 0.5, -1.0])
	if not edge:
		return out
	var f := half - 0.25
	out.append(["x", -f, -f, f, 1.0])
	out.append(["x", f, -f, f, -1.0])
	out.append(["z", -f, -f, f, 1.0])
	out.append(["z", f, -f, f, -1.0])
	return out


static func _wall_decor(b: Batch, rng: RandomNumberGenerator, d: Dictionary, map_id: int, boxes: Array,
		blockers: Array) -> int:
	var wall_h: float = d["wall_h"]
	var levels := _floor_levels(d)
	var placed := 0
	var step := 0.25
	for face: Array in _faces(d, map_id <= 5):
		var axis: String = face[0]
		var fixed: float = face[1]
		var sgn: float = face[4]
		var a: float = face[2] + 0.3
		var bb: float = face[3] - 0.3
		if bb - a < 1.3:
			continue
		for lv: float in levels:
			var top := lv + (3.2 if levels.size() > 1 else wall_h)
			var yc := lv + 1.6
			var free: Array[bool] = []
			var t := a
			while t <= bb:
				free.append(_spot_free(d, map_id, boxes, blockers, axis, fixed, sgn, t, lv, top))
				t += step
			# runs of free spots -> decorations spaced along the run
			var i := 0
			while i < free.size():
				if not free[i]:
					i += 1
					continue
				var j := i
				while j + 1 < free.size() and free[j + 1]:
					j += 1
				var run_a := a + float(i) * step
				var run_b := a + float(j) * step
				var run := run_b - run_a
				if run >= 1.3:
					var count := maxi(1, int(run / 4.2) + (1 if run > 3.2 else 0))
					count = mini(count, maxi(1, int(run / 2.4)))
					for k in count:
						var along := run_a + run * (float(k) + 0.5) / float(count)
						var maxw := minf(1.5, run / float(count) - 0.5)
						if maxw < 0.5:
							continue
						_decor_item(b, rng, map_id, axis, fixed, sgn, along, yc, maxw, top, lv)
						placed += 1
				i = j + 1
	return placed


static func _spot_free(d: Dictionary, map_id: int, boxes: Array, blockers: Array, axis: String,
		fixed: float, sgn: float, t: float, lv: float, top: float) -> bool:
	var nrm := Vector2(0, sgn) if axis == "x" else Vector2(sgn, 0)
	var on_face := Vector2(t, fixed) if axis == "x" else Vector2(fixed, t)
	var front := on_face + nrm * 0.35
	var deep := on_face + nrm * 1.2 # room rects can stop short of the walls (School: 1 m)
	if not _indoor(d, map_id, Vector3(deep.x, lv + 1.5, deep.y)):
		return false
	if BARE.has(map_id) and (BARE[map_id] as Array).has(MapBuilder.room_at(map_id, Vector3(deep.x, lv + 1.5, deep.y))):
		return false
	# there must be wall right behind, and open room in front (no shelf, rack or counter top)
	if not MapBuilder._blocked(boxes, d, on_face - nrm * 0.1, lv + 1.2, lv + 2.0) and absf(fixed) < float(d["half"]) - 0.3:
		return false
	if MapBuilder._blocked(boxes, d, front, lv + 1.0, lv + 2.3) or MapBuilder._blocked(boxes, d, on_face + nrm * 0.08, lv + 1.1, lv + 2.1):
		return false
	var probe := AABB(Vector3(front.x - 0.06, lv + 1.0, front.y - 0.06) - Vector3(nrm.x, 0, nrm.y) * 0.3,
		Vector3(0.12, 1.3, 0.12) + Vector3(absf(nrm.x), 0, absf(nrm.y)) * 0.45)
	for bx: AABB in blockers:
		if bx.intersects(probe):
			return false
	return true


## One decoration centred at `along` on the face; style picked to suit the map.
static func _decor_item(b: Batch, rng: RandomNumberGenerator, map_id: int, axis: String, fixed: float,
		sgn: float, along: float, yc: float, maxw: float, top: float, lv: float) -> void:
	var nrm := Vector3(0, 0, sgn) if axis == "x" else Vector3(sgn, 0, 0)
	var base := Vector3(along, yc, fixed) if axis == "x" else Vector3(fixed, yc, along)
	var styles: Array = {
		0: ["board", "poster", "vent", "poster", "frame"],
		1: ["frame", "whiteboard", "frame", "board", "vent", "frame"],
		2: ["frame", "frame", "mirror", "frame", "shelf", "frame"],
		3: ["poster", "poster", "vent", "poster", "board"],
		5: ["poster", "board", "frame", "poster", "vent", "whiteboard"],
		6: ["frame", "frame", "mirror", "frame", "frame"], # (1.33.0) oil paintings in gilt, a looking glass
		7: ["poster", "vent", "poster", "board", "vent"], # (1.33.0) the Metro: adverts, notices, vents
		8: ["poster", "board", "poster", "poster"], # (1.33.0) the Pier: show bills, notices
		9: ["board", "vent", "poster", "board"], # (1.33.0) the Dockyard: notice boards, vents
		10: ["board", "frame", "poster"], # (1.33.0) the Plaza: the Town Hall's notices and portraits, the cellar's bills
		11: ["frame", "frame", "mirror"], # (1.33.0) the Penthouse Lounge: prints and a mirror
		12: ["board"], # (1.33.0) the mill: notice boards
	}.get(map_id, ["frame"])
	var style: String = styles[rng.randi() % styles.size()]
	if style in ["board", "whiteboard", "poster"]: # nobody holds a meeting in the washroom
		var room := MapBuilder.room_at(map_id, Vector3(base.x, lv + 1.0, base.z) + nrm * 0.8).to_lower()
		for wet: String in ["toilet", "wc", "bath", "shower", "suite", "changing", "first aid", "nurse", "wellness"]:
			if wet in room:
				style = "frame" if style == "poster" else "vent"
	match style:
		"frame":
			var w := minf(maxw, rng.randf_range(0.6, 1.1))
			var h := w * rng.randf_range(0.62, 0.85)
			_art(b, rng, base, nrm, axis, w, h)
			if maxw > 2.2 and rng.randf() < 0.5: # a pair
				var off := (Vector3(w * 0.5 + 0.35, 0, 0) if axis == "x" else Vector3(0, 0, w * 0.5 + 0.35))
				_art(b, rng, base + off, nrm, axis, w * 0.55, h * 0.55)
		"poster":
			var w := minf(maxw, rng.randf_range(0.55, 0.8))
			_poster(b, rng, base + Vector3(0, 0.05, 0), nrm, axis, w, w * 1.4)
		"board":
			_notice(b, rng, base, nrm, axis, minf(maxw, rng.randf_range(0.9, 1.3)), 0.75)
		"whiteboard":
			var w := minf(maxw, 1.5)
			_flat(b, base, nrm, axis, w + 0.06, 0.96, 0.025, Color(0.55, 0.57, 0.6), "metal")
			var g := _flat(b, base, nrm, axis, w, 0.9, 0.032, Color(0.94, 0.95, 0.94), "painted")
			_flat(b, base + Vector3(0, -0.5, 0), nrm, axis, w * 0.7, 0.04, 0.08, Color(0.55, 0.57, 0.6), "metal")
			MapBoards.white(b.map, base + nrm * (0.034 + g), nrm, w - 0.02, 0.88)
		"vent":
			var vy := minf(top - 0.45, lv + 2.7)
			var vb := Vector3(base.x, vy, base.z)
			_flat(b, vb, nrm, axis, 0.6, 0.32, 0.03, Color(0.78, 0.79, 0.8), "painted_metal")
			for k in 5:
				_flat(b, vb + Vector3(0, -0.12 + 0.06 * float(k), 0), nrm, axis, 0.52, 0.018, 0.042, Color(0.5, 0.52, 0.54), "painted_metal")
		"mirror":
			_flat(b, base + Vector3(0, 0.1, 0), nrm, axis, 0.62, 0.92, 0.03, Color(0.32, 0.22, 0.14), "wood")
			_flat(b, base + Vector3(0, 0.1, 0), nrm, axis, 0.52, 0.82, 0.036, Color(0.82, 0.86, 0.9), "metal")
		"shelf":
			var w := minf(maxw, 1.0)
			_flat(b, base + Vector3(0, -0.15, 0), nrm, axis, w, 0.035, 0.24, Color(0.45, 0.32, 0.2), "wood")
			var x := -w * 0.42
			while x < w * 0.42:
				var bw := rng.randf_range(0.03, 0.06)
				var bh := rng.randf_range(0.18, 0.26)
				var off := (Vector3(x, -0.13 + bh * 0.5, 0) if axis == "x" else Vector3(0, -0.13 + bh * 0.5, x))
				var bc := Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.7), rng.randf_range(0.35, 0.8))
				_flat(b, base + off, nrm, axis, bw, bh, 0.17, bc, "painted")
				x += bw + 0.008
				if rng.randf() < 0.08:
					x += 0.12


## Framed picture: frame, mat and one of the painted pictures (MapArt).
static func _art(b: Batch, rng: RandomNumberGenerator, c: Vector3, nrm: Vector3, axis: String, w: float, h: float) -> void:
	if MapBuilder._build_id == 6: # (1.33.0) the Manor: oil paintings in heavy gilt, no mount
		var gilt := [Color(0.6, 0.46, 0.2), Color(0.5, 0.36, 0.15), Color(0.2, 0.12, 0.07)][rng.randi() % 3] as Color
		_flat(b, c, nrm, axis, w + 0.1, h + 0.1, 0.05, gilt, "metal")
		var liner := _flat(b, c, nrm, axis, w - 0.02, h - 0.02, 0.058, gilt.darkened(0.45), "wood")
		MapArt.hang(MapBuilder._build_id, c + nrm * (0.06 + liner), nrm, w - 0.06, h - 0.06)
		return
	var frame := [Color(0.12, 0.1, 0.09), Color(0.45, 0.3, 0.18), Color(0.8, 0.78, 0.72), Color(0.62, 0.5, 0.25)][rng.randi() % 4] as Color
	_flat(b, c, nrm, axis, w, h, 0.035, frame, "wood")
	var g := _flat(b, c, nrm, axis, w - 0.07, h - 0.07, 0.04, Color(0.93, 0.92, 0.88), "painted")
	var rim := minf(0.16, minf(w, h) * 0.3)
	MapArt.hang(MapBuilder._build_id, c + nrm * (0.042 + g), nrm, w - rim, h - rim)


static func _poster(b: Batch, rng: RandomNumberGenerator, c: Vector3, nrm: Vector3, axis: String, w: float, h: float) -> void:
	var edge := Color(0.95, 0.94, 0.9) if rng.randf() < 0.6 else Color(0.14, 0.14, 0.16)
	var g := _flat(b, c, nrm, axis, w, h, 0.012, edge, "painted")
	MapArt.hang(MapBuilder._build_id, c + nrm * (0.014 + g), nrm, w - 0.03, h - 0.03)


static func _notice(b: Batch, rng: RandomNumberGenerator, c: Vector3, nrm: Vector3, axis: String, w: float, h: float) -> void:
	_flat(b, c, nrm, axis, w + 0.05, h + 0.05, 0.025, Color(0.36, 0.25, 0.16), "wood")
	var g := _flat(b, c, nrm, axis, w, h, 0.03, Color(0.72, 0.56, 0.38), "fabric")
	MapBoards.notes(b.map, c + nrm * (0.034 + g), nrm, w, h, MapBuilder._build_id)


static func _along(axis: String, v: float) -> Vector3:
	return Vector3(v, 0, 0) if axis == "x" else Vector3(0, 0, v)


## A flat box on a wall face: width along the wall, height, and how far it stands out.
static func _flat(b: Batch, c: Vector3, nrm: Vector3, axis: String, w: float, h: float, depth: float,
		col: Color, kind: String) -> float:
	var size := Vector3(w, h, depth) if axis == "x" else Vector3(depth, h, w)
	return b.box(c + nrm * (depth * 0.5), size, col, kind)


## Light switch plates beside every interior doorway, on each side that is indoors.
static func _switches(b: Batch, d: Dictionary, boxes: Array, map_id: int) -> int:
	var n := 0
	var levels := _floor_levels(d)
	for dw in d.get("doorways", []):
		if dw.size() > 4 and float(dw[4]) > 1.0 and levels.size() == 1:
			continue # a door upstairs only: no switch beside the solid wall under it
		var p: Vector2 = dw[0]
		var wd := float(dw[1])
		var axis := str(dw[2])
		var tng := Vector2(1, 0) if axis == "x" else Vector2(0, 1)
		var nrm := Vector2(0, 1) if axis == "x" else Vector2(1, 0)
		for lv: float in levels:
			for s: float in [-1.0, 1.0]:
				# find the wall face on this side of the opening
				var spot := p + tng * (wd * 0.5 + 0.38)
				var k := 0.0
				var face := -1.0
				while k < 0.6:
					if not MapBuilder._blocked(boxes, d, spot + nrm * s * k, lv + 1.0, lv + 1.4):
						face = k
						break
					k += 0.02
				if face < 0.0 or face < 0.05:
					continue
				if not MapBuilder._blocked(boxes, d, spot + nrm * s * (face - 0.04), lv + 1.0, lv + 1.4):
					continue
				var c := spot + nrm * s * face
				if not _indoor(d, map_id, Vector3(c.x + nrm.x * s, lv + 1.2, c.y + nrm.y * s)):
					continue
				var n3 := Vector3(nrm.x * s, 0, nrm.y * s)
				var ax := "x" if axis == "x" else "z"
				_flat(b, Vector3(c.x, lv + 1.2, c.y), n3, ax, 0.085, 0.12, 0.012, Color(0.93, 0.92, 0.88), "painted")
				_flat(b, Vector3(c.x, lv + 1.2, c.y), n3, ax, 0.022, 0.04, 0.02, Color(0.85, 0.84, 0.8), "painted")
				var spots: Array = b.map.get_meta("switch_spots", []) # (1.32.0: MapSwitches makes a few of them work)
				spots.append([Vector3(c.x, lv + 1.2, c.y), n3])
				b.map.set_meta("switch_spots", spots)
				n += 1
	return n


## House windows: a curtain rail and two gathered drapes on the room side.
static func _curtains(b: Batch, d: Dictionary) -> void:
	var rooms := MapRooms.of(b.map)
	var palette := [Color(0.62, 0.22, 0.2), Color(0.25, 0.36, 0.55), Color(0.82, 0.76, 0.6), Color(0.35, 0.48, 0.34)]
	var i := 0
	for w in d.get("windows", []):
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		var yaw := int(round(float(w[2]))) % 180
		var axis := "x" if yaw == 0 else "z"
		var nrm2 := Vector2(0, 1) if axis == "x" else Vector2(1, 0)
		for sg: float in [-1.0, 1.0]:
			var test := Vector3(c.x + nrm2.x * sg * 1.2, c.y, c.z + nrm2.y * sg * 1.2)
			if not _indoor(d, 2, test):
				continue
			var nrm := Vector3(nrm2.x * sg, 0, nrm2.y * sg)
			var face := c + nrm * 0.22 # the window frame/sill stands ~0.2 m proud of the glass
			var col: Color = palette[int(i / 2.0) % palette.size()]
			var rail_w := s.x + 0.7
			var top := c.y + s.y * 0.5 + 0.2
			_flat(b, Vector3(face.x, top, face.z) + nrm * 0.055, nrm, axis, rail_w, 0.035, 0.035, Color(0.2, 0.18, 0.16), "metal")
			var drop := s.y + 0.55
			for side: float in [-1.0, 1.0]:
				_flat(b, Vector3(face.x, top, face.z) + _along(axis, side * (rail_w * 0.5 - 0.05)) - nrm * 0.05, nrm, axis, 0.03, 0.03, 0.2,
					Color(0.2, 0.18, 0.16), "metal") # what the rail hangs on
				var off := _along(axis, side * (s.x * 0.5 + 0.12))
				if rooms: # cloth that stirs (1.23.0: it was three flat boxes)
					rooms.drape(Vector3(face.x, top - 0.015, face.z) + off + nrm * 0.055, nrm, 0.36, drop, col)
			i += 1
