class_name MapBoards
## What is written on the maps' boards (1.23.0): sums and doodles on whiteboards, pinned notes on the notice
## boards, slides on the screens (drawn by tools/bake_boards.py). The maps used to have three coloured bars and
## blank papers there. The notes breathe a little and flap when a hunter runs past. Only a hunter: a prop may
## never be given away by a piece of paper. Looks only: no collision, and nothing here is on the server.

## map -> boards: [middle of the panel in the map's own list, kind, first picture]. Whatever the list draws on
## that panel (the old bars and blank papers) is left out.
const BOARDS := {
	0: [[Vector3(13.75, 1.68, 29.66), "notes"], [Vector3(29.65, 2.1, -28.22), "notes"], [Vector3(26.5, 1.58, 29.66), "white", 5],
		[Vector3(29.66, 1.6, 16.6), "white", 4], [Vector3(-10.215, 1.7, -26.0), "white", 6],
		[Vector3(-19.2, 1.8, 29.63), "screen", 0], [Vector3(-17.8, 1.8, 29.63), "screen", 4], [Vector3(-16.4, 1.8, 29.63), "screen", 2]],
	1: [[Vector3(5.0, 1.8, -15.885), "notes"], [Vector3(-20.0, 1.7, 15.885), "notes"], [Vector3(19.4, 1.65, -15.868), "white", 3],
		[Vector3(19.5, 1.65, -7.868), "white", 5], [Vector3(-23.7, 1.9, -1.0), "screen", 0]],
	3: [[Vector3(14.6, 1.7, -17.79), "notes"], [Vector3(11.85, 2.14, 17.76), "notes"], [Vector3(21.78, 2.7, 5.15), "menu", 1]],
	4: [[Vector3(28.84, 1.05, -26.2), "notes"], [Vector3(-5.575, 0.64, -18.2), "menu", 0], [Vector3(-5.575, 0.64, -15.9), "menu", 2]],
	5: [[Vector3(-7.75, 2.1, -15.5), "white", 0], [Vector3(-8.25, 2.1, -15.5), "white", 1], [Vector3(18.64, 1.6, -9.9), "white", 7],
		[Vector3(-20.0, 2.2, -4.24), "notes"], [Vector3(-5.5, 2.2, -4.24), "notes"], [Vector3(16.5, 2.2, -4.24), "notes"],
		[Vector3(-22.25, 2.55, 0.66), "notes"], [Vector3(-8.25, 2.55, 0.66), "notes"], [Vector3(-21.05, 2.55, 3.74), "notes"],
		[Vector3(-9.05, 2.55, 3.74), "notes"], [Vector3(8.05, 2.55, 3.74), "notes"], [Vector3(16.6, 2.55, -3.74), "notes"],
		[Vector3(0.62, 2.1, -9.4), "notes"], [Vector3(8.26, 2.15, -17.0), "notes"],
		[Vector3(-17.97, 2.75, 7.0), "menu", 0], [Vector3(-17.97, 2.75, 9.0), "menu", 1], [Vector3(-17.97, 2.75, 11.0), "menu", 2]],
}
## Whiteboards that MapDetail hangs on free walls -> which pictures suit the map.
const SPARE := {1: [5, 7, 3], 5: [2, 6, 5]}
const BOARD_GRID := Vector2i(2, 4)
const SCREEN_GRID := Vector2i(2, 4)
const MENUS := Vector2i(5, 3) # first cell and how many: the menus. The cells before them are the slides.
## Papers in notes.png (2048 x 2048): 0-9 upright, 10-17 lying, 18-25 sticky.
const SUITS := {
	0: [1, 3, 4, 5, 6, 8, 11, 12, 13, 15, 16, 17], 1: [1, 2, 3, 4, 5, 6, 8, 11, 12, 13, 14, 15, 16],
	2: [5, 6, 8, 9, 15], 3: [1, 3, 4, 5, 6, 8, 11, 12, 15, 16, 17], 4: [1, 5, 6, 8, 10, 11, 15, 17],
	5: [0, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15],
	# (1.35.1) the shooter and Zombies maps: no prop hunt jokes (the missing chair, learn to stand still, things that moved)
	# (this month, lunch, the floor plan, the bake sale, the bus times)
	6: [8, 13, 17], 7: [8, 2, 13, 17, 15], 8: [8, 2, 15, 17, 13], 9: [8, 2, 13, 17], 10: [8, 2, 15, 17, 13],
	11: [8, 13, 17], 12: [8, 2, 13, 17, 15],
}
## (1.35.1) The sticky notes those maps may have: buy milk, back at 2:30, a smiley, call the printer guy.
const PLAIN_STICKIES := [0, 3, 4, 6]
static var _plain := false
const NEAR := 16.0 # metres: notes further away than this hang still

const NOTE := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float gust = 0.0;
void vertex() { // UV2: how far below its pin (0 to 1), and a number of its own
	float t = UV2.x; float n = UV2.y * 6.283;
	float lift = 0.010 * t + (0.004 + 0.004 * sin(TIME * (0.9 + UV2.y * 0.5) + n)) * t * t;
	lift += gust * t * t * (0.075 + 0.045 * sin(TIME * (17.0 + UV2.y * 7.0) + n - t * 2.5));
	VERTEX += NORMAL * lift;
	VERTEX.y += lift * lift * 2.2; // paper does not stretch
	VERTEX.x += gust * t * 0.012 * sin(TIME * 13.0 + n) * abs(NORMAL.z);
	VERTEX.z += gust * t * 0.012 * sin(TIME * 13.0 + n) * abs(NORMAL.x);
	NORMAL = normalize(NORMAL + vec3(0.0, 0.10 * t + gust * 0.8 * t, 0.0));
}
void fragment() {
	ALBEDO = texture(tex, UV).rgb * (FRONT_FACING ? 0.95 : 0.6);
	ROUGHNESS = 0.9; SPECULAR = 0.2;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""
const SCREEN := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 grid;
uniform vec2 px; // a cell's outermost strip, which is not shown
instance uniform vec4 show = vec4(0.0, 1.0, 0.0, 1.0); // first cell, how many, where it starts, the panel's shape against a slide's
vec3 slide(float k, vec2 uv) {
	float c = show.x + mod(k, show.y);
	vec2 cell = vec2(mod(c, grid.x), floor(c / grid.x));
	return texture(tex, (cell + clamp(uv, px, 1.0 - px)) / grid).rgb;
}
void fragment() {
	vec2 uv = UV;
	if (show.w > 1.0) { uv.x = (uv.x - 0.5) * show.w + 0.5; } else { uv.y = (uv.y - 0.5) / show.w + 0.5; }
	float at = TIME / 8.0 + show.z; float k = floor(at); float t = fract(at);
	float turn = smoothstep(0.0, 1.0, (t - 0.93) / 0.07); // the next one wipes in from the right
	vec3 c = UV.x > 1.0 - turn ? slide(k + 1.0, uv) : slide(k, uv);
	c *= 1.0 - 0.35 * smoothstep(0.012, 0.0, abs(UV.x - (1.0 - turn))) * step(0.001, turn);
	ALBEDO = c * (0.9 + 0.03 * sin(UV.y * 900.0)) * 0.85;
}
"""

static var _times := {} # paper -> how often it hangs on this map already: the next board takes the rarest
static var _spare := 0
static var _note_mat: ShaderMaterial
static var _screen_mat: ShaderMaterial
static var _white_mat: StandardMaterial3D


static func _off() -> bool:
	return DisplayServer.get_name() == "headless"


## Before the map's panels are built: which of them not to draw, because a board carries something new.
static func covered(d: Dictionary, map_id: int) -> Dictionary:
	_times.clear()
	_spare = 0
	var skip := {}
	if _off() or not BOARDS.has(map_id):
		return skip
	var panels: Array = d.get("wall_panels", [])
	for b: Array in BOARDS[map_id]:
		var i := _panel(panels, b[0])
		if i < 0:
			push_warning("[PH] boards: map %d has no panel at %s" % [map_id, b[0]])
			continue
		var s := (panels[i][1] as Vector3).abs()
		var ax := 0 if s.x < s.z else 2
		for j in range(i + 1, panels.size()):
			var o: Vector3 = panels[j][0] - panels[i][0]
			var q := (panels[j][1] as Vector3).abs()
			if absf(o[ax]) < 0.07 and q[ax] < 0.05 and q.y < s.y and absf(o.y) < s.y * 0.5 and absf(o[2 - ax]) < s[2 - ax] * 0.5:
				skip[j] = true
	return skip


static func _panel(panels: Array, at: Vector3) -> int:
	for i in panels.size():
		if (panels[i][0] as Vector3).distance_to(at) < 0.006:
			return i
	return -1


## After the panels: what is on the boards of the map's own list.
static func fill(map: Node3D, d: Dictionary, map_id: int) -> void:
	if _off() or not BOARDS.has(map_id):
		return
	var panels: Array = d.get("wall_panels", [])
	for b: Array in BOARDS[map_id]:
		var i := _panel(panels, b[0])
		if i < 0:
			continue
		var s := (panels[i][1] as Vector3).abs()
		var ax := 0 if s.x < s.z else 2
		var n := Vector3.ZERO
		n[ax] = _side(d, panels, b[0], s, ax)
		var c: Vector3 = b[0] + n * (s[ax] * 0.5 + 0.011)
		match str(b[1]):
			"notes":
				notes(map, c, n, s[2 - ax], s.y, map_id)
			"white":
				white(map, c, n, s[2 - ax], s.y, int(b[2]))
			"menu":
				screen(map, c, n, Vector2(s[2 - ax], s.y), MENUS.x, MENUS.y, int(b[2]))
			"screen":
				screen(map, c, n, Vector2(s[2 - ax], s.y), 0, MENUS.x, int(b[2]))


## Which way a board faces: away from the bigger panel or the wall behind it.
static func _side(d: Dictionary, panels: Array, at: Vector3, s: Vector3, ax: int) -> float:
	var near := 0.07
	var out := 0.0
	for p: Array in panels: # its frame lies a little deeper
		var o: Vector3 = at - (p[0] as Vector3)
		var q := (p[1] as Vector3).abs()
		if absf(o[ax]) > 0.004 and absf(o[ax]) < near and q.y > s.y and q[2 - ax] > s[2 - ax] and absf(o.y) < 0.1 and absf(o[2 - ax]) < 0.1:
			near = absf(o[ax])
			out = signf(o[ax])
	if out != 0.0:
		return out
	var boxes := MapBuilder._solid_boxes(d)
	for r: float in [0.12, 0.2, 0.3, 0.45]:
		for sgn: float in [-1.0, 1.0]:
			var p := at
			p[ax] -= sgn * r
			if MapBuilder._blocked(boxes, d, Vector2(p.x, p.z), at.y - 0.2, at.y + 0.2) or absf(p[ax]) > float(d["half"]) - 0.1:
				return sgn
	return -signf(at[ax]) if at[ax] != 0.0 else 1.0


# ---------------------------------------------------------------- the three kinds

## A whiteboard. The picture keeps its shape; what is left of the board beside it takes the colour of its edge.
static func white(map: Node3D, c: Vector3, n: Vector3, w: float, h: float, cell := -1) -> void:
	if _off():
		return
	if cell < 0:
		var list: Array = SPARE.get(MapBuilder._build_id, [5, 6, 7])
		cell = list[_spare % list.size()]
		_spare += 1
	if _white_mat == null:
		_white_mat = StandardMaterial3D.new()
		_white_mat.resource_name = "mat_painted"
		_white_mat.albedo_texture = load("res://assets/art/boards.png")
		_white_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_white_mat.roughness = 0.28
		_white_mat.metallic_specular = 0.45
	var pw := minf(w, h * 1024.0 / 480.0)
	var ph := pw * 480.0 / 1024.0
	var cell_size := Vector2(1.0 / BOARD_GRID.x, 1.0 / BOARD_GRID.y)
	var o := Vector2(cell % BOARD_GRID.x, cell / BOARD_GRID.x) * cell_size
	var e := cell_size * Vector2(0.006, 0.012)
	var xs := [-w * 0.5, -pw * 0.5, pw * 0.5, w * 0.5]
	var us := [o.x + e.x, o.x + e.x, o.x + cell_size.x - e.x, o.x + cell_size.x - e.x]
	var ys := [h * 0.5, ph * 0.5, -ph * 0.5, -h * 0.5]
	var vs := [o.y + e.y, o.y + e.y, o.y + cell_size.y - e.y, o.y + cell_size.y - e.y]
	var right := Vector3.UP.cross(n).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		for j in 3:
			if xs[i + 1] - xs[i] < 0.002 or ys[j] - ys[j + 1] < 0.002:
				continue
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_normal(n)
				st.set_uv(Vector2(us[i + k.x], vs[j + k.y]))
				st.add_vertex(right * float(xs[i + k.x]) + Vector3.UP * float(ys[j + k.y]))
	_hang(map, st.commit(), _white_mat, c, n, Vector2(w, h), "Whiteboard")


## A screen or a menu board that shows `count` pictures of screens.png in turn, from `first` on.
static func screen(map: Node3D, c: Vector3, n: Vector3, size: Vector2, first: int, count: int, start: int) -> void:
	if _off():
		return
	if _screen_mat == null:
		_screen_mat = ShaderMaterial.new()
		_screen_mat.shader = Fx.shader("slides", SCREEN)
		_screen_mat.set_shader_parameter("tex", load("res://assets/art/screens.png"))
		_screen_mat.set_shader_parameter("grid", Vector2(SCREEN_GRID))
		_screen_mat.set_shader_parameter("px", Vector2(10.0 / 768.0, 10.0 / 432.0)) # (far away the next picture bleeds over a cell's edge)
	var qm := QuadMesh.new()
	qm.size = size
	var mi := _hang(map, qm, _screen_mat, c, n, size, "Screen")
	mi.basis = Basis.looking_at(-n, Vector3.UP)
	mi.set_instance_shader_parameter("show", Vector4(first, count, float(start) + 0.02 * start, (size.x / size.y) / (768.0 / 432.0)))


## Papers pinned to a board of `w` x `h`: columns of upright, lying and sticky ones, never two the same.
static func notes(map: Node3D, c: Vector3, n: Vector3, w: float, h: float, map_id: int) -> void:
	if _off():
		return
	var list: Array = SUITS.get(map_id, SUITS[0])
	_plain = map_id >= 6
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_id, roundi(c.x * 50.0), roundi(c.y * 50.0), roundi(c.z * 50.0)])
	var m := clampf(h * 0.84 / 512.0, 0.0006, 0.00112) # metres a pixel
	var used := {}
	var put: Array = [] # [paper, middle, size]
	var x := 0.0
	var room := w - 0.1
	for guard in 24:
		var left := room - x
		var up := Vector2(384, 512) * m
		var lie := Vector2(512, 384) * m
		var stick := Vector2(256, 256) * m * 0.62
		var two := h > lie.y * 2.0 + 0.1
		var col := 0.0
		var pick := _paper(list, used, 1 if two and rng.randf() < 0.5 else 0)
		if pick >= 0 and pick < 10 and up.x <= left:
			put.append([pick, Vector2(x + up.x * 0.5, rng.randf_range(-0.5, 0.5) * maxf(h - up.y - 0.08, 0.0)), up])
			col = up.x
		elif pick >= 10 and lie.x <= left:
			if two:
				put.append([pick, Vector2(x + lie.x * 0.5, lie.y * 0.5 + 0.02), lie])
				var second := _paper(list, used, 1)
				if second >= 10:
					put.append([second, Vector2(x + lie.x * 0.5, -lie.y * 0.5 - 0.02), lie])
				else:
					for k in 2:
						put.append([18 + _sticky(used, rng), Vector2(x + lie.x * (0.25 + 0.5 * k), -stick.y * 0.5 - 0.05), stick])
			else:
				put.append([pick, Vector2(x + lie.x * 0.5, rng.randf_range(-0.5, 0.5) * maxf(h - lie.y - 0.08, 0.0)), lie])
			col = lie.x
		elif stick.x <= left:
			var rows := 2 if h > stick.y * 2.0 + 0.12 else 1
			for k in rows:
				put.append([18 + _sticky(used, rng), Vector2(x + stick.x * 0.5, (0.5 - k) * (stick.y + 0.05) if rows == 2 else 0.0), stick])
			col = stick.x
		else:
			break
		x += col + rng.randf_range(0.035, 0.1)
	if put.is_empty():
		return
	var shift := -x * 0.5 + 0.03
	var right := Vector3.UP.cross(n).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in put:
		_note(st, _cell(p[0]), right, n, (p[1] as Vector2) + Vector2(shift, 0), p[2], rng.randf_range(-0.045, 0.045), rng.randf())
	if _note_mat == null:
		_note_mat = ShaderMaterial.new()
		_note_mat.shader = Fx.shader("note", NOTE)
		_note_mat.set_shader_parameter("tex", load("res://assets/art/notes.png"))
	var mi := _hang(map, st.commit(), _note_mat, c, n, Vector2(w, h), "Notes")
	mi.extra_cull_margin = 0.15
	var life := MapLife.of(map)
	if life:
		life.notes.append([mi, c, n, w * 0.5, 0.0])


## The next paper in the map's list that this board does not have yet. `kind` 1 = a lying one if there is any.
static func _paper(list: Array, used: Dictionary, kind: int) -> int:
	for want: int in ([1, 0] if kind == 1 else [0]):
		var best := -1
		for t in list.size():
			var p: int = list[(t + _times.size() * 5) % list.size()]
			if not used.has(p) and (want == 0 or p >= 10) and (best < 0 or int(_times.get(p, 0)) < int(_times.get(best, 0))):
				best = p
		if best >= 0:
			used[best] = true
			_times[best] = int(_times.get(best, 0)) + 1
			return best
	return -1


static func _sticky(used: Dictionary, rng: RandomNumberGenerator) -> int:
	if _plain:
		var j := rng.randi() % PLAIN_STICKIES.size()
		for t in PLAIN_STICKIES.size():
			var c: int = PLAIN_STICKIES[(j + t) % PLAIN_STICKIES.size()]
			if not used.has(18 + c):
				used[18 + c] = true
				return c
		return int(PLAIN_STICKIES[j])
	var k := rng.randi() % 8
	for t in 8:
		if not used.has(18 + (k + t) % 8):
			k = (k + t) % 8
			break
	used[18 + k] = true
	return k


static func _cell(p: int) -> Rect2:
	var r := Rect2(p % 5 * 384, p / 5 * 512, 384, 512)
	if p >= 18:
		r = Rect2((p - 18) * 256, 1792, 256, 256)
	elif p >= 10:
		r = Rect2((p - 10) % 4 * 512, 1024 + (p - 10) / 4 * 384, 512, 384)
	r = r.grow(-1.5)
	return Rect2(r.position / 2048.0, r.size / 2048.0)


## One paper: five rows of points, so it can bend away from the board below its pin.
static func _note(st: SurfaceTool, uv: Rect2, right: Vector3, n: Vector3, mid: Vector2, size: Vector2, tilt: float, own: float) -> void:
	const ROWS := 5
	var pin := mid + Vector2(0, size.y * 0.5)
	var rows: Array = []
	for r in ROWS + 1:
		var t := float(r) / ROWS
		var pair: Array = []
		for sx: float in [-0.5, 0.5]:
			var v := Vector2(sx * size.x, -t * size.y).rotated(tilt) + pin
			pair.append([right * v.x + Vector3.UP * v.y, uv.position + uv.size * Vector2(sx + 0.5, t), Vector2(t, own)])
		rows.append(pair)
	for r in ROWS:
		for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
			var p: Array = rows[r + k.x][k.y]
			st.set_normal(n)
			st.set_uv(p[1])
			st.set_uv2(p[2])
			st.add_vertex(p[0])


static func _hang(map: Node3D, mesh: Mesh, mat: Material, c: Vector3, n: Vector3, size: Vector2, label: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(mi, true)
	MapArt._spots.append([c, n, size.x, size.y]) # no picture goes over it
	if MapDetail.zguard == null: # the z-fighting guard grows no panel into it
		var half := (Vector3.UP.cross(n).normalized().abs() * size.x + Vector3.UP * size.y) * 0.5
		MapArt.held.append(AABB(c - half, half * 2.0))
	return mi
