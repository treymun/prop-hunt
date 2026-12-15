class_name PlayOfRound
extends Node3D
## Play of the round (1.24.0): a short film of the best moment, shown right after the headline.
##   The server only picks the moment (`note_*` while the round runs, `choose` when it ends) and says which
##   it was. Every screen films it by itself: it has kept where everybody was, twenty times a second, and
##   plays that back with stand-ins while the real players are out of the picture.
##   Looks only: nobody is moved, no score changes. The round end lasts that much longer (`length`), so the
##   map vote has the same time as ever. RoundMoments starts it, MomentCards names it.
##   1.32.0: the shooter games have one too, the play of the match (kills in a row, long shots, a last one alive
##   who wins it, a defuse); Zombies not (the zombies are not recorded).

const EVERY := 0.05 # s between two recorded places
const SLOW := 0.3 # how fast time runs at the moment itself
## kind -> [s before, slow from, slow to (both round the moment), s after, when the second camera takes over (-1 = only that one)]
const SHOTS := {
	"snipe": [2.2, -0.28, 0.25, 0.8, -0.3],
	"find": [2.1, -0.22, 0.25, 0.8, -0.4],
	"double": [2.6, -0.22, 0.25, 0.8, -0.4],
	"grenade": [1.9, -0.12, 0.3, 0.8, -1.0],
	"escape": [1.3, -0.1, 0.15, 2.6, -99.0],
	"close": [3.6, 0.0, 0.0, 0.7, -99.0],
	"lure": [1.8, -0.12, 0.2, 1.2, -99.0],
	"oops": [1.9, -0.2, 0.3, 0.8, -99.0],
	"clutch": [2.4, -0.22, 0.25, 0.9, -0.4],
	"defuse": [3.0, -0.15, 0.2, 1.4, -99.0],
}


## Where one player was all round long.
class Track:
	var who := "" # its name: the player may have left by the time the film runs
	var from := 0 # the frame it starts at
	var pos := PackedVector3Array()
	var look := PackedVector2Array() # pitch of the head, heading of the model
	var what := PackedInt32Array() # see _code


class Actor:
	var root: Node3D
	var code := -1
	var anim: PropAnim
	var body: HunterBody
	var was := Vector3.INF
	var yaw := 0.0
	var gone := false


var game: Node

var _picks: Array = [] # server: [worth, kind, ms, star, foe, place, line, name]
var _hurt := {} # server: prop -> [share of health left, ms, hunter, health left]
var _near := {} # server: prop -> [since ms, last ms, hunter]
var _finds: Array = [] # server: [ms, hunter, victim's name]

var _times := PackedFloat32Array() # recorded
var _tracks := {} # peer id -> Track
var _events: Array = [] # [time, what, ...]
var _began := 0
var _due := 0.0

var _film := {} # the play to show: kind, at (its time in the recording), star, foe, place, name, line, len
var _now := -1.0 # where in the recording the film is
var _end := 0.0
var _actors := {}
var _next_event := 0
var _cam: Camera3D
var _lamp: OmniLight3D
var _aim := Vector3.ZERO
var _eye := Vector3.ZERO
var _dir := Vector3.BACK
var _dist := 3.0
var _second := false
var _over := Vector3(0.62, 0.22, 1.9) # where the camera sits behind the shoulder
var _ran := 0.0 # s the film has run
var _cut := 0.0
var _shots := 0


# ------------------------------------------------------------------ server: which moment

func reset() -> void:
	_picks.clear()
	_hurt.clear()
	_near.clear()
	_finds.clear()


func _pick(worth: float, kind: String, star: Node, foe: int, place: Vector3, line: String) -> void:
	_picks.append([worth, kind, Time.get_ticks_msec(), star.peer_id, foe, place, line, str(star.display_name)])


## `how`: "AK-47", "shotgun", "grenade" or "rifle".
func note_kill(star: Node, victim: Node, how: String) -> void:
	if star == null or star == victim:
		return
	game.duel.note_kill(star, victim)
	var now := Time.get_ticks_msec()
	var at: Vector3 = victim.global_position
	var far := at.distance_to(star.global_position)
	if how == "rifle":
		_pick(62.0 + minf(far, 40.0) * 0.5, "snipe", star, victim.peer_id, at, "sniped %s from %d m" % [victim.display_name, roundi(far)])
		return
	if victim.armed: # the end of a duel beats any other find
		_pick(66.0 + minf(far, 40.0) * 0.5, "find", star, victim.peer_id, at, "got the sniper from %d m" % roundi(far))
		return
	var mine := _finds.filter(func(f: Array) -> bool: return f[1] == star.peer_id and now - int(f[0]) < 7000)
	_finds.append([now, star.peer_id, str(victim.display_name)])
	var what := "%s (a %s)" % [victim.display_name, victim.form_name()]
	if mine.size() >= 1:
		var n := mine.size() + 1
		var secs := maxi(ceili((now - int(mine[0][0])) / 1000.0), 1)
		var one_bang: bool = how == "grenade" and now - int(mine[0][0]) < 300
		_pick(70.0 + 14.0 * (n - 2) + (8.0 if one_bang else 0.0), "grenade" if one_bang else "double", star, victim.peer_id, at,
			("blew up %d props with one grenade" % n) if one_bang else "found %d props in %s" % [n, PH.plural(secs, "second")])
	elif how == "grenade":
		_pick(55.0, "grenade", star, victim.peer_id, at, "blew up %s" % what)
	else:
		_pick(24.0 + minf(far, 30.0) * 0.4, "find", star, victim.peer_id, at, "found %s with the %s" % [what, how])


## (1.32.0) A kill in a shooter game: kills close together, long shots and head shots are worth most.
func note_fight_kill(star: Node, victim: Node, what: String, head: bool, far: float) -> void:
	if star == null or victim == null or star == victim:
		return
	var now := Time.get_ticks_msec()
	var mine := _finds.filter(func(f: Array) -> bool: return f[1] == star.peer_id and now - int(f[0]) < 4500)
	_finds.append([now, star.peer_id, str(victim.display_name)])
	var at: Vector3 = victim.global_position
	if mine.size() >= 1:
		var n := mine.size() + 1
		var words := "Double kill" if n == 2 else "Triple kill" if n == 3 else "%d kills in a row" % n
		_pick(46.0 + 16.0 * (n - 2) + (6.0 if head else 0.0), "double", star, victim.peer_id, at, "%s with the %s" % [words, what])
	elif far >= 35.0:
		_pick(32.0 + minf(far, 90.0) * 0.25 + (8.0 if head else 0.0), "snipe", star, victim.peer_id, at,
			"%s %s from %d m with the %s" % ["head shot on" if head else "got", victim.display_name, roundi(far), what])
	else:
		_pick(12.0 + minf(far, 30.0) * 0.3 + (6.0 if head else 0.0), "find", star, victim.peer_id, at,
			"%s %s with the %s" % ["head shot on" if head else "took out", victim.display_name, what])


## (1.32.0) The last one of a side alive won the round against `n` of the others.
func note_clutch(star: Node, n: int) -> void:
	if star != null and n >= 2:
		_pick(58.0 + 10.0 * n, "clutch", star, 0, star.global_position, "won it alone against %d" % n)


## (1.32.0) The bomb was cut dead with `left` seconds on its clock.
func note_defuse(star: Node, at: Vector3, left: float) -> void:
	if star != null:
		_pick(52.0 + (22.0 if left < 3.0 else 0.0), "defuse", star, 0, at, "defused the bomb with %.1f s left" % left)


## A prop was hit and lives.
func note_hurt(victim: Node, hunter: Node) -> void:
	if victim.armed or hunter == null:
		return
	var left := float(victim.health) / maxf(victim.max_health, 1.0)
	if left <= float(_hurt.get(victim.peer_id, [0.6])[0]):
		_hurt[victim.peer_id] = [left, Time.get_ticks_msec(), hunter.peer_id, int(victim.health), victim.global_position]


## A hunter shot one fake prop too many.
func note_oops(hunter: Node) -> void:
	_pick(40.0, "oops", hunter, 0, hunter.global_position, "shot one fake prop too many")


## A hunter shot a fake prop where this player's voice (or ghost) had been.
func note_lure(star: Node, hunter: int, place: Vector3, kind: String) -> void:
	var who: Node = game.get_player(hunter)
	if who != null:
		_pick(50.0, "lure", star, hunter, place, ("fooled %s with a thrown voice" if kind == Mischief.VOICE else "haunted %s into shooting a fake") % who.display_name)


## Four times a second while a hunter stands right next to this prop.
func note_near(prop: Node, hunter: Node) -> void:
	var now := Time.get_ticks_msec()
	var n: Array = _near.get(prop.peer_id, [])
	if n.is_empty() or now - int(n[1]) > 700:
		_near[prop.peer_id] = [now, now, hunter.peer_id]
		return
	n[1] = now
	var secs := (now - int(n[0])) / 1000.0
	if secs >= 2.5: # (each further moment of it replaces the last)
		_picks = _picks.filter(func(p: Array) -> bool: return not (p[1] == "close" and p[3] == prop.peer_id and int(p[2]) >= int(n[0])))
		_pick(30.0 + minf(secs, 12.0) * 2.2, "close", prop, hunter.peer_id, prop.global_position,
			"%s stood right there for %d seconds" % [hunter.display_name, roundi(secs)])


## The round is over: tell everybody which moment it was. Returns how long the film runs (0 = none).
func choose(time_left: float) -> float:
	var now := Time.get_ticks_msec()
	for id in _hurt: # whoever was shot at and got away with it
		var p: Node = game.get_player(int(id))
		var h: Array = _hurt[id]
		if p == null or not p.alive or p.team != PH.Team.PROP or now - int(h[1]) < 2500:
			continue
		var hunter: Node = game.get_player(int(h[2]))
		_picks.append([50.0 + (1.0 - float(h[0])) * 28.0, "escape", int(h[1]), int(id), int(h[2]), h[4],
			"got away%s with %d health left" % [" from %s" % hunter.display_name if hunter else "", h[3]], str(p.display_name)])
	for p: Array in _picks:
		if now - int(p[2]) < 400 and p[1] in ["snipe", "find", "double", "grenade"]: # this one ended the round
			p[0] += 10.0
			if p[1] == "snipe":
				p[6] += " - the last hunter"
			elif p[1] == "find" and game.last_stand_id == 0:
				p[6] += ", the last one"
			if time_left < 9.0 and time_left > 0.0:
				p[0] += 22.0
				p[6] += " with %s left" % PH.plural(maxi(ceili(time_left), 1), "second")
	if _picks.is_empty():
		return 0.0
	_picks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best: Array = _picks[0]
	var long := length(str(best[1]))
	print("[PH] play of the round: %s %s (%s, %.1f s ago, %.1f s long)" % [best[7], best[6], best[1], (now - int(best[2])) / 1000.0, long])
	_show.rpc(str(best[1]), now - int(best[2]), int(best[3]), int(best[4]), best[5], str(best[7]), str(best[6]))
	return long


## How long a film of this kind runs, in seconds on the clock.
static func length(kind: String) -> float:
	var s: Array = SHOTS[kind]
	return float(s[0]) + float(s[1]) + (float(s[2]) - float(s[1])) / SLOW + float(s[3])


# ------------------------------------------------------------------ recording

func _physics_process(delta: float) -> void:
	if Fx.off() or playing() or (game.gunning() and game.fight.mode == PH.Mode.ZOMBIES): # (the zombies are not recorded)
		return
	var on: bool = game.phase == PH.Phase.HUNTING or game.phase == PH.Phase.HIDING \
		or (not _film.is_empty() and (game.phase == PH.Phase.ROUND_OVER or game.phase == PH.Phase.MATCH_OVER))
	if not on:
		if game.phase == PH.Phase.LOBBY and not _times.is_empty():
			_forget()
		return
	if game.phase == PH.Phase.HIDING and game.time_left > 4.0:
		if not _times.is_empty():
			_forget()
		return
	_due -= delta
	if _due > 0.0:
		return
	_due = EVERY
	if _times.is_empty():
		_began = Time.get_ticks_msec()
	_times.append(_clock())
	for p in game.all_players():
		var t: Track = _tracks.get(p.peer_id)
		if t == null:
			t = Track.new()
			t.from = _times.size() - 1
			t.who = str(p.display_name)
			_tracks[p.peer_id] = t
		while t.from + t.pos.size() < _times.size() - 1: # (it was away for a moment)
			t.pos.append(t.pos[-1])
			t.look.append(t.look[-1])
			t.what.append(0)
		t.pos.append(p.global_position)
		t.look.append(Vector2(p.head.rotation.x, p.model.rotation.y))
		t.what.append(_code(p))


## 10 bits what it looks like (0 hunter, 1 Last Stand, else prop + 2), alive, crouching, reloading, 4 bits gun, the look.
static func _code(p: Node) -> int:
	var form := 0
	if p.team == PH.Team.PROP:
		form = 1 if p.armed else p.current_form() + 2
	elif p.team != PH.Team.HUNTER:
		return 0
	return form | (int(p.alive) << 10) | (int(p.crouching) << 11) | (int(p.reloading) << 12) | (clampi(p.weapon, 0, 31) << 13) | (maxi(p.look, 0) << 18)


func _clock() -> float:
	return (Time.get_ticks_msec() - _began) / 1000.0


func _forget() -> void:
	_times = PackedFloat32Array()
	_tracks.clear()
	_events.clear()
	_film = {}


## game.gd tells what was seen: "shot" [shooter, to, ends], "hit" [victim, at, dir], "death" [victim, at, dir, power, where it hit, how], "blast" [at].
func saw(what: String, data: Array) -> void:
	if _times.is_empty() or playing():
		return
	_events.append([_clock(), what] + data)


@rpc("authority", "call_local", "reliable")
func _show(kind: String, ago_ms: int, star: int, foe: int, place: Vector3, who: String, line: String) -> void:
	print("[PH] %s: play of the round: %s %s" % [Net.local_name, who, line])
	if Fx.off() or not SHOTS.has(kind) or _times.size() < 20:
		return
	_film = {"kind": kind, "at": _clock() - ago_ms / 1000.0, "star": star, "foe": foe, "place": place, "name": who, "line": line}
	if not _tracks.has(star) or _film["at"] < _times[0] + 0.5:
		_film = {}


# ------------------------------------------------------------------ the film

func waiting() -> bool:
	return not _film.is_empty() and _now < 0.0


func playing() -> bool:
	return _now >= 0.0


func card() -> Array:
	return [_film["name"], _film["line"]] if playing() else []


func dark() -> float:
	return _cut


func start() -> void:
	var s: Array = SHOTS[_film["kind"]]
	_now = maxf(float(_film["at"]) - float(s[0]), _times[0])
	_end = float(_film["at"]) + float(s[2]) + float(s[3])
	_ran = 0.0
	_shots = 0
	_second = false
	_next_event = 0
	while _next_event < _events.size() and float(_events[_next_event][0]) < _now:
		_next_event += 1
	for p in game.all_players():
		p.visible = false
	for c in game.get_children(): # what still lies about from the real one
		if c is HunterBody:
			c.queue_free()
	FxBits.of(game).clear()
	PropBreak.clear(game)
	var me: Node = game.local_player()
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.near = 0.08
	add_child(_cam)
	var now := get_viewport().get_camera_3d()
	if now == null or not now.has_meta("debug"): # --camera screenshots keep their own view
		if me:
			me.end_kill_cam()
		_cam.make_current()
	if game.night:
		_lamp = OmniLight3D.new()
		_lamp.light_color = Color(1.0, 0.9, 0.74)
		_lamp.light_energy = 0.3 if game.weather == PH.WEATHER_SNOW else 0.9
		_lamp.omni_range = 6.0
		add_child(_lamp)
	Sfx.play_ui(self, "replay", -4.0)
	_cut = 1.0
	_move_actors(0.0)
	_place_camera(0.0, true)
	print("[PH] %s: showing the play of the round (%s)" % [Net.local_name, _film["kind"]])


## Returns false once it is over.
func step(delta: float) -> bool:
	_cut = move_toward(_cut, 0.0, delta * 5.0)
	_ran += delta
	var s: Array = SHOTS[_film["kind"]]
	var at := _now - float(_film["at"])
	var slow := at >= float(s[1]) and at < float(s[2])
	var speed := SLOW if slow else 1.0
	HunterBody.pace = speed
	_now += delta * speed
	if _now >= _end or _ran > length(str(_film["kind"])) + 1.0:
		stop()
		return false
	_move_actors(delta * speed)
	while _next_event < _events.size() and float(_events[_next_event][0]) <= _now:
		_act(_events[_next_event])
		_next_event += 1
	_place_camera(delta, false)
	if Net.args.has("play-shots") and _ran >= _shots * 0.45: # test hook: a picture every so often, PATH_<kind>_<n>.png
		_shots += 1
		_picture.call_deferred("%s_%s%d_%d.png" % [Net.args["play-shots"], _film["kind"], game.round_num, _shots])
	return true


func _picture(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func stop() -> void:
	if _now < 0.0:
		return
	_now = -1.0
	_film = {}
	HunterBody.pace = 1.0
	for id in _actors:
		_actors[id].root.queue_free()
	_actors.clear()
	for p in game.all_players():
		p.visible = true
	if _lamp:
		_lamp.queue_free()
		_lamp = null
	if _cam:
		var me: Node = game.local_player()
		if _cam.current and me:
			me.camera.make_current()
		_cam.queue_free()
		_cam = null
	_forget()


## Where a player was at `t`: [place, look, code], or empty.
func _where(id: int, t: float) -> Array:
	var k: Track = _tracks.get(id)
	if k == null:
		return []
	var i := clampi(_times.bsearch(t) - 1, 0, _times.size() - 1)
	var a := i - k.from
	if a < 0 or a >= k.pos.size():
		return []
	var b := mini(a + 1, k.pos.size() - 1)
	var f := 0.0 if i + 1 >= _times.size() else clampf((t - _times[i]) / maxf(_times[i + 1] - _times[i], 0.001), 0.0, 1.0)
	var pos := k.pos[a].lerp(k.pos[b], f) if k.pos[a].distance_to(k.pos[b]) < 3.0 else k.pos[b]
	return [pos, Vector2(lerpf(k.look[a].x, k.look[b].x, f), lerp_angle(k.look[a].y, k.look[b].y, f)), k.what[a]]


func _move_actors(dt: float) -> void:
	for id: int in _tracks:
		var w := _where(id, _now)
		var a: Actor = _actors.get(id)
		if w.is_empty() or (int(w[2]) >> 10) & 1 == 0 or (a != null and a.gone):
			if a != null:
				a.root.visible = false
			continue
		var code := int(w[2])
		var same := code & ~((1 << 11) | (1 << 12)) # crouching and reloading do not change what it is
		if a == null or a.code != same:
			if a != null:
				a.root.queue_free()
			a = _make_actor(id, code)
			a.code = same
			_actors[id] = a
		a.root.visible = true
		var pos: Vector3 = w[0]
		var look: Vector2 = w[1]
		var vel := (pos - a.was) / dt if a.was != Vector3.INF and dt > 0.0001 else Vector3.ZERO
		if vel.length() > 30.0:
			vel = Vector3.ZERO
		var rate := angle_difference(a.yaw, look.y) / dt if dt > 0.0001 else 0.0
		a.root.global_position = pos
		a.root.rotation.y = look.y
		var local := Basis(Vector3.UP, -look.y) * vel
		if a.body != null:
			a.body.floor_over = MapBuilder.floor_over(pos)
			a.body.step(dt, local, HunterBody.flying(game.get_world_3d(), pos, vel.y), look.x, look.y, (code >> 11) & 1 == 1)
		elif a.anim != null:
			a.anim.step(dt, local, absf(vel.y) > 1.2, rate, 0.0)
		a.was = pos
		a.yaw = look.y


func _wear(id: int) -> int:
	var p: Node = game.get_player(id)
	return p.wear if p != null else 0


func _make_actor(id: int, code: int) -> Actor:
	var a := Actor.new()
	a.root = Node3D.new()
	add_child(a.root)
	var form := (code & 1023) - 2
	if form >= 0:
		a.anim = PropAnim.new()
		a.root.add_child(a.anim)
		a.anim.setup(form, game, game.tin_label(id, form))
		a.anim.wear_hat(Progress.hat_in(_wear(id)))
	else:
		a.body = PropLibrary.make_laststand_visual() if form == -1 else PropLibrary.make_hunter_visual(code >> 18, (code >> 13) & 31)
		a.root.add_child(a.body)
		a.body.dress_up(_wear(id))
	if id == _film["star"] or id == _film["foe"]:
		var label := Label3D.new()
		label.text = (_tracks[id] as Track).who if _tracks.has(id) else Net.player_name(id)
		label.font = UiTheme.marker()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.fixed_size = true
		label.pixel_size = 0.0007
		label.font_size = 40
		label.outline_size = 14
		label.modulate = PH.REVEAL_FOUND if form == -2 else PH.REVEAL_SURVIVED
		label.position.y = (PropLibrary.size(form).y if form >= 0 else 1.85) + 0.3
		a.root.add_child(label)
	return a


func _act(e: Array) -> void:
	match str(e[1]):
		"shot":
			var a: Actor = _actors.get(int(e[2]))
			if a == null or a.body == null:
				return
			var from := a.body.muzzle()
			var gun := a.body.gun_kind
			var to: Vector3 = e[3]
			if game.gunning() and e.size() > 5 and int(e[5]) >= 0: # (1.32.0) the gun that really fired, with its own sound
				var g := int(e[5])
				game._gun_sound(str(Arsenal.of(g)["sound"]), from, Firefight.LOUD[g])
				gun = 1 if Arsenal.pellets(g) > 1 else 0
			else:
				game._gun_sound(["ak", "shotgun", "sniper"][clampi(gun, 0, 2)], from, [-6.0, -3.0, 0.0][clampi(gun, 0, 2)])
			a.body.fired()
			Fx.muzzle_flash(game, from, (to - from).normalized(), 0.42 if gun > 0 else 0.3, gun > 0)
			for end: Vector3 in (e[4] if not (e[4] as Array).is_empty() else [to]):
				Fx.tracer(game, from, end, Color(1.0, 0.35, 0.25) if gun == 2 else Color(1.0, 0.8, 0.35),
					0.03 if gun == 2 else 0.013, 0.5 if gun == 2 else 0.0)
		"hit":
			var v: Actor = _actors.get(int(e[2]))
			Sfx.play_at(game, "hit", e[3])
			if v != null and v.anim != null:
				Fx.prop_bits(game, e[3], e[4], v.anim.form, 14, 3.2)
				v.anim.squash(-2.4)
			elif v != null and v.body != null:
				v.body.flinch(v.root.global_basis.inverse() * (e[4] as Vector3))
		"death":
			var v: Actor = _actors.get(int(e[2]))
			if v == null or v.gone:
				return
			v.gone = true
			v.root.visible = false
			Sfx.play_at(game, "die", (e[3] as Vector3) + Vector3.UP * 0.5)
			var yaw := Basis(Vector3.UP, v.yaw)
			if v.anim != null:
				Sfx.play_at(game, "break_" + PropFeel.material(v.anim.form), (e[3] as Vector3) + Vector3.UP * 0.5, -1.0)
				var pieces := Fx.break_prop(game, v.anim.form, Transform3D(yaw, e[3]), e[4], v.anim.label, e[6], e[7], float(e[5]))
				var who := PropLibrary.make_lobby_visual(absi(int(e[2])) % 10)
				who.dress_up(_wear(int(e[2])))
				game.add_child(who)
				who.global_transform = Transform3D(yaw, e[3])
				who.step(0.016, Vector3.ZERO, false, 0.0, v.yaw, false)
				var fallen := who.fall_copy(game, e[4], 2.3, float(e[5]))
				if pieces:
					pieces.keep_off(fallen)
				who.queue_free()
				who.visible = false
			elif v.body != null:
				v.body.fall_copy(game, e[4], 3.6, float(e[5]))
		"blast":
			Sfx.play_at(game, "grenade", e[2], 2.0)
			Fx.explosion(game, e[2])
		"voice": # (1.32.0) a thrown voice, a ghost: the trick that fooled the hunter is in the film too
			Sfx.play_at(game, "taunt%d" % clampi(int(e[3]), 0, PH.TAUNT_ALL - 1), (e[2] as Vector3) + Vector3.UP * 0.5, 2.0, 7.0)
			Fx.wisp(game, (e[2] as Vector3) + Vector3.UP * 0.4)
		"haunt":
			Sfx.play_at(game, "ghost_lamp" if str(e[3]) == Mischief.LAMP else "ghost_rattle", e[2], 3.0, 7.0)
			Fx.wisp(game, (e[2] as Vector3) + Vector3.UP * 0.4)
			if str(e[3]) == Mischief.LAMP:
				MapRooms.haunt(e[2], PH.HAUNT_LAMP_TIME * 0.5)


# ------------------------------------------------------------------ the camera

func _place_camera(delta: float, first: bool) -> void:
	var s: Array = SHOTS[_film["kind"]]
	var key := float(_film["at"])
	var second := _now - key >= float(s[4])
	var cut := first or second != _second
	_second = second
	if cut and not first:
		_cut = 0.8
	if second:
		_film_subject(delta, cut)
	else:
		_film_shoulder(delta, cut)
	_cam.global_position = _eye
	if _eye.distance_to(_aim) > 0.05:
		_cam.look_at(_aim, Vector3.UP)
	if _lamp:
		_lamp.global_position = _eye.lerp(_aim, 0.5) + Vector3.UP * 0.6


## Over the shoulder of the one who does it.
func _film_shoulder(delta: float, cut: bool) -> void:
	var w := _where(int(_film["star"]), _now)
	if w.is_empty():
		return
	var head: Vector3 = (w[0] as Vector3) + Vector3.UP * 1.62
	var b := Basis(Vector3.UP, (w[1] as Vector2).y) * Basis(Vector3.RIGHT, clampf((w[1] as Vector2).x, -0.6, 0.5))
	var space := get_world_3d().direct_space_state
	if cut: # over the shoulder that sees most, now and when it happens
		var views: Array = [[head, b]]
		var later := _where(int(_film["star"]), float(_film["at"]))
		if not later.is_empty():
			views.append([(later[0] as Vector3) + Vector3.UP * 1.62, Basis(Vector3.UP, (later[1] as Vector2).y)])
		var best := -INF
		for o: Vector3 in [Vector3(0.62, 0.22, 1.9), Vector3(-0.62, 0.22, 1.9), Vector3(0.55, 0.3, 1.3), Vector3(-0.55, 0.3, 1.3), Vector3(0.3, 0.75, 1.8)]:
			var score := 0.0
			for v: Array in views:
				var back: Vector3 = (v[1] as Basis) * o
				var room := clampf(RoundMoments._free(space, v[0], back.normalized(), o.length() + 0.2) - 0.2, 0.35, o.length())
				var from := (v[0] as Vector3) + back.normalized() * room
				score += RoundMoments.clear_view(space, from, (v[0] as Vector3) - (v[1] as Basis).z * 9.0, 2.6) + room * 0.25
			if score > best + 0.04: # (the first ones are the nicer ones)
				best = score
				_over = o
	var want := b * _over
	var free := RoundMoments._free(space, head, want.normalized(), want.length() + 0.2) - 0.2
	var eye := head + want.normalized() * clampf(free, 0.35, want.length())
	var aim := head - b.z * 9.0
	var k := 1.0 if cut else 1.0 - exp(-delta * 9.0)
	_eye = _eye.lerp(eye, k)
	_aim = _aim.lerp(aim, k)


## The one it happens to (or the place), with the other one in the picture behind.
func _film_subject(delta: float, cut: bool) -> void:
	var kind := str(_film["kind"])
	var by_star: bool = kind in ["escape", "close", "oops"]
	var who := int(_film["star"] if by_star else _film["foe"])
	var other := int(_film["foe"] if by_star else _film["star"])
	var key := float(_film["at"])
	var middle := 0.9
	var at: Vector3 = _film["place"]
	if kind == "lure":
		middle = 0.4
		other = int(_film["foe"])
	else:
		var w := _where(who, minf(_now, key) if kind != "escape" else _now)
		if not w.is_empty():
			at = w[0]
			var form := (int(w[2]) & 1023) - 2
			middle = maxf(PropLibrary.size(form).y * 0.5, 0.25) if form >= 0 else 1.05
	var center := at + Vector3.UP * middle
	var space := get_world_3d().direct_space_state
	if cut or (kind == "escape" and RoundMoments._free(space, center, _dir, _dist) < minf(_dist, 1.2)):
		var foe := Vector3.INF
		var f := _where(other, key)
		if not f.is_empty() and (f[0] as Vector3).distance_to(at) > 0.8:
			foe = (f[0] as Vector3) + Vector3.UP * 1.4
		var eye := RoundMoments.find_eye(space, center, clampf(middle * 2.0 + 2.2, 2.5, 4.2), foe)
		_dir = eye[0]
		_dist = eye[1]
		_aim = center
		if not cut:
			_cut = 0.8
	_aim = _aim.lerp(center, 1.0 - exp(-delta * 7.0))
	var turn := Basis(Vector3.UP, 0.16 * sin(_ran * 0.55)) * _dir
	var far := _dist * lerpf(1.06, 0.9, clampf((_now - key) / 2.0 + 0.5, 0.0, 1.0))
	var free := RoundMoments._free(space, _aim, turn, far + 0.2) - 0.2
	_eye = _aim + turn * clampf(free, 0.5, far)
