class_name MapSounds
extends Node
## What a map sounds like (1.25.0), next to the plain room tone of game.gd:
## - a voice on the loudspeaker (warehouse tannoy, office front desk, the house's smart speaker, ...) with a line every
##   EVERY seconds of a hunt and one while the props hide. The server picks the line, so everybody hears the same joke.
##   Never near the hunt start or the 60 s and 30 s calls, and silent in a Last Stand.
## - things on the walls that ring, flap or fall apart when a shot hits them (`shot`).
## - quiet hums that belong to a room.
##
## A hum never comes from something a prop can turn into (a fridge that hums next to one that does not would point at
## the player), and all of this is made on the computer of whoever hears it: nothing here tells where anybody is.
##
## FlavorThings and MapFlavor fill `toys` and `hums` while the map is built (never on a headless peer).

const FIRST := 45.0 # s left in the hunt: the last line, between the 60 s and the 30 s call
const EVERY := 80.0 # s between two lines
const QUIET_START := 14.0 # s: none this soon after the hunters are let in
const HIDE_MIN := 24.0 # s: a shorter hiding time has no room for a line
const VOICE_DB := -1.0
const SPEAKER_REACH := 26.0 # m: a wall speaker this near says it, otherwise it comes from all around
const HUM_REACH := 8.0
const WALL_DB := 8.0 # a hum loses this much for each wall in between
const REACH := {"alarm": 0.15, "bell": 0.17, "fish": 0.36, "cuckoo": 0.3, "gong": 0.36, "chime": 0.2, "phone": 0.18, "horn": 0.2} # m
const AGAIN := 450 # ms before the same thing rings again
const OFF := 0 # Settings.map_voice
const VOICE := 1
const WORDS := 2 # the voice, and the words on the screen

## map -> [who is speaking, the lines in the order of assets/sfx/pa_<map>_1 .. _7]
const LINES := {
	0: ["Tannoy", ["Morning, all. A reminder: the crates do not move. If a crate moves... it's not one of ours.",
		"Would whoever parked the forklift in the toilets please come and get it. Dave.",
		"Stocktake update. We are down one chair, and up two barrels. Nobody panic.",
		"Message from Marge. No fancy dress, no box costumes. She can see you.",
		"The box in aisle two has sneezed again. Can somebody say bless you.",
		"Tonight on the big pallet: The Pallets, live. Thirteen minutes of silence. Do not miss it.",
		"Health and safety says, do not stand still for too long. You will be shipped."]],
	1: ["Front desk", ["Good afternoon. Everything is normal. Please return to your desks, if you can find them.",
		"The three o'clock meeting has been moved. So has the table. We are looking into both.",
		"A friendly reminder. Before you sit down, please ask the chair first.",
		"Congratulations to Office Chair, third floor. Employee of the month, forty-one months running.",
		"The lift music has been cancelled. We do not have a lift. Thank you for your patience.",
		"If you see something, say something. If it is a plant, say hello.",
		"The printer is not angry with you. It is just disappointed."]],
	2: ["Smart speaker", ["Welcome home. There are eleven chairs in this house. This morning, there were ten.",
		"Reminder for Rowan. The shed is not a hotel. Olive asked me to say that.",
		"I have found your keys. They are under the lamp that is not ours.",
		"Someone in this house is standing very still. I am not supposed to say who.",
		"The kettle has boiled. The toaster is jealous. I have separated them.",
		"Granny Hazel's stew is ready. I have called the fire brigade, just in case.",
		"Now playing: furniture sounds, for sleeping... That was it."]],
	3: ["Store announcement", ["Hello, shoppers! Today only: buy one chair, get one looking at you!",
		"Clean-up in aisle three! Something has been standing there since Tuesday!",
		"Would the owner of a very nervous trolley please come to the checkout!",
		"Captain Can says: if it has eyes, do not put it in your basket!",
		"Fresh melons! So fresh, one of them just left!",
		"The beans are back! The beans are gone again. Thank you, everybody.",
		"Shelf Life. Food that stays put! That is our promise. Mostly, it is a promise."]],
	4: ["Park keeper", ["This is the park keeper. Please do not feed the ducks. They have accounts at the kiosk.",
		"To the person on my bench. You are the bench. Well done. Carry on.",
		"Would Gerald please come down from the climbing frame. Gerald is fifty-four.",
		"The statues are not real people. Please stop asking them for directions.",
		"The park closes at dusk. The ducks close it.",
		"There is a kite in the tree. We can see it. We just cannot have it.",
		"Hide and seek fête, today. So far, nobody has turned up. Excellent work."]],
	5: ["Head teacher", ["Good morning, Hidewell. Would the child dressed as a cactus please return to class. And the cactus.",
		"Running in the corridor is forbidden. Standing in it, very still, is encouraged.",
		"Lunch today is fish. Or a very convincing picture of fish.",
		"Whoever ate the globe, please see me. Bring the rest of the world with you.",
		"Assembly is cancelled. We could not find anybody. Well done, everybody.",
		"The school play is The Three Little Chairs. Bring something to sit on. It must agree.",
		"House points. Ten to Lamp, for being bright. None to Barrel. You know why."]],
}

static var toys: Array = [] # [what, place]: rings when a shot hits it
static var hums: Array = [] # [sound, place, volume in dB]
static var _stamp := 0 # goes up with every map that is built
static var _rung := {} # toy -> when it may ring again (ms)

var game: Node
var _left := 0.0
var _full := 0.0 # this phase's length
var _phase := -1
var _order: Array = [] # server: the lines still to come, shuffled
var _order_map := -1
var _said := -1
var _voice: Node = null # the line that is playing
var _mine := -1 # the map build these hums belong to
var _players: Array = [] # [player, volume it should have]
var _check := 0.0


## A new map is about to be built.
static func begin() -> void:
	toys.clear()
	hums.clear()
	_rung.clear()
	_stamp += 1


## (1.32.0, ghosts) The toy within `reach` of `at`, or -1.
static func toy_near(at: Vector3, reach: float) -> int:
	var best := -1
	for i in toys.size():
		var d := at.distance_to(toys[i][1] as Vector3)
		if d < reach:
			reach = d
			best = i
	return best


static func toy_name(i: int) -> String:
	return str(toys[i][0]).replace("_", " ") if i >= 0 and i < toys.size() else ""


## A ghost rings it: just as if it was shot.
static func ring(parent: Node, i: int) -> void:
	if i < 0 or i >= toys.size():
		return
	var now := Time.get_ticks_msec()
	if now < int(_rung.get(i, 0)):
		return
	_rung[i] = now + AGAIN
	print("[PH] toy: %s rung by a ghost" % toys[i][0])
	Sfx.play_at(parent, "toy_" + str(toys[i][0]), toys[i][1], -2.0, 7.0, true)


## A shot went from `from` to `to` (every player's computer draws it): does it pass through something that rings?
static func shot(parent: Node, from: Vector3, to: Vector3) -> void:
	for i in toys.size():
		var at: Vector3 = toys[i][1]
		var what := str(toys[i][0])
		if at.distance_to(Geometry3D.get_closest_point_to_segment(at, from, to)) > float(REACH.get(what, 0.2)):
			continue
		var now := Time.get_ticks_msec()
		if now >= int(_rung.get(i, 0)):
			_rung[i] = now + AGAIN
			print("[PH] toy: %s hit" % what)
			Sfx.play_at(parent, "toy_" + what, at, -2.0, 7.0, true)
		return


func _process(delta: float) -> void:
	if game == null:
		return
	if game.phase != _phase:
		_phase = game.phase
		_full = game.time_left
		_left = game.time_left
	if multiplayer.is_server():
		_choose()
	_left = game.time_left
	if _voice != null and (_phase == PH.Phase.ROUND_OVER or _phase == PH.Phase.MATCH_OVER or game.last_stand_id != 0):
		hush()
	if DisplayServer.get_name() != "headless":
		_update_hums(delta)


# ---------------------------------------------------------------- the voice

## Server: is a line due? The clock just passed one of the moments.
func _choose() -> void:
	var t: float = game.time_left
	if t >= _left or game.last_stand_id != 0 or not LINES.has(game.map_id) or game.gunning(): # (1.32.0: the jokes are Prop Hunt's)
		return
	var due := false
	if _phase == PH.Phase.HIDING:
		due = _full >= HIDE_MIN and _left > _full * 0.5 and t <= _full * 0.5
	elif _phase == PH.Phase.HUNTING:
		due = t > FIRST - 1.0 and floorf((_left - FIRST) / EVERY) != floorf((t - FIRST) / EVERY) and _full - t > QUIET_START
	if due:
		game._map_voice.rpc(_next())


func _next() -> int:
	if _order.is_empty() or _order_map != game.map_id:
		if _order_map != game.map_id:
			_said = -1
		_order_map = game.map_id
		_order = range((LINES[game.map_id][1] as Array).size())
		_order.shuffle()
		if _order[-1] == _said: # not the same line twice in a row
			_order.push_front(_order.pop_back())
	_said = _order.pop_back()
	return _said


## Everybody: say it.
func speak(line: int) -> void:
	var map: int = game.map_id
	if not LINES.has(map) or line < 0 or line >= (LINES[map][1] as Array).size():
		return
	var settings := get_node_or_null("/root/Settings")
	var mode: int = int(settings.get("map_voice")) if settings else WORDS
	print("[PH] map voice: pa_%d line %d%s" % [map, line + 1, " (off in settings)" if mode == OFF else ""])
	if mode == OFF or DisplayServer.get_name() == "headless":
		return
	hush(0.1)
	var sound := Sfx.variant("pa_%d" % map, line)
	if sound == null:
		return
	var cam := get_viewport().get_camera_3d()
	var near := Vector3.INF
	if cam:
		for t: Array in toys:
			if t[0] == "horn" and (near == Vector3.INF or cam.global_position.distance_to(t[1]) < cam.global_position.distance_to(near)):
				near = t[1]
	if cam and near != Vector3.INF and cam.global_position.distance_to(near) < SPEAKER_REACH:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 14.0 # heard well across a hall, and you can tell where it hangs
		p.max_db = 0.0
		p.panning_strength = 0.6
		_voice = p
	else:
		_voice = AudioStreamPlayer.new()
	_voice.stream = sound
	_voice.volume_db = VOICE_DB
	_voice.bus = Sfx.bus("Voice")
	add_child(_voice)
	if _voice is AudioStreamPlayer3D:
		(_voice as AudioStreamPlayer3D).global_position = near
	_voice.finished.connect(_voice_done.bind(_voice))
	_voice.play()
	if mode == WORDS and game.hud:
		game.hud.caption(str(LINES[map][0]), str(LINES[map][1][line]), sound.get_length() + 0.6)


func _voice_done(p: Node) -> void:
	if p == _voice:
		_voice = null
	p.queue_free()


## Stop the voice and take its words away.
func hush(over := 0.4) -> void:
	if _voice == null:
		return
	var p := _voice
	_voice = null
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, over)
	tw.tween_callback(p.queue_free)
	if game.hud:
		game.hud.caption("", "", 0.0)


# ---------------------------------------------------------------- hums

func _update_hums(delta: float) -> void:
	if _mine != _stamp: # another map: its own hums
		_mine = _stamp
		for h: Array in _players:
			(h[0] as Node).queue_free()
		_players = []
		for h: Array in hums:
			var p := AudioStreamPlayer3D.new()
			p.stream = Sfx.stream(str(h[0]))
			p.unit_size = 2.5
			p.max_db = float(h[2])
			p.max_distance = HUM_REACH
			p.volume_db = -60.0
			p.bus = Sfx.bus("Effects")
			add_child(p)
			p.global_position = h[1]
			_players.append([p, -60.0, float(h[2])])
	_check -= delta
	var look := _check <= 0.0
	if look:
		_check = 0.3
	var cam := get_viewport().get_camera_3d()
	for h: Array in _players:
		var p: AudioStreamPlayer3D = h[0]
		if p.stream == null: # the game is closing and has let go of its sounds (Sfx.quit_clean)
			continue
		if look:
			var near := cam != null and cam.global_position.distance_to(p.global_position) < HUM_REACH
			if near:
				var walls := Sfx.walls_between(self, p.global_position)
				h[1] = float(h[2]) - WALL_DB * walls
				p.bus = Sfx.muffled_bus(walls) if walls > 0 else Sfx.bus("Effects")
				if not p.playing:
					p.volume_db = -60.0
					p.play(randf() * p.stream.get_length() * 0.9)
			elif p.playing:
				p.stop()
		if p.playing:
			p.volume_db = move_toward(p.volume_db, h[1], delta * (40.0 if p.volume_db > -40.0 else 400.0))
