class_name StreakMap
extends Control
## The map in the corner (1.34.0) in Team Deathmatch, Free for All and Hold the Room: the map's walking floor (its nav mesh, seen
## from above; the floors above and below one's own fainter), turning with the view. One's own side always shows; the enemy only
## while a Recon Sweep of one's side is up (a ping every few seconds) or for a moment when they fire. An enemy Jammer fills it with
## static. A child of FightHud, drawn in its own clip.

const SIZE := 232.0
const REACH := 46.0 # m from the middle to the edge
const LEVEL := 2.4 # m: floors further up or down than this are drawn faint

static var _bounds := {} # map id -> AABB of its floor
static var _marks: Array = [] # [where, ms it goes] (mortar marks of one's own side)

var game: Node
var _mesh: ArrayMesh
var _mesh_map := -1
var _mesh_y := INF
var _noise_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	size = Vector2(SIZE, SIZE)
	position = Vector2(FightHud.PAD, FightHud.PAD)


## Drop the drawing that uses the mesh before the mesh goes (a canvas still pointing at a freed mesh crashes at quit).
func _exit_tree() -> void:
	RenderingServer.canvas_item_clear(get_canvas_item())
	_mesh = null
	_mesh_map = -1


## The floor of a map from above (the planes circle over it, the rocket starts above it).
static func bounds(map_id: int) -> AABB:
	if _bounds.has(map_id):
		return _bounds[map_id]
	var nm := NavBook.load_mesh(map_id)
	var box := AABB(Vector3(-40, 0, -40), Vector3(80, 6, 80))
	if nm != null and nm.vertices.size() > 0:
		box = AABB(nm.vertices[0], Vector3.ZERO)
		for v: Vector3 in nm.vertices:
			box = box.expand(v)
	_bounds[map_id] = box
	return box


static func mark(at: Vector3, time: float) -> void:
	_marks.append([at, Time.get_ticks_msec() + int(time * 1000.0)])


func showing() -> bool:
	return game != null and game.fight != null and Streaks.on_in(game.fight.mode) and game.phase == PH.Phase.HUNTING


func _process(delta: float) -> void:
	visible = showing() and get_parent().visible
	_noise_t += delta
	if visible:
		queue_redraw()


## The floor as one mesh of triangles, light where it is on our level.
func _build(map_id: int, y: float) -> void:
	_mesh_map = map_id
	_mesh_y = y
	_mesh = null
	var nm := NavBook.load_mesh(map_id)
	if nm == null:
		return
	var verts := nm.vertices
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in nm.get_polygon_count():
		var poly := nm.get_polygon(i)
		if poly.size() < 3:
			continue
		var mid := 0.0
		for k: int in poly:
			mid += verts[k].y
		mid /= poly.size()
		var d := absf(mid - y)
		var c := Color(0.86, 0.82, 0.72, 0.62) if d < LEVEL else Color(0.62, 0.60, 0.55, clampf(0.32 - (d - LEVEL) * 0.03, 0.12, 0.32))
		for k in range(1, poly.size() - 1):
			for j: int in [poly[0], poly[k], poly[k + 1]]:
				pts.append(Vector2(verts[j].x, verts[j].z))
				cols.append(c)
	if pts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_COLOR] = cols
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _draw() -> void:
	var me: Node = game.local_player()
	if me == null:
		return
	var st: Streaks = game.fight.streaks
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.06, 0.07, 0.06, 0.72))
	var at: Vector3 = me.global_position if me.alive else me.camera.global_position
	var yaw: float = me.head.global_rotation.y
	var k := SIZE * 0.5 / REACH
	var mid := size * 0.5
	var xf := Transform2D(yaw, Vector2(k, k), 0.0, mid) * Transform2D(0.0, Vector2(-at.x, -at.z))
	var jam := st.jammed(me)
	var emp := st.emped(me) # (1.35.0) an enemy EMP: no map at all, only noise
	if _mesh_map != game.map_id or absf(at.y - _mesh_y) > 1.5:
		_build(game.map_id, at.y)
	if _mesh != null and not emp and not (jam and fmod(_noise_t, 0.5) < 0.12):
		draw_mesh(_mesh, null, xf)
	var to := func(w: Vector3) -> Vector2: return xf * Vector2(w.x, w.z)
	# mortar marks of our side, the things of the streaks
	var now := Time.get_ticks_msec()
	_marks = _marks.filter(func(m: Array) -> bool: return now < int(m[1]))
	for m: Array in _marks:
		var c: Vector2 = to.call(m[0])
		draw_arc(c, 6.0 * k * 0.5 + 4.0, 0, TAU, 24, Color(1.0, 0.25, 0.15, 0.6 + 0.4 * sin(now * 0.02)), 2.5)
	if not jam:
		for t: Array in st.our_things(me):
			var c: Vector2 = to.call(t[1])
			var col: Color = Streaks.COLORS[int(t[0])] if t[3] else Color(1.0, 0.85, 0.3)
			match int(t[0]):
				Streaks.SENTRY:
					draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), col)
					draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color(0, 0, 0, 0.7), false, 1.5)
				Streaks.DRONE:
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), col)
				Streaks.DROP:
					draw_rect(Rect2(c - Vector2(5, 4), Vector2(10, 8)), col)
				Streaks.ROCKET:
					draw_circle(c, 5.0, col)
				Streaks.DOGS:
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 4), c + Vector2(-5, 4)]), col)
					draw_polyline(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 4), c + Vector2(-5, 4), c + Vector2(0, -6)]), Color(0, 0, 0, 0.7), 1.5)
				Streaks.EMP:
					draw_arc(c, 5.0, 0, TAU, 16, col, 2.5)
	# people
	for q in game.all_players():
		if q == me or not q.alive or q.team != PH.Team.HUNTER or game.fight.foes(me, q):
			continue
		var c: Vector2 = to.call(q.global_position)
		var col: Color = PH.SIDE_COLORS[q.side] if q.side > 0 else UiTheme.FLUORO
		var ahead := Vector2(0, -7).rotated(yaw - float(q.head.global_rotation.y))
		draw_circle(c, 5.0, Color(0, 0, 0, 0.7))
		draw_circle(c, 3.8, col.lightened(0.25))
		draw_line(c, c + ahead, col.lightened(0.25), 2.0)
	for d: Array in st.foe_dots(me):
		var c: Vector2 = to.call(d[0])
		var a := clampf(float(d[1]), 0.0, 1.0)
		draw_circle(c, 5.5, Color(0, 0, 0, 0.6 * a))
		draw_circle(c, 4.3, Color(1.0, 0.22, 0.16, a))
	# a sweep of ours: a ring goes out with every ping
	if st.sweeping(me) and not jam:
		var since := Streaks.SWEEP_PING - st._ping_t
		if since < 0.9:
			draw_arc(mid, SIZE * 0.7 * since / 0.9, 0, TAU, 48, Color(0.4, 0.85, 1.0, 0.5 * (1.0 - since / 0.9)), 3.0)
	# ourselves: an arrow
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -9), mid + Vector2(7, 7), mid + Vector2(0, 3), mid + Vector2(-7, 7)]), Color(0, 0, 0, 0.7))
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -7), mid + Vector2(5.5, 5.5), mid + Vector2(0, 2), mid + Vector2(-5.5, 5.5)]), Color(1.0, 0.95, 0.55))
	if jam: # static
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_noise_t * 20.0)
		for i in 160:
			var p := Vector2(rng.randf() * SIZE, rng.randf() * SIZE)
			var g := rng.randf()
			draw_rect(Rect2(p, Vector2(rng.randf_range(4, 26), rng.randf_range(1, 3))), Color(g, g, g, 0.35))
		var f: Font = UiTheme.marker()
		if emp:
			draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE, SIZE)), Color(0.05, 0.07, 0.14, 0.55))
		var word := "NO SIGNAL" if emp else "JAMMED"
		var wc := Color(0.55, 0.7, 1.0, 0.6 + 0.4 * sin(_noise_t * 9.0)) if emp else Color(1.0, 0.5, 0.95, 0.6 + 0.4 * sin(_noise_t * 9.0))
		draw_string_outline(f, Vector2(0, SIZE * 0.5 + 8), word, HORIZONTAL_ALIGNMENT_CENTER, SIZE, 26, 6, Color(0, 0, 0, 0.8))
		draw_string(f, Vector2(0, SIZE * 0.5 + 8), word, HORIZONTAL_ALIGNMENT_CENTER, SIZE, 26, wc)
	elif st.sweeping(me):
		var f2: Font = UiTheme.body()
		draw_string_outline(f2, Vector2(8, SIZE - 10), Streaks.NAMES[Streaks.SWEEP].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.8))
		draw_string(f2, Vector2(8, SIZE - 10), Streaks.NAMES[Streaks.SWEEP].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.88, 1.0))
	draw_rect(r, Color(0.0, 0.0, 0.0, 0.85), false, 3.0)
	draw_rect(r.grow(-3.0), Color(0.86, 0.82, 0.72, 0.35), false, 1.0)
