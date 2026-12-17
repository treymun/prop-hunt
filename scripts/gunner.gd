class_name Gunner
extends RefCounted
## A shooter at their own screen (or a bot): the trigger, recoil and spread, aiming, changing guns, reloading, running
## and sliding in the shooter modes (1.30.0). One for each player that is ours; player.gd hands over to it while
## Game.gunning(). What a shot does is the server's business (Firefight); prop hunt keeps its own way of shooting.

const SLOTS := 2

var p: Node
var game: Node
var ads := 0.0 # 0 = hip, 1 = the gun is at the eye
var slide := 0.0 # s left of a slide
var sprinting := false
var pick := Arsenal.AK # the main gun of the next life
var _slide_way := Vector3.FORWARD
var _slide_again := 0.0
var _ready_in := 0.0 # s until it may shoot again after a sprint or a change of guns
var _bloom := 0.0
var _let_go := true # the trigger was released since the last shot (guns that fire once for each pull)
var _asked := 0.0 # s since we asked for a reload the server has not confirmed yet (0 = did not)
var _was_crouch := false
var _last := -1 # the gun held before this one
var _wheel_ms := 0
var _was_weapon := -1
var _bashing := 0.0 # s until a blow with the gun is over
var _ready_ms := {} # gun that was put away -> when its next shot is due
var _told := -1 # the round our saved choice was sent in
var _told_what := "" # ...and what it was (a custom class changed in the Locker meanwhile is sent again)
# (1.35.1) Moving like the old round-based shooters (old_moves): a breath of sprint, a dive onto the belly, climbing ledges.
var dive := 0.0 # s into a dive (0 = none): from its start the player is prone
var skid := 0.0 # s left of sliding on after a dive
var mantle := 0.0 # s left of a climb
var climb_up := 0.0 # m/s up this tick while climbing
var breath := PH.OLD_SPRINT_TIME # s of sprint left
var _dry := false # ran out of breath: no sprint until OLD_SPRINT_AGAIN came back
var _breath_wait := 0.0
var _landed := 9.0 # s since the last landing (after more than a hop)
var _air_t := 0.0
var _floor_y := 0.0 # the height of the floor it last stood on
var _forward := false
var _was_lie := false
var _lay := 9.0 # s since it went down onto the belly
var _jump_lock := false # jump must be let go first (it got up or climbed with it)
var _crouch_lock := false # (crouch got it up from the belly: let go before it counts again)
var _dive_way := Vector3.FORWARD
var _dive_off := false # left the floor
var _m_rise := 0.0 # m still to go up
var _m_up := 0.0 # m/s up
var _m_way := Vector3.ZERO # m/s on, once up
var _m_vel := Vector3.ZERO
var _m_to := Vector3.ZERO


func _init(player: Node, g: Node) -> void:
	p = player
	game = g
	pick = Settings.fight_gun if Arsenal.PRIMARY.has(Settings.fight_gun) else Arsenal.AK
	if Net.args.has("gun"): # test hook: --gun=sniper
		for i in Arsenal.COUNT:
			if str(Arsenal.of(i)["sound"]) == str(Net.args["gun"]):
				pick = i


## A new life: nothing of the old one is left.
func fresh() -> void:
	ads = 0.0
	slide = 0.0
	sprinting = false
	_slide_again = 0.0
	_ready_in = 0.35
	_bloom = 0.0
	_let_go = true
	_asked = 0.0
	_last = -1
	_was_weapon = -1
	_bashing = 0.0
	_ready_ms.clear()
	dive = 0.0
	skid = 0.0
	mantle = 0.0
	climb_up = 0.0
	breath = PH.OLD_SPRINT_TIME
	_dry = false
	_landed = 9.0
	_air_t = 0.0
	_lay = 9.0
	_jump_lock = false


func stats() -> Dictionary:
	return Arsenal.of(p.weapon)


## Shots and changes follow faster on each other.
func _double() -> bool:
	return Perks.has(p.perks, Perks.DOUBLE)


func _quick() -> bool:
	return Perks.has(p.perks, Perks.QUICK)


# ------------------------------------------------------------------ moving

## How fast the legs go: called by player._tick before it moves. `dir` is the way wanted (flat, length 0 or 1).
func pace(dir: Vector3, forward: bool, delta: float) -> Vector3:
	_slide_again = maxf(_slide_again - delta, 0.0)
	if old_moves():
		return _old_pace(dir, forward, delta)
	var g := stats()
	var floor_on: bool = p.is_on_floor()
	var crouch: bool = p._wants("crouch")
	var want_run: bool = p._wants("sprint") and forward and not crouch and not p.down and not _wants_eye() \
		and not (p._wants("shoot") and rounds_left() > 0 and not p.reloading) and _bashing <= 0.0
	if sprinting and crouch and not _was_crouch and floor_on and _slide_again <= 0.0 and dir.length() > 0.1:
		slide = PH.SLIDE_TIME
		_slide_way = dir
		_slide_again = PH.SLIDE_TIME + PH.SLIDE_WAIT
		Sfx.play_at(game, "body_slide", p.global_position, -4.0) # (1.32.0: was the pistol slide)
	_was_crouch = crouch
	if slide > 0.0:
		slide = maxf(slide - delta, 0.0)
		if not crouch or p._wants("jump") or (not floor_on and slide < PH.SLIDE_TIME - 0.15):
			slide = 0.0
	if sprinting and not want_run and slide <= 0.0:
		_ready_in = maxf(_ready_in, float(g["sprint_out"]) * (float(Loadouts.SPRINT_OUT[p.role]) if Loadouts.valid(p.role) else 1.0))
	sprinting = (want_run and dir.length() > 0.1) or slide > 0.0
	var quick := float(game.rule("speed")) / 100.0
	if slide > 0.0:
		var left := slide / PH.SLIDE_TIME
		var steer := (_slide_way + dir * 0.35).normalized()
		return steer * lerpf(PH.FIGHT_WALK * 0.7, PH.SLIDE_SPEED, sqrt(left)) * quick * minf(Loadouts.speed(p.role), 1.0) # (1.32.0: a slow class slides slower too)
	var speed: float = PH.FIGHT_SPRINT if sprinting else PH.FIGHT_WALK
	speed *= float(g["move"]) * quick
	if Perks.has(p.perks, Perks.LEGS):
		speed *= PH.PERK_LEGS
	speed *= Loadouts.speed(p.role)
	if p.down:
		speed = PH.DOWN_SPEED
	elif p.crouching:
		speed *= 0.55
	if ads > 0.0:
		speed *= lerpf(1.0, 0.45 if Arsenal.scoped(p.weapon) else 0.62, ads)
	if game.fight.mode == PH.Mode.ZOMBIES: # (nobody walks through the dead)
		return game.fight.horde.round_them(p, dir * speed)
	return dir * speed


## Towards that speed: a person's legs take a moment to get going and to stop, and hardly steer in the air.
func gather(now: Vector3, want: Vector3, delta: float) -> Vector3:
	if slide > 0.0 or dive > 0.0 or skid > 0.0 or mantle > 0.0:
		return want
	var time := PH.FIGHT_START if want.length() > now.length() * 0.7 else PH.FIGHT_STOP
	if not p.is_on_floor():
		time = PH.FIGHT_AIR
		if want.length_squared() < 0.01:
			return now
	return now.move_toward(want, PH.FIGHT_SPRINT * maxf(float(game.rule("speed")) / 100.0, 1.0) / time * delta)


## (1.35.1) Every shooter mode but Bomb (that one goes like the other kind of shooter) moves like the old round-based shooters.
func old_moves() -> bool:
	return game.fight.mode != PH.Mode.BOMB


## How fast the legs go, the old way: walk, a sprint as long as the breath lasts, slower backwards and sideways, crouched,
## on the belly and just after a landing; sprint and crouch: a dive.
func _old_pace(dir: Vector3, forward: bool, delta: float) -> Vector3:
	var g := stats()
	var floor_on: bool = p.is_on_floor()
	var crouch: bool = p._wants("crouch")
	var quick := float(game.rule("speed")) / 100.0
	_forward = forward
	if floor_on:
		if _air_t > 0.3:
			_landed = 0.0
			if p.is_multiplayer_authority() and dive <= 0.0 and mantle <= 0.0:
				p.eye_jolt(clampf((_air_t - 0.3) * 0.12, 0.02, 0.07)) # (1.35.2) the knees take it
		_air_t = 0.0
		_landed += delta
		_floor_y = p.global_position.y
	else:
		_air_t += delta
	var legs := Perks.has(p.perks, Perks.LEGS)
	var full := PH.OLD_SPRINT_TIME * (2.0 if legs else 1.0)
	breath = minf(breath, full)
	if dive <= 0.0 and sprinting and crouch and not _was_crouch and floor_on and dir.length() > 0.1 and mantle <= 0.0 and not p.down:
		dive = 0.0001
		_dive_off = false
		_dive_way = dir
		_lay = 0.0
		p.prone = true
		p.velocity.y = PH.DIVE_UP
		sprinting = false
		_ready_in = maxf(_ready_in, 0.7)
		Sfx.play_at(game, "dive_go", p.global_position, -3.0)
		if p.is_multiplayer_authority():
			print("[PH] %s dives" % p.display_name)
	_was_crouch = crouch
	if dive > 0.0:
		dive += delta
		_dive_off = _dive_off or not floor_on
		if not (_dive_off and floor_on) and dive < 1.4:
			return _dive_way * PH.DIVE_SPEED * quick
		dive = 0.0
		skid = PH.DIVE_SKID
		_lay = 0.0
		Sfx.play_at(game, "dive_land", p.global_position, -2.0)
		if p.is_multiplayer_authority():
			p.eye_jolt(0.1)
	if skid > 0.0:
		skid = maxf(skid - delta, 0.0)
		return _dive_way * PH.DIVE_SPEED * 0.45 * quick * (skid / PH.DIVE_SKID)
	if mantle > 0.0:
		return _m_vel
	var want_run: bool = p._wants("sprint") and forward and not crouch and not p.prone and not p.down and not _wants_eye() \
		and not (p._wants("shoot") and rounds_left() > 0 and not p.reloading) and _bashing <= 0.0
	if _dry and breath >= PH.OLD_SPRINT_AGAIN:
		_dry = false
	var run := want_run and dir.length() > 0.1 and not _dry and breath > 0.0 and (floor_on or sprinting)
	if run:
		breath = maxf(breath - delta, 0.0)
		_breath_wait = PH.OLD_SPRINT_PAUSE
		if breath <= 0.0:
			_dry = true
			run = false
			if p.is_multiplayer_authority():
				print("[PH] %s: out of breath" % p.display_name)
				if not p.is_bot and p.brain == null and DisplayServer.get_name() != "headless":
					Sfx.play_ui(p, "out_of_breath", -4.0) # (1.35.2) only you hear it
	else:
		_breath_wait -= delta
		if _breath_wait <= 0.0:
			breath = minf(breath + delta * full / PH.OLD_SPRINT_REFILL, full)
	if sprinting and not run:
		_ready_in = maxf(_ready_in, float(g["sprint_out"]) * (float(Loadouts.SPRINT_OUT[p.role]) if Loadouts.valid(p.role) else 1.0))
	sprinting = run
	var speed: float = PH.OLD_SPRINT if sprinting else PH.OLD_WALK
	speed *= float(g["move"]) * quick * Loadouts.speed(p.role)
	if legs:
		speed *= PH.OLD_LEGS
	if not sprinting and dir.length() > 0.1: # backwards and sideways the legs are slower
		var local: Vector3 = Basis(Vector3.UP, -p.head.rotation.y) * dir
		speed *= Vector2(local.x * PH.OLD_SIDE, local.z * (PH.OLD_BACK if local.z > 0.0 else 1.0)).length()
	if p.down:
		speed = PH.DOWN_SPEED
	elif p.prone:
		speed *= PH.OLD_PRONE if _lay >= PH.PRONE_DOWN else 0.0
	elif p.crouching:
		speed *= PH.OLD_CROUCH
	if ads > 0.0:
		speed *= lerpf(1.0, PH.OLD_ADS_SCOPE if Arsenal.scoped(p.weapon) else PH.OLD_ADS, ads)
	if _landed < PH.OLD_LAND:
		speed *= lerpf(PH.OLD_LAND_SLOW, 1.0, _landed / PH.OLD_LAND)
	if game.fight.mode == PH.Mode.ZOMBIES:
		return game.fight.horde.round_them(p, dir * speed)
	return dir * speed


## Standing, crouched or on the belly: called by player._tick before it works out `crouching` (on the belly is crouched too).
## The freeze key (C, props only otherwise) lays one down; it, crouch, jump or a sprint get one up again.
func stance(delta: float) -> void:
	var c: bool = p._wants("crouch")
	var lie: bool = p._wants("freeze")
	var press := lie and not _was_lie
	_was_lie = lie
	if not p._wants("jump"):
		_jump_lock = false
	if not c:
		_crouch_lock = false
	_lay += delta
	if p.down or not p.alive:
		dive = 0.0
		skid = 0.0
		p.prone = false
		return
	if dive > 0.0 or mantle > 0.0:
		return
	if p.prone:
		var up: bool = press or (c and not _was_crouch) or p._wants("jump") or (p._wants("sprint") and _forward) \
			or (p.brain != null and not c and _lay > PH.PRONE_DOWN + 0.5)
		if up and _lay > PH.PRONE_DOWN and skid <= 0.0 and p.room_to_rise():
			p.prone = false
			_crouch_lock = c
			_jump_lock = p._wants("jump")
			_lay = 9.0
			_ready_in = maxf(_ready_in, PH.PRONE_UP)
			Sfx.play_at(game, "prone_up", p.global_position, -8.0)
		return
	if press and p.is_on_floor() and not p.reloading:
		p.prone = true
		_lay = 0.0
		sprinting = false
		_ready_in = maxf(_ready_in, PH.PRONE_DOWN)
		Sfx.play_at(game, "prone_down", p.global_position, -6.0)
		if p.is_multiplayer_authority():
			print("[PH] %s lies down" % p.display_name)


## Is crouch held only from getting up (it does not crouch until let go)?
func crouch_locked() -> bool:
	return _crouch_lock


## The jump key does not jump now: on the belly, in a dive, or it was just used to get up or climb.
func holds_jump() -> bool:
	return old_moves() and (p.prone or _jump_lock or dive > 0.0 or skid > 0.0 or mantle > 0.0)


## How high a jump goes now: lower again soon after a landing (no bunny hops).
func hop() -> float:
	return lerpf(PH.OLD_HOP_LOW, 1.0, smoothstep(0.0, PH.OLD_HOP, _landed)) if old_moves() else 1.0


## On the belly and moving: the gun is down (like in a sprint).
func crawling() -> bool:
	return p.prone and dive <= 0.0 and skid <= 0.0 and Vector2(p.velocity.x, p.velocity.z).length() > 0.25


## The gun hangs low: a sprint, a dive, a climb or a crawl.
func lowered() -> bool:
	return (sprinting and slide <= 0.0 and Vector2(p.velocity.x, p.velocity.z).length() > 3.0) or dive > 0.0 or mantle > 0.0 or crawling() \
		or (p.prone and _lay < PH.PRONE_DOWN)


## Jump at a ledge between MANTLE_LOW and MANTLE_HIGH (from the air: any that is not too high over the floor it left) and
## it climbs up onto it, or over it if it is thin. Called by player._tick with whether jump is held; true while it climbs
## (climb_up is the speed up this tick, pace gives the rest).
func mantling(delta: float, jump: bool) -> bool:
	if mantle > 0.0:
		mantle -= delta
		if _m_rise > 0.001:
			climb_up = minf(_m_up, _m_rise / delta)
			_m_rise -= climb_up * delta
			_m_vel = Vector3.ZERO
		else:
			climb_up = 0.0
			_m_vel = _m_way
		if mantle <= 0.0:
			mantle = 0.0
			_m_vel = Vector3.ZERO
			if Net.args.has("bot-moves"): # (test hook)
				print("[PH] moves: climb ended at %s (aimed at %s)" % [str(p.global_position.snapped(Vector3(0.01, 0.01, 0.01))), str(_m_to.snapped(Vector3(0.01, 0.01, 0.01)))])
		return true
	climb_up = 0.0
	if not jump or not old_moves() or _jump_lock or p.down or p.prone or dive > 0.0 or skid > 0.0:
		return false
	var floor_on: bool = p.is_on_floor()
	var fwd: Vector3 = Basis(Vector3.UP, p.head.rotation.y) * Vector3.FORWARD
	var flat := Vector2(p.velocity.x, p.velocity.z)
	if flat.length() > 1.0 and Vector3(flat.x, 0.0, flat.y).normalized().dot(fwd) < 0.4:
		return false # going another way
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var feet: Vector3 = p.global_position
	var skip: Array[RID] = [p.get_rid()]
	var wall := {}
	for h: float in [0.3, 0.75, 1.15]:
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * h, feet + Vector3.UP * h + fwd * 0.9, PH.LAYER_WORLD, skip))
		if not wall.is_empty():
			break
	if wall.is_empty():
		return false
	var n: Vector3 = wall["normal"]
	if absf(n.y) > 0.35 or -n.dot(fwd) < 0.55:
		return false
	var into := -Vector3(n.x, 0.0, n.z).normalized()
	var face: Vector3 = wall["position"]
	var col := face + into * 0.25
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(col.x, feet.y + PH.MANTLE_HIGH + 0.3, col.z), Vector3(col.x, feet.y + 0.15, col.z), PH.LAYER_WORLD, skip))
	if top.is_empty() or (top["normal"] as Vector3).y < 0.7:
		return false
	var top_y: float = (top["position"] as Vector3).y
	var rise := top_y - feet.y
	if rise > PH.MANTLE_HIGH or rise < (PH.MANTLE_LOW if floor_on else 0.25) or (not floor_on and top_y - _floor_y > PH.MANTLE_TOP):
		return false
	if _blocked(space, Vector3(feet.x, top_y + 0.06, feet.z), skip):
		return false # no room above
	var past := face + into * 1.0
	var thin := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(past.x, top_y + 0.1, past.z), Vector3(past.x, top_y - 0.4, past.z), PH.LAYER_WORLD, skip)).is_empty()
	var up_at := Vector3(feet.x, top_y + 0.06, feet.z)
	var to := Vector3(past.x, top_y + 0.06, past.z)
	var over: bool = thin and not _blocked(space, to, skip) and not p.test_move(Transform3D(Basis.IDENTITY, up_at), to - up_at)
	if not over: # (onto it: the way there must be clear too)
		to = Vector3(face.x, top_y + 0.06, face.z) + into * 0.5
		if _blocked(space, to, skip) or p.test_move(Transform3D(Basis.IDENTITY, up_at), to - up_at):
			return false
	var up_time := 0.2 + 0.2 * rise
	var on_time := 0.3 if over else 0.22
	_m_rise = top_y + 0.06 - feet.y
	_m_up = _m_rise / up_time
	_m_way = Vector3(to.x - feet.x, 0.0, to.z - feet.z) / on_time
	mantle = up_time + on_time
	_m_to = to
	_jump_lock = true
	sprinting = false
	_ready_in = maxf(_ready_in, mantle + 0.18)
	Sfx.play_at(game, "mantle", p.global_position + Vector3.UP * 1.0, -5.0)
	if p.is_multiplayer_authority():
		print("[PH] %s climbs %s a %.2f m ledge" % [p.display_name, "over" if over else "onto", rise])
	return mantling(delta, false)


## Would a standing person with their feet at `at` be inside something?
func _blocked(space: PhysicsDirectSpaceState3D, at: Vector3, skip: Array[RID]) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = PropLibrary.human_shape()
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.92)
	q.collision_mask = PH.LAYER_WORLD
	q.exclude = skip
	return not space.intersect_shape(q, 1).is_empty()


# ------------------------------------------------------------------ shooting

func _wants_eye() -> bool:
	if p.brain != null:
		return p.brain.aim
	if p.is_bot or Net.args.has("ads"):
		return Net.args.has("ads")
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not game.input_blocked() and Input.is_action_pressed("spectate_prev")


## (1.33.1) The hands are busy for `seconds` (a drink from a machine): the gun stays down and quiet till then.
func hold_fire(seconds: float) -> void:
	_ready_in = maxf(_ready_in, seconds)


## Every physics tick of a living player.
func tick(delta: float) -> void:
	_ready_in = maxf(_ready_in - delta, 0.0)
	_bashing = maxf(_bashing - delta, 0.0)
	if crawling(): # (the hands crawl)
		_ready_in = maxf(_ready_in, 0.18)
	if p.weapon != _was_weapon:
		_was_weapon = p.weapon
		_bloom = 0.0
	if _asked > 0.0: # the hands began to reload on their own: did the server agree?
		_asked += delta
		if p.reloading:
			_asked = 0.0
		elif _asked > 1.0:
			_asked = 0.0
			if p.hands:
				p.hands.reload(false)
	if p._since_shot > 1.0:
		p._unseen = 0
	var live: bool = game.phase == PH.Phase.HUNTING
	var pull: bool = p._wants("shoot")
	var g := stats()
	if not pull:
		_let_go = true
	var left := rounds_left()
	var one := Arsenal.by_shell(p.weapon)
	var busy: bool = p.reloading and not one
	if pull and live and (bool(g["auto"]) or _let_go or p.brain != null):
		if left > 0 and not busy and p._fire_cd <= 0.0 and _ready_in <= 0.0 and _bashing <= 0.0 and (_asked <= 0.0 or one):
			_fire(g)
			_let_go = false
		elif left <= 0 and not p.reloading and _asked <= 0.0 and p._fire_cd <= 0.0:
			_let_go = false
			Sfx.play_ui(p, "dry", -6.0)
			if p.hands:
				p.hands.dry()
			if spare_left() > 0:
				reload()
			else:
				_fall_back()
	elif live and left <= 0 and not p.reloading and _asked <= 0.0 and p._since_shot > 0.25 and spare_left() > 0 and p.alive: # (nobody forgets that)
		reload()
	var eye: bool = _wants_eye() and not busy and not sprinting and _ready_in <= 0.05 and _asked <= 0.0 and _bashing <= 0.0 and not p.down
	if eye != p.aiming:
		p.aiming = eye
		Sfx.play_ui(p, "ads", -10.0)
	var scope: bool = Arsenal.scoped(p.weapon) and eye and ads > 0.86
	if scope != p.zoomed:
		p.zoomed = scope
		if scope:
			Sfx.play_ui(p, "scope", -8.0)


func _fire(g: Dictionary) -> void:
	p._fire_cd = float(g["cool"]) * (PH.PERK_DOUBLE_FIRE if _double() else 1.0)
	var gun: int = p.weapon
	var eased := amount()
	var b: Basis = p.camera.global_transform.basis
	var origin: Vector3 = p.camera.global_position
	var dir := -b.z
	if Arsenal.pellets(gun) == 1: # (where pellets go the server rolls)
		var cone := tan(deg_to_rad(spread_deg()))
		var ang := randf() * TAU
		var r := sqrt(randf()) * cone
		dir = (dir + b.x * cos(ang) * r + b.y * sin(ang) * r).normalized()
	var bloom: Array = g["bloom"]
	_bloom = minf(_bloom + float(bloom[0]), float(bloom[1]))
	if p.brain == null:
		var n: int = p._shot_index
		var steady := lerpf(1.0, 0.72, eased) * (0.82 if p.crouching else 1.0)
		var up := float(g["up"]) * (1.0 if not bool(g["auto"]) else lerpf(1.25, 0.8, clampf(n / 8.0, 0.0, 1.0)))
		var side := float(g["side"])
		var way := randf_range(-side, side) if not bool(g["auto"]) or n < 3 else sin(float(n) * 0.5 + 0.6) * side + randf_range(-side, side) * 0.35
		var kick := Vector2(deg_to_rad(up), deg_to_rad(way)) * steady
		p._climb += kick
		p._recoil_back += kick * (0.5 if bool(g["auto"]) else 0.72)
		p._shot_index += 1
	if p.hands:
		p.hands.fired()
		p.work_sound()
		if rounds_left() <= 5 and int(g["mag"]) > 8 and Arsenal.pellets(gun) == 1:
			Sfx.play_ui(p, "dry", -15.0)
	if DisplayServer.get_name() != "headless":
		game.fight.own_shot(p, origin, dir)
	if not p.multiplayer.is_server():
		p._unseen += 1
	p._since_shot = 0.0
	p._server_shoot.rpc_id(1, origin, dir, gun)


## Nothing left for this gun at all: the other one comes out.
func _fall_back() -> void:
	var other: int = p.gun_b if p.weapon == p.gun_a else p.gun_a
	if other >= 0 and p.mag_of(other) + p.spare_of(other) > 0:
		take(other)


## The spread cone now, in degrees.
func spread_deg() -> float:
	var g := stats()
	if Arsenal.pellets(p.weapon) > 1:
		return float(g["hip"]) * lerpf(1.0, float(g["aim"]), amount())
	var s := float(g["hip"])
	s += float(g["walk"]) * clampf(Vector2(p.velocity.x, p.velocity.z).length() / PH.FIGHT_SPRINT, 0.0, 1.0)
	if not p.is_on_floor():
		s += float(g["air"])
	if p.crouching:
		s *= 0.75
	if Arsenal.scoped(p.weapon): # dead straight only once the eye is at the scope
		return s * (1.0 - smoothstep(0.75, 0.97, ads))
	return s * lerpf(1.0, float(g["aim"]), amount()) + _bloom * lerpf(1.0, 0.45, amount())


## A blow with the gun, for whoever is too close to shoot at.
func bash() -> void:
	if not p.alive or p.down or _bashing > 0.0 or game.phase != PH.Phase.HUNTING:
		return
	if p.reloading or _asked > 0.0:
		p._server_cancel_reload.rpc_id(1)
		_asked = 0.0
	_bashing = PH.BASH_EVERY
	_ready_in = maxf(_ready_in, 0.45)
	p.aiming = false
	if p.hands:
		p.hands.bash()
	Sfx.play_ui(p, "boost", -12.0)
	if game.fight.mode == PH.Mode.ZOMBIES: # (1.33.0) the knife lunges at one of them a little way off
		var eye: Vector3 = p.head.global_position
		var way: Vector3 = -p.head.global_basis.z
		var flat := Vector2(way.x, way.z).normalized()
		var best := 3.3
		var to_best := Vector3.ZERO
		for s: Horde.Seen in game.fight.horde.seen.values():
			var to: Vector3 = s.at + Vector3.UP * 1.1 - eye
			var d := Vector2(to.x, to.z).length()
			if d > 1.2 and d < best and absf(to.y) < 1.4 and Vector2(to.x, to.z).normalized().dot(flat) > 0.82:
				best = d
				to_best = to
		if to_best != Vector3.ZERO:
			p._knockback = Vector3(to_best.x, 0, to_best.z).normalized() * clampf(best * 3.4, 5.0, 10.0)
			Sfx.play_ui(p, "knife_lunge", -4.0)
	p._server_bash.rpc_id(1)


## How far the gun is up, eased.
func amount() -> float:
	return ease(ads, -2.0)


func settle(delta: float) -> void:
	if not p.is_bot and game.fight.choosing(p) and (_told != game.round_num or (Loadouts.on(game) and _told_what != _role_key())): # (the saved choice counts without a key pressed)
		_told = game.round_num
		if Loadouts.on(game):
			_tell_role()
		else:
			game.fight.ask_gun(pick)
	if p._since_shot > 0.06:
		_bloom = maxf(_bloom - float((stats()["bloom"] as Array)[2]) * delta, 0.0)


## The field of view the gun asks for; also moves the gun to the eye and back.
func view(delta: float) -> float:
	var g := stats()
	var takes := float(g["ads"]) * (0.7 if _quick() else 1.0) * Loadouts.aim(p.role)
	ads = move_toward(ads, 1.0 if p.aiming else 0.0, delta / takes)
	if p.zoomed:
		return Settings.fov * float(g["zoom"])
	var fov := lerpf(Settings.fov, Settings.fov * (0.8 if Arsenal.scoped(p.weapon) else float(g["zoom"])), amount())
	return fov + (4.0 if sprinting and not p.down else 0.0)


func rounds_left() -> int:
	return maxi(p.mag_of(p.weapon) - (p._unseen if int(game.rule("ammo")) < 2 else 0), 0)


func spare_left() -> int:
	return p.spare_of(p.weapon)


# ------------------------------------------------------------------ reloading and changing guns

func takes_to_reload() -> float:
	return float(stats()["reload"]) * (PH.PERK_QUICK_LOAD if _quick() else 1.0)


func reload() -> void:
	if not p.alive or p.reloading or _asked > 0.0 or p._fire_cd > 0.5 or spare_left() <= 0:
		return
	if game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING:
		return
	if rounds_left() >= p.mag_full(p.weapon):
		return
	_asked = 0.001
	p.aiming = false
	if p.hands: # (at once: the server's yes is a moment away)
		p.hands.reload(true, rounds_left() <= 0, takes_to_reload())
	p._server_reload.rpc_id(1)


## The server says we reload: true when the hands are already doing it.
func began() -> bool:
	var ours := _asked > 0.0
	_asked = 0.0
	return ours


## Take gun number `gun` in the hands.
func take(gun: int) -> void:
	if not p.alive or gun == p.weapon or gun < 0 or (gun != p.gun_a and gun != p.gun_b) or p.down and gun != Arsenal.PISTOL:
		return
	if p.reloading or _asked > 0.0:
		p._server_cancel_reload.rpc_id(1)
		_asked = 0.0
	_last = p.weapon
	_ready_ms[p.weapon] = Time.get_ticks_msec() + int(p._fire_cd * 1000.0)
	p.weapon = gun
	p._unseen = 0
	p.zoomed = false
	p.aiming = false
	ads = 0.0
	slide = 0.0
	_bloom = 0.0
	p._fire_cd = maxf((int(_ready_ms.get(gun, 0)) - Time.get_ticks_msec()) / 1000.0, 0.0) # (its own: a bolt is not worked in the pocket)
	_ready_in = 0.42 if not _quick() else 0.28
	if p.hands:
		p.hands.change(gun)
	Sfx.play_ui(p, "weapon_switch", -6.0)


func other() -> void:
	if game.fight.mode == PH.Mode.ZOMBIES and p.weapon == p.gun_b and int(p.get_meta("third", -1)) >= 0: # (1.33.0) Third Hand Tonic: the gun on the back
		game.fight.horde.shop._swap_third.rpc_id(1)
		return
	take(p.gun_b if p.weapon == p.gun_a else p.gun_a)


## A number key: the guns in our hands, or the choice for the next life.
func number(i: int) -> void:
	if game.fight.choosing(p):
		if Loadouts.on(game):
			if i < Loadouts.FIRST_CUSTOM + Loadouts.CUSTOM:
				choose_role(i)
		elif i < Arsenal.SLOTS.size():
			var slot: Array = Arsenal.SLOTS[i]
			var at := slot.find(pick)
			choose(int(slot[(at + 1) % slot.size()]) if at >= 0 else int(slot[0]))
		return
	if i == 0:
		take(p.gun_a)
	elif i == 1:
		take(p.gun_b)
	elif i >= 2 and i <= 2 + Streaks.BONUS and game.fight.streaks.on() and p.alive: # (1.34.0) keys 3 to 6: the score streaks
		game.fight.streaks.call_in(i - 2)


func choose(gun: int) -> void:
	if gun == pick and p.gun_a == gun:
		return
	pick = gun
	Settings.fight_gun = gun
	if not p.is_bot:
		Settings.save()
	Sfx.play_ui(p, "weapon_switch", -6.0)
	game.fight.ask_gun(gun)


## A class for the next life; its key again changes the class's gun.
func choose_role(role: int) -> void:
	if Loadouts.slot(role) < 0:
		var guns := (Loadouts.GUNS[role] as Array).size()
		if role == Settings.fight_role and p.role == role:
			Settings.fight_role_gun[role] = (int(Settings.fight_role_gun[role]) + 1) % guns
	Settings.fight_role = role
	if not p.is_bot:
		Settings.save()
	Sfx.play_ui(p, "class_pick", -6.0)
	_tell_role()


func _role_key() -> String:
	var s := Loadouts.slot(Settings.fight_role)
	return str(Settings.fight_role) + (str(Settings.custom_classes[s]) if s >= 0 else "")


## Sends the class we want to the server: one of the five, or one of our own.
func _tell_role() -> void:
	_told_what = _role_key()
	var s := Loadouts.slot(Settings.fight_role)
	if s >= 0:
		game.fight.ask_custom(Settings.custom_classes[s])
	else:
		game.fight.ask_role(Settings.fight_role, int(Settings.fight_role_gun[Settings.fight_role]))


## The class and gun we have asked for (the cards show it before the server has answered).
func role_wanted() -> Array:
	return [Settings.fight_role, int(Settings.fight_role_gun[Settings.fight_role]) if Loadouts.slot(Settings.fight_role) < 0 else 0]


func wheel(_way: int) -> void:
	var now := Time.get_ticks_msec()
	if now - _wheel_ms < 180: # (one notch, one change)
		return
	_wheel_ms = now
	other()


## The server gave us these guns: hold the right one.
func armed_with(gun: int) -> void:
	p.weapon = gun
	p._unseen = 0
	ads = 0.0
	_asked = 0.0
	if p.hands:
		p.hands.change(gun)
