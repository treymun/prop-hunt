extends CharacterBody3D
## One player, built entirely in code (see setup()).
##
## Two synchronizers:
##   InputSync - authority = this player's own peer: sync_pos, sync_look, sync_model_yaw, prop_id
##   StateSync - authority = server: team, health, max_health, alive, score, armed
## Other peers don't copy sync_* straight onto the body: they glide towards them
## (_follow_remote) so remote players move smoothly between network updates.
## Setters on synced properties refresh the look on every peer.

const WALK_SPEED := 6.0
const SPRINT_SPEED := 9.5
const BASE_MOUSE_SENS := 0.0025
const HUMAN_HEIGHT := 1.8
const PROP_CAMERA_DISTANCE := 3.5

var peer_id := 0
var display_name := "Player"
var is_bot := false
var brain: BotBrain = null # --practice-bot: the smarter bot brain (owner side only)

# --- InputSync (owner) ---
var sync_pos := Vector3.ZERO
var sync_look := Vector3.ZERO # (pitch, yaw) of the head, and the owner's clock when it looked there
var sync_model_yaw := 0.0
var prop_id := -1:
	set(v):
		var old := prop_id
		if v != old and _server_refuses_form(old, v):
			return # the server keeps the old form; the owner was told to switch back
		prop_id = v
		_apply_form()
		if v != old:
			_server_on_form_changed()
			if old >= 0 and v >= 0 and is_inside_tree(): # a disguise swap, not the first spawn
				Sfx.play_at(self, "morph", global_position + Vector3.UP * 0.5, -4.0)
var weapon := 0: # hunter choice: 0 = AK-47, 1 = shotgun; the shooter modes have all the guns of Arsenal (owner-synced)
	set(v):
		weapon = clampi(v, 0, Arsenal.COUNT - 1)
		_apply_form()

# --- StateSync (server) ---
var team: int = PH.Team.NONE:
	set(v):
		team = v
		_apply_form()
var health: int = PH.PLAYER_HEALTH
var max_health: int = PH.PLAYER_HEALTH
var alive := true:
	set(v):
		if alive and not v:
			_drop_view()
		var back := v and not alive
		alive = v
		if back and watch != null:
			watch.back()
		if alive and free_cam: # next round: always respawn in follow-cam
			free_cam = false
			free_cam_fast = false
			print("[PH] %s: free cam reset (respawn)" % Net.local_name)
		_apply_form()
var score := 0
var finds := 0 # match stats shown on the Tab scoreboard (server-owned, synced)
var taunts := 0
var taunt_wheel_open := false # owner: the taunt key is held and the wheel is up
var taunt_pick := 0 # owner: the wheel's highlighted size (PH.TAUNT_TIERS index)
var _taunt_held := 0.0
var _taunt_aim := Vector2.ZERO
var _taunt_cd_total := 0.0 # owner: the running cooldown's full length (for the wheel's countdown)
var _last_taunt_tier := 0 # server: the last taunt's size (its cooldown applies)
var deaths := 0 # times this match the player was killed (server-owned, synced)
var survived := 0.0 # seconds alive during hunts this match
var armed := false: # Last Stand: the last prop has a sniper rifle
	set(v):
		if v == armed:
			return
		armed = v
		if v:
			_leave_prop_ways()
		_apply_form()
		_settle_in_shape()
var look := 0: # hunter character model (index into PropLibrary.HUNTER_MODELS), picked by the server each round
	set(v):
		look = v
		_apply_form()
var ammo := 0: # Last Stand rifle rounds left (server-owned, synced)
	set(v):
		_unseen = maxi(_unseen - maxi(ammo - v, 0), 0)
		ammo = v
var ak_ammo := 0: # AK magazine rounds left (server-owned, synced)
	set(v):
		_unseen = maxi(_unseen - maxi(ak_ammo - v, 0), 0)
		ak_ammo = v
var _unseen := 0 # owner: shots fired that the server's count does not show yet
var reloading := false: # server-owned: AK reload in progress
	set(v):
		if v == reloading:
			return
		reloading = v
		if gunning():
			_show_reload(v)
			return
		var empty := ak_ammo <= 0
		if hands:
			hands.reload(v, empty)
		if _reload_snd and _reload_snd.is_valid():
			_reload_snd.kill()
		_reload_snd = null
		if v and is_inside_tree(): # mag out, mag in, bolt: timed to the view model animation
			_reload_snd = create_tween()
			for step: Array in [[0.22, "mag_out", -2.0], [0.88, "mag_in", -1.0], [0.40, "bolt", -1.0]]:
				if str(step[1]) == "bolt" and hands and not empty:
					continue # a round is still in the chamber: nothing to pull (others always see and hear the handle)
				_reload_snd.tween_interval(float(step[0]))
				_reload_snd.tween_callback(func() -> void:
					Sfx.play_at(self, str(step[1]), global_position + Vector3.UP * 1.2, float(step[2])))
# The shooter modes (1.30.0), all server-owned and synced:
var side := 0: # PH.RED or PH.BLUE, 0 = everyone for themselves
	set(v):
		side = v
		_apply_form()
var gun_a := -1 # the two guns carried (Arsenal numbers, -1 = none)...
var gun_b := -1
var mag_a := 0: # ...the rounds in them...
	set(v):
		_count_round(gun_a, mag_a, v)
		mag_a = v
var mag_b := 0:
	set(v):
		_count_round(gun_b, mag_b, v)
		mag_b = v
var spare_a := 0 # ...and in the pockets
var spare_b := 0
var better := 0 # bits: the guns the workbench has improved
var perks := 0 # bits: Perks
var cash := 0 # points to spend (the zombie mode; Bomb's money)
var role := -1 # the class (Loadouts) of this life, -1 = none (1.31.0)
var piloting := false # (1.34.0, our own player) steering a Sky Rocket: the mouse steers it, the body waits
var armor := 0 # Bomb: the vest, 0..100 (BuyMenu)
var gear := 0 # Bomb: bits BuyMenu.HELMET, BuyMenu.KIT
var down := false: # knocked out: crawls and waits for help
	set(v):
		if v == down:
			return
		down = v
		if down and gunner != null:
			gunner.fresh()
var shielded := false # just came back: nobody can hurt it yet
var gunner: Gunner = null # owner: the trigger and the legs in the shooter modes
var scanner_uses := 0 # hunter scanner pings left this round (server-owned, synced)
var grenades_left := 0 # hunter grenades left this round (server-owned, synced)
var kit := -1 # hunter: the extra tool of this round (HunterKit; server-owned, synced)
var away := false # nobody at the keyboard: sits out (HouseRules; server-owned, synced)
var kit_uses := 0 # how often it can still be used (server-owned, synced)
var clones_left := 0 # prop decoy-clone uses left this round (server-owned, synced)
var throws_left := 0 # prop: thrown voices left this round (server-owned, synced)
var my_vote := -1 # local: map id chosen this ROUND_OVER
var sprayed_ack := false # local: the server confirmed a decoy shot (bot-spray test hook)
var _dry_notified := false
var _ak_dry_notified := false
var _speed_burst_left := 0.0 # owner: seconds of escape burst left
var _seen := false # local hunter: the Last Stand sniper has a clear line to us (the heartbeat)
var _seen_ms := 0
var _burst_waits := 0.0 # owner: hit while frozen - s in which the first step still starts the burst
var _shaken := 0.0 # owner: hit while frozen - s in which a movement key ends the freeze
var _let_go := false # owner, hold-to-freeze: broken out, the key has to be pressed again
var careful := false # owner: aim key held as a prop - closer view, creeping, the wheel turns in steps
var _care := 0.0 # ...how far the view has glided in, 0..1
var _turn_to := NAN # ...the way it is turning to (model yaw)
var _step_pace := 0.0 # how fast this prop has been going lately, m/s (for how loud it scrapes)
var _kill_cam_left := 0.0 # owner, when dead: seconds of killer-view camera left
var _kill_cam_killer: Node3D
var _kill_cam_target := Vector3.ZERO
var _kill_cam_weapon := ""
var _film: SnipedFilm = null # owner: shot with the rifle, this runs in the place of the kill cam
var _gun_away := false # round over: no gun in the view
var _stand_left := 0.0
var _stand_phase := -1
var _mirrored := false # our own body is up for the mirror (show_in_mirror)
var _body_shown := false # the camera is not in our head: draw our own body
var _scan_glow: Node3D # local-only scanner glow on this prop
var _health_tag: Label3D # local-only health readout above a prop the local hunter hit
var _health_tag_left := 0.0
var _tag_look := 0.0
var _tag_seen := true
var _scan_ms := 0 # (1.32.0) the scanner key twice in a blink counts once
var _heartbeat: AudioStreamPlayer # local hunter: sniper-scope proximity heartbeat
var body: HunterBody = null # the person (hunter, Last Stand sniper, lobby), null while disguised
var _held := -1 # the weapon last put in the body's hands
var _wave_in := -1.0 # lobby: seconds until this person waves
var _was_reloading := false
var pick: PropPick = null # what the disguise key would turn us into (only for the person at this screen)
var prop_anim: PropAnim = null # a disguised prop's movement, taunt dance and disguise change
var _anim_prev_pos := Vector3.ZERO
var _anim_prev_yaw := 0.0
var _check_pos := Vector3.ZERO # server: last accepted reported position
var _check_ms := 0
var _check_bad := 0
var _teleport_hack_done := false
var _teleport_started := false
var _late_join_logged := false
var room_name := "" # local owner: named map room at our position (HUD label)
var _last_room := ""

var head: Node3D
var spring: SpringArm3D
var camera: Camera3D
var model: Node3D
var _visual_key := ""
var collision: CollisionShape3D
var name_label: Label3D
var wear := 0: # owner: level, hat, gun paint and favourite taunt in one number (Progress.pack, synced in InputSync)
	set(v):
		if v != wear:
			wear = v
			_dress_up()
var hands: ViewGun = null # owner, on a screen: the first-person guns and arms
var flashlight: SpotLight3D # hunters carry one at night
var flashlight_on := true # owner: toggle with L; synced so the beam hides for everyone
var flashlight_depleted := false # owner: the battery ran out, waiting to recharge enough to come back
var battery := 1.0 # owner: flashlight charge, local HUD only
var zoomed := false # owner: looking through the sniper scope
var _wall_near := 0.0 # owner: 0..1, how close the thing in front of us is
var aiming := false # owner: the gun is up at the eye (right click)
var _ads_t := 0.0 # owner: 0 = hip, 1 = fully aimed
var _reload_snd: Tween = null
var _bloom := 0.0 # owner: AK spread bloom (degrees)
var _since_shot := 10.0
var _shot_index := 0 # owner: position in the AK recoil pattern
var _recoil_back := Vector2.ZERO # owner: recoil (radians) still to pull back after a burst
var _climb := Vector2.ZERO # owner: recoil (radians) the view has still to rise by: a shot pushes, it does not jump
var _sway_t := 0.0 # scope sway noise phase
var _sway := Vector3.ZERO # owner: how far the scope has drifted off the head's look right now
var _sway_scale := 1.0 # 1 = normal drift, ~0 = steadied
var _steady_left := PH.SCOPE_STEADY_TIME # remaining steady aim this scope session
var _steadying := false
var _shake_left := 0.0 # camera hit/shoot shake, owner only
var _shake_duration := 0.14
var _shake_amp := 0.0
var _shake_t := 0.0
var _pace := Vector3.ZERO # owner: how the legs (or wheels) carry us right now
var _knockback := Vector3.ZERO # owner: short push away from the shooter when hit
# Physics runs 60 times a second, the screen maybe 144: what is drawn slides between the last two ticks (_draw_between).
var _head_at := Vector3(0, 1.6, 0) # where the head really is (head.position is moved off it only for drawing)
var _tag_at := Vector3.ZERO # the same for the name tag
var _eye_off := 0.0 # owner: the eye glides down to a crouch and up a step instead of jumping
var _seen_was := Vector3.ZERO # the eye (other players: the body) one tick ago...
var _seen_now := Vector3.ZERO # ...and now

var rotation_locked := false
var freezing := false # owner: C toggles (or holds, see Settings.freeze_toggle) a prop perfectly still: no move, jump, turn or knockback (synced in InputSync)
var crouching := false: # owner: hunters crouch to move quietly (synced in InputSync)
	set(v):
		if v == crouching:
			return
		crouching = v
		if _built and is_inside_tree() and current_form() < 0:
			_stance_changed()
			if is_multiplayer_authority():
				print("[PH] %s: %s" % [Net.local_name, "crouched" if crouching else "stood up"])
var climbing := false # owner: climbing a ledge (1.35.2, Gunner.mantling): the others see the climb (synced in InputSync)
var prone := false: # owner: on the belly (1.35.1, the shooter modes but Bomb: Gunner.stance); it is crouching too (synced in InputSync)
	set(v):
		if v == prone:
			return
		prone = v
		if _built and is_inside_tree() and current_form() < 0:
			_stance_changed()
static var _lying: CapsuleShape3D = null
var stamina := PH.STAMINA_MAX # owner: sprint stamina (hunters and props)
var _stamina_regen := 0.0
var _stamina_exhausted := false
var _stamina_notified := false
var _fire_cd := 0.0
var _taunt_cd := 0.0
var _unstuck_cd := 0.0
var _disguise_cd := 0.0 # owner: seconds until the next disguise change (PH.DISGUISE_COOLDOWN)
var _form_next_ms := 0 # server: earliest time the next disguise change is accepted
var _form_frac := 1.0 # server: health fraction carried across disguise changes (no rounding drift)
var _form_hp := -1 # server: health/max set at the last change; any other value means damage since
var _form_max := -1
var _refuse_sent_ms := -100000 # server: last disguise refusal sent to the owner (rate limit)
var last_taunt_ms := -100000 # server: last taunt (rate limit + auto-taunt)
var spectate_id := 0 # owner, when out: the player we're watching (0 = pick one)
var free_cam := false # owner, when out: fly around instead of following someone
var watch: Spectator = null # owner: the view of who is out (made the first time)
var free_cam_fast := false # owner, when out: Shift held, free camera flies 3x faster
var _bot_jump := Vector3(0, -1, 0) # --bot-jump hook: height it left the floor at, highest point since (-1 = not yet), 1 = done
var _seen_yaw := 0.0 # --watch-turn test hook
var _seen_yaw_t := 0.0
var _bot_careful := 0.0 # --bot-careful test hook: s of careful mode left
var _bot_careful_at := Vector3.ZERO
var _bot_freeze_state := 0 # --bot-freeze-toggle hook: 0 waiting, 1 frozen, 2 done
var _bot_freeze_left := 0.0
var _bot_freeze_pos := Vector3.ZERO
var _armed_walk_t := 0.0
var _armed_walk_from := Vector3.ZERO
var _armed_walk_dir := Vector3.FORWARD
var _armed_walk_top := 0.0
var _bot_freecam_state := 0 # --bot-freecam test hook: 0 waiting, 1 flying, 2 done
var _bot_freecam_left := 0.0
var _bot_freecam_time := 0.0
var _bot_freecam_start := Vector3.ZERO
var _last_step_pos := Vector3.ZERO
var _step_dist := 0.0
var _left_foot := false # whose print comes next in the snow
var _bot_timer := 0.0
var _bot_move := Vector2.ZERO
var _seek_nav: BotBrain = null # --bot-seek: navmesh walking for the test hunter
var _seek_sees := false # --bot-seek: the nearest prop is in clear view (fire only then)
var _bot_scan_timer := 0.0
var _bot_grenade_timer := 0.0
var _built := false
var _label_text := ""
var _look_hook_done := false
var _tag_bg: Sprite3D # paper tag behind name_label (windowed peers only)
var _tag_size := Vector2.ZERO # tag size in tag pixels (game._layout_name_tags stacks by it)
var _tag_lift := 0.0 # current / wanted lift in tag pixels (overlapping tags stack upward)
var _tag_lift_target := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


## Called by the spawner on every peer, before the node enters the tree.
func setup(id: int, player_name: String, spawn_pos: Vector3) -> void:
	peer_id = id
	display_name = player_name
	name = str(id)
	position = spawn_pos
	sync_pos = spawn_pos
	collision_layer = PH.LAYER_PLAYERS
	collision_mask = PH.LAYER_WORLD | PH.LAYER_PLAYERS

	head = Node3D.new()
	head.name = "Head"
	add_child(head)
	spring = SpringArm3D.new()
	spring.name = "Spring"
	spring.collision_mask = PH.LAYER_WORLD
	spring.margin = 0.2
	head.add_child(spring)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = Settings.fov
	camera.cull_mask &= ~Mirrors.SELF
	spring.add_child(camera)
	MapWeather.dry(camera)
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.position = Vector3(0.22, -0.16, -0.05)
	flashlight.light_color = Color(1.0, 0.95, 0.82)
	flashlight.light_energy = PH.FLASHLIGHT_ENERGY
	flashlight.spot_range = PH.FLASHLIGHT_RANGE
	flashlight.spot_angle = PH.FLASHLIGHT_ANGLE
	flashlight.spot_angle_attenuation = 1.2
	flashlight.shadow_enabled = true # walls stop the beam (it lit rooms through them)
	flashlight.shadow_bias = 0.06
	flashlight.visible = false
	camera.add_child(flashlight)

	model = Node3D.new()
	model.name = "Model"
	add_child(model)

	collision = CollisionShape3D.new()
	collision.name = "Collision"
	add_child(collision)

	# A paper price tag with the name in marker: same size on screen at any distance, faded with distance.
	name_label = Label3D.new()
	name_label.name = "NameLabel"
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.fixed_size = true
	name_label.pixel_size = PH.NAME_TAG_PIXEL
	name_label.font_size = PH.NAME_TAG_FONT
	name_label.outline_size = 0
	name_label.modulate = UiTheme.INK
	# Over its tag, by a hair and not by priority: window glass writes depth, and a name drawn after the glass in front of
	# it was gone from its tag.
	name_label.render_priority = 0
	name_label.sorting_use_aabb_center = false
	name_label.sorting_offset = 0.05
	if DisplayServer.get_name() != "headless":
		name_label.font = UiTheme.marker()
		_tag_bg = Sprite3D.new()
		_tag_bg.name = "Tag"
		_tag_bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tag_bg.fixed_size = true
		_tag_bg.pixel_size = PH.NAME_TAG_PIXEL
		_tag_bg.shaded = false
		_tag_bg.double_sided = false
		_tag_bg.render_priority = 0
		_tag_bg.sorting_use_aabb_center = false
		name_label.add_child(_tag_bg)
	add_child(name_label)
	_set_tag_text(display_name)

	_add_synchronizers()
	set_multiplayer_authority(id) # recursive: InputSync follows the owner...
	get_node("StateSync").set_multiplayer_authority(1) # ...but StateSync is the server's.
	_built = true


func _add_synchronizers() -> void:
	var input_cfg := SceneReplicationConfig.new()
	for path in [".:sync_pos", ".:sync_look", ".:sync_model_yaw", ".:prop_id", ".:weapon", ".:freezing", ".:crouching", ".:zoomed", ".:flashlight_on", ".:wear", ".:prone", ".:climbing"]:
		input_cfg.add_property(NodePath(path))
	for prop in [".:prop_id", ".:weapon", ".:freezing", ".:crouching", ".:zoomed", ".:flashlight_on", ".:wear", ".:prone", ".:climbing"]:
		input_cfg.property_set_replication_mode(NodePath(prop), SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	var input_sync := MultiplayerSynchronizer.new()
	input_sync.name = "InputSync"
	input_sync.replication_config = input_cfg
	var hz := float(Net.args.get("input-sync-hz", PH.INPUT_SYNC_HZ))
	if hz > 0.0: # position/look updates per second (0 = every physics frame)
		input_sync.replication_interval = 1.0 / hz
	add_child(input_sync)

	var state_cfg := SceneReplicationConfig.new()
	for path in [".:team", ".:health", ".:max_health", ".:alive", ".:score", ".:armed", ".:look", ".:ammo",
			".:ak_ammo", ".:reloading", ".:scanner_uses", ".:grenades_left", ".:kit", ".:kit_uses", ".:away", ".:clones_left", ".:throws_left",
			".:finds", ".:taunts", ".:deaths",
			".:side", ".:gun_a", ".:gun_b", ".:mag_a", ".:mag_b", ".:spare_a", ".:spare_b", ".:better", ".:perks", ".:cash", ".:down", ".:shielded", ".:role", ".:armor", ".:gear"]: # (survived stays on the server: it changed every frame)
		var np := NodePath(path)
		state_cfg.add_property(np)
		state_cfg.property_set_replication_mode(np, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	var state_sync := MultiplayerSynchronizer.new()
	state_sync.name = "StateSync"
	state_sync.replication_config = state_cfg
	add_child(state_sync)


func _ready() -> void:
	spring.add_excluded_object(get_rid())
	if is_multiplayer_authority():
		camera.make_current()
		is_bot = Net.args.has("bot") or Net.args.has("practice-bot")
		if Net.args.has("practice-bot"):
			brain = FightBrain.new(self)
		gunner = Gunner.new(self, _game())
		Settings.changed.connect(func() -> void: camera.fov = Settings.fov)
		if (not is_bot or Net.args.has("bot-careful")) and DisplayServer.get_name() != "headless":
			add_child(PropView.new())
		if not is_bot and (DisplayServer.get_name() != "headless" or Net.args.has("pick-test")):
			pick = PropPick.new()
			add_child(pick)
			if Net.args.has("pick-test"):
				add_child(PickTest.new())
		_heartbeat = AudioStreamPlayer.new()
		_heartbeat.stream = Sfx.stream("heartbeat_loop")
		_heartbeat.volume_db = -30.0
		_heartbeat.bus = Sfx.bus("Effects")
		add_child(_heartbeat)
	_apply_form()
	Net.roster_changed.connect(_new_shirt)


## -1 = human (lobby, hunter, the armed Last Stand sniper), otherwise an index into PropLibrary.
func current_form() -> int:
	if is_prop_now():
		return clampi(prop_id, 0, PropLibrary.count() - 1)
	return -1


## The collision and the eye follow how a person stands (standing, crouched, on the belly).
func _stance_changed() -> void:
	var h := _stance_height()
	collision.shape = _form_shape(-1)
	collision.position = Vector3(0, h * 0.5, 0)
	_set_eye(_eye_height())


func _stance_height() -> float:
	return PH.PRONE_HEIGHT if prone else (1.1 if crouching else HUMAN_HEIGHT)


func _eye_height() -> float:
	return PH.PRONE_EYE if prone else (1.1 if crouching else 1.6)


## Room to get up off the belly (crouched at least)?
func room_to_rise() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = PropLibrary.human_crouch_shape()
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.6)
	q.collision_mask = PH.LAYER_WORLD
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _form_shape(form: int) -> Shape3D:
	if form < 0 and prone:
		if _lying == null:
			_lying = CapsuleShape3D.new()
			_lying.radius = 0.4
			_lying.height = PH.PRONE_HEIGHT
		return _lying
	if form < 0:
		return PropLibrary.human_crouch_shape() if crouching else PropLibrary.human_shape()
	return PropLibrary.shape(form)


func _form_height(form: int) -> float:
	return HUMAN_HEIGHT if form < 0 else PropLibrary.size(form).y


## The round number changed: a tin has another label now.
func new_label() -> void:
	if PropLibrary.has_label(current_form()):
		_apply_form()


func _apply_form() -> void:
	if not _built or not is_inside_tree():
		return
	var form := current_form() # (Last Stand: -1, the lone prop drops its disguise and becomes the sniper character)
	if form >= 0 and crouching:
		crouching = false
	if form >= 0 and prone:
		prone = false
	var height := _form_height(form)
	var coll_height := _stance_height() if form < 0 else height
	var label: int = _game().tin_label(peer_id, form) if form >= 0 else 0
	var slot := _lobby_slot() if form < 0 and not armed and team != PH.Team.HUNTER else 0
	var shirt: Color = _game().fight.shirt(self) if team == PH.Team.HUNTER and not armed else Color(0, 0, 0, 0)
	var key := "%d/%d/%s/%d/%d/%d/%s" % [form, team, armed, look, label, slot, shirt.to_html() if shirt.a > 0.0 else ""]
	if key != _visual_key:
		_visual_key = key
		var morphing := form >= 0 and prop_anim != null and prop_anim.form != form and alive and not Fx.off()
		model.rotation.x = 0.0
		model.rotation.z = 0.0
		model.scale = Vector3.ONE
		for c in model.get_children():
			if morphing and c == prop_anim:
				prop_anim.vanish()
				continue
			model.remove_child(c)
			c.queue_free()
		prop_anim = null
		body = null
		if form < 0:
			if armed:
				body = PropLibrary.make_laststand_visual()
				print("[PH] %s: Last Stand character" % display_name)
			elif team == PH.Team.HUNTER:
				body = PropLibrary.make_hunter_visual(look, weapon)
				if shirt.a > 0.0 and DisplayServer.get_name() != "headless":
					body.tint(shirt)
			else:
				body = PropLibrary.make_lobby_visual(slot)
				_wave_in = randf_range(0.6, 1.6) # hello
			model.add_child(body)
			body.dress_up(wear)
			_held = -1
			_anim_prev_pos = global_position
		else:
			prop_anim = PropAnim.new()
			prop_anim.setup(form, _game(), label)
			model.add_child(prop_anim)
			prop_anim.wear_hat(Progress.hat_in(wear))
			_show_hat()
			if morphing:
				prop_anim.pop()
				Fx.morph_puff(_game(), global_position, PropLibrary.size(form), _game().puff_seen(self))
	if body != null and team == PH.Team.HUNTER and not armed and (_held != weapon or body.forged != (is_better(weapon) and weapon >= 0)):
		_held = weapon
		body.set_gun(weapon, is_better(weapon) and weapon >= 0)
		if not is_multiplayer_authority():
			print("[PH] %s: %s is seen holding the %s" % [Net.local_name, display_name, Arsenal.gun_name(weapon).to_lower() if weapon > 0 else "AK-47"])
	if form < 0:
		_set_eye(_eye_height())
		spring.spring_length = 0.0
	else:
		_eye_off = 0.0
		head.position = Vector3(0, height + 0.4, 0)
		_head_at = head.position
		spring.spring_length = PROP_CAMERA_DISTANCE
	collision.shape = _form_shape(form)
	collision.position = Vector3(0, coll_height * 0.5, 0)
	name_label.position = Vector3(0, coll_height + 0.35, 0)
	_tag_at = name_label.position
	collision.disabled = not alive
	if not alive or armed:
		spring.spring_length = 0.0 # armed props aim in first person
	var first_person_self := is_multiplayer_authority() and spring.spring_length == 0.0 and not _body_shown
	model.visible = alive and not first_person_self


## Owner, going out: the sights and the scope come down, so spectating starts with the normal view.
func _drop_view() -> void:
	if not _built or not is_inside_tree() or not is_multiplayer_authority():
		return
	zoomed = false
	aiming = false
	_ads_t = 0.0
	camera.fov = Settings.fov
	camera.rotation = Vector3.ZERO


## Server: a prop changed shape -> rescale its health to the new size, keeping the same percentage.
func _server_on_form_changed() -> void:
	if not is_inside_tree() or not multiplayer.is_server() or team != PH.Team.PROP or not alive:
		return
	var new_max: int = _game().prop_health(current_form())
	# Keep the same fraction of health. The fraction is carried over from the last change unless the
	# prop was hurt (or healed) since, so switching back and forth can never round its way to more.
	if health != _form_hp or max_health != _form_max:
		_form_frac = clampf(float(health) / maxf(max_health, 1.0), 0.0, 1.0)
	health = clampi(roundi(_form_frac * new_max), 1, new_max)
	max_health = new_max
	_form_hp = health
	_form_max = max_health
	print("[PH] %s is now a %s (%d/%d hp)" % [display_name, PropLibrary.prop_name(current_form()), health, max_health])


## Local hunter: the sniper's heartbeat gets louder/faster when its scope points near us.
func _update_heartbeat() -> void:
	if _heartbeat == null:
		return
	var game := _game()
	var armed_prop: Node = game.get_player(game.last_stand_id) if game.last_stand_id != 0 else null
	var active: bool = team == PH.Team.HUNTER and alive and armed_prop != null \
		and armed_prop.alive and armed_prop.armed and armed_prop.zoomed
	var intensity := 0.0
	if active:
		var eye: Vector3 = armed_prop.global_position + Vector3.UP * 1.4
		var to_me: Vector3 = global_position + Vector3.UP * 1.0 - eye
		var dist := to_me.length()
		active = dist < 70.0 and _sniper_sees_me(eye, armed_prop) # (1.32.0) not through walls, not across the map
	if active:
		var eye: Vector3 = armed_prop.global_position + Vector3.UP * 1.4
		var to_me: Vector3 = global_position + Vector3.UP * 1.0 - eye
		var dist := to_me.length()
		if dist > 0.1:
			var forward: Vector3 = -armed_prop.head.global_transform.basis.z
			var angle := rad_to_deg(acos(clampf(forward.dot(to_me / dist), -1.0, 1.0)))
			intensity = clampf(1.0 - angle / 25.0, 0.0, 1.0) * clampf(1.0 - dist / 70.0, 0.0, 1.0)
	if active:
		if not _heartbeat.playing:
			_heartbeat.play()
			print("[PH] %s: heartbeat on" % Net.local_name)
		_heartbeat.volume_db = lerpf(-32.0, -8.0, intensity)
		_heartbeat.pitch_scale = lerpf(0.8, 1.55, intensity)
	elif _heartbeat.playing:
		_heartbeat.stop()
		print("[PH] %s: heartbeat off" % Net.local_name)


## The heartbeat's line of sight from the sniper's scope to our chest or head, looked at four times a second.
func _sniper_sees_me(eye: Vector3, sniper: Node) -> bool:
	var now := Time.get_ticks_msec()
	if now - _seen_ms < 250:
		return _seen
	_seen_ms = now
	var space := get_world_3d().direct_space_state
	_seen = false
	for h: float in [1.0, 1.55]:
		var q := PhysicsRayQueryParameters3D.create(eye, global_position + Vector3.UP * h)
		q.exclude = [get_rid(), sniper.get_rid()]
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit["collider"] is CharacterBody3D:
			_seen = true
			break
	return _seen


## The Last Stand rifle ran dry: a short burst to get away from the spot every hunter just heard (1.32.0).
func empty_rifle_burst() -> void:
	_speed_burst_left = PH.SNIPER_EMPTY_BURST
	print("[PH] %s: empty rifle, running" % Net.local_name)


## Night mode: living hunters carry a flashlight; the beam is visible to everyone.
func _update_flashlight() -> void:
	var on: bool = _game().night and team == PH.Team.HUNTER and alive and flashlight_on
	if flashlight.visible == on:
		return
	flashlight.visible = on
	if on and is_multiplayer_authority():
		print("[PH] %s: flashlight on" % Net.local_name)
	elif not on and not is_multiplayer_authority() \
			and not flashlight_on and team == PH.Team.HUNTER and alive:
		print("[PH] %s: flashlight beam off" % display_name)


## Owner: drain the battery while the night flashlight is on, recharge it while off.
## An empty light comes back on by itself once it reaches FLASHLIGHT_MIN_RESTART.
func _update_flashlight_battery(delta: float) -> void:
	if not is_multiplayer_authority() or team != PH.Team.HUNTER:
		return
	if gunning(): # (a fight in the dark is no fun with an empty torch)
		battery = 1.0
		return
	var night_on: bool = _game().night and alive
	if flashlight_on and night_on and _game().phase == PH.Phase.HUNTING: # no drain behind the blindfold
		var drain := PH.FLASHLIGHT_DRAIN * (60.0 if is_bot and Net.args.has("bot-flashlight") else 1.0)
		battery = maxf(battery - drain * delta, 0.0)
		if battery <= 0.0:
			flashlight_on = false
			flashlight_depleted = true
			print("[PH] %s: flashlight empty" % Net.local_name)
	else:
		battery = minf(battery + PH.FLASHLIGHT_RECHARGE * delta, 1.0)
		if flashlight_depleted and battery >= PH.FLASHLIGHT_MIN_RESTART:
			flashlight_depleted = false
			flashlight_on = true
			print("[PH] %s: flashlight recharged" % Net.local_name)


func _process(_delta: float) -> void:
	_draw_between()
	if is_multiplayer_authority():
		if _film == null:
			_frame_view(_delta)
		if _film != null:
			if hands: # (it may begin a moment before we hear that we are dead)
				hands.shown = false
				hands.frame(_delta)
			_film.frame(_delta)
		elif watch != null and not alive and _kill_cam_left <= 0.0:
			watch.frame(_delta)
	_update_flashlight()
	_update_flashlight_battery(_delta)
	_update_heartbeat()
	if is_multiplayer_authority():
		wear = Progress.pack() if Progress.active() else (Progress.bot_pack(str(display_name)) if Net.args.has("practice-bot") else 0)
		var room := MapBuilder.room_at(_game().map_id, global_position)
		if room != _last_room:
			_last_room = room
			room_name = room
			print("[PH] %s: room -> %s" % [Net.local_name, room])
	if is_multiplayer_authority() and not alive and team == PH.Team.NONE and not _late_join_logged \
			and _game().phase != PH.Phase.LOBBY:
		_late_join_logged = true
		print("[PH] %s: late join - spectating until the next round" % Net.local_name)
	if _health_tag_left > 0.0:
		_health_tag_left = maxf(_health_tag_left - _delta, 0.0)
		if _health_tag: # (not through the LAST STAND banner, and 1.32.0: not through walls either)
			_tag_look -= _delta
			if _tag_look <= 0.0:
				_tag_look = 0.1
				var cam := get_viewport().get_camera_3d()
				_tag_seen = cam == null or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
					cam.global_position, _health_tag.global_position - Vector3.UP * 0.5, PH.LAYER_WORLD)).is_empty()
			_health_tag.visible = _health_tag_left > 0.0 and not _game().hud.covered() and _tag_seen
	if Net.args.has("stand") and is_multiplayer_authority(): # screenshot hook: x,y,z[,yaw,pitch], a second into every phase
		_stand_left = 1.2 if _stand_phase != _game().phase else _stand_left - get_process_delta_time()
		_stand_phase = _game().phase
		if _stand_left > -0.3 and _stand_left <= 0.0:
			var v := str(Net.args["stand"]).split_floats(",")
			global_position = Vector3(v[0], v[1], v[2])
			velocity = Vector3.ZERO
			head.rotation = Vector3(deg_to_rad(v[4]) if v.size() > 4 else 0.0, deg_to_rad(v[3]) if v.size() > 3 else 0.0, 0.0)
	if Net.args.has("look-yaw") and is_multiplayer_authority() and not _look_hook_done: # screenshot hook
		_look_hook_done = true
		head.rotation.y = deg_to_rad(float(Net.args["look-yaw"]))
	# Names are only shown to teammates (or spectators) so they don't give props away.
	var me: Node = _game().local_player()
	name_label.visible = alive and me != null and me != self and (
		(team == PH.Team.NONE or me.team == team or not me.alive) if not _game().gunning() else (side != 0 and side == me.side))
	if name_label.visible and team == PH.Team.PROP and me.restricted_view():
		name_label.visible = false # an out hunter sees no prop labels
	if name_label.visible and _game().moments != null and _game().moments.filming():
		name_label.visible = false
	if name_label.visible and not me.alive and (me.eyes_of() != null or (me.watch != null and me.watch.watched() == self)):
		name_label.visible = false # none through the sniper's eyes (the scope blows them up); who we stand behind is on the tag
	if not name_label.visible:
		return
	# Spectators see hunters' player names and props' disguise names; living teammates keep names.
	var spectating: bool = me != null and not me.alive
	var text := display_name
	if spectating and team == PH.Team.PROP:
		text = form_name()
	var ink := UiTheme.INK
	if spectating: # colour-coded ink, like the scoreboard
		ink = UiTheme.RED if team == PH.Team.HUNTER else UiTheme.GREEN
	if side != 0 and _game().gunning():
		ink = PH.SIDE_COLORS[side].darkened(0.25)
	if text != _label_text:
		_set_tag_text(text)
		if spectating:
			print("[PH] %s: spectator label: %s" % [Net.local_name, text])
	# Fade with distance from whatever camera is drawing (own head, spectator cam, free cam).
	var alpha := 1.0
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var fade := PH.NAME_TAG_FADE_SPECTATOR if spectating else PH.NAME_TAG_FADE
		var d := cam.global_position.distance_to(name_label.global_position)
		alpha = 1.0 - smoothstep(fade.x, fade.y, d)
	name_label.modulate = Color(ink, alpha)
	_tag_lift = lerpf(_tag_lift, _tag_lift_target, minf(_delta * 12.0, 1.0))
	name_label.offset = Vector2(_tag_text_shift(), _tag_lift)
	if _tag_bg:
		_tag_bg.modulate.a = alpha
		_tag_bg.offset = Vector2(0.0, _tag_lift)


## New tag text: resize the paper tag to fit it (sizes are bucketed so the textures get reused).
func _set_tag_text(text: String) -> void:
	_label_text = text
	name_label.text = text
	var font: Font = name_label.font if name_label.font != null else ThemeDB.fallback_font
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PH.NAME_TAG_FONT).x
	var h := 62
	var w := int(ceilf((text_w + h * 0.36 + 44.0) / 16.0) * 16.0)
	_tag_size = Vector2(w, h)
	if _tag_bg:
		_tag_bg.texture = UiTheme.name_tag_tex(w, h)


## Text sits right of the tag's point and hole (the tag is centred on the label).
func _tag_text_shift() -> float:
	return (_tag_size.y * 0.36 + 12.0) * 0.5


## game._layout_name_tags: how far (tag pixels) to push this tag up so it clears closer tags.
func set_name_tag_lift(px: float) -> void:
	_tag_lift_target = px


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	if taunt_wheel_open and _taunt_wheel_input(event):
		return
	if piloting:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_game().fight.streaks.steer_mouse((event as InputEventMouseMotion).relative)
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := BASE_MOUSE_SENS * Settings.mouse_sensitivity
		if zoomed: # slower aim through the scope, scaled with the zoom
			sens *= camera.fov / Settings.fov * Settings.scope_sensitivity
		elif _ads_t > 0.0 or aiming: # aiming down the AK sights: scaled with the zoom too
			sens *= camera.fov / Settings.fov
		head.rotation.y -= event.relative.x * sens
		var dy: float = event.relative.y * sens
		if Settings.invert_y:
			dy = -dy
		head.rotation.x = clampf(head.rotation.x - dy, -1.45, 1.45)
		if watch != null:
			watch.moved()
	elif not alive and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _kill_cam_left <= 0.0 and (
			event.is_action_pressed("shoot") or event.is_action_pressed("spectate_prev")):
		_cycle_spectate(-1 if event.is_action_pressed("spectate_prev") else 1)
	elif not alive and event.is_action_pressed("free_cam") and _kill_cam_left <= 0.0 \
			and not _game().input_blocked():
		_toggle_free_cam()
	elif _game().input_blocked():
		return
	elif event.is_action_pressed("freeze") and Settings.freeze_toggle:
		_toggle_freeze()
	elif event.is_action_pressed("flashlight"):
		if team == PH.Team.HUNTER and alive and _game().night:
			if flashlight_on:
				flashlight_on = false
				flashlight_depleted = false # player's choice: stay dark until pressed again
				Sfx.play_ui(self, "flashlight", -8.0)
			elif battery >= PH.FLASHLIGHT_MIN_RESTART:
				flashlight_on = true
				flashlight_depleted = false
				Sfx.play_ui(self, "flashlight", -8.0)
	elif event.is_action_pressed("use") and alive and _game().switches != null and _game().switches.press(self): # (1.32.0) a switch in front of us
		pass
	elif gunning() and _fight_key(event):
		pass
	elif event.is_action_pressed("use"):
		if alive:
			_try_disguise()
		else:
			_game().mischief.haunt(self, Mischief.RATTLE)
	elif event.is_action_pressed("throw_voice"):
		_game().mischief.throw_voice(self)
	elif event.is_action_pressed("scanner"):
		_use_scanner()
	elif event.is_action_pressed("drop_bomb"):
		if alive and _game().fight != null and _game().fight.mode == PH.Mode.BOMB:
			_server_toss.rpc_id(1)
	elif event.is_action_pressed("ping"):
		if _game().pings != null:
			_game().pings.ask(self)
	elif event.is_action_pressed("smoke"):
		_use_utility(1)
	elif event.is_action_pressed("flashbang"):
		_use_utility(2)
	elif event.is_action_pressed("grenade"):
		if alive:
			_use_grenade()
		else:
			_game().mischief.haunt(self, Mischief.LAMP)
	elif event.is_action_pressed("weapon_1"):
		_number(0)
	elif event.is_action_pressed("weapon_2"):
		_number(1)
	elif event.is_action_pressed("weapon_3"):
		_number(2)
	elif event.is_action_pressed("weapon_4"):
		_number(3)
	elif event.is_action_pressed("weapon_5"):
		_number(4)
	elif event.is_action_pressed("weapon_6"):
		_number(5)
	elif event.is_action_pressed("weapon_7"):
		_number(6)
	elif event.is_action_pressed("weapon_8"):
		_number(7)
	elif event.is_action_pressed("weapon_9"):
		_number(8)
	elif event.is_action_pressed("weapon_10"):
		_number(9)
	elif event.is_action_pressed("lock_rotation"):
		if is_prop_now():
			rotation_locked = not rotation_locked # props: lock/unlock facing
		else:
			_fiddle()
			_request_reload() # hunters: reload the AK
	elif event.is_action_pressed("clone"):
		if team == PH.Team.HUNTER:
			_game().kit.use(self)
		else:
			_use_clone()
	elif event.is_action_pressed("taunt") and not event.is_echo():
		_open_taunt_wheel()
	elif event.is_action_pressed("unstuck"):
		_try_unstuck()
	elif careful and event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		turn_step(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif pick != null and event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		pick.step(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)


func _physics_process(delta: float) -> void:
	_settle_drawn()
	var mates_pass: bool = team == PH.Team.HUNTER and _game() != null and _game().fight != null and _game().fight.mode == PH.Mode.ZOMBIES
	var mask := PH.LAYER_WORLD if mates_pass else PH.LAYER_WORLD | PH.LAYER_PLAYERS # (1.32.0) in Zombies friends slip past each other in doorways
	if collision_mask != mask:
		collision_mask = mask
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


## Where the body is drawn in this picture (its feet).
func drawn_at() -> Vector3:
	var at := _seen_was.lerp(_seen_now, Engine.get_physics_interpolation_fraction())
	return at if not is_multiplayer_authority() else at - _head_at


## The eye of a person is `h` above the floor from now on; ours glides there.
## (1.35.2) The eye drops by `by` metres and springs back up (a dive landing, a hard landing).
func eye_jolt(by: float) -> void:
	head.position.y -= by
	_eye_off = clampf(_eye_off - by, -1.25, 1.25)


func _set_eye(h: float) -> void:
	var same := is_multiplayer_authority() and alive and _built and spring.spring_length == 0.0 and _head_at.y < 1.7
	_eye_off = clampf(_head_at.y - h, -1.25, 1.25) if same else 0.0 # (1.35.1: 0.6; down onto the belly is 1.2 m)
	head.position = Vector3(0, h + _eye_off, 0)
	_head_at = head.position


func _tick(delta: float) -> void:
	if not is_multiplayer_authority():
		_server_check_movement()
		_follow_remote(delta)
		_animate_walk(delta)
		_footsteps(false)
		return
	if not _game().map_is_built(): # nothing to stand on yet
		velocity = Vector3.ZERO
		return
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	if Net.args.has("take-shotgun") and not is_bot and weapon == 0 and _game().phase == PH.Phase.HUNTING: # screenshot hook
		_select_weapon(1)
	if absf(_eye_off) > 0.0:
		var eye := _eye_off * exp(-delta * 13.0) if absf(_eye_off) > 0.002 else 0.0
		head.position.y += eye - _eye_off
		_eye_off = eye
	_taunt_cd = maxf(_taunt_cd - delta, 0.0)
	if Net.args.has("taunt-wheel") and team == PH.Team.PROP and alive and not taunt_wheel_open \
			and _game().phase == PH.Phase.HUNTING: # debug: hold the wheel open on a size, for screenshots
		_open_taunt_wheel()
		taunt_pick = clampi(int(Net.args["taunt-wheel"]) - 1, 0, PH.TAUNT_TIERS.size() - 1)
		_taunt_aim = Vector2(PH.TAUNT_WHEEL_PICK, 0) # counts as a pick, not a tap
	if taunt_wheel_open:
		_taunt_held += delta
		var ph: int = _game().phase
		if not alive or team != PH.Team.PROP or armed or (ph != PH.Phase.HIDING and ph != PH.Phase.HUNTING) \
				or _game().input_blocked():
			_close_taunt_wheel(false) # died, armed, round over or a menu opened: no taunt
	_unstuck_cd = maxf(_unstuck_cd - delta, 0.0)
	_disguise_cd = maxf(_disguise_cd - delta, 0.0)
	_speed_burst_left = maxf(_speed_burst_left - delta, 0.0)
	_burst_waits = maxf(_burst_waits - delta, 0.0)
	_shaken = maxf(_shaken - delta, 0.0)
	var game := _game()
	if is_bot:
		_bot_think(delta, game)
	if not alive:
		freezing = false
		careful = false
		if _kill_cam_left > 0.0:
			_kill_cam_update(delta)
		else:
			_spectate(delta)
		_animate_walk(delta)
		_publish()
		return

	if not is_prop_now() or (is_bot and Net.args.has("bot-freeze")):
		freezing = is_prop_now()
	elif not Settings.freeze_toggle and not is_bot:
		_let_go = _let_go and _wants("freeze")
		freezing = _wants("freeze") and not _let_go # classic hold-to-freeze mode
	if freezing and _shaken > 0.0 and brain == null and not (is_bot and Net.args.has("bot-freeze")):
		_break_out()
	if freezing:
		_knockback = Vector3.ZERO # a frozen prop does not get shoved around
	var shooter: bool = gunner != null and game.gunning()
	var old: bool = shooter and gunner.old_moves() # (1.35.1)
	if old:
		gunner.stance(delta)
	elif prone:
		prone = false
	crouching = ((team == PH.Team.HUNTER or armed) and is_on_floor() \
		and ((_wants("crouch") and not (old and gunner.crouch_locked())) or (is_bot and Net.args.has("bot-crouch")) or down)) or prone
	var frozen: bool = game.is_frozen(self)
	_be_careful(delta, game, frozen)
	var input := Vector2.ZERO if frozen else _move_input()
	var yaw := head.rotation.y
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y)).normalized()
	var want_sprint := _wants("sprint") and not frozen and not aiming and not zoomed and not careful and not shooter
	var sprinting := want_sprint
	var running_start: bool = game.duel.runs(self) # the sniper's head start: nothing holds it back
	if team == PH.Team.HUNTER and game.duel.holding(): # (1.32.0) the hunters walk while it gets away
		want_sprint = false
		sprinting = false
	if not running_start and (team == PH.Team.HUNTER or team == PH.Team.PROP): # props too: no endless sprint across the map
		if _stamina_exhausted and stamina >= PH.STAMINA_MAX * PH.STAMINA_RECOVER_AT:
			_stamina_exhausted = false
		if want_sprint and not _stamina_exhausted and stamina > 0.0:
			stamina = maxf(stamina - PH.STAMINA_DRAIN * delta, 0.0)
			_stamina_regen = PH.STAMINA_REGEN_DELAY
			if stamina <= 0.0:
				_stamina_exhausted = true
				if not _stamina_notified:
					_stamina_notified = true
					print("[PH] %s: stamina empty" % Net.local_name)
		else:
			sprinting = false
			_stamina_regen = maxf(_stamina_regen - delta, 0.0)
			if _stamina_regen <= 0.0:
				stamina = minf(stamina + PH.STAMINA_REGEN * delta, PH.STAMINA_MAX)
		if stamina > 0.0:
			_stamina_notified = false
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	if not game.now_rules.is_empty() and not game.gunning() and (team == PH.Team.HUNTER or team == PH.Team.PROP):
		speed *= float(game.rule("hunter_speed" if team == PH.Team.HUNTER else "prop_speed")) / 100.0
	if is_prop_now() and _speed_burst_left > 0.0:
		speed *= PH.SPEED_BURST_MULT
	if is_prop_now() and sprinting: # heavy disguises sprint slower
		var prop_size := PropLibrary.size(current_form())
		var bulk := clampf((maxf(prop_size.x, prop_size.z) - 0.6) / 1.4, 0.0, 1.0)
		speed *= lerpf(1.0, PH.BIG_PROP_SPRINT, bulk)
	if careful:
		speed = PH.CAREFUL_SPEED
	if crouching:
		speed *= 0.55
	if aiming:
		speed *= PH.AK_ADS_MOVE
	if zoomed:
		speed *= PH.SCOPED_MOVE
	if running_start:
		speed *= PH.HEAD_START_SPEED
	var fall_speed := velocity.y
	var was_air := not is_on_floor()
	var gravity_scale := 0.45 if game.low_gravity else 1.0
	climbing = old and gunner.mantling(delta, _wants("jump") and not frozen and not down)
	if climbing: # (1.35.1) climbing a ledge
		velocity.y = gunner.climb_up
	elif not is_on_floor():
		velocity.y -= _gravity * gravity_scale * delta
	elif _wants("jump") and not frozen and not freezing and not down and not (old and gunner.holds_jump()):
		velocity.y = sqrt(2.0 * _gravity * PH.JUMP_HEIGHT * _by_weight(PH.PROP_JUMP) * (gunner.hop() if old else 1.0)) - _gravity * delta * 0.5 # (the first step has no gravity yet)
	if shooter:
		_pace = Vector3.ZERO if frozen else gunner.gather(_pace, gunner.pace(dir, input.y < -0.3, delta), delta)
	else:
		_gather(dir * speed, speed, delta, frozen or freezing)
	velocity.x = _pace.x + _knockback.x
	velocity.z = _pace.z + _knockback.z
	_knockback = _knockback.lerp(Vector3.ZERO, 1.0 - exp(-delta * 7.0))
	var pre_step := global_position
	var step_motion := Vector3(velocity.x, 0.0, velocity.z) * delta # before the slide zeroes it
	move_and_slide()
	if _pace.length_squared() > 0.01 and is_on_wall(): # it does not push on through a wall
		var against := get_wall_normal()
		_pace -= against * minf(_pace.dot(against), 0.0)
	if is_bot and Net.args.has("bot-jump") and _bot_jump.z == 0.0:
		_bot_jump_tick(pre_step.y)
	if team == PH.Team.HUNTER or armed:
		_step_up(pre_step, step_motion)
	if was_air and is_on_floor() and fall_speed < -4.0:
		Sfx.play_at(self, "scrape" if is_prop_now() else "land", global_position, -3.0)
	_animate_walk(delta)

	if not is_prop_now() or not (rotation_locked or freezing): # frozen props keep their facing while you look around
		model.rotation.y = yaw
		_turn_to = NAN
	elif not is_nan(_turn_to): # a step of careful mode, frozen or not: everybody sees it
		model.rotation.y = lerp_angle(model.rotation.y, _turn_to, 1.0 - exp(-delta * 16.0))
		if absf(angle_difference(model.rotation.y, _turn_to)) < 0.002:
			model.rotation.y = _turn_to
			_turn_to = NAN
	collision.rotation.y = model.rotation.y
	if position.y < -20.0:
		position = Vector3(0, 2, 0)
		velocity = Vector3.ZERO

	if shooter:
		gunner.tick(delta)
		if is_bot and Net.args.has("bot-moves") and alive: # (test hook: what it measures, five times a second)
			_moves_log += delta
			if _moves_log >= 0.2:
				_moves_log = 0.0
				print("[PH] moves: t %.1f speed %.2f eye %.2f prone %s crouch %s air %s breath %.2f at %s" % [_moves_clock(), Vector2(velocity.x, velocity.z).length(),
					head.position.y, prone, crouching, not is_on_floor(), gunner.breath, str(global_position.snapped(Vector3(0.01, 0.01, 0.01)))])
	else:
		_hunt_trigger(game)
	if hands:
		var from := camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 1.05, PH.LAYER_WORLD, [get_rid()])
		var stop := get_world_3d().direct_space_state.intersect_ray(ray)
		_wall_near = 0.0 if stop.is_empty() else clampf((1.05 - from.distance_to(stop["position"])) / 0.6, 0.0, 1.0)
	_footsteps(true)
	_publish()


## Owner, prop hunt: the trigger of the hunters' two guns and the Last Stand rifle, the scope and the sights.
func _hunt_trigger(game: Node) -> void:
	if armed and ammo > 0:
		_dry_notified = false
	if team == PH.Team.HUNTER and weapon == 0 and ak_ammo > 0:
		_ak_dry_notified = false
	var ak_ready := team != PH.Team.HUNTER or (not reloading and (weapon == 1 or ak_ammo > 0))
	if _since_shot > 1.0:
		_unseen = 0 # (a shot the server never counted)
	var can_fire := (team == PH.Team.HUNTER or armed) and ak_ready and (not armed or ammo > 0) and rounds_left() != 0
	var guns_down: bool = game.duel.holding()
	if guns_down:
		if (armed or team == PH.Team.HUNTER) and _wants("shoot"):
			game.duel.pressed()
	elif can_fire and game.phase == PH.Phase.HUNTING and _fire_cd <= 0.0 and _wants("shoot"):
		_shoot()
	elif armed and alive and ammo <= 0 and game.phase == PH.Phase.HUNTING and not _dry_notified and _wants("shoot"):
		_dry_notified = true
		game.notice("Out of rifle ammo - hide!")
		Sfx.play_ui(self, "dry", -6.0)
		if hands:
			hands.dry()
	elif team == PH.Team.HUNTER and weapon == 0 and alive and not reloading and ak_ammo <= 0 \
			and game.phase == PH.Phase.HUNTING and not _ak_dry_notified and _wants("shoot"):
		_ak_dry_notified = true # pulling the trigger on an empty AK reloads it
		print("[PH] %s: empty AK - auto reload" % Net.local_name)
		Sfx.play_ui(self, "dry", -6.0)
		if hands:
			hands.dry()
		_request_reload()
	# Armed props scope in with right click (bots with --bot-zoom too, for screenshots).
	var want_zoom := armed and ((Net.args.has("bot-zoom") or (brain != null and brain.zoom)) if is_bot else (
			Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("spectate_prev"))) and not guns_down and not piloting
	if want_zoom != zoomed:
		zoomed = want_zoom
		Sfx.play_ui(self, "scope", -8.0)
	# Hunters raise the gun to the eye with right click (--ads forces it for screenshots). The shotgun's pellets
	# spread just as wide from there: it is only a closer look.
	var want_ads := team == PH.Team.HUNTER and not guns_down and not piloting and (weapon == 0 or brain == null) and alive and not reloading and not armed \
		and (brain.aim if brain != null else (not is_bot and (Net.args.has("ads") or (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			and Input.is_action_pressed("spectate_prev")))))
	if want_ads != aiming:
		aiming = want_ads
		Sfx.play_ui(self, "ads", -10.0)


## Owner: copy our state into the synced properties.
func _publish() -> void:
	sync_pos = position
	if Net.args.has("teleport-hack") and not _teleport_hack_done and _game().phase == PH.Phase.HUNTING:
		_teleport_started = true
		if int(Time.get_ticks_msec() / 120) % 2 == 0:
			sync_pos = position + Vector3(30, 0, 0) # test hook: impossible jump
	# (who watches through our eyes sees the scope drift too, and needs to know when it was: these come in unevenly)
	sync_look = Vector3(head.rotation.x + _sway.x, head.rotation.y + _sway.y, fmod(Engine.get_physics_frames() / float(Engine.physics_ticks_per_second), 2048.0))
	sync_model_yaw = model.rotation.y


## Server: repeated impossible jumps in a remote player's reported position get snapped back.
## Owner, hunters: walk up onto a low object (a shoe pair, cushion, book pile, skateboard, up
## to PH.HUNTER_STEP_HEIGHT) instead of snagging on it. The capsule alone climbs about 0.1 m, so
## crowded rooms stopped hunters dead on things a person steps over (polish pass 1.15.0).
## Props do not step: a box shape that can climb could chain low props into new hiding routes.
func _step_up(from: Vector3, motion: Vector3) -> void:
	if not is_on_floor() or not is_on_wall() or motion.length() < 0.001 or Net.args.has("no-step-up"):
		return
	var moved := Vector2(global_position.x - from.x, global_position.z - from.z).length()
	if moved > motion.length() * 0.7:
		return # barely slowed: not a snag
	var xf := global_transform
	xf.origin = from
	var lift := Vector3.UP * PH.HUNTER_STEP_HEIGHT
	if test_move(xf, lift):
		return # ceiling or something overhead
	xf.origin += lift
	if test_move(xf, motion):
		return # still blocked one step up: a real wall or furniture
	xf.origin += motion
	var col := KinematicCollision3D.new()
	if not test_move(xf, -lift, col):
		return # nothing to stand on (a gap): let the normal slide handle it
	if col.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var was := global_position.y
	global_position = xf.origin + col.get_travel()
	apply_floor_snap()
	var rise := global_position.y - was
	_eye_off = clampf(_eye_off - rise, -0.6, 0.6)
	head.position.y -= rise


func _server_check_movement() -> void:
	if not multiplayer.is_server() or not alive:
		return
	var now := Time.get_ticks_msec()
	if _check_ms == 0: # first sample
		_check_ms = now
		_check_pos = sync_pos
		return
	if sync_pos.distance_squared_to(_check_pos) < 0.0004: # no new reported position
		return
	var dt := (now - _check_ms) / 1000.0
	if dt < PH.MAX_SPEED_MIN_INTERVAL: # let a longer baseline build up
		return
	var previous := _check_pos
	var speed := Vector2(sync_pos.x - _check_pos.x, sync_pos.z - _check_pos.z).length() / dt
	_check_pos = sync_pos
	_check_ms = now
	if speed <= PH.MAX_SPEED_CHECK:
		_check_bad = maxi(_check_bad - 1, 0)
		return
	_check_bad += 1
	if _check_bad >= PH.MAX_SPEED_VIOLATIONS:
		print("[PH] %s move check: %.0f m/s - snapping back" % [display_name, speed])
		reset_to.rpc_id(peer_id, previous, head.rotation.y)
		_check_pos = previous
		_check_ms = now
		_check_bad = 0


## Everyone else: glide towards the owner's last reported state.
var _rs_pos := Vector3.ZERO # remote smoothing: the last sync_pos seen, when it came and its velocity
var _rs_t := 0.0
var _rs_vel := Vector3.ZERO
var _rs_gap := PH.REMOTE_GAP # seconds between two of their places, evened out


func _follow_remote(delta: float) -> void:
	var w := 1.0 - exp(-PH.REMOTE_SMOOTHING * delta)
	# Updates arrive PH.INPUT_SYNC_HZ times a second, so between two of them the target is carried
	# on along the last known velocity (PH.remote_glide: at most PH.REMOTE_EXTRAPOLATE s) and the body glides instead
	# of stepping at the update rate.
	var now := Time.get_ticks_msec() * 0.001
	if sync_pos != _rs_pos:
		var dt := now - _rs_t
		var step := sync_pos - _rs_pos
		if dt > 0.0 and dt < 0.25 and step.length() < PH.REMOTE_SNAP_DISTANCE:
			_rs_vel = _rs_vel.lerp(step / maxf(dt, 1.0 / PH.REMOTE_MAX_UPDATE_HZ), 0.6)
			_rs_gap = PH.remote_gap(_rs_gap, dt)
		else:
			_rs_vel = Vector3.ZERO
		_rs_pos = sync_pos
		_rs_t = now
	elif now - _rs_t > 0.25:
		_rs_vel = Vector3.ZERO # stopped (or the updates stopped): no drifting
	var target := sync_pos + _rs_vel * PH.remote_glide(now - _rs_t, _rs_gap)
	if position.distance_to(sync_pos) > PH.REMOTE_SNAP_DISTANCE:
		position = sync_pos
		_rs_vel = Vector3.ZERO
	else:
		position = position.lerp(target, w)
	head.rotation.x = lerp_angle(head.rotation.x, sync_look.x, w)
	head.rotation.y = lerp_angle(head.rotation.y, sync_look.y, w)
	model.rotation.y = lerp_angle(model.rotation.y, sync_model_yaw, w)
	collision.rotation.y = model.rotation.y
	if str(Net.args.get("watch-turn", "")) == display_name: # test hook (smoke FU): which way somebody else stands, once it is still
		if absf(angle_difference(_seen_yaw, sync_model_yaw)) > 0.001:
			_seen_yaw = sync_model_yaw
			_seen_yaw_t = now + 1.0
		elif _seen_yaw_t > 0.0 and now > _seen_yaw_t:
			_seen_yaw_t = 0.0
			print("[PH] %s: %s stands at %d degrees" % [Net.local_name, display_name, roundi(rad_to_deg(model.rotation.y))])
	if Net.args.has("smooth-log") and not multiplayer.is_server():
		_smooth_sample(delta)


var _sm_prev := Vector3.ZERO
var _sm_v := -1.0
var _sm := [0, 0.0, 0.0, 0.0, 0.0] # samples, speed sum, jitter sq sum, behind sum, timer


## Test hook (--smooth-log, client): how smoothly this remote player is drawn - mean speed,
## frame-to-frame speed jitter (rms) and how far the drawn body trails the latest update.
func _smooth_sample(delta: float) -> void:
	var v := Vector2(position.x - _sm_prev.x, position.z - _sm_prev.z).length() / maxf(delta, 0.0001)
	_sm_prev = position
	_sm[4] += delta
	if _sm_v >= 0.0 and v > 0.5 and v < 20.0 and _sm_v > 0.5:
		_sm[0] += 1
		_sm[1] += v
		_sm[2] += (v - _sm_v) * (v - _sm_v)
		_sm[3] += Vector2(position.x - sync_pos.x, position.z - sync_pos.z).length()
	_sm_v = v
	if _sm[4] >= 5.0:
		if _sm[0] > 30:
			print("[PH] %s: smooth %s: %.2f m/s, jitter %.3f m/s rms, %.3f m behind (%d frames)" % [Net.local_name,
				display_name, _sm[1] / _sm[0], sqrt(_sm[2] / _sm[0]), _sm[3] / _sm[0], _sm[0]])
		_sm = [0, 0.0, 0.0, 0.0, 0.0]


## Looks only: people walk, aim and gesture (HunterBody), moving props hop, roll or shuffle (PropAnim),
## so hunters can spot them.
func _animate_walk(delta: float) -> void:
	var moved := global_position - _anim_prev_pos
	_anim_prev_pos = global_position
	var speed := Vector2(moved.x, moved.z).length() / maxf(delta, 0.0001)
	if not alive:
		speed = 0.0
	if prop_anim != null:
		_animate_prop(delta, moved / maxf(delta, 0.0001))
	if body != null:
		_animate_body(delta, moved / maxf(delta, 0.0001))


var _look_down := 0.0 # seconds to the next look at which floor is drawn under the feet


func _animate_body(delta: float, vel: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or not alive or not model.visible:
		return
	if reloading != _was_reloading:
		_was_reloading = reloading
		if reloading and gunning():
			body.reload(reload_takes())
		elif reloading and weapon == 0:
			body.reload()
		else:
			body.stop_reload()
	if _wave_in > 0.0 and team != PH.Team.HUNTER:
		_wave_in -= delta
		if _wave_in <= 0.0:
			body.wave()
			_wave_in = randf_range(14.0, 40.0)
	var air := not is_on_floor() if is_multiplayer_authority() else HunterBody.flying(get_world_3d(), global_position, vel.y)
	var yaw := model.rotation.y
	var g := _game()
	body.rest = g.duel.holding()
	_look_down -= delta
	if _look_down <= 0.0 and not air:
		_look_down = 0.1
		body.floor_over = MapBuilder.floor_over(global_position)
	body.grin = g.won_side == team and team != PH.Team.NONE and (g.phase == PH.Phase.ROUND_OVER or g.phase == PH.Phase.MATCH_OVER)
	body.lie = prone
	body.climb = climbing
	body.step(delta, Basis(Vector3.UP, -yaw) * vel, air, head.rotation.x, yaw, crouching)
	if is_instance_valid(_scan_glow) and _scan_glow is HunterBody:
		(_scan_glow as HunterBody).mirror(body)


## Which look and shirt this player wears in the lobby: their place in the player list, the same on every PC.
func _lobby_slot() -> int:
	var ids := Net.players.keys()
	ids.sort()
	return maxi(ids.find(peer_id), 0)


## Somebody came or left. (The list of players often comes after the people themselves, and then all of them wore the first shirt.)
func _new_shirt() -> void:
	if body != null and team == PH.Team.NONE and not armed:
		_apply_form()


## Something else was picked in the locker.
func _dress_up() -> void:
	if not _built or not is_inside_tree():
		return
	if body != null:
		body.dress_up(wear)
	if prop_anim != null:
		prop_anim.wear_hat(Progress.hat_in(wear))
		_show_hat()
	if is_multiplayer_authority():
		if hands:
			hands.dress(Progress.paint_in(wear))


## A hunter who is still in the game never sees the hat on a prop.
func _show_hat() -> void:
	if prop_anim == null or prop_anim.hat == null:
		return
	var game := _game()
	var me: Node = game.local_player()
	prop_anim.hat.visible = me != null and not (me.team == PH.Team.HUNTER and me.alive
		and (game.phase == PH.Phase.HIDING or game.phase == PH.Phase.HUNTING))


func _animate_prop(delta: float, vel: Vector3) -> void:
	var w := 1.0 - exp(-delta * 10.0) # a hit's jolt (flinch) settles back
	model.rotation.z = lerp_angle(model.rotation.z, 0.0, w)
	model.rotation.x = lerp_angle(model.rotation.x, 0.0, w)
	model.scale = model.scale.lerp(Vector3.ONE, w)
	if DisplayServer.get_name() == "headless" or not alive:
		return
	_show_hat()
	var yaw := model.rotation.y
	var rate := angle_difference(_anim_prev_yaw, yaw) / maxf(delta, 0.0001)
	_anim_prev_yaw = yaw
	var air := not is_on_floor() if is_multiplayer_authority() else absf(vel.y) > 1.2
	prop_anim.step(delta, Basis(Vector3.UP, -yaw) * vel, air, rate, 1.0 - float(health) / maxf(max_health, 1.0))


## The prop's own look (null for people): effects rock it without touching the hitbox.
func prop_visual() -> Node3D:
	return prop_anim.vis if prop_anim != null else null


func show_damage() -> void:
	if prop_anim != null:
		prop_anim.show_damage()


## Everyone: this player just went down at `pos`. The server has already marked them dead.
func death_show(pos: Vector3, dir: Vector3, power := 0.0, at := Vector3.INF, how := "bullet") -> void:
	if Fx.off():
		return
	var game := _game()
	var yaw := Basis(Vector3.UP, model.rotation.y)
	if team == PH.Team.PROP and not armed:
		var pieces := Fx.break_prop(game, current_form(), Transform3D(yaw, pos), dir, game.tin_label(peer_id, current_form()), at, how, power)
		# ...and the person who was hiding tumbles out of it.
		var who := PropLibrary.make_lobby_visual(_lobby_slot())
		who.dress_up(wear)
		game.add_child(who)
		who.global_transform = Transform3D(yaw, pos)
		who.step(0.016, Vector3.ZERO, false, 0.0, model.rotation.y, false)
		var fallen := who.fall_copy(game, dir, 2.3, power)
		if pieces:
			pieces.keep_off(fallen)
		who.queue_free()
		who.visible = false
	elif body != null and _film == null: # (the film has its own, when the bullet gets there)
		body.fall_copy(game, dir, 3.6, power)


## Everyone: this player's gun just went off.
func gun_fired() -> void:
	if body != null:
		body.fired()


var _walk_test := -1.0 # --walk-test=x,z,yaw_deg: seconds walked so far (-1 = not started)
var _walk_top := 0.0


func _move_input() -> Vector2:
	if freezing or piloting or (gunning() and _game().fight.pinned(self)):
		return Vector2.ZERO
	if Net.args.has("walk-test") and not is_bot and _game().phase == PH.Phase.HUNTING:
		return _walk_test_input()
	if is_bot:
		if Net.args.has("bot-moves") and gunning():
			var c := _moves_clock()
			return Vector2(0, -1) if c < 1.8 or (c >= 3.4 and c < 5.0) or (c >= 5.4 and c < 8.5) else Vector2.ZERO
		return _bot_move
	if _game().input_blocked():
		return Vector2.ZERO
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		return Vector2.ZERO # menu open
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


## Debug (--walk-test=x,z,yaw_deg): put the local player at x,z facing yaw and walk straight ahead
## for 2.5 s, then log the start, the highest foot height and the end (the step-up check).
func _walk_test_input() -> Vector2:
	var v := str(Net.args["walk-test"]).split(",")
	if _walk_test < 0.0:
		_walk_test = 0.0
		global_position = Vector3(float(v[0]), global_position.y, float(v[1]))
		head.rotation.y = deg_to_rad(float(v[2]))
		_walk_top = global_position.y
		print("[PH] walk test: start %s" % str(global_position.snapped(Vector3(0.01, 0.01, 0.01))))
		return Vector2.ZERO
	_walk_test += get_physics_process_delta_time()
	_walk_top = maxf(_walk_top, global_position.y)
	if _walk_test < 2.5:
		return Vector2(0, -1)
	if _walk_test < 2.6:
		print("[PH] walk test: end %s, highest foot %.2f m" % [str(global_position.snapped(Vector3(0.01, 0.01, 0.01))), _walk_top])
		_walk_test = 99.0
	return Vector2.ZERO


var _moves_log := 0.0


func _moves_clock() -> float:
	return fmod(Time.get_ticks_msec() / 1000.0, 9.0)


func _wants(action: String) -> bool:
	if piloting or ((action == "shoot" or action == "spectate_prev") and gunning() and _game().fight.streaks.busy()): # (1.34.0)
		return false
	if brain:
		return brain.wants(action)
	if is_bot:
		if Net.args.has("bot-moves") and gunning(): # (1.35.1 test hook) sprint, dive, lie, crawl, get up, climb: a cycle of 9 s
			var c := _moves_clock()
			match action:
				"sprint": return c < 1.6
				"crouch": return c >= 1.6 and c < 1.8
				"jump": return (c >= 5.0 and c < 5.15) or c >= 6.0
				"freeze": return c >= 8.6 and c < 8.7
				"shoot": return false
			return false
		if Net.args.has("bot-lie") and gunning() and action == "freeze": # (1.35.2 test hook) down on the belly and staying there
			return not prone
		# --bot-zoom bots also hold Shift while scoped, so the steady-aim path gets exercised.
		if action == "sprint" and (Net.args.has("bot-sprint") or (Net.args.has("bot-zoom") and armed and zoomed)):
			return true
		if action == "shoot" and (Net.args.has("lag-test") or Net.args.has("bot-hold-fire")):
			return false # the lag test fires its own timed shots; --bot-hold-fire hunters never shoot
		if action == "shoot" and armed and Net.args.has("bot-zoom") and Time.get_ticks_msec() - _game().duel.fight_ms < 400:
			return false # it looks through the scope first (both stand ready when the head start ends)
		if action == "shoot":
			# --bot-scan-near holds fire until it has walked into scanner range (visual test hook);
			# --bot-seek hunters hold fire until the prop is in clear view.
			return not Net.args.has("bot-scan-near") and (_seek_sees or not Net.args.has("bot-seek") or team != PH.Team.HUNTER)
		if action == "jump": # (1.32.0) only with room overhead: the test measures the jump, not the ceiling where it spawned
			return Net.args.has("bot-jump") and _bot_jump.z == 0.0 and _bot_jump.y < 0.0 and get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.4, global_position + Vector3.UP * (PH.JUMP_HEIGHT + 2.4), PH.LAYER_WORLD)).is_empty()
		return false
	if action == "shoot" and Net.args.has("hold-fire"): # test hook: the local hunter sprays
		return true
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or _game().input_blocked():
		return false
	return Input.is_action_pressed(action)


var _kill_eye := Vector3.ZERO
var _kill_look := Vector3.ZERO
var _kill_cam_len := PH.KILL_CAM_TIME
var _moment_fov := 0.0 # Last Stand: the view draws a breath (degrees, eases back to 0)


## Server told us who killed us: film the prop breaking apart from close by, if possible with the one
## who found it in the same picture, then turn to them.
func start_kill_cam(killer_id: int, target: Vector3, weapon := "") -> void:
	var killer := _game().get_player(killer_id) as Node3D
	if killer == null:
		return
	_kill_cam_killer = killer
	_kill_cam_target = target
	_kill_cam_weapon = weapon
	_kill_cam_len = PH.KILL_CAM_TIME if not gunning() else _game().fight.cam_time(self)
	_kill_cam_left = _kill_cam_len
	free_cam = false
	if watch != null:
		watch.rest()
	camera.fov = Settings.fov
	camera.rotation = Vector3.ZERO
	var tall := 1.6 if team == PH.Team.HUNTER or armed else PropLibrary.size(current_form()).y
	_kill_look = target + Vector3.UP * clampf(tall * 0.5, 0.25, 1.1)
	var eye := RoundMoments.find_eye(get_world_3d().direct_space_state, _kill_look,
		clampf(tall * 1.3 + 1.6, 2.2, 3.8), killer.camera.global_position)
	_kill_eye = _kill_look + (eye[0] as Vector3) * float(eye[1])
	print("[PH] %s: kill cam (killed by %s)" % [Net.local_name, killer.display_name])
	print("[PH] %s: death screen (found by %s with the %s)" % [
		Net.local_name, killer.display_name, weapon if weapon != "" else "unknown weapon"])


## A hunter shot with the Last Stand rifle: the bullet's way, see SnipedFilm. Same length, same card.
func start_sniped_film(killer_id: int, from: Vector3, to: Vector3, feet: Vector3) -> void:
	var killer := _game().get_player(killer_id) as Node3D
	if killer == null:
		return
	start_kill_cam(killer_id, feet, "sniper rifle")
	if _film != null:
		_film.queue_free()
	_film = SnipedFilm.new(self, killer, from, to, feet)
	_game().add_child(_film)
	print("[PH] %s: sniped film (by %s, %d m)" % [Net.local_name, killer.display_name, _film.metres])


## HUD: from how far the rifle hit us (0 = it was not the rifle).
func sniped_from() -> int:
	return maxi(_film.metres, 1) if _film != null else 0


func _kill_cam_update(delta: float) -> void:
	_kill_cam_left = maxf(_kill_cam_left - delta, 0.0)
	if _film != null:
		velocity = Vector3.ZERO
		if _kill_cam_left <= 0.0:
			end_kill_cam()
		return
	if _kill_cam_left <= 0.0 or _kill_cam_killer == null or not is_instance_valid(_kill_cam_killer):
		_kill_cam_left = 0.0
		end_kill_cam()
		return
	var t := (_kill_cam_len - _kill_cam_left) / PH.KILL_CAM_TIME
	head.position = Vector3(0, 1.6, 0)
	spring.spring_length = 0.0
	var eye := _kill_eye.move_toward(_kill_look, 0.35 * minf(t, 1.0)) # a slow push in
	position = eye - head.position
	var look := (_kill_look - eye).normalized()
	var foe: Vector3 = _kill_cam_killer.camera.global_position - Vector3.UP * 0.25 - eye
	if foe.length() > 0.8: # then up to whoever did it
		look = look.slerp(foe.normalized(), smoothstep(0.42, 0.72, t) * 0.85)
	head.rotation.y = atan2(-look.x, -look.z)
	head.rotation.x = atan2(look.y, Vector2(look.x, look.z).length())
	velocity = Vector3.ZERO


func end_kill_cam() -> void:
	if _film != null: # the view stays where the film ended
		if DisplayServer.get_name() != "headless" and not alive:
			position = _film.eye - Vector3.UP * 1.6
			head.position = Vector3(0, 1.6, 0)
			head.rotation = Vector3(asin(clampf(_film.look.y, -1.0, 1.0)), atan2(-_film.look.x, -_film.look.z), 0.0)
		camera.transform = Transform3D.IDENTITY
		camera.fov = Settings.fov
		_film.queue_free()
		_film = null
	_kill_cam_killer = null
	_kill_cam_weapon = ""
	_kill_cam_left = 0.0


## The round is over: the gun is lowered and the camera is about to leave for the hiding places.
func put_gun_away(away: bool) -> void:
	_gun_away = away
	if away:
		zoomed = false
		return
	_body_shown = false
	_apply_form()


## Owner in first person: our own body stands where we stand, but only the mirror in front of us sees it. Called
## every frame while a mirror shows the room.
func show_in_mirror(on: bool) -> void:
	var own_eyes := is_multiplayer_authority() and alive and spring.spring_length == 0.0 and not _body_shown
	on = on and own_eyes
	if not on and not _mirrored:
		return
	_mirrored = on
	for n: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		if on and n.layers != Mirrors.SELF:
			n.set_meta("was", [n.layers, n.cast_shadow])
			n.layers = Mirrors.SELF
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not on and n.has_meta("was"):
			n.layers = n.get_meta("was")[0]
			n.cast_shadow = n.get_meta("was")[1]
			n.remove_meta("was")
	if on or own_eyes:
		model.visible = on


## The camera is elsewhere: our own body stands where we stand.
func show_own_body() -> void:
	_body_shown = true
	model.visible = alive


## Last Stand: the view narrows for a moment and opens again (looks only: shots leave from the same
## place and go to the middle of the screen as ever).
func breath_in() -> void:
	if zoomed or aiming:
		return
	_moment_fov = 9.0
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(self, "_moment_fov", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func kill_cam_active() -> bool:
	return _kill_cam_left > 0.0


func kill_cam_time_left() -> float:
	return _kill_cam_left


func kill_cam_killer_name() -> String:
	if _kill_cam_killer and is_instance_valid(_kill_cam_killer):
		return str(_kill_cam_killer.display_name)
	return "?"


func kill_cam_weapon() -> String:
	return _kill_cam_weapon if _kill_cam_weapon != "" else "weapon"


func _spectate(delta: float) -> void:
	velocity = Vector3.ZERO
	watcher().tick(delta)
	if spectate_target() != null: # riding along with them (we're invisible and have no collision)
		free_cam_fast = false
		return
	spring.spring_length = 0.0
	head.position.y = 1.6
	if restricted_view():
		return # nobody to watch (an out hunter does not fly around): the view holds still
	var input := _move_input()
	var dir := head.global_transform.basis * Vector3(input.x, 0, input.y)
	var up := 0.0
	if _wants("jump"):
		up += 1.0
	if _wants("crouch"):
		up -= 1.0
	if is_bot and _bot_freecam_state == 1:
		up = 1.0 # test hook: climb, so the smoke screenshot sees the map from above
	dir.y += up
	free_cam_fast = _wants("sprint") or (is_bot and _bot_freecam_state == 1)
	var speed := PH.FREE_CAM_SPEED * (PH.FREE_CAM_FAST_MULT if free_cam_fast else 1.0)
	if dir.length() > 0.01:
		position += dir.normalized() * speed * delta


## Owner, when out: the next view (the sniper's eyes in a Last Stand, behind somebody, flying the camera yourself).
func _toggle_free_cam() -> void:
	if alive:
		return
	if restricted_view():
		_game().notice("Out hunters can only watch the other hunters" if team == PH.Team.HUNTER else "You hunt in a moment: only the hunters to watch")
		print("[PH] %s: free cam refused (%s)" % [Net.local_name, "out hunter" if team == PH.Team.HUNTER else "a hunter soon"])
		return
	free_cam_fast = false
	watcher().next_view()


func watcher() -> Spectator:
	if watch == null:
		watch = Spectator.new(self, _game())
		add_child(watch)
	return watch


## Owner, when out: the Last Stand sniper whose eyes we see through right now, or null.
func eyes_of() -> Node:
	return watch.looks_through() if watch != null and not alive else null


## HUD: the free camera's fly speed (Shift triples it).
func free_cam_speed() -> float:
	return PH.FREE_CAM_SPEED * (PH.FREE_CAM_FAST_MULT if free_cam_fast else 1.0)


## Owner, when out: who we're following, or null for the free camera.
## A hunter who is out during a round watches only the other hunters (no free camera, no prop
## labels), so they cannot call out hiding props to their team. Found props keep the full view, unless they hunt
## themselves in a moment.
func restricted_view() -> bool:
	if gunning():
		return not alive and team != PH.Team.NONE and side != 0 and _game().phase != PH.Phase.MATCH_OVER \
			and _game().living_players().any(func(q: Node) -> bool: return q.side == side) # (nobody of ours is left: watch anybody)
	if alive or not (team == PH.Team.HUNTER or (team == PH.Team.PROP and watch != null and watch.comes_back)):
		return false
	var ph: int = _game().phase
	return ph == PH.Phase.HIDING or ph == PH.Phase.HUNTING


## Players this spectator may follow.
func _watchable() -> Array:
	var living: Array = _game().living_players()
	living.erase(self)
	if restricted_view():
		living = living.filter(func(p: Node) -> bool: return p.team == PH.Team.HUNTER and (not gunning() or p.side == side))
	return living


var _restricted_logged := false
var _watch_logged := -1


func spectate_target() -> Node:
	if (free_cam and not restricted_view()) or alive:
		return null
	if watch != null and watch.lingers_on() != null:
		return watch.lingers_on()
	var living: Array = _watchable()
	if restricted_view() and is_multiplayer_authority():
		if not _restricted_logged:
			_restricted_logged = true
			print("[PH] %s: %s - watching hunters only (%d to watch)" % [Net.local_name, "out hunter" if team == PH.Team.HUNTER else "a hunter soon", living.size()])
		if not living.is_empty() and spectate_id != _watch_logged:
			var t: Node = Spectator.best(_game(), self, living)
			for q in living:
				if q.peer_id == spectate_id:
					t = q
			_watch_logged = t.peer_id
			print("[PH] %s: watching %s (%s)" % [Net.local_name, t.display_name, PH.team_name(t.team)])
	elif alive:
		_restricted_logged = false
	if living.is_empty():
		return null
	for p in living:
		if p.peer_id == spectate_id:
			return p
	var first := Spectator.best(_game(), self, living)
	spectate_id = first.peer_id
	return first


func _cycle_spectate(step: int) -> void:
	var living: Array = _watchable()
	if living.is_empty():
		return
	free_cam = false
	var i := 0
	for k in living.size():
		if living[k].peer_id == spectate_id:
			i = k
	spectate_id = living[posmod(i + step, living.size())].peer_id
	if watch != null:
		watch.chosen()


## Step sounds from how far the body moved (works for remote players too).
func _footsteps(is_self: bool) -> void:
	var p := global_position
	var moved := Vector2(p.x - _last_step_pos.x, p.z - _last_step_pos.z).length()
	var heading := p - _last_step_pos
	_last_step_pos = p
	if moved < 1.0:
		_step_pace = lerpf(_step_pace, moved / get_physics_process_delta_time(), 0.15)
	if not alive or moved > 1.0 or moved < 0.001 or prone: # (on the belly: no steps)
		return
	_step_dist += moved
	var is_prop := is_prop_now()
	if _step_dist < (PH.PROP_STRIDE if is_prop else PH.HUNTER_STRIDE):
		return
	_step_dist = 0.0
	var vol := -16.0 if is_self else (-10.0 if is_prop else -4.0)
	if crouching:
		vol -= 5.0
	if is_prop and _step_pace < PH.CAREFUL_SPEED * 1.6: # creeping (careful mode) hardly scrapes
		vol -= PH.CAREFUL_HUSH
	if not is_prop: # papers on the walls lift as a hunter runs by (never for a prop)
		MapRooms.passing(p, heading.length() / get_physics_process_delta_time())
	var under := _surface_under()
	if under == AIR:
		return # jumping or falling: no footstep (the landing thud covers touchdown); the stride carries on
	var group := str(PH.STEP_SURFACE.get(under, ""))
	var snd := "step" if group == "" else "step_" + group
	if not is_prop and _game().weather == PH.WEATHER_SNOW:
		var way := Vector3(heading.x, 0, heading.z) * 100.0 # two prints for each step sound: a stride is two metres
		MapWeather.step(p - way.normalized() * PH.HUNTER_STRIDE * 0.5, way, not _left_foot)
		MapWeather.step(p, way, _left_foot)
	if is_prop:
		snd = "scrape_soft" if group == "grass" or group == "carpet" else "scrape"
	Sfx.play_at(_game(), snd, p, vol, 6.0, not is_self) # others' steps are muffled through walls and floors


const AIR := "<air>"


## The surface kind under our feet (for footstep sounds), "" when unknown, AIR when nothing is
## within 0.25 m below the feet (works for remote players too, who have no is_on_floor()).
func _surface_under() -> String:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3,
		global_position + Vector3.DOWN * 0.25, PH.LAYER_WORLD, [get_rid()])
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return AIR
	return MapBuilder.surface_kind(_game().map_id, hit["collider"], hit["position"])


## Owner: everything about the view that moves with the picture, not with the physics.
func _frame_view(delta: float) -> void:
	_update_recoil(delta)
	if not alive:
		_sway = Vector3.ZERO
		if hands:
			hands.shown = false
			hands.frame(delta)
		return
	if gunner != null and _game().gunning():
		gunner.settle(delta)
		_ads_t = 0.0
		var want := gunner.view(delta) - _moment_fov
		camera.fov = lerpf(camera.fov, want, 1.0 - exp(-delta * (26.0 if zoomed else 18.0)))
		_frame_gun(delta)
		_update_scope_sway(delta)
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
	var with_gun := team == PH.Team.HUNTER or armed
	if hands == null:
		if not with_gun and game.phase != PH.Phase.LOBBY: # (made in the lobby: a prop who gets the rifle has no time for it)
			return
		hands = ViewGun.new()
		hands.cam = camera
		camera.add_child(hands)
		hands.dress(Progress.paint_in(wear))
		flashlight.light_cull_mask &= ~ViewGun.LAYER
	var h := hands
	var fight: bool = game.gunning()
	h.shown = with_gun and not _body_shown and camera.fov > (PH.SNIPER_ZOOM_FOV + 12.0 if armed else (Settings.fov * 0.3 + 12.0 if fight and Arsenal.scoped(weapon) else 0.0))
	h.away = _gun_away
	if team == PH.Team.PROP: # (from the start of the round, for the same reason)
		h.wear(ViewArms.look_of(PropLibrary.character_scene(-1)))
	elif with_gun:
		var shirt: Color = game.fight.shirt(self) if not armed else Color(0, 0, 0, 0)
		h.wear(ViewArms.look_of(PropLibrary.character_scene(look)) + (ViewArms.SICK if look >= PropLibrary.INFECTED_LOOK else "")
			+ (":" + shirt.to_html(false) if shirt.a > 0.0 else ""))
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
	h.sprint = h.speed > lerpf(WALK_SPEED, SPRINT_SPEED, 0.5) if not fight else gunner.lowered()
	h.empty = fight and rounds_left() <= 0
	h.better = fight and is_better(weapon)
	h.forged = better if fight else 0
	h.crouch = crouching
	h.aim = ads_amount()
	h.look = Vector2(head.rotation.x, head.rotation.y)
	h.wall = _wall_near
	h.rest = game.duel.holding()
	h.alert = game.phase == PH.Phase.HUNTING and not h.rest
	h.clock = game.time_left
	h.lamp = flashlight.visible
	h.day = not game.night
	h.frame(delta)
	while not h.cases.is_empty() and float(h.cases[0][0]) <= 0.0:
		var c: Array = h.cases.pop_front()
		game.own_casing(self, h.port(), h.lens_scale(), Arsenal.pellets(int(c[1])) > 1, int(c[1]) == Arsenal.DOUBLE)


## Owner/HUD: rounds in the gun as the player knows it, shots the server has not counted yet included (-1 = no count).
func rounds_left() -> int:
	if gunning():
		return gunner.rounds_left() if gunner != null else mag_of(weapon)
	if armed:
		return maxi(ammo - _unseen, 0)
	return maxi(ak_ammo - _unseen, 0) if weapon == 0 else -1


## Owner/HUD: how far the AK is raised to the sights (eased 0..1).
func ads_amount() -> float:
	if gunning():
		return gunner.amount() if gunner != null else 0.0
	return ease(_ads_t, -2.0)


## The rifle's spread cone (degrees): wide from the hip, none once the eye is at the scope (1.29.0).
static func rifle_spread(speed: float, air: bool, fov: float) -> float:
	var hip := PH.SNIPER_HIP_SPREAD + PH.SNIPER_HIP_MOVING * clampf(speed / SPRINT_SPEED, 0.0, 1.0) + (PH.SNIPER_HIP_AIR if air else 0.0)
	var scope := PH.SNIPER_ZOOM_FOV + 2.5
	return minf(hip, PH.SNIPER_HIP_MOST) * clampf((fov - scope) / (PH.SNIPER_SCOPE_IN - scope), 0.0, 1.0)


## Owner/HUD: the current spread cone of the AK or the Last Stand rifle (degrees); 0 for the shotgun.
func spread_deg() -> float:
	if gunning():
		return gunner.spread_deg() if gunner != null else 1.0
	if armed:
		return rifle_spread(Vector2(velocity.x, velocity.z).length(), not is_on_floor(), camera.fov)
	if team != PH.Team.HUNTER or weapon != 0:
		return 0.0
	var s := PH.AK_SPREAD_BASE + _bloom
	s += PH.AK_SPREAD_MOVING * clampf(Vector2(velocity.x, velocity.z).length() / SPRINT_SPEED, 0.0, 1.0)
	if not is_on_floor():
		s += PH.AK_SPREAD_AIR
	if crouching:
		s *= PH.AK_CROUCH_SPREAD
	return s * lerpf(1.0, PH.AK_ADS_SPREAD, ads_amount())


## Owner: bloom closes, and after a burst the view drifts back down part of the climb.
func _update_recoil(delta: float) -> void:
	_since_shot += delta
	if _climb != Vector2.ZERO: # the push of the last shot, spread over a few hundredths of a second
		var rise := _climb * (1.0 - exp(-delta * 48.0)) if _climb.length_squared() > 0.0000001 else _climb
		head.rotation.x += rise.x
		head.rotation.y += rise.y
		_climb -= rise
	if _since_shot > 0.12:
		_bloom = maxf(_bloom - PH.AK_BLOOM_RECOVER * delta, 0.0)
	if _since_shot > 0.3:
		_shot_index = 0
	if _since_shot > 0.14 and _recoil_back.length_squared() > 0.0:
		var step := _recoil_back * minf(1.0, delta * 9.0)
		if _recoil_back.length() < 0.0004:
			step = _recoil_back
		head.rotation.x -= step.x
		head.rotation.y -= step.y
		_recoil_back -= step


## The grenade still in this player's hand on this screen (null once it has left it): GrenadeLook asks.
func held_grenade() -> Node3D:
	if hands and hands.shown:
		return hands.held_grenade()
	var who: HunterBody = body if model.visible else null
	return who.ball if who and who.ball and who.ball.visible else null


## Where that hand was when it let go (a guess when nobody is drawn).
func throwing_hand() -> Vector3:
	if hands and hands.shown:
		return hands.throwing_hand()
	var who: HunterBody = body if model.visible else null
	return who.ball.global_position if who and who.ball else camera.global_position


## Owner: the scoped view drifts slowly. Holding Shift steadies it for a few seconds.
## The drift is applied to the camera (not the head), so the aim and the view move together.
func _update_scope_sway(delta: float) -> void:
	var base := Vector3.ZERO
	var fight := gunning()
	if not (armed or (fight and Arsenal.scoped(weapon))) or not alive:
		_steady_left = PH.SCOPE_STEADY_TIME
		_steadying = false
		_sway_scale = 1.0
	elif not zoomed:
		_steady_left = PH.SCOPE_STEADY_TIME # refills each time you scope in
		_steadying = false
		_sway_scale = 1.0
	else:
		var steady_held := _wants("sprint")
		var target := 1.0
		if steady_held and _steady_left > 0.0:
			_steady_left = maxf(_steady_left - delta, 0.0)
			target = PH.SCOPE_STEADY_SCALE
			if not _steadying:
				_steadying = true
				print("[PH] %s: steady aim (scope sway suppressed)" % Net.local_name)
		elif _steadying:
			_steadying = false
			print("[PH] %s: steady aim ran out - scope sway is back" % Net.local_name)
		_sway_scale = lerpf(_sway_scale, target, 1.0 - exp(-delta * 10.0))
		_sway_t += delta * PH.SCOPE_SWAY_SPEED
		var amp := deg_to_rad(PH.SCOPE_SWAY_DEG) * _sway_scale * (0.45 if fight else 1.0)
		# Two slow sines each, so the drift doesn't look like an obvious loop.
		var sx := sin(_sway_t) * 0.6 + sin(_sway_t * 0.37 + 1.7) * 0.4
		var sy := sin(_sway_t * 0.73 + 0.9) * 0.6 + sin(_sway_t * 0.29 + 3.1) * 0.4
		base.x = amp * sy
		base.y = amp * sx
	_sway = base
	_shake_left = maxf(_shake_left - delta, 0.0)
	if _shake_left > 0.0:
		_shake_t += delta * 70.0
		var f := _shake_left / maxf(_shake_duration, 0.001)
		base.x += sin(_shake_t) * deg_to_rad(_shake_amp) * f * 0.6
		base.y += cos(_shake_t * 0.73) * deg_to_rad(_shake_amp) * f * 0.5
	else:
		_shake_amp = 0.0
		_shake_t = 0.0
	if hands:
		base += hands.punch * (PI / 180.0)
	camera.rotation = base


## One of the [light, heavy] pairs of PH for the thing we are; people get 1.0 or the light end.
func _by_weight(pair: Array) -> float:
	if not is_prop_now() or current_form() < 0:
		return 1.0
	return lerpf(pair[0], pair[1], PropFeel.heft(current_form()))


## Owner: towards the speed we want (1.27.0). A person and a mug do as they are told, a piano takes a moment
## to get going and to stop, balls and wheels run on.
func _gather(want: Vector3, speed: float, delta: float, hold: bool) -> void:
	var form := current_form()
	if hold or not is_prop_now() or form < 0:
		_pace = want
		return
	var heft := PropFeel.heft(form)
	var braking := want.length_squared() < 0.01 or want.dot(_pace) < 0.0
	var time: float = lerpf(PH.PROP_START[0], PH.PROP_START[1], heft)
	if braking:
		time = lerpf(PH.PROP_STOP[0], PH.PROP_STOP[1], heft)
		if PropFeel.coasts(form) and want.length_squared() < 0.01:
			time = lerpf(PH.PROP_COAST[0], PH.PROP_COAST[1], heft)
	_pace = _pace.move_toward(want, maxf(speed, WALK_SPEED) / time * delta)


## Owner: kick the camera briefly (shots, taking a hit).
func add_camera_shake(deg: float, duration := 0.14) -> void:
	_shake_amp = maxf(_shake_amp, deg)
	_shake_left = maxf(_shake_left, duration)
	_shake_duration = maxf(_shake_duration, duration)


## Owner: a hit prop gets a short push away from the shooter plus a shake (not the sniper while it looks through the scope).
func apply_knockback(dir: Vector3) -> void:
	if team != PH.Team.PROP or not alive or (armed and zoomed):
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		return
	_knockback = flat.normalized() * PH.HIT_KNOCKBACK * _by_weight(PH.PROP_KICKED)
	add_camera_shake(PH.HIT_SHAKE_DEG, 0.18)
	if freezing:
		_shaken = PH.CRACK_TIME
	print("[PH] %s: hit knockback" % Net.local_name)


## Local-only health readout above a prop, shown to the hunter who just hit it.
func show_health_tag(hp: int, max_hp: int) -> void:
	if hp <= 0: # found: what is left of the prop says it, a red 0 over the one who falls out only hides them
		_health_tag_left = minf(_health_tag_left, 0.01)
		return
	if _health_tag == null:
		_health_tag = Label3D.new()
		_health_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_health_tag.font_size = 48
		_health_tag.outline_size = 14
		_health_tag.pixel_size = 0.0011
		_health_tag.fixed_size = true # same on-screen size up close and far away (it used to fill the view up close)
		_health_tag.no_depth_test = true
		add_child(_health_tag)
	_health_tag.text = "%d/%d" % [hp, max_hp]
	_health_tag.modulate = Color(1.0, 0.85, 0.35) if hp * 2 >= max_hp else Color(1.0, 0.35, 0.3)
	_health_tag.position = Vector3(0, _form_height(current_form()) + 0.8, 0)
	_health_tag.visible = true
	_health_tag_left = 2.0
	print("[PH] %s: health tag %d/%d" % [Net.local_name, hp, max_hp])


## ROUND_OVER: vote for the next map (1/2/3). Host /map still forces a map.
## Number key `i` (from 0): a map vote between rounds, the extra tool while the props hide, a gun in the hunt.
func _number(i: int) -> void:
	var game := _game()
	if game.voting():
		_vote_map(i)
	elif game.gunning():
		gunner.number(i)
	elif game.phase == PH.Phase.HIDING and team == PH.Team.HUNTER and alive:
		game.kit.pick(i)
	elif i < 2:
		_select_weapon(i)


func _vote_map(id: int) -> void:
	var game := _game()
	if not game.voting():
		return
	if id < 0 or id >= game.vote_choices():
		return
	my_vote = id
	game._vote_request.rpc_id(1, id)
	Sfx.play_ui(self, "vote", -6.0)


func _select_weapon(w: int) -> void:
	if team != PH.Team.HUNTER or not alive or armed:
		return
	var game := _game()
	if game.phase == PH.Phase.LOBBY or game.phase == PH.Phase.ROUND_OVER:
		return
	if weapon == w:
		return
	if reloading and weapon == 0: # switching weapon drops the reload; the AK keeps the rounds it had
		_server_cancel_reload.rpc_id(1)
	weapon = w
	if hands:
		hands.change(w)
	Sfx.play_ui(self, "weapon_switch", -6.0)


## Owner: R with nothing to reload: have a look at the gun (or at the time).
func _fiddle() -> void:
	if hands and alive and hands.shown and not reloading and not zoomed and not aiming \
			and (armed or rounds_left() >= (mag_full(weapon) if gunning() else (PH.AK_MAG if weapon == 0 else -1))):
		hands.inspect()


## Owner: ask the server to reload the AK. R still locks rotation for props.
func _request_reload() -> void:
	var game := _game()
	if game.gunning():
		gunner.reload()
		return
	if team != PH.Team.HUNTER or not alive or weapon != 0 or reloading:
		return
	if game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING:
		return
	if ak_ammo >= PH.AK_MAG:
		return
	_server_reload.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _server_cancel_reload() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().cancel_reload(self, "switched weapon")


@rpc("any_peer", "call_local", "reliable")
func _server_reload() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().start_reload(self)


func _shoot() -> void:
	_fire_cd = PH.SNIPER_COOLDOWN if armed \
			else (PH.SHOTGUN_COOLDOWN if weapon == 1 else PH.FIRE_COOLDOWN)
	# Recoil: kick the view model back and the aim up (the AK follows a learnable pattern).
	var ak := not armed and weapon == 0
	var ads := ads_amount()
	var origin := camera.global_position
	var dir := -camera.global_transform.basis.z
	if armed or (ak and not is_bot): # spread is rolled before this shot's bloom: the first shot goes where you point
		var wide := spread_deg()
		var cone := tan(deg_to_rad(wide))
		var b := camera.global_transform.basis
		var ang := randf() * TAU
		var r := sqrt(randf()) * cone
		dir = (dir + b.x * cos(ang) * r + b.y * sin(ang) * r).normalized()
		if armed:
			print("[PH] %s: rifle shot %s, spread %.1f deg" % [Net.local_name, "through the scope" if zoomed else "from the hip", wide])
	if not is_bot:
		if ak:
			var up: float = PH.AK_RECOIL_UP[mini(_shot_index, PH.AK_RECOIL_UP.size() - 1)]
			var side := sin(float(_shot_index) * 0.55 + 0.6) * PH.AK_RECOIL_SIDE \
				* clampf(float(_shot_index - 3) / 4.0, 0.0, 1.0)
			var mult := (1.0 - ads * 0.3) * (0.8 if crouching else 1.0)
			var kick := Vector2(deg_to_rad(up), deg_to_rad(side)) * mult
			_climb += kick
			_recoil_back += kick * PH.AK_RECOIL_RECOVER
			_bloom = minf(_bloom + PH.AK_BLOOM_PER_SHOT, PH.AK_BLOOM_MAX)
			_shot_index += 1
		else:
			var push := Vector2(0.035 if armed else 0.025, randf_range(-0.004, 0.004))
			_climb += push
			_recoil_back += push * 0.55
	if hands:
		hands.fired()
		_game().own_shot(self, origin, dir)
		work_sound()
		if ak and rounds_left() <= 6: # the magazine rattles when it is nearly empty
			Sfx.play_ui(self, "dry", -15.0)
	if not multiplayer.is_server() and (armed or ak):
		_unseen += 1
	_since_shot = 0.0
	_server_shoot.rpc_id(1, origin, dir, weapon)


## Everyone hears the shotgun pumped and the rifle's bolt worked after a shot.
func work_sound() -> void:
	var act := "bolt" if armed else Arsenal.act(weapon)
	if act == "":
		return
	var held := weapon
	var tw := create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(func() -> void:
		if alive and weapon == held and (armed or held != 0):
			Sfx.play_at(self, "rifle_bolt" if act == "bolt" else "pump", global_position + Vector3.UP * 1.2, -5.0))


## Everyone: a visible jolt when this prop is hit (dir = shooter -> prop).
func flinch(dir: Vector3) -> void:
	if body != null:
		body.flinch(model.global_basis.inverse() * dir)
		return
	if model == null or team != PH.Team.PROP:
		return
	var local := model.global_transform.basis.inverse() * Vector3(dir.x, 0.0, dir.z).normalized()
	model.rotation.x += local.z * 0.28
	model.rotation.z -= local.x * 0.28
	model.scale = Vector3(1.1, 0.86, 1.1)


@rpc("any_peer", "call_local", "reliable")
func _server_shoot(origin: Vector3, dir: Vector3, requested_weapon: int = 0) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().handle_shot(self, origin, dir.normalized(), clampi(requested_weapon, 0, 1 if not gunning() else Arsenal.COUNT - 1))


## Server: change max health, keeping the same fraction of health (Last Stand arming/disarming).
func server_set_max_health(new_max: int, full := false) -> void:
	var frac := 1.0 if full else clampf(float(health) / maxf(max_health, 1.0), 0.0, 1.0)
	max_health = new_max
	health = clampi(roundi(frac * new_max), 1, new_max)
	_form_hp = -1 # the next disguise change measures the fraction afresh
	_form_max = -1


## Server only. Returns true if this hit killed the player.
func server_damage(amount: int) -> bool:
	if _game().duel.holding(): # the head start of the Last Stand: nobody gets hurt
		return false
	health = maxi(health - amount, 0)
	if health == 0 and alive:
		if team == PH.Team.PROP:
			_game().note_hide_spot(self, false) # for the end-of-round reveal
		alive = false
		_game().jobs.pay(self)
		deaths += 1
		return true
	return false


func server_heal(amount: int) -> void:
	health = mini(health + amount, max_health)


## Owner: a hit gave us the escape burst (the server rate-limits it).
func start_speed_burst() -> void:
	if not is_prop_now() or not alive:
		return
	if freezing and brain == null and not (is_bot and Net.args.has("bot-freeze")): # it would run out before the first step: it starts with that (_break_out)
		_burst_waits = PH.BURST_WAIT
		_shaken = PH.CRACK_TIME
		return
	_speed_burst_left = PH.SPEED_BURST_TIME
	print("[PH] %s: speed burst!" % Net.local_name)


## Owner, hit while frozen: a movement key ends the freeze. Never the hit itself - some want to sit a stray bullet out.
func _break_out() -> void:
	freezing = false # (_move_input says nothing while we are)
	if _move_input().length() < 0.2:
		freezing = true
		return
	_let_go = true
	_shaken = 0.0
	print("[PH] %s: broke out of the freeze%s" % [Net.local_name, " with a burst" if _burst_waits > 0.0 else ""])
	if _burst_waits > 0.0:
		_burst_waits = 0.0
		start_speed_burst()


# ---------------------------------------------------------------- careful mode (props)

## Owner: while the aim key is held the view glides close to the prop, it creeps, and the wheel turns it in steps.
func _be_careful(delta: float, game: Node, frozen: bool) -> void:
	var on: bool = is_prop_now() and not frozen and _speed_burst_left <= 0.0 \
		and (game.phase == PH.Phase.HIDING or game.phase == PH.Phase.HUNTING) \
		and (_bot_careful > 0.0 if is_bot else _wants("spectate_prev"))
	if on != careful:
		careful = on
		print("[PH] %s: careful mode %s" % [Net.local_name, "on" if on else "off"])
	_care = lerpf(_care, 1.0 if careful else 0.0, 1.0 - exp(-delta * 9.0))
	if _care < 0.002:
		_care = 0.0
	if is_prop_now() and spring.spring_length > 0.0:
		spring.spring_length = lerpf(PROP_CAMERA_DISTANCE, careful_distance(), _care)


## How near the careful view comes: a mug fills a good part of the picture, a couch is not cut off.
func careful_distance() -> float:
	var s := PropLibrary.size(current_form())
	return clampf(s.length() * PH.CAREFUL_VIEW.x + PH.CAREFUL_VIEW.y, 0.5, PROP_CAMERA_DISTANCE)


## The view turns round a point above the prop: close up that point comes down with it, so the prop stands a little
## under the middle of the picture, clear of the lines at the bottom.
func careful_drop() -> float:
	if _care == 0.0:
		return 0.0
	return _care * maxf(_head_at.y - PropLibrary.size(current_form()).y * 0.5 - careful_distance() * PH.CAREFUL_ABOVE, 0.0)


## Owner: one notch of the wheel. The steps count from the walls, so the first one makes a crooked prop square to them
## (or to a twelfth of a full turn). From then on it keeps that facing until the lock key lets go.
func turn_step(way: int) -> void:
	if not careful:
		return
	var step := deg_to_rad(PH.CAREFUL_TURN)
	var from: float = model.rotation.y if is_nan(_turn_to) else _turn_to
	var n := from / step
	_turn_to = wrapf((floorf(n + 0.02) + 1.0 if way > 0 else ceilf(n - 0.02) - 1.0) * step, -PI, PI)
	rotation_locked = true
	Sfx.play_ui(self, "turn_step", -13.0)
	print("[PH] %s: turned a step to %d degrees" % [Net.local_name, roundi(rad_to_deg(_turn_to))])


func speed_burst_left() -> float:
	return _speed_burst_left


# ---------------------------------------------------------------- hunter scanner

## Owner: ask the server for a scan (the server decides who is in range and keeps the uses).
func _use_scanner() -> void:
	var game := _game()
	if team == PH.Team.PROP and alive and not armed and game.phase == PH.Phase.HUNTING and not gunning():
		game.jobs.skip() # (1.32.0) props have no scanner: the key skips a side job they don't fancy, once a round
		return
	if team != PH.Team.HUNTER or not alive or game.phase != PH.Phase.HUNTING:
		return
	if scanner_uses <= 0 or Time.get_ticks_msec() < _scan_ms:
		return
	_scan_ms = Time.get_ticks_msec() + 1500
	_server_scanner.rpc_id(1)
	Sfx.play_ui(self, "scan", -8.0)


@rpc("any_peer", "call_local", "reliable")
func _server_scanner() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().handle_scanner(self)


## Local-only: the prop's own shape glows through walls for a moment (hunter's scanner), from when the
## sweep reaches it (`delay`). Called only on the scanning hunter's peer, for real props the server picked.
func show_scanner_glow(duration: float, delay := 0.0) -> void:
	if not alive or team != PH.Team.PROP:
		return
	if _scan_glow and is_instance_valid(_scan_glow):
		_scan_glow.queue_free()
	var glow: Node3D = PropLibrary.make_laststand_visual() if armed else PropLibrary.make_visual(current_form())
	var mats: Array = Fx.outline_material()
	_set_glow(glow, mats[0])
	model.add_child(glow)
	_scan_glow = glow
	glow.visible = delay <= 0.0
	var tw := glow.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_callback(glow.show)
	tw.tween_interval(0.0)
	for m: ShaderMaterial in mats[1]:
		tw.parallel().tween_property(m, "shader_parameter/fade", 0.0, duration * 0.55).set_delay(duration * 0.45)
	tw.tween_callback(glow.queue_free)


func _set_glow(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_glow(c, mat)


# ---------------------------------------------------------------- hunter grenade

## Owner: ask the server to throw a grenade from our view. The server owns the body and the blast.
func _use_grenade() -> void:
	var game := _game()
	if team != PH.Team.HUNTER or not alive or game.phase != PH.Phase.HUNTING:
		return
	if grenades_left <= 0 or down:
		return
	_server_grenade.rpc_id(1)
	if hands:
		hands.throw()
	Sfx.play_ui(self, "grenade_pin", -6.0)


@rpc("any_peer", "call_local", "reliable")
func _server_toss() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	var f: Node = _game().fight
	if f != null and f.mode == PH.Mode.BOMB:
		f.bomb.toss(self)


## Owner (1.32.0): throw a bought smoke grenade (1) or flashbang (2).
func _use_utility(kind: int) -> void:
	var game := _game()
	if team != PH.Team.HUNTER or not alive or down or game.phase != PH.Phase.HUNTING:
		return
	if (kind == 1 and not gear & BuyMenu.SMOKE) or (kind == 2 and BuyMenu.flashes(self) <= 0):
		return
	_server_utility.rpc_id(1, kind)
	if hands:
		hands.throw()
	Sfx.play_ui(self, "grenade_pin", -6.0)


@rpc("any_peer", "call_local", "reliable")
func _server_utility(kind: int) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().throw_grenade(self, kind)


@rpc("any_peer", "call_local", "reliable")
func _server_grenade() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().throw_grenade(self)


# ---------------------------------------------------------------- disguise / unstuck

func _try_disguise() -> void:
	if team != PH.Team.PROP or not alive or armed or pick == null:
		return
	pick.refresh()
	if pick.far:
		_game().notice("Too far away. Walk closer to become a %s." % PropLibrary.prop_name(pick.target_id))
	elif pick.target != null:
		become(pick.target_id, pick.target.global_rotation.y)
	elif pick.can_pick():
		_game().notice("Nothing to become there. Look at an object close by.")


## Owner: turn into a prop and copy its facing so we blend in.
## Refuses (returns false) if there's no room for the new shape nearby.
func become(id: int, yaw: float) -> bool:
	if armed: # the Last Stand sniper has dropped its disguise for the rifle
		return false
	_turn_to = NAN
	if id == current_form():
		model.rotation.y = yaw
		rotation_locked = true
		return true
	if _disguise_cd > 0.0:
		if not is_bot:
			_game().notice("Wait a moment before changing disguise again.")
		return false
	var spot: Variant = _find_free_spot(id, yaw)
	if spot == null:
		_game().notice("Not enough room to become a %s here." % PropLibrary.prop_name(id))
		return false
	position = spot
	prop_id = id
	_disguise_cd = PH.DISGUISE_COOLDOWN
	model.rotation.y = yaw
	collision.rotation.y = yaw
	rotation_locked = true
	return true


## Server: refuse a disguise change that breaks the rules (checked as the owner's prop_id arrives,
## and for the host's own player): a living prop in HIDING/HUNTING may only take the form of a
## decoy or clone it can see within reach, at most once per PH.DISGUISE_COOLDOWN, and never while
## armed. Lobby, round-over and round-start resets are not checked.
func _server_refuses_form(old: int, v: int) -> bool:
	if not _built or not is_inside_tree() or not multiplayer.is_server():
		return false
	if team != PH.Team.PROP or not alive:
		return false
	var game := _game()
	if game == null or (game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING):
		return false
	var old_form := clampi(old, 0, PropLibrary.count() - 1)
	var new_form := clampi(v, 0, PropLibrary.count() - 1)
	if new_form == old_form: # -1 and 0 are both the spawn crate
		return false
	var now := Time.get_ticks_msec()
	var reason := ""
	if armed:
		reason = "the Last Stand sniper has no disguise"
	elif now < _form_next_ms - int(PH.DISGUISE_JITTER_SLACK * 1000.0):
		reason = "too soon after the last change"
	elif not _decoy_in_reach(new_form):
		reason = "no %s in reach" % PropLibrary.prop_name(new_form)
	if reason.is_empty():
		_form_next_ms = maxi(_form_next_ms, now) + int(PH.DISGUISE_COOLDOWN * 1000.0)
		return false
	if now - _refuse_sent_ms > 400: # the owner's sync repeats the value until it switches back
		_refuse_sent_ms = now
		print("[PH] refused %s's disguise as a %s: %s" % [display_name, PropLibrary.prop_name(new_form), reason])
		_disguise_refused.rpc_id(peer_id, old, reason)
	return true


## Server: is there a decoy (or clone, or stock that looks like one: PickRank.sources) of this form within
## disguise reach that the prop can see?
## Generous on purpose (the server's copy trails the owner a little): reach is the owner's ray
## length plus PH.DISGUISE_SERVER_SLACK, and any clear line from the body or camera will do.
func _decoy_in_reach(form: int) -> bool:
	var reach := PH.DISGUISE_RANGE + PROP_CAMERA_DISTANCE + PH.DISGUISE_SERVER_SLACK
	var space := get_world_3d().direct_space_state
	var eyes: Array[Vector3] = [global_position + Vector3.UP * 1.0, head.global_position, camera.global_position,
		camera.global_position + Vector3.UP * PropView.LIFTS[-1]] # the owner's view may have risen (PropView)
	for d in PickRank.sources(get_tree()):
		var dn := d as Node3D
		if dn == null or PickRank.id_of(dn) != form or dn.global_position.distance_to(global_position) > reach:
			continue
		if PickRank.seen(space, eyes, dn, PropLibrary.size(form) * 0.5, PH.LAYER_WORLD, [get_rid()]):
			return true
	return false


## Test hook: a prop form with nothing like it within 25 m (the last one in the library first).
func _far_form(game: Node) -> int:
	for id in range(PropLibrary.count() - 1, 0, -1):
		var near := false
		for d: Node in PickRank.sources(game.get_tree()):
			if PickRank.id_of(d) == id and (d as Node3D).global_position.distance_to(global_position) < 25.0:
				near = true
				break
		if not near and id != current_form():
			return id
	return 1


## Server -> owner: that disguise change was refused; switch back.
@rpc("any_peer", "call_local", "reliable")
func _disguise_refused(form: int, reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1 or not is_multiplayer_authority():
		return
	print("[PH] %s: disguise refused (%s)" % [Net.local_name, reason])
	prop_id = maxi(form, 0) if form < 0 and is_bot else form # bots stop retrying as the spawn crate
	_disguise_cd = PH.DISGUISE_COOLDOWN
	_game().notice("Can't change disguise: %s." % reason)


func _try_unstuck() -> void:
	if not alive or _unstuck_cd > 0.0:
		return
	_unstuck_cd = PH.UNSTUCK_COOLDOWN
	var spot: Variant = _find_free_spot(current_form(), model.rotation.y)
	if spot == null:
		_game().notice("Couldn't find a free spot - try moving.")
		return
	position = spot
	velocity = Vector3.ZERO


## Would `form` (rotated by yaw) fit with its feet at `at`?
func _fits(form: int, at: Vector3, yaw: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _form_shape(form)
	q.transform = Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, _form_height(form) * 0.5 + 0.05, 0))
	q.collision_mask = PH.LAYER_WORLD | PH.LAYER_PLAYERS
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## The current position if the form fits there, else the nearest free spot within 3 m that can be
## reached in a straight line (so a thin wall is never stepped through), else null. Only what the
## player's current shape is already stuck in is ignored by that line.
func _find_free_spot(form: int, yaw: float) -> Variant:
	if _fits(form, position, yaw):
		return position
	var stuck_in := _overlapping_rids()
	var lift := Vector3.UP * clampf(_form_height(form) * 0.5, 0.3, 1.0)
	for r: float in [0.5, 1.0, 1.5, 2.0, 3.0]:
		for i in 8:
			var a := i * TAU / 8.0
			var p := position + Vector3(cos(a), 0, sin(a)) * r
			if _fits(form, p, yaw) and _line_clear(position + lift, p + lift, stuck_in):
				return p
	return null


## World colliders the player's current collision shape overlaps right now.
func _overlapping_rids() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = collision.shape
	q.transform = collision.global_transform
	q.collision_mask = PH.LAYER_WORLD
	q.exclude = [get_rid()]
	for h in get_world_3d().direct_space_state.intersect_shape(q, 16):
		out.append(h["rid"])
	return out


func _line_clear(from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, PH.LAYER_WORLD, exclude)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Test hook (smoke T): stand 0.55 m from the nearest wall, ask for a spot for the widest prop and
## log whether it stayed on this side of the wall.
func _unstuck_wall_test() -> void:
	var space := get_world_3d().direct_space_state
	var base := position
	var wall := {}
	for i in 16:
		var a := i * TAU / 16.0
		var from := base + Vector3.UP * 0.5
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(cos(a), 0, sin(a)) * 12.0, PH.LAYER_WORLD, [get_rid()]))
		if not hit.is_empty() and absf(hit["normal"].y) < 0.3 and (wall.is_empty() or from.distance_to(hit["position"]) < base.distance_to(wall["position"])):
			wall = hit
	if wall.is_empty():
		print("[PH] %s: unstuck wall test: no wall nearby" % Net.local_name)
		return
	var n: Vector3 = wall["normal"]
	var widest := 0
	for id in PropLibrary.count():
		if PropLibrary.size(id).x > PropLibrary.size(widest).x:
			widest = id
	var test_at := Vector3(wall["position"].x, base.y, wall["position"].z) + Vector3(n.x, 0, n.z).normalized() * 0.55
	position = test_at
	var spot: Variant = _find_free_spot(widest, atan2(n.x, n.z))
	position = base
	var ok := spot == null or (spot as Vector3 - Vector3(wall["position"].x, base.y, wall["position"].z)).dot(n) > 0.0
	print("[PH] %s: unstuck wall test (%s): %s" % [Net.local_name, PropLibrary.prop_name(widest),
		"stays on this side" if ok else "THROUGH THE WALL"])


# ---------------------------------------------------------------- decoy clone

## Owner: ask the server to drop a frozen copy of our current disguise where we stand.
func _use_clone() -> void:
	var game := _game()
	if team != PH.Team.PROP or not alive or armed or clones_left <= 0:
		return
	if game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING:
		return
	if current_form() < 0:
		game.notice("Disguise first, then drop a clone.")
		return
	_server_clone.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _server_clone() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().use_clone(self)


# ---------------------------------------------------------------- taunt

## Owner: the taunt key went down. The wheel opens (a quick tap still taunts small on release).
func _open_taunt_wheel() -> void:
	if team != PH.Team.PROP or not alive or armed:
		return
	var phase: int = _game().phase
	if phase != PH.Phase.HIDING and phase != PH.Phase.HUNTING:
		return
	taunt_wheel_open = true
	taunt_pick = 0
	_taunt_held = 0.0
	_taunt_aim = Vector2.ZERO


## Owner, while the wheel is up: the mouse picks a size (left small, up medium, right big) and does
## not turn the view; 1/2/3 pick and taunt at once; releasing the key taunts. True = event used.
func _taunt_wheel_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		_taunt_aim = (_taunt_aim + (event as InputEventMouseMotion).relative).limit_length(PH.TAUNT_WHEEL_PICK * 2.0)
		if _taunt_aim.length() >= PH.TAUNT_WHEEL_PICK:
			var a := _taunt_aim.angle() # 0 = right, -PI/2 = up
			taunt_pick = 2 if absf(a) < PI * 0.25 else (1 if a < -PI * 0.25 and a > -PI * 0.75 else 0)
		return true
	for i in 3:
		if event.is_action_pressed("weapon_%d" % (i + 1)):
			taunt_pick = i
			_close_taunt_wheel(true)
			return true
	if event.is_action_released("taunt"):
		_close_taunt_wheel(true)
		return true
	return false


func _close_taunt_wheel(fire: bool) -> void:
	if not taunt_wheel_open:
		return
	taunt_wheel_open = false
	if fire:
		_try_taunt(0 if _taunt_held < PH.TAUNT_TAP_TIME and _taunt_aim.length() < PH.TAUNT_WHEEL_PICK else taunt_pick)


func taunt_cooldown_left() -> float:
	return _taunt_cd


func taunt_cooldown_total() -> float:
	return _taunt_cd_total


func _try_taunt(tier := 0) -> void:
	if not is_prop_now() or not alive or _taunt_cd > 0.0:
		return
	tier = clampi(tier, 0, PH.TAUNT_TIERS.size() - 1)
	_taunt_cd = float(PH.TAUNT_TIERS[tier]["cooldown"])
	_taunt_cd_total = _taunt_cd
	_request_taunt.rpc_id(1, tier)


@rpc("any_peer", "call_local", "reliable")
func _request_taunt(tier: int = 0) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	# The cooldown of the last taunt's size (half a second of slack for the network).
	var cd := float(PH.TAUNT_TIERS[_last_taunt_tier]["cooldown"])
	if Time.get_ticks_msec() - last_taunt_ms < int((cd - 0.5) * 1000.0):
		print("[PH] %s: taunt refused (cooling down)" % display_name)
		return
	server_taunt(true, clampi(tier, 0, PH.TAUNT_TIERS.size() - 1))


## Server: make this prop taunt. `award` = points (player-triggered); false for auto-taunts.
func server_taunt(award: bool, tier := 0, why := "") -> void:
	var game := _game()
	if not is_prop_now() or not alive:
		return
	if game.phase != PH.Phase.HIDING and game.phase != PH.Phase.HUNTING:
		return
	last_taunt_ms = Time.get_ticks_msec()
	var auto := not award # an auto-taunt; a player's own taunt during HIDING also scores 0 but is not one
	if auto:
		tier = 0 # auto-taunts stay small
	_last_taunt_tier = tier
	var size := str(PH.TAUNT_TIERS[tier]["name"]).to_lower()
	var kind := ("taunted %s" % size) if award else ("answered the whistle" if why == "whistle" else ("auto-taunted (frozen)" if freezing else "auto-taunted"))
	if award and game.phase != PH.Phase.HUNTING:
		award = false # hunters are blindfolded while props hide: no points for a free taunt
		kind = "taunted %s while hiding" % size
	var points: int = int(PH.TAUNT_TIERS[tier]["points"]) if award else 0
	if award: # (1.32.0) a taunt is worth it where it is dangerous, and only so many a round score
		var near: Node = game.nearest_living(global_position, PH.Team.HUNTER)
		var reach := float(Net.args.get("taunt-near", PH.TAUNT_NEAR)) # (test switch: smoke X scores the sizes, not the distance)
		if near == null or near.global_position.distance_to(global_position) > reach:
			points = mini(points, 1)
			kind += " far from the hunters"
		if game.round_taunts(peer_id) >= PH.TAUNT_SCORED_MOST:
			points = 0
			kind += ", no more points this round"
	print("[PH] %s %s (+%d)" % [display_name, kind, points])
	if award:
		score += points
		taunts += 1
		game.note_taunt(display_name)
		game.note_round_taunt(peer_id)
		game.jobs.taunted(self, tier)
	var kinds: Array = []
	var bag := range(PH.TAUNT_KINDS)
	var favourite := Progress.taunt_in(wear)
	if favourite < 0: # "Surprise me" (1.32.0): the taunts this player has won in the locker are in the mix too
		bag.append_array(Progress.won_taunts(wear))
	bag.shuffle()
	if favourite >= 0: # the one from the locker comes first
		bag.erase(favourite)
		bag.push_front(favourite)
	for i in int(PH.TAUNT_TIERS[tier]["sounds"]):
		kinds.append(bag[i]) # different sounds back to back
	_taunt.rpc(kinds, auto, tier, why)


@rpc("any_peer", "call_local", "reliable")
func _taunt(kinds: Array, forced: bool, tier: int = 0, why: String = "") -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	var game := _game()
	tier = clampi(tier, 0, PH.TAUNT_TIERS.size() - 1)
	var t: Dictionary = PH.TAUNT_TIERS[tier]
	print("[PH] %s: %s %s" % [Net.local_name, display_name, "auto-taunted" if forced else "taunted (%s, %s)" % [
		str(t["name"]).to_lower(), PH.plural(kinds.size(), "sound")]])
	_play_taunt_sounds(game, kinds, float(t["db"]))
	if prop_anim != null:
		prop_anim.dance(tier)
	game.taunt_log.append([global_position, Time.get_ticks_msec()]) # practice-bot hunters "hear" it
	if game.taunt_log.size() > 32:
		game.taunt_log = game.taunt_log.slice(-16)
	var me: Node = game.local_player()
	if me and me.team == PH.Team.HUNTER and me.alive:
		Mischief.mark(game, global_position + Vector3.UP * (_form_height(current_form()) + 0.6), float(t["marker"]),
			tier == PH.TAUNT_TIERS.size() - 1)
	if forced and why == "whistle" and is_multiplayer_authority(): # (a forced one: FuseStrip says so)
		game.notice("A hunter blew a whistle and you had to answer!")


## Server: this prop talked where a hunter could hear it (VoiceChat): worth a small taunt.
func server_voice_taunt() -> void:
	last_taunt_ms = Time.get_ticks_msec()
	_last_taunt_tier = 0
	if _game().round_taunts(peer_id) >= PH.TAUNT_SCORED_MOST: # (it still puts the fuse out)
		print("[PH] %s talked near a hunter (no more points this round)" % display_name)
		_voice_taunt.rpc()
		return
	score += PH.SCORE_TAUNT
	taunts += 1
	_game().note_taunt(display_name)
	_game().note_round_taunt(peer_id)
	_game().jobs.taunted(self)
	print("[PH] %s talked near a hunter (+%d)" % [display_name, PH.SCORE_TAUNT])
	_voice_taunt.rpc()


@rpc("any_peer", "call_local", "reliable")
func _voice_taunt() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	var game := _game()
	if prop_anim != null:
		prop_anim.dance(0)
	game.taunt_log.append([global_position, Time.get_ticks_msec()])
	var me: Node = game.local_player()
	if me and me.team == PH.Team.HUNTER and me.alive and me.global_position.distance_to(global_position) < PH.VOICE_RANGE:
		Mischief.mark(game, global_position + Vector3.UP * (_form_height(current_form()) + 0.6), float(PH.TAUNT_TIERS[0]["marker"]))
	if is_multiplayer_authority():
		game.notice("A hunter heard you!  +%d" % PH.SCORE_TAUNT)


## Taunt sounds one after another from this prop (it may move between them: they follow it).
func _play_taunt_sounds(game: Node, kinds: Array, db: float) -> void:
	for i in kinds.size():
		if i > 0:
			await get_tree().create_timer(0.62).timeout
			if not is_instance_valid(self) or not is_inside_tree() or not alive or armed:
				return # armed half way through a big taunt: the rest of it is not heard
		Sfx.play_at(game, "taunt%d" % clampi(int(kinds[i]), 0, PH.TAUNT_ALL - 1),
			global_position + Vector3.UP * 0.5, db, 6.0 + db * 0.5, not is_multiplayer_authority())


## Server -> owner: move to a spawn point and reset per-round state.
@rpc("any_peer", "call_local", "reliable")
func reset_to(pos: Vector3, yaw: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if _kill_cam_left > 0.0 or _kill_cam_killer != null:
		end_kill_cam() # round over/lobby: drop any leftover kill cam and restore the killer's model
	if not multiplayer.is_server() and _teleport_started and not _teleport_hack_done:
		_teleport_hack_done = true
		print("[PH] %s: teleport hack stopped by the server" % Net.local_name)
	position = pos
	velocity = Vector3.ZERO
	_pace = Vector3.ZERO
	head.rotation = Vector3(0, yaw, 0)
	camera.rotation = Vector3.ZERO
	zoomed = false
	_steady_left = PH.SCOPE_STEADY_TIME
	_steadying = false
	_sway_scale = 1.0
	_dry_notified = false
	_ak_dry_notified = false
	_speed_burst_left = 0.0
	crouching = false
	prone = false
	freezing = false
	battery = 1.0
	flashlight_on = true
	flashlight_depleted = false
	stamina = PH.STAMINA_MAX
	_stamina_regen = 0.0
	_stamina_exhausted = false
	_stamina_notified = false
	my_vote = -1
	end_kill_cam()
	if hands:
		hands.fresh()
	_climb = Vector2.ZERO
	_unseen = 0
	aiming = false
	_ads_t = 0.0
	_bloom = 0.0
	_shot_index = 0
	_recoil_back = Vector2.ZERO
	rotation_locked = false
	_turn_to = NAN
	_burst_waits = 0.0
	_shaken = 0.0
	_let_go = false
	_step_pace = 0.0
	prop_id = -1
	if gunner != null:
		gunner.fresh()
	_publish()


## Owner/HUD: seconds of steady aim left in this scope session.
func steady_time_left() -> float:
	return _steady_left


## Where shots appear to come from (the gun), for tracers.
func muzzle_position() -> Vector3:
	if not is_multiplayer_authority() and body != null:
		return body.muzzle()
	if hands and hands.shown:
		return hands.muzzle()
	return camera.global_position - camera.global_transform.basis.y * 0.08 # from the scope's centre


func _game() -> Node:
	return get_parent().get_parent()


# ---------------------------------------------------------------- the shooter modes (1.30.0)

## One of the shooter modes is on (Gunner and Firefight have the say).
func gunning() -> bool:
	return _built and is_inside_tree() and _game().gunning()


func slot_of(gun: int) -> int:
	return 0 if gun >= 0 and gun == gun_a else (1 if gun >= 0 and gun == gun_b else -1)


func mag_of(gun: int) -> int:
	return [0, mag_a, mag_b][slot_of(gun) + 1]


func spare_of(gun: int) -> int:
	return [0, spare_a, spare_b][slot_of(gun) + 1]


func is_better(gun: int) -> bool:
	return better & (1 << maxi(gun, 0)) != 0


func mag_full(gun: int) -> int:
	return Arsenal.mag(gun, is_better(gun))


## Server: the rounds of one of the guns.
func set_rounds(gun: int, mag: int, spare: int) -> void:
	if slot_of(gun) == 0:
		mag_a = mag
		spare_a = spare
	elif slot_of(gun) == 1:
		mag_b = mag
		spare_b = spare


func reload_takes() -> float:
	return float(Arsenal.of(weapon)["reload"]) * (PH.PERK_QUICK_LOAD if Perks.has(perks, Perks.QUICK) else 1.0)


## The server has counted a shot of ours, or a shell went into the shotgun.
func _count_round(gun: int, was: int, now: int) -> void:
	if gun != weapon:
		return
	_unseen = maxi(_unseen - maxi(was - now, 0), 0)
	if reloading and Arsenal.by_shell(gun) and now > was and is_inside_tree():
		Sfx.play_at(self, "shell_in", global_position + Vector3.UP * 1.2, -3.0)


func _show_reload(on: bool) -> void:
	var ours := on and gunner != null and gunner.began()
	if hands and not ours:
		hands.reload(on, mag_of(weapon) <= 0, reload_takes())
	if _reload_snd and _reload_snd.is_valid():
		_reload_snd.kill()
	_reload_snd = null
	if Arsenal.by_shell(weapon):
		if not on and alive:
			Sfx.play_at(self, "pump", global_position + Vector3.UP * 1.2, -5.0)
		return
	if not on:
		return
	var empty := mag_of(weapon) <= 0
	var k := reload_takes() / PH.AK_RELOAD_TIME
	_reload_snd = create_tween()
	var gone := 0.0
	for step: Array in Arsenal.FOLEY[weapon]:
		if step.size() > 3 and not empty: # (only when the last round is gone)
			continue
		_reload_snd.tween_interval((float(step[0]) - gone) * k)
		gone = float(step[0])
		_reload_snd.tween_callback(func() -> void:
			Sfx.play_at(self, str(step[1]), global_position + Vector3.UP * 1.2, float(step[2])))


## Owner: the keys that do something else in the shooter modes. True = it was one of them.
func _fight_key(event: InputEvent) -> bool:
	var fight: Firefight = _game().fight
	if event.is_action_pressed("use"):
		fight.use_pressed(self)
		return true
	if event.is_action_pressed("scanner"):
		gunner.other()
		return true
	if event.is_action_pressed("clone"):
		gunner.bash()
		return true
	if event.is_action_pressed("taunt") or event.is_action_pressed("throw_voice"):
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		gunner.wheel(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return true
	return false


## HUD: the scope fills the picture (`fov` = the field of view it is drawn with).
func scoped_in(fov: float) -> bool:
	return zoomed and fov < (PH.SNIPER_ZOOM_FOV if armed else Settings.fov * 0.3) + 12.0


@rpc("any_peer", "call_local", "reliable")
func _server_bash() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_game().fight.bash(self)


## Server -> the owner: these guns are yours now; the first one is in your hands.
@rpc("any_peer", "call_local", "reliable")
func take_guns(a: int, b: int, hold: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	gun_a = a # (the synced values may be a moment behind)
	gun_b = b
	if gunner != null:
		gunner.armed_with(hold)


# ---------------------------------------------------------------- test bot (--bot)

## Playing as a disguised prop: false for hunters and for the Last Stand sniper, who is a person with a
## rifle from the moment it is armed (no freeze, locked facing, taunts, scraping or heavy-prop sprint).
func is_prop_now() -> bool:
	return team == PH.Team.PROP and not armed


## What this player was when found, for the feed and the recap.
func form_name() -> String:
	return "Last Stand sniper" if armed else PropLibrary.prop_name(maxi(current_form(), 0))


## Owner: becoming a person (or the old disguise again) where there is no room for one - under a table, between two
## shelves - used to leave the player stuck. Step to the nearest free spot, if there is one in reach.
func _settle_in_shape() -> void:
	if not _built or not is_inside_tree() or not is_multiplayer_authority() or not alive or Net.args.has("no-settle"):
		return
	var spot: Variant = _find_free_spot(current_form(), model.rotation.y)
	if spot != null and not position.is_equal_approx(spot as Vector3):
		print("[PH] %s: no room here for the new shape - moved %.1f m" % [Net.local_name, position.distance_to(spot as Vector3)])
		position = spot
		velocity = Vector3.ZERO


## The rifle has just been handed over: whatever the prop was doing stops at once. Before 12 Dec 2026 a
## frozen prop stayed frozen as the sniper, with nothing on the screen to say so.
func _leave_prop_ways() -> void:
	if is_inside_tree() and is_multiplayer_authority():
		if freezing:
			print("[PH] %s: freeze off (armed)" % Net.local_name)
		freezing = false
		rotation_locked = false
		_speed_burst_left = 0.0
		_close_taunt_wheel(false)


## Owner, props only: lock in place (no move/jump/turn/knockback) or let go again.
func _toggle_freeze() -> void:
	if not is_prop_now() or not alive:
		return
	freezing = not freezing
	print("[PH] %s: freeze %s" % [Net.local_name, "on" if freezing else "off"])
	Sfx.play_ui(self, "ui_click", -6.0)


## --bot-jump test hook: one jump, and how high it really got.
func _bot_jump_tick(before: float) -> void:
	if _bot_jump.y < 0.0:
		if velocity.y > 1.0: # just left the floor
			_bot_jump = Vector3(before, position.y, 0)
	elif not is_on_floor():
		_bot_jump.y = maxf(_bot_jump.y, position.y)
	else:
		_bot_jump.z = 1.0
		print("[PH] %s: jumped %.2f m high" % [Net.local_name, _bot_jump.y - _bot_jump.x])


## --bot-freeze-toggle test hook: in the hunt a prop bot toggles freeze on, tries to walk and
## jump for 3 s, logs how far it moved (must be ~0), then toggles it off.
func _bot_freeze_tick(delta: float, game: Node) -> void:
	if team != PH.Team.PROP or not alive or game.phase != PH.Phase.HUNTING:
		return
	if _bot_freeze_state == 0:
		_bot_freeze_state = 1
		_bot_freeze_left = 3.0
		_bot_freeze_pos = global_position
		_toggle_freeze()
	elif _bot_freeze_state == 1:
		_bot_move = Vector2(0, -1) # keeps "walking" - the freeze must hold it still
		_bot_freeze_left -= delta
		if _bot_freeze_left <= 0.0:
			_bot_freeze_state = 2
			var d := Vector2(global_position.x - _bot_freeze_pos.x, global_position.z - _bot_freeze_pos.z).length()
			print("[PH] %s: frozen 3 s, moved %.2f m" % [Net.local_name, d])
			_toggle_freeze()


## --bot-careful test hook: in the hunt a prop bot creeps for 3 s, freezes, turns three steps and says which way it
## stands. Then it stays frozen until it is hit, and runs. (--bot-careful=small / big: as the smallest / biggest thing near)
func _bot_careful_tick(delta: float, game: Node) -> void:
	if not is_prop_now() or not alive or game.phase != PH.Phase.HUNTING:
		return
	_bot_move = Vector2.ZERO
	if _bot_careful == 0.0 and not freezing and _bot_freeze_state == 0: # the first time
		_bot_careful = 4.5
		_bot_careful_at = global_position
		var like := str(Net.args["bot-careful"])
		if like in ["small", "big"]:
			var best: Node3D = null
			for d: Node3D in get_tree().get_nodes_in_group("decoy"):
				var bulk := PropLibrary.size(int(d.get_meta("prop_id", 0))).length()
				if d.global_position.distance_to(global_position) < 9.0 and _decoy_in_reach(int(d.get_meta("prop_id", 0))) and (best == null \
						or (bulk < PropLibrary.size(int(best.get_meta("prop_id", 0))).length()) == (like == "small")):
					best = d
			if best:
				become(int(best.get_meta("prop_id", 0)), best.global_rotation.y)
				print("[PH] %s: careful as %s" % [Net.local_name, PropLibrary.prop_name(current_form())])
		_bot_freeze_state = 1
	_bot_careful = maxf(_bot_careful - delta, 0.0)
	if _bot_careful > 1.5:
		_bot_move = Vector2(0, -1)
	elif _bot_freeze_state == 1:
		_bot_freeze_state = 2
		print("[PH] %s: crept %.1f m in 3 s" % [Net.local_name, global_position.distance_to(_bot_careful_at)])
		_toggle_freeze()
		for i in 3:
			turn_step(1)
	elif _bot_freeze_state == 2 and _bot_careful == 0.0:
		_bot_freeze_state = 3
		print("[PH] %s: stands at %d degrees, frozen %s" % [Net.local_name, roundi(rad_to_deg(model.rotation.y)), freezing])
	elif _bot_freeze_state == 3 and health < max_health:
		_bot_move = Vector2(0, -1)


func _bot_says(game: Node) -> void:
	if Net.args.has("login"): # test hook: /login <password> before any --bot-chat command
		game.send_chat("/login " + str(Net.args["login"]))
		Net.args.erase("login")
	if Net.args.has("over-chat") and game.voting(): # test hook: like --bot-chat, once a round (or a fight) is over
		game.send_chat(str(Net.args["over-chat"]).replace("_", " "))
		Net.args.erase("over-chat")


func _bot_think(delta: float, game: Node) -> void:
	if Net.args.has("login") or Net.args.has("over-chat"):
		_bot_says(game)
	if brain:
		brain.think(delta, game)
		return
	if Net.args.has("lag-test"):
		_lag_test_tick(delta, game)
		return
	if Net.args.has("bot-freeze-toggle"):
		_bot_freeze_tick(delta, game)
	if Net.args.has("bot-careful"):
		_bot_careful_tick(delta, game)
	if Net.args.has("disguise-hack") and alive and team == PH.Team.PROP and not armed \
			and game.phase == PH.Phase.HUNTING and _disguise_cd <= 0.0:
		Net.args.erase("disguise-hack") # test hook (smoke Q/C): skip become(), claim a form from afar
		var far := _far_form(game)
		print("[PH] %s: disguise hack -> %s" % [Net.local_name, PropLibrary.prop_name(far)])
		prop_id = far
	if Net.args.has("armed-walk-test") and alive and armed \
			and not (Net.args.has("bot-zoom") and game.duel.holding()): # test hook (smoke LS, DU): can the new sniper walk away?
		if _armed_walk_t <= 0.0:
			_armed_walk_from = global_position
			var room := -1.0 # the way with the most room: the bot faces the hunter, whatever stands in between
			for k in 16:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
				var hit := KinematicCollision3D.new()
				var far := hit.get_travel().length() if test_move(global_transform, way * 4.0, hit) else 4.0
				if far > room:
					room = far
					_armed_walk_dir = way
		_armed_walk_t += delta
		if _armed_walk_t > 0.8: # (the scope is up by then)
			_armed_walk_top = maxf(_armed_walk_top, Vector2(velocity.x, velocity.z).length())
		var ahead := Basis(Vector3.UP, -head.rotation.y) * _armed_walk_dir
		_bot_move = Vector2(ahead.x, ahead.z)
		if _armed_walk_t > 3.0:
			Net.args.erase("armed-walk-test")
			print("[PH] %s: armed walk test: %.1f m in 3 s, freeze %s, %.1f m/s at most%s" % [Net.local_name,
				Vector2(global_position.x - _armed_walk_from.x, global_position.z - _armed_walk_from.z).length(), "on" if freezing else "off",
				_armed_walk_top, " through the scope" if zoomed else ""])
	if Net.args.has("armed-hack") and alive and armed and game.phase == PH.Phase.HUNTING:
		Net.args.erase("armed-hack") # test hook (smoke S): the armed sniper tries a disguise and a clone
		print("[PH] %s: armed hack: disguise + clone" % Net.local_name)
		prop_id = _far_form(game) if current_form() != 1 else 2
		_server_clone.rpc_id(1)
		_fire_cd = 2.0 # hold fire so a quick snipe can't end the round before the sync arrives
	if Net.args.has("fire-hack") and alive and team == PH.Team.HUNTER and weapon == 0 \
			and game.phase == PH.Phase.HUNTING and ak_ammo == PH.AK_MAG:
		Net.args.erase("fire-hack") # test hook (smoke Q): 20 AK shots in one frame
		print("[PH] %s: fire hack: 20 shots at once" % Net.local_name)
		for i in 20:
			_server_shoot.rpc_id(1, camera.global_position, -camera.global_transform.basis.z, 0)
	if Net.args.has("early-hack") and alive and team == PH.Team.HUNTER and game.duel.holding(): # test hook (smoke DU)
		Net.args.erase("early-hack")
		print("[PH] %s: early hack: shots and a grenade in the head start" % Net.local_name)
		for w in 2:
			_server_shoot.rpc_id(1, camera.global_position, -camera.global_transform.basis.z, w)
		_server_grenade.rpc_id(1)
	if Net.args.has("reload-swap") and alive and team == PH.Team.HUNTER and reloading \
			and game.phase == PH.Phase.HUNTING:
		Net.args.erase("reload-swap") # test hook (smoke C): shotgun shot in the middle of an AK reload
		print("[PH] %s: reload swap: shotgun shot while reloading" % Net.local_name)
		_server_shoot.rpc_id(1, camera.global_position, -camera.global_transform.basis.z, 1)
	if Net.args.has("unstuck-wall-test") and alive and team == PH.Team.PROP and game.phase == PH.Phase.HIDING:
		Net.args.erase("unstuck-wall-test")
		_unstuck_wall_test()
	if Net.args.has("bot-taunt") and alive and team == PH.Team.PROP and game.phase == PH.Phase.HUNTING \
			and _taunt_cd <= 0.0: # test hook: taunt these sizes in turn (1 small .. 3 big), then once too early
		var order := str(Net.args["bot-taunt"]).split(",", false)
		if order.is_empty():
			Net.args.erase("bot-taunt")
		else:
			var tier := clampi(int(order[0]) - 1, 0, PH.TAUNT_TIERS.size() - 1)
			order.remove_at(0)
			Net.args["bot-taunt"] = ",".join(order)
			print("[PH] %s: test taunt %s" % [Net.local_name, PH.TAUNT_TIERS[tier]["name"]])
			_try_taunt(tier)
			if order.is_empty():
				_request_taunt.rpc_id(1, 2) # straight away: the server must refuse it (cooldown)
	if Net.args.has("bot-answer") and alive and game.clock.fuse_left() > 0.0 and game.clock.fuse_left() < 6.0 \
			and _taunt_cd <= 0.0: # test hook (smoke FU): taunt when the own fuse burns
		_try_taunt(0)
	if Net.args.has("bot-chat"): # test hook: say something once (underscores become spaces, | splits lines)
		for line in str(Net.args["bot-chat"]).split("|", false):
			game.send_chat(line.replace("_", " "))
		Net.args.erase("bot-chat")
	if Net.args.has("dead-chat") and not alive and team != PH.Team.NONE and game.phase != PH.Phase.LOBBY:
		game.send_chat(str(Net.args["dead-chat"]).replace("_", " ")) # test hook: dead chat
		Net.args.erase("dead-chat")
	if Net.args.has("bot-vote") and game.phase == PH.Phase.ROUND_OVER:
		var v := int(Net.args["bot-vote"]) - 1 # 1-based map number
		Net.args.erase("bot-vote")
		_vote_map(v)
	if Net.args.has("bot-scan") and alive and team == PH.Team.HUNTER \
			and scanner_uses > 0 and game.phase == PH.Phase.HUNTING: # test hook: scan once
		Net.args.erase("bot-scan")
		_use_scanner()
	if Net.args.has("bot-scan-near") and alive and team == PH.Team.HUNTER \
			and scanner_uses > 0 and game.phase == PH.Phase.HUNTING: # test hook: walk in range, then scan
		var near: Node3D = game.nearest_living(global_position, PH.Team.PROP)
		if near:
			var to := near.global_position - global_position
			if to.length() <= PH.SCANNER_RANGE - 4.0: # a margin: remote smoothing makes the server copy lag
				Net.args.erase("bot-scan-near")
				_use_scanner()
			else:
				var local := Basis(Vector3.UP, -head.rotation.y) * to
				_bot_move = Vector2(local.x, local.z).normalized()
				_bot_timer = 1.0
	_bot_scan_timer -= delta
	if team == PH.Team.HUNTER and alive and scanner_uses > 0 and game.phase == PH.Phase.HUNTING \
			and _bot_scan_timer <= 0.0 and not Net.args.has("bot-scan-near"):
		_bot_scan_timer = randf_range(4.0, 9.0)
		if randf() < 0.35:
			_use_scanner()
	if Net.args.has("bot-shotgun") and alive and team == PH.Team.HUNTER \
			and game.phase == PH.Phase.HUNTING: # test hook: use the shotgun for this round
		Net.args.erase("bot-shotgun")
		_select_weapon(1)
	if Net.args.has("bot-reload") and alive and team == PH.Team.HUNTER and weapon == 0 \
			and game.phase == PH.Phase.HUNTING and ak_ammo > 0 and ak_ammo < PH.AK_MAG and not reloading:
		Net.args.erase("bot-reload") # test hook: reload after the first shot (not before the mag syncs)
		_request_reload()
	if team == PH.Team.HUNTER and alive and weapon == 0 and not reloading and ak_ammo <= 0 \
			and (game.phase == PH.Phase.HUNTING or game.phase == PH.Phase.HIDING) and not Net.args.has("trigger-reload"):
		_request_reload() # bots keep themselves loaded (--trigger-reload: leave it to the empty-trigger reload)
	if Net.args.has("reload-cancel") and alive and team == PH.Team.HUNTER and weapon == 0 and reloading \
			and game.phase == PH.Phase.HUNTING: # test hook: switch weapon mid reload, then back after 1 s
		Net.args.erase("reload-cancel")
		print("[PH] %s: reload cancel test: switching to the shotgun with %d rounds in the AK" % [Net.local_name, ak_ammo])
		_select_weapon(1)
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if is_instance_valid(self) and alive:
				print("[PH] %s: back to the AK with %d rounds" % [Net.local_name, ak_ammo])
				_select_weapon(0))
	if Net.args.has("bot-clone") and alive and team == PH.Team.PROP and clones_left > 0 \
			and prop_id >= 0 and (game.phase == PH.Phase.HIDING or game.phase == PH.Phase.HUNTING):
		_use_clone() # test hook: retries once a second until the synced use is available
	if Net.args.has("bot-grenade") and alive and team == PH.Team.HUNTER \
			and grenades_left > 0 and game.phase == PH.Phase.HUNTING: # test hook: throw once
		Net.args.erase("bot-grenade")
		_use_grenade()
	_bot_grenade_timer -= delta
	if team == PH.Team.HUNTER and alive and grenades_left > 0 and game.phase == PH.Phase.HUNTING \
			and _bot_grenade_timer <= 0.0:
		_bot_grenade_timer = randf_range(8.0, 15.0)
		if randf() < 0.25:
			_use_grenade()
	_bot_timer -= delta
	if _bot_timer <= 0.0:
		_bot_timer = randf_range(0.8, 2.0)
		_bot_move = Vector2(randf_range(-0.5, 0.5), -1.0).normalized() if randf() < 0.8 else Vector2.ZERO
		head.rotation.y += randf_range(-1.5, 1.5)
		if is_prop_now() and randf() < 0.3 and not Net.args.has("no-taunt"):
			_try_taunt()
		if team == PH.Team.PROP and clones_left > 0 and prop_id >= 0 and randf() < 0.15:
			_use_clone()
		if randf() < 0.1:
			_try_unstuck()
	if not alive:
		_bot_freecam_tick(delta)
		return
	if armed and game.phase == PH.Phase.HUNTING:
		var hunter: Node3D = game.nearest_living(global_position, PH.Team.HUNTER)
		if hunter:
			var d := hunter.global_position + Vector3.UP * 1.0 - camera.global_position
			head.rotation.y = atan2(-d.x, -d.z)
			head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	elif team == PH.Team.PROP and prop_id < 0 and game.phase != PH.Phase.LOBBY:
		var decoy: Node3D = game.nearest_decoy(global_position)
		var in_reach := decoy != null and decoy.global_position.distance_to(global_position) <= PH.DISGUISE_RANGE
		if not in_reach or not become(int(decoy.get_meta("prop_id")), decoy.global_rotation.y):
			if _disguise_cd <= 0.0:
				prop_id = 0 # the spawn crate (always allowed); stops retrying every frame
	elif team == PH.Team.HUNTER and game.phase == PH.Phase.HUNTING:
		var target: Node3D = game.nearest_living(global_position, PH.Team.PROP)
		if target:
			var d := target.global_position + Vector3.UP * 0.4 - camera.global_position
			head.rotation.y = atan2(-d.x, -d.z)
			head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
			if Net.args.has("bot-seek"): # test hook (smoke L): walk the navmesh to the prop, fire once in view
				if _seek_nav == null:
					_seek_nav = BotBrain.new(self)
				_seek_nav._ensure_nav(game)
				_seek_sees = _seek_nav._can_see(target.global_position + Vector3.UP * 0.4, target)
				if _seek_sees and d.length() < 12.0:
					_bot_move = Vector2.ZERO
				else:
					_seek_nav._set_goal(target.global_position)
					_seek_nav._follow(delta, game, true)
		else:
			_seek_sees = false
	if sprayed_ack: # test hook: the server confirmed the fake-prop hit
		sprayed_ack = false
		Net.args.erase("bot-spray")
	if Net.args.has("bot-spray") and alive and team == PH.Team.HUNTER and game.phase == PH.Phase.HUNTING:
		var decoy: Node3D = game.nearest_decoy(global_position)
		if decoy:
			var d := decoy.global_position + Vector3.UP * 0.6 - camera.global_position
			head.rotation.y = atan2(-d.x, -d.z)
			head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


var _lag_placed := false
var _lag_flip := 0.0
var _lag_sign := 1.0
var _lag_shots := 0
var _lag_next := 0.0
var _lag_queue: Array = [] # [send at msec, origin, dir]


## Test hook (smoke Z, lag compensation). `--lag-test=prop`: take the spawn crate, stand at --place
## and walk left and right. `--lag-test=hunter`: stand at --place, aim exactly at the nearest prop as
## this client shows it, and fire --lag-shots AK shots, each held back --shot-delay ms before it is
## sent (the shot's trip to a far server), so the target has moved on by the time the server sees it.
func _lag_test_tick(delta: float, game: Node) -> void:
	var role := str(Net.args["lag-test"])
	var now := Time.get_ticks_msec()
	while not _lag_queue.is_empty() and int(_lag_queue[0][0]) <= now:
		var shot: Array = _lag_queue.pop_front()
		_server_shoot.rpc_id(1, shot[1], shot[2], 0)
	_bot_move = Vector2.ZERO
	if not alive:
		return
	if role == "prop" and team == PH.Team.PROP and prop_id < 0 and game.phase != PH.Phase.LOBBY:
		prop_id = 0 # the spawn crate: always allowed, the same shape every run
	if game.phase != PH.Phase.HUNTING:
		return
	if not _lag_placed and Net.args.has("place"):
		_lag_placed = true
		var v := str(Net.args["place"]).split(",")
		global_position = Vector3(float(v[0]), global_position.y, float(v[1]))
		head.rotation.y = deg_to_rad(float(v[2]) if v.size() > 2 else 0.0)
		velocity = Vector3.ZERO
		_lag_next = 1.5 # let the move reach the server and the other client first
		print("[PH] lag test: %s at %s" % [role, str(global_position.snapped(Vector3(0.01, 0.01, 0.01)))])
		return
	if role == "prop" and team == PH.Team.PROP:
		_lag_flip -= delta
		if _lag_flip <= 0.0:
			_lag_flip = 0.9
			_lag_sign = -_lag_sign
		_bot_move = Vector2(_lag_sign, 0.0)
	elif role == "hunter" and team == PH.Team.HUNTER:
		var target: Node3D = game.nearest_living(global_position, PH.Team.PROP)
		if target == null:
			return
		var h: float = PropLibrary.size(target.current_form()).y if target.current_form() >= 0 else 1.0
		var aim: Vector3 = target.global_position + Vector3.UP * h * 0.5
		var d := aim - camera.global_position
		head.rotation.y = atan2(-d.x, -d.z)
		head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		_lag_next -= delta
		if _lag_next <= 0.0 and _lag_shots < int(Net.args.get("lag-shots", 16)) and ak_ammo > 0 and weapon == 0:
			_lag_next = 0.3
			_lag_shots += 1
			var origin := camera.global_position
			if _lag_shots == 1:
				var clear := get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(origin, aim, PH.LAYER_WORLD, [get_rid()])).is_empty()
				print("[PH] lag test: first shot at %s, %.1f m away, line of sight %s" % [target.display_name,
					d.length(), "clear" if clear else "BLOCKED"])
			_lag_queue.append([now + int(Net.args.get("shot-delay", 0)), origin, (aim - origin).normalized()])


## --bot-freecam test hook: a dead prop toggles the free camera and climbs at the fast speed.
func _bot_freecam_tick(delta: float) -> void:
	if not Net.args.has("bot-freecam") or _kill_cam_left > 0.0 or watch == null:
		return
	if team == PH.Team.HUNTER or restricted_view(): # an out hunter (or who hunts in a moment) tries it once: refused, only hunters to watch
		if restricted_view():
			Net.args.erase("bot-freecam")
			_toggle_free_cam()
		return
	match _bot_freecam_state:
		0:
			_bot_freecam_state = 1
			_bot_freecam_left = PH.FREE_CAM_BOT_FLIGHT
			_bot_freecam_time = 0.0
			_bot_freecam_start = global_position
			head.rotation.x = 0.0
			_bot_move = Vector2.ZERO
			_toggle_free_cam()
			if not free_cam: # (it looked through the sniper's eyes: behind comes before free)
				_toggle_free_cam()
		1:
			_bot_freecam_left = maxf(_bot_freecam_left - delta, 0.0)
			_bot_freecam_time += delta
			_bot_move = Vector2.ZERO
			if _bot_freecam_left <= 0.0:
				_bot_freecam_state = 2
				var dist := global_position.distance_to(_bot_freecam_start)
				print("[PH] %s: free cam flew %.1f m at %.0f m/s (fast)" % [
					Net.local_name, dist, dist / maxf(_bot_freecam_time, 0.001)])
				Net.args.erase("bot-freecam")
