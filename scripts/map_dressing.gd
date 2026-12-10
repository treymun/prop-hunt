class_name MapDressing
extends RefCounted
## Map pass 3 dressing, merged into every map definition by MapBuilder.defs(): pallet and
## server racks, wall decor, the new Tripo props and per-room detail. It lives apart from
## map.gd so the hand-built layouts there stay readable. Uses the same keys as a map
## definition (see the key list at the top of map.gd); arrays are appended to the map's own.
## Placement rules: keep doorways and the 1.3 m in front of them clear, keep 2 m around both
## spawns, and keep real decoys (fixed_decoys) within the smoke test's 200-330 per map.

const RACK_BLUE := Color(0.2, 0.32, 0.55)
const RACK_ORANGE := Color(0.92, 0.42, 0.1)
const DECK := Color(0.56, 0.44, 0.3)
const FRAME_DARK := Color(0.16, 0.14, 0.13)


static func merge(d: Dictionary, map_id: int) -> void:
	var x := extra(map_id)
	for k: String in x:
		if d.has(k) and d[k] is Array:
			(d[k] as Array).append_array(x[k])
		else:
			d[k] = x[k]
	tidy(d, map_id)


## This map's additions only (tools/dress_check.gd checks them against the base layout).
static func extra(map_id: int) -> Dictionary:
	var x := {}
	match map_id:
		0: _warehouse(x)
		1: _office(x)
		2: _house(x)
		3: _supermarket(x)
		4: _playground(x)
		5: _school(x)
	return x


static func _push(x: Dictionary, key: String, item: Variant) -> void:
	if not x.has(key):
		x[key] = []
	(x[key] as Array).append(item)


static func _id(prop_name: String) -> int:
	return PropLibrary.id_of(prop_name)


## Real hiding spot (counts toward the decoy budget).
static func _decoy(x: Dictionary, prop_name: String, pos: Vector3, yaw := 0.0) -> void:
	_push(x, "fixed_decoys", [_id(prop_name), pos, yaw])


## Look-alike visual only (no collision, never a hiding spot).
static func _dress(x: Dictionary, prop_name: String, pos: Vector3, yaw := 0.0) -> void:
	_push(x, "set_dressing", [_id(prop_name), pos, yaw])


## Steel pallet rack: kick plate, blue uprights at every bay, walkable timber decks with
## orange beams, look-alike stock on the decks and real decoys on the bottom plate.
static func _rack(x: Dictionary, c: Vector2, length: float, along_x: bool, levels: Array,
		stock: Array, floor_stock: Array, salt := 0) -> void:
	var depth := 1.1
	var sx := length if along_x else depth
	var sz := depth if along_x else length
	var top := float(levels[levels.size() - 1]) + 0.35
	_push(x, "blocks", {"r": Vector4(c.x, c.y, sx, sz), "h": 0.12, "color": Color(0.24, 0.25, 0.27), "mat": "metal"})
	var bays := maxi(1, roundi(length / 2.7))
	var bay := length / float(bays)
	for i in bays + 1:
		var off := clampf(-length / 2.0 + float(i) * bay, -length / 2.0 + 0.05, length / 2.0 - 0.05)
		for side: float in [-1.0, 1.0]:
			var a := Vector2(off, side * (depth / 2.0 - 0.05))
			var p := c + (a if along_x else Vector2(a.y, a.x))
			_push(x, "blocks", {"r": Vector4(p.x, p.y, 0.09, 0.09), "h": top, "color": RACK_BLUE, "mat": "painted_metal"})
		# diagonal-free side bracing reads as a ladder frame
		for ly: float in [0.6, 1.6, 2.6]:
			if ly < top:
				var e := c + (Vector2(off, 0) if along_x else Vector2(0, off))
				var bs := Vector3(0.05, 0.05, depth - 0.1) if along_x else Vector3(depth - 0.1, 0.05, 0.05)
				_push(x, "wall_panels", [Vector3(e.x, ly, e.y), bs, RACK_BLUE, "painted_metal"])
	for ly: float in levels:
		_push(x, "platforms", {"r": Vector4(c.x, c.y, sx - 0.04, sz - 0.04), "y": ly, "t": 0.05, "color": DECK, "mat": "wood"})
		for side: float in [-1.0, 1.0]:
			var bpos := Vector3(c.x, ly - 0.07, c.y + side * depth / 2.0) if along_x \
				else Vector3(c.x + side * depth / 2.0, ly - 0.07, c.y)
			var bsize := Vector3(length, 0.11, 0.05) if along_x else Vector3(0.05, 0.11, length)
			_push(x, "wall_panels", [bpos, bsize, RACK_ORANGE, "painted_metal"])
	# stock: two slots per bay on every deck, varied by salt so racks never repeat exactly
	var n := 0
	for li in levels.size():
		var ly: float = levels[li]
		for i in bays:
			for s in 2:
				var off := -length / 2.0 + (float(i) + 0.27 + 0.46 * float(s)) * bay
				var p := c + (Vector2(off, 0) if along_x else Vector2(0, off))
				var pick: String = stock[(n * 7 + salt + li * 3) % stock.size()]
				n += 1
				if (n + salt) % 5 == 0:
					continue # an empty slot here and there
				var yaw := (0.0 if along_x else 90.0) + float((n * 37 + salt) % 21 - 10)
				_dress(x, pick, Vector3(p.x, ly + 0.025, p.y), yaw)
	for i in floor_stock.size():
		var off := -length / 2.0 + (float(i) + 0.5) * length / float(floor_stock.size())
		var p := c + (Vector2(off, 0) if along_x else Vector2(0, off))
		_decoy(x, floor_stock[i], Vector3(p.x, 0.12, p.y), (0.0 if along_x else 90.0) + float(i * 23 % 30 - 15))


## Framed picture on a wall. `normal` is the wall's facing direction (Vector3.LEFT etc.);
## pos is the centre point on the wall surface.
static func _frame(x: Dictionary, pos: Vector3, normal: Vector3, w: float, h: float, art: Color,
		frame := FRAME_DARK) -> void:
	var thin_x := absf(normal.x) > 0.5
	var outer := Vector3(0.035, h, w) if thin_x else Vector3(w, h, 0.035)
	var inner := Vector3(0.012, h - 0.1, w - 0.1) if thin_x else Vector3(w - 0.1, h - 0.1, 0.012)
	_push(x, "wall_panels", [pos + normal * 0.02, outer, frame, "wood"])
	_push(x, "wall_panels", [pos + normal * 0.042, inner, art, "painted"])
	# two-tone "picture": a darker lower band (landscape horizon / poster block)
	var band := Vector3(inner.x, inner.y * 0.42, inner.z)
	_push(x, "wall_panels", [pos + normal * 0.046 + Vector3(0, -inner.y * 0.29, 0), band
		if thin_x else Vector3(inner.x, inner.y * 0.42, inner.z), art.darkened(0.35), "painted"])


## Pin board / whiteboard with a few coloured notes.
static func _board(x: Dictionary, pos: Vector3, normal: Vector3, w: float, h: float, base: Color, salt := 0) -> void:
	var thin_x := absf(normal.x) > 0.5
	var size := Vector3(0.03, h, w) if thin_x else Vector3(w, h, 0.03)
	_push(x, "wall_panels", [pos + normal * 0.015, size, base, "painted"])
	var notes := [Color(1.0, 0.92, 0.45), Color(0.6, 0.85, 1.0), Color(1.0, 0.65, 0.7), Color(0.7, 0.95, 0.6), Color(0.98, 0.98, 0.96)]
	for i in 6:
		var u := (float((i * 5 + salt) % 7) / 6.0 - 0.5) * (w - 0.3)
		var v := (float((i * 3 + salt) % 4) / 3.0 - 0.5) * (h - 0.3)
		var off := Vector3(0, v, u) if thin_x else Vector3(u, v, 0)
		var ns := Vector3(0.008, 0.16, 0.14) if thin_x else Vector3(0.14, 0.16, 0.008)
		_push(x, "wall_panels", [pos + normal * 0.034 + off, ns, notes[(i + salt) % notes.size()], "painted"])


## Wall clock: dark rim, white face (round-ish via a square face; it reads at game distance).
static func _clock(x: Dictionary, pos: Vector3, normal: Vector3) -> void:
	var thin_x := absf(normal.x) > 0.5
	_push(x, "wall_panels", [pos + normal * 0.03, Vector3(0.05, 0.36, 0.36) if thin_x else Vector3(0.36, 0.36, 0.05), FRAME_DARK, "metal"])
	_push(x, "lit_panels", [pos + normal * 0.058, Vector3(0.01, 0.3, 0.3) if thin_x else Vector3(0.3, 0.3, 0.01), Color(0.95, 0.95, 0.92), 0.25])
	_push(x, "wall_panels", [pos + normal * 0.066 + Vector3(0, 0.05, 0), Vector3(0.01, 0.11, 0.02) if thin_x else Vector3(0.02, 0.11, 0.01), FRAME_DARK, "metal"])


## Server cabinet with blinking-looking LED rows and a glowing vent strip on the front.
static func _server(x: Dictionary, c: Vector2, facing: Vector3, salt := 0) -> void:
	var thin_x := absf(facing.x) > 0.5
	var size := Vector3(1.0, 2.1, 0.62) if thin_x else Vector3(0.62, 2.1, 1.0)
	_push(x, "blocks", {"r": Vector4(c.x, c.y, size.x, size.z), "h": 2.1, "color": Color(0.08, 0.085, 0.1), "mat": "painted_metal"})
	var front := Vector3(c.x, 0, c.y) + facing * ((size.x if thin_x else size.z) / 2.0 + 0.012)
	var leds := [Color(0.2, 1.0, 0.4), Color(0.3, 0.7, 1.0), Color(1.0, 0.75, 0.2)]
	for row in 9:
		var y := 0.35 + float(row) * 0.19
		var col: Color = leds[(row + salt) % leds.size()]
		var lane := (float((row * 3 + salt) % 5) - 2.0) * 0.07
		var off := Vector3(0, y, lane) if thin_x else Vector3(lane, y, 0)
		var s := Vector3(0.01, 0.025, 0.18) if thin_x else Vector3(0.18, 0.025, 0.01)
		_push(x, "lit_panels", [front + off, s, col, 2.2])
		# server "blade" faces between the LEDs
		var bo := Vector3(0, y + 0.08, 0) if thin_x else Vector3(0, y + 0.08, 0)
		var bs := Vector3(0.008, 0.1, 0.5) if thin_x else Vector3(0.5, 0.1, 0.008)
		_push(x, "wall_panels", [front + bo, bs, Color(0.18, 0.19, 0.21), "metal"])


static func _warehouse(x: Dictionary) -> void:
	var goods := ["Cardboard Box", "Archive Box", "Water Pack", "Toilet Paper", "Detergent Jug", "Sack Pile",
		"Cardboard Box", "Metal Crate", "Juice Bottles", "Paint Bucket"]
	# --- west bay: two long racks with a picking aisle between them (it was a bare slab)
	_rack(x, Vector2(-19.5, -6.7), 8.1, true, [1.15, 2.2], goods, ["Cardboard Box", "Water Pack", "Toilet Paper"], 1)
	_rack(x, Vector2(-19.5, -2.6), 8.1, true, [1.15, 2.2], goods, ["Paint Bucket", "Cardboard Box", "Detergent Jug"], 4)
	_push(x, "floor_marks", [Rect2(-23.8, -5.55, 8.6, 0.1), Color(0.93, 0.76, 0.18)])
	_push(x, "floor_marks", [Rect2(-23.8, -3.75, 8.6, 0.1), Color(0.93, 0.76, 0.18)])
	# --- loading bay: a working rack with the forklift parked beside it
	_rack(x, Vector2(22.6, -2.2), 8.1, false, [1.2, 2.3], goods, ["Cable Spool", "Cardboard Box"], 7)
	_decoy(x, "Forklift", Vector3(17.2, 0, -3.4), 180.0)
	_push(x, "floor_marks", [Rect2(15.9, -5.0, 2.6, 0.12), Color(0.93, 0.76, 0.18)])
	_push(x, "floor_marks", [Rect2(15.9, -1.7, 2.6, 0.12), Color(0.93, 0.76, 0.18)])
	_decoy(x, "Cable Spool", Vector3(12.4, 0, 3.6), 90.0)
	# --- central aisle: flammables cabinet and spools against the walls, out of the walkway
	_decoy(x, "Gas Cylinder", Vector3(-9.45, 0, -14.8), 0.0)
	_decoy(x, "Cable Spool", Vector3(8.6, 0, -18.4), 90.0)
	_dress(x, "Cable Spool", Vector3(8.6, 0, -19.6), 80.0)
	# --- break room and rec room
	_decoy(x, "Mini Fridge", Vector3(11.0, 0, 28.9), 180.0)
	_decoy(x, "Bicycle", Vector3(-29.35, 0, 21.0), 90.0)
	_decoy(x, "Sports Bag", Vector3(-11.0, 0, 10.6), 0.0)
	_frame(x, Vector3(-29.75, 2.0, 15.5), Vector3.RIGHT, 1.3, 0.9, Color(0.35, 0.55, 0.7))
	_frame(x, Vector3(29.75, 2.1, 14.5), Vector3.LEFT, 0.9, 0.6, Color(0.85, 0.6, 0.3))
	_clock(x, Vector3(29.75, 2.6, 20.0), Vector3.LEFT)
	_board(x, Vector3(10.2, 1.7, 26.0), Vector3.RIGHT, 1.8, 1.0, Color(0.72, 0.56, 0.38), 2)
	_board(x, Vector3(-10.2, 1.7, -26.0), Vector3.LEFT, 2.0, 1.1, Color(0.95, 0.95, 0.93), 5)


static func _office(x: Dictionary) -> void:
	# --- server room: lit cabinets along the north wall and a cool fill light, so the
	# rack rows read as equipment instead of black slabs
	for i in 3:
		_server(x, Vector2(16.75 + float(i) * 0.64, 8.72), Vector3.BACK, i)
	_push(x, "ceiling_lights", [Vector3(17.0, 3.98, 11.0), Color(0.85, 0.93, 1.0), 7.0, 1.25])
	_push(x, "ceiling_lights", [Vector3(17.0, 3.98, 18.5), Color(0.85, 0.93, 1.0), 7.0, 1.15])
	_decoy(x, "Cable Spool", Vector3(16.0, 0, 23.3), 0.0)
	# --- storage room: a stock rack on the east wall and a cable drum
	_rack(x, Vector2(-14.85, -11.7), 3.6, false, [1.0, 1.9], ["Archive Box", "Cardboard Box", "Toilet Paper",
		"Water Pack", "Detergent Jug", "Archive Box"], ["Archive Box", "Water Pack"], 3)
	_decoy(x, "Cable Spool", Vector3(-16.6, 0, -8.2), 0.0)
	# a delivery waiting on pallets in the empty south half
	_decoy(x, "Pallet Stack", Vector3(-18.5, 0, -3.0), 0.0)
	_decoy(x, "Water Pack", Vector3(-18.8, 0.45, -3.1), 0.0)
	_decoy(x, "Water Pack", Vector3(-18.2, 0.45, -2.9), 10.0)
	_decoy(x, "Toilet Paper", Vector3(-20.6, 0, -2.0), 0.0)
	# --- break room: mini fridge under the counter end; lounge: a bike and umbrellas by the door
	_decoy(x, "Mini Fridge", Vector3(-23.35, 0, 21.0), 90.0)
	_decoy(x, "Umbrella Stand", Vector3(-13.4, 0, 23.4), 0.0)
	_decoy(x, "Bicycle", Vector3(7.0, 0, 23.35), 0.0)
	_decoy(x, "Sports Bag", Vector3(-12.6, 0, 13.0), 70.0)
	# --- wall decor: clocks, boards and frames on the bare partitions
	_clock(x, Vector3(-14.2, 2.7, -8.0), Vector3.RIGHT)
	_clock(x, Vector3(0.0, 3.0, -15.8), Vector3.BACK)
	_board(x, Vector3(13.8, 1.7, -12.0), Vector3.LEFT, 2.2, 1.1, Color(0.95, 0.95, 0.93), 1)
	_frame(x, Vector3(-14.2, 1.9, -12.5), Vector3.RIGHT, 1.2, 0.8, Color(0.3, 0.5, 0.62))
	_frame(x, Vector3(-14.2, 1.9, -3.5), Vector3.RIGHT, 1.2, 0.8, Color(0.7, 0.5, 0.3))
	_frame(x, Vector3(-6.0, 1.9, -16.2), Vector3.FORWARD, 1.4, 0.9, Color(0.4, 0.6, 0.45))
	_frame(x, Vector3(6.0, 1.9, -16.2), Vector3.FORWARD, 1.4, 0.9, Color(0.62, 0.4, 0.5))


static func _house(x: Dictionary) -> void:
	x["haze"] = 0.004 # light aerial haze on clear days (outdoor depth)
	var up := 3.4
	# --- study (upstairs NW): writing desk, book wall, reading chair and a rug
	_push(x, "solids", [Vector3(-8.0, up + 0.74, 1.4), Vector3(2.0, 0.06, 0.7), Color(0.45, 0.31, 0.2), "wood"])
	for lx: float in [-8.9, -7.1]:
		_push(x, "solids", [Vector3(lx, up + 0.36, 1.4), Vector3(0.08, 0.72, 0.62), Color(0.3, 0.21, 0.14), "wood"])
	_dress(x, "Computer Monitor", Vector3(-8.2, up + 0.77, 1.55), 180.0)
	_dress(x, "Table Lamp", Vector3(-8.85, up + 0.77, 1.55), 0.0)
	_decoy(x, "Microscope", Vector3(-7.35, up + 0.77, 1.5), 160.0)
	_decoy(x, "Armchair", Vector3(-10.4, up, 0.6), 135.0)
	_decoy(x, "Floor Lamp", Vector3(-11.3, up, 1.4), 0.0)
	_decoy(x, "Coffee Table", Vector3(-6.4, up + 0.06, -4.6), 0.0)
	_decoy(x, "Bean Bag", Vector3(-4.6, up, -6.2), 30.0)
	_push(x, "floor_marks", [Rect2(-9.2, -3.2, 3.0, 2.2), Color(0.5, 0.22, 0.18), up + 0.012, "fabric"])
	_frame(x, Vector3(-7.0, up + 1.5, 1.8), Vector3.FORWARD, 1.2, 0.8, Color(0.35, 0.5, 0.36))
	_frame(x, Vector3(-4.6, up + 1.5, 1.8), Vector3.FORWARD, 0.7, 0.9, Color(0.75, 0.6, 0.35))
	# --- guest room (upstairs NE): dresser, mirror, ironing corner
	_decoy(x, "Dresser", Vector3(5.2, up, -9.45), 0.0)
	_decoy(x, "Floor Mirror", Vector3(2.55, up, -7.4), 90.0)
	_decoy(x, "Ironing Board", Vector3(6.0, up, 1.4), 180.0)
	_decoy(x, "Laundry Basket", Vector3(4.2, up, 1.4), 0.0)
	_frame(x, Vector3(2.2, up + 1.6, -0.6), Vector3.RIGHT, 0.9, 0.7, Color(0.55, 0.45, 0.7))
	_push(x, "floor_marks", [Rect2(6.0, -7.4, 3.2, 2.4), Color(0.28, 0.36, 0.52), up + 0.012, "fabric"])
	# --- upstairs bedroom (SE): dresser and mirror, a gym bag by the bed
	_decoy(x, "Dresser", Vector3(7.0, up, 2.55), 180.0)
	_decoy(x, "Floor Mirror", Vector3(11.45, up, 3.6), 270.0)
	_decoy(x, "Sports Bag", Vector3(4.2, up, 9.3), 10.0)
	_frame(x, Vector3(11.8, up + 1.6, 7.0), Vector3.LEFT, 1.2, 0.8, Color(0.75, 0.42, 0.35))
	# --- sitting room (upstairs SW): book wall, stroller parked by the stairs, art
	_decoy(x, "Bookshelf", Vector3(-11.6, up, 7.0), 90.0)
	_decoy(x, "Stroller", Vector3(-3.0, up, 9.2), 200.0)
	_frame(x, Vector3(-7.0, up + 1.5, 2.2), Vector3.BACK, 1.4, 0.9, Color(0.3, 0.45, 0.65))
	# --- ground floor: hall umbrellas, garage bike and fridge, bathroom stock, bedroom dresser
	_decoy(x, "Umbrella Stand", Vector3(1.45, 0, -9.3), 0.0)
	_decoy(x, "Bicycle", Vector3(4.5, 0, 16.45), 0.0)
	_decoy(x, "Mini Fridge", Vector3(-3.0, 0, 16.4), 0.0)
	_decoy(x, "Toilet Paper", Vector3(-11.45, 0, 9.4), 0.0)
	_decoy(x, "Dresser", Vector3(8.9, 0, 2.55), 180.0)
	_decoy(x, "Ironing Board", Vector3(-4.4, 0, 1.45), 180.0)
	_clock(x, Vector3(-2.2, 2.2, 0.0), Vector3.LEFT)
	_frame(x, Vector3(1.8, 1.7, -0.5), Vector3.LEFT, 0.8, 0.6, Color(0.6, 0.35, 0.3))
	_frame(x, Vector3(1.8, 1.7, 4.5), Vector3.LEFT, 0.8, 0.6, Color(0.3, 0.52, 0.5))
	_frame(x, Vector3(-1.8, 1.7, 4.5), Vector3.RIGHT, 0.8, 0.6, Color(0.7, 0.62, 0.35))
	# --- garden: a stroller on the patio
	_decoy(x, "Stroller", Vector3(-14.2, 0, -3.0), 60.0)


static func _supermarket(x: Dictionary) -> void:
	x["haze"] = 0.0035 # light aerial haze on clear days (outdoor depth)
	# The shelf rows themselves get the new grocery props in map.gd (shelf_sections /
	# shelf_fill); here: the stock room, checkout and service corners.
	_decoy(x, "Water Pack", Vector3(-11.4, 0, 14.4), 15.0)
	_decoy(x, "Toilet Paper", Vector3(8.0, 0, 17.4), 0.0)
	_decoy(x, "Umbrella Stand", Vector3(-3.6, 0, 17.4), 0.0)
	_decoy(x, "Stroller", Vector3(14.6, 0, 16.9), 300.0)
	_decoy(x, "Water Pack", Vector3(13.0, 0, -17.4), 10.0)
	_decoy(x, "Bicycle", Vector3(-8.0, 0, 21.6), 0.0)
	_decoy(x, "Bicycle", Vector3(-6.0, 0, 21.6), 0.0)
	_clock(x, Vector3(0.0, 3.2, -17.75), Vector3.BACK)


static func _playground(x: Dictionary) -> void:
	x["haze"] = 0.0045 # light aerial haze on clear days (outdoor depth)
	_decoy(x, "Bicycle", Vector3(-1.6, 0, 20.4), 0.0)
	_decoy(x, "Stroller", Vector3(7.0, 0, 2.0), 120.0)
	_decoy(x, "Stroller", Vector3(-20.0, 0, -4.6), 200.0)
	_decoy(x, "Sports Bag", Vector3(20.6, 0, 1.4), 30.0)
	_decoy(x, "Water Pack", Vector3(-17.0, 0, -9.0), 20.0)
	_decoy(x, "Cable Spool", Vector3(28.4, 0, -18.2), 90.0)
	_decoy(x, "Gas Cylinder", Vector3(24.0, 0, -21.0), 0.0)
	_decoy(x, "Umbrella Stand", Vector3(14.6, 0, -15.4), 0.0)


static func _school(x: Dictionary) -> void:
	x["haze"] = 0.0035 # light aerial haze on clear days (outdoor depth)
	# --- classroom B becomes the science room: microscopes on the side bench
	for mz: float in [-16.0, -14.0, -12.0]:
		_decoy(x, "Microscope", Vector3(6.4, 0.97, mz), 270.0)
	# --- staff room: fridge, coats and a clock
	_decoy(x, "Mini Fridge", Vector3(22.4, 0, -10.2), 270.0)
	_decoy(x, "Umbrella Stand", Vector3(9.6, 0, -6.4), 0.0)
	_clock(x, Vector3(9.2, 2.4, -12.0), Vector3.RIGHT)
	# --- gym: kit bags along the benches; cafeteria: water stock
	_decoy(x, "Sports Bag", Vector3(4.0, 0, 6.8), 15.0)
	_decoy(x, "Sports Bag", Vector3(12.5, 0, 6.6), 200.0)
	_decoy(x, "Water Pack", Vector3(-21.2, 0, 18.0), 0.0)
	_decoy(x, "Juice Bottles", Vector3(-21.6, 0.95, 6.8), 90.0)
	# --- hallway: bikes by the yard door and boards on the long walls
	_decoy(x, "Bicycle", Vector3(25.05, 0, 9.0), 0.0)
	_decoy(x, "Bicycle", Vector3(25.05, 0, 9.8), 0.0)
	_board(x, Vector3(-12.0, 1.7, -3.0), Vector3.BACK, 2.4, 1.0, Color(0.72, 0.56, 0.38), 3)
	_board(x, Vector3(12.0, 1.7, 3.0), Vector3.FORWARD, 2.4, 1.0, Color(0.72, 0.56, 0.38), 6)


## Props that belong on the floor of each named room (map pass 3). The original lists mixed in
## things that made rooms look random (printers in the rec room, paint buckets in the bathroom,
## can stacks on the bedroom floor, boxes and stools on park lawns). Counts are unchanged.
const FLOOR_PROPS := {
	0: {
		"Break room": ["Wooden Chair", "Stool", "Trash Can", "Potted Plant", "Recycle Bin", "Folding Chair"],
		"Rec room": ["Bean Bag", "Floor Lamp", "Potted Plant", "Folding Chair", "Stool", "Beach Ball", "Basketball", "Trash Can"],
	},
	1: {
		"Cubicle farm": ["Office Chair", "Trash Can", "Recycle Bin", "Archive Box", "Potted Plant", "Cardboard Box"],
		"Conference room": ["Office Chair", "Potted Plant", "Flipchart", "Recycle Bin"],
		"Storage room": ["Archive Box", "Cardboard Box", "Toolbox", "Paint Bucket", "Water Pack", "Toilet Paper"],
		"Break room": ["Trash Can", "Recycle Bin", "Stool", "Wooden Chair", "Potted Plant"],
		"Server room": ["Server Rack", "Toolbox", "Cardboard Box", "Cable Spool", "Tool Cart"],
		"Lounge": ["Bean Bag", "Armchair", "Floor Lamp", "Potted Plant", "Trash Can"],
		"Mail room": ["Archive Box", "Cardboard Box", "Hand Truck"],
		"Copy room": ["Archive Box", "Recycle Bin", "Cardboard Box"],
		"Corridor": ["Potted Plant", "Recycle Bin", "Trash Can"],
		"Reception": ["Potted Plant", "Armchair", "Trash Can", "Coat Rack"],
	},
	2: {
		"Living room": ["Floor Lamp", "Potted Plant", "Armchair", "Bean Bag", "Dog Bed", "Guitar Stand"],
		"Kitchen": ["Stool", "Wooden Chair", "Trash Can", "Recycle Bin", "Mop Bucket", "Potted Plant"],
		"Bathroom": ["Laundry Basket", "Trash Can", "Mop Bucket", "Toilet Paper", "Potted Plant"],
		"Bedroom": ["Laundry Basket", "Toy Chest", "Teddy Bear", "Nightstand", "Potted Plant", "Sports Bag"],
		"Hallway": ["Potted Plant", "Coat Rack"],
		"Garage": ["Cardboard Box", "Metal Crate", "Barrel", "Tire", "Toolbox", "Paint Bucket"],
		"Garden": ["Potted Plant", "Flower Pot", "Garden Gnome", "Wheelbarrow", "Bird Bath", "Planter Box"],
		"Study": ["Bookshelf", "Office Chair", "Potted Plant", "Globe", "Floor Lamp", "Bean Bag", "Archive Box"],
		"Upstairs guest room": ["Potted Plant", "Wooden Chair", "Laundry Basket", "Floor Lamp", "Nightstand", "Sports Bag"],
		"Upstairs landing": ["Potted Plant"],
	},
	3: {
		"Aisles": ["Shopping Basket", "Shopping Cart", "Cardboard Box", "Milk Crates", "Soda Crate", "Water Pack", "Wet Floor Sign", "Toilet Paper"],
		"Freezer aisle": ["Shopping Basket", "Milk Crates", "Wet Floor Sign", "Cardboard Box"],
		"Storage room": ["Cardboard Box", "Water Pack", "Toilet Paper", "Milk Crates", "Metal Crate"],
		"Produce": ["Produce Crate", "Watermelon", "Fruit Bin", "Shopping Basket"],
		"Bakery & deli": ["Milk Crates", "Cardboard Box", "Shopping Basket", "Mop Bucket", "Produce Crate"],
		"Entrance": ["Shopping Basket", "Shopping Cart", "Wet Floor Sign"],
		"Customer service": ["Potted Plant", "Shopping Basket", "Cardboard Box"],
	},
	4: {
		"Playground": ["Tricycle", "Scooter", "Ball Cart", "Sand Pail", "Spring Rider", "Beach Ball", "Bench", "Trash Can", "Skateboard"],
		"Picnic lawn": ["Picnic Basket", "Cooler", "Park Grill", "Picnic Table", "Bench", "Trash Can", "Recycle Bin", "Barbecue"],
		"Garden beds": ["Flower Pot", "Planter Box", "Wheelbarrow", "Garden Gnome", "Sack Pile", "Bird Bath", "Tree Stump"],
		"North lawn": ["Bench", "Tree Stump", "Trash Can", "Recycle Bin", "Bird Bath", "Stroller", "Scooter"],
		"South lawn": ["Bench", "Tree Stump", "Trash Can", "Recycle Bin", "Bird Bath", "Stroller", "Skateboard"],
		"Park lawn": ["Bench", "Tree Stump", "Trash Can", "Recycle Bin", "Bird Bath"],
		"Park entrance": ["Bike Rack", "Recycle Bin", "Trash Can", "Bench"],
		"Sports court": ["Ball Cart", "Bench", "Basketball", "Sports Bag", "Recycle Bin"],
		"Duck pond": ["Bench", "Rubber Duck", "Trash Can", "Tree Stump"],
	},
	5: {
		"Classroom A": ["School Desk", "School Chair", "Book Bag", "Globe", "Trash Can", "Textbook Stack"],
		"Classroom B": ["School Desk", "School Chair", "Book Bag", "Globe", "Trash Can", "Textbook Stack"],
		"Staff room": ["Wooden Chair", "Trash Can", "Potted Plant", "Archive Box"],
		"Hallway": ["Locker", "Trash Can", "Book Bag", "Recycle Bin"],
		"Cafeteria": ["School Chair", "Trash Can", "Recycle Bin", "Milk Crates"],
		"Gym": ["Basketball", "Ball Cart", "Gym Mat", "Traffic Cone", "Sports Bag", "Hurdle"],
	},
}

## Wall lists that had nursery toys in a study and similar mix-ups.
const WALL_PROPS := {
	2: {
		"Study": ["Bookshelf", "Coat Rack", "Floor Lamp", "Filing Cabinet", "Potted Plant", "Archive Box"],
		"Upstairs guest room": ["Laundry Basket", "Floor Lamp", "Bean Bag", "Vacuum", "Guitar Stand", "Potted Plant"],
	},
}


## Hand-placed decoys that did not belong in their room, swapped for a prop of the same or
## smaller footprint that does (cereal and cans in the bathroom, paint on supermarket shelves...).
const FIXED_SWAP := {
	0: {"Rec room": {"Can Stack": "Juice Bottles"}},
	1: {"Lounge": {"Small Box": "Textbook Stack"}},
	2: {
		"Living room": {"Can Stack": "Textbook Stack", "Lunch Tray": "Pencil Cup", "Small Box": "Flower Pot", "Water Cooler": "Floor Lamp"},
		"Bathroom": {"Cereal Box": "Detergent Jug", "Can Stack": "Toilet Paper", "Paint Bucket": "Detergent Jug"},
		"Bedroom": {"Can Stack": "Teddy Bear", "Small Box": "Laundry Basket"},
		"Hallway": {"Small Box": "Sports Bag"},
		"Garage": {"Can Stack": "Paint Bucket"},
		"Garden": {"Watermelon": "Flower Pot"},
	},
	3: {
		"Aisles": {"Paint Bucket": "Detergent Jug"},
		"Dairy aisle": {"Watermelon": "Water Pack"},
		"Bakery & deli": {"Can Stack": "Bread Loaf"},
	},
	4: {"Picnic lawn": {"Coffee Maker": "Juice Bottles", "Can Stack": "Water Pack", "Cereal Box": "Bread Loaf"}},
}


## Props that belong with their back to a wall. Some hand placements were authored facing the
## wall (half the School hallway lockers, two dressers); any one whose front is against something
## solid while its back is open is turned round (quality pass 4).
const WALL_FACING := ["Locker", "Vending Machine", "Server Rack", "Filing Cabinet", "Washing Machine",
	"Shredder", "Fridge", "Freezer", "Bookshelf", "Cabinet", "Wardrobe", "Trophy Cabinet", "Copier",
	"Arcade Cabinet", "Water Cooler", "Water Fountain", "Stove", "Dresser", "Mini Fridge", "Upright Piano",
	"Bakery Rack", "Tool Cart"]


static func _face_out(d: Dictionary, map_id: int) -> void:
	var ids := {}
	for n: String in WALL_FACING:
		ids[_id(n)] = true
	var boxes := MapBuilder._solid_boxes(d)
	var turned := PackedStringArray()
	for f: Array in d.get("fixed_decoys", []):
		var id := int(f[0])
		if not ids.has(id):
			continue
		var pos: Vector3 = f[1]
		var s := PropLibrary.size(id)
		var yaw := deg_to_rad(float(f[2]))
		var fwd := Vector2(sin(yaw), cos(yaw)) # +z front rotated by yaw
		var reach := s.z * 0.5 + 0.18
		var y0 := pos.y + 0.3
		var y1 := pos.y + minf(1.5, s.y)
		var c := Vector2(pos.x, pos.z)
		if MapBuilder._blocked(boxes, d, c + fwd * reach, y0, y1) and not MapBuilder._blocked(boxes, d, c - fwd * reach, y0, y1):
			f[2] = fmod(float(f[2]) + 180.0, 360.0)
			turned.append(PropLibrary.prop_name(id))
	if not turned.is_empty() and OS.is_debug_build():
		print("[PH] map %d: turned %d wall props to face the room: %s" % [map_id, turned.size(), ", ".join(turned)])


## Rewrites each scatter list from the room it lies in (rooms / upper_rooms / wall_clutter)
## and swaps hand-placed decoys that do not belong in their room (FIXED_SWAP).
static func tidy(d: Dictionary, map_id: int) -> void:
	_face_out(d, map_id)
	var swaps: Dictionary = FIXED_SWAP.get(map_id, {})
	for f: Array in d.get("fixed_decoys", []):
		var room_swaps: Dictionary = swaps.get(_room_name(d, (f[1] as Vector3) + Vector3(0, 0.3, 0)), {})
		var nm := PropLibrary.prop_name(int(f[0]))
		if room_swaps.has(nm):
			f[0] = _id(room_swaps[nm])
	var floor: Dictionary = FLOOR_PROPS.get(map_id, {})
	var wall: Dictionary = WALL_PROPS.get(map_id, {})
	for key in ["rooms", "upper_rooms", "wall_clutter"]:
		var table: Dictionary = wall if key == "wall_clutter" else floor
		for entry: Array in d.get(key, []):
			var rect: Rect2 = entry[0]
			var y := float(entry[3]) if entry.size() > 3 else 0.0
			var room := _room_name(d, Vector3(rect.get_center().x, y + 0.5, rect.get_center().y))
			if table.has(room):
				var ids: Array = []
				for prop_name: String in table[room]:
					ids.append(_id(prop_name))
				entry[2] = ids


static func _room_name(d: Dictionary, pos: Vector3) -> String:
	for r in d.get("room_names", []):
		var rect: Rect2 = r[0]
		if pos.y >= float(r[2]) and pos.y <= float(r[3]) and rect.has_point(Vector2(pos.x, pos.z)):
			return str(r[1])
	return str(d.get("outside_name", ""))
