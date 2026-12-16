class_name ZKit
extends MapBuilder
## (1.33.0) What the maps made for Zombies (manor.gd, metro.gd, harbor.gd) build their rooms with: wall runs with doorways and
## boardable windows cut in, the frames round them, and the rows the Zombies code reads from the map's "zombies" kit
## (HordePlan.kit): every window cut here is one the dead climb in by (HordeWindows), every paid door one HordeShop boards up.

const DOOR_TOP := 2.75 # m: the top of a doorway
const WIN_W := 1.3 # m: a boardable window (HordeWindows: the sill at SILL, the top at TOP)
const OUTER := 0.26 # m: an outer wall with windows (HordeWindows.DEPTH)
## (1.33.0, the shooter maps) true: a wall run from the floor keeps its own height (MapBuilder builds the map's "walls" rows at its
## wall_h, so a 3 m wall in a 9 m map would stand 9 m). The map sets it at the top of its def() and clears it before returning.
static var exact := false
## (1.35.1) The map's own wall height (its "wall_h"): plain wall pieces are built that high, so a run taller than it gets the
## rest as a solid on top (without it the Turbine Hall, the platforms and the cannery stopped at the low rooms' height).
static var base_h := 0.0


## Everything a map collects while its walls go up.
class Plan:
	var walls: Array = []
	var solids: Array = []
	var panels: Array = []
	var doorways: Array = []
	var windows: Array = [] # the kit's rows: [middle on the floor, "x"|"z", width, the way in (+1/-1)]
	var doors: Array = [] # the kit's rows: [middle on the floor, width, "x"|"z", price, what is behind it]
	var lit: Array = []
	var lights: Array = []
	var hang: Array = []
	var arts: Array = []
	var signs: Array = []
	var blocks: Array = []
	var marks: Array = []
	var tints: Array = []
	var ramps: Array = []
	var beams: Array = []
	var bushes: Array = []
	var trees: Array = []
	var dressing: Array = []
	var railings: Array = []
	var plumes: Array = [] # (1.33.1) [at, "smoke" | "leaves", box]: see MapBuilder._plume
	var panes: Array = []
	var models: Array = [] # (1.33.0) the map's "models" rows
	var barriers: Array = [] # ...and the invisible boxes that keep people out of them


## (1.33.0) A model file standing at `at` (its feet), turned `yaw` degrees (0: its front to -z). `s` is its size as made (width,
## height, depth before it is turned); `solid` puts an invisible box over it (the dead and the living walk round it). `flames`:
## candle tips in its own space, burning on it. Returns the size it takes up, turned and scaled.
static func thing(p: Plan, file: String, at: Vector3, yaw: float, s: Vector3, solid := true, scale := 1.0, label := "",
		flames: Array = []) -> Vector3:
	var turned := absf(sin(deg_to_rad(yaw)))
	var w := lerpf(s.x, s.z, turned)
	var dp := lerpf(s.z, s.x, turned)
	var size := Vector3(w, s.y, dp) * scale
	var row: Array = [file, at, yaw, size, scale]
	if label != "" or not flames.is_empty():
		row.append(label)
	if not flames.is_empty():
		row.append(flames)
	p.models.append(row)
	if solid:
		p.barriers.append([at + Vector3(0, size.y * 0.5, 0), size])
	return size


## A wall along `axis` ("x": it runs along x at z = `fixed`) from `a` to `b`, `h` m high. `doors`: [[middle, width], ...]
## (from the floor to DOOR_TOP, a frame on both sides); `wins`: the middles of boardable windows (their rows go into the kit,
## `inward` = the side the room is on: +1 = +z for an "x" wall, +x for a "z" wall); `arches`: [[middle, width, top]] open
## arches with no frame.
static func run(p: Plan, axis: String, fixed: float, a: float, b: float, h: float, color: Color, mat: String,
		doors := [], wins := [], inward := 1.0, thick := 0.3, trim := Color(0.24, 0.17, 0.11), arches := []) -> void:
	var holes: Array = []
	for d: Array in doors:
		holes.append([float(d[0]), float(d[1]), 0.0, DOOR_TOP])
		p.doorways.append([Vector2(float(d[0]), fixed) if axis == "x" else Vector2(fixed, float(d[0])), float(d[1]), axis, true])
	for c: float in wins:
		holes.append([c, WIN_W, HordeWindows.SILL, HordeWindows.TOP])
		var mid := Vector3(c, 0, fixed) if axis == "x" else Vector3(fixed, 0, c)
		p.windows.append([mid, axis, WIN_W, inward])
		_window_frame(p, axis, fixed, c, thick, trim)
	for r: Array in arches:
		holes.append([float(r[0]), float(r[1]), 0.0, float(r[2])])
	if exact:
		cut(p, axis, fixed, a, b, thick if wins.is_empty() else OUTER, 0.0, h, holes, color, mat)
	else:
		var plain: Array = []
		_wall_openings(plain, p.solids, axis, fixed, a, b, thick if wins.is_empty() else OUTER, 0.0, h, holes, color, mat)
		p.walls.append_array(plain)
		if base_h > 0.0 and h > base_h + 0.01:
			for v: Vector4 in plain:
				p.solids.append([Vector3(v.x, (base_h + h) * 0.5, v.y), Vector3(v.z, h - base_h, v.w), color, mat])


## (1.33.0) A wall from `base` to `top` with openings ([middle, width, bottom, top]), every piece a solid of its own height.
static func cut(p: Plan, axis: String, fixed: float, a: float, b: float, thick: float, base: float, top: float, holes: Array,
		color: Color, mat: String) -> void:
	var full: Array = []
	_wall_openings(full, p.solids, axis, fixed, a, b, thick, base, top, holes, color, mat)
	for v: Vector4 in full:
		p.solids.append([Vector3(v.x, (base + top) * 0.5, v.y), Vector3(v.z, top - base, v.w), color, mat])


## Heavy timber round a boardable window, both faces: jambs, a deep sill and a lintel, all outside the opening itself.
static func _window_frame(p: Plan, axis: String, fixed: float, c: float, thick: float, trim: Color) -> void:
	var w := WIN_W
	var deep := OUTER + 0.1
	var lo := HordeWindows.SILL
	var hi := HordeWindows.TOP
	for s: float in [-1.0, 1.0]:
		var jamb := c + s * (w * 0.5 + 0.07)
		_panel(p, axis, fixed, jamb, (lo + hi) * 0.5 + 0.02, Vector3(0.14, hi - lo + 0.32, deep), trim, "wood")
	_panel(p, axis, fixed, c, lo - 0.06, Vector3(w + 0.42, 0.12, deep + 0.1), trim.darkened(0.1), "wood") # sill
	_panel(p, axis, fixed, c, hi + 0.1, Vector3(w + 0.36, 0.2, deep), trim, "wood") # lintel
	_panel(p, axis, fixed, c, lo - 0.32, Vector3(w + 0.1, 0.36, deep - 0.06), trim.darkened(0.25), "wood") # apron under the sill


static func _panel(p: Plan, axis: String, fixed: float, along: float, y: float, s: Vector3, c: Color, mat: String) -> void:
	if axis == "x":
		p.panels.append([Vector3(along, y, fixed), s, c, mat])
	else:
		p.panels.append([Vector3(fixed, y, along), Vector3(s.z, s.y, s.x), c, mat])


## A paid door of the kit (`price` < 0: no price, a quest opens it).
static func door(p: Plan, at: Vector3, width: float, axis: String, price: int, behind: String) -> void:
	p.doors.append([at, width, axis, price, behind])


## A flat ceiling over `r` at `h` (and dark beams across it every `beam` m, 0 = none).
static func ceiling(p: Plan, r: Rect2, h: float, color: Color, mat := "plaster", beam := 0.0, beam_color := Color(0.2, 0.14, 0.09)) -> void:
	p.solids.append([Vector3(r.get_center().x, h + 0.12, r.get_center().y), Vector3(r.size.x, 0.24, r.size.y), color, mat])
	if beam > 0.0:
		var n := int(r.size.x / beam)
		for i in range(1, n):
			var x := r.position.x + r.size.x * float(i) / n
			p.beams.append([Vector3(x, h - 0.16, r.get_center().y), Vector3(0.26, 0.32, r.size.y - 0.04), beam_color])


## The floor of a room: a surface of its own over the grass the map is laid on.
static func floor_of(p: Plan, r: Rect2, color: Color, mat: String) -> void:
	p.tints.append([r, color, 0.012, 0.024, mat])


## A run of stone or wood pillars along a wall face (pilasters), `every` m, from `a` to `b`.
static func pilasters(p: Plan, axis: String, face: float, out: float, a: float, b: float, every: float, h: float, c: Color, mat := "block") -> void:
	var n := maxi(int((b - a) / every), 1)
	for i in n + 1:
		var at := a + (b - a) * float(i) / n
		if axis == "x":
			p.panels.append([Vector3(at, h * 0.5, face + out * 0.09), Vector3(0.42, h, 0.18), c, mat])
		else:
			p.panels.append([Vector3(face + out * 0.09, h * 0.5, at), Vector3(0.18, h, 0.42), c, mat])
