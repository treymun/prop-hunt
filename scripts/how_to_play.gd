class_name HowToPlay
extends CanvasLayer
## The How to play card (1.25.0): five short pages of "key - what it does", with the keys as this player has
## set them and the numbers the game really uses (PH.*, or the running game's own times). Opened from the main
## menu and from the Esc menu in a game; it lies over both.

signal shown(on: bool)

const CHIP_WIDTH := 168.0
const AMBER := Color(0.76, 0.4, 0.04) # (the kit's orange is too light under white letters)

var game: Node # the running game, or null in the main menu
var _root: PanelContainer
var _card: PanelContainer
var _tabs: TabContainer


func _ready() -> void:
	layer = 12 # over the Esc menu
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	var dim := StyleBoxFlat.new()
	dim.bg_color = UiTheme.DIM
	_root.add_theme_stylebox_override("panel", dim)
	add_child(_root)
	var center := CenterContainer.new()
	_root.add_child(center)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiTheme.card("kraft", false, 34, 26))
	center.add_child(_card)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(860, 0)
	col.add_theme_constant_override("separation", 12)
	_card.add_child(col)
	var title := Label.new()
	title.text = "How to play"
	title.label_settings = UiTheme.marker_settings(46, UiTheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var line := UiTheme.scribble(260, UiTheme.RED, 14)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(line)
	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(860, 560)
	_tabs.tab_clicked.connect(func(_i: int) -> void: Sfx.play_ui(self, "ui_tab", -4.0))
	col.add_child(_tabs)
	var close := Button.new()
	close.text = "Got it"
	close.custom_minimum_size = Vector2(220, 44)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(show_card.bind(false))
	col.add_child(close)


func is_open() -> bool:
	return _root != null and _root.visible


## `page` -1 opens the page for what you are right now (a hunter in a round reads the hunters' page first).
func show_card(on := true, page := -1) -> void:
	if on == _root.visible:
		return
	Sfx.play_ui(self, "ui_open" if on else "ui_close", -2.0 if on else -4.0)
	if on:
		_fill()
		_tabs.current_tab = clampi(page if page >= 0 else _own_page(), 0, _tabs.get_tab_count() - 1)
		UiTheme.slap_in(_card)
	_root.visible = on
	shown.emit(on)


func _own_page() -> int:
	var me: Node = game.local_player() if is_instance_valid(game) else null
	if me == null:
		return 0
	if game.gunning() or (game.mode != PH.Mode.PROP_HUNT and game.phase == PH.Phase.LOBBY):
		return 4 if game.mode == PH.Mode.ZOMBIES else 3
	return 2 if me.team == PH.Team.HUNTER else (1 if me.team == PH.Team.PROP else 0)


## Built every time it opens: keys and times may have changed since.
func _fill() -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	var hide: float = game.hide_time if is_instance_valid(game) else Settings.host_hide_time
	var rounds: int = PH.MATCH_ROUNDS
	if is_instance_valid(game):
		rounds = game.match_len if game.match_len > 0 else game.match_rounds
	var tiers: Array = PH.TAUNT_TIERS

	var page := _page("The game")
	_text(page, "Half furniture store, half hide and seek. Props turn into ordinary objects and hide between the real ones. Hunters have to work out which chair is looking back at them.")
	_row(page, "Props", "You get %d seconds to become something and find a spot. Still standing when the clock runs out? The props win." % roundi(hide), UiTheme.GREEN)
	_row(page, "Hunters", "You wait with a box over your head, then go looking. Find every prop before time is up. Careful: shooting real furniture hurts you.", UiTheme.RED)
	_row(page, "Last Stand", "The last prop left gets a sniper rifle, %d rounds (more against many hunters) and a head start of %d seconds while the hunters can only walk. One hit takes a hunter out, a vest takes two, and every shot shows where you are." % [PH.SNIPER_AMMO, roundi(PH.LAST_STAND_HEAD_START)], AMBER)
	_row(page, "The sniper", "Use the scope (%s): hip shots mostly miss. After %d seconds without a shot the radio tells the hunters your room." % [_k("spectate_prev"), roundi(PH.CALL_QUIET)], AMBER)
	_row(page, "One hunter", "In a small game with a single hunter, that hunter comes back once.", UiTheme.RED)
	_row(page, "Infection", "A mode the host can pick: whoever is found hunts too. Be the last one standing.", AMBER)
	_row(page, "More modes", "The host picks what is played under Esc > Match: Prop Hunt, four shooter modes or Zombies. See the pages Shooting and Zombies.", AMBER)
	_row(page, "Bots", "Nobody to play with? Choose Practice vs bots in the main menu, or add bots under Esc > Match when you host.", UiTheme.BLUE)

	page = _page("Props")
	_row(page, _k("use"), "Become the object you look at, up to %d m away. Dots mark what you can become. Pick something that has twins nearby." % roundi(PH.DISGUISE_RANGE))
	_row(page, "Mouse wheel", "Things close together? Go through them with the wheel.")
	_row(page, _k("freeze"), "Freeze. Hunters look for things that move.")
	_row(page, _k("lock_rotation"), "Lock the way you face, so you can look around without turning.")
	_row(page, "Hold " + _k("spectate_prev"), "Careful mode: a closer look at yourself, you creep, and the mouse wheel turns you in small steps that line up with the walls. Works frozen too.")
	_row(page, _k("clone"), "Leave a copy of yourself as a decoy, %s a round." % _times(PH.CLONE_USES))
	_row(page, "Hold " + _k("taunt"), "The taunt wheel: small +%d, medium +%d, big +%d. Bigger is louder." % [
		tiers[0].points, tiers[1].points, tiers[2].points])
	_row(page, "The fuse", "Quiet for about %d seconds? A fuse burns for %d, then you taunt anyway, for nothing. A taunt of your own puts it out. In the last minute it comes every %d seconds." % [
		roundi(PH.AUTO_TAUNT_INTERVAL), roundi(PH.FUSE_TIME), roundi(PH.LAST_CALL_INTERVAL)], UiTheme.RED)
	_row(page, _k("throw_voice"), "Throw your voice: the taunt comes from where you look, %s a round. +%d if a hunter shoots a fake there." % [_times(PH.THROW_USES), PH.SCORE_LURE])
	_row(page, _k("unstuck"), "Stuck between things? This gets you out.")
	_row(page, "Hit?", "You run faster for a second. If you were frozen, the first step breaks you out.", UiTheme.RED)
	_row(page, "Found?", "Haunt them as a ghost: %s flickers the lamps, %s rattles what you look at." % [_k("grenade"), _k("use")], UiTheme.BLUE)

	page = _page("Hunters")
	_row(page, _k("shoot"), "Shoot. A fake costs you %d health a bullet, a real prop gives %d back." % [PH.DECOY_PENALTY, PH.HUNTER_HEAL_ON_HIT])
	_row(page, _k("spectate_prev"), "Aim down the sights.")
	_row(page, "%s / %s" % [_k("weapon_1"), _k("weapon_2")], "AK-47 for across the room, shotgun for up close.")
	_row(page, _k("lock_rotation"), "Reload. With a full magazine: have a look at your gun.")
	_row(page, _k("scanner"), "Scanner: tells you if a real prop is near, %s a round." % _times(PH.SCANNER_USES))
	_row(page, _k("grenade"), "Grenade, %s a round. Costs %d health if it only breaks furniture." % [_times(PH.GRENADE_USES), PH.GRENADE_DECOY_PENALTY])
	_row(page, _k("clone"), "Your extra tool. Pick one with %s to %s while the props hide: a second grenade, a vest (+%d health), a whistle the nearest prop must answer, or two motion sensors." % [_k("weapon_1"), _k("weapon_4"), PH.VEST_HEALTH])
	_row(page, _k("crouch"), "Crouch: harder to spot over a shelf, and you can look under tables.")
	_row(page, _k("flashlight"), "Flashlight, when the host picked night.")
	_row(page, "Last Stand", "A glint? The sniper aims at you. A heartbeat? The scope is up. One hit and you're out, two with the vest.", AMBER)
	_row(page, "Listen", "Taunts get louder as you come closer, and an arrow shows the way to one close by. And watch for the thing that was not there a moment ago.", AMBER)

	page = _page("Shooting")
	var people: int = maxi(game.all_players().size(), 2) if is_instance_valid(game) else 6
	_row(page, "Team Deathmatch", "Red against Blue. First team to %d kills (more with more people)." % PH.tdm_goal(people), UiTheme.RED)
	_row(page, "Free for All", "Everyone for themselves. First to %d kills (more with more people)." % PH.ffa_goal(people), UiTheme.RED)
	_row(page, "Hold the Room", "One room counts at a time. Be in it and keep the others out: a point a second, first to %d. After %d seconds it moves, and the next room is named before." % [RoomFight.GOAL, roundi(RoomFight.STAY)], AMBER)
	_row(page, "Bomb", "One life a round. Attackers plant at A or B (hold %s), defenders make it safe again. The fuse burns %d seconds. First to %d rounds; the sides swap." % [_k("use"), roundi(BombFight.FUSE), BombFight.GOAL], AMBER)
	_row(page, "%s to %s" % [_k("weapon_1"), _k("weapon_8")], "Classes (the standard in Team Deathmatch, Free for All and Hold the Room): Assault, Rusher, Heavy, Recon or Medic, each with its guns and its knack. Pick before a fight and while you are out; the same key again picks the class's other gun. %s to %s are your own classes, made in the Locker." % [_k("weapon_6"), _k("weapon_8")], UiTheme.BLUE)
	_row(page, "%s to %s" % [_k("weapon_6"), _k("weapon_8")], "Your own three classes (made in the Locker): a name, any main gun, a sidearm and one of the five knacks.", UiTheme.BLUE)
	_row(page, _k("buy"), "Bomb's buy menu, at the start of each round near where you start. Everybody begins with $%d; kills, plants, defuses and every round pay. Guns, a vest and helmet, grenades, a defuse kit. Live through a round and you keep it all." % BuyMenu.START, UiTheme.GREEN)
	_row(page, "%s to %s" % [_k("weapon_1"), _k("weapon_%d" % Arsenal.SLOTS.size())], "When the host lets everybody pick their gun: before a fight and while you are out, pick it for the next life, %d to choose from (press a key again for its other guns). Everybody has the pistol too." % Arsenal.PRIMARY.size())
	_row(page, "%s, wheel" % _k("scanner"), "The other gun in your hands. %s and %s pick one straight away." % [_k("weapon_1"), _k("weapon_2")])
	_row(page, _k("spectate_prev"), "Aim. Standing still, crouching and short bursts hit best.")
	_row(page, _k("clone"), "Hit with the gun: one blow from behind is enough.")
	_row(page, _k("grenade"), "Grenade. It bounces; do not stand next to it yourself.")
	_row(page, _k("crouch"), "While you run: a dive onto your belly (Bomb: a slide).")
	_row(page, _k("freeze"), "Lie down, and crawl. %s, %s or a sprint get you up again." % [_k("crouch"), _k("jump")])
	_row(page, _k("jump"), "At a ledge up to your chest: climb onto it, or over a low wall. A sprint lasts a few seconds, then you must get your breath back.")
	_row(page, "Health", "It comes back when nobody has hit you for a few seconds.", UiTheme.GREEN)

	page = _page("Zombies")
	_text(page, "One to four people against the dead. Every round is bigger than the last, and now and then something big comes.")
	_row(page, "Points", "Every hit and every kill pays, a head shot or a blow more. Spend them on guns, ways and drinks (%s)." % _k("use"), AMBER)
	_row(page, "Boards", "Nailed-up doors cost points and stay open for everyone. Two ways out are better than one.")
	_row(page, "Guns", "They hang on the walls. At the same place you buy rounds for a gun you already have.")
	_row(page, "The crate", "Gives you any gun there is, sometimes a better one, with luck the ray gun. Nobody knows which before.")
	_row(page, "The Gun Forge", "Hammers the gun in your hands into a much stronger one, with a glowing skin. Come back for it!")
	for d: Array in Perks.LIST:
		_row(page, str(d[0]), "%s. %d points." % [d[1], d[2]], d[3])
	_row(page, "The drinks", "You can hold four at once, and they are gone when you go down. Alone, a Buddy Juice costs %d and gets you up again by itself, %d times at most." % [PH.PERK_FRIEND_CHEAP, PH.PERK_FRIEND_ALONE])
	_row(page, "Down?", "You can still shoot with the pistol. A friend holds %s next to you to get you up; after %d seconds you are out until the round is beaten." % [_k("use"), roundi(Horde.BLEED)], UiTheme.RED)
	_row(page, "Presents", "The green ones the dead leave behind: full ammo, one shot kills, double points, health, or boom. Run through them.", UiTheme.GREEN)
	_row(page, "The nurse", "Her scream drives the others wild. Her first.", UiTheme.RED)

	page = _page("Points")
	_row(page, "+%d" % PH.SCORE_FIND, "Hunter: you found a prop.", UiTheme.RED)
	_row(page, "+%d" % PH.SCORE_HUNTERS_WIN, "Every hunter, when all props are found.", UiTheme.RED)
	_row(page, "+%d" % PH.SCORE_SURVIVE, "Prop: still hidden when the clock runs out.", UiTheme.GREEN)
	_row(page, "+%d" % PH.SCORE_HIDDEN, "Prop, for daring: each minute hidden, a hunter who looks you over and leaves, or a new hiding place at least %d m away." % roundi(PH.MOVE_FAR), UiTheme.GREEN)
	_row(page, "+%d" % PH.SCORE_JOB, "Prop: a side job, up to %d a round. They're optional. These points and the daring ones show on the scoreboard once you're found or the round is over." % PH.JOBS_MOST, UiTheme.GREEN)
	_row(page, "+%d to +%d" % [tiers[0].points, tiers[2].points], "Prop: a taunt during the hunt. The braver, the better paid.", UiTheme.GREEN)
	_row(page, "+%d" % PH.SCORE_SNIPE, "Last Stand: a hunter taken out with the rifle.", AMBER)
	_row(page, "The match", "%d rounds, then the best player is named and the scores start again. After each round you vote for the next map with %s to %s, and %s says you're ready to go on." % [
		rounds, _k("weapon_1"), _k("weapon_6"), _k("start_round")], UiTheme.BLUE)
	_row(page, "Levels", "Every round gives experience. New levels open hats, gun paints and taunts: put them on in the Locker. Hunters never see a hiding prop's hat.", UiTheme.BLUE)

	page = _page("Other keys")
	_row(page, "%s %s %s %s" % [_k("move_forward"), _k("move_left"), _k("move_back"), _k("move_right")], "Walk.")
	_row(page, "%s / %s" % [_k("jump"), _k("sprint")], "Jump / run.")
	_row(page, _k("voice"), "Hold to talk. Only players near you hear it, and walls muffle it. If a hunter hears a hiding prop, it counts as a taunt.")
	_row(page, _k("chat"), "Type in the chat.")
	_row(page, _k("scoreboard"), "Hold for the scores.")
	_row(page, _k("start_round"), "Ready for the next round: once everybody is, it starts early. Whoever runs the match (online: who was there first) presses it twice to start at once.")
	_row(page, "Out?", "%s and %s watch others, %s changes the camera." % [_k("shoot"), _k("spectate_prev"), _k("free_cam")], UiTheme.BLUE)
	_row(page, _k("toggle_hud"), "Hide everything on the screen, for a nice picture.")
	_row(page, "Trouble?", "Esc > Players: mute somebody, or start a vote to kick them (%s yes, %s no). Whoever walks away from the game sits out until they're back." % [
		_k("vote_yes"), _k("vote_no")], UiTheme.BLUE)
	_text(page, "Change any of these under Esc > Controls > Change key bindings.", true)


func _k(action: String) -> String:
	return Net.key_text(action)


static func _times(n: int) -> String:
	return "once" if n == 1 else ("twice" if n == 2 else "%d times" % n)


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)
	return col


func _row(col: Control, chip: String, text: String, color := UiTheme.DYMO) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	var left := CenterContainer.new()
	left.custom_minimum_size.x = CHIP_WIDTH
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(left)
	left.add_child(UiTheme.dymo_label(chip, 20, color, Control.SIZE_SHRINK_CENTER))
	_text(row, text)


func _text(parent: Control, text: String, soft := false) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 21)
	l.add_theme_color_override("font_color", UiTheme.INK_SOFT if soft else UiTheme.INK)
	parent.add_child(l)
