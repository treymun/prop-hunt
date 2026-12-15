import re
f="C:/PropHunt/scripts/player.gd"
s=open(f,newline='').read()
def rep(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:120])
    s=s.replace(a,b)
def cut(a,b,new,incl_end=False):
    "replace from a (incl) to b (excl)"
    global s
    assert s.count(a)==1,(s.count(a),a[:100])
    i=s.index(a); j=s.index(b,i+len(a))
    s=s[:i]+new+s[j:]
# --- state
rep("""var ammo := 0 # Last Stand rifle rounds left (server-owned, synced)
var ak_ammo := 0 # AK magazine rounds left (server-owned, synced)
""","""var ammo := 0: # Last Stand rifle rounds left (server-owned, synced)
	set(v):
		_unseen = maxi(_unseen - maxi(ammo - v, 0), 0)
		ammo = v
var ak_ammo := 0: # AK magazine rounds left (server-owned, synced)
	set(v):
		_unseen = maxi(_unseen - maxi(ak_ammo - v, 0), 0)
		ak_ammo = v
var _unseen := 0 # owner: shots fired that the server's count does not show yet
""")
rep("""		if is_multiplayer_authority():
			_animate_reload(v)
""","""		var empty := ak_ammo <= 0
		if hands:
			hands.reload(v, empty)
""")
rep("""			for step: Array in [[0.22, "mag_out", -2.0], [0.88, "mag_in", -1.0], [0.45, "bolt", -1.0]]:
""","""			for step: Array in [[0.22, "mag_out", -2.0], [0.88, "mag_in", -1.0], [0.40, "bolt", -1.0]]:
				if str(step[1]) == "bolt" and hands and not empty:
					continue # a round is still in the chamber: nothing to pull (others always see and hear the handle)
""")
rep("var _reload_tween: Tween\n","")
rep("""var _gun_away := false # round over: no gun in the view
var _away_t := 0.0 # 0..1 through lowering it
""","""var _gun_away := false # round over: no gun in the view
""")
cut("var view_gun: Node3D # first-person gun","var flashlight: SpotLight3D","""var hands: ViewGun = null # owner, on a screen: the first-person guns and arms
""")
cut("const AK_VIEW_POS","var zoomed := false","")
cut("var _bob_t := 0.0","var aiming := false","""var _wall_near := 0.0 # owner: 0..1, how close the thing in front of us is
""")
rep("var aiming := false # owner: AK aimed down the sights (right click)","var aiming := false # owner: the gun is up at the eye (right click)")
cut("var _kick := 0.0 # owner","var _reload_snd: Tween","")
rep("""var _recoil_back := Vector2.ZERO # owner: recoil (radians) still to pull back after a burst
""","""var _recoil_back := Vector2.ZERO # owner: recoil (radians) still to pull back after a burst
var _climb := Vector2.ZERO # owner: recoil (radians) the view has still to rise by: a shot pushes, it does not jump
""")
rep("""var _knockback := Vector3.ZERO # owner: short push away from the shooter when hit
""","""var _knockback := Vector3.ZERO # owner: short push away from the shooter when hit
# Physics runs 60 times a second, the screen maybe 144: what is drawn slides between the last two ticks (_draw_between).
var _head_at := Vector3(0, 1.6, 0) # where the head really is (head.position is moved off it only for drawing)
var _tag_at := Vector3.ZERO # the same for the name tag
var _eye_off := 0.0 # owner: the eye glides down to a crouch and up a step instead of jumping
var _seen_was := Vector3.ZERO # the eye (other players: the body) one tick ago...
var _seen_now := Vector3.ZERO # ...and now
""")
rep("""			head.position = Vector3(0, 1.1 if crouching else 1.6, 0)
			if is_multiplayer_authority():
				print(""","""			_set_eye(1.1 if crouching else 1.6)
			if is_multiplayer_authority():
				print(""")
cut("""	view_gun = Weapons.make_ak47(false)
""","""	MapWeather.dry(camera)
""","")
# --- form
rep("""		head.position = Vector3(0, 1.1 if crouching else 1.6, 0)
		spring.spring_length = 0.0
	else:
		head.position = Vector3(0, height + 0.4, 0)
""","""		_set_eye(1.1 if crouching else 1.6)
		spring.spring_length = 0.0
	else:
		_eye_off = 0.0
		head.position = Vector3(0, height + 0.4, 0)
		_head_at = head.position
""")
rep("""	name_label.position = Vector3(0, coll_height + 0.35, 0)
""","""	name_label.position = Vector3(0, coll_height + 0.35, 0)
	_tag_at = name_label.position
""")
cut("""	var local_view := is_multiplayer_authority() and alive
""","""## Owner, going out: the sights""","""

""")
# --- process
rep("""func _process(_delta: float) -> void:
	_update_flashlight()
""","""func _process(_delta: float) -> void:
	_draw_between()
	if is_multiplayer_authority():
		_frame_view(_delta)
	_update_flashlight()
""")
rep("""func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
""","""func _physics_process(delta: float) -> void:
	_settle_drawn()
	_tick(delta)
	var at := global_position + (head.position if is_multiplayer_authority() else Vector3.ZERO)
	_seen_was = _seen_now if at.distance_squared_to(_seen_now) < 1.4 else at # (further: it was moved there, not walked)
	_seen_now = at
	_head_at = head.position


## Everything back where it really is, before anything asks.
func _settle_drawn() -> void:
	if head.position != _head_at:
		head.position = _head_at
	if model.position != Vector3.ZERO:
		model.position = Vector3.ZERO
		name_label.position = _tag_at


## Every drawn frame: the eye, the body and its name tag slide between the last two ticks.
func _draw_between() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var at := _seen_was.lerp(_seen_now, Engine.get_physics_interpolation_fraction())
	if is_multiplayer_authority():
		head.position = at - global_position
		model.position = head.position - _head_at
	else:
		model.position = at - global_position
	if model.position.length_squared() > 1.0: # moved by hand since the last tick
		head.position = _head_at
		model.position = Vector3.ZERO
	name_label.position = _tag_at + model.position


## The eye of a person is `h` above the floor from now on; ours glides there.
func _set_eye(h: float) -> void:
	var same := is_multiplayer_authority() and alive and _built and spring.spring_length == 0.0 and _head_at.y < 1.7
	_eye_off = clampf(_head_at.y - h, -0.6, 0.6) if same else 0.0
	head.position = Vector3(0, h + _eye_off, 0)
	_head_at = head.position


func _tick(delta: float) -> void:
	if not is_multiplayer_authority():
""")
rep("""	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_update_recoil(delta)
""","""	_fire_cd = maxf(_fire_cd - delta, 0.0)
	if absf(_eye_off) > 0.0:
		var eye := _eye_off * exp(-delta * 13.0) if absf(_eye_off) > 0.002 else 0.0
		head.position.y += eye - _eye_off
		_eye_off = eye
""")
rep("""	var can_fire := (team == PH.Team.HUNTER or armed) and ak_ready and (not armed or ammo > 0)
""","""	if _since_shot > 1.0:
		_unseen = 0 # (a shot the server never counted)
	var can_fire := (team == PH.Team.HUNTER or armed) and ak_ready and (not armed or ammo > 0) and rounds_left() != 0
""")
rep("""		game.notice("Out of rifle ammo - hide!")
		Sfx.play_ui(self, "dry", -6.0)
""","""		game.notice("Out of rifle ammo - hide!")
		Sfx.play_ui(self, "dry", -6.0)
		if hands:
			hands.dry()
""")
rep("""		Sfx.play_ui(self, "dry", -6.0)
		_request_reload()
""","""		Sfx.play_ui(self, "dry", -6.0)
		if hands:
			hands.dry()
		_request_reload()
""")
rep("""	# Hunters aim the AK down its sights with right click (--ads forces it for screenshots).
	var want_ads := team == PH.Team.HUNTER and weapon == 0 and alive and not reloading and not armed \\
		and (brain.aim if brain != null else""","""	# Hunters raise the gun to the eye with right click (--ads forces it for screenshots). The shotgun's pellets
	# spread just as wide from there: it is only a closer look.
	var want_ads := team == PH.Team.HUNTER and (weapon == 0 or brain == null) and alive and not reloading and not armed \\
		and (brain.aim if brain != null else""")
cut("""	_ads_t = move_toward(_ads_t, 1.0 if aiming else 0.0, delta / PH.AK_ADS_TIME)
""","""	_footsteps(true)
	_publish()
""","""	if hands:
		var from := camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 1.05, PH.LAYER_WORLD, [get_rid()])
		var stop := get_world_3d().direct_space_state.intersect_ray(ray)
		_wall_near = 0.0 if stop.is_empty() else clampf((1.05 - from.distance_to(stop["position"])) / 0.6, 0.0, 1.0)
""")
rep("""	global_position = xf.origin + col.get_travel()
	apply_floor_snap()
""","""	var was := global_position.y
	global_position = xf.origin + col.get_travel()
	apply_floor_snap()
	var rise := global_position.y - was
	_eye_off = clampf(_eye_off - rise, -0.6, 0.6)
	head.position.y -= rise
""")
rep("""		for g in [view_gun, shotgun_view, sniper_view]:
			Weapons.paint(g, Progress.paint_in(wear))
""","""		if hands:
			hands.dress(Progress.paint_in(wear))
""")
rep("""	_away_t = 0.0
	_body_shown = false
""","""	_body_shown = false
""")
# --- old view code out
cut("""## Owner: view model sway while walking (x/y only; recoil animates z).
""","""## Owner/HUD: how far the AK is raised""","""## Owner: everything about the view that moves with the picture, not with the physics.
func _frame_view(delta: float) -> void:
	_update_recoil(delta)
	if not alive:
		if hands:
			hands.shown = false
			hands.frame(delta)
		return
	_ads_t = move_toward(_ads_t, 1.0 if aiming else 0.0, delta / PH.AK_ADS_TIME)
	var hip_fov := lerpf(Settings.fov, Settings.fov * (PH.AK_ADS_FOV if weapon == 0 else PH.SHOTGUN_ADS_FOV), ads_amount()) - _moment_fov
	camera.fov = lerpf(camera.fov, PH.SNIPER_ZOOM_FOV if zoomed else hip_fov, 1.0 - exp(-delta * 20.0))
	_frame_gun(delta)
	_update_scope_sway(delta)


func _frame_gun(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var game := _game()
	var gunner := team == PH.Team.HUNTER or armed
	if hands == null:
		if not gunner:
			return
		hands = ViewGun.new()
		hands.cam = camera
		camera.add_child(hands)
		hands.dress(Progress.paint_in(wear))
	var h := hands
	h.shown = gunner and not _body_shown and camera.fov > (PH.SNIPER_ZOOM_FOV + 12.0 if armed else 0.0)
	h.away = _gun_away
	if gunner:
		h.wear(ViewArms.look_of(PropLibrary.character_scene(-1 if armed else look)))
	var kind := ViewGun.SNIPER if armed else weapon
	if h.kind != kind:
		h.change(kind)
	var flat := Vector3(velocity.x, 0, velocity.z)
	h.speed = flat.length()
	var way := (Basis(Vector3.UP, -head.rotation.y) * flat) / maxf(h.speed, 0.5)
	h.strafe = way.x
	h.advance = -way.z
	h.fall = velocity.y
	h.on_floor = is_on_floor()
	h.sprint = h.speed > lerpf(WALK_SPEED, SPRINT_SPEED, 0.5)
	h.crouch = crouching
	h.aim = ads_amount()
	h.look = Vector2(head.rotation.x, head.rotation.y)
	h.wall = _wall_near
	h.alert = game.phase == PH.Phase.HUNTING
	h.clock = game.time_left
	h.lamp = flashlight.visible
	h.frame(delta)
	while not h.cases.is_empty() and float(h.cases[0][0]) <= 0.0:
		var c: Array = h.cases.pop_front()
		game.own_casing(self, h.port(), h.lens_scale(), int(c[1]) == ViewGun.SHOTGUN)


## Owner/HUD: rounds in the gun as the player knows it, shots the server has not counted yet included (-1 = no count).
func rounds_left() -> int:
	if armed:
		return maxi(ammo - _unseen, 0)
	return maxi(ak_ammo - _unseen, 0) if weapon == 0 else -1


""")
rep("""	_since_shot += delta
	if _since_shot > 0.12:""","""	_since_shot += delta
	if _climb != Vector2.ZERO: # the push of the last shot, spread over a few hundredths of a second
		var rise := _climb * (1.0 - exp(-delta * 48.0)) if _climb.length_squared() > 0.0000001 else _climb
		head.rotation.x += rise.x
		head.rotation.y += rise.y
		_climb -= rise
	if _since_shot > 0.12:""")
cut("""func _view_bob(delta: float) -> void:
""","""## The grenade still in this player's hand""","")
cut("""	var who: HunterBody = _arms if _arms and _arms.visible else (body if model.visible else null)
	return who.ball if who and""","""## Where that hand was""","""	if hands and hands.shown:
		return hands.held_grenade()
	var who: HunterBody = body if model.visible else null
	return who.ball if who and who.ball and who.ball.visible else null


""")
rep("""	var who: HunterBody = _arms if _arms and _arms.visible else (body if model.visible else null)
""","""	if hands and hands.shown:
		return hands.throwing_hand()
	var who: HunterBody = body if model.visible else null
""")
rep("""	camera.rotation = base
""","""	if hands:
		base += hands.punch * (PI / 180.0)
	camera.rotation = base
""")
rep("""		_animate_reload(false)
		_server_cancel_reload.rpc_id(1)
	var old := _view_model()
	weapon = w
	_swap_from = old
	_swap_t = 0.0
	_work_t = -1.0
	_view_bob(0.0)
""","""		_server_cancel_reload.rpc_id(1)
	weapon = w
	if hands:
		hands.change(w)
""")
rep("""## Owner: ask the server to reload the AK. R still locks rotation for props.
func _request_reload() -> void:
""","""## Owner: R with nothing to reload: have a look at the gun (or at the time).
func _fiddle() -> void:
	if hands and alive and hands.shown and not reloading and not zoomed and not aiming and (armed or weapon == 1 or rounds_left() >= PH.AK_MAG):
		hands.inspect()


## Owner: ask the server to reload the AK. R still locks rotation for props.
func _request_reload() -> void:
""")
rep("""			_request_reload() # hunters: reload the AK
""","""			_fiddle()
			_request_reload() # hunters: reload the AK
""")
cut("""## Owner: drop the AK magazine out and slide it back in over the reload time.
""","""func _shoot() -> void:
""","")
cut("""	if _swap_from != null: # firing straight after a switch""","""	var origin := camera.global_position
""","")
rep("""			head.rotation.x += kick.x
			head.rotation.y += kick.y
			_recoil_back""","""			_climb += kick
			_recoil_back""")
cut("""			head.rotation.x += 0.035 if armed else 0.025
""","""	_since_shot = 0.0
	_server_shoot""","""			var push := Vector2(0.035 if armed else 0.025, randf_range(-0.004, 0.004))
			_climb += push
			_recoil_back += push * 0.55
		if hands:
			hands.fired()
		else:
			add_camera_shake((PH.SHOOT_SHAKE_SNIPER if armed
				else (PH.SHOOT_SHAKE_SHOTGUN if weapon == 1 else PH.SHOOT_SHAKE_DEG)) * (1.0 - ads * 0.4))
		_game().own_shot(self, origin, dir)
	if not multiplayer.is_server():
		_unseen += 1
""")
rep("""	_throw_t = 0.0
	Sfx.play_ui(self, "grenade_pin", -6.0)
""","""	if hands:
		hands.throw()
	Sfx.play_ui(self, "grenade_pin", -6.0)
""")
cut("""	if _reload_tween and _reload_tween.is_valid():
		_reload_tween.kill()
	_reload_off = Vector3.ZERO
""","""	aiming = false
	_ads_t = 0.0
	_bloom = 0.0
""","""	if hands:
		hands.fresh()
	_climb = Vector2.ZERO
	_unseen = 0
""")
rep("""	var gun := _view_model()
	if armed and zoomed and is_multiplayer_authority():
		return camera.global_position - camera.global_transform.basis.y * 0.08 # from the scope's centre
	return gun.get_node("Muzzle").global_position
""","""	if hands and hands.shown:
		return hands.muzzle()
	return camera.global_position - camera.global_transform.basis.y * 0.08 # from the scope's centre
""")
open(f,"w",newline='').write(s)
f="C:/PropHunt/scripts/prop_view.gd"
s=open(f,newline='').read()
rep("var drop: float = _p.head.position.y + lift","var drop: float = _p._head_at.y + lift")
rep("maxf(EYE_MAX - _p.head.position.y, 0.0)","maxf(EYE_MAX - _p._head_at.y, 0.0)")
open(f,"w",newline='').write(s)
f="C:/PropHunt/scripts/ph.gd"
s=open(f,newline='').read()
s2=s.replace("const AK_ADS_MOVE := 0.6","const SHOTGUN_ADS_FOV := 0.84 # the shotgun at the shoulder: a closer look, the same spread\nconst AK_ADS_MOVE := 0.6")
assert s2!=s; open(f,"w",newline='').write(s2)
