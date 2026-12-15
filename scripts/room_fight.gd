class_name RoomFight
extends Node3D
## Hold the Room (1.30.0): one room of the map is marked; the side that stands in it alone scores a point a second. After a
## while it is another room's turn. Server decides, every screen draws the glowing edge on the floor. A child of Firefight.

const GOAL := 120
const TIME := 540.0
const STAY := 45.0 # s one room lasts
const SOON := 8.0 # s before the change: the next one is named
const CONTESTED_AGAIN := 5000 # ms (1.32.0): "Contested!" at most this often
const HILL_KILL := 50 # (1.32.0) points for a kill in the marked room, or from it
const PART := 1000 # (1.32.0) a big room is two places: spot = room + PART * half (1 or 2), see rect()
const NO_THE := ["Reception", "Produce", "Checkout", "Customer service"]
const SYNCED := ["Fight/Room:spot", "Fight/Room:next", "Fight/Room:holder", "Fight/Room:fought", "Fight/Room:left"]

var fight: Firefight
var spot := -1: # synced: which of the map's rooms (index into its room names), -1 = none
	set(v):
		if v == spot:
			return
		spot = v
		_draw()
var next := -1 # synced, shortly before the change
var holder := 0: # synced: the side that is alone in it
	set(v):
		holder = v
		_paint()
var fought := false: # synced: both sides are in it
	set(v):
		fought = v
		_paint()
var left := 0 # synced: s until it moves

var _order: Array = []
var _clock := 0.0
var _gain := 0.0
var _said := 0 # side of the last "holds it" line
var _contested_ms := 0
var _edge: Node3D
var _mat: ShaderMaterial


func begin() -> void:
	_order = rooms(fight.game.map_id)
	_order.shuffle()
	holder = 0
	fought = false
	_gain = 0.0
	_move()


func stop() -> void:
	spot = -1
	next = -1
	holder = 0
	fought = false
	left = 0


## The places of a map that are worth fighting over: big enough for a few people, not a whole yard. 1.32.0: each name
## once (no three copies of the same back alley), no alleys, and a big hall (the main aisles, the cubicle farm) is two
## places, one half each.
static func rooms(map_id: int) -> Array:
	var out: Array = []
	var names: Array = MapBuilder._def(map_id)["room_names"]
	var spots := NavBook.spots(map_id)
	var seen := {}
	for i in names.size():
		var r: Rect2 = names[i][0]
		var area := r.get_area()
		var name := str(names[i][1])
		if seen.has(name) or name.to_lower().contains("alley") or area < 26.0 or minf(r.size.x, r.size.y) < 4.0:
			continue
		var tries: Array = [i] if area <= 420.0 else ([i + PART, i + 2 * PART] if area <= 1400.0 and minf(r.size.x, r.size.y) >= 8.0 else [])
		for s: int in tries:
			var n := 0
			for at in spots:
				if inside(map_id, s, at):
					n += 1
			if n >= (2 if rect(map_id, s).get_area() < 60.0 else 3):
				out.append(s)
				seen[name] = true
	return out


## The floor of a place (see PART): the room, or one half of it along its long side.
static func rect(map_id: int, s: int) -> Rect2:
	var names: Array = MapBuilder._def(map_id)["room_names"]
	var i := s % PART
	if s < 0 or i >= names.size():
		return Rect2()
	var r: Rect2 = names[i][0]
	var half := s / PART
	if half == 0:
		return r
	if r.size.x >= r.size.y:
		return Rect2(r.position + Vector2(r.size.x * 0.5 * (half - 1), 0), Vector2(r.size.x * 0.5, r.size.y))
	return Rect2(r.position + Vector2(0, r.size.y * 0.5 * (half - 1)), Vector2(r.size.x, r.size.y * 0.5))


## Is `at` (feet, or a metre up) in place `s` (and not in a smaller room within it)?
static func inside(map_id: int, s: int, at: Vector3) -> bool:
	var names: Array = MapBuilder._def(map_id)["room_names"]
	if s < 0 or s % PART >= names.size():
		return false
	return MapBuilder.room_at(map_id, at) == str(names[s % PART][1]) and rect(map_id, s).has_point(Vector2(at.x, at.z))


static func title(map_id: int, s: int) -> String:
	var names: Array = MapBuilder._def(map_id)["room_names"]
	if s < 0 or s % PART >= names.size():
		return ""
	var t := str(names[s % PART][1])
	var half := s / PART
	if half > 0:
		var r: Rect2 = names[s % PART][0]
		t += ", %s end" % (["west", "east"] if r.size.x >= r.size.y else ["north", "south"])[half - 1]
	return t


## "Hold the Storage room!", but "Hold Reception!" and "Hold Classroom A!".
static func order(map_id: int, s: int) -> String:
	var t := title(map_id, s)
	var bare := NO_THE.has(t.split(",")[0]) or t.split(",")[0].right(2).begins_with(" ")
	return "Hold %s%s!" % ["" if bare else "the ", t]


## The middle of the marked room, for the sign on the screen and for bots.
func middle(i := -2) -> Vector3:
	var names: Array = MapBuilder._def(fight.game.map_id)["room_names"]
	i = spot if i == -2 else i
	if i < 0 or i % PART >= names.size():
		return Vector3.ZERO
	var c := rect(fight.game.map_id, i).get_center()
	var low := 0.0
	for at in NavBook.spots(fight.game.map_id):
		if inside(fight.game.map_id, i, at):
			low = at.y - 1.0
			break
	return Vector3(c.x, low, c.y)


## How good a place to come back is: a run away from the room, never in it.
func spawn_worth(_p: Node, at: Vector3) -> float:
	var d := at.distance_to(middle())
	return -30.0 if d < 9.0 else -absf(d - 20.0) * 0.5


func tick(delta: float) -> void:
	var game: Node = fight.game
	if not fought: # (1.32.0) a fight over it holds the clock: it does not move away mid-brawl
		_clock -= delta
	left = ceili(maxf(_clock, 0.0))
	if _clock <= SOON and next < 0:
		next = _order[0]
	if _clock <= 0.0:
		_move()
	var n := [0, 0, 0]
	for p in game.all_players():
		if p.alive and p.side > 0 and inside(game.map_id, spot, p.global_position + Vector3.UP * 0.3):
			n[p.side] += 1
	var both: bool = n[PH.RED] > 0 and n[PH.BLUE] > 0
	var side := 0 if both or n[PH.RED] + n[PH.BLUE] == 0 else (PH.RED if n[PH.RED] > 0 else PH.BLUE)
	if both and not fought and Time.get_ticks_msec() >= _contested_ms:
		_contested_ms = Time.get_ticks_msec() + CONTESTED_AGAIN
		fight._call.rpc("vo_contested", "")
	if both != fought:
		fought = both
	if side != holder:
		holder = side
		_gain = 0.0
		if side > 0 and side != _said:
			_said = side
			_taken.rpc(side)
	if side == 0:
		return
	_gain += delta
	if _gain < 1.0:
		return
	_gain -= 1.0
	if side == PH.RED:
		fight.red += 1
	else:
		fight.blue += 1
	for p in game.all_players():
		if p.alive and p.side == side and inside(game.map_id, spot, p.global_position + Vector3.UP * 0.3):
			p.score += 5
			fight.work[p.peer_id] = int(fight.work.get(p.peer_id, 0)) + (Progress.XP_HELD if fight.red + fight.blue > 0 and (fight.red + fight.blue) % 4 == 0 else 0)
	var top := maxi(fight.red, fight.blue)
	if not fight._nearly and top >= fight.goal - 15 and top < fight.goal and fight.goal > 30:
		fight._nearly = true
		fight._call.rpc("vo_nearly", "")
	if top >= fight.goal:
		fight.finish(side, 0)


func _move() -> void:
	var first := spot < 0
	var was := spot
	spot = _order.pop_front()
	if was >= 0:
		_order.append(was)
	elif _order.is_empty():
		_order.append(spot)
	next = -1
	_clock = float(fight.game.rule("stay"))
	left = ceili(_clock)
	holder = 0
	fought = false
	_said = 0
	print("[PH] hold the room: %s" % title(fight.game.map_id, spot))
	fight._call.rpc("" if first else "vo_moved", order(fight.game.map_id, spot))


@rpc("authority", "call_local", "reliable")
func _taken(side: int) -> void:
	var me: Node = fight.game.local_player()
	if me != null:
		Sfx.play_ui(fight.game, "objective" if me.side == side else "objective_moved", -6.0)


func signs(me: Node) -> Array:
	if spot < 0:
		return []
	var ours: bool = me.side > 0 and me.side == holder
	var sub := "both sides!" if fought else ("free" if holder == 0 else ("held" if ours else "theirs"))
	var out := [{"at": middle() + Vector3.UP * 1.7, "text": title(fight.game.map_id, spot), "color": color().darkened(0.25), "busy": fought, "letter": "!" if not ours else "+",
		"sub": sub + ("  ·  moves in %d" % left if left <= 15 else "")}]
	if next >= 0:
		out.append({"at": middle(next) + Vector3.UP * 1.7, "text": "Next: " + title(fight.game.map_id, next), "color": Color(0.35, 0.33, 0.3), "letter": ">"})
	return out


# ------------------------------------------------------------------ the glowing edge

const EDGE := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 tint = vec3(1.0);
uniform float busy = 0.0;
void fragment() {
	float up = 1.0 - UV.y;
	float wave = 0.75 + 0.25 * sin(UV.x * 5.0 - TIME * (2.0 + busy * 7.0));
	float a = pow(1.0 - up, 2.2) * 0.75 * wave + smoothstep(0.93, 1.0, UV.y) * 0.9;
	ALBEDO = tint;
	ALPHA = a * 0.8;
}"


func _draw() -> void:
	if _edge != null:
		_edge.queue_free()
		_edge = null
	if spot < 0 or DisplayServer.get_name() == "headless" or fight == null or fight.game == null:
		return
	var r: Rect2 = rect(fight.game.map_id, spot)
	var y := middle().y
	_mat = ShaderMaterial.new()
	_mat.shader = Fx.shader("room_edge", EDGE)
	_edge = Node3D.new()
	add_child(_edge)
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	var inset := r.get_center()
	for i in 4:
		var a2: Vector2 = c[i]
		var b2: Vector2 = c[(i + 1) % 4]
		a2 = a2.move_toward(inset, 0.16)
		b2 = b2.move_toward(inset, 0.16)
		var a := Vector3(a2.x, y + 0.02, a2.y)
		var b := Vector3(b2.x, y + 0.02, b2.y)
		var l := a.distance_to(b)
		var up := Vector3.UP * 1.1
		for v: Array in [[a, run, 1.0], [b, run + l, 1.0], [b + up, run + l, 0.0], [a, run, 1.0], [b + up, run + l, 0.0], [a + up, run, 0.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
		run += l
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.add_child(mi)
	_paint()


func color() -> Color:
	return Color(1.0, 0.78, 0.22) if fought else ([Color(0.95, 0.93, 0.85), Color(1.0, 0.22, 0.14), Color(0.22, 0.5, 1.0)][clampi(holder, 0, 2)])


func _paint() -> void:
	if _mat == null or _edge == null:
		return
	var c := color()
	_mat.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("busy", 1.0 if fought else 0.0)
