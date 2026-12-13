class_name MapFlavor
extends RefCounted
## Each map's own character (1.25.0): its company or family, its running joke, its signs, posters, murals, cloth,
## strings of flags and lights, floor paint, and the small things on the walls. What hangs in which room is in
## FlavorLists; what it looks like is drawn by tools/flavor (FlavorSheet says where on the sheet). This file finds the
## places: a piece goes on a free stretch of wall in its room, clear of doors, windows, boards and tall props, so a map
## can change without every poster being moved by hand. The same places on every computer, as nothing here is random.
##
## Looks only, as everything in MapDetail: no collision, nothing on the server, nothing a prop could turn into.
##
## A wall entry reads "piece@N=0.5^2.2*1.2": on the north wall, half way along, its middle 2.2 m up, 1.2 times as big. "@P" is a partition.
## Every part after the name may be left out: then the piece takes the roomiest place, as big as fits (SIZES).
## "#name" is a thing built in FlavorThings instead of a picture.
##
## The plain coloured "pictures" of the older map lists (a flat panel in a frame) are taken down first: see `strip`.

const STEP := 0.1 # m: how finely a wall is searched
const EYE_LINE := 1.62 # where the middle of a picture hangs when nothing else is said
const FRAMES := { # frame -> [colour, surface, width of the moulding, how far it stands out]
	"wood": [Color(0.42, 0.28, 0.16), "wood", 0.035, 0.03], "black": [Color(0.07, 0.07, 0.08), "painted", 0.022, 0.026],
	"white": [Color(0.9, 0.89, 0.85), "painted", 0.035, 0.028], "gold": [Color(0.72, 0.53, 0.2), "metal", 0.05, 0.04],
	"metal": [Color(0.62, 0.64, 0.67), "metal", 0.018, 0.022],
}

const SIZES := {"wall": [1.7, 1.45, 1.2, 1.0, 0.85], "wide": [1.45, 1.2, 1.0, 0.8], "paint": [1.2, 1.0, 0.8, 0.65], "thing": [1.2, 1.0], "cloth": [1.0, 0.85]}

static var gone := {} # wall panels that are not built: the blank frames and whatever the map's "strip" list names
static var taken: Array[AABB] = [] # what hangs so far: MapDetail keeps its own pictures and vents out of it
static var missed: PackedStringArray = [] # pieces that found no place (shown in the log)
static var _mats := {}
static var _paint: ShaderMaterial = null
static var _cloth: ShaderMaterial = null


static func refresh() -> void:
	_mats.clear()


## Before the map's panels are built: which of them to leave out. A frame with nothing but one flat colour in it was only
## ever a stand-in for a picture.
static func strip(d: Dictionary, map_id: int) -> Dictionary:
	gone = {}
	taken = []
	if MapLife.quiet() or not FlavorLists.MAPS.has(map_id) or "--no-flavor" in OS.get_cmdline_user_args():
		return gone
	var panels: Array = d.get("wall_panels", [])
	for at: Vector3 in FlavorLists.MAPS[map_id].get("strip", []):
		var found := false
		for i in panels.size():
			if (panels[i][0] as Vector3).distance_to(at) < 0.02:
				gone[i] = true
				found = true
		if not found:
			push_warning("[PH] flavor: map %d has no panel at %s to take down" % [map_id, at])
	for i in panels.size() - 1:
		var a: Vector3 = panels[i][1]
		var ax := 0 if a.x < 0.09 else (2 if a.z < 0.09 else -1)
		if ax < 0 or a.y < 0.35 or a.y > 1.35 or (panels[i][2] as Color).v > 0.62:
			continue
		var al := 2 - ax
		if a[al] < 0.4 or a[al] > 2.7:
			continue
		var j := i + 1
		var b: Vector3 = panels[j][1]
		var off: Vector3 = (panels[j][0] as Vector3) - (panels[i][0] as Vector3)
		var col: Color = panels[j][2]
		var kind := str(panels[j][3]) if panels[j].size() > 3 else "painted"
		if not kind in ["painted", ""] or b[ax] > 0.09 or b[al] > a[al] + 0.01 or b.y > a.y + 0.01 or b[al] < a[al] * 0.7 or b.y < a.y * 0.6 \
				or absf(off.y) > 0.06 or absf(off[al]) > 0.06 or absf(off[ax]) > 0.08 or col.v < 0.28 or (col.v > 0.9 and col.s < 0.12):
			continue
		var busy := false
		for k in range(j + 1, mini(j + 16, panels.size())):
			var o: Vector3 = (panels[k][0] as Vector3) - (panels[j][0] as Vector3)
			if absf(o[ax]) < 0.08 and absf(o.y) < b.y * 0.5 and absf(o[al]) < b[al] * 0.5:
				busy = true
		for w: Array in MapBoards.BOARDS.get(map_id, []):
			if (w[0] as Vector3).distance_to(panels[i][0]) < 0.15 or (w[0] as Vector3).distance_to(panels[j][0]) < 0.15:
				busy = true
		for w: Array in d.get("arts", []): # (not blank: MapArt paints these)
			if (w[0] as Vector3).distance_to(panels[j][0]) < 0.15:
				busy = true
		if not busy:
			gone[i] = true
			gone[j] = true
	return gone


class Hang: # one map being dressed
	var map: Node3D
	var d: Dictionary
	var id := 0
	var boxes: Array = []
	var marks: Array = [] # doors, windows, boards and what hangs already
	var props: Array = [] # tall props that stand in front of a wall
	var faces: Array = []
	var levels: Array = []
	var bits: FlavorThings
	var tools := {} # "solid", "seen", "paint", "floor", "glow:<n>", "cloth" -> SurfaceTool
	var count := 0


static func build(map: Node3D, d: Dictionary, map_id: int) -> void:
	taken = []
	missed = []
	MapSounds.begin()
	if MapLife.quiet() or not FlavorLists.MAPS.has(map_id) or "--no-flavor" in OS.get_cmdline_user_args():
		return
	var h := Hang.new()
	h.map = map
	h.d = d
	h.id = map_id
	h.boxes = MapBuilder._solid_boxes(d)
	h.marks = MapDetail._wall_blockers(map, d, true, false)
	h.props = MapDetail._wall_blockers(map, d, true).slice(h.marks.size())
	h.levels = MapDetail._floor_levels(d)
	h.faces = _walls(d)
	h.bits = FlavorThings.new()
	h.bits.map = map
	var list: Dictionary = FlavorLists.MAPS[map_id]
	for room: String in list.get("bands", {}):
		_bands(h, room, list["bands"][room])
	for a: Array in list.get("at", []): # [piece, its middle, the way it faces (degrees, 0 = south), size]
		var n := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(a[2]))).snapped(Vector3.ONE * 0.001)
		var axis := "x" if absf(n.z) > 0.5 else "z"
		var p: Array = FlavorSheet.PIECES[map_id][a[0]]
		var k: float = float(a[3]) if a.size() > 3 else 1.0
		var f0 := [axis, (a[1] as Vector3).z if axis == "x" else (a[1] as Vector3).x, 0.0, 0.0, signf(n.z + n.x)]
		var box := _slab(f0, (a[1] as Vector3).x if axis == "x" else (a[1] as Vector3).z, float(p[4]) * k, (a[1] as Vector3).y, float(p[5]) * k, 0.1)
		taken.append(box)
		h.marks.append(box.grow(0.05))
		h.count += 1
		_hang(h, a[0], a[1], n, k, f0)
	for room: String in list.get("caps", {}):
		_caps(h, room, list["caps"][room])
	for room: String in list.get("walls", {}):
		_room(h, room, list["walls"][room])
	for f: Array in list.get("floor", []):
		_floor(h, f)
	for c: Array in list.get("cloth", []):
		_banner(h, c)
	for s: Array in list.get("strings", []):
		_string(h, s)
	for t: Array in list.get("things", []):
		var at := _spot(h, t[1], float(t[2]), float(t[3]))
		at.y += float(t[4])
		h.bits.make(str(t[0]), at, Basis(Vector3.UP, deg_to_rad(float(t[5]) if t.size() > 5 else 0.0)))
	for s: Array in list.get("hums", []): # [sound, room, across, down, height, volume]
		var spots: Array = []
		if str(s[1]).begins_with("#"):
			for t: Array in MapSounds.toys:
				if t[0] == str(s[1]).substr(1):
					spots.append(t[1])
		else:
			spots.append(_spot(h, s[1], float(s[2]), float(s[3])) + Vector3(0, float(s[4]), 0))
		for at: Vector3 in spots:
			MapSounds.hums.append(["hum_%s_loop" % s[0], at, float(s[5]) if s.size() > 5 else -10.0])
	h.bits.commit(map, "FlavorThings")
	_commit(h)
	print("[PH] flavor: %d pieces hung%s" % [h.count, "" if missed.is_empty() else ", no place for " + ", ".join(missed)])


# ---------------------------------------------------------------- finding a place

## The two sides of everything thin that stands on the floor: partitions, and the closed ends of shelves:
## [axis, fixed, from, to, sign, height].
static func _slabs(d: Dictionary) -> Array:
	var out: Array = []
	for b: Dictionary in d.get("blocks", []):
		var r: Vector4 = b["r"]
		if float(b["h"]) < 1.5 or float(b.get("y", 0.0)) > 0.4 or minf(r.z, r.w) > 0.32 or maxf(r.z, r.w) < 0.85 or maxf(r.z, r.w) > 4.0:
			continue
		for sg: float in [-1.0, 1.0]:
			if r.w < r.z:
				out.append(["x", r.y + sg * r.w * 0.5, r.x - r.z * 0.5, r.x + r.z * 0.5, sg, float(b["h"])])
			else:
				out.append(["z", r.x + sg * r.z * 0.5, r.y - r.w * 0.5, r.y + r.w * 0.5, sg, float(b["h"])])
	return out


## Posters on the ends of the shelves of a room: one each, in turn.
static func _caps(h: Hang, room: String, names: Array) -> void:
	var look := _look(h, room)
	if look.is_empty():
		return
	var i := 0
	for e: Array in _slabs(h.d):
		var out := Vector3(0, 0, e[4]) if e[0] == "x" else Vector3(e[4], 0, 0)
		var mid: float = (e[2] + e[3]) * 0.5
		var at := Vector3(mid, 0, e[1]) if e[0] == "x" else Vector3(e[1], 0, mid)
		if MapBuilder.room_at(h.id, at + out * 0.5 + Vector3.UP) != room:
			continue
		var nm := str(names[i % names.size()])
		var p: Array = FlavorSheet.PIECES[h.id][nm]
		var k := minf((e[3] - e[2] - 0.16) / float(p[4]), (float(e[5]) - 0.3) / float(p[5]))
		var y := float(e[5]) - 0.12 - float(p[5]) * k * 0.5
		if not _free(h, [e, e[2], e[3], 0.0, 0, Vector2(out.x, out.z)], look, mid, float(p[4]) * k, float(p[5]) * k, y, room, 0.1):
			continue
		taken.append(_slab(e, mid, float(p[4]) * k, y, float(p[5]) * k, 0.1))
		h.marks.append(taken[-1])
		_hang(h, nm, Vector3(mid, y, e[1]) if e[0] == "x" else Vector3(e[1], y, mid), out, k, e)
		h.count += 1
		i += 1


## Wall faces as MapDetail has them, with the pieces of one wall joined.
static func _walls(d: Dictionary) -> Array:
	var list := MapDetail._faces(d)
	for e: Array in _slabs(d):
		list.append(e)
	list.sort_custom(func(a: Array, b: Array) -> bool:
		for i: int in [0, 4, 1, 2]:
			if a[i] is String:
				if a[i] != b[i]:
					return a[i] < b[i]
			elif absf(a[i] - b[i]) > 0.004:
				return a[i] < b[i]
		return false)
	var out: Array = []
	for f: Array in list:
		if not out.is_empty():
			var l: Array = out[-1]
			if l[0] == f[0] and l[4] == f[4] and absf(l[1] - f[1]) < 0.012 and f[2] <= l[3] + 0.03:
				l[3] = maxf(l[3], f[3])
				continue
		out.append(f.duplicate())
	return out


static func _rects(h: Hang, room: String) -> Array:
	var out: Array = []
	for r: Array in h.d.get("room_names", []):
		if str(r[1]) == room:
			out.append(r)
	return out


static func _level(h: Hang, low: float) -> float:
	var best := 0.0
	for l: float in h.levels:
		if low > 1.0 and l > 1.0:
			best = l
	return best


static func _read(entry: String) -> Dictionary:
	var out := {"side": "", "u": -1.0, "y": 0.0, "k": 1.0, "own": false}
	var name := ""
	var mode := ""
	var part := ""
	for i in entry.length() + 1:
		var c := entry[i] if i < entry.length() else "@"
		if c in ["@", "=", "^", "*"] or i == entry.length():
			match mode:
				"": name = part
				"@": out["side"] = part
				"=": out["u"] = part.to_float()
				"^": out["y"] = part.to_float()
				"*":
					out["k"] = part.to_float()
					out["own"] = true
			mode = c
			part = ""
		else:
			part += c
	out["name"] = name
	return out


## The wall faces of a room, and what is close to them: [faces, marks, solid boxes, tall props].
static func _look(h: Hang, room: String, all := true) -> Array:
	var rects := _rects(h, room)
	if rects.is_empty():
		push_warning("[PH] flavor: map %d has no room called %s" % [h.id, room])
		return []
	var faces: Array = [] # [face, from, to, level, how many pieces it has]
	for r: Array in rects:
		var rect := (r[0] as Rect2).grow(0.45)
		var level := _level(h, float(r[2]))
		for f: Array in h.faces:
			var nrm := Vector2(0, f[4]) if f[0] == "x" else Vector2(f[4], 0)
			var inside: float = f[1] + f[4] * 0.5
			var lo := rect.position.x if f[0] == "x" else rect.position.y
			var hi := rect.end.x if f[0] == "x" else rect.end.y
			var a := rect.position.y if f[0] == "x" else rect.position.x
			var b := rect.end.y if f[0] == "x" else rect.end.x
			if inside < a or inside > b or minf(f[3], hi) - maxf(f[2], lo) < 0.3:
				continue
			faces.append([f, maxf(f[2], lo), minf(f[3], hi), level, 0, nrm])
	var near: Array = [] # only what is close to this room
	var stand: Array = []
	var area := AABB()
	for r: Array in rects:
		var rect := (r[0] as Rect2).grow(1.0)
		var bb := AABB(Vector3(rect.position.x, -1, rect.position.y), Vector3(rect.size.x, 12, rect.size.y))
		area = bb if area.size == Vector3.ZERO else area.merge(bb)
	for bl: AABB in h.marks:
		if bl.intersects(area):
			near.append(bl)
	if all:
		for bl: AABB in h.props: # in the way even when they stand a little off the wall
			if bl.intersects(area):
				stand.append(bl)
	var solid: Array = []
	for bx: Array in h.boxes:
		var bb := AABB((bx[0] as Vector3) - (bx[1] as Vector3) * 0.5, bx[1])
		if bb.intersects(area):
			solid.append(bb)
	return [faces, near, solid, stand]


static func _room(h: Hang, room: String, entries: Array) -> void:
	var look := _look(h, room)
	if look.is_empty():
		return
	var faces: Array = look[0]
	var near: Array = look[1]
	for entry: String in entries:
		var e := _read(entry)
		var thing: bool = str(e["name"]).begins_with("#")
		var nm: String = str(e["name"]).trim_prefix("#")
		var size: Array
		if thing:
			if not FlavorThings.ON_WALLS.has(nm):
				push_warning("[PH] flavor: nothing is called #%s" % nm)
				continue
			size = FlavorThings.ON_WALLS[nm] # [width, height, middle height, depth]
		else:
			var p: Array = (FlavorSheet.PIECES[h.id] as Dictionary).get(nm, [])
			if p.is_empty():
				push_warning("[PH] flavor: map %d has no piece called %s" % [h.id, nm])
				continue
			size = [p[4], p[5], p[7], 0.1]
		var sizes: Array = [float(e["k"])]
		if not bool(e["own"]):
			var sort := "thing" if thing else str(FlavorSheet.PIECES[h.id][nm][6])
			sizes = SIZES["wide" if sort == "wall" and float(size[0]) > 1.15 else sort]
		var best: Array = []
		var k := 1.0
		for try: float in sizes:
			k = try
			best = _best(h, e, look, size, k, room)
			if not best.is_empty():
				break
		var w := float(size[0]) * k
		var tall := float(size[1]) * k
		if best.is_empty():
			missed.append("%s (%s)" % [entry, room])
			continue
		var face: Array = best[0]
		face[4] += 1
		var f0: Array = face[0]
		var at := Vector3(best[1], best[2], f0[1]) if f0[0] == "x" else Vector3(f0[1], best[2], best[1])
		var n := Vector3(0, 0, f0[4]) if f0[0] == "x" else Vector3(f0[4], 0, 0)
		taken.append(_slab(f0, best[1], w, best[2], tall, 0.1))
		near.append(_slab(f0, best[1], w + 0.16, best[2], tall + 0.1, 0.1))
		h.count += 1
		if thing:
			h.bits.make(nm, at, Basis(Vector3.UP.cross(n), Vector3.UP, n).scaled(Vector3.ONE * k))
		else:
			_hang(h, nm, at, n, k, f0)


## A painted line around a room, stopping at doors and boards: [piece, height of its middle, ...].
static func _bands(h: Hang, room: String, bands: Array) -> void:
	var look := _look(h, room, false)
	if look.is_empty():
		return
	for b: Array in bands:
		var p: Array = (FlavorSheet.PIECES[h.id] as Dictionary).get(b[0], [])
		if p.is_empty():
			push_warning("[PH] flavor: map %d has no piece called %s" % [h.id, b[0]])
			continue
		for f: Array in look[0]:
			var f0: Array = f[0]
			var y := float(b[1]) + float(f[3])
			var from := INF
			var t: float = f[1] + 0.06
			while true:
				var open: bool = t + 0.06 <= f[2] and _free(h, f, look, t, 0.12, float(p[5]), y, room, 0.02)
				if open and from == INF:
					from = t - 0.06
				elif not open and from < INF:
					if t - 0.06 - from > 0.25:
						_strip(h, p, f0, from, t - 0.06, y)
					from = INF
				if t > f[2]:
					break
				t += 0.06


static func _strip(h: Hang, p: Array, f0: Array, from: float, to: float, y: float) -> void:
	var n := Vector3(0, 0, f0[4]) if f0[0] == "x" else Vector3(f0[4], 0, 0)
	var right := Vector3.UP.cross(n)
	var rising := right.x + right.z > 0.0 # does the pattern run the way the wall is measured?
	var whole := float(p[4])
	var a := from
	while a < to - 0.01: # the pattern runs on behind doors and cupboards instead of starting again after each
		var start := floorf((a + 0.001) / whole) * whole
		var b := minf(start + whole, to)
		if b - a < 0.02:
			break
		var mid := (a + b) * 0.5
		var at := Vector3(mid, y, f0[1]) if f0[0] == "x" else Vector3(f0[1], y, mid)
		var part := p.duplicate()
		part[0] = float(p[0]) + float(p[2]) * ((a - start) if rising else (start + whole - b)) / whole
		part[2] = float(p[2]) * (b - a) / whole
		_quad(_tool(h, "paint" if WallLooks.current != null and _own_wall(h, at - n * 0.05) else "seen"), at + n * 0.0022, right * (b - a) * 0.5, Vector3.UP * float(p[5]) * 0.5, n, part)
		a = b


## The best place for one piece: [face, place along it, middle height], or [] when there is none.
static func _best(h: Hang, e: Dictionary, look: Array, size: Array, k: float, room: String) -> Array:
	var w := float(size[0]) * k
	var tall := float(size[1]) * k
	var best: Array = []
	var best_score := -INF
	for f: Array in look[0]:
		if e["side"] == "P" and (f[0] as Array).size() < 6: # only on partitions
			continue
		if not e["side"] in ["", "P"] and e["side"] != _side(f[5]):
			continue
		var y: float = e["y"]
		if y == 0.0:
			y = float(size[2])
		if y == 0.0:
			y = maxf(EYE_LINE, (1.02 if h.d.has("wainscot_color") else 0.6) + tall * 0.5 + 0.03)
		var t: float = f[1] + w * 0.5 + 0.02
		var last: float = f[2] - w * 0.5 - 0.02
		var free: Array = []
		var ts: Array = []
		while t <= last + 0.001:
			ts.append(t)
			free.append(_free(h, f, look, t, w, tall, y + float(f[3]), room, float(size[3])))
			t += STEP
		for i in ts.size():
			if not free[i]:
				continue
			var score := 0.0
			if float(e["u"]) >= 0.0:
				score = -absf((ts[i] - f[1]) / maxf(f[2] - f[1], 0.1) - float(e["u"])) * (f[2] - f[1])
			else:
				var room_l := 0
				while i - room_l - 1 >= 0 and free[i - room_l - 1] and room_l < 14:
					room_l += 1
				var room_r := 0
				while i + room_r + 1 < ts.size() and free[i + room_r + 1] and room_r < 14:
					room_r += 1
				score = float(mini(room_l, room_r)) * STEP - float(f[4]) * 0.45
			if score > best_score + 0.0001:
				best_score = score
				best = [f, ts[i], y + float(f[3])]
	return best


static func _side(n: Vector2) -> String: # the wall you look at when you face that way
	if absf(n.x) > 0.5:
		return "W" if n.x > 0.0 else "E"
	return "N" if n.y > 0.0 else "S"


static func _slab(f: Array, along: float, w: float, y: float, tall: float, depth: float) -> AABB:
	var lo := minf(f[1], f[1] + f[4] * depth)
	if f[0] == "x":
		return AABB(Vector3(along - w * 0.5, y - tall * 0.5, lo), Vector3(w, tall, depth))
	return AABB(Vector3(lo, y - tall * 0.5, along - w * 0.5), Vector3(depth, tall, w))


static func _free(h: Hang, face: Array, look: Array, t: float, w: float, tall: float, y: float, room: String, depth: float) -> bool:
	var f: Array = face[0]
	var top: float = float(face[3]) + 3.12 if h.levels.size() > 1 else float(h.d["wall_h"]) - 0.06
	if h.id != 4 and y + tall * 0.5 > top:
		return false
	# it must look into this room all the way along
	for k: float in [-0.5, 0.0, 0.5]:
		var along: float = t + w * k * 0.96
		var out: float = f[1] + f[4] * 0.6
		var p := Vector3(along, y, out) if f[0] == "x" else Vector3(out, y, along)
		p.y = clampf(p.y, float(face[3]) + 0.3, float(face[3]) + 2.4)
		if MapBuilder.room_at(h.id, p) != room:
			var deep: float = f[1] + f[4] * 1.15 # (room rectangles can stop short of the walls)
			var q := Vector3(along, p.y, deep) if f[0] == "x" else Vector3(deep, p.y, along)
			if MapBuilder.room_at(h.id, q) != room:
				return false
	var body := _slab(f, t, w, y, tall, maxf(depth, 0.1))
	for bb: AABB in look[1]:
		if bb.intersects(body):
			return false
	var before := _slab(f, t, w * 0.8, y, tall * 0.8, 0.8)
	for bb: AABB in look[3]:
		if bb.intersects(before):
			return false
	var solid: Array = look[2]
	# open air in front, wall behind, over the whole piece
	var air := body
	if f[0] == "x":
		air.position.z += f[4] * 0.02
	else:
		air.position.x += f[4] * 0.02
	for bb: AABB in solid:
		if bb.intersects(air):
			return false
	var n := maxi(2, int(ceil(w / 0.3)))
	for i in n + 1:
		var along: float = t - w * 0.49 + w * 0.98 * float(i) / float(n)
		for dy: float in [-0.49, 0.0, 0.49]:
			var py: float = y + tall * dy
			var q := Vector3(along, py, f[1] - f[4] * 0.05) if f[0] == "x" else Vector3(f[1] - f[4] * 0.05, py, along)
			var held := false
			for bb: AABB in solid:
				if bb.has_point(q):
					held = true
					break
			if not held:
				var half: float = float(h.d["half"]) - 0.27
				var edge := maxf(absf(q.x), absf(q.z))
				var style: Dictionary = h.d.get("boundary_style", {})
				var high := float(style.get("solid", style.get("top", h.d.get("boundary_h", h.d["wall_h"])))) # nothing hangs on railings
				if edge < half or py > high:
					return false
	return true


## A point in a room: 0, 0 = its north-west corner, 1, 1 = its south-east corner, on the floor.
## With no room name ("") the two numbers are a place on the ground (x and z in metres).
static func _spot(h: Hang, room: String, u: float, v: float) -> Vector3:
	if room == "":
		return Vector3(u, 0.0, v)
	var rects := _rects(h, room)
	if rects.is_empty():
		push_warning("[PH] flavor: map %d has no room called %s" % [h.id, room])
		return Vector3.ZERO
	var r: Rect2 = rects[0][0]
	return Vector3(r.position.x + r.size.x * u, _level(h, float(rects[0][2])), r.position.y + r.size.y * v)


# ---------------------------------------------------------------- pieces from the sheet

static func _tool(h: Hang, key: String) -> SurfaceTool:
	if not h.tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		h.tools[key] = st
	return h.tools[key]


static func _uv(p: Array) -> Rect2:
	return Rect2(float(p[0]) + 0.5, float(p[1]) + 0.5, float(p[2]) - 1.0, float(p[3]) - 1.0)


static func _quad(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, n: Vector3, p: Array) -> void:
	var uv := _uv(p)
	uv = Rect2(uv.position / FlavorSheet.SIZE, uv.size / FlavorSheet.SIZE)
	var corners := [[c - right + up, uv.position], [c + right + up, Vector2(uv.end.x, uv.position.y)],
		[c + right - up, uv.end], [c - right - up, Vector2(uv.position.x, uv.end.y)]]
	st.set_normal(n)
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(corners[i][1])
		st.add_vertex(corners[i][0])


static func _hang(h: Hang, nm: String, at: Vector3, n: Vector3, k: float, face: Array) -> void:
	var p: Array = FlavorSheet.PIECES[h.id][nm]
	var w := float(p[4]) * k
	var tall := float(p[5]) * k
	var right := Vector3.UP.cross(n).normalized()
	var axis: String = face[0]
	var off := 0.006
	var kind := str(p[6])
	if kind == "cloth": # hung flat on the wall from a rod
		h.bits.rod(at + Vector3.UP * (tall * 0.5 + 0.02) - right * (w * 0.5 + 0.05) + n * 0.05, at + Vector3.UP * (tall * 0.5 + 0.02) + right * (w * 0.5 + 0.05) + n * 0.05, 0.012)
		_cloth_sheet(h, p, at + n * 0.045 + Vector3.UP * tall * 0.5, right * w, n, tall, 0.25)
		return
	var frame := str(p[8])
	if FRAMES.has(frame):
		var fr: Array = FRAMES[frame]
		var m: float = fr[2]
		var z: float = fr[3]
		for s: float in [-1.0, 1.0]:
			MapDetail._flat(h.bits, at + Vector3.UP * s * (tall * 0.5 + m * 0.5 - 0.004), n, axis, w + m * 2.0 - 0.008, m, z, fr[0], fr[1])
			MapDetail._flat(h.bits, at + right * s * (w * 0.5 + m * 0.5 - 0.004), n, axis, m, tall - 0.004, z, fr[0], fr[1])
		off = 0.012
	elif frame == "board" or frame == "sheet":
		var z := 0.03 if frame == "board" else 0.008
		off = z + 0.002 + MapDetail._flat(h.bits, at, n, axis, w + 0.004, tall + 0.004, z, Color(0.2, 0.2, 0.22) if frame == "board" else Color(0.85, 0.85, 0.82), "painted")
		if frame == "sheet":
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					MapDetail._flat(h.bits, at + right * sx * (w * 0.5 - 0.022) + Vector3.UP * sy * (tall * 0.5 - 0.022), n, axis, 0.014, 0.014, 0.014, Color(0.5, 0.5, 0.52), "metal")
	elif frame == "tape":
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				h.bits.slip(at + right * sx * (w * 0.5 - 0.012) + Vector3.UP * sy * (tall * 0.5 - 0.012) + n * 0.013, right, n, 0.075, 0.024, sx * sy * -0.75, Color(0.9, 0.84, 0.62))
	elif frame == "pin":
		h.bits.ball(at + Vector3.UP * (tall * 0.5 - 0.03) + n * 0.012, Vector3.ONE * 0.011, Color(0.8, 0.15, 0.12), "painted", 6)
	if MapDetail.zguard != null and frame in ["", "tape", "pin"]:
		off += MapDetail.zguard.pick(_slab(face, at.x if axis == "x" else at.z, w, at.y, tall, 0.004), 1, true) * MapDetail.ZGuard.STEP
	var key := "solid"
	if float(p[9]) > 0.0:
		key = "glow:%s:%d" % [p[9], int(p[10])]
	elif kind == "paint" and WallLooks.current != null and _own_wall(h, at - n * 0.05):
		key = "paint"
	elif int(p[10]) == 1:
		key = "seen"
	_quad(_tool(h, key), at + n * off, right * w * 0.5, Vector3.UP * tall * 0.5, n, p)


## Is this spot inside one of the walls that WallLooks covers? Paint on those follows their bricks and boards.
static func _own_wall(h: Hang, p: Vector3) -> bool:
	var half: float = h.d["half"]
	if maxf(absf(p.x), absf(p.z)) > half - 0.35 and not h.d.has("boundary_style"):
		return true
	for w: Vector4 in h.d["walls"]:
		if absf(p.x - w.x) <= w.z * 0.5 and absf(p.z - w.y) <= w.w * 0.5:
			return true
	for s: Array in h.d.get("solids", []):
		var o: Vector3 = p - (s[0] as Vector3)
		var z: Vector3 = (s[1] as Vector3) * 0.5
		if absf(o.x) <= z.x and absf(o.y) <= z.y and absf(o.z) <= z.z:
			return WallLooks.for_box(s[2], str(s[3]) if s.size() > 3 else str(h.d.get("wall_mat", "plaster"))) != null
	return false


## On the floor: [piece, room, across, down, turned by, size].
static func _floor(h: Hang, f: Array) -> void:
	var p: Array = (FlavorSheet.PIECES[h.id] as Dictionary).get(f[0], [])
	if p.is_empty():
		push_warning("[PH] flavor: map %d has no piece called %s" % [h.id, f[0]])
		return
	var at := _spot(h, f[1], float(f[2]), float(f[3]))
	var yaw := deg_to_rad(float(f[4]) if f.size() > 4 else 0.0)
	var k := float(f[5]) if f.size() > 5 else 1.0
	var right := Vector3.RIGHT.rotated(Vector3.UP, yaw) * float(p[4]) * k * 0.5
	var up := Vector3.FORWARD.rotated(Vector3.UP, yaw) * float(p[5]) * k * 0.5
	var reach := right.abs() + up.abs()
	at.y = _floor_top(h, Rect2(at.x - reach.x, at.z - reach.z, reach.x * 2.0, reach.z * 2.0), at.y) + 0.004
	_quad(_tool(h, "floor"), at, right, up, Vector3.UP, p)
	h.count += 1


## The highest floor covering under a rectangle.
static func _floor_top(h: Hang, r: Rect2, level: float) -> float:
	var top := level
	for t: Array in h.d.get("tints", []):
		var y: float = float(t[2]) if t.size() > 2 and not (t[2] is String) else 0.01
		var z: float = float(t[3]) if t.size() > 3 else 0.02
		if absf(y - level) < 0.3 and (t[0] as Rect2).intersects(r):
			top = maxf(top, y + z * 0.5)
	if level < 1.0:
		for c: Array in h.d.get("checker", []):
			if (c[0] as Rect2).intersects(r):
				top = maxf(top, 0.026)
	for m: Array in h.d.get("floor_marks", []):
		var y := float(m[2]) if m.size() > 2 else 0.034
		if absf(y - level) < 0.3 and (m[0] as Rect2).intersects(r):
			top = maxf(top, y + 0.006)
	return top + (0.0024 if top > level else 0.0)


# ---------------------------------------------------------------- cloth and strings

const CLOTH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void vertex() { // UV2.x: how far below its rod (0 to 1), UV2.y: a number of its own; COLOR.r: how much it moves, COLOR.g: the back of a banner
	float low = UV2.x * UV2.x;
	float n = UV2.y * 6.283;
	float air = sin(TIME * 0.7 + n) * 0.6 + sin(TIME * 0.31 + n * 2.0) * 0.4 + 0.22 * sin(TIME * 1.9 + n + UV2.x * 4.0);
	VERTEX += NORMAL * (COLOR.g > 0.5 ? -air : air) * low * 0.11 * COLOR.r;
}
void fragment() {
	vec4 t = texture(sheet, UV);
	if (t.a < 0.5) { discard; } // pennants come to a point
	vec3 c = t.rgb;
	ALBEDO = c * 0.96; ROUGHNESS = 0.95; SPECULAR = 0.1;
	BACKLIGHT = c * 0.18;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""


## A sheet of cloth hanging from `top` (the middle of its upper edge).
static func _cloth_sheet(h: Hang, p: Array, top: Vector3, across: Vector3, n: Vector3, drop: float, moves: float, back := false) -> void:
	var st := _tool(h, "cloth")
	var uv := _uv(p)
	uv = Rect2(uv.position / FlavorSheet.SIZE, uv.size / FlavorSheet.SIZE)
	var own := fposmod(top.x * 0.37 + top.z * 0.53, 1.0)
	st.set_normal(n)
	st.set_color(Color(moves, 1.0 if back else 0.0, 0))
	for r in 8:
		for i: int in [0, 1, 2, 0, 2, 3]:
			var cx := 0.0 if i == 0 or i == 3 else 1.0
			var cy := float(r + (1 if i >= 2 else 0)) / 8.0
			st.set_uv(uv.position + uv.size * Vector2(cx, cy))
			st.set_uv2(Vector2(cy, own))
			st.add_vertex(top + across * (cx - 0.5) - Vector3.UP * drop * cy)


## A banner from the ceiling, readable from both sides: [piece, room, across, down, height of its top, turned by, size].
static func _banner(h: Hang, c: Array) -> void:
	var p: Array = (FlavorSheet.PIECES[h.id] as Dictionary).get(c[0], [])
	if p.is_empty():
		push_warning("[PH] flavor: map %d has no piece called %s" % [h.id, c[0]])
		return
	var at := _spot(h, c[1], float(c[2]), float(c[3]))
	at.y += float(c[4])
	var yaw := deg_to_rad(float(c[5]) if c.size() > 5 else 0.0)
	var k := float(c[6]) if c.size() > 6 else 1.0
	var n := Vector3.BACK.rotated(Vector3.UP, yaw)
	var across := Vector3.UP.cross(n) * float(p[4]) * k
	for s: float in [-1.0, 1.0]:
		_cloth_sheet(h, p, at + n * s * 0.004, across * s, n * s, float(p[5]) * k, 1.0, s < 0.0)
		h.bits.rod(at + across * 0.46 * s, at + across * 0.46 * s + Vector3.UP * float(c[7] if c.size() > 7 else 0.6), 0.004)
	h.bits.rod(at - across * 0.54, at + across * 0.54, 0.014)
	h.count += 1


## Flags or lights on a line: [kind, room, across, down, across, down, height, sag, colours or piece].
static func _string(h: Hang, s: Array) -> void:
	var a := _spot(h, s[1], float(s[2]), float(s[3])) + Vector3.UP * float(s[6])
	var b := _spot(h, s[1], float(s[4]), float(s[5])) + Vector3.UP * float(s[6])
	h.bits.line(str(s[0]), a, b, float(s[7]) if s.size() > 7 else 0.3, s[8] if s.size() > 8 else [])
	h.count += 1


# ---------------------------------------------------------------- meshes

static func _sheet(id: int) -> Texture2D:
	return load("res://assets/art/flavor_%d.png" % id)


static func _material(id: int, key: String) -> Material:
	if key == "paint": # the wall itself, drawn again with paint on it
		_paint = WallLooks.current.duplicate() as ShaderMaterial
		_paint.set_shader_parameter("painted", true)
		_paint.set_shader_parameter("paint", _sheet(id))
		return _paint
	if key == "cloth":
		_cloth = ShaderMaterial.new()
		_cloth.shader = Fx.shader("flavor_cloth", CLOTH)
		_cloth.set_shader_parameter("sheet", _sheet(id))
		return _cloth
	var own := "%d|%s" % [id, key]
	if _mats.has(own):
		return _mats[own]
	var m := StandardMaterial3D.new()
	m.resource_name = "mat_painted"
	m.albedo_texture = _sheet(id)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.7
	m.metallic_specular = 0.3
	if key in ["seen", "floor"] or key.ends_with(":1"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if key == "floor":
		m.roughness = 0.9
		m.metallic_specular = 0.15
		m.render_priority = -1
	if key.begins_with("glow"):
		m.emission_enabled = true
		m.emission_texture = _sheet(id)
		m.emission_energy_multiplier = key.get_slice(":", 1).to_float()
	_mats[own] = m
	return m


static func _commit(h: Hang) -> void:
	if h.tools.is_empty():
		return
	var root := Node3D.new()
	root.name = "Flavor"
	h.map.add_child(root)
	for key: String in h.tools:
		var st: SurfaceTool = h.tools[key]
		if key == "paint":
			st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = key.replace(":", "_").replace(".", "_")
		mi.mesh = st.commit()
		mi.material_override = _material(h.id, key)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key == "cloth":
			mi.extra_cull_margin = 0.3
			mi.layers = MapLight.SWAYING
		root.add_child(mi)
