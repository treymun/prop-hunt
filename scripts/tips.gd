extends Control
## First-time tips (1.17.0): the first time a player is a prop, a hunter, the Last Stand sniper or up against
## one, a few short prompts appear one after another on a sticker above the controls line. Each goes away by
## itself after a few seconds, or as soon as the player does what it says. Once a team's tips have
## all been shown they are saved as done (Settings.tips_done) and never come back, unless the player
## turns "First-time tips" off and on again in Settings > HUD.
## Test runs (`--name`) never save; `--tips` shows them even if already done; bots skip them.

const GAP := 1.2 # s between two tips
const FADE := 0.35

var game: Node
var lift := 0.0 # px: other lines of the Hud stand where it would be
var _card: PanelContainer
var _text: Label
var _queue: Array = [] # tips still to show this session for the current team
var _team_shown := {} # team key -> true once its tips started this session
var _current: Dictionary = {}
var _left := 0.0
var _gap := 0.0
var _start: Dictionary = {} # player state when the current tip appeared (done checks compare to it)
var _index := 0
var _total := 0
var _team_key := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiTheme.card("sticker", true, 18, 9))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 21)
	_text.add_theme_color_override("font_color", UiTheme.INK)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_text)
	_card.modulate.a = 0.0
	_card.visible = false


func _enabled() -> bool:
	if Net.args.has("tips"):
		return true
	if Net.args.has("bot") or Net.args.has("practice-bot") or Net.dedicated:
		return false
	return Settings.tips_enabled


## The tips for a role ("prop", "hunter", "sniper", "duel" = a hunter against the sniper). Each: text, when it may
## show (phase), and how it is done early.
func _tips_for(role: String) -> Array:
	var k := Net.key_text
	if role == "bomb" or role == "room":
		var more: Array = _tips_for("fight")
		more.insert(1, {"text": ("Attackers: carry the bomb to A or B and hold %s to plant it. Defenders: hold %s on it to cut the wires" % [k.call("use"), k.call("use")])
			if role == "bomb" else "Stand in the marked room to score. Now and then another room is marked: follow the sign",
			"phases": [PH.Phase.HUNTING], "time": 8.0, "done": ""})
		return more
	if role == "fight":
		return [
			{"text": ("%s opens the buy menu at the start of a round. Kills and rounds pay" % k.call("buy")) if BuyMenu.on(game) else
				(("Number keys pick your class, also while you wait to come back. %s: the sidearm" if Loadouts.on(game) else
				"Number keys pick your gun, also while you wait to come back. %s: the pistol on your hip") % k.call("scanner")),
				"phases": [PH.Phase.HIDING, PH.Phase.HUNTING], "time": 7.0, "done": ""},
			{"text": ("Sprint, then %s: you slide. %s hits with the gun butt" % [k.call("crouch"), k.call("clone")]) if game.fight.mode == PH.Mode.BOMB else
				"Sprint, then %s: a dive. %s lies down, %s at a ledge climbs it" % [k.call("crouch"), k.call("freeze"), k.call("jump")],
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": ""},
			{"text": "Hold %s to aim - the head counts most. Out of trouble your health comes back" % k.call("spectate_prev"),
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": ""},
		]
	if role == "zombies":
		return [
			{"text": "Every hit earns points. Spend them on guns, doors and drinks with %s" % k.call("use"),
				"phases": [PH.Phase.HUNTING], "time": 8.0, "done": ""},
			{"text": "Keep moving and never let them corner you. %s hits with the gun butt" % k.call("clone"),
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": ""},
			{"text": "A friend is down? Stand next to them and hold %s" % k.call("use"),
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": ""},
		]
	if role == "sniper":
		var out := [
			{"text": "From the hip the rifle mostly misses - hold %s for the scope" % k.call("spectate_prev"),
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": "scoped"},
			{"text": "Every shot shows them where you are - shoot, then move",
				"phases": [PH.Phase.HUNTING], "time": 6.0, "done": ""},
		]
		if not game.infection and not game.found_join: # (nobody calls the room there)
			out.append({"text": "Wait %d s without a shot and the radio gives your room away" % roundi(PH.CALL_QUIET),
				"phases": [PH.Phase.HUNTING], "time": 6.0, "done": ""})
		return out
	if role == "duel":
		var vest: bool = game.local_player().max_health > PH.SNIPER_DAMAGE
		return [
			{"text": "Your vest takes one hit from the sniper, the next one gets you - stay behind cover" if vest
				else "One hit from the sniper and you're out - stay behind cover, never stand still",
				"phases": [PH.Phase.HUNTING], "time": 6.0, "done": ""},
			{"text": "A glint: the sniper is aiming at you. A heartbeat: the scope is up",
				"phases": [PH.Phase.HUNTING], "time": 6.0, "done": ""},
		]
	if role == "prop":
		return [
			{"text": "Dots mark what you can become. Look at one and press %s - the mouse wheel goes through the others" % k.call("use"),
				"phases": [PH.Phase.HIDING, PH.Phase.HUNTING], "time": 9.0, "done": "disguised"},
			{"text": "%s freezes you in place - hunters look for things that move" % k.call("freeze"),
				"phases": [PH.Phase.HIDING, PH.Phase.HUNTING], "time": 7.0, "done": "froze"},
			{"text": "Hold %s for a closer look - the mouse wheel turns you in small steps" % k.call("spectate_prev"),
				"phases": [PH.Phase.HIDING, PH.Phase.HUNTING], "time": 7.0, "done": "careful"},
			{"text": "Hold %s for the taunt wheel - bigger taunts score more, with a hunter close by" % k.call("taunt"),
				"phases": [PH.Phase.HUNTING], "time": 8.0, "done": "taunted"},
			{"text": "Look at a spot and press %s: a taunt comes from there, not from you" % k.call("throw_voice"),
				"phases": [PH.Phase.HUNTING], "time": 8.0, "done": "threw"},
		]
	if role == "hunter":
		return [
			{"text": "Fake props cost %d HP a shot - real props heal you" % PH.DECOY_PENALTY,
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": ""},
			{"text": "%s scans for props near you (%d per round)" % [k.call("scanner"), PH.SCANNER_USES],
				"phases": [PH.Phase.HUNTING], "time": 7.0, "done": "scanned"},
			{"text": "%s throws your grenade - it costs %d HP if it only hits fakes" % [k.call("grenade"),
				PH.GRENADE_DECOY_PENALTY], "phases": [PH.Phase.HUNTING], "time": 7.0, "done": "grenade"},
		]
	return []


func _process(delta: float) -> void:
	var me: Node = game.local_player() if game else null
	_ghost_tip(me)
	if me == null or not _enabled() or (not me.alive and not _current.is_empty()): # (a film of how you were found stands there now)
		_hide_now()
		return
	var phase: int = game.phase
	var key := "prop" if me.team == PH.Team.PROP else ("hunter" if me.team == PH.Team.HUNTER else "")
	if key == "hunter" and game.gunning(): # (1.32.0) each game has its own: TDM's tips no longer hide the buy menu's in Bomb
		var fm: int = game.fight.mode
		key = "zombies" if fm == PH.Mode.ZOMBIES else "bomb" if fm == PH.Mode.BOMB else "room" if fm == PH.Mode.ROOM else "fight"
	if phase == PH.Phase.HUNTING and game.last_stand_id != 0:
		if game.duel.holding(): # the countdown stands there
			_hide_now()
			return
		var foe: Node = game.duel.sniper()
		if me.armed:
			key = "sniper"
		elif key == "hunter" and foe != null and foe.armed:
			key = "duel"
	# A new team (first time this session, not done before): queue its tips.
	if key != "" and key != _team_key and me.alive and (phase == PH.Phase.HIDING or phase == PH.Phase.HUNTING):
		if not _team_shown.has(key) and (Net.args.has("tips") or not Settings.tips_done.has(key)):
			_team_shown[key] = true
			_team_key = key
			_queue = _tips_for(key)
			_total = _queue.size()
			_index = 0
			_current = {}
			_gap = 0.5
	if _current.is_empty():
		if _queue.is_empty() or key != _team_key or not me.alive:
			_hide_now()
			if _queue.is_empty() and _team_key != "" and _index >= _total and _total > 0:
				_finish_team()
			return
		_gap -= delta
		var next: Dictionary = _queue[0]
		if _gap > 0.0 or not (next["phases"] as Array).has(phase):
			return
		_queue.pop_front()
		_index += 1
		_show(next, me)
		return
	# A tip is up: it goes when its time runs out, when the player does what it says, or when the
	# moment has passed (died, armed for the Last Stand, round over, another team).
	_left -= delta
	var gone: bool = not me.alive or key != _team_key or not (_current["phases"] as Array).has(phase)
	if _left <= 0.0 or gone or _done(str(_current["done"]), me):
		_current = {}
		_gap = GAP
		var tw := _card.create_tween()
		tw.tween_property(_card, "modulate:a", 0.0, FADE)
		tw.tween_callback(func() -> void: _card.visible = false)
	_layout()


func _show(tip: Dictionary, me: Node) -> void:
	_current = tip
	_left = float(tip["time"])
	_start = {"prop_id": me.prop_id, "freezing": me.freezing, "taunts": me.taunts,
		"scanner": me.scanner_uses, "grenades": me.grenades_left, "throws": me.throws_left}
	_text.text = str(tip["text"])
	_card.visible = true
	_card.modulate.a = 0.0
	_card.reset_size()
	_layout()
	_card.create_tween().tween_property(_card, "modulate:a", 1.0, FADE)
	print("[PH] %s: tip (%s %d/%d): %s" % [Net.local_name, _team_key, _index, _total, _text.text])


func _done(kind: String, me: Node) -> bool:
	match kind:
		"scoped":
			return me.zoomed
		"disguised":
			return me.prop_id != _start["prop_id"] and me.prop_id > 0 # the spawn crate (0) is not a choice
		"careful":
			return me.careful
		"froze":
			return me.freezing != _start["freezing"]
		"taunted":
			return me.taunts > int(_start["taunts"])
		"threw":
			return me.throws_left < int(_start["throws"])
		"scanned":
			return me.scanner_uses < int(_start["scanner"])
		"grenade":
			return me.grenades_left < int(_start["grenades"])
	return false


## (1.32.0) The first time a player is a ghost: what a ghost can do, once (a notice: the sticker stands over the camera).
func _ghost_tip(me: Node) -> void:
	if me == null or me.alive or _team_shown.has("ghost") or not _enabled() or game.mischief == null or not game.mischief.is_ghost(me):
		return
	_team_shown["ghost"] = true
	if Settings.tips_done.has("ghost") and not Net.args.has("tips"):
		return
	var k := Net.key_text
	game.notice("You're a ghost! %s rattles a fake, rings a bell or tips a light fake over. %s flickers the lamps. A hunter who falls for it: +1" % [
		k.call("use"), k.call("grenade")])
	print("[PH] %s: ghost tip" % Net.local_name)
	if not Settings.tips_done.has("ghost"):
		Settings.tips_done.append("ghost")
		if not Net.args.has("name"):
			Settings.save()


func _finish_team() -> void:
	if not Settings.tips_done.has(_team_key):
		Settings.tips_done.append(_team_key)
		if not Net.args.has("name"): # test runs never save
			Settings.save()
	print("[PH] %s: tips done (%s)" % [Net.local_name, _team_key])
	_team_key = ""
	_total = 0


func _hide_now() -> void:
	if _card.visible and _current.is_empty():
		return # fading out
	if not _current.is_empty():
		_current = {}
		_card.visible = false


## How far up from the bottom the sticker reaches, 0 = there is none (the HUD puts its notices over it).
func taken() -> float:
	return size.y - _card.position.y + 8.0 if _card.visible and _card.modulate.a > 0.0 else 0.0


## Bottom centre, above the controls line.
func _layout() -> void:
	var vp := get_viewport_rect().size
	var sz := _card.get_combined_minimum_size()
	_card.size = sz
	_card.position = Vector2((vp.x - sz.x) * 0.5, vp.y - 150.0 - lift - sz.y)
