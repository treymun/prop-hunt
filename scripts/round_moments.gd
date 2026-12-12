class_name RoundMoments
extends Node3D
## The staged moments of a round, on this screen only (1.22.0). Nothing here changes the game: the
## server's clock, scores and votes run on underneath.
##   Round end: the headline, then a camera at the best hiding place (and after it the others), with
##   the vote and the awards coming in one after another. The HUD asks `show_*()` what may be up yet.
##   Being found: `find_eye` picks the spot the kill camera films the breaking prop from.
##   Last Stand: the colour drains out of the world for a moment while falling rain, dust and smoke
##   hang in the air, then it floods back behind a golden ring.

const HEADLINE := 1.35 # s before the camera leaves for the best hiding place
const VOTE_AT := 2.6
const BEST_UNTIL := 4.3 # awards and recap (or the match results) from here; then the other places
const STOP_MIN := 1.3 # shortest look at each of the other places
const STOP_MAX := 2.4

var game: Node
var _spots: Array = [] # ranked, best first
var _t := -1.0 # seconds into the round end (-1 = no round end running)
var _cam: Camera3D
var _stop := -1 # the place the camera is at
var _stop_t := 0.0
var _stop_len := 0.0
var _look := Vector3.ZERO # what the camera looks at
var _dir := Vector3.BACK # from there to the camera
var _dist := 3.0
var _swing := 1.0
var _marks: Array = [] # [root, arrow, label, spot]
var _stand_in: Node3D
var _lamp: OmniLight3D
var _cut := 0.0 # the quick dip to dark at a cut


# ------------------------------------------------------------------ what the HUD may show

func running() -> bool:
	return _t >= 0.0


func _has_tour() -> bool:
	return not _spots.is_empty()


func show_headline() -> bool:
	return running() and _t < HEADLINE + 0.25


## The strip naming the hiding place on screen.
func show_caption() -> bool:
	return running() and _stop >= 0 and (_t < BEST_UNTIL or game.phase == PH.Phase.ROUND_OVER)


func caption_spot() -> Array:
	return _spots[_stop] if _stop >= 0 and _stop < _spots.size() else []


func caption_is_best() -> bool:
	return _stop == 0


func show_vote() -> bool:
	return not running() or _t >= (VOTE_AT if _has_tour() else HEADLINE)


func show_awards() -> bool:
	return not running() or _t >= (BEST_UNTIL if _has_tour() else HEADLINE + 0.4)


func dark() -> float:
	return clampf(_cut, 0.0, 1.0)


func letterbox() -> float:
	return 1.0 if running() and _stop >= 0 and _t < BEST_UNTIL else 0.0


# ------------------------------------------------------------------ round end

## The places everyone hid, from the server: [pos, disguise, player, survived, form, yaw, seconds
## hidden, hits taken, seconds a hunter stood close, peer id].
func begin(spots: Array) -> void:
	end()
	if Fx.off(): # nobody is watching this screen
		return
	_spots = spots.filter(func(s: Array) -> bool: return s.size() >= 10)
	_spots.sort_custom(func(a: Array, b: Array) -> bool: return worth(a) > worth(b))
	_t = 0.0
	var me: Node = game.local_player()
	if me:
		me.put_gun_away(true)
	for s: Array in _spots:
		_marks.append(_mark(s))


## How good a hiding place was: surviving counts most, then the time, then hunters standing right
## next to it without seeing it. The armed Last Stand prop was not hiding any more.
static func worth(s: Array) -> float:
	return (300.0 if bool(s[3]) else 0.0) + float(s[6]) + float(s[8]) * 4.0 - float(s[7]) * 6.0 \
		- (1000.0 if int(s[4]) < 0 else 0.0)


func end() -> void:
	for m: Array in _marks:
		(m[0] as Node3D).queue_free()
	_marks.clear()
	_drop_stand_in()
	_spots = []
	_stop = -1
	_cut = 0.0
	if _t < 0.0:
		return
	_t = -1.0
	var me: Node = game.local_player()
	if me:
		me.put_gun_away(false)
		if _cam and _cam.current:
			me.camera.make_current()
	if _cam:
		_cam.queue_free()
		_cam = null
	if _lamp:
		_lamp.queue_free()
		_lamp = null


func _process(delta: float) -> void:
	_cut = move_toward(_cut, 0.0, delta * 5.0)
	if _t < 0.0:
		return
	if game.phase != PH.Phase.ROUND_OVER and game.phase != PH.Phase.MATCH_OVER:
		if _t > 1.5 or game.phase == PH.Phase.LOBBY: # (the spots can arrive just before the phase does)
			end()
			return
	_t += delta
	for i in _marks.size():
		var arrow: Node3D = _marks[i][1]
		arrow.position.y = float(arrow.get_meta("y")) + sin(_t * 4.0 + i) * 0.06
		arrow.rotation.y += delta * 1.6
	if _has_tour() and _t >= HEADLINE:
		_tour(delta)


func _tour(delta: float) -> void:
	_stop_t += delta
	if _stop < 0:
		_go_to(0, BEST_UNTIL - HEADLINE)
	elif _stop_t >= _stop_len and _spots.size() > 1 and game.phase == PH.Phase.ROUND_OVER:
		var left := maxf(float(game.time_left), 0.0)
		var others := _spots.size() - 1
		if left > 0.8: # no new stop right before the lobby
			_go_to((_stop + 1) % _spots.size(), clampf(left / others, STOP_MIN, STOP_MAX))
	if _cam == null:
		return
	var s: Array = _spots[_stop]
	var who: Node3D = _live(s)
	if who != null:
		_look = _look.lerp(_middle(who.global_position, s), 1.0 - exp(-delta * 5.0))
	var f := _stop_t / maxf(_stop_len, 0.1)
	f = minf(f, 1.0) + maxf(f - 1.0, 0.0) * 0.35 # it drifts on slowly behind the match results
	var d := Basis(Vector3.UP, _swing * lerpf(-0.13, 0.13, f)) * _dir
	var far := _dist * lerpf(1.08, 0.94, f)
	var free := _free(get_world_3d().direct_space_state, _look, d, far + 0.2) - 0.2
	_cam.global_position = _look + d * clampf(free, 0.5, far)
	_cam.look_at(_look - Vector3.UP * far * 0.06, Vector3.UP) # a little low: the name strip is at the bottom
	if _lamp:
		_lamp.global_position = _look + d * minf(free, far) * 0.6 + Vector3.UP * 0.5


func _go_to(i: int, seconds: float) -> void:
	_stop = i
	_stop_t = 0.0
	_stop_len = seconds
	_cut = 1.0
	var me: Node = game.local_player()
	if _cam == null:
		var now := get_viewport().get_camera_3d()
		if now != null and now.has_meta("debug"): # --camera screenshots keep their own view
			return
		_cam = Camera3D.new()
		_cam.fov = 52.0
		_cam.near = 0.08
		add_child(_cam)
		if me:
			me.end_kill_cam()
			me.show_own_body()
		_cam.make_current()
		if game.night:
			_lamp = OmniLight3D.new() # a little help so a dark corner reads
			_lamp.light_color = Color(1.0, 0.9, 0.74)
			_lamp.light_energy = 0.28 if game.weather == PH.WEATHER_SNOW else 0.8 # snow throws it all back
			_lamp.omni_range = 5.0
			_lamp.shadow_enabled = false
			add_child(_lamp)
	_drop_stand_in()
	var s: Array = _spots[i]
	var who := _live(s)
	if who == null and int(s[4]) >= 0: # found: the disguise it was hiding as, back where it stood
		_stand_in = PropLibrary.make_visual(int(s[4]))
		add_child(_stand_in)
		_stand_in.global_position = s[0]
		_stand_in.rotation.y = float(s[5])
	_look = _middle(who.global_position if who != null else s[0], s)
	var size := _size(s)
	var eye := find_eye(get_world_3d().direct_space_state, _look,
		clampf(maxf(size.x, maxf(size.y, size.z)) * 2.0 + 0.9, 2.2, 5.0))
	_dir = eye[0]
	_dist = eye[1]
	_swing = -_swing
	for m: Array in _marks: # names only where this view can see them
		var at: Vector3 = (m[3] as Array)[0] + Vector3.UP * 0.6
		var from := _look + _dir * _dist
		(m[2] as Label3D).visible = m[3] != s and from.distance_to(at) < 16.0 \
			and get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(from, at + Vector3.UP * 0.6, PH.LAYER_WORLD)).is_empty()
	print("[PH] %s: hiding place %d of %d on screen (%s, %s)" % [Net.local_name, i + 1, _spots.size(), str(s[2]), str(s[1])])


func _drop_stand_in() -> void:
	if _stand_in != null:
		_stand_in.queue_free()
		_stand_in = null


## The player of this place if it survived and is still about: the camera follows it.
func _live(s: Array) -> Node3D:
	if not bool(s[3]):
		return null
	var p: Node = game.get_player(int(s[9]))
	return p as Node3D if p != null and p.alive else null


func _size(s: Array) -> Vector3:
	return PropLibrary.size(int(s[4])) if int(s[4]) >= 0 else Vector3(0.6, 1.8, 0.6)


func _middle(at: Vector3, s: Array) -> Vector3:
	return at + Vector3.UP * maxf(_size(s).y * 0.5, 0.22)


## A hiding place: a ring on the floor, an arrow over it and the name, seen through the walls.
func _mark(s: Array) -> Array:
	var root := Node3D.new()
	add_child(root)
	root.global_position = s[0]
	var col := PH.REVEAL_SURVIVED if bool(s[3]) else PH.REVEAL_FOUND
	var size := _size(s)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.disable_fog = true
	mat.albedo_color = Color(col, 0.75)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.outer_radius = maxf(size.x, size.z) * 0.5 + 0.28
	torus.inner_radius = torus.outer_radius - 0.05
	torus.rings = 40
	torus.ring_segments = 6
	ring.mesh = torus
	ring.scale.y = 0.3
	ring.position.y = 0.03
	var arrow := Node3D.new()
	arrow.position.y = size.y + 0.42
	arrow.set_meta("y", arrow.position.y)
	var head := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.17
	cone.bottom_radius = 0.0
	cone.height = 0.24
	cone.radial_segments = 4
	cone.rings = 1
	head.mesh = cone
	var tail := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.1, 0.22, 0.1)
	tail.mesh = bar
	tail.position.y = 0.23
	arrow.scale = Vector3.ONE * 0.7
	arrow.add_child(head)
	arrow.add_child(tail)
	for m: MeshInstance3D in [ring, head, tail]:
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	root.add_child(arrow)
	var label := Label3D.new()
	label.text = "%s\n%s" % [str(s[2]), str(s[1])]
	label.font = UiTheme.marker()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0009
	label.font_size = 40
	label.outline_size = 14
	label.modulate = col
	label.position.y = size.y + 1.05
	label.visible = false
	root.add_child(label)
	return [root, arrow, label, s]


# ------------------------------------------------------------------ where to film from

## Where to look at `center` from: [direction to the camera, distance]. It wants `want` metres of
## clear air at a comfortable height. With `foe` set it prefers a side from which that point is in
## the picture behind the subject too.
static func find_eye(space: PhysicsDirectSpaceState3D, center: Vector3, want: float, foe := Vector3.INF) -> Array:
	var best := -1.0
	var out := [Vector3(0.5, 0.6, 0.6).normalized(), 1.2]
	for e in [0.3, 0.55, 0.9]:
		for i in 16:
			var a := TAU * i / 16.0
			var dir := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
			var free := _free(space, center, dir, want + 0.25) - 0.25
			if free < 0.6:
				continue
			var d := minf(free, want)
			var eye := center + dir * d
			if not space.intersect_point(_point(eye)).is_empty():
				continue
			var score := d / want - absf(e - 0.45) * 0.35
			for side in [-0.35, 0.35]: # nothing half in the way either
				var off := Vector3(cos(a), 0, -sin(a)) * float(side)
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, center + off, PH.LAYER_WORLD)).is_empty():
					score += 0.12
			if foe != Vector3.INF:
				var view := (center - eye).normalized()
				var to_foe := foe - eye
				var angle := view.angle_to(to_foe.normalized())
				if angle < 0.75:
					score += 0.5 * (1.0 - angle / 0.75)
					if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, foe, PH.LAYER_WORLD)).is_empty():
						score += 0.8
			if score > best:
				best = score
				out = [dir, d]
	return out


static func _free(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * reach, PH.LAYER_WORLD))
	return reach if hit.is_empty() else from.distance_to(hit["position"])


static func _point(at: Vector3) -> PhysicsPointQueryParameters3D:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = at
	q.collision_mask = PH.LAYER_WORLD
	return q


# ------------------------------------------------------------------ Last Stand

## The last prop picks up the rifle. The moment is for the eyes only: everyone keeps moving, aiming
## and shooting at full speed; what hangs in the air is rain, snow, dust and smoke.
func last_stand() -> void:
	var slowed := []
	for kind in ["GPUParticles3D", "CPUParticles3D"]:
		for p in game.find_children("*", kind, true, false):
			slowed.append([weakref(p), p.speed_scale])
	_hang(slowed, 0.12)
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_method(func(v: float) -> void: _hang(slowed, v), 0.12, 1.0, 0.7)
	var me: Node = game.local_player()
	if me:
		me.breath_in()


static func _hang(slowed: Array, k: float) -> void:
	for s: Array in slowed:
		var p: Object = (s[0] as WeakRef).get_ref()
		if p != null:
			p.set("speed_scale", float(s[1]) * k)
