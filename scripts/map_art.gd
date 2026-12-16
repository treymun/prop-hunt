class_name MapArt
extends RefCounted
## Pictures and posters on the walls (1.22.0). The frames used to hold one flat colour. Each picture is a
## cell of assets/art/pictures.png or posters.png (painted by tools/bake_art.py), cut to the frame's shape.
## All of a map's art is one mesh per sheet. Which picture hangs where follows from its place, so every
## player sees the same ones.

const PICTURES := Vector2i(4, 5) # cells across and down; 4:3 each
const POSTERS := Vector2i(6, 4) # 5:7 each
## Cells that suit each map: [pictures, posters]
const SUITS := {
	0: [[0, 1, 5, 14, 4], [0, 1, 2, 3, 6, 23]],
	1: [[0, 2, 4, 6, 7, 8, 14, 15, 3], [4, 5, 6, 7, 23]],
	2: [[0, 1, 2, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15], [8, 10, 22, 21]],
	3: [[5, 9, 1, 14], [14, 15, 16, 17, 18, 19, 22]],
	4: [[5, 12, 13], [21, 20, 22]],
	5: [[16, 17, 18, 19, 5, 12, 3, 7], [8, 9, 10, 11, 12, 13, 20]],
	6: [[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [0, 1, 2, 3, 4, 5]], # (1.33.0) the Manor's own sheets: oil paintings
	# (1.35.1) the shooter and Zombies maps had the prop hunt jokes (wash your hands, feed the ducks, the duck and gnome
	# portraits): now what a station, a pier, a dock, a market town, a tower's roof and a mill would put up
	7: [[4, 7, 8, 0], [0, 2, 6, 16, 18, 19]], # the Metro: city prints; mind your step, adverts for coffee, snacks, milk
	8: [[1, 14, 15, 0], [15, 16, 19, 0, 2]], # the Pier: the sea, a lighthouse; the stalls' bills, safety notices
	9: [[1, 14, 15], [0, 1, 2, 3, 4]], # the Dockyard: ships and the sea; safety posters
	10: [[5, 9, 10, 2, 0], [15, 16, 18, 19]], # the Plaza: the country round it; the market's bills
	11: [[4, 7, 8, 6, 1], [4, 5, 6]], # Skyline Deck: city prints, modern art; the office's posters
	12: [[2, 0, 5], [0, 1, 2, 4]], # Sawmill Crossing: the woods; safety posters
}
## (1.33.0) Maps with sheets of their own (assets/art/pictures_KEY.png, posters_KEY.png; the same grids).
const SHEETS := {6: "_manor"}

static var _tools := {} # sheet name -> SurfaceTool while a map is being built
static var _count := 0
static var _hung: Array = [] # [cell, poster?, place]
static var _spots: Array = [] # [place, facing, width, height] of everything hung so far
static var held: Array[AABB] = [] # where the art hangs, so the z-fighting guard keeps its boxes behind it
static var _mats := {}


static func refresh() -> void:
	_mats.clear()


static func begin() -> void:
	_tools = {}
	_count = 0
	_hung = []
	_spots = []
	held = []


static func _pick(map_id: int, c: Vector3, poster: bool) -> int:
	var list: Array = (SUITS.get(map_id, SUITS[1]) as Array)[1 if poster else 0]
	var i := absi(roundi(c.x * 1.9 + c.z * 2.7) + roundi(c.y) * 3)
	for t in list.size(): # not one that already hangs nearby
		var cell: int = list[(i + t) % list.size()]
		var near := false
		for h: Array in _hung:
			if h[0] == cell and h[1] == poster and (h[2] as Vector3).distance_to(c) < 9.0:
				near = true
				break
		if not near:
			_hung.append([cell, poster, c])
			return cell
	return list[i % list.size()]


## Is there a picture here already? A frame can be in a map's own list and be found by fill_frames too.
static func _taken(c: Vector3, n: Vector3, w: float, h: float) -> bool:
	for s: Array in _spots:
		var off: Vector3 = c - (s[0] as Vector3)
		if (s[1] as Vector3).dot(n) > 0.9 and absf(off.dot(n)) < 0.06 and absf(off.y) < (h + float(s[3])) * 0.5 \
				and (off - n * off.dot(n)).slide(Vector3.UP).length() < (w + float(s[2])) * 0.5:
			return true
	return false


## A picture with its middle at `c`, facing `n`. Tall shapes get a poster, wide ones a picture.
static func hang(map_id: int, c: Vector3, n: Vector3, w: float, h: float, cell := -1) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _taken(c, n, w, h): # two pictures in one frame flicker from one to the other
		return
	_spots.append([c, n, w, h])
	var poster := h > w * 1.08
	if cell < 0:
		cell = _pick(map_id, c, poster)
	_count += 1
	var sheet: String = ("posters" if poster else "pictures") + str(SHEETS.get(map_id, ""))
	var grid := POSTERS if poster else PICTURES
	var aspect := 5.0 / 7.0 if poster else 4.0 / 3.0
	if not _tools.has(sheet):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[sheet] = s
	var st: SurfaceTool = _tools[sheet]
	# the part of the cell with the frame's shape, a hair inside its edges
	var keep := Vector2(0.985, 0.985)
	if w / h > aspect:
		keep.y *= aspect / (w / h)
	else:
		keep.x *= (w / h) / aspect
	var cell_size := Vector2(1.0 / grid.x, 1.0 / grid.y)
	var mid := (Vector2(cell % grid.x, cell / grid.x) + Vector2(0.5, 0.5)) * cell_size
	var half := keep * cell_size * 0.5
	var right := Vector3.UP.cross(n).normalized() * w * 0.5
	var up := Vector3.UP * h * 0.5
	if MapDetail.zguard == null:
		held.append(AABB(c - right.abs() - up, (right.abs() + up) * 2.0))
	var corners := [[c - right + up, mid - half], [c + right + up, mid + Vector2(half.x, -half.y)],
		[c + right - up, mid + half], [c - right - up, mid + Vector2(-half.x, half.y)]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(corners[i][1])
		st.add_vertex(corners[i][0])


## Fill the empty frames drawn in a map's own panel list: a flat coloured panel just in front of a slightly
## bigger one, with nothing in front of it. Boards, screens, clocks and mirrors are left alone.
static func fill_frames(d: Dictionary, map_id: int) -> int:
	if map_id == 4:
		return 0
	var panels: Array = d.get("wall_panels", [])
	var done := 0
	for i in panels.size():
		var a: Vector3 = panels[i][1]
		var ax := 0 if a.x < 0.09 else (2 if a.z < 0.09 else -1)
		if MapFlavor.gone.has(i) or ax < 0 or a.y < 0.35 or a.y > 1.3:
			continue
		var along := 2 - ax
		for j in range(i + 1, mini(i + 8, panels.size())):
			var b: Vector3 = panels[j][1]
			var off: Vector3 = panels[j][0] - panels[i][0]
			if b[ax] > 0.09 or a[along] - b[along] < 0.02 or a[along] - b[along] > 0.3 or a.y - b.y < 0.02 or a.y - b.y > 0.3 \
					or absf(off.y) > 0.08 or absf(off[along]) > 0.08 or absf(off[ax]) > 0.08:
				continue
			var col: Color = panels[j][2]
			var kind := str(panels[j][3]) if panels[j].size() > 3 else "painted"
			if kind != "painted" or col.v < 0.28 or (col.v > 0.9 and col.s < 0.1) or b[along] > b.y * 3.0 or b[along] < 0.35 or b.y < 0.3:
				break
			# something already drawn on it?
			var busy := false
			for k in range(j + 1, mini(j + 14, panels.size())):
				var o: Vector3 = (panels[k][0] as Vector3) - (panels[j][0] as Vector3)
				if absf(o[ax]) < 0.06 and absf(o.y) < b.y * 0.5 and absf(o[along]) < b[along] * 0.5:
					busy = true
			if busy:
				break
			var sgn := signf(off[ax])
			if sgn == 0.0: # both centred on one spot: the thicker side that sticks out faces the room
				sgn = 1.0 if b[ax] >= a[ax] else -1.0
			var n := Vector3.ZERO
			n[ax] = sgn
			hang(map_id, (panels[j][0] as Vector3) + n * (b[ax] * 0.5 + 0.011), n,
				b[along] + minf(a[along] - b[along], 0.05) * 0.7, b.y + minf(a.y - b.y, 0.05) * 0.7)
			done += 1
			break
	return done


static func commit(map: Node3D) -> void:
	if _tools.is_empty():
		return
	var root := Node3D.new()
	root.name = "Art"
	map.add_child(root)
	for sheet: String in _tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (_tools[sheet] as SurfaceTool).commit()
		if not _mats.has(sheet):
			var m := StandardMaterial3D.new()
			m.resource_name = "mat_painted"
			m.albedo_texture = load("res://assets/art/%s.png" % sheet)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.roughness = 0.6
			m.metallic_specular = 0.35
			_mats[sheet] = m
		mi.material_override = _mats[sheet]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	print("[PH] wall art: %d pictures and posters" % _count)
	_tools = {}
