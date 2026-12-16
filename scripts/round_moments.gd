class_name RoundMoments
extends Node3D
## The staged moments of a round, on this screen only (1.22.0). Nothing here changes the game: the
## server's clock, scores and votes run on underneath.
##   Round end: the headline, then a camera at the best hiding place (and after it the others), then
##   the winners together, with the vote and the awards coming in at the sides. The HUD asks `show_*()`
##   what may be up yet.
##   Being found: `find_eye` picks the spot the kill camera films the breaking prop from.
##   Last Stand: the colour drains out of the world for a moment while falling rain, dust and smoke
##   hang in the air, then it floods back behind a golden ring.

const HEADLINE := 1.35 # s before the camera leaves for the best hiding place...
const DUEL_HEADLINE := 2.7 # ...and after a Last Stand: how it ended stands there to be read
const VOTE_AT := 2.6
const BEST_UNTIL := 4.3 # awards and recap (or the match results) from here; then the other places
const STOP_MIN := 1.3 # shortest look at each of the other places
const STOP_MAX := 2.4
const WINNERS_LAST := 3.0 # the last seconds before the lobby: everyone who won, side by side
const WINNERS_MAX := 7

var game: Node
var _spots: Array = [] # ranked, best first
var _slow: Tween # the last find's slow moment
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
var _crowd: Node3D # the winners' shot
var _winners: Array = [] # [node, floor height, phase, is it a disguise?]
var _sent_off: Array[WeakRef] = [] # players not drawn while the winners have their picture taken
var _winner_names := PackedStringArray()
var _played := false # this round's play of the round has been shown
var _tried := false # (no room for that shot: the tour goes on)
var _film_only := false # (1.32.0) a shooter game: only the play of the match, then the results
var _fly: Array = [] # (1.33.0) the end of a Zombies game on a map made for it: the camera glides over it behind the results ([from, to, look] each)
var _fly_t := 0.0
var _fly_i := -1
const FLY_LEG := 7.0 # s over each


# ------------------------------------------------------------------ what the HUD may show

func running() -> bool:
	return _t >= 0.0


func head_time() -> float:
	return HEADLINE if game.duel.result.is_empty() else DUEL_HEADLINE


## A camera of ours has the screen (the tour, the winners, the play of the round): it puts up its own names.
func filming() -> bool:
	return (_cam != null and _cam.current) or playing()


func _has_tour() -> bool:
	return not _spots.is_empty()


func show_headline() -> bool:
	return running() and _t < head_time() + 0.25 and not playing() and not _played


## The play of the round is on (the clock of the round end stands still meanwhile).
func playing() -> bool:
	return game.play.playing()


func play_card() -> Array:
	return game.play.card()


## The strip naming the hiding place on screen.
func show_caption() -> bool:
	return running() and (playing() or (_stop >= 0 and (_t < BEST_UNTIL or game.phase == PH.Phase.ROUND_OVER)))


## The winners are on screen: their names (empty before that).
func winners() -> PackedStringArray:
	return _winner_names


func caption_spot() -> Array:
	return _spots[_stop] if _stop >= 0 and _stop < _spots.size() else []


func caption_is_best() -> bool:
	return _stop == 0


func show_vote() -> bool:
	return not running() or not playing() and _t >= (VOTE_AT if _has_tour() and not _played else head_time())


func show_awards() -> bool:
	if _played and game.phase == PH.Phase.ROUND_OVER: # (the film showed the best of it: no long look at one place first)
		return not playing() and _t >= head_time() + 0.8
	return not running() or not playing() and _t >= (BEST_UNTIL if _has_tour() else head_time() + 0.4)


func dark() -> float:
	return clampf(game.play.dark() if playing() else _cut, 0.0, 1.0)


func letterbox() -> float:
	return 1.0 if running() and (playing() or (_stop >= 0 and _t < BEST_UNTIL)) else 0.0


# ------------------------------------------------------------------ round end

## The places everyone hid, from the server: [pos, disguise, player, survived, form, yaw, seconds
## hidden, hits taken, seconds a hunter stood close, peer id].
func begin(spots: Array, film_only := false) -> void:
	end()
	if Fx.off(): # nobody is watching this screen
		return
	_film_only = film_only
	_fly = HordePlan.kit(game.map_id).get("fly", []) if film_only and game.fight.mode == PH.Mode.ZOMBIES else []
	_fly_t = 0.0
	_fly_i = -1
	_spots = spots.filter(func(s: Array) -> bool: return s.size() >= 10)
	_spots.sort_custom(func(a: Array, b: Array) -> bool: return worth(a) > worth(b))
	_t = 0.0
	if Time.get_ticks_msec() - HunterBody.last_fall < 700:
		_last_fall()
	var me: Node = game.local_player()
	if me:
		me.put_gun_away(true)
	for s: Array in _spots:
		_marks.append(_mark(s))


## The round ended with somebody going down: that fall, the pieces and the smoke run slowly for a moment.
## Looks only, on this screen; nothing in the game itself slows down.
func _last_fall() -> void:
	var slowed := _particles()
	if _slow:
		_slow.kill()
	_slow = create_tween()
	_slow.tween_method(func(v: float) -> void:
		HunterBody.pace = v
		_hang(slowed, v), 0.22, 0.3, 0.8)
	_slow.tween_method(func(v: float) -> void:
		HunterBody.pace = v
		_hang(slowed, v), 0.3, 1.0, 0.5)
	print("[PH] %s: the last find, in slow motion" % Net.local_name)


## How good a hiding place was: surviving counts most, then the time, then hunters standing right
## next to it without seeing it. The armed Last Stand prop was not hiding any more.
static func worth(s: Array) -> float:
	return (300.0 if bool(s[3]) else 0.0) + float(s[6]) + float(s[8]) * 4.0 - float(s[7]) * 6.0 \
		- (1000.0 if int(s[4]) < 0 else 0.0)


func _exit_tree() -> void:
	HunterBody.pace = 1.0 # (shared by every game this program plays)


func end() -> void:
	for m: Array in _marks:
		(m[0] as Node3D).queue_free()
	_marks.clear()
	_drop_stand_in()
	_drop_crowd()
	_spots = []
	_fly = []
	_fly_i = -1
	_stop = -1
	_cut = 0.0
	if _slow:
		_slow.kill()
		_slow = null
	HunterBody.pace = 1.0
	game.play.stop()
	_played = false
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
	if playing():
		if not game.play.step(delta):
			for m: Array in _marks:
				(m[0] as Node3D).visible = true
			if _film_only and _fly.is_empty():
				end()
		return
	if _film_only and not _fly.is_empty() and _t >= head_time(): # (1.33.0) the fly-over behind the results
		_t += delta
		_fly_over(delta)
		return
	if _film_only and (_played or _t > head_time() + 1.5): # (no film came: the results have the screen)
		end()
		return
	_t += delta
	if _t >= head_time() and not _played and game.play.waiting():
		_played = true
		_t = head_time()
		for m: Array in _marks:
			(m[0] as Node3D).visible = false
		game.play.start()
		return
	for i in _marks.size():
		var arrow: Node3D = _marks[i][1]
		arrow.position.y = float(arrow.get_meta("y")) + sin(_t * 4.0 + i) * 0.06
		arrow.rotation.y += delta * 1.6
	if _has_tour() and _t >= head_time():
		_tour(delta)


func _tour(delta: float) -> void:
	_stop_t += delta
	if _stop >= 0 and not _tried and game.phase == PH.Phase.ROUND_OVER and float(game.time_left) <= WINNERS_LAST:
		_tried = true
		_show_winners()
	if _crowd != null:
		_film_winners(delta)
		return
	if _stop < 0:
		_go_to(0, BEST_UNTIL - head_time())
	elif _stop_t >= _stop_len and _spots.size() > 1 and game.phase == PH.Phase.ROUND_OVER:
		var left := maxf(float(game.time_left), 0.0)
		var others := _spots.size() - 1
		if left > 0.8: # no new stop right before the lobby
			_go_to((_stop + 1) % _spots.size(), clampf(left / others, STOP_MIN, STOP_MAX))
	if _cam == null:
		return
	for m: Array in _marks: # a survivor may walk on: its ring goes along
		var alive := _live(m[3])
		if alive != null:
			(m[0] as Node3D).global_position = alive.global_position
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


## (1.33.0) The end of a Zombies game: slow glides over the map's places, a dip to dark between them, while the results are read.
func _fly_over(delta: float) -> void:
	_fly_t += delta
	var i := int(_fly_t / FLY_LEG) % _fly.size()
	var f := smoothstep(0.0, 1.0, fmod(_fly_t, FLY_LEG) / FLY_LEG)
	if _cam == null:
		var now := get_viewport().get_camera_3d()
		if now != null and now.has_meta("debug"): # --camera screenshots keep their own view
			return
		_cam = Camera3D.new()
		_cam.fov = 58.0
		_cam.near = 0.08
		add_child(_cam)
		var me: Node = game.local_player()
		if me:
			me.end_kill_cam()
			me.show_own_body()
		_cam.make_current()
	if i != _fly_i:
		_fly_i = i
		_cut = 1.0
	var leg: Array = _fly[i]
	_cam.global_position = (leg[0] as Vector3).lerp(leg[1], f)
	_cam.look_at(leg[2], Vector3.UP)
	if fmod(_fly_t, FLY_LEG) > FLY_LEG - 0.25: # dark again just before the cut
		_cut = maxf(_cut, (fmod(_fly_t, FLY_LEG) - (FLY_LEG - 0.25)) / 0.25)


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
		_stand_in = PropLibrary.make_visual(int(s[4]), game.tin_label(int(s[9]), int(s[4])))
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


# ------------------------------------------------------------------ the winners

## Everyone who won, side by side in a clear spot: the props still in their disguises, or the hunters.
func _show_winners() -> void:
	if _cam == null or str(game.status_text).to_lower().contains("void"):
		return
	var list: Array = [] # [form (-1 = the Last Stand sniper, -2 = a hunter), name, look (a tin: its label), width]
	for s: Array in _spots:
		if bool(s[3]):
			var size := _size(s)
			list.append([maxi(int(s[4]), -1), str(s[2]), game.tin_label(int(s[9]), int(s[4])), maxf(maxf(size.x, size.z), 0.7), int(s[9])])
	if list.is_empty():
		var found := _spots.map(func(s: Array) -> int: return int(s[9])) # (a found prop that hunts on did not win)
		for p: Node in game.all_players():
			if p.team == PH.Team.HUNTER and not found.has(p.peer_id):
				list.append([-2, str(p.display_name), int(p.look), 0.95, p.peer_id])
	list = list.slice(0, WINNERS_MAX)
	var place: Array = []
	while not list.is_empty():
		place = _clear_place(_row_width(list))
		if not place.is_empty():
			break
		list.pop_back()
	if list.is_empty():
		return
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	var line: Array = [] # the small ones outside, the biggest in the middle
	for i in list.size():
		line.insert((i + 1) / 2, list[i])
	_crowd = Node3D.new()
	add_child(_crowd)
	_crowd.global_position = place[0]
	_crowd.rotation.y = place[1] # local +Z towards the camera
	var wide := _row_width(line)
	var x := -wide * 0.5
	for w: Array in line:
		x += float(w[3]) * 0.5
		var who: Node3D
		var top := 1.85
		if int(w[0]) >= 0:
			who = PropLibrary.make_visual(int(w[0]), int(w[2]))
			top = PropLibrary.size(int(w[0])).y
		elif int(w[0]) == -1:
			who = PropLibrary.make_laststand_visual()
		else:
			who = PropLibrary.make_hunter_visual(int(w[2]), -1)
		_crowd.add_child(who)
		var player: Node = game.get_player(int(w[4]))
		if player != null and who is HunterBody:
			(who as HunterBody).dress_up(player.wear)
		elif player != null:
			var hat := Hats.for_prop(who, int(w[0]), Progress.hat_in(player.wear))
			if hat:
				who.add_child(hat)
		who.position = Vector3(x, 0, 0)
		who.rotation.y = PI
		if who is HunterBody:
			(who as HunterBody).floor_over = MapBuilder.floor_over(who.global_position)
		_winners.append([who, 0.0, _winners.size() * 0.9, int(w[0]) >= 0])
		var label := Label3D.new()
		label.text = str(w[1])
		label.font = UiTheme.marker()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = 0.0008
		label.font_size = 44
		label.outline_size = 14
		label.modulate = PH.REVEAL_SURVIVED if int(w[0]) >= -1 else Color(1.0, 0.82, 0.4)
		label.position = Vector3(x, top + 0.34, 0)
		_crowd.add_child(label)
		_winner_names.append(str(w[1]))
		x += float(w[3]) * 0.5 + GAP
	MomentCards.confetti(_crowd, Vector3(0, 3.0, 0.3), Vector3(wide * 0.5 + 0.8, 0.1, 0.8))
	for p: Node in game.all_players(): # nobody stands behind their own picture
		if p.visible:
			p.visible = false
			_sent_off.append(weakref(p))
	_drop_stand_in()
	_cut = 1.0
	_stop_t = 0.0
	var tall := line.any(func(w: Array) -> bool: return int(w[0]) < 0 or PropLibrary.size(int(w[0])).y > 1.4)
	_look = (place[0] as Vector3) + Vector3.UP * (0.84 if tall else 0.72) # (the name strip covers the bottom of the picture)
	if tall: # room for the name between the head and the round's bar at the top
		_cam.fov = 62.0
	_dir = Basis(Vector3.UP, place[1]) * Vector3(0, 0.10 if tall else 0.16, 1).normalized()
	_dist = place[2]
	_cam.h_offset = _dist * 0.07 # the vote takes more of the right side than the awards of the left
	for m: Array in _marks:
		(m[0] as Node3D).visible = false
	if _lamp:
		_lamp.global_position = _look + _dir * _dist * 0.6 + Vector3.UP * 0.6
		_lamp.omni_range = _dist * 2.0
	print("[PH] %s: winners on screen (%s)" % [Net.local_name, ", ".join(_winner_names)])


const GAP := 0.32


static func _row_width(list: Array) -> float:
	var w := -GAP
	for e: Array in list:
		w += float(e[3]) + GAP
	return w


func _film_winners(delta: float) -> void:
	var f := minf(_stop_t / WINNERS_LAST, 1.0) # (then it stands still: it must not drive into them)
	var d := Basis(Vector3.UP, lerpf(0.1, -0.06, f)) * _dir
	_cam.global_position = _look + d * _dist * lerpf(1.0, 0.95 if _cam.fov > 60.0 else 0.9, f)
	_cam.look_at(_look, Vector3.UP)
	for w: Array in _winners:
		var who: Node3D = w[0]
		if bool(w[3]): # a disguise hops and wiggles
			var t := _stop_t * 5.6 + float(w[2])
			who.position.y = absf(sin(t)) * 0.16
			who.rotation = Vector3(0, PI + sin(t * 0.5) * 0.3, sin(t) * 0.07)
		else:
			var b := who as HunterBody
			b.cheer = true
			b.step(minf(delta, 0.05), Vector3.ZERO, false, 0.0, b.global_rotation.y, false)


func _drop_crowd() -> void:
	for r: WeakRef in _sent_off:
		if r.get_ref() != null:
			r.get_ref().visible = true
	_sent_off.clear()
	if _crowd != null:
		_crowd.queue_free()
		_crowd = null
	_winners.clear()
	_winner_names = PackedStringArray()
	_tried = false


## Clear floor for a row this wide, with room for a camera in front of it, as near the best hiding
## place as it gets: [middle on the floor, yaw towards the camera, distance]. Empty = none found.
func _clear_place(wide: float) -> Array:
	var space := get_world_3d().direct_space_state
	var near: Vector3 = _spots[0][0]
	var tries: Array = []
	for r: Array in MapBuilder._def(game.map_id).get("room_names", []):
		var rect: Rect2 = r[0]
		if rect.get_area() > 2000.0: # the grounds: only round the hiding place
			rect = Rect2(Vector2(near.x, near.z) - Vector2(12, 12), Vector2(24, 24)).intersection(rect)
		for fx in [0.25, 0.5, 0.75]:
			for fz in [0.25, 0.5, 0.75]:
				var at := rect.position + rect.size * Vector2(fx, fz)
				tries.append(Vector3(at.x, maxf(float(r[2]), 0.0), at.y))
	tries.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(near) < b.distance_squared_to(near))
	var need := maxf((wide * 0.5 + 0.35) / (tan(deg_to_rad(_cam.fov * 0.5)) * 1.78 * 0.55), 3.3)
	var box := BoxShape3D.new()
	box.size = Vector3(wide + 0.3, 1.9, 1.1)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = PH.LAYER_WORLD | PH.LAYER_PLAYERS | PH.LAYER_SHOTS
	var best := -INF
	var out: Array = []
	for t: Vector3 in tries.slice(0, 90):
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(t + Vector3.UP * 1.4, t + Vector3.DOWN * 0.5, PH.LAYER_WORLD))
		if hit.is_empty() or (hit["position"] as Vector3).y > t.y + 0.3:
			continue
		var at: Vector3 = hit["position"]
		for i in 8:
			var yaw := TAU * i / 8.0
			var turn := Basis(Vector3.UP, yaw)
			q.transform = Transform3D(turn, at + Vector3.UP * 1.06)
			if not space.intersect_shape(q, 1).is_empty():
				continue
			var eye := at + Vector3.UP * (1.0 + need * 0.16) + turn.z * need
			var fine := space.intersect_point(_point(eye)).is_empty()
			for side in [-0.5, 0.0, 0.5]:
				for h in [0.35, 1.6]:
					var p := at + turn.x * wide * float(side) + Vector3.UP * float(h)
					fine = fine and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p, q.collision_mask)).is_empty()
				var foot := at + turn.x * wide * float(side) # the same floor all along
				var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.5, foot + Vector3.DOWN * 0.1, PH.LAYER_WORLD))
				fine = fine and not under.is_empty() and absf((under["position"] as Vector3).y - at.y) < 0.04
			if not fine:
				continue
			# an open room reads best: air behind them, and nothing close beside the camera
			var score := minf(_free(space, at + Vector3.UP * 1.2, -turn.z, 8.0), 8.0) * 0.5 - at.distance_to(near) * 0.04
			for side in [-1.0, 1.0]:
				score += _free(space, eye, (turn.x * float(side) * 0.75 - turn.z).normalized(), 5.0) * 0.4
				score += _free(space, eye + Vector3.DOWN * 0.6, (turn.x * float(side) * 0.4 - turn.z).normalized(), 3.0) * 0.5
			if score > best:
				best = score
				out = [at, yaw, need]
	return out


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
			score -= (1.0 - clear_view(space, eye, center, d * 0.7)) * 1.6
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


## How much of the picture has nothing in it closer than `near` (0 to 1). The line to the middle of the picture can be
## free while a door frame or a pillar beside it fills half the screen.
static func clear_view(space: PhysicsDirectSpaceState3D, eye: Vector3, aim: Vector3, near: float) -> float:
	var dir := (aim - eye).normalized()
	if absf(dir.y) > 0.97:
		return 1.0
	var b := Basis.looking_at(dir)
	var open := 0
	for x: float in [-0.7, -0.42, -0.18, 0.18, 0.42, 0.7]:
		for y: float in [-0.2, 0.05, 0.3]:
			if _free(space, eye, (b * Vector3(x, y, -1.0)).normalized(), near) >= near:
				open += 1
	return open / 18.0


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
	var slowed := _particles()
	_hang(slowed, 0.12)
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_method(func(v: float) -> void: _hang(slowed, v), 0.12, 1.0, 0.7)
	var me: Node = game.local_player()
	if me:
		me.breath_in()


## Everything that falls or drifts right now: [it, its speed]. (A group: looking through the whole map for them took 10 ms.)
func _particles() -> Array:
	var out := []
	for p in get_tree().get_nodes_in_group("drifts"):
		out.append([weakref(p), p.speed_scale])
	return out


static func _hang(slowed: Array, k: float) -> void:
	for s: Array in slowed:
		var p: Object = (s[0] as WeakRef).get_ref()
		if p != null:
			p.set("speed_scale", float(s[1]) * k)
